# -*- coding: utf-8 -*-
"""B+C with LP's highlight colour: the three teal highlights become the brand mint of thebonhomme.com.

Mint #45E0A8 is --mint in https://thebonhomme.com/tokens.css (palette v2, "brand primary"); that file lists the old
teal #22D3EE as retired. Not a class colour, so ElvUI's class-follow repaint cannot take it.
usage: python3 -I -B build.py <B+C ElvUI.lua> <out ElvUI.lua> <changes.json>"""
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('build_b', os.path.join(HERE, '..', 'B', 'build.py'))
B = importlib.util.module_from_spec(spec)
spec.loader.exec_module(B)
MINT, TEAL = B.rgb('#45e0a8'), B.rgb('#22d3ee')
D = []
for path, why in ((('general', 'valuecolor'), 'ElvUI highlight (value) colour = your mint'),
                  (('chat', 'tabSelectorColor'), 'selected chat tab = your mint'),
                  (('nameplates', 'colors', 'glowColor'), 'outline on your target\'s nameplate = your mint')):
    for k, n, o in zip('rgb', MINT, TEAL):
        D.append((path, k, '%g' % n, o, why, 'E1'))
B.CHANGES[:] = D
B.POSITIONAL[:] = []

if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    done, n_in, n_out = B.build(sys.argv[1], sys.argv[2], sys.argv[3])
    print('values changed on top of B+C:', len(done))
