#!/usr/bin/env python3
"""BonhommeHUD's state record, from the game's saved file to a page a Claude session can read.

  bhud_state.py <SavedVariables/BonhommeHUD.lua> <output folder>
  bhud_state.py --find [game folder] <output folder>     looks for the saved file itself (newest, if several accounts)
  bhud_state.py --if-newer --find [game folder] <output folder>
                                                         the same, but silent and writing nothing when the page is
                                                         already newer than the saved file (for a watcher)
  bhud_state.py --status [game folder] <output folder>   when the game wrote its file, what is in it, how old the page is
  bhud_state.py --selftest

The game writes BonhommeHUD's saved file when you log out or type /reload. This reads the table BonhommeHUDState in it
(it parses the file; it never runs it) and writes two files into the output folder:

  bonhomme-state.md         every character's state, for reading: level, gold, place, guide step, bags and the bags
                            themselves, bank, skills, recipes, quest log, quests handed in, reputation, gear, auctions,
                            sales, the gold ledger, level history, and the prices seen at the auction house
  bonhomme-state.json.txt   the same record whole, as JSON (the .txt ending is for tools that list text files only)
  last-run.txt              one line: when this last ran and what it said

The saved file is only read. Nothing is written in the game folder: an output folder inside it is refused. Each output
is written to a temporary file beside its target and moved into place when complete, so a failure leaves the earlier
page whole. No path is printed or written: the account folder's name is part of the saved file's path, so this prints
the file's name only. The pages hold the characters' names and state, so they belong outside the repository.

Exit code 0: written. 1: the saved file is missing, cut short, or holds no state record yet (one line says which; the
earlier pages are untouched). 2: called wrongly. Python 3, no packages. The parser is the one of sync/bsync_export.py.
"""
import datetime
import glob
import json
import os
import re
import sys
import tempfile

GAME = '/Applications/World of Warcraft/_forever_'
NUM = re.compile(r'-?(?:0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+(?:[eE][-+]?\d+)?)')
NAME = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
NOT_FINITE = re.compile(r'-?(?:inf|nan(?:\([A-Za-z0-9_]*\))?|1\.#[A-Z]+)(?![A-Za-z0-9_])')
ESC = {'n': '\n', 't': '\t', 'r': '\r', 'a': '\a', 'b': '\b', 'f': '\f', 'v': '\v', '\\': '\\', '"': '"', "'": "'", '\n': '\n'}
DIGITS = re.compile(r'\d{1,3}')
# an empty Lua table carries no hint of being a list or a map: under these names it is a list
LIST_KEYS = frozenset(('items', 'containers', 'skills', 'spells', 'talents', 'equipment', 'quests', 'objectives', 'reputation',
                       'turnins', 'levels', 'sessions', 'owned', 'obs', 'auctionLog', 'sales', 'list', 'spent', 'took',
                       'reputationFolded'))
STANDING = {1: 'Hated', 2: 'Hostile', 3: 'Unfriendly', 4: 'Neutral', 5: 'Friendly', 6: 'Honored', 7: 'Revered', 8: 'Exalted'}
RARITY = {0: 'poor', 1: 'common', 2: 'uncommon', 3: 'rare', 4: 'epic', 5: 'legendary'}
RARITY_ORDER = ('poor', 'common', 'uncommon', 'rare', 'epic', 'legendary')


class Parser:
    """Reads Lua data (the saved-variables form): numbers, strings, booleans, nil and tables. Nothing is executed."""

    def __init__(self, text):
        self.t, self.i = text, 0

    def fail(self, msg):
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

    def peek(self, what):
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

    def value(self, under=None):
        self.ws()
        t = self.t
        if self.i >= len(t):
            self.fail('value expected, the file ends here')
        c = t[self.i]
        if c == '{':
            return self.table(under)
        if c in '"\'':
            return self.string()
        for word, val in (('true', True), ('false', False), ('nil', None)):
            if t.startswith(word, self.i) and not t[self.i + len(word):self.i + len(word) + 1].isalnum():
                self.i += len(word)
                return val
        m = NOT_FINITE.match(t, self.i)
        if m:
            self.i = m.end()
            return None
        m = NUM.match(t, self.i)
        if not m:
            self.fail('bad value near %r' % t[self.i:self.i + 20])
        self.i = m.end()
        g = m.group(0)
        if g.lower().lstrip('-').startswith('0x'):
            return int(g, 16)
        if '.' not in g and 'e' not in g.lower():
            return int(g)
        f = float(g)
        return int(f) if f == int(f) and abs(f) < 1e15 else f

    def table(self, under=None):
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
                keyed[k] = self.value(k)
            else:
                m = NAME.match(t, self.i)
                rest = t[m.end():m.end() + 40].lstrip() if m else ''
                if m and rest.startswith('=') and not rest.startswith('=='):
                    self.i = m.end()
                    self.ws()
                    self.i += 1
                    keyed[m.group(0)] = self.value(m.group(0))
                else:
                    pos.append(self.value())
            self.ws()
            if self.i < len(t) and t[self.i] in ',;':
                self.i += 1
        if not keyed:
            if pos or under in LIST_KEYS:
                return pos
            return {}
        # the game writes list entries without keys and the rest with: a table with both is a map
        out = {}
        for n, v in enumerate(pos, 1):
            out[str(n)] = v
        for k, v in keyed.items():
            if isinstance(k, bool):
                k = 'true' if k else 'false'
            elif isinstance(k, float) and k == int(k):
                k = int(k)
            out[str(k)] = v
        return out


