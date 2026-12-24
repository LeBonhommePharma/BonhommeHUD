# -*- coding: utf-8 -*-
"""Draw mockup.png: design C ("nameplate-driven combat") at 1920 x 1080, one picture pixel = one interface unit at
UI scale 0.7111. Boxes and labels only: no game art, no player names. The example plates are drawn schematic.
usage: python3 -I mockup.py <out.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
HEX = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
TEAL, VIOLET, GOLD, GREEN = HEX('#22d3ee'), HEX('#a78bfa'), HEX('#fbbf24'), HEX('#34d399')
INK, MUTED, PANEL = HEX('#d4dced'), HEX('#8a93a8'), HEX('#0b0e14')
RED, YELLOW, PALA = (199, 64, 64), (217, 196, 92), (245, 140, 186)   # game reaction red / neutral yellow, paladin
EDGE = (52, 60, 76)


def f(px, bold=False):
    return ImageFont.truetype(BOLD if bold else FONT, px)


def box(d, b, outline=EDGE, fill=None, width=2, dash=False):
    x0, y0, x1, y1 = b
    if fill is not None:
        d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=fill)
    if dash:
        for x in range(x0, x1, 12):
            d.line([(x, y0), (min(x + 6, x1 - 1), y0)], fill=outline, width=width)
            d.line([(x, y1 - 1), (min(x + 6, x1 - 1), y1 - 1)], fill=outline, width=width)
        for y in range(y0, y1, 12):
            d.line([(x0, y), (x0, min(y + 6, y1 - 1))], fill=outline, width=width)
            d.line([(x1 - 1, y), (x1 - 1, min(y + 6, y1 - 1))], fill=outline, width=width)
    else:
        d.rectangle([x0, y0, x1 - 1, y1 - 1], outline=outline, width=width)


def label(d, xy, text, col=INK, px=17, bold=False, anchor='la'):
    d.text(xy, text, font=f(px, bold), fill=col, anchor=anchor)


def frame(d, b, title, sub, col=MUTED):
    box(d, b, outline=col, fill=(20, 25, 34))
    label(d, (b[0] + 8, b[1] + 6), title, INK, 17, True)
    if sub:
        label(d, (b[0] + 8, b[1] + 28), sub, MUTED, 15)


def plate(d, x, y, hp_col, hp_frac, name, lvl, lvl_col, cast=None, cast_col=None, target=False, debuffs=0,
          elite=False, quest=False):
    """A schematic enemy plate: name row, 170 x 20 health, 170 x 20 cast bar, debuffs 28 x 22 above."""
    w = 170
    if target:
        d.rectangle([x - 6, y - 6, x + w + 5, y + 20 + 5], outline=TEAL, width=4)
    d.rectangle([x, y, x + w - 1, y + 19], fill=(24, 28, 36), outline=(0, 0, 0))
    d.rectangle([x + 1, y + 1, x + int((w - 2) * hp_frac), y + 18], fill=hp_col)
    label(d, (x, y - 4), name, INK, 18, True, 'ld')
    label(d, (x + w, y - 4), lvl, lvl_col, 18, True, 'rd')
    if elite:
        d.polygon([(x + w + 8, y + 2), (x + w + 30, y + 10), (x + w + 8, y + 18)], fill=GOLD)
    if quest:
        d.ellipse([x - 32, y - 30, x - 8, y - 6], outline=GOLD, width=3)
        label(d, (x - 20, y - 18), '!', GOLD, 18, True, 'mm')
    for i in range(debuffs):
        dx = x + i * 30
        d.rectangle([dx, y - 52, dx + 27, y - 31], fill=(60, 50, 90), outline=VIOLET)
    if cast:
        cy = y + 28
        d.rectangle([x, cy, x + w - 1, cy + 19], fill=(24, 28, 36))
        d.rectangle([x + 1, cy + 1, x + int((w - 2) * 0.6), cy + 18], fill=cast_col)
        d.rectangle([x - 28, cy - 3, x - 3, cy + 22], fill=(40, 44, 56), outline=cast_col)
        d.text((x + 4, cy + 10), cast, font=f(15, True), fill=INK, anchor='lm', stroke_width=2, stroke_fill=(0, 0, 0))


def main(out):
    img = Image.new('RGB', (W, H), PANEL)
    d = ImageDraw.Draw(img)
    d.rectangle([16, 16, W - 17, H - 17], outline=(30, 36, 48), width=1)
    d.line([(W // 2, 0), (W // 2, H)], fill=(22, 27, 36), width=1)

    # nameplate zone, clamped by the proposed insets (CVars): top 0.17 -> y 184, bottom 0.27 -> y 788
    zone = (500, 184, 1480, 788)
    box(d, zone, outline=(70, 60, 110), width=2, dash=True)
    label(d, (zone[0] + 10, zone[1] + 8), 'NAMEPLATE ZONE - combat lives here', VIOLET, 20, True)
    label(d, (zone[0] + 10, zone[1] + 34), 'plates clamp to y 184-788 (CVars nameplateOtherTopInset 0.17, nameplateOtherBottomInset 0.27)', MUTED, 15)

    # guide card
    g = (510, 16, 1410, 72)
    box(d, (510, 16, 1410, 176), outline=(30, 80, 95), width=1, dash=True)
    box(d, g, outline=TEAL, fill=(14, 30, 38), width=2)
    d.polygon([(530, 58), (546, 24), (562, 58), (546, 48)], fill=TEAL)
    label(d, (578, 22), 'GUIDE CARD  TOP 0,-16  900 x 56-160', INK, 19, True)
    label(d, (578, 48), 'step title  |  distance  wind  ETA  zone  n/57  |  then <next>', MUTED, 15)
    for i, (c, t) in enumerate(((TEAL, 'travel'), (GOLD, 'do'), (VIOLET, 'level band'))):
        x = 1150 + i * 80
        d.rectangle([x, 50, x + 12, 62], fill=c)
        label(d, (x + 16, 56), t, c, 14, False, 'lm')
    label(d, (1410, 184 - 6), 'card grows to 176 px max: plates stay below it', MUTED, 14, False, 'rd')

    # example plates
    plate(d, 860, 330, VIOLET, 0.55, 'mob A', '22+', GOLD, cast='interruptible  > you', cast_col=GOLD,
          target=True, debuffs=2, elite=True, quest=True)
    label(d, (860, 410), 'teal glow = target   violet = on YOU   gold cast = kick it', INK, 15)
    plate(d, 560, 470, GREEN, 0.8, 'mob B', '21', GOLD, cast='cannot interrupt', cast_col=MUTED, debuffs=1)
    label(d, (560, 550), 'green = on someone else   grey cast = ignore', INK, 15)
    plate(d, 1190, 480, RED, 1.0, 'mob C', '20', GREEN)
    label(d, (1190, 512), 'red = hostile, not engaged', INK, 15)
    plate(d, 1190, 600, YELLOW, 1.0, 'mob D', '19', GREEN)
    label(d, (1190, 632), 'yellow = neutral', INK, 15)

    # own plate following the character
    ox, oy = 875, 720
    for i in range(3):
        d.rectangle([ox + i * 34, oy - 40, ox + i * 34 + 29, oy - 17], fill=(70, 40, 40), outline=GOLD)
    d.rectangle([ox, oy, ox + 169, oy + 15], fill=(24, 28, 36))
    d.rectangle([ox + 1, oy + 1, ox + 140, oy + 14], fill=PALA)
    d.rectangle([ox, oy + 20, ox + 169, oy + 39], fill=(24, 28, 36))
    d.rectangle([ox + 1, oy + 21, ox + 100, oy + 38], fill=TEAL)
    label(d, (ox + 4, oy + 30), 'your cast 18 px', PANEL, 14, True, 'lm')
    label(d, (ox + 85, oy + 52), 'OWN PLATE follows you: debuffs 30, health 170 x 16, cast 20', INK, 15, False, 'ma')
    label(d, (ox + 85, oy + 72), 'no name, no level', MUTED, 14, False, 'ma')

    # left column: legend (empty area), party, chats
    lg = (16, 88, 476, 324)
    box(d, lg, outline=EDGE, fill=(14, 18, 26))
    label(d, (28, 98), 'COLOUR LANGUAGE (legend, not on screen)', INK, 16, True)
    rows = [(VIOLET, 'plate: mob is on YOU (threat)'), (GREEN, 'plate: mob on someone else'),
            (TEAL, 'target glow / guide travel'), (GOLD, 'interruptible cast / guide do'),
            (MUTED, 'cast you cannot interrupt'), (RED, 'hostile, not engaged (game)'),
            (YELLOW, 'neutral (game)'), (PALA, 'class colour = friendly health')]
    for i, (c, t) in enumerate(rows):
        y = 126 + i * 24
        d.rectangle([28, y, 52, y + 18], fill=c)
        label(d, (62, y + 9), t, INK, 15, False, 'lm')
    frame(d, (16, 336, 324, 568), 'PARTY  5 x 200 x 40', 'TOPLEFT 16,-336  dispellable debuffs')
    for i in range(1, 5):
        y = 336 + i * 48
        d.rectangle([20, y, 219, y + 39], outline=EDGE)
        d.rectangle([60, y + 6, 214, y + 27], fill=((120, 200, 230), PALA, (0, 112, 222), (255, 245, 105))[i - 1])
        label(d, (226, y + 20), 'debuffs', MUTED, 13, False, 'lm')
    frame(d, (16, 640, 476, 848), 'CHAT  General / Log  460 x 208', 'lines fade after inactivity (chat/fade)')
    frame(d, (16, 856, 476, 1064), 'CHAT  Loot / Trade  460 x 208', 'lines fade after inactivity')

    # right column
    frame(d, (1664, 16, 1904, 72), 'BUFFS 36 px', None)
    frame(d, (1637, 200, 1904, 760), 'QUEST TRACKER', '24 px text, y 200-760')
    d.ellipse([1684, 812, 1904, 1032], outline=TEAL, width=2, fill=(14, 30, 38))
    label(d, (1794, 922), 'MINIMAP 220', INK, 17, True, 'mm')
    frame(d, (1684, 1040, 1904, 1064), '', None)
    label(d, (1692, 1052), 'zone  coords  clock', MUTED, 14, False, 'lm')
    frame(d, (1500, 1040, 1676, 1064), '', None)
    label(d, (1508, 1052), 'bags', MUTED, 14, False, 'lm')

    # bottom centre: secondary frames, bars
    frame(d, (514, 796, 806, 844), 'your debuffs 36 px', None)
    frame(d, (514, 852, 806, 916), 'PLAYER 292 x 64', 'fades out of combat; portrait 0.4', MUTED)
    d.rectangle([515, 853, 804, 856], fill=PALA)
    frame(d, (1114, 852, 1406, 916), 'TARGET 292 x 64', 'name, level, numbers', MUTED)
    box(d, (1114, 924, 1406, 948), outline=(90, 50, 50), width=1, dash=True)
    label(d, (1122, 936), 'target castbar OFF: cast is on the plate', MUTED, 13, False, 'lm')
    box(d, (1414, 852, 1574, 884), outline=(90, 50, 50), width=1, dash=True)
    label(d, (1420, 868), 'ToT off (in-game)', MUTED, 13, False, 'lm')
    frame(d, (814, 892, 1106, 916), '', None)
    label(d, (822, 904), 'your cast (frame) 292 x 24', MUTED, 14, False, 'lm')
    for b, t in (((514, 984, 806, 1036), 'bar 3  44 px'), ((814, 936, 1106, 1036), 'bar 1  44 px, 2 rows'),
                 ((1114, 984, 1406, 1036), 'bar 2  44 px')):
        frame(d, b, t, '20 % out of combat, full in combat', (60, 80, 120))
    frame(d, (680, 1044, 1240, 1064), '', None)
    label(d, (688, 1054), 'XP 560 x 20, hidden in combat', MUTED, 14, False, 'lm')

    label(d, (W // 2, H - 4), 'design C - nameplate-driven combat - 1920 x 1080 at UI scale 0.7111 (1 unit = 1 px) - schematic, no game art',
          (70, 78, 96), 13, False, 'md')
    img.save(out, optimize=True)


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'mockup.png')
