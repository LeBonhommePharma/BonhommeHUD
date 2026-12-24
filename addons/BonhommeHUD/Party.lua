-- BonhommeHUD 1.31.0 (23 Dec 2026): Party.lua, what you can take off and the buffs you cast, on party and raid frames. /bhud party.
-- In a dungeon, a raid or a battleground the game draws friendly nameplates itself and lets no addon near them, so what they show
-- elsewhere goes on the party frames.
--
-- WHY IT WORKS THERE. The frames are ElvUI's own, not nameplates, so nothing closes them. Their icons are the game's own rows, as on the
-- plates (Plates.lua): this file picks what they show, in the ElvUI profile in use, and the game keeps them up to date, in a
-- fight too. The client says it in its code (Blizzard_AuraContainerUtil.lua, 1.60.1.71619): picking buffs by spell "on the
-- active player / any group members ... is always allowed". Only CHANGING the rows is refused in a fight or a battleground.
--
-- WHAT A FRAME SHOWS, by the same rules as a friend's nameplate:
--   on the portrait, as large as it    a debuff you can take off, by your class and level. One icon and never two: a second one
--                                      would land on the face of the next friend. It goes away with the debuff and the next comes
--   right of the frame, first line     crowd control first, with the time left; then the other debuffs
--   right of the frame, second line    the buffs you cast, what ends soonest first; then, grey, from others: big saves, the
--                                      flag, what your class could cast, shields, heals and Freedom
--   raid frames                        only the debuff you can take off, at their left end: there is no room for lines
-- ElvUI's small coloured squares for your class's buffs go off on the party frames, where the icons say the same, and stay on the raid
-- frames. Its tint of the health bar, in the colour of a debuff you can take off, stays on both.
--
-- NOTHING HERE DRAWS, and nothing runs on every frame. It comes on by itself, once, at the first login on one of our profiles; every
-- old value is kept and /bhud party off puts them back.

local _, ns = ...
local K = type(ns.Plates) == "table" and ns.Plates.Kit
if not K then return end
local G = { SET = "1.32.0", EVENTS = { "PLAYER_ENTERING_WORLD" } }
ns.Party = G

local UNITS = { "party", "raid1", "raid2", "raid3" }
local UF, NUMBERS = "unitframe.units.", "cooldown.unitframe.override.party."
local LINE, SPACING, TEXT = 5, 1, 10          -- icons a line, the space between them, the size of the time on the small ones
local N, NOT_BIG = K.N, K.NOT_BIG

local FACE = { { "HARMFUL||RAID" } }          -- "RAID" on a debuff: you can take it off, says the game
local DEBUFFS = { { "HARMFUL||CROWD_CONTROL" }, { "HARMFUL||!CROWD_CONTROL||!RAID", nil, "Blacklist" } }
-- yours by name, not everything you cast: your own frame is there too, and your form, your armour and your food are beside the
-- minimap already. The rest is a friend's nameplate, group by group
local function Buffs(me)
	return { { "HELPFUL||PLAYER", K.SAVES }, me.mine and { "HELPFUL||PLAYER", me.mine }, { "HELPFUL||!PLAYER||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE" }, { "HELPFUL||!PLAYER||EXTERNAL_DEFENSIVE" },
		{ "HELPFUL||!PLAYER||!RAID", K.FLAG }, { "HELPFUL||!PLAYER||RAID" .. NOT_BIG }, me.mine and { "HELPFUL||!PLAYER||!RAID" .. NOT_BIG, me.mine }, { "HELPFUL||!PLAYER||!RAID" .. NOT_BIG, K.SAVES } }
end

