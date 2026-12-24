# -*- coding: utf-8 -*-
"""mockup.png for design A (centre-HUD minimalism): 1920 x 1080 boxes and labels in LP's palette.
One interface unit = one screen pixel (ElvUI scale 0.7111), so every box is the profile value.
Solid outline = on screen when idle; dashed = only on demand (combat, target, damage, mouse-over).
No game art, no player names. usage: python3 -I mockup.py out.png"""
import sys
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
TEAL, VIOLET, GOLD, GREEN = '#22d3ee', '#a78bfa', '#fbbf24', '#34d399'
INK, MUTED, PANEL = '#d4dced', '#8a93a8', '#0b0e14'
RED_ON, RED_IDLE, NEUTRAL, PALA, MANA = '#ff4d4d', '#a33a3a', '#d9c45c', '#f58cba', '#4f73a1'
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf'
FONTB = '/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf'
f = lambda s, b=False: ImageFont.truetype(FONTB if b else FONT, s)

# name, box (x0, y0, x1, y1), colour, label, mode: 'idle' solid, 'demand' dashed
BOXES = [
    ('guide', (510, 16, 1410, 120), TEAL, 'GUIDE CARD  TOP 0,-16  900 x 56-160  (stays)', 'idle'),
    ('buffs', (1664, 16, 1904, 72), MUTED, 'buffs 36 px', 'idle'),
    ('tracker', (1637, 200, 1904, 600), MUTED, 'quest tracker  y 200-600 (was 760)', 'idle'),
    ('minimap', (1684, 812, 1904, 1032), INK, 'minimap 220', 'idle'),
    ('zone', (1684, 1040, 1904, 1064), MUTED, 'zone  clock', 'idle'),
    ('bags', (1500, 1040, 1676, 1064), MUTED, 'bags (hover)', 'demand'),
    ('chat1', (16, 640, 476, 848), INK, 'chat General/Log  lines fade', 'idle'),
    ('chat2', (16, 856, 476, 1064), INK, 'chat Loot/Trade  lines fade', 'idle'),
    ('party', (16, 336, 324, 568), INK, 'party  40 % idle, 100 % on combat/damage', 'idle'),
    ('xp', (680, 1044, 1240, 1064), VIOLET, 'XP 560 x 20  hidden in combat', 'idle'),
    ('bar3', (514, 984, 806, 1036), MUTED, 'bar 3  15 % idle', 'idle'),
    ('bar1', (814, 936, 1106, 1036), MUTED, 'bar 1  15 % idle', 'idle'),
    ('bar2', (1114, 984, 1406, 1036), MUTED, 'bar 2  15 % idle', 'idle'),
    ('stance', (602, 924, 806, 968), MUTED, 'auras: mouse-over', 'demand'),
    ('player', (514, 832, 806, 916), PALA, 'PLAYER 292 x 84  fader 0 % idle', 'demand'),
    ('target', (1114, 832, 1406, 916), INK, 'TARGET 292 x 84  (no cast bar)', 'demand'),
    ('pcast', (814, 892, 1106, 916), PALA, 'your cast', 'demand'),
    ('debuffs', (548, 776, 806, 824), RED_ON, 'your debuffs (+20 px, no overlap)', 'demand'),
    ('ownplate', (885, 612, 1035, 668), PALA, '', 'demand'),
]
CUT = ['rep bar (220 px)', 'coords', 'Friends/Guild/System strip', 'target of target',
       'target cast bar on the frame', 'buffs on own plate', 'friendly health bars']


def dashed(d, box, col, w=2, dash=12, gap=8):
    x0, y0, x1, y1 = box
    for (a, b, horiz, c) in ((x0, x1, True, y0), (x0, x1, True, y1), (y0, y1, False, x0), (y0, y1, False, x1)):
        p = a
        while p < b:
            q = min(p + dash, b)
            d.line([(p, c), (q, c)] if horiz else [(c, p), (c, q)], fill=col, width=w)
            p = q + gap


def hexa(col, a):
    col = col.lstrip('#')
    return tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def plate(d, x, y, name, bar, cast=None, castcol=None, glow=False, elite=False, lvl='18', lvlcol=NEUTRAL, note=None):
    if glow:
        d.rounded_rectangle((x - 5, y - 5, x + 155, y + 21), 4, outline=TEAL, width=3)
    d.rectangle((x, y, x + 150, y + 16), fill=bar)
    d.text((x, y - 22), name, font=f(18), fill=INK)
    d.text((x + 150 - 24, y - 22), lvl, font=f(18, True), fill=lvlcol)
    if elite:
        d.rectangle((x + 152, y - 4, x + 176, y + 20), outline=GOLD, width=2)
        d.text((x + 156, y - 2), 'E', font=f(18, True), fill=GOLD)
    if cast:
        d.rectangle((x, y + 24, x + 150, y + 44), fill=castcol)
        d.text((x + 4, y + 25), cast, font=f(16, True), fill=PANEL)
    if note:
        d.text((x, y + (50 if cast else 24)), note, font=f(15), fill=MUTED)


