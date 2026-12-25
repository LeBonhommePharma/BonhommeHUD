"""BonhommeHUD 1.33.1: softened corners on buff and debuff icons and their borders (Round.lua, /bhud corners).

The picture and its edge are rounded together.
  1. the picture that cuts them
  2. ElvUI's icons, on nameplates, unit frames and by the minimap: icon and border each cut to their own size, the cooldown's shade too
  3. ours: what is on you, what a friend is missing
  4. what it costs, off and on, and a client without the pieces
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import struct
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from aura_mock import AURAS  # noqa: E402
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8, said  # noqa: E402

GAME = AURAS + r'''
PersonalResourceDisplayFrame.GetWidth = function() return 200 end
PixelUtil = { GetPixelToUIUnitFactor = function() return 2 / 3 end }          -- LP's 4K screen: a unit is a pixel and a half
-- textures and masks that remember who cut whom
masks, cuts = 0, 0
local was = NewObject
function NewObject(kind, ...)
  local o = was(kind, ...)
  if kind == "Texture" or kind == "Mask" then
    o.cut = {}
    function o:SetTexture(f, a, b) self.file, self.wrap = f, { a, b } return not (noArt and tostring(f):find("Round")) end
    function o:SetColorTexture(r, g, b, a) self.file = "color" end
    function o:SetAlpha(a) self.alpha = a end
    function o:AddMaskTexture(m) if m.kind ~= "Mask" then error("not a mask") end if m.parent ~= self.parent then error("a mask of another frame") end cuts = cuts + 1 self.cut[#self.cut + 1] = m end
    function o:SetAllPoints(f) self.points = { { "ALL", f or self.parent } } end
    function o:SetPoint(at, ...) for i, p in ipairs(self.points) do if p[1] == at then self.points[i] = { at, ... } return end end self.points[#self.points + 1] = { at, ... } end          -- the same corner again takes its place
  end
  if kind ~= "Texture" and kind ~= "Mask" then function o:CreateMaskTexture() if noMasks then error("no masks") end masks = masks + 1 return NewObject("Mask", nil, self) end end
  return o
end
-- ElvUI's icon, as its Containers.lua makes it (15.x): three flat squares behind a picture, a cooldown over it
local E = ElvUI[1]
function E:Auras_CreateButton(button)
  for _, k in ipairs({ "dispelBorder", "border", "backdrop" }) do local t = button:CreateTexture(nil, "BACKGROUND") t:SetTexture("blank") t:SetAllPoints() button[k] = t end
  local icon = button:CreateTexture(nil, "ARTWORK") icon.points = { { "TOPLEFT", button, "TOPLEFT", 1, -1 }, { "BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1 } } button.texture = icon
  local light = button:CreateTexture(nil, "HIGHLIGHT") light:SetColorTexture(1, 1, 1) light:SetAllPoints(icon) button.highlight = light
  local cd = CreateFrame("Cooldown", nil, button) button.cooldown = cd
  function cd:SetSwipeTexture(f, r, g, b, a) swipes = (swipes or 0) + 1 self.swipe = { f, r, g, b, a } end
end
function icon(container) local b = CreateFrame("Button") b.container = container or { isNameplate = true } E:Auras_CreateButton(b) b.cooldown:SetSwipeTexture("blank", 0, 0, 0, 0.6) return b end
-- what a texture is cut by: the place and size of its mask
function cutBy(t) if #t.cut ~= 1 then return #t.cut .. " masks" end local m = t.cut[1] return m.file:match("[^\\]+$") .. " over " .. (m.points[1][1] == "ALL" and (m.points[1][2] == t and "itself" or m.points[1][2] == t.parent and "all of it" or "something else") or "?") .. ", " .. tostring(m.wrap[1]) end
'''
CLAMP = 'CLAMPTOBLACKADDITIVE'


def on(extra='', clazz='PRIEST'):
    w = s8(GAME + 'units.player.class = "%s" ' % clazz + extra)
    w.advance(3)
    return w


print('== 1. the picture that cuts them')
root = os.path.dirname(HERE)
b = open(os.path.join(root, 'addons', 'BonhommeHUD', 'art', 'Round.tga'), 'rb').read()
wide, high, bits = struct.unpack('<HHB', b[12:17])
a = lambda x, y: b[18 + 4 * (y * wide + x) + 3]                    # noqa: E731
check('1 an uncompressed picture of 64 by 64, which every client reads', (b[2], wide, high, bits, len(b)), (2, 64, 64, 32, 18 + 4 * 64 * 64))
check('1 the same on all four corners, whole in the middle and along each side', (all(a(x, y) == a(63 - x, y) == a(x, 63 - y) == a(y, x) for x in range(64) for y in range(64)), a(32, 32), a(32, 0), a(0, 32), a(0, 0)), (True, 255, 255, 255, 0))
row = [a(x, 1) for x in range(16)]
check('1 the curve is soft: it fades in, never back', (row == sorted(row), any(0 < v < 255 for v in row)), (True, True))
check('1 a fifth of the side, softened and not round', (a(12, 0) >= 250, a(3, 3) < 60, a(5, 5)), (True, True, 255))
check('1 it is what tools/round_art.py makes', subprocess.run([sys.executable, '-B', os.path.join(root, 'tools', 'round_art.py'), '--check'], capture_output=True).returncode, 0)

print("== 2. ElvUI's icons")
w = on()
for name, c in (('a nameplate', '{ isNameplate = true }'), ('a party or unit frame', '{ isUnitframe = true }'), ('by the minimap', '{ isTopAura = true }')):
    w.run('I = icon(%s)' % c)
    check('2 on %s: the picture is cut to its own size, its border to the whole icon' % name, [w.ev('cutBy(I.%s)' % k) for k in ('texture', 'border', 'dispelBorder')], ['Round.tga over itself, ' + CLAMP] + ['Round.tga over all of it, ' + CLAMP] * 2)
two = w.ev('NS.Round.Edge(I)')
check('2 their line is as wide as every other one on the screen: two of its own pixels, where ElvUI leaves one unit', (round(two, 3) != 1, [round(abs(w.ev('I.texture.points[%d][%d]' % (i, j))) / two, 3) for i in (1, 2) for j in (4, 5)], w.ev('#I.texture.points')), (True, [1, 1, 1, 1], 2))
check('2 the light under your mouse has the picture\'s corners', w.ev('I.highlight.cut[1] ~= nil and I.highlight.cut[1] == I.texture.cut[1]'), True)
check('2 the black square under the border would show at the corners: gone', w.ev('I.backdrop.alpha'), 0)
check('2 the shade of the time that runs over it has the same corners, and the colour ElvUI gave it', [w.ev('I.cooldown.swipe[%d]' % i) for i in (2, 3, 4, 5)] + [str(w.ev('I.cooldown.swipe[1]')).split('\\')[-1]], [0, 0, 0, 0.6, 'Round.tga'])
w.run('I.cooldown:SetSwipeTexture("blank", 1, 0, 0, 0.3)')
check('2 ... also after ElvUI writes it again', (str(w.ev('I.cooldown.swipe[1]')).split('\\')[-1], w.ev('I.cooldown.swipe[2]')), ('Round.tga', 1))
w.run('I = icon({ isAuraBar = true })')
check('2 a bar with a name and a time is no icon: left alone', [w.ev('#I.%s.cut' % k) for k in ('texture', 'border', 'dispelBorder')] + [w.ev('I.texture.points[1][4]')], [0, 0, 0, 1])

print('== 2a. how many there are of it, and its time')
# ElvUI's texts on an icon (Containers.lua:218, Cooldowns.lua:55): by the minimap the time hangs under the lower edge and the number stands in the lower right corner, so 15 charges
# ran into the 6m under them (his screenshot of 1.36.0, 23 Dec)
TEXTS = r"""
do local E = ElvUI[1] TIME = { position = "BOTTOM", offsetX = 0, offsetY = -3 }
  function E:CooldownData(cd) if cd and cd.known then return TIME, OWNTIME, cd end end
  function E:Auras_UpdateText(container, button) local c = button.textFrame.count c.points = {} c:SetPoint(container.countPosition or "CENTER", container.countXOffset or 0, container.countYOffset or 0) end
