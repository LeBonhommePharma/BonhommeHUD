# install-time copy of build_tv3.py: 3 old values follow LP's in-game edits of 04:3x (showAlways and player power height now unset, target power table absent)
# -*- coding: utf-8 -*-
"""Build ElvUI.tv3.lua: the TV layout in the profile "Bonhomme-TV-Desk", for a 1920 x 1080 TV seen from 1.1-1.2 m,
at ElvUI UI scale 768/1080 = 0.7111 (one interface unit = one screen pixel; the scale itself is global, set by hand).

usage: python3 build_tv3.py <ElvUI.lua in> <ElvUI.lua out> [changes.json]

Only the Desk profile changes, and only the keys listed below. Each is written against the value it must hold now
(ABSENT: the key must not be saved, so ElvUI uses its default). Any other value stops the build and nothing is written:
the game rewrites the file at logout, so run this only on a file saved with the game closed.
Every line outside the Desk block stays byte-identical; the script checks that before writing. The input is never the output.
Text sizes are even pixel sizes of Expressway: 24 for text you read, 18 for numbers and labels (see the report)."""
import json
import os
import sys

sys.dont_write_bytecode = True
for cand in (os.environ.get('BONHOMME_TOOLS') or '', __import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '..', '..', '..', 'tools')):
    if cand and os.path.isfile(os.path.join(cand, 'svedit.py')):
        sys.path.insert(0, cand)
        break
from svedit import SV  # noqa: E402

PROFILE = '["Bonhomme-TV-Desk"]'
ABSENT = object()
READ, GLANCE = '24', '18'      # px: read text (x-height >= 16 arcmin), numbers and labels (cap >= 16, x >= 12 arcmin)

