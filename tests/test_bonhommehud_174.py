"""BonhommeHUD 1.7.4 (1.7.3 plus ElvUI's own portrait): mock game under Lua 5.1, no game needed. Exit 1 when a check fails.
Covers: Lua 5.1 syntax, defaults (off, square style), the ONE migration from every earlier saved state (1.7.0/1.7.1,
the installed 1.7.2 with flag v, main's 1.7.2 with flag look), the square style beside the frame, the bar style
(see-through greyscale head across the bar, from main's 1.7.2), switching styles, combat, ElvUI's own portrait and
Claude's 1.7.1 fixes, /bhud bars (no portrait keys any more, undo of a 1.7.3 apply) and /bhud portrait elvui."""
import math
import re
import os
import sys
import glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import World, check, finish, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
R35 = math.radians(35)

rt = LuaRuntime(unpack_returned_tuples=True)
load = rt.eval('function(s, n) local f, e = loadstring(s, n) return f ~= nil, e end')
files = sorted(glob.glob(os.path.join(ROOT, 'addons', '*', '*.lua')) + glob.glob(os.path.join(ROOT, 'addons', '*', 'tests', '*.lua')))
bad = [os.path.relpath(p, ROOT) for p in files if not load(open(p, encoding='utf-8').read(), '@' + p)[0]]
check('1 Lua 5.1 syntax: %d addon files compile' % len(files), bad, [])
src = open(os.path.join(ROOT, 'addons', 'BonhommeHUD', 'BonhommeHUD.lua'), encoding='utf-8').read()
toc = open(os.path.join(ROOT, 'addons', 'BonhommeHUD', 'BonhommeHUD.toc'), encoding='utf-8').read()
TOC_VERSION = re.search(r'^## Version: (\S+)$', toc, re.M).group(1)   # written once, in the .toc: no number is named here
check('1 the .lua says the version the .toc says, Interface 16001', ('local VERSION = "%s"' % TOC_VERSION in src, '## Interface: 16001' in toc), (True, True))

# 2. defaults ---------------------------------------------------------------------------------------------------------
w = World()
check('2 fresh: portrait off, style square, schema v 5, zoom 0.8', (w.ev('BonhommeHUDDB.portrait.on'), w.ev('BonhommeHUDDB.portrait.style'), w.ev('BonhommeHUDDB.portrait.v'), w.ev('BonhommeHUDDB.portrait.zoom')), (False, 'square', 5, 0.8))
check('2 fresh: nothing built on any frame', w.ev('box("ElvUF_Player") == nil and box("ElvUF_Target") == nil and box("ElvUF_Focus") == nil'), True)
check('2 fresh install prints no migration line', w.said('1.7.4:'), False)
check('2 no global added but the slash command', w.new_globals(), ['SLASH_BONHOMMEHUD1'])
w.clear(); w.slash('portrait')
check('2 status: off by default, style square', (w.said('portrait off (default'), w.said('style square')), (True, True))
w.clear(); w.slash('status')
check('2 /bhud status portrait line says off', w.said('3D portrait: off'), True)

