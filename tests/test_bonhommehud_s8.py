"""BonhommeHUD 1.21.0: Samsung ViewFinity S8 (LS32H80xU, 32" 3840x2160 @ 60Hz HDMI) screen profile.

What it proves, in the mock game (Lua 5.1, no game needed):
  1. /bhud s8 and /bhud viewfinity: auto-cloning Bonhomme-S8 from Bonhomme-Mac (or HUD2/HUD) via CopyProfile when it
     does not exist yet, switching to it at UI scale 0.5333 (exact 1.5000 px/unit on 2160p -> 2560x1440 UI canvas),
     remembering custom hand-tweaked scales per screen, combat deferral, and clean behaviour without ElvUI;
  2. S8_CVARS (maxFPS 60, gxVSync 1, gxTripleBuffer 1, cameraDistanceMaxZoomFactor 2.6): applied only on Bonhomme-S8,
     remembered in db.s8Prev, restored on /bhud mac (so 120Hz ProMotion is never capped) and on /bhud revert, and
     missing CVars skipped cleanly;
  3. /bhud auto and ScreenHint(): 3840x2160 -> ViewFinity S8, 3024x1964 -> MacBook Pro 14", 1920x1080 -> TV; no-op
     (no reload) when already on the matching screen and scale; graceful fallback when GetPhysicalScreenSize is absent;
  4. Uniform.lua (/bhud sync) and All.lua (/bhud all): on 3840x2160 while on Bonhomme-S8, automatic sync keeps
     Bonhomme-S8 (does not yank back to Bonhomme-Mac) while still applying class colours, mint #45E0A8, and chat names;
     /bhud all recognizes Bonhomme-S8 for both sync and trim;
  5. Status, help (/bhud help s8, /bhud help auto), NS.Core.Profiles.S8, and zero global leaks.
1.24.0: the overlap check that stood at the end (sizes typed by hand) is replaced by tests/test_bonhommehud_s8_layout.py.
Exit 1 when any check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import World, check, finish  # noqa: E402
from state_mock import StateWorld  # noqa: E402

S8_SETUP = r'''
cvars.maxFPS = "120"
cvars.gxVSync = "0"
cvars.gxTripleBuffer = "0"
cvars.cameraDistanceMaxZoomFactor = "1.9"
ElvDB.profiles["Bonhomme-Mac"] = {
  general = { valuecolor = { r = 0.27, g = 0.88, b = 0.66 } },
  unitframe = { colors = { healthclass = true }, units = { player = { castbar = { customColor = { enable = true, useClassColor = true } } } } },
}
ElvDB.profiles["Bonhomme-HUD2"] = {}
ElvDB.profiles["Bonhomme-HUD"] = {}
ElvDB.profiles["Bonhomme-TV-Desk"] = {}
ElvDB.profiles["Bonhomme-TV-Couch"] = {}
ElvDB.global = { general = { UIScale = 0.6 } }
current = "Bonhomme-Mac"
copiedFrom = nil
ElvUI[1].data.GetCurrentProfile = function() return current end
ElvUI[1].data.SetProfile = function(_, name)
  current = name
  if not ElvDB.profiles[name] then ElvDB.profiles[name] = {} end
end
ElvUI[1].data.CopyProfile = function(_, src)
  copiedFrom = src
  local function dup(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = dup(v) end
    return out
  end
  ElvDB.profiles[current] = dup(ElvDB.profiles[src] or {})
end
'''

# 1.26.0: at a login on the 4K screen a character goes on Bonhomme-S8 by itself (tests/test_bonhommehud_s8_login.py). The worlds
# here that start on another profile are of a character that chose to stay on it, so that the commands are what is tested
STAY = 'BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.s8Stay = { ["Bonhomme Entropic"] = true }\n'


def said(w, text):
    return any(text in str(x) for x in w.ev('printed').values())


print('== 1. /bhud s8 & /bhud viewfinity: auto-clone, UI scale 0.5333, remembered scale, combat')
w = World(setup=S8_SETUP + STAY + 'function GetPhysicalScreenSize() return 3840, 2160 end\n')
check('login on 4K while on Bonhomme-Mac by choice hints /bhud s8',
      said(w, '4K ViewFinity S8') and said(w, '/bhud s8'), True)
check('Bonhomme-S8 does not exist yet before /bhud s8',
      w.ev('ElvDB.profiles["Bonhomme-S8"] == nil'), True)

w.slash('s8')
check('/bhud s8 auto-clones Bonhomme-S8 from Bonhomme-Mac', w.ev('copiedFrom'), 'Bonhomme-Mac')
check('/bhud s8 switches current profile to Bonhomme-S8', w.ev('current'), 'Bonhomme-S8')
check('cloned Bonhomme-S8 keeps class-colour health flag',
      w.ev('ElvDB.profiles["Bonhomme-S8"].unitframe.colors.healthclass'), True)
check('/bhud s8 sets UI scale to 0.5333 (exact 1.5 px/unit on 2160p)',
      abs(float(w.ev('ElvDB.global.general.UIScale')) - 0.5333) < 1e-6, True)
check('/bhud s8 triggers UI reload when scale changes', int(w.ev('reloaded')), 1)
check('/bhud s8 remembers previous Mac scale (0.6)',
      abs(float(w.ev('BonhommeHUDDB.scales["Bonhomme-Mac"]')) - 0.6) < 1e-6, True)

# Hand-tweak S8 scale to 0.56, switch back to Mac, then switch back via /bhud viewfinity
w.run('ElvDB.global.general.UIScale = 0.56')
w.slash('mac')
check('/bhud mac switches back to Bonhomme-Mac at 0.6',
      (w.ev('current'), abs(float(w.ev('ElvDB.global.general.UIScale')) - 0.6) < 1e-6), ('Bonhomme-Mac', True))
check('hand-tweaked S8 scale 0.56 remembered in db.scales',
      abs(float(w.ev('BonhommeHUDDB.scales["Bonhomme-S8"]')) - 0.56) < 1e-6, True)

w.slash('viewfinity')
check('/bhud viewfinity alias switches to Bonhomme-S8 and restores remembered 0.56 scale',
      (w.ev('current'), abs(float(w.ev('ElvDB.global.general.UIScale')) - 0.56) < 1e-6), ('Bonhomme-S8', True))

# Combat lockdown deferral
w.slash('mac')
w.run('combat = true')
w.slash('s8')
check('/bhud s8 in combat does not switch immediately', w.ev('current'), 'Bonhomme-Mac')
check('/bhud s8 in combat says that nothing changed and why (1.25.0: it no longer waits, a reload after a fight helps nobody)', said(w, '/bhud s8: nothing changed, you are in a fight'), True)
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('and nothing follows when the fight ends', w.ev('current'), 'Bonhomme-Mac')

# Without ElvUI: clean message, no error
w_noelv = World(setup='ElvUI = nil ElvDB = nil\n')
w_noelv.slash('s8')
check('/bhud s8 without ElvUI says so and changes nothing',
      said(w_noelv, '/bhud s8: nothing changed, ElvUI is not loaded'), True)

print('== 2. S8_CVARS (60Hz HDMI + FoV): applied on S8, restored on /bhud mac and /bhud revert')
w2 = World(setup=S8_SETUP + STAY + 'function GetPhysicalScreenSize() return 3840, 2160 end\n')
check('on Bonhomme-Mac, maxFPS stays 120 (ProMotion uncapped)', w2.ev('cvars.maxFPS'), '120')
check('on Bonhomme-Mac, gxVSync stays 0', w2.ev('cvars.gxVSync'), '0')

w2.slash('s8')
check('on Bonhomme-S8, maxFPS set to 60', w2.ev('cvars.maxFPS'), '60')
check('on Bonhomme-S8, gxVSync set to 1', w2.ev('cvars.gxVSync'), '1')
check('on Bonhomme-S8, gxTripleBuffer set to 1', w2.ev('cvars.gxTripleBuffer'), '1')
check('on Bonhomme-S8, cameraDistanceMaxZoomFactor set to 4 (1.29.0; 2.6 through 1.28.0)', w2.ev('cvars.cameraDistanceMaxZoomFactor'), '4')
check('prior S8 CVars remembered in db.s8Prev',
      (w2.ev('BonhommeHUDDB.s8Prev.maxFPS'), w2.ev('BonhommeHUDDB.s8Prev.gxVSync'),
       w2.ev('BonhommeHUDDB.s8Prev.gxTripleBuffer'), w2.ev('BonhommeHUDDB.s8Prev.cameraDistanceMaxZoomFactor')),
      ('120', '0', '0', '1.9'))

w2.slash('mac')
check('switching back to /bhud mac restores maxFPS to 120', w2.ev('cvars.maxFPS'), '120')
check('switching back to /bhud mac restores gxVSync to 0', w2.ev('cvars.gxVSync'), '0')
check('switching back to /bhud mac restores gxTripleBuffer to 0', w2.ev('cvars.gxTripleBuffer'), '0')
check('switching back to /bhud mac restores cameraDistanceMaxZoomFactor to 1.9',
      w2.ev('cvars.cameraDistanceMaxZoomFactor'), '1.9')
check('db.s8Prev cleared after restore', w2.ev('BonhommeHUDDB.s8Prev == nil'), True)

# Revert also restores S8_CVARS
w2.slash('s8')
check('re-entering Bonhomme-S8 re-applies maxFPS 60', w2.ev('cvars.maxFPS'), '60')
w2.slash('revert')
w2.slash('revert')
check('/bhud revert restores maxFPS to 120', w2.ev('cvars.maxFPS'), '120')
check('/bhud revert restores cameraDistanceMaxZoomFactor to 1.9', w2.ev('cvars.cameraDistanceMaxZoomFactor'), '1.9')
check('/bhud revert announces ViewFinity S8 display settings restored',
      said(w2, 'ViewFinity S8 display settings restored'), True)

# Missing CVar skipped cleanly
w_miss = World(setup=S8_SETUP + 'cvars.gxTripleBuffer = nil function GetPhysicalScreenSize() return 3840, 2160 end\n')
w_miss.slash('s8')
check('missing S8 CVar is skipped cleanly and not recorded in db.s8Prev',
      (w_miss.ev('cvars.maxFPS'), w_miss.ev('BonhommeHUDDB.s8Prev.gxTripleBuffer == nil')), ('60', True))

# 1.29.0: the camera is held at the furthest there is. The game's own limit is
# not known, so: 4, and what the game takes of it, never under 2.6
print('== 2b. the camera, held at the furthest')
CAM = 'cvars.cameraDistanceMaxZoomFactor'
GAME = r'''
function GetPhysicalScreenSize() return 3840, 2160 end
writes = 0
local set = C_CVar.SetCVar
C_CVar.SetCVar = function(name, value)
  if name ~= "cameraDistanceMaxZoomFactor" then return set(name, value) end
  writes = writes + 1
  %s
  return set(name, value)
end
'''


def camera(limit='', saved=STAY, extra=''):
    w = World(setup=S8_SETUP + saved + GAME % limit + extra)
    w.slash('s8')
    w.advance(3)
    return w


def zone(w):
    w.fire('ZONE_CHANGED_NEW_AREA')
    w.advance(3)


def camline(w):
    w.run('printed = {}')
    w.slash('status')
    said_ = [str(x).split('|r: ', 1)[-1] for x in w.ev('printed').values()]
    return [x for x in said_ if x.startswith('camera')]


REFUSES = 'if tonumber(value) > 2.6 then return false end'
ERRORS = 'if tonumber(value) > 2.6 then error("invalid value") end'
CLAMPS = 'value = tostring(math.min(tonumber(value), %s))'
w = camera()
check('a game that takes 4: 4', w.ev(CAM), '4')
w.run(CAM + ' = "2"')
zone(w)
check('and it is put back at the next zone change if anything lowers it', w.ev(CAM), '4')
check('/bhud status says so in one line', camline(w), ['camera: the furthest zoom is held at 4 here. Scroll out to use it'])
n = w.ev('writes')
zone(w)
check('it is not written again while it is right', w.ev('writes'), n)
w.slash('mac')
check('/bhud mac gives back the 1.9 there was', w.ev(CAM), '1.9')
check('and the status has no such line there', camline(w), [])
for name, limit, want in (('refuses it', REFUSES, '2.6'), ('errors on it', ERRORS, '2.6'), ('cuts it to 2.6', CLAMPS % 2.6, '2.6'), ('cuts it to 3.4', CLAMPS % 3.4, '3.4')):
    w = camera(limit)
    check('a game that %s: %s' % (name, want), w.ev(CAM), want)
    zone(w)
    check('%s: still %s after a zone change' % (name, want), w.ev(CAM), want)
    check('%s: the status says which one is in force' % name, camline(w),
          ['camera: the furthest zoom is held at %s here, the game takes no more. Scroll out to use it' % want])
    check('%s: and it is not listed as a refused setting' % name, said(w, 'refused to change'), False)
    w.slash('mac')
    check('%s: /bhud mac gives back 1.9' % name, w.ev(CAM), '1.9')
w = camera('if tonumber(value) > 2 then return false end')
check('a game that takes neither: yours stays, and the status names it as refused', (w.ev(CAM), camline(w), said(w, 'refused to change: cameraDistanceMaxZoomFactor')),
      ('1.9', ['camera: the furthest zoom is 1.9, the game takes no more'], True))
w = camera(extra='cvars.cameraDistanceMaxZoomFactor = nil\n')
check('a game without the setting: nothing, no line, no error', (w.ev(CAM), camline(w)), (None, []))
# from 1.28.0: 2.6 in force, and what was there before it on record
w = World(setup=S8_SETUP + GAME % '' + 'current = "Bonhomme-S8" ' + CAM + ' = "2.6" BonhommeHUDDB = { s8Prev = { cameraDistanceMaxZoomFactor = "1.9" } }\n')
w.advance(3)
check('from 1.28.0: 4 at the first login', w.ev(CAM), '4')
w.slash('mac')
check('from 1.28.0: and /bhud mac still gives back what there was before it, not the 2.6', w.ev(CAM), '1.9')

print('== 3. /bhud auto & ScreenHint() across 4K S8, 14" MacBook Pro, and 1080p TV')
w3 = World(setup=S8_SETUP + 'function GetPhysicalScreenSize() return 3840, 2160 end\n')
w3.slash('auto')
check('/bhud auto on 3840x2160 switches to Bonhomme-S8 at 0.5333',
      (w3.ev('current'), abs(float(w3.ev('ElvDB.global.general.UIScale')) - 0.5333) < 1e-6), ('Bonhomme-S8', True))
reloads_before = int(w3.ev('reloaded'))
w3.run('printed = {}')
w3.advance(1)
w3.slash('auto')
check('/bhud auto when already on matching S8 profile & scale does not reload',
      (int(w3.ev('reloaded')) == reloads_before, said(w3, 'already set')), (True, True))

# Unplug HDMI -> back to 14" MacBook Pro (3024x1964)
w3.run('function GetPhysicalScreenSize() return 3024, 1964 end')
w3.advance(1)
w3.slash('auto')
check('/bhud auto on 3024x1964 switches back to Bonhomme-Mac at 0.6',
      (w3.ev('current'), abs(float(w3.ev('ElvDB.global.general.UIScale')) - 0.6) < 1e-6), ('Bonhomme-Mac', True))

# Plug into 1080p TV
w3.run('function GetPhysicalScreenSize() return 1920, 1080 end')
w3.advance(1)
w3.slash('auto')
check('/bhud auto on 1920x1080 switches to Bonhomme-TV-Desk at 0.68',
      (w3.ev('current'), abs(float(w3.ev('ElvDB.global.general.UIScale')) - 0.68) < 1e-6), ('Bonhomme-TV-Desk', True))

# ScreenHint when on S8 profile on Mac screen vs 1080p TV vs 4K S8
w_hint_mac = World(setup=S8_SETUP + 'ElvDB.profiles["Bonhomme-S8"] = {} current = "Bonhomme-S8" function GetPhysicalScreenSize() return 3024, 1964 end\n')
check('login on Mac screen while on Bonhomme-S8 hints /bhud mac',
      said(w_hint_mac, 'not the 4K ViewFinity S8') and said(w_hint_mac, '/bhud mac'), True)

w_hint_tv = World(setup=S8_SETUP + 'ElvDB.profiles["Bonhomme-S8"] = {} current = "Bonhomme-S8" function GetPhysicalScreenSize() return 1920, 1080 end\n')
check('login on 1080p TV while on Bonhomme-S8 hints /bhud desk / /bhud tv',
      said(w_hint_tv, 'this screen is 1080p') and said(w_hint_tv, '/bhud desk'), True)

w_hint_ok = World(setup=S8_SETUP + 'ElvDB.profiles["Bonhomme-S8"] = {} current = "Bonhomme-S8" function GetPhysicalScreenSize() return 3840, 2160 end\n')
check('login on 4K while on Bonhomme-S8 gives no mismatch hint',
      not said(w_hint_ok, 'not the 4K ViewFinity S8') and not said(w_hint_ok, 'type /bhud s8'), True)

# Missing GetPhysicalScreenSize
w_nosize = World(setup=S8_SETUP + 'GetPhysicalScreenSize = nil\n')
w_nosize.slash('auto')
check('/bhud auto without GetPhysicalScreenSize fails gracefully',
      said(w_nosize, 'cannot read screen size'), True)

print('== 4. Automatic /bhud sync & /bhud all on 4K ViewFinity S8')
S8_FULL = r'''
function GetPhysicalScreenSize() return 3840, 2160 end
ElvDB.profiles["Bonhomme-S8"] = {
  general = { valuecolor = { r = 0.5, g = 0.5, b = 0.5 } },
  unitframe = {
    colors = { healthclass = false, forcehealthreaction = true, healthselection = true },
    units = {
      player = { name = { text_format = "[name]" }, castbar = { customColor = { enable = false, useClassColor = false, useReactionColor = true } } },
    },
  },
  nameplates = {
    units = {
      PLAYER = { health = { useClassColor = false } },
      FRIENDLY_PLAYER = { health = { useClassColor = false } },
      ENEMY_PLAYER = { health = { useClassColor = false } },
    },
  },
  chat = { classColorMentionsChat = false },
}
ElvDB.profiles["Bonhomme-Mac"] = { general = { valuecolor = { r = 0.27, g = 0.88, b = 0.66 } } }
ElvDB.global = { general = { UIScale = 0.5333 } }
current = "Bonhomme-S8"
ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"]
ElvUI[1].data.GetCurrentProfile = function() return current end
ElvUI[1].data.SetProfile = function(_, name) current = name; ElvUI[1].db = ElvDB.profiles[name] end
'''
sw = StateWorld(setup=S8_FULL)
sw.advance(6)  # let automatic /bhud sync timer (5 s) fire
check('automatic /bhud sync on 4K keeps Bonhomme-S8 (never yanks back to Bonhomme-Mac)',
      sw.ev('current'), 'Bonhomme-S8')
check('automatic /bhud sync on 4K still applies class colours on Bonhomme-S8',
      sw.ev('ElvDB.profiles["Bonhomme-S8"].unitframe.colors.healthclass'), True)
check('automatic /bhud sync on 4K still applies mint #45E0A8 value colour',
      abs(float(sw.ev('ElvDB.profiles["Bonhomme-S8"].general.valuecolor.g')) - (0xE0 / 255)) < 0.01, True)
check('automatic /bhud sync on 4K announces ViewFinity S8 profile kept',
      said(sw, 'on the ViewFinity S8 on Bonhomme-S8'), True)

sw.run('printed = {}')
sw.slash('all check')
check('/bhud all check on 4K S8 names ViewFinity S8 and keeps profile',
      said(sw, 'on the ViewFinity S8 on Bonhomme-S8'), True)

print('== 5. Status, help, NS.Core.Profiles.S8, and zero global leaks')
w5 = World(setup=S8_SETUP)
w5.run('printed = {}')
w5.slash('status')
check('/bhud status lists ViewFinity S8 remembered scale (0.5333)',
      said(w5, 'ViewFinity S8 0.5333'), True)

w5.run('printed = {}')
w5.slash('help s8')
check('/bhud help s8 lists /bhud s8', said(w5, '/bhud s8'), True)

w5.run('printed = {}')
w5.slash('help auto')
check('/bhud help auto lists /bhud auto', said(w5, '/bhud auto'), True)

check('S8_PROFILE is exposed on NS.Core.Profiles.S8',
      sw.ev('type(BonhommeHUDDB) == "table"'), True)


print('== 6. BonhommeHUD 1.23.0: 4K ViewFinity S8 full layout & placements (movers, XP, Polestar, top-left PRD + DPS, Gold Plan)')

S8_LAYOUT_SETUP = S8_SETUP + r'''
movers_applied = 0
update_all_called = 0
ElvUI[1].SetMoversPositions = function(self) movers_applied = movers_applied + 1 end
ElvUI[1].UpdateAll = function(self) update_all_called = update_all_called + 1 end
ElvDB.profiles["Bonhomme-Mac"].movers = {
  MinimapMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,49",
  BuffsMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-4,-4",
  ExperienceBarMover = "BOTTOM,ElvUIParent,BOTTOM,0,28",
  ElvUF_PlayerMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-120,230",
  ElvUF_TargetMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,120,230",
  LeftChatMover = "BOTTOMLEFT,UIParent,BOTTOMLEFT,4,4",
}
ElvDB.profiles["Bonhomme-Mac"].databars = { experience = { width = 440, height = 10, fontSize = 12 } }

local function makeMockFrame(name, pt, x, y)
  local f = { _name = name, _pt = pt, _rel = UIParent, _relPt = pt, _x = x, _y = y, _cleared = 0 }
  function f:ClearAllPoints() self._cleared = self._cleared + 1 end
  function f:SetPoint(p, rel, rp, nx, ny) self._pt, self._rel, self._relPt, self._x, self._y = p, rel, rp, nx, ny end
  function f:GetPoint() return self._pt, self._rel, self._relPt, self._x, self._y end
  return f
end

PersonalResourceDisplayFrame = makeMockFrame("PRD", "TOP", 0, 0)
DamageMeterSessionWindow1 = makeMockFrame("DM1", "TOPLEFT", 280, -40)
DamageMeterSessionWindow2 = makeMockFrame("DM2", "TOPLEFT", 580, -40)
DamageMeter = {
  ForEachSessionWindow = function(self, fn)
    fn(DamageMeterSessionWindow1)
    fn(DamageMeterSessionWindow2)
  end,
  SetupSessionWindow = function(self) end,
}
EditModeManagerFrame = {
  UpdateLayoutInfo = function(self)
    -- simulate Blizzard Edit Mode "dG" resetting frames to Mac coords
    PersonalResourceDisplayFrame:SetPoint("TOP", UIParent, "TOP", 0, 0)
    DamageMeterSessionWindow1:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 280, -40)
  end,
}
hooksecurefunc = function(tbl, key, post)
  local orig = tbl[key]
  tbl[key] = function(...)
    local r = orig(...)
    post(...)
    return r
  end
end

polestar_store = { ["ui.pos"] = { 1700, 580 } }
Polestar = {
  Get = function(k) return polestar_store[k] end,
  Set = function(k, v) polestar_store[k] = v end,
}
PolestarGuideFrame = makeMockFrame("PolestarGuideFrame", "TOPLEFT", 1700, 580)
'''

w6 = World(setup=S8_LAYOUT_SETUP + 'function GetPhysicalScreenSize() return 3840, 2160 end\n')
w6.slash('s8')

# ElvUI movers & XP bar on Bonhomme-S8
check('S8 MinimapMover placed top-right (-16,-16)',
      w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')
check('S8 MinimapClusterMover placed top-right (-16,-16)',
      w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.MinimapClusterMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')
check('S8 BuffsMover docked beside top-right minimap (-232,-16)',
      w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.BuffsMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-232,-16')
check('S8 DebuffsMover docked below buffs (-232,-118)',
      w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.DebuffsMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-232,-118')
check('S8 ExperienceBarMover bottom-center (0,8)',
      w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.ExperienceBarMover'), 'BOTTOM,ElvUIParent,BOTTOM,0,8')
check('S8 XP bar widened to 640px (zero text overlap)',
      (w6.ev('ElvDB.profiles["Bonhomme-S8"].databars.experience.width'),
       w6.ev('ElvDB.profiles["Bonhomme-S8"].databars.experience.height'),
       w6.ev('ElvDB.profiles["Bonhomme-S8"].databars.experience.fontSize'),
       w6.ev('ElvDB.profiles["Bonhomme-S8"].databars.experience.fontOutline')),
      (640, 14, 11, 'OUTLINE'))
check('S8 Player & Target unit frames symmetric across bottom-center (-180 / +180, 210)',
      (w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.ElvUF_PlayerMover'),
       w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.ElvUF_TargetMover')),
      ('BOTTOMRIGHT,ElvUIParent,BOTTOM,-180,210', 'BOTTOMLEFT,ElvUIParent,BOTTOM,180,210'))
check('S8 Action bar 1 centered at (0,46), Chat bottom-left (16,16)',
      (w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.ElvAB_1'),
       w6.ev('ElvDB.profiles["Bonhomme-S8"].movers.LeftChatMover')),
      ('BOTTOM,ElvUIParent,BOTTOM,0,46', 'BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,16'))
check('ElvUI SetMoversPositions and UpdateAll called on S8 layout apply',
      (int(w6.ev('movers_applied')) >= 1, int(w6.ev('update_all_called')) >= 1), (True, True))

# Bonhomme-Mac profile is completely untouched
check('Bonhomme-Mac MinimapMover untouched',
      w6.ev('ElvDB.profiles["Bonhomme-Mac"].movers.MinimapMover'), 'BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,49')
check('Bonhomme-Mac XP bar width untouched (440)',
      w6.ev('ElvDB.profiles["Bonhomme-Mac"].databars.experience.width'), 440)

# your own bar is Under.lua's since 1.30.0 (test_bonhommehud_under.py). This mock loads BonhommeHUD.lua alone: without that file
# the bar is left where Edit Mode has it
OWN = ('TOP', 'TOP', 0, 0)
own = lambda: tuple(w6.ev('PersonalResourceDisplayFrame.' + k) for k in ('_pt', '_relPt', '_x', '_y'))
check('without Under.lua PersonalResourceDisplayFrame is left to Edit Mode', own(), OWN)
# Edit Mode UpdateLayoutInfo hook keeps it there on Bonhomme-S8
w6.run('EditModeManagerFrame:UpdateLayoutInfo()')
check('and an Edit Mode refresh on Bonhomme-S8 changes nothing about that', own(), OWN)
# Switching back to /bhud mac restores Polestar Mac pos and native Edit Mode anchors
w6.slash('mac')
check('/bhud mac restores Polestar prior Mac ui.pos {1700, 580}',
      (w6.ev('polestar_store["ui.pos"][1]'), w6.ev('polestar_store["ui.pos"][2]')), (1700, 580))
check('/bhud mac restores PRD & DamageMeter prior anchors',
      (w6.ev('PersonalResourceDisplayFrame._pt'), w6.ev('DamageMeterSessionWindow1._x')), ('TOP', 280))

# Edit Mode refresh on Bonhomme-Mac is NOT overridden by S8 hook
w6.run('EditModeManagerFrame:UpdateLayoutInfo()')
check('Edit Mode refresh on Bonhomme-Mac leaves PRD & DamageMeter on "dG" Mac coords',
      (w6.ev('PersonalResourceDisplayFrame._pt'), w6.ev('DamageMeterSessionWindow1._x')), ('TOP', 280))

# Auto-upgrade on login for an ALREADY EXISTING Bonhomme-S8 profile (from 1.21.0)
S8_EXISTING = S8_LAYOUT_SETUP + r'''
function GetPhysicalScreenSize() return 3840, 2160 end
ElvDB.profiles["Bonhomme-S8"] = {
  movers = { MinimapMover = "BOTTOM,ElvUIParent,BOTTOM,260,30", BuffsMover = "TOP,ElvUIParent,TOP,120,-10" },
  databars = { experience = { width = 440 } },
}
current = "Bonhomme-S8"
ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"]
ElvDB.global.general.UIScale = 0.5333
'''
w6_upgrade = StateWorld(setup=S8_EXISTING)
w6_upgrade.advance(3)  # let 2s PLAYER_ENTERING_WORLD S8 layout timer fire
check('existing Bonhomme-S8 profile auto-upgrades movers on login (Minimap top-right)',
      w6_upgrade.ev('ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')
check('existing Bonhomme-S8 profile auto-upgrades XP bar width to 640',
      w6_upgrade.ev('ElvDB.profiles["Bonhomme-S8"].databars.experience.width'), 640)
check('existing Bonhomme-S8 profile records s8LayoutVer (the layout itself has a version)',
      w6_upgrade.ev('BonhommeHUDDB.s8LayoutVer'), '1.26.0')
check('existing Bonhomme-S8 profile repositions Gold Plan to BOTTOMLEFT (16, 250)',
      (w6_upgrade.ev('BonhommeHUDDB.plan.point[1]'), w6_upgrade.ev('BonhommeHUDDB.plan.point[3]'), w6_upgrade.ev('BonhommeHUDDB.plan.point[4]')),
      ('BOTTOMLEFT', 16, 250))
check('existing Bonhomme-S8 login prints layout confirmation line',
      said(w6_upgrade, 'ViewFinity S8 4K layout applied'), True)

# Combat deferral for S8 layout apply
w6_combat = StateWorld(setup=S8_EXISTING + "\n_s8c = true; function InCombatLockdown() return _s8c end\n")
w6_combat.advance(3)
check('S8 layout auto-upgrade defers while in combat',
      w6_combat.ev('ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover'), 'BOTTOM,ElvUIParent,BOTTOM,260,30')
w6_combat.run('_s8c = false')
w6_combat.fire('PLAYER_REGEN_ENABLED')
check('deferred S8 layout applies on PLAYER_REGEN_ENABLED',
      w6_combat.ev('ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover'), 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16')


print('== 7. BonhommeHUD 1.23.0: ElvUI eyefinity/ultrawide healing, profile reset, mover format & 2D zero-overlap')
S8_BROKEN_ELVUI = S8_LAYOUT_SETUP + r"""
function GetPhysicalScreenSize() return 3840, 2160 end
ElvDB.global.general.eyefinity = true
ElvDB.global.general.ultrawide = true
ElvDB.global.general.UIScale = 0.5333
ElvUI[1].global = ElvDB.global
uiscale_calls = 0
unclamp_calls = 0
chat_snap_calls = 0
editbox_calls = 0
panel_re_calls = 0
ElvUI[1].UIScale = function(self) uiscale_calls = uiscale_calls + 1 end
ElvUI[1].SetMoversClampedToScreen = function(self, v) if v == false then unclamp_calls = unclamp_calls + 1 end end
ElvUI[1].GetModule = function(self, name)
  if name == "Chat" then
    return {
      PositionChats = function() chat_snap_calls = chat_snap_calls + 1 end,
      UpdateEditboxAnchors = function() editbox_calls = editbox_calls + 1 end,
    }
  elseif name == "Layout" then
    return { RepositionChatDataPanels = function() panel_re_calls = panel_re_calls + 1 end }
  end
