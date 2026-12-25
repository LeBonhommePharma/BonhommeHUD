"""Makes the three font files of BonhommeHUD's combat text: addons/BonhommeHUD/fonts/Number.ttf, Line.ttf and Edge.ttf.

usage: python3 tools/text_fonts.py [FOLDER]          (FOLDER: where they go; else into the addon)
needs: numpy   (only to make them again; the addon and its checks need nothing)

Why three files. The game can draw a black outline round a text, thin or thick, and no other. A coloured one was made of six more copies
of the text, each moved a little, until 1.33.1. Here the outline is a letter shape of its own: Edge has, for every letter, the band that
lies round it, and Line the thin black band between the two. All three files give a letter the same width and the same place in it, so the
number, its line and its outline are the same text at the same spot, in one piece at any size and wherever it moves.

The letters are read from Number.ttf itself and stay as they are: Manrope at its heaviest (the body face of the Bonhomme design system), a
tenth narrower. How they were taken from Manrope, with fontTools, is in this file's version of 23 Dec 2026 (BonhommeHUD 1.33.1). Manrope is
under the SIL Open Font License, and so are these three (fonts/OFL.txt).

What the game does with a letter, and what follows from it (25 Dec 2026). Read from LP's own screenshots of 24 Dec, letter by letter:
the next letter starts at the whole pixels of this one's width, and one more, wherever its shape ends; and a font's height is its em. Three
rewrites of older clients that others published say the same, and two things more: a letter is drawn into a cell as high as the em, and a
text is as wide as the shape of its last letter reaches. So:
  - An outline may reach out of a letter's width, over the outline beside it: nothing is pushed aside.
  - The em is TALL times the size of the letters, so that an outline has room in it above and below. Text.lua asks for a height as much larger.
  - Every letter is as wide a shape in all three files: STAY, a line of no height, reaches as far in Number and Line as the outline in Edge.
    Without it the three texts would each be as wide as their own last letter, and one that hangs by its right side or its middle would
    stand a few pixels off its outline.
"""
import math
import multiprocessing
import pathlib
import struct
import sys

import numpy as np

SIZE = 2000                       # the letters' own size, in units of the files: what a "part of the height" below is a part of
TALL = 1.8                        # the em, in heights of the letters (Text.lua: TALL)
LINE, EDGE = 0.095, 0.21          # how far the line and the outline reach out from the letter, in parts of the height (0.045 and 0.11 until 1.40.0)
SIDE = 0.11                       # what a digit, a sign or a capital has free beside it in its own width: the rest of its outline lies on its neighbour's
LAP = 0.02                        # how far each band goes under what lies on it, so that no gap shows between them
MIDDLE = 0.36                     # half the height of a digit: the middle of a digit is the middle of the line
FIRST = '-+('                     # what a line starts with: its outline is inside its width on the left
FREE = 'abcdefghijklmnopqrstuvwxyz' + ''.join(map(chr, range(0xDF, 0x100)))          # small letters keep the place they have
VERSION = '2.0'


# ---- the shapes: a letter as closed lines, and what lies at a distance round it

def flat(contour, steps=12):
    """a contour of a file, [(x, y, on the curve)], as a closed line of many short pieces"""
    pts = []
    n = len(contour)
    for i, (x, y, on) in enumerate(contour):
        pts.append((x, y, on))
        x2, y2, on2 = contour[(i + 1) % n]
        if not on and not on2:
            pts.append(((x + x2) / 2, (y + y2) / 2, 1))
    k = next(i for i, p in enumerate(pts) if p[2])
    pts = pts[k:] + pts[:k] + [pts[k]]
    out, i = [], 0
    while i < len(pts) - 1:
        a = pts[i]
        if pts[i + 1][2]:
            out.append(a[:2])
            i += 1
        else:
            c, b = pts[i + 1], pts[i + 2]
            for s in range(steps):
                t = s / steps
                out.append(tuple((1 - t) ** 2 * a[j] + 2 * t * (1 - t) * c[j] + t * t * b[j] for j in (0, 1)))
            i += 2
    line = np.array(out, float)
    return line[np.any(line != np.roll(line, 1, 0), axis=1)]


