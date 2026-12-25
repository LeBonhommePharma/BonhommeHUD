"""Writes share/page.html, the page at the shared address, out of the parts in this folder: one file, no other site asked for anything.

usage: python3 share/page/make.py           writes ../page.html
       python3 share/page/make.py --check   writes nothing; says whether ../page.html is what the parts make (share/test_share.py asks this)

  head.html, body.html, slides.html, toggle.html, symbols.html, style.css, play.js    the page
  said.json     what the add-on answers in "Ask it.", copied from its own code's output, and never typed here
  places.json   where BonhommeHUD puts each bar and icon since version 1.38.0, and where the game does: worked out by tests/test_bonhommehud_around.py on its
                stand-in screen, not measured in the game. When the add-on moves them, a new copy here moves them on the page
  eyes.json     how far eyes travel over health, mana, cast bar, cooldowns and buffs once, on the same screens (in widths of the screen)
  art/          the pictures; build.py puts them next to the page. The world is a screenshot of the author's, lit for day and for night

The colours, letters, logo and the day and night switch are the site's own (/tokens.css, /assets/).
"""
import html
import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
PAGE = HERE.parent / 'page.html'
SCHOOLS = {'physical': '#FF9300', 'holy': '#FFE680', 'fire': '#F5232B', 'nature': '#8FD400', 'frost': '#00A2FF', 'shadow': '#8B5CF6', 'arcane': '#FF2F92'}      # Text.lua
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
    """each school with half of itself as the edge, and a heal's edge from holy, as Text.lua does"""
    def half(c):
        return '#%02X%02X%02X' % tuple(int(c[i:i + 2], 16) // 2 for i in (1, 3, 5))
    all_of_them = {**{k: [c, half(c)] for k, c in SCHOOLS.items()}, 'heal': [MINT, half(SCHOOLS['holy'])], **GAME}
    return "/* palette-check-ignore-start: the add-on's school colours (Text.lua) and the game's own two */ %s /* palette-check-ignore-end */" % json.dumps(all_of_them)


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
                        ('SCHOOLS', colours()), ('FROST', SCHOOLS['frost']), ('MINT', MINT), ('SAID', json.dumps(said, indent=1)), ('NEAR', '%.1f' % sums['BonhommeHUD']), ('MID', '%.1f' % sums['ElvUI']), ('FAR', '%.1f' % sums['game'])):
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
