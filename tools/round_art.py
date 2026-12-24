"""Makes addons/BonhommeHUD/art/Round.tga: a white square with softened corners, which cuts the corners off icons and their borders.

usage: python3 tools/round_art.py [--check]          (--check: write nothing, exit 1 when the file is not what this makes)

64 x 64, 32 bits, no compression. The corner's radius is a fifth of the side. The picture is laid over an icon as a mask, stretched to it,
so an icon of any size keeps the same shape. Each pixel is worked out from 16 x 16 points, so the curve has no steps.
"""
import pathlib
import struct
import sys

SIDE, RADIUS, FINE = 64, 0.2, 16
OUT = pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD' / 'art' / 'Round.tga'


def inside(x, y):
    r = SIDE * RADIUS
    dx, dy = max(r - x, x - (SIDE - r), 0), max(r - y, y - (SIDE - r), 0)
    return dx * dx + dy * dy <= r * r


def picture():
    out = bytearray(struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, SIDE, SIDE, 32, 0x28))
    for y in range(SIDE):
        for x in range(SIDE):
            n = sum(inside(x + (i + .5) / FINE, y + (j + .5) / FINE) for i in range(FINE) for j in range(FINE))
            out += bytes((255, 255, 255, round(255 * n / FINE ** 2)))
    return bytes(out)


if __name__ == '__main__':
    if '--check' in sys.argv:
        same = OUT.is_file() and OUT.read_bytes() == picture()
        print('%s: %s' % (OUT.name, 'as made' if same else 'is not what tools/round_art.py makes'))
        sys.exit(0 if same else 1)
    OUT.write_bytes(picture())
    print('%s: %d bytes' % (OUT, OUT.stat().st_size))
