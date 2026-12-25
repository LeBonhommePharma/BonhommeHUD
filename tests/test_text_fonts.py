"""The three font files of the combat text (addons/BonhommeHUD/fonts): the number, the thin black line round it, the coloured outline round
that. Each number is drawn three times, once with each, at the same place, size and spacing, so the outline can only stay with its number
if the three files agree on where every letter stands. Read here straight from the files, with nothing installed.

Until 1.40.0 a letter had its whole outline inside its own width, for fear that the game would push it aside. It does not: on LP's own
screenshots the next letter starts at the whole pixels of this one's width and one more, whatever its shape (tools/text_fonts.py says how
that was read). So the outlines of two letters may lie over each other, and what is checked here is that they do so by little and alike.

usage: python3 tests/test_text_fonts.py"""
import pathlib
import re
import struct
import sys

ADDON = pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD'
FONTS = ADDON / 'fonts'
SIZE = 2000  # the height of the letters in units of the files; every size below is in parts of it. The em is higher: it has the outline in it too
fails = 0


def check(what, got, want=True):
    global fails
    ok = got == want
    fails += not ok
    print(('ok   ' if ok else 'FAIL ') + what + ('' if ok else ': got %r, want %r' % (got, want)))


def shape(b):
    """the closed lines of a letter, each as points on its curves: a point the file has beside a curve only bends it"""
    n = struct.unpack('>h', b[:2])[0]
    assert n >= 0, 'made of other letters'
    ends = struct.unpack('>%dH' % n, b[10:10 + 2 * n])
    p = 12 + 2 * n + struct.unpack('>H', b[10 + 2 * n:12 + 2 * n])[0]
    flags = []
    while len(flags) < ends[-1] + 1:
        f = b[p]
        p += 1
        flags.append(f)
        if f & 8:
            flags += [f] * b[p]
            p += 1
    cols = []
    for short, same in ((2, 16), (4, 32)):
        at, col = 0, []
        for f in flags:
            if f & short:
                at += b[p] if f & same else -b[p]
                p += 1
            elif not f & same:
                at += struct.unpack('>h', b[p:p + 2])[0]
                p += 2
            col.append(at)
        cols.append(col)
    out = []
    for a, e in zip((0,) + tuple(e + 1 for e in ends), ends):
        pts = []
        ring = list(zip(cols[0][a:e + 1], cols[1][a:e + 1], [f & 1 for f in flags[a:e + 1]]))
        for p, q in zip(ring, ring[1:] + ring[:1]):
            pts += [p] if p[2] or q[2] else [p, ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 1)]
        line = [p[:2] for p in pts if p[2]]
        for i, q in enumerate(pts):
            if not q[2]:
                p, r = pts[i - 1], pts[(i + 1) % len(pts)]
                line += [tuple((1 - t) ** 2 * p[k] + 2 * t * (1 - t) * q[k] + t * t * r[k] for k in (0, 1)) for t in (x / 32 for x in range(1, 32))]
        out.append(line)
    return out


