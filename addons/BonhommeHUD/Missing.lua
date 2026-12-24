-- BonhommeHUD 1.32.0 (23 Dec 2026): Missing.lua, a faded icon on a friend for the buff they do not have and you can cast.
-- /bhud missing.
-- Plates.lua and Party.lua show the buffs you cast on them; this file shows the one that is not there.
--
-- WHERE. On ElvUI's party frames, at the end of the friend's row of buffs, in dungeons and fights too; and on the nameplates of
-- your group and of the friendly player you target, where nameplates are open to addons (not in a dungeon, a raid or a
-- battleground). Never on strangers you walk past: in a capital that would be an icon over nearly every head.
--
-- WHICH. What you know and would keep on everybody: a priest's Fortitude, and Divine Spirit on who has mana; one blessing of yours
-- from a paladin, Wisdom for who has mana and Might for the others. Shadow Protection is for some fights only, so it is not asked for.
-- A shaman has none: totems come and go.
--
-- HOW, SINCE THE GAME DOES NOT SAY WHO MISSES WHAT. In a fight, a dungeon or a battleground it tells no addon what is on somebody
-- else. So nothing here asks. For each friend and buff there is an empty row of the game's own (AuraContainer) that takes that one
-- buff and draws nothing. The client makes such a row 1 wide while it is empty and as wide as an icon when the buff is there
-- (Blizzard_CustomAuraContainer.lua, 1.60.1.71619; which buffs on group members an addon may pick, by spell: any, always). The
-- faded icon hangs from the row's left edge, inside a window of its own size. Buff missing: it fills the window. Buff there: the
-- row pushes it out of the window. The game moves it; this file never learns which.
--
-- WHAT IT COSTS. The rows are made once, for five frames and as many plates as are used. Once a second, only in a group or with a
-- friendly player targeted, it looks who is dead, away or out of sight. Nothing runs on every frame.

