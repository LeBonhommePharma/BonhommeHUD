# -*- coding: utf-8 -*-
"""Build ElvUI.C.lua: design C, "nameplate-driven combat", in the profile "Bonhomme-TV-Desk".

usage: python3 -I build.py <ElvUI.lua in> <ElvUI.lua out> [changes.json]

Idea: what to hit, what is casting and what is on you live on the plates (enemy plates and your own plate, in your
eye line); the unit frames at the bottom are secondary and quieter. Colour carries one meaning per hue:
  violet  the mob is on YOU (threat: you hold aggro)        green  the mob is on someone else (safe)
  teal    your target (plate glow)                         muted  cast you cannot interrupt
  red / yellow  hostile / neutral, not engaged (the game's reaction colours, unchanged)
  gold    an interruptible cast (in-game step: no saved key evidences it)

Rules kept (see BRIEF.md):
  * only the Desk profile changes; the Enthalpic profile key must still point at it (checked, never printed);
  * a key is written only if the same setting name appears in LP's saved file at the same path in some profile
    ("exact"), or at the same path under a sibling nameplate unit ("sibling"), or as the r/g/b component of a colour
    table that itself appears in the file ("colour"). Anything else stops the build;
  * each key is written against the value it holds now (ABSENT = not saved); any other value stops the build;
  * every line outside the Desk block stays byte-identical (checked before writing); CRLF kept (svedit);
  * the input is never the output. Profile keys (character + realm) are never printed or written elsewhere."""
import json
import os
import sys

sys.dont_write_bytecode = True
TOOLS = __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools')
sys.path.insert(0, TOOLS)
from svedit import SV  # noqa: E402
import svlib  # noqa: E402

PROFILE_NAME = 'Bonhomme-TV-Desk'
PROFILE = '["%s"]' % PROFILE_NAME
ABSENT = object()
S = lambda s: '"%s"' % s


