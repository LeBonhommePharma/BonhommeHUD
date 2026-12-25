"""BonhommeHUD and Polestar, the open source levelling guide (addons/BonhommeHUD/Polestar.lua, /bhud polestar).
Lua 5.1, no game needed. Exit 1 when a check fails.

Two tiers.
  A. A stand-in for Polestar that offers exactly the calls Polestar documents for other addons (docs/API.md, version 1;
     docs/skins/reference.md, Skin API version 2). Always run. It shows what BonhommeHUD does with those calls, and
     what it does when one is missing, refuses or throws.
  B. Polestar's own code, loaded the way the game loads it, on Polestar's own game stand-in (tests/lua/wow_stub.lua in
     its repository). Run when a Polestar clone is found: POLESTAR_SRC, or ../polestar beside this repository, or
     /home/claude/fitzforge/polestar. It shows that the real Polestar accepts the Bonhomme skin as written (its strict
     legibility check included), resolves its colours, applies and undoes its preset, and that the real messages of a
     real guide reach the record. Without a clone the tier says "skipped" and the run still passes: nothing of
     Polestar's is kept in this repository (it is under the GNU GPL), so the clone is the only way to run it.
     usage: python3 tests/test_bonhommehud_polestar.py [--require-real]   (--require-real: a missing clone fails the run)
"""
import json
import os
import re
import subprocess
import sys
import tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import check, finish
from state_mock import StateWorld, ROOT, TOC

ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
BRIDGE = open(os.path.join(ADDON, 'Polestar.lua'), encoding='utf-8').read()
TOC_VERSION = re.search(r'^## Version: (\S+)$', open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read(), re.M).group(1)
ME = 'Bonhomme Enthalpic'

# ---------------------------------------------------------------------------------------------------- the stand-in
# Only what docs/API.md and docs/skins/reference.md promise, plus the two reads Polestar.lua says go past the promise
# (Engine.GetGuide, Engine.GetStepCount). ps.* are the test's switches.
STANDIN = r'''
ps = { api = 1, skinApi = 2, version = "0.4.5.1", schemes = {}, skins = {}, listeners = {}, calls = {}, skin = "polestar" }
local function count(n) ps.calls[n] = (ps.calls[n] or 0) + 1 end
function InstallPolestar()
  Polestar = { API = { version = ps.api }, Theme = { API_VERSION = ps.skinApi }, Engine = {}, Compat = {} }
  function Polestar.On(msg, fn) count("On") if ps.onThrows then error("On is broken") end
    local h = { msg = msg, fn = fn, live = true } ps.listeners[msg] = ps.listeners[msg] or {} table.insert(ps.listeners[msg], h) return h end
  function Polestar.Off(h) h.live = false end
  function Polestar.API.IsItemNeeded(id) return ps.needed and ps.needed[id] or false end
  local T = Polestar.Theme
  function T.RegisterScheme(id, spec) count("RegisterScheme")
    if ps.schemeThrows then error("scheme check broke") end
    if ps.schemeRefused then return false, ps.schemeRefused end
    if ps.schemes[id] then return false, 'the id "' .. id .. '" is taken (' .. tostring(ps.schemes[id].addon) .. ')' end
    ps.schemes[id] = spec return true, ps.schemeNote end
  function T.RegisterSkin(id, spec) count("RegisterSkin")
    if ps.skinRefused then return false, ps.skinRefused end
    if ps.skins[id] then return false, 'the id "' .. id .. '" is taken' end
    if spec.scheme and not ps.schemes[spec.scheme] then return false, 'scheme "' .. spec.scheme .. '" is not registered' end
    ps.skins[id] = spec return true end
  function T.SkinId() return ps.skin end
  if ps.options then
    function T.ApplySkinPreset(id) count("ApplySkinPreset") if not (ps.skins[id] and ps.skins[id].preset) then return false, "this skin has no preset" end ps.applied = id return true end
    function T.UndoSkinPreset() count("UndoSkinPreset") if not ps.applied then return false end ps.applied = nil return true end
  end
  function Polestar.Engine.GetGuide() if ps.engineThrows then error("moved") end return ps.guide end
  function Polestar.Engine.GetStepCount() if ps.engineThrows then error("moved") end return ps.guide and #ps.guide.steps or 0 end
  if not ps.noSettings then
    ps.defaults = ps.defaults or { ["ui.compact"] = false, ["ui.width"] = 340, ["guideWindow.padding"] = 0, ["guideWindow.rowSpacing"] = 0,
      ["ui.style"] = "standard", ["ui.backing"] = "soft", ["ui.scale"] = 1, ["ui.maxHeight"] = 0.5, ["guideWindow.idleAlpha"] = 1, ["ui.combat"] = "show" }
    ps.stored = ps.stored or {}
    function Polestar.Get(k) local v = ps.stored[k] if v == nil then v = ps.defaults[k] end return v end
    function Polestar.GetStored(k) return ps.stored[k] end
    function Polestar.GetDefault(k) return ps.defaults[k] end
    function Polestar.Set(k, v) count("Set") if ps.setThrows == k then error("refused " .. k) end
      if v == ps.defaults[k] then v = nil end ps.stored[k] = v end
    function Polestar.Batch(fn, ...) count("Batch") return fn(...) end
  end
  C_AddOns = C_AddOns or {}
  C_AddOns.GetAddOnMetadata = function(addon, field) if addon == "Polestar" and field == "Version" then return ps.version end end
end
function psFire(msg, ...) for _, h in ipairs(ps.listeners[msg] or {}) do if h.live then h.fn(...) end end end
function psOpen(id, title, n, step)
  ps.guide = { id = id, title = title, steps = {} } for i = 1, n do ps.guide.steps[i] = {} end
  psFire("GUIDE_CHANGED", id) psFire("STEP_CHANGED", step)
end
function hex(c) return type(c) == "string" and c:match("^#%x%x%x%x%x%x$") ~= nil or (type(c) == "string" and c:match("^#%x%x%x%x%x%x%x%x$") ~= nil) end
'''
WITH = STANDIN + 'InstallPolestar()\n'


