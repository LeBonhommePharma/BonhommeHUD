"""BonhommeHUD 1.9.0: before and after of the player cast bar, the swing timer and the wand timer.

A mock-up drawn from the code (Swing.lua's sizes and colours, ElvUI's player cast bar as the profiles set it),
NOT a screenshot from the game. Run: python3 hud/swing/mockup.py [out.png]"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '..', 'figures', 'swing-cast-before-after.png')
FONTS = ['/mnt/skills/examples/canvas-design/canvas-fonts/JetBrainsMono-Regular.ttf',
         '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf']
FONT = next(f for f in FONTS if os.path.isfile(f))
BOLD = FONT.replace('Regular', 'Bold') if os.path.isfile(FONT.replace('Regular', 'Bold')) else FONT


def hx(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


INK, PAGE, TEXT, MUTED = hx('08091A'), hx('0E1024'), hx('E4E3F5'), hx('8D8CB0')
VIOLET, MINT, TANGERINE, MAGNESIUM, HELD, KICK = hx('8B5CF6'), hx('45E0A8'), hx('FF9300'), hx('DCDCE4'), hx('8E8E9E'), hx('E6E6E6')
PRIEST_WHITE, PALADIN_PINK, SHAMAN_BLUE = hx('FFFFFF'), hx('F58CBA'), hx('0070DE')
BEIGE = (214, 191, 166, 255)          # ElvUI's default cast bar text, 0.84 0.75 0.65
GAME = hx('1B2230')                   # a dark game scene behind the bars

S = 3                                 # 1 game pixel = 3 image pixels
W_BAR, H_CAST, H_T, GAP = 220, 18, 10, 2


def f(size, bold=False):
    return ImageFont.truetype(BOLD if bold else FONT, size)


def bar(d, x, y, w, h, frac, fill, back=(0, 0, 0, 255), left='', right='', tcol=MAGNESIUM, tsize=8, spark=True, ticks=0, latency=0.0):
    X, Y, Wd, Hd = x, y, w * S, h * S
    d.rectangle([X, Y, X + Wd, Y + Hd], fill=back)
    inner = (w - 2) * S
    fw = max(S, int(inner * frac))
    d.rectangle([X + S, Y + S, X + S + fw, Y + Hd - S], fill=fill)
    if latency > 0:                              # ElvUI's latency zone at the end of the bar
        lw = int(inner * latency)
        d.rectangle([X + S + inner - lw, Y + S, X + S + inner, Y + Hd - S], fill=(176, 79, 79, 150))
    for i in range(1, ticks + 1):                # channel ticks, 2 wide
        tx = X + S + int(inner * i / (ticks + 1))
        d.rectangle([tx - S, Y + S, tx + S, Y + Hd - S], fill=(20, 20, 26, 230))
    if spark and 0 < frac < 1:
        d.rectangle([X + S + fw - S, Y, X + S + fw + S, Y + Hd], fill=(255, 255, 255, 230))
    ft = f(tsize * S - 4)
    if left:
        d.text((X + 3 * S, Y + Hd / 2), left, font=ft, fill=tcol, anchor='lm')
    if right:
        d.text((X + Wd - 3 * S, Y + Hd / 2), right, font=ft, fill=tcol, anchor='rm')
    return Y + Hd


ROWS = [
    ('Entropic casts Mind Blast',      'priest'),
    ('Entropic gets kicked',           'kick'),
    ('Entropic channels Mind Flay',    'flay'),
    ('Entropic wands',                 'wand'),
    ('Entropic wands, then moves',     'held'),
    ('Enthalpic auto-attacks',         'pal'),
    ('Energetic auto-attacks',         'sham'),
]


def scene_before(d, x, y, kind):
    if kind == 'priest':
        bar(d, x, y, W_BAR, H_CAST, 0.62, PRIEST_WHITE, left='Mind Blast', right='0.6', tcol=BEIGE, tsize=10, latency=0.06)
    elif kind == 'kick':
        bar(d, x, y, W_BAR, H_CAST, 0.40, KICK, left='Interrupted', right='', tcol=BEIGE, tsize=10, spark=False)
        d.text((x + W_BAR * S + 14, y + H_CAST * S / 2), 'gone at once', font=f(22), fill=MUTED, anchor='lm')
    elif kind == 'flay':
        bar(d, x, y, W_BAR, H_CAST, 0.55, PRIEST_WHITE, left='Mind Flay', right='1.4', tcol=BEIGE, tsize=10, ticks=2, latency=0.06)
    elif kind in ('wand', 'held'):
        d.text((x, y + H_CAST * S / 2), 'no wand timer', font=f(26), fill=MUTED, anchor='lm')
    elif kind == 'pal':
        d.text((x, y + H_CAST * S / 2), 'no swing timer', font=f(26), fill=MUTED, anchor='lm')
    elif kind == 'sham':
        d.text((x, y + H_CAST * S / 2), 'no swing timer', font=f(26), fill=MUTED, anchor='lm')


def scene_after(d, x, y, kind):
    ty = y + (H_CAST + GAP) * S
    if kind == 'priest':
        bar(d, x, y, W_BAR, H_CAST, 0.62, VIOLET, left='Mind Blast', right='0.6', tsize=10, latency=0.06)
    elif kind == 'kick':
        bar(d, x, y, W_BAR, H_CAST, 0.40, KICK, left='Interrupted', right='', tcol=hx('15172A'), tsize=10, spark=False)
        d.text((x + W_BAR * S + 14, y + H_CAST * S / 2), 'held 0.5 s', font=f(22), fill=MUTED, anchor='lm')
    elif kind == 'flay':
        bar(d, x, y, W_BAR, H_CAST, 0.55, VIOLET, left='Mind Flay', right='1.4', tsize=10, ticks=2, latency=0.06)
    elif kind == 'wand':
        d.text((x, y + H_CAST * S / 2), 'cast bar hidden between casts', font=f(20), fill=MUTED, anchor='lm')
        bar(d, x, ty, W_BAR, H_T, 0.5, VIOLET, left='WAND', right='0.9')
    elif kind == 'held':
        d.text((x, y + H_CAST * S / 2), 'shot ready, you are moving', font=f(20), fill=MUTED, anchor='lm')
        bar(d, x, ty, W_BAR, H_T, 1.0, HELD, left='WAND', right='HELD', spark=False)
    elif kind == 'pal':
        d.text((x, y + H_CAST * S / 2), 'mint, from your last swing', font=f(20), fill=MUTED, anchor='lm')
        bar(d, x, ty, W_BAR, H_T, 0.35, MINT, left='SWING', right='2.3')
    elif kind == 'sham':
        d.text((x, y + H_CAST * S / 2), 'tangerine; off hand if you hold one', font=f(20), fill=MUTED, anchor='lm')
        bar(d, x, ty, W_BAR, H_T, 0.70, TANGERINE, left='SWING', right='1.1')
        bar(d, x, ty + (H_T + GAP) * S, W_BAR, H_T, 0.30, TANGERINE, left='OFF HAND', right='1.8')


def main():
    colw = W_BAR * S + 200
    labw = 470
    rowh = (H_CAST + 2 * (H_T + GAP) + 8) * S + 26
    top = 250
    Wimg = labw + 2 * colw + 80
    Himg = top + len(ROWS) * rowh + 150
    img = Image.new('RGBA', (Wimg, Himg), INK)
    d = ImageDraw.Draw(img)
    d.text((40, 40), 'BONHOMMEHUD 1.9.0  ·  CAST BAR, SWING TIMER, WAND TIMER', font=f(34, True), fill=TEXT)
    d.text((40, 92), 'Mock-up drawn from the code at 1 game pixel = 3 image pixels. Not a screenshot from the game.', font=f(22), fill=MUTED)
    cx1, cx2 = labw, labw + colw + 40
    d.text((cx1, 160), '1.8.1  NOW', font=f(28, True), fill=MUTED)
    d.text((cx2, 160), '1.9.0  PULL REQUEST', font=f(28, True), fill=TEXT)
    for i, (label, kind) in enumerate(ROWS):
        y = top + i * rowh
        d.rectangle([cx1 - 20, y - 10, cx1 + colw - 30, y + rowh - 20], fill=GAME)
        d.rectangle([cx2 - 20, y - 10, cx2 + colw - 30, y + rowh - 20], fill=GAME)
        d.text((40, y + H_CAST * S / 2), label.upper(), font=f(22, True), fill=TEXT, anchor='lm')
        scene_before(d, cx1, y, kind)
        scene_after(d, cx2, y, kind)
    ly = Himg - 110
    x = 40
    for name, col in (('Entropic  violet #8B5CF6', VIOLET), ('Enthalpic  mint #45E0A8', MINT), ('Energetic  tangerine #FF9300', TANGERINE),
                      ('held  grey #8E8E9E', HELD), ('kicked  white #E6E6E6', KICK)):
        d.rectangle([x, ly, x + 36, ly + 22], fill=col)
        d.text((x + 48, ly + 11), name.upper(), font=f(20), fill=TEXT, anchor='lm')
        x += 48 + int(d.textlength(name.upper(), font=f(20))) + 50
    d.text((40, ly + 50), 'Before: ElvUI class colour on your own bar (priest white, the same white as the kicked flash); no swing or wand timer.', font=f(20), fill=MUTED)
    os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
    img.convert('RGB').save(OUT, optimize=True)
    print(OUT, img.size)


if __name__ == '__main__':
    main()
