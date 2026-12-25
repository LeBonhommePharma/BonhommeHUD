-- BonhommeHUD 1.35.0 (23 Dec 2026): Windows.lua, tooltips, bags, the character sheet and the quest guide's notice in the shape of the rest.
-- /bhud corners.
-- Soft.lua gave bars, buttons and
-- frames their corners and left the windows square; this file does those.
--
-- THE SHAPES. A window or a tooltip has a corner of 8 units (a third of its lower side when that is less) and an edge of two of the screen's own
-- pixels, in the design system's ink or in the colour ElvUI gives a border that says something (a rare item's tooltip is blue). Two pieces that
-- lie against each other are one shape: the corners between them stay square. A slot in a bag or on the character sheet is an icon as in
-- Soft.lua, and its edge keeps the colour of the item's quality.
--
-- HOW. No masks on a window: the game takes three on a picture and a window has four corners. ElvUI draws a window from nine pictures; they are
-- hidden and fifteen of ours lie in their place. The ground is three strips and four quarters of a disc. ElvUI's ground is see-through, so no two
-- of them may lie over each other, or that part would be darker: they meet along one line. The edge is four lines and four quarters of a ring.
-- They hang from the window's own corners, so a window or tooltip that changes its size needs nothing from us.
--
-- WHY HIDDEN, not see-through as in Soft.lua. A colour's alpha is the picture's own, so ElvUI's next colour would show a see-through picture
-- again. A hidden one stays hidden, its colour can be read at any time, and /bhud corners off has nothing to work out.
--
-- WHAT IT TOUCHES. Pictures on the screen while you play. Nothing of ElvUI's or Polestar's files or settings, no place, size, text or colour of a
-- window. /bhud corners off gives the square borders back at once.
--
-- WHAT IT COSTS. Nothing runs on every frame. A tooltip gets its fifteen pictures once. After that, one that opens costs a question to its
-- health bar; a new colour of its border eight calls more, a health bar that comes or goes sixteen.

local _, ns = ...
local S = ns.Soft
local W = { RADIUS = 8, PART = 1 / 3 }
ns.Windows = W
if type(S) ~= "table" or type(S.Icon) ~= "function" then return end
local Icon, Guard, Edge, Tint, Size, Secret = S.Icon, S.Guard, S.Edge, S.Tint, S.Size, S.Secret

local ART = "Interface\\AddOns\\BonhommeHUD\\art\\"
local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }
local AT = { TL = "TOPLEFT", TR = "TOPRIGHT", BL = "BOTTOMLEFT", BR = "BOTTOMRIGHT" }
local CORNERS = { "TL", "TR", "BL", "BR" }
local TOPS, BOTTOMS, FIRST = { TL = true, TR = true }, { BL = true, BR = true }, { TL = true }
local panels, tried, icons, count = {}, {}, {}, 0          -- a window's frame -> its panel; what was looked at once, faults too; the slots and buttons that Soft.lua has from here

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
local function E() local e = type(ElvUI) == "table" and ElvUI[1] return type(e) == "table" and e or {} end
local function Open(f) return type(f) == "table" and call(f.IsForbidden, f) ~= true end          -- one the game lets an addon touch
local function Shown(f) local v = call(f.IsShown, f) return not Secret(v) and v == true end
local function Named(name) local f = rawget(_G, name) return Open(f) and f or nil end

---- a window ----

local function Box(t, f, a, ax, ay, b, bx, by)          -- a and b are the same for a picture every time
	if t.ax == ax and t.ay == ay and t.bx == bx and t.by == by then return end
	t.ax, t.ay, t.bx, t.by = ax, ay, bx, by
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", f, a, ax, ay)
	t:SetPoint("BOTTOMRIGHT", f, b, bx, by)
end
local function Show(t, on) if on then t:Show() else t:Hide() end end

-- where each picture lies. A square corner is the strip's and the line's own: both reach into it, and the disc and the ring there go
local function Free(p, c) return not (p.square and p.square[c] or p.against and p.against[c]) end
local function Corner(p, i, c, r)
	local disc, ring, free = p.ground[3 + i], p.line[4 + i], Free(p, c)
	if disc.size ~= r then disc.size = r disc:SetSize(r, r) ring:SetSize(r, r) end
	if p.free[c] ~= free then p.free[c] = free Show(disc, free) Show(ring, free) end
	return free and r or 0
