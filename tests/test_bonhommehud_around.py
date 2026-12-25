"""BonhommeHUD 1.38.0: your own bars under your character on any screen, with or without ElvUI (Around.lua, /bhud around).

One rule from the height of the screen and the interface scale, worked out at a login; no list of screens. What is on the screen here
stands where the game's own preset layout and a fresh ElvUI put it (EditModePresetLayouts.lua and Camelot's constants, 1.60.1;
ElvUI's ActionBars.lua, Units/*.lua).
  1. nothing moves before /bhud around on, and the first login says once that it exists
  2. 1080p, 1440p, 4K and an ultrawide at several interface scales, with and without ElvUI, at every zoom, with a cast and every
     swing bar: the bars lie on nothing and on none of each other; they are under the feet, or where the feet are lower than there
     is room, right on top of what stands there
  3. the game's own cast bar, placed anew by the game at each cast, is back under your own bar in the same call
  4. off: every frame, size, scale and setting as before; a fight, /bhud revert, a new login, the other characters
  5. Edit Mode: a place you save is yours; another interface scale is measured again
  6. what it costs
  7. the cooldown icons and the row of what is on you beside your own bar
  8. somebody new, whose computer has no settings of this addon: on from the first login, one line, and off gives back a layout they
     had made before; who had the addon before keeps what they have
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aura_mock import AURAS  # noqa: E402
from bhud_mock import check, finish  # noqa: E402
from s8_mock import dumped, said  # noqa: E402
from state_mock import StateWorld  # noqa: E402

GAME = r'''
UIParent.w, UIParent.h, UIParent.scale = SW, SH, 1
UIParent.GetName = function() return "UIParent" end
UIParent.points = {}
cvars.nameplateShowSelf, cvars.cameraFov, cvars.showSwingTimer = "0", FOV or "90", "0"
function hooksecurefunc(a, b, c)
  local t, k, post = a, b, c
  if type(a) == "string" then t, k, post = _G, a, b end
  local orig = t[k]
  t[k] = function(...) local r = { orig(...) } post(...) return unpack(r) end
end
-- a frame keeps the size it is given
do local make = CreateFrame CreateFrame = function(...) local f = make(...) f.SetScale = function(s, v) s.scale = v end return f end end
-- left, top, right, bottom from the middle of the screen, down is plus
function Box(f)
  if f == UIParent then return -SW / 2, -SH / 2, SW / 2, SH / 2 end
  local l, t, r, b local s = f.scale or 1
  local w, h = f:GetWidth() * s, f:GetHeight() * s
  for _, p in ipairs(f.points) do
    local a, rel, to, x, y = p[1], p[2], p[3], (p[4] or 0) * s, (p[5] or 0) * s
    if type(rel) == "string" then rel = _G[rel] end
    local L, T, R, B = Box(rel or UIParent)
    to = to or a
    local X = (to:find("LEFT") and L or to:find("RIGHT") and R or (L + R) / 2) + x
    local Y = (to:find("TOP") and T or to:find("BOTTOM") and B or (T + B) / 2) - y
    if a:find("LEFT") then l = X elseif a:find("RIGHT") then r = X else l = X - w / 2 r = X + w / 2 end
    if a:find("TOP") then t = Y elseif a:find("BOTTOM") then b = Y else t = Y - h / 2 b = Y + h / 2 end
  end
  if not (l or r) then return end
  l = l or r - w r = r or l + w t = t or b - h b = b or t + h
  return l, t, r, b
end
function Rectangle(f) local l, t, r, b = Box(f) if not l then return end local s = f.scale or 1 return (l + SW / 2) / s, (SH / 2 - b) / s, (r - l) / s, (b - t) / s end
function Where(f) local l, t, r, b = Box(f) return ("%.3f %.3f %.3f %.3f"):format(l, t, r, b) end
-- a frame of the game that keeps every anchor; Edit Mode wraps the calls that move it
function Native(name, w, h, points, shown)
  local f = CreateFrame("Frame", name)
  f.w, f.h, f.points, f.shown = w, h, points, shown ~= false
  function f:GetName() return name end
  function f:GetNumPoints() return #self.points end
  function f:GetPoint(i) local p = self.points[i or 1] if p then return p[1], type(p[2]) == "string" and _G[p[2]] or p[2], p[3], p[4], p[5] end end
  function f:GetScale() return self.scale end
  function f:SetScale(s) self.scale = s writes = writes + 1 end
  function f:GetEffectiveScale() return self.scale end
  function f:ClearAllPoints() self.points = {} end
  function f:SetPoint(p, rel, rp, x, y) writes = writes + 1
    local i = #self.points + 1
    for j, q in ipairs(self.points) do if q[1] == p then i = j end end
    self.points[i] = { p, rel, rp or p, x or 0, y or 0 }
  end
  function f:IsVisible() return self.shown end
  function f:IsProtected() return false end
  f.GetRect = Rectangle
  function f:HookScript(k, h) local old = self.scripts[k] self.scripts[k] = function(...) if old then old(...) end h(...) end end
  f.ClearAllPointsBase, f.SetPointBase, f.SetScaleBase = f.ClearAllPoints, f.SetPoint, f.SetScale
  f.ClearAllPoints = function(s) dirty = dirty + 1 s:ClearAllPointsBase() end
  f.SetPoint = function(s, ...) dirty = dirty + 1 s:SetPointBase(...) end
  f.SetScale = function(s, v) dirty = dirty + 1 s:SetScaleBase(v) end
  EditModeManagerFrame.registeredSystemFrames[#EditModeManagerFrame.registeredSystemFrames + 1] = f
  return f
end
dirty, writes = 0, 0
zoom, indoors, opened = 39, false, false
function GetCameraZoom() return zoom end
function IsIndoors() return indoors end
EditModeManagerFrame = { registeredSystemFrames = {}, IsEditModeActive = function() return opened end, OnSystemPositionChange = function() end, SaveLayouts = function() end,
  RevertAllChanges = function() end, EnterEditMode = function() opened = true end, UpdateLayoutInfo = function() Loads() end }
function EditModeManagerFrame:ExitEditMode() opened = false self:RevertAllChanges() end
local own = Native("PersonalResourceDisplayFrame", 200, OWN_H or 34, {})
own.shown = false
do local set = C_CVar.SetCVar C_CVar.SetCVar = function(n, v) if combat and n == "nameplateShowSelf" then error("in a fight") end set(n, v) if n == "nameplateShowSelf" then own.shown = v == "1" end end end
local cast = Native("PlayerCastingBarFrame", 208, 11, {}, false)
function Loads()                -- the game's preset layout
  if not own.saved then own.points = { { "BOTTOM", "UIParent", "BOTTOM", -410, 380 } } end
end
Loads()
Native("LossOfControlFrame", 256, 58, { { "CENTER", "UIParent", "CENTER", 0, 0 } }, false)
Native("ExtraActionBarFrame", 52, 52, { { "BOTTOM", "UIParent", "BOTTOM", 0, 170 } }, false)
-- the game's stack of lower frames: a frame that shows is anchored anew, by the calls Edit Mode wraps
function StartsCast() cast.shown = true cast:ClearAllPoints() cast:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 165) end
function EndsCast() cast.shown = false end
function Frame(dt) for _, f in ipairs(frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end end end
function Bars() local o = {} for _, k in ipairs({ "mh", "oh", "ranged" }) do local b = NS.Swing.bars[k] if b.shown then o[#o + 1] = Where(b) end end return table.concat(o, "|") end
'''
# the game's own interface: one to three rows of action bars, the stance bar, the unit frames, the chat
STOCK = r'''
ElvUI, ElvDB = nil, nil
Native("MainActionBar", 562, 45, { { "BOTTOM", "UIParent", "BOTTOM", -150, 2 } })
Native("MultiBarBottomLeft", 562, 45, { { "BOTTOM", "UIParent", "BOTTOM", 0, 51 } })
Native("MultiBarBottomRight", 562, 45, { { "BOTTOM", "UIParent", "BOTTOM", 0, 100 } })
Native("StanceBar", 180, 30, { { "BOTTOM", "UIParent", "BOTTOM", -160, 149 } })
Native("PlayerFrame", 232, 100, { { "BOTTOMRIGHT", "UIParent", "BOTTOM", -300, 250 } })
Native("ChatFrame1", 430, 120, { { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 35, 145 } })
Native("MinimapCluster", 215, 240, { { "TOPRIGHT", "UIParent", "TOPRIGHT", 0, 0 } })
OTHERS = { MainActionBar, MultiBarBottomLeft, MultiBarBottomRight, StanceBar, PlayerFrame, ChatFrame1 }
'''
# a fresh ElvUI: its movers, some of them for what is not there yet, and its own cast bar in its holder
ELVUI = r'''
current = "Default"          -- a stranger's: none of this HUD's profiles
  ElvDB = { global = { general = {} }, profileKeys = { ["Bonhomme Entropic"] = "Default" }, profiles = { Default = {} } }   -- indented: a mock, not a saved file
local E = ElvUI[1]
E.mult, E.CreatedMovers, OTHERS = 1, {}, {}
local function put(name, w, h, p, empty)
  local f = Native(name, w, h, p)
  table.remove(EditModeManagerFrame.registeredSystemFrames)
  f.GetChildren = function() if not empty then return { IsVisible = function() return true end } end end
  E.CreatedMovers[name .. "Mover"] = { parent = f }
  if not empty then OTHERS[#OTHERS + 1] = f end
  return f
end
put("ElvUI_Bar2", 406, 34, { { "BOTTOM", "UIParent", "BOTTOM", 0, 4 } })
put("ElvUI_Bar3", 406, 34, { { "BOTTOM", "UIParent", "BOTTOM", -1, 139 } })
put("ElvUI_Bar1", 406, 34, { { "BOTTOM", "UIParent", "BOTTOM", -1, 191 } })
put("PlayerOfElvUI", 270, 54, { { "BOTTOM", "UIParent", "BOTTOM", -342, 139 } })
put("VehicleLeaveButtonHolder", 26, 26, { { "BOTTOM", "UIParent", "BOTTOM", 0, 300 } }, true)
put("ElvUI_TotemBar", 200, 30, { { "BOTTOM", "UIParent", "BOTTOM", 0, 250 } }, true)
local h = CreateFrame("Frame") h.w, h.h, h.points = 270, 18, { { "BOTTOM", UIParent, "BOTTOM", -342, 115 } }
Cast = CreateFrame("StatusBar", "ElvUF_Player_CastBar") Cast.Holder, Cast.shown = h, false
function Cast:GetNumPoints() return #self.points end
function Cast:GetPoint(i) return unpack(self.points[i or 1]) end
function E.UnitFrames:Configure_Castbar() Cast:ClearAllPoints() Cast:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 19, 1) Cast:SetSize(250, 16) end
E.UnitFrames:Configure_Castbar()
ElvUF_Player.Castbar = Cast
PlayerCastingBarFrame = nil
function StartsCast() Cast.shown = true end
function EndsCast() Cast.shown = false end
'''
OWN, GAMECAST, ELVCAST = 'PersonalResourceDisplayFrame', 'PlayerCastingBarFrame', 'Cast'
FEET = lambda h, zoom: 2800 * h / 1440 / (zoom + 1)          # noqa: E731  Under.lua's distance, on this picture


def game(w, h, elvui=False, more='', saved=''):
    g = StateWorld(setup='SW, SH = %r, %r %s' % (w, h, more) + GAME + (ELVUI if elvui else STOCK), saved=saved)
    run(g, 16)
    return g


def run(g, seconds, fps=20):
    for _ in range(int(round(seconds * fps))):
        g.advance(1 / fps)
        g.run('Frame(%r)' % (1 / fps))


def box(g, f):
    return [float(x) for x in str(g.ev('Where(%s)' % f)).split()]


def cross(a, b):
    return min(a[2], b[2]) - max(a[0], b[0]) > 0.01 and min(a[3], b[3]) - max(a[1], b[1]) > 0.01


def state(g):
    """every frame of the game with its place, size and scale, and the settings"""
    return [dumped(g, '(function() local o = {} for i, f in ipairs(frames) do if f.name and not f.name:find("^BonhommeHUD") then local p = {} for j, q in ipairs(f.points) do '
                      'p[j] = table.concat({ q[1], type(q[2]) == "table" and tostring(q[2].name) or tostring(q[2]), tostring(q[3]), tostring(q[4]), tostring(q[5]) }, " ") end '
                      'o[f.name] = { p, f.w, f.h, f.scale } end end return o end)()'), dumped(g, 'cvars')]


print('== 1. nothing before you ask')
LINE = 'can stand under your character: /bhud around on'
for name, elvui in (('the game alone', False), ('ElvUI', True)):
    g = game(1365.33, 768, elvui)
    check('1 %s: your own bar and the cast bar are where the game has them, and the setting is off' % name,
          (box(g, OWN)[0], g.ev('cvars.nameplateShowSelf'), g.ev('BonhommeHUDDB.aroundWas')), (-510.0, '0', None))
    check('1 %s: the first login says once that it exists, and how to put everything back' % name,
          [sum(LINE in str(x) and '/bhud around off' in str(x) for x in g.ev('printed').values())], [1])
    g.run('printed = {}')
    g.fire('PLAYER_ENTERING_WORLD')
    run(g, 16)
    check('1 %s: and not again' % name, said(g, LINE), False)

print('== 2. every screen, one rule')
# the interface scale makes the number of units: 768 is the game's own choice, then its smallest slider (0.64), then one unit a pixel
SCREENS = [('1080p', 16 / 9, (768, 1080, 1200)), ('1440p', 16 / 9, (768, 1200, 1440)), ('4K', 16 / 9, (768, 1200, 1440, 2160)), ('3440 x 1440', 43 / 18, (768, 1440))]
CLASSES = {'PALADIN': (0,), 'WARRIOR': (0, 1), 'HUNTER': (0, 1, 2), 'PRIEST': (2,)}
bad, floating, short, seen = [], [], 0, 0
for name, aspect, heights in SCREENS:
    for h in heights:
        for elvui in (False, True):
            for clazz, hands in (CLASSES.items() if h in (768, 1440) else (('HUNTER', (0, 1, 2)),)):
                g = game(h * aspect, h, elvui, 'units.player.class = "%s"' % clazz)
                g.slash('around on')
                run(g, 1)
                g.run('StartsCast()')
                g.fire('PLAYER_ENTER_COMBAT')
                g.fire('START_AUTOREPEAT_SPELL')
                for hand in hands:
                    g.fire('PLAYER_SWING', 300.0, hand)
                others = [box(g, 'OTHERS[%d]' % (i + 1)) for i in range(int(g.ev('#OTHERS')))]
                for zoom in (39, 25, 15, 10, 8.5, 5, 0):
                    for inside in (False, True):
                        g.run('zoom, indoors = %r, %s' % (zoom, 'true' if inside else 'false'))
                        run(g, 1)
                        seen += 1
                        what = (name, h, 'ElvUI' if elvui else 'game', clazz, zoom, inside)
                        parts = [box(g, OWN), box(g, ELVCAST if elvui else GAMECAST)] + [[float(x) for x in b.split()] for b in str(g.ev('Bars()')).split('|') if b]
                        if len(parts) != 2 + len(hands):
                            bad.append(what + ('bars', len(parts)))
                        if not elvui:
                            parts[1] = [parts[1][0] - 2, parts[1][1] - 2, parts[1][2] + 2, parts[1][3] + 12]          # its frame, and its text under it
                        for i, a in enumerate(parts):
                            bad += [what + ('part %d on part %d' % (i, j),) for j in range(i) if cross(a, parts[j])]
                            bad += [what + ('part %d on frame %d' % (i, j + 1),) for j, o in enumerate(others) if cross(a, o)]
                        feet = FEET(h, min(zoom, 8.5) if inside else zoom)
                        if parts[0][1] < feet:
                            short += 1
                            low = max(p[3] for p in parts)
                            under = min([o[1] for o in others if o[1] >= low and o[0] < 100 and o[2] > -100] + [h / 2])          # as wide as your own bar at its full size
                            if under - low > 4.01:
                                floating.append(what + (round(under - low, 1),))
check('2 %d pictures: no bar lies on another one, on an action bar or on your unit frame' % seen, bad[:6], [])
check('2 your own bar is under the feet, or the bars stand right on top of what is under them: no picture with room left', floating[:6], [])
print('     the feet are lower than there is room, so the bars stand before the legs: %d of %d pictures' % (short, seen))

g = game(1365.33, 768)
g.slash('around on')
run(g, 1)
small = [box(g, OWN)]
g2 = game(2560, 1440)
g2.slash('around on')
run(g2, 1)
small.append(box(g2, OWN))
check('2 the same share of the picture under the middle at any number of units', [round(b[1] / h, 3) for b, h in zip(small, (768, 1440))], [round((2800 / 40 + 10) / 1440, 3)] * 2)
g = game(2560, 1440, more='FOV = "60"')
g.slash('around on')
run(g, 1)
check('2 a narrower camera makes your character larger, and the bar goes down with the feet', round(box(g, OWN)[1] / 80, 2), 1.73)
g = game(1365.33, 768)
g.slash('around on')
run(g, 1)
g.run('ExtraActionBarFrame.shown, indoors = true, true')
run(g, 1)
low = box(g, OWN)
check('2 the extra action button comes up: the bar ends above it', low[3] <= 768 / 2 - 222, True)
g.run('ExtraActionBarFrame.shown, indoors, LossOfControlFrame.shown = false, false, true')
run(g, 1)
check('2 the "you are stunned" icon: the bar goes under it', box(g, OWN)[1] >= 29, True)
g = game(1365.33, 768, more=AURAS)
g.slash('around on')
over = []
for zoom in (39, 15, 10, 5, 0):
    g.run('zoom = %r' % zoom)
    run(g, 1)
    own, size = box(g, OWN), g.ev('NS.Effects.row.scale') or 1
    middle = (own[1] + own[3]) / 2
    if g.ev('type(NS.Effects.row)') != 'table' or cross([own[0] - 294 * size, middle - 13 * size, own[0], middle + 13 * size], box(g, 'PlayerFrame')):          # full: ten icons
        over.append((zoom, size))
check('2 the row of what is on you, full, ends before your unit frame at every zoom', over, [])

print("== 3. the game's own cast bar")
g = game(1365.33, 768)
g.slash('around on')
run(g, 1)
g.run('StartsCast()')
own, cast = box(g, OWN), box(g, GAMECAST)
check('3 in the very call in which the game places it: under your own bar, as wide as it', (cast[0], cast[2], cast[1] > own[3]), (own[0], own[2], True))
g.run('zoom = 10')
run(g, 1)
own, cast = box(g, OWN), box(g, GAMECAST)
check('3 and it goes with your own bar', (cast[0], cast[2], round(cast[1] - own[3], 2)), (own[0], own[2], 6.0))
g.run('PlayerCastingBarFrame.scale = 1.3 StartsCast()')
check('3 a size you gave it in Edit Mode stays, and it still clears your own bar', (g.ev('PlayerCastingBarFrame.scale'), box(g, GAMECAST)[1] - box(g, OWN)[3] >= 4 + 2 * 1.3 - 0.01), (1.3, True))
g = game(1365.33, 768, more='LOCKED = true')
g.run('PlayerCastingBarFrame.attachedToPlayerFrame = true PlayerCastingBarFrame.points = { { "TOPRIGHT", PlayerFrame, "BOTTOMRIGHT", -24, 12 } }')
g.slash('around on')
run(g, 1)
g.slash('near')
check('3 locked to your unit frame in Edit Mode it is left there, and the line says so', (g.ev('PlayerCastingBarFrame.points[1][1]'), said(g, 'locked to your unit frame')), ('TOPRIGHT', True))
g = game(1365.33, 768)
g.slash('around on')
g.slash('near off')
g.run('StartsCast()')
check('3 /bhud near off: the game has it back, your own bar stays under you', (box(g, GAMECAST)[2] - box(g, GAMECAST)[0], box(g, OWN)[0]), (208.0, -75.0))

print('== 4. off is exactly as before')
for name, elvui in (('the game alone', False), ('ElvUI', True)):
    for was in ('0', '1'):
        g = game(1365.33, 768, elvui, 'WAS = "%s"' % was)
        g.run('C_CVar.SetCVar("nameplateShowSelf", WAS)')
        before = state(g)
        g.slash('around on')
        run(g, 2)
        moved = state(g)
        g.run('zoom = 12')
        run(g, 2)
        g.slash('around off')
        run(g, 2)
        check('4 %s, its own bar %s before: on changes the screen, off gives every place, size, scale and setting back' % (name, 'shown' if was == '1' else 'hidden'), (moved != before, state(g) == before or [(a, b) for a, b in zip(state(g), before) if a != b]), (True, True))
        check('4 and nothing is kept', (g.ev('BonhommeHUDDB.around'), dumped(g, 'BonhommeHUDDB.aroundWas')), (None, '{}'))
g = game(1365.33, 768)
before = state(g)
g.run('combat = true')
g.slash('around on')
run(g, 2)
check('4 asked for in a fight: nothing is written, and the line says when', (state(g) == before, said(g, 'on when this fight ends')), (True, True))
g.run('combat = false')
g.fire('PLAYER_REGEN_ENABLED')
run(g, 1)
check('4 it comes when the fight ends', (g.ev('cvars.nameplateShowSelf'), box(g, OWN)[0]), ('1', -75.0))
saved = dumped(g, 'BonhommeHUDDB.aroundWas')
g.slash('revert')
g.slash('revert')
run(g, 1)
check('4 /bhud revert takes it off too', (g.ev('cvars.nameplateShowSelf'), g.ev('BonhommeHUDDB.around'), box(g, OWN)[0]), ('0', None, -510.0))
g = game(1365.33, 768, saved='BonhommeHUDDB = { trimmed = true, around = true, aroundWas = { ["Another One"] = "0" } }')
check('4 a new login, another character: on by itself, with its own setting remembered', (g.ev('cvars.nameplateShowSelf'), box(g, OWN)[0], '=0,Bonhomme' in dumped(g, 'BonhommeHUDDB.aroundWas') or '=0}' in dumped(g, 'BonhommeHUDDB.aroundWas')), ('1', -75.0, True))
g = game(1365.33, 768, saved='BonhommeHUDDB = { trimmed = true, aroundWas = { ["Bonhomme Enthalpic"] = "0" } }', more='AFTER = true')
check('4 taken off on another character: this one gets its setting back at its login', (g.ev('cvars.nameplateShowSelf'), dumped(g, 'BonhommeHUDDB.aroundWas')), ('0', '{}'))

print('== 5. Edit Mode, and another scale')
g = game(1365.33, 768)
g.slash('around on')
run(g, 1)
g.run('EditModeManagerFrame:EnterEditMode()')
run(g, 1)
g.run('StartsCast()')
check('5 while Edit Mode is open the cast bar is where Edit Mode has it', box(g, GAMECAST)[2] - box(g, GAMECAST)[0], 208.0)
g.run('EndsCast() EditModeManagerFrame:ExitEditMode()')
run(g, 1)
g.run('StartsCast()')
check('5 closed without a change: under your character again, both', (box(g, OWN)[0], box(g, GAMECAST)[0]), (-75.0, -75.0))
g.run('zoom = 12')
run(g, 1)
had = box(g, OWN)
g.run('EditModeManagerFrame:EnterEditMode() PersonalResourceDisplayFrame.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 44, -55 } } PersonalResourceDisplayFrame.saved = true '
      'EditModeManagerFrame:OnSystemPositionChange(PersonalResourceDisplayFrame) printed = {} EditModeManagerFrame:SaveLayouts() EditModeManagerFrame:ExitEditMode()')
run(g, 1)
check('5 a place you save there is yours, and the line says how to get back', (round(box(g, OWN)[0] + 1365.33 / 2, 1), said(g, 'yours now: your own health and mana bar'), said(g, '4K layout')), (44.0, True, False))
g.slash('around on')
run(g, 1)
check('5 /bhud around on brings it back to the very place', box(g, OWN), had)
g = game(1365.33, 768)
g.slash('around on')
run(g, 1)
g.run('SW, SH = 2560, 1440 UIParent.w, UIParent.h = SW, SH')
g.fire('UI_SCALE_CHANGED')
run(g, 4)
check('5 another interface scale: measured again', round(box(g, OWN)[1], 1), 80.0)

print('== 6. what it costs')
g = game(1365.33, 768)
g.slash('around on')
run(g, 2)
g.run('writes = 0')
run(g, 5)
check('6 nothing is written while nothing changes, and no script runs on every frame', (g.ev('writes'), g.ev('NS.Under.frame.shown'), g.ev('NS.Around.frame.scripts.OnUpdate')), (0, False, None))
g.run('''local t = debugprofilestop() for i = 1, 2000 do NS.Around.Ground(34, 60, 0.6, false, false) end ground = (debugprofilestop() - t) / 2000
  t = debugprofilestop() for i = 1, 50 do NS.Around.Measure() end measured = (debugprofilestop() - t) / 50''')
print('     ten times a second %.4f ms; the whole screen measured once at a login %.3f ms (this machine, not the game)' % (g.ev('ground'), g.ev('measured')))
check('6 the look at the zoom, ten times a second, is under a hundredth of a frame at 60 fps', g.ev('ground') < 0.16, True)

print("== 7. the game's cooldown icons, which this addon turns on, and what is on you")
# in the game's own layout they stand in a stack over the action bars (large 50, small 30, timed 40), in the middle: where these bars go
STACK = STOCK + r"""
local function row(name, w, h, y) local f = Native(name, w, h, { { "BOTTOM", "UIParent", "BOTTOM", 0, y } }) f.home = true f.IsInDefaultPosition = function(s) return s.home end return f end
row("UtilityCooldownViewer", 190, 30, 185) row("EssentialCooldownViewer", 310, 50, 220) row("BuffIconCooldownViewer", 130, 40, 275)
Native("TargetFrame", 232, 100, { { "BOTTOMLEFT", "UIParent", "BOTTOM", 300, 250 } }, false)
OTHERS[#OTHERS + 1] = TargetFrame
"""
ROWS = ('EssentialCooldownViewer', 'UtilityCooldownViewer', 'BuffIconCooldownViewer')


def stacked(w, h, more=''):
    g = StateWorld(setup='SW, SH = %r, %r ' % (w, h) + GAME + STACK + AURAS + more)
    run(g, 16)
    return g


for name, aspect, h in (('1080p', 16 / 9, 768), ('1440p', 16 / 9, 1200), ('4K', 16 / 9, 1440), ('3440 x 1440', 43 / 18, 768)):
    g = stacked(h * aspect, h)
    g.run('StartsCast() EndsCast()')          # the game has placed its cast bar once
    before = state(g)
    g.slash('around on')
    run(g, 2)
    g.run('StartsCast()')
    wrong = []
    for zoom in (39, 20, 12, 8.5):
        g.run('zoom = %r' % zoom)
        run(g, 1.5)
        rows, mine = [box(g, r) for r in ROWS], [box(g, OWN), box(g, GAMECAST)]
        wrong += [(zoom, i, j) for i, a in enumerate(rows) for j, b in enumerate(mine + rows[:i]) if cross(a, b)]
        wrong += [(zoom, 'target', a) for a in rows if cross(a, box(g, 'TargetFrame'))] + [(zoom, 'left', a[0]) for a in rows if a[0] < mine[0][2]]
        s, middle = g.ev('NS.Effects.row.scale') or 1, (mine[0][1] + mine[0][3]) / 2
        buffs = [mine[0][0] - 294 * s, middle - 13 * s, mine[0][0], middle + 13 * s]          # full: ten icons
        wrong += [(zoom, 'effects', buffs)] if cross(buffs, box(g, 'PlayerFrame')) or g.ev('type(NS.Effects.row)') != 'table' else []
    check('7 %s: the three rows stand right of your own bar, clear of it, of each other and of your target; your buffs end before your unit frame' % name, wrong[:4], [])
    g.run('EssentialCooldownViewer:ClearAllPoints() EssentialCooldownViewer:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)')
    check('7 the game stacks them anew: back beside it in the same call', box(g, ROWS[0])[0] > box(g, OWN)[2], True)
    g.slash('around off')
    run(g, 2)
    g.run('EndsCast()')
    check('7 off: the stack is as it was', [(a, b) for a, b in zip(state(g), before) if a != b], [])
g = stacked(1365.33, 768, ' EssentialCooldownViewer.home = false')
where = box(g, ROWS[0])
g.slash('around on')
run(g, 2)
check('7 a row you placed yourself in Edit Mode stays there', box(g, ROWS[0]), where)

print('== 8. somebody new')
NOW = 'stand under your character now'
NEW = 'BonhommeHUDDB, BonhommeHUDState, BonhommeHUDPrices = nil, nil, nil'
HAD = 'BonhommeHUDDB = {}'          # settings of an earlier version, whatever is in them
# a layout made by hand before the addon came in: your own bar shown, large, at the top left; the cast bar larger and elsewhere; a row placed
MADE = r"""
C_CVar.SetCVar("nameplateShowSelf", "1")
PersonalResourceDisplayFrame.points, PersonalResourceDisplayFrame.scale, PersonalResourceDisplayFrame.saved = { { "TOPLEFT", "UIParent", "TOPLEFT", 44, -55 } }, 1.25, true
if PlayerCastingBarFrame then PlayerCastingBarFrame.points, PlayerCastingBarFrame.scale = { { "CENTER", "UIParent", "CENTER", 210, 33 } }, 1.4 end
EssentialCooldownViewer.home, EssentialCooldownViewer.points = false, { { "TOP", "UIParent", "TOP", 12, -20 } }
"""


def first(saved, layout='', elvui=False, more=''):
    g = StateWorld(setup='SW, SH = 1365.33, 768 ' + GAME + STACK + (ELVUI_AFTER if elvui else '') + AURAS + layout + more, saved=saved, login=False)
    g.before = state(g)[0]
    g.login(0)
    run(g, 16)
    return g


def lines_with(g, text): return sum(text in str(x) for x in g.ev('printed').values())


ELVUI_AFTER = ' ElvUI = { { data = { GetCurrentProfile = function() return "Default" end }, UnitFrames = {} } } ' + ELVUI
for name, elvui in (('the game alone', False), ('ElvUI', True)):
    for what, layout in (('the stock layout', ''), ('a layout made by hand', MADE)):
        g, old = first(NEW, layout, elvui), first(HAD, layout, elvui)
        check('8 %s, %s: under their character from the first login, and one line says what moved and how to put it back' % (name, what),
              (box(g, OWN)[0] > -101, box(g, OWN)[1] >= FEET(768, 39), g.ev('cvars.nameplateShowSelf'), lines_with(g, NOW), lines_with(g, LINE)), (True, True, '1', 1, 0))
        check('8 who had the addon before: nothing moved, and the line that it exists', (state(old)[0] == old.before, lines_with(old, NOW), lines_with(old, LINE)), (True, 0, 1))
        g.slash('around off')
        run(g, 2)
        check('8 off: every place and size as before the addon came in, and the settings as with an addon that never moved them',
              ([(a, b) for a, b in zip(state(g), (g.before, state(old)[1])) if a != b], g.ev('BonhommeHUDDB.around')), ([], None))
g.run('printed = {}')
g.fire('PLAYER_ENTERING_WORLD')
run(g, 16)
check('8 off stays off at the next loading screen, and nothing is said again', (state(g)[0] == g.before, lines_with(g, NOW) + lines_with(g, LINE)), (True, 0))
g = first('BonhommeHUDDB = { trimmed = true, aroundNews = true, aroundWas = {} }')
check('8 and at the next login', (state(g)[0] == g.before, lines_with(g, NOW) + lines_with(g, LINE)), (True, 0))
g = first(NEW, more=' combat = true')
check('8 a first login in a fight: nothing moves, nothing is said', (state(g)[0] == g.before, g.ev('cvars.nameplateShowSelf'), lines_with(g, NOW) + lines_with(g, LINE)), (True, '0', 0))
g.run('combat = false')
g.fire('PLAYER_REGEN_ENABLED')
run(g, 2)
check('8 when the fight ends: there, and the line', (box(g, OWN)[0] > -101, lines_with(g, NOW)), (True, 1))
there = state(g)[0]
g.run('combat = true')
g.slash('around off')
run(g, 3)
check('8 off asked for in a fight: nothing moves before it ends, then everything is back', (state(g)[0] == there, said(g, 'off when this fight ends')), (True, True))
g.run('combat = false')
g.fire('PLAYER_REGEN_ENABLED')
run(g, 1)
check('8 and it is', (state(g)[0] == g.before, g.ev('cvars.nameplateShowSelf')), (True, '0'))
g = first('BonhommeHUDDB = { trimmed = true, around = true, aroundNews = true, aroundWas = {} }', more=' combat = true')
check('8 any later login in a fight too, and a /reload', state(g)[0] == g.before, True)
g = first('BonhommeHUDDB = 5')
check('8 settings that cannot be read are still those of somebody who had it: nothing moves', state(g)[0] == g.before, True)

print('== 9. a row of cooldown icons that you hung on your own bar in Edit Mode')
# as on LP's screen: its icons 45 pixels high beside bars of 39, and three units too high (his screenshots of 1.36.0, 23 Dec: 1530 to 1570 beside 1535 to 1574)
HUNG = ' UtilityCooldownViewer.home = false UtilityCooldownViewer.points = { { %r, "PersonalResourceDisplayFrame", %r, %r, %r } } GAMES = At(UtilityCooldownViewer) '
AT = 'function At(f) local p = f.points[1] return #f.points .. " " .. p[1] .. " " .. p[3] .. " " .. tostring(p[4]) .. " " .. tostring(p[5]) end '
ROW = 'UtilityCooldownViewer'
middle = lambda b: (b[1] + b[3]) / 2          # noqa: E731


def hung(a, to, x, y, more=''):
    g = stacked(2560, 1440, AT + HUNG % (a, to, x, y) + more)
    g.slash('around on')
    run(g, 2)
    return g


for a, to, x, y in (('TOPLEFT', 'TOPRIGHT', 4, 5), ('LEFT', 'RIGHT', 4, 3), ('BOTTOMLEFT', 'BOTTOMRIGHT', 4, -6), ('RIGHT', 'LEFT', -4, 3)):
    g, off, side = hung(a, to, x, y), [], []
    for zoom in (39, 20, 12, 8.5):
        g.run('zoom = %r' % zoom)
        run(g, 1.5)
        r, o = box(g, ROW), box(g, OWN)
        off.append(round(middle(r) - middle(o), 2))
        side.append(round((r[0] - o[2] if x > 0 else r[2] - o[0]) / g.ev(OWN + '.scale'), 2))
    check('9 hung by its %s, %g too high or low: level with your bar at every zoom, and as far from it as you put it' % (a, y), (off, side, g.ev('GAMES')), ([0] * 4, [x] * 4, '1 %s %s %s %s' % (a, to, x, y)))
g = hung('TOPLEFT', 'TOPRIGHT', 4, 5)
g.run('%s:ClearAllPoints() %s:SetPoint("LEFT", PersonalResourceDisplayFrame, "RIGHT", 6, 4)' % (ROW, ROW))
check('9 the game places it anew: level in the same call', (round(middle(box(g, ROW)) - middle(box(g, OWN)), 2), round((box(g, ROW)[0] - box(g, OWN)[2]) / g.ev(OWN + '.scale'), 2)), (0, 6))
down = round((middle(box(g, OWN)) - 10) / g.ev(ROW + '.scale'))
g.run('%s:ClearAllPoints() %s:SetPoint("TOPLEFT", UIParent, "CENTER", 200, %d)' % (ROW, ROW, -down))
check('9 ... on something else now, though beside your bar: there it stays', (g.ev('At(%s)' % ROW), box(g, OWN)[1] < middle(box(g, ROW)) < box(g, OWN)[3]), ('1 TOPLEFT CENTER 200 %d' % -down, True))
g.run('%s:ClearAllPoints() %s:SetPoint("TOPLEFT", PersonalResourceDisplayFrame, "TOPRIGHT", 6, 4)' % (ROW, ROW))
for what, f, h in (('a second line of icons', ROW, 60), ('one bar less', OWN, 20)):
    g.run('%s.h = %d %s.scripts.OnSizeChanged(%s)' % (f, h, f, f))
    check('9 %s: level again' % what, round(middle(box(g, ROW)) - middle(box(g, OWN)), 2), 0)
g.run('%s.h = 34 %s:ClearAllPoints() %s:SetPoint("LEFT", PersonalResourceDisplayFrame, "RIGHT", 6, 4)' % (OWN, ROW, ROW))
run(g, 2)
g.run('writes = 0')
run(g, 5)
check('9 nothing is written while nothing changes', g.ev('writes'), 0)
g.run('EditModeManagerFrame:EnterEditMode()')
run(g, 1)
check('9 while Edit Mode is open it stands where the game has it, so that a drag saves your place and not ours', g.ev('At(%s)' % ROW), '1 LEFT RIGHT 6 4')
g.run('EditModeManagerFrame:ExitEditMode()')
run(g, 1)
check('9 ... and level again after it', round(middle(box(g, ROW)) - middle(box(g, OWN)), 2), 0)
g.slash('near off')
check('9 /bhud near off: where the game has it', g.ev('At(%s)' % ROW), '1 LEFT RIGHT 6 4')
g.slash('near on')
g.slash('around off')
run(g, 1)
check('9 /bhud around off: the same', g.ev('At(%s)' % ROW), '1 LEFT RIGHT 6 4')
for what, a, to, x, y in (('over your bar', 'BOTTOMLEFT', 'TOPLEFT', 0, 6), ('under it', 'TOP', 'BOTTOM', 0, -70), ('past its corner', 'BOTTOMLEFT', 'TOPRIGHT', 4, 0)):
    g = hung(a, to, x, y)
    check('9 a row %s stays as you placed it' % what, g.ev('At(%s) == GAMES' % ROW), True)
g = stacked(2560, 1440, AT + ' UtilityCooldownViewer.home = false UtilityCooldownViewer.points = { { "TOPLEFT", "UIParent", "CENTER", 200, -60 } } GAMES = At(UtilityCooldownViewer) ')
g.slash('around on')
run(g, 2)
check('9 ... and one that hangs on something else', g.ev('At(%s) == GAMES' % ROW), True)
g = stacked(2560, 1440, AT + HUNG % ('TOPLEFT', 'TOPRIGHT', 4, 5) + ' UtilityCooldownViewer.IsProtected = function() return true end combat = true ')
g.slash('around on')
run(g, 2)
check('9 in a fight, where the game guards it: not touched', g.ev('At(%s) == GAMES' % ROW), True)
g.run('combat = false')
g.fire('PLAYER_REGEN_ENABLED')
run(g, 2)
check('9 ... and level after it', round(middle(box(g, ROW)) - middle(box(g, OWN)), 2), 0)
check('9 no fault', g.ev('NS.Near.lastError and NS.Near.lastError.text'), None)

print('== 10. what Edit Mode saves is your place, not ours')
# The game writes down where a frame stands when you let go of it or push it a unit with an arrow key: its first anchor, times its scale (EditModeManager.lua:316, 1.60.1), and an arrow
# key first lets go of what it hangs on and anchors it where it is seen (EditModeSystemTemplates.lua, BreakFrameSnap). So the moment Edit Mode opens, each row has to stand where it did
SAVES = AT + r'''
function Saved(f) local p, s = f.points[1], f.scale return ("%s %s %.2f %.2f"):format(p[1], p[3], p[4] * s, p[5] * s) end
function Push(f, x, y) local l, t = Box(f) local s = f.scale f:ClearAllPoints() f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", (l + UIParent.w / 2) / s + x, -(t + UIParent.h / 2) / s + y) EditModeManagerFrame:OnSystemPositionChange(f) end
'''
ALL = lambda g: [g.ev('Saved(%s)' % r) for r in ROWS]          # noqa: E731
for what, layout in (('the stock layout', ''), ('a row hung beside your own bar', HUNG % ('TOPLEFT', 'TOPRIGHT', 4, 5))):
    g = first(NEW, SAVES + layout + ' PLACES = { Saved(EssentialCooldownViewer), Saved(UtilityCooldownViewer), Saved(BuffIconCooldownViewer) } ')
    theirs = list(g.ev('PLACES').values())
    there = ALL(g)
    g.run('EditModeManagerFrame:EnterEditMode()')
    check('10 somebody new, %s: the bars are on, and Edit Mode finds every row where the game has it' % what, (all(a != b for a, b in zip(there, theirs)), ALL(g)), (True, theirs))
    run(g, 2)
    check('10 ... and as long as it is open', ALL(g), theirs)
    was = box(g, ROWS[0])
    g.run('Push(EssentialCooldownViewer, 1, 0) EssentialCooldownViewer.home = false KEPT = Saved(EssentialCooldownViewer) EditModeManagerFrame:SaveLayouts() EditModeManagerFrame:ExitEditMode()')
    run(g, 2)
    check('10 ... the large row pushed one unit to the right and saved: one unit from where it was, and there it stays, the others back beside your bar',
          ([round(a - b, 2) for a, b in zip(box(g, ROWS[0]), was)], g.ev('Saved(EssentialCooldownViewer) == KEPT'), ALL(g)[1] != theirs[1]), ([1, 0, 1, 0], True, True))
    g.run('combat = true')
    g.slash('around off')
    g.run('EditModeManagerFrame:EnterEditMode()')
    check('10 ... switched off in a fight and Edit Mode opened before it ends: the same', ALL(g)[1:], theirs[1:])

finish()
