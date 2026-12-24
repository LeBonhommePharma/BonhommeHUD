"""Shared mock game for the BonhommeHUD tests under Lua 5.1 (lupa): the Lua mock of the client, a World (one game
session with the addon loaded and the login events fired) and a check() that counts results. No game needed."""
import locale
import math
import os
import sys
from lupa.lua51 import LuaRuntime

# Lua's string.lower and its %a, %s, %w go by the C library's character type rules. On macOS a UTF-8 locale gives bytes
# 0x80 to 0xFF letter and space rules of their own, so lower() broke the accented text the sweep types ("can't decode
# bytes in position 44-45"). The plain C rules, set here, are what every other system's run already used.
locale.setlocale(locale.LC_CTYPE, 'C')

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = next(p for p in (os.path.join(HERE, 'BonhommeHUD', 'BonhommeHUD.lua'),
                         os.path.join(HERE, '..', 'addons', 'BonhommeHUD', 'BonhommeHUD.lua')) if os.path.isfile(p))
SOURCE = open(ADDON, encoding='utf-8').read()

MOCK = r'''
cvars = { nameplateShowEnemies="0", nameplateShowFriendlyNpcs="0", nameplateShowEnemyTotems="0", nameplateShowClassColor="0", nameplateShowFriendlyClassColor="0",
  nameplateShowOnlyNameForFriendlyPlayerUnits="1", nameplateUseClassColorForFriendlyPlayerUnitNames="0", nameplateShowOffscreen="1", nameplateTargetRadialPosition="0",
  nameplateTopInset="0.1", nameplateBottomInset="0.1", nameplateSelectedScale="1", enableMouseoverCast="0", autoSelfCast="0", damageMeterEnabled="1", cooldownViewerEnabled="1",
  floatingCombatTextCombatDamage_v2="0", floatingCombatTextCombatHealing_v2="0", nameplateShowFriendlyPlayers="0",
  nameplateSimplifiedTypes="0", nameplateStackingTypes="0", nameplateFriendlyPlayerAuraDisplay="0" }
bits = {}
C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = tostring(v) end,
  GetCVarBitfield = function(n, i) return bits[n .. i] or false end, SetCVarBitfield = function(n, i, v) bits[n .. i] = v end }
function GetCVar(n) return cvars[n] end
C_Spell = { GetSpellInfo = function() return nil end }
Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return nil end }) end })

-- a clock and timers that run only when the test moves time on
clock, timers = 100, {}
function GetTime() return clock end
C_Timer = { After = function(t, f) timers[#timers + 1] = { at = clock + t, f = f, n = #timers } end }
function advance(dt)
  local stop = clock + dt
  for _ = 1, 10000 do
    local best
    for i, t in ipairs(timers) do if t.at <= stop and (not best or t.at < timers[best].at) then best = i end end
    if not best then break end
    local t = table.remove(timers, best)
    clock = math.max(clock, t.at)
    t.f()
  end
  clock = stop
end

combat = false
function InCombatLockdown() return combat end
units = { player = { exists = true, visible = true, class = "PRIEST" } }
function UnitExists(u) return units[u] and units[u].exists or false end
function UnitIsVisible(u) return units[u] and units[u].visible or false end
function UnitClass(u) local x = units[u] if not x then return nil end return "Class", x.class end
function UnitName() return "Bonhomme", "Entropic" end
function UnitGUID() return "Player-0000-0000ABCD" end
function UnitHealth() return 100 end
function UnitHealthMax() return 100 end
function GetRealmName() return "Realm-1" end
function GetPhysicalScreenSize() return 3024, 1964 end
macros = {}
MAX_ACCOUNT_MACROS, MAX_CHARACTER_MACROS = 120, 18
function GetMacroIndexByName(n) for i = 1, 138 do if macros[i] and macros[i][1] == n then return i end end return 0 end
function CreateMacro(n, icon, body, perCharacter) local i = perCharacter and 121 or 1; while macros[i] do i = i + 1 end macros[i] = { n, body }; return i end
function GetMacroInfo(i) if not macros[i] then return nil end return macros[i][1], nil, macros[i][2] end
function EditMacro(i, n, icon, body) macros[i][2] = body end
function GetNumMacros() local a, c = 0, 0 for i = 1, 120 do if macros[i] then a = a + 1 end end for i = 121, 138 do if macros[i] then c = c + 1 end end return a, c end
reloaded = 0
function ReloadUI() reloaded = reloaded + 1 end
printed = {}
function print(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end printed[#printed + 1] = table.concat(t, " ") end
SlashCmdList = {}
CLASS_ICON_TCOORDS = { PRIEST = { 0.5, 0.75, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 } }

-- frames: the calls the addon makes are recorded on the object; any other Set/Get/Is/... call is a quiet no-op
frames, created = {}, {}
createdInCombat = 0
refuseUnit = {}            -- unit -> true: the model refuses SetUnit for it
local M = {}
-- 1.9.2: like the client (12.0.0 rules), the combat log events are forbidden to addons: an attempt is recorded in
-- forbidden (the client fires ADDON_ACTION_FORBIDDEN and shows the "blocked from an action" popup) and nothing registers
forbidden = {}
local FORBIDDEN_EVENTS = { COMBAT_LOG_EVENT_UNFILTERED = true, COMBAT_LOG_EVENT = true }
function M:RegisterEvent(e) if FORBIDDEN_EVENTS[e] then forbidden[#forbidden + 1] = e return end self.ev[e] = true if self.unitEv then self.unitEv[e] = nil end end
-- 1.16.0: like the client, an event registered for units reaches the frame only when its first argument is one of them
function M:RegisterUnitEvent(e, ...)
  if FORBIDDEN_EVENTS[e] then forbidden[#forbidden + 1] = e return end
  self.ev[e] = true
  self.unitEv = self.unitEv or {}
  self.unitEv[e] = {}
  for i = 1, select("#", ...) do local u = select(i, ...) if u then self.unitEv[e][u] = true end end
end
function M:IsEventRegistered(e) return self.ev[e] == true end
function M:UnregisterEvent(e) self.ev[e] = nil if self.unitEv then self.unitEv[e] = nil end end
function M:UnregisterAllEvents() self.ev = {} self.unitEv = nil end
function M:SetScript(k, fn) self.scripts[k] = fn end
function M:GetScript(k) return self.scripts[k] end
function M:SetPoint(...) self.points[#self.points + 1] = { ... } if combat then self.movedInCombat = (self.movedInCombat or 0) + 1 end end
function M:ClearAllPoints() self.points = {} end
function M:SetWidth(w) self.w = w end
function M:GetWidth() return self.w end
function M:SetHeight(h) self.h = h end
function M:GetHeight() return self.h end
function M:SetSize(w, h) self.w, self.h = w, h end
function M:Show() self.shown = true end
function M:Hide() self.shown = false end
function M:IsShown() return self.shown end
function M:SetAlpha(a) self.alpha = a end
function M:GetAlpha() return self.alpha end
function M:EnableMouse(b) self.mouse = b end
function M:SetFrameLevel(n) self.level = n end
function M:GetFrameLevel() return self.level end
function M:SetBackdrop(t) self.backdrop = t end
function M:SetBackdropColor(...) self.backdropColor = { ... } end
function M:SetBackdropBorderColor(...) self.borderColor = { ... } end
function M:GetCenter() return self.cx, self.cy end
function M:GetEffectiveScale() return self.scale end
function M:SetTexture(t) self.texture = t end
function M:SetTexCoord(...) self.coords = { ... } end
function M:CreateTexture() local t = NewObject("Texture", nil, self) return t end
function M:CreateFontString() local t = NewObject("FontString", nil, self) return t end
-- PlayerModel
function M:SetUnit(u) if refuseUnit[u] then error("model refused") end self.unit = u self.sets = (self.sets or 0) + 1 end
function M:SetModel(m) if noQuestionModel then error("no such model") end self.modelFile = m end
function M:SetFacing(a) self.facing = a self.facings = (self.facings or 0) + 1 end
function M:SetRotation(a) self.rotation = a self.rotations = (self.rotations or 0) + 1 end
function M:SetPortraitZoom(z) self.zoom = z end
function M:SetCamera(i) self.camera = i end
function M:SetDesaturation(d) self.desat = d end
function M:SetDesaturated(b) self.desaturated = b end
function M:SetViewTranslation(x, y) self.viewX, self.viewY = x, y end
function M:SetPosition(x, y, z) self.position = { x, y, z } end
function M:GetLeft() if self.cx then return self.cx - self.w / 2 end end
function M:GetRight() if self.cx then return self.cx + self.w / 2 end end
function M:SetCamDistanceScale(s) self.cam = s end
function M:SetModelAlpha(a) self.modelAlpha = a end
function M:SetIgnoreParentAlpha(b) self.ignoreParentAlpha = b end
local noop = function() end
local mt = { __index = function(_, k)
  if M[k] then return M[k] end
  if type(k) == "string" and (k:find("^Set") or k:find("^Get") or k:find("^Is") or k:find("^Enable") or k:find("^Register")
    or k:find("^Unregister") or k:find("^Clear") or k:find("^Stop") or k:find("^Start") or k:find("^Raise") or k:find("^Lower")) then return noop end
  return nil
end }
function NewObject(kind, name, parent)
  local f = setmetatable({ kind = kind, name = name, parent = parent, ev = {}, scripts = {}, points = {}, shown = true, alpha = 1, level = 1, scale = 1, w = 0, h = 0 }, mt)
  created[#created + 1] = f
  if combat and parent and parent.unitFrame then createdInCombat = createdInCombat + 1 end
  return f
end
function CreateFrame(kind, name, parent)
  local f = NewObject(kind, name, parent)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
function hooksecurefunc(t, name, hook)
  local orig = t[name]
  assert(type(orig) == "function", "hooksecurefunc: no function " .. tostring(name))
  rawset(t, name, function(...) local r = { orig(...) } hook(...) return unpack(r) end)
end
delivered = 0                 -- how many handlers every fire() so far has woken
function fire(event, ...)
  for i = 1, #frames do
    local f = frames[i]
    local only = f.unitEv and f.unitEv[event]
    if f.ev[event] and f.scripts.OnEvent and (not only or only[(...)]) then delivered = delivered + 1 f.scripts.OnEvent(f, event, ...) end
  end
end

UIParent = NewObject("Frame", "UIParent")
UIParent.w, UIParent.h, UIParent.scale = 1920, 1080, 1

-- the four ElvUI unit frames the portrait knows, each 220 x 44 with a health bar 200 wide and 30 high
function UnitFrame(name, cx)
  local f = NewObject("Button", name)
  f.unitFrame, f.cx, f.cy, f.level = true, cx, 300, 4
  f.w, f.h = 220, 44          -- a unit frame: 220 wide, 44 high (health bar 200 x 30 inside it)
  f.Health = NewObject("StatusBar", nil, f)
  f.Health.w, f.Health.h, f.Health.level = 200, 30, 5
  _G[name] = f
  return f
end
UnitFrame("ElvUF_Player", 480)          -- left quarter of the screen
UnitFrame("ElvUF_Target", 1440)         -- right quarter
UnitFrame("ElvUF_Focus", 1056)          -- a little right of the middle
UnitFrame("ElvUF_TargetTarget", 960)    -- dead centre

current = "Bonhomme-Mac"
  ElvDB = { global = { general = { UIScale = 0.6 } },   -- indented: a mock, not a saved file
  profileKeys = { ["Bonhomme Entropic"] = "Bonhomme-Mac" },
  profiles = { ["Bonhomme-HUD"] = {}, ["Bonhomme-HUD2"] = {}, ["Bonhomme-Mac"] = {}, ["Bonhomme-Mac-PvP"] = {},
    ["Bonhomme-TV-Desk"] = {}, ["Bonhomme-TV-Couch"] = {}, ["Bonhomme-Merged"] = {} } }
updateAll, updateFrames = 0, 0
do
  local E = { data = { GetCurrentProfile = function() return current end } }
  E.UnitFrames = { Update_AllFrames = function() updateFrames = updateFrames + 1 end }
  -- like ElvUI: a profile change calls E:UpdateAll, which redraws the unit frames 0.22 s later
  function E:UpdateAll() updateAll = updateAll + 1 C_Timer.After(0.22, function() E.UnitFrames:Update_AllFrames() end) end
  function E:ToggleMoveMode() end
  function E.data:SetProfile(n) current = n if not bareElvUI then E:UpdateAll() end end
  ElvUI = { E }
end
-- the saved table as a returning player has it: the one-time Mac trim already done
  BonhommeHUDDB = { trimmed = true }   -- indented: a mock, not a saved file

function box(unitFrameName)       -- the overlay box the addon parented to this unit frame, if any
  local uf = _G[unitFrameName]
  for i = 1, #created do local f = created[i] if f.parent == uf and f.kind == "Frame" then return f end end
end
function model(unitFrameName)
  local b = box(unitFrameName)
  if not b then return nil end
  for i = 1, #created do local f = created[i] if f.parent == b and f.kind == "PlayerModel" then return f end end
end
function icon(unitFrameName)
  local b = box(unitFrameName)
  if not b then return nil end
  for i = 1, #created do local f = created[i] if f.parent == b and f.kind == "Texture" then return f end end
end
function said(text) for i = 1, #printed do if string.find(printed[i], text, 1, true) then return true end end return false end
'''

