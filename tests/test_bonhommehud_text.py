"""BonhommeHUD 1.33.0: scrolling combat text on yourself (Text.lua, /bhud text), each number in the colour of its school.

The game hands an addon each hit, heal and effect on you with its numbers and names hidden: they may be joined into a line and
shown, not looked at. The mock's hidden values break on anything else: a comparison, a sum, a look inside, a use as a key.
1.41.0: a swing of a weapon is white, an ability of one yellow, each with its school on the outline, and every outline is twice as thick.
A number and its school come in two messages, COMBAT_TEXT_UPDATE and UNIT_COMBAT; which of them is first is not known, so both ways
are played. Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8, said, world  # noqa: E402
from state_mock import ADDON  # noqa: E402

GAME = r'''
local SM = {}
local function no(what) return function() error("a hidden value was used: " .. what, 2) end end
function Reveal(v) if type(v) == "table" and getmetatable(v) == SM then return rawget(v, "v") end return v end
function S(v) if v == nil then return nil end return setmetatable({ v = v }, SM) end
SM.__concat = function(a, b) return S(tostring(Reveal(a)) .. tostring(Reveal(b))) end
SM.__lt, SM.__le, SM.__eq, SM.__add, SM.__sub, SM.__mul, SM.__div, SM.__unm, SM.__index, SM.__newindex, SM.__tostring, SM.__call =
  no("<"), no("<="), no("=="), no("+"), no("-"), no("*"), no("/"), no("-"), no("index"), no("index"), no("tostring"), no("call")
local was = issecretvalue
function issecretvalue(v) return type(v) == "table" and getmetatable(v) == SM or was(v) end
local tonum = tonumber function tonumber(v, b) if issecretvalue(v) then no("tonumber")() end if b then return tonum(v, b) end return tonum(v) end
local fmt = string.format
local function format2(f, ...) local n, t, hid = select("#", ...), { ... }, issecretvalue(f) for i = 1, n do hid = hid or issecretvalue(t[i]) t[i] = Reveal(t[i]) end local s = fmt(Reveal(f), unpack(t, 1, n)) return hid and S(s) or s end
string.format, format = format2, format2
local function pass(f) return function(...) local n, t, hid = select("#", ...), { ... }, false for i = 1, n do hid = hid or issecretvalue(t[i]) t[i] = Reveal(t[i]) end local s = f(unpack(t, 1, n)) return hid and S(s) or s end end
C_StringUtil = { TruncateWhenZero = pass(function(n) if type(n) ~= "number" then error("TruncateWhenZero: " .. type(n)) end return n == 0 and "" or fmt("%d", n) end),
  WrapString = pass(function(s, a, b) if type(s) ~= "string" then error("WrapString: " .. type(s)) end return s == "" and "" or (a or "") .. s .. (b or "") end) }
BreakUpLargeNumbers = pass(function(n) if type(n) ~= "number" then error("BreakUpLargeNumbers") end return tostring(n) end)
ABSORB_TRAILER, BLOCK_TRAILER, RESIST_TRAILER = "(%d absorbed)", "(%d blocked)", "(%d resisted)"
MANA, RAGE = "Mana", "Rage"
for k, v in pairs({ MISS = "Miss", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block", ABSORB = "Absorb", RESIST = "Resist", IMMUNE = "Immune", EVADE = "Evade", REFLECT = "Reflect", DEFLECT = "Deflect", MISFIRE = "Misfire", INTERRUPT = "Interrupted" }) do _G["COMBAT_TEXT_" .. k] = v end
info, hidden, followed = {}, true, nil
C_CombatText = { GetCurrentEventInfo = function() if hidden then return S(info[1]), S(info[2]), S(info[3]) end return info[1], info[2], info[3] end, SetActiveUnit = function(u) followed = u end }
GetLocale = GetLocale or function() return "enUS" end
-- the game's own combat text, on for LP
CombatText = CreateFrame("Frame", "CombatText")
-- lines and their movement, as the client has them: a frame that moves with its texts on it, and hides itself when its group ends
strings, movers, setFonts, setTexts = {}, {}, 0, 0
local make = CreateFrame
local function hex(r, g, b) return fmt("%02X%02X%02X", r * 255 + .5, g * 255 + .5, b * 255 + .5) end
function CreateFrame(kind, name, parent, template)
  local f = make(kind, name, parent, template)
  function f:IsVisible() return self.shown and not uiHidden end
  if name == "BonhommeHUDText" then textFrame = f f.cx, f.cy = 1280, 720 end
  f.texts = {}
  -- as oUF warns: an explicit nil among the units makes it an event of every unit
  local only = f.RegisterUnitEvent
  function f:RegisterUnitEvent(e, ...) only(self, e, ...) for i = 1, select("#", ...) do if (select(i, ...)) == nil then self.unitEv[e] = nil end end end
  function f:CreateFontString(_, layer)
    local t = NewObject("FontString", nil, self)
    strings[#strings + 1], self.texts[#self.texts + 1] = t, t
    t.shown, t.layer = true, layer
    function t:SetFont(a, b, c) if breakFont then error("no such font") end if badFont and a:find(badFont, 1, true) then return false end setFonts = setFonts + 1 self.font = { a, b, c } return true end
    function t:SetText(s) if not self.font then error("no font") end if type(s) ~= "string" and not issecretvalue(s) then error("text: " .. type(s)) end setTexts = setTexts + 1 self.text = s end
    function t:SetTextColor(r, g, b) if breakEdge and self.font[1]:find("Edge") then error("no edge") end self.color = hex(r, g, b) end
    function t:SetScaleAnimationMode(m) self.mode = m end
    for _, k in ipairs({ "GetStringWidth", "GetWidth", "GetHeight", "GetPoint", "GetLeft", "GetTop", "GetBottom", "GetText" }) do t[k] = no(k) end
    return t
  end
  function f:CreateAnimationGroup()
      movers[#movers + 1] = self
      local g = { parts = {}, scripts = {} }
      function g:CreateAnimation(kind) local a = { kind = kind, delay = 0 } self.parts[#self.parts + 1] = a
        function a:SetOffset(x, y) self.x, self.y = x, y end function a:SetDuration(d) self.d = d end function a:SetStartDelay(d) self.delay = d end function a:SetSmoothing(s) self.smooth = s end
        function a:SetTarget(o) self.target = o end
        function a:SetFromAlpha(v) self.from = v end function a:SetToAlpha(v) self.to = v end function a:SetScaleFrom(x, y) self.from = x end function a:SetScaleTo(x, y) self.to = x end function a:SetOrigin() end function a:SetOrder(o) self.order = o end
        return a end
      function g:SetScript(k, f) self.scripts[k] = f end
      function g:SetToFinalAlpha(v) self.final = v end
      function g:Stop() self.playing = nil end
      function g:Play() if self.playing then error("already playing") end local me = {} self.playing, self.at = me, clock local len = 0 for _, a in ipairs(self.parts) do len = math.max(len, (a.delay or 0) + a.d) end
        self.len = len C_Timer.After(len, function() if self.playing == me then self.playing = nil if self.scripts.OnFinished then self.scripts.OnFinished(self) end end end) end
      function g:IsPlaying() return self.playing ~= nil end
      self.group = g
      return g
  end
  return f
end
-- the whole screen hidden, by Alt+Z or ElvUI's away screen: what moves on it stops and never says it is finished (the worst the client may do)
function HideUI() uiHidden = true for _, t in ipairs(movers) do t.group.playing = nil end local f = textFrame.scripts and textFrame.scripts.OnHide if f then f(textFrame) end end
function ShowUI() uiHidden = false end
function hit(kind, a, b, c) info = { a, b, c } fire("COMBAT_TEXT_UPDATE", kind) end
-- the second message about the same hit or heal: its school in the open, its number hidden
function tell(what, flag, amount, school, unit) fire("UNIT_COMBAT", unit or "player", what, flag or "", S(amount), school) end
-- who stands where: nameplate number -> { x, y from the middle, lead (threat), foe has you as target }
plates, away, aim = {}, false, nil          -- aim: the plate of your target
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlateForUnit = function(u) local p = plates[u == "target" and aim or tonum((u:match("^nameplate(%d+)$")))] if not p or p.forbidden then return nil end
  p.frame = p.frame or { GetCenter = function() if p.hidden then return S(1), S(1) end return (1280 + p[1]) / 0.8, (720 + p[2]) / 0.8 end, GetEffectiveScale = function() return 0.8 end } return p.frame end
local exists, isunit, attack = UnitExists, UnitIsUnit, UnitCanAttack
asks = 0
function UnitExists(u) local n = type(u) == "string" and u:match("^nameplate(%d+)$") if n then return plates[tonum(n)] ~= nil end return exists(u) end
function UnitThreatSituation(a, b) asks = asks + 1 local p = plates[tonum((b or ""):match("^nameplate(%d+)$"))] return p and p.lead or nil end
function UnitIsUnit(a, b) local n = type(a) == "string" and a:match("^nameplate(%d+)target$") if n then local p = plates[tonum(n)] if away then return S(true) end return p ~= nil and p.foe == true end return isunit and isunit(a, b) end
function UnitCanAttack(a, b) local n = type(a) == "string" and a:match("^nameplate(%d+)$") if n then return plates[tonum(n)] ~= nil and not plates[tonum(n)].friend end return attack and attack(a, b) end
-- the lines on the screen now: text, colour, height, which side, x and y from the middle at this instant, when it came, the game's own
-- outline on it, the colour of ours (and of the sign on it, when that has another), whether its three texts are one text in one place, how
-- many texts, its way, and the height it asked its font for: our letters are asked for 1.8 times as high as they are, which leaves room for the outline
function Lines()
  local out = {}
  local function bare(s) return (Reveal(s.text):gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", "")) end
  local function file(s) return s.font[1]:match("fonts\\(%a+)%.ttf$") or "game" end
  for _, t in ipairs(movers) do
    if t.parent == textFrame and t.shown and t.group.playing then
      local p, mv, by, n = t.points[1], nil, {}, 0
      for _, a in ipairs(t.group.parts) do if a.kind == "Translation" then mv = a end end
      for _, s in ipairs(t.texts) do if s.shown then by[s.layer] = s n = n + 1 end end
      local main, line, edge = by.OVERLAY, by.ARTWORK, by.BORDER
      local one = n == (edge and 3 or 1) and #t.texts == 3
      for _, s in pairs(by) do
        local a, b = s.points[1], main.points[1]
        if bare(s) ~= bare(main) or s.font[2] ~= main.font[2] or s.font[3] ~= main.font[3] or #s.points ~= 1 or a[1] ~= b[1] or a[2] ~= t or a[3] ~= "CENTER" or a[4] ~= 0 or a[5] ~= 0 or s.mode ~= 1 then one = false end
      end
      if edge then one = one and line and line.color == "000000" and file(main) == "Number" and file(line) == "Line" and file(edge) == "Edge" else one = one and file(main) == "game" end
      local sign = edge and Reveal(edge.text):match("|cff(%x+)")
      local part = math.min(1, (clock - t.group.at) / mv.d)
      out[#out + 1] = { Reveal(main.text), main.color, main.font[2] * (file(main) == "game" and 1 or 1 / 1.8), main.points[1][1], p[4] + mv.x * part, p[5] + mv.y * part, t.group.at, main.font[3], edge and (edge.color or "none") .. (sign and " " .. sign or "") or "", one, n, mv.x, mv.y, main.font[2] }
    end
  end
  table.sort(out, function(a, b) return a[7] < b[7] end)
  return out
end
'''


def on(extra='', clazz='PRIEST'):
    w = s8(GAME + 'units.player.class = "%s" ' % clazz + extra)
    w.advance(5)
    return w


def lines(w):
    return [tuple(x.values()) for x in w.ev('Lines()').values()]


def hit(w, kind, *a):
    """what one event writes: (text, colour, side) of the newest line, or None"""
    w.advance(3)
    w.ev('hit')(kind, *a)
    got = lines(w)
    return (got[-1][0], got[-1][1], 'left' if got[-1][4] < 0 else 'right') if got else None


EDGE = 8  # where Lines() has the colour of the outline
half = lambda c: '%02X%02X%02X' % tuple(int(int(c[i:i + 2], 16) / 2 + .5) for i in (0, 2, 4))          # noqa: E731  a hit's outline: its own colour, half as bright


WITH = 1.17  # how high a number is with its outline, in heights of the number (test_text_fonts.py measures it)
PHYS, SPELL, HEAL, PLAIN, MANA, GONE = 'FF9300', 'DCDCE4', '45E0A8', 'DCDCE4', '3380FF', '8E8E9E'
SWING, ABILITY = 'FFFFFF', 'FFFF00'  # a weapon's hit: the number says which, its outline has the school


def school_of(x):
    """the colour that says the school of a line: its outline's on a heal and on a weapon's hit, else its number's"""
    return x[EDGE].split(' ')[0] if x[0][:1] == '+' or x[1] in (SWING, ABILITY) else x[1]