def polestar_part(w, expr=''):
    return w.char('.polestar' + expr, ME)


# ---------------------------------------------------------------------------------------------- A1. without Polestar
w = StateWorld()
check('A1 the .toc loads Polestar.lua after every part it hands something to (only the login pass and the self-check follow) and names Polestar as optional, never required',
      (tuple(TOC[-3:]), '## OptionalDeps: ElvUI, Polestar' in open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read(),
       '## Dependencies' in open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()), (('Polestar.lua', 'All.lua', 'Check.lua'), True, False))
check('A1 Polestar.lua and the .toc say the same version', 'local VERSION = "%s"' % TOC_VERSION in BRIDGE, True)
check('A1 without Polestar: the part loads, says "not here", and keeps nothing',
      (w.ev('type(NS.Polestar)'), w.ev('NS.Polestar.Present()'), w.ev('NS.Polestar.Snapshot() == nil'), w.ev('NS.Polestar.state.listening')), ('table', False, True, False))
before = w.created_before['Polestar.lua']
after = StateWorld(load=TOC, login=False)
check('A1 it creates no frame, texture or text of its own', (after.created_before['All.lua'][0] - after.created_before['Polestar.lua'][0], after.created_before['All.lua'][1] - after.created_before['Polestar.lua'][1]), (0, 0))
check('A1 it adds no global', sorted(n for n in (w.globals() - w.globals_before) if 'olestar' in n.lower()), [])
check('A1 the record has no Polestar part and noted no error', (polestar_part(w) is None, w.char('.errors') is None, w.ev('BonhommeHUDState.lastError == nil')), (True, True, True))
w.clear(); w.slash('polestar')
check('A1 /bhud polestar says it is not installed and what it is', (w.said('Polestar is not installed'), w.said('free, open source levelling guide'), w.said('BonhommeHUD needs nothing from it')), (True, True, True))
w.clear(); w.slash('polestar look')
check('A1 /bhud polestar look without Polestar changes nothing and says so', w.said('Polestar is not loaded'), True)
w.clear(); w.slash('status')
check('A1 /bhud status has no Polestar line without Polestar', w.said('/bhud polestar'), False)
w.clear(); w.slash('help')
check('A1 /bhud help lists the command', w.said('/bhud polestar'), True)
check('A1 nothing in the file names a Polestar setting to write, a saved table of Polestar\'s, or a call that starts, skips or closes a step',
      [n for n in ('PolestarDB', 'PolestarCharDB', 'Polestar.Set(', 'SetGuide', 'ReplaceSteps', 'RegisterGuide', '"ui.skin"', 'SlashCmdList') if n in BRIDGE], [])
CODE = '\n'.join(line.split('--')[0] for line in BRIDGE.split('\n'))          # the file without its comments
check('A1 it has no OnUpdate, no timer and no frame of its own', [n for n in ('OnUpdate', 'C_Timer', 'NewTicker', 'RegisterEvent', 'SetScript') if n in CODE], [])

# ------------------------------------------------------------------------------------------- A2. the look is offered
# 1.14.0: the accent is the class colour. The mock's player is a paladin: the game's paladin pink, 0.96 0.55 0.73.
w = StateWorld(setup=WITH + '\nRAID_CLASS_COLORS = { PALADIN = { r = 0.96, g = 0.55, b = 0.73 } }')
check('A2 with Polestar: found, its two interfaces answer', (w.ev('NS.Polestar.Present()'), w.ev('select(2, NS.Polestar.Parts()) ~= nil'), w.ev('select(3, NS.Polestar.Parts()) ~= nil')), (True, True, True))
check('A2 one scheme and one skin are offered, once each, under the id "bonhomme"',
      (w.ev('ps.calls.RegisterScheme'), w.ev('ps.calls.RegisterSkin'), w.ev('ps.schemes.bonhomme ~= nil'), w.ev('ps.skins.bonhomme ~= nil'), w.ev('NS.Polestar.state.look')), (1, 1, True, True, True))
check('A2 both name BonhommeHUD as their addon and Skin API 2', (w.ev('ps.schemes.bonhomme.addon'), w.ev('ps.skins.bonhomme.addon'), w.ev('ps.schemes.bonhomme.api'), w.ev('ps.skins.bonhomme.api')), ('BonhommeHUD', 'BonhommeHUD', 2, 2))
need = ['bg', 'panel', 'panelAlt', 'sidebar', 'footer', 'sky', 'text', 'textDim', 'textMuted']
check('A2 the scheme gives the six grounds and the three text steps Polestar requires, each a colour, and nothing else',
      (sorted(k for k in need if w.ev('hex(ps.schemes.bonhomme.tokens.%s)' % k)), int(w.ev('(function() local n = 0 for _ in pairs(ps.schemes.bonhomme.tokens) do n = n + 1 end return n end)()'))), (sorted(need), 9))
check('A2 the design system\'s own ink and text (thebonhomme.com tokens.css, palette v2 option 6A: --bg, --fg, --fg-muted), and the class colour as the accent (1.14.0, it was mint)',
      (w.ev('ps.schemes.bonhomme.tokens.bg'), w.ev('ps.schemes.bonhomme.tokens.text'), w.ev('ps.schemes.bonhomme.tokens.textMuted'), w.ev('ps.schemes.bonhomme.accent')), ('#08091af7', '#e4e3f5', '#8d8cb0', '#f58cba'))
check('A2 the skin: accent in the class colour, mint kept as the success colour, tangerine the warning',
      (w.ev('ps.skins.bonhomme.tokens.accent'), w.ev('ps.skins.bonhomme.tokens.success'), w.ev('ps.skins.bonhomme.tokens.warning')), ('#f58cba', '#45e0a8', '#ff9300'))