def inside(lines, p):
    """for each point: how often the lines go round it"""
    wind = np.zeros(len(p), int)
    for line in lines:
        a, b = line, np.roll(line, -1, 0)
        for (x1, y1), (x2, y2) in zip(a, b):
            if y1 == y2:
                continue
            up = (p[:, 1] >= min(y1, y2)) & (p[:, 1] < max(y1, y2))
            wind += up * ((x1 + (p[:, 1] - y1) * (x2 - x1) / (y2 - y1)) > p[:, 0]) * (1 if y2 > y1 else -1)
    return wind


def nearest(lines, p):
    """for each point: the nearest one on the lines"""
    a = np.concatenate(lines)
    d = np.concatenate([np.roll(x, -1, 0) for x in lines]) - a
    size = (d ** 2).sum(1)
    out = np.empty_like(p)
    for i in range(0, len(p), 4000):
        q = p[i:i + 4000]
        t = np.clip(((q[:, None, :] - a) * d).sum(2) / size, 0, 1)
        at = a + t[..., None] * d
        k = ((q[:, None, :] - at) ** 2).sum(2).argmin(1)
        out[i:i + 4000] = at[np.arange(len(q)), k]
    return out


def outer(lines):
    """the lines that go round a shape from outside: its holes are left out"""
    out = []
    for i, line in enumerate(lines):
        others = [x for j, x in enumerate(lines) if j != i]
        if not others or not inside(others, line[:1])[0]:
            out.append(line)
    return out


GRID, WIDE = 10, 8                # the narrow grid the lines are found on, in units, and how much wider the first look is


