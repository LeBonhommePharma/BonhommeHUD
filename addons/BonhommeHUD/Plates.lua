-- BonhommeHUD 1.32.0 (23 Dec 2026): Plates.lua, the buffs and debuffs on players' nameplates. /bhud plates.
-- The ones that matter, on by default: on friends the buffs you cast or could cast and the debuffs you can take off; on enemies
-- your own debuffs first, then the buffs you can take off, from the day you have the dispel.
--
-- NOTHING HERE DRAWS. On WoW Forever an addon may not read what is on another player during a fight or in a battleground; only
-- the game's own icon rows may, and ElvUI's nameplates are made of those. So this file picks what they show, through ElvUI's
-- own nameplate filters, in the profile in use, with every old value kept: /bhud plates off puts all of it back. It has two
-- events (a login, a change in the spellbook) and nothing on every frame.
--
-- WHY FRIENDLY PLAYERS SHOWED NOTHING: the profiles have them as "name only", and ElvUI gives such a plate no icons at all
-- (AuraContainer_SetActive). The look is kept: the name alone, in the middle, with its bars, level, portrait and cast bar
-- switched off one by one instead, which leaves room for icons.
--
-- WHAT THE GAME LETS AN ADDON PICK (Blizzard_AuraContainerUtil.lua, 1.60.1.71619):
--   by class of effect    crowd control, big defensive, external defensive, "you can take it off", "you can cast it", "yours",
--                         and by length
--   by spell              only buffs on somebody you can help and debuffs on somebody you cannot. So an enemy's buffs are
--                         picked by class and length, an ally's crowd control by class alone, and the rest by the lists below.
-- Whether Forever puts a spell in its class is the game's to say: /bhud plates check asks it, spell by spell.
--
-- WHO YOU ARE. Two rows follow the character: a friend shows the buffs of your class, and an enemy's buffs come first once you
-- know a spell that takes them off (Dispel Magic, Purge). A profile shared by three characters is set right at each login, and
-- when you learn the spell, a moment later.
--
-- WHERE FRIENDLY NAMEPLATES SHOW: everywhere, cities too. 1.28.0 hid them in cities and inns by itself; that rule is dropped at
-- the first login. /bhud friendly city is still there for a crowded capital, and Shift+V hides them on the spot.

local _, ns = ...
local P = {}
ns.Plates = P
P.SET = "1.32.0"                                          -- the set's own version: raise it only when the rows below change
P.EVENTS = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }  -- for /bhud check

local CC, SLOWS, SAVES, FLAG = "Bonhomme CC", "Bonhomme Slows", "Bonhomme Saves", "Bonhomme Flag"
local MINE = { PRIEST = "Bonhomme Priest", PALADIN = "Bonhomme Paladin", SHAMAN = "Bonhomme Shaman" }
local OLD_LIST = "Bonhomme Mine"                          -- 1.28.0's one list for all classes
-- the spells that take a buff off an enemy, with their ranks
local DISPELS = { PRIEST = { "Dispel Magic", 527, 988 }, SHAMAN = { "Purge", 370, 8012 } }