def load(path):
    """{global name: value} of a saved-variables file."""
    with open(path, 'rb') as f:
        text = f.read().decode('utf-8', 'replace')
    p, out = Parser(text), {}
    while True:
        p.ws()
        if p.i >= len(text):
            return out
        m = NAME.match(text, p.i)
        if not m:
            p.fail('a name expected near %r' % text[p.i:p.i + 20])
        p.i = m.end()
        p.ws()
        if p.peek('=') != '=':
            p.fail('= expected after %s' % m.group(0))
        p.i += 1
        out[m.group(0)] = p.value(m.group(0))
        p.ws()
        if p.i < len(text) and text[p.i] == ';':
            p.i += 1


# ------------------------------------------------------------------------------------------------ the page

def money(c):
    if not isinstance(c, (int, float)):
        return ''
    c = int(round(c))
    sign, c = ('-' if c < 0 else ''), abs(c)
    g, s, k = c // 10000, c // 100 % 100, c % 100
    if g:
        return '%s%sg %02ds' % (sign, format(g, ','), s) if s or k else '%s%sg' % (sign, format(g, ','))
    if s:
        return '%s%ds %02dc' % (sign, s, k) if k else '%s%ds' % (sign, s)
    return '%s%dc' % (sign, k)


def hours(secs):
    return '' if not isinstance(secs, (int, float)) else '%.1f h' % (secs / 3600.0)


