"""Writes share/page.html, the page at the shared address, out of the parts in this folder: one file, no other site asked for anything.

usage: python3 share/page/make.py           writes ../page.html
       python3 share/page/make.py --check   writes nothing; says whether ../page.html is what the parts make (share/test_share.py asks this)

  head.html, body.html, slides.html, toggle.html, symbols.html, style.css, play.js    the page
  said.json     what the add-on answers in "Ask it.", copied from its own code's output, and never typed here
  places.json   where BonhommeHUD puts each bar and icon since version 1.38.0, and where the game does: worked out by tests/test_bonhommehud_around.py on its
                stand-in screen, not measured in the game. When the add-on moves them, a new copy here moves them on the page
  eyes.json     how far eyes travel over health, mana, cast bar, cooldowns and buffs once, on the same screens (in widths of the screen)
  ../../addons/BonhommeHUD/fonts/Number.ttf    the digits that land on you, as the add-on's own letters have them. When those change, make the page again
  art/          the pictures; build.py puts them next to the page. The world is a screenshot of the author's, lit for day and for night

The colours, letters, logo and the day and night switch are the site's own (/tokens.css, /assets/).
"""
import html
import json
import pathlib
import re
import struct
import sys

HERE = pathlib.Path(__file__).resolve().parent
PAGE = HERE.parent / 'page.html'
LETTERS = HERE.parent.parent / 'addons' / 'BonhommeHUD' / 'fonts' / 'Number.ttf'
SCHOOLS = {'physical': '#FF9300', 'holy': '#FFE680', 'fire': '#F5232B', 'nature': '#8FD400', 'frost': '#00A2FF', 'shadow': '#8B5CF6', 'arcane': '#FF2F92'}      # Text.lua
WEAPON = {'physical': '#FFFFFF', 'ability': '#FFFF00'}      # a plain swing and an ability of a weapon: the school is on their edge
MINT = '#45E0A8'      # every heal
GAME = {'gameSpell': ['#C94DD9', '#000000'], 'gameBlow': ['#FF1A1A', '#000000'], 'gameHeal': ['#1AFF1A', '#000000']}      # the game's own numbers
BAR = 200      # the width of your own bar in the units of style.css
AWAY = .79     # with the switch off, the game's icons and cast bar are drawn at this scale around the feet, to end above the page's own controls


def part(name):
    return (HERE / name).read_text(encoding='utf-8')


def places():
    """places.json -> the custom properties of style.css, in units from the feet"""
    screen = json.loads(part('places.json'))['screens'][0]
    (w, h), on, off, feet = screen['pixels'], screen['1.38.0'], screen['stock'], screen['feet_top_share']
    unit = BAR / (on['own_health']['width'] * w)

    def down(box, k=1):
        return (box['top'] - feet) * h * unit * k

    def tall(box, k=1):
        return box['height'] * h * unit * k

    def aside(x):
        return abs(x - .5) * w * unit
    buffs, bar = on['buffs_and_debuffs_when_full'], json.loads(part('eyes.json'))['places']['game']['cooldowns']
    found = {'y-hp': down(on['own_health']), 'h-hp': tall(on['own_health']), 'y-mp': down(on['own_mana']), 'h-mp': tall(on['own_mana']),
             'y-cast': down(on['cast_bar']), 'h-cast': tall(on['cast_bar']), 'y-swing': down(on['swing_main_hand']), 'h-swing': tall(on['swing_main_hand']),
             'x-cd': aside(on['cooldowns_large']['left']), 's-big': tall(on['cooldowns_large']), 'y-small': down(on['cooldowns_small']), 's-small': tall(on['cooldowns_small']),
             'x-buff': aside(buffs['left'] + buffs['width']), 'y-buff': down(buffs), 's-buff': tall(buffs),
             'off-big': down(off['cooldowns_large'], AWAY), 'off-s-big': tall(off['cooldowns_large'], AWAY), 'off-small': down(off['cooldowns_small'], AWAY),
             'off-s-small': tall(off['cooldowns_small'], AWAY), 'off-cast': down(off['cast_bar'], AWAY), 'off-bar': (bar['left'] + bar['width'] / 2) * 100}
    return ' '.join('--%s: %.1f;' % (k, v) for k, v in found.items())


