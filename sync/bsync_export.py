#!/usr/bin/env python3
"""BonhommeSync saved file -> JSON.

Usage: bsync_export.py BonhommeSync.lua state.json [probe.json]

Reads the saved-variables file the game writes for the BonhommeSync addon and writes the same data as JSON.
Pure Python, no packages: it parses the file, it does not run it. The file holds no account or realm name.

The input is only read. Each output is written to a temporary file beside its target and moved into place when it is
complete, so a failure never leaves half a file or damages an earlier export. Exit code 0 on success, 1 when the
input cannot be used (with one line saying why), 2 for a usage error.
"""
import datetime
import json
import os
import re
import sys

NUM = re.compile(r'-?(?:0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+(?:[eE][-+]?\d+)?)')
NAME = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
# what a C runtime prints for a number that is not finite: inf, -inf, nan, -nan(ind), 1.#INF, -1.#IND, 1.#QNAN
NOT_FINITE = re.compile(r'-?(?:inf|nan(?:\([A-Za-z0-9_]*\))?|1\.#[A-Z]+)(?![A-Za-z0-9_])')
ESC = {'n': '\n', 't': '\t', 'r': '\r', 'a': '\a', 'b': '\b', 'f': '\f', 'v': '\v', '\\': '\\', '"': '"', "'": "'", '\n': '\n'}
DIGITS = re.compile(r'\d{1,3}')

# Keys whose value is a list in the schema (README). An empty Lua table carries no hint of being a list or a map,
# so these names decide: {} under one of them is written as [].
LIST_KEYS = frozenset(('skills', 'spells', 'talents', 'equipment', 'quests', 'levels', 'sessions', 'items', 'spent',
                       'functions', 'btn', 'ids'))


class Parser:
    def __init__(self, text):
        self.t, self.i = text, 0

    def fail(self, msg):
        line = self.t.count('\n', 0, self.i) + 1
        raise ValueError('line %d: %s near %r' % (line, msg, self.t[self.i:self.i + 30]))

    def ws(self):
        t = self.t
        while self.i < len(t):
            c = t[self.i]
            if c in ' \t\r\n':
                self.i += 1
            elif t.startswith('--', self.i):
                j = t.find('\n', self.i)
                self.i = len(t) if j < 0 else j
            else:
                break

    def peek(self, what):
        """The character at the cursor; a clean error instead of an IndexError when the file ends early."""
        if self.i >= len(self.t):
            self.fail(what + ' expected, the file ends here')
        return self.t[self.i]

    def string(self):
        t, quote = self.t, self.t[self.i]
        j, out = self.i + 1, bytearray()
        while True:
            if j >= len(t):
                self.fail('unterminated string')
            c = t[j]
            if c == quote:
                break
            if c == '\\':
                if j + 1 >= len(t):
                    self.fail('unterminated string')
                d = t[j + 1]
                if d.isdigit():
                    m = DIGITS.match(t, j + 1)
                    out.append(int(m.group(0)) & 255)
                    j = m.end()
                    continue
                out += ESC.get(d, d).encode('utf-8')
                j += 2
                continue
            out += c.encode('utf-8')
            j += 1
        self.i = j + 1
        return out.decode('utf-8', 'replace')

    def value(self):
        self.ws()
        t = self.t
        if self.i >= len(t):
            self.fail('value expected')
        c = t[self.i]
        if c == '{':
            return self.table()
        if c in '"\'':
            return self.string()
        for word, val in (('true', True), ('false', False), ('nil', None)):
            if t.startswith(word, self.i) and not (t[self.i + len(word):self.i + len(word) + 1].isalnum()):
                self.i += len(word)
                return val
        m = NOT_FINITE.match(t, self.i)
        if m:
            self.i = m.end()
            return None                      # JSON has no infinity and no not-a-number
        m = NUM.match(t, self.i)
        if not m:
            self.fail('bad value')
        self.i = m.end()
        g = m.group(0)
        if g.lower().lstrip('-').startswith('0x'):
            return int(g, 16)
        if '.' not in g and 'e' not in g.lower():
            return int(g)
        return float(g)

    def table(self):
        t = self.t
        self.i += 1
        pos, keyed = [], {}
        while True:
            self.ws()
            if self.i >= len(t):
                self.fail('unterminated table')
            c = t[self.i]
            if c == '}':
                self.i += 1
                break
            if c == '[':
                self.i += 1
                k = self.value()
                if isinstance(k, (dict, list)) or k is None:
                    self.fail('a table key must be a number, a string or a boolean')
                self.ws()
                if self.peek(']') != ']':
                    self.fail('] expected')
                self.i += 1
                self.ws()
                if self.peek('=') != '=':
                    self.fail('= expected')
                self.i += 1
                keyed[k] = self.value()
            else:
                m = NAME.match(t, self.i)
                rest = t[m.end():m.end() + 40].lstrip() if m else ''
                if m and rest.startswith('=') and not rest.startswith('=='):
                    self.i = m.end()
                    self.ws()
                    self.i += 1
                    keyed[m.group(0)] = self.value()
                else:
                    pos.append(self.value())
            self.ws()
            if self.i < len(t) and t[self.i] in ',;':
                self.i += 1
        return shape(pos, keyed)

    def top(self):
        out = {}
        while True:
            self.ws()
            if self.i >= len(self.t):
                return out
            m = NAME.match(self.t, self.i)
            if not m:
                self.fail('name expected')
            self.i = m.end()
            self.ws()
            if self.peek('=') != '=':
                self.fail('= expected')
            self.i += 1
            out[m.group(0)] = self.value()