end
function counted(container) local b = icon(container) b.cooldown.known = true b.textFrame = { count = CreateFrame("Frame"):CreateFontString() } ElvUI[1]:Auras_UpdateText(container, b) return b end
"""
w = s8(GAME + TEXTS); w.advance(3)
at = lambda c: (w.run('I = counted(%s)' % c), w.ev('table.concat({ tostring(I.textFrame.count.points[1][1]), tostring(I.textFrame.count.points[1][2]), tostring(I.textFrame.count.points[1][3]) }, " ")'), w.ev('#I.textFrame.count.points'))[1:]          # noqa: E731
TOP = '{ isTopAura = true, countPosition = "%s", countXOffset = 2, countYOffset = -4 }'
check('2a the number goes to the corner above it, as on your own effects, as far from the edge as ElvUI has it', (at(TOP % 'BOTTOMRIGHT'), at(TOP % 'BOTTOMLEFT'), at(TOP % 'BOTTOM')), (('TOPRIGHT 2 4', 1), ('TOPLEFT 2 4', 1), ('TOP 2 4', 1)))
check('2a one that you set elsewhere stays', (at(TOP % 'TOPLEFT'), at(TOP % 'CENTER')), (('TOPLEFT 2 -4', 1), ('CENTER 2 -4', 1)))
w.run('TIME.position = "CENTER"')
check('2a and where the time stands in the middle, there is room below', at(TOP % 'BOTTOMRIGHT'), ('BOTTOMRIGHT 2 -4', 1))
w.run('OWNTIME = { position = "BOTTOMLEFT" }')
check('2a an icon whose time has a place of its own: that one counts', at(TOP % 'BOTTOMRIGHT'), ('TOPRIGHT 2 4', 1))
w.run('TIME.position = "BOTTOM" OWNTIME = nil')
check('2a a bar with a name and a time is left alone', at('{ isAuraBar = true, countPosition = "BOTTOMRIGHT" }'), ('BOTTOMRIGHT 0 0', 1))
w.slash('corners off')
check("2a corners off: ElvUI's own", (at(TOP % 'BOTTOMRIGHT'), w.ev('NS.Round.lastError and NS.Round.lastError.text')), (('BOTTOMRIGHT 2 -4', 1), None))

print("== 2b. the colour of a debuff's edge")
# ElvUI's list, filled at a login by UpdateDispelColors from what is saved (API.lua:761, 1.60.1), the stock colours in ElvUI[4]
COLOURS = r'''
do
  local E = ElvUI[1]
  local stock = { None = { .9, .2, .2 }, Magic = { .2, .6, 1 }, Curse = { .6, 0, 1 }, Disease = { .6, .4, 0 }, Poison = { 0, .6, 0 }, Bleed = { 1, .2, .6 } }
  local function copy() local o = {} for k, c in pairs(stock) do o[k] = { r = c[1], g = c[2], b = c[3], a = 1 } end return o end
  ElvUI[4] = { general = { debuffColors = copy() } }
  E.db.general = E.db.general or {} E.db.general.debuffColors = copy()
  E.AuraDispel = { customDispelColorMap = {} } SHARED = copy()
  function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
  function E:UpdateDispelColors() for k, c in pairs(E.db.general.debuffColors) do local o = SHARED[k] o.r, o.g, o.b = c.r, c.g, c.b E.AuraDispel.customDispelColorMap[k] = o end end
end
function hex(c) return ("%02X%02X%02X"):format(c.r * 255 + .5, c.g * 255 + .5, c.b * 255 + .5) end
function list() local m, o = ElvUI[1].AuraDispel.customDispelColorMap, {} for i, k in ipairs({ "None", "Magic", "Curse", "Disease", "Poison", "Bleed" }) do o[i] = hex(m[k]) end return table.concat(o, " ") end
'''
w = s8(GAME + COLOURS); w.run('ElvUI[1]:UpdateDispelColors()')
check("2b ElvUI's debuffs have the edge ours have: light without a kind, where ElvUI has red, and one blue, violet, tangerine and mint for the kinds", w.ev('list()'), 'DCDCE4 3380FF 8B5CF6 FF9300 45E0A8 FF3399')
check('2b ... red is left to low health', [k for k in ('None', 'Magic', 'Curse', 'Disease', 'Poison') if w.ev('ElvUI[1].AuraDispel.customDispelColorMap.%s.r' % k) > .8 and w.ev('ElvUI[1].AuraDispel.customDispelColorMap.%s.g' % k) < .4], [])
check('2b ... what ElvUI saves, and the colours the rest of it shares, are as they were', (w.ev('hex(ElvUI[1].db.general.debuffColors.None)'), w.ev('hex(SHARED.None)')), ('E63333', 'E63333'))
w.run('ElvUI[1].db.general.debuffColors.Magic = { r = 1, g = 1, b = 0, a = 1 } ElvUI[1]:UpdateDispelColors()')
check('2b a colour you chose there yourself stays', w.ev('list()').split()[:2], ['DCDCE4', 'FFFF00'])
w.slash('corners off'); w.run('ElvUI[1].db.general.debuffColors.Magic = { r = .2, g = .6, b = 1, a = 1 } ElvUI[1]:UpdateDispelColors()')
check("2b corners off, and a login: ElvUI's own", w.ev('list()'), 'E63333 3399FF 9900FF 996600 009900 FF3399')
check('2b no fault', w.ev('NS.Round.lastError and NS.Round.lastError.text'), None)
w = s8(GAME + COLOURS + 'ElvUI[4] = nil'); w.run('ElvUI[1]:UpdateDispelColors()')
check('2b an ElvUI that tells no stock colours: nothing done', (w.ev('hex(ElvUI[1].AuraDispel.customDispelColorMap.None)'), w.ev('NS.Round.lastError == nil')), ('E63333', True))

print('== 3. ours')
w.run('B = CreateFrame("Button") function B:SetIcon(t) self.icon = t end function B:SetDurationText() end function B:SetApplicationCount() end function B:AddDispelTypeTexture(t) self.kind = t end NS.Effects.Dress(B, 26, true)')
check('3 what is on you: picture and border cut, each to its own size', (w.ev('cutBy(B.icon)'), w.ev('cutBy(B.kind)')), ('Round.tga over itself, ' + CLAMP, 'Round.tga over all of it, ' + CLAMP))

print('== 4. what it costs, and what can fail')
n = (w.ev('masks'), w.ev('cuts')); w.run('I = icon()')
check('4 two masks an icon, four cuts', (w.ev('masks') - n[0], w.ev('cuts') - n[1]), (2, 4))
check('4 nothing on every frame', w.ev('NS.Round.frame == nil'), True)
n = w.ev('masks')
w.advance(30)
check('4 nothing after an icon is made', w.ev('masks') - n, 0)
t = time.perf_counter()
for _ in range(400):
    w.ev('icon')()
with_ = time.perf_counter() - t
w.slash('corners off')
check('4 off: said in one line, and that a /reload shows it', (said(w, 'corners'), said(w, '/reload')), (True, True))
n = w.ev('masks'); t = time.perf_counter()
for _ in range(400):
    w.ev('icon')()
without = time.perf_counter() - t
check('4 off: the icons made after it are square', w.ev('masks') - n, 0)
print('     making an icon in the mock: %.3f ms with the corners, %.3f ms without' % (with_ * 1000 / 400, without * 1000 / 400))
w.slash('corners on'); w.run('I = icon()')
check('4 on again', w.ev('masks') - n, 2)
w.clear(); w.slash('corners')
check('4 /bhud corners says it is on and how to stop it', (said(w, '/bhud corners off'), said(w, 'corners')), (True, True))
w.clear(); w.slash('corners x')
check('4 a word it does not know: the usage line', said(w, 'usage: /bhud corners'), True)
for name, setup in (('a client without masks', 'noMasks = true '), ('the picture is not there yet (the game was not started again)', 'noArt = true ')):
    w = on(setup); w.run('I = icon()')
    check('4 %s: square icons, no fault, none half cut' % name, ([w.ev('#I.%s.cut' % k) for k in ('texture', 'border', 'dispelBorder')], w.ev('I.backdrop.alpha'), w.ev('I.cooldown.swipe[1]')), ([0, 0, 0], 1, 'blank'))
w = s8('ElvUI = nil ' if False else GAME + 'ElvUI[1].Auras_CreateButton = nil '); w.advance(3)
check('4 an ElvUI that makes its icons another way: nothing done, no fault', (w.ev('NS.Round.lastError'), w.ev('NS.Round.elvui')), (None, False))
finish()