end
local function Shape(p)
	local f, r, e, g, l = p.frame, p.r, p.e, p.ground, p.line
	local tl, tr, bl, br = Corner(p, 1, "TL", r), Corner(p, 2, "TR", r), Corner(p, 3, "BL", r), Corner(p, 4, "BR", r)
	Box(g[1], f, "TOPLEFT", tl, 0, "TOPRIGHT", -tr, -r)
	Box(g[2], f, "TOPLEFT", 0, -r, "BOTTOMRIGHT", 0, r)
	Box(g[3], f, "BOTTOMLEFT", bl, r, "BOTTOMRIGHT", -br, 0)
	Box(l[1], f, "TOPLEFT", tl, 0, "TOPRIGHT", -tr, -e)
	Box(l[2], f, "BOTTOMLEFT", bl, e, "BOTTOMRIGHT", -br, 0)
	Box(l[3], f, "TOPLEFT", 0, -math.max(tl, e), "BOTTOMLEFT", e, math.max(bl, e))
	Box(l[4], f, "TOPRIGHT", -e, -math.max(tr, e), "BOTTOMRIGHT", 0, math.max(br, e))
end
local function Ground(p, r, g, b, a)
	if not Secret(r) and type(r) ~= "number" then return end
	if not Secret(a) and type(a) ~= "number" then a = 1 end
	for _, t in ipairs(p.ground) do t:SetVertexColor(r, g, b, a) end
end
-- the edge: Soft's Tint picks ink or the border's own colour, and a border that is see-through or not there at all gives an edge that is so too
local function Line(p, r, g, b, a)
	p.fade = not Secret(a) and type(a) == "number" and a or 1
	Tint(p, r, g, b)
end
local function Bare(a) return nil, nil, nil, (Secret(a) or type(a) ~= "number" or a > 0) and 1 or 0 end          -- no border of its own: ink, where there is a ground
local function Radius(p)
	local r, w, h = W.RADIUS, Size(p.frame)
	if w and p.icon then r = math.min(w, h) * S.PART
	elseif w and not p.whole then r = math.min(r, w * W.PART, h * W.PART) end
	return math.max(ns.Round.Whole(p.frame, r), p.e)
end
local function Draw(p)
	p.e = Edge(p.frame)
	p.r = Radius(p)
	Shape(p)
	Ground(p, p.color())
	Line(p, p.border())
	for i = 1, 3 do p.ground[i]:Show() end
	for i = 1, 4 do p.line[i]:Show() end
end
local function Fit(p)
	local on = p.on and not p.bare and not p.broken
	if on and not Guard("drawing a window", Draw, p) then p.broken, on = true, false end          -- it stays as ElvUI made it
	if not on then
		for _, list in ipairs({ p.ground, p.line }) do for _, t in ipairs(list) do t:Hide() end end
		p.free = {}
	end
	for _, t in ipairs(p.theirs) do Show(t, not on and not p.bare) end
	if p.lent then p.quiet = true for t, shown in pairs(p.lent) do Show(t, shown and not on) end p.quiet = nil end
	if p.shade then p.shade(on) end
	for _, name in ipairs({ "iborder", "oborder" }) do local t = p.frame[name] if type(t) == "table" then t:SetAlpha(on and 0 or 1) end end          -- ElvUI's thick borders have two more
end

