"""Mock-game test of BonhommeHUD 1.7.2 under Lua 5.1 (no game needed). Exit 1 when a check fails.
(Written for 1.2.0; the Mac's 1.7.0 passed it unchanged but for the version string and the first Mac scale.)
Old behaviour (CVars, macros, /bhud 1 and 2, combat refusal, revert) plus the 1.2.0 screen commands:
/bhud mac, desk, tv switch the profile, file the scale of the screen being left, put back the scale of the
screen being entered, reload only when the scale changes, and the scale left at logout is kept."""
import os
import sys
from lupa.lua51 import LuaRuntime

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = next(p for p in (os.path.join(HERE, 'BonhommeHUD', 'BonhommeHUD.lua'),
                         os.path.join(HERE, '..', 'addons', 'BonhommeHUD', 'BonhommeHUD.lua')) if os.path.isfile(p))
MOCK = r'''
cvars = { nameplateShowEnemies="0", nameplateShowFriendlyNpcs="0", nameplateShowEnemyTotems="0", nameplateShowClassColor="0", nameplateShowFriendlyClassColor="0",
  nameplateShowOnlyNameForFriendlyPlayerUnits="1", nameplateUseClassColorForFriendlyPlayerUnitNames="0", nameplateShowOffscreen="1", nameplateTargetRadialPosition="0",
  nameplateTopInset="0.1", nameplateBottomInset="0.1", nameplateSelectedScale="1", enableMouseoverCast="0", autoSelfCast="0", damageMeterEnabled="1", cooldownViewerEnabled="1",
  floatingCombatTextCombatDamage_v2="0", floatingCombatTextCombatHealing_v2="0", nameplateShowFriendlyPlayers="0",
  nameplateSimplifiedTypes="0", nameplateStackingTypes="0", nameplateFriendlyPlayerAuraDisplay="0" }
bits = {}
C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = tostring(v) end,
  GetCVarBitfield = function(n, i) return bits[n .. i] or false end, SetCVarBitfield = function(n, i, v) bits[n .. i] = v end }
C_Spell = { GetSpellInfo = function() return nil end }
C_Timer = { After = function(_, f) f() end }
Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return nil end }) end })
combat = false
function InCombatLockdown() return combat end
function UnitClass() return "Paladin", "PALADIN" end
function UnitName() return "Bonhomme", "Enthalpic" end
function UnitGUID() return "Player-0000-0000ABCD" end
function GetRealmName() return "Realm-1" end
screenW, screenH = 1920, 1080
function GetPhysicalScreenSize() return screenW, screenH end
macros, nmacros = {}, 0
MAX_ACCOUNT_MACROS, MAX_CHARACTER_MACROS = 120, 18
function GetMacroIndexByName(n) for i = 1, 138 do if macros[i] and macros[i][1] == n then return i end end return 0 end
function CreateMacro(n, icon, body, perCharacter) local i = perCharacter and 121 or 1; while macros[i] do i = i + 1 end macros[i] = { n, body }; nmacros = nmacros + 1; return i end
function GetMacroInfo(i) if not macros[i] then return nil end return macros[i][1], nil, macros[i][2] end
function EditMacro(i, n, icon, body) macros[i][2] = body end
function GetNumMacros() local a, c = 0, 0 for i = 1, 120 do if macros[i] then a = a + 1 end end for i = 121, 138 do if macros[i] then c = c + 1 end end return a, c end
clock = 100
function GetTime() return clock end
reloaded = 0
function ReloadUI() reloaded = reloaded + 1 end
printed = {}
function print(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end printed[#printed + 1] = table.concat(t, " ") end
SlashCmdList = {}
frames = {}
function CreateFrame() local f = { ev = {} } function f:RegisterEvent(e) self.ev[e] = true end function f:SetScript(_, fn) self.fn = fn end frames[#frames + 1] = f return f end
current = "Bonhomme-TV-Desk"
  ElvDB = { global = { general = { UIScale = 0.68 } },   -- indented: a mock, not a saved file
  profileKeys = { ["Bonhomme Enthalpic"] = "Bonhomme-TV-Desk", ["Bonhomme Entropic"] = "Bonhomme-HUD", ["Other"] = "Default" },
  profiles = { ["Bonhomme-HUD"] = {}, ["Bonhomme-HUD2"] = {}, ["Bonhomme-TV-Desk"] = {}, ["Bonhomme-TV-Couch"] = {}, ["Bonhomme-Merged"] = {} } }
ElvUI = { { data = { GetCurrentProfile = function() return current end, SetProfile = function(_, n) current = n end } } }
'''

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
lua.execute('local f = assert(loadstring(...)); f("BonhommeHUD")', open(ADDON, encoding='utf-8').read())
g = lua.globals()
fire = lua.eval('function(e, a) frames[1].fn(frames[1], e, a) end')
slash = lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')
scale = lambda: lua.eval('ElvDB.global.general.UIScale')
res = []


