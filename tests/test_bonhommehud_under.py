"""BonhommeHUD 1.30.0: your own health and mana bar follows your character on the ViewFinity S8 (Under.lua, /bhud under).

It stays under your feet as the camera moves, and takes a size that blocks nothing.
  1. the place: under the feet at every zoom, clear of the cooldown icons, smaller where there is less room
  2. it glides: no jump, nothing written while nothing changes, and it stops at the place it goes to
  3. indoors one low place, in through a door and out again; a closer zoom of your own is lower still
  4. it steps aside for the "you are stunned" icon and stays above the extra action button
  5. Edit Mode: it holds still there, a place you save wins, and the place saved before 1.30.0 is taken over once
  6. /bhud under on, off, status; /bhud mac, revert; the fight, a client without the zoom, a fault
  7. the look: the bar of your other frames, your class colour, and the game's own look back
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8, said, world  # noqa: E402

PRD = 'PersonalResourceDisplayFrame'
# the game's bar with its parts, a row of cooldown icons that hangs on it, Edit Mode with its way in and out, and frames that show
PARTS = r'''
local function piece(atlas) return { atlas = atlas, alpha = 1, GetObjectType = function() return "Texture" end, GetAtlas = function(s) return s.atlas end, SetAlpha = function(s, a) s.alpha = a end } end
local function text() return { font = { "Game.ttf", 10, "" }, GetFont = function(s) return unpack(s.font) end, SetFont = function(s, ...) s.font = { ... } end } end
function Bar()
  local b = { back = piece("UI-HUD-CoolDownManager-Bar-BG"), tex = piece("UI-HUD-CoolDownManager-Bar"), made = {}, color = { 0, 1, 0 }, LeftText = text(), RightText = text(), TextString = text() }
  function b:GetRegions() return self.back, self.tex end
  function b:GetStatusBarTexture() return self.tex end
  function b:SetStatusBarTexture(t) self.file = t return true end
  function b:SetStatusBarColor(...) self.color = { ... } end
  function b:GetStatusBarColor() return unpack(self.color) end
  function b:CreateTexture() local t = CreateFrame("Frame") self.made[#self.made + 1] = t return t end
  return b
end
local f = PersonalResourceDisplayFrame
f.HealthBarsContainer = { healthBar = Bar() }
f.PowerBar, f.AlternatePowerBar = Bar(), Bar()
function f:UpdateHealthColor() self.HealthBarsContainer.healthBar:SetStatusBarColor(0, 1, 0) end
function f:UpdatePowerBar() self.PowerBar:SetStatusBarColor(0.1, 0.25, 1) end
function f:IsProtected() return guarded or false end
function UnitPowerType() return 0, "MANA" end
ElvUF = { colors = { class = { PALADIN = { 0.96, 0.55, 0.73 } }, power = { MANA = { r = 0.31, g = 0.45, b = 0.63 } } } }
Native("UtilityCooldownViewer", true, { { "LEFT", "PersonalResourceDisplayFrame", "RIGHT", 4, 0 } })
Native("EssentialCooldownViewer", true, { { "CENTER", "UIParent", "CENTER", 0, -420 } })
local function shows(name) _G[name] = CreateFrame("Frame", name) _G[name]:Hide() end
shows("LossOfControlFrame") shows("ExtraActionBarFrame") shows("ZoneAbilityFrame") shows("MainMenuBarVehicleLeaveButton")
do
  local em, open = EditModeManagerFrame, false
  local loads = em.UpdateLayoutInfo
  em.IsEditModeActive = function() return open end
  em.OnSystemPositionChange = function() end
  em.SaveLayouts = function() end
  em.RevertAllChanges = function() end
  em.EnterEditMode = function() open = true end
  em.ExitEditMode = function(self) open = false self:RevertAllChanges() end
end
-- one frame of the game: the scripts that run on every frame
function Frame(dt) local n = 0 for _, f in ipairs(frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end end end
writes = 0
do local s, p = f.SetScaleBase, f.SetPointBase f.SetPointBase = function(...) writes = writes + 1 return p(...) end end
'''


def on(extra=""):
    return s8(PARTS + extra)


def own(w):
    p = str(w.ev('Own()')).split()
    return p[0] + ' ' + p[1], -float(p[2]), float(p[3])


def run(w, seconds, fps=40):
    """so many seconds of the game: the timers and every frame. Returns the top of the bar at each frame."""
    path = []
    for _ in range(int(round(seconds * fps))):
        w.advance(1 / fps)
        w.run('Frame(%r)' % (1 / fps))
        path.append(own(w)[1])
    return path


def at(zoom, inside=False, more=''):
    w = on('zoom, indoors = %r, %s %s' % (zoom, 'true' if inside else 'false', more))
    return own(w)


print('== 1. the place at each zoom')
# LP's pictures of 22 and 23 Dec 2026: outdoors at the usual furthest zoom the feet are 54 to 70 under the middle, in the inn 282.
# What is fixed under it: the cooldown icons start 398 under the middle, the extra action button 324
anchor, far, size = at(39)
check('1 it hangs by its top from the middle of the screen', anchor, 'TOP CENTER')
check('1 at the usual zoom it starts just under the feet: 70 to 90 under the middle', 70 <= far <= 90, True)
check('1 and is small there, as your character is: three quarters', size, 0.75)
check('1 with the camera at 60 yards it is nearer still, and never on the character', 40 <= at(60)[1] <= far, True)
last = 0
rows = []
for z in (60, 39, 30, 20, 15, 12, 10, 8.5, 7, 6, 4, 2, 0):
    _, top, size = at(z)
    rows.append((z, top, size))
check('1 the closer the camera, the lower it stands', all(a[1] <= b[1] + 0.05 for a, b in zip(rows, rows[1:])) or rows, True)
check('1 it always ends above the cooldown icons (398)', [r for r in rows if r[1] + 34 * r[2] > 396], [])
check('1 at every zoom from 7 yards up its top is under the feet (2400 / zoom)', [r for r in rows if r[0] >= 7 and r[1] < 2400 / (r[0] + 1)], [])
check('1 close in, where there is less room, it gets smaller', (rows[-1][2] < 0.75, rows[-1][2] >= 0.6), (True, True))
check('1 full size where there is room and your character is large', at(12)[2], 1.0)
check('1 a bar you made larger in Edit Mode keeps that: 1.5 times three quarters', own(on('PersonalResourceDisplayFrame.scale = 1.5'))[1:], (far, 1.12))

print('== 2. it glides')
w = on()
run(w, 0.5)
w.run('writes = 0 zoom = 12')
path = run(w, 1.5)
steps = [b - a for a, b in zip([far] + path, path)]
goal = at(12)[1]
check('2 it reaches its new place', abs(path[-1] - goal) < 0.1, True)
check('2 most of the way within a third of a second', path[int(0.45 * 40)] > far + 0.8 * (goal - far), True)
check('2 in small steps: no frame moves it more than 30', max(steps) < 30, True)
check('2 and never past it or back', all(s >= -0.05 for s in steps), True)
w.run('writes = 0')
run(w, 5)
check('2 then nothing is written while nothing changes', w.ev('writes'), 0)
check('2 and no script runs on every frame', w.ev('NS.Under.frame.shown'), False)
w.run('zoom = 12.02')
run(w, 1)
check('2 a tremble of the zoom moves nothing', w.ev('writes'), 0)
w.run('for i = 1, 40 do zoom = 12 + i * 0.6 C_Timer.After(i * 0.02, function() end) end zoom = 36')
run(w, 1.5)
check('2 zooming out again it goes back up', abs(own(w)[1] - at(36)[1]) < 0.1, True)
check('2 Edit Mode is never told its layout changed', w.ev('dirty'), 0)
check('2 the row of cooldown icons that hangs on it gets its size', round(w.ev('UtilityCooldownViewer.scale'), 2), round(own(w)[2], 2))
check('2 a row that does not hang on it keeps its own', w.ev('EssentialCooldownViewer.scale'), 1)

print('== 3. indoors')
inn = at(39, True)
check('3 indoors with the zoom far out it takes the low place: under the feet of the inn picture (282), above the button (324) by its top',
      290 <= inn[1] <= 310, True)
check('3 and ends above the cooldown icons', inn[1] + 34 * inn[2] < 396, True)
check('3 the zoom you set makes no difference there as long as it is farther than the ceiling lets it', at(20, True)[1], inn[1])
check('3 a closer zoom of your own is lower still', at(7, True)[1] > inn[1] + 20, True)
w = on()
run(w, 0.5)
w.run('indoors = true')
path = run(w, 1.5)
check('3 through a door it glides, it does not jump', max(abs(b - a) for a, b in zip([far] + path, path)) < 60 and abs(path[-1] - inn[1]) < 0.1, True)
w.run('indoors = false')
path = run(w, 1.5)
check('3 and glides back up outside', abs(path[-1] - far) < 0.1 and path[2] > far + 100, True)

print('== 4. what else comes there')
w = on()
w.run('LossOfControlFrame:Show()')
run(w, 1)
check('4 while the "you are stunned" icon shows (62 to 118 under the middle) it stands under it', own(w)[1] >= 120, True)
w.run('LossOfControlFrame:Hide()')
run(w, 1)
check('4 and goes back when it is gone', abs(own(w)[1] - far) < 0.1, True)
for name in ('ExtraActionBarFrame', 'ZoneAbilityFrame', 'MainMenuBarVehicleLeaveButton'):
    w = on('indoors = true %s:Show()' % name)
    _, top, size = own(w)
    check('4 with the %s up it ends above it (324)' % name, top + 34 * size <= 322 and size >= 0.6, True)

print('== 5. Edit Mode')
w = on()
run(w, 0.3)
w.run('EditModeManagerFrame:EnterEditMode()')
check('5 in Edit Mode it has the size Edit Mode knows', own(w)[1:], (far, 1.0))
w.run('zoom = 10')
run(w, 1)
check('5 and holds still', own(w)[1], far)
w.run('PersonalResourceDisplayFrame.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 44, -55 } } EditModeManagerFrame:OnSystemPositionChange(PersonalResourceDisplayFrame)')
run(w, 1)
check('5 while you drag it nothing pulls at it', w.ev('At(%r)' % PRD), 'TOPLEFT UIParent TOPLEFT 44 -55')
w.run('EditModeManagerFrame:ExitEditMode()')
run(w, 1.5)
check('5 left without saving, it is under your character again', abs(own(w)[1] - at(10)[1]) < 0.1, True)
w.run('EditModeManagerFrame:EnterEditMode() PersonalResourceDisplayFrame.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 44, -55 } } '
      'EditModeManagerFrame:OnSystemPositionChange(PersonalResourceDisplayFrame) printed = {} EditModeManagerFrame:SaveLayouts() EditModeManagerFrame:ExitEditMode()')
check('5 saved, it is yours, and the line says how to get it back', said(w, 'Personal Resource Display') and said(w, '/bhud under on'), True)
w.run('zoom = 30')
run(w, 2)
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
w.slash('s8')
run(w, 1)
check('5 and stays there: zoom, zone change, /bhud s8', (w.ev('At(%r)' % PRD), w.ev('%s.scale' % PRD)), ('TOPLEFT UIParent TOPLEFT 44 -55', 1))
w.slash('under on')
run(w, 1.5)
check('5 /bhud under on brings it back', abs(own(w)[1] - at(30)[1]) < 0.1, True)
# LP saved it top left on 1.29.0 before this version came
SAVED = '\nBonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.s8Free = { ["Personal Resource Display"] = true, ["damage meter"] = true } '
w = world(PARTS, saved=SAVED, stays=False)
w.fire('PLAYER_ENTERING_WORLD')
w.advance(8)
run(w, 1.5)
check('5 a place saved on 1.29.0 is taken over at the first login', abs(own(w)[1] - far) < 0.1, True)
check('5 the chat says so, once, with the way to stop it', sum('follows your zoom' in str(x) and '/bhud under off' in str(x) for x in w.ev('printed').values()), 1)
check('5 only that one: the damage meter you placed stays yours', w.ev('BonhommeHUDDB.s8Free["damage meter"]'), True)
w.run('printed = {} BonhommeHUDDB.s8Free = { ["Personal Resource Display"] = true } PersonalResourceDisplayFrame.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 44, -55 } }')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(8)
run(w, 1)
check('5 a place saved after that wins at every later login, with nothing said', (w.ev('At(%r)' % PRD), said(w, 'follows your zoom')), ('TOPLEFT UIParent TOPLEFT 44 -55', False))

print('== 6. the command, the other screen, a fight, faults')
w = on()
run(w, 0.5)
w.run('printed = {}')
w.slash('under')
check('6 /bhud under says where it stands and the zoom it reads', said(w, 'zoom 39.0') and said(w, 'outdoors') and said(w, '/bhud under off'), True)
w.run('printed = {}')
w.slash('status')
check('6 /bhud status has the same line', said(w, 'zoom 39.0'), True)
w.slash('under off')
check("6 /bhud under off: Edit Mode's own place and size", (w.ev('At(%r)' % PRD), w.ev('%s.scale' % PRD), w.ev('UtilityCooldownViewer.scale')), ('BOTTOM UIParent BOTTOM -410 380', 1, 1))
w.run('zoom = 9')
run(w, 1)
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
run(w, 1)
check('6 and it stays off, at the next login too', w.ev('At(%r)' % PRD), 'BOTTOM UIParent BOTTOM -410 380')
w.slash('under on')
run(w, 1.5)
check('6 on again', abs(own(w)[1] - at(9)[1]) < 0.1, True)
w.slash('mac')
run(w, 1)
check("6 /bhud mac gives back Edit Mode's place and size", (w.ev('At(%r)' % PRD), w.ev('%s.scale' % PRD)), ('BOTTOM UIParent BOTTOM -410 380', 1))
w.run('zoom = 30 writes = 0')
run(w, 2)
check('6 and follows nothing on the Mac', w.ev('writes'), 0)
w.run('printed = {}')
w.slash('under on')
check('6 where it says that it belongs to the 4K screen', said(w, 'ViewFinity S8'), True)
w = on()
run(w, 0.3)
w.run('combat = true zoom = 12 writes = 0')
run(w, 1.5)
check('6 in a fight it follows too', abs(own(w)[1] - at(12)[1]) < 0.1, True)
w.run('guarded = true writes = 0 zoom = 30')
run(w, 1.5)
check('6 unless the game guards the bar in a fight: then nothing is written', w.ev('writes'), 0)
w.run('guarded = false UtilityCooldownViewer.IsProtected = function() return true end')
run(w, 1.5)
check('6 or the row of icons that hangs on it', w.ev('writes'), 0)
w.run('combat = false')
run(w, 1.5)
check('6 and it catches up after it', abs(own(w)[1] - at(30)[1]) < 0.1, True)
w = on('GetCameraZoom = nil IsIndoors = nil')
check('6 on a client that gives no zoom it takes the low place', own(w)[1], inn[1])
w = on('GetCameraZoom = function() error("closed") end')
check('6 and when that call fails', own(w)[1], inn[1])
w = on()
run(w, 0.3)
w.run('PersonalResourceDisplayFrame.SetPointBase = function() error("refused") end zoom = 10')
run(w, 2)
check('6 a fault stops it for the session and is kept for /bhud check', 'refused' in str(w.ev('NS.Under.lastError and NS.Under.lastError.text')), True)
w.run('printed = {}')
w.slash('check all')
check('6 which names it', said(w, 'your own bar'), True)

print('== 7. the look')
w = on('ElvUI[1].media = { normTex = "Flat.tga", normFont = "LP.ttf", bordercolor = { 0, 0, 0 }, backdropfadecolor = { 0.05, 0.05, 0.05, 0.8 } }')
HB = PRD + '.HealthBarsContainer.healthBar'
rgb = lambda e: tuple(round(w.ev('%s.color[%d]' % (e, i)), 2) for i in (1, 2, 3))
check('7 the bars have the texture of your other frames', (w.ev(HB + '.file'), w.ev(PRD + '.PowerBar.file')), ('Flat.tga', 'Flat.tga'))
check("7 the game's own frame round them is gone", (w.ev(HB + '.back.alpha'), w.ev(PRD + '.PowerBar.back.alpha')), (0, 0))
check('7 a border and a backdrop of ours stand in for it', w.ev('#%s.made' % HB), 2)
check('7 the font is yours, at the size it had', (w.ev(HB + '.LeftText.font[1]'), w.ev(HB + '.LeftText.font[2]')), ('LP.ttf', 10))
check('7 health in your class colour, mana in the blue of your other frames', (rgb(HB), rgb(PRD + '.PowerBar')), ((0.96, 0.55, 0.73), (0.31, 0.45, 0.63)))
w.run('%s:UpdateHealthColor() %s:UpdatePowerBar()' % (PRD, PRD))
check('7 also after the game paints them again', (rgb(HB), rgb(PRD + '.PowerBar')), ((0.96, 0.55, 0.73), (0.31, 0.45, 0.63)))
w.fire('PLAYER_ENTERING_WORLD')
w.advance(5)
check('7 a second login makes nothing twice', w.ev('#%s.made' % HB), 2)
w.slash('under off')
check("7 /bhud under off: the game's own look is back", (w.ev(HB + '.file'), w.ev(HB + '.back.alpha'), w.ev(HB + '.LeftText.font[1]'), rgb(HB), w.ev(HB + '.made[1].shown')),
      ('UI-HUD-CoolDownManager-Bar', 1, 'Game.ttf', (0.0, 1.0, 0.0), False))
w.run('%s:UpdateHealthColor()' % PRD)
check('7 and stays', rgb(HB), (0.0, 1.0, 0.0))
w = on('PersonalResourceDisplayFrame.PowerBar.SetStatusBarTexture = function() error("no") end')
run(w, 0.3)
check('7 a look the game refuses does not stop the bar from following', abs(own(w)[1] - far) < 0.1, True)

finish()