check('A2 the scheme asks for the strict check: a palette that does not read is refused, not quietly changed', w.ev('ps.schemes.bonhomme.strict'), True)
check('A2 the skin stands on Polestar\'s own look and wears the scheme', (w.ev('ps.skins.bonhomme.base'), w.ev('ps.skins.bonhomme.scheme')), ('polestar', 'bonhomme'))
check('A2 the preset recommends no window background and outlined text, and only those', (w.ev('ps.skins.bonhomme.preset["ui.bgOpacity"]'), w.ev('ps.skins.bonhomme.preset["ui.fontOutline"]'),
      int(w.ev('(function() local n = 0 for _ in pairs(ps.skins.bonhomme.preset) do n = n + 1 end return n end)()'))), (0, 'outline', 2))
check('A2 no preset key is one Polestar refuses (behaviour sections, ui.skin)', [k for k in ('behavior', 'gear', 'talents', 'alts', 'party', 'lookup', 'routePlan', 'gamepad', 'dungeons', 'ui.skin') if w.ev('(function() for k in pairs(ps.skins.bonhomme.preset) do if k:sub(1, #%r) == %r then return true end end return false end)()' % (k, k))], [])
check('A2 the font falls back to Polestar\'s Inter when the interface\'s own cannot be loaded here', w.ev('ps.skins.bonhomme.font'), 'inter')
check('A2 offering it twice does nothing more', (w.ev('NS.Polestar.RegisterLook()'), w.ev('ps.calls.RegisterScheme'), w.ev('ps.calls.RegisterSkin')), (True, 1, 1))
check('A2 each spec is a new table each time (Polestar keeps what it is given)', w.ev('NS.Polestar.SchemeSpec() ~= NS.Polestar.SchemeSpec() and NS.Polestar.SchemeSpec().tokens ~= NS.Polestar.SchemeSpec().tokens'), True)

# -------------------------------------------------------------------------------------------- A3. the guide and step
check('A3 it listens to the three promised messages, one handler each', (w.ev('ps.calls.On'), sorted(w.ev('(function() local t = {} for k in pairs(ps.listeners) do t[#t + 1] = k end return table.concat(t, " ") end)()').split())), (3, ['GUIDE_CHANGED', 'STEP_CHANGED', 'TABS_CHANGED']))
check('A3 the login read files Polestar with no guide yet', (polestar_part(w, '.addon'), polestar_part(w, '.api'), polestar_part(w, '.skinApi'), polestar_part(w, '.guide') is None, polestar_part(w, '.skin')), ('0.4.5.1', 1, 2, True, 'polestar'))
w.advance(30); w.reset()
w.run('psOpen("forever/horde/04-hillsbrad", "Hillsbrad Foothills", 212, 34)')
check('A3 nothing is read in the moment a step changes', polestar_part(w, '.guide') is None, True)
w.advance(4)
check('A3 three seconds later the record holds the guide, its title, the step and the count',
      (polestar_part(w, '.guide'), polestar_part(w, '.title'), polestar_part(w, '.step'), polestar_part(w, '.of')), ('forever/horde/04-hillsbrad', 'Hillsbrad Foothills', 34, 212))
check('A3 that read made no call to the game but the version line', (w.calls('UnitName'), w.calls('GetMoney'), w.calls('skill'), w.calls('spell')), (0, 0, 0, 0))
n0 = int(w.ev('BonhommeHUDState.cost.parts.polestar.n'))
for i in range(35, 55):
    w.run('psFire("STEP_CHANGED", %d)' % i)
w.advance(4)
check('A3 twenty steps in a row cost one read, and the last step is the one kept', (int(w.ev('BonhommeHUDState.cost.parts.polestar.n')) - n0, polestar_part(w, '.step')), (1, 54))
w.run('combat = true'); w.fire('PLAYER_REGEN_DISABLED'); w.run('psFire("STEP_CHANGED", 60)'); w.advance(6)
check('A3 a step that changes in a fight is not read during the fight', polestar_part(w, '.step'), 54)
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED'); w.advance(3)
check('A3 and is read when the fight ends', polestar_part(w, '.step'), 60)
w.run('psFire("STEP_CHANGED", nil)'); w.advance(4)
check('A3 a finished guide: the id stays, the step is gone', (polestar_part(w, '.guide'), polestar_part(w, '.step') is None), ('forever/horde/04-hillsbrad', True))
w.run('ps.guide = nil psFire("GUIDE_CHANGED", nil)'); w.advance(4)
check('A3 no tab open: no guide, no title, no step', (polestar_part(w, '.guide') is None, polestar_part(w, '.title') is None, polestar_part(w, '.step') is None), (True, True, True))
w.run('ps.guide = { title = "The Barrens", steps = { {}, {}, {} } } psFire("TABS_CHANGED", { { guideId = "a", stepIndex = 9 }, { guideId = "forever/horde/02-barrens", stepIndex = 2 } }, 2)'); w.advance(4)
check('A3 the tabs message gives the active tab\'s guide and step', (polestar_part(w, '.guide'), polestar_part(w, '.step'), polestar_part(w, '.of')), ('forever/horde/02-barrens', 2, 3))
for bad in ('psFire("STEP_CHANGED", "seven")', 'psFire("STEP_CHANGED", {})', 'psFire("GUIDE_CHANGED", 42)', 'psFire("TABS_CHANGED", "x", 1)', 'psFire("TABS_CHANGED", {}, 3)', 'psFire("TABS_CHANGED", { "x" }, 1)'):
    w.run(bad)
w.advance(4)
check('A3 values of the wrong kind are dropped, with no error noted', (polestar_part(w, '.step') is None, polestar_part(w, '.guide') is None, w.ev('NS.Polestar.lastError == nil'), w.char('.errors') is None), (True, True, True, True))
w.run('psOpen("forever/horde/02-barrens", "The Barrens", 3, 2)'); w.fire('PLAYER_LOGOUT')
check('A3 the logout read keeps the last step without waiting', (polestar_part(w, '.guide'), polestar_part(w, '.step')), ('forever/horde/02-barrens', 2))
w.clear(); w.slash('state')
check('A3 /bhud state says it in one line', w.said('Polestar: The Barrens, step 2 of 3'), True)
w.clear(); w.slash('status')
check('A3 /bhud status says Polestar is loaded and where to ask', w.said('Polestar 0.4.5.1 is loaded') and w.said('(/bhud polestar)'), True)

