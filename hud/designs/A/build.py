# -*- coding: utf-8 -*-
"""Agent A, lens "centre-HUD minimalism": the smallest number of elements, a fade-on-demand HUD.

usage: python3 -I build.py <ElvUI.lua in> <ElvUI.A.lua out> [changes.json]

Edits only the profile "Bonhomme-TV-Desk" (the Enthalpic profile key stays on it; the build checks that).
Every change is written against the value it holds now (ABSENT: not saved). Any other value stops the build and
nothing is written. Every key must be EVIDENCED in the input file: the exact path saved in some profile, or the same
key name saved under a sibling table that is named in the change (e.g. unitframe/units/player/fader/enable is the
evidence for unitframe/units/party/fader/enable). The build checks the evidence itself and stops if it is missing.
Every line outside the Desk block stays byte-identical; the build checks that before writing. CRLF kept (svedit)."""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools'))
import svlib  # noqa: E402
from svedit import SV  # noqa: E402

DESK = 'Bonhomme-TV-Desk'
PROFILE = '["%s"]' % DESK
ABSENT = object()
S = lambda s: '"%s"' % s


def rgb(hexstr):
    h = hexstr.lstrip('#')
    return tuple(('%.3f' % (int(h[i:i + 2], 16) / 255)).rstrip('0').rstrip('.') for i in (0, 2, 4))


RED_ON_ME, RED_IDLE = rgb('ff4d4d'), rgb('a33a3a')
GREEN, GOLD, MUTED, TEAL = rgb('34d399'), rgb('fbbf24'), rgb('8a93a8'), rgb('22d3ee')


def colour(path, new, old, why, ev=None):
    """three changes, r g b, for one colour table; old is (r, g, b) or ABSENT (or a per-channel tuple with ABSENT)."""
    olds = old if isinstance(old, tuple) else (old, old, old)
    return [(path, ch, new[i], olds[i], why, ev) for i, ch in enumerate('rgb')]


NP, UF = ('nameplates',), ('unitframe', 'units')
# (path, key, new, expected old, why, evidence: None = the exact path is saved in some profile, else the sibling path)
CHANGES = [
    # ---- cut: elements that do not earn their pixels
    (('databars', 'reputation'), 'enable', 'false', 'true', 'cut the 220 px rep bar beside the minimap: no use while levelling', None),
    (('datatexts', 'panels', 'Coords'), 'enable', 'false', 'true', 'cut coords: the guide card gives distance and direction', None),
    (('datatexts', 'panels', 'LeftChatDataPanel'), 'enable', 'false', ABSENT, 'cut the Friends/Guild/System strip between the chats',
     'datatexts/panels/Coords/enable'),
    (UF + ('targettarget',), 'enable', 'false', ABSENT, 'cut target-of-target: threat colour on the plate says who it is on',
     'unitframe/units/raid2/enable'),
    (UF + ('target', 'castbar'), 'enable', 'false', ABSENT, 'cut the target cast bar on the frame: the cast lives on the enemy plate, where the eyes are', None),
    (NP + ('units', 'PLAYER', 'buffs'), 'enable', 'false', 'true', 'own plate: debuffs only; buffs stay top right, not around the character', None),
    (NP + ('units', 'FRIENDLY_NPC'), 'nameOnly', 'true', 'false', 'friendly NPCs: name only, no health bar (towns, quest givers)', None),
    (NP + ('units', 'FRIENDLY_PLAYER'), 'nameOnly', 'true', ABSENT, 'friendly players: class-coloured name only; party health lives in the party column',
     'nameplates/units/FRIENDLY_NPC/nameOnly'),
    (('general',), 'objectiveFrameHeight', '400', '560', 'tracker y 200-600: the guide card carries the current step and its objectives', None),
    # ---- fade on demand
    (('actionbar',), 'globalFadeAlpha', '0.85', '0.63', 'idle bars at ~15 %: back on combat, target, health loss, mouse-over', None),
    (UF + ('party', 'fader'), 'enable', 'true', ABSENT, 'party rows fade when nothing happens', 'unitframe/units/player/fader/enable'),
    (UF + ('party', 'fader'), 'minAlpha', '0.4', ABSENT, 'idle party rows at 40 %: still readable, back to 100 % on combat or damage',
     'unitframe/units/player/fader/minAlpha'),
    (('chat',), 'fade', 'true', 'false', 'old chat lines fade out; the chat area is empty when nothing is said', None),
    # ---- read at a glance on the plates
    (NP + ('units', 'ENEMY_NPC', 'eliteIcon'), 'size', '24', '16', 'elite/rare dragon readable at 1.1 m', None),
    (NP + ('units', 'ENEMY_NPC', 'level'), 'fontSize', '18', '12', 'difficulty-coloured level and +/r classification at the glance size', None),
    # ---- fix: the debuff row sat 12 px over the 84 px player frame (frame y 832-916, row bottom at 844)
    (('movers',), 'DebuffsMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,256'), S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,236'),
     'your debuffs end at y 824, 8 px above the player frame', None),
]
# ---- colour language on the plates
CHANGES += colour(NP + ('colors', 'threat', 'badColor'), RED_ON_ME, ('0.78', '0.25', '0.25'), 'threat bad: the enemy is on you (not tank) #ff4d4d')
CHANGES += colour(NP + ('colors', 'threat', 'goodColor'), GREEN, ('0.29', '0.678', '0.3'), 'threat good: on the tank / held by you as tank #34d399')
CHANGES += colour(NP + ('colors', 'threat', 'goodTransition'), GOLD, ABSENT, 'threat changing hands: act #fbbf24')
CHANGES += colour(NP + ('colors', 'selection', '[0]'), RED_IDLE, ('0.78', '0.25', '0.25'), 'hostile, not engaged: dim red #a33a3a so engaged enemies pop')
CHANGES += colour(NP + ('colors', 'castNoInterruptColor'), MUTED, ABSENT, 'cast you cannot interrupt: muted #8a93a8, nothing to do',
                  'nameplates/colors/castNoInterruptColor/a')
