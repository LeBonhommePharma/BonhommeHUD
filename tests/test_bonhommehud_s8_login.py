"""BonhommeHUD 1.26.0: the login on the ViewFinity S8 (4K), the state LP's first login on 1.25.0 was in, and /bhud speed.

22 Dec 2026, on the 4K screen: Entropic was on another ElvUI profile, ElvUI's Multi-Monitor switch was on and the UI scale was
the Mac's. 1.25.0 asked "is the profile Bonhomme-S8?", found it was not, and printed a hint. Here that state is built from LP's
exported profile and the login has to do the rest by itself.

  1. that login: the layout comes on, the scale too, without a reload; the other profile is not touched
  2. when it cannot at once: a fight, a cast, a loading screen, ElvUI still starting
  3. who is left alone: you left the layout yourself, the HUD is off, another screen
  4. back on the MacBook's screen
  5. his three characters on one shared profile, one after the other: whose colour the cast bar has
  6. Polestar's look on this screen, and back
  7. the gold plan's size
  8. /bhud speed: down by itself, up only when a number is typed, and exactly back
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import P, dumped, mover, said, world  # noqa: E402

MAC = 'ElvDB.profiles["Bonhomme-Mac"]'
# the state of that login: the Mac's profile and scale, the squeeze on, and calls counted
LP = r'''
surname = "Entropic"
local new = NewObject
NewObject = function(...) local f = new(...) f.SetScale = function(o, k) o.scale = k end f.GetScale = function(o) return o.scale end return f end
units.player.class = "PRIEST"
ElvDB.global.general.eyefinity = true
ElvDB.global.general.UIScale = 0.6
pixel, updates = 0, 0
ElvUI[1].PixelScaleChanged = function() pixel = pixel + 1 end
ElvUI[1].UpdateAll = function() updates = updates + 1 end
MACBEFORE = DUP(ElvDB.profiles["Bonhomme-Mac"])
HUD2BEFORE = DUP(ElvDB.profiles["Bonhomme-HUD2"])
'''
ME = 'BonhommeHUDDB.%s["Bonhomme Entropic"]'


def login(extra='', saved=''):
    return world(LP + extra, saved, stays=False)


def scale(w):
    return round(float(w.ev('ElvDB.global.general.UIScale')), 4)


def again(w):
    w.fire('PLAYER_ENTERING_WORLD')
    w.advance(12)


# ---------------------------------------------------------------------------------------------------------------------
print("== 1. LP's login of 22 Dec: the Mac's profile on the 4K screen")
w = login()
check('1 the 4K layout is on', w.ev('current'), 'Bonhomme-S8')
check('1 with every place written', (mover(w, 'MinimapMover'), w.ev('BonhommeHUDDB.s8LayoutVer')), ('TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16', '1.26.0'))
check('1 at 0.5333, put on by ElvUI there and then', (scale(w), w.ev('pixel') >= 1, w.ev('updates') >= 1), (0.5333, True, True))
check('1 without a reload', w.ev('reloaded or 0'), 0)
check('1 the Multi-Monitor squeeze is off', w.ev('ElvDB.global.general.eyefinity'), False)
check("1 the Mac's profile is what it was, value for value", dumped(w, MAC) == dumped(w, 'MACBEFORE'), True)
check('1 and so is the other one', dumped(w, 'ElvDB.profiles["Bonhomme-HUD2"]') == dumped(w, 'HUD2BEFORE'), True)
check('1 it says what it did and how to leave', said(w, 'this is the 4K ViewFinity S8') and said(w, '/bhud back leaves it'), True)
check('1 no error', said(w, 'error'), False)
n = w.ev('updates')
w.clear()
again(w)
check('1 the next loading screen does nothing more', (w.ev('current'), w.ev('updates'), said(w, 'ElvUI profile')), ('Bonhomme-S8', n, False))
w.slash('back')
check('1 /bhud back: the profile and the scale of before', (w.ev('current'), scale(w)), ('Bonhomme-Mac', 0.6))
again(w)
check('1 and it stays left at the next login', w.ev('current'), 'Bonhomme-Mac')
w = login('ElvUI[1].PixelScaleChanged = nil uic = 0 ElvUI[1].UIScale = function() uic = uic + 1 end')
check("1 an older ElvUI without that call gets its older one", (w.ev('current'), w.ev('uic') >= 1, w.ev('reloaded or 0')), ('Bonhomme-S8', True, 0))
w = login('ElvDB.global.general.eyefinity = false ElvDB.global.general.ultrawide = false')
check('1 the same with the squeeze off already', (w.ev('current'), said(w, 'Multi-Monitor')), ('Bonhomme-S8', False))
w = login('ElvDB.profiles["Bonhomme-Mac"] = nil current = "Bonhomme-HUD2" ElvUI[1].db = ElvDB.profiles[current]')
check('1 from Bonhomme-HUD2, with no Bonhomme-Mac', (w.ev('current'), mover(w, 'MinimapMover')), ('Bonhomme-S8', 'TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16'))

# his three characters had 1.25.0's layout on Bonhomme-S8 from "/bhud s8" typed on one of them; the profile is shared
print('== 1b. the other two characters, after /bhud s8 was typed on the first')
w = login()
w.run('%s.movers.LeftChatMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60"' % P)
for who, cls in (('Enthalpic', 'PALADIN'), ('Energetic', 'SHAMAN')):
    saved = 'BonhommeHUDDB = ' + w.ev('(function() local function d(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end '
                                      'local o = {} for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end return "{" .. table.concat(o, ",") .. "}" end return d(BonhommeHUDDB) end)()')
    prof = w.ev('(function() local function d(t) if type(t) == "string" then return string.format("%%q", t) elseif type(t) ~= "table" then return tostring(t) end '
                'local o = {} for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end return "{" .. table.concat(o, ",") .. "}" end return d(%s) end)()' % P)
    v = login('surname, units.player.class = "%s", "%s" ElvDB.global.general.UIScale = 0.5333 ElvDB.profiles["Bonhomme-S8"] = %s' % (who, cls, prof), saved)
    check('1b %s comes on by itself, and the chat you moved stays' % who, (v.ev('current'), mover(v, 'LeftChatMover')), ('Bonhomme-S8', 'BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,40,60'))

# ---------------------------------------------------------------------------------------------------------------------
print('== 2. when it cannot at once')
w = login('combat = true')
check('2 a login in a fight: nothing changes in it', (w.ev('current'), scale(w), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-Mac', 0.6, True))
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
w.advance(5)
check('2 when it ends the layout comes on', (w.ev('current'), scale(w), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-S8', 0.5333, False))
w = login('function UnitCastingInfo() return casting end casting = "Frostbolt"')
check('2 in a cast it waits', w.ev('current'), 'Bonhomme-Mac')
w.run('casting = nil')
w.advance(4)
check('2 and comes on after it', w.ev('current'), 'Bonhomme-S8')
w = login('ElvUI[1].Initialize = function() end ElvUI[1].Initialized = false')
check('2 ElvUI still starting: it waits', w.ev('current'), 'Bonhomme-Mac')
w.run('ElvUI[1].Initialized = true')
w.advance(4)
check('2 and comes on when it has started', w.ev('current'), 'Bonhomme-S8')
w = login('casting = "x" function UnitCastingInfo() return casting end')
w.advance(120)
w.run('casting = nil')
w.advance(120)
check('2 it gives up after a minute, so it can never surprise you later', w.ev('current'), 'Bonhomme-Mac')
again(w)
check('2 the next loading screen tries again', w.ev('current'), 'Bonhomme-S8')
w = login('ElvUI[1].data.SetProfile = function() end')
check('2 an ElvUI that refuses the profile: said, and no frame of that profile moves', (said(w, 'ElvUI did not change to') or said(w, 'could not be made'), w.ev('current'), scale(w), dumped(w, MAC + '.movers') == dumped(w, 'MACBEFORE.movers')), (True, 'Bonhomme-Mac', 0.6, True))

# ---------------------------------------------------------------------------------------------------------------------
print('== 3. who is left alone')
STAY = 'BonhommeHUDDB = { s8Stay = { ["Bonhomme Entropic"] = true } }'
w = login(saved=STAY)
check('3 you left the layout on this screen before: the profile and scale stay', (w.ev('current'), scale(w)), ('Bonhomme-Mac', 0.6))
check('3 but the squeeze goes off for that profile too', w.ev('ElvDB.global.general.eyefinity'), False)
check('3 and a line says what /bhud s8 does', said(w, '/bhud s8'), True)
w.slash('s8')
w.advance(3)
check('3 /bhud s8 takes that back', w.ev('BonhommeHUDDB.s8Stay == nil or BonhommeHUDDB.s8Stay["Bonhomme Entropic"] == nil'), True)
for cmd in ('mac', '1', '2', 'desk', 'tv'):
    w = login('ElvDB.profiles["Bonhomme-HUD"] = DUP(ElvDB.profiles["Bonhomme-Mac"]) ElvDB.profiles["Bonhomme-TV-Couch"] = { movers = { A = "1" } }')
    w.slash(cmd)
    w.advance(3)
    left = w.ev('current')
    again(w)
    check('3 after /bhud %s the login leaves you there' % cmd, (left != 'Bonhomme-S8', w.ev('current') == left), (True, True))
w = login(saved='BonhommeHUDDB = { s8Stay = { ["Bonhomme Enthalpic"] = true } }')
check("3 another character's choice is that character's only", w.ev('current'), 'Bonhomme-S8')
w = login(saved='BonhommeHUDDB = { enabled = false }')
check('3 the HUD turned off by /bhud revert: nothing', w.ev('current'), 'Bonhomme-Mac')
for size in ('3024, 1964', '1920, 1080', '2560, 1440'):
    w = login('function GetPhysicalScreenSize() return %s end' % size)
    check('3 a screen of %s: nothing, the squeeze setting included' % size, (w.ev('current'), scale(w), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-Mac', 0.6, True))
w = login('GetPhysicalScreenSize = nil')
check('3 a screen that cannot be read: nothing', w.ev('current'), 'Bonhomme-Mac')
w = login()
w.slash('uniform')
w.advance(10)
again(w)
check("3 /bhud sync's own login run never takes it off again", w.ev('current'), 'Bonhomme-S8')

# ---------------------------------------------------------------------------------------------------------------------
print("== 4. back on the MacBook's screen")
w = login()
w.run('function GetPhysicalScreenSize() return 3024, 1964 end')
again(w)
check('4 a character that came by itself goes back by itself, scale and squeeze setting included', (w.ev('current'), scale(w), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-Mac', 0.6, True))
check('4 without a reload', w.ev('reloaded or 0'), 0)
w.run('function GetPhysicalScreenSize() return 3840, 2160 end')
again(w)
check('4 and comes on again here', (w.ev('current'), scale(w), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-S8', 0.5333, False))

# ---------------------------------------------------------------------------------------------------------------------
print('== 5. priest, paladin and shaman in turn on the one shared profile')
CB = P + '.unitframe.units.player.castbar.customColor.'
HEX = 'string.format("%02X%02X%02X", ' + ','.join(CB + 'color.' + k + '*255+0.5' for k in 'rgb') + ')'
PINK = ('for _, n in ipairs({ "Bonhomme-Mac", "Bonhomme-HUD2" }) do local c = ElvDB.profiles[n].unitframe.units.player.castbar c.customColor = c.customColor or {} local k = c.customColor '
        'k.enable, k.useClassColor, k.useReactionColor = true, false, false k.color = { r = 0xF5/255, g = 0x8C/255, b = 0xBA/255 } end')
w = login(PINK)
seen = [(w.ev(CB + 'useClassColor'), w.ev(HEX))]
for who, cls in (('Enthalpic', 'PALADIN'), ('Energetic', 'SHAMAN'), ('Entropic', 'PRIEST')):
    w.run('surname, units.player.class = "%s", "%s"' % (who, cls))
    again(w)
    seen.append((w.ev(CB + 'useClassColor'), w.ev(HEX)))
check("5 the paladin's fixed pink in the profile: each one gets its own class colour at login", seen, [(True, 'FFFFFF'), (True, 'F58CBA'), (True, '0070DE'), (True, 'FFFFFF')])

# ---------------------------------------------------------------------------------------------------------------------
print("== 6. Polestar's look here, and back")
DRESS = 'ps["guideWindow.idleAlpha"] = 0.6 ps["qol.buttonDock"] = false'
w = login(DRESS)
check('6 the list is solid enough to read and the target button is docked', (w.ev('ps["guideWindow.idleAlpha"]'), w.ev('ps["qol.buttonDock"]')), (0.95, True))
w.slash('mac')
check('6 both are back on the Mac', (w.ev('ps["guideWindow.idleAlpha"]'), w.ev('ps["qol.buttonDock"]')), (0.6, False))
w = login('ps["guideWindow.idleAlpha"] = 0.8 ps["qol.buttonDock"] = false')
check('6 a fade of your own is left alone', w.ev('ps["guideWindow.idleAlpha"]'), 0.8)
w.run('ps["qol.buttonDock"] = false')
again(w)
check('6 a button you undock again stays undocked', w.ev('ps["qol.buttonDock"]'), False)
w.slash('mac')
check('6 and nothing of yours is overwritten on leaving', (w.ev('ps["guideWindow.idleAlpha"]'), w.ev('ps["qol.buttonDock"]')), (0.8, False))

# ---------------------------------------------------------------------------------------------------------------------
print("== 7. the gold plan's size")
w = login()
w.run('PF = nil for _, f in ipairs(frames) do if f.scripts.OnDragStop then PF = PF or f end end')
k = w.ev('PF:GetScale()')
check('7 1.3 on this screen', k, 1.3)
check('7 its corner where it belongs (16, 250), whatever the size', (round(w.ev('PF.points[1][4]') * k, 3), round(w.ev('PF.points[1][5]') * k, 3)), (16, 250))
w.slash('plan size 1.6')
check('7 /bhud plan size 1.6', (w.ev('PF:GetScale()'), round(w.ev('PF.points[1][4]') * 1.6, 3)), (1.6, 16))
w.slash('plan size 9')
check('7 a size out of range is refused', w.ev('PF:GetScale()'), 1.6)
w.slash('plan size auto')
w.slash('mac')
check('7 auto, and on the Mac 1', w.ev('PF:GetScale()'), 1)

# ---------------------------------------------------------------------------------------------------------------------
print('== 8. /bhud speed')
# the client's graphics options, the few that matter: setting one of them moves others, as the game does
GFX = r'''
local start = { RenderScale = "1", graphicsShadowQuality = "5", shadowMode = "4", shadowTextureSize = "2048", shadowNumCascades = "4", shadowSoft = "1", graphicsLiquidDetail = "3", waterDetail = "3",
  reflectionMode = "3", rippleDetail = "2", sunShafts = "2", graphicsDepthEffects = "3", DepthBasedOpacity = "1", OutlineEngineMode = "2", graphicsComputeEffects = "3", volumeFogLevel = "3", volumeFog = "1",
  MSAAQuality = "0", ResampleQuality = "0", SSAO = "4", graphicsSSAO = "4", graphicsTextureResolution = "3" }
for k, v in pairs(start) do cvars[k] = v end
local moves = { graphicsShadowQuality = function(v) cvars.shadowMode = v == 0 and "0" or "3" cvars.shadowTextureSize = v == 0 and "1024" or "2048" cvars.shadowNumCascades = v == 0 and "1" or "3" cvars.shadowSoft = v == 0 and "0" or "1" end,
  graphicsLiquidDetail = function(v) cvars.waterDetail = tostring(v) cvars.reflectionMode = v < 2 and "0" or "2" cvars.rippleDetail = "1" end,
  graphicsDepthEffects = function(v) cvars.DepthBasedOpacity = v > 0 and "1" or "0" cvars.OutlineEngineMode = v > 1 and "1" or "0" end,
  graphicsComputeEffects = function(v) cvars.volumeFogLevel = tostring(v) cvars.volumeFog = v > 0 and "1" or "0" end }
local set = C_CVar.SetCVar
writes = {}
C_CVar.SetCVar = function(k, v) if refuse == k then return false end local r = set(k, v) if start[k] then writes[#writes + 1] = k .. "=" .. tostring(v) if moves[k] then moves[k](tonumber(v)) end end return r end
SetCVar = C_CVar.SetCVar
GFXNOW = function() local o = {} for k in pairs(start) do o[#o + 1] = k .. "=" .. tostring(tonumber(cvars[k])) end table.sort(o) return table.concat(o, " ") end
'''


def gfx(extra=''):
    return login(GFX + extra)


w = gfx()
check('8 a login never touches the graphics settings', w.ev('#writes'), 0)
start = w.ev('GFXNOW()')
w.slash('speed')
check('8 /bhud speed only reads', (w.ev('GFXNOW()') == start, said(w, 'off. /bhud speed on')), (True, True))
w.slash('speed on')
check('8 on: render scale 0.67, shadows Low, water Fair, upscaling on', [float(w.ev('cvars.' + k)) for k in ('RenderScale', 'graphicsShadowQuality', 'graphicsLiquidDetail', 'ResampleQuality')], [0.67, 0, 1, 3])
check('8 SSAO and textures are not on the list', (w.ev('cvars.SSAO'), w.ev('cvars.graphicsTextureResolution')), ('4', '3'))
w.slash('speed undo')
check('8 undo: every setting exactly as it was, the ones the game moved along too', w.ev('GFXNOW()'), start)
check('8 and nothing is kept', w.ev('BonhommeHUDDB.speedPrev'), None)
w.slash('speed on')
w.slash('speed 80')
w.slash('speed 60')
w.slash('speed on')
w.slash('speed undo')
check('8 typed four times with other numbers: one undo goes all the way back', w.ev('GFXNOW()'), start)
w = gfx('cvars.RenderScale = "0.5" cvars.graphicsShadowQuality = "0" cvars.graphicsLiquidDetail = "0" cvars.sunShafts = "0" cvars.graphicsDepthEffects = "0" cvars.graphicsComputeEffects = "0" cvars.ResampleQuality = "3"')
start = w.ev('GFXNOW()')
w.slash('speed on')
check('8 settings lower already are never raised', (w.ev('GFXNOW()') == start, said(w, 'nothing changed')), (True, True))
# LP's own state since 22 Dec: 67% and shadows Low. A number typed is obeyed upward too, "on" never is, a login touches neither.
LPS = 'cvars.RenderScale = "0.67" cvars.graphicsShadowQuality = "0" cvars.shadowMode = "0" cvars.shadowTextureSize = "1024" cvars.shadowNumCascades = "1" cvars.shadowSoft = "0" cvars.graphicsLiquidDetail = "1" cvars.waterDetail = "1" cvars.reflectionMode = "0" cvars.sunShafts = "0" cvars.graphicsDepthEffects = "0" cvars.graphicsComputeEffects = "0" cvars.ResampleQuality = "3"'
w = gfx(LPS)
start = w.ev('GFXNOW()')
check('8 at 67% and shadows Low, a login writes nothing', (w.ev('#writes'), float(w.ev('cvars.RenderScale')), w.ev('cvars.graphicsShadowQuality')), (0, 0.67, '0'))
w.slash('speed on')
check('8 at 67%: "on" changes nothing', (w.ev('GFXNOW()') == start, w.ev('#writes')), (True, 0))
w.clear()
w.slash('speed 80')
check('8 at 67% with nothing kept: 80 typed gives 80% and says so', (float(w.ev('cvars.RenderScale')), said(w, 'render scale 80%'), w.ev('#writes')), (0.8, True, 1))
check('8 and the shadows stay Low', w.ev('cvars.graphicsShadowQuality'), '0')
w.slash('speed on')
check('8 "on" after it goes back to 67%, not over it', float(w.ev('cvars.RenderScale')), 0.67)
w.slash('speed 100%')
check('8 100% typed is 100%', float(w.ev('cvars.RenderScale')), 1.0)
w.slash('speed undo')
check('8 undo: 67% and shadows Low again, everything as it was', (w.ev('GFXNOW()'), w.ev('BonhommeHUDDB.speedPrev')), (start, None))
w = gfx(LPS + ' cvars.RenderScale = "0.6"')
w.slash('speed on')
check('8 "on" at 60% stays at 60%', float(w.ev('cvars.RenderScale')), 0.6)
w.slash('speed 75')
w.slash('speed on')
check('8 "on" after a number typed goes no higher than what you came from', float(w.ev('cvars.RenderScale')), 0.6)
w = gfx(LPS)
w.run('refuse = "RenderScale"')
w.clear()
w.slash('speed 80')
check('8 a client that refuses the number: said, nothing kept', (said(w, 'Refused by this client: RenderScale'), float(w.ev('cvars.RenderScale')), w.ev('BonhommeHUDDB.speedPrev')), (True, 0.67, None))
w = gfx()
w.slash('speed on')
w.run('cvars.graphicsShadowQuality = "3" cvars.shadowMode = "2"')
w.slash('speed undo')
check('8 a setting you changed since is yours', (w.ev('cvars.graphicsShadowQuality'), w.ev('cvars.shadowMode'), float(w.ev('cvars.RenderScale'))), ('3', '2', 1.0))
w = gfx()
start = w.ev('GFXNOW()')
w.run('combat = true')
w.slash('speed on')
check('8 not in a fight', w.ev('GFXNOW()'), start)
w.run('combat = false refuse = "graphicsShadowQuality"')
w.clear()
w.slash('speed on')
check('8 a setting this client refuses is named', said(w, 'Refused by this client: graphicsShadowQuality'), True)
w.run('refuse = nil')
w.slash('speed undo')
check('8 and the rest goes back', w.ev('GFXNOW()'), start)
w.slash('speed on')
w.slash('revert')
w.slash('revert')
check('8 /bhud revert puts them back too', w.ev('GFXNOW()'), start)
for bad in ('speed 10', 'speed 101', 'speed nan', 'speed x', 'speed 60 70'):
    w.clear()
    w.slash(bad)
    check('8 /bhud %s: usage, nothing changed' % bad, (said(w, 'usage: /bhud speed'), w.ev('GFXNOW()') == start), (True, True))

# ---------------------------------------------------------------------------------------------------------------------
print('== 9. one account, several characters and screens (each was a fault of the first draft, found by a second reader)')
SER = ('(function() local function d(t) if type(t) == "string" then return string.format("%%q", t) elseif type(t) ~= "table" then return tostring(t) end '
       'local o = {} for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end return "{" .. table.concat(o, ",") .. "}" end return d(%s) end)()')
KEYS = {}


def next_login(w, who, cls, screen, profile=None, extra=''):
    """The same account's saved data, another character or screen: a fresh session, each character on the profile it was left on."""
    KEYS[w.ev('surname')] = w.ev('current')
    prof = profile or KEYS.get(who, 'Bonhomme-Mac')
    size = {'4k': '3840, 2160', 'mac': '3024, 1964'}[screen]
    return login('surname, units.player.class = "%s", "%s" ElvDB = %s ElvUI[1].global = ElvDB.global current = "%s" ElvUI[1].db = ElvDB.profiles[current] '
                 'function GetPhysicalScreenSize() return %s end ps = %s PolestarZone() %s' % (who, cls, w.ev(SER % 'ElvDB'), prof, size, w.ev(SER % 'ps'), extra),
                 'BonhommeHUDDB = ' + w.ev(SER % 'BonhommeHUDDB'))