# ------------------------------------------------------------------------------------------------ A4. /bhud polestar
w.clear(); w.slash('polestar')
check('A4 status: version, both interfaces, the guide and step, and that the skin is offered but not worn',
      (w.said('Polestar 0.4.5.1 is loaded. Its addon interface answers at version 1, its skin interface at version 2.'), w.said('guide: The Barrens (forever/horde/02-barrens), step 2 of 3'),
       w.said('the Bonhomme skin is offered, Polestar wears "polestar". Pick it under /polestar options, Look, Theme.')), (True, True, True))
w.clear(); w.slash('polestar look')
check('A4 look before the skin is picked: says to pick it, calls nothing', (w.said('pick the skin first'), w.ev('ps.calls.ApplySkinPreset')), (True, None))
w.run('ps.skin = "bonhomme"'); w.clear(); w.slash('polestar look')
check('A4 look with the skin picked but Polestar\'s settings never opened: says to open them once', w.said('open Polestar\'s settings once'), True)
w.clear(); w.slash('polestar look undo')
check('A4 look undo with nothing applied', w.said('nothing to undo'), True)
w.clear(); w.slash('polestar nonsense')
check('A4 an unknown word prints the usage', w.said('usage: /bhud polestar'), True)

w = StateWorld(setup=STANDIN + 'ps.options = true ps.skin = "bonhomme" InstallPolestar()\n')
w.clear(); w.slash('polestar')
check('A4 status once the skin is worn', w.said('look: Polestar wears the Bonhomme skin'), True)
w.clear(); w.slash('polestar look')
check('A4 look: Polestar\'s own preset call, for this skin, once', (w.ev('ps.calls.ApplySkinPreset'), w.ev('ps.applied'), w.said('no window background, outlined text')), (1, 'bonhomme', True))
w.clear(); w.slash('polestar look undo')
check('A4 look undo: Polestar\'s own undo', (w.ev('ps.calls.UndoSkinPreset'), w.ev('ps.applied == nil'), w.said('back as they were')), (1, True, True))
w.clear(); w.slash('polestar look sideways')
check('A4 look with a wrong word: usage, nothing called', (w.said('usage: /bhud polestar look'), w.ev('ps.calls.ApplySkinPreset')), (True, 1))

# ---------------------------------------------------------------------------------- A5. versions, refusals and faults
w = StateWorld(setup=STANDIN + 'ps.api = 2 InstallPolestar()\n')
w.run('psFire("GUIDE_CHANGED", "x")')
w.clear(); w.slash('polestar')
check('A5 an addon interface that is not version 1: no listening, said plainly, the skin still offered',
      (w.ev('ps.calls.On'), w.ev('NS.Polestar.state.listening'), w.said('Its addon interface is not version 1, so the guide step is not recorded'), w.ev('ps.skins.bonhomme ~= nil'), polestar_part(w, '.addon'), polestar_part(w, '.api') is None), (None, False, True, True, '0.4.5.1', True))
w = StateWorld(setup=STANDIN + 'ps.skinApi = 1 InstallPolestar()\n')
w.clear(); w.slash('polestar')
check('A5 a Skin API older than 2: no skin offered, said plainly, the steps still recorded',
      (w.ev('ps.calls.RegisterScheme'), w.said('it has no skin interface version 2'), w.ev('NS.Polestar.state.listening')), (None, True, True))
w = StateWorld(setup=STANDIN + 'ps.schemeRefused = "text on panelAlt falls short" InstallPolestar()\n')
w.clear(); w.slash('polestar')
check('A5 Polestar refuses the colours: no skin, the reason is passed on', (w.ev('ps.calls.RegisterSkin'), w.said('the Bonhomme skin is not offered (Polestar refused the colours: text on panelAlt falls short)')), (None, True))
w = StateWorld(setup=STANDIN + 'ps.schemeNote = "moved panel by 2" InstallPolestar()\n')
w.clear(); w.slash('polestar')
check('A5 Polestar accepts with a note: the note is shown', w.said('Polestar adjusted the colours so the text reads: moved panel by 2'), True)
w = StateWorld(setup=STANDIN + 'ps.schemeThrows = true ps.onThrows = true InstallPolestar()\n')
check('A5 both of Polestar\'s calls throw: BonhommeHUD still loads, logs in and records', (w.ev('type(SlashCmdList.BONHOMMEHUD)'), w.char('.level'), w.ev('NS.Polestar.state.listening'), w.ev('NS.Polestar.state.look')), ('function', 24, False, "Polestar's RegisterScheme failed"))
check('A5 the fault is kept where /bhud polestar shows it, not in the record', (w.ev('NS.Polestar.lastError ~= nil'), w.ev('BonhommeHUDState.lastError == nil')), (True, True))
w = StateWorld(setup=STANDIN + 'ps.engineThrows = true InstallPolestar()\n')
w.run('psFire("GUIDE_CHANGED", "forever/horde/02-barrens") psFire("STEP_CHANGED", 7)'); w.advance(4)
check('A5 the two reads past the promise fail: the id and the step are kept, title and count left out',
      (polestar_part(w, '.guide'), polestar_part(w, '.step'), polestar_part(w, '.title') is None, polestar_part(w, '.of') is None), ('forever/horde/02-barrens', 7, True, True))
w = StateWorld(setup=STANDIN + 'InstallPolestar() Polestar.Engine = nil Polestar.Theme.SkinId = nil\n')
w.run('psFire("GUIDE_CHANGED", "g") psFire("STEP_CHANGED", 1)'); w.advance(4)
check('A5 no Engine table and no SkinId at all: still the id and the step', (polestar_part(w, '.guide'), polestar_part(w, '.step'), polestar_part(w, '.skin') is None), ('g', 1, True))
w = StateWorld(setup=STANDIN + 'Polestar = "not a table"\n')
check('A5 a global named Polestar that is not a table counts as not there', (w.ev('NS.Polestar.Present()'), polestar_part(w) is None), (False, True))
w = StateWorld(setup=STANDIN + 'RXPGuides = {} RXP = {} InstallPolestar()\n')
w.clear(); w.slash('polestar')
check('A5 RestedXP is no longer looked for: its globals change nothing in /bhud polestar', (w.said('RestedXP'), w.said('RXP')), (False, False))

