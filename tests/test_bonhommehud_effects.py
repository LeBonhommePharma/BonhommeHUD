"""BonhommeHUD 1.32.0: your own effects beside your own bar (Effects.lua, /bhud effects).

Everything short on you that matters while you play, like Weakened Soul or Power Word: Shield.
What a row shows is worked out by tests/aura_mock.py, by the client's own rules. Nothing here has been seen in the running game.
Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aura_mock import AURAS  # noqa: E402
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8, said, world  # noqa: E402

GAME = AURAS + r'''
PersonalResourceDisplayFrame.GetWidth = function() return 200 end
local bar = CreateFrame("StatusBar")
PersonalResourceDisplayFrame.HealthBarsContainer = { healthBar = bar }
bar.TextString = { GetFont = function() return "own", 10, "OUTLINE" end }
PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 2160 end }          -- his 4K screen; the layout's scale is 0.5333, so a unit is 1.5 pixels
UIParent.GetEffectiveScale = function() return SCALE or 768 / 1440 end
do local old = NewObject function NewObject(kind, ...) local o = old(kind, ...) if kind == "AuraButton" then o.GetEffectiveScale = UIParent.GetEffectiveScale end return o end end
do local old = CreateFrame function CreateFrame(kind, ...) local f = old(kind, ...) if kind == "AuraContainer" then f.GetEffectiveScale = UIParent.GetEffectiveScale end return f end end
function bar:CreateFontString() local t = NewObject("FontString", nil, self) function t:SetFont(f, s, o) self.font = { f, s, o } end
  function t:SetText(s) if not self.font then error("no font") end self.text = s end healthText = t return t end
absorbs = 0
function UnitGetTotalAbsorbs(u) if u ~= "player" then error("whose") end return absorbs end
function MINE(...) auras.player = { ... } end
function aura(name, id, helpful, lasts, more) local a = { name = name, id = id, helpful = helpful, lasts = lasts } for k, v in pairs(more or {}) do a[k] = v end return a end
SHIELD, SOUL, RENEW = aura("Power Word: Shield", 592, true, 30), aura("Weakened Soul", 6788, false, 15), aura("Renew", 139, true, 15, { left = 9 })
FORT, FIRE, FORM, FOCUS = aura("Fortitude", 1244, true, 1800), aura("Inner Fire", 588, true, 600), aura("Shadowform", 15473, true, 0), aura("Inner Focus", 14751, true, 0)
LIGHTNING, SEAL = aura("Lightning Shield", 325, true, 600), aura("Seal of Command", 20375, true, 30)
POISON, CURSE, PAIN, SAP, WOUND = aura("Poison", 3409, false, 12), aura("Curse", 1714, false, 30), aura("Pain", 589, false, 18), aura("Sap", 6770, false, 20), aura("Wound", 13218, false, 15)
RESSICK = aura("Resurrection Sickness", 15007, false, 600)
'''
ROW = 'NS.Effects.row'


def on(extra='', clazz='PRIEST'):
    w = s8(GAME + 'units.player.class = "%s" ' % clazz + extra)
    w.advance(3)
    return w


def shows(w, *auras):
    w.run('MINE(%s)' % ', '.join(auras))
    return w.ev(ROW + ':Names()')


print('== 1. what it shows')
w = on()
check('1 the row is there, on you', (w.ev('type(NS.Effects.row)'), w.ev(ROW + '.unit')), ('table', 'player'))
check('1 your shield and Weakened Soul', shows(w, 'SOUL', 'SHIELD'), 'Power Word: Shield, Weakened Soul')
check('1 your buffs of two minutes or less, what ends soonest nearest to the bar; then what is on you against you', shows(w, 'SHIELD', 'PAIN', 'RENEW', 'POISON'), 'Renew, Power Word: Shield, Poison, Pain')
check('1 a buff for half an hour and a form stay by the minimap', shows(w, 'FORT', 'FORM', 'SHIELD'), 'Power Word: Shield')
check('1 what you press for the next spell or what has charges shows though it is long', shows(w, 'FIRE', 'FOCUS'), 'Inner Fire, Inner Focus')
check('1 a long debuff too: you are to know', shows(w, 'RESSICK'), 'Resurrection Sickness')
check('1 four buffs and four debuffs at most', w.ev('(function() local t = {} for i = 1, 9 do t[#t + 1] = aura("b" .. i, 100 + i, true, 20 + i) t[#t + 1] = aura("d" .. i, 200 + i, false, 20 + i) end MINE(unpack(t)) return NS.Effects.row:Names() end)()'),
      'b1, b2, b3, b4, d1, d2, d3, d4')
check('1 nothing on you: nothing there', shows(w), '')
check('1 the shaman: Lightning Shield with its charges', shows(on(clazz='SHAMAN'), 'LIGHTNING', 'FORT'), 'Lightning Shield')
check('1 the paladin: the seal, once', shows(on(clazz='PALADIN'), 'SEAL'), 'Seal of Command')
check('1 a class without a list: the short ones', shows(on(clazz='WARRIOR'), 'FIRE', 'RENEW', 'WOUND'), 'Renew, Wound')

print('== 2. where and how')
w = on()
p = w.ev('(function() local p = NS.Effects.row.points[1] return ("%s %s %s %d %d"):format(p[1], p[2] == PersonalResourceDisplayFrame and "own bar" or "?", p[3], p[4], p[5]) end)()')
check('2 left of your own bar, level with it, growing away from it', (p, w.ev(ROW + '.grow[1]'), w.ev(ROW + '.anchor')), ('RIGHT own bar LEFT -6 0', -1, 'TOPRIGHT'))
w.run('B = NS.Effects.row.order[1].buttons[1] D = NS.Effects.row.order[#NS.Effects.row.order].buttons[1]')
size = round(w.ev('B.w'), 6)
check('2 square icons of 26, and the row counts with the same', (size, round(w.ev('B.h'), 6), round(w.ev(ROW + '.order[1].o.layout.elementWidth'), 6)), (26, 26, 26))
w.run('t = {} for i = 1, 4 do t[#t + 1] = aura("b" .. i, 100 + i, true, 20 + i) t[#t + 1] = aura("d" .. i, 200 + i, false, 20 + i) end MINE(unpack(t))')
check('2 at its longest it ends 240 left of the bar at most, clear of your unit frame (181 left of the middle, 428 under it)', w.ev('(select(2, NS.Effects.row:Now()))') <= 240, True)
check('2 icon, time and count are the button\'s own', w.ev('B.icon ~= nil and B.duration ~= nil and B.count ~= nil'), True)
check('2 the time is small, on the bottom edge, so the icon can be seen', (w.ev('B.duration.points[1][1]') + ' ' + w.ev('B.duration.points[1][3]'), w.ev('B.duration.font[2]') <= 11), ('CENTER BOTTOM', True))
edge = lambda b: [round(abs(v) * w.ev('UIParent:GetEffectiveScale()') * 2160 / 768, 3) for v in w.ev('(function() local p = %s.icon.points return { p[1][4], p[1][5], p[2][4], p[2][5] } end)()' % b).values()]
check('2 the edge is two of the screen\'s pixels on all four sides, buff and debuff: one unit is 1.5, drawn as 1 here and 2 there', (edge('B'), edge('D')), ([2, 2, 2, 2], [2, 2, 2, 2]))
check('2 the time as on every other icon: 4, 90, 2m, 55m, 2h', [w.ev('D.says and D.says:Say(%s) or ""' % t) for t in (3.2, 4, 59.5, 90, 91, 599, 3300, 7200)], ['3', '4', '59', '90', '2m', '10m', '55m', '2h'])
v = on('SCALE = 0.64 ')
side = v.ev(ROW + '.order[1].buttons[1].w') * 0.64 * 2160 / 768
check('2 at another scale the icon is a whole number of pixels too, and the row counts with the same', (abs(side - round(side)) < 1e-6, abs(side / 1.8 - 26) < 0.5, v.ev(ROW + '.order[1].o.layout.elementWidth == ' + ROW + '.order[1].buttons[1].w')), (True, True, True))
for name, setup in (('without PixelUtil', 'PixelUtil = nil '), ('that cannot write a time by our rules', 'C_StringUtil.CreateNumericRuleFormatter = nil ')):
    v = on(setup)
    check('2 a client %s: the icons all the same' % name, (shows(v, 'SHIELD'), v.ev('NS.Effects.lastError'), v.ev(ROW + '.order[1].buttons[1].duration ~= nil')), ('Power Word: Shield', None, True))
check('2 a debuff has a frame in the colour of its kind, a buff has none', (w.ev('#D.dispels'), w.ev('#B.dispels')), (1, 0))
check('2 ... red is kept for low health', w.ev('(function() for _, c in pairs(D.dispels[1][2].customDispelColorMap) do local r, g, b = c.r, c.g, c.b if r > 0.8 and g < 0.35 and b < 0.35 then return true end end return false end)()'), False)
check('2 the mouse goes through', w.ev('B.mouse'), False)
check('2 anchored to nothing that hangs on it, and out of Edit Mode\'s preview', w.ev(ROW + '.preview'), False)

print('== 3. how much shield is left')
w.run('absorbs = 0'); w.fire('UNIT_ABSORB_AMOUNT_CHANGED', 'player')
check('3 no shield: no number', w.ev('healthText.text'), '')
w.run('absorbs = 48'); w.fire('UNIT_ABSORB_AMOUNT_CHANGED', 'player')
check('3 a shield of 48: on your health bar, in the middle', (w.ev('healthText.text'), w.ev('healthText.points[1][1]')), ('+48', 'CENTER'))
check('3 as high as the other letters on that bar', w.ev('healthText.font[2]'), 10)
w.run('absorbs = SECRET'); w.fire('UNIT_ABSORB_AMOUNT_CHANGED', 'player')
check('3 in a fight the game hides the number from addons: it is passed on unread', w.ev('healthText.text == SECRET'), True)
n = w.ev('NS.Effects.frame.unitEv.UNIT_ABSORB_AMOUNT_CHANGED.player')
check('3 heard for you alone, not for everybody in a crowd', n, True)

print('== 4. off, on, other layouts, a fight')
w.slash('effects off')
check('4 off: gone, told in one line', (shows(w, 'SHIELD'), w.ev(ROW + ':IsShown()'), w.ev('healthText:IsShown()'), said(w, '/bhud effects on')), ('', False, False, True))
w.login(); w.advance(8)
check('4 it stays off at the next login', (w.ev(ROW + ':IsShown()'), w.ev('BonhommeHUDDB.effectsOff')), (False, True))
made = w.ev('buttonsMade')
w.slash('effects on')
check('4 on again, the same row', (shows(w, 'SHIELD'), w.ev('buttonsMade')), ('Power Word: Shield', made))
w.slash('effects')
check('4 /bhud effects says what it is and how to stop it', (said(w, 'left of your own bar'), said(w, '/bhud effects off')), (True, True))
w.slash('effects sideways'); check('4 a word it does not know', said(w, 'usage: /bhud effects'), True)
w.slash('mac'); w.advance(3)
check('4 on the Mac layout, where your own bar is elsewhere, it is gone', w.ev(ROW + ':IsShown()'), False)
w.slash('s8'); w.advance(3)
check('4 back here it is back', w.ev(ROW + ':IsShown()'), True)
w.slash('revert'); w.slash('revert'); w.advance(1)
check('4 /bhud revert takes it away', w.ev(ROW + ':IsShown()'), False)
w = s8(GAME + 'combat = true')
w.advance(3)
check('4 a login in the middle of a fight: it waits', (w.ev('denied'), w.ev('NS.Effects.row')), (0, None))
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED'); w.advance(3); w.slash('s8'); w.advance(3)
check('4 ... and comes when it ends', shows(w, 'SHIELD'), 'Power Word: Shield')
w = on('noContainers = true')
w.slash('effects')
check('4 a client without these rows: no fault, one line', (w.ev('NS.Effects.row'), said(w, 'not on this client')), (None, True))
w = on('UnitGetTotalAbsorbs = nil')
check('4 a client without the shield number: the row all the same', (shows(w, 'SHIELD'), w.ev('NS.Effects.lastError')), ('Power Word: Shield', None))
w = world(GAME + 'PersonalResourceDisplayFrame = nil'); w.slash('s8'); w.advance(3); w.slash('effects')
check('4 without the own bar: nothing, and it says so', (w.ev('NS.Effects.row'), said(w, 'your own bar was not found')), (None, True))

print('== 5. what it costs')
w = on()
check('5 no script on every frame', (w.ev('NS.Effects.frame.scripts.OnUpdate'), w.ev(ROW + '.scripts.OnUpdate')), (None, None))
check('5 one row for you, made once', w.ev('(function() local n = 0 for _, c in ipairs(containers) do if c == NS.Effects.row then n = n + 1 end end return n end)()'), 1)
finish()