print('== 1. every kind of news, its words, its colour and its side')
w = on()
check('1 it follows you', w.ev('followed'), 'player')
for kind, a, want in [
        ('DAMAGE', (48,), ('-48', SWING, 'left')), ('DAMAGE_CRIT', (96,), ('-96', SWING, 'left')), ('SPELL_DAMAGE', (31,), ('-31', SPELL, 'left')), ('SPELL_DAMAGE_CRIT', (62,), ('-62', SPELL, 'left')),
        ('DAMAGE_SHIELD', (7,), ('-7', SPELL, 'left')), ('DAMAGE_SHIELD_CRIT', (14,), ('-14', SPELL, 'left')), ('SPLIT_DAMAGE', (9,), ('-9', SPELL, 'left')),
        ('HEAL', ('Entropic', 120), ('+120', HEAL, 'right')), ('HEAL_CRIT', ('Entropic', 180), ('+180', HEAL, 'right')), ('PERIODIC_HEAL', ('Entropic', 22), ('+22', HEAL, 'right')),
        ('PERIODIC_HEAL_CRIT', ('Entropic', 33), ('+33', HEAL, 'right')), ('HEAL_ABSORB', ('Entropic', 80, 12), ('+80 (12 absorbed)', HEAL, 'right')), ('HEAL_CRIT_ABSORB', ('Entropic', 90, 5), ('+90 (5 absorbed)', HEAL, 'right')),
        ('PERIODIC_HEAL_ABSORB', ('Entropic', 8, 2), ('+8 (2 absorbed)', HEAL, 'right')),
        ('ABSORB_ADDED', ('Entropic', 166), ('+166 shield', PLAIN, 'right')),
        ('ABSORB', (30, 18), ('-30 (18 absorbed)', SWING, 'left')), ('SPELL_ABSORB', (12, 40), ('-12 (40 absorbed)', SPELL, 'left')), ('ABSORB', (0, 48), ('(48 absorbed)', SWING, 'left')), ('ABSORB', (), ('Absorb', PLAIN, 'left')),
        ('BLOCK', (20, 15), ('-20 (15 blocked)', SWING, 'left')), ('BLOCK', (), ('Block', PLAIN, 'left')), ('SPELL_RESIST', (20, 10), ('-20 (10 resisted)', SPELL, 'left')), ('RESIST', (), ('Resist', PLAIN, 'left')),
        ('MISS', (), ('Miss', PLAIN, 'left')), ('DODGE', (), ('Dodge', PLAIN, 'left')), ('PARRY', (), ('Parry', PLAIN, 'left')), ('SPELL_IMMUNE', (), ('Immune', PLAIN, 'left')), ('SPELL_REFLECT', (), ('Reflect', PLAIN, 'left')), ('EVADE', (), ('Evade', PLAIN, 'left')),
        ('ENERGIZE', (35, 'MANA'), ('+35', MANA, 'right')), ('PERIODIC_ENERGIZE', (4, 'MANA'), ('+4', MANA, 'right')),
        ('SPELL_AURA_START', ('Renew',), ('Renew', HEAL, 'right')), ('SPELL_AURA_END', ('Renew',), ('Renew fades', GONE, 'right')),
        ('SPELL_AURA_START_HARMFUL', ('Weakened Soul',), ('Weakened Soul', PHYS, 'left')), ('SPELL_AURA_END_HARMFUL', ('Weakened Soul',), ('Weakened Soul fades', GONE, 'left')),
        ('SPELL_ACTIVE', ('Riposte',), ('Riposte!', PLAIN, 'right')), ('INTERRUPT', (), ('Interrupted', PHYS, 'left')), ('EXTRA_ATTACKS', (), ('Extra attack', PLAIN, 'right')),
        ('SPELL_DISPELLED', ('Polymorph',), ('Polymorph dispelled', PLAIN, 'right')),
        ('FACTION', ('Undercity', 25), ('Undercity 25', GONE, 'right')), ('HONOR_GAINED', (12,), ('+12 honor', GONE, 'right'))]:
    check('1 %s %s' % (kind, ' '.join(str(x) for x in a)), hit(w, kind, *a), want)
w.advance(3); w.fire('PLAYER_REGEN_DISABLED')
check('1 a fight starts', [x[0] for x in lines(w)], ['In combat'])
w.advance(3); w.fire('PLAYER_REGEN_ENABLED')
check('1 and ends', [x[0] for x in lines(w)], ['Out of combat'])
check('1 a hit of nothing writes nothing you can see', hit(w, 'DAMAGE', 0)[0], '')
check('1 your own casts, combo points and what this file does not know: nothing', [hit(w, k, 'x', 1) for k in ('SPELL_CAST', 'COMBO_POINTS', 'RUNE', 'SOMETHING_NEW')], [None] * 4)
check('1 no fault on the way', w.ev('NS.Text.lastError'), None)
w.run('hidden = false')
check('1 where the game hides nothing: whose heal it was, when it was not yours', (hit(w, 'HEAL', 'Renata', 50)[0], hit(w, 'HEAL', 'Bonhomme', 50)[0]), ('+50 Renata', '+50'))
check('1 ... and which power, and a reputation with its sign', (hit(w, 'ENERGIZE', 10, 'RAGE')[:2], hit(w, 'ENERGIZE', 10, 'MANA')[:2], hit(w, 'FACTION', 'Undercity', 25)[0], hit(w, 'FACTION', 'Booty Bay', -5)[0]),
      (('+10 Rage', PLAIN), ('+10 Mana', MANA), 'Undercity +25', 'Booty Bay -5'))

print('== 2. where, how large, how it moves')
w = on()
w.ev('hit')('DAMAGE', 48); w.ev('hit')('HEAL', 'x', 20)
got = lines(w)
check('2 harm on the left of your character, gains on the right, both clear of it (100 or more from the middle)', [(x[3][-5:].strip(), abs(x[4]) >= 100) for x in sorted(got, key=lambda x: x[4])], [('RIGHT', True), ('LEFT', True)])
y0 = got[0][5]
w.advance(0.5); y1 = lines(w)[0][5]
w.advance(1.0); y2 = lines(w)[0][5]
check('2 it rises, evenly', (y1 > y0 + 20, abs((y2 - y1) - 2 * (y1 - y0)) < 0.5), (True, True))
w.advance(1)
check('2 gone after two seconds', lines(w), [])
sizes = {}
for k, a in (('DAMAGE', (1,)), ('DAMAGE_CRIT', (1,)), ('SPELL_AURA_START', ('x',)), ('FACTION', ('x', 1))):
    w.advance(3); w.ev('hit')(k, *a); sizes[k] = lines(w)[-1][2]
