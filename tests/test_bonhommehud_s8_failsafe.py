"""BonhommeHUD 1.25.0: /bhud s8 and /bhud auto on a key you can hit by accident, twice, or at the wrong moment.

  1. a press never moves what you moved: ElvUI's frames, sizes, Polestar, the gold plan, and the game's own frames
  2. any order of presses leaves the first copy alone, and undo gives the original back, after /reload and a new login too
  3. a fight, a loading screen, a cast: one clear line, nothing changed, nothing half done
  4. the wrong screen: refused in words; undo and the way back work
  5. ElvUI missing, loading or refusing; a profile renamed or gone; saved data lost or damaged
  6. what 1.23.1 left behind (tests/fixtures/s8_1231.lua, made by running 1.23.1)
  7. every press ends in one line that says what it did and how to go back
  8. what a second reader found: undo after an ElvUI update, undo by accident, keys held down, 1.23.1's data on another screen
  9. and a third look: many undos, two characters, a scale of your own
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import itertools
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import P, dumped, said  # noqa: E402
from s8_mock import world as plain  # noqa: E402

FIX = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fixtures', 's8_1231.lua'), encoding='utf-8').read()

# ElvUI's database the way AceDB keeps it: the profile in use is filled with the defaults, a copy is a reset and then a copy,
# and what equals a default is not saved. Many defaults are false. A switch and a copy end in ElvUI's own update, in the same
# call, which stamps the profile with ElvUI's version (DBConversions). Edit Mode with its drag, save and leave.
REAL = r'''
ELVVER = ELVVER or 14.1
DEF = { unitframe = { smoothbars = false }, bags = { junkIcon = false, vendorGrays = { enable = false } }, chat = { fade = false, panelWidth = 412, panelHeight = 180, fontSize = 10 }, general = { minimap = { size = 175 }, fontSize = 12 }, databars = { experience = { width = 348, height = 10 } } }
local function fill(t, d) for k, v in pairs(d) do if type(v) == "table" then if type(t[k]) ~= "table" then t[k] = {} end fill(t[k], v) elseif t[k] == nil then t[k] = v end end end
local function strip(t, d) for k, v in pairs(d) do if type(v) == "table" and type(t[k]) == "table" then strip(t[k], v) if next(t[k]) == nil then t[k] = nil end elseif t[k] == v then t[k] = nil end end end
local E = ElvUI[1]
E.data.defaults = { profile = DEF }
function use(name)
  if type(ElvDB.profiles[current]) == "table" then strip(ElvDB.profiles[current], DEF) end
  current = name
  if type(ElvDB.profiles[name]) ~= "table" then ElvDB.profiles[name] = {} end
  fill(ElvDB.profiles[name], DEF)
  E.db = ElvDB.profiles[name]
end
E.UpdateAll = function() E.db = ElvDB.profiles[current] E.db.dbConverted = ELVVER end
E.data.SetProfile = function(_, name) if name ~= current then use(name) E.UpdateAll() end end
E.data.CopyProfile = function(_, src)
  if src == current then error("same profile") end
  if type(ElvDB.profiles[src]) ~= "table" then error("no profile " .. tostring(src)) end
  local t = ElvDB.profiles[current]
  for k in pairs(t) do t[k] = nil end
  for k, v in pairs(DUP(ElvDB.profiles[src])) do t[k] = v end
  fill(t, DEF)
  E.UpdateAll()
end
function LogoutStrip() strip(ElvDB.profiles[current], DEF) end
EDITLAYOUT = { PersonalResourceDisplayFrame = { "BOTTOM", "UIParent", "BOTTOM", -410, 380 }, DamageMeter = { "TOPLEFT", "UIParent", "TOPLEFT", 280, -40 }, ObjectiveTrackerFrame = { "TOPRIGHT", "UIParent", "TOPRIGHT", -110, -275 } }
function EditModeLoads() for n, p in pairs(EDITLAYOUT) do _G[n].points = { { p[1], p[2], p[3], p[4], p[5] } } end end
EditModeLoads()
EditModeManagerFrame.OnSystemPositionChange = function() end
EditModeManagerFrame.SaveLayouts = function() for n in pairs(EDITLAYOUT) do if MOVED[n] then EDITLAYOUT[n] = MOVED[n] end end MOVED = {} end
EditModeManagerFrame.RevertAllChanges = function(self) MOVED = {} self:UpdateLayoutInfo() end
EditModeManagerFrame.ExitEditMode = function(self) self:RevertAllChanges() end
MOVED = {}
function Drag(name, x, y) MOVED[name] = { "TOPLEFT", "UIParent", "TOPLEFT", x, y } _G[name].points = { MOVED[name] } EditModeManagerFrame:OnSystemPositionChange(_G[name]) end
ElvDB.global.general.UIScale = 0.6
E.global = ElvDB.global
use(current)
'''
MINE = r'''
ElvDB.profiles["Bonhomme-S8"] = DUP(ElvDB.profiles["Bonhomme-Mac"])
ElvDB.profiles["Bonhomme-S8"].movers.MinimapMover = "CENTER,ElvUIParent,CENTER,1,2"
ElvDB.profiles["Bonhomme-S8"].movers.OfMine = "TOP,ElvUIParent,TOP,9,-9"
ElvDB.profiles["Bonhomme-S8"].chat.panelWidth = 600
'''
LIT = r'''function LIT(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end
 local o = {} for k, v in pairs(t) do if type(v) ~= "function" and type(v) ~= "userdata" then o[#o + 1] = "[" .. LIT(k) .. "]=" .. LIT(v) end end return "{" .. table.concat(o, ",") .. "}" end'''


def world(extra='', saved=''):
    w = plain(REAL + extra, saved=saved)
    w.clear()
    return w


def press(w, *commands):
    for c in commands:
        w.slash(c)
        w.advance(1)


def lines(w):
    return [str(x) for x in w.ev('printed').values()]


def relog(w, extra='', how='login'):
    """/reload or a new login: what the game saves is written and read back, everything else starts anew."""
    w.fire('PLAYER_LOGOUT')
    w.run(LIT + ' LogoutStrip()')
    state = 'ElvDB = %s current = %s ps_ = %s EL = %s DM2 = %s' % tuple(
        w.ev('LIT(%s)' % e) for e in ('ElvDB', 'current', 'ps', 'EDITLAYOUT', 'DamageMeterSessionWindow2.points'))
    saved = 'BonhommeHUDDB = ' + w.ev('LIT(BonhommeHUDDB)')
    n = plain(REAL + state + r'''
      for k in pairs(ps) do ps[k] = nil end for k, v in pairs(ps_) do ps[k] = v end PolestarZone()
      EDITLAYOUT = EL EditModeLoads() DamageMeterSessionWindow2.points = DM2 ElvUI[1].global = ElvDB.global use(current) ''' + extra, saved=saved)
    return n


def profile(w):
    w.run(LIT)
    return dumped(w, P)


def snap(w):
    """everything a press could change"""
    return dumped(w, '{ ElvDB.profiles, ElvDB.global, current, ps, PersonalResourceDisplayFrame.points, DamageMeter.points, ObjectiveTrackerFrame.points, '
                     'DamageMeterSessionWindow2.points, BonhommeHUDDB.plan and BonhommeHUDDB.plan.point, cvars, reloaded, BonhommeHUDDB.scales, BonhommeHUDDB.s8Hold, BonhommeHUDDB.s8Wrote, BonhommeHUDDB.s8LayoutVer }')


def on(extra=''):
    """on the 4K screen, layout on, over a Bonhomme-S8 of your own"""
    w = world(MINE + extra)
    w.run('ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) MAC = DUP(ElvDB.profiles["Bonhomme-Mac"])')
    press(w, 's8')
    w.clear()
    return w


def same(w, a, b):
    """two profiles hold the same, defaults aside"""
    w.run(r'''function EQ(a, b) if type(a) == "table" then a.dbConverted = nil end if type(b) == "table" then b.dbConverted = nil end if type(a) ~= "table" and type(b) ~= "table" then return a == b end a, b = a or {}, b or {} if type(a) ~= "table" or type(b) ~= "table" then return false end
      for k, v in pairs(a) do if not EQ(v, b[k]) then return false end end for k, v in pairs(b) do if a[k] == nil and not EQ(nil, v) then return false end end return true end
      function FULL(t) t = DUP(t) local function f(x, d) for k, v in pairs(d) do if type(v) == "table" then x[k] = x[k] or {} f(x[k], v) elseif x[k] == nil then x[k] = v end end end f(t, DEF) return t end''')
    return w.ev('EQ(FULL(%s), FULL(%s))' % (a, b))


HAND = r'''
local t = ElvDB.profiles["Bonhomme-S8"]
t.movers.LeftChatMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60"
t.movers.ElvAB_1 = "BOTTOM,ElvUIParent,BOTTOM,0,99"
t.movers.ElvAB_7 = "TOP,ElvUIParent,TOP,5,-5"
t.chat.panelWidth = 512
t.unitframe.units.player.width = 300
Polestar.Set("ui.pos", { 100, 900 })
BonhommeHUDDB.plan.point = { "CENTER", "CENTER", 7, 8 }
DamageMeterSessionWindow2.points = { { "TOPLEFT", "UIParent", "TOPLEFT", 900, -500 } }
Drag("DamageMeter", 333, -222) Drag("PersonalResourceDisplayFrame", 44, -55) Drag("ObjectiveTrackerFrame", 1800, -99)
EditModeManagerFrame:SaveLayouts() EditModeManagerFrame:ExitEditMode()
'''
HANDS = '{ %s.movers.LeftChatMover, %s.movers.ElvAB_1, %s.movers.ElvAB_7, %s.chat.panelWidth, %s.unitframe.units.player.width, ps["ui.pos"], BonhommeHUDDB.plan.point, ' \
        'DamageMeterSessionWindow2.points, DamageMeter.points, PersonalResourceDisplayFrame.points, ObjectiveTrackerFrame.points }' % ((P,) * 5)

# ---------------------------------------------------------------------------------------------------------------------
print('== 1. a press never moves what you moved')
w = on()
w.run(HAND)
want = dumped(w, HANDS)
check('1 the eleven things moved by hand are where they were put', all(x in want for x in ('40,60', '0,99', '5,-5', '512', '300', '900', 'CENTER', '-500', '333', '44', '1800')), True)
for order in (('s8',), ('auto',), ('s8', 's8'), ('auto', 'auto', 'auto'), ('s8', 'auto', 's8'), ('viewfinity', 'auto')):
    press(w, *order)
    check('1 after %s: all eleven still there' % ' + '.join(order), dumped(w, HANDS), want)
w2 = relog(w)
check('1 after a new login', dumped(w2, HANDS), want)
press(w2, 's8', 'auto')
check('1 and presses after it', dumped(w2, HANDS), want)
press(w2, 'mac', 's8')
check('1 a trip to the Mac layout and back', dumped(w2, HANDS), want)
w = on()
w.run('Drag("DamageMeter", 333, -222) EditModeManagerFrame:ExitEditMode()')
check('1 a drag in Edit Mode that you do not save is not a move: the meter stands where the layout has it', w.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 16 -100')
w.run('Drag("DamageMeter", 333, -222) DamageMeter:SetupSessionWindow()')
check('1 while you are dragging it, nothing pulls it back', w.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 333 -222')
w.clear()
w.run('EditModeManagerFrame:SaveLayouts()')
check('1 saving says that it is yours, and how to start over', len(lines(w)) == 1 and 'damage meter' in lines(w)[0] and '/bhud reset-s8' in lines(w)[0], True)
press(w, 'reset-s8')
check('1 /bhud reset-s8 does start over', w.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 16 -100')
press(w, 's8 undo')
w3 = relog(w)
check('1 and undoing that gives your place back', w3.ev('At("DamageMeter")'), 'TOPLEFT UIParent TOPLEFT 333 -222')

# ---------------------------------------------------------------------------------------------------------------------
print('== 2. the first copy, and the way back')
BEFORE = 'ElvDB.profiles["Bonhomme-S8-Before"]'
bad = []
for n in (1, 2, 3):
    for order in itertools.product(('s8', 'auto', 'mac', 'back'), repeat=n):
        w = on()
        press(w, *order)
        if not same(w, BEFORE, 'ORIGINAL'):
            bad.append((order, 'copy'))
        if w.ev('current') != 'Bonhomme-S8':
            press(w, 's8')
        press(w, 's8 undo')
        if not same(w, P, 'ORIGINAL'):
            bad.append((order, 'undo'))
        if not same(w, 'ElvDB.profiles["Bonhomme-Mac"]', 'MAC'):
            bad.append((order, 'mac'))
check('2 all 84 orders of up to three presses of s8, auto, mac and back: the copy is the original, undo gives it back, the Mac profile is untouched', bad, [])
w = on()
w.run(HAND)
press(w, 's8', 'auto', 's8')
w = relog(w, 'ORIGINAL = DUP(%s)' % BEFORE)
press(w, 's8')
w = relog(w, 'ORIGINAL = DUP(%s)' % BEFORE)
press(w, 's8 undo')
check('2 after changes, /reload, presses and a new login, undo still gives the original back', (w.ev(P + '.movers.MinimapMover'), w.ev(P + '.movers.OfMine'), w.ev(P + '.chat.panelWidth'), same(w, P, 'ORIGINAL')),
      ('CENTER,ElvUIParent,CENTER,1,2', 'TOP,ElvUIParent,TOP,9,-9', 600, True))
before = profile(w)
press(w, 's8', 's8', 'auto')
w = relog(w)
press(w, 's8', 'auto')
check('2 undone stays undone: neither key nor a login puts the layout on again', (profile(w) == before, w.ev(P + '.movers.MinimapMover')), (True, 'CENTER,ElvUIParent,CENTER,1,2'))
w.clear()
press(w, 's8 undo')
check('2 undo a second time: nothing changed, in words', (len(lines(w)), 'undone already' in lines(w)[0]), (1, True))
w.run(P + '.movers.OfMine = "TOP,ElvUIParent,TOP,77,-77"')
press(w, 's8 redo')
check('2 /bhud s8 redo puts it on, with a copy of how it was then', (w.ev(P + '.movers.MinimapMover'), w.ev(BEFORE + '.movers.OfMine')), ('TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16', 'TOP,ElvUIParent,TOP,77,-77'))
w = on()
w.run(HAND)
want = dumped(w, HANDS)
press(w, 'reset-s8')
w.clear()
press(w, 'reset-s8')
check('2 a second rebuild asks before it replaces the only copy of your changes', (w.ev('ElvDB.profiles["Bonhomme-S8-Last"].chat.panelWidth'), 'Wait two seconds' in lines(w)[0]), (512, True))
press(w, 's8', 's8 undo')
check('2 undo after a rebuild: first your own moves', (w.ev(P + '.chat.panelWidth'), w.ev(P + '.movers.ElvAB_1')), (512, 'BOTTOM,ElvUIParent,BOTTOM,0,99'))
press(w, 's8', 'auto')
check('2 which the keys leave alone', w.ev(P + '.chat.panelWidth'), 512)
press(w, 's8 undo')
check('2 then the original', same(w, P, 'ORIGINAL'), True)
w = on('ElvUI[1].data.CopyProfile = function() error("copy broke") end')
was = profile(w)
press(w, 's8 undo')
check('2 an undo that ElvUI refuses says so, and both the screen and the copy are still there', (profile(w) == was, same(w, BEFORE, 'ORIGINAL'), said(w, 'did not work')), (True, True, True))
w = world()
press(w, 's8')
w.clear()
press(w, 's8 undo')
check('2 a profile that /bhud s8 made itself replaced nothing: undo names the way back', (len(lines(w)), '/bhud back returns to Bonhomme-Mac' in lines(w)[0]), (1, True))
press(w, 'back')
check('2 and /bhud back goes there, scale included', (w.ev('current'), w.ev('ElvDB.global.general.UIScale')), ('Bonhomme-Mac', 0.6))

# any order of everything: presses, moves by hand, fights, casts, screens, reloads. What must hold after every single step
STEPS = ('s8', 's8', 'auto', 'auto', 'mac', 'back', 'viewfinity', 'move', 'move', 'relog', 'fight', 'cast', 'screen', 'load')
bad, steps = [], 0
for seed in range(40):
    r = random.Random(seed)
    w = on()
    moved, done, fight, cast, load, big = {}, [], False, False, False, True
    for _ in range(30):
        step = r.choice(STEPS)
        done.append(step)
        steps += 1
        if step == 'move':
            if w.ev('current') == 'Bonhomme-S8':
                name = r.choice(('LeftChatMover', 'ElvAB_1', 'ElvUF_PlayerMover', 'MinimapMover', 'BuffsMover', 'ElvAB_8'))
                moved[name] = 'TOP,ElvUIParent,TOP,%d,%d' % (r.randint(-900, 900), r.randint(-900, 0))
                w.run('%s.movers.%s = "%s"' % (P, name, moved[name]))
        elif step == 'fight':
            fight = not fight
            w.run('combat = %s' % str(fight).lower())
            if not fight:
                w.fire('PLAYER_REGEN_ENABLED')
        elif step == 'cast':
            cast = not cast
            w.run('UnitCastingInfo = %s' % ('function() return "Smite" end' if cast else 'nil'))
        elif step == 'load':
            load = not load
            w.fire('LOADING_SCREEN_ENABLED' if load else 'LOADING_SCREEN_DISABLED')
        elif step == 'screen':
            big = not big
            w.run('function GetPhysicalScreenSize() return %s end' % ('3840, 2160' if big else '3024, 1964'))
        elif step == 'relog':
            fight = cast = load = False
            w.run(LIT)
            keep = 'ORIGINAL = %s MAC = %s function GetPhysicalScreenSize() return %s end' % (w.ev('LIT(ORIGINAL)'), w.ev('LIT(MAC)'), '3840, 2160' if big else '3024, 1964')
            w = relog(w, keep)
        else:
            press(w, step)
        w.advance(1)
        here = {k: w.ev('%s.movers.%s' % (P, k)) for k in moved}
        faults = [str(e) for e in w.ev('errs or {}').values()]
        if here != moved or faults or not same(w, BEFORE, 'ORIGINAL') or w.ev('dirty') != 0:
            bad.append((seed, done, here, moved, faults))
            break
    w.run('combat = false UnitCastingInfo = nil')
    w.fire('LOADING_SCREEN_DISABLED')
    if w.ev('current') != 'Bonhomme-S8':
        w.run('use("Bonhomme-S8")')
    press(w, 's8 undo')
    if not (same(w, '%s.movers' % P, 'ORIGINAL.movers') and same(w, 'ElvDB.profiles["Bonhomme-Mac"].movers', 'MAC.movers')):
        bad.append((seed, done, 'undo'))
check('2 %d steps in 40 random orders of presses, moves, fights, casts, screens and reloads: no move lost, the copy whole after each, undo right at the end' % steps, bad, [])

# ---------------------------------------------------------------------------------------------------------------------
print('== 3. the wrong moment')
MOMENTS = [('a fight', 'combat = true', 'combat = false', 'you are in a fight'),
           ('a cast', 'function UnitCastingInfo() return "Mind Blast" end', 'UnitCastingInfo = nil', 'you are casting'),
           ('a cast whose name is secret', 'function UnitCastingInfo() return SECRET end', 'UnitCastingInfo = nil', 'you are casting'),
           ('a channel', 'function UnitChannelInfo() return "Mind Flay" end', 'UnitChannelInfo = nil', 'you are casting'),
           ('a loading screen', 'fire("LOADING_SCREEN_ENABLED")', 'fire("LOADING_SCREEN_DISABLED")', 'the game is still loading')]
for name, begin, end, why in MOMENTS:
    for start, make in (('from the Mac layout', lambda: world(MINE)), ('with the layout on', on), ('without any Bonhomme-S8', world)):
        w = make()
        w.run(begin)
        was = snap(w)
        bad = []
        for c in ('s8', 'auto', 's8 undo', 'back', 's8 redo', 's8 force'):
            w.clear()
            press(w, c)
            if snap(w) != was or len(lines(w)) != 1 or why not in lines(w)[0] or 'nothing changed' not in lines(w)[0]:
                bad.append((c, lines(w), snap(w) == was))
        w.run(end)
        w.fire('PLAYER_REGEN_ENABLED')
        w.advance(3)
        check('3 %s, %s: each command says why in one line, changes nothing, and nothing follows later' % (name, start), (bad, snap(w) == was), ([], True))
w = world(MINE + 'use("Bonhomme-S8") ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) combat = true ElvDB.global.general.UIScale = 0.5333')
check('3 a login in a fight writes nothing and takes no copy yet', (same(w, P, 'ORIGINAL'), w.ev(BEFORE + ' == nil')), (True, True))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
check('3 after it the copy and the whole layout are there', (same(w, BEFORE, 'ORIGINAL'), w.ev(P + '.movers.ElvAB_1'), w.ev(P + '.databars.honor.height')), (True, 'BOTTOM,ElvUIParent,BOTTOM,0,46', 12))
bad, stop = [], 0
while True:                         # the layout breaks off at its n-th write, once the frames are already changed
    stop += 1
    w = world(MINE + 'use("Bonhomme-S8") ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) ElvDB.global.general.UIScale = 0.5333', saved='BonhommeHUDDB = { trimmed = true, s8Hold = true }')
    w.run('''local n, real, frames = 0, string.gmatch, ElvUI[1].db.movers
      BROKE = false
      ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"])
      string.gmatch = function(...) if not BROKE and ElvUI[1].db.movers ~= frames then n = n + 1 if n == %d then BROKE = true error("write broke") end end return real(...) end''' % stop)
    w.clear()
    press(w, 's8 redo')
    if not w.ev('BROKE'):
        break                       # fewer writes than this: the layout was written whole
    back = same(w, P, 'ORIGINAL') and w.ev('BonhommeHUDDB.s8LayoutVer == nil') and said(w, 'taken back whole')
    whole = w.ev('BonhommeHUDDB.s8LayoutVer') and w.ev('(function() for k, v in pairs(BonhommeHUDDB.s8Wrote.movers) do if %s.movers[k] ~= v then return false end end return true end)()' % P)
    if not (back or whole):
        bad.append(stop)
check('3 a layout that breaks off at any one of %d points is taken back whole, and says so, or was already whole' % (stop - 1), (bad, stop > 60), ([], True))
w = on('ElvUI[1].Initialize = function() end ElvUI[1].Initialized = true')
w.run('ElvUI[1].Initialized = nil')
was = snap(w)
press(w, 's8', 'auto')
check('3 ElvUI still starting: said, nothing changed', (snap(w) == was, said(w, 'ElvUI has not finished loading')), (True, True))
w = world(MINE)
w.clear()
for _ in range(20):
    w.slash('s8')
    w.advance(0.05)
check('3 a key held down is one press', (len([x for x in lines(w) if 'Bonhomme-S8' in x]) <= 1, w.ev('reloaded')), (True, 1))

# ---------------------------------------------------------------------------------------------------------------------
print('== 4. the wrong screen')
for name, size in (('the MacBook', '3024, 1964'), ('the TV', '1920, 1080')):
    SIZE = 'function GetPhysicalScreenSize() return %s end' % size
    w = world(MINE + SIZE)
    was = snap(w)
    press(w, 's8')
    check('4 /bhud s8 on %s: refused in one line that names the screen and the ways on' % name,
          (snap(w) == was, len(lines(w)), all(x in lines(w)[0] for x in ('not the 4K ViewFinity S8', '/bhud auto', '/bhud s8 force'))), (True, 1, True))
    w = world(MINE + SIZE + ' use("Bonhomme-S8") ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"])')
    check('4 a login on %s with Bonhomme-S8 still chosen writes no layout there' % name, (same(w, P, 'ORIGINAL'), w.ev('At("DamageMeter")')), (True, 'TOPLEFT UIParent TOPLEFT 280 -40'))
    w = on()
    w = relog(w, SIZE + ' ORIGINAL = DUP(%s)' % BEFORE)
    press(w, 's8 undo')
    check('4 undo works on %s' % name, same(w, P, 'ORIGINAL'), True)
    w = world(MINE + SIZE)
    press(w, 's8 force')
    n = relog(w, SIZE)
    check('4 /bhud s8 force puts it on there, and says on which screen', (w.ev(P + '.movers.MinimapMover'), any(size.replace(', ', ' x ') in x for x in lines(n))), ('TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16', True))
    press(n, 'back')
    check('4 and /bhud back leaves again', (n.ev('current'), n.ev('ElvDB.global.general.UIScale')), ('Bonhomme-Mac', 0.6))
w = on()
w = relog(w, 'function GetPhysicalScreenSize() return 3024, 1964 end')
press(w, 'auto')
check('4 /bhud auto on the MacBook goes to the Mac layout', (w.ev('current'), w.ev('ElvDB.global.general.UIScale')), ('Bonhomme-Mac', 0.6))
# one ElvUI scale for the whole account, several characters
w = on()
w = relog(w, 'use("Bonhomme-Mac") surname = "Entropic" BonhommeHUDDB.s8Stay = { ["Bonhomme Entropic"] = true }')
check("4 another character that chose to stay on the Mac layout gets that layout's own scale back (1.26.0)", (w.ev('current'), w.ev('ElvDB.global.general.UIScale'), said(w, "another character had left it")), ('Bonhomme-Mac', 0.6, True))
check('4 and the 60 frames a second, the gold plan and Polestar of this screen do not follow it there', (w.ev('ps["ui.pos"]'), w.ev('BonhommeHUDDB.s8PrevPolestarPos == nil')), (None, True))
w = on()
w = relog(w, 'use("Bonhomme-Mac") function GetPhysicalScreenSize() return 3024, 1964 end')
check('4 on the MacBook the scale is put right at the login, and said', (w.ev('ElvDB.global.general.UIScale'), said(w, "another character had left it"), w.ev('reloaded or 0')), (0.6, True, 0))
press(w, 'auto')
check('4 and /bhud auto sets the Mac scale: the other one was not filed as the Mac\'s', w.ev('ElvDB.global.general.UIScale'), 0.6)

# ---------------------------------------------------------------------------------------------------------------------
print('== 5. ElvUI or saved data missing')
w = world('ElvUI = nil ElvDB = nil')
for c in ('s8', 'auto', 's8 undo', 'back', 'reset-s8'):
    w.clear()
    press(w, c)
    check('5 without ElvUI, /bhud %s: one line, nothing changed' % c, (len(lines(w)), 'ElvUI is not loaded' in lines(w)[0] and 'nothing changed' in lines(w)[0], w.ev('ElvDB'), w.ev('reloaded')), (1, True, None, 0))
w = on()
w.run('ElvDB.profiles["My own name"] = ElvDB.profiles["Bonhomme-S8"] ElvDB.profiles["Bonhomme-S8"] = nil use("My own name") RENAMED = DUP(ElvDB.profiles["My own name"])')
press(w, 's8 undo')
check('5 Bonhomme-S8 renamed: undo says where you are and changes nothing', (said(w, 'this character is on My own name'), same(w, 'ElvDB.profiles["My own name"]', 'RENAMED')), (True, True))
press(w, 's8')
check('5 and /bhud s8 makes a new one and leaves the renamed one alone', (w.ev('current'), same(w, 'ElvDB.profiles["My own name"]', 'RENAMED')), ('Bonhomme-S8', True))
w = world('for k in pairs(ElvDB.profiles) do if k ~= "Other" then ElvDB.profiles[k] = nil end end use("Other")')
was = snap(w)
press(w, 's8')
check('5 none of the HUD profiles is there: a line, nothing made, nothing changed', (snap(w) == was, said(w, 'ElvUI profile not found: Bonhomme-S8')), (True, True))
w = world('ElvUI[1].data.CopyProfile = function() error("no copy") end')
was = snap(w)
press(w, 's8')
check('5 ElvUI cannot make the profile: a line, and no half-made one is left', (snap(w) == was, said(w, 'could not be made')), (True, True))
w = world(MINE + 'ElvUI[1].data.SetProfile = function() error("no switch") end')
was = snap(w)
press(w, 's8')
check('5 ElvUI refuses the switch: no scale, no setting, no frame follows it', (snap(w) == was, said(w, 'ElvUI did not change to Bonhomme-S8')), (True, True))
w = world(MINE + 'use("Bonhomme-S8") ElvDB.global.general.UIScale = 0.5333 ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) ElvDB.profiles["Bonhomme-S8-Before"] = "damaged" ElvDB.profiles["Bonhomme-S8-Last"] = "damaged"')
PLACES = '{ %s.movers, %s.chat }' % (P, P)       # the colours are /bhud sync's own work at a login, not the layout's
check('5 no copy can be kept: the layout is not written', (dumped(w, PLACES) == dumped(w, '{ ORIGINAL.movers, ORIGINAL.chat }'), w.ev('BonhommeHUDDB.s8LayoutVer')), (True, None))
w.clear()
press(w, 's8')
check('5 and the key says why', 'was not written, because' in ' '.join(lines(w)), True)
press(w, 's8 undo')
check('5 a damaged copy is not put back', (dumped(w, PLACES) == dumped(w, '{ ORIGINAL.movers, ORIGINAL.chat }'), said(w, 'cannot be read')), (True, True))
# the addon's own saved data gone or damaged, over a layout with your own changes on it
KEEP = '{ %s.movers.LeftChatMover, %s.movers.ElvAB_1, %s.movers.ElvAB_7, %s.chat.panelWidth, %s.unitframe.units.player.width }' % ((P,) * 5)
for name, harm in (('gone', 'BonhommeHUDDB = nil'), ('a number', 'BonhommeHUDDB = 5'), ('of the wrong shape', '''for _, k in ipairs({ "s8Wrote", "s8DM", "s8DMHere", "s8Free", "s8Prev", "s8PrevPlanPos", "s8PrevPolestarPos",
        "s8PolestarWrote", "s8PlanWrote", "s8Monitor", "scales", "back", "s8Last", "note", "scaleOwner" }) do BonhommeHUDDB[k] = "x" end BonhommeHUDDB.s8LayoutVer = 7'''),
                   ('half there', 'BonhommeHUDDB.s8Wrote = { movers = {} } BonhommeHUDDB.s8LayoutVer = "0.9" BonhommeHUDDB.s8DM = { x = { { 1 } } }')):
    w = on()
    w.run(HAND)
    keep = dumped(w, KEEP)
    n = relog(w, harm + ' ORIGINAL = DUP(%s)' % BEFORE)
    press(n, 's8', 'auto')
    got = dumped(n, KEEP)
    first = same(n, BEFORE, 'ORIGINAL')
    n.clear()
    press(n, 's8 undo')
    check('5 saved data %s: no error, your moves stay, the first copy stays, undo works' % name, (got, first, same(n, P, 'ORIGINAL'), [str(e) for e in n.ev('errs or {}').values()]), (keep, True, True, []))
w = relog(on(), 'BonhommeHUDDB.s8Wrote = 5')
check('5 and it says what it left out', said(w, 'saved settings that could not be read were left out: s8Wrote'), True)
w = on()
w.run('for k in pairs(ElvDB.profiles["Bonhomme-S8"].movers) do ElvDB.profiles["Bonhomme-S8"].movers[k] = nil end')
press(w, 'auto')
was = snap(w)
w.clear()
press(w, 's8')
check('5 the profile was reset in ElvUI itself: the key writes nothing over it and names the command that does', (snap(w) == was, len(lines(w)), '/bhud reset-s8' in lines(w)[0]), (True, 1, True))

# ---------------------------------------------------------------------------------------------------------------------
print('== 6. a game that still holds 1.23.1')
LEFT = 'local F = (function() %s end)() ' % FIX[FIX.index('return {'):] + r'''
ElvDB.profiles["Bonhomme-S8"] = DUP(ElvDB.profiles["Bonhomme-Mac"])
local t = ElvDB.profiles["Bonhomme-S8"]
t.movers = F.movers
for path, v in pairs(F.values) do local r, last = t, nil for k in path:gmatch("[^.]+") do if last then r[last] = type(r[last]) == "table" and r[last] or {} r = r[last] end last = k end r[last] = v end
for k, v in pairs(F.db) do BonhommeHUDDB[k] = v end
ElvDB.global.general.UIScale = 0.5333
use("Bonhomme-S8")
'''
w = world(LEFT + 'ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"])')
check('6 the first login: the copy is the profile as 1.23.1 left it', same(w, BEFORE, 'ORIGINAL'), True)
check('6 the new layout is on, the places for frames this game lacks are gone', (w.ev(P + '.movers.ElvAB_2'), w.ev(P + '.movers.ObjectiveFrameMover'), w.ev('BonhommeHUDDB.s8LayoutVer')), ('BOTTOMLEFT,ElvUIParent,BOTTOM,122,49', None, '1.26.0'))
check('6 Polestar and the gold plan are where this layout has them', (w.ev('At("PolestarGuideFrame")'), w.ev('BonhommeHUDDB.plan.point[4]')), ('TOPLEFT UIParent BOTTOMLEFT 2733 1341', 250))
press(w, 's8', 's8 undo')
check('6 undo: back to what 1.23.1 left', same(w, P, 'ORIGINAL'), True)
press(w, 'mac')
check('6 and the place Polestar had before 1.23.1 is still known', w.ev('ps["ui.pos"][1]'), 1700)
w = world(LEFT + r'''local t = ElvDB.profiles["Bonhomme-S8"] t.movers.LeftChatMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60" t.movers.OfMine = "TOP,ElvUIParent,TOP,9,-9" t.chat.panelWidth = 512
  ps["ui.pos"] = { 100, 900 } BonhommeHUDDB.plan.point = { "CENTER", "CENTER", 7, 8 }''')
check('6 what you had moved on 1.23.1 stays', (w.ev(P + '.movers.LeftChatMover'), w.ev(P + '.movers.OfMine'), w.ev(P + '.chat.panelWidth'), w.ev('ps["ui.pos"][1]'), w.ev('BonhommeHUDDB.plan.point[1]'), w.ev(P + '.movers.ElvAB_2')),
      ('BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60', 'TOP,ElvUIParent,TOP,9,-9', 512, 100, 'CENTER', 'BOTTOMLEFT,ElvUIParent,BOTTOM,122,49'))
w = world(MINE + 'use("Bonhomme-S8") ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) ElvDB.global.general.UIScale = 0.5333 BonhommeHUDDB.version = "1.23.1"')
check('6 1.23.1 installed but never started: its rewrite never happens, the copy is your own profile', (same(w, BEFORE, 'ORIGINAL'), w.ev('BonhommeHUDDB.s8LayoutVer')), (True, '1.26.0'))
w = world(LEFT + 'ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) combat = true')
check('6 that login in a fight: nothing yet', (same(w, P, 'ORIGINAL'), w.ev('BonhommeHUDDB.s8LayoutVer')), (True, '1.23.1'))

# ---------------------------------------------------------------------------------------------------------------------
print('== 7. one line a press, with the way back')
w = on()
for c in ('s8', 'auto', 'viewfinity'):
    w.clear()
    press(w, c)
    check('7 /bhud %s with nothing to do: one line, "nothing changed", and undo' % c, (len(lines(w)), 'nothing changed' in lines(w)[0], '/bhud s8 undo' in lines(w)[0]), (1, True, True))
for c, start in (('s8', world(MINE)), ('auto', world(MINE)), ('s8', world())):
    n0 = int(start.ev('reloaded'))
    press(start, c)
    n = relog(start)
    told = [x for x in lines(n) if 'Bonhomme-S8' in x]
    check('7 /bhud %s that changes the scale: one reload, and the line is said after it, when chat is readable again' % c,
          (int(start.ev('reloaded')) - n0, len(told), 'layout applied' in told[0] and '/bhud back returns to Bonhomme-Mac' in told[0]), (1, 1, True))
    n2 = relog(n)
    check('7 and only once', len([x for x in lines(n2) if 'layout applied' in x]), 0)
w = on()
w.clear()
press(w, 's8 undo')
check('7 undo: one line, and how to put the layout on again', (len(lines(w)), '/bhud s8 redo' in lines(w)[0]), (1, True))
w.clear()
press(w, 'status')
check('7 /bhud status says it is undone', said(w, 'undone (/bhud s8 redo puts it on again)'), True)
check('7 no Lua error got out', [str(e) for e in w.ev('errs or {}').values()], [])

# ---------------------------------------------------------------------------------------------------------------------
print('== 8. undo by accident, keys held down, an ElvUI update in between')
REDO = 'ElvDB.profiles["Bonhomme-S8-Undone"]'
w = on()
w = relog(w, 'ORIGINAL = DUP(%s) ELVVER = 15.0 ElvUI[1].UpdateAll()' % BEFORE)
press(w, 's8 undo')
check('8 undo after an ElvUI update still works', (same(w, P, 'ORIGINAL'), said(w, 'did not work')), (True, False))
PLACES8 = '{ %s.movers, %s.chat.panelWidth }' % (P, P)
w = world(MINE)
was = dumped(w, PLACES8)
press(w, 'reset-s8')
w = relog(w)
press(w, 's8 undo')
check('8 undo of a rebuild asked for from the Mac layout', (dumped(w, PLACES8) == was, said(w, 'did not work')), (True, False))
w = world(MINE)
press(w, 'reset-s8')
w = relog(w)
press(w, 'back')
check('8 and /bhud back returns to the Mac layout and its scale', (w.ev('current'), w.ev('ElvDB.global.general.UIScale'), w.ev('BonhommeHUDDB.scales["Bonhomme-Mac"]')), ('Bonhomme-Mac', 0.6, 0.6))
for later in (False, True):
    w = on()
    w.run(HAND)
    want = dumped(w, HANDS)
    press(w, 's8 undo')
    check('8 undo by accident says how to take it back', '/bhud s8 redo' in lines(w)[-1], True)
    if later:
        w = relog(w, 'ORIGINAL = DUP(%s)' % P)
        press(w, 's8', 'auto', 'mac', 's8')
    press(w, 's8 redo')
    check('8 redo%s: all eleven are back where you had them, and the copy is the original' % (', after a new login and a trip to the Mac' if later else ''), (dumped(w, HANDS), same(w, BEFORE, 'ORIGINAL')), (want, True))
    press(w, 's8', 'auto')
    check('8 and stay there', dumped(w, HANDS), want)
    press(w, 's8 undo', 's8 redo', 's8 undo')
    check('8 undo, redo, undo: the original', same(w, P, 'ORIGINAL'), True)
w = on()
w.run(HAND)
want = dumped(w, HANDS)
press(w, 'reset-s8')
check('8 a rebuild starts over: the layout has all of it', any(x in dumped(w, HANDS) for x in ('40,60', '512', '1={1=100', '1=CENTER,2=CENTER', '-500', '333')), False)
press(w, 's8 undo')
check('8 undo of the rebuild: all eleven at once, no reload needed', dumped(w, HANDS), want)
w = relog(w, 'ORIGINAL = DUP(%s)' % BEFORE)
check('8 and after a new login', dumped(w, HANDS), want)


def held(w, command, n=30, gap=0.05):
    for _ in range(n):
        w.slash(command)
        w.advance(gap)
    w.advance(1)


w = on()
w.run(HAND)
want = dumped(w, HANDS)
held(w, 'reset-s8')
held(w, 'reset-s8', 6, 0.8)
check('8 the rebuild key held down, then hit six times: one rebuild, the copy of your moves stays', w.ev('ElvDB.profiles["Bonhomme-S8-Last"].chat.panelWidth'), 512)
held(w, 's8 undo')
check('8 the undo key held down goes back one step, not two', (dumped(w, HANDS), same(w, BEFORE, 'ORIGINAL')), (want, True))
w = on()
press(w, 's8 undo')
held(w, 'reset-s8')
press(w, 'reset-s8')
w.advance(3)
press(w, 'reset-s8')
w.advance(3)
press(w, 'reset-s8')
check('8 rebuilds after an undo, confirmed twice: the original is still kept', same(w, BEFORE, 'ORIGINAL'), True)
press(w, 's8 undo', 's8 undo')
check('8 and undo gets there', same(w, P, 'ORIGINAL'), True)
w = world(MINE + 'function UnitCastingInfo() return "Smite" end')
for i in range(12):
    if i == 2:
        w.run('UnitCastingInfo = nil')
    w.slash('s8')
    w.advance(0.5)
check('8 a key hit every half second goes through once the cast is over', w.ev('current'), 'Bonhomme-S8')
w = world(MINE + 'function UnitCastingInfo() return "Smite" end')
held(w, 's8', 60)
check('8 a key held down during a cast says so once a second, not each time', 2 <= len(lines(w)) <= 4, True)
MOVED1231 = 'ps["ui.pos"] = { 100, 900 } BonhommeHUDDB.plan.point = { "CENTER", "CENTER", 7, 8 } '
w = world(LEFT + MOVED1231 + 'use("Bonhomme-Mac")')
check('8 first login over 1.23.1 with another character: Polestar goes back to where it was before', w.ev('ps["ui.pos"][1]'), 1700)
w = relog(w, 'use("Bonhomme-S8")')
check('8 and what you had moved on the 4K screen is there when you come back', (w.ev('ps["ui.pos"][1]'), w.ev('BonhommeHUDDB.plan.point[3]')), (100, 7))
w = world(LEFT + 'BonhommeHUDDB.scales = { ["Bonhomme-Mac"] = 0.6 } use("Bonhomme-Mac") function GetPhysicalScreenSize() return 3024, 1964 end')
press(w, 'auto')
check('8 first login over 1.23.1 on the MacBook: /bhud auto sets the Mac scale, and it is not overwritten', (w.ev('ElvDB.global.general.UIScale'), w.ev('BonhommeHUDDB.scales["Bonhomme-Mac"]')), (0.6, 0.6))
w = world(MINE + 'ElvDB.profiles["Bonhomme-S8-Before"] = "damaged" ElvDB.profiles["Bonhomme-S8-Last"] = "damaged"')
press(w, 's8')
w = relog(w)
said_ = ' '.join(lines(w))
check('8 a switch without the layout does not claim that nothing changed', ('no frame was moved' in said_, 'nothing changed' in said_.split('no frame was moved')[0]), (True, False))
w = on()
w.run('BonhommeHUDDB.note = "first"')
press(w, 'mac')
check('8 two reloads in a row: neither line is lost', w.ev('BonhommeHUDDB.note:find("first Then: ", 1, true)') is not None, True)

# undo, redo, rebuilds, moves and reloads in any order, fast and slow. Nothing you made may be gone: the original and your last move
bad, steps = [], 0
for seed in range(40):
    r = random.Random(1000 + seed)
    w = on()
    w.run(P + '.movers.OfMine = "TOP,ElvUIParent,TOP,1,-1"')
    mark, done = 1, []
    for _ in range(25):
        step = r.choice(('s8 undo', 's8 undo', 's8 redo', 's8 redo', 'reset-s8', 's8', 'auto', 'mac', 'back', 'move', 'move', 'relog'))
        done.append(step)
        steps += 1
        if step == 'move':
            if w.ev('current') == 'Bonhomme-S8':
                mark += 1
                w.run('%s.movers.OfMine = "TOP,ElvUIParent,TOP,%d,-1"' % (P, mark))
                if w.ev('BonhommeHUDDB.s8Hold'):          # moved on the original itself: that is the original now
                    w.run('ORIGINAL = DUP(%s)' % P)
        elif step == 'relog':
            w.run(LIT)
            w = relog(w, 'ORIGINAL = %s' % w.ev('LIT(ORIGINAL)'))
        else:
            w.slash(step)
            w.advance(r.choice((0.05, 0.3, 1)))
        kept = w.ev('(function() local n = {} for k, v in pairs(ElvDB.profiles) do if k:find("^Bonhomme%-S8") and type(v) == "table" and v.movers then n[#n + 1] = tostring(v.movers.OfMine) end end return table.concat(n, ";") end)()')
        first = [k for k in w.ev('(function() local n = {} for k in pairs(ElvDB.profiles) do if k:find("^Bonhomme%-S8") then n[#n + 1] = k end end return n end)()').values() if same(w, 'ElvDB.profiles["%s"].movers' % k, 'ORIGINAL.movers')]
        faults = [str(e) for e in w.ev('errs or {}').values()]
        if not first or ('TOP,%d,-1' % mark) not in kept or faults or said(w, 'step failed'):
            bad.append((seed, done, mark, kept, first, faults))
            break
check('8 %d steps in 40 random orders of undo, redo, rebuilds, moves and reloads: the original and your last move are always still there' % steps, bad, [])

print('== 9. what a third look found')
w = world(LEFT + MOVED1231 + 'ORIGINAL = DUP(ElvDB.profiles["Bonhomme-S8"]) use("Bonhomme-Mac")')
press(w, 'reset-s8')
for _ in range(2):
    press(w, 'reset-s8')
    w.advance(3)
press(w, 'reset-s8')
check('9 rebuilds before the first login pass over 1.23.1 data: what 1.23.1 left is the kept original', same(w, BEFORE + '.movers', 'ORIGINAL.movers'), True)
press(w, 's8 undo', 's8 undo')
check('9 and undo gets there', same(w, P + '.movers', 'ORIGINAL.movers'), True)
w = on()
w.run(HAND)
want = dumped(w, HANDS)
press(w, 's8 undo', 'reset-s8', 's8 redo')
check('9 undo by accident, then a rebuild, then redo: your moves are back', (dumped(w, HANDS), same(w, BEFORE, 'ORIGINAL')), (want, True))
press(w, 's8 undo')
for _ in range(8):
    press(w, 'reset-s8', 's8 undo')
kept = w.ev('(function() local n, mine = 0, 0 for k, v in pairs(ElvDB.profiles) do if k:find("Undone", 1, true) then n = n + 1 if v.chat and v.chat.panelWidth == 512 then mine = mine + 1 end end end return n .. " " .. mine end)()')
check('9 nine undos later: bare layouts are dropped, the one with your moves is not', kept, '6 1')
# two characters on this screen, each with its own second meter window
w = on('surname = "A"')
w.run('BonhommeHUDDB.s8DMHere = { ["SOMEONE ELSE"] = { [2] = { { "TOPLEFT", "UIParent", "TOPLEFT", 55, -66 } } } }')
press(w, 'reset-s8', 's8 undo', 's8 undo', 's8 redo')
check("9 another character's meter window is not touched by any of it", w.ev('BonhommeHUDDB.s8DMHere["SOMEONE ELSE"][2][1][4]'), 55)
w = on()
w.run(HAND)
w = relog(w, 'POLE = Polestar Polestar = nil')
press(w, 's8 undo')
w = relog(w)
press(w, 's8 redo')
check('9 undone while Polestar was not loaded: its place is not guessed later', w.ev('ps["ui.pos"][1]'), 100)
w = on()
w.run('ElvDB.global.general.UIScale = 0.56')
w = relog(w)
press(w, 'reset-s8')
w = relog(w)
at = w.ev('ElvDB.global.general.UIScale')
press(w, 's8 undo')
check('9 a scale of your own comes back with the undo of a rebuild', (at, w.ev('ElvDB.global.general.UIScale'), w.ev('reloaded')), (0.5333, 0.56, 1))
w = on()
w.run(HAND)
press(w, 'reset-s8', 's8 undo')
w.clear()
press(w, 's8 redo')
check('9 redo of a rebuild says that it is the rebuild, and that yours is kept', ('the rebuild that you had undone is on again' in lines(w)[-1], w.ev('ElvDB.profiles["Bonhomme-S8-Last"].chat.panelWidth')), (True, 512))
w = on()
w.run('ElvDB.global.general.UIScale = 0.6 use("Bonhomme-Mac")')
press(w, 'mac')
w.run('ElvDB.global.general.UIScale = 0.5333 BonhommeHUDDB.scaleOwner = "Bonhomme-S8"')
press(w, 's8 redo')
check('9 redo with nothing undone, from the Mac layout: the whole screen is set, and it says so', (w.ev('current'), w.ev('At("DamageMeter")'), 'Nothing was undone' in lines(w)[-1]), ('Bonhomme-S8', 'TOPLEFT UIParent TOPLEFT 16 -100', True))
w = world()
press(w, 's8 redo')
check('9 redo without any Bonhomme-S8 is a plain /bhud s8', (w.ev(P + '.movers.ElvAB_1'), w.ev('BonhommeHUDDB.s8LayoutVer')), ('BOTTOM,ElvUIParent,BOTTOM,0,46', '1.26.0'))
for first, then, end in (('reset-s8', 'mac', 'Bonhomme-Mac'), ('mac', 'reset-s8', 'Bonhomme-S8')):
    w = on('')
    w.run('combat = true')
    press(w, first, then)
    replaced = 'in place of' in lines(w)[-1]
    w.run('combat = false')
    w.fire('PLAYER_REGEN_ENABLED')
    w.advance(1)
    check('9 in a fight, %s and then %s: the last one runs after it, and chat said so' % (first, then), (replaced, w.ev('current'), w.ev('ElvDB.profiles["Bonhomme-S8-Last"] ~= nil')), (True, end, then == 'reset-s8'))

finish()
