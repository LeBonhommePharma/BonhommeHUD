"""BonhommeHUD 1.9.3 to 1.9.6, the main hand, off hand and wand bars on the game's own swing event, and your own cast bar
(/bhud swing, /bhud wand, /bhud cast): mock game under Lua 5.1, no game needed. Exit 1 when a check fails. Loads
BonhommeHUD.lua, PlanData.lua, Plan.lua and Swing.lua the way the client does (one addon, one shared namespace table).

What starts a bar is the client's PLAYER_SWING(swingDuration, swingType) event (MainHand 0, OffHand 1, Ranged 2; the
client's SwingTimerDocumentation.lua). The checks fire that event the way the client does and watch the bar start at the
event's duration and count down. The mock also refuses the combat log events the way the client does (1.9.2), and
records the attempt in `forbidden`; nothing may land there.

Covered: nothing forbidden; each hand's bar starts on its own swing and counts down; a secret duration falls back to the
equipped speed; the game hiding your attack speed in combat (the off-hand bar stays, hidden durations still time); speed change and weapon swap; off hand only after an off-hand swing; the wand bar on the ranged swing,
HELD while moving; defaults by class and spec and the per-class switches; fades and slides frame by frame; the range
dim; colours; status, test, usage and help; the cast bar (preview, apply, undo, refusing unknown keys, following the
character); another swing addon; isolation; the 1.9.0 to 1.9.2 saved tables; ElvUI and the game's own bars untouched."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, check, finish, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in FILES}

GAME = r'''
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
-- the client's secret values: a marked table here; issecretvalue says which
SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == SECRET end
mh, oh, rs, speed = 3.6, nil, 1.8, 0
hideSpeed = false          -- true: the game hides attack speed from addons, as it may in combat
function UnitAttackSpeed() if hideSpeed then return SECRET, SECRET, SECRET end return mh, oh, rs end
function UnitRangedDamage() if hideSpeed then return SECRET, 10, 20 end return rs, 10, 20 end
function GetUnitSpeed() return speed end
function UnitLevel() return 24 end
loadedAddons = {}
C_AddOns = { IsAddOnLoaded = function(n) return loadedAddons[n] or false end }
-- every CVar write, by either route, is recorded
cvarWrites = {}
do local cs = C_CVar.SetCVar C_CVar.SetCVar = function(n, v) cvarWrites[#cvarWrites + 1] = n return cs(n, v) end end
function SetCVar(n, v) cvarWrites[#cvarWrites + 1] = n cvars[n] = tostring(v) end
inRange = nil              -- what C_SwingTimer.IsTargetWithinSwingRange answers (nil: no check made)
C_SwingTimer = { IsTargetWithinSwingRange = function(t) return inRange end }
-- record what the bars draw
local orig = NewObject
function NewObject(...)
  local o = orig(...)
  o.SetColorTexture = function(self, r, g, b, a) self.color = { r, g, b, a } end
  o.SetText = function(self, t) self.text = t self.textSets = (self.textSets or 0) + 1 end
  o.SetTexture = function(self, t) self.texture = t self.color = nil end
  o.SetVertexColor = function(self, r, g, b, a) self.vcolor = { r, g, b, a } end
  o.SetFont = function(self, f, s, fl) self.font = { f, s, fl } end
  return o
end
-- ElvUI's player cast bar and its mover, 220 wide
ElvUF_PlayerCastbarMover = NewObject("Frame", "ElvUF_PlayerCastbarMover")
ElvUF_PlayerCastbarMover.w, ElvUF_PlayerCastbarMover.h = 220, 18
-- the game's own swing bars (Blizzard_SwingTimer): the addon may look at them, never change them
SwingTimerMainHandFrame = NewObject("Frame", "SwingTimerMainHandFrame")
SwingTimerMainHandFrame.shown = false
local gm = SwingTimerMainHandFrame
gameBarTouched = 0
for _, k in ipairs({ "Show", "Hide", "SetShown", "SetAlpha", "SetPoint", "ClearAllPoints", "SetParent", "UnregisterAllEvents", "SetScript" }) do
  local f = gm[k]
  gm[k] = function(self, ...) gameBarTouched = gameBarTouched + 1 if f then return f(self, ...) end end
end
function swing(dur, kind) fire("PLAYER_SWING", dur, kind) end
'''

LIVE = r'''
local function c(r, g, b) return { r = r, g = g, b = b, a = 1 } end
ElvUI[1].db = { unitframe = { colors = { castColor = c(0.02, 1, 0) }, units = { player = { castbar = {
  customColor = { enable = false, transparent = false, invertColors = false, useClassColor = false, useCustomBackdrop = false,
    useReactionColor = false, color = c(0.31, 0.31, 0.31), colorNoInterrupt = c(0.78, 0.25, 0.25), colorInterrupted = c(0.3, 0.3, 0.3),
    colorBackdrop = c(0.5, 0.5, 0.5) },
  latency = true, ticks = true, tickWidth = 1, spark = true, smoothbars = true, timeToHold = 0, textColor = c(0.84, 0.75, 0.65) } } } } }
'''


class SwingWorld:
    def __init__(self, cls='PRIEST', setup='', load=FILES, live=True):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute(GAME)
        self.lua.execute('units.player.class = "%s"' % cls)
        if live:
            self.lua.execute(LIVE)
        if setup:
            self.lua.execute(setup)
        self.lua.execute('NS = {}')
        for name in load:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
            self.fire(e, 'BonhommeHUD')
        self.advance(10)

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, t): self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)
    def said(self, t): return bool(self.lua.globals().said(t))
    def clear(self): self.lua.execute('printed = {}')
    def update(self, dt=None):
        return self.ev('NS.Swing.Update()') if dt is None else self.ev('NS.Swing.Update(nil, %r)' % dt)
    def swing(self, dur, kind): self.run('swing(%s, %s)' % (dur, kind))

    # 1.26.0: the big look names them as the game does; SWING, OFF HAND, WAND here are the hands, whatever the look says
    NAMES = {'SWING': 'Main Hand', 'OFF HAND': 'Off Hand', 'WAND': 'Wand'}

    def bar(self, k):
        k = self.NAMES.get(k, k)
        return '(function() for _, f in ipairs(created) do if f.labelText == "%s" then return f end end end)()' % k

    def shown(self, k): return bool(self.ev(self.bar(k) + '.shown'))
    def alpha(self, k): return self.ev(self.bar(k) + '.a')
    def y(self, k): return self.ev(self.bar(k) + '.y')
    def text(self, k): return self.ev(self.bar(k) + '.time.text')
    def fillw(self, k): return self.ev(self.bar(k) + '.fill.w')

    def fillcolor(self, k):
        return self.ev('(function() local f = %s local c = f.fill.color return string.format("%%02X%%02X%%02X", c[1]*255+0.5, c[2]*255+0.5, c[3]*255+0.5) end)()' % self.bar(k))


def near(a, b, eps=1e-6): return a is not None and abs(a - b) < eps


def code_only(src):
    src = re.sub(r'--\[(=*)\[.*?\]\1\]', '', src, flags=re.S)
    return '\n'.join(line.split('--', 1)[0] for line in src.split('\n'))


print('== 0. nothing forbidden; the game swing event is what the bars listen to')
w = SwingWorld(cls='PALADIN')
check('no forbidden call at load (the client would show the popup)', w.ev('#forbidden'), 0)
check('no frame registered a combat log event', w.ev('(function() for _, f in ipairs(frames) do if f.ev.COMBAT_LOG_EVENT_UNFILTERED or f.ev.COMBAT_LOG_EVENT then return true end end return false end)()'), False)
check('a frame listens to PLAYER_SWING', w.ev('(function() for _, f in ipairs(frames) do if f.ev.PLAYER_SWING then return true end end return false end)()'), True)
for cmd in ('swing on', 'swing off', 'swing auto', 'swing test', 'wand on', 'wand test', 'swing', 'wand', 'cast'):
    w.slash(cmd)
w.fire('PLAYER_ENTERING_WORLD'); w.advance(6)
check('still nothing forbidden after every swing, wand and cast command', w.ev('#forbidden'), 0)
named = [n for n in sorted(os.listdir(ADDON)) if n.endswith('.lua') and re.search(r'COMBAT_LOG_EVENT|CombatLogGetCurrentEventInfo', code_only(open(os.path.join(ADDON, n), encoding='utf-8').read()))]
check('no BonhommeHUD file names the combat log in code', named, [])
check('Swing.lua reads no spell casts (no spell ID compared; only the game swing event)', bool(re.search(r'UNIT_SPELLCAST|5019', code_only(SRC['Swing.lua']))), False)
x = LuaRuntime(unpack_returned_tuples=True)
x.execute(MOCK)
x.execute('local f = CreateFrame("Frame") f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")')
check('the mock refuses the combat log like the client (so the checks above can fail)', (x.eval('#forbidden'), x.eval('forbidden[1]')), (1, 'COMBAT_LOG_EVENT_UNFILTERED'))

print('== 1. loads under the ElvUI cast bar; defaults by class')
p = SwingWorld(cls='PALADIN')
check('Swing module in the namespace, ElvUI helpers handed over', (p.ev('type(NS.Swing)'), p.ev('type(NS.Elv.Set)')), ('table', 'function'))
check('holder anchored to the cast bar mover, as wide as it', (p.ev('BonhommeHUDSwing.points[1][2] == ElvUF_PlayerCastbarMover'), p.ev('BonhommeHUDSwing.w')), (True, 220))
check('three bars built: Main Hand, Off Hand, Wand', p.ev('(function() local t = {} for _, f in ipairs(created) do if f.labelText then t[#t + 1] = f.labelText end end table.sort(t) return table.concat(t, ",") end)()'), 'Main Hand,Off Hand,Wand')
check('saved table v 4, nothing chosen yet', (p.ev('BonhommeHUDDB.swing.v'), p.ev('next(BonhommeHUDDB.swing.cls) == nil')), (4, True))
check('version: the one in the .toc', p.ev('BonhommeHUDDB.version'), re.search(r'^## Version: (\S+)$', open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read(), re.M).group(1))
check('paladin: swing bar on, wand bar off (class default)', (p.ev('NS.Swing.S.melee'), p.ev('NS.Swing.S.ranged')), (True, False))
check('nothing shows before you attack', (p.update(), p.ev('BonhommeHUDSwing.shown')), (0, False))
for cls, m, r in (('SHAMAN', True, False), ('WARRIOR', True, False), ('ROGUE', True, False), ('DRUID', True, False),
                  ('HUNTER', True, True), ('PRIEST', False, True), ('MAGE', False, True), ('WARLOCK', False, True)):
    c = SwingWorld(cls=cls)
    check('%s: swing bar %s, ranged bar %s' % (cls.lower(), 'on' if m else 'off', 'on' if r else 'off'), (c.ev('NS.Swing.S.melee'), c.ev('NS.Swing.S.ranged')), (m, r))
check('a hunter\'s ranged bar reads Ranged', SwingWorld(cls='HUNTER').ev('NS.Swing.bars.ranged.labelText'), 'Ranged')

print('== 2. main hand: the game\'s swing starts the bar, which counts down every frame')
p.fire('PLAYER_ENTER_COMBAT'); p.update()
check('auto-attack on: the swing bar shows, ready (full, no number)', (p.shown('SWING'), p.text('SWING'), p.fillw('SWING')), (True, '', 218))
check('paladin pink (class colour, 1.15.0)', p.fillcolor('SWING'), 'F58CBA')
p.swing(3.6, 0)
check('PLAYER_SWING(3.6, main hand) starts a 3.6 s swing', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
p.update()
check('the bar starts empty in that same frame (no jump)', (p.fillw('SWING'), p.text('SWING')), (1, '3.6'))
p.advance(1.2); p.update(0.016)
check('1.2 s later: 2.4 left, one third filled', (p.text('SWING'), round(p.fillw('SWING'), 3)), ('2.4', round(218 / 3, 3)))
p.advance(0.016); p.update(0.016)
check('the next frame moves it again (drawn from the clock, not a ticker)', round(p.fillw('SWING'), 3), round(218 * (1.216 / 3.6), 3))
check('the spark rides the edge while the swing runs', p.ev(p.bar('SWING') + '.spark.shown'), True)
p.swing(3.6, 0)
check('the next swing restarts it at 3.6', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
p.swing(2.9, 0)
check('a swing with a new duration takes it (the game says 2.9)', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 2.9), True)
p.run('mh = 2.4'); p.swing('SECRET', 0)
check('a secret duration falls back to the equipped speed (2.4), no error', (near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 2.4), p.said('hit an error and was skipped')), (True, False))
p.advance(0.5); seen = p.ev('NS.Swing.S.swings'); p.swing(2.4, 'SECRET')
check('a secret swing type is ignored, no error (1.9 left, not restarted, not counted)', (near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 1.9), p.ev('NS.Swing.S.swings') == seen, p.said('hit an error and was skipped')), (True, True, False))
p.swing(3.6, 0); p.advance(1.8)
p.run('mh = 2.4'); p.fire('UNIT_ATTACK_SPEED', 'player')
check('a speed change halfway keeps the half done: 1.2 left of 2.4', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 1.2), True)
p.fire('UNIT_ATTACK_SPEED', 'target')
check("another unit's speed event is ignored", near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 1.2), True)
p.run('mh = 3.0'); p.fire('WEAPON_SLOT_CHANGED')
check('a weapon swap restarts a running swing at the new speed (3.0)', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.0), True)
check('swings seen are counted for /bhud swing', p.ev('NS.Swing.S.swings') >= 5, True)

print('== 2b. the game hides your attack speed in combat')
q = SwingWorld(cls='PALADIN', setup='oh = 2.6')
q.fire('PLAYER_ENTER_COMBAT'); q.swing(3.6, 0); q.swing(2.6, 1); q.update()
q.run('hideSpeed = true'); q.fire('UNIT_ATTACK_SPEED', 'player'); q.update()
check('a hidden speed (a haste proc in combat) does not take the off-hand bar away', (q.shown('OFF HAND'), q.ev('NS.Swing.T.oh.dur > 0')), (True, True))
q.fire('WEAPON_SLOT_CHANGED'); q.update()
check('nor does a weapon event while the speed is hidden', q.shown('OFF HAND'), True)
q.advance(1.0); q.swing('SECRET', 0)
check("a hidden duration with a hidden speed takes the last swing's duration (3.6)", near(q.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
check('no error from any of it', q.said('hit an error and was skipped'), False)
r = SwingWorld(cls='PALADIN')
r.run('hideSpeed = true'); r.fire('PLAYER_ENTER_COMBAT'); r.swing('SECRET', 0)
check('the first swing of a fight, all hidden: the speed read before the fight (3.6)', near(r.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
r.run('NS.Swing.S.speed.mh = nil; NS.Swing.T.mh.dur = 0; NS.Swing.T.mh.last = clock - 2.5'); r.swing('SECRET', 0)
check('nothing else known: the time since the last swing (2.5)', near(r.ev('NS.Swing.Left(NS.Swing.T.mh)'), 2.5), True)
r.run('NS.Swing.S.speed.oh = nil'); r.swing('SECRET', 1)
check('no off-hand swing ever and nothing known: no bar is made up', r.ev('NS.Swing.T.oh.dur'), 0)
r.run('hideSpeed = false; oh = nil'); r.fire('WEAPON_SLOT_CHANGED')
check('the speed shown again and no off-hand weapon: the off-hand timer is cleared', r.ev('NS.Swing.T.oh.dur'), 0)
r2 = SwingWorld(cls='PALADIN', setup='oh = 2.6; function OffhandHasWeapon() return hasOff end hasOff = true')
r2.fire('PLAYER_ENTER_COMBAT'); r2.swing(2.6, 1); r2.run('hideSpeed = true; hasOff = false'); r2.fire('WEAPON_SLOT_CHANGED')
check('the game plainly saying no off-hand weapon clears it even while the speed is hidden', r2.ev('NS.Swing.T.oh.dur'), 0)
rl = SwingWorld(cls='PALADIN', setup='hideSpeed = true')          # a /reload mid-fight: fresh state, every speed hidden
rl.run('NS.Swing.S.speed = {}'); rl.fire('PLAYER_ENTER_COMBAT'); rl.swing('SECRET', 0)
check('1.9.5: after a /reload mid-fight, all hidden, the first swing has nothing to time from', rl.ev('NS.Swing.T.mh.dur'), 0)
rl.advance(2.6); rl.swing('SECRET', 0); rl.update()
check('1.9.5: the second swing is timed from the first (2.6 s) and the bar counts', (near(rl.ev('NS.Swing.Left(NS.Swing.T.mh)'), 2.6), rl.text('SWING')), (True, '2.6'))

print('== 3. off hand: only after an off-hand swing')
p.update()
check('no off-hand swing yet: no OFF HAND bar (a two-hander never sees it)', p.shown('OFF HAND'), False)
p.run('oh = 2.6'); p.swing(2.6, 1); p.update()
check('PLAYER_SWING(2.6, off hand) starts its own bar', (near(p.ev('NS.Swing.Left(NS.Swing.T.oh)'), 2.6), p.shown('OFF HAND')), (True, True))
check('main hand untouched by it', near(p.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.0), True)
check('OFF HAND sits under SWING', (p.y('SWING'), p.y('OFF HAND')), (0, -22))
p.run('oh = nil'); p.fire('WEAPON_SLOT_CHANGED'); p.update()
check('the off-hand weapon taken off: its bar goes', p.shown('OFF HAND'), False)

print('== 4. stop: bars stay 0.6 s, then fade out frame by frame')
p.swing(3.0, 0); p.fire('PLAYER_LEAVE_COMBAT'); p.advance(2.0); p.update()
check('auto-attack off mid-swing: the swing still runs to its end', (p.shown('SWING'), p.text('SWING')), (True, '1.0'))
p.advance(1.3); p.update()
check('swing over, inside 0.6 s of its end: still shown, full', (p.shown('SWING'), p.text('SWING')), (True, ''))
p.advance(0.4)
a0 = p.alpha('SWING')
p.update(0.1)
a1 = p.alpha('SWING')
check('fade out: alpha goes down gradually, not to 0 in one frame', (a0, 0 < a1 < 1), (1, True))
for _ in range(5):
    p.update(0.1)
check('after the 0.35 s fade the bar is hidden', (p.alpha('SWING'), p.shown('SWING'), p.ev('BonhommeHUDSwing.shown')), (0, False, False))
p.fire('PLAYER_ENTER_COMBAT')
p.update(0.05)
check('fade in: 0.05 s into a 0.12 s fade the bar is part way', 0 < p.alpha('SWING') < 1, True)
p.update(0.1)
check('and fully in after it', p.alpha('SWING'), 1)
p.fire('PLAYER_LEAVE_COMBAT'); p.advance(5); p.update()

print('== 5. the wand: the game\'s ranged swing, held while moving')
w = SwingWorld()
w.fire('PLAYER_ENTER_COMBAT'); w.swing(2.0, 0); w.update()
check('priest: a melee swing draws no swing bar (class default off)', (w.shown('SWING'), w.ev('BonhommeHUDSwing.shown')), (False, False))
w.fire('START_AUTOREPEAT_SPELL'); w.swing(1.8, 2); w.update()
check('PLAYER_SWING(1.8, ranged) starts the wand bar', (near(w.ev('NS.Swing.Left(NS.Swing.T.ranged)'), 1.8), w.shown('WAND')), (True, True))
check('priest white (class colour), first in the stack', (w.fillcolor('WAND'), w.y('WAND')), ('FFFFFF', 0))
w.advance(1.0); w.update(0.016)
check('one second later: 0.8 left', w.text('WAND'), '0.8')
w.run('speed = 7'); w.advance(0.5); w.update(0.016)
check('moving while the shot runs: still your colour', w.fillcolor('WAND'), 'FFFFFF')
w.advance(0.5); w.update(0.016)
check('moving with the shot ready: grey, HELD', (w.fillcolor('WAND'), w.text('WAND')), ('8E8E9E', 'HELD'))
w.run('speed = 0'); w.update(0.016)
check('standing again: ready, your colour, no number', (w.fillcolor('WAND'), w.text('WAND')), ('FFFFFF', ''))
w.run('speed = SECRET'); w.fire('PLAYER_STARTED_MOVING'); w.update(0.016)
check('moving with the speed hidden: the move event still holds it (HELD)', w.text('WAND'), 'HELD')
w.fire('PLAYER_STOPPED_MOVING'); w.update(0.016)
check('the stop event releases it', w.text('WAND'), '')
w.run('speed = 0')
w.fire('STOP_AUTOREPEAT_SPELL'); w.advance(0.7); w.update()
check('wand bar gone 0.7 s after Shoot stops', w.shown('WAND'), False)
w.run('rs = 2.1'); w.fire('START_AUTOREPEAT_SPELL'); w.swing(1.8, 2); w.fire('PLAYER_EQUIPMENT_CHANGED', 18)
check('a new wand restarts the running shot at its speed (2.1)', near(w.ev('NS.Swing.Left(NS.Swing.T.ranged)'), 2.1), True)
w.fire('STOP_AUTOREPEAT_SPELL'); w.advance(5); w.update()

print('== 6. the enum and the spec')
e = SwingWorld(cls='PALADIN', setup='rawset(Enum, "PlayerSwingType", { MainHand = 7, OffHand = 8, Ranged = 9 })')
e.swing(3.6, 7)
check("the game's Enum.PlayerSwingType is read when it is there", near(e.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
e.advance(1.0); e.swing(2.0, 0)
check('then 0 is not a swing type any more (ignored: 2.6 left, not 2.0)', near(e.ev('NS.Swing.Left(NS.Swing.T.mh)'), 2.6), True)
spec = 'function GetSpecialization() return 1 end function GetSpecializationInfo() return 263, "Spec", "", 0, specRole, specStat end '
cs = SwingWorld(cls='SHAMAN', setup=spec + 'specRole, specStat = "DAMAGER", 4')
check('a shaman whose spec stat is intellect (a caster): swing bar off', cs.ev('NS.Swing.S.melee'), False)
es = SwingWorld(cls='SHAMAN', setup=spec + 'specRole, specStat = "DAMAGER", 2')
check('an agility shaman (enhancement): swing bar on', es.ev('NS.Swing.S.melee'), True)
hp = SwingWorld(cls='PALADIN', setup=spec + 'specRole, specStat = "HEALER", 1')
check('a healer paladin: swing bar off', hp.ev('NS.Swing.S.melee'), False)
ns_spec = 'GetSpecialization, GetSpecializationInfo = nil, nil C_SpecializationInfo = { GetSpecialization = function() return 1 end, GetSpecializationInfo = function() return 263, "Spec", "", 0, specRole, specStat end } '
nsp = SwingWorld(cls='SHAMAN', setup=ns_spec + 'specRole, specStat = "DAMAGER", 4')
check('1.9.4: no global GetSpecialization, C_SpecializationInfo answers: an intellect shaman is a caster', nsp.ev('NS.Swing.S.melee'), False)
both = SwingWorld(cls='SHAMAN', setup='function GetSpecialization() return 1 end function GetSpecializationInfo() return 263, "Spec", "", 0, "DAMAGER", 4 end C_SpecializationInfo = { GetSpecialization = function() return 1 end, GetSpecializationInfo = function() return 263, "Spec", "", 0, "DAMAGER", 2 end }')
check('1.9.4: C_SpecializationInfo is asked first (agility from it beats intellect from the global)', both.ev('NS.Swing.S.melee'), True)
sr = SwingWorld(cls='PALADIN', setup=spec + 'specRole, specStat = SECRET, nil')
check('a secret role is no answer: the class default holds, no error', (sr.ev('NS.Swing.S.melee'), sr.said('error')), (True, False))
hp.run('specRole = "DAMAGER"'); hp.fire('PLAYER_SPECIALIZATION_CHANGED', 'player')
check('switching to a damage spec turns it on', hp.ev('NS.Swing.S.melee'), True)

print('== 7. smooth: bars slide to a new slot; the range dim')
d = SwingWorld(cls='PALADIN', setup='oh = 2.6')
d.fire('PLAYER_ENTER_COMBAT'); d.swing(3.6, 0); d.swing(2.6, 1); d.update()
check('two bars stacked: SWING at 0, OFF HAND at -22', (d.y('SWING'), d.y('OFF HAND')), (0, -22))
d.run('NS.Swing.S.melee = true; NS.Swing.T.mh.dur = 0'); d.fire('PLAYER_LEAVE_COMBAT'); d.advance(5)
d.run('NS.Swing.T.oh.start = clock; NS.Swing.T.oh.dur = 2.6')    # the off hand still swinging, the main hand stopped
d.update(0.016)
check('OFF HAND moves up toward the top slot a little each frame', -22 < d.y('OFF HAND') < 0, True)
for _ in range(60):
    d.update(0.016)
check('and settles there', d.y('OFF HAND'), 0)
d.fire('PLAYER_ENTER_COMBAT'); d.swing(3.6, 0); d.run('inRange = false'); d.advance(0.3); d.update()
check('target out of reach: the swing bar dims to 0.45', near(d.alpha('SWING'), 0.45), True)
d.run('inRange = nil'); d.advance(0.3); d.update()
check('no range answer (no target): full again, never dimmed on a nil', d.alpha('SWING'), 1)
d.run('inRange = SECRET'); d.advance(0.3); d.update()
check('a secret range answer is not read as out of range', (d.alpha('SWING'), d.said('hit an error and was skipped')), (1, False))

nc = SwingWorld(cls='PALADIN', setup='C_SwingTimer = nil')
nc.fire('PLAYER_ENTER_COMBAT'); nc.swing(3.6, 0); nc.update()
check('no C_SwingTimer in the client: no range check, the bar is not dimmed', (nc.shown('SWING'), nc.alpha('SWING')), (True, 1))

print('== 8. colours by class')
for cls, hexv in (('SHAMAN', '0070DE'), ('WARRIOR', 'DCDCE4')):
    c = SwingWorld(cls=cls)
    c.fire('PLAYER_ENTER_COMBAT'); c.swing(3.0, 0); c.update()
    check('%s swing bar #%s' % (cls.lower(), hexv), c.fillcolor('SWING'), hexv)

print('== 9. commands, per class')
p = SwingWorld(cls='PALADIN')
p.clear(); p.slash('swing off')
check('/bhud swing off: off for paladins only, said', (p.ev('BonhommeHUDDB.swing.cls.PALADIN.melee'), p.said('swing bar OFF (your choice)')), (False, True))
p.fire('PLAYER_ENTER_COMBAT'); p.swing(3.6, 0); p.update()
check('then nothing draws while attacking', p.ev('BonhommeHUDSwing.shown'), False)
p.run('units.player.class = "SHAMAN"'); p.fire('PLAYER_ENTERING_WORLD')
check('another class keeps its default (shaman on)', p.ev('NS.Swing.S.melee'), True)
p.run('units.player.class = "PALADIN"'); p.fire('PLAYER_ENTERING_WORLD')
p.clear(); p.slash('swing auto')
check('/bhud swing auto: back to the class default (on), the choice dropped', (p.ev('NS.Swing.S.melee'), p.ev('BonhommeHUDDB.swing.cls.PALADIN'), p.said('swing bar ON (class default)')), (True, None, True))
p.clear(); p.slash('wand on')
check('/bhud wand on: the wand bar on for paladins', (p.ev('NS.Swing.S.ranged'), p.ev('BonhommeHUDDB.swing.cls.PALADIN.ranged')), (True, True))
p.clear(); p.slash('swing')
check('status: both bars, speeds, the source and the anchor', p.said('swing bar ON (class default), wand bar ON (your choice)') and p.said('main hand 3.60 s') and p.said("the game's own swing event") and p.said('your ElvUI cast bar'), True)
check('status says nothing about the game\'s bars while they are hidden', p.said("game's own swing bars are showing"), False)
p.run('SwingTimerMainHandFrame.shown = true')
p.clear(); p.slash('wand status')
check('the game\'s main-hand bar showing too: status names it and says what hides it (1.26.0)', p.said('SwingTimerMainHandFrame') and p.said('/bhud swing game'), True)
p.clear(); p.slash('swing test'); p.update()
check('test: the bars that are on, for 8 s', (p.shown('SWING'), p.shown('WAND'), p.said('showing the bars that are on')), (True, True, True))
p.advance(9); p.fire('PLAYER_LEAVE_COMBAT'); p.advance(2); p.update()
check('test over: gone out of combat', (p.shown('SWING'), p.shown('WAND')), (False, False))
p.clear(); p.slash('swing nonsense')
check('a bad argument prints usage', p.said('usage: /bhud swing'), True)
p.clear(); p.slash('wand nonsense')
check('and for /bhud wand, its own usage', p.said('usage: /bhud wand'), True)
p.clear(); p.slash('help')
check('help lists /bhud swing, /bhud wand and /bhud cast', p.said('/bhud swing on|off|auto') and p.said('/bhud wand on|off|auto') and p.said('/bhud cast'), True)
pr = SwingWorld()
pr.clear(); pr.slash('swing off'); pr.slash('wand off'); pr.clear(); pr.slash('swing test')
check('both off: test says how to turn one on', pr.said('both bars are off on this class'), True)

print('== 10. /bhud cast: preview, apply, undo on the live profile')
w = SwingWorld()
w.clear(); w.slash('cast')
check('preview names the profile and the differences', w.said('vs profile Bonhomme-Mac') and w.said('differ. /bhud cast apply'), True)
before = w.ev('ElvUI[1].db.unitframe.units.player.castbar.customColor.color.r')
w.clear(); w.slash('cast apply')
cc = 'ElvUI[1].db.unitframe.units.player.castbar.'
check('own colour switched on', w.ev(cc + 'customColor.enable'), True)
check('colour is the priest class white #FFFFFF', w.ev('string.format("%02X%02X%02X", ' + ','.join(cc + 'customColor.color.' + k + '*255+0.5' for k in 'rgb') + ')'), 'FFFFFF')
check('kicked flash tangerine #FF9300', (near(w.ev(cc + 'customColor.colorInterrupted.r'), 1), near(w.ev(cc + 'customColor.colorInterrupted.g'), 0x93 / 255)), (True, True))
check('empty part black, custom backdrop on', (w.ev(cc + 'customColor.useCustomBackdrop'), w.ev(cc + 'customColor.colorBackdrop.r')), (True, 0))
check('no smoothing, 0.5 s hold, 2-wide ticks', (w.ev(cc + 'smoothbars'), w.ev(cc + 'timeToHold'), w.ev(cc + 'tickWidth')), (False, 0.5, 2))
check('class colour on, reaction off, on the bar (1.15.0)', (w.ev(cc + 'customColor.useClassColor'), w.ev(cc + 'customColor.useReactionColor')), (True, False))
check('global cast colours not touched', near(w.ev('ElvUI[1].db.unitframe.colors.castColor.g'), 1), True)
check('apply reports the count', w.said('cast on Bonhomme-Mac:') and w.said('0 refused'), True)
w.clear(); w.slash('cast')
check('preview after apply: every value matches', w.said('every value already matches'), True)
w.clear(); w.slash('cast undo')
check('undo puts the old colour back', near(w.ev(cc + 'customColor.color.r'), before), True)
check('undo switches own colour off again', w.ev(cc + 'customColor.enable'), False)
check('undo puts smoothing back', w.ev(cc + 'smoothbars'), True)
w.clear(); w.slash('cast undo')
check('a second undo says there is nothing', w.said('nothing to undo on profile Bonhomme-Mac'), True)
w.run('combat = true'); w.clear(); w.slash('cast apply')
check('apply waits for the end of a fight', w.said('in combat'), True)
w.run('combat = false')

print('== 11. a key this ElvUI lacks is refused, not created')
x = SwingWorld(setup='')
x.run('ElvUI[1].db.unitframe.units.player.castbar.tickWidth = nil')
x.clear(); x.slash('cast apply')
check('missing key named with ??', x.said('?? unitframe.units.player.castbar.tickWidth'), True)
check('and not created', x.ev('ElvUI[1].db.unitframe.units.player.castbar.tickWidth'), None)
check('the rest still applied', x.ev('ElvUI[1].db.unitframe.units.player.castbar.customColor.enable'), True)

print('== 12. one profile, three characters: the colour follows who logs in')
p = SwingWorld(cls='PALADIN')
p.slash('cast apply')
check('paladin applies pink (g 8C)', p.ev('string.format("%02X", ElvUI[1].db.unitframe.units.player.castbar.customColor.color.g*255+0.5)'), '8C')
p.run('units.player.class = "PRIEST"')
p.fire('PLAYER_ENTERING_WORLD'); p.advance(6)
check('priest logs in on the same profile: white', p.ev('string.format("%02X%02X%02X", ElvUI[1].db.unitframe.units.player.castbar.customColor.color.r*255+0.5, ElvUI[1].db.unitframe.units.player.castbar.customColor.color.g*255+0.5, ElvUI[1].db.unitframe.units.player.castbar.customColor.color.b*255+0.5)'), 'FFFFFF')
p.slash('cast undo')
check('undo still restores the colour before the first apply (grey 0.31)', near(p.ev('ElvUI[1].db.unitframe.units.player.castbar.customColor.color.r'), 0.31), True)
q = SwingWorld(cls='PALADIN')
q.fire('PLAYER_ENTERING_WORLD'); q.advance(6)
check('never applied: login changes nothing', near(q.ev('ElvUI[1].db.unitframe.units.player.castbar.customColor.color.r'), 0.31), True)

print('== 12b. 1.26.0: a fixed colour left in the shared profile (what LP saw: the paladin pink on the priest)')
CB = 'ElvUI[1].db.unitframe.units.player.castbar.customColor.'
HEXOF = 'string.format("%02X%02X%02X", ' + ','.join(CB + 'color.' + k + '*255+0.5' for k in 'rgb') + ')'
PINK = 'local cc = ' + CB[:-1] + ' cc.enable, cc.useClassColor = true, false cc.color.r, cc.color.g, cc.color.b = 0xF5/255, 0x8C/255, 0xBA/255 '
s3 = SwingWorld(cls='PRIEST', setup=PINK)
check('priest first, cast apply never typed: class colour on, and white', (s3.ev(CB + 'useClassColor'), s3.ev(HEXOF)), (True, 'FFFFFF'))
for cls, hexv in (('PALADIN', 'F58CBA'), ('SHAMAN', '0070DE'), ('PRIEST', 'FFFFFF')):
    s3.run('units.player.class = "%s"' % cls); s3.fire('PLAYER_ENTERING_WORLD'); s3.advance(6)
    check('then the %s logs in on the same profile: #%s' % (cls.lower(), hexv), (s3.ev(CB + 'useClassColor'), s3.ev(HEXOF)), (True, hexv))
s3.slash('cast undo')
check('/bhud cast undo puts back exactly what was there', (s3.ev(CB + 'useClassColor'), s3.ev(HEXOF)), (False, 'F58CBA'))
s3.fire('PLAYER_ENTERING_WORLD'); s3.advance(6)
check('and the next login leaves it', (s3.ev(CB + 'useClassColor'), s3.ev(HEXOF)), (False, 'F58CBA'))
for old in ('8B5CF6', '45E0A8', 'FF9300'):
    rgb = ', '.join('0x%s/255' % old[i:i + 2] for i in (0, 2, 4))
    ox = SwingWorld(cls='PALADIN', setup='local cc = ' + CB[:-1] + ' cc.enable = true cc.color.r, cc.color.g, cc.color.b = ' + rgb)
    check('an old BonhommeHUD colour (#%s) is taken for ours too' % old, (ox.ev(CB + 'useClassColor'), ox.ev(HEXOF)), (True, 'F58CBA'))
own = SwingWorld(cls='PRIEST', setup='local cc = ' + CB[:-1] + ' cc.enable = true cc.color.r, cc.color.g, cc.color.b = 0.11, 0.77, 0.33')
check('a colour of your own is left alone', (own.ev(CB + 'useClassColor'), near(own.ev(CB + 'color.g'), 0.77)), (False, True))
cf = SwingWorld(cls='PRIEST', setup=PINK + ' combat = true')
check('in a fight nothing is written', cf.ev(HEXOF), 'F58CBA')

print('== 13. another swing addon loaded: the bars start off on that class and it says so')
o = SwingWorld(cls='PALADIN', setup='loadedAddons.WeaponSwingTimer = true')
check('both off for the class', (o.ev('NS.Swing.S.melee'), o.ev('NS.Swing.S.ranged')), (False, False))
check('says which addon', o.said('WeaponSwingTimer is loaded'), True)
o.fire('PLAYER_ENTER_COMBAT'); o.swing(3.6, 0); o.update()
check('nothing drawn over it', o.ev('BonhommeHUDSwing.shown'), False)

print('== 14. no ElvUI cast bar: centred; isolation')
n = SwingWorld(setup='ElvUF_PlayerCastbarMover = nil')
check('falls back to the screen centre', n.ev('BonhommeHUDSwing.points[1][2] == UIParent'), True)
f = SwingWorld(cls='PALADIN')
f.run('NS.Swing.handlers.PLAYER_SWING = function() error("boom") end')
f.clear(); f.swing(3.6, 0)
check('an error in an event handler is skipped and said once', (f.said('hit an error and was skipped'), f.ev('NS.Swing.S.fault')), (True, False))
f.clear(); f.swing(3.6, 0)
check('then the handlers stay quiet', f.said('error'), False)
g = SwingWorld()
g.run('NS.Swing.Update = function() error("boom") end')
g.run('for _, fr in ipairs(frames) do if fr.scripts.OnUpdate then fr.scripts.OnUpdate(fr, 0.1) end end')
check('an error in a frame is said once', g.said('hit an error and was skipped'), True)
g.clear(); g.run('for _, fr in ipairs(frames) do if fr.scripts.OnUpdate then fr.scripts.OnUpdate(fr, 0.1) end end')
check('and only once', g.said('error'), False)
g.slash('status')
check('the rest of the addon still answers', g.said('version') or g.said('profile') or g.said('BonhommeHUD'), True)
h = SwingWorld(load=('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua'))
h.clear(); h.slash('swing')
check('without Swing.lua, /bhud swing says it did not load', h.said('did not load'), True)
u = SwingWorld(cls='PALADIN')
u.run('for _, fr in ipairs(frames) do if fr.scripts.OnUpdate then fr.scripts.OnUpdate(fr, 0.016) end end')
check('the frame script passes elapsed time to Update without error', u.said('hit an error and was skipped'), False)

print("== 15. saved tables from 1.9.0, 1.9.1 and 1.9.2; ElvUI and the game's bars untouched")
for setup, label in (('BonhommeHUDDB = { swing = { on = true } }', '1.9.0'),
                     ('BonhommeHUDDB = { swing = { v = 2, melee = true, wand = false } }', '1.9.1'),
                     ('BonhommeHUDDB = { swing = { v = 3, melee = false, wand = false } }', '1.9.2 with the wand off')):
    m = SwingWorld(cls='PALADIN', setup=setup)
    check('%s table becomes v 4 with no old switches' % label, (m.ev('BonhommeHUDDB.swing.v'), m.ev('BonhommeHUDDB.swing.on'), m.ev('BonhommeHUDDB.swing.melee'), m.ev('BonhommeHUDDB.swing.wand'), m.ev('next(BonhommeHUDDB.swing.cls) == nil')), (4, None, None, None, True))
    check('%s: the class defaults, said once at login' % label, (m.ev('NS.Swing.S.melee'), m.said('1.9.3: the swing bars are back')), (True, True))
    m.clear(); m.fire('PLAYER_LOGIN')
    check('%s: not said again' % label, m.said('1.9.3: the swing bars are back'), False)
k = SwingWorld(cls='PALADIN', setup='BonhommeHUDDB = { swing = { v = 4, cls = { PALADIN = { melee = false } } } }')
check('a 1.9.3 table is kept as it is, silently', (k.ev('NS.Swing.S.melee'), k.said('1.9.3: the swing bars are back')), (False, False))
a = SwingWorld(cls='PALADIN')
before_elv = a.ev('(function() local t = {} for k, v in pairs(ElvUI[1].db.unitframe.units.player.castbar) do t[#t + 1] = k .. "=" .. tostring(v) end table.sort(t) return table.concat(t, ",") end)()')
a.fire('PLAYER_ENTER_COMBAT'); a.swing(3.6, 0); a.advance(0.5); a.update(0.016); a.slash('swing'); a.slash('swing test'); a.update()
after_elv = a.ev('(function() local t = {} for k, v in pairs(ElvUI[1].db.unitframe.units.player.castbar) do t[#t + 1] = k .. "=" .. tostring(v) end table.sort(t) return table.concat(t, ",") end)()')
check("ElvUI's player cast bar settings untouched by the bars", after_elv == before_elv, True)
check("ElvUI's cast bar mover not moved or hidden", (a.ev('#ElvUF_PlayerCastbarMover.points'), a.ev('ElvUF_PlayerCastbarMover.shown ~= false')), (0, True))
check("the game's own swing bar never shown, hidden, moved or faded by us while the game does not show it", a.ev('gameBarTouched'), 0)
check('a client without the option showSwingTimer: it is not made up', (a.ev('cvars.showSwingTimer'), a.ev('(function() for _, n in ipairs(cvarWrites) do if n == "showSwingTimer" then return true end end return false end)()')), (None, False))
check('and the bars never faulted in that world (a fault would hide a write)', a.said('hit an error and was skipped'), False)

print('== 16. 1.9.4: one error is skipped; repeated errors stop the bars; on starts them again')
fz = SwingWorld(cls='PALADIN')
fz.fire('PLAYER_ENTER_COMBAT'); fz.swing(3.6, 0); fz.update()
fz.run('NS.Swing.handlers.UNIT_ATTACK_SPEED = function() error("boom") end'); fz.fire('UNIT_ATTACK_SPEED', 'player'); fz.update()
check('one error: skipped, said once, the bars carry on', (fz.said('hit an error and was skipped'), fz.ev('NS.Swing.S.fault'), fz.ev('BonhommeHUDSwing.shown')), (True, False, True))
fz.clear(); fz.fire('UNIT_ATTACK_SPEED', 'player'); fz.update()
check('a second error is not said again', (fz.said('error'), fz.ev('NS.Swing.S.fault')), (False, False))
fz.swing(3.6, 0)
check('the bars still time swings between errors', near(fz.ev('NS.Swing.Left(NS.Swing.T.mh)'), 3.6), True)
for _ in range(3):
    fz.fire('UNIT_ATTACK_SPEED', 'player')
check('5 errors within 10 s: stopped, hidden, said', (fz.ev('NS.Swing.S.fault'), fz.ev('BonhommeHUDSwing.shown'), fz.said('stopped after repeated errors')), (True, False, True))
fz.clear(); fz.slash('swing test'); fz.update()
check('stopped: /bhud swing test keeps them hidden and says how to start them, no raw error', (fz.ev('BonhommeHUDSwing.shown'), fz.said('/bhud swing on starts them again')), (False, True))
fz.run('NS.Swing.handlers.UNIT_ATTACK_SPEED = nil'); fz.slash('swing on'); fz.swing(3.6, 0); fz.update()
check('/bhud swing on starts them again without a /reload', (fz.ev('NS.Swing.S.fault'), fz.ev('BonhommeHUDSwing.shown'), fz.shown('SWING')), (False, True, True))
fy = SwingWorld(cls='PALADIN')
fy.run('NS.Swing.handlers.UNIT_ATTACK_SPEED = function() error("boom") end')
for _ in range(6):
    fy.fire('UNIT_ATTACK_SPEED', 'player'); fy.advance(3)
check('errors spread wider than 10 s never stop the bars', fy.ev('NS.Swing.S.fault'), False)
fx = SwingWorld(cls='PALADIN')
fx.fire('PLAYER_ENTER_COMBAT'); fx.swing(3.6, 0); fx.update()
fx.run('NS.Swing.Update = function() error("frame boom") end')
fx.run('for _, fr in ipairs(frames) do if fr.scripts.OnUpdate then for i = 1, 6 do fr.scripts.OnUpdate(fr, 0.016) end end end')
check('an error on every frame stops the bars within a few frames', (fx.ev('NS.Swing.S.fault'), fx.said('stopped after repeated errors')), (True, True))

print('== 17. 1.9.4: zoning and dying clear the attack state')
zd = SwingWorld(cls='PALADIN')
zd.fire('PLAYER_ENTER_COMBAT'); zd.swing(3.6, 0); zd.advance(5); zd.update()
check('attacking with the swing long over: the full bar stays (engaged)', zd.shown('SWING'), True)
zd.fire('PLAYER_DEAD'); zd.advance(1.0); zd.update()
check('dying ends it: the bar is gone', (zd.ev('NS.Swing.S.attacking'), zd.shown('SWING')), (False, False))
zd.fire('PLAYER_ENTER_COMBAT'); zd.fire('START_AUTOREPEAT_SPELL'); zd.fire('PLAYER_ENTERING_WORLD'); zd.advance(1.0); zd.update()
check('zoning ends auto-attack and Shoot', (zd.ev('NS.Swing.S.attacking'), zd.ev('NS.Swing.S.autoRepeat'), zd.ev('BonhommeHUDSwing.shown')), (False, False, False))

print("== 18. 1.9.6: the bars take the look of his ElvUI cast bar, read only")
ELV_LOOK = r'''
do
  local E = ElvUI[1]
  E.mult = 0.64
  E.media = { normFont = "Fonts\\Elv.ttf", normTex = "Interface\\Elv\\Norm", backdropcolor = { 0.1, 0.1, 0.1 },
    backdropfadecolor = { 0.06, 0.06, 0.06, 0.8 }, bordercolor = { 0, 0, 0 } }
  local cb = NewObject("StatusBar", nil, ElvUF_Player)
  local tex = NewObject("Texture", nil, cb)
  tex.GetTexture = function() return "Interface\\Elv\\CastBarTex" end
  cb.GetStatusBarTexture = function() return tex end
  cb.Text = NewObject("FontString", nil, cb)
  cb.Text.GetFont = function() return "Fonts\\Expressway.ttf", 12, "THICKOUTLINE" end
  ElvUF_Player.Castbar = cb
end
'''
lk = SwingWorld(cls='PALADIN', setup=ELV_LOOK)
media_before = lk.ev('(function() local m = ElvUI[1].media return m.normFont .. m.normTex .. #m.backdropcolor .. #m.bordercolor end)()')
bar = lk.bar('SWING')
check("the fill uses his cast bar's own texture", lk.ev(bar + '.fill.texture'), 'Interface\\Elv\\CastBarTex')
check("the labels use his cast bar's font and outline", (lk.ev(bar + '.label.font[1]'), lk.ev(bar + '.label.font[3]'), lk.ev(bar + '.time.font[1]')), ('Fonts\\Expressway.ttf', 'THICKOUTLINE', 'Fonts\\Expressway.ttf'))
check("border and backdrop in ElvUI's own colours", (lk.ev(bar + '.edge.color[1]'), lk.ev(bar + '.bg.color[4]')), (0, 0.8))
check("every edge is one ElvUI pixel (E.mult): backdrop and fill inset, a 1-pixel spark", (lk.ev(bar + '.bg.points[1][4]'), lk.ev(bar + '.fill.points[1][4]'), lk.ev(bar + '.spark.w')), (0.64, 0.64, 0.64))
lk.fire('PLAYER_ENTER_COMBAT'); lk.swing(3.6, 0); lk.advance(1.8); lk.update(0.016)
check('a textured fill is coloured, not replaced: pink on the paladin', lk.ev('(function() local c = %s.fill.vcolor return string.format("%%02X%%02X%%02X", c[1]*255+0.5, c[2]*255+0.5, c[3]*255+0.5) end)()' % bar), 'F58CBA')
check('halfway, the texture is revealed halfway, not squeezed', round(lk.ev(bar + '.fill.coords[2]'), 3), 0.5)
check('and the fill is half the bar inside the 1-pixel edges', round(lk.fillw('SWING'), 3), round((220 - 2 * 0.64) * 0.5, 3))
check('the spark and its halo ride the edge while the swing runs', (lk.ev(bar + '.spark.shown'), lk.ev(bar + '.glow.shown'), lk.ev(bar + '.glow.w')), (True, True, 4 * 0.64))
lk.advance(2.0); lk.update(0.016)
check('ready: the spark and halo go, the fill is full', (lk.ev(bar + '.spark.shown'), lk.ev(bar + '.glow.shown'), round(lk.ev(bar + '.fill.coords[2]'), 3)), (False, False, 1.0))
check("nothing of ElvUI's is written: its media and cast bar settings are as they were", lk.ev('(function() local m = ElvUI[1].media return m.normFont .. m.normTex .. #m.backdropcolor .. #m.bordercolor end)()'), media_before)
lk.clear(); lk.slash('swing')
check('/bhud swing says where the look comes from', (lk.said('Look: 20 px high, title ON, time ON'), lk.said('from your ElvUI cast bar')), (True, True))
pl = SwingWorld(cls='PALADIN')
check('without his cast bar: the 1.9.5 look (solid colour, the game font, no texture)', (pl.ev(pl.bar('SWING') + '.fill.texture'), pl.ev(pl.bar('SWING') + '.label.font[1]')), (None, 'Fonts\\FRIZQT__.TTF'))

print('== 19. 1.9.6: height, title and time, for all three bars')
hl = SwingWorld(cls='PALADIN', setup='oh = 2.6')
hl.fire('PLAYER_ENTER_COMBAT'); hl.swing(3.6, 0); hl.swing(2.6, 1); hl.update()
check('20 px by default (1.26.0): OFF HAND sits 22 under SWING', (hl.y('SWING'), hl.y('OFF HAND'), hl.ev(hl.bar('SWING') + '.h')), (0, -22, 20))
hl.clear(); hl.slash('swing height 14'); hl.update()
check('/bhud swing height 14: every bar 14 high, stacked 16 apart, the holder 48', (hl.ev(hl.bar('SWING') + '.h'), hl.ev(hl.bar('WAND') + '.h'), hl.y('OFF HAND'), hl.ev('BonhommeHUDSwing.h')), (14, 14, -16, 48))
check('saved for every character, and said', (hl.ev('BonhommeHUDSwing and BonhommeHUDDB.swing.look.h'), hl.said('14 px high')), (14, True))
check('the text follows the bar (9 pt at 14 px, 12 at 20)', hl.ev(hl.bar('SWING') + '.label.font[2]'), 9)
hl.clear(); hl.slash('swing height 31')
check('a height outside 6-30 is refused with the range, nothing changed', (hl.said('6-30'), hl.ev('BonhommeHUDDB.swing.look.h')), (True, 14))
hl.slash('swing height 9.5')
check('so is a fraction', hl.ev('BonhommeHUDDB.swing.look.h'), 14)
hl.slash('swing title off'); hl.slash('wand time off'); hl.update()
check('/bhud swing title off and /bhud wand time off: labels and seconds hidden on all three bars', (hl.ev(hl.bar('SWING') + '.label.shown'), hl.ev(hl.bar('WAND') + '.label.shown'), hl.ev(hl.bar('OFF HAND') + '.time.shown')), (False, False, False))
hl.slash('swing title on'); hl.slash('swing time on'); hl.slash('swing height 20')
check('back to the defaults: the saved look is gone again', hl.ev('BonhommeHUDDB.swing.look'), None)
check('and shown again', (hl.ev(hl.bar('SWING') + '.label.shown'), hl.ev(hl.bar('SWING') + '.time.shown'), hl.ev(hl.bar('SWING') + '.h')), (True, True, 20))
hl.clear(); hl.slash('swing title maybe')
check('a wrong word gets its usage', hl.said('title on|off'), True)
kept = SwingWorld(cls='PRIEST', setup='BonhommeHUDDB = { swing = { v = 4, cls = {}, look = { h = 16, time = false } } }')
check('a saved look comes back after a /reload, on any character', (kept.ev(kept.bar('WAND') + '.h'), kept.ev(kept.bar('WAND') + '.time.shown'), kept.ev(kept.bar('WAND') + '.label.shown')), (16, False, True))
odd = SwingWorld(cls='PRIEST', setup='BonhommeHUDDB = { swing = { v = 4, cls = {}, look = { h = 400, title = "x" } } }')
check('a broken saved look falls back to the defaults, no error', (odd.ev(odd.bar('WAND') + '.h'), odd.ev(odd.bar('WAND') + '.label.shown'), odd.said('error')), (20, True, False))

print("== 19b. 1.26.0: the game's own swing bars go off by themselves, in Edit Mode too, and come back with one command")
GAME_ON = 'cvars.showSwingTimer = "1" '
KEYNAME = '["' + SwingWorld().ev('NS.Core.Key()') + '"]'
gb = SwingWorld(setup=GAME_ON)
check('at login the option goes off and what it was is kept for this character', (gb.ev('cvars.showSwingTimer'), gb.ev('BonhommeHUDDB.swing.gameWas' + KEYNAME)), ('0', '1'))
check("no Edit Mode call and no game frame touched for it", gb.ev('gameBarTouched'), 0)
gb.fire('PLAYER_ENTERING_WORLD'); gb.advance(6)
check('a second loading screen keeps the first answer', gb.ev('BonhommeHUDDB.swing.gameWas' + KEYNAME), '1')
gb.clear(); gb.slash('swing game')
check('/bhud swing game says so and how to undo it', gb.said('switched off, in Edit Mode too') and gb.said('/bhud swing game on brings them back'), True)
gb.slash('swing game on')
check('/bhud swing game on: back as it was, nothing kept', (gb.ev('cvars.showSwingTimer'), gb.ev('BonhommeHUDDB.swing.gameWas')), ('1', None))
gb.fire('PLAYER_ENTERING_WORLD'); gb.advance(6)
check('and it stays back at the next login', gb.ev('cvars.showSwingTimer'), '1')
gb.slash('swing game off')
check('/bhud swing game off: off again', gb.ev('cvars.showSwingTimer'), '0')
gb.slash('wand off')
check("with none of our bars on for the class, the game's come back", gb.ev('cvars.showSwingTimer'), '1')
gb.slash('wand auto')
check('and go when ours does', gb.ev('cvars.showSwingTimer'), '0')
gb.slash('revert'); gb.slash('revert')
check('/bhud revert gives the option back', gb.ev('cvars.showSwingTimer'), '1')
gb.slash('mac'); gb.advance(3)
check('a HUD layout put on again: off again', gb.ev('cvars.showSwingTimer'), '0')
un = SwingWorld(setup='cvars.showSwingTimer = "0" ')
un.slash('swing game on')
check('an option you had off yourself: nothing kept, and never switched on for you', (un.ev('cvars.showSwingTimer'), un.ev('BonhommeHUDDB.swing.gameWas')), ('0', None))
fg = SwingWorld(setup=GAME_ON + 'combat = true ')
check('login in a fight: nothing written', fg.ev('cvars.showSwingTimer'), '1')
fg.run('combat = false'); fg.fire('PLAYER_REGEN_ENABLED')
check('when it ends: off', fg.ev('cvars.showSwingTimer'), '0')
ac = SwingWorld(setup='cvars.showSwingTimer = "0" BonhommeHUDDB = { swing = { v = 4, cls = {}, gameWas = { ["Bonhomme Enthalpic"] = "1" } } } ')
ac.slash('swing game on')
check("an option of the whole account, switched off at another character's login: back on for this one too", ac.ev('cvars.showSwingTimer'), '1')
pc = SwingWorld(setup='cvars.showSwingTimer = "0" C_CVar.GetCVarInfo = function() return "0", "1", false, true end BonhommeHUDDB = { swing = { v = 4, cls = {}, gameWas = { ["Bonhomme Enthalpic"] = "1" } } } ')
pc.slash('swing game on')
check('where the client keeps it per character, one that was off here stays off', pc.ev('cvars.showSwingTimer'), '0')
st = SwingWorld(cls='PALADIN', setup=GAME_ON)
st.run('SwingTimerMainHandFrame.shown = true')
st.fire('PLAYER_ENTER_COMBAT'); st.swing(3.6, 0)
check('a client that draws its bar all the same: see-through from the first swing', st.ev('SwingTimerMainHandFrame.alpha'), 0)
st.slash('swing game on')
check('and visible again with /bhud swing game on', st.ev('SwingTimerMainHandFrame.alpha'), 1)

print("== 19c. 1.26.0: the look of the game's own bar")
SPOT = '''SwingTimerRangedFrame = NewObject("Frame", "SwingTimerRangedFrame") SwingTimerRangedFrame.shown = false
SwingTimerRangedFrame.GetCenter = function() return 640, 200 end SwingTimerRangedFrame.GetWidth = function() return 208 end SwingTimerRangedFrame.GetHeight = function() return 20 end
SwingTimerRangedFrame.GetEffectiveScale = function() return 1.2 end UIParent.GetEffectiveScale = function() return 0.6 end '''
sp = SwingWorld(setup=GAME_ON + SPOT)
check("off the 4K layout our bars stand where the game's Ranged bar stood, as wide", (sp.ev('BonhommeHUDSwing.points[1][1]'), sp.ev('BonhommeHUDSwing.points[1][4]'), sp.ev('BonhommeHUDSwing.points[1][5]'), sp.ev('BonhommeHUDSwing.w')), ('TOP', 1280, 420, 416))
check("name on the left, seconds on the right", (sp.ev(sp.bar('WAND') + '.label.points[1][1]'), sp.ev(sp.bar('WAND') + '.time.points[1][1]')), ('LEFT', 'RIGHT'))
sp.slash('swing look slim')
check('/bhud swing look slim: thin again, under the cast bar, the old names', (sp.ev('NS.Swing.bars.ranged.h'), sp.ev('BonhommeHUDSwing.points[1][2] == ElvUF_PlayerCastbarMover'), sp.ev('NS.Swing.bars.ranged.labelText')), (10, True, 'WAND'))
sp.slash('swing look big')
check('/bhud swing look big: back, nothing saved for it', (sp.ev('NS.Swing.bars.ranged.h'), sp.ev('BonhommeHUDDB.swing.look')), (20, None))

print('== 20. 1.9.6: the seconds are redrawn when the tenth changes, not every frame')
tx = SwingWorld(cls='PALADIN')
tx.fire('PLAYER_ENTER_COMBAT'); tx.swing(3.6, 0); tx.update()
n0 = tx.ev(tx.bar('SWING') + '.time.textSets')
for _ in range(4):
    tx.advance(0.01); tx.update(0.01)
check('four frames inside one tenth (3.6 to 3.56 left): the text is not set again', tx.ev(tx.bar('SWING') + '.time.textSets'), n0)
tx.advance(0.2); tx.update(0.016)
check('a new tenth: set once, to the right value (3.36 left reads 3.4)', (tx.ev(tx.bar('SWING') + '.time.textSets'), tx.text('SWING')), (n0 + 1, '3.4'))

check('no world above called anything forbidden', [x for x in (w, p, d, e, o, k, a, f, g, h, n, u, q, r, r2, nc, fz, fy, fx, zd, nsp, both, sr, lk, pl, hl, kept, odd, tx) if x.ev('#forbidden') != 0], [])

finish()