check('2 a critical hit is the largest, names and reputation the smallest', sizes['DAMAGE_CRIT'] > sizes['DAMAGE'] > sizes['SPELL_AURA_START'] >= sizes['FACTION'] >= 12, True)
w.advance(3)
# a bad moment: nine things in the same instant, then one every 50 ms for three seconds
bad = []


def clear(got):
    for i, a in enumerate(got):
        for b in got[i + 1:]:
            if a[4] == b[4] and a[0] and b[0] and abs(a[5] - b[5]) < sum(x[2] * (WITH if x[7] == '' else 0.75) for x in (a, b)) / 2:          # ours with its outline
                bad.append((a, b))


for i in range(5):
    w.ev('hit')('DAMAGE', 10 + i)
clear(lines(w))
check('2 five hits in the same instant: five lines, none over another', (len(lines(w)), bad), (5, []))
w.advance(3)
most = 0
for i in range(60):
    w.ev('hit')(('DAMAGE', 'SPELL_DAMAGE', 'HEAL', 'SPELL_AURA_START')[i % 4], *((i + 1,) if i % 4 < 2 else ('x', i + 1)))
    w.advance(0.05)
    most = max(most, len(lines(w)))
clear(lines(w))
check('2 a crowded fight, twenty a second: never more than the lines it has', (most <= w.ev('NS.Text.LINES'), bad[:2]), (True, []))
check('2 it reads no place and no width of a line: the game hides those too', w.ev('NS.Text.lastError'), None)
w.advance(4)
check('2 and all of them go', lines(w), [])

print("== 3. the game's own combat text")
w = on()
check('3 it steps aside while ours is on, or every hit would show twice', w.ev('CombatText.shown'), False)
w.slash('text off')
check('3 off: the game\'s is back, ours is silent, told in one line', (w.ev('CombatText.shown'), hit(w, 'DAMAGE', 5), said(w, '/bhud text on')), (True, None, True))
w.login(); w.advance(8)
check('3 it stays off at the next login', (w.ev('CombatText.shown'), w.ev('BonhommeHUDDB.textOff')), (True, True))
w.slash('text on')
check('3 on again', (w.ev('CombatText.shown'), hit(w, 'DAMAGE', 5)[0]), (False, '-5'))
w = on('CombatText = nil')
check('3 a game whose own text is off: ours works all the same', hit(w, 'DAMAGE', 5)[0], '-5')
w.run('CombatText = CreateFrame("Frame", "CombatText")'); w.fire('ADDON_LOADED', 'Blizzard_CombatText'); w.advance(1)
check('3 the game\'s, switched on later, steps aside too', w.ev('CombatText.shown'), False)
w = on('CombatText:Hide()'); w.slash('text off')
check('3 one that was hidden before stays hidden', w.ev('CombatText.shown'), False)
w = on(); w.slash('revert'); w.slash('revert'); w.advance(1)
check("3 /bhud revert gives the game's back", w.ev('CombatText.shown'), True)

print('== 4. kinds on and off, a look at it, a vehicle')
w = on()
w.slash('text auras off')
check('4 effects off: no names, the rest stays', (hit(w, 'SPELL_AURA_START', 'Renew'), hit(w, 'SPELL_AURA_END_HARMFUL', 'x'), hit(w, 'DAMAGE', 5)[0]), (None, None, '-5'))
w.login(); w.advance(8)
check('4 ... at the next login too', hit(w, 'SPELL_AURA_START', 'Renew'), None)
w.slash('text avoid off')
check('4 misses off: a partial absorb still tells the damage', (hit(w, 'DODGE'), hit(w, 'ABSORB', 30, 18)[0]), (None, '-30'))
w.slash('text')
check('4 /bhud text says what is on, what is off and how to stop it', (said(w, 'auras'), said(w, 'off: avoid, auras') or said(w, 'off: auras, avoid'), said(w, '/bhud text off')), (True, True, True))
for k in ('damage', 'heals', 'avoid', 'auras', 'power', 'rep', 'fight'):
    w.slash('text %s off' % k)
check('4 every kind has its switch', [hit(w, k, *a) for k, a in (('DAMAGE', (1,)), ('HEAL', ('x', 1)), ('ABSORB_ADDED', ('x', 1)), ('MISS', ()), ('SPELL_AURA_START', ('x',)), ('SPELL_ACTIVE', ('x',)), ('ENERGIZE', (1, 'MANA')), ('FACTION', ('x', 1)), ('HONOR_GAINED', (1,)))], [None] * 9)
for k in ('damage', 'heals', 'avoid', 'auras', 'power', 'rep', 'fight'):
    w.slash('text %s on' % k)
check('4 all on again: nothing left in the settings', w.ev('BonhommeHUDDB.textKinds'), None)
w.slash('text sideways'); check('4 a word it does not know', said(w, 'usage: /bhud text'), True)
w.advance(3); w.slash('text test'); w.advance(0.3)
n = len(lines(w)); w.advance(1.2)
check('4 /bhud text test shows some of each, without a fight', n + len(lines(w)) >= 6, True)
w.fire('UNIT_ENTERED_VEHICLE', 'player', True); a = w.ev('followed'); w.fire('UNIT_EXITING_VEHICLE', 'player')
check('4 in a vehicle it follows that', (a, w.ev('followed')), ('vehicle', 'player'))
w = on('C_CombatText = nil'); w.slash('text')
check('4 a client without this news: no fault, the game\'s own text is left alone, one line', (w.ev('NS.Text.lastError'), w.ev('CombatText.shown'), said(w, 'not on this client')), (None, True, True))
w = on('C_StringUtil = nil')
check('4 a client without the helper that hides a zero: the numbers all the same', hit(w, 'DAMAGE', 5)[0], '-5')

w = on()
for i in range(6):
    w.ev('hit')('DAMAGE', i + 1); w.advance(0.2)
w.run('HideUI()')
for i in range(100):
    w.ev('hit')('DAMAGE', i + 1); w.advance(0.1)
w.run('ShowUI()'); w.advance(0.5)
check('4 after a while with the whole screen hidden: no old line comes back, and new ones do', (len(lines(w)), w.ev('(function() local n = 0 for _, t in ipairs(movers) do if t.shown then n = n + 1 end end return n end)()'), hit(w, 'DAMAGE', 7)[0]), (0, 0, '-7'))
for i in range(60):
    w.ev('hit')('DAMAGE', i + 1); w.advance(0.2)
check('4 and every line is there to be used again', len(lines(w)) >= 5, True)

print('== 6. the school of a hit')
SCHOOL = {'physical': (1, 'FF9300'), 'holy': (2, 'FFE680'), 'fire': (4, 'F5232B'), 'nature': (8, '8FD400'), 'frost': (16, '00A2FF'), 'shadow': (32, '8B5CF6'), 'arcane': (64, 'FF2F92')}


def both(w, kind, a, what, flag, school, first='number', gap=0.0):
    """one hit or heal in its two messages, in either order, gap seconds apart: the line it makes, as Lines() has it"""
    w.advance(3)
    say = lambda: w.ev('hit')(kind, *a)                                       # noqa: E731
    one, two = (say, lambda: w.ev('tell')(what, flag, 1, school)) if first == 'number' else (lambda: w.ev('tell')(what, flag, 1, school), say)
    one()
    if gap:
        w.advance(gap)
    two()
    got = lines(w)
    return got[-1] if got else None