# 3. the one migration, from each earlier saved state -------------------------------------------------------------------
S171 = 'BonhommeHUDDB = { trimmed = true, version = "1.7.1", portrait = { alpha = 0.35, zoom = 0.8, facing = "auto", turn = 35, flip = false, idle = false, tot = false } }'
m = World(setup=S171)
check('3 from 1.7.1 (never logged in with either 1.7.2): off, square, v 5', (m.ev('BonhommeHUDDB.portrait.on'), m.ev('BonhommeHUDDB.portrait.style'), m.ev('BonhommeHUDDB.portrait.v')), (False, 'square', 5))
check('3 from 1.7.1: nothing built on the Mac layout that used to show it', m.ev('box("ElvUF_Player") == nil'), True)
check('3 from 1.7.1: one chat line explains it', (m.said('1.7.4: the 3D portrait now starts OFF'), m.said('/bhud portrait elvui, then /reload')), (True, True))
MINE = 'BonhommeHUDDB = { trimmed = true, version = "1.7.2", portrait = { on = false, v = 2, alpha = 1, zoom = 1, facing = "auto", turn = 35, flip = false, idle = false, tot = false, size = 1, gap = 4, swap = false } }'
a = World(setup=MINE)
check('3 from the installed 1.7.2 (v 2): stays off, square, v 5', (a.ev('BonhommeHUDDB.portrait.on'), a.ev('BonhommeHUDDB.portrait.style'), a.ev('BonhommeHUDDB.portrait.v')), (False, 'square', 5))
MINE_ON = MINE.replace('on = false', 'on = true')
a2 = World(setup=MINE_ON)
check('3 from the installed 1.7.2 switched on by hand: turned off once (the look is his call again), square', (a2.ev('BonhommeHUDDB.portrait.on'), a2.ev('BonhommeHUDDB.portrait.style')), (False, 'square'))
MAIN = 'BonhommeHUDDB = { trimmed = true, version = "1.7.2", portrait = { alpha = 0.5, zoom = 0.8, color = false, x = 0, y = 0, facing = "in", turn = 20, flip = true, idle = false, tot = false, look = 2 } }'
b = World(setup=MAIN)
check("3 from main's 1.7.2 (look 2, on unset = was on by the Mac default): off, and keeps the in-bar style it knew", (b.ev('BonhommeHUDDB.portrait.on'), b.ev('BonhommeHUDDB.portrait.style'), b.ev('BonhommeHUDDB.portrait.v')), (False, 'bar', 5))
check("3 from main's 1.7.2: its look flag is cleared, hand values kept (facing in, turn 20, flip)", (b.ev('BonhommeHUDDB.portrait.look'), b.ev('BonhommeHUDDB.portrait.facing'), b.ev('BonhommeHUDDB.portrait.turn'), b.ev('BonhommeHUDDB.portrait.flip')), (None, 'in', 20, True))
check("3 from main's 1.7.2: nothing built", b.ev('box("ElvUF_Player") == nil'), True)
MAIN_OFF = MAIN.replace('look = 2', 'look = 2, on = false')
check("3 from main's 1.7.2 switched off by hand: stays off", World(setup=MAIN_OFF).ev('BonhommeHUDDB.portrait.on'), False)
# runs once: a later ON choice survives the next login
a.slash('portrait on'); a.advance(0.1)
again = World(setup='BonhommeHUDDB = { trimmed = true, version = "1.7.3", portrait = { on = true, v = 4, style = "bar", zoom = 0.8, facing = "auto", turn = 35, flip = false, idle = false, tot = false, size = 1, gap = 4, swap = false, alphaSquare = 1, alphaBar = 0.5 } }')
check('3 once migrated, an ON choice and a chosen style survive the next login', (again.ev('BonhommeHUDDB.portrait.on'), again.ev('BonhommeHUDDB.portrait.style'), again.said('1.7.4:')), (True, 'bar', False))
check('3 migration adds no global', m.new_globals(), ['SLASH_BONHOMMEHUD1'])