local _, ns = ...
local X = { EVENTS = { "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "SPELLS_CHANGED", "UNIT_CONNECTION" }, frames = {}, plates = {} }
ns.Missing = X

local FORT = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 }
local SPIRIT = { 14752, 14818, 14819, 27841, 27681 }
local WISDOM, MIGHT = { 19742, 19850, 19852, 19853, 19854, 25290 }, { 19740, 19834, 19835, 19836, 19837, 19838, 25291 }
-- every blessing: a paladin has one at a time on a friend, so any of yours will do
local BLESSINGS = { 20217, 1038, 19977, 19978, 19979, 20911, 20912, 20913, 20914, 25782, 25916, 25894, 25918, 25898, 25895, 25890, 25899, 1022, 5599, 10278, 1044, 6940, 20729 }
for _, t in ipairs({ WISDOM, MIGHT }) do for _, id in ipairs(t) do BLESSINGS[#BLESSINGS + 1] = id end end
-- name, the ranks you may know (the last one known is the picture), what counts as having it, only for who has mana; own: only from you
X.WANT = {
	PRIEST = { { name = "Power Word: Fortitude", ranks = { 1243, 1244, 1245, 2791, 10937, 10938 }, has = FORT }, { name = "Divine Spirit", ranks = { 14752, 14818, 14819, 27841 }, has = SPIRIT, mana = true } },
	PALADIN = { { name = "Blessing of Wisdom", ranks = WISDOM, has = BLESSINGS, mana = true, own = true }, { name = "Blessing of Might", ranks = MIGHT, has = BLESSINGS, own = true, instead = true } },
}
local MANA = { PRIEST = true, MAGE = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }
local FRAME_SIZE, PLATE_SIZE, SPACE = 18, 20, 1
local OPEN = "DisableUntrustedLayoutScriptsTemplate"          -- what hangs from a row of the game must be made with this

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
local function Class(unit) local _, c = call(UnitClass, unit) if not Secret(c) and type(c) == "string" then return c end end
local function Yes(f, ...) local v = call(f, ...) return not Secret(v) and v == true end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then X.lastError = { where = where, text = tostring(err) } end
	return ok
end

-- the highest rank you know, for its picture; nil when you know none
local function Rank(want)
	local knows, best = type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown, nil
	for _, id in ipairs(want.ranks) do if Yes(knows, id) then best = id end end
	if not best and type(ns.Bless) == "table" and Yes(ns.Bless.Trained, want.name) then best = want.ranks[1] end
	return best
end
-- what you can give now: { want, rank }
local function Mine()
	local out = {}
	for _, want in ipairs(X.WANT[Class("player") or ""] or {}) do
		local rank = Rank(want)
		if rank then out[#out + 1] = { want = want, rank = rank } end
	end
	return out
end

---- one mark: a holder on a frame or a plate, with a window for each buff you can give ----

local function Slot(mark, i, mine)
	local size, want = mark.size, mine.want
	local s = { name = want.name, mine = mine }
	local window = CreateFrame("Frame", nil, mark.holder, OPEN)
	window:SetSize(size, size)
	window:SetClipsChildren(true)
	window:EnableMouse(false)
	-- the row that takes this buff: 1 wide, or 2 wider than the window when it is there
	local row = CreateFrame("AuraContainer", nil, window, "CustomAuraContainerTemplate, " .. OPEN)
	row:Hide()
	call(row.SetEditModePreviewEnabled, row, false)
	row:SetFlowLayoutAnchorPoint("TOPRIGHT")
	row:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Left, AnchorUtil.FlowDirection.Down)
	local has = {}
	for _, id in ipairs(want.has) do has[id] = true end
	row:AddAuraGroup("buff", want.own and "HELPFUL|PLAYER" or "HELPFUL", { candidateFilters = { includeSpellIDs = has }, maxFrameCount = 1,
		initializeFrame = function(button) button:SetSize(size, size) button:EnableMouse(false) end, layout = { elementWidth = size + 2, elementHeight = size } })
	row:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	-- the faded icon, from the row's left edge
	local icon = CreateFrame("Frame", nil, window, OPEN)
	icon:SetSize(size, size)
	icon:SetAlpha(0.55)
	icon:EnableMouse(false)
	icon:SetPoint("TOPRIGHT", row, "TOPLEFT", 1, 0)
	local edge = icon:CreateTexture(nil, "BACKGROUND")
	edge:SetAllPoints(icon)
	edge:SetColorTexture(220 / 255, 220 / 255, 228 / 255, 1)          -- magnesium
	local picture = icon:CreateTexture(nil, "ARTWORK")
	local wide = type(ns.Round) == "table" and call(ns.Round.Edge, icon) or 1
	picture:SetPoint("TOPLEFT", icon, "TOPLEFT", wide, -wide)
	picture:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -wide, wide)
	picture:SetTexture(call(type(C_Spell) == "table" and C_Spell.GetSpellTexture or GetSpellTexture, mine.rank))
	picture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	picture:SetDesaturated(true)
	icon.picture = picture
	if type(ns.Round) == "table" then call(ns.Round.Cut, icon, picture, edge) end          -- softened corners
	s.window, s.row, s.icon = window, row, icon
	return s
end
local function Mark(size, mine)
	local mark = { size = size, slots = {}, all = {} }
	mark.holder = CreateFrame("Frame", nil, UIParent, OPEN)
	mark.holder:SetSize(1, size)
	mark.holder:Hide()
	for i, m in ipairs(mine) do mark.all[i] = Slot(mark, i, m) end
	return mark
end

-- which of its windows are for this friend, side by side: each starts where the faded icon before it ends, so nothing leaves a hole
local function Fit(mark, unit)
	local mana, before, first = MANA[Class(unit) or ""] == true, nil, nil
	mark.slots = {}
	for _, s in ipairs(mark.all) do
		local want = s.mine.want
		local on = (not want.mana or mana) and not (want.instead and first)
		if on then
			first = first or s
			s.window:ClearAllPoints()
			if before then s.window:SetPoint("TOPLEFT", before.icon, "TOPRIGHT", SPACE, 0) else s.window:SetPoint("TOPLEFT", mark.holder, "TOPLEFT", 0, 0) end
			s.row:SetUnit(unit)
			s.row:SetEnabled(true)
			s.row:Show()
			s.window:Show()
			mark.slots[#mark.slots + 1] = s
			before = s
		else
			s.row:SetEnabled(false)
			s.row:Hide()
			s.window:Hide()
		end
	end
end
local function Drop(mark)
	if not mark.unit then return end
	mark.unit, mark.at = nil, nil
	mark.holder:Hide()
	for _, s in ipairs(mark.all) do s.row:SetEnabled(false) end
end
-- put on the end of a row of buffs, level with it: an empty row is one unit high, so the side ElvUI hangs the row by is the one to share
local function Put(mark, parent, buffs, unit)
	if mark.at ~= buffs then
		mark.at = buffs
		mark.holder:SetParent(parent)
		mark.holder:ClearAllPoints()
		local side = tostring(buffs.initialAnchor or "BOTTOM")
		side = side:find("TOP") and "TOP" or side:find("BOTTOM") and "BOTTOM" or ""
		mark.holder:SetPoint(side .. "LEFT", buffs, side .. "RIGHT", 2, 0)
	end
	if mark.unit ~= unit or X.news then
		mark.unit = unit
		Fit(mark, unit)
		-- the client tells a row nothing when somebody else stands behind the same unit: it has to be asked to look again
		for _, s in ipairs(mark.slots) do call(s.row.UpdateAllAuras, s.row) end
	end
end
local function Here(unit) return Yes(UnitExists, unit) and call(UnitIsConnected, unit) ~= false and not Yes(UnitIsDeadOrGhost, unit) and call(UnitIsVisible, unit) ~= false end
local function Look(mark) if mark.unit then if Here(mark.unit) then mark.holder:Show() else mark.holder:Hide() end end end

---- who gets one ----

local GROUP = { "party1", "party2", "party3", "party4" }
local function InGroup() return Yes(IsInGroup) and not Yes(IsInRaid) end
local function Target() return Yes(UnitExists, "target") and Yes(UnitIsPlayer, "target") and Yes(UnitCanAssist, "player", "target") end

-- made once and outside a fight: the game lets nobody set up a row in one
local function Ready()
	if X.none then return false end
	if X.mine and #X.mine > 0 then return true end
	local mine = Mine()
	X.mine = mine
	if #mine == 0 then return false end
	if call(InCombatLockdown) == true then X.mine = nil X.frame:RegisterEvent("PLAYER_REGEN_ENABLED") return false end
	if type(AnchorUtil) ~= "table" or type(AnchorUtil.FlowDirection) ~= "table" then X.none = "no flow layout" return false end
	return true
end
local function New(list, key, buffs, size)
	local mark = list[key]
	if not mark and X.none then return end
	if not mark and call(InCombatLockdown) ~= true then
		if type(buffs.size) == "number" and buffs.size > 0 then size = math.max(14, math.min(26, buffs.size)) end          -- as large as the icons it stands beside
		local ok, made = pcall(Mark, size, X.mine)
		if not ok then X.none = tostring(made) return end          -- this client will not have such a row: said once, tried once
		mark = made
		list[key] = mark
	elseif not mark then X.frame:RegisterEvent("PLAYER_REGEN_ENABLED") end
	return mark
end

-- whose button it is: an attribute the client's group header writes (ElvUI's own copy, __unit, turns into a pet or a vehicle)
local function Whose(b)
	local unit = type(b) == "table" and call(b.GetAttribute, b, "unit")
	return not Secret(unit) and type(unit) == "string" and unit or nil
end
local function Frames(on)
	on = on and InGroup()
	for i = 1, 5 do
		local b = rawget(_G, "ElvUF_PartyGroup1UnitButton" .. i)
		local unit = on and Whose(b)
		if unit and type(b.Buffs) == "table" and Yes(UnitExists, unit) then
			local mark = New(X.frames, i, b.Buffs, FRAME_SIZE)
			if mark then Put(mark, b, b.Buffs, unit) Look(mark) end
		elseif X.frames[i] then Drop(X.frames[i]) end
	end
end
local function PlateOf(unit)
	local base = type(C_NamePlate) == "table" and call(C_NamePlate.GetNamePlateForUnit, unit)
	local uf = type(base) == "table" and base.unitFrame
	if type(uf) ~= "table" or uf.frameType ~= "FRIENDLY_PLAYER" then return end
	local buffs = type(uf.AuraContainer) == "table" and uf.AuraContainer.Buffs or uf.Buffs
	if type(buffs) == "table" then return uf, buffs end
end
local function Plates(on)
	local group, target = on and InGroup(), on and Target()
	local taken = {}
	for _, unit in ipairs({ "party1", "party2", "party3", "party4", "target" }) do
		local uf, buffs
		if unit == "target" and target or unit ~= "target" and group then uf, buffs = PlateOf(unit) end
		if uf and not taken[uf] then          -- your target may be of your group: one mark on its plate
			taken[uf] = true
			local mark = New(X.plates, unit, buffs, PLATE_SIZE)
			if mark then Put(mark, uf, buffs, unit) Look(mark) end
		elseif X.plates[unit] then Drop(X.plates[unit]) end
	end
end
function X.On(unit) return X.plates[unit] end

local function Wanted(stop) local db = DB() return db ~= nil and db.enabled ~= false and not db.missingOff and stop ~= true end
local ticking = false
local function Tick()
	ticking = false
	if not Wanted() or not X.mine or #X.mine == 0 then return end
	if not (InGroup() or Target()) then return end
	Guard("looking who is there", function() for _, list in ipairs({ X.frames, X.plates }) do for _, mark in pairs(list) do Look(mark) end end end)
	ticking = true
	C_Timer.After(1, Tick)
end
function X.Sync(stop)
	local on = Wanted(stop)
	if on then local ok = false Guard("getting ready", function() ok = Ready() end) on = ok end
	Guard("the party frames", Frames, on)
	Guard("the nameplates", Plates, on)
	X.news = nil
	if on and not ticking and (InGroup() or Target()) then ticking = true C_Timer.After(1, Tick) end
end
-- several pieces of news in the same moment are one look
local due, again = false, false
local function Soon(wait)
	if due then again = again or wait >= 0.4 return end          -- a look is coming sooner than this news wants one: that look, and another
	due = true
	C_Timer.After(wait, function()
		due = false
		X.Sync()
		if again then again, X.news = false, true Soon(0.4) end
	end)
end

---- /bhud missing ----

function X.Line()
	local db = DB()
	if not db then return "missing buffs: the settings are not loaded yet" end
	if db.missingOff then return "missing buffs: off (/bhud missing on)" end
	if X.lastError then return "missing buffs: a fault while " .. X.lastError.where .. " (" .. X.lastError.text .. ")" end
	if not X.WANT[Class("player") or ""] then return "missing buffs: your class has no such buff to keep on friends, so nothing shows on this character" end
	if X.none then return "missing buffs: not on this client, it has no rows an addon may set up (" .. X.none .. ")" end
	local names = {}
	for _, m in ipairs(Mine()) do names[#names + 1] = m.want.name end
	if #names == 0 then return "missing buffs: on, and nothing to show until you learn " .. X.WANT[Class("player")][1].name end
	return "missing buffs: a faded " .. table.concat(names, ", ") .. " on who does not have it: your party frames, and the nameplates of your group and of your target (/bhud missing off)"
end
function X.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then db.missingOff, X.lastError = nil, nil X.Sync() Out(X.Line())
	elseif arg == "off" then db.missingOff = true X.Sync() Out(X.Line())
	elseif arg == "" or arg == "status" then Out(X.Line())
	else Out("usage: /bhud missing  |  /bhud missing on  |  /bhud missing off") end
end

X.frame = CreateFrame("Frame")
for _, e in ipairs(X.EVENTS) do X.frame:RegisterEvent(e) end
X.frame:SetScript("OnEvent", function(self, event)
	if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_ENTERING_WORLD" then X.news = true end          -- who is behind a unit may have changed
	if event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		if X.mine and #X.mine > 0 and (ticking or due) then Soon(0.25) end          -- alone, with nobody targeted, a crowd of plates is no news
	elseif event == "SPELLS_CHANGED" then
		if X.mine and #X.mine < #(X.WANT[Class("player") or ""] or {}) and #Mine() > #X.mine then
			if #X.mine > 0 then for _, list in ipairs({ X.frames, X.plates }) do for k, mark in pairs(list) do Drop(mark) list[k] = nil end end end
			X.mine = nil
			Soon(2)
		end
	elseif event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event) Soon(1)
	elseif event == "PLAYER_ENTERING_WORLD" then Soon(3)
	elseif event == "PLAYER_TARGET_CHANGED" then if X.mine and #X.mine > 0 then Soon(0.05) end
	else Soon(0.4) end          -- ElvUI hands its frames to the new group first
end)