w = on()
for first in ('number', 'school'):
    for gap in (0.0, 0.1):
        w = on()
        check('6 seven schools, seven colours, the %s first, %s' % (first, 'in one instant' if not gap else 'a tenth of a second between them'),
              {n: both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', m, first, gap)[:2] for n, (m, _) in SCHOOL.items()}, {n: ('-31', ABILITY if m == 1 else c) for n, (m, c) in SCHOOL.items()})
check('6 a swing, a critical one, a tick, what a shield took part of', [both(w, k, a, 'WOUND', f, m)[:2] for k, a, f, m in (('DAMAGE', (9,), '', 1), ('SPELL_DAMAGE_CRIT', (62,), 'CRITICAL', 32), ('SPELL_ABSORB', (12, 40), 'ABSORB', 4), ('SPELL_ABSORB', (0, 48), 'ABSORB', 16))],
      [('-9', SWING), ('-62', '8B5CF6'), ('-12 (40 absorbed)', 'F5232B'), ('(48 absorbed)', '00A2FF')])
check('6 a warrior\'s strike is a spell to the game and an ability of a weapon to you: yellow, in the orange of a blow', both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 1)[1:9:7], (ABILITY, PHYS))
check('6 a word stays a word: Absorb, Resist', [both(w, k, (), 'WOUND', 'ABSORB', 32)[:2] for k in ('SPELL_ABSORB', 'RESIST')], [('Absorb', PLAIN), ('Resist', PLAIN)])
masks = [both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', m)[:2] for m in range(1, 128)]
bits = [(2, 'FFE680'), (4, 'F5232B'), (8, '8FD400'), (16, '00A2FF'), (32, '8B5CF6'), (64, 'FF2F92'), (1, 'FF9300')]


def want(m):
    has = [c for b, c in bits if m & b]
    return ('|cff%s-|r31' % has[1] if len(has) > 1 else '-31', has[0] if m != 1 else ABILITY)


check('6 every mask there can be, 127 of them, two schools and more too: the number in one, its sign in the next, none on the plain colour', masks, [want(m) for m in range(1, 128)])
check('6 fire and frost at once: the number is fire, its sign frost; a blow with fire: the number is fire, its sign the blow', (masks[19], masks[4]), (('|cff00A2FF-|r31', 'F5232B'), ('|cffFF9300-|r31', 'F5232B')))
for bad, name in ((0, 'none'), (None, 'nothing'), (128, 'one it does not know'), (-1, 'a wrong one'), ('fire', 'a word')):
    check('6 the game says %s: a plain number, no fault' % name, (both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', bad)[:2], w.ev('NS.Text.lastError')), (('-31', PLAIN), None))
w.advance(3); w.ev('hit')('SPELL_DAMAGE', 31); w.run('fire("UNIT_COMBAT", "player", "WOUND", "", S(1), S(32))'); got = lines(w)[-1][:2]
w.advance(3); w.ev('hit')('SPELL_DAMAGE', 31); w.run('fire("UNIT_COMBAT", "player", S("WOUND"), S(""), S(1), 32)')
check('6 the school or the kind hidden after all: a plain number, no fault', (got, lines(w)[-1][:2], w.ev('NS.Text.lastError')), (('-31', PLAIN), ('-31', PLAIN), None))
w.advance(3); w.ev('hit')('SPELL_DAMAGE', 31)
check('6 the school never comes: a plain number that names none, a swing stays a blow', (lines(w)[-1][1:9:7], hit(w, 'DAMAGE', 5) and lines(w)[-1][1:9:7]), ((PLAIN, half(PLAIN)), (SWING, PHYS)))
w.advance(3); w.ev('tell')('WOUND', '', 1, 32); w.advance(1); w.ev('hit')('SPELL_DAMAGE', 31)
check('6 a school whose number never came is not kept for a later one', lines(w)[-1][1], PLAIN)
w.advance(3); w.run('fire("UNIT_COMBAT", "vehicle", "WOUND", "", S(1), 32)'); w.ev('hit')('SPELL_DAMAGE', 31)
check('6 nor one that is not about you', lines(w)[-1][1], PLAIN)
w.fire('UNIT_ENTERED_VEHICLE', 'player', True)
w.advance(3); w.ev('hit')('SPELL_DAMAGE', 31); w.run('fire("UNIT_COMBAT", "vehicle", "WOUND", "", S(1), 32)')
check('6 in a vehicle: the vehicle\'s', lines(w)[-1][1], '8B5CF6')
w.fire('UNIT_EXITING_VEHICLE', 'player')

import random  # noqa: E402


def storm(seed, order, late=0.0, words=False):
    """many hits and heals, several in one instant: each number is its own amount, so its colour can be checked against its school"""
    rnd = random.Random(seed)
    w = on()
    truth, wrong, plain, seen, n = {}, 0, 0, set(), 0
    for beat in range(40):
        batch = []
        for _ in range(rnd.choice((1, 1, 2, 3))):
            n += 1
            name = rnd.choice(sorted(SCHOOL))
            m, colour = SCHOOL[name]
            heal, crit = rnd.random() < 0.35, rnd.random() < 0.25
            kind = ('HEAL' if heal else 'DAMAGE' if name == 'physical' and rnd.random() < 0.6 else 'SPELL_DAMAGE') + ('_CRIT' if crit else '')          # two warriors: swings and strikes
            truth[('+%d' if heal else '-%d') % (100 + n)] = colour
            number = (lambda k=kind, h=heal, v=100 + n: w.ev('hit')(k, *(('x', v) if h else (v,))))
            school = (lambda h=heal, c=crit, m=m: w.ev('tell')('HEAL' if h else 'WOUND', 'CRITICAL' if c else '', 1, m))
            batch.append((number, school))
        if words and rnd.random() < 0.5:
            batch.insert(rnd.randrange(len(batch) + 1), (lambda: w.ev('hit')('MISS'), lambda: None))
        if order == 'pairs':
            for a, b in batch:
                a(), b()
        elif order == 'pairs, school first':
            for a, b in batch:
                b(), a()
        elif order == 'mixed':
            for a, b in batch:
                x = [a, b]
                rnd.shuffle(x)
                x[0](), x[1]()
        else:
            one, two = (0, 1) if order == 'all numbers, then all schools' else (1, 0)
            for x in batch:
                x[one]()
            if late:
                w.advance(late)
            for x in batch:
                x[two]()
        for x in lines(w):
            if x[0] in truth and x[0] not in seen:
                seen.add(x[0])
                got = school_of(x)
                if got != truth[x[0]]:
                    if got in ('', PLAIN):
                        plain += 1
                    else:
                        wrong += 1
        w.advance(rnd.choice((0.3, 0.5, 0.9)))
    return wrong, plain, len(seen) > 40, w.ev('NS.Text.lastError')


for order in ('pairs', 'pairs, school first', 'mixed', 'all numbers, then all schools', 'all schools, then all numbers'):
    check('6 a storm of hits and heals, up to three in one instant, %s: every number has its own school' % order, [storm(s, order) for s in range(4)], [(0, 0, True, None)] * 4)
check('6 ... with misses between them, which come without a school', [storm(s, 'mixed', words=True) for s in range(4)], [(0, 0, True, None)] * 4)
check('6 ... and with the second message a tenth of a second late', [storm(s, o, 0.1) for s in range(3) for o in ('all numbers, then all schools', 'all schools, then all numbers')], [(0, 0, True, None)] * 6)

print('== 6b. the two messages apart (1.33.0 showed some Fire damage in white)')


def stream(seed, lag, order='number', stray=0.0, n=90):
    """a fight frame by frame: every hit or heal in two messages, lag frames apart; stray: how many messages without their other half
    come as well. Gives (wrong, plain, seen): how many numbers ended in another school's colour, in none, and how many were seen"""
    rnd = random.Random(seed)
    w = on()
    at, frame, truth = {}, 10, {}
    for i in range(n):
        frame += rnd.choice((1, 2, 3, 6, 12, 20, 30, 45, 60))
        name = rnd.choice(sorted(SCHOOL))
        m, colour = SCHOOL[name]
        heal, crit = rnd.random() < 0.3, rnd.random() < 0.2
        kind = ('HEAL' if heal else 'DAMAGE' if name == 'physical' and rnd.random() < 0.6 else 'SPELL_DAMAGE') + ('_CRIT' if crit else '')
        truth[('+%d' if heal else '-%d') % (100 + i)] = colour
        one = (lambda k=kind, h=heal, v=100 + i: w.ev('hit')(k, *(('x', v) if h else (v,))))
        two = (lambda h=heal, c=crit, m=m: w.ev('tell')('HEAL' if h else 'WOUND', 'CRITICAL' if c else '', 1, m))
        at.setdefault(frame + (lag if order != 'number' else 0), []).append(one)
        at.setdefault(frame + (lag if order == 'number' else 0), []).append(two)
        if rnd.random() < stray:
            at.setdefault(frame + rnd.randint(1, 25), []).append((lambda: w.ev('tell')('WOUND', '', 0, rnd.choice((1, 4, 32)))) if rnd.random() < 0.5 else (lambda: w.ev('hit')('SPELL_ABSORB')))
    got = {}
    for f in range(max(at) + 60):
        for x in at.get(f, ()):
            x()
        w.advance(1 / 60)
        if f % 15 == 0:
            for x in lines(w):
                if x[0] in truth:
                    got[x[0]] = school_of(x)
    if w.ev('NS.Text.lastError'):
        return w.ev('NS.Text.lastError.text')
    return sum(c not in ('', PLAIN, truth[k]) for k, c in got.items()), sum(c in ('', PLAIN) for c in got.values()), len(got)


def most(runs, share):
    bad, seen = sum(r[0] + r[1] for r in runs), sum(r[2] for r in runs)
    return (seen > 60 * len(runs), 'ok' if bad <= share * seen else '%d of %d without their own school: %s' % (bad, seen, runs))


w = on()
w.ev('hit')('HEAL', 'x', 5); w.ev('tell')('HEAL', '', 5, 2)
got = [both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4, gap=1 / 60)[1] for _ in range(8)]
check('6b one pair in one instant does not turn away every later pair that comes a frame apart', got, ['F5232B'] * 8)
check('6b ... nor one that comes nearly half a second apart', both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4, gap=0.4)[1], 'F5232B')
for order in ('number', 'school'):
    check('6b a fight, both messages in one frame, the %s first: every number its own school' % order, most([stream(k, 0, order) for k in range(4)], 0), (True, 'ok'))
    check('6b ... with a third as many messages without their other half', most([stream(k, 0, order, 0.33) for k in range(4)], 0.02), (True, 'ok'))          # one that falls in the very frame of a real one cannot be told from it
    for lag in (1, 2, 4):
        check('6b ... the second message %d frame%s later, the %s first' % (lag, '' if lag == 1 else 's', order), most([stream(k, lag, order) for k in range(4)], 0.04), (True, 'ok'))
    check('6b ... two frames later, and a fifth as many without their other half', most([stream(k, 2, order, 0.2) for k in range(4)], 0.08), (True, 'ok'))
w = on(); both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4, gap=0.1); both(w, 'DAMAGE', (31,), 'WOUND', '', 1, gap=0.1); w.advance(3)
w.ev('tell')('WOUND', '', 1, 0); w.advance(3); w.ev('hit')('SPELL_DAMAGE', 9); w.advance(3); w.ev('tell')('WOUND', '', 0, 16); w.advance(3)
w.clear(); w.slash('text'); told = [x.strip() for x in map(str, w.ev('printed').values()) if 'the game sent' in x]
check('6b /bhud text says what the game sent, so that one look tells why a number has no school', told,
      ['the game sent 4 messages with a school (mask 0: 1, 1: 1, 4: 1, 16: 1), 0 hidden; 2 joined, usually 0.10 s after the number; without the other half: 1 number, 1 school'])

print('== 7. one outline on every number: the school on a heal and on a weapon\'s hit, a darker shade of itself on any other')
w = on()
for first in ('number', 'school'):
    got = {n: both(w, 'HEAL', ('x', 186), 'HEAL', '', m, first) for n, (m, _) in SCHOOL.items()}
    check('7 a heal of every school, the %s first: the number stays mint, the outline is the school' % first, {n: (g[0], g[1], g[EDGE]) for n, g in got.items()}, {n: ('+186', HEAL, c) for n, (_, c) in SCHOOL.items()})
    got = {n: both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', m, first) for n, (m, _) in SCHOOL.items()}
    check('7 a hit of every school, the %s first: the number is the school, the outline the same one darker; the physical one is an ability, yellow in full orange' % first,
          {n: (g[0], g[1], g[EDGE]) for n, g in got.items()}, {n: ('-31', c, half(c)) if m != 1 else ('-31', ABILITY, PHYS) for n, (m, c) in SCHOOL.items()})
    got = {n: both(w, 'DAMAGE', (31,), 'WOUND', '', m, first) for n, (m, _) in SCHOOL.items()}
    check('7 a swing of every school, the %s first: always white, the outline is the school' % first, {n: (g[0], g[1], g[EDGE]) for n, g in got.items()}, {n: ('-31', SWING, c) for n, (_, c) in SCHOOL.items()})
g = [both(w, 'HEAL', ('x', 74), 'HEAL', '', 32), both(w, 'SPELL_DAMAGE', (74,), 'WOUND', '', 32), both(w, 'HEAL_CRIT', ('x', 74), 'HEAL', 'CRITICAL', 32), both(w, 'DAMAGE_CRIT', (74,), 'WOUND', 'CRITICAL', 1)]
check('7 a hit and a heal are made alike: number, black line and outline are one text, in one place, one size and one spacing, without the game\'s outline', [(x[9], x[10], x[7]) for x in g], [(True, 3, '')] * 4)
check('7 before its school comes a number has its outline already, a darker shade of itself; a swing the orange of a blow', [(hit(w, *k), lines(w)[-1][EDGE], lines(w)[-1][9])[1:] for k in (('HEAL', 'x', 50), ('SPELL_DAMAGE', 31), ('DAMAGE', 31), ('ABSORB_ADDED', 'x', 48))], [(half(HEAL), True), (half(PLAIN), True), (PHYS, True), (half(PLAIN), True)])
w.advance(3); w.ev('hit')('HEAL', 'x', 50); w.advance(0.2)
was, fonts, texts = lines(w)[-1], w.ev('setFonts'), w.ev('setTexts'); w.ev('tell')('HEAL', '', 1, 2); now = lines(w)[-1]
check('7 a school that comes while the heal is already moving changes the colour of its outline and nothing else: no other font, size, place or shape', (now[EDGE], now[:8] == was[:8], now[9:] == was[9:], w.ev('setFonts') - fonts), ('FFE680', True, True, 0))
check('7 ticks, critical ones, what was absorbed of it', [(x[0], x[1], x[EDGE], x[9]) for x in (both(w, 'PERIODIC_HEAL', ('x', 22), 'HEAL', '', 2), both(w, 'HEAL_CRIT', ('x', 312), 'HEAL', 'CRITICAL', 8), both(w, 'HEAL_ABSORB', ('x', 80, 12), 'HEAL', '', 32))],
      [('+22', HEAL, 'FFE680', True), ('+312', HEAL, '8FD400', True), ('+80 (12 absorbed)', HEAL, '8B5CF6', True)])
check('7 two schools on a heal: the outline has one and its plus sign the other', [(x[0], x[1], x[EDGE], x[9]) for x in (both(w, 'HEAL', ('x', 50), 'HEAL', '', 34), both(w, 'HEAL_ABSORB', ('x', 80, 12), 'HEAL', '', 34))], [('+50', HEAL, 'FFE680 8B5CF6', True), ('+80 (12 absorbed)', HEAL, 'FFE680 8B5CF6', True)])
FIRE, FROST = 'F5232B', '00A2FF'
# (kind, what it carries, mask) -> number, its colour, its outline (and the colour of the sign, when that has another)
WEAPON = [(('DAMAGE', (48,), 1), ('-48', SWING, PHYS)), (('DAMAGE_CRIT', (96,), 1), ('-96', SWING, PHYS)), (('SPELL_DAMAGE', (48,), 1), ('-48', ABILITY, PHYS)), (('SPELL_DAMAGE_CRIT', (96,), 1), ('-96', ABILITY, PHYS)),
          (('DAMAGE', (48,), 4), ('-48', SWING, FIRE)), (('SPELL_DAMAGE', (48,), 4), ('-48', FIRE, half(FIRE))),
          (('DAMAGE', (48,), 5), ('|cffFF9300-|r48', SWING, FIRE)), (('SPELL_DAMAGE', (48,), 5), ('|cffFF9300-|r48', FIRE, half(FIRE))), (('DAMAGE', (48,), 20), ('|cff00A2FF-|r48', SWING, FIRE)),
          (('ABSORB', (30, 18), 1), ('-30 (18 absorbed)', SWING, PHYS)), (('SPELL_ABSORB', (30, 18), 1), ('-30 (18 absorbed)', ABILITY, PHYS)), (('BLOCK', (20, 15), 1), ('-20 (15 blocked)', SWING, PHYS)), (('SPELL_BLOCK', (20, 15), 1), ('-20 (15 blocked)', ABILITY, PHYS)),
          (('RESIST', (20, 10), 4), ('-20 (10 resisted)', SWING, FIRE)), (('SPELL_RESIST', (20, 10), 4), ('-20 (10 resisted)', FIRE, half(FIRE))), (('ABSORB', (0, 48), 5), ('(48 absorbed)', SWING, FIRE)),
          (('DAMAGE_SHIELD', (7,), 1), ('-7', ABILITY, PHYS)), (('DAMAGE_SHIELD_CRIT', (14,), 1), ('-14', ABILITY, PHYS)), (('SPLIT_DAMAGE', (9,), 1), ('-9', ABILITY, PHYS)), (('DAMAGE_SHIELD', (7,), 8), ('-7', '8FD400', half('8FD400')))]
GOT = {'ABSORB': 'ABSORB', 'BLOCK': 'BLOCK', 'RESIST': 'RESIST'}


def weapon(w, k, a, m, first='number', gap=0.0):
    flag = next((f for x, f in GOT.items() if k.endswith(x)), 'CRITICAL' if 'CRIT' in k else '')
    return both(w, k, a, 'WOUND', flag, m, first, gap)


w2 = on()
for first in ('number', 'school'):
    for gap in (0.0, 0.1, 0.4):
        check('7 white swings, yellow abilities, their school on the outline; large ones, parts and two schools too; the %s first, %.1f s apart' % (first, gap),
              [(k, (lambda x: (x[0], x[1], x[EDGE]))(weapon(w2, *k, first=first, gap=gap))) for k, _ in WEAPON], WEAPON)
check('7 ... the sizes tell a critical one, as before, and nothing else does', sorted({(k.endswith('CRIT'), round(weapon(w2, k, (48,), 1)[2])) for k in ('DAMAGE', 'DAMAGE_CRIT', 'SPELL_DAMAGE', 'SPELL_DAMAGE_CRIT', 'DAMAGE_SHIELD', 'DAMAGE_SHIELD_CRIT', 'SPLIT_DAMAGE')}), [(False, 18), (True, 26)])
w2.slash('text avoid off')
check('7 ... with misses off, what is left of a hit is told the same way', [(k, weapon(w2, k, (30, 18), m)[:9:8] + (lines(w2)[-1][1],)) for k in ('ABSORB', 'SPELL_ABSORB') for m in (1, 4)],
      [('ABSORB', ('-30', PHYS, SWING)), ('ABSORB', ('-30', FIRE, SWING)), ('SPELL_ABSORB', ('-30', PHYS, ABILITY)), ('SPELL_ABSORB', ('-30', half(FIRE), FIRE))])
w2.slash('text avoid on')
w2.advance(3); w2.ev('hit')('DAMAGE', 48); w2.ev('hit')('SPELL_DAMAGE', 31); w2.ev('tell')('WOUND', '', 1, 4); w2.ev('tell')('WOUND', '', 1, 1)
check('7 a swing and a fire bolt in one instant, their schools the other way round: the swing is the physical one', sorted((x[0], x[1], x[EDGE]) for x in lines(w2)), [('-31', FIRE, half(FIRE)), ('-48', SWING, PHYS)])
w2.advance(3); w2.ev('hit')('DAMAGE', 48); w2.advance(0.1); seen = [lines(w2)[-1][1:9:7]]; w2.ev('tell')('WOUND', '', 1, 4); seen.append(lines(w2)[-1][1:9:7])
check('7 a school that comes late changes the outline of a swing and leaves its number white', seen, [(SWING, PHYS), (SWING, FIRE)])
w2.run('grey = 0 for _, s in ipairs(strings) do local set = s.SetTextColor function s:SetTextColor(r, g, b) set(self, r, g, b) if self.color == "808080" then grey = grey + 1 end end end')
for first in ('number', 'school'):
    both(w2, 'DAMAGE', (48,), 'WOUND', '', 4, first, 0.1)
check('7 ... and is never grey on the way, not for a moment', w2.ev('grey'), 0)
w2.slash('text outline off')
OFF = [(k, ('|cff%s-|r48' % FIRE if k[0] == 'DAMAGE' and k[2] in (4, 5, 20) else '|cff%s-|r20 (10 resisted)' % FIRE if k[0] == 'RESIST' else v[0], v[1])) for k, v in WEAPON]
check('7 without our outline: white and yellow on the game\'s own black one, and the school of a swing that is not physical is on its sign', [(k, weapon(w2, *k)[:2]) for k, _ in WEAPON], OFF)
check('7 ... an ability of two schools keeps its sign for the second, and all of it is the game\'s own letters', (weapon(w2, 'SPELL_DAMAGE', (48,), 20)[:2], lines(w2)[-1][7:11], w2.ev('NS.Text.lastError')), (('|cff00A2FF-|r48', FIRE), ('OUTLINE', '', True, 1), None))
w2.slash('text outline on')
x = both(w, 'SPELL_DAMAGE', (50,), 'WOUND', '', 20)
check('7 two schools on a hit: its outline follows the number', (x[1], x[EDGE], x[9]), ('F5232B', half('F5232B'), True))
check('7 a heal without a school: mint, and its outline a darker mint', both(w, 'HEAL', ('x', 50), 'HEAL', '', 0)[1:9:7], (HEAL, half(HEAL)))
a, b = both(w, 'SPELL_DAMAGE', (74,), 'WOUND', '', 32), both(w, 'HEAL', ('x', 74), 'HEAL', '', 32)
check('7 a shadow hit and a shadow heal: another number colour, another sign, another side, another outline', (a[1] != b[1], a[0][0], b[0][0], a[4] < 0 < b[4], a[EDGE], b[EDGE]), (True, '-', '+', True, half('8B5CF6'), '8B5CF6'))
w.advance(3); w.ev('hit')('HEAL', 'x', 20); w.ev('hit')('SPELL_DAMAGE', 30); w.ev('tell')('WOUND', '', 1, 4); w.ev('tell')('HEAL', '', 1, 8)
check('7 a heal and a hit in one instant keep their own', sorted((x[0], x[1], x[EDGE]) for x in lines(w)), [('+20', HEAL, '8FD400'), ('-30', 'F5232B', half('F5232B'))])
check('7 small words (a buff by name, mana, a dodge) keep the game\'s thin black outline', [(hit(w, *k), lines(w)[-1][EDGE], lines(w)[-1][7], lines(w)[-1][9])[1:] for k in (('SPELL_AURA_START', 'Renew'), ('ENERGIZE', 30, 'MANA'), ('DODGE',))], [('', 'OUTLINE', True)] * 3)
check('7 the line a heal used is clean for the next', [hit(w, 'SPELL_AURA_START', 'Renew') and lines(w)[-1][7:10] for _ in range(40)], [('OUTLINE', '', True)] * 40)
gaps = {}
for kind in ('HEAL', 'HEAL_CRIT'):
    w.advance(3)
    for i in range(3):
        w.ev('hit')(kind, 'x', 100 + i); w.ev('tell')('HEAL', '', 1, 2)
    ys = sorted(x[5] for x in lines(w) if x[4] == lines(w)[0][4])
    gaps[kind] = len(ys) > 1 and min(b - a for a, b in zip(ys, ys[1:]))
check('7 numbers stand clear of each other with their outlines, 1.17 times as high: 21 and more for the usual, 31 and more for critical ones, and a little air', (23 <= gaps['HEAL'] <= 25, 32 <= gaps['HEAL_CRIT'] <= 34), (True, True))
asked = {}
for kind in ('DAMAGE', 'DAMAGE_CRIT', 'DODGE'):
    w.advance(3); w.ev('hit')(kind, *((5,) if kind != 'DODGE' else ())); x = lines(w)[-1]; asked[kind] = (round(x[2], 2), round(x[13], 2))
check('7 our letters are asked for 1.8 times as high as they are to be, so the outline has room above and below; the game\'s own as they are', asked, {'DAMAGE': (18, 32.4), 'DAMAGE_CRIT': (26, 46.8), 'DODGE': (14, 14)})
w.advance(3); w.ev('hit')('HEAL', 'x', 5)
say, was = [], lines(w)[-1]
w.ev('NS.Text.Command')('outline off', w.ev('function(s) said = s end')); say.append(str(w.ev('said')))
got = [(hit(w, 'HEAL', 'x', 5), lines(w)[-1][7:11])[1], (hit(w, 'DAMAGE', 5), lines(w)[-1][7:11])[1]]
check('7 /bhud text outline off: the game\'s own thin black outline on everything, from the next number on', (got, 'outline' in say[0]), ([('OUTLINE', '', True, 1)] * 2, True))
w.ev('NS.Text.Command')('outline on', w.ev('function(s) said = s end'))
check('7 ... and on again', (hit(w, 'HEAL', 'x', 5), lines(w)[-1][EDGE])[1], half(HEAL))


def lab(h):
    f = lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4                    # noqa: E731
    r, g, b = [f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)]
    y = .2126 * r + .7152 * g + .0722 * b
    t = lambda v: v ** (1 / 3) if v > .008856 else 7.787 * v + 16 / 116                        # noqa: E731
    x, z = (.4124 * r + .3576 * g + .1805 * b) / .95047, (.0193 * r + .1192 * g + .9505 * b) / 1.08883
    return 116 * t(y) - 16, 500 * (t(x) - t(y)), 200 * (t(y) - t(z)), y


far = lambda a, b: sum((p - q) ** 2 for p, q in zip(lab(a)[:3], lab(b)[:3])) ** .5          # noqa: E731
cols = [c for _, c in SCHOOL.values()] + [HEAL, PLAIN]
apart = min((far(a, b), a, b) for i, a in enumerate(cols) for b in cols[i + 1:])
check('7 no two of the nine colours are near each other (%.0f at the least, 5 is a shade)' % apart[0], apart[0] > 40, True)
check('7 each reads on its black outline (contrast 4 to 1 or more)', [c for c in cols + [SWING, ABILITY] if (lab(c)[3] + .05) / .05 < 4], [])
looks = [(SWING, PHYS), (ABILITY, PHYS), (PLAIN, half(PLAIN)), (HEAL, half(HEAL))] + [(c, half(c)) for m, c in SCHOOL.values() if m != 1] + [(HEAL, c) for _, c in SCHOOL.values()]
near = [(a, b) for i, a in enumerate(looks) for b in looks[i + 1:] if max(far(a[0], b[0]), far(a[1], b[1])) < 40 and HEAL not in (a[0], b[0])]
check('7 no two kinds of hit are near each other in the number and in the outline too: white is told from the plain grey, and yellow from holy, by their orange', near, [])
check('7 white and yellow are far apart themselves, and no heal has either', (far(SWING, ABILITY) > 40, [b for b in looks[3:4] + looks[10:] if min(far(b[0], SWING), far(b[0], ABILITY)) < 40]), (True, []))
check('7 in grey, a shadow heal\'s number is far brighter than a shadow hit\'s', lab(HEAL)[0] - lab('8B5CF6')[0] > 25, True)

print('== 8. toward who is at you')


def fly(w, setup, kind='SPELL_DAMAGE', a=(31,), n=1, cast=(), wait=0):
    w.advance(3); w.run('plates, away, aim, combat = {}, false, nil, false ' + setup)
    for i in cast:
        w.fire('UNIT_SPELLCAST_SUCCEEDED', 'nameplate%d' % i)
    w.advance(wait)
    for _ in range(n):
        w.ev('hit')(kind, *a)
    return [(round(x[11]), round(x[12]), x[3]) for x in lines(w)]


w = on()
left = [(0, 160, 'RIGHT')]
check('8 nobody at you (a fall, lava, one who is off the screen): the left side, as before', fly(w, ''), left)
check('8 one in front of you whose threat you lead: straight up to them', fly(w, 'plates = { { 0, 200, lead = 3 } }'), [(0, 160, 'CENTER')])
check('8 one on the left, one on the right: that way, and short of the columns', [(x[0] < -60, x[0] > 60, abs(x[1]) < 5, x[2]) for x in fly(w, 'plates = { { -300, 0, lead = 2 } }') + fly(w, 'plates = { { 300, 0, lead = 3 } }')], [(True, False, True, 'CENTER'), (False, True, True, 'CENTER')])
check('8 an enemy player who has you as target, outside a battleground', fly(w, 'plates = { { 0, 300, foe = true } }'), [(0, 160, 'CENTER')])
check('8 a friend who has you as target is not at you', fly(w, 'plates = { { 0, 300, foe = true, friend = true } }'), left)
check('8 one who fights somebody else is not either', fly(w, 'plates = { { 0, 300, lead = 1 } }'), left)
check('8 a battleground: who has you as target is hidden, so the left side', fly(w, 'away = true plates = { { 0, 300, foe = true } }'), left)
check('8 three on one side: toward the middle of them', [(abs(x[0]) < 15, x[1] > 140) for x in fly(w, 'plates = { { -80, 300, lead = 3 }, { 0, 300, lead = 3 }, { 90, 300, lead = 2 } }')], [(True, True)])


def side(*a, **k):
    x = fly(*a, **k)[0]
    return 'column' if x[2] != 'CENTER' else 'up' if abs(x[0]) < 20 else 'left' if x[0] < 0 else 'right'


# the direction is a help and nothing depends on it: it need only be right as often as it can
TWO = 'plates = { { -200, 100, lead = 3 }, { 150, 100, lead = 3 } } '
check('8 surrounded, nothing to tell them apart: the nearest', (side(w, TWO), side(w, TWO, 'DAMAGE')), ('right', 'right'))
check('8 surrounded: your target, when it is at you', (side(w, TWO + 'aim = 1 combat = true'), side(w, TWO + 'aim = 1 combat = true', 'DAMAGE')), ('left', 'left'))
check('8 a spell: the one at you whose cast just ended, before your target; a swing: your target all the same', (side(w, TWO + 'aim = 2 combat = true', cast=(1,)), side(w, TWO + 'aim = 2 combat = true', 'DAMAGE', cast=(1,))), ('left', 'right'))
def ways(kinds, **k):
    return {x: side(w, TWO + 'aim = 2 combat = true', x, a, cast=(1,)) for x, a in kinds}


CLOSE = [('DAMAGE', (31,)), ('DAMAGE_CRIT', (31,)), ('DAMAGE_SHIELD', (31,)), ('DAMAGE_SHIELD_CRIT', (31,)), ('SPLIT_DAMAGE', (31,)), ('ABSORB', (30, 18)), ('BLOCK', (30, 18)), ('RESIST', (30, 18))]
FAR = [('SPELL_DAMAGE', (31,)), ('SPELL_DAMAGE_CRIT', (31,)), ('SPELL_ABSORB', (30, 18)), ('SPELL_BLOCK', (30, 18)), ('SPELL_RESIST', (30, 18))]
check('8 two at you, one of them just finished a cast: every kind of swing, thorns and what you share still fly to your target, and every kind of spell or ability to the one who cast', (ways(CLOSE), ways(FAR)), ({k: 'right' for k, _ in CLOSE}, {k: 'left' for k, _ in FAR}))
w.slash('text avoid off')
check('8 ... what is left of a hit when misses are off too', (ways(CLOSE[5:]), ways(FAR[2:])), ({k: 'right' for k, _ in CLOSE[5:]}, {k: 'left' for k, _ in FAR[2:]}))
w.slash('text avoid on')
check('8 ... for the time a bolt flies, not longer', (side(w, TWO, cast=(1,), wait=1.4), side(w, TWO, cast=(1,), wait=1.6)), ('left', 'right'))
check('8 your target is not at you, another is: the one at you', side(w, 'plates = { { -200, 100, lead = 1 }, { 150, 100, lead = 3 } } aim = 1 combat = true'), 'right')
TANK = 'plates = { { -200, 100, lead = 1 }, { 150, 100, lead = 0 } } '
check('8 a dungeon, all of them on the tank: a spell comes from the one whose cast just ended, a swing cannot be placed', (side(w, TANK, cast=(1,)), side(w, TANK, 'DAMAGE', cast=(1,)), side(w, TANK)), ('left', 'column', 'column'))
check('8 nothing but your target to go by: to it in a fight, not after one (a fall), and never to a friend', (side(w, TANK + 'aim = 1 combat = true'), side(w, TANK + 'aim = 1'), side(w, 'plates = { { -200, 100, friend = true } } aim = 1 combat = true')), ('left', 'column', 'column'))
check('8 a battleground, where who has whom as target is hidden: your target too', side(w, 'away = true plates = { { -200, 100, foe = true }, { 200, 90 } } aim = 1 combat = true'), 'left')
check('8 a friend who just cast something is no attacker', side(w, 'plates = { { -200, 100, friend = true } }', cast=(1,)), 'column')
check('8 two at you, the place of one hidden: the other', side(w, 'plates = { { -200, 100, lead = 3, hidden = true }, { 200, 100, lead = 3 } }'), 'right')
w2 = on(); w2.slash('text off')
check('8 off: nobody\'s casts are listened to', w2.ev('(function() local n = 0 for _, f in ipairs(NS.Text.casters) do if f.unitEv and f.unitEv.UNIT_SPELLCAST_SUCCEEDED then n = n + 1 end end return n end)()'), 0)
check('8 one who stands on you, one whose place the game hides, one it lets nobody see: the left', [fly(w, 'plates = { { 5, 9, lead = 3 } }'), fly(w, 'plates = { { 0, 200, lead = 3, hidden = true } }'), fly(w, 'plates = { { 0, 200, lead = 3, forbidden = true } }')], [left] * 3)
check('8 one right below you: not over your own bar, the left', fly(w, 'plates = { { 0, -300, lead = 3 } }'), left)
check('8 a heal keeps its side whoever is at you, a dodge too', (fly(w, 'plates = { { 0, 200, lead = 3 } }', 'HEAL', ('x', 5)), fly(w, 'plates = { { 0, 200, lead = 3 } }', 'DODGE', ())), ([(0, 160, 'LEFT')], left))
check('8 and none of it is a fault', w.ev('NS.Text.lastError'), None)


def boxes(got):
    out = []
    for x in got:
        said_ = re.sub(r'\|c.{8}|\|r', '', x[0])
        wide, high = len(said_) * (0.47 if re.search('[a-z]', said_) else 0.62) * x[2], x[2] * (WITH if x[7] == '' else 1)          # with its outline, when it is ours; measured with ElvUI's Expressway: words 0.42 to 0.45 of the height a letter
        x0 = x[4] - {'CENTER': wide / 2, 'RIGHT': wide, 'LEFT': 0}[x[3]]
        out.append((x0, x[5] - high / 2, x0 + wide, x[5] + high / 2, x[0]))
    return out


def over(got, slack=2):
    b = boxes(got)
    return [(p[4], q[4]) for i, p in enumerate(b) for q in b[i + 1:] if min(p[2], q[2]) - max(p[0], q[0]) > slack and min(p[3], q[3]) - max(p[1], q[1]) > slack]


worst, bars, flew = [], [], 0
for seed in range(6):
    rnd = random.Random(seed)
    w = on()
    ang = rnd.uniform(0, 6.28)
    import math  # noqa: E402
    for i in range(120):
        ang += rnd.uniform(-0.25, 0.25)
        w.run('plates = { { %f, %f, lead = 3 }, { %f, %f, lead = 3 }, { -200, 60, lead = 3 } } aim = %s combat = true' % (250 * math.cos(ang), 250 * math.sin(ang), 260 * math.sin(3 * ang), 260 * math.cos(3 * ang), rnd.choice(('nil', 1, 2, 3))))
        if rnd.random() < 0.3:
            w.fire('UNIT_SPELLCAST_SUCCEEDED', 'nameplate%d' % rnd.randint(1, 3))
        k = rnd.choice((('DAMAGE', (100 + i,)), ('SPELL_DAMAGE', (100 + i,)), ('SPELL_DAMAGE_CRIT', (1000 + i,)), ('SPELL_ABSORB', (12, 40)), ('HEAL', ('x', 100 + i)), ('HEAL_CRIT', ('x', 1000 + i)), ('DODGE', ()), ('SPELL_AURA_START', ('Renew',))))
        w.ev('hit')(k[0], *k[1])
        if 'HEAL' in k[0]:
            w.ev('tell')('HEAL', 'CRITICAL' if 'CRIT' in k[0] else '', 1, 2)
        for _ in range(3):
            w.advance(0.05)
            got = lines(w)
            worst += over(got)
            bars += [x for x in boxes(got) if x[1] < -75]
            flew += sum(x[3] == 'CENTER' for x in got)
check('8 three at you, turning around you, casting and changing places, six times 120 hits and heals: no number ever over another, none over your own bar', (worst[:3], bars[:3], flew > 500, w.ev('NS.Text.lastError')), ([], [], True, None))
w = on(); w.run('plates = {} for i = 1, 40 do plates[i] = { i, 300, lead = 3 } end'); w.run('asks = 0')
for i in range(50):
    w.ev('hit')('DAMAGE', i + 1); w.advance(0.02)
check('8 forty of them and fifty hits in a second: who is at you is asked five times a second, not at every hit', w.ev('asks') <= 6 * 40, True)

print('== 8b. what a second read found')
for first in ('number', 'school'):
    w = on(); both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4)
    w.advance(3)
    w.ev('tell')('WOUND', '', 0, 1) if first == 'number' else w.ev('hit')('SPELL_DAMAGE', 9)          # one message without its other half
    got = []
    for i in range(12):
        w.advance(0.2)
        one, two = (lambda: w.ev('hit')('SPELL_DAMAGE', 100 + i)), (lambda: w.ev('tell')('WOUND', '', 1, (2, 4, 8, 16, 32)[i % 5]))
        (one(), two()) if first == 'number' else (two(), one())
        got.append(lines(w)[-1][1])
    check('8b one message without its other half does not pass its colour on down the line, the %s first' % first, got, [('FFE680', 'F5232B', '8FD400', '00A2FF', '8B5CF6')[i % 5] for i in range(12)])