def shape(pos, keyed):
    """A Lua table as JSON: a list when its keys are exactly 1..n, otherwise an object with string keys. nil values are dropped."""
    items = {}
    for n, v in enumerate(pos, 1):
        items[n] = v
    for k, v in keyed.items():
        if isinstance(k, float) and k.is_integer():
            k = int(k)
        items[k] = v
    items = {k: v for k, v in items.items() if v is not None}
    if items and all(isinstance(k, int) and not isinstance(k, bool) for k in items) and sorted(items) == list(range(1, len(items) + 1)):
        return [items[k] for k in range(1, len(items) + 1)]
    return {(str(k).lower() if isinstance(k, bool) else str(k)): v for k, v in items.items()}


def lists(node, key=None):
    """Write an empty table as [] where the schema says list (see LIST_KEYS); everything else is left as parsed."""
    if isinstance(node, dict):
        if not node and (key in LIST_KEYS):
            return []
        return {k: lists(v, 'functions' if key == 'groups' else k) for k, v in node.items()}
    if isinstance(node, list):
        return [lists(v) for v in node]
    return node


def load(path):
    with open(path, 'rb') as f:
        raw = f.read()
    text = raw.decode('utf-8-sig', 'replace')
    if '�' in text:
        sys.stderr.write('warning: %d byte sequence(s) in the input are not UTF-8 and were replaced\n' % text.count('�'))
    return Parser(text.replace('\r\n', '\n')).top()


def write_json(path, data):
    """Write the whole file beside its target, then move it into place in one step."""
    tmp = '%s.tmp.%d' % (path, os.getpid())
    try:
        with open(tmp, 'w', encoding='utf-8') as f:
            json.dump(data, f, ensure_ascii=False, indent=1, sort_keys=True, allow_nan=False)
            f.write('\n')
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def gold(copper):
    if not isinstance(copper, (int, float)):
        return '?'
    c = int(copper)
    return '%dg %02ds %02dc' % (c // 10000, c // 100 % 100, c % 100)


def hours(seconds):
    return '?' if not isinstance(seconds, (int, float)) else '%dh%02d' % (int(seconds) // 3600, int(seconds) // 60 % 60)


def summary(state):
    lines = []
    chars = state.get('characters') or {}
    if not isinstance(chars, dict):
        return lines
    for name in sorted(chars):
        c = chars[name]
        if not isinstance(c, dict):
            continue
        loc = c.get('location') or {}
        place = ' / '.join(x for x in (loc.get('zone'), loc.get('subzone')) if x) or '?'
        if isinstance(loc.get('x'), (int, float)) and isinstance(loc.get('y'), (int, float)):
            place += ' (%.1f, %.1f)' % (loc['x'], loc['y'])
        rested, xp_max = c.get('rested'), c.get('xpMax')
        rest = ('%.0f%% of a level rested' % (100.0 * rested / xp_max)) if isinstance(rested, (int, float)) and isinstance(xp_max, (int, float)) and xp_max else 'rested ?'
        lines.append('%s: %s %s, level %s, %s, %s, played %s, at %s%s. Saved %s (%s).' % (
            name, c.get('race') or '?', c.get('class') or '?', c.get('levelFrac', c.get('level', '?')), rest, gold(c.get('money')),
            hours((c.get('played') or {}).get('total')), place, ', resting' if c.get('resting') else '', c.get('updated', '?'), c.get('reason', '?')))
        skills = c.get('skills') or []
        if skills:
            lines.append('   skills: ' + ', '.join('%s %s/%s' % (s.get('name'), s.get('rank', '?'), s.get('max', '?')) for s in skills))
        bags = c.get('bags') or {}
        items = bags.get('items') or []
        if items:
            top = sorted(items, key=lambda e: -(e.get('count') or 0))[:8]
            lines.append('   bags: %d kinds, %s of %s slots free; most: %s' % (len(items), (bags.get('slots') or {}).get('free', '?'), (bags.get('slots') or {}).get('total', '?'),
                         ', '.join('%s x%s' % (e.get('name') or e.get('id'), e.get('count')) for e in top)))
        if c.get('errors'):
            lines.append('   not read: ' + ', '.join(sorted(c['errors'])))
    return lines


def why(e):
    """An error's reason without any path: a path into the game folder holds the account folder name."""
    if isinstance(e, OSError):
        return e.strerror or e.__class__.__name__
    return str(e).split('\n')[0][:200]


def same_file(a, b):
    try:
        if os.path.exists(a) and os.path.exists(b):
            return os.path.samefile(a, b)
    except OSError:
        pass
    return os.path.abspath(a) == os.path.abspath(b)


def main(argv):
    if len(argv) < 3 or len(argv) > 4:
        print(__doc__)
        return 2
    src, outs = argv[1], argv[2:]
    for o in outs:
        if same_file(src, o):
            sys.stderr.write('refused: %s is the input; give another name for the JSON\n' % os.path.basename(o))
            return 2
    if len(outs) == 2 and same_file(outs[0], outs[1]):
        sys.stderr.write('refused: the state file and the probe file are the same file\n')
        return 2
    try:
        data = load(src)
    except (OSError, ValueError) as e:
        sys.stderr.write('cannot read the saved file %s: %s\n' % (os.path.basename(src), why(e)))
        return 1
    db = data.get('BonhommeSyncDB')
    if not isinstance(db, dict):
        sys.stderr.write('no BonhommeSyncDB table in the input\n')
        return 1
    probe = db.pop('probe', None)
    state = {'exported_at': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'), 'source': 'BonhommeSync saved variables'}
    state.update(lists(db))
    try:
        write_json(outs[0], state)
        if len(outs) > 1 and probe is not None:
            write_json(outs[1], lists(probe, 'probe'))
    except (OSError, ValueError) as e:
        sys.stderr.write('cannot write the JSON: %s\n' % why(e))
        return 1
    for line in summary(state):
        print(line)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