# ------------------------------------------------------------------------------- A6. Polestar loaded after BonhommeHUD
w = StateWorld(setup=STANDIN, login=False)
check('A6 loaded before Polestar: nothing offered yet', (w.ev('NS.Polestar.Present()'), w.ev('NS.Polestar.state.started')), (False, None))
w.run('InstallPolestar()'); w.login()
check('A6 the first read after login finds it: the skin is offered and the messages are heard', (w.ev('ps.skins.bonhomme ~= nil'), w.ev('NS.Polestar.state.listening'), polestar_part(w, '.addon')), (True, True, '0.4.5.1'))

# ------------------------------------------------------------------------------- A8. /bhud polestar slim (1.13.1)
w = StateWorld(setup=STANDIN + 'ps.stored = { ["ui.scale"] = 1.2 } InstallPolestar()\n')
w.clear(); w.slash('polestar slim')
SLIMV = {'ui.compact': True, 'ui.width': 260, 'guideWindow.padding': 8, 'guideWindow.rowSpacing': 2, 'ui.style': 'transparent', 'ui.backing': 'soft',
         'ui.scale': 0.85, 'ui.maxHeight': 0.3, 'guideWindow.idleAlpha': 0.6, 'ui.combat': 'hide'}
check('A8 /bhud polestar slim sets the ten window settings, through one batch', ({k: w.ev('Polestar.Get("%s")' % k) for k in SLIMV}, w.ev('ps.calls.Batch')), (SLIMV, 1))
check('A8 and says what it did and how to undo it', (w.said('compact, see-through'), w.said('/bhud polestar slim undo')), (True, True))
check('A8 the old values are kept, the scale LP had set and a mark for each default', (w.ev('BonhommeHUDDB.polestarSlim["ui.scale"]'), w.ev('BonhommeHUDDB.polestarSlim["ui.style"]')), (1.2, '<polestar default>'))
w.clear(); w.slash('polestar')
check('A8 /bhud polestar says the window is slim', w.said('window: slim'), True)
w.clear(); w.slash('polestar slim')
check('A8 slim twice keeps the first old values', w.ev('BonhommeHUDDB.polestarSlim["ui.scale"]'), 1.2)
w.clear(); w.slash('polestar slim undo')
check('A8 slim undo puts back exactly what was there: LP\'s scale, and nothing stored for the defaults', (w.ev('Polestar.GetStored("ui.scale")'), [k for k in SLIMV if k != 'ui.scale' and w.ev('Polestar.GetStored("%s")' % k) is not None], w.ev('BonhommeHUDDB.polestarSlim')), (1.2, [], None))
w.clear(); w.slash('polestar slim undo')
check('A8 a second undo has nothing to undo and says so', w.said('nothing to undo'), True)
w = StateWorld(setup=STANDIN + 'InstallPolestar()\n')
w.run('combat = true'); w.clear(); w.slash('polestar slim')
check('A8 not in a fight: nothing written', (w.said('not in a fight'), w.ev('ps.calls.Set')), (True, None))
w = StateWorld(setup=STANDIN + 'ps.defaults = { ["ui.compact"] = false } InstallPolestar()\n')
w.clear(); w.slash('polestar slim')
check('A8 a Polestar without one of the settings: nothing written, and the setting named', (w.said('has no setting ui.width'), w.ev('ps.calls.Set'), w.ev('BonhommeHUDDB.polestarSlim')), (True, None, None))
w = StateWorld(setup=STANDIN + 'ps.setThrows = "ui.scale" InstallPolestar()\n')
w.clear(); w.slash('polestar slim')
check('A8 a setting Polestar refuses: everything is put back and said', (w.said('everything was put back'), [k for k in SLIMV if w.ev('Polestar.GetStored("%s")' % k) is not None], w.ev('BonhommeHUDDB.polestarSlim')), (True, [], None))
w = StateWorld(setup=STANDIN + 'ps.noSettings = true InstallPolestar()\n')
w.clear(); w.slash('polestar slim')
check('A8 a Polestar without its settings calls: said, nothing done', w.said('has no Get call'), True)
w = StateWorld()
w.clear(); w.slash('polestar slim')
check('A8 without Polestar: said', w.said('Polestar is not loaded'), True)

# ------------------------------------------------------------------------------------- A7. from the game to the page
w = StateWorld(setup=WITH)
w.run('psOpen("forever/horde/04-hillsbrad", "Hillsbrad Foothills", 212, 34)'); w.advance(5); w.fire('PLAYER_LOGOUT')
TOOL = os.path.join(ROOT, 'tools', 'bhud_state.py')
with tempfile.TemporaryDirectory() as tmp:
    game = os.path.join(tmp, 'World of Warcraft', '_forever_')
    sv = os.path.join(game, 'WTF', 'Account', 'ACCOUNTNAME123', 'SavedVariables')
    os.makedirs(sv)
    open(os.path.join(sv, 'BonhommeHUD.lua'), 'w', encoding='utf-8').write('BonhommeHUDDB = {\n\t["enabled"] = true,\n}\n' + w.dump())
    out = os.path.join(tmp, 'state')
    run = subprocess.run([sys.executable, '-I', '-B', TOOL, '--find', game, out], capture_output=True, text=True)
    md = open(os.path.join(out, 'bonhomme-state.md'), encoding='utf-8').read() if run.returncode == 0 else run.stdout + run.stderr
    js = json.load(open(os.path.join(out, 'bonhomme-state.json.txt'), encoding='utf-8')) if run.returncode == 0 else {}
check('A7 the page a Claude session reads has the route line', '- **Polestar route:** "Hillsbrad Foothills" (forever/horde/04-hillsbrad), step 34 of 212 (Polestar 0.4.5.1, wearing the polestar look, read ' in md, True)
check('A7 the raw page carries the same part', (js.get('state', {}).get('characters', {}).get(ME, {}).get('polestar', {}).get('step'), js.get('state', {}).get('characters', {}).get(ME, {}).get('polestar', {}).get('guide')), (34, 'forever/horde/04-hillsbrad'))

