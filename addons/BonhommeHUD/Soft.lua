-- BonhommeHUD 1.34.0 (23 Dec 2026): Soft.lua, the rest of the screen in the shape Round.lua gave the buffs. /bhud corners.
-- ElvUI's own pieces too, not this addon's alone, so that the screen reads as one.
--
-- THE SHAPES. An icon (action buttons, the game's cooldown rows, the icon beside a cast bar) has a corner of a fifth of its side. A bar up to
-- 24 high ends in half circles: your own bar, swing, wand and cast bars, experience and the like, nameplates. A taller piece has a corner of a
-- fifth of its height, and a unit frame made of several (health, power, the strip under them) is one piece: only its outer corners are cut.
-- Every edge is two of the screen's own pixels of the design system's ink #08091A, or the colour ElvUI gives the border when that means something.
--
-- HOW. Masks, as in Round.lua. The game stretches a mask to its size and goes on with its last row past its edge, so a small one at each end
-- cuts a bar of any length (its own encounter timeline cuts a long line that way, and says that a picture takes three masks at most; none
-- has more than two of ours here). A picture the game draws in slices has them ended first (Whole). ElvUI's square border is made see-through
-- and an ink shape of ours lies behind the bar instead.
--
-- WHAT IT TOUCHES. Pictures on the screen while you play. Nothing of ElvUI's files or settings, no place, no size, no colour of a bar.
-- /bhud corners off puts the square borders back at once. Tooltips, bags and the character sheet are Windows.lua's. Overlord stays as it is.
--
-- WHAT IT COSTS. Nothing runs on every frame: a piece is cut when it is made and again when its size changes. /bhud corners test measures the
-- rest on your own screen: it switches this file on and off in turns and says what a frame took with and without.

local _, ns = ...
local S = { EVENTS = { "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }, PILL = 24, PART = 0.2, MOST = 8, INK = { 8 / 255, 9 / 255, 26 / 255 } }
ns.Soft = S

local ART = "Interface\\AddOns\\BonhommeHUD\\art\\"
local FILES = { "EndL", "EndR", "EndT", "EndB", "SideL", "SideR", "CutTL", "CutTR", "CutBL", "CutBR", "Hole", "HoleL", "HoleR", "Round", "ArcTL", "ArcTR", "ArcBL", "ArcBR" }
local PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
local pieces, count = {}, 0          -- the frame, bar or icon a piece belongs to -> the piece
local frames, dirty, waiting = {}, {}, false          -- ElvUI's unit frames, and what is to be looked at again in a moment

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then S.lastError = { where = where, text = tostring(err) } end
	return ok
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Number(v) if not Secret(v) and type(v) == "number" and v == v then return v end end
local function Size(r)
	local w, h = Number(call(r.GetWidth, r)), Number(call(r.GetHeight, r))
	if w and h and w > 0.5 and h > 0.5 then return w, h end
end
local function E() local e = type(ElvUI) == "table" and ElvUI[1] return type(e) == "table" and e or {} end
local function Edge(f) return ns.Round and ns.Round.Edge(f) or 1 end

-- can this client cut at all, and has it every picture? One that is missing (the game was not started again since the install) would leave a
-- hole in the screen or a black box, so then nothing is touched
local function Able()
	if S.able ~= nil then return S.able end
	local f, ok = CreateFrame("Frame"), true
	local m = call(f.CreateMaskTexture, f)
	for _, name in ipairs(FILES) do ok = ok and type(m) == "table" and call(m.SetTexture, m, ART .. name .. ".tga", "CLAMP", "CLAMP") == true end
	S.able = ok
	return ok
end
function S.On() return not S.testOff and type(ns.Round) == "table" and ns.Round.On() and Able() end

---- masks ----

local function Mask(frame, name, wrap)
	local m = frame:CreateMaskTexture()
	m:SetTexture(ART .. name .. ".tga", wrap or "CLAMP", wrap or "CLAMP")
	return m
end
-- where each one goes on what it cuts, and whether its size is a width, a height or both
local AT = { EndL = { "TOPLEFT", "BOTTOMLEFT", "w" }, EndR = { "TOPRIGHT", "BOTTOMRIGHT", "w" }, EndT = { "TOPLEFT", "TOPRIGHT", "h" }, EndB = { "BOTTOMLEFT", "BOTTOMRIGHT", "h" },
	CutTL = { "TOPLEFT" }, CutTR = { "TOPRIGHT" }, CutBL = { "BOTTOMLEFT" }, CutBR = { "BOTTOMRIGHT" } }
AT.SideL, AT.SideR = AT.EndL, AT.EndR
local SHAPE = { bar = { "EndL", "EndR" }, upright = { "EndT", "EndB" }, side = { "SideL", "SideR" } }
local function Masks(frame, over, names)
	local out = {}
	for _, name in ipairs(names) do
		local m, at = Mask(frame, name), AT[name]
		for i = 1, at[2] and 2 or 1 do m:SetPoint(at[i], over, at[i], 0, 0) end
		m.at, out[#out + 1] = at, m
	end
	return out
end
local function Give(masks, size)
	for _, m in ipairs(masks) do
		if m.at[3] == "w" then m:SetWidth(size) elseif m.at[3] == "h" then m:SetHeight(size) else m:SetSize(size, size) end
	end
end
-- the masks a picture has of ours: these and no others
local function Cut(p, picture, masks)
	local has = p.cut[picture]
	if has == masks then return end
	if has then for _, m in ipairs(has) do picture:RemoveMaskTexture(m) end end
	p.cut[picture] = nil
	if not masks then return end
	local n = type(picture.GetNumMaskTextures) == "function" and Number(call(picture.GetNumMaskTextures, picture)) or 0
	if n + #masks > 3 then return end          -- the game takes three
	for _, m in ipairs(masks) do picture:AddMaskTexture(m) end
	p.cut[picture] = masks
end

-- A picture that took one of the game's atlases can be drawn in slices, its two ends and its middle apart, and goes on that way with any other file:
-- SetAtlas loads the slices, only ClearTextureSlice ends them. Masks cut such a picture wrong: of the fill of your own bar they left a thin line
-- (LP's screenshot of 1.34.0, 23 Dec). ElvUI ends them too where it dresses this atlas (CooldownManager.lua). False: it is still in slices
local function Whole(t)
	if type(t) ~= "table" then return true end
	call(t.ClearTextureSlice, t)          -- without asking first: nothing says that the margins an atlas brought can be read
	for _, n in pairs({ call(t.GetTextureSliceMargins, t) }) do if (Number(n) or 0) ~= 0 then return false end end
	return true
end

---- ElvUI's square border ----

local function Same(a, r, g, b) return type(a) == "table" and Number(a[1]) and math.abs(a[1] - r) + math.abs((a[2] or 0) - g) + math.abs((a[3] or 0) - b) < 0.02 end
-- our edge: ink, or the colour of the border when ElvUI gave it one that says something (worn gear, threat)
local function Tint(p, r, g, b)
	local t, a = p.edge, p.see and 0.85 or 1
	if not t then return end
	if Secret(r) then t:SetVertexColor(r, g, b, a) return end
	local media = E().media or {}
	if not Number(r) or not Number(g) or not Number(b) or r + g + b < 0.3 or Same(media.bordercolor, r, g, b) or Same(media.unitframeBorderColor, r, g, b) then r, g, b = unpack(S.INK) end
	t:SetVertexColor(r, g, b, a)
end
local function Border(p, on)
	local f = p.host
	for _, r in ipairs(p.hide or {}) do r:SetAlpha(on and 0 or 1) end
	if not f then return end
	for _, name in ipairs(PIECES) do if f[name] then f[name]:SetAlpha(on and 0 or 1) end end
	for _, name in ipairs({ "iborder", "oborder" }) do if type(f[name]) == "table" then f[name]:SetAlpha(on and 0 or 1) end end          -- ElvUI's thick borders have two more
	if f.Center and not p.keep then
		if on and not p.ground then p.ground = Number(select(4, f:GetBackdropColor())) or 1 end
		f.Center:SetAlpha(on and 0 or p.ground or 1)
	end
end
local function Host(p)
	local f = p.host
	if not f or p.hooked or type(hooksecurefunc) ~= "function" then return end
	p.hooked = true
	-- ElvUI writes both again whenever it dresses the frame anew
	if type(f.SetBackdropBorderColor) == "function" then
		hooksecurefunc(f, "SetBackdropBorderColor", function(_, r, g, b) if p.on then Guard("following a border", function() Border(p, true) Tint(p, r, g, b) end) end end)
	end
	if type(f.SetBackdropColor) == "function" then
		hooksecurefunc(f, "SetBackdropColor", function(_, _, _, _, a)          -- a colour's alpha is the picture's own, so each new one would show it again
			p.ground = Number(a) or 1
			if p.on and not p.keep and f.Center then f.Center:SetAlpha(0) end
		end)
	end
end

---- a bar, or one part of a unit frame ----
-- p.box: what the fill lies in. p.out: the edge's outside as ElvUI has it. p.open: the corners that are free (nil: all four). p.r: their size
-- p.pictures(add): what is to be cut to the box

local ORDER = { "TL", "TR", "BL", "BR" }
local function FitBar(p, off)
	local w, h = Size(p.box)
	p.left = nil
	if not off and p.on then p.pictures(function(t) if not Whole(t) then p.left = true end end) end          -- one that cannot be cut right: the bar stays square
	if off or not p.on or p.left then
		for t in pairs(p.cut) do Cut(p, t, nil) end
		Border(p, false)
		if p.edge then p.edge:Hide() end
		return
	end
	if not w then return end
	local two, _, outer = Edge(p.owner), Size(p.out)
	local had = outer and p.out ~= p.box and math.min(math.max((outer - h) / 2, 0), 3) or 0          -- the border ElvUI left room for
	local grow = p.edge and math.max(two - had, 0) or 0
	local names, r, R
	if not p.open then
		-- 1.36.1: a portrait is an icon at any size. Its two sides are equal, and the game measures them with a rounding error: one that came out a hair
		-- higher than wide was taken for an upright bar and cut to a circle (LP's screenshots of 1.36.0, 23 Dec)
		if p.flat then local s = math.min(w, h) names, r, R = SHAPE.side, s * S.PART, (s + 2 * (had + grow)) * S.PART
		elseif h > w then names, r, R = SHAPE.upright, w / 2, w / 2 + had + grow
		elseif h <= S.PILL then names, r, R = SHAPE.bar, h / 2, h / 2 + had + grow
		else names, r, R = SHAPE.side, h * S.PART, (h + 2 * (had + grow)) * S.PART end
	else
		names = {}
		for _, c in ipairs(ORDER) do if p.open[c] then names[#names + 1] = "Cut" .. c end end
		if #names == 4 then names, r, R = SHAPE.side, h * S.PART, (h + 2 * (had + grow)) * S.PART
		else r = math.min(p.r or S.MOST, h / 2) R = r + had + grow end
	end
	r, R = math.min(r, math.max(w, h) / 2), math.min(R, math.max(w, h) / 2 + had + grow)
	local key = table.concat(names, " ")
	local set = p.sets[key]
	if not set then
		set = { inner = Masks(p.masker or p.owner, p.box, names), outer = p.edge and Masks(p.owner, p.edge, names) or nil }
		p.sets[key] = set
	end
	Give(set.inner, r)
	p.see = p.host and p.host.template == "Transparent"
	if p.edge then
		Give(set.outer, R)
		p.edge:ClearAllPoints()
		p.edge:SetPoint("TOPLEFT", p.out, "TOPLEFT", -grow, grow)
		p.edge:SetPoint("BOTTOMRIGHT", p.out, "BOTTOMRIGHT", grow, -grow)
		Cut(p, p.edge, set.outer)
		p.edge:Show()
		Tint(p, p.host and call(p.host.GetBackdropBorderColor, p.host))
	end
	Border(p, true)
	p.pictures(function(t) if type(t) == "table" and t ~= p.edge and type(t.AddMaskTexture) == "function" then Cut(p, t, set.inner) end end)
end

-- the pictures of a status bar and of the bars that lie in it (healing on its way, rested experience)
local function Of(bar, add, deep)
	add(call(bar.GetStatusBarTexture, bar))
	for _, r in ipairs({ bar:GetRegions() }) do if call(r.IsObjectType, r, "Texture") and not call(r.IsObjectType, r, "MaskTexture") then add(r) end end
	if (deep or 0) > 2 then return end
	for _, c in ipairs({ bar:GetChildren() }) do if c == bar.ClipFrame or call(c.IsObjectType, c, "StatusBar") then Of(c, add, (deep or 0) + 1) end end
end

local function Fit(p) Guard("cutting " .. p.what, p.fit, p) end
local function Add(key, p)
	p.cut, p.sets, p.on = {}, {}, S.On()
	pieces[key], count = p, count + 1
	Host(p)
	local sized = type(p.box.GetRegions) == "function" and p.box or p.owner          -- a picture has no OnSizeChanged; the border round it has
	sized:HookScript("OnSizeChanged", function() if p.on then if p.of then S.Later(p.of) else Fit(p) end end end)
	if not p.of then Fit(p) end          -- a part of a unit frame waits until its neighbours are known
	return p
end
local function Ink(frame, layer, sub)
	local t = frame:CreateTexture(nil, layer, nil, sub)
	t:SetColorTexture(1, 1, 1, 1)
	t:SetVertexColor(unpack(S.INK))
	return t
end

-- one of ElvUI's status bars in its backdrop. of: the unit frame it is a part of
local function Bar(bar, host, what, of)
	if type(bar) ~= "table" or type(host) ~= "table" or type(host.CreateMaskTexture) ~= "function" or not host.SetBackdrop then return end
	local p = pieces[bar]
	if p then return p end
	local texture = type(bar.GetRegions) ~= "function"          -- a flat portrait
	return Add(bar, { what = what, fit = FitBar, box = bar, out = host, host = host, owner = host, masker = not texture and bar or host, of = of, flat = texture, edge = Ink(host, "BACKGROUND", -8),
		pictures = function(add) if texture then add(bar) elseif call(bar.IsObjectType, bar, "StatusBar") then Of(bar, add) end end })
end

-- a bar that lies on another one, inside its border: its own ends are cut, the edge is the other one's
local function Inner(bar, what)
	if type(bar) ~= "table" or pieces[bar] or type(bar.CreateMaskTexture) ~= "function" then return end
	Add(bar, { what = what, fit = FitBar, box = bar, out = bar, owner = bar, pictures = function(add) Of(bar, add) end })
end

---- an icon ----

local function FitIcon(p, off)
	if off or not p.on then
		for t in pairs(p.cut) do Cut(p, t, nil) end
		Border(p, false)
		p.edge:Hide()
		if p.shade then p.shade:ClearAllPoints() p.shade:SetAllPoints(p.box) end
		return
	end
	local w, h = Size(p.box)
	if not w then w, h = 36, 36 end
	local e, g = Edge(p.owner), p.gap and Number(call(p.gap)) or 0
	p.edge:ClearAllPoints()
	p.edge:SetPoint("TOPLEFT", p.box, "TOPLEFT", g, -g)
	p.edge:SetPoint("BOTTOMRIGHT", p.box, "BOTTOMRIGHT", -g, g)
	-- the picture of the hole has 4 of its 64 pixels round it, so its own edge lies that much outside the icon's inside
	local x, y = e - (w - 2 * g - 2 * e) / 14, e - (h - 2 * g - 2 * e) / 14
	p.hole:ClearAllPoints()
	p.hole:SetPoint("TOPLEFT", p.edge, "TOPLEFT", x, -y)
	p.hole:SetPoint("BOTTOMRIGHT", p.edge, "BOTTOMRIGHT", -x, y)
	-- what the edge lies on ends under its middle: cut at its outside, a bright picture shone past the soft rim of the corners
	local under = p.under[1]
	under:ClearAllPoints()
	under:SetPoint("TOPLEFT", p.edge, "TOPLEFT", e / 2, -e / 2)
	under:SetPoint("BOTTOMRIGHT", p.edge, "BOTTOMRIGHT", -e / 2, e / 2)
	Cut(p, p.edge, p.ring)
	p.edge:Show()
	Tint(p, p.host and call(p.host.GetBackdropBorderColor, p.host))
	Border(p, true)
	if p.host and p.keep and p.host.Center then Cut(p, p.host.Center, p.under) end
	for _, t in pairs(p.pictures()) do if type(t) == "table" and type(t.AddMaskTexture) == "function" then Cut(p, t, p.under) end end          -- pairs: a button can lack one of them
	if p.shade then
		p.shade:ClearAllPoints()
		p.shade:SetPoint("TOPLEFT", p.box, "TOPLEFT", g, -g)
		p.shade:SetPoint("BOTTOMRIGHT", p.box, "BOTTOMRIGHT", -g, g)
	end
end
-- the shade that runs over an icon as its time does: in the icon's own shape, in the colours ElvUI has for it. The game takes no picture
-- without its four colours, so an icon whose cooldowns ElvUI leaves alone keeps the shade it has. p.game: what the game itself uses there
local ROUND, KINDS, shades = ART .. "Round.tga", { "swipe", "swipeCharge", "swipeLOC" }, {}
local SWIPE = "Interface\\HUD\\UI-HUD-CoolDownManager-Icon-Swipe"          -- the game's own shade on its cooldown rows
local function Shade(p)
	local e, cds = E(), { p.shades() }
	local db, own = call(e.CooldownData, e, cds[1])
	local colors, plain = type(own) == "table" and own.colors or type(db) == "table" and db.colors, type(e.media) == "table" and e.media.blankTex
	if type(colors) ~= "table" and p.game then colors, plain = { swipe = p.game() }, SWIPE end
	if type(colors) ~= "table" or not plain or type(hooksecurefunc) ~= "function" then return end
	for i, kind in ipairs(KINDS) do
		local cd, c = cds[i], colors[kind]
		if type(cd) == "table" and type(cd.SetSwipeTexture) == "function" and type(c) == "table" then
			if not shades[cd] then
				shades[cd] = true
				hooksecurefunc(cd, "SetSwipeTexture", function(self, file, ...) if p.on and file ~= ROUND then self:SetSwipeTexture(ROUND, ...) end end)
			end
			cd:SetSwipeTexture(p.on and ROUND or plain, c.r, c.g, c.b, c.a)
		end
	end
end
-- owner: the frame the icon is on. box: how large it is. host: the frame with ElvUI's border. gap: says how much of the box is left free round it
local function Icon(owner, box, host, pictures, shadesOf, gap, hide, game)
	if type(owner) ~= "table" or type(owner.CreateMaskTexture) ~= "function" then return end
	local p = pieces[owner]
	if p then Fit(p) return p end
	local edge = Ink(owner, "ARTWORK", 1)
	local whole, hole, under = Mask(owner, "Round", "CLAMPTOBLACKADDITIVE"), Mask(owner, "Hole"), Mask(owner, "Round", "CLAMPTOBLACKADDITIVE")
	whole:SetAllPoints(edge)
	p = { what = "an icon", fit = FitIcon, box = box, host = host, keep = host ~= nil, owner = owner, edge = edge, hole = hole, under = { under }, ring = { whole, hole },
		pictures = pictures, hide = hide, game = game, gap = gap, shades = shadesOf, shade = gap and shadesOf and shadesOf() or nil }
	Add(owner, p)
	if shadesOf then Guard("the shade of an icon", Shade, p) end
	return p
end

-- a frame round other pieces (the middle action bar's): its ground keeps its colour and its see-through, so no ink shape can lie behind it. Its edge is
-- two halves of a round frame, each cut by its own side of the outside and of the inside
local function FitPanel(p, off)
	FitBar(p, off)
	local w, h = Size(p.box)
	local on, e = p.on and not off and w and h > S.PILL and h <= w, Edge(p.owner)
	if not on then for _, t in ipairs(p.around or {}) do t:Hide() end return end
	if not p.around then
		p.around, p.rings = {}, {}
		for i, side in ipairs({ "L", "R" }) do
			local t, x = Ink(p.owner, "BORDER", 0), side == "L" and "LEFT" or "RIGHT"
			t:SetPoint("TOP" .. x, p.box, "TOP" .. x, 0, 0)
			t:SetPoint(side == "L" and "BOTTOMRIGHT" or "BOTTOMLEFT", p.box, "BOTTOM", 0, 0)
			local outside, inside = Mask(p.owner, "Side" .. side), Mask(p.owner, "Hole" .. side)
			outside:SetPoint("TOP" .. x, p.box, "TOP" .. x, 0, 0)
			outside:SetPoint("BOTTOM" .. x, p.box, "BOTTOM" .. x, 0, 0)
			p.around[i], p.rings[i] = t, { outside, inside }
		end
	end
	local k = (h - 2 * e) / 56          -- the picture of the inside has 4 of its 64 pixels above, below and outside, and is 14.64 of them wide
	for i, t in ipairs(p.around) do
		local outside, inside = p.rings[i][1], p.rings[i][2]
		local at, way = i == 1 and "TOPLEFT" or "TOPRIGHT", i == 1 and 1 or -1
		outside:SetWidth(h * S.PART)
		inside:ClearAllPoints()
		inside:SetPoint(at, p.box, at, way * (e - 4 * k), 4 * k - e)
		inside:SetSize(14.64 * k, 64 * k)
		Cut(p, t, p.rings[i])
		t:Show()
	end
end
local function Panel(f)
	if type(f) ~= "table" or type(f.CreateMaskTexture) ~= "function" or not f.SetBackdrop or pieces[f] then return end
	Add(f, { what = "a panel", fit = FitPanel, box = f, out = f, host = f, owner = f, keep = true, pictures = function(add) add(f.Center) end })
end

-- the head of each window of the damage meter: one flat picture, where ElvUI has dressed it. The game's own look is a shape already
local function Head(window)
	local t = type(window) == "table" and window.IsSkinned and window.Header
	if type(t) ~= "table" or pieces[t] or type(window.CreateMaskTexture) ~= "function" then return end
	Add(t, { what = "the damage meter", fit = FitPanel, box = t, out = t, owner = window, pictures = function(add) add(t) end })
end
local function Meter()
	local m = rawget(_G, "DamageMeter")
	if type(m) == "table" and type(m.ForEachSessionWindow) == "function" then m:ForEachSessionWindow(function(w) Guard("the damage meter", Head, w) end) end
end

-- a coloured strip without a border of its own, and the line under it that would stick out of its corners
function S.Strip(f, picture, rule, what)
	if not Able() or pieces[f] or type(f.CreateMaskTexture) ~= "function" then return end
	return Add(f, { what = what, fit = FitBar, box = f, out = f, owner = f, hide = { rule }, pictures = function(add) add(picture) end })
end
-- pictures on a frame that end with its corners, without an edge from here: a fifth of its lower side, or 8 units at the corners in open. One piece an owner
function S.Sides(owner, box, what, pictures, open)
	return pieces[owner] or Add(owner, { what = what, fit = FitBar, box = box, out = box, owner = owner, flat = not open, open = open, pictures = pictures })
end
function S.Set(p, on) p.gone, p.on = not on, on and S.On() or false Fit(p) end
S.Icon, S.Guard, S.Edge, S.Tint, S.Size, S.Secret, S.Able = Icon, Guard, Edge, Tint, Size, Secret, Able          -- for Windows.lua

---- which ----

local function Button(b)
	if not b.template or b.useMasque or b.template == "NoBackdrop" then return end          -- one that another addon shapes, or that has no border
	Icon(b, b, b, function() return { b.icon, b.hover, b.pushed, b.checked, b.Flash, b.SpellHighlightTexture } end, function() return b.cooldown, b.chargeCooldown, b.lossOfControlCooldown end)
end
-- the button that takes you off a flight or a vehicle. ElvUI puts a frame of its own behind it, a unit wider, and leaves the game's three pictures on it
local function Leave()
	local b = rawget(_G, "MainMenuBarVehicleLeaveButton")
	local back = type(b) == "table" and b.backdrop
	if type(back) ~= "table" then return end
	Icon(b, back, nil, function() return { call(b.GetNormalTexture, b), call(b.GetPushedTexture, b), b.hover } end, nil, nil, { back })
end
local function Buttons()
	Guard("the button off a flight", Leave)
	local AB = E().ActionBars
	if type(AB) ~= "table" then return end
	for b in pairs(type(AB.handledbuttons) == "table" and AB.handledbuttons or {}) do Guard("an action button", Button, b) end
	for _, bar in pairs(type(AB.handledBars) == "table" and AB.handledBars or {}) do if type(bar) == "table" then Guard("an action bar", Panel, bar.backdrop) end end
end

local function CastBar(c, button, icon)
	if type(c) ~= "table" then return end
	Bar(c, c.backdrop, "a cast bar")
	if type(button) == "table" and button.SetBackdrop then Icon(button, button, button, function() return { icon } end) end
end

-- a unit frame's parts, and which of their corners nothing lies against
local function Rect(f)
	local l, b, w, h = call(f.GetRect, f)
	if Number(l) and Number(b) and Number(w) and Number(h) and w > 0.5 and h > 0.5 then return { l = l, b = b, r = l + w, t = b + h } end
end
local function Shown(f) local v = call(f.IsShown, f) return not Secret(v) and v == true end

-- the map's tracking button (a magnifier). ElvUI has a place for it and the quest guide one for its star, and on LP's round map the one lay over a third of
-- the other. The star stays, since it stands where it was dragged to; the magnifier goes aside by as much as they overlap and the width of an edge,
-- and back when they don't. ElvUI's own point is read each time it writes one: nothing of it is saved
local glass
local function Pixels(f, k)
	local r, s = Rect(f), Number(call(f.GetEffectiveScale, f))
	if r and s then return { l = (r.l - (k or 0)) * s, r = (r.r - (k or 0)) * s, b = r.b * s, t = r.t * s }, s end
end
local function Seen(f) local v = call(f.IsVisible, f) return not Secret(v) and v == true end
local function Aside()
	local t, star, at, off = glass.t, glass.star, glass.at, 0
	if not at or call(InCombatLockdown) == true and call(t.IsProtected, t) == true then return end
	if S.On() and Seen(t) and Seen(star) then
		local seen = type(t.Button) == "table" and t.Button.StateTexture          -- what is seen of it is larger than the frame ElvUI places
		local a, s = Pixels(type(seen) == "table" and seen or t, glass.off)
		local b = Pixels(star)
		local gap = a and Edge(t) * s
		if a and b and a.l < b.r + gap and b.l < a.r + gap and a.b < b.t and b.b < a.t then
			off = (a.l + a.r < b.l + b.r and b.l - gap - a.r or b.r + gap - a.l) / s
		end
	end
	if math.abs(off - glass.off) < 0.01 then return end
	glass.off, glass.quiet = off, true
	t:ClearAllPoints()
	t:SetPoint(at[1], at[2], at[3], at[4] + off, at[5])
	glass.quiet = nil
end
local function Placed()          -- where ElvUI has it now. By one point, or it is not ElvUI's
	local p, rel, to, x, y = glass.t:GetPoint(1)
	glass.at, glass.off = call(glass.t.GetNumPoints, glass.t) == 1 and p and Number(x) and Number(y) and { p, rel, to, x, y } or nil, 0
end
local function Magnifier()
	local c, star = rawget(_G, "MinimapCluster"), rawget(_G, "PolestarMinimapButton")
	local t = type(c) == "table" and (c.Tracking or c.TrackingFrame)
	if type(t) ~= "table" or type(star) ~= "table" or type(t.GetPoint) ~= "function" or type(hooksecurefunc) ~= "function" then return end
	if not glass then
		glass = { t = t, star = star, off = 0 }
		Placed()
		local function again() Guard("the map's magnifier", Aside) end
		hooksecurefunc(t, "SetPoint", function() if not glass.quiet then Guard("the map's magnifier", Placed) again() end end)
		hooksecurefunc(t, "SetScale", again)
		for _, k in ipairs({ "SetPoint", "SetSize" }) do hooksecurefunc(star, k, again) end
		for _, f in ipairs({ t, star }) do for _, k in ipairs({ "OnShow", "OnHide" }) do f:HookScript(k, again) end end
	end
	Aside()
end

local function Unit(frame)
	local parts = {}
	local function part(bar, what)
		if type(bar) ~= "table" or type(bar.backdrop) ~= "table" then return end
		local p = Bar(bar, bar.backdrop, what, frame)
		if p and not p.watched and type(bar.HookScript) == "function" then
			p.watched = true
			bar:HookScript("OnShow", function() S.Later(frame) end)
			bar:HookScript("OnHide", function() S.Later(frame) end)
		end
		local rect = p and Shown(bar) and Shown(bar.backdrop) and Rect(bar.backdrop)
		if rect then parts[#parts + 1] = { p = p, rect = rect } end
	end
	part(frame.Health, "a health bar") part(frame.Power, "a power bar") part(frame.InfoPanel, "a unit frame's strip") part(frame.Portrait, "a portrait")
	local low, high
	for _, a in ipairs(parts) do low, high = math.min(low or a.rect.b, a.rect.b), math.max(high or a.rect.t, a.rect.t) end
	for _, a in ipairs(parts) do
		local r, open, n = a.rect, {}, 0
		for _, c in ipairs(ORDER) do
			local x, y = c:find("L") and r.l or r.r, c:find("T") and r.t or r.b
			open[c] = true
			for _, b in ipairs(parts) do
				local q = b.rect
				local holds = q.l <= r.l + 0.5 and q.r >= r.r - 0.5 and q.b <= r.b + 0.5 and q.t >= r.t - 0.5          -- a power bar set into the health bar is a piece of its own
				if b ~= a and not holds and x > q.l - 2 and x < q.r + 2 and y > q.b - 2 and y < q.t + 2 then open[c] = nil end
			end
			if open[c] then n = n + 1 end
		end
		a.p.open = n < 4 and open or nil
		a.p.r = math.min(S.MOST, (high - low) * S.PART)
		Fit(a.p)
	end
	CastBar(frame.Castbar, frame.Castbar and frame.Castbar.ButtonIcon and frame.Castbar.ButtonIcon.bg, frame.Castbar and frame.Castbar.ButtonIcon)
	if type(frame.AdditionalPower) == "table" then Bar(frame.AdditionalPower, frame.AdditionalPower.backdrop, "a mana bar") end
end
local function Plate(plate)
	if type(plate.Health) == "table" then Bar(plate.Health, plate.Health.backdrop, "a nameplate") end
	if type(plate.Power) == "table" then Bar(plate.Power, plate.Power.backdrop, "a nameplate's power bar") end
	if type(plate.Portrait) == "table" then Bar(plate.Portrait, plate.Portrait.backdrop, "a nameplate's portrait") end
	if type(plate.Castbar) == "table" then CastBar(plate.Castbar, plate.Castbar.Button, plate.Castbar.Icon) end
end
-- every frame ElvUI's unit frame library makes comes by here, at a login or later (a group, a nameplate)
local function Made(frame)
	if type(frame) ~= "table" then return end
	if frame.isNameplate then Guard("a nameplate", Plate, frame)
	else frames[frame] = true S.Later(frame) end
end

-- in a moment, once ElvUI is done with it: a unit frame, Meter, or true for the action bars
function S.Later(what)
	dirty[what] = true
	if waiting then return end
	waiting = true
	C_Timer.After(0.2, function()
		waiting = false
		local now = dirty
		dirty = {}
		if not Able() then return end
		for f in pairs(now) do if f == true then Buttons() elseif f == Meter then Guard("the damage meter", Meter) else Guard("a unit frame", Unit, f) end end
	end)
end

-- What Polestar lays over ElvUI's experience bar once a quest is ready to hand in (its QoL/QuestXP.lua): a pale box, and "+1 level" above the bar,
-- which on LP's screen is across the reputation bar, green on gold. The words go in the end of the bar they speak of, in white. The box keeps its colour, its
-- start and its end: it shows the quests that are ready to hand in, ElvUI's own green all of them. But it lay two units inside the bar with square ends, a
-- strip on a strip: it is as high as the bar and cut with its ends. On the screen alone: nothing of Polestar's is switched off
local lent = {}          -- the frame -> what it looked like
-- the box fills the bar crosswise; its place along the bar is Polestar's. at: where Polestar put it last
local function Fill(t, f, bar)
	local at, box = lent[t], pieces[t]
	local w, h = Size(bar)
	if not at or not at.x or not w then return end
	local on = box and box.on and box.cut[t] ~= nil          -- without our ends it would stick out of the bar's
	local x, y, long, high = at.x, at.y, at.w, at.h
	if on and w >= h then
		if x + long + 1 + y + 0.5 >= w - 0.01 then long = w - x end          -- it reaches the end: Polestar stops short of it by its margin and one unit more
		y, high = 0, h
	elseif on then
		if y + high + 1 + x + 0.5 >= h - 0.01 then high = h - y end
		x, long = 0, w
	end
	t:ClearAllPoints()
	t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x, y)
	t:SetWidth(long)
	t:SetHeight(high)
end
local function Box(f, bar)
	local t = f.Tint
	if type(t.GetSize) ~= "function" or type(hooksecurefunc) ~= "function" or type(f.CreateMaskTexture) ~= "function" then return end
	local at = lent[t]
	local function Take()
		local _, _, _, x, y = t:GetPoint(1)
		local w, h = t:GetSize()
		at.x, at.y, at.w, at.h = Number(x), Number(y) or 0, Number(w) or 0, Number(h) or 0
	end
	if not at then
		at = {}
		lent[t] = at
		Take()
		Add(t, { what = "Polestar's experience", fit = FitBar, box = bar, out = bar, owner = f, pictures = function(add) add(t) end })
		hooksecurefunc(t, "SetSize", function() Guard("Polestar's experience", function() Take() Fill(t, f, bar) end) end)          -- the last thing it does each time it draws
	end
	Fill(t, f, bar)
end
local function Overlay()
	local DB = E().DataBars
	local bar = type(DB) == "table" and type(DB.StatusBars) == "table" and DB.StatusBars.Experience
	if type(bar) ~= "table" or type(bar.holder) ~= "table" or not Able() then return end
	for _, f in ipairs({ bar.holder:GetChildren() }) do
		local words = f.LevelLabel
		if type(f.Tint) == "table" and type(words) == "table" then
			Guard("Polestar's experience", Box, f, bar)
			local was = lent[f]
			if not was then
				was = { on = false, ink = { call(words.GetTextColor, words) } }
				lent[f] = was
			end
			local on = S.On()
			if on ~= was.on then
				was.on = on
				words:ClearAllPoints()
				if on then words:SetPoint("RIGHT", bar, "RIGHT", -8, 0) words:SetTextColor(1, 1, 1)
				else words:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 2) if #was.ink >= 3 then words:SetTextColor(unpack(was.ink)) end end
			end
		end
	end
end
-- the nineteen lines that part such a bar in twenty: ElvUI makes them two units shorter than the bar, so they ended a pixel inside it. From edge to edge, in ink
local function Lines(bar)
	if type(bar) ~= "table" or type(bar.bubbles) ~= "table" or not S.On() then return end
	for _, t in ipairs(bar.bubbles) do
		local at, rel, _, x, y = t:GetPoint(1)
		if at == "RIGHT" or at == "TOP" then          -- ElvUI's own one anchor: across a level bar, or an upright one
			local a, b = at == "RIGHT" and "TOPRIGHT" or "TOPLEFT", at == "RIGHT" and "BOTTOMRIGHT" or "TOPRIGHT"
			t:ClearAllPoints()
			t:SetPoint(a, rel, at == "RIGHT" and "TOPLEFT" or "BOTTOMLEFT", x, y)
			t:SetPoint(b, rel, at == "RIGHT" and "BOTTOMLEFT" or "BOTTOMRIGHT", x, y)
			t:SetColorTexture(unpack(S.INK))
		end
	end
end
local function AllLines()
	local DB = E().DataBars
	for _, bar in pairs(type(DB) == "table" and type(DB.StatusBars) == "table" and DB.StatusBars or {}) do
		if S.On() then Guard("the lines of a bar", Lines, bar)
		elseif type(bar) == "table" and type(bar.bubbles) == "table" and type(DB.UpdateBarBubbles) == "function" then          -- ElvUI's own again, by its own hand
			Guard("the lines of a bar", function() for _, t in ipairs(bar.bubbles) do t:SetColorTexture(0, 0, 0) end DB:UpdateBarBubbles(bar) end)
		end
	end
end
local function DataBars()
	local DB = E().DataBars
	if type(DB) == "table" and type(DB.RegisterCustomQuestXPWatcher) == "function" and not S.watching then          -- ElvUI calls it whenever it has counted your quests; Polestar draws a moment later
		S.watching = true
		Guard("Polestar's experience", DB.RegisterCustomQuestXPWatcher, DB, "BonhommeHUD", function()
			if S.soon then return end
			S.soon = true
			C_Timer.After(1, function() S.soon = nil Guard("Polestar's experience", Overlay) end)
		end)
	end
	Guard("Polestar's experience", Overlay)
	for _, bar in pairs(type(DB) == "table" and type(DB.StatusBars) == "table" and DB.StatusBars or {}) do
		if type(bar) == "table" and type(bar.holder) == "table" then
			Guard("an experience bar", Bar, bar, bar.holder, "an experience bar")
			for _, k in ipairs({ "Rested", "Quest" }) do Guard("an experience bar", Inner, bar[k], "an experience bar") end          -- beside it in the holder, not in it
			Guard("the lines of a bar", Lines, bar)
		end
	end
end

-- the game's own rows of cooldowns. Two icons stand as far apart as Edit Mode says less four units (CooldownViewer.lua:2015, 1.60.1.71619), on LP's screen
-- two units over each other: each gives what is missing to the width of two edges between them, and nothing where the space is wider. ElvUI's skin for these rows is off until
-- a character switches it on, and where it is off the game lays a dark shadow over each icon and nine units past it: ours takes its place
local SHADOW, DARK = "UI-HUD-CoolDownManager-IconOverlay", { r = 0, g = 0, b = 0, a = 0.7 }
local function Air(item, viewer)
	local space, more = Number(viewer.iconPadding), Number(call(viewer.GetAdditionalPaddingOffset, viewer))
	local size = Number(viewer.iconScale)          -- the space is in units of the row, an icon's edge in its own
	if not space or not more or not size or size <= 0 then return 0 end
	return math.max(0, Edge(item) - (space + more) / (2 * size))
end
local function Cooldown(item, viewer)
	local on = type(item.Icon) == "table" and item.Icon or nil
	if not on then return end
	if type(on.CreateMaskTexture) == "function" then return end          -- a bar with an icon: left as it is
	local hide = { type(on.backdrop) == "table" and on.backdrop or nil }
	for _, r in ipairs({ item:GetRegions() }) do
		local atlas = call(r.GetAtlas, r)
		if not Secret(atlas) and atlas == SHADOW and (Number(call(r.GetAlpha, r)) or 0) > 0 then hide[#hide + 1] = r end          -- 0: ElvUI took it away, and it stays away
	end
	Icon(item, on, nil, function() return { on, item.OutOfRange } end, function() return item.Cooldown end, function() return Air(item, viewer) end, hide,
		function() return type(item.cooldownSwipeColor) == "table" and item.cooldownSwipeColor or DARK end)
end
local viewers = {}
local function Cooldowns()
	for _, name in ipairs({ "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer" }) do
		local v = rawget(_G, name)
		if type(v) == "table" and type(v.itemFramePool) == "table" then
			for item in v.itemFramePool:EnumerateActive() do Guard("a cooldown icon", Cooldown, item, v) end
			if not viewers[v] and type(v.OnAcquireItemFrame) == "function" and type(hooksecurefunc) == "function" then
				viewers[v] = true
				hooksecurefunc(v, "OnAcquireItemFrame", function(_, item) if Able() then Guard("a cooldown icon", Cooldown, item, v) end end)
			end
		end
	end
end

-- what the game lays in your own bar: a heal on its way, a shield, what a cast will take, what you just spent. By name, because its hidden ground,
-- which /bhud under off gives back, has to keep its slices
local WITHIN = { "myHealPrediction", "otherHealPrediction", "totalAbsorb", "totalAbsorbOverlay", "myHealAbsorb", "myHealAbsorbLeftShadow", "myHealAbsorbRightShadow", "ManaCostPredictionBar" }
local SPENT = { "BarTexture", "LossGlowTexture", "GainGlowTexture" }
local function Within(bar, add)
	for _, k in ipairs(WITHIN) do if type(bar[k]) == "table" then add(bar[k]) end end
	local spent = bar.FeedbackFrame
	for _, k in ipairs(SPENT) do if type(spent) == "table" and type(spent[k]) == "table" then add(spent[k]) end end
end
-- your own bar (Under.lua) and the swing and wand bars (Swing.lua) hand theirs over themselves, each time they dress them
function S.Own(bar, made, on)
	if not Able() then return end
	local p = pieces[bar]
	if not p and on then
		p = Add(bar, { what = "your own bar", fit = FitBar, box = bar, out = bar, owner = bar, edge = Ink(bar, "BACKGROUND", -8), hide = { made[1] },
			pictures = function(add) add(made[2]) add(bar:GetStatusBarTexture()) Within(bar, add) end })
	end
	if p then p.gone = not on p.on = on and S.On() or false Fit(p) end
end
function S.Swing(bar)
	if not Able() then return end
	local p = pieces[bar]
	if p then Fit(p) return end
	Add(bar, { what = "a swing bar", fit = FitBar, box = bar.bg, out = bar, owner = bar, edge = Ink(bar, "BACKGROUND", -8), hide = { bar.edge },
		pictures = function(add) add(bar.bg) add(bar.fill) add(bar.glow) add(bar.spark) end })
end

---- on, off ----

-- all of it at once: called by /bhud corners and by the measuring
function S.Apply()
	local on = S.On()
	for _, p in pairs(pieces) do
		p.on = on and not p.gone or false
		Fit(p)
		if p.shades then Guard("the shade of an icon", Shade, p) end
	end
	Guard("Polestar's experience", Overlay)
	AllLines()
	if glass then Guard("the map's magnifier", Aside) end
	if on then for f in pairs(frames) do S.Later(f) end end
end
-- what there is by now; what comes later comes by the hooks
function S.Look()
	if not Able() then return end
	Buttons()
	DataBars()
	Cooldowns()
	Guard("the damage meter", Meter)
	Guard("the map's magnifier", Magnifier)
	local U = rawget(_G, "ElvUF")
	for _, f in ipairs(type(U) == "table" and type(U.objects) == "table" and U.objects or {}) do Made(f) end
end
function S.Line()
	if not Able() then return "bars, buttons and frames: square, this client did not load the pictures that cut them (start the game again after an install)" end
	local left = 0
	for _, p in pairs(pieces) do if p.left then left = left + 1 end end
	return ("bars, buttons and frames: %s, %d pieces"):format(S.On() and "softened" or "square", count) .. (left > 0 and (", %d left square"):format(left) or "")
end

-- on and off in turns, 2 seconds each and the first half second of each left out: what a frame took, both ways
local test
function S.Test(Out)
	if test then Out("already measuring") return end
	if not S.On() then Out("switch the corners on first: /bhud corners on") return end
	Out("measuring for 24 seconds: bars, buttons and frames go square and soft in turns. Stand still, with what you want to know about on the screen")
	test = { t = 0, turn = 1, on = { 0, 0 }, off = { 0, 0 } }
	S.frame:SetScript("OnUpdate", function(self, dt)
		test.t = test.t + dt
		local side = test.turn % 2 == 1 and test.on or test.off
		if test.t > 0.5 then side[1], side[2] = side[1] + dt, side[2] + 1 end
		if test.t < 2 then return end
		test.t, test.turn = 0, test.turn + 1
		S.testOff = test.turn <= 12 and test.turn % 2 == 0 or nil
		S.Apply()
		if test.turn <= 12 then return end
		local a, b = test.on, test.off
		test = nil
		self:SetScript("OnUpdate", nil)
		if a[2] == 0 or b[2] == 0 then Out("nothing was measured") return end
		local soft, square = 1000 * a[1] / a[2], 1000 * b[1] / b[2]
		Out(("a frame took %.2f ms softened and %.2f ms square, %+.2f ms: %.0f and %.0f frames a second"):format(soft, square, soft - square, 1000 / soft, 1000 / square))
	end)
end

---- hooks ----

local function Hook(where, t, name, f)
	if type(t) == "table" and type(t[name]) == "function" and type(hooksecurefunc) == "function" then Guard(where, hooksecurefunc, t, name, f) end
end
local e = E()
Hook("the action buttons", e.ActionBars, "StyleButton", function() S.Later(true) end)
Hook("the unit frames", e.UnitFrames, "Update_AllFrames", function() for f in pairs(frames) do S.Later(f) end end)
Hook("the experience bars", e.DataBars, "UpdateAll", function() if Able() then DataBars() end end)
Hook("the damage meter", rawget(_G, "DamageMeter"), "SetupSessionWindow", function() S.Later(Meter) end)          -- a window you open later
Hook("the lines of a bar", e.DataBars, "UpdateBarBubbles", function(_, bar) Guard("the lines of a bar", Lines, bar) end)
do
	local U = rawget(_G, "ElvUF")
	if type(U) == "table" and type(U.RegisterInitCallback) == "function" then Guard("ElvUI's frames", U.RegisterInitCallback, U, function(f) if Able() then Made(f) end end) end
end

-- 1.35.0, once: with 1.34.0 the way to a whole bar of your own was /bhud corners off, and that is kept
local function Tell()
	local c = type(ns.Core) == "table" and ns.Core or {}
	local db = call(c.DB)
	if type(db) ~= "table" or not db.cornersOff or db.cornersTold or db.enabled == false then return end
	db.cornersTold = true
	call(c.Out, "your corners are off, so everything is square. The fill of your own bar that 1.34.0 cut to a thin line is repaired: /bhud corners on brings them back.")
end

S.frame = CreateFrame("Frame")
for _, ev in ipairs(S.EVENTS) do S.frame:RegisterEvent(ev) end
S.frame:SetScript("OnEvent", function()
	for _, wait in ipairs({ 1, 5 }) do C_Timer.After(wait, function() Guard("looking at the screen", S.Look) end) end          -- ElvUI makes some of its frames late
	C_Timer.After(6, function() Guard("a word on the corners", Tell) end)
end)