KEYS.clear()
a = login()
b = next_login(a, 'Enthalpic', 'PALADIN', '4k')
b = next_login(b, 'Enthalpic', 'PALADIN', 'mac')
check('9 Enthalpic is taken home on the MacBook', (b.ev('current'), scale(b)), ('Bonhomme-Mac', 0.6))
a = next_login(b, 'Entropic', 'PRIEST', '4k')
check("9 Entropic, still on the 4K layout, gets this screen's scale back too, without a reload", (a.ev('current'), scale(a), a.ev('pixel') >= 1, a.ev('reloaded or 0')), ('Bonhomme-S8', 0.5333, True, 0))
c = next_login(a, 'Enthalpic', 'PALADIN', 'mac')
check("9 and Enthalpic the Mac's", (c.ev('current'), scale(c)), ('Bonhomme-Mac', 0.6))
KEYS.clear()
a = login()
b = next_login(a, 'Energetic', 'SHAMAN', '4k', 'Mine', 'ElvDB.profiles["Mine"] = { movers = {} } current = "Mine" ElvUI[1].db = ElvDB.profiles[current]')
b = next_login(b, 'Energetic', 'SHAMAN', 'mac')
check('9 a profile that is no HUD screen goes home to the scale of before, not to 0.5333', (b.ev('current'), scale(b)), ('Mine', 0.6))