# ------------------------------------------------------------------------------------- B. Polestar's own code
def find_clone():
    here = os.path.dirname(ROOT)
    for p in (os.environ.get('POLESTAR_SRC'), os.path.join(here, 'polestar'), os.path.join(here, 'fitzforge', 'polestar'), '/home/claude/fitzforge/polestar'):
        if p and os.path.isfile(os.path.join(p, 'addon', 'Polestar', 'Polestar.toc')) and os.path.isfile(os.path.join(p, 'tests', 'lua', 'wow_stub.lua')):
            return os.path.abspath(p)


def xml_files(path):
    base = os.path.dirname(path)
    text = re.sub(r'<!--[\s\S]*?-->', '', open(path, encoding='utf-8').read())
    out = []
    for kind, f in re.findall(r'<(Script|Include)\s+file\s*=\s*"([^"]+)"\s*/?>', text):
        target = os.path.join(base, f.replace('\\', '/'))
        out += xml_files(target) if (kind == 'Include' or target.lower().endswith('.xml')) else [target]
    return out


def toc_files(addons, name):
    base = os.path.join(addons, name)
    out = []
    for line in open(os.path.join(base, name + '.toc'), encoding='utf-8').read().splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        target = os.path.join(base, line.replace('\\', '/'))
        out += xml_files(target) if target.lower().endswith('.xml') else [target]
    return out


class Real:
    """Polestar's addon, every file of its .toc in order, on its own stand-in for the game; then BonhommeHUD's Polestar.lua."""

    def __init__(self, clone, bridge=True, shapes=False):
        addons, stubs = os.path.join(clone, 'addon'), os.path.join(clone, 'tests', 'lua')
        self.lua = L = LuaRuntime(unpack_returned_tuples=True)
        L.execute('package.path = ... .. package.path', stubs + '/?.lua;')
        L.execute('dofile(...)', os.path.join(stubs, 'wow_stub.lua'))
        L.execute('dofile(...)', os.path.join(stubs, 'stub_world.lua'))
        self.loader = L.eval('''function(name, files)
            local ns = {}
            for i = 1, #files do
                local chunk, err = loadfile(files[i]) if not chunk then error(err, 0) end
                stub.addonSources["@" .. files[i]] = name
                chunk(name, ns)
            end
            stub.addonLoaded(name)
            return ns end''')
        self.files = toc_files(addons, 'Polestar')
        self.loader('Polestar', L.table_from(self.files))
        options = toc_files(addons, 'Polestar_Options')
        # the settings window is load on demand: the game loads it when Polestar asks, and so does this
        L.eval('''function(files, load)
            local real = C_AddOns.LoadAddOn
            function C_AddOns.LoadAddOn(name)
                if name == "Polestar_Options" and files then local f = files files = nil load(name, f) return true, nil end
                return real(name) end end''')(L.table_from(options), self.loader)
        L.execute('stub.login()')
        if bridge:
            L.execute('NS = { State = { touched = 0 } } function NS.State.Touch(part) NS.State.touched = NS.State.touched + 1 NS.State.part = part return true end')
            for name in ('Round', 'Soft', 'Windows') if shapes else ():          # what gives its buttons their corners
                L.execute('NS.Core = { DB = function() return {} end } local f = assert(loadstring(..., "@%s.lua")); f("BonhommeHUD", NS)' % name, open(os.path.join(ADDON, name + '.lua'), encoding='utf-8').read())
            L.execute('local f = assert(loadstring(..., "@Polestar.lua")); f("BonhommeHUD", NS)', BRIDGE)

    def ev(self, expr): return self.lua.eval(expr)
    def run(self, code): self.lua.execute(code)


clone = find_clone()
if not clone:
    print('skip B: no Polestar clone found (set POLESTAR_SRC to one). Tier A ran; the real-code checks did not.')
    if '--require-real' in sys.argv[1:]:
        check('B a Polestar clone is there (--require-real)', False, True)