-- THE SPELLS, every rank, so they hold from level 10 to 60. They become ElvUI's own filter lists (/ec, Filters).
P.LISTS = {
	-- debuffs on enemies: they cannot act or cannot move
	[CC] = {
		{ "Polymorph", 118, 12824, 12825, 12826, 28270, 28271, 28272 }, { "Sap", 6770, 2070, 11297 }, { "Gouge", 1776, 1777, 8629, 11285, 11286 }, { "Blind", 2094 },
		{ "Repentance", 20066 }, { "Freezing Trap", 3355, 14308, 14309 }, { "Scatter Shot", 19503 }, { "Wyvern Sting", 19386, 24132, 24133 }, { "Hibernate", 2637, 18657, 18658 },
		{ "Fear", 5782, 6213, 6215 }, { "Howl of Terror", 5484, 17928 }, { "Death Coil", 6789, 17925, 17926 }, { "Seduction", 6358 }, { "Psychic Scream", 8122, 8124, 10888, 10890 },
		{ "Intimidating Shout", 5246, 20511 }, { "Scare Beast", 1513, 14326, 14327 }, { "Mind Control", 605, 10911, 10912 },
		{ "Hammer of Justice", 853, 5588, 5589, 10308 }, { "Seal of Justice", 20170 }, { "Cheap Shot", 1833 }, { "Kidney Shot", 408, 8643 }, { "Bash", 5211, 6798, 8983 }, { "Pounce", 9005, 9823, 9827 },
		{ "Starfire stun", 16922 }, { "Intimidation", 24394 }, { "Improved Concussive Shot", 19410 }, { "Charge", 7922 }, { "Intercept", 20253, 20614, 20615 }, { "Concussion Blow", 12809 },
		{ "Revenge stun", 12798 }, { "Mace stun", 5530 }, { "Impact", 12355 }, { "Blackout", 15269 }, { "Pyroclasm", 18093 }, { "War Stomp", 20549 },
		{ "Silence", 15487 }, { "Counterspell", 18469 }, { "Kick", 18425 }, { "Shield Bash", 18498 }, { "Spell Lock", 24259 },
		{ "Entangling Roots", 339, 1062, 5195, 5196, 9852, 9853, 19970, 19971, 19972, 19973, 19974, 19975 }, { "Frost Nova", 122, 865, 6131, 10230 }, { "Frostbite", 12494 },
		{ "Feral Charge", 19675 }, { "Entrapment", 19185 }, { "Counterattack", 19306, 20909, 20910 }, { "Improved Wing Clip", 19229 }, { "Improved Hamstring", 23694 },
		-- the engineer's bombs and toys, and the odd item
		{ "Bombs and grenades", 4064, 4065, 4066, 4067, 4068, 4069, 12421, 12543, 12562, 13237, 13808, 19769, 19784 }, { "Reckless Charge", 13327 }, { "Mind Control Cap", 13181 },
		{ "Flash Bomb", 5134 }, { "Magic Dust", 1090 }, { "Tidal Charm", 835 },
	},
	-- debuffs somebody else put on an enemy that change what you do: they are slow, disarmed, heal less or cannot hide
	[SLOWS] = {
		{ "Hamstring", 1715, 7372, 7373 }, { "Piercing Howl", 12323 }, { "Wing Clip", 2974, 14267, 14268 }, { "Concussive Shot", 5116 }, { "Frost Trap", 13810 }, { "Crippling Poison", 3409, 11201 },
		{ "Frostbolt", 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 }, { "Cone of Cold", 120, 8492, 10159, 10160, 10161 }, { "Chilled", 6136, 7321, 12484, 12485, 12486 },
		{ "Blast Wave", 11113, 13018, 13019, 13020, 13021 }, { "Frost Shock", 8056, 8058, 10472, 10473 }, { "Frostbrand", 8034, 8037, 10458, 16352, 16353 }, { "Earthbind", 3600 },
		{ "Mind Flay", 15407, 17311, 17312, 17313, 17314, 18807 }, { "Curse of Exhaustion", 18223 }, { "Aftermath", 18118 }, { "Curse of Tongues", 1714, 11719 },
		{ "Disarm", 676 }, { "Riposte", 14251 }, { "Mortal Strike", 12294, 21551, 21552, 21553 }, { "Wound Poison", 13218, 13222, 13223, 13224 },
		{ "Faerie Fire", 770, 778, 9749, 9907, 16857, 17390, 17391, 17392 }, { "Hunter's Mark", 1130, 14323, 14324, 14325 },
	},
	-- buffs on friendly players that keep them alive or moving, whoever put them there
	[SAVES] = {
		{ "Divine Shield", 642, 1020 }, { "Divine Protection", 498, 5573 }, { "Blessing of Protection", 1022, 5599, 10278 }, { "Blessing of Sacrifice", 6940, 20729 }, { "Divine Intervention", 19753 },
		{ "Ice Block", 11958 }, { "Shield Wall", 871 }, { "Last Stand", 12975 }, { "Barkskin", 22812 }, { "Evasion", 5277 }, { "Deterrence", 19263 }, { "Limited Invulnerability", 3169 },
		{ "Blessing of Freedom", 1044 }, { "Free Action", 6615 }, { "Fear Ward", 6346 }, { "Grounding Totem", 8178 }, { "Innervate", 29166 }, { "Power Infusion", 10060 },
		{ "Power Word: Shield", 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, { "Ice Barrier", 11426, 13031, 13032, 13033 },
		{ "Renew", 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, { "Prayer of Mending", 401877, 1240848, 1240849 }, { "Riptide", 408521, 1239242, 1239243 },
		{ "Rejuvenation", 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 }, { "Regrowth", 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 },
		{ "Wild Growth", 408120, 1238214, 1238215 }, { "Abolish Disease", 552 }, { "Abolish Poison", 2893 },
	},
	-- what your class can put on a friend and that lasts, whoever cast it: a friend without it is somebody to buff
	[MINE.PRIEST] = {
		{ "Power Word: Fortitude", 1243, 1244, 1245, 2791, 10937, 10938 }, { "Prayer of Fortitude", 21562, 21564 }, { "Shadow Protection", 976, 10957, 10958 }, { "Prayer of Shadow Protection", 27683 },
		{ "Divine Spirit", 14752, 14818, 14819, 27841 }, { "Prayer of Spirit", 27681 }, { "Levitate", 1706 },
	},
	[MINE.PALADIN] = {
		{ "Blessing of Might", 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, { "Blessing of Wisdom", 19742, 19850, 19852, 19853, 19854, 25290 }, { "Blessing of Kings", 20217 },
		{ "Blessing of Salvation", 1038 }, { "Blessing of Light", 19977, 19978, 19979 }, { "Blessing of Sanctuary", 20911, 20912, 20913, 20914 },
		{ "Greater blessings", 25782, 25916, 25894, 25918, 25898, 25895, 25890, 25899 },
		{ "Devotion Aura", 465, 10290, 643, 10291, 1032, 10292, 10293 }, { "Retribution Aura", 7294, 10298, 10299, 10300, 10301 }, { "Concentration Aura", 19746 }, { "Sanctity Aura", 20218 },
		{ "Shadow Resistance Aura", 19876, 19895, 19896 }, { "Frost Resistance Aura", 19888, 19897, 19898 }, { "Fire Resistance Aura", 19891, 19899, 19900 },
	},
	[MINE.SHAMAN] = {
		{ "Water Breathing", 131 }, { "Water Walking", 546 }, { "Ancestral Fortitude", 16177, 16236, 16237 }, { "Healing Way", 29203 },
		{ "Strength of Earth Totem", 8076, 8162, 8163, 10441, 25362 }, { "Stoneskin Totem", 8072, 8156, 8157, 10403, 10404, 10405 }, { "Grace of Air Totem", 8836, 10626, 25360 },
		{ "Windwall Totem", 15108, 15109, 15110 }, { "Tranquil Air Totem", 25909 }, { "Mana Spring Totem", 5677, 10491, 10493, 10494 }, { "Mana Tide Totem", 16191, 17355, 17360 },
		{ "Healing Stream Totem", 5672, 6371, 6372, 10460, 10461 }, { "Fire Resistance Totem", 8185, 10534, 10535 }, { "Frost Resistance Totem", 8182, 10476, 10477 },
		{ "Nature Resistance Totem", 10596, 10598, 10599 },
	},
	-- who carries the flag in Warsong Gulch, on your side
	[FLAG] = { { "Warsong Flag", 23333 }, { "Silverwing Flag", 23335 } },
}
-- the saves the game may class as a big or an external defensive (/bhud plates check)
local BIG = { "Divine Shield", "Divine Protection", "Blessing of Protection", "Blessing of Sacrifice", "Ice Block", "Shield Wall", "Last Stand", "Barkskin", "Evasion", "Deterrence" }

-- THE ROWS. { size, icons a line, groups }; a group = { the game's filter words, spells to show, spells to hide, longest
-- seconds, the game's own mark "can be taken off" (true = only with it, 1 = only without) }.
-- A group stops at the row's icons a line; what does not fit goes on a line above. false = a group that is off for this
-- character. A group knows nothing of the others, so what one takes the next must leave out, or an icon shows twice.
local NOT_BIG = "||!BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE"
-- purge: you know a spell that takes a buff off an enemy; mine: the list of your class
local function Units(me)
	-- "RAID_PLAYER_DISPELLABLE" is what somebody in your raid can take off; ElvUI reads it as you or your group, Blizzard's note says
	-- only "raid". Should it say nothing while you are alone, the game's mark on the buff itself (isStealable) finds the same ones
	local rest, off = me.purge and "HELPFUL||!RAID_PLAYER_DISPELLABLE" or "HELPFUL", me.purge and 1 or nil
	return {
		ENEMY_PLAYER = {
			-- right of the plate: what stops them, with the time left. By class, and by name for what the game does not class
			auras = { 30, 2, { { "HARMFUL||CROWD_CONTROL" }, { "HARMFUL||!CROWD_CONTROL", CC } } },
			-- first row, on the plate and as big: yours alone
			debuffs = { 30, 5, { { "HARMFUL||PLAYER||INCLUDE_NAME_PLATE_ONLY||!CROWD_CONTROL", nil, CC } } },
			-- second row: what you can take off them; big saves; slows, disarms and healing cuts from others; and anything of 30
			-- seconds or less, which is what somebody just pressed (Sprint, Evasion, Recklessness, a trinket)
			buffs = { 22, 7, { me.purge and { "HELPFUL||RAID_PLAYER_DISPELLABLE" }, me.purge and { rest, nil, nil, nil, true },
				{ rest .. "||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE", nil, nil, nil, off }, { rest .. "||EXTERNAL_DEFENSIVE", nil, nil, nil, off },
				{ "HARMFUL||!PLAYER||!CROWD_CONTROL", SLOWS }, { rest .. NOT_BIG, nil, nil, 30, off } } },
		},
		FRIENDLY_PLAYER = {
			auras = { 26, 2, { { "HARMFUL||CROWD_CONTROL" } } },
			debuffs = { 22, 3, { { "HARMFUL||RAID||!CROWD_CONTROL" } } },         -- "RAID" on a debuff: you can take it off
			-- everything you cast; then, from others: big saves, the flag, what you could cast yourself (the game's word for it, then
			-- your class by name, for a rank or a spell the game does not count), and shields, heals and Freedom
			buffs = { 20, 5, { { "HELPFUL||PLAYER" }, { "HELPFUL||!PLAYER||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE" }, { "HELPFUL||!PLAYER||EXTERNAL_DEFENSIVE" }, { "HELPFUL||!PLAYER||!RAID", FLAG },
				{ "HELPFUL||!PLAYER||RAID" .. NOT_BIG }, me.mine and { "HELPFUL||!PLAYER||!RAID" .. NOT_BIG, me.mine }, { "HELPFUL||!PLAYER||!RAID" .. NOT_BIG, SAVES } } },
		},
	}
end
-- the numbers of 1.28.0 that changed: the first login with 1.29.0 changes them where they are still what 1.28.0 put there
local WAS = { ["ENEMY_PLAYER.debuffs.size"] = 22, ["ENEMY_PLAYER.buffs.numAuras"] = 4, ["FRIENDLY_PLAYER.buffs.numAuras"] = 4 }
local ORDER = { "ENEMY_PLAYER", "FRIENDLY_PLAYER" }
local CANDIDATES = { "canApplyAura", "isBossAura", "isBossOrRoleAura", "isFromPlayerOrPlayerPet", "isPriorityAura", "isRoleAura", "isStealable", "nameplateShowAll", "nameplateShowPersonal" }
local SPACING, GROUPS = 2, 8
local NP, NUMBERS = "nameplates.units.", "cooldown.nameplates.override."
-- the time on small icons: a number of its own, half as high as the icon, on its bottom edge
local SMALL, TIME = 22, { enable = true, fontSize = 10, position = "BOTTOM", offsetY = 2 }
local AS_ELVUI = { enable = false, fontSize = 16, position = "CENTER", offsetY = 0 }
function P.Small(add, path) for _, k in ipairs({ "enable", "fontSize", "position", "offsetY" }) do add(path .. k, TIME[k], true) end end
-- an older set is on: may this number change? Not one that you set yourself. was = what the older set had written there
function P.MaySmall(E, H, path, was)
	local at = path:match("^(cooldown%.%a+%.override%..*%.)%a+$")
	if not at then return false end
	for k, v in pairs(AS_ELVUI) do
		local cur = H.Get(E.db, at .. k)
		if cur ~= v and cur ~= TIME[k] and cur ~= (was and was[k]) then return false end
	end
	return was ~= nil or H.Get(E.db, at .. "enable") ~= true
end

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
end
local function N(v) return type(v) == "number" and v or 0 end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function DB() return type(BonhommeHUDDB) == "table" and BonhommeHUDDB or nil end
local function Sub(db, key) if type(db[key]) ~= "table" then db[key] = {} end return db[key] end

-- who is playing: the class, the list of its buffs, and the name of the spell that takes a buff off an enemy, once it is known.
-- key is what the rows depend on; it changes when another character logs in on this profile or when that spell is learnt
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Me()
	local _, class = call(UnitClass, "player")
	local me = { class = not Secret(class) and type(class) == "string" and class or "?" }
	me.mine = MINE[me.class]
	local spell, knows = DISPELS[me.class], type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown
	for i = 2, spell and #spell or 0 do
		local answer = call(knows, spell[i])
		if not Secret(answer) and answer == true then me.purge = spell[1] end
	end
	-- a rank this file has no number for is found by its name
	if spell and not me.purge and type(ns.Bless) == "table" and call(ns.Bless.Trained, spell[1]) == true then me.purge = spell[1] end
	me.key = me.class .. (me.purge and "+" or "")
	return me
end

-- ElvUI's table for the profile in use, its name, and our helpers; or nil and why
local function Live()
	local H = type(ns.Elv) == "table" and ns.Elv or nil
	if not H then return nil, "BonhommeHUD did not load its helpers" end
	local prof, E = H.Profile()
	if not E or type(E.db) ~= "table" then return nil, "ElvUI is not loaded, so there are no nameplate filters to set" end
	if not prof then return nil, "the ElvUI profile in use cannot be read" end
	return E, prof, H
end

-- the eight groups of one row (p = its path in the profile), as settings to write
local function Groups(add, p, groups)
	for i = 1, GROUPS do
		local g, q = groups[i], p .. "filterLists.group" .. i .. "."
		add(q .. "enable", g and true or false)
		if g then
			add(q .. "filter", g[1]) add(q .. "maxDuration", g[4] or 0)
			add(q .. "useAllowlist", g[2] ~= nil) add(q .. "useBlocklist", g[3] ~= nil)
			if g[2] then add(q .. "allowList", g[2]) end
			if g[3] then add(q .. "blockList", g[3]) end
			for _, c in ipairs(CANDIDATES) do add(q .. "candidates." .. c, c == "isStealable" and g[5] or false, true) end
		end
	end
end

-- every setting the set wants on this profile: { path, value, may be missing }. prev = the values from before, once it is on
local function Rows(E, H, prev, me)
	local out, units = {}, Units(me)
	local function get(path) return H.Get(E.db, path) end
	local function add(path, value, optional) out[#out + 1] = { path, value, optional } end
	local F = NP .. "FRIENDLY_PLAYER."
	local look = get(F .. "nameOnly") == true or (prev and prev[F .. "nameOnly"] == true)      -- names only is the look to keep
	if look then
		add(F .. "nameOnly", false)
		for _, k in ipairs({ "health", "health.text", "power", "power.text", "castbar", "level", "portrait", "pvpindicator" }) do add(F .. k .. ".enable", false, true) end
		for k, v in pairs({ ["name.position"] = "CENTER", ["name.xOffset"] = 0, ["name.yOffset"] = 0, ["title.position"] = "BOTTOM", ["title.xOffset"] = 0, ["title.yOffset"] = 1 }) do add(F .. k, v, true) end
	end
	for _, unit in ipairs(ORDER) do
		local u = NP .. unit .. "."
		local alone = look and unit == "FRIENDLY_PLAYER"
		-- the first row clears the name; next to the plate, what already sits on the right is cleared
		local font, y, right = N(get(u .. "name.fontSize")), 4, 3
		if alone then y = math.max(2, math.ceil(font / 2 + 2 - N(get("nameplates.clickSize.friendlyHeight")) / 2))
		elseif get(u .. "name.enable") ~= false and tostring(get(u .. "name.position")):find("^TOP") then y = math.max(4, N(get(u .. "name.yOffset")) + font + 3) end
		if not alone then
			for _, k in ipairs({ { "portrait.", "width" }, { "pvpindicator.", "size" } }) do
				if get(u .. k[1] .. "enable") == true and get(u .. k[1] .. "position") == "RIGHT" then right = math.max(right, N(get(u .. k[1] .. "xOffset")) + N(get(u .. k[1] .. k[2])) + 3) end
			end
		end
		add(u .. "smartAuraPosition", "DISABLED", true)
		for row, r in pairs(units[unit]) do
			local p = u .. row .. "."
			local size, line, groups = r[1], r[2], r[3]
			add(p .. "enable", true) add(p .. "size", size) add(p .. "keepSizeRatio", true, true) add(p .. "numAuras", line) add(p .. "numRows", 1) add(p .. "spacing", SPACING, true)
			add(p .. "growthX", "RIGHT", true) add(p .. "growthY", "UP", true)
			-- what ends soonest first, so a long buff is what falls off a full row
			if row == "buffs" then add(p .. "sortMethod", "TIME_REMAINING", true) add(p .. "sortDirection", "ASCENDING", true) end
			if row == "auras" then
				add(p .. "attachTo", "FRAME") add(p .. "anchorPoint", "RIGHT") add(p .. "xOffset", right) add(p .. "yOffset", 0)
			else
				-- buffs stand on the debuffs, so an empty first row leaves no hole and a full one is never covered
				add(p .. "attachTo", row == "buffs" and "DEBUFFS" or "FRAME") add(p .. "anchorPoint", "TOPLEFT") add(p .. "yOffset", row == "buffs" and SPACING or y)
				-- over a name in the middle the row starts one icon left of it, so one or two icons sit over the name
				add(p .. "xOffset", (alone and row == "debuffs") and math.max(0, math.floor(N(get("nameplates.clickSize.friendlyWidth")) / 2) - size - SPACING) or 0)
			end
			Groups(add, p, groups)
		end
	end
	add("cooldown.nameplates.hideNumbers", false, true)
	-- 1.32.0: the time left on an icon of 22 or less. ElvUI writes it 16 high in the middle, which hides an icon that small
	for _, unit in ipairs(ORDER) do
		for _, row in ipairs({ "auras", "debuffs", "buffs" }) do if units[unit][row][1] <= SMALL then P.Small(add, NUMBERS .. unit .. "." .. row .. ".") end end
	end
	return out
end

-- how many settings differ, and the first one this ElvUI does not have (it is then left alone altogether)
local function Compare(E, H, rows)
	local differ, missing = 0, nil
	for _, r in ipairs(rows) do
		local cur = H.Get(E.db, r[1])
		if cur == nil then if not r[3] then missing = missing or r[1] end
		elseif cur ~= r[2] then differ = differ + 1 end
	end
	return differ, missing
end

-- ElvUI's own filter lists. A list that is missing or empty makes its group show everything, so they go in before the groups
-- and leave only when no profile points at them.
local function Filters(E) local u = type(E.global) == "table" and E.global.unitframe return type(u) == "table" and type(u.aurafilters) == "table" and u.aurafilters or nil end
local function PutLists(E)
	local filters, changed = Filters(E), false
	if not filters then return false end
	for name, rows in pairs(P.LISTS) do
		local spells, n = {}, 0
		for _, r in ipairs(rows) do for i = 2, #r do spells[r[i]] = { enable = true, priority = 0 } n = n + 1 end end
		local have, same = filters[name], 0
		for id, s in pairs(type(have) == "table" and type(have.spells) == "table" and have.spells or {}) do same = (spells[id] and type(s) == "table" and s.enable) and same + 1 or -1e6 end
		if same ~= n then filters[name] = { type = "Whitelist", desc = "BonhommeHUD, /bhud plates", spells = spells } changed = true end
	end
	return true, changed
end
-- do the nameplates of a profile (or what = "unitframe": its party and raid frames, Party.lua) use one of our lists (or the one named)?
local function Uses(profile, only, what)
	what = what or "nameplates"
	local units = type(profile) == "table" and type(profile[what]) == "table" and profile[what].units
	for _, u in pairs(type(units) == "table" and units or {}) do
		for _, row in ipairs({ "auras", "debuffs", "buffs" }) do
			local lists = type(u) == "table" and type(u[row]) == "table" and u[row].filterLists
			for _, g in pairs(type(lists) == "table" and lists or {}) do
				if type(g) == "table" then
					local show, hide = g.useAllowlist and g.allowList, g.useBlocklist and g.blockList
					if only then if show == only then return true end elseif show and (P.LISTS[show] or show == OLD_LIST) or hide and P.LISTS[hide] then return true end
				end
			end
		end
	end
	return false
end
local function InUse(E, only)
	local function either(profile) return Uses(profile, only) or Uses(profile, only, "unitframe") end
	if either(E.db) then return true end
	for _, profile in pairs(type(ElvDB) == "table" and type(ElvDB.profiles) == "table" and ElvDB.profiles or {}) do if either(profile) then return true end end
	return false
end
local function DropLists(E)
	local filters = Filters(E)
	if not filters then return end
	if filters[OLD_LIST] and not InUse(E, OLD_LIST) then filters[OLD_LIST] = nil end
	if InUse(E) then return end
	for name in pairs(P.LISTS) do filters[name] = nil end
end

-- the game (and so ElvUI) takes no change to these rows in a fight or a battleground
local function Busy(E)
	if call(InCombatLockdown) == true then return "you are in a fight. Try again when it ends" end
	local inside, kind = call(IsInInstance)
	if inside == true and (kind == "pvp" or kind == "arena") or call(E.IsRestrictedAuras, E) == true then return "the game takes no change to these icons in a battleground or a boss fight. Try again outside" end
end

-- is it on here, what was there before, and the rows. A profile copied from one that has the icons has them as well, with no
-- record of its own: it takes a copy of that one's, so its undo works too. set: whose records and rows (Party.lua has its own)
local PLATES = { prev = "platesPrev", on = "platesOn", rows = Rows }
local function State(E, prof, H, me, set)
	set = set or PLATES
	local db = DB() or {}
	local prevs, ons = type(db[set.prev]) == "table" and db[set.prev] or {}, type(db[set.on]) == "table" and db[set.on] or {}
	local on, prev = ons[prof], type(prevs[prof]) == "table" and prevs[prof] or nil
	if not prev and Uses(E.db, nil, set.what) then
		local from
		for other in pairs(ons) do if type(prevs[other]) == "table" and (not from or other < from) then from = other end end
		if from then on, prev = ons[from], {} for k, v in pairs(prevs[from]) do prev[k] = v end end
	end
	return on, prev, set.rows(E, H, prev, me)
end

-- write the rows that differ, keeping each value from before the first time only. take(path, current value) = may this one go in
local function Put(E, H, rows, prev, take)
	local n = 0
	for _, r in ipairs(rows) do
		local cur = H.Get(E.db, r[1])
		if cur ~= nil and cur ~= r[2] and (not take or take(r[1], cur)) then
			local ok, _, before = H.Set(E.db, r[1], r[2])
			if ok then n = n + 1 if prev[r[1]] == nil then prev[r[1]] = before end end
		end
	end
	return n
end

-- 1.31.0: the same tools for the party and raid frames (Party.lua)
P.Kit = { call = call, N = N, Core = Core, DB = DB, Sub = Sub, Me = Me, Live = Live, Groups = Groups, Compare = Compare, Filters = Filters, PutLists = PutLists, DropLists = DropLists,
	Uses = Uses, Busy = Busy, State = State, Put = Put, Small = P.Small, MaySmall = P.MaySmall, SAVES = SAVES, FLAG = FLAG, NOT_BIG = NOT_BIG }

function P.Apply(Out)
	local E, prof, H = Live()
	if not E then Out(prof .. ". Nothing changed.") return false end
	local C, db = Core(), DB()
	if not db then return false end
	if C.Profiles and prof == C.Profiles.OLD then Out("\"" .. prof .. "\" is your untouched fallback: switch to a HUD profile first (/bhud s8, /bhud mac). Nothing changed.") return false end
	local busy = Busy(E)
	if busy then Out("nameplates: " .. busy .. ". Nothing changed.") return false end
	local me = Me()
	local on, prev, rows = State(E, prof, H, me)
	local differ, missing = Compare(E, H, rows)
	if missing or not Filters(E) then
		Out("nameplates: this ElvUI does not have the filters this needs (" .. tostring(missing or "its filter lists") .. "). Nothing changed.")
		return false
	end
	local _, listed = PutLists(E)
	if on == P.SET and differ == 0 and not listed then Out("the nameplate icons are already on (" .. prof .. "). Nothing changed. /bhud plates off takes them off.") return true end
	prev = prev or {}
	Put(E, H, rows, prev)
	Sub(db, "platesPrev")[prof] = prev
	Sub(db, "platesOn")[prof] = P.SET
	Sub(db, "platesFor")[prof] = me.key
	P.key = me.key
	DropLists(E)
	H.Apply()
	-- friendly nameplates you had switched off come on for the icons, the first time only: what you choose afterwards stands
	local back = false
	if type(db.platesFriendly) ~= "table" then
		db.platesFriendly = { was = db.friendlyPlates, by = P.SET }
		if db.friendlyPlates == false and C.FriendlyRule then C.FriendlyRule(nil) back = true end
	end
	Out("nameplate icons on for friendly and enemy players (" .. prof .. ", " .. differ .. " settings)." .. (back and " Friendly nameplates, which you had off, are on again." or "")
		.. " /bhud plates off puts everything back. Type /reload once before your next battleground, so every plate starts with them.")
	return true
end

function P.Undo(Out)
	local E, prof, H = Live()
	if not E then Out(prof .. ". Nothing changed.") return false end
	local db = DB()
	local busy = Busy(E)
	if busy then Out("nameplates: " .. busy .. ". Nothing changed.") return false end
	local _, prev = State(E, prof, H, Me())
	if not db or not prev or next(prev) == nil then Out("nothing to undo on " .. prof .. ": /bhud plates on was never typed there.") return false end
	local back, failed = 0, 0
	for path, before in pairs(prev) do if H.Set(E.db, path, before) then back = back + 1 else failed = failed + 1 end end
	Sub(db, "platesPrev")[prof] = nil
	Sub(db, "platesOn")[prof] = nil
	Sub(db, "platesFor")[prof] = nil
	DropLists(E)
	H.Apply()
	-- friendly nameplates that came on for the icons go back off with the last profile that has them, unless you chose since
	if type(db.platesFriendly) == "table" and next(db.platesOn) == nil then
		local was = db.platesFriendly.was
		db.platesFriendly = nil
		if was == false and db.friendlyPlates == nil and Core().FriendlyRule then Core().FriendlyRule(false) end
	end
	Out("nameplate icons off (" .. prof .. "): " .. back .. " settings put back" .. (failed > 0 and (", " .. failed .. " could not be") or "") .. ". Type /reload once to see it everywhere.")
	return true
end

function P.Preview(Out)
	local E, prof, H = Live()
	local me = Me()
	local state = "nameplate icons: " .. (E and "" or prof .. ". With it, this is what they show:")
	if E then
		local on, prev, rows = State(E, prof, H, me)
		local differ = Compare(E, H, rows)
		if on == P.SET then state = "nameplate icons are on (" .. prof .. ")" .. (differ > 0 and (", " .. differ .. " settings changed since: /bhud plates on sets them again") or "") .. ". /bhud plates off takes them off."
		elseif prev and next(prev) then state = "nameplate icons: an older set is on (" .. prof .. "). /bhud plates on brings it up to date, /bhud plates off takes it off."
		else state = "nameplate icons are off (" .. prof .. "). /bhud plates on puts them on, /bhud plates off takes them off again." end
	end
	Out(state)
	local spell = DISPELS[me.class] and DISPELS[me.class][1]
	print("  |cffffd700Enemy players|r, on the plate, largest: your own debuffs. Right of it, as large: crowd control on them, with the time left")
	print("     above: " .. (me.purge and "the buffs you can take off with " .. me.purge .. ", what ends soonest first; then " or "") .. "big saves, slows and healing cuts from others, and what they just pressed (30 seconds or less)")
	if spell and not me.purge then print("     the day you learn " .. spell .. ", the buffs it takes off come first in that row, by themselves") end
	print("  |cffffd700Friendly players|r, right of the name: crowd control on them, with the time left")
	print("     first row: debuffs you can take off")
	print("     second row: every buff you cast, then from others: big saves, the flag, what your class could cast, shields, heals and Freedom")
	print("  Which of these spells the game knows by class: /bhud plates check. Friendly nameplates show everywhere; to hide them in cities: /bhud friendly city, or Shift+V on the spot")
end

-- /bhud plates check: what this client says of the spells above, a line for each question. It asks about the spell, never a player
local function Exists(id)
	local f = type(C_Spell) == "table" and C_Spell.DoesSpellExist
	return type(f) ~= "function" or call(f, id) == true
end
-- every rank tagged, some, none; asked = false when the client gives no answer at all
local function Tagged(names, ids, ...)
	local yes, some, no, asked = {}, {}, {}, false
	for _, name in ipairs(names) do
		local hit, miss = 0, 0
		for _, id in ipairs(ids[name]) do
			if Exists(id) then
				local got = false
				for i = 1, select("#", ...) do
					local answer = call((select(i, ...)), id)
					if type(answer) == "boolean" then asked = true got = got or answer end
				end
				if got then hit = hit + 1 else miss = miss + 1 end
			end
		end
		if hit > 0 and miss == 0 then yes[#yes + 1] = name elseif hit > 0 then some[#some + 1] = name .. " (some ranks)" elseif miss > 0 then no[#no + 1] = name end
	end
	return asked, yes, some, no
end
local function Join(a, b) local t = {} for _, l in ipairs({ a, b or {} }) do for _, v in ipairs(l) do t[#t + 1] = v end end return #t > 0 and table.concat(t, ", ") or "none" end
function P.Report()
	local spell, auras = type(C_Spell) == "table" and C_Spell or {}, type(C_UnitAuras) == "table" and C_UnitAuras or {}
	local names, ids, gone, out = {}, {}, {}, {}
	for _, r in ipairs(P.LISTS[CC]) do names[#names + 1] = r[1] end
	for _, list in ipairs({ CC, SLOWS, SAVES, FLAG, MINE.PRIEST, MINE.PALADIN, MINE.SHAMAN }) do
		for _, r in ipairs(P.LISTS[list]) do
			local t, missing = {}, false
			for i = 2, #r do t[#t + 1] = r[i] missing = missing or not Exists(r[i]) end
			ids[r[1]] = t
			if missing then gone[#gone + 1] = r[1] end
		end
	end
	local asked, yes, some, no = Tagged(names, ids, spell.IsSpellCrowdControl)
	if asked then
		out[1] = "crowd control: the game tags " .. #yes .. " of " .. (#yes + #some + #no) .. " as such. " .. ((#no + #some > 0) and ("Not tagged: " .. Join(no, some)
			.. ". On enemies these show anyway, picked by name. On allies they do not: the game lets no addon pick a debuff on an ally by name.") or "All of them show, on enemies and on allies.")
	else out[1] = "crowd control: this client does not say which spells it tags." end
	asked, yes, some, no = Tagged(BIG, ids, auras.AuraIsBigDefensive, spell.IsExternalDefensive)
	if asked then
		out[2] = "big saves: tagged " .. Join(yes, some) .. "; not tagged " .. Join(no) .. ". On allies all of them show, by name. On enemies one that is not tagged still shows, as a buff of 30 seconds or less."
	else out[2] = "big saves: this client does not say which spells it tags." end
	if #gone > 0 then out[3] = "not in this client: " .. Join(gone) .. ". Harmless: those never show." end
	return out
end

-- 1.28.0 hid friendly nameplates in cities and inns by itself. That was its choice, not yours: it goes at the first login,
-- once, so a /bhud friendly city you type afterwards stays. True when it was there
local function DropCityRule(db)
	local r = db.platesFriendly
	if type(r) ~= "table" or r.by then return false end
	r.by = P.SET
	if db.friendlyPlates ~= "city" or not Core().FriendlyRule then return false end
	Core().FriendlyRule(nil)
	return true
end

-- at a login, when a spell is learnt, or when the fight that was in the way ends: the lists are put back if ElvUI's own "reset
-- filters" deleted them, an older set is brought up to date, and the two rows that follow the character are set for this one.
-- Only those: a size, a place or a filter you changed yourself stays. learnt = you are playing, not logging in
function P.Login(learnt)
	local db = DB()
	if not db then return false end
	local say, C = {}, Core()
	if DropCityRule(db) then say[1] = "friendly nameplates now stay on in cities too. If your frames drop in a crowded one, /bhud friendly city hides them there again" end
	local E, prof, H = Live()
	local me, changed = Me(), false
	if E and Uses(E.db) then
		P.key = me.key
		local on, prev, rows = State(E, prof, H, me)
		if on and prev then Sub(db, "platesPrev")[prof] = prev Sub(db, "platesOn")[prof] = on end
		local before = Sub(db, "platesFor")[prof]
		local old, other = on and prev and on ~= P.SET, on and prev and before ~= me.key
		if Busy(E) then
			if old or other then P.frame:RegisterEvent("PLAYER_REGEN_ENABLED") end          -- tried again when the fight ends
		else
			local _, listed = PutLists(E)
			local n = 0
			if old then
				local mine = {}          -- a number you set yourself: looked at before the first of its settings changes
				for _, r in ipairs(rows) do if r[1]:find(NUMBERS, 1, true) == 1 then mine[r[1]] = P.MaySmall(E, H, r[1]) end end
				n = Put(E, H, rows, prev, function(path, cur) return path:find(".filterLists.", 1, true) or path:find(".sort", 1, true) or WAS[path:sub(#NP + 1)] == cur or mine[path] end)
				if on ~= "1.29.0" then say[#say + 1] = "on enemies your own debuffs come first, and friends show what you cast or can cast" end
				say[#say + 1] = "the time left on the small icons is smaller now, at their bottom edge, so you see the icon"
			elseif other then
				n = Put(E, H, rows, prev, function(path) return path:find(".buffs.filterLists.", 1, true) end)
				if learnt and me.purge and before == me.class then say[1] = "you know " .. me.purge .. " now, so the buffs it takes off an enemy come first above your own debuffs" end
			end
			if old or other then Sub(db, "platesOn")[prof] = P.SET Sub(db, "platesFor")[prof] = me.key DropLists(E) end
			changed = listed or n > 0
			if changed then H.Apply() end
		end
	end
	if #say > 0 and C.Out then C.Out("nameplates (" .. P.SET .. "): " .. table.concat(say, "; ") .. ".") end
	return changed
end

local function Guard(where, f, Out)
	local ok, err = pcall(f, Out)
	if ok then return end
	P.lastError = { where = where, text = tostring(err) }
	if Out then Out("nameplates: that did not work (" .. tostring(err) .. "). /bhud plates off puts back what was changed.") end
end
function P.Command(arg, Out)
	if arg == "" or arg == "preview" then Guard("looking", P.Preview, Out)
	elseif arg == "on" or arg == "apply" then Guard("putting it on", P.Apply, Out)
	elseif arg == "off" or arg == "undo" or arg == "revert" then Guard("taking it off", P.Undo, Out)
	elseif arg == "check" then Guard("asking the game", function() for _, l in ipairs(P.Report()) do Out(l) end end, Out)
	else Out("usage: /bhud plates  |  /bhud plates on  |  /bhud plates off  |  /bhud plates check") end
end

local frame = CreateFrame("Frame")
P.frame = frame
for _, e in ipairs(P.EVENTS) do frame:RegisterEvent(e) end
local waiting = false
frame:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(5, function() Guard("at login", function() P.Login(false) end) end) return end      -- once ElvUI has read its profile
	if event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event)
	elseif not P.key or Me().key == P.key then return end      -- the spellbook event comes often; a spell that matters, twice in a character's life
	if waiting then return end
	waiting = true
	C_Timer.After(2, function() waiting = false Guard("when a spell was learnt", function() P.Login(true) end) end)
end)