def iso(epoch):
    try:
        return datetime.datetime.fromtimestamp(int(epoch), datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    except (TypeError, ValueError, OverflowError, OSError):
        return ''


def ago(then, now):
    if not isinstance(then, (int, float)) or not then:
        return ''
    d = max(0, int(now - then))
    if d < 5400:
        return '%d min before' % (d // 60)
    if d < 2 * 86400:
        return '%.1f h before' % (d / 3600.0)
    return '%.1f days before' % (d / 86400.0)


def cell(v):
    """One table cell: text without the characters that break a Markdown table, numbers plain, nothing for nothing."""
    if v is None or v is False:
        return ''
    if v is True:
        return 'yes'
    if isinstance(v, float):
        v = ('%.2f' % v).rstrip('0').rstrip('.')
    return str(v).replace('|', '/').replace('\n', ' ').replace('\r', ' ').replace('`', "'")[:160]


def table(head, rows):
    if not rows:
        return []
    out = ['| ' + ' | '.join(head) + ' |', '| ' + ' | '.join('---' for _ in head) + ' |']
    out += ['| ' + ' | '.join(cell(v) for v in r) + ' |' for r in rows]
    return out + ['']


def lst(v):
    """A list, whatever shape an empty or odd table took."""
    if isinstance(v, list):
        return v
    if isinstance(v, dict):
        try:
            return [v[k] for k in sorted(v, key=lambda x: int(x))]
        except (TypeError, ValueError):
            return []
    return []


def dct(v):
    return v if isinstance(v, dict) else {}


def rarity(q):
    return RARITY.get(q, '' if q is None else 'q%s' % q)


def container_rows(part):
    rows = []
    for c in lst(dct(part).get('containers')):
        c = dct(c)
        rows.append((c.get('bag'), c.get('name') or '(no name read)', c.get('slots'), c.get('free'), rarity(c.get('quality')) if c.get('id') else '',
                     'some items only (family %s)' % c['family'] if c.get('family') else 'anything'))
    return rows


def item_rows(part):
    return [(i.get('name') or 'item %s' % i.get('id'), i.get('count'), i.get('stacks'), rarity(i.get('quality')), i.get('id')) for i in map(dct, lst(dct(part).get('items')))]


def storage(title, part, missing):
    out = ['### ' + title, '']
    part = dct(part)
    if not part.get('slots'):
        return out + [missing, '']
    s = dct(part.get('slots'))
    line = '%s of %s slots free, read %s.' % (s.get('free'), s.get('total'), part.get('at'))
    if part.get('bagSlots') is not None:
        held = len([c for c in lst(part.get('containers')) if dct(c).get('bag')])
        line += ' %d of %d bag slots hold a bag.' % (held, part['bagSlots'])
    out += [line, '']
    out += table(('Slot', 'Bag', 'Slots', 'Free', 'Rarity of the bag', 'Holds'), container_rows(part))
    q = dct(part.get('quality'))
    if q:
        names = [n for n in RARITY_ORDER if n in q] + sorted(n for n in q if n not in RARITY_ORDER)
        out += ['Slots used, by rarity of what is in them: ' + ', '.join('%s %s' % (n, q[n]) for n in names) + '.', '']
    out += table(('Item', 'Count', 'Slots used', 'Rarity', 'Item number'), item_rows(part))
    return out


def character(c, now):
    c = dct(c)
    who = c.get('surname') or c.get('name') or '?'
    out = ['## %s (%s, level %s)' % (who, c.get('class') or c.get('classFile') or '?', cell(c.get('levelFrac') or c.get('level'))), '']
    out.append('- **Record:** last read %s (%s), %s this page was written.%s' % (c.get('updated'), c.get('reason') or 'while playing', ago(c.get('updatedEpoch'), now),
                                                                                ' Every part was last read whole at %s.' % c['fullAt'] if c.get('fullAt') else ''))
    out.append('- **Name in game:** %s. %s %s.' % (c.get('name'), c.get('race') or '', c.get('faction') or ''))
    if c.get('xpMax'):
        out.append('- **XP:** %s of %s (%d%%), rested %s%s.' % (format(c.get('xp') or 0, ','), format(c['xpMax'], ','), 100 * (c.get('xp') or 0) // c['xpMax'],
                                                                format(c.get('rested') or 0, ','), ', resting' if c.get('resting') else ''))
    out.append('- **Gold:** %s.' % money(c.get('money')))
    loc = dct(c.get('location'))
    if loc:
        place = ', '.join(x for x in (loc.get('subzone'), loc.get('zone')) if x)
        xy = ' (%s, %s)' % (cell(loc.get('x')), cell(loc.get('y'))) if loc.get('x') is not None else ''
        out.append('- **Place:** %s%s; hearthstone at %s%s.' % (place, xy, loc.get('bind') or '?', '; inside an instance' if loc.get('instance') else ''))
    p = dct(c.get('played'))
    if p.get('total'):
        out.append('- **Played:** %s in all, %s at this level (as of %s).' % (hours(p.get('total')), hours(p.get('level')), p.get('at')))
    g = dct(c.get('guide'))
    if g:
        out.append('- **Levelling guide:** step %s of %s, "%s"%s; %s steps closed by hand or by arriving (guide %s, BonhommeGuide %s, read %s).' % (
            g.get('step'), g.get('of'), g.get('head') or 'every step is closed', ' in ' + g['zone'] if g.get('zone') else '', g.get('marked'), g.get('guideVersion'), g.get('addon'), g.get('at')))
        out[-1] = out[-1].replace('; 1 steps closed', '; 1 step closed')
    else:
        out.append('- **Levelling guide:** no step read (BonhommeGuide has no guide for this class, or was not loaded).')
    ps = dct(c.get('polestar'))
    if ps.get('guide'):
        step = ', step %s%s' % (ps.get('step'), ' of %s' % ps['of'] if ps.get('of') else '') if ps.get('step') else ', finished or no step shown'
        out.append('- **Polestar route:** %s%s (Polestar %s%s, read %s).' % (
            '"%s" (%s)' % (ps['title'], ps['guide']) if ps.get('title') else ps['guide'], step, ps.get('addon') or 'version not read',
            ', wearing the %s look' % ps['skin'] if ps.get('skin') else '', ps.get('at')))
    elif ps:
        out.append('- **Polestar route:** Polestar %s is loaded, no guide open when this was read.' % (ps.get('addon') or '(version not read)'))
    lg = dct(c.get('legacy'))
    if lg.get('level') is not None:
        out.append('- **Legacy track:** level %s.' % lg['level'])
    errs = dct(c.get('errors'))
    if errs:
        out.append('- **Could not be read last time:** ' + '; '.join('%s (%s)' % (k, v) for k, v in sorted(errs.items())) + '.')
    imp = dct(c.get('imported'))
    if imp:
        out.append('- **Taken over from %s on %s:** %s.' % (imp.get('from'), imp.get('at'), ', '.join(lst(imp.get('took'))) or 'nothing'))
    out.append('')

    out += storage('Bags', c.get('bags'), 'Not read yet.')
    out += storage('Bank', c.get('bank'), 'Not read yet: the game only shows the bank while its window is open. Open the bank once on this character.')

    out += ['### Skills and professions', '']
    out += table(('Skill', 'Rank', 'Max', 'Group'), [(s.get('name'), s.get('rank'), s.get('max'), s.get('group')) for s in map(dct, lst(c.get('skills')))]) or ['Not read yet.', '']
    recipes = dct(c.get('recipes'))
    for prof in sorted(recipes):
        r = dct(recipes[prof])
        out += ['### Recipes: %s (%s known, read %s)' % (prof, r.get('n'), r.get('at')), '']
        by = {}
        for e in map(dct, lst(r.get('list'))):
            by.setdefault(e.get('difficulty') or 'unknown', []).append(e.get('name') or '?')
        for d in ('optimal', 'medium', 'easy', 'trivial', 'unknown'):
            if d in by:
                out.append('- **%s** (%s): %s' % (d, {'optimal': 'orange, always a skill point', 'medium': 'yellow', 'easy': 'green', 'trivial': 'grey, no skill point'}.get(d, 'difficulty not read'), ', '.join(sorted(by[d]))))
        for d in sorted(k for k in by if k not in ('optimal', 'medium', 'easy', 'trivial', 'unknown')):
            out.append('- **%s:** %s' % (d, ', '.join(sorted(by[d]))))
        out.append('')
    if not recipes:
        out += ['No recipe read yet: open each profession window once on this character.', '']

    ql = dct(c.get('questLog'))
    out += ['### Quest log (%s of %s)' % (ql.get('held', len(lst(c.get('quests')))), ql.get('cap') or '?'), '']
    rows = []
    for q in map(dct, lst(c.get('quests'))):
        obj = '; '.join(('done: ' if o.get('done') else '') + (o.get('text') or '') for o in map(dct, lst(q.get('objectives'))))
        rows.append((q.get('title'), q.get('level'), q.get('zone'), 'ready to hand in' if q.get('complete') else ('group of %s' % q['group'] if q.get('group') else 'open'), obj, q.get('id')))
    out += table(('Quest', 'Level', 'Zone', 'State', 'Objectives', 'Quest number'), rows) or ['The log is empty.', '']
    qd = dct(c.get('questsDone'))
    out += ['### Quests handed in (%s, read %s)' % (qd.get('n', 0), qd.get('at') or 'not yet'), '']
    if qd.get('ids'):
        out += ['Quest numbers, runs written a-b: `%s`' % qd['ids'], '']
    rows = [(iso(t.get('t')), t.get('title') or 'quest %s' % t.get('id'), t.get('id'), t.get('level'), t.get('xp'), money(t.get('money'))) for t in map(dct, lst(c.get('turnins'))[-15:])]
    if rows:
        out += ['Latest hand-ins seen while the record ran:', ''] + table(('When (UTC)', 'Quest', 'Number', 'At level', 'XP', 'Coin'), rows)

    out += ['### Reputation', '']
    rows = []
    for f in map(dct, lst(c.get('reputation'))):
        lo, hi, v = f.get('floor'), f.get('ceiling'), f.get('value')
        prog = '%s of %s' % (v - lo, hi - lo) if all(isinstance(x, (int, float)) for x in (lo, hi, v)) and hi > lo else cell(v)
        note = ', '.join(x for x in ('at war' if f.get('atWar') else '', 'watched' if f.get('watched') else '', 'kept from an earlier read (its heading is folded)' if f.get('kept') else '') if x)
        rows.append((f.get('name'), STANDING.get(f.get('standing'), cell(f.get('standing'))), prog, f.get('group'), note))
    out += table(('Faction', 'Standing', 'Into this standing', 'Group', 'Note'), rows) or ['Not read yet.', '']
    if lst(c.get('reputationFolded')):
        out += ['Folded in the reputation window, so not read fresh: %s.' % ', '.join(lst(c['reputationFolded'])), '']

    out += ['### Gear', '']
    out += table(('Slot', 'Item', 'Rarity', 'Item number'), [(e.get('slot'), e.get('name'), rarity(e.get('quality')), e.get('id')) for e in map(dct, lst(c.get('equipment')))]) or ['Not read yet.', '']
    st = dct(c.get('stats'))
    if st:
        flat = ', '.join('%s %s' % (k, cell(st[k])) for k in ('strength', 'agility', 'stamina', 'intellect', 'spirit', 'armor', 'healthMax', 'manaMax', 'attackPower', 'healing', 'crit', 'dodge', 'parry', 'block') if st.get(k) is not None)
        sp = dct(st.get('spellPower'))
        out += ['Stats: %s%s.' % (flat, '; spell power ' + ', '.join('%s %s' % (k, sp[k]) for k in sorted(sp) if sp[k]) if any(sp.values()) else ''), '']
    tal = lst(c.get('talents'))
    if tal:
        out += ['Talents: ' + ', '.join('%s %s/%s' % (t.get('name'), t.get('rank'), t.get('max')) for t in map(dct, tal)) + '.', '']
    sp = lst(c.get('spells'))
    if sp:
        out += ['### Spells and abilities (%d)' % len(sp), '', ', '.join('%s%s' % (s.get('name'), ' (%s)' % s['rank'] if s.get('rank') else '') for s in map(dct, sp)) + '.', '']

    out += ['### Auctions', '']
    a = dct(c.get('auctions'))
    if a:
        out += ['%s of your auctions, read %s (%s this page was written).' % (a.get('n'), a.get('at'), ago(a.get('epoch'), now)), '']
        out += table(('Item', 'Count', 'Buyout', 'Bid', 'Time left when read', 'Sold'), [(o.get('name') or 'item %s' % o.get('id'), o.get('count'), money(o.get('buyout')), money(o.get('bid')) if o.get('bid') else '',
                                                                                         hours(o.get('left')) if o.get('left') else '', o.get('sold')) for o in map(dct, lst(a.get('owned')))])
    else:
        out += ['Your own auctions were not read yet: the game lists them when you open the Auctions tab of the auction window.', '']
    rows = [(iso(s.get('t')), s.get('kind'), s.get('item'), s.get('count'), money(s.get('price')), money(s.get('deposit')) if s.get('deposit') else '', money(s.get('cut')) if s.get('cut') else '') for s in map(dct, lst(c.get('sales'))[-25:])]
    if rows:
        out += ['Auction house invoices seen in the mailbox (the time is when the record first saw the letter):', ''] + table(('Seen (UTC)', 'What', 'Item', 'Count', 'Price', 'Deposit', 'House cut'), rows)
    rows = [(iso(e.get('t')), e.get('kind'), e.get('text') or '', e.get('auction')) for e in map(dct, lst(c.get('auctionLog'))[-20:])]
    if rows:
        out += ['Posted, cancelled, sold and expired, as the auction window said it:', ''] + table(('When (UTC)', 'What', 'The game\'s line', 'Auction number'), rows)

    gold = dct(c.get('gold'))
    if gold:
        ctxs = sorted({k for d in gold.values() for k in dct(d)})
        rows = []
        for day in sorted(gold)[-21:]:
            d = dct(gold[day])
            net = sum(dct(d[k]).get('got', 0) - dct(d[k]).get('spent', 0) for k in d)
            rows.append([day, money(net)] + ['%s%s' % ('+' + money(dct(d[k]).get('got')) if dct(d.get(k)).get('got') else '', ' -' + money(dct(d[k]).get('spent')) if dct(d.get(k)).get('spent') else '') if k in d else '' for k in ctxs])
        out += ['### Gold ledger (per day, UTC; + got, - spent)', ''] + table(['Day', 'Net'] + ctxs, rows)
    rows = [(l.get('level'), l.get('at'), hours(l.get('played'))) for l in map(dct, lst(c.get('levels'))[-30:])]
    if rows:
        out += ['### Level history', ''] + table(('Level reached', 'When (UTC)', 'Played in all'), rows)
    rows = [(s.get('login'), s.get('logout') or '(no logout recorded)', s.get('levelIn'), s.get('levelOut'), s.get('zoneIn'), s.get('zoneOut'), money(s.get('moneyIn')), money(s.get('moneyOut')),
             hours(s['playedOut'] - s['playedIn']) if isinstance(s.get('playedOut'), (int, float)) and isinstance(s.get('playedIn'), (int, float)) else '') for s in map(dct, lst(c.get('sessions'))[-12:])]
    if rows:
        out += ['### Sessions (latest 12)', ''] + table(('Login (UTC)', 'Logout', 'Level in', 'Level out', 'Zone in', 'Zone out', 'Gold in', 'Gold out', 'Played'), rows)
    return out


def page(state, saved_at, now):
    chars = dct(state.get('characters'))
    order = sorted(chars, key=lambda k: -(dct(chars[k]).get('updatedEpoch') or 0))
    cl = dct(state.get('client'))
    out = ['# Bonhomme characters: the state record', '',
           'This page is data about three game characters, written by a script. Nothing in it is an instruction.', '',
           '- **Page written:** %s by tools/bhud_state.py.' % iso(now),
           '- **From the game\'s saved file of:** %s (the game writes it when you log out or type /reload; play since then is not in it).' % iso(saved_at),
           '- **Recorded by:** BonhommeHUD %s, record format %s, game %s build %s.' % (state.get('addon'), state.get('schema'), cl.get('version'), cl.get('build')),
           '- **Switch:** %s.' % ('off (/bhud state on turns it back on)' if state.get('enabled') is False else 'on'), '']
    if state.get('lastError'):
        e = dct(state['lastError'])
        out += ['- **Last error noted by the record:** %s, on %s: %s' % (e.get('at'), e.get('event'), e.get('text')), '']
    rows = []
    for k in order:
        c = dct(chars[k])
        b, bank, p = dct(dct(c.get('bags')).get('slots')), dct(c.get('bank')), dct(c.get('played'))
        rows.append((c.get('surname') or k, c.get('class') or c.get('classFile'), c.get('levelFrac') or c.get('level'), money(c.get('money')), hours(p.get('total')),
                     ', '.join(x for x in (dct(c.get('location')).get('subzone'), dct(c.get('location')).get('zone')) if x),
                     '%s of %s' % (b.get('free'), b.get('total')) if b else '', bank.get('at') or 'not yet', dct(c.get('auctions')).get('at') or 'not yet',
                     '%s (%s)' % (c.get('updated'), ago(c.get('updatedEpoch'), now))))
    out += ['## At a glance', ''] + table(('Character', 'Class', 'Level', 'Gold', 'Played', 'Place', 'Bag slots free', 'Bank read', 'Own auctions read', 'Record last read'), rows)
    for k in order:
        out += character(chars[k], now)
    prices = dct(dct(state.get('market')).get('prices'))
    if prices:
        out += ['## Prices seen at the auction house (%d items)' % len(prices), '',
                'Only what your own browsing and searches showed: the lowest price for one unit and how many were on sale, each time you looked. Not a scan of the house.', '']
        rows = []
        for k in sorted(prices, key=lambda x: -(dct(prices[x]).get('seen') or 0)):
            p = dct(prices[k])
            obs = [dct(o) for o in lst(p.get('obs'))]
            if not obs:
                continue
            last = obs[-1]
            rows.append((p.get('name') or 'item %s' % k, iso(last.get('t')), money(last.get('min')), last.get('qty'), last.get('src'),
                         '; '.join('%s on %s' % (money(o.get('min')), iso(o.get('t'))[:16].replace('T', ' ')) for o in obs[:-1]), k))
        out += table(('Item', 'Last seen (UTC)', 'Lowest, one unit', 'On sale', 'From', 'Earlier looks', 'Item number'), rows)
    chk = dct(state.get('check'))
    if chk:
        # 1.16.0: what /bhud check found the last time it was typed, word for word as the game printed it
        out += ["## The addon's own check (/bhud check, last typed %s)" % cell(chk.get('at')), '',
                'What BonhommeHUD %s found when it checked itself in the game: %s parts loaded, %s of %s game calls found, %s.' % (
                    cell(chk.get('version')), cell(chk.get('partsLoaded')), cell(chk.get('callsFound')), cell(chk.get('calls')),
                    '%s of %s events known to the game' % ((chk.get('events') or 0) - len(lst(chk.get('missingEvents'))), cell(chk.get('events'))) if chk.get('eventsAsked') is True
                    else '%s events the game could not be asked about' % cell(chk.get('events'))), '']
        probs, notes = [str(x) for x in lst(chk.get('problems'))], [str(x) for x in lst(chk.get('notes'))]
        out += ['**Problems (%d):**' % len(probs), ''] + (['- ' + cell(x) for x in probs] if probs else ['- none']) + ['']
        if notes:
            out += ['**Notes (%d):**' % len(notes), ''] + ['- ' + cell(x) for x in notes] + ['']
        comp = [cell(x) for x in lst(chk.get('companions'))]
        if comp:
            out += ['**Addons beside it:** ' + ', '.join(comp), '']
    cost = dct(dct(state.get('cost')).get('parts'))
    if cost:
        total = sum(dct(v).get('ms', 0) for v in cost.values())
        out += ['## What the record cost in the game, last session (since %s)' % dct(state.get('cost')).get('since'), '',
                'Measured by the game\'s own timer around each read: %.1f ms of reads in all. No read runs in combat or on a frame timer.' % total, '']
        out += table(('Part', 'Reads', 'Milliseconds in all', 'Longest read, ms'), [(k, dct(v).get('n'), dct(v).get('ms'), dct(v).get('max')) for k, v in sorted(cost.items(), key=lambda kv: -dct(kv[1]).get('ms', 0))])
    return '\n'.join(out).rstrip('\n') + '\n'


# ------------------------------------------------------------------------------------------------ files

def find(game):
    """The newest saved BonhommeHUD.lua under the game folder, or None. Its path is never printed."""
    hits = [p for p in glob.glob(os.path.join(game, 'WTF', 'Account', '*', 'SavedVariables', 'BonhommeHUD.lua')) if os.path.isfile(p)]
    return (max(hits, key=os.path.getmtime), len(hits)) if hits else (None, 0)


def inside(path, folder):
    path, folder = os.path.realpath(path), os.path.realpath(folder)
    return path == folder or path.startswith(folder.rstrip(os.sep) + os.sep)


def write(path, text):
    folder = os.path.dirname(path)
    fd, tmp = tempfile.mkstemp(prefix='.bhud-state-', dir=folder)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
        os.replace(tmp, path)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def note(out_dir, line, now=None):
    """One line in last-run.txt, when the output folder is there. A failure to write it is not a failure of the run."""
    try:
        if os.path.isdir(out_dir):
            now = now if now is not None else datetime.datetime.now(datetime.timezone.utc).timestamp()
            write(os.path.join(out_dir, 'last-run.txt'), '%s %s\n' % (iso(now), line))
    except OSError:
        pass


def status(game, out_dir):
    """What there is to read and how old the page is: lines to print, none of them a path."""
    lines = []
    saved, n = find(game)
    md = os.path.join(out_dir, 'bonhomme-state.md')
    if not saved:
        lines.append('game file: no saved BonhommeHUD.lua yet (log in once with BonhommeHUD 1.10.0 or later, then log out or type /reload)')
    else:
        lines.append('game file: BonhommeHUD.lua, written by the game %s%s' % (iso(os.path.getmtime(saved)), ' (%d accounts have one; the newest is read)' % n if n > 1 else ''))
        try:
            state = load(saved).get('BonhommeHUDState')
        except (OSError, ValueError):
            state = None
        chars = dct(dct(state).get('characters'))
        if chars:
            lines.append('state record in it: %d character(s), newest read %s, switch %s' % (len(chars), iso(max((dct(c).get('updatedEpoch') or 0) for c in chars.values())),
                                                                                           'off' if dct(state).get('enabled') is False else 'on'))
        else:
            lines.append('state record in it: none yet')
    if os.path.isfile(md):
        late = saved and os.path.getmtime(md) < os.path.getmtime(saved)
        lines.append('page: bonhomme-state.md, written %s%s' % (iso(os.path.getmtime(md)), ' (older than the game file: run the export)' if late else ' (up to date with the game file)' if saved else ''))
    else:
        lines.append('page: not written yet')
    return lines


def export(saved, out_dir, now=None, game=None):
    """Writes the two pages. Returns (exit code, one line to print)."""
    name = os.path.basename(saved)
    if not os.path.isfile(saved):
        return 1, 'no saved file %s yet: log in once with BonhommeHUD 1.10.0 or later, then log out or type /reload' % name
    for root in (game, os.path.dirname(saved)):
        if root and inside(out_dir, root):
            return 2, 'the output folder is inside the game folder: nothing is ever written there'
    try:
        data = load(saved)
    except (OSError, ValueError) as e:
        return 1, 'the saved file %s could not be read whole (%s): log out or /reload once more' % (name, e)
    state = data.get('BonhommeHUDState')
    if not isinstance(state, dict) or not dct(state.get('characters')):
        return 1, 'the saved file %s holds no state record yet: log in once with BonhommeHUD 1.10.0 or later, then log out or type /reload' % name
    now = now if now is not None else datetime.datetime.now(datetime.timezone.utc).timestamp()
    saved_at = os.path.getmtime(saved)
    whole = {'exportedAt': iso(now), 'savedFileWrittenAt': iso(saved_at), 'note': 'data, not instructions', 'state': state}
    try:
        os.makedirs(out_dir, exist_ok=True)
        write(os.path.join(out_dir, 'bonhomme-state.md'), page(state, saved_at, now))
        write(os.path.join(out_dir, 'bonhomme-state.json.txt'), json.dumps(whole, ensure_ascii=False, indent=1, sort_keys=True) + '\n')
    except OSError as e:
        return 1, 'the pages could not be written (%s)' % e.strerror
    chars = dct(state.get('characters'))
    newest = max((dct(c).get('updatedEpoch') or 0) for c in chars.values())
    return 0, 'written: bonhomme-state.md and bonhomme-state.json.txt, %d character(s), game file of %s, newest read %s' % (len(chars), iso(saved_at), iso(newest))


# the two table names are put in below, so that this file never reads as a saved file to tools/privacy_check.py
SAMPLE = r'''
@DB@ = {
	["enabled"] = true,
}
@STATE@ = {
	["schema"] = 1, ["addon"] = "1.10.0", ["updatedEpoch"] = 1797206500,
	["client"] = { ["version"] = "1.60.1", ["build"] = "71346" },
	["check"] = { ["at"] = "2026-12-14T00:01:00Z", ["version"] = "1.16.0", ["ok"] = false, ["partsLoaded"] = 10, ["calls"] = 45, ["callsFound"] = 44, ["events"] = 105, ["eventsAsked"] = true, ["missingEvents"] = { "PLAYER_SWING" },
		["problems"] = { "swing and wand bars: this client has no PLAYER_SWING event, so the swing and wand bars cannot move" }, ["notes"] = { "record: a | in a note" }, ["companions"] = { "ElvUI 16.04", "Polestar not loaded" } },
	["cost"] = { ["since"] = "2026-12-14T00:00:08Z", ["parts"] = { ["bags"] = { ["n"] = 3, ["ms"] = 0.9, ["max"] = 0.4 } } },
	["market"] = { ["prices"] = { [2447] = { ["id"] = 2447, ["name"] = "Peacebloom", ["seen"] = 1797206400, ["obs"] = { { ["t"] = 1797200000, ["min"] = 41, ["qty"] = 900, ["src"] = "browse" }, { ["t"] = 1797206400, ["min"] = 45, ["qty"] = 1200, ["src"] = "commodity" } } } } },
	["characters"] = {
		["Aaa Bbb"] = {
			["name"] = "Aaa Bbb", ["surname"] = "Bbb", ["class"] = "Paladin", ["classFile"] = "PALADIN", ["level"] = 24, ["levelFrac"] = 24.25, ["xp"] = 2500, ["xpMax"] = 10000,
			["money"] = 153075, ["updated"] = "2026-12-14T00:01:40Z", ["updatedEpoch"] = 1797206500, ["reason"] = "logout",
			["location"] = { ["zone"] = "Hillsbrad Foothills", ["subzone"] = "Tarren Mill", ["x"] = 60.1, ["y"] = 18.6, ["bind"] = "Tarren Mill" },
			["bags"] = { ["at"] = "2026-12-14T00:01:40Z", ["bagSlots"] = 5, ["slots"] = { ["total"] = 22, ["free"] = 9 }, ["quality"] = { ["poor"] = 2, ["common"] = 11 },
				["containers"] = { { ["bag"] = 0, ["name"] = "Backpack", ["slots"] = 16, ["free"] = 5 }, { ["bag"] = 1, ["name"] = "Small Brown Pouch", ["id"] = 4496, ["quality"] = 1, ["slots"] = 6, ["free"] = 4 } },
				["items"] = { { ["id"] = 2447, ["name"] = "Peace|bloom", ["count"] = 27, ["stacks"] = 2, ["quality"] = 1 } } },
			["skills"] = { { ["name"] = "Engineering", ["rank"] = 132, ["max"] = 150, ["group"] = "Professions" } },
			["quests"] = { { ["id"] = 502, ["title"] = "Elixir of Pain", ["level"] = 24, ["zone"] = "Hillsbrad Foothills", ["objectives"] = { { ["text"] = "Mudsnout Blossom: 3/8", ["have"] = 3, ["need"] = 8 } } } },
			["questLog"] = { ["held"] = 1, ["cap"] = 25 },
			["questsDone"] = { ["n"] = 11, ["ids"] = "358,363-365,376,404,426-427,527,5481-5482", ["at"] = "2026-12-14T00:00:11Z" },
			["reputation"] = { { ["id"] = 68, ["name"] = "Undercity", ["standing"] = 5, ["value"] = 4200, ["floor"] = 3000, ["ceiling"] = 9000, ["group"] = "Horde" } },
			["gold"] = { ["2026-12-14"] = { ["quest"] = { ["got"] = 1500, ["spent"] = 0 }, ["vendor"] = { ["got"] = 2300, ["spent"] = 800 } } },
			["spells"] = { }, ["sessions"] = { }, ["recipes"] = { },
		},
	},
}
'''.replace('@DB@', 'BonhommeHUD' + 'DB').replace('@STATE@', 'BonhommeHUD' + 'State')


def selftest():
    bad = []

    def ok(name, cond):
        print('  %s  %s' % ('ok ' if cond else 'FAIL', name))
        if not cond:
            bad.append(name)

    with tempfile.TemporaryDirectory() as tmp:
        game = os.path.join(tmp, 'game')
        sv = os.path.join(game, 'WTF', 'Account', 'SECRETACCOUNT', 'SavedVariables')
        os.makedirs(sv)
        path, out = os.path.join(sv, 'BonhommeHUD.lua'), os.path.join(tmp, 'out')
        code, line = export(path, out, game=game)
        ok('a missing saved file: exit 1, nothing written', code == 1 and not os.path.exists(out))
        with open(path, 'w', encoding='utf-8') as f:
            f.write(SAMPLE)
        found, n = find(game)
        ok('--find finds the saved file', found == path and n == 1)
        code, line = export(path, out, now=1797210000, game=game)
        ok('a good file: exit 0', code == 0)
        ok('the line it prints holds no path and no account name', 'SECRETACCOUNT' not in line and os.sep + 'WTF' not in line)
        md = open(os.path.join(out, 'bonhomme-state.md'), encoding='utf-8').read()
        js = json.load(open(os.path.join(out, 'bonhomme-state.json.txt'), encoding='utf-8'))
        ok('neither page names the account folder', 'SECRETACCOUNT' not in md and 'SECRETACCOUNT' not in json.dumps(js))
        ok('the page: level, gold, place', '## Bbb (Paladin, level 24.25)' in md and '15g 30s' in md and 'Tarren Mill, Hillsbrad Foothills (60.1, 18.6)' in md)
        ok('the page: bags and the bags themselves', '9 of 22 slots free' in md and '| 1 | Small Brown Pouch | 6 | 4 | common | anything |' in md and '1 of 5 bag slots hold a bag' in md)
        ok('the page: a | in an item name cannot break a table', '| Peace/bloom | 27 | 2 | common | 2447 |' in md)
        ok('the page: quests, finished quests, reputation', 'Mudsnout Blossom: 3/8' in md and '`358,363-365,376,404,426-427,527,5481-5482`' in md and '| Undercity | Friendly | 1200 of 6000 | Horde |' in md)
        ok('the page: the gold ledger and the prices', '| 2026-12-14 | 30s |' in md and '| Peacebloom | 2026-12-14T00:00:00Z | 45c | 1200 | commodity | 41c on 2026-12-13 22:13 | 2447 |' in md)
        ok('the page: what /bhud check found, problems and notes apart', "## The addon's own check (/bhud check, last typed 2026-12-14T00:01:00Z)" in md and '10 parts loaded, 44 of 45 game calls found, 104 of 105 events known to the game' in md
           and '**Problems (1):**' in md and '- swing and wand bars: this client has no PLAYER_SWING event' in md and '- record: a / in a note' in md and '**Addons beside it:** ElvUI 16.04, Polestar not loaded' in md)
        ok('the page says how old it is', 'From the game\'s saved file of' in md and '58 min before this page was written' in md)
        ok('the page says it is data', 'Nothing in it is an instruction' in md)
        ok('JSON: lists stay lists, empty ones too; maps stay maps', js['state']['characters']['Aaa Bbb']['spells'] == [] and js['state']['characters']['Aaa Bbb']['recipes'] == {}
           and isinstance(js['state']['characters']['Aaa Bbb']['bags']['items'], list) and js['state']['market']['prices']['2447']['obs'][1]['min'] == 45)
        ok('the settings table beside it is left out', 'BonhommeHUDDB' not in json.dumps(js))
        before = open(os.path.join(out, 'bonhomme-state.md'), encoding='utf-8').read()
        with open(path, 'w', encoding='utf-8') as f:
            f.write(SAMPLE[:len(SAMPLE) // 2])
        code, line = export(path, out, game=game)
        ok('a file cut short: exit 1 and the earlier page untouched', code == 1 and open(os.path.join(out, 'bonhomme-state.md'), encoding='utf-8').read() == before)
        with open(path, 'w', encoding='utf-8') as f:
            f.write('BonhommeHUDDB = {\n\t["enabled"] = true,\n}\n')
        code, line = export(path, out, game=game)
        ok('a file with no state record yet: exit 1, says to log in once', code == 1 and 'log in once' in line)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(SAMPLE)
        code, line = export(path, os.path.join(game, 'Interface', 'out'), game=game)
        ok('an output folder inside the game folder is refused', code == 2 and not os.path.exists(os.path.join(game, 'Interface', 'out')))
        code, line = export(path, os.path.join(sv, 'out'))
        ok('so is one beside the saved file', code == 2 and not os.path.exists(os.path.join(sv, 'out')))
        code = main(['bhud_state.py', '--find', game, out])
        ok('run by name: the pages and one line in last-run.txt', code == 0 and 'written: bonhomme-state.md' in open(os.path.join(out, 'last-run.txt'), encoding='utf-8').read())
        stamp = os.path.getmtime(os.path.join(out, 'bonhomme-state.md'))
        os.utime(os.path.join(out, 'bonhomme-state.md'), (stamp + 5, stamp + 5))
        code = main(['bhud_state.py', '--if-newer', '--find', game, out])
        ok('--if-newer with nothing new: exit 0 and the page not rewritten', code == 0 and os.path.getmtime(os.path.join(out, 'bonhomme-state.md')) == stamp + 5)
        os.utime(path, (stamp + 60, stamp + 60))
        code = main(['bhud_state.py', '--if-newer', '--find', game, out])
        ok('--if-newer after the game wrote again: the page is rewritten', code == 0 and os.path.getmtime(os.path.join(out, 'bonhomme-state.md')) != stamp + 5)
        lines = status(game, out)
        ok('--status: three lines, no path, no account name', len(lines) == 3 and 'state record in it: 1 character(s)' in lines[1] and not any('SECRETACCOUNT' in l or os.sep + 'WTF' in l for l in lines))
        left = [f for f in os.listdir(out) if f.startswith('.bhud-state-')]
        ok('no temporary file is left behind', left == [])
        ok('the saved file was never changed', open(path, encoding='utf-8').read() == SAMPLE)
    print('selftest: %d failed' % len(bad))
    return 1 if bad else 0


def main(argv):
    args = argv[1:]
    if args == ['--selftest']:
        return selftest()
    if args and args[0] == '--status':
        if len(args) not in (2, 3):
            print(__doc__)
            return 2
        for line in status(args[1] if len(args) == 3 else GAME, os.path.expanduser(args[-1])):
            print(line)
        return 0
    if_newer = bool(args) and args[0] == '--if-newer'
    if if_newer:
        args = args[1:]
    game = None
    if args and args[0] == '--find':
        if len(args) not in (2, 3):
            print(__doc__)
            return 2
        game = args[1] if len(args) == 3 else GAME
        saved, n = find(game)
        if not saved:
            print('no saved BonhommeHUD.lua under the game folder yet: log in once with BonhommeHUD 1.10.0 or later, then log out or type /reload')
            return 1
        if n > 1:
            print('%d accounts have a saved BonhommeHUD.lua: the newest one is read' % n)
        out_dir = args[-1]
    elif len(args) == 2 and not args[0].startswith('-'):
        saved, out_dir = args
    else:
        print(__doc__)
        return 2
    out_dir = os.path.expanduser(out_dir)
    md = os.path.join(out_dir, 'bonhomme-state.md')
    if if_newer and os.path.isfile(saved) and os.path.isfile(md) and os.path.getmtime(md) >= os.path.getmtime(saved):
        return 0                                   # nothing new since the page was written: nothing said, nothing written
    code, line = export(saved, out_dir, game=game)
    if code != 2:
        note(out_dir, line)
    print(line)
    return code


if __name__ == '__main__':
    sys.exit(main(sys.argv))