-- every setting wanted on this profile: { path, value, may be missing }
local function Rows(E, H, _, me)
	local out = {}
	local function get(path) return H.Get(E.db, path) end
	local function add(path, value, optional) out[#out + 1] = { path, value, optional } end
	for _, unit in ipairs(UNITS) do
		local u = UF .. unit .. "."
		if get(u .. "width") ~= nil then
			local party = unit == "party"
			local tall = N(get(u .. "height")) + (get(u .. "infoPanel.enable") == true and N(get(u .. "infoPanel.height")) or 0)
			local function row(name, size, line, at, up, groups)
				local p = u .. name .. "."
				add(p .. "enable", true) add(p .. "sizeOverride", size) add(p .. "perrow", line) add(p .. "numrows", 1) add(p .. "spacing", SPACING, true)
				add(p .. "attachTo", "FRAME") add(p .. "anchorPoint", at) add(p .. "growthX", "RIGHT") add(p .. "growthY", up and "UP" or "DOWN")
				add(p .. "xOffset", at == "TOPLEFT" and 0 or 2) add(p .. "yOffset", 0)
				K.Groups(add, p, groups)
			end
			-- the portrait, when there is one on the left; else the left end, a square on a tall frame
			local width, height = math.max(14, math.floor(tall * 0.65)), tall
			if tall > 44 then width, height = 36, 36 end
			if party and get(u .. "portrait.enable") == true and get(u .. "portrait.overlay") ~= true and get(u .. "orientation") ~= "RIGHT" then width, height = N(get(u .. "portrait.width")), tall end
			row("auras", width, 1, "TOPLEFT", false, FACE)
			add(u .. "auras.keepSizeRatio", false) add(u .. "auras.height", height)
			add(u .. "auras.clickThrough", true, true)          -- the frame under it keeps your click and your cursor
			if party then
				local size = math.min(22, math.max(14, math.floor((tall - 2) / 2)))
				add(u .. "smartAuraPosition", "DISABLED", true)
				row("debuffs", size, LINE, "TOPRIGHT", false, DEBUFFS)
				row("buffs", size, LINE, "BOTTOMRIGHT", true, Buffs(me))          -- a sixth goes above its own debuffs, not on the next friend's
				add(u .. "buffs.maxDuration", 0, true)
				add(u .. "buffs.sortMethod", "TIME_REMAINING", true) add(u .. "buffs.sortDirection", "ASCENDING", true)
				for _, name in ipairs({ "debuffs", "buffs" }) do
					add(u .. name .. ".countFontSize", TEXT, true)
					K.Small(add, NUMBERS .. name .. ".")          -- 1.32.0: on the icon's bottom edge too, as on the plates
				end
				add(u .. "buffIndicator.enable", false, true)
			end
		end
	end
	return out
end
local SET = { prev = "partyPrev", on = "partyOn", what = "unitframe", rows = Rows }
-- the row that follows the character
local function Follows(path) return path:find("party.buffs.filterLists.", 1, true) ~= nil end

local function PutOn(db, E, prof, H, me, prev, rows)
	prev = prev or {}
	local _, listed = K.PutLists(E)
	local n = K.Put(E, H, rows, prev)
	K.Sub(db, "partyPrev")[prof] = prev
	K.Sub(db, "partyOn")[prof] = G.SET
	K.Sub(db, "partyFor")[prof] = me.key
	if n > 0 or listed then H.Apply() end
	return n
end

function G.Apply(Out)
	local E, prof, H = K.Live()
	if not E then Out((prof:gsub("nameplate filters", "party frames")) .. ". Nothing changed.") return false end
	local C, db = K.Core(), K.DB()
	if not db then return false end
	if C.Profiles and prof == C.Profiles.OLD then Out("\"" .. prof .. "\" is your untouched fallback: switch to a HUD profile first (/bhud s8, /bhud mac). Nothing changed.") return false end
	local busy = K.Busy(E)
	if busy then Out("party frames: " .. busy .. ". Nothing changed.") return false end
	local me = K.Me()
	local on, prev, rows = K.State(E, prof, H, me, SET)
	local differ, missing = K.Compare(E, H, rows)
	if #rows == 0 then missing = "its party frames" end
	if missing or not K.Filters(E) then Out("party frames: this ElvUI does not have the filters this needs (" .. tostring(missing or "its filter lists") .. "). Nothing changed.") return false end
	db.partyOff = nil
	if on == G.SET and differ == 0 then Out("the icons on party frames are already on (" .. prof .. "). Nothing changed. /bhud party off takes them off.") return true end
	PutOn(db, E, prof, H, me, prev, rows)
	Out("icons on party frames on (" .. prof .. ", " .. differ .. " settings): what you can take off on the portrait, the buffs you cast beside the frame. /bhud party off puts everything back.")
	return true
end

function G.Undo(Out)
	local E, prof, H = K.Live()
	if not E then Out((prof:gsub("nameplate filters", "party frames")) .. ". Nothing changed.") return false end
	local db = K.DB()
	local busy = K.Busy(E)
	if busy then Out("party frames: " .. busy .. ". Nothing changed.") return false end
	if not db then return false end
	db.partyOff = true          -- it stays off at the next login, on every profile
	local _, prev = K.State(E, prof, H, K.Me(), SET)
	if not prev or next(prev) == nil then Out("party frames: nothing to undo on " .. prof .. ", the icons are not on there. They stay off.") return false end
	local back, failed = 0, 0
	for path, before in pairs(prev) do if H.Set(E.db, path, before) then back = back + 1 else failed = failed + 1 end end
	for _, key in ipairs({ "partyPrev", "partyOn", "partyFor" }) do K.Sub(db, key)[prof] = nil end
	K.DropLists(E)
	H.Apply()
	Out("icons on party frames off (" .. prof .. "): " .. back .. " settings put back" .. (failed > 0 and (", " .. failed .. " could not be") or "") .. ". /bhud party on brings them back.")
	return true
end

function G.Preview(Out)
	local E, prof, H = K.Live()
	local state
	if not E then state = "icons on party frames: " .. prof:gsub("nameplate filters", "party frames") .. ". With it, this is what they show:"
	else
		local on, _, rows = K.State(E, prof, H, K.Me(), SET)
		local differ = K.Compare(E, H, rows)
		if on then state = "icons on party frames are on (" .. prof .. ")" .. (differ > 0 and (", " .. differ .. " settings changed since: /bhud party on sets them again") or "") .. ". /bhud party off takes them off."
		else state = "icons on party frames are off (" .. prof .. "). /bhud party on puts them on, /bhud party off takes them off again." end
	end
	Out(state)
	print("  |cffffd700On the portrait|r, as large as it: a debuff you can take off, by your class and level")
	print("  |cffffd700Beside the frame|r, first line: crowd control with the time left, then other debuffs. Second line: the buffs you cast; then, grey, from others: big saves, the flag, what your class could cast, shields, heals and Freedom")
	print("  |cffffd700On raid frames|r: only the debuff you can take off, at their left end. They show in dungeons, raids and battlegrounds too, where nameplates cannot")
end

-- at a login, or when the fight that was in the way ends: on by itself the first time, on our profiles only; after that the lists are put back
-- if ElvUI's own "reset filters" deleted them, and the row that follows the character is set for this one. What you changed yourself stays
function G.Login()
	local db = K.DB()
	local E, prof, H = K.Live()
	if not db or not E then return false end
	local C = K.Core()
	local known = K.Uses(E.db, nil, "unitframe")
	if db.partyOff then          -- typed on another profile: off is off here too
		if known and C.Out and not K.Busy(E) then return G.Undo(C.Out) end
		return false
	end
	if not known and not (C.IsHud and C.IsHud(prof)) then return false end
	if K.Busy(E) then
		if K.call(InCombatLockdown) == true then G.frame:RegisterEvent("PLAYER_REGEN_ENABLED") end
		return false
	end
	local me = K.Me()
	local on, prev, rows = K.State(E, prof, H, me, SET)
	local _, missing = K.Compare(E, H, rows)
	if missing or #rows == 0 or not K.Filters(E) then return false end
	if not on then
		PutOn(db, E, prof, H, me, prev, rows)
		if C.Out then C.Out("party frames (" .. G.SET .. "): a debuff you can take off now covers the portrait, and the buffs you cast stand beside the frame, in dungeons too. /bhud party off puts everything back.") end
		return true
	end
	K.Sub(db, "partyPrev")[prof], K.Sub(db, "partyOn")[prof] = prev or {}, on
	local _, listed = K.PutLists(E)
	local n = 0
	if on ~= G.SET then          -- 1.31.0 had the time in the middle of these icons
		local mine = {}
		for _, r in ipairs(rows) do if r[1]:find(NUMBERS, 1, true) == 1 then mine[r[1]] = K.MaySmall(E, H, r[1], { enable = true, fontSize = TEXT }) end end
		n = K.Put(E, H, rows, db.partyPrev[prof], function(path) return mine[path] end)
		db.partyOn[prof] = G.SET
	end
	if K.Sub(db, "partyFor")[prof] ~= me.key then
		n = n + K.Put(E, H, rows, K.Sub(db, "partyPrev")[prof], Follows)
		db.partyFor[prof] = me.key
	end
	if listed or n > 0 then H.Apply() end
	return listed or n > 0
end

local function Guard(where, f, Out)
	local ok, err = pcall(f, Out)
	if ok then return end
	G.lastError = { where = where, text = tostring(err) }
	if Out then Out("party frames: that did not work (" .. tostring(err) .. "). /bhud party off puts back what was changed.") end
end
function G.Command(arg, Out)
	if arg == "" or arg == "status" or arg == "preview" then Guard("looking", G.Preview, Out)
	elseif arg == "on" then Guard("putting it on", G.Apply, Out)
	elseif arg == "off" or arg == "undo" then Guard("taking it off", G.Undo, Out)
	else Out("usage: /bhud party  |  /bhud party on  |  /bhud party off") end
end

local frame = CreateFrame("Frame")
G.frame = frame
for _, e in ipairs(G.EVENTS) do frame:RegisterEvent(e) end
frame:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event) end
	C_Timer.After(event == "PLAYER_REGEN_ENABLED" and 2 or 6, function() Guard("at login", G.Login) end)          -- a moment after the nameplates
end)
