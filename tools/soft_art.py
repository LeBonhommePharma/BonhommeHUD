"""Makes the pictures that cut the rest of the screen round (addons/BonhommeHUD/Soft.lua and Windows.lua), beside Round.tga (tools/round_art.py).

usage: python3 tools/soft_art.py [--check]          (--check: write nothing, exit 1 when a file is not what this makes)

A mask lets through what is white in it. The game stretches a mask to the size it is given and, past its edge, goes on with its last
row or column (the wrap "CLAMP"). So a corner whose far sides are white cuts that corner and leaves the rest of a bar of any length alone.
  EndL, EndR, EndT, EndB     the end of a bar: half a circle, 16 x 32 (upright bars: 32 x 16)
  SideL, SideR               the side of a taller piece: two corners of a fifth of its height, 16 x 64
  CutTL, CutTR, CutBL, CutBR     one corner: a quarter of a circle, 16 x 16 (Windows.lua draws it as a picture, for a window's ground)
  ArcTL, ArcTR, ArcBL, ArcBR     the edge round that corner, a picture and no mask: a sixth of it thick, 2 pixels of 12 on a 4K screen
  Hole                       an icon's inside, cut out of its edge: 64 x 64 with 4 white pixels round it
  HoleL, HoleR               the inside of a panel, a side at a time, cut out of its edge: 16 x 64 with 4 white pixels above, below and outside
32 bits, no compression. Each pixel is worked out from 16 x 16 points, so no curve has steps."""
import math
import pathlib
import struct
import sys

FINE = 16
OUT = pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD' / 'art'


def box(x, y, x0, y0, x1, y1, r):
    """Is this point in the box, with corners of radius r?"""
    if not (x0 <= x <= x1 and y0 <= y <= y1):
        return False
    dx, dy = max(x0 + r - x, x - (x1 - r), 0), max(y0 + r - y, y - (y1 - r), 0)
    return dx * dx + dy * dy <= r * r


FAR = 1000
RING = 16 / 6
SHAPES = {
    'EndL': (16, 32, lambda x, y: box(x, y, 0, 0, FAR, 32, 16)),
    'EndT': (32, 16, lambda x, y: box(x, y, 0, 0, 32, FAR, 16)),
    'SideL': (16, 64, lambda x, y: box(x * .8, y, 0, 0, FAR, 64, 12.8)),          # 16 across and 12.8 down come out as wide as they are high
    'CutTL': (16, 16, lambda x, y: box(x, y, 0, 0, FAR, FAR, 16)),
    'ArcTL': (16, 16, lambda x, y: box(x, y, 0, 0, FAR, FAR, 16) and not box(x, y, RING, RING, FAR, FAR, 16 - RING)),
    'Hole': (64, 64, lambda x, y: not box(x, y, 4, 4, 60, 60, 56 * .18)),
    'HoleL': (16, 64, lambda x, y: not box(x * .915, y, 4, 4, FAR, 60, 56 * .19)),          # 16 across are 14.64 down: the 4 and a corner of .19
}
for name, (w, h, f) in list(SHAPES.items()):          # the other sides are the same, turned over
    if name in ('EndL', 'SideL', 'HoleL'):
        SHAPES[name[:-1] + 'R'] = (w, h, lambda x, y, f=f, w=w: f(w - x, y))
    if name == 'EndT':
        SHAPES['EndB'] = (w, h, lambda x, y, f=f, h=h: f(x, h - y))
    if name in ('CutTL', 'ArcTL'):
        SHAPES[name[:-2] + 'TR'] = (w, h, lambda x, y, f=f, w=w: f(w - x, y))
        SHAPES[name[:-2] + 'BL'] = (w, h, lambda x, y, f=f, h=h: f(x, h - y))
        SHAPES[name[:-2] + 'BR'] = (w, h, lambda x, y, f=f, w=w, h=h: f(w - x, h - y))


def picture(name):
    w, h, f = SHAPES[name]
    out = bytearray(struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28))
    for y in range(h):
        for x in range(w):
            n = sum(f(x + (i + .5) / FINE, y + (j + .5) / FINE) for i in range(FINE) for j in range(FINE))
            out += bytes((255, 255, 255, math.floor(255 * n / FINE ** 2 + .5)))
    return bytes(out)


if __name__ == '__main__':
    check, bad = '--check' in sys.argv, 0
    for name in sorted(SHAPES):
        path, made = OUT / (name + '.tga'), picture(name)
        if check:
            same = path.is_file() and path.read_bytes() == made
            bad += not same
            print('%s: %s' % (path.name, 'as made' if same else 'is not what tools/soft_art.py makes'))
        else:
            path.write_bytes(made)
            print('%s: %d bytes' % (path.name, len(made)))
    sys.exit(1 if bad else 0)