CHANGES += colour(NP + ('colors', 'glowColor'), TEAL, (ABSENT, '0.82', '0.1'), 'target plate glow: teal #22d3ee = what you are on (guide travel teal)')
# the colour helper gives evidence None; channels r g b of a colour table that is saved are evidenced by the table
EVIDENCE_TABLE = {'goodTransition': 'nameplates/colors/threat/goodTransition/r', 'castNoInterruptColor': 'nameplates/colors/castNoInterruptColor/a',
                  'glowColor': 'nameplates/colors/glowColor/g'}


def stop(msg):
    raise SystemExit('build A: ' + msg + ' Nothing was written.')


def tok(k):
    return k if k.startswith('[') else '["%s"]' % k


def norm(k):
    """path element as verify and the evidence index spell it: [0] -> #0"""
    return '#' + k[1:-1] if k.startswith('[') else k


def conv(t):
    if isinstance(t, dict):
        return {(k if isinstance(k, str) else '#%s' % (int(k) if isinstance(k, float) and k.is_integer() else k)): conv(v) for k, v in t.items()}
    return t


def leaf_paths(t, p=''):
    if isinstance(t, dict):
        for k, v in t.items():
            yield from leaf_paths(v, p + '/' + k if p else k)
    else:
        yield p


def evidence_index(path):
    data = conv(svlib.load(path))
    idx = {}
    for name, prof in data['ElvDB']['profiles'].items():
        for p in leaf_paths(prof):
            idx.setdefault(p, name)
    return data, idx


def build(src, dst, changes_path=None):
    if os.path.abspath(src) == os.path.abspath(dst) or (os.path.exists(dst) and os.path.samefile(src, dst)):
        stop('the output is the input file.')
    data, idx = evidence_index(src)
    keys = data['ElvDB']['profileKeys']
    ent = [k for k in keys if k.endswith('Enthalpic')]
    if len(ent) != 1 or keys[ent[0]] != DESK:
        stop('the Enthalpic profile key is not on %s.' % DESK)
    sv = SV(src)
    sv.check()
    original = list(sv.L)
    root = ['["profiles"]', PROFILE]
    a = sv.resolve('ElvDB', root, create=False)
    if a is None or sum(1 for l in sv.L if l.strip() == PROFILE + ' = {') != 1:
        stop('profile %s not found exactly once.' % DESK)
    e0 = sv.end(a)

    def get(path, key):
        n = sv.resolve('ElvDB', root + [tok(k) for k in path], create=False)
        if n is None:
            return None
        c = sv.child(n, tok(key))
        if c is None:
            return None
        t = sv.L[c].strip()
        return '{..}' if t.endswith('{') else t.split(' = ', 1)[1].rstrip(',')

    done, seen = [], set()
    for path, key, new, old, why, ev in CHANGES:
        p = '/'.join([norm(k) for k in path] + [key])
        if p in seen:
            stop('%s is listed twice.' % p)
        seen.add(p)
        # evidence that the setting name exists
        if ev is None and p not in idx:
            ev = EVIDENCE_TABLE.get(path[-1])
        evp = p if (p in idx) else ev
        if evp is None or evp not in idx:
            stop('%s: no evidence in the saved file (checked %r).' % (p, evp))
        cur = get(path, key)
        if old is ABSENT:
            if cur is not None:
                stop('%s should be absent but holds %r.' % (p, cur))
        elif cur != old:
            stop('%s holds %r, written against %r.' % (p, cur, old))
        sv.set('ElvDB', root + [tok(k) for k in path], tok(key), new)
        done.append({'path': p, 'old': '(absent: ElvUI default)' if old is ABSENT else old, 'new': new, 'why': why,
                     'evidence': ('saved at this path in profile %s' % idx[p]) if p in idx else ('key name saved at %s (profile %s)' % (evp, idx[evp]))})

    e1 = sv.end(a)
    if sv.L[:a] != original[:a] or sv.L[e1 + 1:] != original[e0 + 1:] or len(sv.L) - len(original) != e1 - e0:
        stop('the edit touched lines outside the Desk block.')
    sv.path = dst
    sv.save()
    if changes_path:
        tmp = changes_path + '.tmp'
        with open(tmp, 'w', encoding='utf-8') as f:
            json.dump(done, f, ensure_ascii=False, indent=1)
            f.write('\n')
        os.replace(tmp, changes_path)
    return done, len(original), len(sv.L)


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__)
    d, n_in, n_out = build(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    print('changes:', len(d))
    print('lines in/out:', n_in, n_out)
    for c in d:
        print('  %-58s %s -> %s' % (c['path'], c['old'], c['new']))
