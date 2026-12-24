"""BonhommeHUD: every command and every event, thrown at the addon with good and bad input, must never raise.

The last pass of 15 Dec 2026. The other test files each prove one part does what it says; this one proves no part
breaks, whatever is typed and whatever the game sends. The whole .toc is loaded as the client loads it, then:

  1. every /bhud command on docs/WOW_UI_COMMANDS.md plus each command head with junk behind it (nan, inf, %, a colour
     code cut short, quotes, brackets), for the priest, the paladin and the shaman, out of combat, in combat and with
     no ElvUI. After each command the frame timers run. No Lua error, no "hit an error" line, no fault kept;
  2. every event any frame of the addon waits for, fired with eleven odd argument lists (nothing, secret values,
     tables, numbers, other units), on the usual client, on a client with the optional calls taken away, and on one
     where the game answers secret values. Same bar;
  3. the junk numbers leave nothing in the saved settings the game could not write back (no nan, no infinity).
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

BASE = ['', 'status', 'help', '?', 'h', 'help swing', 'help zzz', 'check', 'check all', 'check nope', 'doctor',
        'mac', 'laptop', 'desk', 'external', 'tv', 'couch', 'pvp', '1', 'hud', '2', 'hud2', 'apply', 'revert',
        'friendly', 'friendly on', 'friendly off', 'friendly city', 'friends on', 'colors', 'colors apply', 'colors undo', 'colours', 'color', 'plates', 'plates apply', 'plates undo', 'plates on', 'plates check', 'plates off',
        'bars', 'bars apply', 'bars undo', 'bar', 'cast', 'cast apply', 'cast undo', 'castbar', 'lowhp', 'lowhp on', 'lowhp off', 'lowhp 35', 'lowhp test', 'low',
        'trim', 'trim undo', 'trim force', 'small', 'untrim',
        'portrait', 'portrait status', 'portrait elvui', 'portrait elvui status', 'portrait elvui off', 'portrait elvui undo', 'portrait on', 'portrait off', 'portrait auto',
        'portrait style square', 'portrait style bar', 'portrait size 1.5', 'portrait swap', 'portrait alpha 0.5', 'portrait zoom 0.5', 'portrait color on', 'portrait color off',
        'portrait offset 0.1 0.2', 'portrait facing auto', 'portrait facing in', 'portrait facing out', 'portrait turn 20', 'portrait flip', 'portrait tot on', 'portrait tot off',
        'portrait idle on', 'portrait idle off', 'portraits',
        'swing', 'wand', 'swing on', 'swing off', 'swing auto', 'wand on', 'wand off', 'wand auto', 'swing test', 'wand test', 'swing height 12', 'swing title on', 'swing title off',
        'swing time on', 'swing time off', 'swings', 'swing status',
        'fps', 'fps reset', 'perf', 'smooth', 'quiet', 'loud', 'panels', 'panels 0', 'panels 50', 'panels 100',
        'bless', 'bless help', 'bless me might', 'bless me kings', 'bless me auto', 'bless me', 'bless class druid might', 'bless class druid auto', 'bless set kings', 'bless set auto',
        'bless round on', 'bless round off', 'bless plates', 'bless plates on', 'bless plates off', 'bless on', 'bless off', 'bless show always', 'bless show needed',
        'bless unlock', 'bless lock', 'bless keys on', 'bless keys off', 'bless alpha', 'blessings', 'blessing',
        'plan', 'gold', 'plan on', 'plan off', 'plan report', 'plan herbs', 'plan pace', 'plan unlock', 'plan lock', 'plan reset', 'plan help', 'plan toggle',
        'state', 'record', 'state now', 'state cost', 'state on', 'state off', 'state status',
        'polestar', 'polestar slim', 'polestar slim undo', 'polestar look', 'polestar look undo', 'polestar status',
        'sync check', 'sync all', 'sync', 'sync undo', 'sync use Bonhomme-HUD', 'sync auto off', 'sync auto on', 'uniform',
        'all check', 'all', 'all auto off', 'all auto on', 'everything', 'all status']
JUNK = ['nan', 'inf', '-inf', '-1', '1e309', '0x10', '%s', '%', '|cff', 'on off', '   ', 'a b c d', '999999999999', '-0', '.', '[', ']', '(', '%d%d', 'élan', '\\', '"', "'"]
HEADS = sorted({c.split(' ')[0] for c in BASE if c} | {' '.join(c.split(' ')[:2]) for c in BASE if len(c.split(' ')) > 2})
FUZZ = [h + ' ' + j for h in HEADS for j in JUNK] + JUNK
BAD = re.compile(r'hit an error|failed:|stopped after|attempt to|\.lua:\d+')

HELPERS = '''errs = {}
function tryit(m) local ok, e = pcall(SlashCmdList["BONHOMMEHUD"], m) if not ok then errs[#errs+1] = m .. " => " .. tostring(e) end end
function runframes(n) for i = 1, n do for _, f in ipairs(frames) do local u = f.scripts.OnUpdate if u and f.shown ~= false then local ok, e = pcall(u, f, 0.02) if not ok then errs[#errs+1] = "OnUpdate => " .. tostring(e) end end end clock = clock + 0.02 end end
function sweep(list) for _, m in ipairs(list) do tryit(m) runframes(3) local ok, e = pcall(advance, 0.3) if not ok then errs[#errs+1] = m .. " timers => " .. tostring(e) end end end
function barrage(args)
  local seen, names = {}, {}
  for _, f in ipairs(frames) do for e in pairs(f.ev) do if not seen[e] and e ~= "ADDON_LOADED" then seen[e] = true names[#names+1] = e end end end
  table.sort(names)
  for _, e in ipairs(names) do for _, a in ipairs(args) do
    local ok, err = pcall(fire, e, a[1], a[2], a[3], a[4]) if not ok then errs[#errs+1] = e .. " => " .. tostring(err) end
  end end
  local ok, err = pcall(advance, 30) if not ok then errs[#errs+1] = "timers => " .. tostring(err) end
  return #names
end
function badnumbers(t, depth, seen)
  depth, seen = depth or 1, seen or {}
  if depth > 8 or seen[t] then return 0 end
  seen[t] = true
  local n = 0
  for _, v in pairs(t) do
    if type(v) == "number" and (v ~= v or v == math.huge or v == -math.huge) then n = n + 1 elseif type(v) == "table" then n = n + badnumbers(v, depth + 1, seen) end
  end
  return n
end
'''
ARGS = 'barrage({ {}, { "player" }, { "target" }, { SECRET, SECRET, SECRET }, { 1, 2, 3 }, { "player", "x", 8092 }, { {}, {} }, { true }, { "nameplate1", nil, 1 }, { 16 }, { -1, 99 } })'
# a client without the calls the addon treats as optional
STRIP = '''for _, n in ipairs({ "C_Container", "C_SkillInfo", "C_SpellBook", "C_QuestLog", "C_Reputation", "C_AuctionHouse", "C_TradeSkillUI", "C_Map", "C_Item",
  "GetInventoryItemID", "GetInventoryItemLink", "GetInventoryItemQuality", "UnitStat", "UnitArmor", "UnitPowerMax", "UnitAttackPower", "GetBuildInfo", "UnitRace", "UnitFactionGroup",
  "GetXPExhaustion", "IsResting", "GetRealZoneText", "GetZoneText", "GetSubZoneText", "GetBindLocation", "IsInInstance", "RequestTimePlayed", "debugprofilestop", "GetNormalizedRealmName",
  "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "STANDARD_TEXT_FONT", "hooksecurefunc", "GetPhysicalScreenSize", "C_Spell", "GetMoney", "UnitXP", "UnitXPMax", "UnitLevel",
  "UnitHealth", "UnitHealthMax", "MAX_ACCOUNT_MACROS", "MAX_CHARACTER_MACROS", "CLASS_ICON_TCOORDS", "RAID_CLASS_COLORS", "issecretvalue", "C_EventUtils", "C_AddOns", "GetAddOnMetadata",
  "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage" }) do _G[n] = nil end
'''
# a client that answers secret values where the addon reads numbers and names
SECRETS = '''for _, n in ipairs({ "UnitLevel", "UnitXP", "UnitXPMax", "GetMoney", "UnitHealth", "UnitHealthMax", "UnitRace", "UnitFactionGroup", "GetXPExhaustion", "IsResting", "GetRealZoneText",
  "GetSubZoneText", "UnitStat", "UnitArmor", "UnitPowerMax", "UnitAttackPower", "UnitExists", "UnitIsVisible", "InCombatLockdown" }) do _G[n] = function() return SECRET, SECRET, SECRET end end
function UnitClass(u) return SECRET, units.player.class end
'''


def world(cls, setup='', pre=''):
    # 1.27.0: a client that lets the console keys bind, so their code runs here too
    w = StateWorld(setup='units.player.class = "%s"\nfunction SetOverrideBindingClick() end function ClearOverrideBindings() end\n' % cls + setup)
    w.run(HELPERS)
    if pre:
        w.run(pre)
    return w


# the faults each part keeps for itself when it catches its own error (what /bhud check reads)
KEPT = '''(function()
  local out, h = {}, NS.Core.Health()
  local function add(name, v) if v then out[#out + 1] = name .. ": " .. tostring(v) end end
  add("portrait", h.portraitFault) add("lowhp", h.lowhpFault)
  add("swing stopped", NS.Swing.S.fault) add("swing skipped", NS.Swing.S.errSaid)
  add("bless", NS.Bless.Stopped() and (NS.Bless.fault or "stopped")) add("plan", NS.Plan.fault)
  add("record", BonhommeHUDState and BonhommeHUDState.lastError and BonhommeHUDState.lastError.text)
  add("polestar", NS.Polestar.lastError and NS.Polestar.lastError.text)
  add("keys", NS.Keys.lastError and NS.Keys.lastError.text)
  return table.concat(out, " | ")
end)()'''


def outcome(w):
    """(Lua errors that got out, printed lines that report a fault, faults a part caught and kept)."""
    errs = [str(e)[:200] for e in w.ev('errs').values()]
    bad = sorted({str(l)[:200] for l in w.ev('printed').values() if BAD.search(str(l))})
    return (errs, bad, str(w.ev(KEPT))[:300])


CLEAN = ([], [], '')
n_cmds = len(BASE) + len(FUZZ)

# 1. every command -----------------------------------------------------------------------------------------------------
for cls in ('PRIEST', 'PALADIN', 'SHAMAN'):
    for label, setup, pre in (('out of combat', '', ''), ('in combat', '', 'combat = true'), ('no ElvUI', 'ElvUI = nil ElvDB = nil\n', '')):
        w = world(cls, setup, pre)
        w.ev('sweep')(w.lua.table_from(BASE + FUZZ))
        check('1 %s, %s: %d commands, no error, no fault line, no fault kept' % (cls.lower(), label, n_cmds), outcome(w), CLEAN)
        # 3. nothing the game could not save
        check('3 %s, %s: no nan and no infinity left in the saved settings' % (cls.lower(), label), int(w.ev('badnumbers(BonhommeHUDDB)')), 0)

# 2. every event -------------------------------------------------------------------------------------------------------
for cls in ('PRIEST', 'PALADIN', 'SHAMAN'):
    for label, setup in (('the usual client', ''), ('optional calls taken away', STRIP), ('secret values', SECRETS)):
        w = world(cls, setup)
        n = int(w.ev(ARGS))
        check('2 %s, %s: more than 60 events, each with 11 argument lists' % (cls.lower(), label), n > 60, True)
        check('2 %s, %s: no error, no fault line, no fault kept' % (cls.lower(), label), outcome(w), CLEAN)
        w.run('errs = {}')
        w.ev('sweep')(w.lua.table_from(['status', 'check', 'check all', 'swing', 'bless', 'plan', 'plan report', 'state', 'state now', 'polestar', 'fps', 'portrait status']))
        check('2 %s, %s: the status commands still answer afterwards' % (cls.lower(), label), outcome(w), CLEAN)

# 4. the bar itself: a fault put in on purpose is seen ------------------------------------------------------------------
w = world('PALADIN', pre='function UnitIsDeadOrGhost() error("planted in the game") end')
w.ev(ARGS)
got = outcome(w)
check('4 a game call that raises inside an event handler is seen by this test: the fault line and the fault kept',
      (any('low-health edge hit an error' in l for l in got[1]), 'lowhp: ' in got[2] and 'planted in the game' in got[2]), (True, True))
w = world('PALADIN', pre='SlashCmdList["BONHOMMEHUD"] = function(m) error("planted in the command") end')
w.ev('sweep')(w.lua.table_from(['status']))
check('4 a command that raises is seen by this test', len(outcome(w)[0]), 1)

finish()