S = lambda s: '"%s"' % s       # a Lua string
# (path, key, new, expected old, why)
CHANGES = [
    # ---- text
    (('general', 'fonts', 'objective'), 'size', READ, '12', 'quest tracker text you read'),
    (('unitframe',), 'fontSize', GLANCE, '14', 'unit frame values and names'),
    (('chat',), 'fontSize', READ, '12', 'chat is read text'),
    (('chat',), 'tabFontSize', GLANCE, '11', 'chat tab labels'),
    (('tooltip',), 'textFontSize', READ, '11', 'tooltip body'),
    (('tooltip',), 'headerFontSize', READ, '11', 'tooltip title'),
    (('tooltip',), 'smallTextFontSize', GLANCE, '11', 'tooltip small lines'),
    (('datatexts',), 'fontSize', GLANCE, '11', 'coords, zone, clock'),
    (('general', 'minimap'), 'locationFontSize', GLANCE, '11', 'minimap location'),
    (('cooldown', 'actionbar'), 'fontSize', GLANCE, '10', 'cooldown numbers on buttons'),
    (('auras', 'buffs'), 'timeFontSize', GLANCE, '11', 'buff timers'),
    (('auras', 'buffs'), 'countFontSize', GLANCE, '11', 'buff stacks'),
    (('auras', 'debuffs'), 'timeFontSize', GLANCE, '11', 'debuff timers'),
    (('auras', 'debuffs'), 'countFontSize', GLANCE, '11', 'debuff stacks'),
    (('databars', 'experience'), 'fontSize', GLANCE, ABSENT, 'XP text'),
    (('nameplates', 'units', 'ENEMY_PLAYER', 'name'), 'fontSize', GLANCE, '14', 'plate names'),
    (('nameplates', 'units', 'ENEMY_NPC', 'name'), 'fontSize', GLANCE, '12', 'plate names'),
    (('nameplates', 'units', 'FRIENDLY_PLAYER', 'name'), 'fontSize', GLANCE, '13', 'plate names'),
    (('nameplates', 'units', 'FRIENDLY_NPC', 'name'), 'fontSize', GLANCE, '12', 'plate names'),
    (('nameplates', 'units', 'ENEMY_PLAYER', 'castbar'), 'fontSize', GLANCE, '12', 'plate cast names'),
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'fontSize', GLANCE, '10', 'plate cast names'),
    (('nameplates', 'units', 'ENEMY_PLAYER', 'castbar'), 'height', '20', '14', 'room for 18 px cast text'),
    (('nameplates', 'units', 'ENEMY_NPC', 'castbar'), 'height', '20', '12', 'room for 18 px cast text'),
    (('nameplates', 'units', 'ENEMY_NPC', 'health'), 'height', '16', '14', 'bar under an 18 px name'),
    (('nameplates', 'units', 'FRIENDLY_PLAYER', 'health'), 'height', '10', '8', 'bar under an 18 px name'),
    (('nameplates', 'units', 'FRIENDLY_NPC', 'health'), 'height', '10', '8', 'bar under an 18 px name'),
    # ---- own plate: follows the character instead of a fixed place, not shown all the time
    (('nameplates', 'units', 'PLAYER'), 'useStaticPosition', 'false', 'true', 'own plate moves with the character'),
    (('nameplates', 'units', 'PLAYER', 'visibility'), 'showAlways', 'false', ABSENT, 'own plate not shown all the time'),
    # ---- unit frames: player left, target right, 292 x 64 (the width of a six-button bar)
    (('unitframe', 'units', 'player'), 'width', '292', '220', 'bigger player frame'),
    (('unitframe', 'units', 'player'), 'height', '64', '44', 'bigger player frame'),
    (('unitframe', 'units', 'player', 'portrait'), 'width', '64', '44', 'square portrait'),
    (('unitframe', 'units', 'player', 'power'), 'height', '14', ABSENT, 'power bar to scale'),
    (('unitframe', 'units', 'player', 'castbar'), 'width', '292', '220', 'your cast, centre column'),
    (('unitframe', 'units', 'player', 'castbar'), 'height', '24', ABSENT, 'room for 18 px text'),
    (('unitframe', 'units', 'target'), 'width', '292', '220', 'bigger target frame'),
    (('unitframe', 'units', 'target'), 'height', '64', '44', 'bigger target frame'),
    (('unitframe', 'units', 'target', 'portrait'), 'width', '64', '44', 'square portrait'),
    (('unitframe', 'units', 'target', 'power'), 'height', '14', ABSENT, 'power bar to scale'),
    (('unitframe', 'units', 'target', 'castbar'), 'width', '292', '220', 'target cast under the target'),
    (('unitframe', 'units', 'target', 'castbar'), 'height', '24', '14', 'room for 18 px text'),
    (('unitframe', 'units', 'target', 'castbar', 'customTextFont'), 'fontSize', GLANCE, '11', 'cast name'),
    (('unitframe', 'units', 'target', 'castbar', 'customTimeFont'), 'fontSize', GLANCE, '11', 'cast time'),
    (('unitframe', 'units', 'targettarget'), 'width', '160', '110', 'target of target'),
    (('unitframe', 'units', 'targettarget'), 'height', '32', '22', 'target of target'),
    (('unitframe', 'units', 'pet'), 'width', '160', '269', 'pet, mirror of the target of target'),
    (('unitframe', 'units', 'pet'), 'height', '32', '20', 'pet'),
    (('unitframe', 'units', 'player', 'classbar'), 'detachedWidth', '292', '506', 'class bar inside the centre column'),
    # ---- party: a column at the left, above the two chats, clear of the RestedXP window zone (04:29 group)
    (('unitframe', 'units', 'party'), 'width', '200', '130', 'party rows for the TV'),
    (('unitframe', 'units', 'party'), 'height', '40', '38', 'room for 18 px name and health'),
    (('unitframe', 'units', 'party'), 'verticalSpacing', '8', ABSENT, 'clear gaps; key saved in his Bonhomme-Merged profile'),
    (('unitframe', 'units', 'party', 'portrait'), 'width', '40', '34', 'square portrait'),
    (('unitframe', 'units', 'party', 'power'), 'height', '6', '5', 'power line to scale'),
    (('unitframe', 'units', 'party', 'debuffs'), 'sizeOverride', '32', '30', 'debuff icons, even size'),
    (('unitframe', 'units', 'party', 'debuffs'), 'xOffset', '4', '3', 'gap after the frame'),
    # ---- action bars: 44 px buttons, 4 px spacing
    (('actionbar', 'bar1'), 'buttonSize', '44', '36', 'bigger buttons'),
    (('actionbar', 'bar1'), 'buttonSpacing', '4', '1', 'clear gaps'),
    (('actionbar', 'bar1'), 'backdropSpacing', '4', '3', 'same padding on every bar'),
    (('actionbar', 'bar1'), 'hotkeyFontSize', GLANCE, '12', 'key labels'),
    (('actionbar', 'bar1'), 'countFontSize', GLANCE, '21', 'item counts'),
    (('actionbar', 'bar2'), 'buttonSize', '44', '36', 'bigger buttons'),
    (('actionbar', 'bar2'), 'buttonSpacing', '4', '3', 'clear gaps'),
    (('actionbar', 'bar2'), 'backdropSpacing', '4', '1', 'same padding on every bar'),
    (('actionbar', 'bar2'), 'hotkeyFontSize', GLANCE, '12', 'key labels'),
    (('actionbar', 'bar2'), 'countFontSize', GLANCE, '8', 'item counts'),
    (('actionbar', 'bar3'), 'buttonSize', '44', '36', 'bigger buttons'),
    (('actionbar', 'bar3'), 'buttonSpacing', '4', '1', 'clear gaps'),
    (('actionbar', 'bar3'), 'backdropSpacing', '4', '1', 'same padding on every bar'),
    (('actionbar', 'bar3'), 'hotkeyFontSize', GLANCE, '12', 'key labels'),
    (('actionbar', 'bar3'), 'countFontSize', GLANCE, '9', 'item counts'),
    (('actionbar', 'stanceBar'), 'buttonSize', '36', '26', 'the 5 aura buttons, under the player frame'),
    (('actionbar', 'stanceBar'), 'buttonHeight', '36', '22', 'square buttons'),
    (('actionbar', 'stanceBar'), 'buttonSpacing', '4', '3', 'same spacing as the other bars'),
    (('actionbar', 'stanceBar'), 'hotkeyFontSize', GLANCE, '9', 'key labels'),
    # ---- auras, bars, minimap, bags, chat panel
    (('auras', 'buffs'), 'size', '36', '28', 'buff icons'),
    (('auras', 'debuffs'), 'size', '36', ABSENT, 'debuff icons, same as buffs'),
    (('databars', 'experience'), 'width', '560', '440', 'XP bar under the action bars'),
    (('databars', 'experience'), 'height', '20', ABSENT, 'room for 18 px text inside the bar'),
    (('databars', 'reputation'), 'height', '220', '138', 'rep bar as tall as the minimap, beside it'),
    (('bags', 'bagBar'), 'size', '24', '23', 'even size'),
    (('general',), 'objectiveFrameHeight', '560', '750', 'tracker ends 52 px above the minimap'),
    (('chat',), 'panelWidthRight', '460', '300', 'chat at the bottom left, wider'),
    (('chat',), 'panelHeightRight', '208', '140', 'chat at the bottom left, taller'),
    (('chat',), 'panelWidth', '460', '418', 'General/Log chat, same size as Loot/Trade, stacked above it'),
    (('chat',), 'panelHeight', '208', '240', 'General/Log chat, same size as Loot/Trade'),
    # ---- positions (interface units = pixels at 0.7111)
    (('movers',), 'ExperienceBarMover', S('BOTTOM,ElvUIParent,BOTTOM,0,16'), S('BOTTOM,ElvUIParent,BOTTOM,0,28'), 'XP bar y 1044-1064'),
    (('movers',), 'ElvAB_3', S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,44'), S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-120,44'), 'bar 3 x 514-806'),
    (('movers',), 'ElvAB_2', S('BOTTOMLEFT,ElvUIParent,BOTTOM,154,44'), S('BOTTOMLEFT,ElvUIParent,BOTTOM,120,44'), 'bar 2 x 1114-1406'),
    (('movers',), 'ElvUF_PlayerMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,164'), S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-120,230'), 'player x 514-806, y 852-916'),
    (('movers',), 'ElvUF_TargetMover', S('BOTTOMLEFT,ElvUIParent,BOTTOM,154,164'), S('BOTTOMLEFT,ElvUIParent,BOTTOM,120,230'), 'target x 1114-1406, y 852-916'),
    (('movers',), 'ElvUF_TargetCastbarMover', S('BOTTOMLEFT,ElvUIParent,BOTTOM,154,132'), S('BOTTOMLEFT,ElvUIParent,BOTTOM,120,214'), 'target cast y 924-948'),
    (('movers',), 'ElvUF_PlayerCastbarMover', S('BOTTOM,ElvUIParent,BOTTOM,0,164'), S('BOTTOM,ElvUIParent,BOTTOM,0,243'), 'your cast, centre, y 892-916'),
    (('movers',), 'ElvUF_TargetTargetMover', S('BOTTOMLEFT,ElvUIParent,BOTTOM,454,196'), S('BOTTOMLEFT,ElvUIParent,BOTTOM,346,230'), 'target of target right of the target'),
    (('movers',), 'ElvUF_PetMover', S('BOTTOM,ElvUIParent,BOTTOM,0,256'), S('BOTTOM,ElvUIParent,BOTTOM,-187,123'), 'pet above the centre column, clear of both chats'),
    (('movers',), 'ShiftAB', S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,112'), S('TOP,UIParent,TOP,0,-1'), 'aura buttons under the player frame, out of the top band'),
    (('movers',), 'DebuffsMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-154,236'), S('BOTTOMRIGHT,ElvUIParent,BOTTOM,-120,282'), 'your debuffs above the player frame'),
    (('movers',), 'ClassBarMover', S('BOTTOM,ElvUIParent,BOTTOM,0,236'), S('BOTTOM,ElvUIParent,BOTTOM,0,80'), 'class bar above the centre column, not inside bar 1'),
    (('movers',), 'TotemBarMover', S('BOTTOMLEFT,ElvUIParent,BOTTOM,454,156'), S('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,560,31'), 'totems under the target of target, not on bar 3'),
    (('movers',), 'PetAB', S('BOTTOM,ElvUIParent,BOTTOM,0,298'), S('BOTTOM,ElvUIParent,BOTTOM,0,17'), 'pet bar above the pet, not on the XP bar'),
    (('movers',), 'BuffsMover', S('TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16'), S('TOPRIGHT,ElvUIParent,TOPRIGHT,-4,-4'), '16 px margin'),
    (('movers',), 'ObjectiveFrameMover', S('TOPRIGHT,ElvUIParent,TOPRIGHT,-90,-200'), S('TOPRIGHT,ElvUIParent,TOPRIGHT,-79,-293'), 'tracker y 200-760, right edge 1904'),
    (('movers',), 'MinimapMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-16,33'), S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,49'), 'minimap circle x 1684-1904, y 812-1032'),
    (('movers',), 'MinimapClusterMover', S('BOTTOMRIGHT,UIParent,BOTTOMRIGHT,-16,16'), S('BOTTOMRIGHT,UIParent,BOTTOMRIGHT,-4,4'), 'zone and clock line under the minimap'),
    (('movers',), 'DTPanelCoordsMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-428,16'), S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-76,49'), 'coords left of the bags, off the minimap'),
    (('movers',), 'BagsMover', S('BOTTOMRIGHT,UIParent,BOTTOMRIGHT,-244,16'), S('BOTTOMRIGHT,UIParent,BOTTOMRIGHT,-241,4'), 'bags x 1500-1676, y 1040-1064'),
    (('movers',), 'ReputationBarMover', S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-244,48'), S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,4'), 'rep bar beside the minimap, not on it'),
    (('movers',), 'ElvUF_PartyMover', S('TOPLEFT,ElvUIParent,TOPLEFT,16,-336'), S('TOPRIGHT,ElvUIParent,CENTER,-360,-10'), 'party x 16-324, y 336-568, out of the play area'),
    (('movers',), 'LeftChatMover', S('BOTTOMLEFT,UIParent,BOTTOMLEFT,16,232'), S('BOTTOMLEFT,UIParent,BOTTOMLEFT,4,4'), 'General/Log chat y 640-848, above Loot/Trade, not under it'),
    (('movers',), 'RightChatMover', S('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,16'), S('BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-232,4'), 'chat to the bottom left, clear of tracker, minimap and bags'),
]