res = []


def check(name, got, want):
    if isinstance(want, float) and isinstance(got, (int, float)):
        ok = abs(got - want) < 1e-6
    else:
        ok = got == want
    res.append(ok)
    print('ok  ' if ok else 'FAIL', name, '' if ok else '(got %r, want %r)' % (got, want))


class World:
    """One game session: the mock, the addon loaded, and the login events fired."""

    def __init__(self, setup='', source=SOURCE, login=True):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        if setup:
            self.lua.execute(setup)
        self.globals_before = set(self.lua.eval('(function() local t = {} for k in pairs(_G) do t[#t + 1] = tostring(k) end return table.concat(t, "\\n") end)()').split('\n'))
        self.lua.execute('local f = assert(loadstring(...)); f("BonhommeHUD")', source)
        if login:
            self.login()

    def login(self):
        self.fire('ADDON_LOADED', 'BonhommeHUD')
        self.fire('PLAYER_LOGIN')
        self.fire('PLAYER_ENTERING_WORLD')
        self.advance(10)

    def fire(self, event, *args):
        self.lua.globals().fire(event, *args)

    def advance(self, seconds):
        self.lua.globals().advance(seconds)

    def slash(self, text):
        self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(text)

    def ev(self, expr):
        return self.lua.eval(expr)

    def run(self, code):
        self.lua.execute(code)

    def said(self, text):
        return bool(self.lua.globals().said(text))

    def clear(self):
        self.lua.execute('printed = {}')

    def new_globals(self):
        now = set(self.ev('(function() local t = {} for k in pairs(_G) do t[#t + 1] = tostring(k) end return table.concat(t, "\\n") end)()').split('\n'))
        return sorted(now - self.globals_before)




def finish():
    print('%d checks, %d failed' % (len(res), res.count(False)))
    sys.exit(0 if all(res) else 1)