local function Picture(p, list, layer, sub, name)
	local t = p.frame:CreateTexture(nil, layer, nil, sub)
	if name then t:SetTexture(ART .. name .. ".tga", "CLAMP", "CLAMP") else t:SetColorTexture(1, 1, 1, 1) end
	t:Hide()
	list[#list + 1] = t
	return t
end
-- p.frame, p.theirs: the pictures that go. p.color(), p.border(): what colour the ground and the border have now
local function Build(p, layer, sub)
	p.ground, p.line, p.free, p.on = {}, {}, {}, S.On()
	for _ = 1, 3 do Picture(p, p.ground, layer, sub) end
	local over, high = p.icon and "ARTWORK" or "BORDER", p.icon and 7 or 0          -- on a button the edge lies over its picture
	for _ = 1, 4 do Picture(p, p.line, over, high) end
	for _, c in ipairs(CORNERS) do
		for _, t in ipairs({ Picture(p, p.ground, layer, sub, "Cut" .. c), Picture(p, p.line, over, high, "Arc" .. c) }) do t:SetPoint(AT[c], p.frame, AT[c], 0, 0) end
	end
	local line = p.line
	p.edge = { SetVertexColor = function(_, r, g, b) for _, t in ipairs(line) do t:SetVertexColor(r, g, b, p.fade) end end }          -- Soft's Tint knows one edge
	panels[p.frame], count = p, count + 1
	Fit(p)
	if not p.whole and type(p.frame.HookScript) == "function" then
		p.frame:HookScript("OnSizeChanged", function() if p.on and p.e and p.r ~= Radius(p) then Guard("a window's size", Fit, p) end end)
	end
	return p
end

-- a frame with a backdrop. square: the corners that stay so. whole: 8 units whatever its size is now (a tooltip has none until it opens)
local function Panel(f, square, whole)
	if not Open(f) or tried[f] then return Open(f) and panels[f] or nil end
	if not S.Able() or type(f.SetBackdrop) ~= "function" or type(f.Center) ~= "table" or type(f.CreateTexture) ~= "function" or type(hooksecurefunc) ~= "function" then return end
	tried[f] = true
	local p = { frame = f, square = square, whole = whole, theirs = {}, color = function() return f:GetBackdropColor() end }
	local function none() return f.backdropInfo and not f.backdropInfo.edgeFile end          -- a ground without a border
	function p.border()
		if none() then return Bare((select(4, f:GetBackdropColor()))) end
		return f:GetBackdropBorderColor()
	end
	for _, name in ipairs(NINE) do local t = f[name] if type(t) == "table" and Shown(t) then p.theirs[#p.theirs + 1] = t end end
	p.bare = f.backdropInfo == nil
	local layer, sub = call(f.Center.GetDrawLayer, f.Center)
	Build(p, type(layer) == "string" and layer or "BACKGROUND", type(sub) == "number" and sub or 0)
	-- ElvUI writes these again whenever it dresses the window anew
	local function border() Line(p, p.border()) end
	hooksecurefunc(f, "SetBackdropColor", function(_, r, g, b, a)
		if not p.on then return end
		Guard("following a ground", Ground, p, r, g, b, a)
		if none() then Guard("following a border", border) end
	end)
	hooksecurefunc(f, "SetBackdropBorderColor", function() if p.on then Guard("following a border", border) end end)
	hooksecurefunc(f, "SetBackdrop", function()          -- a window whose backdrop is taken away has no ground of ours either
		local bare = f.backdropInfo == nil
		if bare ~= p.bare then p.bare = bare Guard("a window's backdrop", Fit, p) end
	end)
	return p
end
W.Panel = Panel          -- 1.37.0: for a window of our own (Prices.lua)

---- tooltips ----

-- p lies against another piece while that is there: where() says which of p's corners are between them
local function Against(p, other, where)
	if p.tied or not Open(other) or type(other.HookScript) ~= "function" then return end
	p.tied = true
	local function look()
		local now = Shown(other) and where() or nil
		if now == p.against then return end
		p.against = now
		if p.on and not p.bare and not p.broken then Shape(p) end
	end
	local function again() Guard("the corners between two pieces", look) end
	other:HookScript("OnShow", again)
	other:HookScript("OnHide", again)
	p.frame:HookScript("OnShow", again)          -- the bar can go while the tooltip is away, and then its own OnHide stays silent
	again()
end
-- ElvUI hangs the health bar of whoever you point at right under the tooltip, or over it
local function Bar()
	local db = type(E().Tooltip) == "table" and E().Tooltip.db
	local bar = type(db) == "table" and db.healthBar
	local at = type(bar) == "table" and bar.statusPosition or "BOTTOM"
	return at == "TOP" and TOPS or at == "BOTTOM" and BOTTOMS or nil
end
local function Tooltip(tt)
	if panels[tt] or not Open(tt) or not tt.template then return end          -- without a template ElvUI left it alone (its size is one of the game's secrets)
	local p = Panel(tt, nil, true)
	if p and tt == rawget(_G, "GameTooltip") then Against(p, tt.StatusBar or rawget(_G, "GameTooltipStatusBar"), Bar) end
end
-- "Equipped", the small header on the left of a tooltip that opens beside another to compare with
local function Header(tt)
	local head = panels[tt] and tt.CompareHeader
	if not Open(head) or not head.template then return end
	Panel(head, BOTTOMS)
	Against(panels[tt], head, function() return FIRST end)
end
local function Tooltips()
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip" }) do
		local tt = Named(name)
		if tt then Guard("a tooltip", Tooltip, tt) Guard("a tooltip's header", Header, tt) end
	end
end

---- slots and small buttons ----

local function List(...)          -- without holes: Soft goes down the list until it ends
	local out = {}
	for i = 1, select("#", ...) do local t = select(i, ...) if type(t) == "table" then out[#out + 1] = t end end
	return out
end
-- a picture the game fills from one of its atlases: a mask can go wrong on it, so what has one as its icon stays square
local function Atlas(t) local a = type(t) == "table" and call(t.GetAtlas, t) return a ~= nil and a ~= false and (Secret(a) or a ~= "") end
-- owner: the button. host: the frame with ElvUI's border. pictures: all that fills it. cd: the shade of its cooldown
local function Small(owner, host, pictures, cd)
	if icons[owner] or not Open(owner) or not Open(host) or not host.template or not S.Able() then return end
	icons[owner] = true
	Icon(owner, host, host, pictures, cd and function() return cd end)
end
local function Slot(b)
	if not Open(b) or icons[b] then return end
	local name = call(b.GetName, b)
	local cd = b.Cooldown or type(name) == "string" and rawget(_G, name .. "Cooldown") or nil
	Small(b, b, function()
		return List(b.icon, b.hover, b.pushed, b.checked, b.searchOverlay, b.ItemContextOverlay, b.questIcon or b.IconQuestTexture, b.newItemGlow, b.keyringTexture, b.selectedTexture, b.EmptyBagIcon)
	end, cd)
	if b.filterIcon and b.filterIcon.FilterBackdrop then          -- what a bag is kept for, drawn small on it
		Small(b.filterIcon.FilterBackdrop, b.filterIcon.FilterBackdrop, function() return List(b.filterIcon) end)
	end
end
local function Tool(b)          -- sort, stack, sell: a picture that is the button's own
	if not Open(b) then return end
	Small(b, b, function() return List(call(b.GetNormalTexture, b), call(b.GetPushedTexture, b), call(b.GetDisabledTexture, b), b.hover, b.pushed, b.icon or b.Icon) end)
end
local function Tab(tab)          -- ElvUI draws the border of these on a frame of its own
	if not Open(tab) or not Open(tab.backdrop) or Atlas(tab.Icon) then return end
	Small(tab, tab.backdrop, function() return List(tab.Icon, tab.HighlightTexture, tab.SelectedTexture, tab.TabGlow, tab.hover, tab.pushed, tab.checked) end)
end

---- bags ----

-- ElvUI makes 42 slots for every bag and 98 for every page of the bank and shows what is there: only a slot that has its place is softened
local function Slots(f)
	for _, bag in pairs(type(f.Bags) == "table" and f.Bags or {}) do
		if Open(bag) and Shown(bag) then
			for _, slot in ipairs(bag) do
				if not icons[slot] and Shown(slot) and call(slot.GetPoint, slot) then Guard("a bag slot", Slot, slot) end
			end
		end
	end
end
local function Bag(f)
	if not Open(f) then return end
	if not tried[f] then
		Guard("a bag", Panel, f)
		for _, key in ipairs({ "ContainerHolder", "BankTabs", "WarbandTabs" }) do
			local bar = f[key]
			if Open(bar) and not (key == "WarbandTabs" and E().Forever) then          -- made, but never shown on this client
				Guard("a row of bags", Panel, bar)
				for _, b in ipairs(bar) do Guard("a bag's button", Slot, b) end
			end
		end
		if Open(f.editBox) then Guard("the search box", Panel, f.editBox.backdrop) end
		for _, key in ipairs({ "stackButton", "sortButton", "bagsButton", "depositButton", "keyButton", "vendorGraysButton" }) do Guard("a bag's tool", Tool, f[key]) end
		for _, b in ipairs(type(f.currencyButton) == "table" and f.currencyButton or {}) do Guard("a currency", Tool, b) end
	end
	Slots(f)
end
-- the game's own bags, when ElvUI only dresses them
local function Plain(c)
	if not Open(c) or not c.template then return end
	local function slots()
		if type(c.EnumerateValidItems) ~= "function" then return end
		for _, b in c:EnumerateValidItems() do if not icons[b] then Guard("a bag slot", Slot, b) end end
	end
	if not tried[c] and Panel(c) and type(c.UpdateItems) == "function" then hooksecurefunc(c, "UpdateItems", function() Guard("a bag's slots", slots) end) end
	if Shown(c) then slots() end
end
local function Bags()
	local B = E().Bags
	if type(B) == "table" then
		Guard("the bags", Bag, B.BagFrame)
		Guard("the bank", Bag, B.BankFrame)
		for _, b in ipairs(type(B.BagBar) == "table" and type(B.BagBar.buttons) == "table" and B.BagBar.buttons or {}) do Guard("a bag on the bar", Slot, b) end
	end
	for i = 1, tonumber(rawget(_G, "NUM_CONTAINER_FRAMES")) or 13 do Guard("a bag of the game's", Plain, Named("ContainerFrame" .. i)) end
	Guard("a bag of the game's", Plain, Named("ContainerFrameCombinedBags"))
end

---- the character sheet ----

local function Flyout()          -- what you could wear in a slot instead
	local f = Named("EquipmentFlyoutFrame")
	if not f or not Open(f.buttonFrame) or not f.buttonFrame.template then return end
	Panel(f.buttonFrame)
	for _, b in ipairs(type(f.buttons) == "table" and f.buttons or {}) do Guard("a choice of gear", Slot, b) end
end
local function Sheet()
	local c = Named("CharacterFrame")
	if not c then return end
	Guard("the character sheet", Panel, c.template and c or c.backdrop)
	if Open(c.RightPaneHost) then Guard("the character sheet's right side", Panel, c.RightPaneHost.backdrop) end
	local worn = Named("PaperDollItemsFrame")
	for _, b in ipairs(worn and { worn:GetChildren() } or {}) do if Open(b) and b.template and b.icon then Guard("a slot you wear", Slot, b) end end
	for _, tab in ipairs(type(c.ModeTabs) == "table" and type(c.ModeTabs.Tabs) == "table" and c.ModeTabs.Tabs or {}) do Guard("a tab", Tab, tab) end
	for i = 1, 4 do Guard("a tab", Tab, Named("PaperDollSidebarTab" .. i)) end
	Guard("the button of the right side", Tool, c.RightPaneToggleButton)
	Guard("the choice of gear", Flyout)
end

---- the quest guide (Polestar) ----
-- Its window has no ground and no border in the look you use, so there is nothing to round: that belongs in the skin this addon offers it (Polestar.lua).
-- What shows a square is the notice in it ("Your bags are full."): one white picture, coloured, with a line under it (its UI/GuideFrame.lua, banner).
-- That frame has no name, so it is found by what it holds

local function Notice(f, deep)
	if not Open(f) then return end
	if type(f.Fill) == "table" and type(f.Rule) == "table" and type(f.Later) == "table" and type(f.Jump) == "table" and type(f.Close) == "table" then return f end
	for _, c in ipairs(deep > 0 and type(f.GetChildren) == "function" and { f:GetChildren() } or {}) do
		local found = Notice(c, deep - 1)
		if found then return found end
	end
end
local function Guide()
	local f = W.notice == nil and type(rawget(_G, "Polestar")) == "table" and Named("PolestarGuideFrame")
	local n = f and Notice(f, 5)
	if not n then return end
	W.notice = n
	local p = S.Strip(n, n.Fill, n.Rule, "the quest guide's notice")
	if p and type(hooksecurefunc) == "function" then hooksecurefunc(n.Rule, "SetVertexColor", function(self) if p.on then self:SetAlpha(0) end end) end          -- it is coloured again with each change of its look
end

-- Its own buttons (the creature to kill, a quest's item, the rows of its list) and its small windows (the flight timer, an alert) come from the skin this
-- addon offers it: its Skin API hands a button over after each paint and lets a skin paint a small window (its docs/skins/reference.md: hooks.actionButton,
-- paint.toast). LP's screenshots of 1.36.0 had them square with a line of one pixel. A button gets the corners of an icon, a window those of a window. One
-- thing goes past what that page promises: the four lines of a border (frame.psBorder) are read, because their colour says that a creature is near.
-- A Polestar that keeps them another way keeps its own look: no shape of ours is laid over lines that this file does not know
local function Four(list) return type(list) == "table" and type(list[1]) == "table" and type(list[1].GetVertexColor) == "function" and type(list[4]) == "table" end
-- a window without those lines: has it none because none is wanted (Theme.WindowBorder and psNoBorder, both promised)?
local function None(f)
	local theme = type(rawget(_G, "Polestar")) == "table" and Polestar.Theme
	return f.psNoBorder == true or type(theme) == "table" and type(theme.WindowBorder) == "function" and not theme.WindowBorder()
end

-- a picture of the guide's that gives way to ours. It shows and hides it itself at each paint: that is kept, and it stays away while ours are there
local function Lend(p, t, colours)
	if p.lent[t] ~= nil then return end
	p.lent[t] = Shown(t)
	local function word(shown)
		return function()
			if p.quiet then return end
			p.lent[t] = shown
			if not p.on or p.bare or p.broken then return end
			if shown then p.quiet = true t:Hide() p.quiet = nil end
			if colours then Guard("a colour of the quest guide's", colours) end
		end
	end
	hooksecurefunc(t, "Show", word(true))
	hooksecurefunc(t, "Hide", word(false))
	if colours then hooksecurefunc(t, "SetVertexColor", function() if p.on and not p.bare and not p.broken then Guard("a colour of the quest guide's", colours) end end) end
end
local function Lines(p, list)
	if p.lines or not Four(list) then return end
	p.lines = list
	for i, t in ipairs(list) do Lend(p, t, i == 1 and function() Line(p, p.border()) end or nil) end
end
local function Piece(f, fill, lines, icon)
	local p = { frame = f, icon = icon, theirs = {}, lent = {}, guide = true }
	function p.color() local r, g, b, a = fill:GetVertexColor() return r, g, b, p.lent[fill] and a or 0 end
	-- a border of its own that is see-through says nothing: ink. One that is not is the mouse, or a creature that is near; none is none
	function p.border()
		local t = p.lines and p.lines[1]
		if not t or not p.lent[t] then return Bare(0) end
		local r, g, b, a = t:GetVertexColor()
		if Secret(a) or type(a) ~= "number" or a > 0 and a < 1 then return Bare(1) end
		if a <= 0 then return Bare(0) end
		return r, g, b, 1
	end
	Lend(p, fill, function() Ground(p, p.color()) end)
	Lines(p, lines)
	return p
end
local function Back(p)          -- this skin is in use again
	if not p.away then return end
	p.away, p.on = nil, S.On() or false
	if p.side then S.Set(p.side, true) end
	Fit(p)
end
local function May(f) return Open(f) and type(f.CreateMaskTexture) == "function" and S.Able() and type(hooksecurefunc) == "function" end

local SWIPE, WHITE = ART .. "Round.tga", "Interface\\Buttons\\WHITE8X8"          -- the guide leaves a cooldown the game's own shade: a flat black, 0.64 (Cooldown.xml)
function W.Button(b, _, parts)
	if panels[b] then Back(panels[b]) return end
	local fill = type(parts) == "table" and parts.ground
	if type(fill) ~= "table" or not May(b) or not Four(b.psBorder) then return end
	local p, cd = Piece(b, fill, b.psBorder, true), parts.cooldown
	if type(cd) == "table" and type(cd.SetSwipeTexture) == "function" then p.shade = function(on) cd:SetSwipeTexture(on and SWIPE or WHITE, 0, 0, 0, 0.64) end end
	Build(p, "BACKGROUND", -8)
	p.side = S.Sides(b, b, "the quest guide's button", function(add) for _, k in ipairs({ "icon", "highlight", "wash", "flash", "bar" }) do if type(parts[k]) == "table" then add(parts[k]) end end end)
end
-- the line that runs along the foot of the flight timer ends in its lower corners. The timer gets it after its first paint
local function Foot(p)
	local line = p.frame.Progress
	if p.side or type(line) ~= "table" or type(line.Track) ~= "table" or type(line.Fill) ~= "table" or type(line.CreateMaskTexture) ~= "function" then return end
	p.side = S.Sides(line, p.frame, "the quest guide's flight timer", function(add) add(line.Track) add(line.Fill) end, { BL = true, BR = true })
end
function W.Toast(f, kit)
	local p = panels[f]
	if not p then
		if f.psBare or not May(f) or type(kit) ~= "table" or type(kit.fill) ~= "function" or not Four(f.psBorder) and not None(f) then return end
		p = Piece(f, kit.fill(f), f.psBorder)
		Build(p, "BACKGROUND", -8)
		f:HookScript("OnShow", function() Guard("the quest guide's flight timer", Foot, p) end)
	end
	Back(p)
	Lines(p, f.psBorder)
	local bare = f.psBare and true or false
	if bare ~= (p.bare or false) then p.bare = bare Fit(p) end
	Foot(p)
end
function W.Leave()          -- another skin was picked in the guide: all of it goes
	for _, p in pairs(panels) do
		if p.guide and not p.away then
			p.away, p.on = true, false
			if p.side then S.Set(p.side, false) end
			Guard("a window", Fit, p)
		end
	end
end
function W.Radius(f) return panels[f] and panels[f].r end

---- on, off ----

function W.Apply()
	local on = S.On()
	for _, p in pairs(panels) do p.on = on and not p.away or false Guard("a window", Fit, p) end
end
local late
function W.Look()
	if not S.Able() then return end
	Tooltips()
	Bags()
	Sheet()
	Guard("the quest guide", Guide)
	if late or type(rawget(_G, "EquipmentFlyout_CreateButton")) ~= "function" then return end
	late = true          -- ElvUI dresses a new button right after it is made. The flyout itself is gone over on every frame, so nothing hangs there
	hooksecurefunc("EquipmentFlyout_CreateButton", function() C_Timer.After(0, function() Guard("the choice of gear", Flyout) end) end)
end
function W.Line()
	if not S.Able() then return end
	return ("windows and tooltips: %s, %d of them"):format(S.On() and "softened" or "square", count)
end

local function Hook(where, t, name, f)
	if type(t) == "table" and type(t[name]) == "function" and type(hooksecurefunc) == "function" then Guard(where, hooksecurefunc, t, name, f) end
end
Hook("the corners' switch", S, "Apply", W.Apply)
Hook("looking at the screen", S, "Look", function() Guard("looking at the windows", W.Look) end)
Hook("the tooltips", E().Tooltip, "SetStyle", function(_, tt) if tt and not panels[tt] then Guard("a tooltip", Tooltip, tt) end end)
Hook("the bags", E().Bags, "Layout", function(B, bank) if S.Able() then Guard("the bags", Bag, bank and B.BankFrame or not bank and B.BagFrame or nil) end end)
do          -- another screen has other pixels: the edge is worked out again once ElvUI has set its scale
	local waiting
	Hook("the scale", E(), "UIScale", function()
		if waiting then return end
		waiting = true
		C_Timer.After(0.5, function() waiting = nil S.Apply() end)
	end)
	local line = S.Line
	function S.Line() local more = W.Line() return line() .. (more and ". " .. more or "") end
end