def check(name, got, want):
    ok = (abs(got - want) < 1e-9) if isinstance(want, float) and isinstance(got, (int, float)) else got == want
    res.append(ok)
    print('ok  ' if ok else 'FAIL', name, '' if ok else '(got %r, want %r)' % (got, want))


fire('ADDON_LOADED', 'BonhommeHUD'); fire('PLAYER_LOGIN'); fire('PLAYER_ENTERING_WORLD')
import re
# the version is written once, in the .toc: this check follows it instead of naming a number of its own
TOC_VERSION = re.search(r'^## Version: (\S+)$', open(os.path.join(os.path.dirname(ADDON), 'BonhommeHUD.toc'), encoding='utf-8').read(), re.M).group(1)
check('version filed: the one in the .toc', lua.eval('BonhommeHUDDB.version'), TOC_VERSION)
check('login on the desk TV: no screen hint on a 1080p screen', any('not the 1080p TV' in str(p) for p in lua.eval('printed').values()), False)
check('login: cooldown manager on (TV profile)', lua.eval('cvars.cooldownViewerEnabled'), '1')
check('login: mouseover cast on', lua.eval('cvars.enableMouseoverCast'), '1')

r0 = g.reloaded
slash('mac')
check('/bhud mac: profile', g.current, 'Bonhomme-HUD2')
check('/bhud mac: first Mac scale 0.72 (HUD2; 0.64 until 1.2.2)', scale(), 0.72)
check('/bhud mac: one reload for the new scale', g.reloaded - r0, 1)
check('/bhud mac: desk TV scale filed as you left it (0.68)', lua.eval('BonhommeHUDDB.scales["Bonhomme-TV-Desk"]'), 0.68)

lua.execute('ElvDB.global.general.UIScale = 0.66')   # you change the scale by hand on the Mac screen
r0 = g.reloaded
slash('desk')
check('/bhud desk: profile', g.current, 'Bonhomme-TV-Desk')
check('/bhud desk: scale back to 0.68', scale(), 0.68)
check('/bhud desk: Mac scale filed as you left it (0.66)', lua.eval('BonhommeHUDDB.scales["Bonhomme-HUD2"]'), 0.66)
check('/bhud desk: one reload', g.reloaded - r0, 1)

r0 = g.reloaded
slash('desk')
check('/bhud desk again: no reload when the scale already matches', g.reloaded - r0, 0)

r0 = g.reloaded
slash('external')
check('/bhud external = desk, no reload', (g.current, g.reloaded - r0), ('Bonhomme-TV-Desk', 0))

slash('laptop')
check('/bhud laptop = mac, your 0.66 comes back', (g.current, scale()), ('Bonhomme-HUD2', 0.66))

slash('tv')
check('/bhud tv: couch profile at its first scale 0.68', (g.current, scale()), ('Bonhomme-TV-Couch', 0.68))
lua.execute('ElvDB.global.general.UIScale = 0.75')   # bigger from the couch, set by hand
fire('PLAYER_LOGOUT')
check('logout files the couch scale you left (0.75)', lua.eval('BonhommeHUDDB.scales["Bonhomme-TV-Couch"]'), 0.75)
slash('desk'); slash('couch')
check('/bhud couch later: your 0.75 comes back', (g.current, scale()), ('Bonhomme-TV-Couch', 0.75))

r0 = g.reloaded
slash('1')
check('/bhud 1: first HUD, scale left as is (not a screen profile)', (g.current, scale(), g.reloaded - r0), ('Bonhomme-HUD', 0.75, 0))
# 1.19.0: ticked in the game's settings, the damage meter and the cooldown manager switched themselves off again every time. Through
# 1.18.0 this addon's own list of client settings put damageMeterEnabled and cooldownViewerEnabled at 0 on the first HUD and the Mac
# profile, at every login and every change of zone. The list now holds both at 1 on every HUD profile.
check('/bhud 1: the cooldown manager and the damage meter stay on (they were switched off here through 1.18.0)', (lua.eval('cvars.cooldownViewerEnabled'), lua.eval('cvars.damageMeterEnabled')), ('1', '1'))
lua.execute('cvars.cooldownViewerEnabled, cvars.damageMeterEnabled = "0", "0"')
fire('ZONE_CHANGED_NEW_AREA')
check('a change of zone on the first HUD: both are put on, where through 1.18.0 it unticked what he had ticked back', (lua.eval('cvars.cooldownViewerEnabled'), lua.eval('cvars.damageMeterEnabled')), ('1', '1'))
slash('2')
check('/bhud 2 = mac: HUD2 with your Mac scale 0.66', (g.current, scale()), ('Bonhomme-HUD2', 0.66))