def read(name):
    b = (FONTS / name).read_bytes()
    n = struct.unpack('>H', b[4:6])[0]
    t = {b[12 + 16 * i:16 + 16 * i].decode(): struct.unpack('>II', b[20 + 16 * i:28 + 16 * i]) for i in range(n)}
    at = lambda tag: b[t[tag][0]:t[tag][0] + t[tag][1]]
    head, hhea, maxp, os2 = at('head'), at('hhea'), at('maxp'), at('OS/2')
    glyphs, long, wide = struct.unpack('>H', maxp[4:6])[0], struct.unpack('>h', head[50:52])[0], struct.unpack('>H', hhea[34:36])[0]
    loca = struct.unpack('>%d%s' % (glyphs + 1, 'I' if long else 'H'), at('loca')[:(glyphs + 1) * (4 if long else 2)])
    if not long:
        loca = [2 * x for x in loca]
    hmtx, glyf = at('hmtx'), at('glyf')
    adv = [struct.unpack('>H', hmtx[4 * min(i, wide - 1):4 * min(i, wide - 1) + 2])[0] for i in range(glyphs)]
    lsb = [struct.unpack('>h', hmtx[4 * i + 2:4 * i + 4] if i < wide else hmtx[4 * wide + 2 * (i - wide):4 * wide + 2 * (i - wide) + 2])[0] for i in range(glyphs)]
    box = [struct.unpack('>4h', glyf[loca[i] + 2:loca[i] + 10]) if loca[i + 1] > loca[i] else None for i in range(glyphs)]
    lines = [shape(glyf[loca[i]:loca[i + 1]]) if loca[i + 1] > loca[i] else [] for i in range(glyphs)]
    cmap, chars = at('cmap'), {}
    for k in range(struct.unpack('>H', cmap[2:4])[0]):
        o = struct.unpack('>I', cmap[8 + 8 * k:12 + 8 * k])[0]
        if struct.unpack('>H', cmap[o:o + 2])[0] == 4:
            s = struct.unpack('>H', cmap[o + 6:o + 8])[0] // 2
            col = lambda j: struct.unpack('>%dH' % s, cmap[o + 14 + 2 * s * j + (2 if j else 0):o + 14 + 2 * s * j + (2 if j else 0) + 2 * s])
            ends, starts, deltas, offs = (col(j) for j in range(4))
            for i in range(s):
                for c in range(starts[i], ends[i] + 1):
                    if c == 0xFFFF:
                        continue
                    if offs[i] == 0:
                        g = (c + deltas[i]) & 0xFFFF
                    else:
                        p = o + 16 + 6 * s + 2 * i + offs[i] + 2 * (c - starts[i])
                        g = struct.unpack('>H', cmap[p:p + 2])[0]
                    if g:
                        chars[c] = g
    # the box of what is seen: without the line of no height that only holds a place
    seen = [None if not c else (min(p[0] for k in c for p in k), min(p[1] for k in c for p in k), max(p[0] for k in c for p in k), max(p[1] for k in c for p in k)) for c in ([k for k in x if len({p[1] for p in k}) > 1] for x in lines)]
    return {'seen': seen, 'em': struct.unpack('>H', head[18:20])[0], 'tall': (hhea[4:10], os2[68:78]), 'adv': adv, 'lsb': lsb, 'box': box, 'lines': lines, 'chars': chars, 'tables': set(t),
            'hints': (t.get('fpgm', (0, 0))[1], t.get('prep', (0, 0))[1]), 'size': len(b), 'bytes': b}


num, line, edge = (read(n) for n in ('Number.ttf', 'Line.ttf', 'Edge.ttf'))
em = num['em']
check('the three have the same letters', num['chars'] == line['chars'] == edge['chars'])
check('every letter is as wide in all three, so nothing drifts apart along a number', num['adv'] == line['adv'] == edge['adv'])
check('the same height, so they stand on one line', num['em'] == line['em'] == edge['em'] and num['tall'] == line['tall'] == edge['tall'])
check('digits, signs and every letter of a western name', [chr(c) for c in list(range(32, 127)) + list(range(0xA0, 0x100)) + [0x2019, 0x202F] if c not in num['chars'] and c != 0xAD], [])
FIRM = [c for c in range(33, 0xDF) if not 97 <= c <= 122 and not 127 <= c <= 0xA0 and c != 0xAD]
out = lambda f, c: max(-f['box'][f['chars'][c]][0], f['box'][f['chars'][c]][2] - f['adv'][f['chars'][c]]) / SIZE          # how far a letter reaches out of its width
most = max((round(out(f, c), 3), chr(c)) for f in (num, line, edge) for c in FIRM if f['box'][f['chars'][c]])
check('a digit, a sign or a capital reaches out of its own width by its outline alone, and by no more than 0.105 of its height (%s: %.3f)' % most[::-1], 0.05 < most[0] <= 0.105)
check('what a line starts with (a sign, a bracket) reaches out on the left in none of the three', [c for f in (num, line, edge) for c in '-+(' if f['box'][f['chars'][ord(c)]][0] < 0], [])
# the game makes a text as wide as the shape of its last letter reaches: were that not the same in all three, a number that hangs by its
# right side or its middle would stand beside its own outline
ends = lambda f: {c: (f['box'][g][0], f['box'][g][2]) for c, g in f['chars'].items() if f['box'][g]}
check('every letter reaches as far left and as far right in all three files, so the three texts are as wide as each other', ends(num) == ends(line) == ends(edge))
check('... and the files say so themselves: the room before each letter is where its shape starts', [chr(c) for f in (num, line, edge) for c, g in f['chars'].items() if f['box'][g] and f['lsb'][g] != f['box'][g][0]], [])
check('... by a line of no height, which draws nothing: at most one a letter, inside the letter, and none in the outline itself',
      [chr(c) for f, k in ((num, 1), (line, 1), (edge, 0)) for c, g in f['chars'].items() for flat in [[x for x in f['lines'][g] if len({p[1] for p in x}) == 1]] if len(flat) > k or f['box'][g] and not f['seen'][g] or flat and not f['seen'][g][1] <= flat[0][0][1] <= f['seen'][g][3]], [])
