-- BonhommeHUD 1.32.0 (23 Dec 2026): Effects.lua, what is on you, beside your own bar. /bhud effects.
-- On the ViewFinity S8 layout, where that bar stands under your feet (Under.lua), and since 1.38.0 wherever /bhud around on puts it there: then
-- the row is made as small as it has to be to end before the next frame on its left.
-- Everything short on you that matters while you play, like Weakened Soul or Power Word: Shield.
--
-- WHAT SHOWS, in one row left of the bar, growing away from it:
--   buffs      every one that lasts two minutes or less, whoever cast it (Power Word: Shield, Renew, a seal, a potion); and the
--              longer ones of your class that wait for the next spell or wear off by charges (LASTING). Four at most
--   debuffs    every one, Weakened Soul too, in a frame of its kind's colour. Four at most
--   the shield how much of it is left, on your health bar
-- What ends soonest stands nearest to the bar. Buffs for half an hour stay by the minimap, where ElvUI has them.
--
-- HOW. The row is the game's own (AuraContainer), as on the nameplates and party frames: the game fills it and counts it down, in a
-- fight, a dungeon and a battleground too, and this file never reads what is in it. It may pick a buff on you by spell, but not
-- a debuff (Blizzard_AuraContainerUtil.lua, 1.60.1.71619), so all of those show. The amount of shield is a number the game hides
-- from addons in a fight: it is passed from one call of the game to the next and written, never looked at.
-- Nothing here runs on every frame.

local _, ns = ...
local F = { EVENTS = { "PLAYER_ENTERING_WORLD", "UNIT_ABSORB_AMOUNT_CHANGED" }, SHORT = 120, SIZE = 26, MOST = 4 }
ns.Effects = F

