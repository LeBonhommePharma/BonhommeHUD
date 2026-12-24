"""Strict reader for the saved-variables files the game writes (Lua data: `Name = { ... }` blocks).

It parses; it never runs the file. Used to check a file before and after an edit (see svedit.SV.save).
`load(path)` returns {global name: value}; a Lua table becomes a dict whose keys are strings, numbers or booleans
(list entries get the keys 1, 2, 3, ...). A file that is not well formed raises ValueError with the line number.
"""
import re

NUMBER = re.compile(r'-?(?:0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+(?:[eE][-+]?\d+)?)')
WORD = re.compile(r'(?:true|false|nil|-?inf|-?nan(?:\([A-Za-z0-9_]*\))?)(?![A-Za-z0-9_])')
NAME = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')


class P:
    def __init__(self, text):
        self.t, self.i = text, 0

    def err(self, msg):
        raise ValueError('line %d: %s' % (self.t.count('\n', 0, self.i) + 1, msg))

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

    def peek(self):
        if self.i >= len(self.t):
            self.err('the file ends in the middle of a value')
        return self.t[self.i]

    def val(self):
        self.ws()
        c = self.peek()
        if c == '{':
            return self.tab()
        if c == '"':
            j, out = self.i + 1, []
            while True:
                if j >= len(self.t):
                    self.err('unterminated string')
                ch = self.t[j]
                if ch == '"':
                    break
                if ch == '\n':
                    self.err('line break inside a string')
                if ch == '\\':
                    out.append(self.t[j:j + 2])
                    j += 2
                else:
                    out.append(ch)
                    j += 1
            self.i = j + 1
            return ''.join(out)
        m = WORD.match(self.t, self.i)
        if m:
            self.i = m.end()
            return {'true': True, 'false': False}.get(m.group(0))
        m = NUMBER.match(self.t, self.i)
        if not m:
            self.err('bad value %r' % self.t[self.i:self.i + 20])
        self.i = m.end()
        g = m.group(0)
        return int(g, 16) if g.lower().lstrip('-').startswith('0x') else float(g)

    def tab(self):
        self.i += 1
        out, n = {}, 1
        while True:
            self.ws()
            c = self.peek()
            if c == '}':
                self.i += 1
                return out
            if c == '[':
                self.i += 1
                k = self.val()
                if isinstance(k, dict) or k is None:
                    self.err('a table key must be a string, a number or a boolean')
                self.ws()
                if self.peek() != ']':
                    self.err('expected ]')
                self.i += 1
                self.ws()
                if self.peek() != '=':
                    self.err('expected =')
                self.i += 1
                if k in out:
                    self.err('key %r appears twice in one table' % (k,))
                out[k] = self.val()
            else:
                out[n] = self.val()
                n += 1
            self.ws()
            c = self.peek()
            if c == ',':
                self.i += 1
            elif c != '}':
                self.err('expected , or }')

    def top(self):
        g = {}
        while True:
            self.ws()
            if self.i >= len(self.t):
                return g
            m = NAME.match(self.t, self.i)
            if not m:
                self.err('expected a name at the top level')
            self.i = m.end()
            self.ws()
            if self.peek() != '=':
                self.err('expected = after %s' % m.group(0))
            self.i += 1
            if m.group(0) in g:
                self.err('%s is assigned twice' % m.group(0))
            g[m.group(0)] = self.val()


def loads(text):
    return P(text.replace('\r\n', '\n')).top()


def load(path):
    with open(path, 'rb') as f:
        return loads(f.read().decode('utf-8'))
