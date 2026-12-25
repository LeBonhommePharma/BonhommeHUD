"""BonhommeHUD: tooltips, bags, the character sheet and the quest guide in the shape of the rest (Windows.lua, /bhud corners).

  1. the ring pictures
  2. a tooltip: what is drawn in place of ElvUI's border, to the pixel; its colours; its health bar and its "Equipped" header
  3. what a tooltip costs: 1,000 of them, and one
  4. bags and bank: the window, the slots, the small buttons
  5. the character sheet
  6. off and on, dressed again, another screen, a client without the pictures
  7. what can go wrong: a frame that faults, one the game forbids, secret values, an ElvUI made another way
  8. the notice in the quest guide
  9. nothing of it is written to ElvUI's or Polestar's saved settings
The stand-in follows the game's Backdrop.lua and NineSlice.lua and ElvUI's Toolkit.lua where it matters: nine pictures made once and coloured
again and again, a colour's alpha that is the picture's own, three masks on a picture at most, a child's OnHide when its parent goes.
Nothing here has been seen in the running game. Exit 1 when a check fails."""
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
PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 2160 end }
SCALE = 0.5333
made, ops, masks = 0, 0, 0          -- pictures made, calls on them, masks made
local was = NewObject
local TEX = { Texture = true, Mask = true }
local COUNTED = { "Show", "Hide", "SetVertexColor", "SetPoint", "ClearAllPoints", "SetSize", "SetTexture", "SetColorTexture", "SetAlpha" }
function NewObject(kind, name, parent)
  local o = was(kind, name, parent)
  o.regions, o.children, o.scale = {}, {}, SCALE
  if parent and parent.regions then local list = (TEX[kind] or kind == "FontString") and parent.regions or parent.children list[#list + 1] = o end
  function o:IsObjectType(t) return t == kind or t == "MaskTexture" and kind == "Mask" or t == "Texture" and kind == "Mask" or t == "Frame" and not TEX[kind] end
  function o:IsForbidden() return false end
  function o:GetName() return name end
  function o:GetPoint() local p = self.points[1] if p then return unpack(p) end end
  if TEX[kind] then
    o.cut = {}
    function o:SetTexture(f, a, b) self.file, self.wrap, self.atlas = f, a, nil return not (noArt and tostring(f):find(noArt)) end
    function o:GetTexture() if self.file == "color" then return nil end return self.file end
    function o:SetColorTexture(...) self.file, self.fill = "color", { ... } end
    function o:SetAtlas(a) self.file, self.atlas = "atlas", a ~= "" and a or nil end
    function o:GetAtlas() return self.atlas end
    function o:SetVertexColor(r, g, b, a)
      if r ~= SECRET and type(r) ~= "number" then error("SetVertexColor", 2) end
      self.color = { r, g, b } self.alpha = a or 1 end
    function o:GetVertexColor() local c = self.color or { 1, 1, 1 } return c[1], c[2], c[3], self.alpha end
    function o:GetDrawLayer() return self.layer or "ARTWORK", self.sub or 0 end
    function o:SetShown(v) self.shown = v and true or false end
    function o:GetRect() local a = self.box if a then return unpack(a) end end
    o.HookScript = false
    function o:GetNumMaskTextures() return #self.cut end
    function o:AddMaskTexture(m)
      if m.kind ~= "Mask" then error("not a mask", 2) end
      if #self.cut >= 3 then error("a picture takes three masks", 2) end
      for _, x in ipairs(self.cut) do if x == m then error("this mask twice", 2) end end
      self.cut[#self.cut + 1] = m
    end
    function o:RemoveMaskTexture(m) for i, x in ipairs(self.cut) do if x == m then table.remove(self.cut, i) return end end error("not one of its masks", 2) end
    for _, k in ipairs(COUNTED) do local f = o[k] o[k] = function(...) ops = ops + 1 return f(...) end end
  else
    function o:CreateMaskTexture() if noMasks then error("no masks") end masks = masks + 1 return NewObject("Mask", nil, self) end
    function o:CreateTexture(_, layer, _, sub) made = made + 1 local t = NewObject("Texture", nil, self) t.layer, t.sub = layer, sub return t end
    function o:GetRegions() return unpack(self.regions) end
    function o:GetChildren() return unpack(self.children) end
    function o:HookScript(k, f) local old = self.scripts[k] self.scripts[k] = function(...) if old then old(...) end f(...) end end
    function o:Size(w, h) self.w, self.h = w, h if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, h) end end
    function o:GetRect() if self.x then return self.x, self.y, self.w, self.h end end
    -- seen: on the screen, all its parents too. The scripts run when that changes, and a child's go with its parent's
    function o:Seen() local f = self while f do if not f.shown then return false end f = f.parent end return true end
    local function tell(f, k) for _, c in ipairs(f.children or {}) do if c.shown then tell(c, k) end end if f.scripts[k] then f.scripts[k](f) end end
    function o:Show() local before = self:Seen() self.shown = true if not before and self:Seen() then tell(self, "OnShow") end end
    function o:Hide() local before = self:Seen() self.shown = false if before then tell(self, "OnHide") end end          -- its own flag is down when OnHide runs; a child's is not when its parent goes
    function o:SetShown(v) if v then self:Show() else self:Hide() end end
  end
  if kind == "Cooldown" then function o:SetSwipeTexture(...) if select("#", ...) ~= 5 then error("SetSwipeTexture: four colours", 2) end self.swipe = { ... } end end
  return o
end
UIParent.regions, UIParent.children = {}, {}
function UIParent:GetChildren() return unpack(self.children) end
-- the game's backdrop (Backdrop.lua, NineSlice.lua, 1.60.1.71619)
NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
local Mixin = {}
function Mixin:SetBackdropColor(r, g, b, a) if self.backdropInfo and self.Center then self.Center:SetVertexColor(r, g, b, a or 1) end end
function Mixin:SetBackdropBorderColor(r, g, b, a) if not self.backdropInfo then return end for _, k in ipairs(NINE) do self[k]:SetVertexColor(r, g, b, a or 1) end end
function Mixin:GetBackdropColor() if self.backdropInfo and self.Center then return self.Center:GetVertexColor() end end
function Mixin:GetBackdropBorderColor() if self.backdropInfo then return self.TopEdge:GetVertexColor() end end
function Mixin:SetBackdrop(info)
  if info == self.backdropInfo then return end
  if not info then for _, k in ipairs(NINE) do self[k]:SetTexture(nil) end self.Center:SetTexture(nil) self.backdropInfo = nil return end
  self.backdropInfo = info
  for _, k in ipairs(NINE) do if not self[k] then self[k] = NewObject("Texture", nil, self) self[k].layer = "BORDER" end self[k]:SetTexture(info.edgeFile) end
  if not self.Center then self.Center = NewObject("Texture", nil, self) self.Center.layer = "BACKGROUND" end
  self.Center:SetTexture(info.bgFile)
  self:SetBackdropColor(1, 1, 1, 1) self:SetBackdropBorderColor(1, 1, 1, 1)
end
function Mix(f) for k, v in pairs(Mixin) do f[k] = v end return f end

---- ElvUI (Toolkit.lua) ----
local E = ElvUI[1]
E.Forever = true
BLANK = "Interface\\BUTTONS\\WHITE8X8"
E.media = { blankTex = BLANK, bordercolor = { 0, 0, 0 }, unitframeBorderColor = { 0, 0, 0 }, backdropfadecolor = { 0, 0, 0, 0.5437 }, backdropcolor = { 0.1, 0.1, 0.1 } }
local colors = { swipe = { r = 0, g = 0, b = 0, a = 0.6 }, swipeCharge = { r = 0, g = 0, b = 0, a = 0.5 }, swipeLOC = { r = 0.3, g = 0, b = 0, a = 0.7 } }
function E:CooldownData(cd) if cd and cd.known then return { colors = colors }, nil, cd end end
function Template(f, kind)
  if not rawget(f, "SetBackdrop") then Mix(f) end          -- the older stand-in gives every frame one
  f.template = kind or "Default"
  if kind == "NoBackdrop" then f:SetBackdrop() return f end
  f:SetBackdrop({ bgFile = BLANK, edgeFile = BLANK, edgeSize = 2 / 3 })
  if kind == "Transparent" then f:SetBackdropColor(0, 0, 0, f.customBackdropAlpha or 0.5437) else f:SetBackdropColor(0.1, 0.1, 0.1, 1) end
  local c = f.forced or E.media.bordercolor
  f:SetBackdropBorderColor(c[1], c[2], c[3])
  return f
end
function Backed(f, kind) f.backdrop = Template(NewObject("Frame", nil, f), kind) f.backdrop.w, f.backdrop.h = f.w + 2, f.h + 2 return f end
function Style(b) for _, k in ipairs({ "hover", "pushed" }) do b[k] = b:CreateTexture() b[k]:SetColorTexture(1, 1, 1, 0.3) end return b end
QUALITY = { [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 } }

---- tooltips (Tooltip.lua) ----
local TT = { db = { healthBar = { statusPosition = "BOTTOM" }, colorAlpha = 0.75 } }
E.Tooltip = TT
function TT:SetStyle(tt)
  if not tt or tt:IsForbidden() then return end
  if tt.template == "Transparent" and tt.customBackdropAlpha == TT.db.colorAlpha then return end
  if tt.w ~= SECRET then tt.customBackdropAlpha = TT.db.colorAlpha Template(tt, "Transparent") end
end
function Tip(name, w, h, parent) local t = NewObject("GameTooltip", name, parent or UIParent) t.w, t.h, t.shown = w or 0, h or 0, false if name then _G[name] = t end return t end
Tip("GameTooltip")
GameTooltipStatusBar = NewObject("StatusBar", "GameTooltipStatusBar", GameTooltip) GameTooltipStatusBar.shown = false GameTooltip.StatusBar = GameTooltipStatusBar
Tip("ItemRefTooltip") Tip("ShoppingTooltip1") Tip("ShoppingTooltip2")
for _, n in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2" }) do local h = NewObject("Frame", nil, _G[n]) h.w, h.h, h.shown = 100, 22, false _G[n].CompareHeader = h end
function Clear(tt) if tt.qualityChanged then tt.qualityChanged = nil tt:SetBackdropBorderColor(0, 0, 0) end end
-- one opens as ElvUI and the game have it: cleared, filled, coloured by the item's quality, sized, shown; and it goes with a style call of its own
function Open(tt, quality, health)
  Clear(tt)
  if quality then local c = QUALITY[quality] tt:SetBackdropBorderColor(c[1], c[2], c[3]) tt.qualityChanged = true end
  if health then tt.StatusBar:Show() end
  tt.w, tt.h = 180 + math.random(60), 40 + math.random(200)
  tt:Show()
end
function Close(tt) tt:Hide() if tt.StatusBar and tt.StatusBar:IsShown() then tt.StatusBar:Hide() end TT:SetStyle(tt) Clear(tt) end
function StyleAll() for _, n in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do TT:SetStyle(_G[n]) if _G[n].CompareHeader then Template(_G[n].CompareHeader) end end end

---- bags (Bags.lua) ----
local B = {} E.Bags = B
function BagSlot(parent, name)
  local s = NewObject("ItemButton", name, parent) s.w, s.h, s.shown = 30, 30, false
  s.icon = s:CreateTexture() s.icon:SetTexture(134400)
  for _, k in ipairs({ "searchOverlay", "ItemContextOverlay", "questIcon", "newItemGlow", "IconOverlay", "JunkIcon" }) do s[k] = s:CreateTexture() end
  s.IconOverlay:SetAtlas("azerite") s.JunkIcon:SetAtlas("bags-junkcoin")
  if name then _G[name .. "Cooldown"] = CreateFrame("Cooldown", nil, s) s.Cooldown = _G[name .. "Cooldown"] s.Cooldown.known = true s.Cooldown:SetSwipeTexture(BLANK, 0, 0, 0, 0.6) end
  return Template(Style(s), "Transparent")
end
local function tool(parent) local b = NewObject("Button", nil, parent) b.w, b.h = 20, 20 local n, p, d = b:CreateTexture(), b:CreateTexture(), b:CreateTexture()
  function b:GetNormalTexture() return n end function b:GetPushedTexture() return p end function b:GetDisabledTexture() return d end b.n, b.p, b.d = n, p, d return Template(b) end
local function container(name, bags, slots)
  local f = Template(NewObject("Button", name, UIParent), "Transparent") f.w, f.h, f.shown, f.Bags = 414, 300, false, {}
  f.holderFrame = NewObject("Frame", nil, f)
  f.ContainerHolder = Template(NewObject("Button", nil, f), "Transparent") f.ContainerHolder.w, f.ContainerHolder.h, f.ContainerHolder.shown = 150, 40, false
  for i = 1, bags do
    local bag = NewObject("Frame", nil, f.holderFrame) f.Bags[i - 1] = bag
    for s = 1, slots do bag[s] = BagSlot(bag, name .. "Bag" .. i .. "Slot" .. s) bag[s].bagFrame = f end
    local h = BagSlot(f.ContainerHolder) h.shown = true f.ContainerHolder[i] = h
    local fb = Template(NewObject("Frame", nil, h)) fb.w, fb.h = 20, 20 h.filterIcon = fb:CreateTexture() h.filterIcon.FilterBackdrop = fb
  end
  for _, k in ipairs({ "stackButton", "sortButton", "bagsButton", "vendorGraysButton" }) do f[k] = tool(f) end
  f.editBox = NewObject("EditBox", nil, f) f.editBox.w, f.editBox.h = 200, 19 Backed(f.editBox)
  f.currencyButton = NewObject("Frame", nil, f) f.currencyButton[1] = tool(f.currencyButton)
  return f
end
SIZES = { [0] = 16, 14, 12, 0, 0 }
function B:Layout(isBank)
  local f = isBank and B.BankFrame or B.BagFrame
  for id, bag in pairs(f.Bags) do
    local n = SIZES[id] bag:SetShown(n > 0)
    if n > 0 then for i, s in ipairs(bag) do s:SetShown(i <= n) if i <= n then s.points = { { "TOPLEFT", f } } end end end
  end
end
function B:UpdateSlotColors(slot, quality)
  local c = QUALITY[quality]
  slot.forced = c
  c = c or E.media.bordercolor
  slot:SetBackdropBorderColor(c[1], c[2], c[3], 1) slot:SetBackdropColor(0, 0, 0, 0.5437)
end
function MakeBags() B.BagFrame, B.BankFrame = container("ElvUI_ContainerFrame", 5, 42), container("ElvUI_BankContainerFrame", 5, 42) end

---- the character sheet (Skins/Character.lua, the branch for this client) ----
function MakeSheet()
  CharacterFrame = Template(NewObject("Frame", "CharacterFrame", UIParent), "Transparent") CharacterFrame.w, CharacterFrame.h, CharacterFrame.shown = 631, 480, false
  local right = NewObject("Frame", nil, CharacterFrame) right.w, right.h = 233, 460 Backed(right, "Transparent") CharacterFrame.RightPaneHost = right
  CharacterModelScene = NewObject("Frame", "CharacterModelScene", CharacterFrame) CharacterModelScene.w, CharacterModelScene.h = 306, 380 Backed(CharacterModelScene)
  PaperDollItemsFrame = NewObject("Frame", "PaperDollItemsFrame", CharacterFrame)
  Worn = {}
  for i, n in ipairs({ "Head", "Hands", "MainHand" }) do local s = BagSlot(PaperDollItemsFrame, "Character" .. n .. "Slot") s.w, s.h, s.shown = 37, 37, true Template(s) Worn[i] = s end
  NewObject("Button", nil, PaperDollItemsFrame)          -- a button that is no slot
  CharacterFrame.ModeTabs = { Tabs = {} }
  for i = 1, 3 do local t = NewObject("Frame", nil, CharacterFrame) t.w, t.h = 30, 30 t.Icon, t.HighlightTexture, t.SelectedTexture = t:CreateTexture(), t:CreateTexture(), t:CreateTexture() t.Icon:SetTexture("tab") Backed(t) CharacterFrame.ModeTabs.Tabs[i] = t end
  for i = 1, 4 do local n = "PaperDollSidebarTab" .. i local t = NewObject("CheckButton", n, CharacterFrame) _G[n] = t t.w, t.h = 32, 32 t.Icon = t:CreateTexture() t.Icon:SetTexture("side") Backed(Style(t)) end
  PaperDollSidebarTab4.Icon:SetAtlas("paw-icon")
  EquipmentFlyoutFrame = NewObject("Frame", "EquipmentFlyoutFrame", UIParent) EquipmentFlyoutFrame.buttons = {} EquipmentFlyoutFrame.buttonFrame = NewObject("Frame", nil, EquipmentFlyoutFrame)
  EquipmentFlyoutFrame.buttonFrame.w, EquipmentFlyoutFrame.buttonFrame.h = 200, 45
end
function EquipmentFlyout_CreateButton() local f = EquipmentFlyoutFrame local b = NewObject("ItemButton", nil, f.buttonFrame) f.buttons[#f.buttons + 1] = b return b end
function OpenFlyout(n)
  local f = EquipmentFlyoutFrame
  while #f.buttons < n do EquipmentFlyout_CreateButton() end
  if not f.buttonFrame.template then Template(f.buttonFrame, "Transparent") end
  for _, b in ipairs(f.buttons) do if not b.template then b.w, b.h, b.icon = 37, 37, b:CreateTexture() Template(Style(b)) end end
end

---- what a check asks ----
function by(t) local o = {} for i, m in ipairs(t.cut) do o[i] = tostring(m.file):match("([^\\]+)%.tga$") or "theirs" end return table.concat(o, " ") end
function gone(f) for _, k in ipairs(NINE) do if f[k].shown then return false end end return not f.Center.shown end          -- ElvUI's nine are away
function square(f) for _, k in ipairs(NINE) do if not f[k].shown then return false end end return f.Center.shown end
function ours(f) local n = 0 for _, t in ipairs(f.regions) do if t.kind == "Texture" and not Theirs(f, t) and t.shown and (t.fill or tostring(t.file):find("BonhommeHUD")) then n = n + 1 end end return n end
function Theirs(f, t) if t == f.Center then return true end for _, k in ipairs(NINE) do if f[k] == t then return true end end return false end
function pieces(f, layer) local o = {} for _, t in ipairs(f.regions) do if t.kind == "Texture" and not Theirs(f, t) and t.shown and t.layer == layer and (t.fill or tostring(t.file):find("BonhommeHUD")) then o[#o + 1] = t end end return o end
function soft(f) return gone(f) and #pieces(f, "BACKGROUND") > 0 and #pieces(f, "BORDER") > 0 end
function plain(f) return square(f) and #pieces(f, "BACKGROUND") == 0 and #pieces(f, "BORDER") == 0 end
local X = { TOPLEFT = { 0, 1 }, TOPRIGHT = { 1, 1 }, BOTTOMLEFT = { 0, 0 }, BOTTOMRIGHT = { 1, 0 } }
-- where a picture lies in its frame, in pixels of the screen: left, bottom, right, top
function lies(t, f)
  local px = 768 / 2160 / f.scale
  local l, b, r, h
  for _, q in ipairs(t.points) do
    local at, rel, to, x, y = q[1], q[2], q[3], q[4], q[5]
    if rel ~= f then error("not on the frame") end
    local cx, cy = X[to][1] * f.w + x, X[to][2] * f.h + y
    if X[at][1] == 0 then l = cx else r = cx end
    if X[at][2] == 0 then b = cy else h = cy end
  end
  if not l then l = r - t.w end if not r then r = l + t.w end if not b then b = h - t.h end if not h then h = b + t.h end
  return l / px, b / px, r / px, h / px
end
function layout(f, layer) local o = {} for _, t in ipairs(pieces(f, layer)) do local l, b, r, h = lies(t, f) o[#o + 1] = ("%s %.3f %.3f %.3f %.3f"):format(t.file == "color" and "plain" or tostring(t.file):match("([^\\]+)%.tga$"), l, b, r, h) end return table.concat(o, "\n") end
function colour(f, layer) local o for _, t in ipairs(pieces(f, layer)) do local c = t.color or {} local s = ("%.3f %.3f %.3f %.4f"):format(c[1] or -1, c[2] or -1, c[3] or -1, t.alpha) if o and o ~= s then return "not one colour" end o = s end return o end
function edge(f) for _, t in ipairs(f.regions) do if t.kind == "Texture" and t.fill and t.color and t.sub == 1 then return t end end end
'''
INK = '%.3f %.3f %.3f 1.0000' % (8 / 255, 9 / 255, 26 / 255)


def on(extra='', build='StyleAll() MakeBags() MakeSheet() ElvUI[1].Bags:Layout()'):          # build: what ElvUI does at the login, its turn comes before ours
    w = s8(GAME + extra + 'do local f = CreateFrame("Frame") f:RegisterEvent("PLAYER_LOGIN") f:SetScript("OnEvent", function() %s end) end' % build)
    w.advance(8)
    return w


def ok(w):
    return w.ev('NS.Soft.lastError and (NS.Soft.lastError.where .. ": " .. NS.Soft.lastError.text)')


def boxes(w, frame, layer):
    out = []
    for line in filter(None, w.ev('layout(%s, "%s")' % (frame, layer)).split('\n')):
        k = line.split(' ')
        out.append((k[0],) + tuple(round(float(v), 2) for v in k[1:]))
    return out


def over(boxes_):          # how much of them lies over each other
    s = 0
    for i, a in enumerate(boxes_):
        for b in boxes_[i + 1:]:
            s += max(0, min(a[3], b[3]) - max(a[1], b[1])) * max(0, min(a[4], b[4]) - max(a[2], b[2]))
    return round(s, 1)


area = lambda bs: sum((b[3] - b[1]) * (b[4] - b[2]) for b in bs)                                      # noqa: E731

print('== 1. the ring pictures')
root = os.path.dirname(HERE)
arc = {}
for name in ('ArcTL', 'ArcTR', 'ArcBL', 'ArcBR', 'CutTL'):
    b = open(os.path.join(root, 'addons', 'BonhommeHUD', 'art', name + '.tga'), 'rb').read()
    wide, high = struct.unpack('<HH', b[12:16])
    arc[name] = [[b[18 + 4 * (y * wide + x) + 3] for x in range(wide)] for y in range(high)]
    check('1 %s: uncompressed, 32 bits, 16 by 16, all white' % name, (b[2], b[16], wide, high, set(b[18 + i] for i in range(0, 1024) if i % 4 != 3)), (2, 32, 16, 16, {255}))
tl = arc['ArcTL']
check('1 the ring is a sixth of the corner thick where it meets a line: 2 pixels of the 12 a corner has on a 4K screen',
      [round(sum(line) / 255 * 12 / 16, 1) for line in ([r[15] for r in tl], tl[15])], [2.0, 2.0])
check('1 the ring never reaches outside the disc it goes round', all(tl[y][x] <= arc['CutTL'][y][x] for y in range(16) for x in range(16)), True)
check('1 the other three are the same, turned over', (arc['ArcTR'] == [r[::-1] for r in tl], arc['ArcBL'] == tl[::-1], arc['ArcBR'] == [r[::-1] for r in tl[::-1]]), (True, True, True))
check('1 they are what tools/soft_art.py makes', subprocess.run([sys.executable, '-B', os.path.join(root, 'tools', 'soft_art.py'), '--check'], capture_output=True).returncode, 0)

print('== 2. a tooltip')
w = on()
check('2 no fault', ok(w), None)
w.run('Open(GameTooltip) GameTooltip.w, GameTooltip.h = 200, 100')
check("2 ElvUI's nine pictures are away, seven of ours are the ground and eight the edge", (w.ev('gone(GameTooltip)'), w.ev('#pieces(GameTooltip, "BACKGROUND")'), w.ev('#pieces(GameTooltip, "BORDER")')), (True, 7, 8))
check('2 no mask on any of it', w.ev('(function() for _, t in ipairs(GameTooltip.regions) do if #(t.cut or {}) > 0 then return false end end return true end)()'), True)
g, e = boxes(w, 'GameTooltip', 'BACKGROUND'), boxes(w, 'GameTooltip', 'BORDER')
W, H = 200 * .5333 * 2160 / 768, 100 * .5333 * 2160 / 768
check('2 the ground: nothing lies over anything else, and nothing is left out', (over(g), abs(area(g) - W * H) < 1), (0, True))
check('2 the edge: the same', over(e), 0)
corner = {b[0][-2:]: b for b in g if b[0].startswith('Cut')}
ring = {b[0][-2:]: b for b in e if b[0].startswith('Arc')}
check('2 a corner is 12 pixels, 8 units, and the ring lies on the disc', ([round(b[3] - b[1], 1) for b in corner.values()], [corner[c][1:] == ring[c][1:] for c in ('TL', 'TR', 'BL', 'BR')]), ([12.0] * 4, [True] * 4))
check('2 each quarter is in its own corner', ([round(v, 1) for v in corner['TL'][1:]], [round(v - W, 0) for v in corner['BR'][1:4:2]]), ([0.0, round(H - 12, 1), 12.0, round(H, 1)], [-12, 0]))
lines = sorted((round(min(b[3] - b[1], b[4] - b[2]), 2), round(max(b[3] - b[1], b[4] - b[2]), 0)) for b in e if b[0] == 'plain')
check('2 the four lines are two pixels thick and end where the rings begin', lines, sorted([(2.0, round(H - 24, 0))] * 2 + [(2.0, round(W - 24, 0))] * 2))
check("2 the ground has ElvUI's colour and its see-through, all of it", w.ev('colour(GameTooltip, "BACKGROUND")'), '0.000 0.000 0.000 0.7500')
check('2 the edge is ink', w.ev('colour(GameTooltip, "BORDER")'), INK)
w.run('GameTooltip.w, GameTooltip.h = 340, 420')
g = boxes(w, 'GameTooltip', 'BACKGROUND')
check('2 it grows: the pictures go with it, without a call', (over(g), abs(area(g) - 340 * 420 * (.5333 * 2160 / 768) ** 2) < 3), (0, True))
w.run('Close(GameTooltip) Open(GameTooltip, 3)')
check("2 a rare item: the edge has its blue, ElvUI's border stays away", (w.ev('colour(GameTooltip, "BORDER")'), w.ev('gone(GameTooltip)')), ('0.000 0.440 0.870 1.0000', True))
w.run('Close(GameTooltip) Open(GameTooltip)')
check('2 the next thing is no item: ink again', w.ev('colour(GameTooltip, "BORDER")'), INK)
w.run('Close(GameTooltip) Open(GameTooltip, nil, true)')
e, g = boxes(w, 'GameTooltip', 'BORDER'), boxes(w, 'GameTooltip', 'BACKGROUND')
check('2 someone with a health bar right under it: the two lower corners are square, the pieces still meet', (sorted(b[0] for b in e if b[0] != 'plain'), over(e), over(g), abs(area(g) - w.ev('GameTooltip.w * GameTooltip.h') * (.5333 * 2160 / 768) ** 2) < 3), (['ArcTL', 'ArcTR'], 0, 0, True))
w.run('Close(GameTooltip) Open(GameTooltip, 2)')
check('2 then an item, with the bar gone while the tooltip was away: four round corners', w.ev('#pieces(GameTooltip, "BORDER")'), 8)
w.run('ElvUI[1].Tooltip.db.healthBar.statusPosition = "TOP" Close(GameTooltip) Open(GameTooltip, nil, true)')
check('2 the bar set above it: the upper corners', sorted(b[0] for b in boxes(w, 'GameTooltip', 'BORDER') if b[0] != 'plain'), ['ArcBL', 'ArcBR'])
w.run('ElvUI[1].Tooltip.db.healthBar.statusPosition = "DISABLED" Close(GameTooltip) Open(GameTooltip, nil, true)')
check('2 the bar switched off: it is there but nobody sees it, all four are round', w.ev('#pieces(GameTooltip, "BORDER")'), 8)
w.run('Open(ShoppingTooltip1) ShoppingTooltip1.CompareHeader:Show()')
check('2 "Equipped" on the tooltip beside it: one shape, square where they meet', (sorted(b[0] for b in boxes(w, 'ShoppingTooltip1.CompareHeader', 'BORDER') if b[0] != 'plain'), sorted(b[0] for b in boxes(w, 'ShoppingTooltip1', 'BORDER') if b[0] != 'plain')),
      (['ArcTL', 'ArcTR'], ['ArcBL', 'ArcBR', 'ArcTR']))
g, e = boxes(w, 'ShoppingTooltip1', 'BACKGROUND'), boxes(w, 'ShoppingTooltip1', 'BORDER')
check('2 ... and there too the pieces meet and none lies over another', (over(g), over(e), abs(area(g) - w.ev('ShoppingTooltip1.w * ShoppingTooltip1.h') * (.5333 * 2160 / 768) ** 2) < 3), (0, 0, True))
check('2 it is 22 high, so its corners are a third of that, a whole number of pixels', [round(b[3] - b[1], 1) for b in boxes(w, 'ShoppingTooltip1.CompareHeader', 'BORDER') if b[0] != 'plain'], [11.0, 11.0])
w.run('ShoppingTooltip1.CompareHeader:Hide()')
check('2 it goes: round again', w.ev('#pieces(ShoppingTooltip1, "BORDER")'), 8)
w.run('Open(ItemRefTooltip) ItemRefTooltip:SetBackdropBorderColor(0.2, 0.8, 0.2, 0)')
check('2 a border made see-through: our edge is so too, the ground stays', (w.ev('colour(ItemRefTooltip, "BORDER")'), w.ev('colour(ItemRefTooltip, "BACKGROUND")')), ('0.200 0.800 0.200 0.0000', '0.000 0.000 0.000 0.7500'))
w.run('ItemRefTooltip:SetBackdropBorderColor(0, 0, 0)')
check('2 ... and back: ink', w.ev('colour(ItemRefTooltip, "BORDER")'), INK)
w.run('Late = Tip("SomeAddonTooltip") ElvUI[1].Tooltip:SetStyle(Late) Open(Late)')
check('2 a tooltip that ElvUI dresses later is soft at once', w.ev('soft(Late)'), True)
check('2 still no fault', ok(w), None)

print('== 3. what a tooltip costs')
w = on()
w.run('Open(GameTooltip, 3) Close(GameTooltip) Open(GameTooltip, nil, true) Close(GameTooltip)')
n = w.ev('made'), w.ev('masks'), w.ev('#GameTooltip.regions')
w.run('for i = 1, 1000 do local k = i % 4 Open(GameTooltip, k == 1 and 3 or k == 2 and 4 or nil, k == 3) Close(GameTooltip) end')
check('3 1,000 tooltips: not one picture or mask more', (w.ev('made') - n[0], w.ev('masks') - n[1], w.ev('#GameTooltip.regions') - n[2], ok(w)), (0, 0, 0, None))
COST = '(function() local a = ops Open(GameTooltip, %s) Close(GameTooltip) return ops - a end)()'
bare = on('noMasks = true ')          # the same without this file's work
cost = lambda what: w.ev(COST % what) - bare.ev(COST % what)                                         # noqa: E731
for x in (w, bare):
    x.ev(COST % 'nil')
check('3 one with nothing special: no call on a picture', cost('nil'), 0)
check("3 one of a rare item: the edge's eight pictures get its colour, and ink after it", cost('3'), 16)
first = cost('nil, true')
check('3 someone with a health bar after an item: the two lower corners and the three lines and the strip that reach into them, 4 and 4 times 3 calls', first, 16)
check('3 the next one with a health bar: none', cost('nil, true'), 0)
check('3 an item again: the same way back, and its colour', cost('3'), 32)
MEM = '''(function() local f = GameTooltip.scripts.OnShow collectgarbage() collectgarbage("stop")
  local a = collectgarbage("count") for i = 1, 1000 do f(GameTooltip) end local b = collectgarbage("count") collectgarbage("restart") return (b - a) * 1024 end)()'''
w.ev(MEM)          # the first time this Lua makes room for its own calls
mem = w.ev(MEM)
check('3 a thousand looks at the health bar leave nothing behind for the game to clean up', mem, 0)
check('3 nothing on every frame', w.ev('NS.Soft.frame.scripts.OnUpdate == nil and GameTooltip.scripts.OnUpdate == nil'), True)

print('== 4. bags and bank')
w = on()
BAG, SLOT = 'ElvUI[1].Bags.BagFrame', 'ElvUI[1].Bags.BagFrame.Bags[0][1]'
check('4 no fault', ok(w), None)
check('4 the window, the row of bags over it, the search box', [w.ev('soft(%s.%s)' % (BAG, k)) for k in ('ContainerHolder', 'editBox.backdrop')] + [w.ev('soft(%s)' % BAG)], [True] * 3)
check('4 the search box is 21 high: corners of a third, 7 units', {round(b[3] - b[1], 1) for b in boxes(w, BAG + '.editBox.backdrop', 'BORDER') if b[0] != 'plain'} <= {10.0, 11.0}, True)
check('4 a slot: icon, lights, the dark over what you do not search, all cut alike', [w.ev('by(%s.%s)' % (SLOT, k)) for k in ('icon', 'hover', 'pushed', 'searchOverlay', 'ItemContextOverlay', 'questIcon', 'newItemGlow', 'Center')], ['Round'] * 8)
check('4 what the game fills from an atlas is left alone', [w.ev('by(%s.%s)' % (SLOT, k)) for k in ('IconOverlay', 'JunkIcon')], ['', ''])
check('4 its square border is gone, ours is ink with the inside cut out', (w.ev('%s.TopEdge.alpha' % SLOT), w.ev('by(edge(%s))' % SLOT), w.ev('edge(%s).color[3]' % SLOT)), (0, 'Round Hole', 26 / 255))
w.run('ElvUI[1].Bags:UpdateSlotColors(%s, 4)' % SLOT)
check('4 an epic item in it: the edge is its purple', (w.ev('edge(%s).color[1]' % SLOT), w.ev('edge(%s).color[3]' % SLOT), w.ev('%s.TopEdge.alpha' % SLOT), w.ev('%s.Center.alpha' % SLOT)), (0.64, 0.93, 0, 0.5437))
w.run('ElvUI[1].Bags:UpdateSlotColors(%s)' % SLOT)
check('4 it is sold: ink', w.ev('edge(%s).color[1]' % SLOT), 8 / 255)
check('4 the shade of its cooldown has the same shape, in the colour ElvUI has for it', (str(w.ev('%s.Cooldown.swipe[1]' % SLOT)).split('\\')[-1], w.ev('%s.Cooldown.swipe[5]' % SLOT)), ('Round.tga', 0.6))
w.run('%s.Cooldown:SetSwipeTexture(BLANK, 0, 0, 0, 0.6)' % SLOT)
check('4 ... also after ElvUI writes it again', str(w.ev('%s.Cooldown.swipe[1]' % SLOT)).split('\\')[-1], 'Round.tga')
N = '(function() local n, all = 0, 0 for _, bag in pairs(ElvUI[1].Bags.BagFrame.Bags) do for _, s in ipairs(bag) do all = all + 1 if by(s.icon) == "Round" then n = n + 1 end end end return n .. " of " .. all end)()'
check('4 only the slots you have are softened, not all that ElvUI made', w.ev(N), '42 of 210')
n = w.ev('masks')
w.run('SIZES[2] = 18 ElvUI[1].Bags:Layout()')
check('4 a larger bag: its new slots too, and nothing is made twice', (w.ev(N), w.ev('masks') - n), ('48 of 210', 18))
check('4 the small buttons and a currency', [w.ev('by(%s.%s)' % (BAG, k)) for k in ('sortButton.n', 'stackButton.p', 'vendorGraysButton.d', 'currencyButton[1].n')], ['Round'] * 4)
check('4 a bag in the row over it, and what it is kept for', [w.ev('by(%s.ContainerHolder[1].%s)' % (BAG, k)) for k in ('icon', 'filterIcon')], ['Round'] * 2)
check('4 the bank has not been opened: its window is ready, its slots wait', (w.ev('soft(ElvUI[1].Bags.BankFrame)'), w.ev('by(ElvUI[1].Bags.BankFrame.Bags[0][1].icon)')), (True, ''))
w.run('combat = true ElvUI[1].Bags:Layout(true)')
check('4 it opens, in a fight for all that: soft, without a fault', (w.ev('by(ElvUI[1].Bags.BankFrame.Bags[0][1].icon)'), w.ev('by(ElvUI[1].Bags.BankFrame.Bags[4][1].icon)'), ok(w)), ('Round', '', None))
w = on('', '''ElvUI[1].Bags = nil
  ContainerFrame1 = Template(NewObject("Frame", "ContainerFrame1", UIParent), "Transparent") ContainerFrame1.w, ContainerFrame1.h, ContainerFrame1.shown = 180, 240, false
  local items = { BagSlot(ContainerFrame1), BagSlot(ContainerFrame1) } Item1, Item2 = items[1], items[2]
  function ContainerFrame1:EnumerateValidItems() return ipairs(items) end function ContainerFrame1:UpdateItems() end
  ContainerFrame2 = NewObject("Frame", "ContainerFrame2", UIParent)''')
check("4 the game's own bags, when ElvUI only dresses them: the window at once, the slots when it opens", (w.ev('soft(ContainerFrame1)'), w.ev('by(Item1.icon)')), (True, ''))
w.run('ContainerFrame1:Show() ContainerFrame1:UpdateItems()')
check('4 ... opened', (w.ev('by(Item1.icon)'), w.ev('by(Item2.icon)'), ok(w)), ('Round', 'Round', None))

print('== 5. the character sheet')
w = on()
check('5 no fault', ok(w), None)
check('5 the window and its right side', (w.ev('soft(CharacterFrame)'), w.ev('soft(CharacterFrame.RightPaneHost.backdrop)')), (True, True))
check('5 every slot you wear', [w.ev('by(Worn[%d].icon) .. "/" .. by(edge(Worn[%d]))' % (i, i)) for i in (1, 2, 3)], ['Round/Round Hole'] * 3)
w.run('Worn[1]:SetBackdropBorderColor(0.12, 1, 0, 1)')
check('5 a green helmet: a green edge', w.ev('edge(Worn[1]).color[2]'), 1)
check('5 the tabs on its side and over the stats', [w.ev('by(CharacterFrame.ModeTabs.Tabs[1].Icon)'), w.ev('by(CharacterFrame.ModeTabs.Tabs[1].SelectedTexture)'), w.ev('by(PaperDollSidebarTab1.Icon)')], ['Round'] * 3)
check('5 the tab whose icon the game fills from an atlas stays square, border and all', (w.ev('by(PaperDollSidebarTab4.Icon)'), w.ev('square(PaperDollSidebarTab4.backdrop) and PaperDollSidebarTab4.backdrop.TopEdge.alpha')), ('', 1))
check('5 the model keeps its square ground: its picture goes into the corners', w.ev('plain(CharacterModelScene.backdrop)'), True)
w.run('OpenFlyout(3)'); w.advance(0.1)
check('5 what you could wear instead: the panel and its buttons, a moment after they are made', (w.ev('soft(EquipmentFlyoutFrame.buttonFrame)'), w.ev('by(EquipmentFlyoutFrame.buttons[3].icon)')), (True, 'Round'))
w.run('OpenFlyout(5)'); w.advance(0.1)
check('5 more of them later', (w.ev('by(EquipmentFlyoutFrame.buttons[5].icon)'), ok(w)), ('Round', None))

print('== 6. off, on, dressed again, another screen')
w = on()
ALL = ['GameTooltip', 'ShoppingTooltip1.CompareHeader', BAG, BAG + '.editBox.backdrop', 'CharacterFrame', 'CharacterFrame.RightPaneHost.backdrop']
w.run('Open(GameTooltip, 3)')
w.clear(); w.slash('corners off')
check('6 off: every square border is back at once, nothing of ours is left', [w.ev('plain(%s)' % f) for f in ALL], [True] * len(ALL))
check("6 off: ElvUI's colours are as it gave them", (w.ev('GameTooltip.Center.alpha'), w.ev('GameTooltip.TopEdge.color[3]'), w.ev('CharacterFrame.Center.alpha')), (0.75, 0.87, 0.5437))
check('6 off: the slots too', (w.ev('by(%s.icon)' % SLOT), w.ev('%s.TopEdge.alpha' % SLOT), w.ev('by(Worn[1].icon)'), w.ev('%s.Cooldown.swipe[1]' % SLOT) == w.ev('BLANK')), ('', 1, '', True))
check('6 off: said, with how many', said(w, 'windows and tooltips: square'), True)
w.run('Close(GameTooltip) Open(GameTooltip, 4) Late = Tip("LateTooltip") ElvUI[1].Tooltip:SetStyle(Late) SIZES[1] = 16 ElvUI[1].Bags:Layout()')
check('6 off: what comes now is square too, and so are the colours', (w.ev('plain(GameTooltip)'), w.ev('GameTooltip.TopEdge.color[1]'), w.ev('plain(Late)'), w.ev('by(%s.Bags[1][16].icon)' % BAG)), (True, 0.64, True, ''))
n = w.ev('made'), w.ev('masks')
w.slash('corners on'); w.advance(1)
check('6 on again: soft, also what came meanwhile, in the colour it has now', ([w.ev('soft(%s)' % f) for f in ALL + ['Late']], w.ev('colour(GameTooltip, "BORDER")'), w.ev('by(%s.Bags[1][16].icon)' % BAG)), ([True] * (len(ALL) + 1), '0.640 0.210 0.930 1.0000', 'Round'))
w.run('for i = 1, 20 do NS.Soft.testOff = i % 2 == 1 or nil NS.Soft.Apply() end')
check('6 twenty times off and on: nothing made', (w.ev('made') - n[0], w.ev('masks') - n[1], w.ev('soft(CharacterFrame)')), (0, 0, True))
w.run('Template(CharacterFrame, "Transparent") Template(GameTooltip, "Transparent") Template(%s, "Default")' % BAG)
check("6 ElvUI dresses them again: its pictures stay away, the new ground is followed", ([w.ev('soft(%s)' % f) for f in ('CharacterFrame', 'GameTooltip', BAG)], w.ev('colour(%s, "BACKGROUND")' % BAG)), ([True] * 3, '0.100 0.100 0.100 1.0000'))
w.run('%s:SetBackdropColor(0.2, 0.3, 0.4, 0.9)' % BAG)
check('6 a colour set later', w.ev('colour(%s, "BACKGROUND")' % BAG), '0.200 0.300 0.400 0.9000')
w.run('Template(CharacterFrame, "NoBackdrop")')
check('6 its backdrop is taken away: ours goes too', (w.ev('#pieces(CharacterFrame, "BACKGROUND")'), w.ev('#pieces(CharacterFrame, "BORDER")')), (0, 0))
w.run('Template(CharacterFrame, "Transparent")')
check('6 ... and comes back with it', w.ev('soft(CharacterFrame)'), True)
w.run('for _, f in ipairs(created) do f.scale = 0.7 end ElvUI[1]:UIScale()'); w.advance(1)
px = 768 / 2160 / .7
e = boxes(w, 'CharacterFrame', 'BORDER')
check('6 another scale (the television): the lines are two of its pixels, a corner still 8 units', ({round(min(b[3] - b[1], b[4] - b[2]), 1) for b in e if b[0] == 'plain'}, {round(b[3] - b[1], 0) for b in e if b[0] != 'plain'}), ({2.0}, {round(8 / px)}))
w.run('CharacterFrame:Size(60, 18)')
check('6 a window that gets very small: its corners get smaller with it', {round((b[3] - b[1]) * px, 1) for b in boxes(w, 'CharacterFrame', 'BORDER') if b[0] != 'plain'} <= {round(round(6 / px) * px, 1)}, True)
check('6 no fault in all of that', ok(w), None)
w = on('', 'BonhommeHUDDB.cornersOff = true StyleAll() MakeBags() MakeSheet() ElvUI[1].Bags:Layout() Open(GameTooltip)')
check('6 off from the login: square', [w.ev('plain(%s)' % f) for f in ALL], [True] * len(ALL))
for name, setup in (('a client without masks', 'noMasks = true '), ('a ring picture that is not there yet (the game was not started again)', 'noArt = "ArcBR" '), ('a corner that is not there', 'noArt = "CutTL" ')):
    w = on(setup)
    n = w.ev('made')
    w.run('Open(GameTooltip, 3) Close(GameTooltip) Open(GameTooltip)')
    check('6 %s: all of it stays square, no fault' % name, ([w.ev('plain(%s)' % f) for f in ALL], w.ev('by(%s.icon)' % SLOT), w.ev('made') - n, ok(w)), ([True] * len(ALL), '', 0, None))
    w.clear(); w.slash('corners')
    check('6 %s: and /bhud corners says so' % name, said(w, 'start the game again'), True)

print('== 7. what can go wrong')
w = on('', '''StyleAll() MakeBags() MakeSheet() tries = 0 function CharacterFrame:CreateTexture() tries = tries + 1 error("this frame faults") end local b = ElvUI[1].Bags.BagFrame
  function b.sortButton:CreateMaskTexture() error("this one too") end function b.ContainerHolder:GetBackdropColor() error("and this one") end ElvUI[1].Bags:Layout()''')
check('7 a window that faults, before anything is drawn or in the middle of it, stays as ElvUI made it, and the fault is kept for /bhud check',
      (w.ev('plain(CharacterFrame)'), w.ev('plain(%s.ContainerHolder)' % BAG), any(t in str(ok(w)) for t in ('this frame faults', 'this one too', 'and this one'))), (True, True, True))
check('7 ... and harms nothing beside it', (w.ev('soft(CharacterFrame.RightPaneHost.backdrop)'), w.ev('by(Worn[1].icon)'), w.ev('soft(%s)' % BAG), w.ev('by(%s.icon)' % SLOT), w.ev('soft(GameTooltip)')), (True, 'Round', True, 'Round', True))
w.run('for i = 1, 5 do NS.Soft.Look() ElvUI[1].Bags:Layout() end')
check('7 ... and it is not tried again at every look', w.ev('tries'), 1)
w = on('', '''StyleAll()
  Forbidden = setmetatable({ IsForbidden = function() return true end, kind = "GameTooltip" }, { __index = function(_, k) touched = k error("a forbidden frame was touched: " .. tostring(k)) end })
  touched = nil
  ElvUI[1].Tooltip.SetStyle(ElvUI[1].Tooltip, Forbidden)
  CharacterFrame, PaperDollSidebarTab1, PolestarGuideFrame, Polestar = Forbidden, Forbidden, Forbidden, {}''')
check('7 a frame the game forbids: not one look at it beyond the question itself', (w.ev('touched'), ok(w)), (None, None))
w = on('', 'Hush = Tip("HushTooltip") Hush.w, Hush.h = SECRET, SECRET ElvUI[1].Tooltip:SetStyle(Hush) StyleAll()')
check('7 a tooltip whose size is secret: ElvUI leaves it undressed, and so do we', (w.ev('Hush.template'), w.ev('#Hush.regions'), ok(w)), (None, 0, None))
w.run('Open(GameTooltip) GameTooltip.w, GameTooltip.h = SECRET, SECRET GameTooltip:SetBackdropBorderColor(SECRET, SECRET, SECRET) ElvUI[1]:UIScale()'); w.advance(1)
check('7 a dressed one whose size and colour turn secret: the colour is handed on, no sum is made with either', (w.ev('GameTooltip.TopEdge.color[1] == SECRET'), w.ev('pieces(GameTooltip, "BORDER")[1].color[1] == SECRET'), ok(w)), (True, True, None))
w.run('GameTooltip:SetBackdropColor(SECRET, SECRET, SECRET, SECRET) GameTooltip.w, GameTooltip.h = 200, 100')
check('7 a secret ground', (w.ev('pieces(GameTooltip, "BACKGROUND")[1].alpha == SECRET'), ok(w)), (True, None))
w.run('GameTooltipStatusBar.IsShown = function() return SECRET end Close(GameTooltip) GameTooltip:Show()')
check('7 a health bar that does not say whether it is there: taken as not there', (w.ev('#pieces(GameTooltip, "BORDER")'), ok(w)), (8, None))
for name, setup in (('no ElvUI', 'ElvUI = nil '), ('an ElvUI without these parts', 'ElvUI[1].Tooltip, ElvUI[1].Bags = nil, nil '), ('parts of the wrong kind', 'ElvUI[1].Tooltip = { db = 5, SetStyle = 3 } ElvUI[1].Bags = { BagFrame = 7, BankFrame = {}, BagBar = { buttons = 3 }, Layout = "x" } CharacterFrame = { ModeTabs = 4, RightPaneHost = 5 } EquipmentFlyoutFrame = {} ')):
    w = on(setup, '')
    check('7 %s: no fault' % name, ok(w), None)

print('== 8. the quest guide')
GUIDE = '''Polestar = Polestar or {}
-- its window as its UI/GuideFrame.lua makes it (0.5.1): no ground, a view, a page in the view, and in the page the notice, which has no name
function MakeGuide()
  local f = NewObject("Frame", "PolestarGuideFrame", UIParent) f.w, f.h, PolestarGuideFrame = 260, 400, f
  local view = NewObject("ScrollFrame", nil, f) local page = NewObject("Frame", nil, view)
  Row = NewObject("Frame", nil, page) Row.Fill, Row.Rule = Row:CreateTexture(), Row:CreateTexture()          -- a row has some of the same parts
  Note = NewObject("Frame", nil, page) Note.w, Note.h, Note.shown = 260, 32, false
  Note.Fill, Note.Rule, Note.Text = Note:CreateTexture(), Note:CreateTexture(), {} Note.Fill:SetVertexColor(1, 0.58, 0, 0.1) Note.Rule:SetVertexColor(1, 1, 1, 0.08)
  for _, k in ipairs({ "Item", "Jump", "Later", "Close" }) do Note[k] = NewObject("Button", nil, Note) end
end
'''
w = on(GUIDE + 'MakeGuide()', '')
check('8 its notice ("Your bags are full.") has soft corners, and the line under it that would stick out of them is gone', (w.ev('by(Note.Fill)'), w.ev('Note.Rule.alpha'), ok(w)), ('SideL SideR', 0, None))
check('8 ... its colour and see-through are what the guide gave it', (w.ev('Note.Fill.color[2]'), w.ev('Note.Fill.alpha')), (0.58, 0.1))
check('8 ... no edge was put round it, and no row was taken for it', (w.ev('#Note.regions - #Note.Fill.cut'), w.ev('by(Row.Fill)')), (2, ''))
w.run('Note.Rule:SetVertexColor(1, 1, 1, 0.2) Note:Size(260, 60)')
check('8 ... another look, a longer text: followed', (w.ev('Note.Rule.alpha'), w.ev('Note.Fill.cut[1].w')), (0, 12))
w.slash('corners off')
check('8 off: square, with its line', (w.ev('by(Note.Fill)'), w.ev('Note.Rule.alpha')), ('', 1))
w = on(GUIDE, '')
check('8 a guide that is not made yet: no fault', ok(w), None)
w.run('MakeGuide() NS.Soft.Look()')
check('8 ... found at the next look', w.ev('by(Note.Fill)'), 'SideL SideR')
n = w.ev('masks'); w.run('for i = 1, 5 do NS.Soft.Look() end')
check('8 ... once', w.ev('masks') - n, 0)
for name, setup in (('no Polestar', 'Polestar = nil PolestarGuideFrame = nil '), ('a Polestar whose window is made another way', 'Polestar = {} PolestarGuideFrame = NewObject("Frame", "PolestarGuideFrame", UIParent) ')):
    w = on(setup)
    check('8 %s: nothing done, no fault' % name, (w.ev('NS.Windows.notice'), ok(w)), (None, None))

print("== 8b. the quest guide's own buttons and small windows, in the skin this addon offers it")
# As Polestar makes them (0.5.1): a face is a ground, an icon two units inside it, a light under the mouse and a cooldown (QoL/Buttons.lua, buildFace), and its border four lines
# that are coloured and shown at each paint (Theme.Border), see-through unless they say something: the mouse is on it, or the creature it targets is near (paintBorder). It hands
# the face to the skin's hook after a paint, but not after the green of a creature that comes near (3572). A toast and the flight timer are windows without a name for a painter
PIECES = GUIDE + r"""
KIT = { bare = function(f) f.psSkin.bg:Hide() for _, t in ipairs(f.psBorder or {}) do t:Hide() end for _, t in pairs(KIT.store(f)) do t:Hide() end end }
local stores = {}
function KIT.store(f) stores[f] = stores[f] or {} return stores[f] end
function KIT.fill(f) f.psSkin = f.psSkin or {} if not f.psSkin.bg then f.psSkin.bg = f:CreateTexture(nil, "BACKGROUND", nil, -7) end f.psSkin.bg:Show() return f.psSkin.bg end
function KIT.hideBorder(f) for _, t in ipairs(f.psBorder or {}) do t:Hide() end end
function Line4(f, r, g, b, a) if not f.psBorder then f.psBorder = {} for i = 1, 4 do f.psBorder[i] = f:CreateTexture(nil, "BORDER", nil, 7) end end for _, t in ipairs(f.psBorder) do t:SetVertexColor(r, g, b, a) t:Show() end end
function Spec() SPEC = SPEC or NS.Polestar.SkinSpec() return SPEC end
function Face(w, h, kind)
  local b = NewObject("Button", "PolestarTargetButton", UIParent) b.w, b.h, b.psKind = w, h or w, kind or "target"
  b.Bg = b:CreateTexture(nil, "BACKGROUND") b.Icon = b:CreateTexture(nil, "ARTWORK") b.Hl = b:CreateTexture(nil, "HIGHLIGHT") b.Cooldown = NewObject("Cooldown", nil, b) b.Cooldown.swipe = { "the game's" }
  b.Near, b.Flash = b:CreateTexture(nil, "BACKGROUND", nil, 1), b:CreateTexture(nil, "BACKGROUND", nil, 2)
  Paint(b) return b
end
function Edge4(b, hover) if hover then Line4(b, 0.2, 0.8, 0.9, 1) elseif b.near then Line4(b, 0.27, 0.88, 0.66, 1) else Line4(b, 0.89, 0.89, 0.96, 0.2) end end
function Handed(b, hover) if Spec().hooks and SPEC.hooks.actionButton then SPEC.hooks.actionButton(b, b.psKind, { ground = b.Bg, icon = b.Icon, highlight = b.Hl, cooldown = b.Cooldown, wash = b.Near, flash = b.Flash }, hover or false) end end
function Paint(b) if backing == "none" then b.Bg:Hide() else b.Bg:Show() b.Bg:SetVertexColor(8 / 255, 9 / 255, 26 / 255, 0.97) end Edge4(b) Handed(b) end
function Hover(b, on) Edge4(b, on) Handed(b, on) end
opacity = 0
function Base(f) f.bases = (f.bases or 0) + 1 if f.psBare then KIT.fill(f) return KIT.bare(f) end KIT.fill(f):SetVertexColor(8 / 255, 9 / 255, 26 / 255, opacity) Line4(f, 0.89, 0.89, 0.96, 0.08) end
function Toast(w, h) local f = NewObject("Frame", "PolestarFlightTimer", UIParent) f.w, f.h, f.shown = w, h, false PaintToast(f) return f end
function PaintToast(f) if Spec().paint and SPEC.paint.toast then SPEC.paint.toast(f, Base, KIT) else Base(f) end end
function Progress(f) local p = NewObject("Frame", nil, f) p.w, p.h = f.w - 2, 2 p.Track, p.Fill = p:CreateTexture(nil, "BACKGROUND"), p:CreateTexture(nil, "ARTWORK") f.Progress = p end
function lines(f) local n = 0 for _, t in ipairs(f.psBorder) do if t.shown then n = n + 1 end end return n end
function drawn(f, layer) local o = {} for _, t in ipairs(f.regions) do if t.kind == "Texture" and t.shown and t.layer == layer and t ~= f.Bg and t ~= f.Icon and t ~= f.Near and t ~= f.Flash and t.sub ~= -7 and not (t.layer == "BORDER" and t.sub == 7) then o[#o + 1] = t end end return o end
"""
edge = lambda f, layer='ARTWORK': (w.ev('#drawn(%s, %r)' % (f, layer)), w.ev('(function() local t = drawn(%s, %r)[1] return t and ("%%.2f %%.2f %%.2f %%.2f"):format(t.color[1], t.color[2], t.color[3], t.alpha) end)()' % (f, layer)))          # noqa: E731
INKED, GREEN, HOVER = (8, '0.03 0.04 0.10 1.00'), (8, '0.27 0.88 0.66 1.00'), (8, '0.20 0.80 0.90 1.00')
w = on(PIECES, ''); w.run('B = Face(38)')
check('8b the button of the creature to kill (square, a line of one pixel on his screenshots of 1.36.0): the corners of an icon, an ink edge of two pixels, its square ground and line gone',
      (edge('B'), w.ev('B.Bg.shown'), w.ev('lines(B)'), round(w.ev('NS.Windows.Radius(B)'), 2), ok(w)), (INKED, False, 0, 7.33, None))
check('8b ... a ground of the same colour and see-through in its place', w.ev('(function() local t = drawn(B, "BACKGROUND")[1] return ("%.3f %.2f"):format(t.color[1], t.alpha) end)()'), '0.031 0.97')
check('8b ... its picture, its light and the green over it end with those corners', [w.ev('by(B.%s)' % k) for k in ('Icon', 'Hl', 'Near', 'Flash')], ['SideL SideR'] * 4)
check('8b ... and the shade of its cooldown', str(w.ev('B.Cooldown.swipe[1]')).split('\\')[-1], 'Round.tga')
w.run('Hover(B, true)')
check('8b the mouse on it: the edge in the colour the guide gives it, no square line', (edge('B'), w.ev('lines(B)')), (HOVER, 0))
w.run('Hover(B, false) B.near = true Edge4(B)')
check('8b the creature is near: green, though the guide hands nothing over then', (edge('B'), w.ev('lines(B)')), (GREEN, 0))
w.run('B.near = false Edge4(B) made = 0 for i = 1, 20 do Paint(B) Hover(B, true) Hover(B, false) end')
check('8b painted again and again: ink, and no picture more', (edge('B'), w.ev('made')), (INKED, 0))
w.run('backing = "none" Paint(B)')
check('8b without a ground in the guide\'s settings: none of ours either', (w.ev('drawn(B, "BACKGROUND")[1].alpha'), w.ev('B.Bg.shown')), (0, False))
w.run('Line4(B, 0, 0, 0, 0)')
check('8b without a border there: no edge', (edge('B')[0], edge('B')[1].split()[-1]), (8, '0.00'))
w.run('backing = nil Paint(B)')
w.slash('corners off')
check('8b corners off: as the guide draws it, and it stays so at its next paint', [(w.ev('B.Bg.shown'), w.ev('lines(B)'), edge('B')[0], w.ev('by(B.Icon)'), w.ev('B.Cooldown.swipe[1]') == w.ev('B.Cooldown.swipe[1]') and 'Round' not in str(w.ev('B.Cooldown.swipe[1]')), w.run(again)) for again in ('Paint(B) Hover(B, true) Hover(B, false)', '')], [(True, 4, 0, '', True, None)] * 2)
w.slash('corners on')
check('8b ... on again', (edge('B'), w.ev('lines(B)'), w.ev('by(B.Icon)')), (INKED, 0, 'SideL SideR'))
w.run('SPEC.onLeave("bonhomme") B.Bg:Show() Edge4(B)')
check('8b another skin is picked in the guide: nothing of ours is left on it, also after the corners are switched', (edge('B')[0], w.ev('lines(B)'), w.ev('by(B.Icon)'), w.slash('corners off'), w.slash('corners on'), edge('B')[0], w.ev('lines(B)')), (0, 4, '', None, None, 0, 4))
w.run('Paint(B)')
check('8b ... and this one again', (edge('B'), w.ev('lines(B)')), (INKED, 0))
w.run('L = Face(180, 34, "targetRow")')
check('8b a row of the guide\'s list: the same, its corners a fifth of its height', (edge('L'), round(w.ev('NS.Windows.Radius(L)'), 2), w.ev('by(L.Near)')), (INKED, 6.67, 'SideL SideR'))

w = on(PIECES, ''); w.run('T = Toast(220, 34) Progress(T) T:Show()')
check('8b the flight timer: the corners of a window and an ink edge, its square line gone; no ground, as you have it', (edge('T', 'BORDER'), w.ev('lines(T)'), w.ev('drawn(T, "BACKGROUND")[1].alpha'), round(w.ev('NS.Windows.Radius(T)'), 2), ok(w)), (INKED, 0, 0, 8, None))
check('8b ... the line along its foot ends in the lower corners', (w.ev('by(T.Progress.Track)'), w.ev('by(T.Progress.Fill)'), w.ev('T.Progress.Fill.cut[1].w')), ('CutBL CutBR',) * 2 + (8,))
w.run('opacity = 0.9 PaintToast(T)')
check('8b ... with a ground: that is round too', (w.ev('drawn(T, "BACKGROUND")[1].alpha'), w.ev('T.psSkin.bg.shown'), w.ev('lines(T)')), (0.9, False, 0))
w.run('T.psBare = true PaintToast(T)')
check('8b ... made see-through altogether there: nothing', (edge('T', 'BORDER')[0], w.ev('#drawn(T, "BACKGROUND")'), w.ev('lines(T)')), (0, 0, 0))
w.run('T.psBare = nil PaintToast(T)')
w.slash('corners off')
check('8b ... corners off: as the guide draws it', (edge('T', 'BORDER')[0], w.ev('lines(T)'), w.ev('T.psSkin.bg.shown'), w.ev('by(T.Progress.Fill)')), (0, 4, True, ''))
w.run('PaintToast(T)')
check('8b ... also at its next paint', (edge('T', 'BORDER')[0], w.ev('lines(T)')), (0, 4))
w.slash('corners on')
check('8b ... on again', (edge('T', 'BORDER'), w.ev('lines(T)')), (INKED, 0))
w.run('SPEC.onLeave("bonhomme") Base(T)')
check('8b another skin is picked: the timer is as that one draws it, the line along its foot too', (edge('T', 'BORDER')[0], w.ev('lines(T)'), w.ev('by(T.Progress.Fill)')), (0, 4, ''))
w = on(PIECES, ''); w.run('Spec()')
check('8b a button made another way, or none: no fault, and never an error to the guide, which would switch the skin off', (w.ev('(pcall(SPEC.hooks.actionButton, NewObject("Button"), "launcher", {}, false))'), w.ev('(pcall(SPEC.hooks.actionButton, NewObject("Button"), "item", nil, false))'), w.ev('(pcall(SPEC.hooks.actionButton, nil))'), ok(w)), (True, True, True, None))
# the four lines are the one thing read past what Polestar promises
REAL4 = ' local whole = Line4 function Line4(f, ...) f.psBorder = f.lines whole(f, ...) f.lines, f.psBorder = f.psBorder, nil %s end function lines(f) local n = 0 for _, t in ipairs(f.lines) do if t.shown then n = n + 1 end end return n end '
for what, kept in (('no longer there', ''), ('one frame now, not four lines', 'f.psBorder = NewObject("Frame")'), ('there by name', 'f.psBorder = { top = f.lines[1] }'), ('empty', 'f.psBorder = {}')):
    w = on(PIECES.replace('for _, t in ipairs(f.psBorder or {}) do t:Hide() end', '') + REAL4 % kept, ''); w.run('B = Face(38) T = Toast(220, 34) Progress(T) T:Show() Hover(B, true) Hover(B, false) PaintToast(T)')
    check('8b a later Polestar whose lines are %s: the button and the timer as the guide draws them, whole' % what,
          (edge('B')[0], w.ev('lines(B)'), w.ev('B.Bg.shown'), w.ev('by(B.Icon)'), edge('T', 'BORDER')[0], w.ev('lines(T)'), w.ev('T.psSkin.bg.shown'), w.ev('by(T.Progress.Fill)'), ok(w)), (0, 4, True, '', 0, 4, True, '', None))
for what, how in (('switched off in the guide', 'Polestar.Theme = Polestar.Theme or {} function Polestar.Theme.WindowBorder() return false, 0 end'), ('never wanted on this one', 'bare = true')):
    w = on(PIECES + ' opacity = 0.9 ' + how + ' ', ''); w.run('Line4 = function() end local f = NewObject("Frame", "PolestarFlightTimer", UIParent) f.w, f.h, f.psNoBorder = 220, 34, bare T = f PaintToast(f)')
    check('8b a small window whose border is %s: its ground is round, and no edge' % what, (w.ev('drawn(T, "BACKGROUND")[1].alpha'), w.ev('T.psSkin.bg.shown'), edge('T', 'BORDER')[1].split()[-1], round(w.ev('NS.Windows.Radius(T)'), 2), ok(w)), (0.9, False, '0.00', 8, None))
w = on('noMasks = true ' + PIECES, ''); w.run('B = Face(38) T = Toast(220, 34)')
check('8b a client without masks: the guide\'s own look', (edge('B')[0], w.ev('lines(B)'), w.ev('B.Bg.shown'), edge('T', 'BORDER')[0], w.ev('lines(T)'), ok(w)), (0, 4, True, 0, 4, None))

print("== 9. nothing of it is written to anyone's saved settings")
SAVED = ('(function() local function d(t) if type(t) == "string" then return string.format("%q", t) elseif type(t) ~= "table" then return tostring(t) end local o = {} '
         'for k, v in pairs(t) do o[#o + 1] = "[" .. d(k) .. "]=" .. d(v) end table.sort(o) return "{" .. table.concat(o, ",") .. "}" end '
         'return d(ElvDB) .. d(ElvUI[1].db) .. d(ElvUI[1].private or {}) .. d(ElvUI[1].global or {}) .. d(ElvUI[1].Tooltip.db) .. d(ps) end)()')
ALL_OF_IT = 'StyleAll() MakeBags() MakeSheet() ElvUI[1].Bags:Layout() MakeGuide() NS.Soft.Look()'
without = on('noMasks = true ' + GUIDE, ALL_OF_IT).ev(SAVED)
w = on(GUIDE, ALL_OF_IT)
soft = w.ev(SAVED)
w.slash('corners off'); w.advance(5); w.slash('corners on'); w.advance(5)
w.run('Open(GameTooltip, 3) Close(GameTooltip)')
check('9 what ElvUI and Polestar save reads the same without it, with it, off and on again', (len(soft) > 1000, w.ev('by(Note.Fill)'), soft == without, w.ev(SAVED) == soft), (True, 'SideL SideR', True, True))
finish()
