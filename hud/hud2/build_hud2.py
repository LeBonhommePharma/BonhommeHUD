# -*- coding: utf-8 -*-
"""Build the ElvUI profile "Bonhomme-HUD2" as a copy of the live "Bonhomme-HUD" plus the changes below.

usage: build_hud2.py <ElvUI.lua in> <ElvUI.lua out> [changes.json]

The input is only read. The output is a new file: giving the input's own path as output is refused.
Nothing else in the file is touched: every other profile, the profile keys and the other globals stay byte-identical,
and the script checks that itself before it reports success (the inserted block removed, the text equals the input).
It stops, writing nothing, when the source profile is missing, when "Bonhomme-HUD2" already exists, or when a setting
does not hold the value it was written against (a value given as ABSENT must not be there at all).

The line editor `svedit` is looked for beside this script, in ./tools, in $BONHOMME_TOOLS, then in the repository checkout.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
for cand in (HERE, os.path.join(HERE, 'tools'), os.environ.get('BONHOMME_TOOLS') or '', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', 'tools')):
    if cand and os.path.isfile(os.path.join(cand, 'svedit.py')):
        sys.path.insert(0, cand)
        break
from svedit import SV  # noqa: E402
if not hasattr(SV, 'check'):
    raise SystemExit('build_hud2: the svedit module that was found is the first version, without check(). Point BONHOMME_TOOLS at the current tools folder.')

SRCP, NEWP = '["Bonhomme-HUD"]', '["Bonhomme-HUD2"]'
ABSENT = object()          # the key must not be saved in the source profile (ElvUI then uses its default)
PRESENT = 'key present in the live profile'
OTHER = 'key present in his other saved profiles'
NEWV = 'known key, new value: test in game'


def stop(msg):
    raise SystemExit('build_hud2: ' + msg + ' Nothing was written.')


def build(src, dst, changes_path=None):
    if os.path.abspath(src) == os.path.abspath(dst) or (os.path.exists(dst) and os.path.samefile(src, dst)):
        stop('the output is the input file; give another name.')
    sv = SV(src)
    sv.check()
    original = list(sv.L)
    root = ['["profiles"]']
    a = sv.resolve('ElvDB', root + [SRCP], create=False)
    if a is None:
        stop('source profile "Bonhomme-HUD" not found.')
    if sv.resolve('ElvDB', root + [NEWP], create=False) is not None:
        stop('"Bonhomme-HUD2" already exists: refusing to build twice.')
    e = sv.end(a)
    blk = list(sv.L[a:e + 1])
    if blk[0].strip() != SRCP + ' = {' or blk[-1].strip() != '},':
        stop('the source profile block is not shaped as expected.')
    blk[0] = NEWP + ' = {'
    at = e + 1
    sv.L[at:at] = blk
    P = root + [NEWP]
    changes = []

    def q(*ks):
        return ['["%s"]' % k for k in ks]

    def get(path, key):
        n = sv.resolve('ElvDB', P + q(*path), create=False)
        if n is None:
            return None
        c = sv.child(n, '["%s"]' % key)
        if c is None:
            return None
        t = sv.L[c].strip()
        return '{..}' if t.endswith('{') else t.split(' = ', 1)[1].rstrip(',')

    def put(path, key, val, expect, status, why):
        old = get(path, key)
        wanted = None if expect is ABSENT else expect
        if old != wanted:
            stop('unexpected current value at %s/%s: %r (written against %s).' % ('/'.join(path), key, old, 'an absent key' if expect is ABSENT else repr(expect)))
        sv.set('ElvDB', P + q(*path), '["%s"]' % key, val)
        changes.append({'path': '/'.join(path + (key,)), 'old': old if old is not None else '(default)', 'new': val, 'status': status, 'why': why})

    def puttable(path, key, body, expect, status, why):
        n = sv.resolve('ElvDB', P + q(*path), create=False)
        oldtxt = '(default)'
        if n is not None:
            c = sv.child(n, '["%s"]' % key)
            if c is not None:
                oldtxt = ' '.join(x.strip() for x in sv.L[c + 1:sv.end(c)])
        wanted = '(default)' if expect is ABSENT else expect
        if oldtxt != wanted:
            stop('unexpected current table at %s/%s: %r (written against %r).' % ('/'.join(path), key, oldtxt, wanted))
        sv.settable('ElvDB', P + q(*path), '["%s"]' % key, body)
        changes.append({'path': '/'.join(path + (key,)), 'old': oldtxt, 'new': ' '.join(body), 'status': status, 'why': why})

    # ---- player and target frames: a matched pair, portrait beside the bar
    for u in ('player', 'target'):
        put(('unitframe', 'units', u, 'portrait'), 'overlay', 'false', 'true', PRESENT, 'portrait off the health bar, so the black missing part is visible')
        put(('unitframe', 'units', u, 'portrait'), 'fullOverlay', 'false', 'true', PRESENT, 'same')
        put(('unitframe', 'units', u, 'power'), 'height', '10', '8', PRESENT, 'mana bar a little taller')
    put(('unitframe', 'units', 'player'), 'orientation', '"LEFT"', ABSENT, OTHER, 'portrait on the outer side of the player frame')
    put(('unitframe', 'units', 'target'), 'orientation', '"RIGHT"', ABSENT, NEWV, 'mirror of the player frame; the key is saved as "LEFT" in two of his older profiles')
    put(('unitframe', 'units', 'player', 'health'), 'text_format', '"[health:current:shortvalue] | [perhp<%]"', ABSENT, OTHER, 'value and percent on your own frame; the same format Bonhomme-Merged uses')
    put(('unitframe', 'colors'), 'powerselection', 'false', 'true', PRESENT, 'power bar coloured by power type (mana blue), not by friend or foe')
    put(('unitframe', 'colors'), 'powerclass', 'false', 'true', PRESENT, 'same')
    # ---- the fixed target frame keeps its own cast bar, for when the plate is hidden
    put(('unitframe', 'units', 'target', 'castbar'), 'enable', 'true', 'false', PRESENT, 'target cast on the fixed frame')
    put(('unitframe', 'units', 'target', 'castbar'), 'width', '220', '288', PRESENT, 'same width as the frame')
    put(('unitframe', 'units', 'target', 'castbar'), 'height', '14', '8', PRESENT, 'room for the spell name inside the bar')
    put(('unitframe', 'units', 'target', 'castbar'), 'iconAttached', 'true', 'false', PRESENT, 'icon inside the bar, nothing sticking out')
    put(('unitframe', 'units', 'target', 'castbar'), 'yOffsetText', '0', '-12', PRESENT, 'spell name inside the bar')
    put(('unitframe', 'units', 'target', 'castbar'), 'yOffsetTime', '0', '-12', PRESENT, 'time inside the bar')
    put(('movers',), 'ElvUF_TargetCastbarMover', '"BOTTOMLEFT,ElvUIParent,BOTTOM,120,214"', '"BOTTOM,ElvUIParent,BOTTOM,136,176"', PRESENT, 'directly under the target frame')
    # ---- nameplates
    for k, v, o in (('r', '1', '0.99'), ('g', '0.82', '0.99'), ('b', '0.1', '0.99')):
        put(('nameplates', 'colors', 'glowColor'), k, v, o, PRESENT, 'one target marker: gold')
    CC = ['["enable"] = true,', '["filter"] = "HARMFUL||CROWD_CONTROL",']
    for u in ('ENEMY_PLAYER', 'ENEMY_NPC'):
        puttable(('nameplates', 'units', u, 'debuffs', 'filterLists'), 'group2', CC, '["enable"] = false,', NEWV, 'crowd control shown beside your own debuffs on hostile plates')
    put(('nameplates', 'units', 'ENEMY_PLAYER', 'debuffs'), 'numAuras', '5', ABSENT, OTHER, 'cap the row at five icons')
    put(('nameplates', 'units', 'ENEMY_PLAYER', 'buffs'), 'numAuras', '4', ABSENT, OTHER, 'cap enemy buffs at four icons')
    puttable(('nameplates', 'units', 'FRIENDLY_PLAYER', 'debuffs', 'filterLists'), 'group1', ['["enable"] = true,', '["filter"] = "HARMFUL||RAID_PLAYER_DISPELLABLE",'], ABSENT, NEWV, 'on friends: debuffs you can dispel first')
    puttable(('nameplates', 'units', 'FRIENDLY_PLAYER', 'debuffs', 'filterLists'), 'group2', CC, '["filter"] = "HARMFUL||PLAYER", ["enable"] = true,', NEWV, 'on friends: crowd control second')

    # ---- self-check before anything is written: outside the new block the text is the input, line for line
    n = len(sv.L) - len(original)
    if sv.L[:at] + sv.L[at + n:] != original or sv.L[at].strip() != NEWP + ' = {':
        stop('the edit touched lines outside the new profile block.')
    sv.path = dst
    sv.save()
    if changes_path:
        with open(changes_path, 'w', encoding='utf-8') as f:
            json.dump(changes, f, ensure_ascii=False, indent=1)
            f.write('\n')
    return changes, len(original), len(sv.L)


if __name__ == '__main__':
    if len(sys.argv) not in (3, 4):
        raise SystemExit(__doc__)
    changes, n_in, n_out = build(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    print('changes:', len(changes))
    print('lines in/out:', n_in, n_out)
