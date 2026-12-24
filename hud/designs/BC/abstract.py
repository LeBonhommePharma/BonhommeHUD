# -*- coding: utf-8 -*-
"""Graphical abstract: B+ (installed) and C (proposal) -> B+C (merge). Schematic boxes, no game art, no names.
usage: python3 -I abstract.py <out.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
BOLD = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
HEX = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
TEAL, VIOLET, GOLD, GREEN = HEX('#22d3ee'), HEX('#a78bfa'), HEX('#fbbf24'), HEX('#34d399')
INK, MUTED, PANEL, ALARM = HEX('#d4dced'), HEX('#8a93a8'), HEX('#0b0e14'), HEX('#ef4444')
DIMRED, GAMEYEL, PALA = (199, 64, 64), (217, 196, 92), (245, 140, 186)
BG, SCREEN, EDGE, BOX = (8, 10, 15), (17, 21, 29), (52, 60, 76), (24, 29, 39)
_fc = {}


def F(px, bold=False):
    k = (px, bold)
    if k not in _fc:
        _fc[k] = ImageFont.truetype(BOLD if bold else FONT, px)
    return _fc[k]


def text(d, xy, s, col=INK, px=14, bold=False, anchor='la', stroke=0):
    d.text(xy, s, font=F(px, bold), fill=col, anchor=anchor, stroke_width=stroke, stroke_fill=PANEL)


def chip(d, x, y, s, px=12, col=INK, edge=MUTED):
    w = d.textlength(s, font=F(px, True))
    d.rounded_rectangle([x, y, x + w + 10, y + px + 6], radius=4, fill=BOX, outline=edge, width=1)
    text(d, (x + 5, y + 2), s, col, px, True)
    return x + w + 14


DESIGNS = {
    'B+': dict(frame_h=84, portrait=0.75, tcast=True, on_you=ALARM, idle=ALARM, glow=GOLD, neutral=GOLD,
               ehp_h=16, edeb=(25, 18), own=dict(h=14, cast=12, deb=(25, 18)), party_fade=True, friendly_name=True),
    'C': dict(frame_h=64, portrait=0.40, tcast=False, on_you=VIOLET, idle=DIMRED, glow=TEAL, neutral=GAMEYEL,
              ehp_h=20, edeb=(28, 22), own=dict(h=16, cast=20, deb=(30, 24)), party_fade=False, friendly_name=False),
    'B+C': dict(frame_h=84, portrait=0.75, tcast=True, on_you=VIOLET, idle=DIMRED, glow=TEAL, neutral=GOLD,
                ehp_h=20, edeb=(28, 22), own=dict(h=16, cast=20, deb=(30, 24)), party_fade=True, friendly_name=True),
}


def screen(img, X, Y, W, key, fs, tags=False, notes=True):
    """One 16:9 TV schematic at (X, Y), W wide. Geometry in 1920 x 1080 px, scaled by s; text sizes in final px."""
    c = DESIGNS[key]
    s = W / 1920.0
    H = int(1080 * s)
    d = ImageDraw.Draw(img, 'RGBA')
    P = lambda x, y: (X + int(x * s), Y + int(y * s))
    R = lambda x0, y0, x1, y1: [X + int(x0 * s), Y + int(y0 * s), X + int(x1 * s), Y + int(y1 * s)]
    d.rectangle([X, Y, X + W - 1, Y + H - 1], fill=SCREEN, outline=EDGE, width=2)

    def bar(b, col, frac=1.0, edge=(0, 0, 0)):
        x0, y0, x1, y1 = R(*b)
        d.rectangle([x0, y0, x1, y1], fill=(28, 33, 44), outline=edge)
        d.rectangle([x0 + 1, y0 + 1, x0 + 1 + int((x1 - x0 - 2) * frac), y1 - 1], fill=col)

    def tag(x, y, s_):
        if tags:
            chip(d, *P(x, y), s_, px=max(10, fs - 2), col=INK, edge=MUTED)

    # guide card (B+ 0.12 nav card in every design)
    d.rectangle(R(640, 10, 1280, 92), fill=(11, 14, 20, 235), outline=TEAL, width=max(1, int(2 * s)))
    d.polygon([P(668, 70), P(690, 26), P(712, 70), P(690, 58)], fill=TEAL)
    text(d, P(730, 22), 'step: travel to the camp', INK, fs, True)
    text(d, P(730, 22 + 28 / s * s * 1.0 if False else 52), '212 yd  NE  0:41   then: kill 8 boars', MUTED, max(9, fs - 3))
    # party (top-left)
    for i in range(5):
        y0 = 240 + i * 44
        a = 1.0 if (not c['party_fade'] or i == 1) else 0.45
        col = tuple(int(v * a + 17 * (1 - a)) for v in (PALA if i % 2 == 0 else (0, 112, 221)))
        bar((12, y0, 156, y0 + 30), col, 0.85 - 0.12 * i)
    if notes:
        text(d, P(12, 236), 'party fades 40 % idle' if c['party_fade'] else 'party (no fade)', MUTED, max(9, fs - 3), anchor='ld')
    if c['party_fade']:
        tag(164, 240, 'B+')
    # chat (bottom-left, stacked)
    d.rectangle(R(4, 763, 330, 911), outline=EDGE)
    d.rectangle(R(4, 929, 330, 1076), outline=EDGE)
    text(d, P(12, 772), 'chat (fades)', MUTED, max(9, fs - 3))
    # buffs + minimap + quest tracker (right)
    for i in range(8):
        d.rectangle(R(1890 - 30 - i * 32, 12, 1890 - i * 32, 42), outline=EDGE)
    d.ellipse(R(1740, 900, 1900, 1060), outline=EDGE, width=2)
    d.rectangle(R(1690, 200, 1900, 600), outline=EDGE)
    text(d, P(1700, 210), 'quests', MUTED, max(9, fs - 3))

    # ----- the world: nameplates
    def plate(x, y, col, frac, name, lvl, lvl_col, cast=None, cast_col=None, glow=None, debs=0, cap=None, cap_col=MUTED):
        w, h = 170, c['ehp_h']
        if glow:
            d.rectangle(R(x - 7, y - 7, x + w + 7, y + h + 7), outline=glow, width=max(2, int(4 * s)))
        bar((x, y, x + w, y + h), col, frac)
        text(d, P(x, y - 3), name, INK, max(9, fs - 2), True, 'ld')
        text(d, P(x + w, y - 3), lvl, lvl_col, max(9, fs - 2), True, 'rd')
        dw, dh = c['edeb']
        for k in range(debs):
            d.rectangle(R(x + k * (dw + 3), y - 44 - dh, x + k * (dw + 3) + dw, y - 44), fill=(60, 48, 92), outline=EDGE)
        if cast:
            bar((x, y + h + 4, x + w, y + h + 24), cast_col, 0.55)
            if notes:
                text(d, P(x + 4, y + h + 5), cast, INK, max(8, fs - 3), True, stroke=2)
        if cap and notes:
            text(d, P(x, y + h + (30 if cast else 8)), cap, cap_col, max(9, fs - 3))

    plate(330, 240, c['on_you'], 0.8, 'boar', '21', GOLD, cap='on you', cap_col=c['on_you'], debs=2)
    plate(330, 440, c['idle'], 1.0, 'wolf', '20', GREEN,
          cap='idle hostile' + ('  (same red: no tell)' if c['idle'] == c['on_you'] else ''), cap_col=c['idle'])
    plate(820, 300, c['on_you'], 0.6, 'caster', '22+', ALARM, cast='Fireball > you', cast_col=GOLD, glow=c['glow'], debs=3,
          cap='your target: %s glow   gold cast = kick it' % ('teal' if c['glow'] == TEAL else 'gold'))
    plate(1290, 260, GREEN, 0.9, 'guard', '21', GOLD, cap='on someone else: green')
    plate(1290, 470, c['neutral'], 1.0, 'yeti', '19', GREEN, cast='Frost Nova', cast_col=MUTED, cap='neutral   grey cast = can\'t kick')
    if c['friendly_name']:
        text(d, P(1010, 600), 'quest giver', GREEN, max(9, fs - 1), True)
        if notes:
            text(d, P(1010, 626), 'friendly: name only', MUTED, max(9, fs - 3))
    # you + own plate (follows you)
    d.polygon([P(960, 650), P(985, 700), P(960, 690), P(935, 700)], fill=TEAL)
    o = c['own']
    ow = 170
    bar((875, 735, 875 + ow, 735 + o['h']), PALA, 0.9)
    bar((875, 735 + o['h'] + 3, 875 + ow, 735 + o['h'] + 3 + o['cast']), (90, 100, 120), 0.4)
    for k in range(3):
        dw, dh = o['deb']
        d.rectangle(R(875 + k * (dw + 3), 729 - dh, 875 + k * (dw + 3) + dw, 729), fill=(60, 48, 92), outline=EDGE)
    if notes:
        text(d, P(1055, 733), 'your plate: follows you, %d px debuffs, %d px cast' % (o['deb'][0], o['cast']), MUTED, max(9, fs - 3))
    if key == 'B+C':
        tag(1055, 690, 'C')
        tag(820, 200, 'C')
        tag(520, 212, 'C')
        tag(520, 412, 'C')
        tag(1470, 440, 'B+')
        tag(1175, 598, 'B+')
        tag(1290, 22, 'B+')

    # ----- frames
    fh = c['frame_h']
    for (x0, col, lab) in ((642, PALA, 'player'), (1070, (199, 64, 64), 'target')):
        y1 = 963
        y0 = y1 - int(fh * 0.7111)
        bar((x0, y0, x0 + 208, y1), col, 0.82)
        face = Image.new('RGBA', (max(1, int(60 * s)), max(1, int((y1 - y0) * s * 0.92))), (0, 0, 0, 0))
        fd = ImageDraw.Draw(face)
        fd.ellipse([0, 0, face.size[0] - 1, face.size[1] - 1], fill=(235, 220, 205, int(255 * c['portrait'])))
        img.paste(face, P(x0 + 70, y0 + 2), face)
        text(d, P(x0 + 4, y0 - 4), '%s %d high, portrait %d %%' % (lab, fh, round(c['portrait'] * 100)), INK if fh == 84 else ALARM, max(8, fs - 4), anchor='ld')
    # debuff row above the player frame, cast bars
    for k in range(6):
        d.rectangle(R(850 - (k + 1) * 30, 860 - 26, 850 - k * 30 - 4, 860), outline=EDGE)
    bar((642, 968, 850, 986), PALA, 0.5)
    if c['tcast']:
        bar((1070, 968, 1278, 986), GOLD, 0.5)
        if notes:
            text(d, P(1074, 969), 'target cast', INK, max(8, fs - 4), True, stroke=2)
    else:
        d.rectangle(R(1070, 968, 1278, 986), outline=ALARM)
        text(d, P(1074, 970), 'target cast OFF', ALARM, max(8, fs - 4), True)
    # action bars + XP
    for (x0, x1, y0) in ((642, 850, 996), (870, 1050, 996), (1070, 1278, 996)):
        d.rectangle(R(x0, y0, x1, y0 + 40), outline=EDGE)
    bar((760, 1048, 1160, 1060), (110, 118, 140), 0.6)
    if key == 'B+C':
        tag(642, 790, 'B+')
    return H


def bullets(d, x, y, rows, px=14, w=600):
    for ok, s in rows:
        col = GREEN if ok == '+' else (ALARM if ok == '-' else MUTED)
        text(d, (x, y), {'+': '✓', '-': '✗', '=': ' '}[ok], col, px, True)
        text(d, (x + 18, y), s, INK if ok != '=' else MUTED, px)
        y += px + 8
    return y


def main(out):
    W = 1280
    img = Image.new('RGB', (W, 2150), BG)
    d = ImageDraw.Draw(img, 'RGBA')
    text(d, (24, 22), 'B+   ×   C   →   B+C', INK, 40, True)
    text(d, (26, 76), 'TV HUD, ElvUI profile Bonhomme-TV-Desk (Enthalpic + Energetic).  Schematic: boxes and colours, not game art.', MUTED, 16)

    # row 1: B+ and C
    for i, (key, title, rows) in enumerate((
        ('B+', 'B+  (installed now)', [('+', 'frames 84 high, clear portrait (75 %)'), ('+', 'one colour language; cast names its target'),
                                       ('+', 'party fades, friendly plates name only'), ('-', 'mob on you = same red as idle mobs'),
                                       ('-', 'gold glow on target competes with gold "act"')]),
        ('C', 'C  (proposal)', [('+', 'violet = mob on you, apart from idle red'), ('+', 'teal glow = your target ("where")'),
                                ('+', 'bigger enemy bars and your DoTs on them'), ('+', 'your own plate lean: cast + big debuffs'),
                                ('-', 'frames 64, portrait 40 %; target cast off')]))):
        x = 20 + i * 630
        text(d, (x, 118), title, INK, 22, True)
        h = screen(img, x, 152, 610, key, 11, notes=False)
        bullets(d, x, 152 + h + 12, rows, 14)
    # merge arrows
    y = 640
    d.line([(325, y), (325, y + 26), (640, y + 26)], fill=MUTED, width=3)
    d.line([(955, y), (955, y + 26), (640, y + 26)], fill=MUTED, width=3)
    d.polygon([(628, y + 40), (652, y + 40), (640, y + 56)], fill=MUTED)
    # row 2: merge
    text(d, (20, 708), 'B+C  (merge: B+ layout and colours, C\'s nameplates)', INK, 24, True)
    text(d, (20, 742), 'Built and checked on your installed B+: 19 values change, all in the TV profile. Not installed.', MUTED, 16)
    hm = screen(img, 20, 776, 1240, 'B+C', 15, tags=True)
    y = 776 + hm + 18
    x = 20
    for lab, col in (('violet = mob on you', VIOLET), ('gold = act now (kick, threat shifting, procs)', GOLD),
                     ('teal = you / where (target, guide arrow)', TEAL), ('green = safe, friendly', GREEN),
                     ('dim red = hostile, not engaged', DIMRED), ('grey = nothing to do', MUTED)):
        d.rectangle([x, y + 3, x + 14, y + 17], fill=col)
        text(d, (x + 20, y), lab, INK, 15)
        x += 26 + d.textlength(lab, font=F(15)) + 18
        if x > 1000:
            x, y = 20, y + 26
    y += 34
    text(d, (20, y), 'violet also marks progress (rested icon, guide level band): never on a plate, so the two never meet.', MUTED, 14)
    y += 40
    # row 3: ledger
    cols = (('From C  (19 values)', TEAL, [('+', 'mob on you: violet'), ('+', 'target glow: teal'), ('+', 'idle hostile: your dim red'),
                                           ('+', 'enemy bars 20 high, smooth'), ('+', 'your DoTs on mobs 28 x 22'),
                                           ('+', 'own plate 170 x 16, cast 20 high'), ('+', 'debuffs on you 30 x 24')]),
            ('Kept from B+  (82 of its 91)', GOLD, [('+', 'frames 84, portrait 75 %'), ('+', 'gold kick / teal you / green safe'),
                                    ('+', 'cast bar names its target'), ('+', 'party fade, name-only friends'),
                                    ('+', 'target cast bar (backup)'), ('+', 'bars + chat fade, guide card')]),
            ('Left out of C', ALARM, [('-', 'frames 64: you asked taller'), ('-', 'portrait 40 %: you asked clearer'),
                                      ('-', 'target cast bar off: a caster'), ('=', '  behind you would vanish'),
                                      ('=', '  (off-screen plates are hidden)'), ('-', '3 values already ElvUI defaults')]))
    for i, (head, col, rows) in enumerate(cols):
        x0 = 20 + i * 420
        d.rectangle([x0, y, x0 + 400, y + 4], fill=col)
        text(d, (x0, y + 14), head, INK, 19, True)
        bullets(d, x0, y + 46, rows, 14)
    img = img.crop((0, 0, W, y + 46 + 7 * 22 + 30))
    img.save(out, optimize=True)
    print(out, img.size)


if __name__ == '__main__':
    main(sys.argv[1])