def rgb(hexstr):
    h = hexstr.lstrip('#')
    return tuple('%.4f' % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


VIOLET, GREEN, TEAL, MUTED = rgb('a78bfa'), rgb('34d399'), rgb('22d3ee'), rgb('8a93a8')
NP = ('nameplates',)
EN = ('nameplates', 'units', 'ENEMY_NPC')
ME = ('nameplates', 'units', 'PLAYER')
UF = ('unitframe', 'units')

# (path, key, new, expected old, why)
CHANGES = [
    # ---- enemy plates: what to hit, what is casting, how dangerous
    (EN + ('health',), 'width', '170', ABSENT, 'plate as wide as its click box (clickSize enemyWidth 170)'),
    (EN + ('health',), 'height', '20', '16', 'health bar is the main combat read; same as enemy players'),
    (EN + ('health',), 'smoothbars', 'true', ABSENT, 'smooth, not stepped, health changes'),
    (EN + ('castbar',), 'width', '170', ABSENT, 'cast bar as wide as the health bar'),
    (EN + ('castbar',), 'displayTarget', 'true', ABSENT, 'cast shows whom it is aimed at (replaces target-of-target)'),
    (EN + ('castbar',), 'iconSize', '26', ABSENT, 'spell icon readable at 1.1 m'),
    (EN + ('castbar',), 'smoothbars', 'true', ABSENT, 'smooth cast fill'),
    (EN + ('level',), 'format', S('[difficultycolor][level][shortclassification]'), ABSENT,
     'level in con colour + elite/rare mark: enemy classification on the plate'),
    (EN + ('eliteIcon',), 'size', '24', '16', 'elite mark visible on the TV'),
    (EN + ('debuffs',), 'size', '28', '25', 'your DoTs/CC on the mob, readable'),
    (EN + ('debuffs',), 'height', '22', '18', 'your DoTs/CC on the mob, readable'),
    # ---- colour language on the plates
    (NP + ('threat',), 'enable', 'true', ABSENT, 'threat colours the plate in combat (HUD2 had it off)'),
    (NP + ('colors', 'threat', 'badColor'), 'r', VIOLET[0], '0.78', 'violet = this mob is on you'),
    (NP + ('colors', 'threat', 'badColor'), 'g', VIOLET[1], '0.25', 'violet = this mob is on you'),
    (NP + ('colors', 'threat', 'badColor'), 'b', VIOLET[2], '0.25', 'violet = this mob is on you'),
    (NP + ('colors', 'threat', 'goodColor'), 'r', GREEN[0], '0.29', 'green = mob held by someone else'),
    (NP + ('colors', 'threat', 'goodColor'), 'g', GREEN[1], '0.678', 'green = mob held by someone else'),
    (NP + ('colors', 'threat', 'goodColor'), 'b', GREEN[2], '0.3', 'green = mob held by someone else'),
    (NP + ('colors', 'glowColor'), 'r', TEAL[0], ABSENT, 'teal glow = your target'),
    (NP + ('colors', 'glowColor'), 'g', TEAL[1], '0.82', 'teal glow = your target'),
    (NP + ('colors', 'glowColor'), 'b', TEAL[2], '0.1', 'teal glow = your target'),
    (NP + ('colors', 'castNoInterruptColor'), 'r', MUTED[0], ABSENT, 'muted = cast you cannot interrupt'),
    (NP + ('colors', 'castNoInterruptColor'), 'g', MUTED[1], ABSENT, 'muted = cast you cannot interrupt'),
    (NP + ('colors', 'castNoInterruptColor'), 'b', MUTED[2], ABSENT, 'muted = cast you cannot interrupt'),
    # ---- own plate: your health, cast and debuffs where you look
    (ME + ('health',), 'width', '170', ABSENT, 'own plate as wide as enemy plates'),
    (ME + ('health',), 'height', '16', '14', 'own health readable under the character'),
    (ME + ('castbar',), 'height', '20', '12', 'own cast bar holds 18 px text'),
    (ME + ('castbar',), 'fontSize', '18', '10', 'own cast text at the TV size'),
    (ME + ('name',), 'enable', 'false', ABSENT, 'your own name earns no pixels'),
    (ME + ('level',), 'enable', 'false', ABSENT, 'your own level earns no pixels'),
    (ME + ('debuffs',), 'size', '30', '25', 'debuffs on you are the combat read'),
    (ME + ('debuffs',), 'height', '24', '18', 'debuffs on you are the combat read'),
    # ---- unit frames: secondary
    (UF + ('target', 'castbar'), 'enable', 'false', ABSENT, 'enemy casts live on the plate (with interrupt colour + target)'),
    (UF + ('player',), 'height', '64', '84', 'frames secondary; also clears the 12 px overlap with your debuff row'),
    (UF + ('target',), 'height', '64', '84', 'frames secondary, mirror of the player frame'),
    (UF + ('player', 'portrait'), 'overlayAlpha', '0.4', '0.75', 'class-coloured health reads through the portrait'),
    (UF + ('target', 'portrait'), 'overlayAlpha', '0.4', '0.75', 'class-coloured health reads through the portrait'),
    # ---- fade what is not needed
    (('actionbar',), 'globalFadeAlpha', '0.8', '0.63', 'bars 20 % visible out of combat with no target; full in combat'),
    (('chat',), 'fade', 'true', 'false', 'chat lines fade after inactivity'),
]


def stop(msg):
    raise SystemExit('build: ' + msg + ' Nothing was written.')


def _flat(x, p=()):
    if isinstance(x, dict):
        for k, v in x.items():
            kk = str(int(k)) if isinstance(k, float) and k.is_integer() else str(k)
            yield from _flat(v, p + (kk,))
    else:
        yield p, x


def evidence_index(data):
    paths, tables = set(), set()
    for body in data['ElvDB']['profiles'].values():
        for p, _ in _flat(body):
            paths.add(p)
            for i in range(1, len(p)):
                tables.add(p[:i])
    return paths, tables


def evidence(full, paths, tables):
    """'exact', 'sibling' or 'colour', or None when the saved file does not show the setting exists."""
    if full in paths:
        return 'exact'
    if len(full) > 3 and full[:2] == ('nameplates', 'units'):
        if any(p[:2] == full[:2] and p[3:] == full[3:] for p in paths):
            return 'sibling'
    if full[-1] in ('r', 'g', 'b') and full[:-1] in tables:
        return 'colour'
    return None


def enthalpic_key_ok(data):
    keys = [v for k, v in data['ElvDB']['profileKeys'].items() if 'Enthalpic' in k]
    return len(keys) == 1 and keys[0] == PROFILE_NAME


def build(src, dst, changes_path=None):
    if os.path.abspath(src) == os.path.abspath(dst) or (os.path.exists(dst) and os.path.samefile(src, dst)):
        stop('the output is the input file; give another name.')
    data = svlib.load(src)
    if not enthalpic_key_ok(data):
        stop('the Enthalpic profile key does not point at %s.' % PROFILE_NAME)
    paths, tables = evidence_index(data)
    sv = SV(src)
    sv.check()
    original = list(sv.L)
    root = ['["profiles"]', PROFILE]
    a = sv.resolve('ElvDB', root, create=False)
    if a is None:
        stop('profile %s not found.' % PROFILE_NAME)
    if sum(1 for l in sv.L if l.strip() == PROFILE + ' = {') != 1:
        stop('the Desk block is not unique.')
    e0 = sv.end(a)

    def get(path, key):
        n = sv.resolve('ElvDB', root + ['["%s"]' % k for k in path], create=False)
        if n is None:
            return None
        c = sv.child(n, '["%s"]' % key)
        if c is None:
            return None
        t = sv.L[c].strip()
        return '{..}' if t.endswith('{') else t.split(' = ', 1)[1].rstrip(',')

    done, seen = [], set()
    for path, key, new, old, why in CHANGES:
        full = tuple(path) + (key,)
        p = '/'.join(full)
        if p in seen:
            stop('%s is listed twice.' % p)
        seen.add(p)
        ev = evidence(full, paths, tables)
        if ev is None:
            stop('%s: no profile in the saved file shows this setting; make it an in-game step.' % p)
        cur = get(path, key)
        if old is ABSENT:
            if cur is not None:
                stop('%s should be absent but holds %r.' % (p, cur))
        elif cur != old:
            stop('%s holds %r, written against %r.' % (p, cur, old))
        sv.set('ElvDB', root + ['["%s"]' % k for k in path], '["%s"]' % key, new)
        done.append({'path': p, 'old': '(absent: ElvUI default)' if old is ABSENT else old, 'new': new,
                     'why': why, 'evidence': ev})

    e1 = sv.end(a)
    if sv.L[:a] != original[:a] or sv.L[e1 + 1:] != original[e0 + 1:] or len(sv.L) - len(original) != e1 - e0:
        stop('the edit touched lines outside the Desk block.')
    sv.path = dst
    sv.save()
    if not enthalpic_key_ok(svlib.load(dst)):
        stop('after the edit the Enthalpic profile key no longer points at Desk.')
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
    ev = {}
    for c in d:
        ev[c['evidence']] = ev.get(c['evidence'], 0) + 1
    print('changes:', len(d), 'evidence:', ev)
    print('lines in/out:', n_in, n_out)
