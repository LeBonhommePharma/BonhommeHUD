"""The three font files of the combat text (addons/BonhommeHUD/fonts): the number, the thin black line round it, the coloured outline round
that. Each number is drawn three times, once with each, at the same place, size and spacing, so the outline can only stay with its number
if the three files agree on where every letter stands. Read here straight from the files, with nothing installed.

usage: python3 tests/test_text_fonts.py"""
import pathlib
import struct
import sys

FONTS = pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD' / 'fonts'
fails = 0


def check(what, got, want=True):
    global fails
    ok = got == want
    fails += not ok
    print(('ok   ' if ok else 'FAIL ') + what + ('' if ok else ': got %r, want %r' % (got, want)))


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
    return {'em': struct.unpack('>H', head[18:20])[0], 'tall': (hhea[4:10], os2[68:78]), 'adv': adv, 'lsb': lsb, 'box': box, 'chars': chars, 'tables': set(t),
            'hints': (t.get('fpgm', (0, 0))[1], t.get('prep', (0, 0))[1]), 'size': len(b), 'bytes': b}


num, line, edge = (read(n) for n in ('Number.ttf', 'Line.ttf', 'Edge.ttf'))
em = num['em']
check('the three have the same letters', num['chars'] == line['chars'] == edge['chars'])
check('every letter is as wide in all three, so nothing drifts apart along a number', num['adv'] == line['adv'] == edge['adv'])
check('the same height, so they stand on one line', num['em'] == line['em'] == edge['em'] and num['tall'] == line['tall'] == edge['tall'])
check('digits, signs and every letter of a western name', [chr(c) for c in list(range(32, 127)) + list(range(0xA0, 0x100)) + [0x2019, 0x202F] if c not in num['chars'] and c != 0xAD], [])
FIRM = [c for c in range(33, 0xDF) if not 97 <= c <= 122 and not 127 <= c <= 0xA0 and c != 0xAD]
inside = lambda f: [chr(c) for c in FIRM for g in [f['chars'][c]] if f['box'][g] and (f['box'][g][0] < 0 or f['box'][g][2] > f['adv'][g] or f['lsb'][g] != f['box'][g][0])]
check('no digit, sign or capital reaches out of its own width, not even with its outline: the game never has to push one aside', [inside(f) for f in (num, line, edge)], [[], [], []])

wide = lambda t: sum(num['adv'][num['chars'][ord(c)]] for c in t) / em
check('a number is no wider than the room it has: 4.3 times its height for five digits and a sign, 9.5 for a heal and a name of ten letters', (wide('-12,345') < 4.3, wide('+312 Healername') < 9.5), (True, True))


def rim(a, b, chars='0123456789+-,.()abszABSZ'):
    out = []
    for c in chars:
        p, q = a['box'][a['chars'][ord(c)]], b['box'][b['chars'][ord(c)]]
        out += [(p[0] - q[0]) / em, (p[1] - q[1]) / em, (q[2] - p[2]) / em, (q[3] - p[3]) / em]
    return min(out), max(out)


for what, f, want in (('the black line', line, .045), ('the outline', edge, .11)):
    lo, hi = rim(num, f)
    check('%s is as thick on every side of every letter (%.3f of the height)' % (what, want), abs(lo - want) < .005 and abs(hi - want) < .005)
check('no spacing table and no letter pairs: nothing a client may apply to one of the three and not to another', [f['tables'] & {'GPOS', 'GSUB', 'kern', 'hdmx', 'VDMX', 'LTSH', 'fvar'} for f in (num, line, edge)], [set()] * 3)
check('nothing for the game to fit to pixels in one and not in another (a prep of its own keeps automatic hinting off)', [f['hints'][0] == 0 and f['hints'][1] > 7 for f in (num, line, edge)], [True] * 3)
check('small: under 90 KB each', max(f['size'] for f in (num, line, edge)) < 90000)
words = (FONTS / 'OFL.txt').read_text(encoding='utf-8')
check('their licence is with them, and names whose letters they are', 'SIL OPEN FONT LICENSE' in words.upper() and 'Manrope' in words)
print('%d failed' % fails)
sys.exit(1 if fails else 0)