def around(lines, reach):
    """the closed lines at a distance from a shape, outside it (reach > 0) or inside it (reach < 0), each as pieces between its corners:
    (points, the direction of the line at each)"""
    every = np.concatenate(lines)
    lo, hi = every.min(0) - max(reach, 0) - 3 * GRID, every.max(0) + max(reach, 0) + 3 * GRID
    n = [int((hi[k] - lo[k]) // (GRID * WIDE)) + 2 for k in (0, 1)]
    xs, ys = (lo[k] + 0.37 + np.arange(n[k] * WIDE + 1) * GRID for k in (0, 1))

    def field(at):
        far = np.sqrt(((nearest(lines, at) - at) ** 2).sum(1))
        return np.where(inside(lines, at) != 0, -far, far) - reach
    # first on a wide grid, then on the narrow one where the line can be; elsewhere the wide one says on which side of it a point is
    first = field(np.stack(np.meshgrid(xs[::WIDE], ys[::WIDE]), 2).reshape(-1, 2)).reshape(n[1] + 1, n[0] + 1)
    row, col = (np.minimum((np.arange(n[k] * WIDE + 1) + WIDE // 2) // WIDE, n[k]) for k in (1, 0))
    f = first[np.ix_(row, col)].copy()
    j, i = np.nonzero(np.abs(f) <= GRID * WIDE)
    f[j, i] = field(np.stack([xs[i], ys[j]], 1))
    # where the line crosses the grid, square by square, the shape on the right of the way
    next_ = {}
    cross = {}

    def cut(j, i, dj, di):
        key = (j, i, dj, di)
        if key not in cross:
            t = f[j, i] / (f[j, i] - f[j + dj, i + di])
            cross[key] = (xs[i] + t * di * GRID, ys[j] + t * dj * GRID)
        return key
    neg = f < 0
    mixed = np.argwhere((neg[:-1, :-1] != neg[1:, :-1]) | (neg[:-1, :-1] != neg[:-1, 1:]) | (neg[:-1, :-1] != neg[1:, 1:]))
    for j, i in mixed:
        ring = [((j, i), (0, 1)), ((j, i + 1), (1, 0)), ((j + 1, i), (0, 1)), ((j, i), (1, 0))]          # bottom, right, top, left
        a, b, c, d = neg[j, i], neg[j, i + 1], neg[j + 1, i + 1], neg[j + 1, i]
        ends = [(ring[0], a, b), (ring[1], b, c), (ring[2], c, d), (ring[3], d, a)]          # going round against the clock
        ins = [cut(*e[0][0], *e[0][1]) for e in ends if e[1] and not e[2]]
        outs = [cut(*e[0][0], *e[0][1]) for e in ends if not e[1] and e[2]]
        if len(ins) == 2:          # two corners each way: the middle of the square says which belong together
            k = [cut(*e[0][0], *e[0][1]) for e in ends]
            for s in (0, 2) if ends[0][1] else (1, 3):
                next_[k[s]] = k[(s + (1 if f[j:j + 2, i:i + 2].mean() < 0 else -1)) % 4]
        else:
            next_[ins[0]] = outs[0]
    loops = []
    while next_:
        k, n = next_.popitem()
        loop = [k]
        while n != k:
            loop.append(n)
            n = next_.pop(n)
        loops.append(np.array([cross[x] for x in loop]))
    done = []
    for loop in loops:
        if len(loop) < 8:          # smaller than anything one can see
            continue
        near = nearest(lines, loop)
        way = loop - near
        size = np.sqrt((way ** 2).sum(1))[:, None]
        way = way / size * (1 if reach > 0 else -1)          # away from the shape
        pts = near + way * reach
        along = np.stack([-way[:, 1], way[:, 0]], 1)
        if (along * (np.roll(pts, -1, 0) - np.roll(pts, 1, 0))).sum() < 0:
            along = -along
        done.append(pieces(pts, along))
    return done


def turn(u, v):
    return math.atan2(u[0] * v[1] - u[1] * v[0], u[0] * v[0] + u[1] * v[1])


def meet(p, u, q, v):
    den = u[0] * v[1] - u[1] * v[0]
    if abs(den) < 1e-6:
        return (p + q) / 2
    t = ((q[0] - p[0]) * v[1] - (q[1] - p[1]) * v[0]) / den
    return np.array([p[0] + t * u[0], p[1] + t * u[1]])


def halves(p, a):
    """a piece cut again where it is farthest left, right, up or down: with a point of the curve there, and its hands along the edge, the
    box round the points is the box round the shape, which is what the game measures"""
    p, a, out, start = p.copy(), a.copy(), [], 0
    for i in range(1, len(p) - 1):
        for k in (0, 1):
            if a[i - 1][k] * a[i][k] < 0 or a[i][k] == 0 and a[i - 1][k] != 0:
                m = i if abs(a[i][k]) < abs(a[i - 1][k]) else i - 1
                a[m] = [0, math.copysign(1, a[m][1])] if k == 0 else [math.copysign(1, a[m][0]), 0]
                if start < m < len(p) - 1:
                    out.append((p[start:m + 1], a[start:m + 1]))
                    start = m
    return out + [(p[start:], a[start:])]


def pieces(pts, along):
    """a closed line cut at its corners, the corner itself worked out from both sides"""
    keep = np.sqrt(((np.roll(pts, -1, 0) - pts) ** 2).sum(1)) > 0.5
    pts, along = pts[keep], along[keep]
    n = len(pts)
    corners = []
    for i in range(n):
        j = (i + 1) % n
        gap = math.dist(pts[i], pts[j])
        if abs(turn(along[i], along[j])) > 0.2 + gap / 60:
            corners.append(i)
    if not corners:
        k = int(np.abs(along[:, 0]).argmin())          # from where it goes straight up or down
        pts, along = np.roll(pts, -k, 0), np.roll(along, -k, 0)
        along[0] = [0, math.copysign(1, along[0][1])]
        return halves(np.concatenate([pts, pts[:1]]), np.concatenate([along, along[:1]]))
    out = []
    at = []
    for i in corners:
        j = (i + 1) % n
        c = meet(pts[i], along[i], pts[j], along[j])
        if max(math.dist(c, pts[i]), math.dist(c, pts[j])) > 4 * GRID:
            c = (pts[i] + pts[j]) / 2
        at.append(c)
    for k, i in enumerate(corners):
        e = corners[(k + 1) % len(corners)]
        idx = [(i + 1 + s) % n for s in range(((e - i - 1) % n) + 1)]
        p, a = pts[idx], along[idx]
        out += halves(np.concatenate([[at[k]], p, [at[(k + 1) % len(corners)]]]), np.concatenate([a[:1], a, a[-1:]]))
    return out


def curves(parts, fit=0.7):
    """the pieces as few curves of a font file: a contour, [(x, y, on the curve)]"""
    out = []
    for pts, along in parts:
        i, last = 0, len(pts) - 1
        while i < last:
            def tried(j):
                a, b, u, v = pts[i], pts[j], along[i], along[j]
                bend = turn(u, v)
                mid = pts[i + 1:j]
                chord = b - a
                size = math.hypot(*chord) or 1e-9
                if not len(mid) or np.abs((mid[:, 0] - a[0]) * chord[1] - (mid[:, 1] - a[1]) * chord[0]).max() / size < fit / 2:
                    return ('line',) if abs(bend) < 0.12 or not len(mid) else None
                if abs(bend) < 0.01 or abs(bend) > 1.6:
                    return None
                c = meet(a, u, b, v)
                if (c - a) @ u <= 0 or (b - c) @ v <= 0:
                    return None
                t = np.linspace(0, 1, 25)[:, None]
                q = (1 - t) ** 2 * a + 2 * t * (1 - t) * c + t * t * b
                d = q[1:] - q[:-1]
                s = np.clip(((mid[:, None] - q[:-1]) * d).sum(2) / np.maximum((d ** 2).sum(1), 1e-9), 0, 1)
                off = np.sqrt((((q[:-1] + s[..., None] * d) - mid[:, None]) ** 2).sum(2)).min(1).max()
                return ('curve', c) if off < fit else None
            best, how = i + 1, ('line',)
            step, j = 1, i + 1
            while step:          # further and further, then the last one that fits
                j = min(best + step, last)
                got = tried(j) if j > best else None
                if got:
                    best, how, step = j, got, step * 2
                    if best == last:
                        break
                else:
                    step //= 2
            out.append((pts[i][0], pts[i][1], 1))
            if how[0] == 'curve':
                out.append((how[1][0], how[1][1], 0))
            i = best
    ints = []
    for x, y, on in out:
        p = (round(float(x)), round(float(y)), on)
        if not ints or ints[-1][:2] != p[:2]:
            ints.append(p)
    return ints


def area(contour):
    p = [q[:2] for q in contour]
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) / 2


def ways(contours, solid):
    """the contours with their outer ones going the way of the clock (solid) or against it (a hole)"""
    out = []
    lines = [flat(c) for c in contours]
    for i, c in enumerate(contours):
        deep = sum(inside([x], lines[i][:1])[0] != 0 for j, x in enumerate(lines) if j != i)
        clock = (deep % 2 == 0) == solid
        out.append(c if (area(c) < 0) == clock else [c[0]] + c[:0:-1])
    return out


# ---- the files

def read(path):
    b = path.read_bytes()
    n = struct.unpack('>H', b[4:6])[0]
    t = {b[12 + 16 * i:16 + 16 * i].decode(): struct.unpack('>II', b[20 + 16 * i:28 + 16 * i]) for i in range(n)}
    return {k: b[o:o + s] for k, (o, s) in t.items()}


def letters(t):
    glyphs = struct.unpack('>H', t['maxp'][4:6])[0]
    long, wide = struct.unpack('>h', t['head'][50:52])[0], struct.unpack('>H', t['hhea'][34:36])[0]
    loca = struct.unpack('>%d%s' % (glyphs + 1, 'I' if long else 'H'), t['loca'][:(glyphs + 1) * (4 if long else 2)])
    loca = [x if long else 2 * x for x in loca]
    out = []
    for i in range(glyphs):
        adv = struct.unpack('>H', t['hmtx'][4 * min(i, wide - 1):4 * min(i, wide - 1) + 2])[0]
        b, contours = t['glyf'][loca[i]:loca[i + 1]], []
        if b:
            n = struct.unpack('>h', b[:2])[0]
            ends = struct.unpack('>%dH' % n, b[10:10 + 2 * n])
            o = 10 + 2 * n
            o += 2 + struct.unpack('>H', b[o:o + 2])[0]
            flags = []
            while len(flags) <= ends[-1]:
                x = b[o]
                o += 1
                flags.append(x)
                if x & 8:
                    flags += [x] * b[o]
                    o += 1
            both = []
            for short, same in ((2, 16), (4, 32)):
                v, col = 0, []
                for x in flags:
                    if x & short:
                        v += b[o] if x & same else -b[o]
                        o += 1
                    elif not x & same:
                        v += struct.unpack('>h', b[o:o + 2])[0]
                        o += 2
                    col.append(v)
                both.append(col)
            pts = [(x, y, x3 & 1) for x, y, x3 in zip(both[0], both[1], flags)]
            contours = [pts[a:e + 1] for a, e in zip((0,) + tuple(e + 1 for e in ends[:-1]), ends)]
        # a line of no height is no part of the letter: STAY, when the file is one of these already
        out.append((adv, [c for c in contours if len({p[1] for p in c}) > 1]))
    return out


def chars(t):
    cmap, out = t['cmap'], {}
    for k in range(struct.unpack('>H', cmap[2:4])[0]):
        o = struct.unpack('>I', cmap[8 + 8 * k:12 + 8 * k])[0]
        if struct.unpack('>H', cmap[o:o + 2])[0] != 4:
            continue
        s = struct.unpack('>H', cmap[o + 6:o + 8])[0] // 2
        col = [struct.unpack('>%dH' % s, cmap[p:p + 2 * s]) for p in (o + 14, o + 16 + 2 * s, o + 16 + 4 * s, o + 16 + 6 * s)]
        for i in range(s):
            for c in range(col[1][i], col[0][i] + 1):
                p = o + 16 + 6 * s + 2 * i + col[3][i] + 2 * (c - col[1][i])
                g = (c + col[2][i]) & 0xFFFF if col[3][i] == 0 else struct.unpack('>H', cmap[p:p + 2])[0]
                if g and c != 0xFFFF:
                    out[c] = g
    return out


def packed(contours):
    pts = [p for c in contours for p in c]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    ends, n = [], -1
    for c in contours:
        n += len(c)
        ends.append(n)
    flags, bx, by = [], b'', b''
    px = py = 0
    for x, y, on in pts:
        f = 1 if on else 0
        for d, short, same in ((x - px, 2, 16), (y - py, 4, 32)):
            if d == 0:
                f |= same
                raw = b''
            elif abs(d) < 256:
                f |= short | (same if d > 0 else 0)
                raw = bytes([abs(d)])
            else:
                raw = struct.pack('>h', d)
            if short == 2:
                bx += raw
            else:
                by += raw
        flags.append(f)
        px, py = x, y
    bf, i = b'', 0
    while i < len(flags):
        n = 1
        while i + n < len(flags) and flags[i + n] == flags[i] and n < 256:
            n += 1
        bf += bytes([flags[i] | 8, n - 1]) if n > 2 else bytes([flags[i]]) * n
        i += n
    out = struct.pack('>h4h', len(contours), min(xs), min(ys), max(xs), max(ys)) + struct.pack('>%dH' % len(ends), *ends) + b'\0\0' + bf + bx + by
    return out + b'\0' * (-len(out) % 4), (min(xs), min(ys), max(xs), max(ys))


def write(path, t, glyphs, name):
    """glyphs: [(width, contours)]; everything else comes from the file the letters came from"""
    em = round(SIZE * TALL)
    up = round(em / 2 + MIDDLE * SIZE)
    down = em - up
    glyf, loca, hmtx, boxes = b'', [0], b'', []
    for adv, contours in glyphs:
        if contours:
            raw, box = packed(contours)
            glyf += raw
            boxes.append((adv, box))
            hmtx += struct.pack('>Hh', adv, box[0])
        else:
            hmtx += struct.pack('>Hh', adv, 0)
        loca.append(len(glyf))
    t = dict(t)
    t['glyf'], t['loca'], t['hmtx'] = glyf, struct.pack('>%dI' % len(loca), *loca), hmtx
    head = bytearray(t['head'])
    head[8:12] = b'\0' * 4
    head[18:20] = struct.pack('>H', em)
    head[36:44] = struct.pack('>4h', min(b[0] for _, b in boxes), min(b[1] for _, b in boxes), max(b[2] for _, b in boxes), max(b[3] for _, b in boxes))
    head[50:52] = struct.pack('>h', 1)
    t['head'] = bytes(head)
    hhea = bytearray(t['hhea'])
    hhea[4:18] = struct.pack('>3hH3h', up, -down, 0, max(a for a, _ in glyphs), min(b[0] for _, b in boxes), min(a - b[2] for a, b in boxes), max(b[2] for _, b in boxes))
    hhea[34:36] = struct.pack('>H', len(glyphs))
    t['hhea'] = bytes(hhea)
    os2 = bytearray(t['OS/2'])
    os2[2:4] = struct.pack('>h', round(sum(a for a, _ in glyphs if a) / sum(1 for a, _ in glyphs if a)))
    os2[68:78] = struct.pack('>3h2H', up, -down, 0, up, down)
    t['OS/2'] = bytes(os2)
    maxp = bytearray(t['maxp'])
    maxp[6:10] = struct.pack('>2H', max(sum(map(len, c)) for _, c in glyphs), max(len(c) for _, c in glyphs))
    t['maxp'] = bytes(maxp)
    n, s = struct.unpack('>2H', t['name'][2:6])
    rows = [struct.unpack('>6H', t['name'][6 + 12 * i:18 + 12 * i]) for i in range(n)]
    family = 'Bonhomme Text ' + name
    new = {1: family, 3: family + ' ' + VERSION, 4: family, 5: 'Version ' + VERSION, 6: family.replace(' ', '')}
    recs, store = b'', b''
    for r in rows:
        raw = new[r[3]].encode('utf-16-be') if r[3] in new else t['name'][s + r[5]:s + r[5] + r[4]]
        recs += struct.pack('>6H', *r[:4], len(raw), len(store))
        store += raw
    t['name'] = struct.pack('>3H', 0, n, 6 + len(recs)) + recs + store
    total = lambda b: sum(struct.unpack('>%dI' % (len(b + b'\0' * (-len(b) % 4)) // 4), b + b'\0' * (-len(b) % 4))) & 0xFFFFFFFF          # noqa: E731
    k = int(math.log2(len(t)))
    out = struct.pack('>I4H', 0x00010000, len(t), 16 << k, k, 16 * len(t) - (16 << k))
    o, body = 12 + 16 * len(t), b''
    for tag in sorted(t):
        out += tag.encode() + struct.pack('>3I', total(t[tag]), o + len(body), len(t[tag]))
        body += t[tag] + b'\0' * (-len(t[tag]) % 4)
    whole = bytearray(out + body)
    at = next(struct.unpack('>I', whole[20 + 16 * i:24 + 16 * i])[0] for i in range(len(t)) if whole[12 + 16 * i:16 + 16 * i] == b'head')
    whole[at + 8:at + 12] = struct.pack('>I', (0xB1B0AFBA - total(bytes(whole))) & 0xFFFFFFFF)
    path.write_bytes(whole)
    return len(whole)


def make(contours):
    """a letter's three shapes, as contours: itself, the line round it, the outline round that"""
    if not contours:
        return None
    lines = [flat(c) for c in contours]
    whole = outer(lines)
    ring = lambda where, reach: [curves(p) for p in around(where, reach * SIZE)]          # noqa: E731
    return {'Number': contours,          # as they are
            'Line': ways(ring(whole, LINE), True) + ways(ring(lines, -LAP), False),
            'Edge': ways(ring(whole, EDGE), True) + ways(ring(whole, LINE - LAP), False)}


def main(folder=None):
    home = pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD' / 'fonts'
    t = read(home / 'Number.ttf')
    was, code = letters(t), chars(t)
    free, first = {code[ord(c)] for c in FREE}, {code[ord(c)] for c in FIRST}
    glyphs = {'Number': [], 'Line': [], 'Edge': []}
    with multiprocessing.Pool() as pool:
        every = pool.map(make, [contours for _, contours in was], 4)
    for g, (adv, contours) in enumerate(was):
        if not contours:
            for x in glyphs.values():
                x.append((adv, []))
            continue
        left, right = min(p[0] for c in contours for p in c), max(p[0] for c in contours for p in c)
        shift = 0
        if g not in free:
            before = round((EDGE if g in first else SIDE) * SIZE) + 2
            shift, adv = before - left, before + right - left + round(SIDE * SIZE) + 2
        shapes = every[g]
        ends = [f(p[0] for c in shapes['Edge'] for p in c) for f in (min, max)]
        for name, shape in shapes.items():
            ys = [p[1] for c in shape for p in c]
            if name != 'Edge':          # STAY
                y = (min(ys) + max(ys)) // 2
                shape = shape + [[(ends[0], y, 1), (ends[1], y, 1), ((ends[0] + ends[1]) // 2, y, 1)]]
            glyphs[name].append((adv, [[(x + shift, y, on) for x, y, on in c] for c in shape]))
    out = pathlib.Path(folder) if folder else home
    for name, x in glyphs.items():
        print('%s: %d letters, %d bytes' % (out / (name + '.ttf'), len(code), write(out / (name + '.ttf'), t, x, name)))


if __name__ == '__main__':
    main(*sys.argv[1:2])