w = on(); w.fire('UNIT_ENTERED_VEHICLE', 'party1', True)
check('8b somebody else\'s vehicle is not yours', (w.ev('followed'), both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4)[1]), ('player', 'F5232B'))
w = on('function UnitHasVehicleUI() return true end ')
check('8b a loading screen in a vehicle: still the vehicle\'s', w.ev('followed'), 'vehicle')
w = on('badFont = "Fonts\\\\FRIZQT__.TTF" STANDARD_TEXT_FONT = "Fonts\\\\OTHER.TTF" ')
w.run('NS.Swing.Media = function() return { font = badFont } end')
w = on('badFont = "gone.ttf" local make0 = CreateFrame CreateFrame = function(...) if NS and NS.Swing and not NS.swapped then NS.swapped = true NS.Swing.Media = function() return { font = "gone.ttf" } end end return make0(...) end ')
check('8b a font whose file is gone: the game\'s own font, not silence', (hit(w, 'DAMAGE', 5), w.ev('NS.Text.lastError')), (('-5', SWING, 'left'), None))
w = on('breakMake = true local make0 = CreateFrame CreateFrame = function(k, n, ...) local f = make0(k, n, ...) if (select(1, ...)) == textFrame and textFrame and breakMake then f.SetSize = function() error("no") end end return f end ')
check('8b the lines cannot be made: ours is off and the game\'s own text stays', (bool(w.ev('NS.Text.on')), w.ev('CombatText.shown')), (False, True))
w.run('breakMake = false'); w.login(); w.advance(8)
check('8b ... and at the next loading screen they are made', (hit(w, 'DAMAGE', 5), w.ev('CombatText.shown')), (('-5', SWING, 'left'), False))
w = on()
for a in (('SPELL_AURA_END', 'Greater Blessing of Kings'), ('SPELL_AURA_END', 'Power Word: Fortitude'), ('HEAL_CRIT_ABSORB', 'x', 1234, 567), ('SPELL_AURA_END', 'Prayer of Shadow Protection'), ('SPELL_AURA_END', 'Inner Fire'), ('HEAL', 'x', 20), ('SPELL_AURA_END', 'Renew'), ('SPELL_AURA_END', 'Divine Spirit')):
    w.ev('hit')(*a)