F.LASTING = {
	PRIEST = { 588, 7128, 602, 1006, 10951, 10952,          -- Inner Fire
		14751, 2652, 19261, 19262, 19264, 19265, 19266, 6346 },          -- Inner Focus, Touch of Weakness, Fear Ward
	PALADIN = { 21084, 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293, 21082, 20162, 20305, 20306, 20307, 20308, 20375, 20915, 20918, 20919, 20920,
		20164, 20165, 20347, 20348, 20349, 20166, 20356, 20357, 20216 },          -- the seals, should they last longer here than half a minute; Divine Favor
	SHAMAN = { 324, 325, 905, 945, 8134, 10431, 10432, 16166, 16188, 17116 },          -- Lightning Shield, Elemental Mastery, Nature's Swiftness
}
-- the frame of a debuff, by kind. Red is not among them: it is kept for low health
local KIND = { Magic = "3380FF", Curse = "8B5CF6", Poison = "45E0A8", Disease = "FF9300", None = "DCDCE4" }
F.KIND = KIND          -- Round.lua gives ElvUI's icons the same
local GAP, SPACE, APART = 6, 2, 8          -- from the bar; between two icons; between buffs and debuffs

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
local function Bar() return type(ns.Near) == "table" and call(ns.Near.Own) or nil end
local function Media() local m = type(ns.Swing) == "table" and call(ns.Swing.Media) return type(m) == "table" and m or { font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", outline = "OUTLINE" } end
local function Hex(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local function Color(h)
	local r, g, b = Hex(h)
	if type(CreateColor) == "function" then return CreateColor(r, g, b, 1) end
	return { r = r, g = g, b = b, a = 1 }
end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then F.lastError = { where = where, text = tostring(err) } end
	return ok
end

-- the time as ElvUI writes it on every other icon, 55m and 4, where the game's own way is "55 m" and "4 s". nil: a client without such rules
local clock
local function Clock()
	if clock == nil then
		clock = call(type(C_StringUtil) == "table" and C_StringUtil.CreateNumericRuleFormatter) or false
		local down = type(Enum) == "table" and type(Enum.NumericRuleFormatRounding) == "table" and Enum.NumericRuleFormatRounding.Down
		if clock and not pcall(clock.SetBreakpoints, clock, { { threshold = 0, step = 1, rounding = down or 2, format = "%.0f" },
			{ threshold = 91, format = "%.0fm", components = { { div = 60 } } }, { threshold = 5401, format = "%.0fh", components = { { div = 3600 } } } }) then clock = false end
	end
	return clock or nil
end

-- one icon, made once: the game lets nobody change it in a fight. debuff: with the frame of its kind
function F.Dress(button, size, debuff)
	local m, r = Media(), type(ns.Round) == "table" and ns.Round or {}
	local edge = call(r.Edge, button) or 1
	button:SetSize(size, size)
	button:EnableMouse(false)
	local back = button:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints(button)
	back:SetColorTexture(Hex("08091A"))          -- ink
	local kind
	if debuff then
		kind = button:CreateTexture(nil, "BORDER")
		kind:SetAllPoints(button)
		kind:SetColorTexture(1, 1, 1, 1)
		local map = {}
		for k, h in pairs(KIND) do map[k] = Color(h) end
		local styles = type(Enum) == "table" and Enum.CustomAuraButtonDispelTypeTextureStyle
		button:AddDispelTypeTexture(kind, { style = styles and styles.PreserveAsset, showWhenHarmful = true, showWithoutDispelType = true, customDispelColorMap = map })
	end
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", button, "TOPLEFT", edge, -edge)
	icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -edge, edge)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button:SetIcon(icon)
	call(r.Cut, button, icon, back, kind)          -- softened corners
	local time = button:CreateFontString(nil, "OVERLAY")
	time:SetFont(m.font, 11, "OUTLINE")
	time:SetPoint("CENTER", button, "BOTTOM", 0, 2)
	if not Clock() or not pcall(button.SetDurationText, button, time, { textFormatter = Clock() }) then button:SetDurationText(time) end
	local count = button:CreateFontString(nil, "OVERLAY")
	count:SetFont(m.font, 11, "OUTLINE")
	count:SetPoint("TOPRIGHT", button, "TOPRIGHT", 1, 1)
	count:SetTextColor(Hex("FF9300"))
	button:SetApplicationCount(count)
end

local function Known(list) local t = {} for _, id in ipairs(list or {}) do t[id] = true end return t end

local function Make()
	local sort, way, flow = rawget(_G, "AuraContainerSortMethod"), rawget(_G, "AuraContainerSortDirection"), type(AnchorUtil) == "table" and AnchorUtil.FlowDirection
	if not (sort and way and flow) then return nil end
	local ok, row = pcall(CreateFrame, "AuraContainer", "BonhommeHUDEffects", UIParent, "CustomAuraContainerTemplate, DisableUntrustedLayoutScriptsTemplate")
	if not ok or type(row) ~= "table" or type(row.AddAuraGroup) ~= "function" then return nil end
	row:Hide()          -- nothing is worked out while it is made
	row:SetFrameStrata("MEDIUM")
	call(row.SetEditModePreviewEnabled, row, false)
	row:SetFlowLayoutAnchorPoint("TOPRIGHT")
	row:SetFlowLayoutGrowthDirection(flow.Left, flow.Down)
	local _, class = call(UnitClass, "player")
	local lasting = Known(not Secret(class) and F.LASTING[class])
	local size = type(ns.Round) == "table" and call(ns.Round.Whole, row, F.SIZE) or F.SIZE
	local function group(key, words, at, most, debuff, filters)
		row:AddAuraGroup(key, words, {
			initializeFrame = function(button) Guard("making an icon", F.Dress, button, size, debuff) end, candidateFilters = filters, maxFrameCount = most,
			sortMethod = sort.Expiration, sortDirection = way.Normal,
			layout = { elementWidth = size, elementHeight = size, elementSpacing = SPACE, groupSpacing = debuff and APART or SPACE, layoutIndex = at } })
	end
	group("short", "HELPFUL", 1, F.MOST, false, { maxDuration = F.SHORT, excludeSpellIDs = lasting })
	if next(lasting) then group("lasting", "HELPFUL", 2, 2, false, { includeSpellIDs = lasting }) end
	group("debuffs", "HARMFUL", 3, F.MOST, true)
	return row
end

-- how much of a shield is left, on the health bar of your own bar. The number may be hidden: it is only passed on
local function Shield()
	local s = F.text
	if not s then return end
	local n = UnitGetTotalAbsorbs("player")
	s:SetText(C_StringUtil.WrapString(C_StringUtil.TruncateWhenZero(n), "+", ""))
end
local function MakeShield(own)
	if type(UnitGetTotalAbsorbs) ~= "function" or type(C_StringUtil) ~= "table" or type(C_StringUtil.WrapString) ~= "function" or type(C_StringUtil.TruncateWhenZero) ~= "function" then return end
	local h = type(own.HealthBarsContainer) == "table" and own.HealthBarsContainer.healthBar
	if type(h) ~= "table" or type(h.CreateFontString) ~= "function" then return end
	local m = Media()
	local s = h:CreateFontString(nil, "OVERLAY")
	local _, size = nil, nil
	if type(h.TextString) == "table" then _, size = call(h.TextString.GetFont, h.TextString) end
	s:SetFont(m.font, type(size) == "number" and not Secret(size) and size or 10, "OUTLINE")          -- as high as the bar's own letters
	s:SetPoint("CENTER", h, "CENTER", 0, 0)
	s:SetTextColor(Hex("DCDCE4"))
	F.text = s
end

local function Show(on)
	if F.row then
		if on then F.row:Show() else F.row:Hide() end
		F.row:SetEnabled(on)
	end
	if F.text then
		if on then F.text:Show() Guard("reading your shield", Shield) else F.text:Hide() end
	end
	if on and F.text then F.frame:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", "player") else F.frame:UnregisterEvent("UNIT_ABSORB_AMOUNT_CHANGED") end
end

-- whole on the 4K layout; elsewhere no wider than the room left of your own bar, and never smaller than that bar gets
local WHOLE = 2 * F.MOST * (F.SIZE + SPACE) + 2 * (F.SIZE + SPACE) + APART
local function Fit()
	if not F.row or type(F.row.SetScale) ~= "function" or call(InCombatLockdown) == true then return end
	local room = call(Core().S8Active) ~= true and type(ns.Around) == "table" and ns.Around.Side(-1) or WHOLE
	local s = math.max(ns.Under and ns.Under.LEAST or 0.6, math.min(1, room / WHOLE))
	if s ~= (F.scale or 1) then F.scale = s F.row:SetScale(s) end
end

-- called when the 4K layout comes or goes (Near.Sync), at a login and by the command
function F.Sync()
	local db, own = DB(), Bar()
	if not own or not db or db.effectsOff then Show(false) return end
	if not F.row and not F.none then
		if call(InCombatLockdown) == true then F.frame:RegisterEvent("PLAYER_REGEN_ENABLED") return end          -- made once, outside a fight
		Guard("making the row", function()
			F.row = Make()
			F.none = not F.row
			if F.row then
				F.row:SetPoint("RIGHT", own, "LEFT", -GAP, 0)
				F.row:SetUnit("player")
			end
		end)
		Guard("making the shield's number", MakeShield, own)
	end
	Guard("fitting the row", Fit)
	Show(true)
end

---- /bhud effects ----

function F.Line()
	local db = DB()
	if not db then return "your own effects: the settings are not loaded yet" end
	if db.effectsOff then return "your own effects: off (/bhud effects on)" end
	if call(Core().Around or Core().S8Active) ~= true then return "your own effects: they stand beside your own bar when it is under your character: /bhud around on, on any screen, or the ViewFinity S8 layout (/bhud s8)" end
	if F.lastError then return "your own effects: a fault while " .. F.lastError.where .. " (" .. F.lastError.text .. ")" end
	if not Bar() then return "your own effects: your own bar was not found, so there is no place for them" end
	if F.none then return "your own effects: not on this client, it has no rows an addon may set up" end
	if not F.row then return "your own effects: they come when this fight ends" end
	return "your own effects: left of your own bar, buffs of two minutes or less, " .. "then every debuff on you; what is left of a shield is on your health bar (/bhud effects off)"
end
function F.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then db.effectsOff, F.lastError = nil, nil F.Sync() Out(F.Line())
	elseif arg == "off" then db.effectsOff = true F.Sync() Out(F.Line())
	elseif arg == "" or arg == "status" then Out(F.Line())
	else Out("usage: /bhud effects  |  /bhud effects on  |  /bhud effects off") end
end

F.frame = CreateFrame("Frame")
F.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
F.frame:SetScript("OnEvent", function(self, event)
	if event == "UNIT_ABSORB_AMOUNT_CHANGED" then Guard("reading your shield", Shield) return end
	if event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event) end
	C_Timer.After(1.5, function() Guard("at login", F.Sync) end)
end)
