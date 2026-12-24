"""BonhommeHUD, /bhud all (All.lua): the login pass. One line at every login says where the character stands, /bhud all
does what is left through each part's own command and lists every part, /bhud all check lists only.

One command for everything, and a look at every login on every character.

What it proves, in the state-record mock (the whole .toc loaded as the client loads it), with stand-ins for ElvUI's
profile, Polestar and the controller addon:
  1. the login line: once, about ten seconds in, after the shared profile's own run; it reads and writes nothing;
  2. /bhud all check lists every part and changes nothing;
  3. /bhud all does what is left (Polestar's window, then its look once the skin is picked, the controller put on again)
     and a second /bhud all changes nothing;
  4. what was undone by hand stays undone: /bhud polestar slim undo, /bhud polestar look undo, /bhud sync undo;
  5. the shared look follows the automatic run's rules: a colour changed since is kept, not rewritten;
  6. the trim on a Mac profile; a login in a fight waits for its end; /bhud all in a fight runs when it ends;
  7. without ElvUI's profile, Polestar or the controller addon each part says so and nothing breaks; a controller
     never set up is named as yours with /n64 setup; a controller addon that throws does not stop the pass;
  8. /bhud all auto off stops the line; a wrong word prints the usage; /bhud check counts the new part.
Mock game under Lua 5.1, no game needed. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

ADDON = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'addons', 'BonhommeHUD')
VER = open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read().split('## Version: ')[1].split('\n')[0]

PRIEST = 'units.player.class = "PRIEST"\nsurname = "Entropic"\n'
# ElvUI's profile as /bhud sync reads it, and the game's chat colour switches
ELV = r'''
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
local function c(r, g, b) return { r = r, g = g, b = b, a = 1 } end
local function plate() return { health = { useClassColor = false, height = 10 }, name = { format = "[name]" } } end
ElvUI[1].db = {
  general = { valuecolor = c(0.09, 0.52, 0.82) },
  chat = { classColorMentionsChat = false },
  unitframe = {
    colors = { healthclass = false, forcehealthreaction = true, healthselection = true,
      frameGlow = { mouseoverGlow = { enable = true, class = true, color = c(1, 1, 1) } } },
    units = {
      player = { name = { text_format = "[name]" }, colorOverride = "FORCE_OFF",
        castbar = { customColor = { enable = false, useClassColor = false, useReactionColor = true, color = c(0.31, 0.31, 0.31), colorInterrupted = c(0.3, 0.3, 0.3),
          colorNoInterrupt = c(0.78, 0.25, 0.25), colorBackdrop = c(0.5, 0.5, 0.5), useCustomBackdrop = false, transparent = false },
          latency = true, ticks = true, tickWidth = 1, spark = true, smoothbars = true, timeToHold = 0, textColor = c(0.84, 0.75, 0.65) } },
      target = { name = { text_format = "[classcolor][name] [smartlevel]" }, colorOverride = "USE_DEFAULT" },
      party = { name = { text_format = "[name:medium]" }, colorOverride = "USE_DEFAULT" },
    } },
  nameplates = { units = { PLAYER = plate(), FRIENDLY_PLAYER = plate(), ENEMY_PLAYER = plate(), ENEMY_NPC = plate() } },
}
ChatTypeInfo = { SAY = { colorNameByClass = false }, PARTY = { colorNameByClass = true }, GUILD = { colorNameByClass = false } }
function SetChatColorNameByClass(t, on) ChatTypeInfo[t].colorNameByClass = on end
'''
# Polestar, as far as BonhommeHUD's Polestar part asks: the skin interface, the preset calls, the window settings
POLESTAR = r'''
ps = { skin = "polestar", schemes = {}, skins = {}, calls = {}, stored = {},
  defaults = { ["ui.compact"] = false, ["ui.width"] = 340, ["guideWindow.padding"] = 0, ["guideWindow.rowSpacing"] = 0, ["ui.style"] = "standard",
    ["ui.backing"] = "soft", ["ui.scale"] = 1, ["ui.maxHeight"] = 0.5, ["guideWindow.idleAlpha"] = 1, ["ui.combat"] = "show" } }
local function count(n) ps.calls[n] = (ps.calls[n] or 0) + 1 end
Polestar = { API = { version = 1 }, Theme = { API_VERSION = 2 }, Engine = {}, Compat = {} }
function Polestar.On(msg, fn) return { msg = msg, fn = fn } end
function Polestar.Off() end
local T = Polestar.Theme
function T.RegisterScheme(id, spec) ps.schemes[id] = spec return true end
function T.RegisterSkin(id, spec) ps.skins[id] = spec return true end
function T.SkinId() return ps.skin end
function T.ApplySkinPreset(id) count("ApplySkinPreset") ps.applied = id return true end
function T.UndoSkinPreset() count("UndoSkinPreset") if not ps.applied then return false end ps.applied = nil return true end
function T.SkinPresetApplied() return ps.applied ~= nil end
function Polestar.Get(k) local v = ps.stored[k] if v == nil then v = ps.defaults[k] end return v end
function Polestar.GetStored(k) return ps.stored[k] end
function Polestar.GetDefault(k) return ps.defaults[k] end
function Polestar.Set(k, v) count("Set") if v == ps.defaults[k] then v = nil end ps.stored[k] = v end
function Polestar.Batch(fn, ...) return fn(...) end
'''
# the controller addon, as far as the pass asks it
PAD = r'''
padState = { line = 'controller: N64 pad on, layout "class", 44 of 46 buttons and chords bound (N64HUD 0.7.0)', state = "ok", syncs = 0 }
N64HUD = { statusLine = function() if padState.throws then error("pad addon broke") end return padState.line, padState.state end,
  sync = function() padState.syncs = padState.syncs + 1 return "settings on" end,
  editActive = function() return { name = "Bonhomme-Mac", type = 1 }, 4 end }
'''
# a client with every call the self-check looks for (as tests/test_bonhommehud_check.py builds it)
FULL = '''local function stub() end
for _, c in ipairs(NS.Check.CALLS) do local any for _, n in ipairs(c[3]) do if type(NS.Check.Path(n)) == "function" then any = true end end
  if not any then local n = c[3][#c[3]] local space, fn = n:match("^([%w_]+)%.([%w_]+)$")
    if space then _G[space] = _G[space] or {} _G[space][fn] = stub else _G[n] = stub end end end
C_EventUtils = { IsEventValid = function(e) return true end }
'''


def world(setup='', full=True):
    w = StateWorld(setup=PRIEST + setup, login=False)
    if full:
        w.run(FULL)
    w.login(wait=0)
    return w


def lines(w):
    return [str(x) for x in w.ev('printed').values()]


def has(w, text):
    return any(text in l for l in lines(w))


def count(w, text):
    return sum(1 for l in lines(w) if text in l)


def n(w, expr):
    v = w.ev(expr)
    return 0 if v is None else int(v)


print('== 1. the login line')
w = world(ELV + POLESTAR + PAD + 'current = "Bonhomme-HUD"\nElvDB.profileKeys["Bonhomme Entropic"] = "Bonhomme-HUD"\n')
w.advance(4)
check('1 nothing is said in the first seconds', has(w, 'all ' + VER), False)
w.advance(2)
check('1 the shared profile\'s own run moved this character at 5 s, as before', w.ev('current'), 'Bonhomme-Mac')
w.advance(5)
check('1 one line about ten seconds in, naming the character', (count(w, 'all ' + VER + ', Entropic:'), has(w, '2 left')), (1, True))
check('1 it names what /bhud all does and what is his alone', (has(w, '/bhud all|r does Polestar\'s window'), has(w, 'Polestar\'s look is yours'), has(w, '/polestar options, then Look, Theme, Bonhomme')), (True, True, True))
check('1 NEGATIVE the login pass wrote nothing: no Polestar setting, no preset, no controller pass', (w.ev('ps.calls.Set'), w.ev('ps.calls.ApplySkinPreset'), n(w, 'padState.syncs')), (None, None, 0))
w.clear()
w.fire('PLAYER_ENTERING_WORLD')
w.advance(15)
check('1 NEGATIVE a loading screen between zones does not say it again', has(w, 'all ' + VER), False)

print('== 2. /bhud all check')
w.clear()
w.slash('all check')
check('2 every part on its own line', [has(w, t) for t in ('HUD: client settings and macros on, profile Bonhomme-Mac', 'shared look: on Bonhomme-Mac, class colours and chat names set', 'trim: done',
      'Polestar\'s look: Polestar wears "polestar", not the Bonhomme skin', 'Polestar\'s window: as Polestar draws it, large', 'self-check: 26 of 26 parts loaded, nothing broken',
      'controller: N64 pad on, layout "class", 44 of 46 buttons and chords bound (N64HUD 0.7.0)', 'Edit Mode: layout "Bonhomme-Mac", kept when the Gamepad option is switched on or off', 'record: on')], [True] * 9)
check('2 and says nothing was changed', (has(w, 'Nothing was changed'), w.ev('ps.calls.Set'), n(w, 'padState.syncs')), (True, None, 0))

print('== 3. /bhud all')
w.clear()
w.slash('all')
check('3 Polestar\'s window is made small through the Polestar part\'s own command', (w.ev('ps.stored["ui.compact"]'), w.ev('ps.stored["ui.combat"]'), w.ev('NS.Polestar.SlimApplied()')), (True, 'hide', True))
check('3 the controller is put on again, once', n(w, 'padState.syncs'), 1)
check('3 the skin is still his to pick: no preset was applied', (w.ev('ps.calls.ApplySkinPreset'), has(w, '1 left'), has(w, 'Polestar\'s look is yours')), (None, True, True))
w.run('ps.skin = "bonhomme"')
w.clear()
w.slash('all')
check('3 once he has picked the Bonhomme skin, /bhud all applies its preset through Polestar\'s own call', (w.ev('ps.calls.ApplySkinPreset'), w.ev('ps.applied')), (1, 'bonhomme'))
check('3 and the line reads all set', (has(w, 'all set'), has(w, 'left.')), (True, False))
sets = n(w, 'ps.calls.Set')
w.clear()
w.slash('all')
check('3 a second /bhud all changes nothing: no preset again, no setting written', (w.ev('ps.calls.ApplySkinPreset'), n(w, 'ps.calls.Set'), has(w, 'all set')), (1, sets, True))
check('3 the alias answers too', (w.slash('everything'), has(w, 'all set'))[1], True)

print('== 4. what he undid stays undone')
w.slash('polestar slim undo')
w.clear()
w.slash('all')
check('4 after /bhud polestar slim undo the window is not made small again', (w.ev('NS.Polestar.SlimApplied()'), has(w, 'you took the small one back'), has(w, 'all set')), (False, True, True))
w.slash('polestar look undo')
w.clear()
w.slash('all')
check('4 after /bhud polestar look undo the preset is not applied again', (w.ev('ps.calls.ApplySkinPreset'), w.ev('ps.applied'), has(w, 'you took its preset back')), (1, None, True))
w.slash('polestar slim')
w.slash('polestar look')
w.clear()
w.slash('all check')
check('4 typed again by hand, both read as in place', (has(w, 'Polestar\'s window: small and see-through'), has(w, 'Polestar\'s look: the Bonhomme skin, no window background')), (True, True))
w.slash('sync undo')
w.clear()
w.slash('all')
check('4 after /bhud sync undo the shared look is listed as his choice and not run again',
      (has(w, 'shared look: you took it back with /bhud sync undo'), w.ev('BonhommeHUDDB.sync.done["Bonhomme Entropic"]')), (True, 'undone ' + w.ev('NS.Uniform.SCHEME')))

print('== 5. the shared look, on the automatic run\'s rules')
w = world(ELV + PAD + 'current = "Bonhomme-HUD"\nElvDB.profileKeys["Bonhomme Entropic"] = "Bonhomme-HUD"\nBonhommeHUDDB.sync = { auto = false }\n')
w.advance(12)
check('5 automatic sync off: the login line says /bhud all does the shared look', (w.ev('current'), has(w, '/bhud all|r does shared look')), ('Bonhomme-HUD', True))
w.clear()
w.slash('all')
check('5 /bhud all moves this character to the shared profile and sets the class colours', (w.ev('current'), w.ev('ElvUI[1].db.unitframe.colors.healthclass'), w.ev('ChatTypeInfo.SAY.colorNameByClass')), ('Bonhomme-Mac', True, True))
w.run('ElvUI[1].db.unitframe.colors.healthclass = false')
w.clear()
w.slash('all')
check('5 NEGATIVE a colour he changed since is kept, and said', (w.ev('ElvUI[1].db.unitframe.colors.healthclass'), has(w, 'differ since, kept as you set them')), (False, True))
w.run('ChatTypeInfo.GUILD.colorNameByClass = false')
w.clear()
w.slash('all')
check('5 a chat type not in class colour on this character is put right, the colour still kept', (w.ev('ChatTypeInfo.GUILD.colorNameByClass'), w.ev('ElvUI[1].db.unitframe.colors.healthclass')), (True, False))

print('== 6. the trim, and a fight')
w = world(ELV + PAD + 'BonhommeHUDDB.trimmed = nil\ncombat = true\n')
w.advance(12)
check('6 a login in a fight: no line yet, and the trim did not run', (has(w, 'all ' + VER), w.ev('BonhommeHUDDB.trimmed')), (False, None))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('6 the fight over: the line comes, and names the trim', (count(w, 'all ' + VER + ', Entropic:'), has(w, '/bhud all|r does')), (1, True))
w.clear()
w.slash('all check')
check('6 the trim is listed as left on the Mac profile', has(w, 'trim: never run on Bonhomme-Mac'), True)
w.run('combat = true')
w.clear()
w.slash('all')
check('6 /bhud all in a fight: nothing done, and said', (has(w, 'in a fight, it runs as soon as the fight ends'), w.ev('BonhommeHUDDB.trimmed'), n(w, 'padState.syncs')), (True, None, 0))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('6 when it ends: the trim is done and the list is printed', (w.ev('BonhommeHUDDB.trimmed'), has(w, 'trim: done'), n(w, 'padState.syncs')), (True, True, 1))
w = world(ELV + PAD + 'BonhommeHUDDB.trimmed = nil\ncombat = true\n')
w.advance(3)
w.slash('all')
w.advance(12)
check('6 /bhud all typed in a fight at login, then the login line comes due in the same fight: nothing yet', (w.ev('BonhommeHUDDB.trimmed'), n(w, 'padState.syncs')), (None, 0))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('6 the fight over: the typed pass runs, it was not replaced by the read-only line', (w.ev('BonhommeHUDDB.trimmed'), n(w, 'padState.syncs'), has(w, 'trim: done')), (True, 1, True))
w = world(ELV + PAD + 'BonhommeHUDDB.trimmed = nil\nBonhommeHUDDB.sync = { auto = false }\ncurrent = "Bonhomme-HUD"\nElvDB.profileKeys["Bonhomme Entropic"] = "Bonhomme-HUD"\n')
w.advance(12)
w.clear()
w.slash('all')
check('6 one /bhud all from another profile: moved onto the Mac profile, and the trim that then applies is done in the same pass',
      (w.ev('current'), w.ev('BonhommeHUDDB.trimmed'), has(w, 'trim: done'), has(w, 'all set'), n(w, 'padState.syncs')), ('Bonhomme-Mac', True, True, True, 1))
w = world(ELV + PAD + 'BonhommeHUDDB.trimmed = nil\ncurrent = "Bonhomme-TV-Desk"\nfunction GetPhysicalScreenSize() return 1920, 1080 end\nElvDB.profileKeys["Bonhomme Entropic"] = "Bonhomme-TV-Desk"\n')
w.advance(12)
w.clear()
w.slash('all')
check('6 NEGATIVE at the TV: the profile stays and the trim, written for the Mac profiles, is not run',
      (w.ev('current'), w.ev('BonhommeHUDDB.trimmed'), has(w, 'at the TV on Bonhomme-TV-Desk, so the profile stays'), has(w, 'trim: it is for the Mac profiles')), ('Bonhomme-TV-Desk', None, True, True))
w = world(ELV + PAD + 'BonhommeHUDDB.trimmed = nil\nBonhommeHUDDB.sync = { auto = false }\ncurrent = "Bonhomme-TV-Desk"\nfunction GetPhysicalScreenSize() return 1920, 1080 end\nElvDB.profileKeys["Bonhomme Entropic"] = "Bonhomme-TV-Desk"\n')
w.advance(12)
check('6 at the TV with the automatic run off: the login line does not say all set, and nothing was written',
      (has(w, 'all set'), w.ev('ChatTypeInfo.SAY.colorNameByClass'), w.ev('ElvUI[1].db.unitframe.colors.healthclass')), (False, False, False))
w.clear()
w.slash('all check')
check('6 /bhud all check there: the colours and chat names are listed as left, nothing written',
      (has(w, 'class colours and chat names not run on this character yet'), w.ev('ChatTypeInfo.SAY.colorNameByClass')), (True, False))
w.clear()
w.slash('all')
check('6 /bhud all there: colours and chat names go on, the profile stays, and only then is it all set',
      (w.ev('current'), w.ev('ElvUI[1].db.unitframe.colors.healthclass'), w.ev('ChatTypeInfo.SAY.colorNameByClass'), w.ev('ChatTypeInfo.GUILD.colorNameByClass'),
       has(w, 'at the TV on Bonhomme-TV-Desk, so the profile stays'), has(w, 'all set')), ('Bonhomme-TV-Desk', True, True, True, True, True))
w.run('ChatTypeInfo.GUILD.colorNameByClass = false')
w.clear()
w.slash('all')
check('6 a chat type lost since, at the TV: put right by /bhud all, the profile still staying', (w.ev('ChatTypeInfo.GUILD.colorNameByClass'), w.ev('current'), has(w, 'all set')), (True, 'Bonhomme-TV-Desk', True))

print('== 7. parts that are not there')
w = world()
w.advance(12)
w.clear()
w.slash('all')
check('7 no ElvUI profile, no Polestar, no controller addon: each says so, the pass ends, nothing is left',
      (has(w, 'shared look: ElvUI or the sync part is not loaded'), has(w, 'Polestar: not loaded'), has(w, 'controller: N64HUD is not loaded'), has(w, 'all set'), has(w, 'hit an error')), (True, True, True, True, False))
w = world(ELV + PAD + 'padState.state = "todo"\npadState.line = "controller: Super Nintendo pad connected, not set up yet: /n64 setup asks for its buttons once"\n')
w.advance(12)
check('7 a controller never set up: named as his, with the one line to type', (has(w, 'controller is yours'), has(w, '/n64 setup')), (True, True))
w.clear()
w.slash('all')
check('7 NEGATIVE /bhud all learns no button and runs no controller pass for it', n(w, 'padState.syncs'), 0)
w.run('padState.state = "none"\npadState.line = "controller: none connected (set up: it goes on by itself when one connects)"')
w.clear()
w.slash('all check')
check('7 no pad connected is no fault: listed, nothing left', (has(w, 'controller: none connected'), has(w, 'all set')), (True, True))
w.run('padState.throws = true')
w.clear()
w.slash('all')
check('7 a controller addon that throws does not stop the pass', (has(w, 'controller: its state could not be read'), has(w, 'record: on'), has(w, 'hit an error')), (True, True, False))
w = world(ELV, full=False)
w.advance(12)
check('7 a self-check with problems is named as his, with /bhud check', (has(w, 'self-check is yours'), has(w, '/bhud check')), (True, True))

print('== 8. the switch, the usage, the self-check')
w = world(ELV + PAD + 'BonhommeHUDDB.all = { auto = false }\n')
w.advance(15)
check('8 /bhud all auto off, kept from an earlier session: no line at login', has(w, 'all ' + VER), False)
w.slash('all')
check('8 /bhud all still works', has(w, 'all ' + VER + ', Entropic:'), True)
w.slash('all auto on')
check('8 /bhud all auto on is kept', w.ev('BonhommeHUDDB.all.auto'), True)
w.slash('all auto off')
check('8 and off', w.ev('BonhommeHUDDB.all.auto'), False)
w.clear()
w.slash('all nope')
check('8 NEGATIVE a wrong word prints the usage and does nothing', (has(w, 'usage: /bhud all'), n(w, 'padState.syncs')), (True, 1))
w.clear()
w.slash('al')
check('8 a mistyped word is offered the command', has(w, 'Did you mean /bhud all?'), True)
w.clear()
w.slash('help all')
check('8 /bhud help all names the login pass', has(w, 'the login pass'), True)
r = w.ev('NS.Check.Run()')
check('8 /bhud check counts the login pass among the parts and asks for its events', (r.parts, r.partsLoaded, any(str(e[1]) == 'all' for e in w.ev('NS.Check.Events()').values())), (26, 26, True))
check('8 every file says the .toc\'s version', (w.ev('NS.All.VERSION'), w.ev('NS.State.VERSION'), w.ev('NS.Polestar.VERSION'), w.ev('NS.Core.Version')), (VER, VER, VER, VER))
w.run('savedAll, NS.All = NS.All, nil')
w.clear()
w.slash('all')
r = w.ev('NS.Check.Run()')
check('8 NEGATIVE the part missing: the command says so and the self-check names it', (has(w, 'the login pass did not load'), any('the login pass (/bhud all) did not load' in str(p) for p in r.problems.values())), (True, True))

print('== 9. the Edit Mode layout, the same on every character (1.19.0)')
# The paladin read 'Edit Mode: layout "dG"', the shaman 'layout Modern (the game\'s own)'. "dG" goes to every character.
# The client's Edit Mode as far as the pass asks it: two layouts of the game's own, then his, numbered after them.
def edit(active=1, names=('dG', 'Other'), extra=''):
    return ('EDIT = { active = %d, sets = 0, refuse = false, layouts = { %s } }\n' % (active, ', '.join('{ layoutName = "%s", layoutType = 1 }' % x for x in names))
            + 'Enum = Enum or {} Enum.EditModePresetLayouts = { Modern = 0, Classic = 1 }\n'
            + 'C_EditMode = { GetLayouts = function() return { activeLayout = EDIT.active, layouts = EDIT.layouts } end,\n'
            + '  SetActiveLayout = function(i) EDIT.sets = EDIT.sets + 1 if EDIT.refuse then error("refused") end EDIT.active = i end }\n' + extra)
w = world(ELV + PAD + edit(active=1))
w.advance(9)
check('9 a character on the game\'s Modern layout: nothing is touched in the first seconds', (n(w, 'EDIT.sets'), n(w, 'EDIT.active')), (0, 1))
w.advance(2)
check('9 about ten seconds in, the login pass puts "dG" on, by the game\'s own call, once', (n(w, 'EDIT.sets'), n(w, 'EDIT.active')), (1, 3))
check('9 and says so in one line, with what it was and how to stop it', (count(w, 'Edit Mode layout "dG" is on, as on every character (it was Modern (the game\'s own))'), has(w, '/bhud all layout off stops that')), (1, True))
check('9 the login line does not count the layout as left', has(w, 'Edit Mode is yours') or has(w, 'does Edit Mode'), False)
w.clear()
w.slash('all check')
check('9 /bhud all check: the layout is the shared one', has(w, 'Edit Mode: layout "dG", the shared one, kept when the Gamepad option is switched on or off'), True)
w.fire('PLAYER_ENTERING_WORLD')
w.advance(15)
check('9 NEGATIVE a loading screen between zones sets nothing again', n(w, 'EDIT.sets'), 1)

w = world(ELV + PAD + edit(active=3))
w.advance(15)
check('9 a character already on "dG" (the paladin): no call, no line about it', (n(w, 'EDIT.sets'), has(w, 'Edit Mode layout')), (0, False))

w = world(ELV + PAD + edit(active=1, names=('Other',)))
w.advance(15)
check('9 a character whose list has no "dG" (saved for one character only): nothing is set', (n(w, 'EDIT.sets'), n(w, 'EDIT.active')), (0, 1))
check('9 the login line says the layout is his, and what to pick', (has(w, 'Edit Mode is yours'), has(w, 'Character Specific Layout unticked')), (True, True))
w.clear()
w.slash('all')
check('9 /bhud all there: still nothing set, and the line says why', (n(w, 'EDIT.sets'), has(w, 'no layout named "dG" is on this character\'s list, so it is saved for one character only')), (0, True))
w.clear()
w.slash('all layout other')
check('9 /bhud all layout NAME: that layout is the shared one from now on, found whatever the capitals, and put on', (w.ev('BonhommeHUDDB.all.layout'), n(w, 'EDIT.active'), has(w, 'every character gets at login is "Other"')), ('other', 3, True))
w.clear()
w.slash('all layout off')
check('9 /bhud all layout off is kept, and says each character keeps its own', (w.ev('BonhommeHUDDB.all.layout'), has(w, 'each keeps the one it has')), (False, True))
w.clear()
w.slash('all check')
check('9 then the line only names the layout in use', has(w, 'Edit Mode: layout "Other", kept when the Gamepad option is switched on or off; no layout is carried to every character'), True)

w = world(ELV + PAD + edit(active=1) + 'BonhommeHUDDB.all = { layout = false }\n')
w.advance(15)
check('9 NEGATIVE switched off in an earlier session: a login sets nothing', n(w, 'EDIT.sets'), 0)

w = world(ELV + PAD + edit(active=1) + 'BonhommeHUDDB.all = { auto = false }\n')
w.advance(15)
check('9 /bhud all auto off stops the login line, not the layout', (has(w, 'all ' + VER + ', Entropic:'), n(w, 'EDIT.active')), (False, 3))

w = world(ELV + PAD + edit(active=1) + 'combat = true\n')
w.advance(15)
check('9 a login inside a fight: nothing is set in the fight', n(w, 'EDIT.sets'), 0)
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('9 it is set as the fight ends', (n(w, 'EDIT.sets'), n(w, 'EDIT.active')), (1, 3))

w = world(ELV + PAD + edit(active=1, extra='Enum.InputDeviceInterfaceType = { Gamepad = 1 }\n'))
w.run('C_CVar = C_CVar or {} C_CVar.GetCVar = function(k) if k == "InputDeviceInterfaceStyle" then return "1" end end')
w.advance(15)
check('9 the game\'s own Gamepad interface on: its layout is left alone', n(w, 'EDIT.sets'), 0)
w.clear()
w.slash('all check')
check('9 and the line says so', has(w, 'Edit Mode: the game\'s Gamepad interface is on and has its own layout'), True)

w = world(ELV + PAD + edit(active=1) + 'EDIT.refuse = true\n')
w.advance(15)
check('9 the game refuses the call: no line claims it, the login line says /bhud all does it', (has(w, 'Edit Mode layout "dG" is on'), has(w, 'does Edit Mode') or has(w, ', Edit Mode'), n(w, 'EDIT.active')), (False, True, 1))
w.clear()
w.slash('all')
check('9 /bhud all then says it failed and left it as it was', (has(w, 'Edit Mode failed and was left as it was'), n(w, 'EDIT.active')), (True, 1))

w = world(ELV + PAD + edit(active=1) + 'C_EditMode.SetActiveLayout = function(i) EDIT.sets = EDIT.sets + 1 end\n')
w.advance(15)
check('9 a client that takes the call and does not answer with the new layout at once: asked once, and the line claims no more than that',
      (n(w, 'EDIT.sets'), has(w, 'Edit Mode layout "dG" is on'), has(w, 'Edit Mode layout "dG" was asked of the game')), (1, False, True))
w.clear()
w.slash('all')
check('9 /bhud all there asks again and does not call it a failure', (n(w, 'EDIT.sets'), has(w, 'failed and was left as it was')), (2, False))

w = world(ELV + PAD + edit(active=1) + 'Enum.EditModePresetLayouts = nil\n')
w.advance(15)
check('9 NEGATIVE the game\'s own layouts cannot be counted: no number can be trusted, so nothing is set', n(w, 'EDIT.sets'), 0)

w = world(ELV + PAD + edit(active=1) + 'C_EditMode.GetLayouts = function() return { activeLayout = "x", layouts = 7 } end\n')
w.advance(15)
check('9 NEGATIVE an Edit Mode that answers nonsense: nothing set, no error line, the pass still speaks', (n(w, 'EDIT.sets'), has(w, 'hit an error'), has(w, 'all ' + VER + ', Entropic:')), (0, False, True))

finish()