check('8b long names that all end at once: none reaches into the second column', over(lines(w)), [])
w = on()
for _ in range(8):
    w.ev('hit')('SPELL_ABSORB', 12, 40)
check('8b eight hits a shield took part of, in one instant: none over another', over(lines(w)), [])
w = on(); both(w, 'HEAL', ('x', 50), 'HEAL', '', 32)
fades = w.ev("""(function() local out = {} for _, t in ipairs(movers) do if t.shown then for _, a in ipairs(t.group.parts) do if a.kind == "Alpha" then out[#out + 1] = (a.target and "a part" or "all of it") .. string.format(" %.1f", a.delay + a.d) end end end end return table.concat(out, ", ") end)()""")
check('8b a number and its outline fade together, as one', fades, 'all of it 1.9')
check('8b no frame of its own for any outline: it cannot move apart from its number', w.ev('(function() local n = 0 for _, s in ipairs(strings) do if s.parent.parent and s.parent.parent.parent == textFrame then n = n + 1 end end return n end)()'), 0)

w = s8(GAME + 'BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.textOff = true ')
w.advance(5)
before = w.ev('#strings'); shown = w.ev('CombatText.shown'); w.ev('NS.Text.Command')('on', w.ev('function() end'))
check('8b off at the login and on in a fight: the lines are there already, none is made then',
      (shown, w.ev('NS.Text.holder ~= nil'), w.ev('#strings') - before, hit(w, 'DAMAGE', 5)), (True, True, 0, ('-5', SWING, 'left')))

