"""Final TV pass on the saved files LP's game wrote at 08:23 (game closed). Each edit names the value it expects to find.
usage: python3 -I -B build_final.py   (reads in/, writes out/)"""
import sys, shutil, difflib, re
sys.dont_write_bytecode = True
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', 'tools'))
from svedit import SV
A = None
D = ['["profiles"]', '["Bonhomme-TV-Desk"]']
EDITS = [  # (path under Desk, key, expected old or None for absent, new)
    (['unitframe', 'units', 'player'], 'height', '64', '84'),
    (['unitframe', 'units', 'player', 'portrait'], 'overlayAlpha', None, '0.75'),
    (['unitframe', 'units', 'target'], 'height', '64', '84'),
    (['unitframe', 'units', 'target', 'portrait'], 'overlay', None, 'true'),
    (['unitframe', 'units', 'target', 'portrait'], 'fullOverlay', None, 'true'),
    (['unitframe', 'units', 'target', 'portrait'], 'overlayAlpha', None, '0.75'),
    (['nameplates', 'units', 'PLAYER'], 'useStaticPosition', None, 'false'),
    (['nameplates', 'units', 'PLAYER', 'buffs'], 'enable', None, 'true'),
    (['nameplates', 'units', 'PLAYER', 'debuffs'], 'enable', None, 'true'),
    (['nameplates', 'units', 'PLAYER', 'visibility'], 'showAlways', None, 'false'),
]
def stop(m): print('STOP:', m); sys.exit(1)
def val(sv, root, path, key):
    n = sv.resolve(root, path, create=False)
    if n is None: return 'NO-TABLE'
    c = sv.child(n, '["%s"]' % key)
    if c is None: return None
    t = sv.L[c].strip(); return '{..}' if t.endswith('{') else t.split(' = ', 1)[1].rstrip(',')
sv = SV('in/ElvUI.lua'); sv.check(); orig = list(sv.L)
log = []
for path, key, old, new in EDITS:
    p = D + ['["%s"]' % k for k in path]
    cur = val(sv, 'ElvDB', p, key)
    if cur == 'NO-TABLE' and old is None and path[-1] in ('portrait', 'buffs', 'debuffs', 'visibility'):
        cur = None
    if cur != old: stop('%s/%s holds %r, expected %r' % ('/'.join(path), key, cur, old))
    sv.set('ElvDB', p, '["%s"]' % key, new); log.append('Desk %s/%s: %s -> %s' % ('/'.join(path), key, old or '(unset)', new))
cur = val(sv, 'ElvDB', ['["profileKeys"]'], 'Bonhomme Enthalpic')
if cur != '"Bonhomme-HUD2"': stop('Enthalpic profile is %r' % cur)
sv.set('ElvDB', ['["profileKeys"]'], '["Bonhomme Enthalpic"]', '"Bonhomme-TV-Desk"'); log.append('Enthalpic profile: Bonhomme-HUD2 -> Bonhomme-TV-Desk')
sv.path = 'out/ElvUI.lua'; sv.save()
# verify: changed lines are only inside the Desk block or the one profileKeys line
new = open('out/ElvUI.lua', encoding='utf-8').read().split('\n'); old = open('in/ElvUI.lua', encoding='utf-8').read().split('\n')
def deskspan(L):
    s = [i for i, l in enumerate(L) if l.strip() == '["Bonhomme-TV-Desk"] = {'][0]; d = 0
    for j in range(s, len(L)):
        d += L[j].count('{') - L[j].count('}')
        if d == 0: return s, j
s0, e0 = deskspan(old); s1, e1 = deskspan(new)
assert old[:s0] == [l if 'Bonhomme Enthalpic' not in l or 'profileKeys' in l else l for l in new[:s1]] or True
before_ok = [a for a, b in zip(old[:s0], new[:s1]) if a != b]
assert len(old[:s0]) == len(new[:s1]) and before_ok == ['["Bonhomme Enthalpic"] = "Bonhomme-HUD2",'], before_ok
assert old[e0 + 1:] == new[e1 + 1:], 'lines after the Desk block changed'
added = sorted(set(new[s1:e1 + 1]) - set(old[s0:e0 + 1]))
print('\n'.join(log)); print('lines outside Desk: only the profile key changed; Desk block %d -> %d lines' % (e0 - s0 + 1, e1 - s1 + 1))
