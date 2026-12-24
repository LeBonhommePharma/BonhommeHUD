"""The mock ViewFinity S8 for the layout and fail-safe tests: LP's exported profile as Bonhomme-Mac, a 4K screen, the
game's own frames with Edit Mode's wrapped SetPoint, and Polestar with its own way of pinning its window."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld, lua_literal  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
HUD2 = open(os.path.join(ROOT, 'elvui', 'Bonhomme-HUD2.lua'), encoding='utf-8').read().strip().rstrip(',')

SETUP = r'''
local text = %s
local function dup(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = dup(v) end return o end
DUP = dup
function GetPhysicalScreenSize() return 3840, 2160 end
UIParent = UIParent or CreateFrame("Frame", "UIParent")
UIParent.GetWidth = function() return 2560 end
UIParent.GetHeight = function() return 1440 end
UIParent.GetName = function() return "UIParent" end
ElvDB.profiles["Bonhomme-Mac"] = assert(loadstring("return {" .. text .. "}"))()["Bonhomme-HUD2"]
ElvDB.profiles["Bonhomme-Mac"].movers.MinimapMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-4,49"
ElvDB.profiles["Bonhomme-HUD2"] = dup(ElvDB.profiles["Bonhomme-Mac"])
ElvDB.profiles["Bonhomme-TV-Desk"] = { movers = { A = "1" } }
ElvDB.global = { general = { UIScale = 0.5333 } }
current = "Bonhomme-Mac"
local E = ElvUI[1]
E.global = ElvDB.global
E.db = ElvDB.profiles[current]
E.data.GetCurrentProfile = function() return current end
E.data.SetProfile = function(_, name) current = name ElvDB.profiles[name] = ElvDB.profiles[name] or {} E.db = ElvDB.profiles[name] end
E.data.CopyProfile = function(_, src)
  if not ElvDB.profiles[src] then error("no profile " .. src) end
  local t = ElvDB.profiles[current]
  for k in pairs(t) do t[k] = nil end
  for k, v in pairs(dup(ElvDB.profiles[src])) do t[k] = v end
end
E.SetMoversPositions = function() end
E.UpdateAll = function() end
E.UIScale = function() end

function hooksecurefunc(a, b, c)
  local t, k, post = a, b, c
  if type(a) == "string" then t, k, post = _G, a, b end
  local orig = t[k]
  t[k] = function(...) local r = orig(...) post(...) return r end
end

-- a frame that keeps every anchor; editMode = the frame is one of Edit Mode's, whose SetPoint is wrapped
dirty = 0
function Native(name, editMode, points)
  local f = { points = points, scale = 1 }
  function f:GetName() return name end
  function f:GetNumPoints() return #self.points end
  function f:GetPoint(i) local p = self.points[i or 1] if p then return p[1], _G[p[2]] or UIParent, p[3], p[4], p[5] end end
  function f:GetScale() return self.scale end
  function f:SetScale(s) self.scale = s end
  function f:ClearAllPoints() self.points = {} end
  function f:SetPoint(p, rel, rp, x, y)          -- as in the game: an anchor of the same name is replaced
    local i = #self.points + 1
    for j, q in ipairs(self.points) do if q[1] == p then i = j end end
    self.points[i] = { p, rel and rel.GetName and rel:GetName() or "UIParent", rp or p, x or 0, y or 0 }
  end
  if editMode then
    f.ClearAllPointsBase, f.SetPointBase = f.ClearAllPoints, f.SetPoint
    f.ClearAllPoints = function(s) dirty = dirty + 1 s:ClearAllPointsBase() end
    f.SetPoint = function(s, ...) dirty = dirty + 1 s:SetPointBase(...) end
    f.SetScaleBase = f.SetScale
    f.SetScale = function(s, v) dirty = dirty + 1 s:SetScaleBase(v) end
  end
  _G[name] = f
  return f
end
-- 1.30.0: the camera. The game gives the zoom you set (39 yards is the usual furthest), never how close a wall pushes it
zoom, indoors = 39, false
function GetCameraZoom() return zoom end
function IsIndoors() return indoors end
-- your own bar on the screen: how far its top is under the middle, and its scale, both to a tenth
function Own() local f = PersonalResourceDisplayFrame local p = f.points[1] return ("%%s %%s %%.1f %%.2f"):format(p[1], p[3], p[5] * f.scale, f.scale) end
function At(name) local o = {} for i, p in ipairs(_G[name].points) do o[i] = table.concat({ p[1], p[2], p[3], tostring(p[4]), tostring(p[5]) }, " ") end return table.concat(o, "; ") end
function EditModeLoads()                       -- what the game does at login and when a layout loads: "dG", made on the Mac
  PersonalResourceDisplayFrame.points = { { "BOTTOM", "UIParent", "BOTTOM", -410, 380 } }
  DamageMeter.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 280, -40 } }
  ObjectiveTrackerFrame.points = { { "TOPRIGHT", "UIParent", "TOPRIGHT", -110, -275 } }
end
Native("PersonalResourceDisplayFrame", true, {})
PersonalResourceDisplayFrame.GetHeight = function() return 34 end
Native("DamageMeter", true, {})
Native("ObjectiveTrackerFrame", true, {})
trackerDefault = false
ObjectiveTrackerFrame.IsInDefaultPosition = function() return trackerDefault end
Column = Native("RightColumn", false, { { "TOPRIGHT", "UIParent", "TOPRIGHT", -5, -260 } })
ObjectiveTrackerFrame.GetParent = function() return trackerDefault and Column or UIParent end
function ManageFramePositions() Column.points = { { "TOPRIGHT", "UIParent", "TOPRIGHT", -5, -260 } } end
Native("DamageMeterSessionWindow1", false, { { "TOPLEFT", "DamageMeter", "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", "DamageMeter", "BOTTOMRIGHT", 0, 0 } })
Native("DamageMeterSessionWindow2", false, { { "TOPLEFT", "UIParent", "TOPLEFT", 700, -300 } })
DamageMeterSessionWindow2.IsUserPlaced = function() return true end
DamageMeter.ForEachSessionWindow = function(_, fn) fn(DamageMeterSessionWindow1) fn(DamageMeterSessionWindow2) end
DamageMeter.SetupSessionWindow = function() end
EditModeManagerFrame = { UpdateLayoutInfo = function() EditModeLoads() end, ExitEditMode = function() end }
EditModeLoads()

-- Polestar pins its window from ui.pos at every zone change, whatever anyone did to the frame (its ApplyPosition)
ps = { ["ui.pos"] = nil, ["ui.scale"] = 0.85, ["ui.width"] = 260 }
Polestar = { Get = function(k) return ps[k] end, Set = function(k, v) ps[k] = v PolestarZone() end }
Native("PolestarGuideFrame", false, {})
PolestarGuideFrame.scale = 0.85
function PolestarZone()
  local p = ps["ui.pos"]
  if type(p) == "table" then PolestarGuideFrame.points = { { ps["ui.growUp"] and "BOTTOMLEFT" or "TOPLEFT", "UIParent", "BOTTOMLEFT", p[1], p[2] } }
  else PolestarGuideFrame.points = { { "TOPRIGHT", "UIParent", "TOPRIGHT", -64, -240 } } end
end
PolestarZone()
''' % lua_literal(HUD2)

P = 'ElvDB.profiles["Bonhomme-S8"]'


# 1.26.0: a login on this screen puts the layout on by itself. The tests of the commands start from a character that chose to
# stay on the Mac's layout here, so that the command is what changes things; test_bonhommehud_s8_login.py has the login
STAYS = '\nif BonhommeHUDDB == nil then BonhommeHUDDB = {} end if type(BonhommeHUDDB) == "table" and BonhommeHUDDB.s8Stay == nil then BonhommeHUDDB.s8Stay = { ["Bonhomme Enthalpic"] = true } end'


def world(extra='', saved='', stays=True):
    return StateWorld(setup=SETUP + extra, saved=saved + (STAYS if stays else ''))


def s8(extra=''):
    w = world(extra)
    w.slash('s8')
    w.advance(1)
    return w


def said(w, text):
    return any(text in str(x) for x in w.ev('printed').values())


def mover(w, name):
    return w.ev('%s.movers[%r]' % (P, name))


def dumped(w, expr):
    w.run('''function DUMP(t) if type(t) ~= "table" then return tostring(t) end local k = {} for x in pairs(t) do k[#k + 1] = x end
      table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local o = {} for _, x in ipairs(k) do o[#o + 1] = tostring(x) .. "=" .. DUMP(t[x]) end return "{" .. table.concat(o, ",") .. "}" end''')
    return w.ev('DUMP(%s)' % expr)