def main(out):
    im = Image.new('RGBA', (W, H), PANEL)
    ov = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    o = ImageDraw.Draw(ov)
    # nameplate zone (CVar insets 0.17 top, 0.22 bottom)
    o.rectangle((500, 184, 1630, 830), fill=hexa('#1a2130', 120))
    for n, b, c, lab, mode in BOXES:
        o.rectangle(b, fill=hexa(c, 40 if mode == 'idle' else 18))
    im = Image.alpha_composite(im, ov)
    d = ImageDraw.Draw(im)
    d.text((506, 190), 'NAMEPLATE ZONE  y 184-830 (CVar insets)  - combat lives here', font=f(16, True), fill=MUTED)
    for n, b, c, lab, mode in BOXES:
        (d.rectangle(b, outline=c, width=2) if mode == 'idle' else dashed(d, b, c))
        d.text((b[0] + 6, b[1] + 3), lab, font=f(15, n in ('guide', 'player', 'target')), fill=c if c != MUTED else INK)
    # guide card content sketch (step kinds)
    d.polygon([(530, 70), (548, 34), (566, 70)], fill=TEAL)
    d.text((580, 30), 'step title  (travel = teal)', font=f(24, True), fill=INK)
    d.text((580, 62), 'distance  wind  ETA  zone  n/57    then <next step>', font=f(18), fill=MUTED)
    for i, (col, t) in enumerate(((TEAL, 'travel'), (GOLD, 'do something'), (VIOLET, 'level band'))):
        d.rectangle((580 + i * 190, 92, 596 + i * 190, 108), fill=col)
        d.text((602 + i * 190, 89), t, font=f(16), fill=INK)
    dashed(d, (510, 120, 1410, 176), TEAL, w=1)
    d.text((1180, 150), 'up to 176 with 3 objectives', font=f(14), fill=MUTED)
    # sample plates: the colour language at work
    plate(d, 540, 280, 'enemy', RED_IDLE, note='hostile, idle: dim red')
    plate(d, 700, 420, 'enemy (target)', RED_ON, cast='Fireball 1.4', castcol=GOLD, glow=True, lvl='20', lvlcol='#ffff00',
          note='on you: red  |  gold cast = interrupt now  |  teal glow = target')
    plate(d, 1180, 300, 'enemy', GREEN, cast='Shield 2.0', castcol=MUTED, elite=True, lvl='21+', lvlcol='#ff8040',
          note='on the tank: green | grey cast = no interrupt')
    plate(d, 1200, 520, 'enemy', GOLD, note='threat changing hands: gold')
    d.text((520, 520), 'friendly NPC  (name only)', font=f(18), fill=GREEN)
    d.text((520, 560), 'Entropic', font=f(18, True), fill='#ffffff')
    d.text((610, 561), '(party, class name only)', font=f(15), fill=MUTED)
    # own plate content
    d.rectangle((892, 640, 1028, 652), fill=PALA)
    d.rectangle((892, 654, 1028, 660), fill=MANA)
    for i in range(2):
        d.rectangle((892 + i * 28, 614, 916 + i * 28, 636), outline=RED_ON, width=2)
    d.text((1040, 626), 'own plate: health + mana + debuffs, with target / in combat', font=f(14), fill=MUTED)
    # legend: colour language
    lx, ly = 16, 16
    d.rectangle((lx, ly, lx + 470, ly + 304), fill='#121722', outline=MUTED)
    d.text((lx + 10, ly + 6), 'A  centre-HUD minimalism: colour = meaning', font=f(18, True), fill=INK)
    rows = [(PALA, 'class colour: who (frames, party, friendly names)'), (RED_ON, 'enemy on you  #ff4d4d'),
            (RED_IDLE, 'hostile, not engaged  #a33a3a'), (NEUTRAL, 'neutral (game colour)'),
            (GREEN, 'on the tank / held by you as tank  #34d399'), (GOLD, 'ACT: threat shifting, interruptible cast, do-step'),
            (MUTED, 'nothing to do: no-interrupt cast, tapped'), (TEAL, 'your target (glow), guide travel'),
            (VIOLET, 'guide level band, XP'), (MANA, 'power (game colours)')]
    for i, (c, t) in enumerate(rows):
        y = ly + 36 + i * 26
        d.rectangle((lx + 10, y, lx + 40, y + 20), fill=c)
        d.text((lx + 50, y), t, font=f(16), fill=INK)
    # cut list
    cx, cy = 1420, 616
    d.rectangle((cx, cy, cx + 250, cy + 190 + 46), fill='#121722', outline=MUTED)
    d.text((cx + 8, cy + 4), 'CUT (off in the file)', font=f(16, True), fill=GOLD)
    for i, t in enumerate(CUT):
        d.text((cx + 8, cy + 28 + i * 22), '- ' + t, font=f(15), fill=INK)
    d.text((cx + 8, cy + 190), 'solid = on screen when idle', font=f(15), fill=MUTED)
    d.text((cx + 8, cy + 210), 'dashed = on demand (font: Expressway)', font=f(14), fill=MUTED)
    im.convert('RGB').save(out)


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'mockup.png')
