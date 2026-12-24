"""BonhommeHUD 1.16.0, the last pass of 15 Dec 2026: the six fixes, the quieter handlers, /bhud check, /bhud help WORD.


What it proves, in the state-record mock (the whole .toc loaded as the client loads it):
  1. fixes: the gold plan counts the reagent bag; /bhud revert puts the UI scale back when the old ElvUI profile is
     gone; /bhud state on does not book the gold that moved while the record was off; the gold plan is not redrawn by
     strangers' casts; its first-login default survives a name the game gives late; "nan" is refused wherever a number
     is typed;
  2. quieter: unit events reach the addon for your own unit only; idle swing bars read nothing; the portrait handler
     does nothing while the portrait is off;
  3. /bhud check: a clean client says so; a missing call, a missing event, a file that did not load, files of two
     versions, a fault kept by a part and a number the game cannot save are each named; the result is kept in the
     record only while the record is on; the event list it checks is the list the addon registers;
  4. /bhud help WORD and the "did you mean" of a mistyped command.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

PRIEST = 'units.player.class = "PRIEST"\nsurname = "Entropic"\n'
PALADIN = 'units.player.class = "PALADIN"\n'
TICKS = 'function frameticks(n) for i = 1, n do for _, f in ipairs(frames) do local u = f.scripts.OnUpdate if u and f.shown ~= false then u(f, 0.1) end end clock = clock + 0.1 end end'


def lines(w):
    return [str(x) for x in w.ev('printed').values()]


def has(w, text):
    return any(text in l for l in lines(w))


# 1. the fixes ---------------------------------------------------------------------------------------------------------
w = StateWorld(setup=PRIEST + 'skills[#skills+1] = { "Herbalism", false, 100, 150, 182 }\nbags[0] = { size = 16 } bags[5] = { size = 6, [1] = { 2447, 20, 1, "Peacebloom" }, [2] = { 765, 10, 1, "Silverleaf" } }\n')
check('1 gold plan: 30 herbs in the reagent bag (bag 5) are counted', w.ev('select(3, NS.Plan.BagHerbs())'), 30)
w.run('bags[2] = { size = 6, [1] = { 2447, 5, 1, "Peacebloom" } }')
check('1 gold plan: and 5 more in an ordinary bag make 35', w.ev('select(3, NS.Plan.BagHerbs())'), 35)
check('1 gold plan: the last bag read is the reagent bag, never past 12', (w.ev('NS.Plan.LastBag()') >= 5, w.ev('NS.Plan.LastBag()') <= 12), (True, True))

w = StateWorld(setup=PRIEST + 'ElvDB.profiles["Bonhomme-Merged"] = nil\n')
before = w.ev('ElvDB.global.general.UIScale')
w.slash('desk')
w.advance(1)
check('1 revert: a screen command changed the UI scale and kept the old one', (w.ev('ElvDB.global.general.UIScale') != before, w.ev('BonhommeHUDDB.prevScale')), (True, before))
w.slash('revert')
w.slash('revert')
check('1 revert with the old ElvUI profile gone: the UI scale is back all the same, and said so',
      (w.ev('ElvDB.global.general.UIScale'), w.ev('BonhommeHUDDB.prevScale'), has(w, 'ElvUI UI scale back to')), (before, None, True))

w = StateWorld(setup=PRIEST)
w.slash('state off')
w.money(50000)
w.slash('state on')
w.advance(30)
w.money(100)
w.advance(5)
gold = w.char('.gold', 'Bonhomme Entropic')
got = sum(int(v.got or 0) for d in gold for v in dict(gold[d]).values())
check('1 record: 5g that moved while the record was off is not booked when it comes back on (only the 1s after it)', got, 100)

w = StateWorld(setup=PRIEST + 'bags[0] = { size = 16 } for b = 1, 4 do bags[b] = { size = 16 } end\n')
w.run(TICKS)
w.ev('frameticks')(50)
w.reset()
for i in range(100):
    w.fire('UNIT_SPELLCAST_SUCCEEDED', 'nameplate3', 'x', 8092)
    w.ev('frameticks')(1)
check('1 gold plan: 100 casts by a stranger over 10 s read no bag and no skill', (w.calls('container'), w.calls('skill')), (0, 0))

w = StateWorld(setup=PRIEST + 'local real = UnitName nameReady = false function UnitName(...) if not nameReady then return nil end return real(...) end\n', login=False)
w.fire('ADDON_LOADED', 'BonhommeHUD')
w.fire('PLAYER_LOGIN')
w.run('nameReady = true')
w.fire('PLAYER_ENTERING_WORLD')
w.advance(12)
check('1 gold plan: a name the game gives only after PLAYER_LOGIN still gets the first-login default', w.ev('BonhommeHUDDB.plan.chars["Bonhomme Entropic"] and BonhommeHUDDB.plan.chars["Bonhomme Entropic"].on'), True)

w = StateWorld(setup=PRIEST)
for cmd in ('lowhp nan', 'lowhp inf', 'portrait alpha nan', 'portrait size nan', 'portrait zoom inf', 'portrait turn nan', 'portrait offset nan nan', 'panels nan', 'swing height nan',
            'haptics size nan', 'haptics size inf', 'haptics low nan', 'haptics low -inf'):   # 1.18.0: the haptics numbers too
    w.slash(cmd)
bad = w.ev('''(function() local n = 0 local function walk(t, d) if d > 8 then return end for _, v in pairs(t) do
  if type(v) == "number" and (v ~= v or v == math.huge or v == -math.huge) then n = n + 1 elseif type(v) == "table" then walk(v, d + 1) end end end
  walk(BonhommeHUDDB, 1) return n end)()''')
check('1 "nan" and "inf" typed where a number goes are refused: none saved', int(bad), 0)

# 2. quieter -----------------------------------------------------------------------------------------------------------
w = StateWorld(setup=PALADIN)
w.run(TICKS)
own = w.ev('''(function() local n, all = 0, 0 for _, f in ipairs(frames) do for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_ATTACK_SPEED" }) do
  if f.ev[e] then all = all + 1 if f.unitEv and f.unitEv[e] and f.unitEv[e].player then n = n + 1 end end end end return n .. " of " .. all end)()''')
n, total = [int(x) for x in own.split(' of ')]
check('2 health, attack speed and the gold plan\'s cast event are asked for your own unit only (%s registrations)' % own, (n >= 4, total - n <= 2), (True, True))
w.run('delivered = 0')
for i in range(40):
    w.fire('UNIT_HEALTH', 'nameplate%d' % (i % 10 + 1))
    w.fire('UNIT_MAXHEALTH', 'raid%d' % (i % 10 + 1))
    w.fire('UNIT_ATTACK_SPEED', 'target')
check('2 120 health and speed events of other units wake no handler of the addon', int(w.ev('delivered')), 0)
w.run('delivered = 0')
w.fire('UNIT_HEALTH', 'player')
check('2 your own health event still does', int(w.ev('delivered')) >= 1, True)

w.advance(20)
w.ev('frameticks')(5)
w.run('NS.Swing.S.idle = 0')
w.reset()
w.ev('frameticks')(100)
check('2 swing bars with nothing to show: 100 frames go the short way', int(w.ev('NS.Swing.S.idle')) >= 100, True)
w.slash('swing test')
w.run('NS.Swing.S.idle = 0')
w.ev('frameticks')(10)
check('2 and a bar on screen is drawn the full way', int(w.ev('NS.Swing.S.idle')), 0)

w = StateWorld(setup=PALADIN)
w.slash('portrait off')
w.advance(5)
t0 = int(w.ev('#timers'))
for ev, unit in (('PLAYER_TARGET_CHANGED', None), ('PLAYER_FOCUS_CHANGED', None), ('UNIT_TARGET', 'target'), ('UNIT_MODEL_CHANGED', 'target'), ('UNIT_PORTRAIT_UPDATE', 'target')) * 10:
    w.fire(ev, unit) if unit else w.fire(ev)
check('2 portrait off: 50 target, focus and model events start no timer', int(w.ev('#timers')) - t0, 0)

# 3. /bhud check -------------------------------------------------------------------------------------------------------
# a client with every call the addon looks for, and one that can be asked about its events
FULL = '''local function stub() end
for _, c in ipairs(NS.Check.CALLS) do local any for _, n in ipairs(c[3]) do if type(NS.Check.Path(n)) == "function" then any = true end end
  if not any then local n = c[3][#c[3]] local space, fn = n:match("^([%w_]+)%.([%w_]+)$")
    if space then _G[space] = _G[space] or {} _G[space][fn] = stub else _G[n] = stub end end end
C_EventUtils = { IsEventValid = function(e) return e ~= GONE end }
'''
w = StateWorld(setup=PALADIN)
w.run(FULL)
r = w.ev('NS.Check.Run()')
check('3 a client with every call and event: no problem, every part, call and event counted',
      (r.ok, len(list(r.problems.values())), r.partsLoaded, r.parts, r.callsFound == r.calls, r.eventsAsked, len(list(r.missingEvents.values()))), (True, 0, 26, 26, True, True, 0))
check('3 the version it reports is the .toc\'s', (r.version, r.version == w.ev('NS.State.VERSION'), r.version == w.ev('NS.Polestar.VERSION')), (open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'addons', 'BonhommeHUD', 'BonhommeHUD.toc'), encoding='utf-8').read().split('## Version: ')[1].split('\n')[0], True, True))
w.clear()
w.slash('check')
check('3 /bhud check on it: one summary line, "nothing broken" or "all good", kept in the record',
      (sum(1 for l in lines(w) if 'check, version' in l), has(w, 'nothing broken') or has(w, 'all good'), has(w, 'Kept in the record')), (1, True, True))
kept = w.ev('BonhommeHUDState.check')
check('3 what is kept: plain data, the counts and the lists', (kept.ok, kept.partsLoaded, kept.calls == r.calls, type(kept.summary).__name__, '|c' in kept.summary), (True, 26, True, 'str', False))
w.clear()
w.slash('doctor')
check('3 /bhud doctor is the same command', has(w, 'check, version'), True)
w.clear()
w.slash('check all')
check('3 /bhud check all lists the calls found, part by part, and the client', (sum(1 for l in lines(w) if 'found|r' in l) >= 5, has(w, 'interface ')), (True, True))
w.clear()
w.slash('check nope')
check('3 /bhud check with a word it does not know: the usage line, nothing run', (has(w, 'usage: /bhud check'), has(w, 'check, version')), (True, False))

# the event list it checks is the list the addon registers
reg = set(str(e) for e in w.ev('''(function() local s = {} for _, f in ipairs(frames) do for e in pairs(f.ev) do s[#s + 1] = e end end return s end)()''').values())
asked = set(str(pe[2]) for pe in w.ev('NS.Check.Events()').values())
check('3 every event a frame of the addon waits for is on the list the check asks about (%d registered, %d asked)' % (len(reg), len(asked)), sorted(reg - asked), [])
check('3 more than 60 different events are asked about', len(asked) > 60, True)

w.run('GONE = "PLAYER_SWING"')
r = w.ev('NS.Check.Run()')
check('3 a client without PLAYER_SWING: one problem, and it says what that costs',
      (r.ok, [str(p) for p in r.problems.values()]), (False, ['swing and wand bars: this client has no PLAYER_SWING event, so the swing and wand bars cannot move']))
# 1.18.0: the haptics squares are a part like the others, but an event they lack is a note (off by default, registered behind pcall)
w.run('GONE = "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW"')
r = w.ev('NS.Check.Run()')
check('3 a client without the proc glow event: the haptics squares lose one signal, a note and not a problem',
      (r.ok, len(list(r.problems.values())), [str(n) for n in r.notes.values() if 'haptics' in str(n)], len(list(r.missingEvents.values()))),
      (True, 0, ['haptics signal squares (off by default): this client has no SPELL_ACTIVATION_OVERLAY_GLOW_SHOW event, so the signal that waits for it never shows'], 1))
w.run('GONE = "UNIT_HEALTH"')
r = w.ev('NS.Check.Run()')
check('3 NEGATIVE an event another part needs too is still that part\'s problem',
      (r.ok, any('low-health edge' in str(p) and 'UNIT_HEALTH' in str(p) for p in r.problems.values()), any('haptics' in str(p) for p in r.problems.values())), (False, True, False))
# 1.19.0: LP's client, 17 Dec 2026, on every character: "self-check: 1 problem: gold plan: this client has no TRADE_SKILL_UPDATE
# event, so that part never hears it". The gold plan registers that Classic name and the newer TRADE_SKILL_LIST_UPDATE for the same
# news, and Forever has the second: nothing is lost, so it is no problem and no note.
w.run('GONE = "TRADE_SKILL_UPDATE"')
r = w.ev('NS.Check.Run()')
check('3 a client without TRADE_SKILL_UPDATE but with TRADE_SKILL_LIST_UPDATE (Forever): no problem and no note about the gold plan, the event still counted as missing',
      (r.ok, len(list(r.problems.values())), [str(n) for n in r.notes.values() if 'TRADE_SKILL' in str(n)], [str(e) for e in r.missingEvents.values()], [tuple(str(x) for x in sp.values()) for sp in r.sparedEvents.values()]),
      (True, 0, [], ['TRADE_SKILL_UPDATE'], [('plan', 'TRADE_SKILL_UPDATE', 'TRADE_SKILL_LIST_UPDATE')]))
w.clear()
w.slash('check all')
check('3 /bhud check all says so in one found line', sum(1 for l in lines(w) if 'gold plan: this client has no TRADE_SKILL_UPDATE event and loses nothing, the same news comes by TRADE_SKILL_LIST_UPDATE' in l), 1)
w.run('C_EventUtils.IsEventValid = function(e) return e ~= "TRADE_SKILL_UPDATE" and e ~= "TRADE_SKILL_LIST_UPDATE" end')
r = w.ev('NS.Check.Run()')
check('3 NEGATIVE a client with neither name: the gold plan never hears a profession window change, and both are problems',
      (r.ok, sorted(str(p) for p in r.problems.values() if str(p).startswith('gold plan'))), (False, ['gold plan: this client has no TRADE_SKILL_LIST_UPDATE event, so that part never hears it', 'gold plan: this client has no TRADE_SKILL_UPDATE event, so that part never hears it']))
w.run('C_EventUtils.IsEventValid = function(e) return e ~= "PLAYER_MONEY" end')
r = w.ev('NS.Check.Run()')
check('3 NEGATIVE an event with no second name is still a problem', (r.ok, any('PLAYER_MONEY' in str(p) for p in r.problems.values())), (False, True))
w.run('C_EventUtils = { IsEventValid = function(e) return e ~= GONE end }')
w.run('GONE = nil savedH, NS.Haptics = NS.Haptics, nil')
r = w.ev('NS.Check.Run()')
check('3 Haptics.lua missing: 25 of 26 parts and a problem that names it', (r.partsLoaded, any('the haptics signal squares (/bhud haptics) did not load' in str(p) for p in r.problems.values())), (25, True))
w.run('NS.Haptics = savedH NS.Haptics.lastError = { at = 1, where = "event", text = "planted" }')
r = w.ev('NS.Check.Run()')
check('3 a fault the haptics squares kept is a note', (r.ok, any('the haptics squares: last fault at event (planted)' in str(n) for n in r.notes.values())), (True, True))
w.run('NS.Haptics.lastError = nil')
w.run('GONE = nil C_EventUtils = nil')
r = w.ev('NS.Check.Run()')
check('3 a client that cannot be asked about events: a note, not a problem', (r.ok, r.eventsAsked, any('events the addon waits for are unchecked' in str(n) for n in r.notes.values())), (True, False, True))

w.run('savedBuff, UnitBuff = UnitBuff, nil savedAuras, C_UnitAuras = C_UnitAuras, nil')
r = w.ev('NS.Check.Run()')
check('3 a call a part cannot work without, gone: a problem that names the part, the call and the cost',
      any('blessings: this client has no ' in str(p) and 'UnitBuff' in str(p) and ', so ' in str(p) for p in r.problems.values()), True)
w.run('UnitBuff, C_UnitAuras = savedBuff, savedAuras savedSpeed, GetUnitSpeed = GetUnitSpeed, nil')
r = w.ev('NS.Check.Run()')
check('3 a call a part can do without, gone: a note, not a problem', (r.ok, any('no GetUnitSpeed' in str(n) for n in r.notes.values())), (True, True))
w.run('GetUnitSpeed = savedSpeed')

w.run('savedSwing, NS.Swing = NS.Swing, nil')
r = w.ev('NS.Check.Run()')
check('3 a file that did not load: 25 of 26 parts and a problem that says so', (r.partsLoaded, any('the swing and wand bars did not load' in str(p) for p in r.problems.values())), (25, True))
w.run('NS.Swing = savedSwing savedV, NS.State.VERSION = NS.State.VERSION, "1.0.0"')
r = w.ev('NS.Check.Run()')
check('3 files of two versions: a problem that names the file and says to run the installer again',
      any('files of two versions' in str(p) and 'State.lua 1.0.0' in str(p) and 'run the installer again' in str(p) for p in r.problems.values()), True)
w.run('NS.State.VERSION = savedV NS.Plan.fault = "planted" NS.Swing.S.fault = true')
r = w.ev('NS.Check.Run()')
check('3 faults the parts kept this session are reported: the swing bars stopped (problem), the gold plan\'s error (note)',
      (any('swing and wand bars stopped' in str(p) for p in r.problems.values()), any('gold plan hit an error this session: planted' in str(n) for n in r.notes.values())), (True, True))
w.run('NS.Plan.fault = nil NS.Swing.S.fault = nil BonhommeHUDDB.lowhp.pct = 0/0 BonhommeHUDDB.panels = BonhommeHUDDB.panels or {} BonhommeHUDDB.panels.alpha = math.huge')
r = w.ev('NS.Check.Run()')
check('3 numbers the game cannot save: named in a note and taken out',
      (sorted(str(x) for x in r.badNumbers.values()), w.ev('BonhommeHUDDB.lowhp.pct'), w.ev('BonhommeHUDDB.panels.alpha')), (['BonhommeHUDDB.lowhp.pct', 'BonhommeHUDDB.panels.alpha'], None, None))
r = w.ev('NS.Check.Run()')
check('3 and the next check is clean again', (r.ok, r.badNumbers), (True, None))

w.slash('state off')
w.run('BonhommeHUDState.check = nil')
w.clear()
w.slash('check')
check('3 with the record off: the check still runs, says the record is off, keeps nothing',
      (has(w, 'check, version'), has(w, 'Not kept'), w.ev('BonhommeHUDState.check')), (True, True, None))
check('3 the record keeps only what is on its list, and only plain data',
      (w.ev('NS.State.Keep("characters", {})'), w.ev('NS.State.Keep("check", function() end)')), (False, False))

# the check on a client stripped of the optional calls must still answer
w = StateWorld(setup=PALADIN + 'C_AddOns = nil GetAddOnMetadata = nil GetBuildInfo = nil C_EventUtils = nil IsAddOnLoaded = nil\n')
w.clear()
w.slash('check all')
check('3 no metadata call, no build call: the check still answers and blames no file', (has(w, 'check, version'), has(w, 'files of two versions'), has(w, 'the self-check itself hit an error')), (True, False, False))

# 4. help WORD and did-you-mean ----------------------------------------------------------------------------------------
w = StateWorld(setup=PALADIN)
w.clear()
w.slash('help swing')
out = lines(w)
check('4 /bhud help swing: only lines that name it, each under its heading', (len(out) <= 6, all('swing' in l.lower() for l in out), sum(1 for l in out if 'Combat' in l) >= 1), (True, True, True))
w.clear()
w.slash('help portait')
check('4 /bhud help with a word no command has: says so and offers the nearest', (len(lines(w)), has(w, 'Did you mean /bhud help portrait?')), (1, True))
w.clear()
w.slash('help zzzzzz')
check('4 and offers nothing when nothing is near', (len(lines(w)), has(w, 'Did you mean')), (1, False))
w.clear()
w.slash('chek')
check('4 a mistyped command: "Did you mean /bhud check?" before the list', ('Did you mean /bhud check?' in lines(w)[0], len(lines(w)) > 10), (True, True))
w.clear()
w.slash('swnig on')
check('4 the nearest word is found for a swapped pair of letters too', 'Did you mean /bhud swing?' in lines(w)[0], True)
w.clear()
w.slash('qqqqqqqq')
check('4 nothing near: the old message, no guess', ('unknown command' in lines(w)[0], 'Did you mean' in lines(w)[0]), (True, False))
w.clear()
w.slash('help')
full = len(lines(w))
w.clear()
w.slash('?')
check('4 /bhud help and /bhud ? still print the whole list, and it names the new commands', (full > 20, len(lines(w)) == full, any('/bhud check' in l and '/bhud help WORD' in l for l in lines(w))), (True, True, True))

finish()
