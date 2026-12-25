-- BonhommeHUD 1.33.1 (23 Dec 2026): Round.lua, softened corners on buff and debuff icons and their borders. /bhud corners.
-- The picture and its edge are rounded together.
--
-- HOW. The game hands out square pictures. A mask cuts them: art/Round.tga, a white square with a fifth of its side taken off each
-- corner, laid over the picture and once more over its border, each at its own size, so the border keeps its width around the curve. The
-- shade that runs over an icon as its time does is drawn with the same picture. Colours and widths stay what they were.
--
-- WHICH. Ours (Effects.lua, Missing.lua) and ElvUI's: nameplates, unit frames, party and raid frames, and those by the minimap. ElvUI makes
-- all of these in one place (Auras_CreateButton), so this file looks at each icon once, when it is made. Nothing of ElvUI's is
-- changed, and nothing runs after that.
--
-- WHAT IT COSTS. Two masks an icon and nothing on every frame. For the graphics card a masked picture is one picture more to read and
-- cannot be drawn in one go with its neighbours; the black square ElvUI has under each border, which would show at the corners, is no longer
-- drawn. What that comes to in a crowded fight only the running game can say: /bhud corners off and a /reload to compare.

local _, ns = ...
local R = { EVENTS = {} }
ns.Round = R
local FILE, CLAMP = "Interface\\AddOns\\BonhommeHUD\\art\\Round.tga", "CLAMPTOBLACKADDITIVE"

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a = pcall(f, ...)
	if ok then return a end
end
local function DB() local c = ns.Core local db = type(c) == "table" and call(c.DB) return type(db) == "table" and db or nil end
function R.On() local db = DB() return not (db and (db.cornersOff or db.enabled == false)) end

-- the edge of our own icons, on all four sides: two of the screen's own pixels, in the units of the frame. A round number of units is not a
-- round number of pixels (one is 1.5 on LP's 4K screen), and the game then drew an edge of one unit 1 pixel wide on two sides and 2 on the others
R.EDGE = 2
local function Pixel(frame)
	local one, scale = type(PixelUtil) == "table" and call(PixelUtil.GetPixelToUIUnitFactor), call(frame.GetEffectiveScale, frame)
	return type(one) == "number" and type(scale) == "number" and scale > 0 and one > 0 and one / scale or nil
end
function R.Edge(frame) local p = call(Pixel, frame) return p and p * R.EDGE or 1 end
-- a size in units, taken to the nearest whole number of pixels
function R.Whole(frame, size) local p = call(Pixel, frame) return p and math.floor(size / p + 0.5) * p or size end

-- a mask as large as what it lies over, or nil: a client without masks, or without the picture (it is new to a client that was not started again)
local function Mask(frame, over)
	local m = call(frame.CreateMaskTexture, frame)
	if type(m) ~= "table" or call(m.SetTexture, m, FILE, CLAMP, CLAMP) ~= true then return end
	m:SetAllPoints(over)
	return m
end
-- one icon: its picture, then all that lies behind it as large as the frame. Both masks or none, so nothing is left half cut. Returns the picture's
function R.Cut(frame, picture, ...)
	if not R.On() then return false end
	local inner = Mask(frame, picture)
	local outer = inner and Mask(frame, frame)
	if not outer then return false end
	picture:AddMaskTexture(inner)
	for i = 1, select("#", ...) do local t = select(i, ...) if t then t:AddMaskTexture(outer) end end
	return inner
end

local function Elv(button)
	local c = button.container
	if type(c) == "table" and (c.isAuraBar or c.MasqueGroup) then return end          -- a bar, or an icon another addon shapes
	local inner = button.texture and R.Cut(button, button.texture, button.border, button.dispelBorder)
	if not inner then return end
	-- ElvUI leaves one unit for the line round it; the buttons and bars beside it have two of the screen's pixels, so this one has too. The mask, the
	-- light and the shade lie on the picture and follow it. No ClearAllPoints: were the game to refuse a new place, the old one would stand
	local e = R.Edge(button)
	button.texture:SetPoint("TOPLEFT", button, "TOPLEFT", e, -e)
	button.texture:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -e, e)
	if button.highlight then button.highlight:AddMaskTexture(inner) end          -- the light under the mouse
	if button.backdrop then button.backdrop:SetAlpha(0) end
	local cd = button.cooldown
	if type(cd) == "table" and type(cd.SetSwipeTexture) == "function" then
		hooksecurefunc(cd, "SetSwipeTexture", function(self, file, ...) if file ~= FILE then self:SetSwipeTexture(FILE, ...) end end)
	end