w = login('casting = "x" function UnitCastingInfo() return casting end')
w.clear()
w.slash('back')
check('9 a /bhud back that was refused is no choice', (said(w, 'nothing changed'), w.ev('BonhommeHUDDB.s8Stay == nil or next(BonhommeHUDDB.s8Stay) == nil')), (True, True))
w.run('casting = nil')
w.advance(5)
check('9 so the layout still comes after the cast', w.ev('current'), 'Bonhomme-S8')
w = login('combat = true')
w.slash('mac')
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
w.advance(5)
again(w)
check('9 /bhud mac typed in a fight is one, once it is carried out', w.ev('current'), 'Bonhomme-Mac')

w = login()
w.slash('revert')
w.slash('revert')
flag, alpha = w.ev('ElvDB.global.general.eyefinity'), w.ev('ps["guideWindow.idleAlpha"]')
again(w)
check('9 after /bhud revert a login touches nothing', (w.ev('ElvDB.global.general.eyefinity'), w.ev('ps["guideWindow.idleAlpha"]'), w.ev('BonhommeHUDDB.enabled')), (flag, alpha, False))

# ElvUI tells its listeners when the profile changes
CALLBACK = """cbs = {} ElvUI[1].data.RegisterCallback = function(o, ev, f) cbs[#cbs + 1] = f end ElvUI[1].data.IsDualSpecEnabled = function() return false end
local set = ElvUI[1].data.SetProfile ElvUI[1].data.SetProfile = function(s, n) local was = current set(s, n) if current ~= was then for _, f in ipairs(cbs) do f() end end end
ElvDB.profiles["Bonhomme-HUD"] = DUP(ElvDB.profiles["Bonhomme-Mac"]) ElvDB.profiles["Bonhomme-Merged"] = { movers = {} } """
w = login(CALLBACK)
w.advance(3)
check("9 the login's own change is not taken for yours", (w.ev('current'), w.ev('BonhommeHUDDB.s8Stay == nil or next(BonhommeHUDDB.s8Stay) == nil')), ('Bonhomme-S8', True))
w.slash('revert')
w.slash('revert')
w.advance(3)            # the game reloads here
w.slash('apply')
w.advance(3)
again(w)
check('9 /bhud apply after a revert is no choice about the screen: the layout comes back at the next login', w.ev('current'), 'Bonhomme-S8')
w.run('ElvUI[1].data:SetProfile("Bonhomme-Mac")')
w.advance(3)
again(w)
check("9 a profile picked in ElvUI's own list is one", w.ev('current'), 'Bonhomme-Mac')
w.run('ElvUI[1].data:SetProfile("Bonhomme-S8")')
w.advance(3)
again(w)
check('9 and so is picking Bonhomme-S8 there', w.ev('current'), 'Bonhomme-S8')

