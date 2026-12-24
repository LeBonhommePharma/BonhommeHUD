# -*- coding: utf-8 -*-
"""B+C = the installed B+ plus C's nameplate pieces, without C's smaller frames, faint portraits or hidden target cast bar.

usage: python3 -I -B build.py <B+ ElvUI.lua> <out ElvUI.lua> <changes.json>
Runs B/build.py's checked editor with this delta only: Desk block only, every value checked against what B+ holds now."""
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('build_b', os.path.join(HERE, '..', 'B', 'build.py'))
B = importlib.util.module_from_spec(spec)
spec.loader.exec_module(B)
A, rgb = B.ABSENT, B.rgb
VIOLET, TEAL, GOLD, ALARM = rgb('#a78bfa'), rgb('#22d3ee'), rgb('#fbbf24'), rgb('#ef4444')
# Demon Hunter class colour #A330C9 (163, 48, 201), blue raised 3/255 to 0.80: ElvUI repaints a setting that holds an
# exact class colour to the logged-in class (seen in LP's saves: pink -> shaman blue), so it must not equal one.
DHVIOLET = (0.639, 0.188, 0.8)
DIMRED = (0.78, 0.25, 0.25)          # LP's own hostile colour before B (C kept it): "hostile, not engaged"
NP = ('nameplates',)
D = []


def colour(path, new, old, why, ev='E1'):
    for k, n, o in zip('rgb', new, old):
        D.append((path, k, '%g' % n, o, why, ev))


def one(path, key, new, old, why, ev='E1'):
    D.append((path, key, new, old, why, ev))


# ---- C: plate colours carry combat state (threat colouring is ElvUI default-on: HUD/HUD2/Couch saved it false, never true)
colour(NP + ('colors', 'threat', 'badColor'), DHVIOLET, ALARM, 'mob on you = Demon Hunter violet (LP): stands apart from idle hostile red')
colour(NP + ('colors', 'glowColor'), TEAL, GOLD, 'your target = teal glow (C): "where", like the guide arrow; gold stays "act now"')
colour(NP + ('colors', 'selection', '[0]'), DIMRED, ALARM, 'idle hostile back to your dim red (C): the loud colour is kept for "on you"')
# ---- class colour on every player, friendly or enemy (LP): enemy player names were reaction red
one(NP + ('units', 'ENEMY_PLAYER', 'name'), 'format', '"[classcolor][name]"', '[reactioncolor][name]',
    'enemy player names in class colour; [classcolor] is the tag your party and raid names use')
# ---- C: enemy plates are the combat read
one(NP + ('units', 'ENEMY_NPC', 'health'), 'height', '20', 16.0, 'enemy health bar 20 high, same as enemy players (C)')
one(NP + ('units', 'ENEMY_NPC', 'health'), 'smoothbars', 'true', A, 'smooth health changes (C)', 'E2: ENEMY_PLAYER/health/smoothbars (Desk)')
one(NP + ('units', 'ENEMY_NPC', 'debuffs'), 'size', '28', 25.0, 'your DoTs and CC on the mob readable at 1.1 m (C)')
one(NP + ('units', 'ENEMY_NPC', 'debuffs'), 'height', '22', 18.0, 'your DoTs and CC on the mob readable at 1.1 m (C)')
# ---- C: your own plate follows you, lean (name and level already off by default: HUD saves them true)
one(NP + ('units', 'PLAYER', 'health'), 'width', '170', A, 'own plate as wide as enemy plates (C)', 'E2: ENEMY_PLAYER/health/width (Desk)')
one(NP + ('units', 'PLAYER', 'health'), 'height', '16', 14.0, 'own health readable under the character (C)')
one(NP + ('units', 'PLAYER', 'castbar'), 'height', '20', 12.0, 'own cast bar holds 18 px text (C)')
one(NP + ('units', 'PLAYER', 'castbar'), 'fontSize', '18', 10.0, 'own cast text at TV size (C)')
one(NP + ('units', 'PLAYER', 'debuffs'), 'size', '30', 25.0, 'debuffs on you are the combat read (C)')
one(NP + ('units', 'PLAYER', 'debuffs'), 'height', '24', 18.0, 'debuffs on you are the combat read (C)')

B.CHANGES[:] = D
B.POSITIONAL[:] = []

if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    done, n_in, n_out = B.build(sys.argv[1], sys.argv[2], sys.argv[3])
    print('values changed on top of B+:', len(done))
    print('lines in/out:', n_in, n_out)
