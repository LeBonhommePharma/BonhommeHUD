# -*- coding: utf-8 -*-
"""Agent B mock-up: the proposed TV HUD as boxes and labels, 1920 x 1080 (one ElvUI unit = one pixel at 0.7111),
drawn in the colour language. Boxes come from the Bonhomme-TV-Desk movers (READ) and the guide card brief.
No game art, no player names.  usage: python3 -I mockup.py <out.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
HEX = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
TEAL, VIOLET, GOLD, GREEN = HEX('#22d3ee'), HEX('#a78bfa'), HEX('#fbbf24'), HEX('#34d399')
INK, MUTED, PANEL, ALARM = HEX('#d4dced'), HEX('#8a93a8'), HEX('#0b0e14'), HEX('#ef4444')
CLASS = HEX('#f58cba')   # class colour (paladin): identity only, on players' bars and names
BG = (24, 30, 40)


def font(px, b=False):
    return ImageFont.truetype(FB if b else F, px)


img = Image.new('RGB', (W, H), BG)
d = ImageDraw.Draw(img, 'RGBA')


def box(b, outline=MUTED, fill=PANEL, label=None, sub=None, lc=INK, width=2, alpha=235):
    d.rectangle(b, fill=fill + (alpha,), outline=outline, width=width)
    if label:
        d.text((b[0] + 6, b[1] + 3), label, font=font(15, True), fill=lc)
    if sub:
        d.text((b[0] + 6, b[1] + 21), sub, font=font(12), fill=MUTED)


def bar(b, colour, frac=1.0):
    d.rectangle(b, fill=PANEL)
    d.rectangle((b[0], b[1], b[0] + int((b[2] - b[0]) * frac), b[3]), fill=colour)


def dashed(b, colour, step=12):
    x0, y0, x1, y1 = b
    for x in range(x0, x1, step * 2):
        d.line((x, y0, min(x + step, x1), y0), fill=colour, width=2)
        d.line((x, y1, min(x + step, x1), y1), fill=colour, width=2)
    for y in range(y0, y1, step * 2):
        d.line((x0, y, x0, min(y + step, y1)), fill=colour, width=2)
        d.line((x1, y, x1, min(y + step, y1)), fill=colour, width=2)


# ---------------------------------------------------------------- nameplate zone (CVar insets 0.17 top, 0.28 bottom)
dashed((500, 184, 1620, 778), MUTED)
d.text((508, 756), 'nameplate zone y 184-778: top inset 0.17 clears the card, bottom inset 0.28 clears the frames', font=font(13), fill=MUTED)


def plate(x, y, health, hc, name, nc, cast=None, cc=None, glow=False, tag=None):
    if glow:
        d.rectangle((x - 5, y - 5, x + 175, y + 21), outline=GOLD, width=3)
    d.text((x, y - 24), name, font=font(16, True), fill=nc)
    bar((x, y, x + 170, y + 16), hc, health)
    if tag:
        d.text((x + 176, y - 2), tag, font=font(13), fill=MUTED)
    if cast:
        bar((x, y + 26, x + 170, y + 46), cc, 0.6)
        d.text((x + 4, y + 28), cast, font=font(13, True), fill=PANEL)


plate(540, 300, 0.85, ALARM, '22+ hostile, elite', ALARM, 'interruptible', GOLD, tag='kick: gold')
plate(830, 250, 0.6, ALARM, '21 hostile', ALARM, 'cannot kick', MUTED, tag='muted: nothing to do')
plate(1100, 350, 0.9, GOLD, '20 neutral', GOLD, tag='attack at will')
plate(1300, 270, 0.7, GREEN, 'threat: safe', GREEN, tag='DPS: not on you')
plate(560, 470, 0.5, GOLD, 'threat changing', GOLD, tag='act: taunt / stop')
plate(880, 430, 0.4, ALARM, 'your target', ALARM, glow=True, tag='gold glow = target')
plate(1240, 480, 1.0, GREEN, 'friendly NPC', GREEN)
# own plate: follows the character
box((885, 610, 1035, 640), outline=CLASS, fill=PANEL, alpha=200, width=2)
d.text((889, 614), 'own plate (follows you)', font=font(12), fill=INK)

# ---------------------------------------------------------------- guide card (BonhommeGuide, TOP 0,-16, 900 wide)
box((510, 16, 1410, 176), outline=TEAL, fill=PANEL, alpha=230)
d.polygon([(530, 70), (560, 40), (590, 70), (572, 70), (572, 92), (548, 92), (548, 70)], fill=TEAL)
d.text((610, 26), 'Step title: travel to the next camp', font=font(24, True), fill=INK)
d.text((610, 60), '212 yd  NE  ETA 0:41   zone   step 14/57', font=font(17), fill=MUTED)
d.text((610, 86), 'then: kill 8 boars', font=font(17), fill=INK)
for i, (c, t) in enumerate(((TEAL, 'travel  reach the camp'), (GOLD, 'do  kill 8 boars  3/8'), (VIOLET, 'level band  20 -> 21'))):
    d.rectangle((610, 116 + i * 18, 622, 128 + i * 18), fill=c)
    d.text((630, 112 + i * 18), t, font=font(14), fill=c)
d.text((1180, 150), 'guide card 900 x 56-160', font=font(12), fill=MUTED)

# ---------------------------------------------------------------- right side: buffs, tracker, minimap
box((1664, 16, 1904, 72), outline=GREEN, label='buffs 36 px', sub='timers 18 px')
box((1637, 200, 1904, 760), outline=MUTED, label='quest tracker 24 px', sub='unchanged (no fade key found)')
for i in range(5):
    d.text((1648, 250 + i * 60), 'quest %d' % (i + 1), font=font(16, True), fill=INK)
    d.text((1648, 272 + i * 60), '- objective 2/6', font=font(14), fill=INK)
d.ellipse((1684, 827, 1904, 1047), fill=PANEL + (235,), outline=TEAL, width=2)
d.text((1740, 925), 'minimap 220', font=font(15, True), fill=INK)
box((1684, 1048, 1904, 1064), outline=MUTED, fill=PANEL, width=1)
d.text((1690, 1048), 'zone  clock (teal values)', font=font(11), fill=TEAL)
box((1666, 812, 1676, 1032), outline=MUTED, fill=PANEL, width=1)
box((1500, 1040, 1676, 1064), outline=MUTED, width=1)
d.text((1506, 1043), 'bags', font=font(12), fill=MUTED)
box((1412, 1040, 1492, 1064), outline=MUTED, width=1)
d.text((1416, 1043), 'coords', font=font(12), fill=TEAL)

# ---------------------------------------------------------------- left: party column, two chats
for i in range(5):
    y = 336 + i * 48
    box((16, y, 216, y + 40), outline=MUTED, width=1)
    bar((18, y + 2, 214, y + 30), CLASS, [1, .8, .45, .9, .6][i])
    d.rectangle((18, y + 32, 214, y + 38), fill=(0, 112, 222))
    d.text((24, y + 6), 'you' if i == 0 else 'party %d' % i, font=font(15, True), fill=PANEL)
    if i == 2:
        d.rectangle((14, y - 2, 218, y + 42), outline=ALARM, width=3)
        d.text((224, y + 10), 'red glow = has aggro', font=font(12), fill=ALARM)
    if i == 3:
        for k in range(3):
            d.rectangle((220 + k * 36, y + 4, 252 + k * 36, y + 36), outline=MUTED, width=2)
        d.text((330, y + 10), 'debuffs 32 px', font=font(12), fill=MUTED)
d.text((16, 318), 'party 200 x 40 (class colour = who)', font=font(13), fill=MUTED)
box((16, 640, 476, 848), outline=MUTED, label='chat General / Log 460 x 208', sub='text fades after inactivity (chat/fade)')
box((16, 856, 476, 1064), outline=MUTED, label='chat Loot / Trade 460 x 208', sub='selected tab underline = teal')
d.line((24, 1060, 120, 1060), fill=TEAL, width=3)

# ---------------------------------------------------------------- centre bottom: frames and bars
box((548, 774, 806, 824), outline=MUTED, width=1)
d.text((554, 778), 'debuffs on you 36 px (moved up 20)', font=font(12), fill=MUTED)
box((880, 792, 1040, 824), outline=MUTED, width=1, label='pet 160 x 32')
for b, who in (((514, 832, 806, 916), 'player 292 x 84'), ((1114, 832, 1406, 916), 'target 292 x 84')):
    box(b, outline=MUTED, width=1)
    if who.startswith('player'):
        bar((516, 834, 804, 894), CLASS, 0.82)
        bar((516, 898, 804, 914), (0, 112, 222), 0.6)
    else:
        bar((1116, 834, 1404, 894), ALARM, 0.75)
        bar((1116, 898, 1404, 914), (199, 64, 64), 0.4)
    d.text((b[0] + 6, b[1] + 6), who, font=font(15, True), fill=PANEL)
d.text((516, 876), 'class colour = identity', font=font(12), fill=PANEL)
d.text((1116, 876), 'reaction red = hostile (in-game step)', font=font(12), fill=INK)
box((814, 832, 1106, 844), outline=MUTED, width=1)
d.text((820, 846), 'class bar (auto-hide)', font=font(11), fill=MUTED)
d.text((1110, 800), '', font=font(10))
bar((814, 892, 1106, 916), CLASS, 0.95)
d.text((820, 895), 'your cast: class colour', font=font(13, True), fill=PANEL)
bar((1114, 924, 1406, 948), GOLD, 0.98)
d.text((1120, 927), 'target cast: gold kick, grey cannot', font=font(13, True), fill=PANEL)
box((1414, 852, 1574, 884), outline=MUTED, width=1, label='target of target')
box((602, 924, 806, 968), outline=MUTED, width=1, label='auras 36 px')
for b, n in (((514, 984, 806, 1036), 'bar 3'), ((814, 936, 1106, 1036), 'bar 1 (2 rows)'), ((1114, 984, 1406, 1036), 'bar 2')):
    box(b, outline=MUTED, label=n + '  44 px', sub='80 % transparent out of combat')
for k in range(2):
    d.rectangle((1010 + k * 46, 984, 1048 + k * 46, 1022), outline=GOLD, width=3)
d.text((900, 1016), 'gold glow = proc', font=font(12), fill=GOLD)
bar((680, 1044, 1240, 1064), VIOLET, 0.42)
d.rectangle((680 + 235, 1044, 680 + 320, 1064), fill=VIOLET + (110,))
d.text((688, 1046), 'XP 560 x 20 violet, rested lighter; hidden in combat', font=font(12, True), fill=INK)

# ---------------------------------------------------------------- legend: the colour language (not drawn in game)
LX, LY = 16, 16
box((LX, LY, LX + 470, LY + 292), outline=INK, fill=PANEL, alpha=245)
d.text((LX + 10, LY + 6), 'COLOUR LANGUAGE  one hue = one meaning', font=font(16, True), fill=INK)
rows = [
    (ALARM, '#ef4444 alarm', 'danger to you: hostile, aggro, low HP'),
    (GOLD, '#fbbf24 gold', 'act now: kick, proc, target, do-step'),
    (TEAL, '#22d3ee teal', 'you / where: travel step, values, tab'),
    (GREEN, '#34d399 green', 'safe: friendly, threat held/clear'),
    (VIOLET, '#a78bfa violet', 'progress: XP, rested, level band'),
    (MUTED, '#8a93a8 muted', 'inert: uninterruptible, tapped, faded'),
    (INK, '#d4dced ink', 'text'),
    (PANEL, '#0b0e14 panel', 'every backdrop'),
    (CLASS, 'class colour', 'identity only: players\' bars, names'),
]
for i, (c, n, m) in enumerate(rows):
    y = LY + 34 + i * 28
    d.rectangle((LX + 10, y, LX + 40, y + 22), fill=c, outline=MUTED)
    d.text((LX + 50, y + 2), n, font=font(13, True), fill=c if c != PANEL else INK)
    d.text((LX + 190, y + 3), m, font=font(12), fill=INK)

img.save(sys.argv[1] if len(sys.argv) > 1 else 'mockup.png')
print(img.size)