lua.execute('combat = true')
slash('desk')
check('in combat: /bhud desk does not switch yet', (g.current, scale()), ('Bonhomme-HUD2', 0.66))
check('in combat: /bhud desk says it is queued', any('as soon as the fight ends' in str(p) for p in lua.eval('printed').values()), True)
lua.execute('combat = false')
r0 = g.reloaded
fire('PLAYER_REGEN_ENABLED')
check('P-B1 fight over: queued /bhud desk runs (profile, scale, one reload)', (g.current, scale(), g.reloaded - r0), ('Bonhomme-TV-Desk', 0.68, 1))
r0 = g.reloaded
fire('PLAYER_REGEN_ENABLED')
check('P-B1 NEGATIVE the queue is emptied: next fight end does nothing', g.reloaded - r0, 0)
slash('mac')
check('back on the Mac screen for the following checks', (g.current, scale()), ('Bonhomme-HUD2', 0.66))

# P-B4 friendly player plates
slash('friendly off')
check('P-B4 /bhud friendly off: CVar 0 now', lua.eval('cvars.nameplateShowFriendlyPlayers'), '0')
fire('ZONE_CHANGED_NEW_AREA')
check('P-B4 a zone change keeps it off (no longer forced back on)', lua.eval('cvars.nameplateShowFriendlyPlayers'), '0')
slash('friendly on')
check('P-B4 /bhud friendly on: back to 1', lua.eval('cvars.nameplateShowFriendlyPlayers'), '1')
check('P-B4 the choice is saved per account', lua.eval('BonhommeHUDDB.friendlyPlates'), True)

# P-B3 help and unknown words
lua.execute('printed = {}')
slash('help')
out = ' '.join(str(p) for p in lua.eval('printed').values())
check('P-B3 /bhud help lists /bhud desk and /bhud revert', ('/bhud desk' in out and '/bhud revert' in out), True)
lua.execute('printed = {}')
cur0 = g.current
slash('banana')
out = ' '.join(str(p) for p in lua.eval('printed').values())
check('P-B3 unknown word names itself and prints help', ('unknown command "banana"' in out and '/bhud mac' in out), True)
check('P-B3 NEGATIVE unknown word changed nothing', g.current, cur0)

lua.execute('ElvDB.global.general.UIScale = 99')    # a broken value is never filed
slash('desk')
check('a scale outside 0.3..1.5 is not filed', lua.eval('BonhommeHUDDB.scales["Bonhomme-HUD2"]'), 0.66)

# hint: desk profile on a non-1080 screen
lua2 = LuaRuntime(unpack_returned_tuples=True)
lua2.execute(MOCK.replace('screenW, screenH = 1920, 1080', 'screenW, screenH = 3024, 1964'))
lua2.execute('local f = assert(loadstring(...)); f("BonhommeHUD")', open(ADDON, encoding='utf-8').read())
f2 = lua2.eval('function(e, a) frames[1].fn(frames[1], e, a) end')
f2('ADDON_LOADED', 'BonhommeHUD'); f2('PLAYER_LOGIN'); f2('PLAYER_ENTERING_WORLD'); f2('PLAYER_ENTERING_WORLD')
hints = [str(p) for p in lua2.eval('printed').values() if 'not the 1080p TV' in str(p)]
check('desk profile on the Mac screen: one hint, once per login', len(hints), 1)

r0 = g.reloaded
slash('revert')
check('P-B2 first /bhud revert only explains (no reload, profile kept)', (g.reloaded - r0, lua.eval('ElvDB.profileKeys["Bonhomme Enthalpic"]') != 'Bonhomme-Merged'), (0, True))
lua.execute('clock = clock + 30')
slash('revert')
check('P-B2 NEGATIVE a second revert after the 15 s window only explains again', g.reloaded - r0, 0)
slash('status')
slash('revert')
check('P-B2 NEGATIVE another command in between disarms it', g.reloaded - r0, 0)
lua.execute('clock = clock + 5')
slash('revert')
check('P-B2 revert twice within 15 s runs it and reloads once', g.reloaded - r0, 1)
check('revert: Enthalpic back on Bonhomme-Merged', lua.eval('ElvDB.profileKeys["Bonhomme Enthalpic"]'), 'Bonhomme-Merged')
check('revert: other key untouched', lua.eval('ElvDB.profileKeys["Other"]'), 'Default')
check('revert: mouseover cast restored', lua.eval('cvars.enableMouseoverCast'), '0')

print('%d checks, %d failed' % (len(res), res.count(False)))
sys.exit(0 if all(res) else 1)
