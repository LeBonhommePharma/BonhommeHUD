# -*- coding: utf-8 -*-
"""Build the ElvUI profile "Bonhomme-TV": a copy of "Bonhomme-HUD2" with larger nameplate text and bars and a shorter
quest tracker, for a 16:9 television seen from a couch. Every key changed is already present in the source profile.
usage: build_tv.py <ElvUI.lua in> <ElvUI.lua out> [changes.json]
Nothing else in the file is touched: every other profile, the profile keys and the other globals stay byte-identical."""
import sys, json
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', 'tools'))
from svedit import SV
src, dst = sys.argv[1], sys.argv[2]
SRCP, NEWP = '["Bonhomme-HUD2"]', '["Bonhomme-TV"]'
sv = SV(src)
root = ['["profiles"]']
a = sv.resolve('ElvDB', root + [SRCP], create=False)
assert a is not None, 'source profile not found'
assert sv.resolve('ElvDB', root + [NEWP], create=False) is None, 'Bonhomme-TV already exists: refusing to build twice'
e = sv.end(a)
blk = list(sv.L[a:e + 1]); assert blk[0].strip() == SRCP + ' = {' and blk[-1].strip() == '},'
blk[0] = NEWP + ' = {'
sv.L[e + 1:e + 1] = blk
P = root + [NEWP]
q = lambda *ks: ['["%s"]' % k for k in ks]
changes = []
def get(path, key):
    n = sv.resolve('ElvDB', P + q(*path), create=False)
    if n is None: return None
    c = sv.child(n, '["%s"]' % key)
    if c is None: return None
    t = sv.L[c].strip()
    return '{..}' if t.endswith('{') else t.split(' = ', 1)[1].rstrip(',')
def put(path, key, val, expect, why):
    old = get(path, key)
    if old != expect:
        raise SystemExit('unexpected current value at %s/%s: %r (wanted %r)' % ('/'.join(path), key, old, expect))
    sv.set('ElvDB', P + q(*path), '["%s"]' % key, val)
    changes.append({'path': '/'.join(path + (key,)), 'old': old, 'new': val, 'status': 'key present in the source profile', 'why': why})

TEXT, BAR = 'plate names about a fifth larger: thin coloured text is what a TV smears first', 'plate bars a little taller to match the text'
put(('nameplates', 'units', 'ENEMY_PLAYER', 'name'), 'fontSize', '17', '14', TEXT)
put(('nameplates', 'units', 'ENEMY_PLAYER', 'health'), 'height', '23', '20', BAR)
put(('nameplates', 'units', 'ENEMY_PLAYER', 'castbar'), 'fontSize', '14', '12', 'cast names on enemy players larger too')
put(('nameplates', 'units', 'ENEMY_NPC', 'name'), 'fontSize', '14', '12', TEXT)
put(('nameplates', 'units', 'ENEMY_NPC', 'health'), 'height', '16', '14', BAR)
put(('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'fontSize', '12', '10', 'cast names on monsters larger too')
put(('nameplates', 'units', 'FRIENDLY_PLAYER', 'name'), 'fontSize', '16', '13', TEXT)
put(('nameplates', 'units', 'FRIENDLY_PLAYER', 'health'), 'height', '10', '8', BAR)
put(('nameplates', 'units', 'FRIENDLY_NPC', 'name'), 'fontSize', '14', '12', TEXT)
put(('nameplates', 'units', 'FRIENDLY_NPC', 'health'), 'height', '10', '8', BAR)
put(('general',), 'objectiveFrameHeight', '560', '750', 'the quest tracker stays on screen when the UI scale goes up')
sv.path = dst
sv.save()
if len(sys.argv) > 3: json.dump(changes, open(sys.argv[3], 'w'), ensure_ascii=False, indent=1)
print('changes:', len(changes)); print('lines in/out:', len(open(src, 'rb').read().split(b'\r\n')), len(sv.L))