up, down = struct.unpack('>2h', num['tall'][0][:4])
check('no letter is higher or lower than the line it stands in: the game cuts off what is', [(chr(c), f['box'][g]) for f in (num, line, edge) for c, g in f['chars'].items() if f['box'][g] and (f['box'][g][3] > up or f['box'][g][1] < down)], [])
check('... which is exactly one em high', up - down, em)
lua = re.search(r'local TALL, WITH = ([\d.]+), ([\d.]+)', (ADDON / 'Text.lua').read_text(encoding='utf-8'))
check('Text.lua asks for our letters as much higher as their em is, so they come out at the height it wants', abs(float(lua[1]) - em / SIZE) < .001)
digit = [edge['seen'][edge['chars'][ord(c)]] for c in '0123456789']
high = max(b[3] - b[1] for b in digit) / SIZE
check('... and keeps lines as far apart as a number with its outline is high (%.2f of its height, it counts %s)' % (high, lua[2]), high <= float(lua[2]) <= high + .06)
mid = [round((b[1] + b[3]) / 2 / SIZE - (up + down) / 2 / SIZE, 3) for b in digit]
check('the middle of a digit is the middle of the line', max(abs(m) for m in mid) < .012)

wide = lambda t: sum(num['adv'][num['chars'][ord(c)]] for c in t) / SIZE
check('a number is no wider than the room it has: 4.3 times its height for five digits and a sign, 9.5 for a heal and a name of ten letters', (wide('-12,345') + .11 < 4.3, wide('+312 Healername') + .11 < 9.5), (True, True))
check('a critical hit of four digits fits the way it flies with its outline: 3.6 times its height (Text.lua: Flight)', wide('-1187') + .11 < 3.6)


def rim(a, b, chars='0123456789+-,.()abszABSZ'):
    out = []
    for c in chars:
        p, q = a['seen'][a['chars'][ord(c)]], b['seen'][b['chars'][ord(c)]]
        out += [(p[0] - q[0]) / SIZE, (p[1] - q[1]) / SIZE, (q[2] - p[2]) / SIZE, (q[3] - p[3]) / SIZE]
    return min(out), max(out)


for what, f, want in (('the black line', line, .095), ('the outline', edge, .21)):          # .045 and .11 until 1.40.0
    lo, hi = rim(num, f)
    check('%s is as thick on every side of every letter (%.3f of the height)' % (what, want), abs(lo - want) < .005 and abs(hi - want) < .005)
check('no spacing table and no letter pairs: nothing a client may apply to one of the three and not to another', [f['tables'] & {'GPOS', 'GSUB', 'kern', 'hdmx', 'VDMX', 'LTSH', 'fvar'} for f in (num, line, edge)], [set()] * 3)
check('nothing for the game to fit to pixels in one and not in another (a prep of its own keeps automatic hinting off)', [f['hints'][0] == 0 and f['hints'][1] > 7 for f in (num, line, edge)], [True] * 3)
check('small: under 90 KB each', max(f['size'] for f in (num, line, edge)) < 90000)
words = (FONTS / 'OFL.txt').read_text(encoding='utf-8')
check('their licence is with them, and names whose letters they are', 'SIL OPEN FONT LICENSE' in words.upper() and 'Manrope' in words)
print('%d failed' % fails)
sys.exit(1 if fails else 0)