print('== 9. whatever fails, a plain number')
for name, setup in (('no nameplate calls at all', 'C_NamePlate = nil UnitThreatSituation = nil UnitIsUnit = nil'), ('a nameplate call that errors', 'C_NamePlate.GetNamePlateForUnit = function() error("no") end plates = { { 0, 200, lead = 3 } }'),
                    ('no message for schools on this client', 'local was = textFrame and 1 fire = (function(f) return function(e, ...) if e ~= "UNIT_COMBAT" then return f(e, ...) end end end)(fire)')):
    w = on(); w.run(setup)
    check('9 %s: the numbers all the same' % name, (both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 0)[0], hit(w, 'HEAL', 'x', 20)[0]), ('-31', '+20'))
for what, setup in (('our font files are not there', 'badFont = "BonhommeHUD" '), ('one of the three is not', 'badFont = "Edge.ttf" '), ('a client in a language these letters do not cover', 'GetLocale = function() return "koKR" end ')):
    w = on(setup)
    got = both(w, 'HEAL', ('x', 186), 'HEAL', '', 2)
    check('9 %s: the numbers with the game\'s own outline, and hits keep their school' % what, (got[:2], got[EDGE], got[7], got[9], both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 4)[1]), (('+186', HEAL), '', 'OUTLINE', True, 'F5232B'))