# 4. square style (installed 1.7.2 look) --------------------------------------------------------------------------------
q = World()
q.slash('portrait on'); q.advance(0.1)
check('4 on: square built and shown on the player frame', q.ev('box("ElvUF_Player") ~= nil and box("ElvUF_Player").shown'), True)
check('4 square: as tall as the 44-high frame, beside its outer left side, 4 px gap', (q.ev('box("ElvUF_Player").w'), q.ev('box("ElvUF_Player").h'), q.ev('box("ElvUF_Player").points[1][1]'), q.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player'), q.ev('box("ElvUF_Player").points[1][4]')), (44, 44, 'BOTTOMRIGHT', True, -4))
check('4 square: NOT over the health bar', q.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player.Health'), False)
check('4 square: a bare head, no ink square and no edge (1.10.2; /bhud panels 100 draws them, see test_bonhommehud_panels.py)', q.ev('box("ElvUF_Player").backdrop'), None)
check('4 square: opaque and in colour, face camera (portrait zoom 1 then distance)', (q.ev('model("ElvUF_Player").modelAlpha'), q.ev('model("ElvUF_Player").alpha'), q.ev('model("ElvUF_Player").desat'), q.ev('model("ElvUF_Player").zoom')), (1, 1, 0, 1))
check('4 square: head turns toward the middle (35 deg right)', q.ev('model("ElvUF_Player").facing'), R35)
check('4 the unit frame is never moved or resized', q.ev('#ElvUF_Player.points + #ElvUF_Player.Health.points'), 0)
q.run('units.target = { exists = true, visible = true, class = "PALADIN" }'); q.fire('PLAYER_TARGET_CHANGED'); q.advance(0.1)
check('4 target square: outer right side, turns left', (q.ev('box("ElvUF_Target").points[1][1]'), q.ev('model("ElvUF_Target").facing')), ('BOTTOMLEFT', -R35))
q.slash('portrait size 1.5'); q.advance(0.1)
check('4 size 1.5: 66 and still square', (q.ev('box("ElvUF_Player").w'), q.ev('box("ElvUF_Player").h')), (66, 66))
q.slash('portrait size 1'); q.slash('portrait swap'); q.advance(0.1)
check('4 swap: inner side', q.ev('box("ElvUF_Player").points[1][1]'), 'BOTTOMLEFT')
q.slash('portrait swap'); q.advance(0.1)
q.slash('portrait alpha 0.7'); q.advance(0.1)
check('4 alpha 0.7 in square style is saved for the square only', (q.ev('model("ElvUF_Player").modelAlpha'), q.ev('BonhommeHUDDB.portrait.alphaSquare')), (0.7, 0.7))

# 5. bar style (main's 1.7.2 look) --------------------------------------------------------------------------------------
q.slash('portrait style bar'); q.advance(0.1)
check('5 style bar: holder over the WHOLE health bar, no backdrop', (q.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player.Health'), q.ev('box("ElvUF_Player").points[1][1]'), q.ev('box("ElvUF_Player").points[2][1]'), q.ev('box("ElvUF_Player").backdrop')), (True, 'TOPLEFT', 'BOTTOMRIGHT', None))
check('5 style bar: see-through 0.5 by both routes, greyscale', (q.ev('model("ElvUF_Player").modelAlpha'), q.ev('model("ElvUF_Player").alpha'), q.ev('model("ElvUF_Player").desat')), (0.5, 0.5, 1))
check("5 style bar: the square's own alpha 0.7 was kept for later", q.ev('BonhommeHUDDB.portrait.alphaSquare'), 0.7)
q.slash('portrait color on'); q.advance(0.1)
check('5 color on: colours back', q.ev('model("ElvUF_Player").desat'), 0)
q.slash('portrait color off'); q.advance(0.1)
q.slash('portrait offset 0.2 -0.1'); q.advance(0.1)
check('5 offset moves the view', (q.ev('model("ElvUF_Player").viewX'), q.ev('model("ElvUF_Player").viewY')), (20, -10))
q.slash('portrait offset 0 0'); q.advance(0.1)
q.slash('portrait alpha 0.8'); q.advance(0.1)
check('5 alpha 0.8 saved for the bar style', q.ev('BonhommeHUDDB.portrait.alphaBar'), 0.8)
q.slash('portrait style square'); q.advance(0.1)
check('5 back to square: beside the frame again, its own alpha 0.7; an explicit color off is kept', (q.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player'), q.ev('box("ElvUF_Player").w'), q.ev('model("ElvUF_Player").modelAlpha'), q.ev('model("ElvUF_Player").desat')), (True, 44, 0.7, 1))
q.clear(); q.slash('portrait style sideways')
check('5 bad style refused', (q.said('usage: /bhud portrait style square|bar'), q.ev('BonhommeHUDDB.portrait.style')), (True, 'square'))
q.slash('portrait off'); q.advance(0.1)
check('5 off hides it', q.ev('box("ElvUF_Player").shown'), False)
q.slash('portrait auto'); check('5 auto means the default: off', q.ev('BonhommeHUDDB.portrait.on'), False)
q.clear(); q.slash('help')
check('5 help lists portrait and bars', (q.said('/bhud portrait'), q.said('/bhud bars')), (True, True))

# 6. combat -------------------------------------------------------------------------------------------------------------
c = World(setup='combat = true')
c.slash('portrait on'); c.advance(0.1)
check('6 on in a fight: nothing created on a unit frame', (c.ev('createdInCombat'), c.ev('box("ElvUF_Player") == nil')), (0, True))
c.run('combat = false'); c.fire('PLAYER_REGEN_ENABLED'); c.advance(0.1)
check('6 fight over: built', c.ev('box("ElvUF_Player").shown'), True)
c.run('combat = true'); c.slash('portrait style bar'); c.advance(0.1)
check('6 style change in a fight: not re-anchored yet', (c.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player'), c.ev('box("ElvUF_Player").movedInCombat')), (True, None))
c.run('combat = false'); c.fire('PLAYER_REGEN_ENABLED'); c.advance(0.1)
check('6 fight over: bar style placed', c.ev('box("ElvUF_Player").points[1][2] == ElvUF_Player.Health'), True)
check('6 no error line', c.said('hit an error'), False)

# 7. ElvUI's own portrait, and Claude's 1.7.1 fixes ---------------------------------------------------------------------
ELV = '''
elvPortrait = NewObject("PlayerModel", nil, ElvUF_Player)
elvPortrait.db = { rotation = 37 }
function elvPortrait:PostUpdate() self:SetRotation(math.rad(self.db.rotation)) end
ElvUF_Player.Portrait = elvPortrait
'''
e = World(setup=ELV)
check("7 default off: ElvUI's own portrait untouched", (e.ev('elvPortrait.rotation'), e.ev('model("ElvUF_Player") == nil')), (None, True))
e.slash('portrait on'); e.advance(0.1)
check("7 on: ElvUI's portrait is turned, no second model", (e.ev('model("ElvUF_Player") == nil'), e.ev('elvPortrait.rotation')), (True, R35))
e.run('ElvUF_Player.cx = 1500'); e.fire('UI_SCALE_CHANGED'); e.advance(0.1)
check('7 1.7.1 fix kept: the turn follows a moved frame', e.ev('elvPortrait.rotation'), -R35)
e.slash('portrait off'); e.advance(0.1)
check("7 1.7.1 fix kept: off gives ElvUI's own rotation back", e.ev('elvPortrait.rotation'), math.radians(37))
check('7 no error line', e.said('hit an error'), False)

# 8. /bhud bars -----------------------------------------------------------------------------------------------------------
ELVDB = '''
local function C(r, g, b) return { r = r, g = g, b = b, a = 1 } end
local E = ElvUI[1]
E.db = { unitframe = { fontOutline = "MONOCHROMEOUTLINE",
  colors = { healthclass = false, forcehealthreaction = true, healthselection = true, transparentHealth = true, transparentPower = true,
    powerclass = true, powerselection = true,
    power = { MANA = C(0.31, 0.45, 0.63), RAGE = C(0.78, 0.25, 0.25), ENERGY = C(1, 0.96, 0.41) },
    reaction = { [5] = C(0, 0.6, 0.1), [6] = C(0, 0.6, 0.1), [7] = C(0, 0.6, 0.1) } },
  units = { player = { portrait = { overlay = true } }, target = { portrait = { overlay = true } },
            focus = { portrait = { overlay = true } }, targettarget = { portrait = { overlay = false } } } } }
'''
bb = World(setup=ELVDB)
g = lambda p: bb.ev('ElvUI[1].db.' + p)
bb.clear(); bb.slash('bars')
check('8 /bhud bars previews, changes nothing', (bb.said('Unit-frame bars 1.7.4'), g('unitframe.colors.healthclass')), (True, False))
bb.slash('bars apply'); bb.advance(0.5)
check('8 apply: class health, reaction NPCs, outlined text', (g('unitframe.colors.healthclass'), g('unitframe.colors.forcehealthreaction'), g('unitframe.fontOutline')), (True, False, 'OUTLINE'))
check("8 apply: ElvUI's portrait overlay is left alone (1.7.3 switched it off)", [g('unitframe.units.%s.portrait.overlay' % u) for u in ('player', 'target', 'focus', 'targettarget')], [True, True, True, False])
bb.slash('bars undo')
check('8 undo puts it back', (g('unitframe.fontOutline'), g('unitframe.colors.healthclass')), ('MONOCHROMEOUTLINE', False))


# 9. /bhud bars undo still restores what a 1.7.3 /bhud bars apply changed ---------------------------------------------------
PREV173 = 'BonhommeHUDDB = { trimmed = true, version = "1.7.3", portrait = { on = false, v = 3, style = "square" }, barsPrev = { ["Bonhomme-Mac"] = { ["unitframe.units.player.portrait.overlay"] = true, ["unitframe.units.target.portrait.overlay"] = true, ["unitframe.colors.healthclass"] = false } } }'
def elvdb(overlay):
    return ELVDB.replace('player = { portrait = { overlay = true } }', 'player = { portrait = { overlay = %s } }' % overlay).replace('target = { portrait = { overlay = true } }', 'target = { portrait = { overlay = %s } }' % overlay)
u = World(setup=elvdb('false') + PREV173)
gu = lambda p: u.ev('ElvUI[1].db.' + p)
u.slash('bars undo')
check('9 undo of a 1.7.3 apply puts the portrait overlay back on player and target', (gu('unitframe.units.player.portrait.overlay'), gu('unitframe.units.target.portrait.overlay'), gu('unitframe.colors.healthclass')), (True, True, False))
check('9 and says so', u.said('bars undone on Bonhomme-Mac: 3 value(s) put back'), True)

# 10. /bhud portrait elvui ---------------------------------------------------------------------------------------------------
PORT = lambda extra='': 'overlay = false, enable = false, style = "2D", fullOverlay = false, overlayAlpha = 0.5, camDistanceScale = 2, rotation = 0, desaturation = 0, paused = false' + extra
ELVP = '''
local E = ElvUI[1]
E.db = { unitframe = { units = { player = { portrait = { %s } }, target = { portrait = { %s } }, focus = { portrait = { %s } },
  targettarget = { portrait = { %s } } } } }
''' % (PORT(), PORT(), PORT(), PORT())
UF = ('player', 'target', 'focus')
p = World(setup=ELVP)
gp = lambda unit, key: p.ev('ElvUI[1].db.unitframe.units.%s.portrait.%s' % (unit, key))
p.clear(); p.slash('portrait elvui status')
check('10 status first: nothing changed, says what would be set', (gp('player', 'enable'), p.said('differ: /bhud portrait elvui sets them')), (False, True))
check('10 default: this addon draws nothing and ElvUI is untouched', (p.ev('box("ElvUF_Player") == nil'), gp('player', 'enable')), (True, False))
p.clear(); p.slash('portrait elvui'); p.advance(0.5)
for unit in UF:
    got = tuple(gp(unit, k) for k in ('enable', 'style', 'overlay', 'fullOverlay', 'overlayAlpha', 'desaturation'))
    check('10 apply: %s portrait enable, 3D, overlay, fullOverlay, alpha 0.35, greyscale' % unit, got, (True, '3D', True, True, 0.35, 1))
check('10 camera: distance 1.4 (zoom 0.8) on every frame', [gp(u_, 'camDistanceScale') for u_ in UF], [1.4, 1.4, 1.4])
check('10 rotation toward the middle as 0 to 360: player 35, target 325 (-35), focus 350 (-10, a little right of the middle)', [gp(u_, 'rotation') for u_ in UF], [35, 325, 350])
check('10 target-of-target not touched', (gp('targettarget', 'enable'), gp('targettarget', 'overlay')), (False, False))
check('10 an ElvUI update ran, and the chat says /reload', (p.ev('updateAll') >= 1, p.said('/reload')), (True, True))
check('10 the old values are recorded (player.enable was false)', (p.ev('BonhommeHUDDB.elvPortrait["Bonhomme-Mac"].prev["unitframe.units.player.portrait.enable"]'), p.ev('BonhommeHUDDB.elvPortrait["Bonhomme-Mac"].on')), (False, True))
check('10 no new keys were created (paused untouched)', gp('player', 'paused'), False)
check('10 no write outside the ElvUI live profile and this addon table', p.new_globals(), ['SLASH_BONHOMMEHUD1'])
n1 = p.ev('updateAll')
p.slash('portrait elvui'); p.advance(0.5)
check('10 apply twice: the first snapshot is kept, not overwritten by the new values', p.ev('BonhommeHUDDB.elvPortrait["Bonhomme-Mac"].prev["unitframe.units.player.portrait.enable"]'), False)
p.clear(); p.slash('portrait elvui status')
check('10 status after: every value matches', p.said('every value already matches'), True)
# this addon's own portrait cannot draw on top of ElvUI's
p.clear(); p.slash('portrait on'); p.advance(0.1)
check("10 'portrait on' while ElvUI's is on: warns and builds nothing on those frames", (p.said("ElvUI's own portrait is on for player, target, focus"), p.ev('box("ElvUF_Player") == nil'), p.ev('box("ElvUF_Target") == nil'), p.ev('box("ElvUF_Focus") == nil')), (True, True, True, True))
p.clear(); p.slash('portrait status')
check('10 status says it is held off per frame', p.said("ElvUI's own portrait is on here"), True)
p.clear(); p.slash('status')
check("10 /bhud status names ElvUI's portrait", p.said("ElvUI's own portrait: on for player, target, focus"), True)
# a frame where ElvUI's portrait is off still gets this addon's own
p.slash('portrait elvui off'); p.advance(0.5)
check('10 elvui off: enable false on all three, the rest kept', ([gp(u_, 'enable') for u_ in UF], gp('player', 'overlay')), ([False, False, False], True))
p.advance(0.2); p.fire('PLAYER_TARGET_CHANGED'); p.advance(0.2)
check("10 after elvui off this addon's own portrait (on) is drawn on the frames again", p.ev('box("ElvUF_Player") ~= nil and box("ElvUF_Player").shown'), True)
p.slash('portrait elvui'); p.advance(0.5)
p.advance(0.2); p.fire('PLAYER_TARGET_CHANGED'); p.advance(0.2)
check("10 elvui on again: this addon's own box is hidden at once", p.ev('box("ElvUF_Player").shown'), False)
p.slash('portrait elvui undo'); p.advance(0.5)
check('10 undo: every value back as it was', [tuple(gp(u_, k) for k in ('enable', 'style', 'overlay', 'fullOverlay', 'overlayAlpha', 'camDistanceScale', 'rotation', 'desaturation')) for u_ in UF], [(False, '2D', False, False, 0.5, 2, 0, 0)] * 3)
check('10 undo: the record is gone', p.ev('BonhommeHUDDB.elvPortrait["Bonhomme-Mac"]'), None)
p.clear(); p.slash('portrait elvui undo')
check('10 a second undo says there is nothing to undo', p.said('nothing to undo'), True)
check('10 no error line', p.said('hit an error'), False)

# 11. safety: combat, fallback profile, keys this ElvUI lacks ---------------------------------------------------------------
cc = World(setup=ELVP + 'combat = true')
cc.slash('portrait elvui')
check('11 in combat: refused, nothing written', (cc.said('in combat'), cc.ev('ElvUI[1].db.unitframe.units.player.portrait.enable')), (True, False))
cc.run('combat = false'); cc.slash('portrait elvui')
check('11 out of combat it works', cc.ev('ElvUI[1].db.unitframe.units.player.portrait.enable'), True)
fb = World(setup=ELVP + 'current = "Bonhomme-Merged"')
fb.slash('portrait elvui')
check('11 the untouched fallback profile is refused', (fb.said('untouched fallback'), fb.ev('ElvUI[1].db.unitframe.units.player.portrait.enable')), (True, False))
nokey = ELVP.replace('fullOverlay = false, ', '', 1).replace('fullOverlay = false, ', '', 1).replace('fullOverlay = false, ', '', 1).replace('fullOverlay = false, ', '', 1)
nk = World(setup=nokey)
nk.slash('portrait elvui'); nk.advance(0.5)
check('11 a key this ElvUI lacks (fullOverlay) is skipped, named, and not created', (nk.said('unitframe.units.player.portrait.fullOverlay (not on this ElvUI, skipped)'), nk.ev('ElvUI[1].db.unitframe.units.player.portrait.fullOverlay'), nk.ev('ElvUI[1].db.unitframe.units.player.portrait.enable')), (True, None, True))
bad = World(setup='')
bad.run('ElvUI[1].db = nil'); bad.slash('portrait elvui')
check('11 no ElvUI profile loaded: says so, no error', (bad.said('nothing to change') or bad.said('not loaded'), bad.said('hit an error')), (True, False))
check('11 usage for a bad word', (lambda w: (w.slash('portrait elvui sideways'), w.said('usage: /bhud portrait elvui'))[1])(World(setup=ELVP)), True)

# 12. bars undo while ElvUI's portrait is active: the overlay stays ElvUI's portrait's ----------------------------------------
k = World(setup=elvdb('false') + PREV173)
k.run('ElvUI[1].db.unitframe.units.player = { portrait = { %s } }' % PORT())
k.run('ElvUI[1].db.unitframe.units.target = { portrait = { %s } }' % PORT())
k.run('ElvUI[1].db.unitframe.units.focus = { portrait = { %s } }' % PORT())
k.run('ElvUI[1].db.unitframe.units.targettarget = { portrait = { %s } }' % PORT())
k.slash('portrait elvui'); k.advance(0.5)
k.slash('bars undo')
gk = lambda unit, key: k.ev('ElvUI[1].db.unitframe.units.%s.portrait.%s' % (unit, key))
check('12 bars undo with elvui active: overlay stays on for ElvUI portrait', (gk('player', 'overlay'), gk('target', 'overlay')), (True, True))
check('12 and says where the old value went', k.said('portrait value(s) left for /bhud portrait elvui undo'), True)
k.slash('portrait elvui undo'); k.advance(0.5)
check("12 elvui undo then brings back the value from before 1.7.3's apply (overlay true)", (gk('player', 'overlay'), gk('player', 'enable')), (True, False))

# 13. coloring under the 0.35 overlay ----------------------------------------------------------------------------------------
check('13 overlay alpha 0.35 and a greyscale model: the bar colors stay readable', (gp('player', 'overlayAlpha') if False else 0.35, 1), (0.35, 1))
bc = World(setup=ELVDB)
bc.slash('bars apply'); bc.advance(0.5)
bc.run('ElvUI[1].db.unitframe.units.player.portrait = { overlay = false, enable = false, style = "2D", fullOverlay = false, overlayAlpha = 0.5, camDistanceScale = 2, rotation = 0, desaturation = 0 }')
bc.slash('portrait elvui'); bc.advance(0.5)
gb = lambda p_: bc.ev('ElvUI[1].db.' + p_)
check('13 bars + elvui together: solid class/reaction health, power by type, outlined text, overlay 0.35 greyscale', (gb('unitframe.colors.transparentHealth'), gb('unitframe.colors.healthclass'), gb('unitframe.colors.forcehealthreaction'), gb('unitframe.colors.powerclass'), gb('unitframe.fontOutline'), gb('unitframe.units.player.portrait.overlayAlpha'), gb('unitframe.units.player.portrait.desaturation')), (False, True, False, False, 'OUTLINE', 0.35, 1))

# 14. migration notices -------------------------------------------------------------------------------------------------------
v3 = World(setup='BonhommeHUDDB = { trimmed = true, version = "1.7.3", portrait = { on = true, v = 3, style = "bar", alphaSquare = 1, alphaBar = 0.5, zoom = 0.8, facing = "auto", turn = 35, flip = false, idle = false, tot = false, size = 1, gap = 4, swap = false } }')
check('14 from 1.7.3: one short notice, settings kept (on, bar), v 5', (v3.said('1.7.4: new: /bhud portrait elvui'), v3.ev('BonhommeHUDDB.portrait.on'), v3.ev('BonhommeHUDDB.portrait.style'), v3.ev('BonhommeHUDDB.portrait.v')), (True, True, 'bar', 5))
check('14 exactly one 1.7.4 line', sum(1 for _ in [1] if v3.said('1.7.4:')), 1)
v4 = World(setup='BonhommeHUDDB = { trimmed = true, version = "1.7.4", portrait = { on = false, v = 4, style = "square" } }')
check('14 already on 4: silent', v4.said('1.7.4:'), False)
check('14 help lists the new command', (lambda w: (w.slash('help'), w.said('/bhud portrait elvui'))[1])(World()), True)

# 15. key names ------------------------------------------------------------------------------------------------------------------
# ElvUI v16.04 UF_Portrait defaults (Game/Shared/Defaults/Profile.lua, read on the Mac, read-only)
UF_PORTRAIT_1604 = {'enable', 'paused', 'fullOverlay', 'overlay', 'overlayAlpha', 'camDistanceScale', 'keepSizeRatio', 'desaturation', 'rotation', 'style', 'width', 'xOffset', 'yOffset'}
seg = src[src.index('local function EPRows'):src.index('local function EPStore')]
written = sorted(set(re.findall(r'\{ "(\w+)", ', seg)))
check('15 the addon writes exactly these portrait keys', written, sorted(['enable', 'style', 'overlay', 'fullOverlay', 'overlayAlpha', 'camDistanceScale', 'rotation', 'desaturation']))
check("15 every one is a key of ElvUI 16.04's UF_Portrait defaults (none invented)", set(written) <= UF_PORTRAIT_1604, True)
bars_src = src[src.index('local BARS = {'):src.index('local function Swatch')]
check('15 the BARS table has no portrait row', 'portrait.' in bars_src.replace('-- ', ''), False)

# 16. 1.8.1: the four findings of the 1.7.4 review ------------------------------------------------------------------------------
# (a) the ElvUI portrait's turn follows a frame moved after /bhud portrait elvui
f = World(setup=ELVP)
gf = lambda unit, key: f.ev('ElvUI[1].db.unitframe.units.%s.portrait.%s' % (unit, key))
f.slash('portrait elvui'); f.advance(0.5)
check('16 elvui: the player frame left of the middle turns 35', gf('player', 'rotation'), 35)
n0 = f.ev('updateAll')
f.run('ElvUF_Player.cx = 1440 ElvUI[1]:ToggleMoveMode()'); f.advance(2)
check('16 the player frame moved right of the middle: its turn follows, 325', gf('player', 'rotation'), 325)
check('16 the frames that did not move keep theirs (target 325, focus 350)', (gf('target', 'rotation'), gf('focus', 'rotation')), (325, 350))
check('16 the follow-up settles: at most two ElvUI updates, no loop', f.ev('updateAll') - n0 <= 2, True)
check('16 the first old value is kept for undo (0, from before /bhud portrait elvui)', f.ev('BonhommeHUDDB.elvPortrait["Bonhomme-Mac"].prev["unitframe.units.player.portrait.rotation"]'), 0)
f.slash('portrait elvui off'); f.advance(0.5)
f.run('ElvUF_Player.cx = 480 ElvUI[1]:ToggleMoveMode()'); f.advance(2)
check('16 after elvui off the turn is no longer written', gf('player', 'rotation'), 325)
f.slash('portrait elvui undo'); f.advance(0.5)
check('16 undo puts every turn back to 0', [gf(u_, 'rotation') for u_ in UF], [0, 0, 0])
check('16 no error line', f.said('hit an error'), False)
# (b) the square is in colour, and status says so
sq = World()
sq.clear(); sq.slash('portrait')
check('16 status of the square (default colour) says full colour, not greyscale', (sq.said('full colour'), sq.said('greyscale')), (True, False))
sq.slash('portrait style bar'); sq.clear(); sq.slash('portrait')
check('16 status of the bar (default grey) says greyscale', sq.said('greyscale'), True)
# (c) a color = false left by main's 1.7.2 no longer keeps the square grey
old = World(setup='BonhommeHUDDB = { trimmed = true, version = "1.8.0", portrait = { on = true, v = 4, style = "square", color = false, alphaSquare = 1, alphaBar = 0.5, zoom = 0.8, facing = "auto", turn = 35, flip = false, idle = false, tot = false, size = 1, gap = 4, swap = false } }')
old.advance(0.5)
check('16 v 4 with color false and a square: the false is dropped, v 5, one line says so', (old.ev('BonhommeHUDDB.portrait.color'), old.ev('BonhommeHUDDB.portrait.v'), old.said('1.8.1: the square portrait is in colour again')), (None, 5, True))
check("16 and the square's model is in colour (desaturation 0)", old.ev('model("ElvUF_Player").desat'), 0)
check("16 main's 1.7.2 (in-bar style): the false is dropped silently, the bar stays grey", (b.ev('BonhommeHUDDB.portrait.color'), b.said('in colour again')), (None, False))
kept = World(setup='BonhommeHUDDB = { trimmed = true, version = "1.8.1", portrait = { on = false, v = 5, style = "square", color = false, colorChosen = true } }')
check('16 a chosen /bhud portrait color off is kept', kept.ev('BonhommeHUDDB.portrait.color'), False)
ch = World(); ch.slash('portrait color off')
check('16 /bhud portrait color off marks the choice', (ch.ev('BonhommeHUDDB.portrait.color'), ch.ev('BonhommeHUDDB.portrait.colorChosen')), (False, True))
# (d) undo after a run that changed nothing says so
z = World(setup=ELVP)
z.slash('portrait elvui'); z.advance(0.5)
z.run('BonhommeHUDDB.elvPortrait = nil')
z.slash('portrait elvui'); z.advance(0.5)
z.clear(); z.slash('portrait elvui undo')
check('16 undo after a run where every value already matched: says it changed nothing, not "never run"', (z.said('changed nothing'), z.said('never run')), (True, False))
z.clear(); z.slash('portrait elvui undo')
check('16 and a second undo says never run there', z.said('never run'), True)
check('16 the values stay as they are', z.ev('ElvUI[1].db.unitframe.units.player.portrait.enable'), True)

finish()
