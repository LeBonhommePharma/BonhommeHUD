"""BonhommeHUD 1.24.0: the ViewFinity S8 layout measured with the real sizes, and what it does to what was there before.

Through 1.23.1 the overlap check used sizes typed by hand (bar 1 as one row of 492 x 40, where LP's is two rows of six,
227 x 79), so it passed while bar 2 sat on bar 1. Here LP's own exported profile (elvui/Bonhomme-HUD2.lua, the closest in
this repository to Bonhomme-Mac) is loaded as Bonhomme-Mac, /bhud s8 runs in the mock game, and every size is worked out
from the profile that comes out of it. A place the layout does not set is looked up where ElvUI looks: its own
"anniversary" default. The game's own frames stand in as mocks with Edit Mode's wrapped SetPoint.

  1. real sizes: nothing on anything else, nothing off the screen, the middle clear, both sides even
  2. every write can be undone, and what you moved stays
  3. the game's frames: size and every anchor kept, Edit Mode never marked as changed, all back on the Mac
  4. Polestar and the quest list
  5. a failed step is named; the fight waits; other profiles are never touched
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import P, dumped, mover, said  # noqa: E402
import s8_mock  # noqa: E402

# 1.30.0: every piece is up at once here, so the "you are stunned" icon shows and your own bar has stepped aside for it
STUNNED = '\nLossOfControlFrame = { IsShown = function() return true end }\n'


def world(extra='', **kw):
    return s8_mock.world(STUNNED + extra, **kw)


def s8(extra=''):
    return s8_mock.s8(STUNNED + extra)


# ---------------------------------------------------------------------------------------------------------------------
print('== 1. real sizes on the 2560 x 1440 canvas')
W, H = 2560, 1440
w = s8()
MAC = 'ElvDB.profiles["Bonhomme-Mac"]'


def get(path, default):
    v = w.ev('(function() local t = %s for k in (%r):gmatch("[^.]+") do if type(t) ~= "table" then return nil end t = t[tonumber(k) or k] end return t end)()' % (P, path))
    return default if v is None else v


def bar(key, buttons, per_row, size, spacing, pad, backdrop):
    """An ElvUI bar: rows of square buttons, their gaps, and the backdrop's margin when it has one."""
    a = 'actionbar.%s.' % key
    n, per = int(get(a + 'buttons', buttons)), int(get(a + 'buttonsPerRow', per_row))
    s, gap = get(a + 'buttonSize', size), get(a + 'buttonSpacing', spacing)
    h = s if get(a + 'keepSizeRatio', True) else get(a + 'buttonHeight', s)
    cols = min(n, per)
    rows = -(-n // per)
    m = 2 * get(a + 'backdropSpacing', pad) if get(a + 'backdrop', backdrop) else 0
    return cols * s + (cols - 1) * gap + m, rows * h + (rows - 1) * gap + m


def unit(u, width, height):
    return get('unitframe.units.%s.width' % u, width), get('unitframe.units.%s.height' % u, height)


def cast(u, width, height):
    return get('unitframe.units.%s.castbar.width' % u, width), get('unitframe.units.%s.castbar.height' % u, height)


def group(u, width, height, cols, rows, gap):
    a, b = unit(u, width, height)
    return cols * a + (cols - 1) * gap, rows * b + (rows - 1) * gap


def data(k, width, height):
    return get('databars.%s.width' % k, width), get('databars.%s.height' % k, height)


def aura(k):
    a = 'auras.%s.' % k
    return ((get(a + 'horizontalSpacing', 6) + get(a + 'size', 32)) * get(a + 'wrapAfter', 12),
            (get(a + 'verticalSpacing', 12) + get(a + 'height', 32)) * get(a + 'maxWraps', 3))


def sizes():
    mini = get('general.minimap.size', 175)
    return {
        # name: (width, height) and, where the profile has a say, worked out from it. The second arguments are ElvUI's defaults
        'ElvAB_1': bar('bar1', 12, 12, 32, 2, 2, False), 'ElvAB_2': bar('bar2', 12, 12, 32, 2, 2, False), 'ElvAB_3': bar('bar3', 6, 6, 32, 2, 2, False),
        'ElvAB_4': bar('bar4', 12, 1, 32, 2, 2, True), 'ElvAB_5': bar('bar5', 6, 6, 32, 2, 2, False), 'ElvAB_6': bar('bar6', 12, 12, 32, 2, 2, False),
        'PetAB': (273, 26), 'ShiftAB': (204, 26), 'MicrobarMover': (242, 32),
        'BossButton': (52, 52), 'ZoneAbility': (52, 52), 'VehicleLeaveButton': (32, 32), 'TotemTrackerMover': (140, 40),
        'ElvUF_PlayerMover': unit('player', 270, 54), 'ElvUF_TargetMover': unit('target', 270, 54),
        'ElvUF_TargetTargetMover': unit('targettarget', 130, 36), 'ElvUF_PetMover': unit('pet', 130, 36),
        'ElvUF_FocusMover': unit('focus', 190, 36), 'ElvUF_FocusTargetMover': (190, 26),
        'ElvUF_PlayerCastbarMover': cast('player', 270, 18), 'ElvUF_TargetCastbarMover': cast('target', 270, 18),
        'ElvUF_FocusCastbarMover': (cast('focus', 190, 18)[0] + 36, cast('focus', 190, 18)[1]), 'ElvUF_PetCastbarMover': cast('pet', 130, 8),
        'ClassBarMover': (get('unitframe.units.player.classbar.detachedWidth', 250), get('unitframe.units.player.classbar.height', 10)),
        'AdditionalPowerMover': (194, 5), 'ElvNP_PlayerMover': (150, 30),
        'ElvUF_PartyMover': (unit('party', 184, 54)[0] + 96, group('party', 184, 54, 1, 5, 3)[1]), 'ElvUF_Raid1Mover': group('raid1', 80, 44, 8, 5, 2),
        'ElvUF_Raid2Mover': group('raid2', 80, 44, 5, 5, 1), 'ElvUF_Raid3Mover': group('raid3', 80, 26, 5, 8, 1), 'ElvUF_RaidpetMover': (330, 162),
        'ElvUF_TankMover': (241, 63), 'ElvUF_AssistMover': (120, 63),
        'BossHeaderMover': (190, 8 * 32 + 7 * 16), 'ArenaHeaderMover': (190, 5 * 32 + 4 * 16),
        'ExperienceBarMover': data('experience', 348, 10), 'ReputationBarMover': data('reputation', 222, 10), 'ThreatBarMover': data('threat', 472, 12),
        'HonorBarMover': data('honor', 222, 10), 'PetExperienceBarMover': data('petExperience', 222, 10),
        'LeftChatMover': (get('chat.panelWidth', 412), get('chat.panelHeight', 180)), 'RightChatMover': (get('chat.panelWidthRight', 412), get('chat.panelHeightRight', 180)),
        'MinimapMover': (mini + 2, mini + 23), 'BuffsMover': aura('buffs'), 'DebuffsMover': aura('debuffs'),
        'BNETMover': (250, 48), 'BelowMinimapContainerMover': (180, 40), 'QueueStatusMover': (33, 33), 'BagsMover': (161, 23),
        'TooltipMover': (240, 80), 'ElvUIBagMover': (200, 22), 'ElvUIBankMover': (200, 22), 'DTPanelCoordsMover': (132, 22), 'DTPanelQuickJoinMover': (100, 22),
        'GMMover': (140, 40), 'SocialMenuMover': (30, 30), 'LootFrameMover': (220, 40), 'VOICECHAT': (200, 32),
        'TopCenterContainerMover': (260, 44), 'PowerBarContainerMover': (260, 40), 'AltPowerBarMover': (250, 24), 'MirrorTimer1Mover': (206, 26),
        'MirrorTimer2Mover': (206, 26), 'MirrorTimer3Mover': (206, 26), 'PrivateRaidWarningMover': (300, 34), 'AlertFrameMover': (300, 60),
        'BossBannerMover': (300, 60), 'EventToastMover': (300, 48), 'LossControlMover': (240, 56),
    }


SIZE = sizes()
# where ElvUI puts a mover the profile does not name (its "anniversary" layout, else its ALL list), read from its public source
FALLBACK = {
    'ClassBarMover': 'BOTTOM,ElvUIParent,BOTTOM,0,80', 'AdditionalPowerMover': 'BOTTOM,ElvUIParent,BOTTOM,-136,229',
    'ElvUF_PetCastbarMover': 'BOTTOM,ElvUIParent,BOTTOM,-187,113', 'BagsMover': 'BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,17',
    'DTPanelCoordsMover': 'BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-76,49', 'DTPanelQuickJoinMover': 'BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,318,250',
    'QueueStatusMover': 'BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-201,49', 'HonorBarMover': 'BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,4,4',
    'MirrorTimer2Mover': 'TOPRIGHT,ElvUIParent,TOPRIGHT,-310,-247', 'MirrorTimer3Mover': 'TOPRIGHT,ElvUIParent,TOPRIGHT,-310,-265',
    'PowerBarContainerMover': 'TOP,ElvUIParent,TOP,0,-46', 'PrivateRaidWarningMover': 'TOP,ElvUIParent,TOP,0,-240',
    'ElvNP_PlayerMover': 'TOP,ElvUIParent,CENTER,0,-300', 'SocialMenuMover': 'TOPLEFT,ElvUIParent,TOPLEFT,4,-187',
    'ElvUF_FocusTargetMover': 'BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-513,277', 'ElvUF_RaidpetMover': 'TOPLEFT,ElvUIParent,BOTTOMLEFT,0,808',
}
# movers ElvUI makes only on other versions of the game: naming one places nothing
DEAD = {'ObjectiveFrameMover', 'DurabilityFrameMover', 'VehicleSeatMover', 'TotemBarMover'}


def box(point, rel, x, y, bw, bh):
    ax = {'L': 0, 'R': W}.get('L' if 'LEFT' in rel else 'R' if 'RIGHT' in rel else '', W / 2) + x
    ay = (0 if 'BOTTOM' in rel else H if 'TOP' in rel else H / 2) + y
    left = ax if 'LEFT' in point else ax - bw if 'RIGHT' in point else ax - bw / 2
    low = ay if 'BOTTOM' in point else ay - bh if 'TOP' in point else ay - bh / 2
    return (left, low, left + bw, low + bh)


def placed(name):
    s = mover(w, name) or FALLBACK.get(name)
    if s is None:
        return None
    p, _, r, x, y = str(s).split(',')
    return box(p, r, float(x), float(y), *SIZE[name])


def native(name, bw, bh):
    pt = w.ev('At(%r)' % name).split('; ')[0].split(' ')
    k = w.ev('%s.scale' % name)
    return box(pt[0], pt[2], float(pt[3]) * k, float(pt[4]) * k, bw * k, bh * k)


STACK = 4 + SIZE['ElvUF_PlayerCastbarMover'][1] + 2 + 16 + 2 + 16       # Near.lua: gap, cast bar, gap, main hand, gap, off hand


def pieces():
    boxes = {n: placed(n) for n in SIZE}
    boxes = {n: b for n, b in boxes.items() if b}
    own = boxes['Personal Resource Display'] = native('PersonalResourceDisplayFrame', 200, 75)
    if w.ev('NS.Near.Spot() ~= nil'):       # 1.32.0: your cast bar and two swing bars hang from your own bar
        boxes['cast bar and swing bars, under your own bar'] = (own[0] - 1, own[1] - STACK, own[2] + 1, own[1])
    else:       # 1.26.0: the swing bars' own frame, two bars tall (main and off hand; the wand stands alone)
        swing = w.ev('BonhommeHUDSwing.points[1]')
        boxes['swing and wand bars, in the middle'] = box(swing[1], swing[3], swing[4], swing[5], w.ev('BonhommeHUDSwing.w'), 2 * 22 - 2)
    boxes['damage meter'] = native('DamageMeter', 400, 200)
    dm = boxes['damage meter']
    boxes['damage meter, window 2'] = (dm[2] + 12, dm[1], dm[2] + 412, dm[3])
    boxes['quest list, up to 300 tall'] = native('ObjectiveTrackerFrame', 260, 300)
    pol = w.ev('At("PolestarGuideFrame")').split(' ')
    px, py = float(pol[3]) * 0.85, float(pol[4]) * 0.85
    boxes['Polestar at its tallest'] = box(pol[0], pol[2], px, py, 260 * 0.85, 0.3 * H)
    plan = w.ev('BonhommeHUDDB.plan.point')
    boxes['gold plan'] = box(plan[1], plan[2], plan[3], plan[4], 394 * 1.3, 200 * 1.3)      # 1.26.0: drawn at 1.3 here
    boxes["BonhommeGuide's strip"] = box('TOP', 'TOP', 0, -16, 900, 56)
    boxes['N64HUD layer name'] = box('BOTTOM', 'BOTTOM', 0, 190, 96, 34)
    boxes['blessing panel'] = box('CENTER', 'CENTER', 320, 120, 260, 40)
    boss = boxes['BossHeaderMover']
    boxes['boss auras, icons and last cast bar'] = (boss[0] - 102, boss[1] - 14, boss[2] + 39, boss[3])
    return boxes


missing = sorted(n for n in SIZE if placed(n) is None)
check('1 every live mover has a place', missing, [])
boxes = pieces()
pc = boxes['ElvUF_PlayerCastbarMover']

# never on screen together: party (2 to 5 players) and the raid sizes; boss and arena; and a frame with its own parts
APART = [{'ElvUF_PartyMover', 'ElvUF_Raid1Mover', 'ElvUF_Raid2Mover', 'ElvUF_Raid3Mover'},
         {'BossHeaderMover', 'ArenaHeaderMover', 'boss auras, icons and last cast bar'}]


def overlaps(boxes):
    names, bad = sorted(boxes), []
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            if any(a in g and b in g for g in APART):
                continue
            x, y = boxes[a], boxes[b]
            if x[0] < y[2] - 0.01 and x[2] > y[0] + 0.01 and x[1] < y[3] - 0.01 and x[3] > y[1] + 0.01:
                bad.append('%s on %s' % (a, b))
    return bad


check('1 bar 1 is measured as it is: two rows of six (227 x 79)', SIZE['ElvAB_1'], (227, 79))
bad = overlaps(boxes)
check('1 none of the %d pieces sits on another, at their real sizes' % len(boxes), bad, [])
check('1 every piece is on the screen, 8 units or more from its edge', sorted(n for n, b in boxes.items() if b[0] < 8 or b[1] < 8 or b[2] > W - 8 or b[3] > H - 8), [])
mid = (1100, 600, 1460, 900)
check('1 the middle, where your character stands, is clear (only the "you are stunned" icon comes there)',
      sorted(n for n, b in boxes.items() if b[0] < mid[2] and b[2] > mid[0] and b[1] < mid[3] and b[3] > mid[1]), ['LossControlMover'])
# 1.29.0: your own health and mana bar stands under your character. FEET: how far under the middle of the screen the feet are in
# his six pictures of 22 and 23 Dec 2026 (54 to 70, the camera far out, flat or steep). 1.30.0: it follows the zoom (its own
# checks are in test_bonhommehud_under.py); here every piece is up at once, the "you are stunned" icon too, so it stands under that
FEET = 70
own = boxes['Personal Resource Display']
check('1 your own bar is centred on your character', (own[0] + own[2]) / 2, W / 2)
check('1 it is under your feet', H / 2 - own[3] >= FEET, True)
check('1 it is the first thing under them: 8 or less under the "you are stunned" icon', 0 <= boxes['LossControlMover'][1] - own[3] <= 8, True)
low = {n: b for n, b in boxes.items() if n not in ('Personal Resource Display', 'cast bar and swing bars, under your own bar') and b[0] < own[2] and b[2] > own[0] and b[3] <= own[1]}
check('1 at its tallest (75), with your cast bar and two swing bars under it, it still ends above what comes next', own[1] - STACK - max(b[3] for b in low.values()) >= 10, True)
# the game's row of utility cooldowns hangs on the bar's right edge in his Edit Mode layout: 5 icons at level 25, room here for 12
row = (own[2], own[3] - 34, own[2] + 12 * 30, own[3])
check('1 and the row of cooldown icons that hangs on its right side has the place to itself',
      sorted(n for n, b in boxes.items() if b[0] < row[2] - 0.01 and b[2] > row[0] + 0.01 and b[1] < row[3] and b[3] > row[1]), [])
# 1.30.0: at every zoom, indoors and out, with the icon and the buttons that come and go up or not: the bar with five cooldown
# icons on its right sits on nothing that is there
bad = []
for z in (60, 39, 25, 15, 10, 8, 7, 5, 2, 0):
    for inside in (False, True):
        for stunned in (False, True):
            for button in (False, True):
                top, size = w.ev('function(...) return { NS.Under.Want(...) } end')(z, inside, stunned, button, 1, 34, STACK).values()
                b = box('TOP', 'CENTER', 0, -top, 200 * size, 34 * size)
                under = (b[0] - 1, b[1] - STACK, b[2] + 1, b[1])          # 1.32.0
                b = (b[0], b[1], b[2] + 5 * 30 * size, b[3])
                # ElvUI's own plate for you is off unless its "static position" is on, which it is on none of his profiles
                away = {'Personal Resource Display', 'ElvNP_PlayerMover', 'cast bar and swing bars, under your own bar'} | (set() if stunned else {'LossControlMover'}) | (set() if button else {'BossButton', 'ZoneAbility', 'VehicleLeaveButton'})
                hit = [n for n, o in boxes.items() if n not in away and any(q[0] < o[2] - 0.01 and q[2] > o[0] + 0.01 and q[1] < o[3] - 0.01 and q[3] > o[1] + 0.01 for q in (b, under))]
                bad += ['zoom %s, inside %s, stunned %s, button %s: %s' % (z, inside, stunned, button, n) for n in hit]
check('1 at every zoom, stunned or not, with a button up or not, it sits on nothing', bad, [])
w.slash('near off')
apart = pieces()
check('1 /bhud near off: the swing bars in the middle sit on nothing either', ('swing and wand bars, in the middle' in apart, overlaps(apart)), (True, []))
w.slash('near on')
pl, tg = boxes['ElvUF_PlayerMover'], boxes['ElvUF_TargetMover']
check('1 you and your target mirror each other about the middle', (pl[0] + tg[2], pl[2] + tg[0], pl[1], pl[3]), (W, W, tg[1], tg[3]))
check('1 the bars left and right of bar 1 stand the same distance from it', boxes['ElvAB_1'][0] - boxes['ElvAB_3'][2], boxes['ElvAB_2'][0] - boxes['ElvAB_1'][2])
check('1 your cast bar is as wide as your frame, under it', (pc[0], pc[2], pc[3] <= pl[1]), (pl[0], pl[2], True))
check('1 no place is given to a mover this game does not have', sorted(DEAD & {str(k) for k in w.ev(P + '.movers')}), [])
if os.environ.get('S8_BOXES'):       # for the picture of the layout
    import json
    json.dump({n: [round(v, 2) for v in b] for n, b in boxes.items()}, open(os.environ['S8_BOXES'], 'w'), indent=1)

# 1.26.0: the sizes of LP's real game, read off his screenshots of 22 Dec 2026: buttons of 45, where the export has 36
print('== 1b. the same with the bars as they are in his game: 45 a button (1.25.0 laid each side bar 27 over the middle one)')
REAL = 'for _, b in ipairs({ "bar1", "bar2", "bar3" }) do local t = %s.actionbar[b] t.buttonSize = 45 t.buttons = 12 t.buttonsPerRow = 6 t.buttonSpacing = 2 t.keepSizeRatio = true end' % MAC
w = s8(REAL)
SIZE = sizes()
boxes = pieces()
check('1b the bars measure 281 wide or more', [SIZE[n][0] >= 280 for n in ('ElvAB_1', 'ElvAB_2', 'ElvAB_3')], [True] * 3)
check('1b none of the %d pieces sits on another' % len(boxes), overlaps(boxes), [])
check('1b every piece is on the screen', sorted(n for n, b in boxes.items() if b[0] < 8 or b[1] < 8 or b[2] > W - 8 or b[3] > H - 8), [])
check('1b the side bars stand 8 from the middle one, both sides', (boxes['ElvAB_1'][0] - boxes['ElvAB_3'][2], boxes['ElvAB_2'][0] - boxes['ElvAB_1'][2]), (8, 8))
for size in (24, 32, 40, 50, 55):
    w = s8(REAL.replace('= 45', '= %d' % size))
    SIZE = sizes()
    check('1b and with buttons of %d' % size, overlaps(pieces()), [])
w = s8()
SIZE = sizes()
w.run('for _, b in ipairs({ "bar1", "bar2", "bar3" }) do local t = %s.actionbar[b] t.buttonSize = 45 t.buttons = 12 t.buttonsPerRow = 6 end' % P)
w.slash('s8')
SIZE = sizes()
check('1b buttons made bigger in ElvUI afterwards: the bars and frames follow at the next /bhud s8 or login', overlaps(pieces()), [])

# ---------------------------------------------------------------------------------------------------------------------
print('== 2. what was there before, and what you change')
OLD_S8 = r'''
ElvDB.profiles["Bonhomme-S8"] = DUP(ElvDB.profiles["Bonhomme-Mac"])
ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover = "CENTER,ElvUIParent,CENTER,1,2"
ElvDB.profiles["Bonhomme-S8"].movers.Mine = "TOP,ElvUIParent,TOP,9,-9"
ElvDB.profiles["Bonhomme-S8"].chat.panelWidth = 600
ElvDB.global.general.eyefinity = true
current = "Bonhomme-S8"
ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"]
BEFORE = DUP(ElvDB.profiles["Bonhomme-S8"])
OTHERS = DUP({ ElvDB.profiles["Bonhomme-Mac"], ElvDB.profiles["Bonhomme-HUD2"], ElvDB.profiles["Bonhomme-TV-Desk"] })
'''
w = world(OLD_S8)
check('2 a login on an S8 profile you had made yourself writes the layout', mover(w, 'MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')
check('2 and keeps that profile first, whole', dumped(w, 'ElvDB.profiles["Bonhomme-S8-Before"]') == dumped(w, 'BEFORE'), True)
check('2 and says how to get it back', said(w, '/bhud s8 undo'), True)
w.slash('s8 undo')
check('2 /bhud s8 undo: every value of it is back', dumped(w, P) == dumped(w, 'BEFORE'), True)
check('2 the game frames are back too', w.ev('At("PersonalResourceDisplayFrame")'), 'BOTTOM UIParent BOTTOM -410 380')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
check('2 and it stays undone at the next login', dumped(w, P) == dumped(w, 'BEFORE'), True)
w.slash('auto')
check('2 /bhud auto leaves it undone', dumped(w, P + '.movers') == dumped(w, 'BEFORE.movers'), True)
check("2 ElvUI's multi-monitor switch stays off here all the same", w.ev('ElvDB.global.general.eyefinity'), False)
w.slash('s8 redo')
check('2 /bhud s8 redo puts the layout on again', mover(w, 'MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')

HAND = '%s.movers.LeftChatMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60" %s.chat.panelWidth = 512' % (P, P)
KEPT = ('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60', 512)


def hand(w):
    return mover(w, 'LeftChatMover'), w.ev(P + '.chat.panelWidth')


w = s8()
w.run(HAND)
w.slash('s8')
check('2 a chat you moved and widened stays through /bhud s8', hand(w), KEPT)
w.slash('auto')
check('2 through /bhud auto', hand(w), KEPT)
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
check('2 through a login', hand(w), KEPT)
w.slash('mac')
w.slash('s8')
check('2 through a trip to the Mac screen and back', hand(w), KEPT)
w.run('ElvDB.global.general.eyefinity = true')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
check('2 and when the multi-monitor switch was turned on and is healed', (hand(w), w.ev('ElvDB.global.general.eyefinity')), (KEPT, False))
w.run('BonhommeHUDDB.s8LayoutVer = "1.0.0" BonhommeHUDDB.s8Wrote.movers.MinimapMover = "TOP,ElvUIParent,TOP,1,1" %s.movers.MinimapMover = "TOP,ElvUIParent,TOP,1,1"' % P)
w.slash('s8')
check('2 a newer layout moves what you left alone and keeps what you moved', (mover(w, 'MinimapMover'), hand(w)), ('TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16', KEPT))
check('2 and says how much of yours it kept', said(w, '2 changed by you and kept'), True)
w.slash('reset-s8')
check('2 /bhud reset-s8 is the one command that starts over', hand(w), ('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,16', 430))
w.slash('s8 undo')
check('2 and even that can be undone', hand(w), KEPT)

w = s8()
check('2 the trim made for the Mac leaves the cast bars as wide as the frames', (w.slash('trim'), w.ev(P + '.unitframe.units.player.castbar.width'))[1], 240)

# ---------------------------------------------------------------------------------------------------------------------
print("== 3. the game's own frames")
w = s8()
check('3 the damage meter: its frame is moved, whose size Edit Mode sets', w.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 16 -100')
check('3 its first window keeps both anchors, so it keeps that size', w.ev('At("DamageMeterSessionWindow1")'), 'TOPLEFT DamageMeter TOPLEFT 0 0; BOTTOMRIGHT DamageMeter BOTTOMRIGHT 0 0')
check('3 a second window stands beside it', w.ev('At("DamageMeterSessionWindow2")'), 'TOPLEFT DamageMeter TOPRIGHT 12 0')
check('3 Edit Mode is never told its layout changed', w.ev('dirty'), 0)
w.run('DamageMeterSessionWindow2.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 900, -500 } }')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
check('3 a second window you drag stays where you drag it', w.ev('At("DamageMeterSessionWindow2")'), 'TOPLEFT UIParent TOPLEFT 900 -500')
w.run('EditModeManagerFrame.UpdateLayoutInfo(EditModeManagerFrame)')
OWN = 'TOP CENTER -122.0 0.75'
check('3 when Edit Mode loads its layout again, the frames come back here', (w.ev('Own()'), w.ev('At("DamageMeter")')),
      (OWN, 'TOPLEFT UIParent TOPLEFT 16 -100'))
saved = 'BonhommeHUDDB = ' + w.ev('(function() local function d(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end '
                                    'local o = {} for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end return "{" .. table.concat(o, ",") .. "}" end return d(BonhommeHUDDB) end)()')
w2 = world('ElvDB.profiles["Bonhomme-S8"] = DUP(ElvDB.profiles["Bonhomme-Mac"]) current = "Bonhomme-S8" ElvUI[1].db = ElvDB.profiles[current]\n'
           'DamageMeterSessionWindow2.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 900, -500 } }', saved=saved)
w2.slash('mac')
check('3 after a new login, /bhud mac puts every frame back, the second window included',
      [w2.ev('At(%r)' % n) for n in ('PersonalResourceDisplayFrame', 'DamageMeter', 'ObjectiveTrackerFrame', 'DamageMeterSessionWindow2')],
      ['BOTTOM UIParent BOTTOM -410 380', 'TOPLEFT UIParent TOPLEFT 280 -40', 'TOPRIGHT UIParent TOPRIGHT -110 -275', 'TOPLEFT UIParent TOPLEFT 700 -300'])
w2.run('EditModeManagerFrame.UpdateLayoutInfo(EditModeManagerFrame)')
check('3 and on the Mac Edit Mode is left alone', w2.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 280 -40')
w = s8('PersonalResourceDisplayFrame.scale = 2')
check('3 your own bar scaled in Edit Mode still starts there', w.ev('Own()'), 'TOP CENTER -122.0 1.50')
w = s8('DamageMeter.scale = 2')
check('3 a frame scaled in Edit Mode still lands 16 from the edge', w.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 8 -50')
# 1.29.0: from 1.28.0, whose layout had your own bar top left: it moves at the login, and /bhud mac still gives back what Edit Mode had
w = s8()
w.run('PersonalResourceDisplayFrame.points = { { "BOTTOM", "UIParent", "BOTTOM", -410, 380 } }')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
check('3 at the next login your own bar is under your character', w.ev('Own()'), OWN)
w.slash('mac')
check("3 and /bhud mac gives back Edit Mode's place", w.ev('At("PersonalResourceDisplayFrame")'), 'BOTTOM UIParent BOTTOM -410 380')

# ---------------------------------------------------------------------------------------------------------------------
print('== 4. Polestar and the quest list')
SPOT = 'TOPLEFT UIParent BOTTOMLEFT 2733 1341'      # (2560 - 16) / 0.85 - 260 and (1440 - 300) / 0.85
w = s8()
check('4 Polestar stands on the right edge, under the minimap', w.ev('At("PolestarGuideFrame")'), SPOT)
w.run('PolestarZone()')
check('4 and still does after a zone change, when Polestar pins its own window again', w.ev('At("PolestarGuideFrame")'), SPOT)
w.slash('mac')
check('4 on the Mac it is back in its own default place, which is where it was', (w.ev('ps["ui.pos"]'), w.ev('At("PolestarGuideFrame")')), (None, 'TOPRIGHT UIParent TOPRIGHT -64 -240'))
w = world('UIParent.GetWidth = function() return 2276 end UIParent.GetHeight = function() return 1280 end')
w.slash('s8')
w.run('UIParent.GetWidth = function() return 2560 end UIParent.GetHeight = function() return 1440 end')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
check("4 /bhud s8 given at the Mac's scale: after the reload Polestar goes to the place of the new canvas", w.ev('At("PolestarGuideFrame")'), SPOT)
w.run('ps["ui.width"] = 300 Polestar.Set("ui.scale", 1)')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
check('4 and a wider Polestar window still ends 16 from the right edge', w.ev('ps["ui.pos"][1] + 300'), 2544)
w = s8('ps["ui.pos"] = { 1700, 580 }')
w.run('Polestar.Set("ui.pos", { 100, 900 })')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
w.slash('s8')
check('4 a place you drag it to on this screen stays', w.ev('ps["ui.pos"][1]'), 100)
w.slash('mac')
there = w.ev('ps["ui.pos"][1]')
w.slash('s8')
check('4 each screen remembers its own', (there, w.ev('ps["ui.pos"][1]')), (1700, 100))
w = s8()
check('4 the quest list is below Polestar', w.ev('At("ObjectiveTrackerFrame")'), 'TOPRIGHT UIParent TOPRIGHT -16 -744')
w = s8('Polestar = nil')
check('4 without Polestar it takes the place under the minimap', w.ev('At("ObjectiveTrackerFrame")'), 'TOPRIGHT UIParent TOPRIGHT -16 -300')
w = s8('trackerDefault = true')
check('4 a quest list in its default place: the column it hangs in is moved, not the list', (w.ev('At("RightColumn")'), w.ev('At("ObjectiveTrackerFrame")')),
      ('TOPRIGHT UIParent TOPRIGHT -16 -744', 'TOPRIGHT UIParent TOPRIGHT -110 -275'))
w.run('ManageFramePositions()')
check('4 and again when the game lays that column out', w.ev('At("RightColumn")'), 'TOPRIGHT UIParent TOPRIGHT -16 -744')
w.run('combat = true ManageFramePositions()')
check('4 not during a fight', w.ev('At("RightColumn")'), 'TOPRIGHT UIParent TOPRIGHT -5 -260')
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('4 but right after it', w.ev('At("RightColumn")'), 'TOPRIGHT UIParent TOPRIGHT -16 -744')
w.slash('mac')
check('4 and the game has it back on the Mac', w.ev('At("RightColumn")'), 'TOPRIGHT UIParent TOPRIGHT -5 -260')

# ---------------------------------------------------------------------------------------------------------------------
print('== 5. failures, fights, and everything else')
w = s8('ElvUI[1].SetMoversPositions = function() error("movers broke") end')
check('5 a step ElvUI refuses is named in chat', said(w, 'ElvUI movers') and said(w, 'movers broke'), True)
w.clear()
w.slash('check all')
check('5 and in /bhud check all', said(w, 'the ViewFinity S8 layout: this step failed'), True)
w = s8()
check('5 with nothing failing, nothing of the kind is said', said(w, 'failed, last one'), False)
w = world(OLD_S8 + 'combat = true')
check('5 a login in a fight writes nothing', dumped(w, P) == dumped(w, 'BEFORE'), True)
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('5 and the layout follows the fight', mover(w, 'MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')
w.run(HAND + ' combat = true')
w.slash('reset-s8')
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('5 /bhud reset-s8 asked for in a fight rebuilds after it', hand(w), ('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,16', 430))
check('5 the Mac, HUD2 and TV profiles are the same to the last value', dumped(w, '{ ElvDB.profiles["Bonhomme-Mac"], ElvDB.profiles["Bonhomme-HUD2"], ElvDB.profiles["Bonhomme-TV-Desk"] }') == dumped(w, 'OTHERS'), True)
w.slash('mac')
check("5 ElvUI's multi-monitor switch belongs to the screen (1.26.0): on another layout on this screen it stays off", w.ev('ElvDB.global.general.eyefinity'), False)
w.run('function GetPhysicalScreenSize() return 3024, 1964 end')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(3)
check('5 and on another screen it is back as you had it', w.ev('ElvDB.global.general.eyefinity'), True)
w = s8('ps["ui.pos"] = { 1700, 580 }')
w.slash('revert')
w.slash('revert')
check('5 /bhud revert puts Polestar, the meter and the display settings back', (w.ev('ps["ui.pos"][1]'), w.ev('At("DamageMeter")')), (1700, 'TOPLEFT UIParent TOPLEFT 280 -40'))
check('5 no Lua error got out', [str(e) for e in w.ev('errs or {}').values()], [])

finish()