w = on(); w.run('breakEdge = true')
got = both(w, 'HEAL', ('x', 186), 'HEAL', '', 2)
check('9 the outline takes no colour on the way: the mint number all the same', got[:2], ('+186', HEAL))
w = on(); w.run('breakFont = true')
for i in range(80):
    w.ev('hit')('DAMAGE_CRIT', i + 1); w.advance(0.05)
w.run('breakFont = false'); w.advance(3)
for i in range(60):
    w.ev('hit')('DAMAGE_CRIT', i + 1); w.advance(0.3)
check('9 eighty lines that could not be written lose no line for later', len(lines(w)) >= 5, True)
w = on()
check('9 a number the game left out: nothing is written, nothing is a fault', ([hit(w, k) for k in ('DAMAGE', 'SPELL_DAMAGE_CRIT', 'HEAL', 'PERIODIC_HEAL', 'HEAL_ABSORB', 'ABSORB_ADDED', 'ENERGIZE', 'SPELL_AURA_START', 'SPELL_AURA_END', 'FACTION', 'HONOR_GAINED')], w.ev('NS.Text.lastError')), ([None] * 11, None))
check('9 a heal of nothing shows nothing', hit(w, 'HEAL', 'x', 0)[0], '')
w.advance(3)
for i in range(30):
    w.ev('hit')(('DAMAGE', 'SPELL_DAMAGE', 'HEAL')[i % 3], *((i + 1,) if i % 3 < 2 else ('x', i + 1))); w.ev('tell')('WOUND' if i % 3 < 2 else 'HEAL', '', 1, 32)
check('9 thirty in one instant: no fault, none over another', (w.ev('NS.Text.lastError'), over(lines(w))), (None, []))
w.login(); w.advance(8); w.login(); w.advance(8)
check('9 two more loading screens: still one line a hit, with its school', (both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 32)[:2], len(lines(w))), (('-31', '8B5CF6'), 1))
w.slash('text off'); w.advance(3); w.ev('tell')('WOUND', '', 1, 32); w.slash('text on'); w.ev('hit')('SPELL_DAMAGE', 31)
check('9 off and on again: silent while off, no old school after', (lines(w)[-1][:2], both(w, 'HEAL', ('x', 9), 'HEAL', '', 8)[EDGE]), (('-31', PLAIN), '8FD400'))
w = on('BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.news = "1.32.0" BonhommeHUDDB.textKinds = { auras = false } ')
check('9 what 1.32.0 saved is kept: a kind that was off stays off', (hit(w, 'SPELL_AURA_START', 'Renew'), hit(w, 'DAMAGE', 5)[0]), (None, '-5'))
w = on(); w.slash('text damage off'); w.advance(3); w.ev('hit')('SPELL_DAMAGE', 31); w.ev('tell')('WOUND', '', 1, 4); w.slash('text damage on'); w.ev('hit')('SPELL_DAMAGE', 32); w.ev('tell')('WOUND', '', 1, 32)
check('9 a kind that is off still takes its school with it', [x[:2] for x in lines(w)], [('-32', '8B5CF6')])
w = on(); both(w, 'SPELL_DAMAGE', (31,), 'WOUND', '', 32); both(w, 'HEAL', ('x', 9), 'HEAL', '', 2); hit(w, 'SPELL_DAMAGE', 5); w.clear(); w.slash('text')
check('9 /bhud text says how many got their school, so one look tells', (said(w, 'the school of 1 of 2 hits and 1 of 1 heals (holy 1, shadow 1)'), said(w, '0 hits flew toward')), (True, True))
w.clear(); w.ev('fire')('PLAYER_LOGOUT'); kept = w.ev('BonhommeHUDDB.textLast'); w.clear(); w.slash('text')
check('9 the count stays when you log out, and is told at the next login', ([str(kept[i]) for i in (1, 2)] == [w.ev('NS.Text.Tally')(), w.ev('NS.Text.Heard')()], said(w, 'the login before')), (True, True))
w = on('BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.textLast = { "A", "B" } '); w.ev('fire')('PLAYER_LOGOUT')
check('9 ... and a login without a fight does not wipe it', [w.ev('BonhommeHUDDB.textLast')[i] for i in (1, 2)], ['A', 'B'])
w = on(); w.clear(); w.slash('text')
check('9 ... nothing to tell of before the first', said(w, 'the login before'), False)
w = on(); w.clear(); w.slash('text test'); seen, long = set(), 0
for i in range(100):
    w.advance(0.1); seen |= {(x[1], x[EDGE], x[2] > 20) for x in lines(w)}; long = i / 10 if lines(w) else long
check('9 /bhud text test shows every school as a hit and heals of three', ({(c, half(c)) for m, c in SCHOOL.values() if m != 1} <= {x[:2] for x in seen}, {x[:2] for x in seen} >= {(HEAL, c) for c in ('FFE680', '8B5CF6', '8FD400')}, w.ev('NS.Text.lastError')), (True, True, None))
check('9 ... a swing beside an ability of a weapon, and a critical one of those, for as long as it says', (seen >= {(SWING, PHYS, False), (ABILITY, PHYS, False), (ABILITY, PHYS, True)}, said(w, 'for eight seconds'), 7.5 <= long <= 8.5), (True, True, True))

print('== 5. what it costs')
w = on()
check('5 nothing runs on every frame', w.ev('NS.Text.frame.scripts.OnUpdate'), None)
n = w.ev('#created')
for i in range(200):
    w.ev('hit')('DAMAGE', i + 1); w.advance(0.02)
check('5 two hundred hits make no new frame or line', w.ev('#created') - n, 0)
import time  # noqa: E402
w.run('plates = {} for i = 1, 40 do plates[i] = { i, 300, lead = 3 } end asks, setTexts, setFonts = 0, 0, 0 function burst() hit("SPELL_DAMAGE", 7) tell("WOUND", "", 7, 32) hit("HEAL", "x", 7) tell("HEAL", "", 7, 2) end')
t = time.perf_counter()
for i in range(80):
    w.ev('burst')(); w.advance(0.125)
ms = (time.perf_counter() - t) * 1000 / 160
check('5 ten seconds of sixteen lines a second, forty at you: at most 9 texts a line, 5 looks a second at who is at you, no fault',
      (w.ev('setTexts') / 160 <= 9, w.ev('asks') <= 55 * 40, w.ev('NS.Text.lastError')), (True, True, None))
check('5 and nowhere near a frame of time (the mock and all: %.2f ms a line)' % ms, ms < 3, True)
finish()
