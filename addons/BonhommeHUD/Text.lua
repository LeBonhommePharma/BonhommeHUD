-- BonhommeHUD 1.41.0 (25 Dec 2026): Text.lua, scrolling combat text on yourself. /bhud text.
-- What happens to you, in the colour of its school. Heals have theirs too without ever looking like damage, and a hit flies from
-- you toward whoever dealt it.
--
-- WHAT SHOWS, rising beside your character for two seconds:
--   left     what is done to you, unless it flies toward who dealt it: damage with its school's colour, what you dodged, blocked, resisted or your shield took,
--            debuffs that land on you and fade
--   right    what you gain: heals and shields, mana, buffs that land and fade, what you can strike back with, reputation and honor,
--            the start and the end of a fight
-- A critical hit or heal is larger. Low health has its own red edge of the screen (/bhud lowhp).
--
-- THE COLOURS. Every number is made alike: the number, a black line, a smooth outline. The school is the number while the number is free,
-- and then the outline is a darker shade of it. Where the number says something else, the school is the outline, in its full colour:
--   a swing of a weapon        white, physical as good as always: an orange outline
--   an ability of a weapon     yellow in orange (a warrior's strike is a spell to the game: a physical one)
--   any other hit              the school's colour in half of it, as since 1.33.1
--   a heal                     always the same mint, whatever the school
-- White and yellow since 1.41.0: against a warrior the swings and the strikes are both physical, and which is which is what one has to
-- know. The outline keeps the school's colour, so physical stays orange. What hits you now reads as what you hit, which the game itself
-- writes in white and yellow. (The other schools in a full outline too were drawn beside it: a nature hit then looked too much like a
-- nature heal.) So no heal reads as damage, a shadow heal beside a shadow hit neither, in grey neither (both ways round were drawn on
-- LP's own screenshots; a school-coloured number in a mint outline still read as a hit of that school). Two schools at once: the first
-- is where the school is, and the sign before the number has the other. Small words (a buff by name, a dodge, mana) have the game's own
-- thin outline. It is told by the kind of message and by its school, never by how large a number is.
-- Until 1.33.1 heals had a ragged outline that jumped at times while they moved, and damage spells had none. A heal's edge was six more copies of the number on a frame of their own, each at its own fraction of a pixel. It came
-- when the school came, on some heals after the number had started to move, with another font setting, which shifted the number; it was
-- gone 0.3 s before the number was; and a critical one shrank in whole font sizes, seven texts at a time. Now the outline is a letter
-- shape of its own (fonts/, tools/text_fonts.py), at the same spot and there from the start; a school only changes its colour. Twice as
-- thick since 1.41.0, as on the install page.
--
-- WHAT THE GAME GIVES (Blizzard_CombatText and UNIT_COMBAT, 1.60.1.71619). COMBAT_TEXT_UPDATE says what kind of thing happened, and
-- C_CombatText.GetCurrentEventInfo its numbers and names, hidden from addons: they may be joined into a line and shown, but not
-- compared, added up or measured. So a run of small hits cannot be summed, and a line is never asked how wide it is: lines keep
-- clear of each other by when they started. It is news of you alone; the damage you deal stays where the game shows it, over
-- your enemies.
--   The school    comes in a second message about the same hit or heal, UNIT_COMBAT, in the open. The two are put together by the
--                 time between them and by what they say (Join). A number whose school does not come keeps a plain colour.
--   Who hit you   is in neither. The combat log is closed to addons in Forever too: its events and what they hold are for the game's
--                 own code, and the lines of its chat tab reach an addon locked. So it is a guess (Away), among the enemies whose
--                 nameplate shows: who is AT you (whose threat you lead, or, outside dungeons and battlegrounds, who has you as
--                 target), whose cast has just ended when it is a spell, who is your target. It is a help and nothing
--                 depends on it. When nothing points to anybody it rises on the left. A hit from behind
--                 the camera, or a fall in the middle of a fight, flies to one you see.
--
-- WHAT IT COSTS. A line is written once and moved by the game's own animation: nothing here runs on every frame, and no line or
-- frame is made after the login. Past about eight lines a second on one side the rest is left out, so nothing covers anything.
-- The game's own combat text on you is hidden while this is on and comes back with /bhud text off; its setting is not touched.
--
-- WHAT CAN FAIL falls back one step at a time: no school, a plain number; no font of ours, the game's own outline; no way to tell where they stand,
-- the left side. The number itself is written before any of these is tried.

local _, ns = ...
local T = { LINES = 36, EVENTS = { "PLAYER_ENTERING_WORLD", "ADDON_LOADED", "COMBAT_TEXT_UPDATE", "UNIT_COMBAT", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_ENTERED_VEHICLE", "UNIT_EXITING_VEHICLE" } }
ns.Text = T

local BLOW, HEAL, PLAIN, MANA, GONE = "FF9300", "45E0A8", "DCDCE4", "3380FF", "8E8E9E"
local SWING, ABILITY = "FFFFFF", "FFFF00"          -- the number of a weapon's hit, in the game's own white and yellow; its school is on the outline
local SPELL = PLAIN          -- a spell whose school did not come: it names none, so it wears no school's colour
-- every school, by its bit in the game's mask; what comes first here is the number, what comes second its sign. The hues are the
-- design system's (firetruck, aqua, violet, strawberry, tangerine); it has no yellow and its green is the heals', so holy has the
-- game's own pale gold and nature a lime
local SCHOOLS = { { 2, "FFE680", "holy" }, { 4, "F5232B", "fire" }, { 8, "8FD400", "nature" }, { 16, "00A2FF", "frost" }, { 32, "8B5CF6", "shadow" }, { 64, "FF2F92", "arcane" }, { 1, BLOW, "physical" } }
local SMALL, USUAL, LARGE = 14, 18, 26          -- heights: names and reputation; numbers; critical ones
local TALL, WITH = 1.8, 1.17          -- what our letters are asked for by their height (tools/text_fonts.py: TALL); how much higher than itself a number is with its outline
local LIFE, FADE, RISE, DEPTH = 1.9, 1.3, 160, 60          -- seconds on the screen, when it starts to fade, how far it rises; how far under the middle a line may start
local INNER, OUTER = 160, 410          -- the two columns of each side, from the middle of the screen: a long name ("Greater Blessing of Kings fades") or a critical heal with its words fits between them
local START, FLOOR, SHORT = 45, -62, 40          -- a hit that flies: how far from the middle it starts, how low it may go (your own bar is under that), the shortest way worth flying
local NEAR, BOLT = 20, 1.5          -- an enemy nearer to the middle than this stands on you: no way is theirs; seconds a spell may fly after its cast has ended
local WAIT = 0.5          -- seconds the school of a number is waited for, or the number of a school
local KINDS = { "damage", "heals", "avoid", "auras", "power", "rep", "fight" }
local WHAT = { damage = "damage you take", heals = "heals and shields", avoid = "misses, dodges, blocks, what was absorbed", auras = "buffs and debuffs that land and fade", power = "mana and rage gained", rep = "reputation and honor", fight = "the start and end of a fight" }

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function Yes(v) return v ~= nil and not Secret(v) and v == true end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
local RGB = {}
local function Hex(h)
	local c = RGB[h]
	if not c then c = { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } RGB[h] = c end
	return c[1], c[2], c[3]
end
-- every mask there can be, one school or several, worked out once: { its first colour, its second or nil, its names }
local MASK = {}
for m = 1, 127 do
	local hit, names = {}, {}
	for _, s in ipairs(SCHOOLS) do if math.floor(m / s[1]) % 2 == 1 then hit[#hit + 1] = s[2] names[#names + 1] = s[3] end end
	MASK[m] = { hit[1], hit[2], table.concat(names, " and ") }
end
T.MASK = MASK
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then T.lastError = { where = where, text = tostring(err) } end
	return ok
end

---- the words. a, b, c may be hidden: they are only ever joined and shown (a nil may be told from something) ----

-- a number with something before and after it, or nothing at all when it is zero
local function Amount(n, before, after)
	local s = type(C_StringUtil) == "table" and C_StringUtil
	if s and s.TruncateWhenZero and s.WrapString then return s.WrapString(s.TruncateWhenZero(n), before, after or "") end
	return before .. BreakUpLargeNumbers(n) .. (after or "")
end
local function Less(a, _, _, sign) return a ~= nil and Amount(a, sign or "-") or nil end
local function Healed(a, b, _, sign)          -- whose heal: only where the game lets us see that it was not yours
	if b == nil then return end
	local who = ""
	if a ~= nil and not Secret(a) and type(a) == "string" and a ~= "" then
		local me = call(UnitName, "player")
		if not Secret(me) and type(me) == "string" and a:find(me, 1, true) ~= 1 then who = " " .. a end
	end
	return Amount(b, sign or "+", who)
end
local function HealedLess(a, b, c, sign) return b ~= nil and (sign or "+") .. BreakUpLargeNumbers(b) .. (c ~= nil and " " .. string.format(ABSORB_TRAILER or "(%d absorbed)", c) or "") or nil end
local function Name(a) return a end
local function Fades(a) return a ~= nil and a .. " fades" or nil end
local function Power(a, b) return a ~= nil and Amount(a, "+", not Secret(b) and type(b) == "string" and type(_G[b]) == "string" and " " .. _G[b] or "") or nil end
local function Standing(a, b)
	if a == nil or b == nil then return end
	if Secret(b) then return a .. " " .. b end
	local n = tonumber(b) or 0
	return a .. (n > 0 and " +" or " ") .. n
end

-- kind, colour, side, height, words. close: it comes from somebody beside you, so no cast is looked for; swing: of a weapon, with edge,
-- its outline until its school comes (a swing is physical, but for a few)
local LEFT, RIGHT = -1, 1
local SAY = {
	DAMAGE = { "damage", SWING, LEFT, USUAL, Less, close = true, swing = true, edge = BLOW }, DAMAGE_CRIT = { "damage", SWING, LEFT, LARGE, Less, close = true, swing = true, edge = BLOW },
	DAMAGE_SHIELD = { "damage", SPELL, LEFT, USUAL, Less, close = true }, DAMAGE_SHIELD_CRIT = { "damage", SPELL, LEFT, LARGE, Less, close = true }, SPLIT_DAMAGE = { "damage", SPELL, LEFT, USUAL, Less, close = true },
	SPELL_DAMAGE = { "damage", SPELL, LEFT, USUAL, Less }, SPELL_DAMAGE_CRIT = { "damage", SPELL, LEFT, LARGE, Less },
	HEAL = { "heals", HEAL, RIGHT, USUAL, Healed }, PERIODIC_HEAL = { "heals", HEAL, RIGHT, USUAL, Healed }, HEAL_CRIT = { "heals", HEAL, RIGHT, LARGE, Healed }, PERIODIC_HEAL_CRIT = { "heals", HEAL, RIGHT, LARGE, Healed },
	HEAL_ABSORB = { "heals", HEAL, RIGHT, USUAL, HealedLess }, PERIODIC_HEAL_ABSORB = { "heals", HEAL, RIGHT, USUAL, HealedLess }, HEAL_CRIT_ABSORB = { "heals", HEAL, RIGHT, USUAL, HealedLess },          -- not larger: with its words it would reach into the second column
	ABSORB_ADDED = { "heals", PLAIN, RIGHT, USUAL, function(_, b) return b ~= nil and Amount(b, "+", " shield") or nil end },
	ENERGIZE = { "power", MANA, RIGHT, SMALL, Power }, PERIODIC_ENERGIZE = { "power", MANA, RIGHT, SMALL, Power },
	SPELL_AURA_START = { "auras", HEAL, RIGHT, SMALL, Name }, SPELL_AURA_END = { "auras", GONE, RIGHT, SMALL, Fades },
	SPELL_AURA_START_HARMFUL = { "auras", BLOW, LEFT, SMALL, Name }, SPELL_AURA_END_HARMFUL = { "auras", GONE, LEFT, SMALL, Fades },
	SPELL_ACTIVE = { "auras", PLAIN, RIGHT, LARGE, function(a) return a ~= nil and a .. "!" or nil end }, SPELL_DISPELLED = { "auras", PLAIN, RIGHT, SMALL, function(a) return a ~= nil and a .. " dispelled" or "Dispelled" end },
	INTERRUPT = { "avoid", BLOW, LEFT, USUAL, function() return COMBAT_TEXT_INTERRUPT or "Interrupted" end }, EXTRA_ATTACKS = { "avoid", PLAIN, RIGHT, USUAL, function() return "Extra attack" end },
	FACTION = { "rep", GONE, RIGHT, SMALL, Standing }, HONOR_GAINED = { "rep", GONE, RIGHT, SMALL, function(a) return a ~= nil and "+" .. a .. " honor" or nil end },
}
for _, k in ipairs({ "MISS", "DODGE", "PARRY", "EVADE", "IMMUNE", "DEFLECT", "REFLECT", "MISFIRE" }) do
	local row = { "avoid", PLAIN, LEFT, SMALL, function() return _G["COMBAT_TEXT_" .. k] or k:sub(1, 1) .. k:sub(2):lower() end }
	SAY[k], SAY["SPELL_" .. k] = row, row
end
-- taken in part: what still hurt and what did not. In full: the word alone
for k, trailer in pairs({ ABSORB = "(%d absorbed)", BLOCK = "(%d blocked)", RESIST = "(%d resisted)" }) do
	for _, spell in ipairs({ "", "SPELL_" }) do
		local swing = spell == "" or nil
		local hurts, edge = swing and SWING or SPELL, swing and BLOW
		SAY[spell .. k] = { "avoid", PLAIN, LEFT, SMALL, function() return _G["COMBAT_TEXT_" .. k] or k:sub(1, 1) .. k:sub(2):lower() end,
			part = { "avoid", hurts, LEFT, USUAL, function(a, b, _, sign) return (a ~= nil and Amount(a, sign or "-", " ") or "") .. string.format(_G[k .. "_TRAILER"] or trailer, b) end, true, close = swing, swing = swing, edge = edge },
			rest = { "damage", hurts, LEFT, USUAL, Less, close = swing, swing = swing, edge = edge } }
	end
end
T.SAY = SAY
-- the kinds a school comes with, and what they say of themselves: a heal or a hit, a critical one or not (nil: it does not say), a
-- swing or a spell
local ASK = {}
for k, row in pairs(SAY) do
	local heal = row[1] == "heals" and k ~= "ABSORB_ADDED"
	if heal or row[1] == "damage" or row.part then
		local crit = k:find("CRIT") ~= nil
		if row.part then crit = nil end
		ASK[k] = { heal = heal, crit = crit, swing = (row.part or row).swing == true }
	end
end

---- the lines ----

-- a line is a small frame that moves, with three texts on it: the number, its black line and its outline, which say the same at the same spot.
-- Each has a font file of its own, in which a letter is as wide as in the other two, so nothing can move or grow apart
local all, free, columns = {}, {}, { [LEFT] = { {}, {} }, [RIGHT] = { {}, {} } }
local SPEED = RISE / LIFE
T.count = { hits = 0, hit = 0, heals = 0, heal = 0, flew = 0, alone = 0, lost = 0, schools = {} }

-- the font of the other bars, unless its file is gone: the client says no to that without an error, and then writes nothing
local FILES = "Interface\\AddOns\\BonhommeHUD\\fonts\\"
local PARTS = { { "edge", "BORDER", FILES .. "Edge.ttf" }, { "line", "ARTWORK", FILES .. "Line.ttf" }, { "main", "OVERLAY", FILES .. "Number.ttf" } }
local WEST = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true, ptPT = true }          -- the languages whose letters are in them
local function Font(try)
	local m = type(ns.Swing) == "table" and call(ns.Swing.Media)
	local own = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	local font = type(m) == "table" and m.font or own
	return try:SetFont(font, USUAL, "OUTLINE") == false and own or font
end
local function Back(t)
	if t.home then return end          -- never twice in the list, or two numbers would share it
	t:Hide()
	t.home, t.id, t.fly, t.start = true, t.id + 1, nil, nil
	free[#free + 1] = t
end
-- our three files, when the client has them all: they are new to it until it is started again
local function Ours(try)
	if not WEST[call(GetLocale) or ""] then return false end
	for _, p in ipairs(PARTS) do if call(try.SetFont, try, p[3], USUAL * TALL, "") ~= true then return false end end
	return true
end
-- the size of a line's texts, and whether they are ours or the one with the game's outline
local function Shape(t, high)
	local db = DB()
	local ours = T.ours and high > SMALL and not (db and db.textPlain) or false
	if t.high == high and t.ours == ours then return end
	t.high = nil
	for _, p in ipairs(PARTS) do
		local s = t[p[1]]
		if ours then s:SetFont(p[3], high * TALL, "") s:Show()
		elseif s == t.main then s:SetFont(T.font, high, "OUTLINE")
		else s:Hide() end
	end
	t.high, t.ours = high, ours
end
local function Make()
	local f = CreateFrame("Frame", "BonhommeHUDText", UIParent)
	f:SetAllPoints(UIParent)
	f:SetFrameStrata("MEDIUM")
	f:EnableMouse(false)
	T.font = nil
	all, free = {}, {}
	for i = 1, T.LINES do
		local t = CreateFrame("Frame", nil, f)
		t:SetSize(1, 1)
		t:SetFrameLevel(10)
		t:EnableMouse(false)
		t.id = 0
		for _, p in ipairs(PARTS) do
			local s = t:CreateFontString(nil, p[2])
			call(s.SetScaleAnimationMode, s, 1)          -- Vertex: a critical one shrinks smoothly, not one font size after the other
			t[p[1]] = s
		end
		if not T.font then T.font = Font(t.main) T.ours = Ours(t.main) end
		Shape(t, USUAL)
		if T.ours then t.line:SetTextColor(0, 0, 0) end
		local g = t:CreateAnimationGroup()
		local up, out, pop = g:CreateAnimation("Translation"), g:CreateAnimation("Alpha"), g:CreateAnimation("Scale")
		up:SetOffset(0, RISE) up:SetDuration(LIFE)
		out:SetFromAlpha(1) out:SetToAlpha(0) out:SetStartDelay(FADE) out:SetDuration(LIFE - FADE)
		pop:SetScaleFrom(1, 1) pop:SetScaleTo(1, 1) pop:SetDuration(0.18)
		if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
		g:SetScript("OnFinished", function() Back(t) end)
		t.up, t.group, t.pop = up, g, pop
		all[i] = t
		Back(t)
	end
	-- the whole screen can go away (Alt+Z, ElvUI's away screen), and what moves on it may then never say that it is finished: every
	-- line is taken back, so none is lost and no old one comes back with the screen
	f:SetScript("OnHide", function()
		for i = #free, 1, -1 do free[i] = nil end
		for _, t in ipairs(all) do t.group:Stop() t.home = nil Back(t) end
		for _, side in pairs(columns) do for _, c in ipairs(side) do c.start = nil end end
	end)
	T.Listen()
	T.holder = f          -- last: a half made one is not used, and is made anew at the next loading screen
end

-- how high a line of this height is with its outline. The small words have none of ours
local function Tall(high) return high > SMALL and math.ceil(high * WITH) or high end
-- where a line of this height may start now, on this side: at the middle's height, or a little under the last one. All lines rise at
-- one speed, so two that start clear of each other stay clear
local function Spot(side, high, now)
	for i, at in ipairs({ INNER, OUTER }) do
		local c = columns[side][i]
		local y = 0
		if c.start then y = math.min(0, c.y + (now - c.start) * SPEED - (c.high + high) / 2 - 2) end
		if y >= -DEPTH then return c, at * side, y end
	end
end

---- toward who dealt it ----

local PLATE, THEIRS = {}, {}
for i = 1, 40 do PLATE[i], THEIRS[i] = "nameplate" .. i, "nameplate" .. i .. "target" end
local function AtYou(i)
	local lead = call(UnitThreatSituation, "player", PLATE[i])
	if lead ~= nil and not Secret(lead) and lead >= 2 then return true end
	return Yes(call(UnitIsUnit, THEIRS[i], "player")) and Yes(call(UnitCanAttack, PLATE[i], "player"))
end
-- where a nameplate is, from the middle of the screen; nil when the game does not say
local function Where(unit, mx, my, mine)
	local plate = type(C_NamePlate) == "table" and call(C_NamePlate.GetNamePlateForUnit, unit)
	if type(plate) ~= "table" then return end
	local x, y = call(plate.GetCenter, plate)
	local scale = call(plate.GetEffectiveScale, plate)
	if x == nil or y == nil or scale == nil or Secret(x) or Secret(y) or Secret(scale) then return end
	return x * scale / mine - mx, y * scale / mine - my, plate
end
-- who may have dealt a hit: every enemy whose nameplate can be placed. Asked again five times a second at most, and only on a hit
local who, looked, cast = {}, -1, {}
for i = 1, #PLATE do who[i] = {} end
local function Look()
	for _, w in ipairs(who) do w.on = false end
	local mx, my = T.holder:GetCenter()
	local mine = T.holder:GetEffectiveScale()
	-- your target counts in a fight only: the pain of a fall after it is not theirs
	local aim = call(InCombatLockdown) == true and type(C_NamePlate) == "table" and call(C_NamePlate.GetNamePlateForUnit, "target") or nil
	for i, unit in ipairs(PLATE) do
		if Yes(call(UnitExists, unit)) then
			local at = AtYou(i)
			if at or Yes(call(UnitCanAttack, unit, "player")) then
				local x, y, plate = Where(unit, mx, my, mine)
				local far = x and math.sqrt(x * x + y * y)
				if far and far >= NEAR then
					local w = who[i]
					w.on, w.at, w.aim, w.far, w.x, w.y = true, at, aim ~= nil and plate == aim, far, x / far, y / far
				end
			end
		end
	end
end
-- toward the one who most likely dealt it, as a direction of length one, or nil when nothing points to anybody. Being at you says
-- most; then, for a spell, a cast that ended while a bolt could still fly; then being your target; of two alike the nearer one
local function Away(swing, now)
	if now - looked >= 0.2 or now < looked then looked = now Look() end
	local best, most
	for i, w in ipairs(who) do
		if w.on then
			local says = (w.at and 4 or 0) + (w.aim and 2 or 0)
			local c = cast[i]
			if not swing and c and now >= c and now - c <= BOLT then says = says + 3 end
			if says > 0 and (not best or says > most or says == most and w.far < best.far) then best, most = w, says end
		end
	end
	if best then return best.x, best.y end
end
-- whose cast has just ended. One small frame for each nameplate, because what the message itself says may be hidden: which frame hears
-- it is enough
function T.Listen()
	local list = {}
	for i = 1, #PLATE do
		local f = CreateFrame("Frame")
		f:SetScript("OnEvent", function() cast[i] = GetTime() end)
		list[i] = f
	end
	T.casters = list
end

-- the way of a hit that flies: where it starts and how far it goes each way, or nil when it would cross what stands there already.
-- How wide it is cannot be asked: it is taken as wide as six signs, or as the words of a hit your shield took part of
-- from when to when two that start d apart and drift v a second are nearer than w to each other, along one axis, in the next t seconds
local function Near(d, v, w, t)
	if math.abs(v) < 0.001 then if math.abs(d) < w then return 0, t end return 1, 0 end
	local a, b = (-w - d) / v, (w - d) / v
	return math.max(0, math.min(a, b)), math.min(t, math.max(a, b))
end
local function Clear(x, y, dx, dy, wide, high, now)
	for _, o in ipairs(all) do
		local f = o.fly
		if f then
			local age = now - o.start
			local a, b = Near(x - f[1] - f[3] * age / LIFE, (dx - f[3]) / LIFE, (wide + f[5]) / 2, LIFE - age)
			local c, d = Near(y - f[2] - f[4] * age / LIFE, (dy - f[4]) / LIFE, (high + f[6]) / 2, LIFE - age)
			if math.max(a, c) < math.min(b, d) then return false end
		end
	end
	return true
end
local function Flight(row, now)
	local ux, uy = Away(row.close, now)
	if not ux then return end
	local wide, high = row[4] * (row[6] and 10 or 3.6), Tall(row[4])
	local step = math.abs(ux) * (high + 2) + math.abs(uy) * (wide + 4)
	for _, lane in ipairs({ 0, 1, -1 }) do
		local x, y = ux * START - uy * step * lane, uy * START + ux * step * lane
		-- it stops short of the two columns, which stay for what they show, and of your own bar
		local far = RISE
		local room = INNER - 4 - wide / 2
		if ux > 0.01 then far = math.min(far, (room - x) / ux) elseif ux < -0.01 then far = math.min(far, (room + x) / -ux) end
		if uy < -0.01 then far = math.min(far, (y - high / 2 - FLOOR) / -uy) end
		if math.abs(x) <= room and far >= SHORT and Clear(x, y, ux * far, uy * far, wide, high, now) then return x, y, ux * far, uy * far, wide, high end
	end
end

---- writing one ----

-- the words on all of a line's texts; the number's colour, and its outline's: a darker shade of the same unless it is told another
local function Say(t, text)
	t.main:SetText(text)
	if t.ours then call(t.line.SetText, t.line, text) call(t.edge.SetText, t.edge, text) end          -- the number stands whatever becomes of these
end
local function Color(t, number, outline)
	local r, g, b = Hex(number)
	t.main:SetTextColor(r, g, b)
	if not t.ours then return end
	if outline then r, g, b = Hex(outline) else r, g, b = r / 2, g / 2, b / 2 end
	call(t.edge.SetTextColor, t.edge, r, g, b)
end
-- the school on a line that is up: on the outline where the number says what kind of hit or heal it is, else in the number. Of two, the
-- sign has the second
local function Dress(t, school)
	local m = MASK[school]
	if not m or not t.row then return end
	local heal, swing = t.row[1] == "heals", t.row.swing
	if not heal and t.row[1] ~= "damage" and not t.row[6] then return end          -- a word, like Absorb: it keeps its own colour
	if heal and not t.ours then return end
	local sign = m[2]
	if heal or swing then
		Color(t, t.row[2], m[1])
		if swing and not t.ours then sign = m[1] ~= BLOW and m[1] or nil end          -- without an outline of ours the school of a swing is on its sign
	elseif m[1] == BLOW then Color(t, ABILITY, BLOW)          -- physical and nothing else: it comes last in SCHOOLS
	else Color(t, m[1]) end
	if sign then (heal and t.edge or t.main):SetText(t.row[5](t.a, t.b, t.c, "|cff" .. sign .. (heal and "+" or "-") .. "|r")) end
end
local School
function School(t, school)
	-- the plain number first: it may have another school's colours, and whatever goes wrong after this leaves it plain
	call(Say, t, t.text)
	call(Color, t, t.row[2], t.row.edge)
	if school and not Guard("the school of a number", Dress, t, school) then School(t) end
end

local function Fill(t, row, a, b, c, text, now)
	local side, high, color = row[3], row[4], row[2]
	if color == MANA and not Secret(b) and b ~= "MANA" then color = PLAIN end
	local x, y, dx, dy, wide, column, tall = nil, nil, 0, RISE, nil, nil, nil
	if side == LEFT and (row[1] == "damage" or row[6]) then
		local ok
		ok, x, y, dx, dy, wide, tall = pcall(Flight, row, now)
		if not ok then T.lastError = { where = "finding who dealt it", text = tostring(x) } x = nil end
	end
	local point = "CENTER"
	if not x then
		tall = Tall(high)
		column, x, y = Spot(side, tall, now)
		if not column then return end
		dx, dy, wide, point = 0, RISE, nil, side == LEFT and "RIGHT" or "LEFT"
	end
	Shape(t, high)
	Say(t, text)
	Color(t, color, row.edge)
	if t.point ~= point then
		t.point = nil
		for _, p in ipairs(PARTS) do t[p[1]]:ClearAllPoints() t[p[1]]:SetPoint(point, t, "CENTER", 0, 0) end
		t.point = point
	end
	t:ClearAllPoints()
	t:SetPoint("CENTER", T.holder, "CENTER", x, y)
	t:SetAlpha(1)
	t.up:SetOffset(dx, dy)
	local big = high == LARGE and 1.4 or 1
	t.pop:SetScaleFrom(big, big)
	t:Show()
	t.group:Play()
	t.row, t.text, t.a, t.b, t.c, t.start = row, text, a, b, c, now
	if column then column.start, column.y, column.high = now, y, tall
	else t.fly = { x, y, dx, dy, wide, tall } T.count.flew = T.count.flew + 1 end
	return true
end
-- one line, and its school when that is known already. Returns the line, or nil when there is no room or nothing to say
function T.Write(row, a, b, c, school)
	if not T.holder:IsVisible() then return end
	local text = row[5](a, b, c)
	if text == nil then return end
	local t = free[#free]
	if not t then return end
	free[#free], t.home = nil, nil
	local ok, up = pcall(Fill, t, row, a, b, c, text, GetTime())
	if not ok or not up then
		t.group:Stop()
		Back(t)
		if not ok then error(up, 0) end
		return
	end
	if school then School(t, school) end
	return t
end

---- a number and its school ----

-- each hit or heal comes in two messages, and nothing says which comes first or how long after. The game is asked by watching it: of
-- all who could belong together those are joined whose time apart is nearest to the usual one, which is the middle one of the last nine
-- (none, until some have been seen). A better match that comes later takes a number from a worse one, which then looks again: so one
-- message without its other half (a miss, a word) cannot pass its colour on down the line, and no pair is ever turned away for good.
-- 1.33.0 showed some Fire damage in white: it turned away every pair that came a frame apart as soon
-- as one had come in one instant
local told, asked, gaps, usual, heard = {}, {}, {}, 0, { n = 0, hidden = 0, masks = {} }
local function Count(heal, school, by)
	local n, m = T.count, MASK[school]
	if heal then n.heal = n.heal + by else n.hit = n.hit + by end
	n.schools[m[3]] = (n.schools[m[3]] or 0) + by
	if n.schools[m[3]] == 0 then n.schools[m[3]] = nil end
end
-- how badly a number and a school fit, in seconds; nil: they cannot belong together
local function Off(n, s)
	if n.heal ~= s.heal then return end
	local off = math.abs(s.at - n.at - usual)
	if n.crit ~= nil and n.crit ~= s.crit then off = off + 0.1 end
	if n.swing and s.school ~= 1 then off = off + 0.1 end          -- a swing is a blow, but for a few
	return off
end
local function Show(n, school) if n.line and n.line.id == n.id then School(n.line, school) end end
local function Learn(gap)
	table.insert(gaps, 1, gap)
	gaps[10] = nil
	local by = {}
	for i, g in ipairs(gaps) do by[i] = g end
	table.sort(by)
	usual = by[math.ceil(#by / 2)]
end
-- what is too old to be joined any more leaves its list, and says what it came to
local function Prune(now)
	for _, list in ipairs({ asked, told }) do
		while list[1] and (#list > 12 or now - list[1].at > WAIT or now < list[1].at) do
			local e = table.remove(list, 1)
			if e.mate and list == asked then Learn(e.mate.at - e.at) end
			if not e.mate then if list == asked then T.count.alone = T.count.alone + 1 else T.count.lost = T.count.lost + 1 end end
		end
	end
end
local function Join(mine, list)
	local best, least
	for _, e in ipairs(list) do
		local off = Off(mine.school and e or mine, mine.school and mine or e)
		if off and off < (least or WAIT + 0.2) - 0.001 and (not e.mate or off < e.off - 0.001) then best, least = e, off end
	end
	if not best then return end
	local left = best.mate
	if left then
		left.mate, left.off = nil, nil
		Count(best.heal, best.school or left.school, -1)
	end
	mine.mate, mine.off, best.mate, best.off = best, least, mine, least
	local n, s = mine.school and best or mine, mine.school and mine or best
	Count(n.heal, s.school, 1)
	Show(n, s.school)
	-- the one that lost it looks again; every take is a better match than the one before, so this ends
	if left and not Join(left, list) and not left.school then Show(left) end
	return true
end
-- a number came. What waits for its school, and has it already when that came first
local function Number(ask)
	local mine = { at = GetTime(), heal = ask.heal, crit = ask.crit, swing = ask.swing }
	if ask.heal then T.count.heals = T.count.heals + 1 else T.count.hits = T.count.hits + 1 end
	Prune(mine.at)
	asked[#asked + 1] = mine
	Join(mine, told)
	return mine
end
-- a school came
local function Told(unit, what, flag, school)
	if Secret(unit) or Secret(what) or Secret(flag) or Secret(school) then heard.hidden = heard.hidden + 1 return end
	local heal = what == "HEAL"
	if unit ~= T.unit or not heal and what ~= "WOUND" then return end
	heard.n = heard.n + 1
	local m = tostring(school)
	heard.masks[m] = (heard.masks[m] or 0) + 1
	if not MASK[school] then return end
	local mine = { at = GetTime(), heal = heal, crit = flag == "CRITICAL", school = school }
	Prune(mine.at)
	told[#told + 1] = mine
	Join(mine, asked)
end
local function Forget() for _, list in ipairs({ told, asked }) do for i = #list, 1, -1 do list[i] = nil end end end

---- on and off ----

local function On(kind) local db = DB() return not (db and type(db.textKinds) == "table" and db.textKinds[kind] == false) end
T.On = On
local function Follow(unit) T.unit = unit call(type(C_CombatText) == "table" and C_CombatText.SetActiveUnit, unit) end

-- the game's own combat text, hidden while this is on (it writes nothing while hidden) and given back after
local function Aside(ours)
	local f = rawget(_G, "CombatText")
	if type(f) ~= "table" or type(f.Hide) ~= "function" or type(f.IsShown) ~= "function" then return end
	if ours then
		if call(f.IsShown, f) == true then f:Hide() T.aside = true end
	elseif T.aside then T.aside = nil f:Show() end
end

local LISTEN = { "COMBAT_TEXT_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }
local UNITS = { UNIT_ENTERED_VEHICLE = { "player" }, UNIT_EXITING_VEHICLE = { "player" }, UNIT_COMBAT = { "player", "vehicle" } }
-- stop: for /bhud revert, which undoes everything
function T.Sync(stop)
	local db = DB()
	local able = type(C_CombatText) == "table" and type(C_CombatText.GetCurrentEventInfo) == "function"
	T.none = not able
	local on = able and db ~= nil and db.enabled ~= false and not db.textOff and stop ~= true
	-- made at the login even while it is switched off, so that switching it on in a fight makes nothing
	if able and db ~= nil and db.enabled ~= false and stop ~= true and not T.holder then T.lastError = nil on = Guard("making the lines", Make) and on end
	T.on = on
	for _, e in ipairs(LISTEN) do if on then T.frame:RegisterEvent(e) else T.frame:UnregisterEvent(e) end end
	for e, u in pairs(UNITS) do if on then call(T.frame.RegisterUnitEvent, T.frame, e, unpack(u)) else T.frame:UnregisterEvent(e) end end
	for i, f in ipairs(T.casters or {}) do
		cast[i] = nil
		if on then call(f.RegisterUnitEvent, f, "UNIT_SPELLCAST_SUCCEEDED", PLATE[i]) else f:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
	end
	Forget()
	Guard("the game's own combat text", Aside, on)
	if on then Follow(Yes(call(UnitHasVehicleUI, "player")) and "vehicle" or "player") end
end

local function News(kind)
	local row = SAY[kind]
	if not row then return end
	local a, b, c = C_CombatText.GetCurrentEventInfo()
	if row.part and b ~= nil then row = On("avoid") and row.part or row.rest end
	-- the school is asked for before anything else can end this: the next number must not get this one's
	local ask = ASK[kind]
	local mine = ask and Number(ask)
	if not On(row[1]) then return end
	local t = T.Write(row, a, b, c, mine and mine.mate and mine.mate.school)
	if t and mine then mine.line, mine.id = t, t.id end
end
local FIGHT = { PLAYER_REGEN_DISABLED = { "fight", PLAIN, RIGHT, SMALL, function() return "In combat" end }, PLAYER_REGEN_ENABLED = { "fight", GONE, RIGHT, SMALL, function() return "Out of combat" end } }

---- /bhud text ----

local function Off() local out = {} for _, k in ipairs(KINDS) do if not On(k) then out[#out + 1] = k end end return out end
function T.Line()
	local db = DB()
	if not db then return "combat text: the settings are not loaded yet" end
	if db.textOff then return "combat text on yourself: off, the game's own is back if you had it (/bhud text on)" end
	if T.none then return "combat text on yourself: not on this client, it gives addons no news of it" end
	if T.lastError then return "combat text on yourself: a fault while " .. T.lastError.where .. " (" .. T.lastError.text .. ")" end
	local off = Off()
	return "combat text on yourself: on, what hits you toward who most likely dealt it or else on the left, what you gain on the right" .. (#off > 0 and "; off: " .. table.concat(off, ", ") or "") .. " (/bhud text off)"
end
local SAMPLE = { { "DAMAGE", 48, nil, 1 }, { "SPELL_DAMAGE", 62, nil, 1 }, { "SPELL_DAMAGE_CRIT", 118, nil, 1 }, { "SPELL_DAMAGE", 37, nil, 32 }, { "HEAL", "", 186, 2 }, { "SPELL_DAMAGE_CRIT", 96, nil, 4 }, { "HEAL", "", 74, 32 }, { "SPELL_DAMAGE", 52, nil, 16 }, { "HEAL_CRIT", "", 312, 8 },
	{ "SPELL_DAMAGE", 41, nil, 8 }, { "ABSORB_ADDED", "", 166 }, { "SPELL_DAMAGE", 63, nil, 64 }, { "SPELL_AURA_START", "Renew" }, { "SPELL_DAMAGE", 58, nil, 2 }, { "SPELL_AURA_START_HARMFUL", "Weakened Soul" }, { "ENERGIZE", 35, "MANA" },
	{ "SPELL_DAMAGE", 88, nil, 20 }, { "HEAL", "", 95 }, { "DODGE" }, { "FACTION", "Undercity", 25 } }
local function Sample()
	for i, s in ipairs(SAMPLE) do
		C_Timer.After((i - 1) * 0.3, function() if T.on then Guard("showing a sample", T.Write, SAY[s[1]], s[2], s[3], nil, s[4]) end end)
	end
end
-- what the schools and the directions came to since the login: for /bhud text
function T.Tally()
	local n = T.count
	local names = {}
	for name, of in pairs(n.schools) do names[#names + 1] = name .. " " .. of end
	table.sort(names)
	return ("the game named the school of %d of %d hits and %d of %d heals%s; %d hits flew toward somebody"):format(n.hit, n.hits, n.heal, n.heals, #names > 0 and " (" .. table.concat(names, ", ") .. ")" or "", n.flew)
end
-- what the game's second messages held, so that one look tells why a number has no school
function T.Heard()
	Prune(GetTime())
	local masks = {}
	for m, n in pairs(heard.masks) do masks[#masks + 1] = { tonumber(m) or -1, m .. ": " .. n } end
	table.sort(masks, function(x, y) return x[1] < y[1] end)
	for i, m in ipairs(masks) do masks[i] = m[2] end
	local n = T.count
	local function some(k, what) return k .. " " .. what .. (k == 1 and "" or "s") end
	return ("the game sent %s with a school%s, %d hidden; %d joined%s; without the other half: %s, %s"):format(some(heard.n, "message"), #masks > 0 and " (mask " .. table.concat(masks, ", ") .. ")" or "", heard.hidden,
		n.hit + n.heal, #gaps > 0 and (", usually %.2f s after the number"):format(usual) or "", some(n.alone, "number"), some(n.lost, "school"))
end
function T.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	local kind, to = arg:match("^(%a+)%s+(%a+)$")
	if arg == "on" then db.textOff, T.lastError = nil, nil T.Sync() Out(T.Line())
	elseif arg == "off" then db.textOff = true T.Sync() Out(T.Line())
	elseif arg == "test" then
		if T.on then Out("combat text: a swing in white, an ability in yellow, every school, heals, and some of the rest, for eight seconds") Sample() else Out(T.Line()) end
	elseif arg == "" or arg == "status" then
		Out(T.Line())
		for _, k in ipairs(KINDS) do print("  " .. (On(k) and "on   " or "off  ") .. k .. ": " .. WHAT[k]) end
		if T.on then print("  since the login " .. T.Tally()) print("  " .. T.Heard()) end
		if type(db.textLast) == "table" then print("  the login before: " .. tostring(db.textLast[1]) .. "; " .. tostring(db.textLast[2])) end
		print("  /bhud text KIND on|off   /bhud text outline on|off   /bhud text test  a sample, without a fight")
	elseif kind == "outline" and (to == "on" or to == "off") then
		db.textPlain = to == "off" or nil
		Out("combat text: " .. (to == "off" and "the game's own thin black outline on every number, so a heal does not show its school (/bhud text outline on)" or T.ours and "our outline on every number" or "our outline is on, but this client does not have its letters: until it is started again, or in its language, the game's own"))
	elseif kind and WHAT[kind] and (to == "on" or to == "off") then
		local kinds = type(db.textKinds) == "table" and db.textKinds or {}
		if to == "off" then kinds[kind] = false else kinds[kind] = nil end
		db.textKinds = next(kinds) ~= nil and kinds or nil
		Out(T.Line())
	else Out("usage: /bhud text  |  /bhud text on|off  |  /bhud text test  |  /bhud text " .. table.concat(KINDS, "|") .. "|outline on|off") end
end

T.frame = CreateFrame("Frame")
T.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
T.frame:RegisterEvent("ADDON_LOADED")
T.frame:RegisterEvent("PLAYER_LOGOUT")
T.frame:SetScript("OnEvent", function(_, event, a, b, c, _, d)
	if event == "COMBAT_TEXT_UPDATE" then Guard("writing a line", News, a)
	elseif event == "UNIT_COMBAT" then Guard("reading a school", Told, a, b, c, d)
	elseif FIGHT[event] then if T.on and On("fight") then Guard("writing a line", T.Write, FIGHT[event]) end
	elseif event == "UNIT_ENTERED_VEHICLE" then if a == "player" then Follow(b and "vehicle" or "player") end
	elseif event == "UNIT_EXITING_VEHICLE" then if a == "player" then Follow("player") end
	elseif event == "PLAYER_LOGOUT" then          -- both lines of /bhud text, for the next login; one without a fight keeps what is there
		local db = DB()
		if db and T.on and T.count.hits + T.count.heals > 0 then Guard("keeping the count", function() db.textLast = { T.Tally(), T.Heard() } end) end
	elseif event == "PLAYER_ENTERING_WORLD" then C_Timer.After(2, function() T.Sync() end)
	elseif event == "ADDON_LOADED" and a == "Blizzard_CombatText" then C_Timer.After(0.5, function() T.Sync() end) end
end)