def colours():
    """each school with half of itself as the edge; a weapon's hit with its school as the edge; and a heal with its school as the edge, as Text.lua does"""
    def half(c):
        return '#%02X%02X%02X' % tuple(int(c[i:i + 2], 16) // 2 for i in (1, 3, 5))
    all_of_them = {**{k: [c, half(c)] for k, c in SCHOOLS.items()}, **{k: [c, SCHOOLS['physical']] for k, c in WEAPON.items()}, 'heal': [MINT, SCHOOLS['holy']], 'mend': [MINT, SCHOOLS['nature']], **GAME}
    return "/* palette-check-ignore-start: the add-on's school colours (Text.lua) and the game's own two */ %s /* palette-check-ignore-end */" % json.dumps(all_of_them)


def digits(chars='-+0123456789', size=2000):
    """the add-on's own letters for a number -> {letter: [its width, its outer line, its holes]}, in thousandths of the letters' height (size: that height in the file)"""
    b = LETTERS.read_bytes()
    table = {b[i:i + 4]: struct.unpack('>II', b[i + 8:i + 16]) for i in range(12, 12 + 16 * struct.unpack('>H', b[4:6])[0], 16)}

    def take(tag, kind, at=0, n=1):
        at += table[tag][0]
        return struct.unpack('>%d%s' % (n, kind), b[at:at + n * struct.calcsize('>' + kind)])
    long, widths, sub = take(b'head', 'h', 50)[0], take(b'hhea', 'H', 34)[0], b'cmap'
    maps = [take(sub, 'I', 8 + 8 * k)[0] for k in range(take(sub, 'H', 2)[0])]
    at = next(o for o in maps if take(sub, 'H', o)[0] == 4)
    n = take(sub, 'H', at + 6)[0] // 2
    ends, starts, deltas, offs = (take(sub, 'H', at + 14 + 2 * n * j + (2 if j else 0), n) for j in range(4))

    def glyph(c):
        i = next(i for i in range(n) if ends[i] >= c)
        return (c if not offs[i] else take(sub, 'H', at + 16 + 6 * n + 2 * i + offs[i] + 2 * (c - starts[i]))[0]) + deltas[i] & 0xFFFF

    def contours(g):
        o = (take(b'loca', 'I', 4 * g)[0] if long else 2 * take(b'loca', 'H', 2 * g)[0]) + table[b'glyf'][0]
        last = struct.unpack('>%dH' % struct.unpack('>h', b[o:o + 2]), b[o + 10:o + 10 + 2 * struct.unpack('>h', b[o:o + 2])[0]])
        o += 10 + 2 * len(last)
        o += 2 + struct.unpack('>H', b[o:o + 2])[0]
        flags, both = [], []
        while len(flags) <= last[-1]:
            again = b[o + 1] if b[o] & 8 else 0
            flags += [b[o]] * (1 + again)
            o += 2 if b[o] & 8 else 1
        for short, same in ((2, 16), (4, 32)):
            v, col = 0, []
            for f in flags:
                if f & short:
                    v, o = v + (b[o] if f & same else -b[o]), o + 1
                elif not f & same:
                    v, o = v + struct.unpack('>h', b[o:o + 2])[0], o + 2
                col.append(v)
            both.append(col)
        points = [(x, y, f & 1) for x, y, f in zip(*both, flags)]
        return [c for c in (points[a:e + 1] for a, e in zip((0,) + tuple(e + 1 for e in last), last)) if len({p[1] for p in c}) > 1]      # a line of no height only holds a place

    def path(c):
        whole = []
        for p, q in zip(c, c[1:] + c[:1]):      # between two points off the line there is one on it
            whole += [p] if p[2] or q[2] else [p, ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 1)]
        k = next(i for i, p in enumerate(whole) if p[2])
        whole = whole[k:] + whole[:k + 1]
        said = ['%d %d' % (round(x * 1000 / size), round(-y * 1000 / size)) for x, y, _ in whole]      # down is up here
        out, i = 'M' + said[0], 1
        while i < len(whole):
            out, i = (out + 'L' + said[i], i + 1) if whole[i][2] else (out + 'Q' + said[i] + ' ' + said[i + 1], i + 2)
        return out + 'z'

    def area(c):
        return sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(c, c[1:] + c[:1]))
    found = {}
    for c in chars:
        g = glyph(ord(c))
        shape = contours(g)
        way = area(max(shape, key=lambda x: abs(area(x)))) > 0      # a hole goes round the other way
        found[c] = [round(take(b'hmtx', 'H', 4 * min(g, widths - 1))[0] * 1000 / size), ''.join(path(x) for x in shape if (area(x) > 0) == way), ''.join(path(x) for x in shape if (area(x) > 0) != way)]
    return found


def answer(said):
    """the first answer of "Ask it.", there before any script runs"""
    first, *_ = said
    lines = ['<p class="typed">%s</p>' % first]
    for i, line in enumerate(said[first]):
        lines.append('<p%s>%s%s</p>' % (' class="in"' if i else '', '' if i else '<b>BonhommeHUD</b>: ', html.escape(line, quote=False)))
    return ''.join(lines)


def page():
    said, sums = json.loads(part('said.json')), json.loads(part('eyes.json'))['sums']
    text = (part('head.html') + '<body>\n' + part('symbols.html') + part('body.html') + '<script>\n' + part('play.js') + '</script>\n</body>\n</html>\n')
    for mark, there in (('STYLE', part('style.css')), ('PLACES', places()), ('TOGGLE', part('toggle.html').strip()), ('ANSWER', answer(said)), ('SLIDES', part('slides.html')),
                        ('SCHOOLS', colours()), ('DIGITS', json.dumps(digits(), separators=(',', ':'))), ('FROST', SCHOOLS['frost']), ('MINT', MINT), ('SAID', json.dumps(said, indent=1)), ('NEAR', '%.1f' % sums['BonhommeHUD']), ('MID', '%.1f' % sums['ElvUI']), ('FAR', '%.1f' % sums['game'])):
        if '@@%s@@' % mark not in text:
            sys.exit('no part has a place for @@%s@@' % mark)
        text = text.replace('@@%s@@' % mark, there)
    left = re.findall(r'@@\w+@@', text)
    if left:
        sys.exit('nothing to put in the place of ' + ', '.join(left))
    return ''.join(c if ord(c) < 128 else '&#%d;' % ord(c) for c in text)


def main(argv):
    if argv[1:] == ['--check']:
        same = PAGE.read_text(encoding='ascii') == page()
        print('page.html is what the parts make' if same else 'page.html is not what the parts make: python3 share/page/make.py')
        return 0 if same else 1
    if argv[1:]:
        print(__doc__.strip())
        return 2
    PAGE.write_text(page(), encoding='ascii')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
