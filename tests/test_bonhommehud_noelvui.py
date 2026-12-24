"""BonhommeHUD 1.20.0: the 31 client settings (CVars), the 3 bit settings and the 11 class macros need no ElvUI.

What needs nothing from ElvUI goes on working should ElvUI be dropped one day. Through 1.19.0 they applied only
while an ElvUI HUD profile was in use (Active() in BonhommeHUD.lua read `db.enabled and IsHud(profile)`).

What it proves, in the mock game (BonhommeHUD.lua alone, then the whole .toc for /bhud all and /bhud check):
  1. ElvUI on, a HUD profile: everything the addon writes (client settings, bit settings, macros, the values it keeps
     for /bhud revert, the macro and refusal lists, the chat) is the same as with the 1.19.0 rule, on all six HUD
     profiles and all three classes, at login and after a change of zone;
  2. ElvUI on, another profile ("Bonhomme-Merged", "Default"): all of them applied (the 1.19.0 rule applied none);
  3. ElvUI not loaded: all of them applied, the 11 macros across the three classes, and the bit settings;
  4. ElvUI loaded but its profile not readable (no data, or a call that throws): the common values applied, not
     nothing for good, and a HUD profile's own value (PROFILE_CVARS, made to differ here) goes on once it reads;
  5. combat lockdown: nothing written and no macro made in a fight, all of it when the fight ends;
  6. saved values behave as before: a value remembered earlier is kept, not replaced; /bhud revert without ElvUI puts
     back every setting, writes no ElvUI table, reloads nothing, and nothing comes back by itself afterwards;
     /bhud apply turns it on again; /bhud friendly off holds without ElvUI;
  7. what the addon says: /bhud status, /bhud apply, /bhud all and /bhud check name the three cases;
  8. 1.37.2: how far away nameplates show is the game's own distance, whatever that is: for who comes new, for who still has
     the 41 of 1.37.1 and before, for who has more, on every character, with /bhud revert, and where the game does not say.
Mock game under Lua 5.1, no game needed. Exit 1 when a check fails."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import World, SOURCE, check, finish  # noqa: E402
from state_mock import StateWorld  # noqa: E402

# ---- the lists, read from the addon itself so the test follows them ------------------------------------------------
cv_block = SOURCE.split('local CVARS = {', 1)[1].split('\n}\n', 1)[0]
CVARS = re.findall(r'^\s*\{ "(\w+)", "([^"]*)", "[AC]" \},', cv_block, re.M)
# those that get the game's own value: here the ones of the client's own list of settings (1.60.1.71139)
GAME_OWN = {'nameplateMaxDistance': '45.000000'}
OWN = re.findall(r'^\s*\{ "(\w+)", false, "[AC]", "[^"]*" \},', cv_block, re.M)
CVARS += [(n, GAME_OWN[n]) for n in OWN]
bit_block = SOURCE.split('local BITS = {', 1)[1].split('\n}\n', 1)[0]
BITNAMES = re.findall(r'^\s*\{ "(\w+)", \{', bit_block, re.M)
mac_block = SOURCE.split('local MACROS = {', 1)[1].split('\n}\n', 1)[0]
MACROS = {}
for cls, body in re.findall(r'^\t(\w+) = \{(.*?)^\t\},', mac_block, re.M | re.S):
    MACROS[cls] = re.findall(r'^\t\t\{ "(\w+)", function', body, re.M)
check('the lists as LP knows them: 31 client settings, 3 bit settings, 11 class macros',
      (len(CVARS), len(BITNAMES), sum(len(v) for v in MACROS.values())), (31, 3, 11))

# ---- the 1.19.0 rule, put back into today's file, to compare against ------------------------------------------------
NEW_ACTIVE = '''local function Active()
	return (db and db.enabled) and true or false
end'''
OLD_ACTIVE = '''local function Active()
	return db and db.enabled and IsHud((ElvProfile()))
end'''
check('the new rule is in the file once (so the 1.19.0 rule can be swapped in for the comparison)', SOURCE.count(NEW_ACTIVE), 1)
OLD_SOURCE = SOURCE.replace(NEW_ACTIVE, OLD_ACTIVE)

# every client setting the addon knows, at a value it does not want; the bit settings unset (read as false)
ALL_CVARS = 'for _, n in ipairs({%s}) do cvars[n] = "x" end\n' % ', '.join('"%s"' % n for n, _ in CVARS)
ALL_CVARS += 'game = {%s} C_CVar.GetCVarDefault = function(n) return game[n] end for n in pairs(game) do cvars[n] = "20" end\n' % ', '.join('%s = "%s"' % x for x in GAME_OWN.items())
NO_ELVUI = 'ElvUI = nil ElvDB = nil\n'
# a CreateMacro or EditMacro in a fight is counted, as the client would refuse it
COUNT_COMBAT = r'''
macroCallsInCombat = 0
do local cm, em = CreateMacro, EditMacro
  CreateMacro = function(...) if combat then macroCallsInCombat = macroCallsInCombat + 1 end return cm(...) end
  EditMacro = function(...) if combat then macroCallsInCombat = macroCallsInCombat + 1 end return em(...) end
end
'''
SNAPSHOT = r'''(function()
  local function dump(t, seen)
    if type(t) ~= "table" then return tostring(t) end
    local keys = {} for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = {} for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. dump(t[k]) end
    return "{" .. table.concat(out, ",") .. "}"
  end
  local db = BonhommeHUDDB
  return dump({ cvars = cvars, bits = bits, macros = macros, prev = db.prev, made = db.macros, taken = db.taken, failed = db.failed,
    missing = db.missing, noted = db.noted, enabled = db.enabled, printed = printed })
end)()'''


def world(setup, source=SOURCE, cls='PRIEST'):
    return World(setup='units.player.class = "%s"\n' % cls + ALL_CVARS + COUNT_COMBAT + setup, source=source)


def macro_names(w):
    return sorted(str(v[1]) for v in w.ev('macros').values())


def wanted_cvars(w, friendly=True):
    """the names whose value is not what the addon wants"""
    off = []
    for name, want in CVARS:
        if name == 'nameplateShowFriendlyPlayers' and not friendly:
            want = '0'
        if w.ev('cvars["%s"]' % name) != want:
            off.append(name)
    return off


def bits_set(w):
    return int(w.ev('(function() local n = 0 for _ in pairs(bits) do n = n + 1 end return n end)()'))


def said(w, text):
    return any(text in str(x) for x in w.ev('printed').values())


# ---- 1. ElvUI on, a HUD profile: the same as 1.19.0 ------------------------------------------------------------------
print('== 1. ElvUI on, a HUD profile: everything written is what 1.19.0 wrote')
HUDS = ('Bonhomme-HUD', 'Bonhomme-HUD2', 'Bonhomme-Mac', 'Bonhomme-Mac-PvP', 'Bonhomme-TV-Desk', 'Bonhomme-TV-Couch')
same, cases = 0, 0
for prof in HUDS:
    for cls in ('PRIEST', 'PALADIN', 'SHAMAN'):
        snaps = []
        for src in (OLD_SOURCE, SOURCE):
            w = world('current = "%s"\n' % prof, source=src, cls=cls)
            w.fire('ZONE_CHANGED_NEW_AREA')
            w.fire('SPELLS_CHANGED')
            w.advance(3)
            w.slash('friendly off')
            w.run('combat = true')
            w.fire('PLAYER_UPDATE_RESTING')
            w.slash('friendly on')
            w.run('combat = false')
            w.fire('PLAYER_REGEN_ENABLED')
            w.slash('apply')
            w.slash('status')
            w.advance(3)
            snaps.append(w.ev(SNAPSHOT))
        cases += 1
        same += snaps[0] == snaps[1]
check('1 six HUD profiles x three classes, login, zone, new spells, friendly off and on (one in a fight), apply: settings, bits, macros, '
      'kept values and lists as with 1.19.0', (same, cases), (18, 18))
w = world('current = "Bonhomme-Mac"\n')
check('1 ... and on a HUD profile they are really written (not two empty runs compared)', (wanted_cvars(w), bits_set(w) > 0, macro_names(w)), ([], True, sorted(MACROS['PRIEST'])))

# ---- 2. ElvUI on, another profile ------------------------------------------------------------------------------------
print('== 2. ElvUI on, a profile that is not a HUD one')
for prof in ('Bonhomme-Merged', 'Default'):
    old = world('current = "%s"\n' % prof, source=OLD_SOURCE)
    check('2 %s, the 1.19.0 rule: nothing applied (what LP found)' % prof, (len(wanted_cvars(old)), macro_names(old)), (31, []))
    w = world('current = "%s"\n' % prof, cls='PALADIN')
    check('2 %s: all 31 client settings applied' % prof, wanted_cvars(w), [])
    check('2 %s: the 3 bit settings applied' % prof, bits_set(w) > 0, True)
    check('2 %s: the paladin macros made' % prof, macro_names(w), sorted(MACROS['PALADIN']))
    check('2 %s: the ElvUI profile is not switched, nor any character pointed elsewhere' % prof,
          (w.ev('current'), w.ev('ElvDB.profileKeys["Bonhomme Entropic"]')), (prof, 'Bonhomme-Mac'))

# ---- 3. ElvUI not loaded ---------------------------------------------------------------------------------------------
print('== 3. ElvUI not loaded')
old = world(NO_ELVUI, source=OLD_SOURCE)
check('3 the 1.19.0 rule without ElvUI: nothing applied (what dropping ElvUI would have cost)', (len(wanted_cvars(old)), macro_names(old)), (31, []))
made = []
for cls in ('PRIEST', 'PALADIN', 'SHAMAN'):
    w = world(NO_ELVUI, cls=cls)
    check('3 %s without ElvUI: all 31 client settings applied' % cls, wanted_cvars(w), [])
    check('3 %s without ElvUI: the %d class macros made' % (cls, len(MACROS[cls])), macro_names(w), sorted(MACROS[cls]))
    made += macro_names(w)
    check('3 %s without ElvUI: no Lua error and no ElvUI table made' % cls, (said(w, 'hit an error'), w.ev('ElvDB'), w.ev('ElvUI')), (False, None, None))
check('3 the 11 macros across the three classes', len(made), 11)
w = world(NO_ELVUI)
check('3 the bit settings applied without ElvUI', [w.ev('bits["nameplateStackingTypes1"]'), w.ev('bits["nameplateStackingTypes2"]'),
      w.ev('bits["nameplateFriendlyPlayerAuraDisplay2"]'), w.ev('bits["nameplateFriendlyPlayerAuraDisplay3"]')], [True, True, True, True])
check("3 the game's own plates, all that a dungeon shows of your group, show the buffs you cast (1.30.0)", w.ev('bits["nameplateFriendlyPlayerAuraDisplay1"]'), True)
w.run('for _, n in ipairs({"nameplateShowEnemies", "enableMouseoverCast"}) do cvars[n] = "0" end')
w.fire('ZONE_CHANGED_NEW_AREA')
w.advance(2)
check('3 a setting changed by hand comes back at the next change of zone, as on a HUD profile', wanted_cvars(w), [])
w.run('macros[121][2] = "/say changed"')
w.fire('SPELLS_CHANGED')
w.advance(3)
check('3 a macro this addon made is kept current without ElvUI (new spells)', w.ev('macros[121][2]') != '/say changed', True)

# ---- 4. ElvUI loaded, its profile not readable ----------------------------------------------------------------------
print('== 4. ElvUI loaded, its profile not readable')
# the HUD profiles' own value made to differ from the common one, so the test can tell which was written
ODD = SOURCE.replace('local PROFILE_CVARS = { [HUD2_PROFILE] = { cooldownViewerEnabled = "1" },', 'local PROFILE_CVARS = { [HUD2_PROFILE] = { cooldownViewerEnabled = "7" },')
check('4 a HUD profile\'s own value can be made to differ (the line is in the file once)', ODD != SOURCE, True)
w = World(setup='units.player.class = "PRIEST"\n' + ALL_CVARS + 'current = "Bonhomme-HUD2"\n', source=ODD)
check('4 HUD2 readable: its own value', w.ev('cvars.cooldownViewerEnabled'), '7')
for prof in ('Default', None):
    w = World(setup='units.player.class = "PRIEST"\n' + ALL_CVARS + (('current = "%s"\n' % prof) if prof else NO_ELVUI), source=ODD)
    check('4 %s: the common value, not HUD2\'s' % (prof or 'no ElvUI'), w.ev('cvars.cooldownViewerEnabled'), '1')
for label, setup in (('no data', 'ElvUI = { {} }\n'),
                     ('the profile call throws', 'ElvUI[1].data.GetCurrentProfile = function() error("not yet") end\n')):
    w = World(setup='units.player.class = "PRIEST"\n' + ALL_CVARS + setup, source=ODD)
    check('4 %s: the common values applied and the macros made, not nothing for good' % label, (wanted_cvars(w), macro_names(w)), ([], sorted(MACROS['PRIEST'])))
    w.run('ElvUI = { { data = { GetCurrentProfile = function() return "Bonhomme-HUD2" end } } }')
    w.fire('ZONE_CHANGED_NEW_AREA')
    w.advance(2)
    check('4 %s, then HUD2 reads: its own value at the next pass' % label, w.ev('cvars.cooldownViewerEnabled'), '7')
    check('4 %s: the value kept for /bhud revert is the one from before the addon' % label, w.ev('BonhommeHUDDB.prev["Bonhomme Entropic"].cooldownViewerEnabled'), 'x')

# ---- 5. combat lockdown ----------------------------------------------------------------------------------------------
print('== 5. combat lockdown')
for label, setup in (('without ElvUI', NO_ELVUI), ('on another ElvUI profile', 'current = "Default"\n'), ('on a HUD profile', '')):
    w = world('combat = true\n' + setup)
    w.fire('SPELLS_CHANGED')
    w.fire('ZONE_CHANGED_NEW_AREA')
    w.advance(5)
    check('5 %s, login in a fight: nothing written, no bit set, no macro made or edited' % label,
          (len(wanted_cvars(w)), bits_set(w), macro_names(w), int(w.ev('macroCallsInCombat'))), (31, 0, [], 0))
    w.run('combat = false')
    w.fire('PLAYER_REGEN_ENABLED')
    check('5 %s, the fight ends: all applied and the macros made' % label, (wanted_cvars(w), macro_names(w)), ([], sorted(MACROS['PRIEST'])))

# ---- 6. saved values, revert, apply, friendly ------------------------------------------------------------------------
print('== 6. saved values, /bhud revert, /bhud apply and /bhud friendly without ElvUI')
w = world(NO_ELVUI + 'BonhommeHUDDB.prev = { A = { nameplateShowEnemies = "0" } }\n')
check('6 a value remembered earlier (on ElvUI) is kept, not replaced by today\'s', w.ev('BonhommeHUDDB.prev.A.nameplateShowEnemies'), '0')
check('6 a value never remembered is remembered as it was', w.ev('BonhommeHUDDB.prev.A.nameplateShowFriendlyNpcs'), 'x')
r0 = int(w.ev('reloaded'))
w.slash('revert')
w.run('clock = clock + 1')
w.slash('revert')
check('6 /bhud revert without ElvUI: every setting back (the older remembered value where there was one)',
      (w.ev('cvars.nameplateShowEnemies'), w.ev('cvars.nameplateShowFriendlyNpcs'), w.ev('cvars.enableMouseoverCast')), ('0', 'x', 'x'))
check('6 ... it says so, makes no ElvUI table and reloads nothing',
      (said(w, 'client settings restored. ElvUI is not loaded'), w.ev('ElvDB'), int(w.ev('reloaded')) - r0, w.ev('BonhommeHUDDB.enabled')), (True, None, 0, False))
w.fire('ZONE_CHANGED_NEW_AREA')
w.advance(2)
check('6 after the revert nothing comes back by itself', w.ev('cvars.enableMouseoverCast'), 'x')
v = world(NO_ELVUI + 'BonhommeHUDDB.prevScale = 0.64\n')
v.slash('revert')
check('6 /bhud revert without ElvUI, the warning: names no profile and no reload', (said(v, 'ElvUI is not loaded: no ElvUI profile is changed'), said(v, 'reloads the interface')), (True, False))
v.run('clock = clock + 1')
v.slash('revert')
check('6 ... the ElvUI UI scale it could not put back is kept for a revert with ElvUI back (1.19.0 forgot it)', (v.ev('BonhommeHUDDB.prevScale'), said(v, '/bhud revert again with ElvUI back')), (0.64, True))
v.run('ElvDB = { global = { general = { UIScale = 0.78 } }, profileKeys = { ["Bonhomme Entropic"] = "Bonhomme-Mac" }, profiles = { ["Bonhomme-Mac"] = {}, ["Bonhomme-Merged"] = {} } }')
v.run('ElvUI = { { data = { GetCurrentProfile = function() return "Bonhomme-Mac" end, SetProfile = function() end } } }')
v.run('clock = clock + 30')
v.slash('revert')
v.run('clock = clock + 1')
v.slash('revert')
check('6 ElvUI back, /bhud revert: the scale put back and the character pointed to Bonhomme-Merged', (v.ev('ElvDB.global.general.UIScale'), v.ev('ElvDB.profileKeys["Bonhomme Entropic"]'), v.ev('BonhommeHUDDB.prevScale')), (0.64, 'Bonhomme-Merged', None))
w.clear()
w.slash('apply')
check('6 /bhud apply without ElvUI: all applied, and it says ElvUI is not loaded', (wanted_cvars(w), said(w, 'ElvUI is not loaded')), ([], True))
w.slash('friendly off')
w.fire('ZONE_CHANGED_NEW_AREA')
w.advance(2)
check('6 /bhud friendly off holds without ElvUI', (w.ev('cvars.nameplateShowFriendlyPlayers'), wanted_cvars(w, friendly=False)), ('0', []))
w = world('current = "Default"\n')
w.slash('revert')
w.run('clock = clock + 1')
w.slash('revert')
check('6 /bhud revert on another ElvUI profile: settings back, every HUD character pointed to Bonhomme-Merged as before',
      (w.ev('cvars.enableMouseoverCast'), w.ev('ElvDB.profileKeys["Bonhomme Entropic"]'), int(w.ev('reloaded'))), ('x', 'Bonhomme-Merged', 1))

# ---- 7. what it says -------------------------------------------------------------------------------------------------
print('== 7. /bhud status, /bhud apply, /bhud all and /bhud check')
for label, setup, status in (('HUD profile', '', 'on'), ('another profile', 'current = "Default"\n', 'on'),
                             ('no ElvUI', NO_ELVUI, 'on'), ('profile not readable', 'ElvUI = { {} }\n', 'on')):
    w = world(setup)
    w.clear()
    w.slash('status')
    check('7 /bhud status, %s: client settings and macros %s' % (label, status), said(w, 'client settings and macros: ' + status), True)
w = world('current = "Default"\nElvDB.profiles["Bonhomme-HUD"] = nil\n')   # /bhud apply moves onto Bonhomme-HUD when it exists, as before
w.clear()
w.slash('apply')
check('7 /bhud apply on another profile: applied, and the HUD\'s look named as not in use', (said(w, 'applied: client settings and macros'), said(w, 'not a HUD profile')), (True, True))
w = world('ElvUI = { {} }\n')
w.slash('revert')
w.run('clock = clock + 1')
w.slash('revert')
w.clear()
w.slash('status')
check('7 /bhud status after /bhud revert: client settings and macros off', said(w, 'client settings and macros: off'), True)
w.clear()
w.slash('apply')
check('7 /bhud apply while ElvUI\'s profile cannot be read: applied, no error', (wanted_cvars(w), said(w, 'applied'), said(w, 'hit an error')), ([], True, False))

FULL = '''local function stub() end
for _, c in ipairs(NS.Check.CALLS) do local any for _, n in ipairs(c[3]) do if type(NS.Check.Path(n)) == "function" then any = true end end
  if not any then local n = c[3][#c[3]] local space, fn = n:match("^([%w_]+)%.([%w_]+)$")
    if space then _G[space] = _G[space] or {} _G[space][fn] = stub else _G[n] = stub end end end
C_EventUtils = { IsEventValid = function(e) return true end }
'''


def whole(setup):
    s = StateWorld(setup='units.player.class = "PRIEST"\nsurname = "Entropic"\n' + setup, login=False)
    s.run(FULL)
    s.login(wait=0)
    s.advance(12)
    return s


for label, setup, line in (('HUD profile', 'current = "Bonhomme-HUD"\n', 'client settings and macros on, profile Bonhomme-HUD'),
                           ('another profile', 'current = "Default"\n', 'client settings and macros on; the ElvUI profile in use (Default) is not a HUD profile'),
                           ('no ElvUI', NO_ELVUI, 'client settings and macros on, without ElvUI'),
                           ('profile not readable', 'ElvUI = { {} }\n', "client settings and macros on; ElvUI's profile cannot be read")):
    s = whole(setup)
    h = s.ev('NS.Core.Health()')
    item = [x for x in s.ev('(NS.All.Read())').values() if x.id == 'hud'][0]
    check('7 /bhud all, %s: the HUD line' % label, (item.state, line in str(item.text)), ('ok', True))
    check('7 the health report, %s: applies, elvui, hud' % label, (h.applies, h.elvui, h.hud),
          {'HUD profile': (True, True, True), 'another profile': (True, True, False), 'no ElvUI': (True, False, False),
           'profile not readable': (True, True, False)}[label])
    s.clear()
    s.slash('check')
    out = ' '.join(str(x) for x in s.ev('printed').values())
    check('7 /bhud check, %s: no "left alone" line, no error' % label, ('so client settings and macros are left alone' in out, 'hit an error' in out), (False, False))
s = whole('current = "Default"\n')
s.clear()
s.slash('check')
check('7 /bhud check on another profile: says the settings are on and the HUD\'s look is not', s.said('client settings and macros are on, the HUD\'s look is not in use'), True)

# ---- 8. how far away nameplates show ---------------------------------------------------------------------------------
print("== 8. nameplates show as far away as the game's own setting")
FAR, ME = 'nameplateMaxDistance', 'Bonhomme Entropic'


def far(now, before=None, own='"45.000000"', extra=''):
    """a login of somebody whose client has `now`; `before`: what an earlier version of the addon had kept of it for the account"""
    return world('game.%s = %s cvars.%s = %s\n' % (FAR, own, FAR, now) + ('BonhommeHUDDB.prev = { A = { %s = "%s" } }\n' % (FAR, before) if before else '') + extra)


def reverted(w):
    w.slash('revert')
    w.run('clock = clock + 1')
    w.slash('revert')
    return w.ev('cvars.' + FAR)


def kept(w):
    return w.ev('BonhommeHUDDB.prev["%s"] and BonhommeHUDDB.prev["%s"].%s' % (ME, ME, FAR))


w = far('"45.000000"')
check('8 a client as the game made it: nothing written, nothing kept', (w.ev('cvars.' + FAR), kept(w)), ('45.000000', None))
w = far('"20"')
check('8 somebody with less: the game\'s own distance, and theirs is kept', (w.ev('cvars.' + FAR), kept(w)), ('45.000000', '20'))
check('8 ... /bhud revert: theirs again', reverted(w), '20')
w = far('"60"')
check('8 somebody with more: left alone, before and after /bhud revert', (w.ev('cvars.' + FAR), kept(w), reverted(w)), ('60', None, '60'))
w = far('"41"', '45.000000')
check('8 our 41 from 1.37.1, saved, over the game\'s own: the game\'s own again', w.ev('cvars.' + FAR), '45.000000')
check('8 ... and /bhud revert gives that, not 41', reverted(w), '45.000000')
w = far('"41"', '30')
check('8 our 41 over somebody\'s 30: the game\'s own now, /bhud revert gives the 30', (w.ev('cvars.' + FAR), reverted(w)), ('45.000000', '30'))
w = far('"41"')
check('8 our 41, and what was before it is lost: /bhud revert gives the game\'s own, never our number', (w.ev('cvars.' + FAR), reverted(w)), ('45.000000', '45.000000'))
w = far('"41"', '45.000000')
w.run('cvars.%s = "41" surname2 = "Other" function UnitName() return "Bonhomme", "Other" end' % FAR)
w.login()
check('8 the setting is kept by the game for each character: the next one is put right at its own login', (w.ev('cvars.' + FAR), w.ev('BonhommeHUDDB.prev["Bonhomme Other"].' + FAR)), ('45.000000', '45.000000'))
w = far('"41"', '45.000000', own='"70"')
check('8 the game changes its mind: its new distance, none is written in the addon', w.ev('cvars.' + FAR), '70')
w = far('"41"', '20', own='"20"')
check('8 a version of the game that starts nearer: what you have stays', w.ev('cvars.' + FAR), '41')
for label, own, extra in (('no word', 'nil', ''), ('no number', '"far"', ''), ('an error', 'nil', 'C_CVar.GetCVarDefault = function() error("no") end\n'), ('no such call', 'nil', 'C_CVar.GetCVarDefault = nil\n')):
    w = far('"41"', '45.000000', own=own, extra=extra)
    check('8 the game does not say (%s): nothing written, no fault, the rest applied' % label,
          (w.ev('cvars.' + FAR), said(w, 'hit an error'), [n for n in wanted_cvars(w) if n != FAR], reverted(w)), ('41', False, [], '45.000000'))
w = far('"41"', '45.000000', extra='combat = true\n')
check('8 a login in a fight: it waits', w.ev('cvars.' + FAR), '41')
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('8 ... and comes when it ends', w.ev('cvars.' + FAR), '45.000000')
w = far('"41"', '45.000000', extra='do local set = C_CVar.SetCVar C_CVar.SetCVar = function(n, v) if n ~= "%s" then set(n, v) end end end\n' % FAR)
w.clear()
w.slash('status')
check('8 a client that takes no such value: /bhud status names it', said(w, FAR), True)
w = world('cvars.%s = nil\n' % FAR)
check('8 a client without the setting: no fault', said(w, 'hit an error'), False)

finish()