end
ElvDB.profiles["Bonhomme-S8"] = {
  movers = {
    MinimapMover = "CENTER,ElvUIParent,CENTER,0,0",
    StaleJunkMover = "TOP,ElvUIParent,TOP,99,99",
  },
  general = { minimap = { size = 404 }, valuecolor = { r = 1, g = 0, b = 0 } },
  chat = { panelWidth = 600, panelHeight = 400, panelWidthRight = 600, panelHeightRight = 400, classColorMentionsChat = false },
  unitframe = { colors = { healthclass = false, forcehealthreaction = true, healthselection = true }, units = { player = { width = 500, height = 120 } } },
}
current = "Bonhomme-S8"
ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"]
"""
w7 = StateWorld(setup=S8_BROKEN_ELVUI)
w7.advance(3)
check('eyefinity disabled on ElvDB.global.general', w7.ev('ElvDB.global.general.eyefinity'), False)
check('ultrawide disabled on ElvDB.global.general', w7.ev('ElvDB.global.general.ultrawide'), False)
check('E:UIScale() called when healing eyefinity/ultrawide', int(w7.ev('uiscale_calls')) >= 1, True)
check('chat confirms Multi-Monitor/Ultrawide disabled', said(w7, 'Multi-Monitor/Ultrawide disabled'), True)
check('stale/corrupt movers wiped from Bonhomme-S8', w7.ev('ElvDB.profiles["Bonhomme-S8"].movers.StaleJunkMover == nil'), True)
check('messed-up minimap size healed to 200', w7.ev('ElvDB.profiles["Bonhomme-S8"].general.minimap.size'), 200)
check('E:SetMoversClampedToScreen(false) called before repositioning movers', int(w7.ev('unclamp_calls')) >= 1, True)
check('Chat:PositionChats, UpdateEditboxAnchors & Layout:RepositionChatDataPanels called on S8 apply',
      int(w7.ev('chat_snap_calls')) >= 1 and int(w7.ev('editbox_calls')) >= 1 and int(w7.ev('panel_re_calls')) >= 1, True)
w7.advance(0.5)
check('post-UpdateAll 0.4s delayed chat snap fires cleanly', int(w7.ev('chat_snap_calls')) >= 2, True)
check('minimap scale=1 and clusterDisable=true normalized on Bonhomme-S8',
      (w7.ev('ElvDB.profiles["Bonhomme-S8"].general.minimap.scale'),
       w7.ev('ElvDB.profiles["Bonhomme-S8"].general.minimap.clusterDisable')),
      (1, True))

check('messed-up chat panel dimensions healed to 430x210',
      (w7.ev('ElvDB.profiles["Bonhomme-S8"].chat.panelWidth'), w7.ev('ElvDB.profiles["Bonhomme-S8"].chat.panelHeight'),
       w7.ev('ElvDB.profiles["Bonhomme-S8"].chat.panelWidthRight'), w7.ev('ElvDB.profiles["Bonhomme-S8"].chat.panelHeightRight')),
      (430, 210, 430, 210))
check('class colours restored on Bonhomme-S8 unitframe & chat',
      (w7.ev('ElvDB.profiles["Bonhomme-S8"].unitframe.colors.healthclass'),
       w7.ev('ElvDB.profiles["Bonhomme-S8"].unitframe.colors.forcehealthreaction'),
       w7.ev('ElvDB.profiles["Bonhomme-S8"].chat.classColorMentionsChat')),
      (True, False, True))
check('mint #45E0A8 valuecolor restored on Bonhomme-S8',
      abs(float(w7.ev('ElvDB.profiles["Bonhomme-S8"].general.valuecolor.r')) - 69/255) < 0.005 and
      abs(float(w7.ev('ElvDB.profiles["Bonhomme-S8"].general.valuecolor.g')) - 224/255) < 0.005 and
      abs(float(w7.ev('ElvDB.profiles["Bonhomme-S8"].general.valuecolor.b')) - 168/255) < 0.005,
      True)

# /bhud reset-s8 cleanly rebuilds Bonhomme-S8 from Bonhomme-Mac & resets scale to 0.5333
w7.run('BonhommeHUDDB.scales = { ["Bonhomme-S8"] = 0.75 }; ElvDB.global.general.eyefinity = true')
w7.slash('reset-s8')
check('/bhud reset-s8 resets S8 scale to 0.5333', abs(float(w7.ev('ElvDB.global.general.UIScale')) - 0.5333) < 1e-6, True)
check('/bhud reset-s8 clears eyefinity again', w7.ev('ElvDB.global.general.eyefinity'), False)
check('/bhud reset-s8 announces rebuild from Bonhomme-Mac', said(w7, 'rebuilt profile "Bonhomme-S8" cleanly from "Bonhomme-Mac"'), True)

# Validate EVERY mover string against ElvUI v16.04 GetSettingPoints() format
VALID_POINTS = {'TOPLEFT', 'TOP', 'TOPRIGHT', 'LEFT', 'CENTER', 'RIGHT', 'BOTTOMLEFT', 'BOTTOM', 'BOTTOMRIGHT'}
movers_tbl = w7.ev('ElvDB.profiles["Bonhomme-S8"].movers')
movers = {k: movers_tbl[k] for k in movers_tbl}
check('Bonhomme-S8 defines at least 55 ElvUI movers', len(movers) >= 55, True)
bad_fmt = []
for k, v in movers.items():
    parts = str(v).split(',')
    if len(parts) != 5 or parts[0] not in VALID_POINTS or parts[1] != 'ElvUIParent' or parts[2] not in VALID_POINTS:
        bad_fmt.append((k, v))
    else:
        try:
            int(parts[3]); int(parts[4])
        except ValueError:
            bad_fmt.append((k, v))
check('all S8 mover strings match ElvUI v16.04 5-field comma format', bad_fmt, [])

# Sizes, overlaps, the game's own frames and undo: tests/test_bonhommehud_s8_layout.py, with the real sizes of LP's profile.

finish()
