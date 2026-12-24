# -*- coding: utf-8 -*-
"""B+ = design B (82 values) + A's party fade and name-only friendly plates + C's enemy-NPC cast bar.

usage: python3 -I -B build.py <ElvUI.lua in> <ElvUI.lua out> <changes.json>

Same rules as B/build.py (it is loaded and its checks run unchanged): only the Desk profile block changes,
every value is checked against the value it must hold now, the Enthalpic profile key is not edited.
The added keys mirror values already saved in the same Desk profile (ENEMY_PLAYER cast bar and health
width) or in another Bonhomme profile (fader keys on the player frame, nameOnly on FRIENDLY_NPC)."""
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('build_b', os.path.join(HERE, '..', 'B', 'build.py'))
B = importlib.util.module_from_spec(spec)
spec.loader.exec_module(B)
A = B.ABSENT

N_B = len(B.CHANGES)
ADD = [
    # ---- from A: party list fades when idle; friendly plates show only a name (cities, quest hubs)
    (('unitframe', 'units', 'party', 'fader'), 'enable', 'true', A,
     'party rows fade when nothing happens (A)', 'E2: key saved at unitframe/units/player/fader/enable (Desk)'),
    (('unitframe', 'units', 'party', 'fader'), 'minAlpha', '0.4', A,
     'idle party rows at 40 %, still readable (A)', 'E2: key saved at unitframe/units/player/fader/minAlpha (Desk)'),
    (('nameplates', 'units', 'FRIENDLY_NPC'), 'nameOnly', 'true', False,
     'friendly NPCs: name only, no bar (A)', 'E1: saved at this path in Desk'),
    (('nameplates', 'units', 'FRIENDLY_PLAYER'), 'nameOnly', 'true', A,
     'friendly players: name only; party health lives in the party column (A)', 'E2: key saved at FRIENDLY_NPC/nameOnly (Desk)'),
    # ---- from C: enemy NPC cast bar shows its target, same build as the Desk ENEMY_PLAYER cast bar
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'displayTarget', 'true', A,
     'enemy NPC cast names whom it is aimed at (C)', 'E2: saved at ENEMY_PLAYER/castbar/displayTarget (Desk)'),
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'iconSize', '26', A,
     'spell icon readable at 1.1 m (C)', 'E2: ENEMY_PLAYER/castbar/iconSize 26 (Desk)'),
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'smoothbars', 'true', A,
     'smooth cast fill (C)', 'E2: ENEMY_PLAYER/castbar/smoothbars (Desk)'),
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'width', '170', A,
     'cast bar as wide as the health bar (C)', 'E2: ENEMY_PLAYER/castbar/width 170 (Desk)'),
    (('nameplates', 'units', 'ENEMY_NPC', 'health'), 'width', '170', A,
     'health bar 170 wide so the cast bar sits flush under it; = click box width (C)', 'E2: ENEMY_PLAYER/health/width 170 (Desk); clickSize/enemyWidth 170'),
]
B.CHANGES.extend(ADD)

# 09:21 save: Energetic (shaman) was moved onto Bonhomme-TV-Desk in game, and ElvUI recoloured the three accents that held
# a class colour from paladin pink to shaman blue. B's target values are unchanged; only the expected starting value moves.
SHAMAN = {'r': 0.0, 'g': 0.4392156898975372, 'b': 0.8666666746139526}
REBASE = {('general', 'valuecolor'), ('general', 'customGlow', 'color'), ('chat', 'tabSelectorColor')}
if os.environ.get('BPLUS_BASE') == '0921':
    for i, (path, key, new, old, why, ev) in enumerate(B.CHANGES):
        if tuple(path) in REBASE and key in SHAMAN:
            B.CHANGES[i] = (path, key, new, SHAMAN[key], why + ' (was shaman blue: Energetic now shares the profile)', ev)

if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    done, n_in, n_out = B.build(sys.argv[1], sys.argv[2], sys.argv[3])
    print('values changed:', len(done), '(B %d + added %d)' % (N_B + 3, len(ADD)))
    print('lines in/out:', n_in, n_out)