end
local E = type(ElvUI) == "table" and ElvUI[1]
R.elvui = type(E) == "table" and type(E.Auras_CreateButton) == "function" and type(hooksecurefunc) == "function"
if R.elvui then
	hooksecurefunc(E, "Auras_CreateButton", function(_, button)
		local ok, err = pcall(Elv, button)
		if not ok then R.lastError = { where = "softening an icon", text = tostring(err) } end
	end)
end

-- How many there are of it stands in a lower corner, its time by the minimap under the lower edge: 15 charges ran into the 6m below them on LP's screen. The
-- number goes to the corner above, where our own effects have it, as far from the edge as ElvUI put it. Only where both are at the bottom
local function Count(container, button)
	local count = type(button.textFrame) == "table" and button.textFrame.count
	if not count or container.isAuraBar or container.MasqueGroup or not R.On() then return end
	local db, own = E:CooldownData(button.cooldown)
	local time = type(own) == "table" and own.position or type(db) == "table" and db.position
	local at, x, y = container.countPosition, container.countXOffset or 0, container.countYOffset or 0
	if type(at) ~= "string" or type(time) ~= "string" or not at:find("BOTTOM") or not time:find("BOTTOM") then return end
	count:ClearAllPoints()
	count:SetPoint((at:gsub("BOTTOM", "TOP")), x, -y)
end
if R.elvui and type(E.Auras_UpdateText) == "function" and type(E.CooldownData) == "function" then
	hooksecurefunc(E, "Auras_UpdateText", function(_, container, button)
		local ok, err = pcall(Count, container, button)
		if not ok then R.lastError = { where = "the number on an icon", text = tostring(err) } end
	end)
end

-- A debuff's edge says its kind. ElvUI has red for one of no kind, and red is kept for low health; its other hues are near ours and not the same, so one
-- poison was two greens on one screen. While the corners are on, ElvUI's icons get the colours of our own (Effects.lua), before any icon is made. Only
-- the list its icons read on this screen: its settings keep what they say, and a colour you chose there yourself is left as it is
local function Near(a, b) return type(a) == "table" and type(b) == "table" and math.abs((a.r or 0) - (b.r or 0)) + math.abs((a.g or 0) - (b.g or 0)) + math.abs((a.b or 0) - (b.b or 0)) < 0.02 end
local function Kinds()
	local ours, map = ns.Effects and ns.Effects.KIND, type(E.AuraDispel) == "table" and E.AuraDispel.customDispelColorMap
	local P = ElvUI[4]
	local now, stock = E.db and E.db.general and E.db.general.debuffColors, type(P) == "table" and P.general and P.general.debuffColors
	if not R.On() or not ours or type(map) ~= "table" or type(now) ~= "table" or type(stock) ~= "table" or type(CreateColor) ~= "function" then return end
	for kind, hex in pairs(ours) do
		if map[kind] and Near(now[kind], stock[kind]) then
			map[kind] = CreateColor(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1)
		end
	end
end
if R.elvui and type(E.UpdateDispelColors) == "function" then          -- ElvUI fills the list by it at a login, and again with another profile
	hooksecurefunc(E, "UpdateDispelColors", function()
		local ok, err = pcall(Kinds)
		if not ok then R.lastError = { where = "the colours of the debuffs", text = tostring(err) } end
	end)
end

function R.Line()
	if R.On() then return "icons: softened corners on buffs and debuffs" .. (R.elvui and "" or ", ours alone: this ElvUI makes its icons another way") .. " (/bhud corners off)" end
	return "icons: square corners (/bhud corners on)"
end
function R.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" or arg == "off" then
		db.cornersOff = arg == "off" or nil
		if ns.Soft then call(ns.Soft.Apply) Out(ns.Soft.Line()) end
		Out(R.Line() .. ". Those icons are made at a login: type /reload to see it")
	elseif arg == "" or arg == "status" then
		Out(R.Line())
		if ns.Soft then Out(ns.Soft.Line()) end
	elseif arg == "test" and ns.Soft then ns.Soft.Test(Out)
	else Out("usage: /bhud corners  |  /bhud corners on  |  /bhud corners off  |  /bhud corners test") end
end