def stop(msg):
    raise SystemExit('build_tv3: ' + msg + ' Nothing was written.')


def block_bounds(lines, header):
    hits = [i for i, l in enumerate(lines) if l.strip() == header + ' = {']
    if len(hits) != 1:
        stop('%s: %d blocks in the file.' % (header, len(hits)))
    return hits[0]


def build(src, dst, changes_path=None):
    if os.path.abspath(src) == os.path.abspath(dst) or (os.path.exists(dst) and os.path.samefile(src, dst)):
        stop('the output is the input file; give another name.')
    sv = SV(src)
    sv.check()
    original = list(sv.L)
    root = ['["profiles"]', PROFILE]
    a = sv.resolve('ElvDB', root, create=False)
    if a is None:
        stop('profile "Bonhomme-TV-Desk" not found.')
    block_bounds(sv.L, PROFILE)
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
        p = '/'.join(path + (key,))
        if p in seen:
            stop('%s is listed twice.' % p)
        seen.add(p)
        cur = get(path, key)
        if old is ABSENT:
            if cur is not None:
                stop('%s should be absent but holds %r.' % (p, cur))
            if sv.resolve('ElvDB', root + ['["%s"]' % k for k in path], create=False) is None and p != 'unitframe/units/target/power/height':
                stop('the table holding %s is missing.' % p)
        elif cur != old:
            stop('%s holds %r, written against %r.' % (p, cur, old))
        sv.set('ElvDB', root + ['["%s"]' % k for k in path], '["%s"]' % key, new)
        done.append({'path': p, 'old': '(absent: ElvUI default)' if old is ABSENT else old, 'new': new, 'why': why})

    # self-check: the lines before and after the Desk block are the input's, byte for byte
    e1 = sv.end(a)
    added = (e1 - e0)
    if sv.L[:a] != original[:a] or sv.L[e1 + 1:] != original[e0 + 1:] or len(sv.L) - len(original) != added:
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