else:
    try:
        commit = subprocess.run(['git', '-C', clone, 'rev-parse', '--short', 'HEAD'], capture_output=True, text=True).stdout.strip() or '?'
    except OSError:
        commit = '?'
    toc_v = re.search(r'^## Version: (\S+)$', open(os.path.join(clone, 'addon', 'Polestar', 'Polestar.toc'), encoding='utf-8').read(), re.M).group(1)
    r = Real(clone)
    print('tier B: Polestar %s at commit %s, %d Lua files of its addon loaded' % (toc_v, commit, len(r.files)))
    check('B1 the real Polestar answers at addon interface 1 and Skin API 2 or later', (r.ev('Polestar.API.version'), r.ev('Polestar.Theme.API_VERSION >= 2')), (1, True))
    check('B1 BonhommeHUD finds both, and the documented calls it uses exist', (r.ev('select(2, NS.Polestar.Parts()) ~= nil'), r.ev('select(3, NS.Polestar.Parts()) ~= nil'),
          [n for n in ('Polestar.On', 'Polestar.Off', 'Polestar.Theme.RegisterScheme', 'Polestar.Theme.RegisterSkin', 'Polestar.Theme.SkinId', 'Polestar.API.IsItemNeeded', 'Polestar.Compat.IsOnQuest') if r.ev('type(%s)' % n) != 'function']), (True, True, []))
    check('B2 the real Polestar accepts the Bonhomme scheme under its strict legibility check, with no change asked, and the skin', (r.ev('NS.Polestar.state.look'), r.ev('NS.Polestar.state.lookNote == nil'), r.ev('NS.Polestar.lastError == nil')), (True, True, True))
    info = r.ev('Polestar.Theme.SkinInfo("bonhomme")')
    check('B2 it lists the skin as BonhommeHUD\'s, on its own look, wearing the scheme', (info and info['name'], info and info['addon'], info and info['base'], info and info['scheme'], info and info['builtin'], info and info['failed']), ('Bonhomme', 'BonhommeHUD', 'polestar', 'bonhomme', False, None))
    check('B2 and the scheme', (r.ev('Polestar.Theme.SchemeInfo("bonhomme").addon'), r.ev('Polestar.Theme.SchemeInfo("bonhomme").api')), ('BonhommeHUD', 2))
    check('B2 the picker offers it beside Polestar\'s own six', r.ev('(function() for _, c in ipairs(Polestar.Theme.SkinChoices()) do if c.value == "bonhomme" then return c.text .. "/" .. tostring(c.addon) end end end)()'), 'Bonhomme/BonhommeHUD')
    check('B2 Polestar measures the palette as readable (1 or more means every text role reads)', r.ev('Polestar.Theme.Legibility(Polestar.Theme.PaletteFor("bonhomme")) >= 1'), True)
    check('B2 a second BonhommeHUD offering the same id is refused by Polestar itself, which is why it is offered once', r.ev('(Polestar.Theme.RegisterSkin("bonhomme", NS.Polestar.SkinSpec()))'), False)
    check('B3 before it is picked Polestar wears its own look', (r.ev('Polestar.Theme.SkinId()'), r.ev('NS.Polestar.SkinInUse()')), ('polestar', 'polestar'))
    r.run('Polestar.Set("ui.skin", "bonhomme")')        # the player's pick under Look, Theme: made here by the test, never by the addon
    rgb = lambda e: tuple(round(v * 255) for v in r.lua.eval('function() return ' + e + ' end')()[:3])
    # Polestar keeps every text it draws readable: where one is not, on any of a look's six grounds, it darkens all six together by the least lightness that makes it so (its
    # Theme.lua, keepLegible, and SkinCheck.lua, legibleGrounds: fourteen halvings). So the ground to expect is the HUD's ink after that rule: worked out here from the
    # ink this addon hands over, with Polestar's own measure of what reads and its own step of lightness. Were the ink readable as it is, that would be the ink itself
    GROUNDS = list(r.ev('Polestar.Theme.GROUNDS').values())
    ink = {k: tuple(int(str(r.ev('NS.Polestar.SchemeSpec().tokens.%s' % k))[i:i + 2], 16) for i in (1, 3, 5)) for k in GROUNDS}
    moved = r.lua.eval('''function(ink) local T, P = Polestar.Theme, {} for k, v in pairs(Polestar.Theme.PaletteFor("bonhomme")) do P[k] = v end
        local function at(d) for _, k in ipairs(T.GROUNDS) do P[k] = d == 0 and { ink[k][1] / 255, ink[k][2] / 255, ink[k][3] / 255, 1 } or T.Shifted({ ink[k][1] / 255, ink[k][2] / 255, ink[k][3] / 255, 1 }, d) end return T.Legibility(P) >= 1 end
        if not at(0) then local lo, hi = -1, 0 for _ = 1, 14 do local mid = (lo + hi) / 2 if at(mid) then lo = mid else hi = mid end end at(lo) end
        return P end''')(r.lua.table_from({k: r.lua.table_from(v) for k, v in ink.items()}))
    drawn = {k: tuple(round(moved[k][i] * 255) for i in (1, 2, 3)) for k in GROUNDS}
    # Polestar.lua is loaded alone here, without BonhommeHUD.lua's Highlight: the accent is its fallback, magnesium #DCDCE4
    check('B3 once picked, the real theme draws in the HUD\'s ink and text, and the accent (here the fallback: no class colour without BonhommeHUD.lua)', (r.ev('Polestar.Theme.SkinId()'), rgb('Polestar.Theme.Color("bg")'), rgb('Polestar.Theme.Color("text")'), rgb('Polestar.Theme.Color("textMuted")'), rgb('Polestar.Theme.Accent()')),
          ('bonhomme', drawn['bg'], (0xe4, 0xe3, 0xf5), (0x8d, 0x8c, 0xb0), (0xdc, 0xdc, 0xe4)))
    check('B3 ... all six of its grounds, moved together by that rule', {k: rgb('Polestar.Theme.Color("%s")' % k) for k in GROUNDS}, drawn)
    r.run('''local spec = NS.Polestar.SkinSpec() told = select(2, Polestar.Theme.RegisterSkin("bonhomme-as-it-is", spec))
        spec = NS.Polestar.SkinSpec() spec.tokens.danger = nil untold = select(2, Polestar.Theme.RegisterSkin("bonhomme-without-its-red", spec)) Polestar.Set("ui.skin", "bonhomme-without-its-red")''')
    check('B3 ... and one colour is the reason, as Polestar says itself: the HUD\'s red on the lightest panel. With Polestar\'s own red it draws in the HUD\'s ink to the digit',
          (str(r.ev('told')).startswith('danger on panelAlt reads 4.1:1, needs 4.5:1; the grounds were darkened'), r.ev('untold'), {k: rgb('Polestar.Theme.Color("%s")' % k) for k in GROUNDS}), (True, None, {k: v for k, v in ink.items()}))
    r.run('Polestar.Set("ui.skin", "bonhomme")')
    check('B3 and has not marked the skin as failed', r.ev('Polestar.Theme.SkinInfo("bonhomme").failed'), None)
    said = []
    r.lua.eval('function(f) SAY = f end')(lambda m: said.append(str(m)))
    alpha0 = r.ev('Polestar.Theme.GroundAlpha()')
    r.run('NS.Polestar.Command("look", SAY)')
    if not any('no window background' in m for m in said):      # the preset call comes with the settings window: open it as the player would
        said.clear()
        r.run('C_AddOns.LoadAddOn("Polestar_Options")')
        r.run('NS.Polestar.Command("look", SAY)')
    check('B4 /bhud polestar look: the real preset call takes the window background away and outlines the text',
          (alpha0, r.ev('Polestar.Theme.GroundAlpha()'), r.ev('Polestar.Get("ui.fontOutline")'), r.ev('Polestar.Theme.SkinPresetApplied()'), any('no window background' in m for m in said)), (0.94, 0, 'outline', 'bonhomme', True))
    said.clear(); r.run('NS.Polestar.Command("look undo", SAY)')
    check('B4 /bhud polestar look undo: both are back as they were', (r.ev('Polestar.Theme.GroundAlpha()'), r.ev('Polestar.Theme.SkinPresetApplied()'), any('back as they were' in m for m in said)), (0.94, None, True))
    # a guide of the test's own making, through the documented planner calls; nothing of Polestar's guides is used
    r.run('''Polestar.Lookup.RegisterPlanner("bonhommetest", function(id)
        return { title = "Bonhomme test route " .. id, steps = {
            { title = "First", goals = { { t = "goto", map = 1413, x = 51.9, y = 29.9 } } },
            { title = "Second", goals = { { t = "goto", map = 1413, x = 63.0, y = 37.1 } } },
            { title = "Third", goals = { { t = "goto", map = 1413, x = 45.5, y = 59.1 } } } } } end)
        local g, why = Polestar.Lookup.BuildGuide("bonhommetest", "one")
        built = g and g.id or why
        registered = g and Polestar.RegisterGuide(g)
        NS.State.touched = 0
        shown = g and Polestar.Engine.SetGuide(g.id)''')
    check('B5 the real Polestar builds, registers and shows a guide made by the test', (r.ev('built'), r.ev('registered'), r.ev('shown')), ('lookup/bonhommetest/one', True, True))
    check('B5 its real GUIDE_CHANGED and STEP_CHANGED reach BonhommeHUD', (r.ev('NS.Polestar.state.guide'), r.ev('type(NS.Polestar.state.step)'), r.ev('NS.State.touched >= 1'), r.ev('NS.State.part')), ('lookup/bonhommetest/one', 'number', True, 'polestar'))
    snap = r.ev('NS.Polestar.Snapshot()')
    check('B5 the snapshot the record keeps: id, title and count from the real engine, the real version line', (snap['guide'], snap['title'], snap['of'], snap['api'], snap['skin'], snap['step'] == r.ev('Polestar.Engine.GetStepIndex()')),
          ('lookup/bonhommetest/one', 'Bonhomme test route one', 3, 1, 'bonhomme', True))
    said.clear(); r.run('NS.Polestar.Command("", SAY)')
    check('B5 /bhud polestar reads it back', (any('guide: Bonhomme test route one (lookup/bonhommetest/one), step' in m for m in said), any('look: Polestar wears the Bonhomme skin' in m for m in said)), (True, True))
    check('B6 the real IsItemNeeded answers true or false for a number, never nil or an error (what BonhommeGuide\'s tidy asks)', (r.ev('Polestar.API.IsItemNeeded(6948)'), r.ev('Polestar.API.IsItemNeeded("x")')), (False, False))
    said.clear(); r.run('BonhommeHUDDB = {} Polestar.Set("ui.width", 380)')
    r.run('NS.Polestar.Command("slim", SAY)')
    check('B7 /bhud polestar slim on the real Polestar: its own settings now read the slim window', {k: r.ev('Polestar.Get("%s")' % k) for k in SLIMV}, SLIMV)
    check('B7 each value is one the real settings window offers (inside its sliders and lists)', (0.6 <= r.ev('Polestar.Get("ui.scale")') <= 1.6, 0.3 <= r.ev('Polestar.Get("ui.maxHeight")') <= 1, 0.1 <= r.ev('Polestar.Get("guideWindow.idleAlpha")') <= 1), (True, True, True))
    said.clear(); r.run('NS.Polestar.Command("slim undo", SAY)')
    check('B7 slim undo on the real Polestar: the width LP had (380) is back and the rest hold nothing of their own',
          (r.ev('Polestar.Get("ui.width")'), [k for k in SLIMV if k != 'ui.width' and r.ev('Polestar.GetStored("%s")' % k) is not None]), (380, []))
    check('B6 nothing in all of this left a fault on BonhommeHUD\'s side', r.ev('NS.Polestar.lastError == nil'), True)

    # 24 Dec 2026: its own buttons and its flight timer in the shape of the rest (Windows.lua), through the real skin interface
    r = Real(clone, shapes=True)
    r.run('''NS.Polestar.RegisterLook() Polestar.Set("ui.skin", "bonhomme")
        B, T = PolestarTargetButton, PolestarFlightTimer
        function drawn(f) local n = 0 for _, t in ipairs(f.psBorder) do if t:IsShown() then n = n + 1 end end return n end''')
    ours = lambda: (r.ev('NS.Windows.Radius(B) ~= nil'), r.ev('drawn(B)'), r.ev('B.Bg:IsShown()'), r.ev('drawn(T)'))          # noqa: E731
    r.run('Polestar.Set("buttons.border", true)')
    check('B8 the real Polestar hands over its buttons and its flight timer: their square lines and ground are gone, our shape is there', (ours(), r.ev('B.Icon.mask ~= nil'), r.ev('NS.Windows.Radius(T)')), ((True, 0, False, 0), True, 8))
    r.run('T:Show()')
    check('B8 ... and the line along the foot of the timer is cut', (r.ev('T.Progress.Track.mask ~= nil'), r.ev('T.Progress.Fill.mask ~= nil')), (True, True))
    r.run('B:Show() B:GetScript("OnEnter")(B)')
    check('B8 the mouse on a button: its border gets a colour that is not see-through, which is how ours knows', (r.ev('select(4, B.psBorder[1]:GetVertexColor())'), r.ev('drawn(B)')), (1, 0))
    r.run('B:GetScript("OnLeave")(B)')
    check('B8 ... and off it: see-through, so ink', r.ev('select(4, B.psBorder[1]:GetVertexColor()) < 1'), True)
    r.run('Polestar.Set("ui.skin", "polestar")')
    check('B8 its own look picked: all of its own is back', ours()[1:], (4, True, 4))
    r.run('Polestar.Set("ui.skin", "bonhomme")')
    check('B8 ours again: ours', ours()[1:], (0, False, 0))
    check('B8 no fault, and the skin is not marked as failed', (r.ev('NS.Soft.lastError and NS.Soft.lastError.text'), r.ev('NS.Polestar.lastError and NS.Polestar.lastError.text'), r.ev('Polestar.Theme.SkinInfo("bonhomme").failed')), (None, None, None))

finish()
