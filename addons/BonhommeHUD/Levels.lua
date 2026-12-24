-- BonhommeHUD 1.37.2 (24 Dec 2026): Levels.lua, the level of a player on the nameplate, readable in a fight. /bhud levels.
-- The level has the game's difficulty colours. The class colours come first: they say how to react to a player, so nothing here covers one, on
-- friend or enemy.
--
-- WHY IT COULD NOT BE READ. ElvUI writes a player's level 12 high beside a name of 18, and in the same corner as the guild, so on anybody with
-- a guild the two lay on each other. And where the game keeps a level to itself (the skull) ElvUI's colour rule counts from the -1 it is given
-- and comes out at the easiest colour of all: grey, "??", on exactly the player to run from.
--
-- WHAT THIS DOES. The one text of the plate that never carried a class colour, the level, moves out of that corner to the left end of the bar
-- and is written large. The bar, the name, the class picture, the guild and every border stay ElvUI's: none of them is touched here. ElvUI goes
-- on keeping the text up to date (it is a tag of its own kind, [bonhomme:level]); nothing runs on every frame, and nothing is written to
-- ElvUI's settings, so /bhud levels off gives back what was there on the spot.
--
-- WHICH COLOUR. The game's own rule for the level on its own nameplates is asked, each time (NameplateLevelFrameMixin.GetDifficultyColor); on a
-- client without it, ElvUI's copy of that rule, the one behind the levels of monsters. No level and no distance between levels is written here.
--
-- THE SKULL. The game shows it when it does not tell the level (UnitEffectiveLevel gives 0 or less; its own note says "Target is too high level
-- to tell"). It stands beside the number, never in its place. Should the game give the number by its other call (UnitLevel), that number is
-- shown; when neither gives one, there is none to show and "??" stands there, in the hardest colour. /bhud levels says what the game gave.
--
-- 1.36.1, from LP's first screenshots of it: two more of ElvUI's pieces lay on each other on a player's plate. The guild ran over the end of a long
-- name (they share one line): it gets what the name leaves, cut short where that is too little. And the icon of a cast lay on the portrait: it
-- stands left of the level. The name, the portrait and their class colours are not touched.
--
-- 1.37.2: THE SAME PLAYER ON ELVUI'S TARGET FRAME AND TOOLTIP. ElvUI writes the level there by the same rule, so a level the game holds back
-- was a grey "??" on both. Its tag for the difficulty ([difficultycolor]) is asked first, and only for that one case, a player and no level
-- told, does it get the hardest colour instead; so every text of ElvUI's with that tag is right, whatever its owner made of the format. The
-- tooltip has no tag: there the colour of the "??" is written again once ElvUI has written its line. Names keep their class colour, monsters
-- and everybody whose level is told keep ElvUI's, and /bhud levels off gives ElvUI's own back here too.

local _, ns = ...
local L = { EVENTS = { "PLAYER_ENTERING_WORLD" }, TAG = "bonhomme:level" }
ns.Levels = L
-- how large, against the name on the same plate: an enemy's a third larger, a friend's the same
local PART = { ENEMY_PLAYER = 4 / 3, FRIENDLY_PLAYER = 1 }
local GAP, UNKNOWN = 5, "??"
local SKULL, OLD_SKULL = "ui-hud-nameplates-levelindicator-skull", "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a = pcall(f, ...)
	if ok then return a end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Num(v) if not Secret(v) and type(v) == "number" then return v end end
local function Yes(f, ...) local v = call(f, ...) return not Secret(v) and v == true end
local function DB() local c = ns.Core local db = type(c) == "table" and call(c.DB) return type(db) == "table" and db or nil end
function L.On() local db = DB() return not (db and (db.levelsOff or db.enabled == false)) end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then L.lastError = { where = where, text = tostring(err) } end
	return ok
end

---- the colour and the words ----

local E, NP
local function Shade(c) if type(c) == "table" and Num(c.r) and Num(c.g) and Num(c.b) then return c end end
-- the colour the game gives a level, seen from yours
local function Colour(level, mine)
	local game = rawget(_G, "NameplateLevelFrameMixin")
	return type(game) == "table" and Shade(call(game.GetDifficultyColor, game, level - mine)) or E and Shade(call(E.GetCreatureDifficultyColor, E, level)) or nil
end
local function Hardest()
	local all = rawget(_G, "QuestDifficultyColors")
	return Shade(rawget(_G, "IMPOSSIBLE_DIFFICULTY_COLOR")) or type(all) == "table" and Shade(all.impossible) or nil
end
local function Code(c)
	local function part(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
	return string.format("|cff%02x%02x%02x", part(c.r), part(c.g), part(c.b))
end
local function Ink(text, c) return c and Code(c) .. text .. "|r" or tostring(text) end
local function Skull(size)
	local art = type(C_Texture) == "table" and call(C_Texture.GetAtlasInfo, SKULL)
	return string.format(art and "|A:%s:%d:%d|a" or "|T%s:%d:%d|t", art and SKULL or OLD_SKULL, size, size)
end

-- what the game says of somebody: the number or nil, and whether it holds the level back (its skull)
function L.Read(unit)
	local told = call(UnitEffectiveLevel, unit)
	if Secret(told) then return told, false, true end          -- shown as it comes: no addon may count with it
	told = Num(told)
	if told and told > 0 then return told, false end
	local other = Num(call(UnitLevel, unit))
	return other and other > 0 and other or nil, true
end
-- the text on the plate
function L.Text(unit, size)
	local level, skull, secret = L.Read(unit)
	if secret then return level end
	local mine = Num(call(UnitEffectiveLevel, "player"))
	if Yes(UnitCanAttack, "player", unit) then          -- for /bhud levels: how far the game tells
		if level and mine then L.most = math.max(L.most or level - mine, level - mine) end
		if not level then L.held = true end
	end
	if not skull then return Ink(level, mine and Colour(level, mine)) end
	return Skull(size or 18) .. " " .. Ink(level or UNKNOWN, Hardest())
end

---- its place on the plate ----

local function At(t, k) return type(t) == "table" and t[k] or nil end
local function Settings(plate) return call(NP.PlateDB, NP, plate) or {} end
local function Wide(plate) return Num(plate.width) or Num(At(At(E.db, "nameplates") and E.db.nameplates.clickSize, "enemyWidth")) or 0 end
-- how far left of the plate the text ends: the bar's end, or what already stands there in this profile
local function Left(plate, db, marked)
	local wide = Wide(plate)
	local bar = At(db.health, "enable") and Num(At(db.health, "width"))
	local x = bar and (wide - bar) / 2 or 0
	local function past(s, width) if At(s, "enable") and s.position == "LEFT" then x = math.min(x, (Num(s.xOffset) or 0) - (Num(width) or 0)) end end
	past(db.portrait, At(db.portrait, "width")) past(db.pvpindicator, At(db.pvpindicator, "size"))
	if marked then past(db.raidTargetIndicator, At(db.raidTargetIndicator, "size")) end
	return x - GAP
end
local function Place(plate, marked)
	plate.Level:ClearAllPoints()
	plate.Level:SetPoint("RIGHT", plate, "LEFT", Left(plate, Settings(plate), marked), 0)
end
-- ours: the plates of players. dressed: those among them that show our level
local ours, dressed, watched = {}, {}, {}

-- the guild ends the line that the name begins. It has what the name leaves of it, and the game ends a text that is too long for that in dots.
-- Where less is left than a letter is high, there is nothing to read and it is not shown: seen through, not hidden, or ElvUI would stop updating it
local LINE = { TOPLEFT = "TOPRIGHT", BOTTOMLEFT = "BOTTOMRIGHT" }
local function Free(guild)
	guild:SetWidth(0)
	guild:SetWordWrap(true)
	guild:SetAlpha(1)
end
local function Share(plate)
	local db, name, guild = Settings(plate), plate.Name, plate.Title
	local a, b = db.name, db.title
	if not At(a, "enable") or not At(b, "enable") or LINE[a.position or ""] ~= b.position then return end
	Free(guild)
	local taken, long = Num(call(name.GetStringWidth, name)), Num(call(guild.GetStringWidth, guild))
	if not taken or not long then return end          -- the game hides how long a hidden name is: as ElvUI has it
	local room = Wide(plate) + (Num(b.xOffset) or 0) - (Num(a.xOffset) or 0) - taken - GAP
	if long <= room then return end
	if room < (Num(b.fontSize) or 11) then guild:SetAlpha(0) return end
	guild:SetWordWrap(false)
	guild:SetWidth(room)
end

-- the icon of a cast, where ElvUI has it on the side of the portrait: left of all that stands left of the bar
local moved = {}
local function Cast(plate)
	local db = Settings(plate)
	local c, face, button = db.castbar, db.portrait, type(plate.Castbar) == "table" and plate.Castbar.Button
	moved[plate] = nil
	if not ours[plate] or type(button) ~= "table" or not At(c, "enable") or not c.showIcon or not At(face, "enable") or c.iconPosition ~= face.position then return end
	moved[plate] = true
	button:ClearAllPoints()
	if dressed[plate] then button:SetPoint("RIGHT", plate.Level, "LEFT", -GAP, 0)
	else button:SetPoint("RIGHT", plate, "LEFT", Left(plate, db, ours[plate].marked), 0) end
end

local function Watch(plate)
	if watched[plate] then return end
	watched[plate] = true
	-- somebody puts a raid mark on them, or takes it off: it stands left of the bar too
	local mark = plate.RaidTargetIndicator
	for name, on in pairs(type(mark) == "table" and { Show = true, Hide = false } or {}) do
		hooksecurefunc(mark, name, function()
			if not ours[plate] or ours[plate].marked == on then return end
			ours[plate].marked = on
			if dressed[plate] then Guard("a raid mark", Place, plate, on) else Guard("a raid mark", Cast, plate) end
		end)
	end
	-- another player on this plate, or the same one with another guild
	for _, text in ipairs({ plate.Name or false, plate.Title or false }) do
		if type(text) == "table" and type(text.SetFormattedText) == "function" then
			hooksecurefunc(text, "SetFormattedText", function() if ours[plate] then Guard("the guild beside the name", Share, plate) end end)
		end
	end
end

local function Level(plate, db, part)
	local text = plate.Level
	if type(text) ~= "table" or plate.frameType ~= "ENEMY_PLAYER" and not At(db.level, "enable") then return end          -- friends without a level are a look he chose
	local name, own = type(db.name) == "table" and db.name or {}, type(db.level) == "table" and db.level or {}
	local size = math.floor((Num(name.fontSize) or 18) * part + 0.5)
	dressed[plate] = { size = size }
	plate:Tag(text, "[" .. L.TAG .. "]")
	text:FontTemplate(own.font or name.font, size, own.fontOutline or "OUTLINE")
	Place(plate, ours[plate].marked)
	text:UpdateTag()
	text:Show()
end
-- ElvUI has just dressed this plate: ours, when it is a player's
local function Dress(plate)
	if ours[plate] and type(plate.Title) == "table" then Free(plate.Title) end
	ours[plate], dressed[plate] = nil, nil
	local part = PART[plate.frameType or ""]
	if not part or not L.On() then return end
	local db = Settings(plate)
	if db.enable == false or db.nameOnly then return end
	local mark = plate.RaidTargetIndicator
	ours[plate] = { marked = type(mark) == "table" and Yes(mark.IsShown, mark) }
	Watch(plate)
	Level(plate, db, part)
	if type(plate.Name) == "table" and type(plate.Title) == "table" then Share(plate) end
	Cast(plate)
end
-- all of it as ElvUI has it again
local function Undress(plate)
	if not ours[plate] then return end
	local level, icon = dressed[plate], moved[plate]
	ours[plate], dressed[plate] = nil, nil
	local db = Settings(plate)
	if type(plate.Title) == "table" then Free(plate.Title) end
	if level then NP:Update_TagText(plate, plate.Level, db.level, db.nameOnly) end
	if icon and type(NP.Update_Castbar) == "function" then NP:Update_Castbar(plate) end
end
local function Try(plate)
	if Guard("a player's level", Dress, plate) then return end
	Guard("giving ElvUI its plate back", Undress, plate)
end

---- ElvUI's target frame and tooltip: the colour of a level the game holds back ----

-- a player, and no level told. In your group the game always tells it: none there means not known yet, and that is nobody to run from
local function Held(unit)
	if not L.On() or not Yes(UnitIsPlayer, unit) or Yes(UnitInParty, unit) or Num(call(UnitInRaid, unit)) then return false end          -- in a raid: their place in it
	local _, held = L.Read(unit)
	return held == true
end
local HARD = "difficultycolor"
local function Tag()
	local tags = type(E.oUF) == "table" and E.oUF.Tags
	local own = type(tags) == "table" and type(tags.Methods) == "table" and tags.Methods[HARD]
	local events = own and type(tags.Events) == "table" and tags.Events[HARD]
	if type(own) ~= "function" or type(events) ~= "string" then return end
	E:AddTag(HARD, events, function(unit, ...)
		local c
		Guard("the level on ElvUI's frames", function() c = Held(unit) and Hardest() end)
		if c then return Code(c) end
		return own(unit, ...)          -- also after a fault of ours: ElvUI's text goes on
	end)
	L.frames = true
end
-- the line of the level begins with the "??" in a colour; the texts of the tooltip have these names in ElvUI and in the game
local function Tip(tip, unit)
	local c = Held(unit) and Hardest()
	if not c then return end
	for i = 2, Num(call(tip.NumLines, tip)) or 0 do
		local line = rawget(_G, "GameTooltipTextLeft" .. i)
		local text = type(line) == "table" and call(line.GetText, line)
		if not Secret(text) and type(text) == "string" then
			local now, found = text:gsub("^|c%x%x%x%x%x%x%x%x%?%?|r", Ink(UNKNOWN, c))
			if found > 0 then line:SetText(now) return end
		end
	end
end
-- the texts that show now, when it is switched on or off
local function Again()
	if not L.frames then return end
	for _, frame in ipairs(type(E.oUF.objects) == "table" and E.oUF.objects or {}) do
		if type(frame.UpdateTags) == "function" and Yes(frame.IsVisible, frame) then frame:UpdateTags() end
	end
end

-- every plate on the screen, when you switch it on or off
function L.Sync()
	Guard("the level on ElvUI's frames", Again)
	if not L.ready then return end
	for plate in pairs(type(NP.Plates) == "table" and NP.Plates or {}) do
		if L.On() then Try(plate) else Guard("giving ElvUI its plate back", Undress, plate) end
	end
end

local elv = rawget(_G, "ElvUI")
E = type(elv) == "table" and type(elv[1]) == "table" and elv[1] or nil
NP = E and type(E.GetModule) == "function" and call(E.GetModule, E, "NamePlates", true) or nil
if type(NP) == "table" and type(NP.Update_Tags) == "function" and type(NP.Update_TagText) == "function" and type(E.AddTag) == "function" and type(hooksecurefunc) == "function" then
	Guard("getting ready", function()
		E:AddTag(L.TAG, "UNIT_LEVEL PLAYER_LEVEL_UP", function(unit)
			local plate = type(_FRAME) == "table" and dressed[_FRAME]
			local ok, said = pcall(L.Text, unit, plate and plate.size)
			if ok then return said end
			L.lastError = { where = "reading a level", text = tostring(said) }
			return call(E.CallTag, E, "level", unit)
		end)
		hooksecurefunc(NP, "Update_Tags", function(_, plate) if type(plate) == "table" then Try(plate) end end)
		if type(NP.Update_Castbar) == "function" then
			hooksecurefunc(NP, "Update_Castbar", function(_, plate) if type(plate) == "table" and ours[plate] then Guard("the icon of a cast", Cast, plate) end end)
		end
		L.ready = true
	end)
end

if E and type(E.AddTag) == "function" then Guard("the level on ElvUI's frames", Tag) end
do
	local TT = E and type(E.GetModule) == "function" and call(E.GetModule, E, "Tooltip", true)
	if type(TT) == "table" and type(TT.SetUnitText) == "function" and type(hooksecurefunc) == "function" then
		hooksecurefunc(TT, "SetUnitText", function(_, tip, unit) Guard("the level on ElvUI's tooltip", Tip, tip, unit) end)
		L.tip = true
	end
end

---- /bhud levels ----

-- the levels of each colour, seen from yours, by asking the game for every one of them
function L.Bands()
	local mine = Num(call(UnitEffectiveLevel, "player"))
	if not mine then return end
	local bands = {}
	for level = 1, mine * 2 + 1 do
		local c = Colour(level, mine)
		if not c then return end
		local last = bands[#bands]
		if last and last.c.r == c.r and last.c.g == c.g and last.c.b == c.b then last.to = level else bands[#bands + 1] = { from = level, to = level, c = c } end
	end
	local out = {}
	for i, b in ipairs(bands) do
		out[i] = Ink(i == #bands and b.from .. " and up" or i == 1 and "up to " .. b.to or b.from == b.to and b.from or b.from .. " to " .. b.to, b.c)
	end
	return table.concat(out, ", "), mine
end
function L.Line()
	local db = DB()
	if not db then return "players' levels: the settings are not loaded yet" end
	if db.levelsOff then return "players' levels: ElvUI's own, small and beside the guild (/bhud levels on)" end
	if not L.ready then return "players' levels: this needs ElvUI's nameplates; without them the game shows its own" end
	if L.lastError then return "players' levels: a fault while " .. L.lastError.where .. " (" .. L.lastError.text .. ")" end
	local also = L.frames and L.tip and "target frame and tooltip" or L.frames and "target frame" or L.tip and "tooltip"
	return "players' levels: large, left of the bar, in the game's own difficulty colours" .. (also and "; one the game holds back is red on ElvUI's " .. also .. " too" or "") .. " (/bhud levels says which; /bhud levels off)"
end
function L.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then db.levelsOff, L.lastError = nil, nil L.Sync() Out(L.Line())
	elseif arg == "off" then db.levelsOff = true L.Sync() Out(L.Line())
	elseif arg == "" or arg == "status" then
		Out(L.Line())
		local bands, mine = L.Bands()
		if bands then Out("at your level, " .. mine .. ": " .. bands .. ". " .. Skull(14) .. " is a player whose level the game holds back.") end
		if Yes(UnitExists, "target") and Yes(UnitIsPlayer, "target") then
			local level, _, secret = L.Read("target")
			local function say(f) local v = call(f, "target") return Secret(v) and "hidden" or tostring(v) end
			Out("your target: " .. (secret and "the game hides the number from addons" or level and "level " .. level or "the game gives no number") .. " (UnitEffectiveLevel " .. say(UnitEffectiveLevel) .. ", UnitLevel " .. say(UnitLevel) .. ").")
		end
		if L.most or L.held then
			Out("enemy players so far this session: " .. (L.most and "the highest level the game told was " .. (L.most > 0 and L.most .. " above yours" or L.most < 0 and -L.most .. " below yours" or "your own") or "no level told")
				.. (L.held and "; at least one came without a number." or "; none came without a number."))
		end
	else Out("usage: /bhud levels  |  /bhud levels on  |  /bhud levels off") end
end

L.frame = CreateFrame("Frame")
for _, e in ipairs(L.EVENTS) do L.frame:RegisterEvent(e) end
L.frame:SetScript("OnEvent", function(self, event)
	self:UnregisterEvent(event)
	local db, C = DB(), ns.Core
	if not L.ready or not db or db.levelsTold or not L.On() then return end
	C_Timer.After(8, function()
		if db.levelsTold or not L.On() then return end
		db.levelsTold = true
		local say = type(C) == "table" and type(C.Out) == "function" and C.Out or print
		say("players' levels now stand large at the left end of the bar, in the game's own difficulty colours; class colours stay as they are. A skull is a player whose level the game holds back. /bhud levels says which colour is which.")
	end)
end)
