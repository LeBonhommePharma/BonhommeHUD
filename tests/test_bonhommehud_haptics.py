"""BonhommeHUD 1.15.0: the haptics signal squares (addons/BonhommeHUD/Haptics.lua, /bhud haptics) and the Mac helper's
decoder (helpers/haptics/decoder.py). Lua 5.1, no game needed. Exit 1 when a check fails.

The mouse answers to what the pointer is over and to what happens in the game. The game half paints two squares; a helper on the Mac reads them and buzzes the mouse.

What it proves, in the state-record mock (the whole .toc loaded as the client loads it):
  1. off by default: no frame, no event but the one that reads the setting;
  2. on: the marker is cyan, the code black; each source gives its colour for a tenth of a second, then black;
  3. what is not a signal: the same unit pointed at again, a friendly NPC, a world unit's tooltip, an ally already
     under the line, a unit that is not in the party or raid, and every value the client marks secret;
  4. order: a higher priority replaces a lower one at once, a lower one waits for the black gap;
  5. off again: the squares hide, the events stop, a timer still waiting does nothing; the setting survives a reload;
  6. what it never does: no input, no protected call, no OnUpdate, no mouse;
  7. the two halves agree: the decoder's codes are the Lua file's, and the decoder reads the Lua's pulses as events.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld, ROOT  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

sys.path.insert(0, os.path.join(ROOT, 'helpers', 'haptics'))
import decoder  # noqa: E402

SRC = open(os.path.join(ROOT, 'addons', 'BonhommeHUD', 'Haptics.lua'), encoding='utf-8').read()
CODE = '\n'.join(line.split('--')[0] for line in SRC.split('\n'))   # comments left out

# the game calls Haptics.lua makes, on top of the state-record mock
GAME = r'''
mo = nil                -- the unit under the cursor: { guid, attack, friend, player } (any field may be SECRET)
function UnitExists(u) if u == "mouseover" then return mo ~= nil end return units[u] and units[u].exists or false end
function UnitGUID(u) if u == "mouseover" then return mo and mo.guid end return "Player-0000-0000ABCD" end
function UnitIsUnit(a, b) if a == "mouseover" and b == "player" then return mo and mo.me or false end return a == b end
function UnitCanAttack(_, u) if u == "mouseover" then return mo and mo.attack end return false end
function UnitIsFriend(_, u) if u == "mouseover" then return mo and mo.friend end return true end
function UnitIsPlayer(u) if u == "mouseover" then return mo and mo.player end return true end
hp = {}                 -- unit -> { now, max } (either may be SECRET)
function UnitHealth(u) return hp[u] and hp[u][1] or 100 end
function UnitHealthMax(u) return hp[u] and hp[u][2] or 100 end
function UnitIsDeadOrGhost(u) return hp[u] and hp[u].dead or false end
WorldFrame = NewObject("Frame", "WorldFrame")
GameTooltip = NewObject("GameTooltip", "GameTooltip")
GameTooltip.hooks = {}
function GameTooltip:HookScript(k, fn) self.hooks[k] = self.hooks[k] or {} table.insert(self.hooks[k], fn) end
function GameTooltip:GetOwner() if ownerThrows then error("no owner") end return self.owner end
function tip(owner) GameTooltip.owner = owner for _, fn in ipairs(GameTooltip.hooks.OnShow or {}) do fn(GameTooltip) end end
button = NewObject("Button", "SomeActionButton")
input = 0               -- anything that would act for the player counts here
for _, n in ipairs({ "CastSpellByName", "UseAction", "RunMacroText", "TargetUnit", "CameraOrSelectOrMoveStart", "JumpOrAscendStart" }) do
  _G[n] = function() input = input + 1 end
end
'''
H = 'NS.Haptics'


def world(extra='', saved=''):
    return StateWorld(setup=GAME + extra, saved=saved)


def code(w):
    rgb = w.ev('%s.state.codeRGB' % H)
    return None if rgb is None else (int(rgb[1]), int(rgb[2]), int(rgb[3]))


def marker(w):
    rgb = w.ev('%s.state.markerRGB' % H)
    return None if rgb is None else (int(rgb[1]), int(rgb[2]), int(rgb[3]))


def point(w, guid, attack=False, friend=False, player=False):
    lua = lambda b: 'true' if b else 'false'
    w.run('mo = { guid = %r, attack = %s, friend = %s, player = %s }' % (guid, lua(attack), lua(friend), lua(player)))
    w.fire('UPDATE_MOUSEOVER_UNIT')


def driver_events(w):
    """Events the Haptics driver frame is registered for (the frame with the haptics OnEvent)."""
    return w.ev('(function() local t = {} for k in pairs(NS.Haptics.driver.ev) do t[#t+1] = k end table.sort(t) return table.concat(t, ",") end)()')


RED, GREEN, MAGENTA, YELLOW, BLUE, WHITE, BLACK, CYAN = (1, 0, 0), (0, 1, 0), (1, 0, 1), (1, 1, 0), (0, 0, 1), (1, 1, 1), (0, 0, 0), (0, 1, 1)

# 1. off by default --------------------------------------------------------------------------------------------------
w = world()
check('1 off by default: the setting reads off', w.ev('BonhommeHUDDB.haptics and BonhommeHUDDB.haptics.on'), False)
check('1 off: no squares are made', w.ev('%s.state.frame == nil' % H), True)
check('1 off: no game event is listened to', driver_events(w), '')
point(w, 'Creature-1', attack=True)
check('1 off: pointing at an enemy paints nothing', code(w), None)
w.clear(); w.slash('haptics')
check('1 /bhud haptics says off and where the helper is', (w.said('off (the default)'), w.said('helpers/haptics/README.md')), (True, True))
w.clear(); w.slash('haptics test')
check('1 /bhud haptics test while off asks to turn it on', w.said('/bhud haptics on'), True)

# 2. on, each source ---------------------------------------------------------------------------------------------------
w.clear(); w.slash('haptics on')
check('2 on: saved, squares shown, marker cyan, code black', (w.ev('BonhommeHUDDB.haptics.on'), w.ev('%s.state.frame:IsShown()' % H), marker(w), code(w)), (True, True, CYAN, BLACK))
check('2 on: the five events are listened to', all(e in driver_events(w) for e in ('UPDATE_MOUSEOVER_UNIT', 'UNIT_HEALTH', 'SPELL_ACTIVATION_OVERLAY_GLOW_SHOW')), True)
check('2 on: the squares sit in the top-left corner, above everything, and take no mouse',
      (w.ev('%s.state.frame.points[1][1]' % H), w.ev('%s.state.frame.mouse' % H)), ('TOPLEFT', False))
side = w.ev('%s.state.side' % H)
check('2 size: 4 physical pixels on the 1964-pixel panel at scale 1 is 4*768/1964 units', abs(side - 4 * 768 / 1964) < 1e-9, True)

point(w, 'Creature-1', attack=True)
check('2 an enemy under the cursor: red', code(w), RED)
w.advance(0.11)
check('2 a tenth of a second later: black', code(w), BLACK)
point(w, 'Creature-1', attack=True)
w.advance(0.3)
check('2 the same unit again: no second pulse', w.ev('%s.state.sent.enemy' % H), 1)
point(w, 'Player-2', friend=True, player=True)
check('2 a friendly player: green', code(w), GREEN)
w.advance(0.3)
point(w, 'Creature-3', friend=True, player=False)
w.advance(0.3)
check('2 a friendly NPC: nothing', w.ev('%s.state.sent.friend' % H), 1)
w.run('mo = { me = true, guid = "Player-0000-0000ABCD" }'); w.fire('UPDATE_MOUSEOVER_UNIT'); w.advance(0.3)
check('2 yourself: nothing', (w.ev('%s.state.sent.enemy' % H), w.ev('%s.state.sent.friend' % H)), (1, 1))

w.run('tip(button)')
check('2 a tooltip for an interface element: magenta', code(w), MAGENTA)
w.advance(0.3)
w.run('tip(UIParent)'); w.run('tip(WorldFrame)'); w.advance(0.3)
check('2 a world unit\'s tooltip (owned by UIParent or WorldFrame): nothing', w.ev('%s.state.sent.ui' % H), 1)

w.run('hp.party1 = { 30, 100 }'); w.fire('UNIT_HEALTH', 'party1')
check('2 a party member under 35%: yellow', code(w), YELLOW)
w.advance(0.3)
w.run('hp.party1 = { 20, 100 }'); w.fire('UNIT_HEALTH', 'party1'); w.advance(4)
check('2 still under the line: no second pulse', w.ev('%s.state.sent.ally' % H), 1)
w.run('hp.party1 = { 40, 100 }'); w.fire('UNIT_HEALTH', 'party1')
w.run('hp.party1 = { 30, 100 }'); w.fire('UNIT_HEALTH', 'party1'); w.advance(0.3)
check('2 back to 40% (under the line + 10) and down again: no pulse', w.ev('%s.state.sent.ally' % H), 1)
w.run('hp.party1 = { 60, 100 }'); w.fire('UNIT_HEALTH', 'party1')
w.run('hp.party1 = { 30, 100 }'); w.fire('UNIT_HEALTH', 'party1'); w.advance(0.3)
check('2 up past 45% and down again: a second pulse', w.ev('%s.state.sent.ally' % H), 2)
w.run('hp.target = { 5, 100 }'); w.fire('UNIT_HEALTH', 'target')
w.run('hp.player = { 5, 100 }'); w.fire('UNIT_HEALTH', 'player'); w.advance(0.3)
check('2 your target or yourself: not an ally signal (the low-health edge covers you)', w.ev('%s.state.sent.ally' % H), 2)
w.run('hp.raid12 = { 10, 100, dead = true }'); w.fire('UNIT_HEALTH', 'raid12'); w.advance(0.3)
check('2 a dead raid member: nothing', w.ev('%s.state.sent.ally' % H), 2)

w.fire('SPELL_ACTIVATION_OVERLAY_GLOW_SHOW', 48108)
check('2 a spell of yours lights up: blue', code(w), BLUE)
w.advance(0.3)
w.fire('SPELL_ACTIVATION_OVERLAY_GLOW_SHOW', 48108); w.advance(0.3)
check('2 the same spell within a second: no second pulse', w.ev('%s.state.sent.proc' % H), 1)

# 3. secret values ----------------------------------------------------------------------------------------------------
w = world(saved='BonhommeHUDDB = { trimmed = true, haptics = { on = true } }')
check('3 saved on: the squares are back after a reload', (w.ev('%s.state.frame:IsShown()' % H), marker(w)), (True, CYAN))
w.run('mo = { guid = "Creature-9", attack = SECRET }'); w.fire('UPDATE_MOUSEOVER_UNIT'); w.advance(0.3)
w.run('mo = { guid = SECRET, attack = false, friend = SECRET, player = true }'); w.fire('UPDATE_MOUSEOVER_UNIT'); w.advance(0.3)
w.run('hp.party2 = { SECRET, 100 }'); w.fire('UNIT_HEALTH', 'party2')
w.run('hp.party3 = { 10, SECRET }'); w.fire('UNIT_HEALTH', 'party3'); w.advance(0.3)
w.fire('SPELL_ACTIVATION_OVERLAY_GLOW_SHOW', w.ev('SECRET')); w.advance(0.3)
sent = w.ev('(function() local n = 0 for k, v in pairs(%s.state.sent) do if k ~= "proc" then n = n + v end end return n end)()' % H)
check('3 a secret reaction, friendship or health: no pulse, never a guess', sent, 0)
check('3 nothing failed on the way', w.ev('%s.lastError == nil' % H), True)
w.run('ownerThrows = true; tip(button)')
check('3 a tooltip call that fails is kept in lastError, and the squares still answer', (w.ev('%s.lastError ~= nil' % H), code(w)), (False, BLACK))
point(w, 'Creature-10', attack=True)
check('3 after it: red as before', code(w), RED)

# 4. order --------------------------------------------------------------------------------------------------------------
w = world(saved='BonhommeHUDDB = { trimmed = true, haptics = { on = true } }')
point(w, 'Player-5', friend=True, player=True)
w.run('hp.party1 = { 10, 100 }'); w.fire('UNIT_HEALTH', 'party1')
check('4 a low ally replaces a friendly mouseover at once (higher priority)', code(w), YELLOW)
w.run('tip(button)')
check('4 a tooltip while yellow shows: yellow stays', code(w), YELLOW)
w.advance(0.105)
check('4 then black for the gap', code(w), BLACK)
w.advance(0.09)
check('4 then the waiting magenta', code(w), MAGENTA)
w.advance(0.3)
point(w, 'Creature-20', attack=True); w.advance(0.105)
point(w, 'Creature-21', attack=True)
check('4 a second red during the gap waits: still black', code(w), BLACK)
w.advance(0.09)
check('4 then red again, after black: two separate events for the reader', (code(w), w.ev('%s.state.sent.enemy' % H)), (RED, 2))

# 5. off again, commands -------------------------------------------------------------------------------------------------
point(w, 'Creature-22', attack=True)    # waiting on the gap
w.clear(); w.slash('haptics off')
w.advance(1)
check('5 off: squares hidden, events stopped, the waiting pulse never shows', (w.ev('%s.state.frame:IsShown()' % H), driver_events(w), w.ev('%s.state.sent.enemy' % H)), (False, '', 2))
w.slash('haptics on'); w.slash('haptics enemy off')
point(w, 'Creature-23', attack=True); w.advance(0.3)
check('5 /bhud haptics enemy off: red stops, the setting is saved', (w.ev('%s.state.sent.enemy' % H), w.ev('BonhommeHUDDB.haptics.enemy')), (2, False))
w.clear(); w.slash('haptics size 8')
check('5 /bhud haptics size 8: 8 physical pixels', (w.ev('BonhommeHUDDB.haptics.px'), abs(w.ev('%s.state.side' % H) - 8 * 768 / 1964) < 1e-9), (8, True))
w.clear(); w.slash('haptics size 40')
check('5 size 40 is refused, the size stays 8', (w.said('2 to 16'), w.ev('BonhommeHUDDB.haptics.px')), (True, 8))
w.clear(); w.slash('haptics size nan'); w.slash('haptics size inf')
check('5 NEGATIVE size nan and size inf are refused, the size stays 8', (w.said('2 to 16'), w.ev('BonhommeHUDDB.haptics.px')), (True, 8))
w.clear(); w.slash('haptics low nan')
check('5 NEGATIVE low nan is refused, the line stays 35', (w.said('10 to 90'), w.ev('BonhommeHUDDB.haptics.low')), (True, 35))
w.run('BonhommeHUDDB.haptics.px = 0/0 BonhommeHUDDB.haptics.low = 0/0')
w.ev('%s.Settings()' % H)
check('5 NEGATIVE a nan already saved goes back to the default when the settings are read', (w.ev('BonhommeHUDDB.haptics.px'), w.ev('BonhommeHUDDB.haptics.low')), (4, 35))
w.run('BonhommeHUDDB.haptics.px = 8')
w.ev('%s.Layout()' % H)
w.clear(); w.slash('haptics low 50')
check('5 /bhud haptics low 50', w.ev('BonhommeHUDDB.haptics.low'), 50)
w.clear(); w.slash('haptics bogus')
check('5 an unknown word prints the usage', w.said('usage: /bhud haptics'), True)
w.clear(); w.slash('haptics test'); w.advance(3)
check('5 /bhud haptics test shows all six colours once and names each', (w.ev('%s.state.sent.test' % H), w.said('white:'), w.said('yellow:'), w.said('magenta:')), (1, True, True, True))
w.clear(); w.slash('help')
check('5 /bhud help lists /bhud haptics', w.said('/bhud haptics on|off'), True)
check('6 no input was ever made for the player', w.ev('input'), 0)

# 6. what it never does (the source) -----------------------------------------------------------------------------------
for bad in ('OnUpdate', 'CastSpell', 'UseAction', 'RunMacro', 'TargetUnit', 'SecureActionButton', 'SetBinding', 'Click(', 'SendChatMessage', 'COMBAT_LOG'):
    check('6 the code never names %s' % bad, bad in CODE, False)
check('6 EnableMouse is only ever false', re.findall(r'EnableMouse\(([^)]*)\)', CODE), ['false'])

# 7. the two halves agree -----------------------------------------------------------------------------------------------
w = world()
lua_codes = {}
for name in ('enemy', 'friend', 'ui', 'ally', 'proc', 'test'):
    lua_codes[tuple(int(w.ev('%s.CODES.%s[%d]' % (H, name, i))) for i in (1, 2, 3))] = name
check('7 the decoder\'s codes are exactly the Lua file\'s', lua_codes, decoder.CODES)
check('7 the decoder\'s marker is the Lua file\'s', tuple(int(w.ev('%s.MARKER[%d]' % (H, i))) for i in (1, 2, 3)), decoder.MARKER)
check('7 no two codes share a colour, none is black or the marker', len(set(decoder.CODES)) == len(decoder.CODES) and (0, 0, 0) not in decoder.CODES and decoder.MARKER not in decoder.CODES, True)
check('7 the decoder\'s self-test', decoder.selftest() > 0, True)

# the reader on the Lua's own pulses: sample every 1/60 s, as the helper's capture does
w = world(saved='BonhommeHUDDB = { trimmed = true, haptics = { on = true } }')
d = decoder.Decoder()
events = []


def frame():
    m, c = marker(w), code(w)
    got = d.feed(tuple(255 * v for v in m), tuple(255 * v for v in c))
    if got:
        events.append(got)


script = [
    (0.0, lambda: point(w, 'Creature-30', attack=True)),
    (0.5, lambda: point(w, 'Creature-31', attack=True)),
    (1.0, lambda: point(w, 'Player-32', friend=True, player=True)),
    (1.04, lambda: (w.run('hp.party1 = { 10, 100 }'), w.fire('UNIT_HEALTH', 'party1'))),
    (1.6, lambda: w.run('tip(button)')),
    (2.0, lambda: w.fire('SPELL_ACTIVATION_OVERLAY_GLOW_SHOW', 17)),
]
t, step = 0.0, 1 / 60
for at, act in script + [(3.0, lambda: None)]:
    while t + step <= at:
        w.advance(step); t += step; frame()
    act(); frame()
check('7 read at 60 frames a second, the pulses come out as the events that made them, once each',
      events, ['enemy', 'enemy', 'friend', 'ally', 'ui', 'proc'])
d2 = decoder.Decoder()
w.slash('haptics off')
check('7 off: the marker is gone, so the reader reads nothing', d2.feed((0, 0, 0), (255, 0, 0)), None)

# find the squares in a captured picture, as the helper does: a 40 x 30 picture with a 6-pixel title bar
pic = {}
for y in range(30):
    for x in range(40):
        pic[(x, y)] = (40, 40, 40)
for y in range(6, 10):
    for x in range(0, 4):
        pic[(x, y)] = (0, 255, 255)
    for x in range(4, 8):
        pic[(x, y)] = (255, 255, 0)
at = decoder.find_marker(lambda x, y: pic[(x, y)], 40, 30)
check('7 the helper finds the marker under a title bar, with its size', at, (0, 6, 4))
check('7 and samples the middle of each square', decoder.sample(lambda x, y: pic[(x, y)], at), ((0, 255, 255), (255, 255, 0)))

# a run of cyan pixels of the game itself at the picture's edge is not a marker: the code square would be outside
edge = {(x, y): (40, 40, 40) for y in range(192) for x in range(192)}
edge[(190, 191)] = edge[(191, 191)] = (0, 255, 255)
check('7 NEGATIVE two cyan pixels in the picture\'s last corner are not taken for the marker', decoder.find_marker(lambda x, y: edge[(x, y)], 192, 192, limit=192), None)
for x in range(186, 192):
    for y in range(100, 106):
        edge[(x, y)] = (0, 255, 255)
check('7 NEGATIVE nor a cyan block against the right edge, with no room for the code square', decoder.find_marker(lambda x, y: edge[(x, y)], 192, 192, limit=192), None)
check('7 fits: both squares inside the picture, or not', (decoder.fits((0, 6, 4), 40, 30), decoder.fits((33, 6, 4), 40, 30), decoder.fits((0, 27, 4), 40, 30)), (True, False, False))


def squares(side, code, top=6, w=40, h=30):
    p = {(x, y): (40, 40, 40) for y in range(h) for x in range(w)}
    for y in range(top, top + side):
        for x in range(side):
            p[(x, y)] = (0, 255, 255)
        for x in range(side, 2 * side):
            p[(x, y)] = code
    return p


# the helper's per-frame reading (decoder.Tracker, which capture_mac.py hands every frame)
tr, RED8 = decoder.Tracker(), (255, 0, 0)
p4 = squares(4, (0, 0, 0))
check('7 tracker: the first frame finds the squares and reads them', (tr.read(lambda x, y: p4[(x, y)], 40, 30, 100.0), tr.at), (((0, 255, 255), (0, 0, 0)), (0, 6, 4)))
p8 = squares(8, RED8)                                   # "/bhud haptics size 8": the squares grow where they stand
got = tr.read(lambda x, y: p8[(x, y)], 40, 30, 100.1)
check('7 tracker: grown squares read cyan where the code was, and the remembered place is dropped at once', (got, tr.at), (((0, 255, 255), (0, 255, 255)), None))
check('7 tracker: the next frame finds them at their new size and reads the code again', (tr.read(lambda x, y: p8[(x, y)], 40, 30, 100.2), tr.at), (((0, 255, 255), RED8), (0, 6, 8)))
dT, seen = decoder.Decoder(), []
trT = decoder.Tracker()
for i, pic_i in enumerate([squares(4, (0, 0, 0)), squares(4, RED8), squares(4, (0, 0, 0)), squares(8, (0, 0, 0)), squares(8, (0, 0, 0)), squares(8, RED8), squares(8, (0, 0, 0))]):
    g = trT.read(lambda x, y: pic_i[(x, y)], 40, 30, 200 + i / 60)
    if g is not None:
        seen.append(dT.feed(*g))
check('7 tracker and decoder together: an event before the squares grow and one after both come through', [e for e in seen if e], ['enemy', 'enemy'])
none = {(x, y): (40, 40, 40) for y in range(30) for x in range(40)}
trN = decoder.Tracker()
check('7 tracker: no marker gives one black reading, then leaves the frames alone for two seconds, then looks again',
      (trN.read(lambda x, y: none[(x, y)], 40, 30, 10.0), trN.read(lambda x, y: none[(x, y)], 40, 30, 11.0), trN.read(lambda x, y: p4[(x, y)], 40, 30, 12.1)),
      (((0, 0, 0), (0, 0, 0)), None, ((0, 255, 255), (0, 0, 0))))
trS = decoder.Tracker()
trS.read(lambda x, y: p4[(x, y)], 40, 30, 1.0)
small = {(x, y): (40, 40, 40) for y in range(8) for x in range(6)}
check('7 NEGATIVE tracker: a picture that became too small for the remembered place is searched again, never read outside', (trS.read(lambda x, y: small[(x, y)], 6, 8, 1.1), trS.at), (((0, 0, 0), (0, 0, 0)), None))

# 8. the helper -----------------------------------------------------------------------------------------------------------
import subprocess  # noqa: E402
HELP = os.path.join(ROOT, 'helpers', 'haptics')
r = subprocess.run([sys.executable, '-B', os.path.join(HELP, 'bonhomme_haptics.py'), '--selftest'], capture_output=True, text=True)
check('8 the helper\'s self-test passes without a Mac', (r.returncode, 'rate limits hold' in r.stdout), (0, True))
for name in ('bonhomme_haptics.py', 'capture_mac.py', 'decoder.py'):
    text = open(os.path.join(HELP, name), encoding='utf-8').read()
    body = '\n'.join(line.split('#')[0] for line in text.split('\n'))
    found = [w for w in ('CGEvent', 'pynput', 'pyautogui', 'keyboard', 'AppleScript', 'osascript', 'IOHID') if w in body]
    check('8 %s names no way to send a key or a click' % name, found, [])
plugin = open(os.path.join(HELP, 'logi-plugin', 'src', 'BonhommeHapticsPlugin.cs'), encoding='utf-8').read()
check('8 the plugin listens on this Mac only', ('IPAddress.Loopback' in plugin, 'IPAddress.Any' in plugin), (True, False))
names = re.findall(r'"(\w+)"', plugin.split('Names =')[1].split(';')[0])
check('8 the plugin accepts exactly the decoder\'s events', sorted(names), sorted(decoder.CODES.values()))
mapping = open(os.path.join(HELP, 'logi-plugin', 'src', 'package', 'events', 'extra', 'eventMapping.yaml'), encoding='utf-8').read()
events = open(os.path.join(HELP, 'logi-plugin', 'src', 'package', 'events', 'DefaultEventSource.yaml'), encoding='utf-8').read()
WAVES = {'sharp_state_change', 'damp_state_change', 'sharp_collision', 'damp_collision', 'subtle_collision', 'happy_alert',
         'angry_alert', 'completed', 'square', 'wave', 'firework', 'mad', 'knock', 'jingle', 'ringing'}
mapped = dict(re.findall(r'^    (bhud_\w+):\n        DEFAULT: (\w+)', mapping, re.M))
check('8 every event is declared and mapped to one of Logitech\'s fifteen waveforms',
      (sorted(re.findall(r'name: (bhud_\w+)', events)), sorted(mapped), all(v in WAVES for v in mapped.values())),
      (sorted('bhud_' + n for n in decoder.CODES.values()),) * 2 + (True,))

finish()