KEYS.clear()
a = login()
a.slash('back')
a.slash('s8')
a.slash('s8 undo')
if a.ev('BonhommeHUDDB.s8Hold'):
    b = next_login(a, 'Enthalpic', 'PALADIN', '4k')
    check('9 the layout undone on this screen: nobody is moved to it', b.ev('current'), 'Bonhomme-Mac')

w = login(PINK)
w.run('local k = %s k.enable, k.useClassColor = true, false k.color.r, k.color.g, k.color.b = 0.1, 0.7, 0.7' % CB[:-1])
again(w)
check('9 a cast bar colour you pick after our login changed it stays', (w.ev(CB + 'useClassColor'), round(w.ev(CB + 'color.g'), 2)), (False, 0.7))

w = login()
first = (mover(w, 'ShiftAB'), mover(w, 'PetAB'))
again(w)
check('9 the stance and pet bars are in place at once, not at the second login', (mover(w, 'ShiftAB'), mover(w, 'PetAB')), first)

w = login('combat = true', STAY)
w.run('combat = false')
w.fire('PLAYER_REGEN_ENABLED')
w.advance(3)
check('9 a character that stays on its layout, logged in during a fight: the squeeze goes off after it', (w.ev('current'), w.ev('ElvDB.global.general.eyefinity')), ('Bonhomme-Mac', False))

finish()
