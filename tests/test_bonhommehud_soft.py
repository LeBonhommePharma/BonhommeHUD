"""BonhommeHUD 1.34.0: the rest of the screen in the shape Round.lua gave the buffs (Soft.lua, /bhud corners).

ElvUI's own pieces too, not this add-on's alone, so that the screen reads as one.
  1. the pictures that cut
  2. action buttons, the middle bar's panel, the game's cooldown rows
  3. unit frames: one piece whatever it is made of; cast bars, experience bars, nameplates
  4. your own bar and the swing bars
  5. ElvUI dresses a frame again, a size changes, a group comes later
  6. off and on while playing, what it costs, a client without the pieces
  7. nothing of it is written to ElvUI's saved settings
The stand-in is as strict as the client where that matters: a picture takes three masks, a mask is added once, a shade needs its four
colours, and a colour's alpha is the picture's own. Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8, said  # noqa: E402

GAME = r'''
PersonalResourceDisplayFrame.GetWidth = function() return 200 end
masks, adds = 0, 0
local was = NewObject
local TEX = { Texture = true, Mask = true }
function NewObject(kind, name, parent)
  local o = was(kind, name, parent)
  o.regions, o.children = {}, {}
  if parent and parent.regions then local list = (TEX[kind] or kind == "FontString") and parent.regions or parent.children list[#list + 1] = o end
  function o:IsObjectType(t) return t == kind or t == "MaskTexture" and kind == "Mask" or t == "Texture" and kind == "Mask" or t == "Frame" and not TEX[kind] end
  if TEX[kind] then
    o.cut = {}
    function o:SetTexture(f, a, b) self.file, self.wrap = f, a return not (noArt and tostring(f):find(noArt)) end
    function o:SetColorTexture(...) self.file, self.fill = "color", { ... } end
    function o:SetVertexColor(r, g, b, a) if type(r) ~= "number" then error("SetVertexColor") end self.color = { r, g, b } self.alpha = a or 1 end
    function o:GetVertexColor() local c = self.color or { 1, 1, 1 } return c[1], c[2], c[3], self.alpha end
    function o:SetAllPoints(f) self.points = { { "ALL", f or self.parent } } self.all = f or self.parent end
    function o:GetPoint(i) local p = self.points[i or 1] if p then return p[1], p[2], p[3], p[4], p[5] end end
    function o:GetWidth() local a = self.all if a then return a:GetWidth() end return self.w end
    function o:GetHeight() local a = self.all if a then return a:GetHeight() end return self.h end
    function o:HookScript(k, f) if k ~= "OnShow" and k ~= "OnHide" then error("a picture has no " .. k, 2) end self.scripts = self.scripts or {} self.scripts[k] = f end
    o.GetRegions, o.GetChildren = false, false
    function o:GetNumMaskTextures() return #self.cut end
    function o:SetAtlas(a) self.file, self.atlas, self.slice = a, a, 8 end
    function o:GetAtlas() return self.atlas end
    function o:GetTextureSliceMargins() local m = self.slice or 0 return m, 0, m, 0 end
    if not noClear then function o:ClearTextureSlice() self.slice = nil end end
    function o:AddMaskTexture(m)
      if m.kind ~= "Mask" then error("not a mask", 2) end
      if #self.cut >= 3 then error("a picture takes three masks", 2) end
      for _, x in ipairs(self.cut) do if x == m then error("this mask twice", 2) end end
      adds = adds + 1 self.cut[#self.cut + 1] = m
    end
    function o:RemoveMaskTexture(m) for i, x in ipairs(self.cut) do if x == m then table.remove(self.cut, i) return end end error("not one of its masks", 2) end
  else
    function o:CreateMaskTexture() if noMasks then error("no masks") end masks = masks + 1 return NewObject("Mask", nil, self) end
    function o:CreateTexture(_, layer, _, sub) local t = NewObject("Texture", nil, self) t.layer, t.sub = layer, sub return t end
    function o:GetRegions() return unpack(self.regions) end
    function o:GetChildren() return unpack(self.children) end
    function o:HookScript(k, f) local old = self.scripts[k] self.scripts[k] = function(...) if old then old(...) end f(...) end end
    function o:Size(w, h) self.w, self.h = w, h if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, h) end end
    function o:GetRect() if self.x then return self.x, self.y, self.w, self.h end end
  end
  if kind == "StatusBar" then o.tex = NewObject("Texture", nil, o) function o:GetStatusBarTexture() return self.tex end function o:SetStatusBarTexture(f) self.tex.file = f end end
  if kind == "Cooldown" then function o:SetSwipeTexture(...) if select("#", ...) ~= 5 then error("SetSwipeTexture: four colours", 2) end for i = 2, 5 do if type((select(i, ...))) ~= "number" then error("SetSwipeTexture: a colour", 2) end end
    self.swipe = { ... } end end
  return o
end
-- the game's backdrop: nine pictures, made once, coloured again and again (Backdrop.lua, NineSlice.lua, 1.60.1.71619)
local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
function Template(f, kind, r, g, b)
  if not f.template then
    for _, k in ipairs(NINE) do f[k] = f:CreateTexture() end
    f.Center = f:CreateTexture() f.Center.all = f
    function f:SetBackdrop() self:SetBackdropColor(1, 1, 1, 1) self:SetBackdropBorderColor(1, 1, 1, 1) end
    function f:SetBackdropColor(r, g, b, a) self.Center:SetVertexColor(r, g, b, a or 1) end
    function f:SetBackdropBorderColor(r, g, b, a) for _, k in ipairs(NINE) do self[k]:SetVertexColor(r, g, b, a or 1) end end
    function f:GetBackdropColor() return self.Center:GetVertexColor() end
    function f:GetBackdropBorderColor() return self.TopEdge:GetVertexColor() end
  end
  f.template = kind or "Default"
  f:SetBackdrop()
  f:SetBackdropColor(0, 0, 0, kind == "Transparent" and 0.54 or 1)
  f:SetBackdropBorderColor(r or 0, g or 0, b or 0)
  return f
end
function Backed(bar, kind, o) local b = NewObject("Frame", nil, bar) o = o or 1 b.w, b.h = bar.w + 2 * o, bar.h + 2 * o b.x, b.y = bar.x and bar.x - o, bar.y and bar.y - o bar.backdrop = Template(b, kind) return bar end
function Status(parent, w, h, x, y, kind) local b = NewObject("StatusBar", nil, parent) b.w, b.h, b.x, b.y = w, h, x, y return Backed(b, kind) end

---- ElvUI ----
local E = ElvUI[1]
E.media = { blankTex = "blank", bordercolor = { 0, 0, 0 }, unitframeBorderColor = { 0, 0, 0 } }
E.mult = 2 / 3
local colors = { swipe = { r = 0, g = 0, b = 0, a = 0.6 }, swipeCharge = { r = 0, g = 0, b = 0, a = 0.5 }, swipeLOC = { r = 0.3, g = 0, b = 0, a = 0.7 } }
function E:CooldownData(cd) if cd and cd.known then return { colors = colors }, nil, cd end end
local AB = { handledbuttons = {}, handledBars = {} } E.ActionBars = AB
function AB:StyleButton(b) Template(b, "Transparent") if not b.hover then for _, k in ipairs({ "hover", "pushed", "checked", "Flash" }) do b[k] = b:CreateTexture() end end AB.handledbuttons[b] = true end
function ActionButton(size, masque)
  local b = NewObject("CheckButton") b.w, b.h = size, size b.useMasque = masque
  b.icon = b:CreateTexture() b.cooldown = CreateFrame("Cooldown", nil, b) b.cooldown.known = true b.cooldown:SetSwipeTexture("blank", 0, 0, 0, 0.6)
  AB:StyleButton(b) return b
end
middle = NewObject("Frame") middle.w, middle.h = 291, 98 middle.backdrop = Template(NewObject("Frame", nil, middle), "Transparent") middle.backdrop.w, middle.backdrop.h = 291, 98 AB.handledBars.bar1 = middle
bare = NewObject("Frame") bare.backdrop = Template(NewObject("Frame", nil, bare), "Transparent") bare.backdrop.w, bare.backdrop.h = 0, 0 AB.handledBars.bar2 = bare
B1, B2, Masqued = ActionButton(45), ActionButton(24), ActionButton(45, {})
local DB = { StatusBars = {} } E.DataBars = DB function DB:UpdateAll() end
local holder = Template(NewObject("Frame"), "Default") holder.w, holder.h = 640, 14
XP = NewObject("StatusBar", nil, holder) XP.w, XP.h, XP.holder = 638.7, 12.7, holder DB.StatusBars.Experience = XP
for _, k in ipairs({ "Rested", "Quest" }) do XP[k] = NewObject("StatusBar", nil, holder) XP[k].w, XP[k].h = 638.7, 12.7 end          -- beside it in the holder, not in it (Experience.lua:296, 305)
function DB:RegisterCustomQuestXPWatcher(name, f) self.watch = self.watch or {} self.watch[name] = f end          -- Experience.lua:190, called each time ElvUI has counted your quests
-- what Polestar lays over that bar once a quest is ready to hand in (QoL/QuestXP.lua:92 to 131): a pale box, and "+1 level" above it, where the reputation bar is
function Pole() local f = NewObject("Frame", nil, holder) f.Tint = f:CreateTexture() f.Tint.alpha = 0.5 local l = f:CreateFontString() f.LevelLabel = l function l:SetTextColor(...) self.ink = { ... } end function l:GetTextColor() return unpack(self.ink) end l:SetTextColor(91 / 255, 149 / 255, 80 / 255, 1) f.LevelLabel:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 2)
  -- the box as Polestar draws it (QuestXP.lua:39 to 78): two units inside the bar on every side, one unit short, and cut by a picture of the game's
  f.w, f.h, f.all = XP.w, XP.h, XP f.Tint:AddMaskTexture(f:CreateMaskTexture())
  function f.Tint:SetSize(w, h) self.w, self.h = w, h end function f.Tint:SetWidth(w) self.w = w end function f.Tint:SetHeight(h) self.h = h end function f.Tint:GetSize() return self.w, self.h end
  function f:Draw(from, to) local a, b, h = math.max(from * self.w, 2), math.min(to * self.w, self.w - 2), self.h self.Tint:ClearAllPoints() self.Tint:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", a, 1.5) self.Tint:SetSize(b - a - 1, h - 4) end
  f:Draw(0.5, 0.75) return f end
function tint(f) local t = f.Tint return ("%.1f to %.1f, %.1f high from %.1f"):format(t.points[1][4], t.points[1][4] + t.w, t.h, t.points[1][5]) end
function counted(shown) XP.Quest.shown = shown for _, f in pairs(DB.watch or {}) do f(100) end end
local vh = Template(NewObject("Frame"), "Default") vh.w, vh.h = 10, 138
-- the nineteen lines that part a bar in twenty (DataBars.lua:63 to 95): two units shorter than the bar is set to, and black
function DB:UpdateBarBubbles(bar) if not bar.bubbles then return end local up = bar.upright local long = (up and bar.db.height or bar.db.width) * 0.05
  for i, b in ipairs(bar.bubbles) do b.points = {} b.w, b.h = up and bar.db.width - 2 or 1, up and 1 or bar.db.height - 2 if up then b:SetPoint("TOP", bar, "BOTTOM", 0, long * i) else b:SetPoint("RIGHT", bar, "LEFT", long * i, 0) end end end
function Lines(bar, w, h, up) bar.db, bar.upright, bar.bubbles = { width = w, height = h }, up, {} for i = 1, 19 do bar.bubbles[i] = bar:CreateTexture(nil, "OVERLAY") bar.bubbles[i]:SetColorTexture(0, 0, 0) end DB:UpdateBarBubbles(bar) end
function DB:UpdateAll() for _, bar in pairs(self.StatusBars) do self:UpdateBarBubbles(bar) end end
function line(b) local o = {} for i, p in ipairs(b.points) do o[i] = ("%s %s %g %g"):format(p[1], p[3], p[4], p[5]) end return table.concat(o, ", ") end
Rep = NewObject("StatusBar", nil, vh) Rep.w, Rep.h, Rep.holder = 8.7, 136.7, vh DB.StatusBars.Reputation = Rep
Lines(XP, 640, 14) Lines(Rep, 10, 138, true)
-- the button that takes you off a flight or a vehicle, as ElvUI dresses it (ActionBars.lua:586): a frame of its own behind it, one unit wider, and three pictures
function Leaver(bare) local b = NewObject("Button") b.w, b.h = 26, 26 for _, k in ipairs({ "normal", "pushed", "hover" }) do b[k] = b:CreateTexture() end
  function b:GetNormalTexture() return self.normal end function b:GetPushedTexture() return self.pushed end if not bare then Backed(b) end return b end
MainMenuBarVehicleLeaveButton = Leaver()
local cbs = {}
ElvUF = { objects = {}, RegisterInitCallback = function(_, f) cbs[#cbs + 1] = f end }
function Make(f) ElvUF.objects[#ElvUF.objects + 1] = f for _, cb in ipairs(cbs) do cb(f) end return f end
function Cast(parent, w, h) local c = Status(parent, w, h) local b = NewObject("Frame", nil, c) b.w, b.h = h + 2, h + 2 Template(b) local i = b:CreateTexture() i.bg = b return c, b, i end
-- a unit frame as LP's is made: health over power over a strip, the edges one unit wide and shared
function UnitFrame2(strip)
  local f = NewObject("Button")
  f.Health = Status(f, 237, 40, 1, 27) f.Health.bg = f.Health:CreateTexture() f.Health.bg.all = f.Health
  f.Health.ClipFrame = NewObject("Frame", nil, f.Health) f.Health.ClipFrame.Heal = NewObject("StatusBar", nil, f.Health.ClipFrame)
  f.Power = Status(f, 237, 10, 1, 16)
  local s = NewObject("Frame", nil, f) s.w, s.h, s.x, s.y, s.shown = 237, 14, 1, 1, strip or false f.InfoPanel = Backed(s)
  local c, b, i = Cast(f, 220, 14) f.Castbar = c c.ButtonIcon = i
  return f
end
function Nameplate() local f = NewObject("Button") f.isNameplate = true f.Health = Status(f, 170, 20, nil, nil, "Transparent") local c, b, i = Cast(f, 170, 10) f.Castbar, c.Button, c.Icon = c, b, i
  f.Power = Status(f, 150, 8, nil, nil, "Transparent")
  local e = NewObject("Frame", nil, f) f.Portrait = e:CreateTexture() f.Portrait.w, f.Portrait.h, f.Portrait.element = 28, 28, e          -- a picture, which has no OnSizeChanged
  local d = NewObject("Frame", nil, e) d.w, d.h = 30, 30 f.Portrait.backdrop = Template(d, "Default") return f end
E.UnitFrames = E.UnitFrames or {}

---- the game's cooldown rows ----
function Item(size) local it = NewObject("Frame") it.w, it.h = size, size it.Icon = it:CreateTexture() it.Icon.all = it Backed(it.Icon) it.Icon.backdrop.parent = it it.Icon.w, it.Icon.h = size, size
  local m = it:CreateMaskTexture() it.Icon:AddMaskTexture(m) it.Cooldown = CreateFrame("Cooldown", nil, it) it.Cooldown.known = true it.Cooldown:SetSwipeTexture("blank", 0, 0, 0, 0.6) function it.Cooldown:SetAllPoints(f) self.points = { { "ALL", f } } end return it end
-- the same item where ElvUI's skin for these rows is off, as it is until a character switches it on (Settings/Private.lua, cooldownManager): the game's own shadow
-- over the icon and nine units past it, its own shade in its own colours, and no border of ElvUI's (CooldownViewer.xml:22, 1.60.1.71619)
function Plain(size) local it = Item(size) it.Icon.backdrop = nil it.Over = it:CreateTexture(nil, "OVERLAY") it.Over:SetAtlas("UI-HUD-CoolDownManager-IconOverlay")
  it.Cooldown.known = false it.Cooldown.swipe = { GAMES, 1, 1, 1, 1 } it.cooldownSwipeColor = { r = 1, g = 0.95, b = 0.57, a = 0.7 } return it end
GAMES = "Interface\\HUD\\UI-HUD-CoolDownManager-Icon-Swipe"
function Viewer(name, n)
  local v = NewObject("Frame", name) _G[name] = v v.items = {} for i = 1, n do v.items[i] = Item(50) end
  v.itemFramePool = { EnumerateActive = function() return pairs(setmetatable({}, nil)) end }
  v.itemFramePool.EnumerateActive = function() local t = {} for _, it in ipairs(v.items) do t[it] = true end return pairs(t) end
  v.iconPadding, v.iconScale = 2, 1          -- as on LP's screen
  function v:GetAdditionalPaddingOffset() return -4 end
  function v:OnAcquireItemFrame(it) end
  return v
end
-- the damage meter, as ElvUI dresses it (Skins/DamageMeter.lua): the head of each window is one flat see-through picture without a border
function Meter(plain) local m = NewObject("Frame") m.w, m.h, m.IsSkinned = 401, 220, not plain m.Header = m:CreateTexture(nil, "BACKGROUND") m.Header.w, m.Header.h = 383, 30 m.Header:SetVertexColor(0.06, 0.06, 0.06, 0.8) return m end
meters = { Meter(), Meter(true) }
function DamageMeter:ForEachSessionWindow(f) for _, m in ipairs(meters) do f(m) end end
function DamageMeter:SetupSessionWindow() end
Viewer("EssentialCooldownViewer", 3) Viewer("UtilityCooldownViewer", 2) Viewer("BuffIconCooldownViewer", 0)

---- what a check asks ----
function by(t) local o = {} for i, m in ipairs(t.cut) do o[i] = tostring(m.file):match("([^\\]+)%.tga$") or "theirs" end return table.concat(o, " ") end
function torn(t) return t.slice ~= nil and #t.cut > 0 end          -- each slice is cut by itself: the bar of LP's 07:14 screenshot, 23 Dec
function hidden(f) for _, k in ipairs(NINE) do if f[k].alpha ~= 0 then return false end end return true end
function square(f) for _, k in ipairs(NINE) do if f[k].alpha ~= 1 then return false end end return true end
function edge(f) for _, t in ipairs(f.regions) do if t.kind == "Texture" and t.fill and t.color and (t.sub == -8 or t.sub == 1) then return t end end end
function around(f, n) for _, t in ipairs(f.regions) do if t.kind == "Texture" and t.layer == "BORDER" and t.fill then n = n - 1 if n == 0 then return t end end end end
function ink(t) return t.color[1] == 8 / 255 and t.color[2] == 9 / 255 and t.color[3] == 26 / 255 end
function wide(t, i) return math.floor((t.cut[i] and t.cut[i].w or 0) * 100 + 0.5) / 100 end
function high(t, i) return math.floor((t.cut[i].h or 0) * 100 + 0.5) / 100 end
'''


def on(extra='', after=''):
    w = s8(GAME + extra)
    w.run(after)
    w.advance(8)
    return w


def ok(w):
    return w.ev('NS.Soft.lastError and (NS.Soft.lastError.where .. ": " .. NS.Soft.lastError.text)')


print('== 1. the pictures that cut')
root = os.path.dirname(HERE)
art = {}
for name in 'EndL EndR EndT EndB SideL SideR CutTL CutTR CutBL CutBR Hole HoleL HoleR'.split():
    b = open(os.path.join(root, 'addons', 'BonhommeHUD', 'art', name + '.tga'), 'rb').read()
    wide, high = struct.unpack('<HH', b[12:16])
    art[name] = (wide, high, [[b[18 + 4 * (y * wide + x) + 3] for x in range(wide)] for y in range(high)])
    check('1 %s: uncompressed, 32 bits, sides a power of two' % name, (b[2], b[16], len(b) == 18 + 4 * wide * high, wide & (wide - 1), high & (high - 1)), (2, 32, True, 0, 0))
white = lambda line: min(line) >= 250                                # noqa: E731
col = lambda n, x: [r[x] for r in art[n][2]]                          # noqa: E731
check('1 the end of a bar goes on in white, so the rest of the bar stays whole', [white(col('EndL', 15)[1:-1]), white(col('EndR', 0)[1:-1]), white(art['EndT'][2][15][1:-1]), white(art['EndB'][2][0][1:-1])], [True] * 4)
check('1 a side: white where it goes on', (white(col('SideL', 15)), white(col('SideR', 0))), (True, True))
check('1 a corner: white on both sides that go on', [white(art['CutTL'][2][15]) and white(col('CutTL', 15)), white(art['CutBR'][2][0]) and white(col('CutBR', 0))], [True, True])
check('1 the inside of an icon: white all round, nothing in the middle', (all(white(art['Hole'][2][i]) and white(col('Hole', i)) for i in (0, 1, 2, 62, 63)), art['Hole'][2][32][32], art['Hole'][2][32][6]), (True, 0, 0))
check('1 the inside of a panel, a side at a time: white above, below and outside, nothing in it, and it goes on that way to the middle', [(white(art[n][2][0]), white(art[n][2][63]), white(col(n, out)), set(col(n, on)[6:58]), min(col(n, on)[:3])) for n, out, on in (('HoleL', 0, 15), ('HoleR', 15, 0))], [(True, True, True, {0}, 255)] * 2)
check('1 they are what tools/soft_art.py makes', subprocess.run([sys.executable, '-B', os.path.join(root, 'tools', 'soft_art.py'), '--check'], capture_output=True).returncode, 0)

print('== 2. buttons and icons')
w = on()
check('2 no fault', ok(w), None)
check('2 an action button: icon and lights cut to its shape', [w.ev('by(B1.%s)' % k) for k in ('icon', 'hover', 'pushed', 'checked', 'Flash', 'Center')], ['Round'] * 6)
check('2 its square border is gone, an edge of ours is there: the shape with the inside cut out, in ink', (w.ev('hidden(B1)'), w.ev('by(edge(B1))'), w.ev('ink(edge(B1))'), w.ev('edge(B1).shown')), (True, 'Round Hole', True, True))
under = lambda b: [round(w.ev('%s.cut[%d].points[%d][%d]' % (b, w.ev('#%s.cut' % b), i, j)) / w.ev('NS.Round.Edge(B1)'), 3) for i in (1, 2) for j in (4, 5)]          # noqa: E731
check('2 the picture ends under the middle of that edge, so a bright one no longer shines past the corners (his screenshot of 23 Dec, 07:28: the shield on R)', [under(k) for k in ('B1.icon', 'B1.Center', 'EssentialCooldownViewer.items[1].Icon')], [[.5, -.5, -.5, .5]] * 3)
check('2 the ground of an empty button stays as see-through as it was', w.ev('B1.Center.alpha'), 0.54)
check('2 the shade of its cooldown: the same shape, in the colour ElvUI has for it', [str(w.ev('B1.cooldown.swipe[1]')).split('\\')[-1]] + [w.ev('B1.cooldown.swipe[%d]' % i) for i in (2, 3, 4, 5)], ['Round.tga', 0, 0, 0, 0.6])
w.run('B1.cooldown:SetSwipeTexture("blank", 0.3, 0, 0, 0.7)')
check('2 ... also after ElvUI writes it again', (str(w.ev('B1.cooldown.swipe[1]')).split('\\')[-1], w.ev('B1.cooldown.swipe[2]')), ('Round.tga', 0.3))
check('2 a button that another addon shapes is left alone', (w.ev('by(Masqued.icon)'), w.ev('square(Masqued)')), ('', True))
w.run('B1:SetBackdropBorderColor(0, 1, 0)')
check('2 what you wear is green in ElvUI: our edge is green, the square one stays away', (w.ev('edge(B1).color[2]'), w.ev('edge(B1).color[1]'), w.ev('hidden(B1)')), (1, 0, True))
w.run('B1:SetBackdropBorderColor(0, 0, 0)')
check('2 ... and ink again after it', w.ev('ink(edge(B1))'), True)
check("2 the middle bar's panel: its ground cut, keeps its colour, its thin square border is gone", (w.ev('by(middle.backdrop.Center)'), w.ev('middle.backdrop.Center.alpha'), w.ev('hidden(middle.backdrop)')), ('SideL SideR', 0.54, True))
RING = 'around(middle.backdrop, %d)'
check('2 ... and it has the ink edge of all the others: two halves, each its own side of a round frame', [(w.ev('by(%s)' % (RING % i)), w.ev('ink(%s)' % (RING % i)), w.ev((RING % i) + '.shown')) for i in (1, 2)], [('SideL HoleL', True, True), ('SideR HoleR', True, True)])
e, k = w.ev('NS.Round.Edge(middle.backdrop)'), (98 - 2 * w.ev('NS.Round.Edge(middle.backdrop)')) / 56
check('2 ... two pixels wide on every side: the inside is that much smaller', [round(v, 3) for v in (w.ev((RING % 1) + '.cut[2].points[1][4]'), w.ev((RING % 1) + '.cut[2].points[1][5]'), w.ev((RING % 1) + '.cut[2].h'), w.ev((RING % 2) + '.cut[2].points[1][4]'))], [round(v, 3) for v in (e - 4 * k, 4 * k - e, 64 * k, 4 * k - e)])
check('2 ... a bar without a panel has none', w.ev('around(bare.backdrop, 1) and around(bare.backdrop, 1).shown or false'), False)
check('2 a cooldown icon of the game: cut, with an edge, its square one gone', (w.ev('by(EssentialCooldownViewer.items[1].Icon)'), w.ev('by(edge(EssentialCooldownViewer.items[1]))'), w.ev('EssentialCooldownViewer.items[1].Icon.backdrop.alpha')), ('theirs Round', 'Round Hole', 0))
AIR = """PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 2160 end }          -- his 4K screen, where a unit is 1.5 pixels
function Rows(v, padding, scale) v.iconPadding, v.iconScale = padding, scale for _, it in ipairs(v.items) do it.scale = 768 / 1440 * scale v:OnAcquireItemFrame(it) end end"""
def air(v, padding, scale, corners=True):
    """pixels between the edges of two neighbours: what the game leaves (its own four units less than the setting, CooldownViewer.lua:2015 and 2061) and what each icon gives"""
    w.run('Rows(%s, %r, %r)' % (v, padding, scale))
    i = v + '.items[1]'
    return round((padding - 4 + 2 * w.ev('edge(%s).points[1][4]' % i) * scale) * 1.5, 2), round(w.ev('edge(%s).points[1][4]' % i) - w.ev('%s.Cooldown.points[1][4] or 0' % i), 3)
w = on(AIR)
check('2 ... four pixels of air between two, two edges wide, though the game lays them over each other (his screenshots of 1.36.0: they touch), at any size of icon', [air(v, 2, z) for v in ('EssentialCooldownViewer', 'UtilityCooldownViewer') for z in (1, 0.8, 1.4)], [(4, 0)] * 6)
check('2 ... and at any space set in Edit Mode, never more than it asks for once that is wider', [air('EssentialCooldownViewer', n, 1)[0] for n in (0, 4, 5, 6, 7, 10, 14)], [4, 4, 4, 4, 4.5, 9, 15])
air('EssentialCooldownViewer', 14, 1)
check('2 ... where the icons are far enough apart each is whole, and so is its shade', (w.ev('edge(EssentialCooldownViewer.items[1]).points[1][4]'), w.ev('EssentialCooldownViewer.items[1].Cooldown.points[1][4]'), ok(w)), (0, 0, None))
w = on()
HEAD = lambda i: [w.ev('by(meters[%d].Header)' % i)] + [w.ev('around(meters[%d], %d) and around(meters[%d], %d).shown and by(around(meters[%d], %d)) or ""' % ((i, n) * 3)) for n in (1, 2)]          # noqa: E731
check('2 the head of the damage meter (square, without an edge on his screenshots of 1.36.0): the shape and the ink edge of the middle bar\'s panel, as see-through as before', (HEAD(1), w.ev('meters[1].Header.alpha')), (['SideL SideR', 'SideL HoleL', 'SideR HoleR'], 0.8))
check("2 ... one that ElvUI leaves in the game's own look stays so", HEAD(2), ['', '', ''])
w.run('meters[3] = Meter() DamageMeter:SetupSessionWindow()'); w.advance(1)
check('2 ... a second window that you open later', HEAD(3), ['SideL SideR', 'SideL HoleL', 'SideR HoleR'])
OFF = 'MainMenuBarVehicleLeaveButton'
check('2 the button that takes you off a flight (square on his screenshot of 1.36.0): its three pictures cut, our edge as large as ElvUI had its own, that one gone',
      ([w.ev('by(%s.%s)' % (OFF, k)) for k in ('normal', 'pushed', 'hover')], w.ev('by(edge(%s) or { cut = {} })' % OFF), w.ev('ink(edge(%s) or { color = {} })' % OFF), w.ev('edge(%s) ~= nil and edge(%s).points[1][2] == %s.backdrop' % (OFF, OFF, OFF)), w.ev(OFF + '.backdrop.alpha')), (['Round'] * 3, 'Round Hole', True, True, 0))
w.run('Late = Item(30) UtilityCooldownViewer:OnAcquireItemFrame(Late)')
check('2 one that comes later too', w.ev('by(Late.Icon)'), 'theirs Round')

w = on('', 'Bare = Plain(50) EssentialCooldownViewer:OnAcquireItemFrame(Bare) Skinned = Plain(50) Skinned.Over:SetAlpha(0) EssentialCooldownViewer:OnAcquireItemFrame(Skinned)')
check("2 a character without ElvUI's skin on these rows: the game's shadow round each icon goes, our edge stands alone", (w.ev('Bare.Over.alpha'), w.ev('by(edge(Bare))'), w.ev('ink(edge(Bare))'), ok(w)), (0, 'Round Hole', True, None))
check('2 ... and the shade of its time has the shape of the icon, in the colour the game gives it', [str(w.ev('Bare.Cooldown.swipe[1]')).split('\\')[-1]] + [w.ev('Bare.Cooldown.swipe[%d]' % i) for i in (2, 3, 4, 5)], ['Round.tga', 1, 0.95, 0.57, 0.7])
w.slash('corners off')
check("2 ... off: the game's shadow and shade are back, and one that ElvUI had taken away stays away", (w.ev('Bare.Over.alpha'), w.ev('Bare.Cooldown.swipe[1] == GAMES'), w.ev('Skinned.Over.alpha')), (1, True, 0))

print('== 3. unit frames, bars, nameplates')
w = on('', 'U = Make(UnitFrame2(false)) V = Make(UnitFrame2(true)) N = Make(Nameplate())')
check('3 no fault', ok(w), None)
parts = lambda u: [w.ev('by(edge(%s.%s.backdrop))' % (u, k)) for k in ('Health', 'Power')]                 # noqa: E731
check('3 health over power: the top corners of one, the bottom corners of the other', parts('U'), ['CutTL CutTR', 'CutBL CutBR'])
check('3 with the strip under them: the power bar between stays straight, the strip has the bottom corners', parts('V') + [w.ev('by(edge(V.InfoPanel.backdrop))')], ['CutTL CutTR', '', 'CutBL CutBR'])
check('3 the corners are 8 units at the most, half a thin part at the most', (w.ev('wide(U.Health.tex, 1)'), w.ev('wide(U.Power.tex, 1)')), (8, 5))
check('3 the fill, its ground and the healing on its way are cut alike', [w.ev('by(U.Health.%s)' % k) for k in ('tex', 'bg', 'ClipFrame.Heal.tex')], ['CutTL CutTR'] * 3)
check("3 ElvUI's square borders are gone, ours is ink", [w.ev('hidden(U.%s.backdrop) and U.%s.backdrop.Center.alpha == 0 and ink(edge(U.%s.backdrop))' % (k, k, k)) for k in ('Health', 'Power')], [True, True])
check('3 a cast bar ends in half circles, its icon is an icon', (w.ev('by(U.Castbar.tex)'), w.ev('wide(U.Castbar.tex, 1)'), w.ev('by(U.Castbar.ButtonIcon)'), w.ev('by(edge(U.Castbar.ButtonIcon.bg))')), ('EndL EndR', 7, 'Round', 'Round Hole'))
check('3 a nameplate: half circles, its edge see-through as its ground was', (w.ev('by(N.Health.tex)'), w.ev('wide(N.Health.tex, 1)'), w.ev('edge(N.Health.backdrop).alpha'), w.ev('by(N.Castbar.tex)'), w.ev('by(N.Castbar.Icon)')), ('EndL EndR', 10, 0.85, 'EndL EndR', 'Round'))
check("3 a friend's nameplate has a power bar and a portrait: they are cut as well", (w.ev('by(N.Power.tex)'), w.ev('wide(N.Power.tex, 1)'), w.ev('hidden(N.Power.backdrop)'), w.ev('by(N.Portrait)'), w.ev('wide(N.Portrait, 1)'), w.ev('hidden(N.Portrait.backdrop)')),
      ('EndL EndR', 4, True, 'SideL SideR', 5.6, True))
for w1, h1, said1 in ((28, 28.000002, 'a hair higher than wide'), (28.000002, 28, 'a hair wider than high'), (20, 20.000001, 'a small one, a hair higher')):
    w.run('R = Nameplate() R.Portrait.w, R.Portrait.h = %r, %r Make(R)' % (w1, h1))
    check('3 a portrait the game measures %s: the corners of an icon, no circle (LP\'s screenshots of 1.36.0)' % said1, (w.ev('by(R.Portrait)'), round(w.ev('wide(R.Portrait, 1)'), 2), w.ev('by(edge(R.Portrait.backdrop))')), ('SideL SideR', round(min(w1, h1) / 5, 2), 'SideL SideR'))
check('3 the experience bar, and the rested and quest bars that lie beside it', (w.ev('by(XP.tex)'), w.ev('by(XP.Rested.tex)'), w.ev('by(XP.Quest.tex)'), w.ev('hidden(XP.holder)')), ('EndL EndR',) * 3 + (True,))
check('3 ... each with masks of its own, and one edge for the three', (w.ev('XP.Rested.tex.cut[1] ~= nil and XP.Rested.tex.cut[1].parent == XP.Rested'), w.ev('(function() local n = 0 for _, t in ipairs(XP.holder.regions) do if t.sub == -8 then n = n + 1 end end return n end)()')), (True, 1))
check('3 an upright bar is round above and below', (w.ev('by(Rep.tex)'), w.ev('high(Rep.tex, 1)')), ('EndT EndB', 4.35))
check('3 ... the lines that part it run from edge to edge, in ink (a pixel short above and below in his screenshots of 1.36.0)', [w.ev('line(XP.bubbles[%d])' % i) for i in (1, 19)] + [w.ev('ink({ color = XP.bubbles[3].fill })')], ['TOPRIGHT TOPLEFT 32 0, BOTTOMRIGHT BOTTOMLEFT 32 0', 'TOPRIGHT TOPLEFT 608 0, BOTTOMRIGHT BOTTOMLEFT 608 0', True])
check('3 ... an upright bar has them from side to side', w.ev('line(Rep.bubbles[2])'), 'TOPLEFT BOTTOMLEFT 0 13.8, TOPRIGHT BOTTOMRIGHT 0 13.8')
w.run('ElvUI[1].DataBars:UpdateAll()')
check('3 ... also after ElvUI places them again', w.ev('line(XP.bubbles[1])'), 'TOPRIGHT TOPLEFT 32 0, BOTTOMRIGHT BOTTOMLEFT 32 0')
w.slash('corners off')
check("3 ... off: the damage meter's head is square again", HEAD(1), ['', '', ''])
check("3 ... off: ElvUI's own, and the flight button too", (w.ev('line(XP.bubbles[1])'), w.ev('XP.bubbles[1].fill[3]'), w.ev(OFF + '.backdrop.alpha'), w.ev('by(%s.normal)' % OFF)), ('RIGHT LEFT 32 0', 0, 1, ''))
w.slash('corners on')
check('3 the edge is two pixels: what ElvUI left for its border, and the rest outside it', round(w.ev('-edge(XP.holder).points[1][4]') + (14 - 12.7) / 2, 2), round(w.ev('NS.Round.Edge(XP.holder)'), 2))
w.run('A = NewObject("Button") A.Health = Status(A, 237, 40, 1, 1) A.Power = Status(A, 100, 8, 60, 4) Make(A)'); w.advance(1)
check('3 a power bar set into the health bar is a piece of its own, and the health bar has all four corners', parts('A'), ['SideL SideR', 'EndL EndR'])

w = on('', 'counted(true) Q = Pole() counted(true)'); w.advance(3)
at = lambda: [w.ev('Q.LevelLabel.points[%d][%d]' % (w.ev('#Q.LevelLabel.points'), i)) for i in (1, 3, 4, 5)]          # noqa: E731
check("3 Polestar's pale box on the experience bar, your quests ready to hand in, keeps its colour, its start and its end, also under ElvUI's own green", (w.ev('Q.Tint.alpha'), w.ev('tint(Q)').split(',')[0], ok(w)), (0.5, '319.4 to 478.0', None))
check('3 ... as high as the bar, where it lay two units inside it with square ends (his screenshots of 1.36.0), and cut with the ends of the bar', (w.ev('tint(Q)').split(', ')[1], w.ev('by(Q.Tint)'), w.ev('#Q.Tint.cut == 3 and Q.Tint.cut[2].parent == Q')), ('12.7 high from 0.0', 'theirs EndL EndR', True))
w.run('Q:Draw(0.1, 0.4)')
check('3 ... also after Polestar draws it again', w.ev('tint(Q)'), '63.9 to 254.5, 12.7 high from 0.0')
w.run('Q:Draw(0.9, 1)')
check('3 ... and to the very end of the bar when your quests fill it', w.ev('tint(Q)'), '574.8 to 638.7, 12.7 high from 0.0')
check('3 ... its "+1 level" is in the end of that bar, no longer across the reputation bar, also when it came long after the login', (w.ev('Q.LevelLabel.points[1][2] == XP'), w.ev('#Q.LevelLabel.points'), at()), (True, 1, ['RIGHT', 'RIGHT', -8, 0]))
check("3 ... in white, like the bar's own words: its green can't be read on ElvUI's", [w.ev('Q.LevelLabel.ink[%d]' % i) for i in (1, 2, 3)], [1, 1, 1])
w.slash('corners off'); w.advance(1)
check('3 ... off: the box as Polestar draws it, now and the next time', (w.ev('tint(Q)'), w.ev('by(Q.Tint)'), w.run('Q:Draw(0.5, 0.75)'), w.ev('tint(Q)')), ('574.8 to 635.7, 8.7 high from 1.5', 'theirs', None, '319.4 to 478.0, 8.7 high from 1.5'))
w.slash('corners on'); w.advance(1)
check('3 ... on again', (w.ev('tint(Q)'), w.ev('by(Q.Tint)')), ('319.4 to 478.0, 12.7 high from 0.0', 'theirs EndL EndR'))
w.slash('corners off'); w.advance(1)
check('3 ... off: as Polestar has it', (w.ev('Q.Tint.alpha'), at(), [round(255 * w.ev('Q.LevelLabel.ink[%d]' % i)) for i in (1, 2, 3)]), (0.5, ['BOTTOMLEFT', 'TOPLEFT', 0, 2], [91, 149, 80]))

w = on('', 'counted(true) Q = Pole() Q.Tint:AddMaskTexture(Q:CreateMaskTexture()) counted(true)'); w.advance(3)
check('3 ... a box that has two pictures of its own to cut it, so ours have no room: left as Polestar draws it', (w.ev('tint(Q)'), w.ev('by(Q.Tint)'), ok(w)), ('319.4 to 478.0, 8.7 high from 1.5', 'theirs theirs', None))

print('== 4. your own bar, the swing bars')
OWN = r'''
P = NewObject("Frame") P.w, P.h = 200, 34
Mine = { bar = NewObject("StatusBar", nil, P) } Mine.bar.w, Mine.bar.h = 200, 12 Mine.made = { Mine.bar:CreateTexture(), Mine.bar:CreateTexture() } Mine.made[2].all = Mine.bar
Mine.bar.tex:SetAtlas("UI-HUD-CoolDownManager-Bar") Mine.bar:SetStatusBarTexture("ElvUI Norm")          -- the game's own, then ours: still in slices
Behind = Mine.bar:CreateTexture() Behind:SetAtlas("UI-HUD-CoolDownManager-Bar-BG")          -- the game's own ground, which Under.lua hides and gives back
INNER = { "myHealPrediction", "otherHealPrediction", "totalAbsorb", "totalAbsorbOverlay", "myHealAbsorb", "myHealAbsorbLeftShadow", "myHealAbsorbRightShadow", "ManaCostPredictionBar" }
for _, k in ipairs(INNER) do Mine.bar[k] = Mine.bar:CreateTexture() end          -- Blizzard_PersonalResourceDisplay.xml:62 to 77, 103
Mine.bar.FeedbackFrame = NewObject("Frame", nil, Mine.bar) for _, k in ipairs({ "BarTexture", "LossGlowTexture", "GainGlowTexture" }) do Mine.bar.FeedbackFrame[k] = Mine.bar.FeedbackFrame:CreateTexture() end
function inner() local o = {} for _, k in ipairs(INNER) do o[#o + 1] = by(Mine.bar[k]) end for _, k in ipairs({ "BarTexture", "LossGlowTexture", "GainGlowTexture" }) do o[#o + 1] = by(Mine.bar.FeedbackFrame[k]) end
  for _, v in ipairs(o) do if v ~= o[1] then return table.concat(o, ", ") end end return #o .. " times " .. o[1] end
Sw = NewObject("Frame") Sw.w, Sw.h = 200, 10 for _, k in ipairs({ "edge", "bg", "fill", "glow", "spark" }) do Sw[k] = Sw:CreateTexture() end Sw.bg.w, Sw.bg.h = 198.7, 8.7'''
w = s8(GAME + OWN)
w.run('NS.Soft.Own(Mine.bar, Mine.made, true) NS.Soft.Swing(Sw)')
check('4 no fault', ok(w), None)
check('4 your own bar: fill and ground cut, our edge in place of the square one', (w.ev('by(Mine.bar.tex)'), w.ev('by(Mine.made[2])'), w.ev('Mine.made[1].alpha'), w.ev('by(edge(Mine.bar))')), ('EndL EndR', 'EndL EndR', 0, 'EndL EndR'))
check('4 its fill is one picture before it is cut, so the masks cut the bar and not each slice', (w.ev('torn(Mine.bar.tex)'), w.ev('Mine.bar.tex.file')), (False, 'ElvUI Norm'))
check('4 what lies in it (a heal on its way, a shield, what a cast will take, what you just spent) ends where the bar ends', w.ev('inner()'), '11 times EndL EndR')
check("4 ... and the game's own ground, which is hidden, is left as it is", (w.ev('by(Behind)'), w.ev('Behind.slice')), ('', 8))
w.run('Mine.bar:Size(150, 9)')
check('4 it shrinks with your zoom and its ends with it', w.ev('wide(Mine.bar.tex, 1)'), 4.5)
w.run('NS.Soft.Own(Mine.bar, Mine.made, false)')
check('4 /bhud under off gives it back as it was', (w.ev('by(Mine.bar.tex)'), w.ev('Mine.made[1].alpha'), w.ev('edge(Mine.bar).shown')), ('', 1, False))
w.slash('corners off'); w.slash('corners on')
check('4 ... with all that lies in it', w.ev('inner()'), '11 times ')
check('4 ... and switching the corners does not bring it back', w.ev('by(Mine.bar.tex)'), '')
w.run('NS.Soft.Own(Mine.bar, Mine.made, true)')
check('4 on again', w.ev('by(Mine.bar.tex)'), 'EndL EndR')
w.run('NS.Soft.Own(Mine.bar, Mine.made, false) Mine.bar.tex:SetAtlas("UI-HUD-CoolDownManager-Bar") Mine.bar:SetStatusBarTexture("ElvUI Norm") NS.Soft.Own(Mine.bar, Mine.made, true)')
check('4 ... also after it had the picture of the game back in between', (w.ev('by(Mine.bar.tex)'), w.ev('torn(Mine.bar.tex)')), ('EndL EndR', False))
w.run('Mine.bar.tex:SetAtlas("x") NS.Soft.Own(Mine.bar, Mine.made, true)')
check('4 ... and when the game gives it one while it is cut', w.ev('torn(Mine.bar.tex)'), False)
check('4 a swing bar: ground, fill and spark', [w.ev('by(Sw.%s)' % k) for k in ('bg', 'fill', 'glow', 'spark')] + [w.ev('Sw.edge.alpha')], ['EndL EndR'] * 4 + [0])
n = w.ev('masks'); w.run('for i = 1, 20 do NS.Soft.Swing(Sw) end')
check('4 dressed again and again: no mask more', w.ev('masks') - n, 0)

w = s8('noClear = true ' + GAME + OWN)
w.run('NS.Soft.Own(Mine.bar, Mine.made, true)')
check('4 a client that keeps the slices: your bar stays square and whole, and /bhud corners says so', (w.ev('by(Mine.bar.tex)'), w.ev('by(Mine.made[2])'), w.ev('Mine.made[1].alpha'), w.ev('edge(Mine.bar).shown'), 'left square' in w.ev('NS.Soft.Line()'), ok(w)), ('', '', 1, False, True, None))

print('== 5. what changes later')
w = on('', 'U = Make(UnitFrame2(false))')
n = (w.ev('masks'), w.ev('adds'))
w.run('Template(U.Health.backdrop, "Default") Template(U.Power.backdrop, "Default") Template(B1, "Transparent") ElvUI[1].ActionBars:StyleButton(B1)'); w.advance(2)
check('5 ElvUI dresses everything again: its square borders stay away', [w.ev('hidden(%s)' % k) for k in ('U.Health.backdrop', 'U.Power.backdrop', 'B1')] + [w.ev('U.Health.backdrop.Center.alpha')], [True] * 3 + [0])
check('5 ... and nothing is made or added twice', (w.ev('masks') - n[0], w.ev('adds') - n[1]), (0, 0))
w.run('U.InfoPanel.shown = true U.InfoPanel.scripts.OnShow(U.InfoPanel)'); w.advance(1)
check('5 the strip appears: the corners go to it', [w.ev('by(edge(U.%s.backdrop))' % k) for k in ('Health', 'Power', 'InfoPanel')], ['CutTL CutTR', '', 'CutBL CutBR'])
w.run('U.InfoPanel.shown = false U.InfoPanel.scripts.OnHide(U.InfoPanel)'); w.advance(1)
check('5 it goes: back to the power bar', w.ev('by(edge(U.Power.backdrop))'), 'CutBL CutBR')
w.run('combat = true G = Make(UnitFrame2(false)) N2 = Make(Nameplate())'); w.advance(1)
check('5 a group member and a nameplate that come in a fight', (w.ev('by(G.Health.tex)'), w.ev('by(N2.Health.tex)'), ok(w)), ('CutTL CutTR', 'EndL EndR', None))
w.run('combat = false N2.Health:Size(170, 14)')
check('5 a nameplate gets lower: its ends follow at once', w.ev('wide(N2.Health.tex, 1)'), 7)
w.run('B2.w, B2.h = 60, 60 ElvUI[1].ActionBars:StyleButton(B2)'); w.advance(1)
check('5 a button gets larger: the inside of its edge follows', round(w.ev('edge(B2).cut[2].points[1][4]'), 2), round(w.ev('NS.Round.Edge(B2) - (60 - 2 * NS.Round.Edge(B2)) / 14'), 2))

print("== 5b. the map's tracking button beside the quest guide's")
# LP's screenshots of 1.36.0: the magnifier lay over a third of the guide's star, both at the lower left of his round map. ElvUI puts the one there (Minimap.lua,
# HandleTrackingButton: a point, then a scale of its own), the guide the other (MinimapButton.lua, place: on the map's edge, at the angle it was dragged to)
MAP = r"""
PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 2160 end }
Minimap = NewObject("Frame", "Minimap", UIParent)
local MX, MY, W, K = 1000, 500, 200, 0.5333          -- the map: its lower left corner, its side, its scale
local SIDE = { LEFT = { 0, 0.5 }, RIGHT = { 1, 0.5 }, TOP = { 0.5, 1 }, BOTTOM = { 0.5, 0 }, CENTER = { 0.5, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOMRIGHT = { 1, 0 }, TOPLEFT = { 0, 1 }, TOPRIGHT = { 1, 1 } }
function OnMap(name, w, scale)
  local f = NewObject("Button", name, UIParent) f.w, f.h, f.eff = w, w, scale
  function f:GetEffectiveScale() return self.eff end
  function f:SetScale(v) self.eff = v end
  function f:SetSize(a, b) self.w, self.h = a, b end
  function f:IsVisible() return self.shown end
  function f:Show() self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end
  function f:Hide() self.shown = false if self.scripts.OnHide then self.scripts.OnHide(self) end end
  function f:GetNumPoints() return #self.points end
  function f:SetPoint(p, rel, to, x, y) moves = (moves or 0) + 1 if type(to) == "number" then to, x, y = p, to, x end self.points[#self.points + 1] = { p, rel, to, x, y } end
  function f:ClearAllPoints() self.points = {} end
  function f:GetPoint(i) local p = self.points[i or 1] if p then return unpack(p) end end
  function f:GetRect()
    local p = self.points[1] if not p then return end
    if p[2] ~= Minimap then return 0, 9999, self.w, self.h end
    local to, own, k = SIDE[p[3]], SIDE[p[1]], K / self.eff
    return (MX + to[1] * W) * k + p[4] - own[1] * self.w, (MY + to[2] * W) * k + p[5] - own[2] * self.h, self.w, self.h
  end
  return f
end
MinimapCluster = NewObject("Frame", "MinimapCluster", UIParent)
Glass = OnMap(nil, 17, 1) MinimapCluster.Tracking = Glass
Glass.Button = NewObject("Button", nil, Glass)          -- what is seen is a picture on a button inside it, and larger than it (Minimap.xml: 17 and 23)
local seen = NewObject("Texture", nil, Glass.Button) Glass.Button.StateTexture = seen
function seen:GetRect() local l, b, w, h = Glass:GetRect() if l then return l - 2, b - 2, w + 4, h + 4 end end
function seen:GetEffectiveScale() return Glass.eff end
GX, GY = -2, -2
function Handle() Glass:ClearAllPoints() Glass:SetPoint("BOTTOMLEFT", Minimap, GX, GY) Glass:SetScale(1.2 * K) end          -- ElvUI's; the game holds on to it as it was at the login
Handle()
function Star(angle, size) local s = PolestarMinimapButton or OnMap("PolestarMinimapButton", 32, K) PolestarMinimapButton = s if size then s:SetSize(size, size) end
  s:ClearAllPoints() s:SetPoint("CENTER", Minimap, "CENTER", math.cos(math.rad(angle)) * 105, math.sin(math.rad(angle)) * 105) end
local function px(f) local l, b, w, h = f:GetRect() local k = f:GetEffectiveScale() * 2160 / 768 return l * k, b * k, (l + w) * k, (b + h) * k end
function Air() local a, b, c, d = px(Glass.Button and seen or Glass) local e, f, g, h = px(PolestarMinimapButton) local x, y = math.max(a - g, e - c), math.max(b - h, f - d) return ("%.1f"):format(math.max(x, y)) end
function At() local p = Glass.points[1] return ("%d %s %s %.2f %.2f"):format(#Glass.points, p[1], p[3], p[4], p[5]) end
"""
HOME = '1 BOTTOMLEFT BOTTOMLEFT -2.00 -2.00'
w = on(MAP + 'Star(225) WAS = Air() ')
check('5b they lay over each other; now the magnifier stands beside the star, two pixels off, at the height it had', (float(w.ev('WAS')) < -10, w.ev('Air()'), w.ev('Glass.points[1][5]'), w.ev('Glass.points[1][4] < -2'), ok(w)), (True, '2.0', -2, True, None))
n = w.ev('moves'); w.run('for i = 1, 5 do NS.Soft.Look() NS.Soft.Apply() end')
check('5b ... looked at again and again: not moved again', w.ev('moves') - n, 0)
w.run('Glass.eff = 1 Handle()')          # the point first, then its scale
check('5b ElvUI puts it back in its place: beside again in the same call', (w.ev('Air()'), ok(w)), ('2.0', None))
w.run('Star(90)')
check("5b the star is dragged to the top: the magnifier is where ElvUI has it", w.ev('At()'), HOME)
w.run('GX = 20 Handle() Star(225)')
check('5b the star is on its left: it goes to the right', (w.ev('Air()'), w.ev('Glass.points[1][4] > 20')), ('2.0', True))
w.run('GX = -2 Handle() Star(225, 64)')
check('5b a larger star: still beside', w.ev('Air()'), '2.0')
w.run('PolestarMinimapButton:SetSize(20, 20)')
check('5b ... a smaller one: no further off than it must be', w.ev('Air()'), '2.0')
w.run('Star(225, 32) PolestarMinimapButton:Hide()')
check("5b the star is switched off: ElvUI's place", w.ev('At()'), HOME)
w.run('PolestarMinimapButton:Show()')
check('5b ... on: beside', w.ev('Air()'), '2.0')
w.slash('corners off')
check("5b corners off: ElvUI's place", w.ev('At()'), HOME)
w.slash('corners on')
check('5b ... on: beside', w.ev('Air()'), '2.0')
w = on(MAP + 'Glass.Button = nil Star(225) ')
check('5b a client whose magnifier is one picture alone: beside too', (w.ev('Air()'), ok(w)), ('2.0', None))
w = on(MAP)
w.run('Star(225) NS.Soft.Look()')
check('5b a star that the guide makes later: beside at the next look', (w.ev('Air()'), ok(w)), ('2.0', None))
w = on(MAP + 'Star(225) Glass:ClearAllPoints() Glass:SetPoint("BOTTOM", UIParent, "TOP", 0, 5000) ')
check('5b a magnifier that ElvUI keeps off the screen: left there', (w.ev('At()'), ok(w)), ('1 BOTTOM TOP 0.00 5000.00', None))
w = on(MAP + 'Star(225) Glass:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", 0, 0) n = moves ')
check('5b one that hangs by two points, by another addon: left alone', (w.ev('moves - n'), ok(w)), (0, None))
w = on(MAP + 'Star(225) Glass.IsProtected = function() return true end n = moves InCombatLockdown = function() return true end ')
check('5b one that the game guards, in a fight: not touched', (w.ev('moves - n'), ok(w)), (0, None))
for name, setup in (('no guide', MAP), ('no magnifier', MAP + 'Star(225) MinimapCluster.Tracking = nil '), ('no map', 'MinimapCluster = nil ')):
    check('5b %s: no fault' % name, ok(on(setup)), None)

print('== 6. off, on, the cost, and what can fail')
w = on('', 'U = Make(UnitFrame2(false)) N = Make(Nameplate())')
n = w.ev('masks'); w.clear(); w.slash('corners off')
check('6 off: every square border is back at once, nothing is cut', [w.ev('square(%s)' % k) for k in ('B1', 'U.Health.backdrop', 'N.Health.backdrop', 'XP.holder', 'middle.backdrop')] + [w.ev('by(%s)' % k) for k in ('B1.icon', 'U.Health.tex', 'N.Health.tex', 'XP.tex', 'middle.backdrop.Center')], [True] * 5 + [''] * 5)
check('6 off: the panel has no edge of ours', [w.ev('around(middle.backdrop, %d).shown' % i) for i in (1, 2)], [False, False])
check("6 off: the grounds have ElvUI's own see-through again", [w.ev('%s.Center.alpha' % k) for k in ('B1', 'U.Health.backdrop', 'N.Health.backdrop')], [0.54, 1, 0.54])
check('6 off: the shade is square, the cooldown icons are as the game has them', (w.ev('B1.cooldown.swipe[1]'), w.ev('by(EssentialCooldownViewer.items[1].Icon)'), w.ev('EssentialCooldownViewer.items[1].Icon.backdrop.alpha'), w.ev('EssentialCooldownViewer.items[1].Cooldown.points[1][1]')), ('blank', 'theirs', 1, 'ALL'))
check('6 off: said, with what waits for a /reload', (said(w, 'bars, buttons and frames: square'), said(w, '/reload')), (True, True))
w.run('N3 = Make(Nameplate()) ElvUI[1].ActionBars:StyleButton(B1)'); w.advance(1)
check('6 off: what comes now is square too', (w.ev('by(N3.Health.tex)'), w.ev('square(N3.Health.backdrop)'), w.ev('by(B1.icon)')), ('', True, ''))
w.slash('corners on'); w.advance(1)
check('6 on again: as before, also what came meanwhile', [w.ev('by(%s)' % k) for k in ('B1.icon', 'U.Health.tex', 'N.Health.tex', 'N3.Health.tex', 'XP.tex')], ['Round', 'CutTL CutTR', 'EndL EndR', 'EndL EndR', 'EndL EndR'])
check('6 no fault in all of that', ok(w), None)
n = w.ev('masks'); w.run('Make(Nameplate())')
check('6 a nameplate with its power bar, portrait, cast bar and icon: nineteen masks, once', w.ev('masks') - n, 19)
n = (w.ev('masks'), w.ev('adds')); w.advance(60)
check('6 nothing after that, and nothing on every frame', (w.ev('masks') - n[0], w.ev('adds') - n[1], w.ev('NS.Soft.frame.scripts.OnUpdate')), (0, 0, None))
w.clear(); w.slash('corners test')
w.run('for i = 1, 1300 do local f = NS.Soft.frame.scripts.OnUpdate if not f then break end f(NS.Soft.frame, NS.Soft.testOff and 0.020 or 0.025) end')
check('6 /bhud corners test: on and off in turns, then what a frame took, both ways', (said(w, '25.00 ms softened and 20.00 ms square, +5.00 ms'), w.ev('NS.Soft.frame.scripts.OnUpdate'), w.ev('by(B1.icon)')), (True, None, 'Round'))
w.slash('corners off'); w.clear(); w.slash('corners test')
check('6 ... not while they are off', said(w, '/bhud corners on'), True)
for name, setup in (('a client without masks', 'noMasks = true '), ('one of the pictures is not there yet (the game was not started again)', 'noArt = "EndB" ')):
    w = on(setup, 'U = Make(UnitFrame2(false)) N = Make(Nameplate())')
    check('6 %s: all of it stays square, no fault' % name, (w.ev('square(B1)'), w.ev('by(B1.icon)'), w.ev('square(U.Health.backdrop)'), w.ev('U.Health.backdrop.Center.alpha'), ok(w)), (True, '', True, 1, None))
    w.clear(); w.slash('corners')
    check('6 %s: and /bhud corners says so' % name, said(w, 'start the game again'), True)
w = on('MainMenuBarVehicleLeaveButton = Leaver(true) ')
check('6 a flight button that ElvUI leaves alone, or another addon shapes: left alone', (w.ev('by(MainMenuBarVehicleLeaveButton.normal)'), ok(w)), ('', None))
w = on('ElvUI[1].ActionBars = nil ElvUI[1].DataBars = nil ElvUF = nil EssentialCooldownViewer = nil MainMenuBarVehicleLeaveButton = nil ')
check('6 an ElvUI that is made another way: no fault', ok(w), None)
w = on('', 'U = Make({}) U = Make({ Health = {}, Castbar = {} }) U = Make({ isNameplate = true })')
check('6 a frame without the parts it should have: no fault', ok(w), None)

# with 1.34.0 the way to a whole own bar was /bhud corners off, and that is kept
w = on('BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.cornersOff = true ', 'U = Make(UnitFrame2(false))'); w.advance(10)
check('6 corners that were switched off stay off with the new version, and one line says that the fault is repaired and how to have them back', (w.ev('by(U.Health.tex)'), said(w, '/bhud corners on brings them back'), ok(w)), ('', True, None))
w.clear(); w.run('NS.Soft.frame.scripts.OnEvent(NS.Soft.frame, "PLAYER_ENTERING_WORLD")'); w.advance(10)
check('6 ... once', said(w, 'corners on brings'), False)
w = on(); w.advance(10)
check('6 ... and never where they are on', said(w, 'corners on brings'), False)

print('== 7. nothing of it is written to ElvUI\'s saved settings')
SAVED = ('(function() local function d(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end local o = {} '
         'for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end table.sort(o) return "{" .. table.concat(o, ",") .. "}" end return d(ElvDB) .. d(ElvUI[1].db) .. d(ElvUI[1].private or {}) .. d(ElvUI[1].global or {}) end)()')
w = on('', 'U = Make(UnitFrame2(false)) N = Make(Nameplate())')
soft = w.ev(SAVED)
w.slash('corners off'); w.advance(5)
square = w.ev(SAVED)
w.slash('corners on'); w.advance(5)
w = on('BonhommeHUDDB = BonhommeHUDDB or {} BonhommeHUDDB.cornersOff = true ', 'U = Make(UnitFrame2(false)) N = Make(Nameplate())')
check('7 and the same as on a login with the corners off from the start', (w.ev('NS.Soft.On()'), w.ev(SAVED) == soft), (False, True))
w = on('', 'U = Make(UnitFrame2(false)) N = Make(Nameplate())')
w.slash('corners off'); w.advance(5); w.slash('corners on'); w.advance(5)
check('7 what ElvUI saves reads the same with the corners on, off and on again', (len(soft) > 1000, square == soft, w.ev(SAVED) == soft), (True, True, True))
finish()
