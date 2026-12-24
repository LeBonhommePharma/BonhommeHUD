"""Makes the three font files of BonhommeHUD's combat text: addons/BonhommeHUD/fonts/Number.ttf, Line.ttf and Edge.ttf.

usage: python3 tools/text_fonts.py MANROPE [FOLDER]          (MANROPE: the variable font, .ttf or .woff2; Google Fonts has it)
needs: python3 -m pip install fonttools brotli skia-pathops   (only to make them again; the addon and its checks need nothing)

Why three files. The game can draw a black outline round a text, thin or thick, and no other. A coloured one was made of six more copies
of the text, each moved a little, until 1.33.1. Here the outline is a letter shape of its own: Edge has, for every letter, the band that
lies round it, and Line the thin black band between the two. All three files give a letter the same width and the same place in it, so the
number, its line and its outline are the same text at the same spot, in one piece at any size and wherever it moves.

Number is Manrope at its heaviest (the body face of the Bonhomme design system), a tenth narrower, and set so that the outline of a digit,
a sign or a capital does not reach into what stands beside it. Manrope is under the SIL Open Font License, and so are these three (fonts/OFL.txt).
"""
import pathlib
import sys

LINE, EDGE = 0.045, 0.11          # how far the line and the outline reach out from the letter, in parts of the text's height
LAP = 0.02                        # how far each band goes under what lies on it, so that no gap shows between them
SLIM, SPACE = 0.9, 0.07           # narrower than Manrope, so that a number stays as wide as it was without an outline; what a small letter gets beside its own width
FREE = 'abcdefghijklmnopqrstuvwxyz' + ''.join(map(chr, range(0xDF, 0x100)))          # small letters: their outlines run into each other, which reads as one word
CHARS = list(range(32, 127)) + list(range(0xA0, 0x100)) + [0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2026]
# does nothing, on purpose, and is longer than the 7 bytes under which a font counts as one without instructions: the font reader would
# then fit each file to the pixels by itself, the outline differently from its number
PREP = bytes([0xB8, 0x01, 0xFF, 0x85, 0xB0, 0x04, 0x8D, 0xB0, 0x04, 0x8D])


def main():
    import pathops
    from fontTools.pens.cu2quPen import Cu2QuPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    from fontTools.subset import Options, Subsetter
    from fontTools.ttLib import TTFont, newTable
    from fontTools.ttLib.tables.ttProgram import Program
    from fontTools.varLib.instancer import instantiateVariableFont

    def base():
        f = instantiateVariableFont(TTFont(sys.argv[1]), {'wght': 800})
        f.flavor = None
        o = Options(layout_features=[], name_IDs=['*'], notdef_outline=False, hinting=False, legacy_cmap=False)
        s = Subsetter(o)
        s.populate(unicodes=CHARS)
        s.subset(f)
        for t in f['cmap'].tables:
            t.cmap[0x202F] = t.cmap[0xA0]          # the narrow space some languages put into a large number
        for t in list(f.keys()):
            if t not in ('head', 'hhea', 'maxp', 'OS/2', 'hmtx', 'cmap', 'loca', 'glyf', 'name', 'post', 'GlyphOrder'):
                del f[t]
        return f

    def grow(p, r):
        s = pathops.Path(p)
        s.stroke(2 * abs(r), pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
        s.convertConicsToQuads(1.0)
        return pathops.op(p, s, pathops.PathOp.UNION if r > 0 else pathops.PathOp.DIFFERENCE)

    def closed(p):          # the outer shape alone: the hole of a 0 or an 8 is filled, with black, and takes no colour
        out = None
        for c in pathops.Path(p).contours:
            c = pathops.Path(c)
            c.simplify(fix_winding=True)
            out = c if out is None else pathops.op(out, c, pathops.PathOp.UNION)
        return out

    fonts = {'Number': base(), 'Line': base(), 'Edge': base()}
    first = fonts['Number']
    em, less = first['head'].unitsPerEm, pathops.PathOp.DIFFERENCE
    shapes = {}
    for n in first.getGlyphOrder():
        p = pathops.Path()
        first.getGlyphSet()[n].draw(TransformPen(p.getPen(glyphSet=first.getGlyphSet()), (SLIM, 0, 0, 1, 0, 0)))
        p.simplify(fix_winding=True)
        shapes[n] = p
    free = {first.getBestCmap()[ord(c)] for c in FREE}
    for n, p in shapes.items():
        width = first['hmtx'][n][0] * SLIM
        if not list(p.segments):
            for f in fonts.values():
                f['hmtx'][n] = (round(width), 0)
            continue
        s = closed(p)
        full = grow(s, EDGE * em)
        layers = {'Number': p, 'Line': pathops.op(grow(s, LINE * em), grow(p, -LAP * em), less), 'Edge': pathops.op(full, grow(s, (LINE - LAP) * em), less)}
        glyphs = {}
        for name, q in layers.items():
            q = pathops.Path(q)
            q.convertConicsToQuads(1.0)
            pen = TTGlyphPen(None)
            q.draw(Cu2QuPen(pen, 1.0))
            glyphs[name] = pen.glyph()
            glyphs[name].recalcBounds(None)
        shift, wide = 2 - glyphs['Edge'].xMin, glyphs['Edge'].xMax - glyphs['Edge'].xMin + 4
        if n in free:
            shift, wide = round(SPACE * em / 2), round(width + SPACE * em)
        for name, g in glyphs.items():
            g.coordinates.translate((shift, 0))
            g.recalcBounds(None)
            fonts[name]['glyf'][n] = g
            fonts[name]['hmtx'][n] = (wide, g.xMin)
    out = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path(__file__).resolve().parent.parent / 'addons' / 'BonhommeHUD' / 'fonts'
    for name, f in fonts.items():
        f['prep'] = newTable('prep')
        f['prep'].program = Program()
        f['prep'].program.fromBytecode(PREP)
        f['maxp'].maxStackElements, f['maxp'].maxZones = 8, 2
        whose = [str(r) for r in f['name'].names if r.nameID == 0][0]
        f['name'].names = []
        family = 'Bonhomme Text ' + name
        for i, text in {0: whose, 1: family, 2: 'Regular', 3: family + ' 1.0', 4: family, 5: 'Version 1.0', 6: family.replace(' ', ''),
                        13: 'This Font Software is licensed under the SIL Open Font License, Version 1.1.', 14: 'https://openfontlicense.org'}.items():
            f['name'].setName(text, i, 3, 1, 0x409)
        f['OS/2'].usWeightClass = 400
        f['head'].macStyle, f['OS/2'].fsSelection = 0, 0x40
        f['head'].created = f['head'].modified = 0
        f.recalcTimestamp = False
        f.save(out / (name + '.ttf'))
        print('%s: %d letters, %d bytes' % (out / (name + '.ttf'), len(f.getBestCmap()), (out / (name + '.ttf')).stat().st_size))


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main()
