-- BonhommeHUD 1.27.0 (22 Dec 2026): Keys.lua, one press each for the Hearthstone, the consumables, your class's buffs and
-- the emotes. The buffs have a page of their own for each class, for yourself or for a friend.
--
-- WHAT IT DOES. The console on his desk (an MX Creative Keypad) sends one shortcut a key: Ctrl+Shift or Ctrl+Option+Shift and
-- a letter or a digit, the KEYS table below. Any keyboard can send them. Each shortcut clicks one button of this file.
--   items    the best one of its kind you carry and can use, chosen from the game's own data for the item (the name of what it
--            does, its kind, the level it asks for), so a better potion or bandage takes over by itself.
--   buffs    the same nine keys on every class, each with that class's spell. A blessing or a fortitude goes to the ally under
--            your cursor, else your friendly target, else you: the order Bless.lua uses.
--   emotes   the game's own emotes, at your target when you have one, run as the one-line macro you could write yourself.
--
-- WHAT IT NEVER DOES. One press does one thing: one item, one spell or one emote, and only on a press. It types no text, never
-- picks your target, writes no key binding of yours (these are override bindings, gone at logout) and never takes a shortcut
-- that is already yours: that one is left alone and /bhud keys names it.
--
-- IN A FIGHT the game locks what a button does, so the choice is made between fights: when a fight ends, your bags, level,
-- spells or weapon change, and once more as a fight starts. Healing and mana potions carry the next two weaker ones as well,
-- for the day the best runs out in the middle of a fight; potions share one cooldown, so a press still drinks one.
-- Every call into the game is guarded: a fault here is kept for /bhud check and reaches no other part.

local ADDON_NAME, ns = ...
local K = {}
ns.Keys = K
if type(ns.Highlight) ~= "table" then ns.Highlight = nil end

local CS, ACS = "CTRL-SHIFT-", "ALT-CTRL-SHIFT-"
local HEARTHSTONE = 6948

-- THE KEYS: { id, shortcut, page, label }. The console's file is built from this table and its test reads it here.
local KEYS = {
	{ "hearth", CS .. "H", "play", "Hearthstone" },
	-- in a fight
	{ "health", CS .. "A", "fight", "healing potion" },
	{ "stone", CS .. "B", "fight", "healthstone" },
	{ "mana", CS .. "C", "fight", "mana potion" },
	{ "bandage", CS .. "D", "fight", "bandage" },
	{ "swift", CS .. "E", "fight", "swiftness potion" },
	{ "free", CS .. "F", "fight", "free action potion" },
	{ "bomb", CS .. "G", "fight", "bomb" },
	{ "cure", CS .. "I", "fight", "poison cure" },
	{ "potion", CS .. "J", "fight", "other potion" },
	-- before a fight
	{ "food", CS .. "K", "ready", "food" },
	{ "drink", CS .. "L", "ready", "drink" },
	{ "feast", CS .. "M", "ready", "food that buffs" },
	{ "elixir", CS .. "N", "ready", "elixir" },
	{ "scroll", CS .. "O", "ready", "scroll" },
	{ "weapon", CS .. "P", "ready", "weapon stone, oil or lure" },
	{ "invis", CS .. "Q", "ready", "invisibility potion" },
	{ "water", CS .. "R", "ready", "water breathing or swim speed" },
	{ "flask", CS .. "S", "ready", "flask" },
	-- your class's buffs, in the order of BUFFS below
	{ "buff1", CS .. "1", "buffs" }, { "buff2", CS .. "2", "buffs" }, { "buff3", CS .. "3", "buffs" },
	{ "buff4", CS .. "4", "buffs" }, { "buff5", CS .. "5", "buffs" }, { "buff6", CS .. "6", "buffs" },
	{ "buff7", CS .. "7", "buffs" }, { "buff8", CS .. "8", "buffs" }, { "buff9", CS .. "9", "buffs" },
	-- emotes: the game's own word for each, as you would type it (the client's strings of 1.60.1; every language takes these too).
	-- Run as a line of a macro, which is the player's own way in: the game keeps the call behind an emote from addons
	{ "e_hello", ACS .. "A", "talk", "/hello" }, { "e_bye", ACS .. "B", "talk", "/bye" }, { "e_thanks", ACS .. "C", "talk", "/thank" },
	{ "e_yes", ACS .. "D", "talk", "/nod" }, { "e_no", ACS .. "E", "talk", "/no" }, { "e_sorry", ACS .. "F", "talk", "/apologize" },
	{ "e_welcome", ACS .. "G", "talk", "/welcome" }, { "e_grats", ACS .. "H", "talk", "/congratulate" }, { "e_laugh", ACS .. "I", "talk", "/laugh" },
	{ "e_help", ACS .. "J", "group", "/helpme" }, { "e_heal", ACS .. "K", "group", "/healme" }, { "e_oom", ACS .. "L", "group", "/oom" },
	{ "e_follow", ACS .. "M", "group", "/followme" }, { "e_wait", ACS .. "N", "group", "/wait" }, { "e_charge", ACS .. "O", "group", "/charge" },
	{ "e_incoming", ACS .. "P", "group", "/incoming" }, { "e_flee", ACS .. "Q", "group", "/flee" }, { "e_attack", ACS .. "R", "group", "/attacktarget" },
	{ "e_dance", ACS .. "S", "fun", "/dance" }, { "e_cheer", ACS .. "T", "fun", "/cheer" }, { "e_joke", ACS .. "U", "fun", "/silly" },
	{ "e_flirt", ACS .. "V", "fun", "/flirt" }, { "e_train", ACS .. "W", "fun", "/train" }, { "e_roar", ACS .. "X", "fun", "/roar" },
	{ "e_chicken", ACS .. "Y", "fun", "/chicken" }, { "e_flex", ACS .. "Z", "fun", "/flex" }, { "e_horde", CS .. "T", "fun", "/forthehorde" },
	{ "e_wave", CS .. "U", "gesture", "/wave" }, { "e_bow", CS .. "V", "gesture", "/bow" }, { "e_salute", CS .. "W", "gesture", "/salute" },
	{ "e_kiss", CS .. "X", "gesture", "/kiss" }, { "e_clap", CS .. "Y", "gesture", "/clap" }, { "e_point", CS .. "Z", "gesture", "/point" },
	{ "e_cry", CS .. "0", "gesture", "/cry" }, { "e_rude", ACS .. "1", "gesture", "/rude" }, { "e_sit", ACS .. "2", "gesture", "/sit" },
}
K.KEYS = KEYS
local PAGES = { { "play", "Home" }, { "fight", "In a fight" }, { "ready", "Before a fight" }, { "buffs", "Buffs" }, { "talk", "Emotes" }, { "group", "Emotes" }, { "fun", "Emotes" }, { "gesture", "Emotes" } }

-- THE BUFFS: nine a class, in key order. { label, { spells, the first you know is the one }, how }
--   how: "ally" = cursor ally, friendly target, else you   "stay" = a second press does not take it off   nil = on yourself
--   "bless" = the smart Bless macro of Bless.lua when this character has it, else the spells
-- Names from Wowhead's WoW Forever spell lists, read 22 Dec 2026, for the priest, the paladin and the shaman; the other
-- classes from Classic. A spell this character has not learned is never put on a key.
local BUFFS = {
	PRIEST = {
		{ "Fortitude", { "Power Word: Fortitude" }, "ally" }, { "Shield", { "Power Word: Shield" }, "ally" }, { "Renew", { "Renew" }, "ally" },
		{ "Inner Fire", { "Inner Fire" } }, { "Shadow Protection", { "Shadow Protection" }, "ally" }, { "Spirit", { "Divine Spirit" }, "ally" },
		{ "Shadowform", { "Shadowform" }, "stay" }, { "Touch of Weakness", { "Touch of Weakness", "Shadowguard", "Fear Ward", "Feedback" } }, { "Levitate", { "Levitate" }, "ally" } },
	PALADIN = {
		{ "Bless, the smart key", { "Blessing of Might" }, "bless" }, { "Might", { "Blessing of Might" }, "ally" }, { "Wisdom", { "Blessing of Wisdom" }, "ally" },
		{ "Seal", { "Seal of Command", "Seal of Righteousness" } }, { "Kings", { "Blessing of Kings", "Blessing of Sanctuary", "Blessing of Salvation" }, "ally" }, { "Freedom", { "Blessing of Freedom" }, "ally" },
		{ "Aura", { "Retribution Aura", "Devotion Aura" }, "stay" }, { "Protection", { "Blessing of Protection" }, "ally" }, { "Divine Shield", { "Divine Shield", "Divine Protection" } } },
	SHAMAN = {
		{ "Lightning Shield", { "Lightning Shield" } }, { "Weapon", { "Windfury Weapon", "Flametongue Weapon", "Rockbiter Weapon" } }, { "Ghost Wolf", { "Ghost Wolf" } },
		{ "Strength totem", { "Strength of Earth Totem" } }, { "Stoneskin totem", { "Stoneskin Totem" } }, { "Air totem", { "Windfury Totem", "Grace of Air Totem" } },
		{ "Water totem", { "Mana Spring Totem", "Healing Stream Totem" } }, { "Water Breathing", { "Water Breathing" }, "ally" }, { "Water Walking", { "Water Walking" }, "ally" } },
	MAGE = {
		{ "Intellect", { "Arcane Intellect" }, "ally" }, { "Armor", { "Mage Armor", "Ice Armor", "Frost Armor" } }, { "Mana Shield", { "Mana Shield" } },
		{ "Ice Barrier", { "Ice Barrier" } }, { "Fire Ward", { "Fire Ward" } }, { "Frost Ward", { "Frost Ward" } },
		{ "Dampen Magic", { "Dampen Magic" }, "ally" }, { "Amplify Magic", { "Amplify Magic" }, "ally" }, { "Slow Fall", { "Slow Fall" } } },
	WARLOCK = {
		{ "Armor", { "Demon Armor", "Demon Skin" } }, { "Underwater", { "Unending Breath" }, "ally" }, { "Shadow Ward", { "Shadow Ward" } },
		{ "Detect", { "Detect Greater Invisibility", "Detect Invisibility", "Detect Lesser Invisibility" }, "ally" }, { "Soul Link", { "Soul Link" } } },
	DRUID = {
		{ "Mark", { "Mark of the Wild" }, "ally" }, { "Thorns", { "Thorns" }, "ally" }, { "Rejuvenation", { "Rejuvenation" }, "ally" },
		{ "Regrowth", { "Regrowth" }, "ally" }, { "Barkskin", { "Barkskin" } }, { "Nature's Grasp", { "Nature's Grasp" } },
		{ "Clarity", { "Omen of Clarity" } }, { "Abolish Poison", { "Abolish Poison", "Cure Poison" }, "ally" }, { "Innervate", { "Innervate" }, "ally" } },
	HUNTER = {
		{ "Hawk", { "Aspect of the Hawk" }, "stay" }, { "Monkey", { "Aspect of the Monkey" }, "stay" }, { "Cheetah", { "Aspect of the Cheetah" }, "stay" },
		{ "Pack", { "Aspect of the Pack" }, "stay" }, { "Wild", { "Aspect of the Wild" }, "stay" }, { "Trueshot", { "Trueshot Aura" }, "stay" },
		{ "Rapid Fire", { "Rapid Fire" } }, { "Mend Pet", { "Mend Pet" } }, { "Beast", { "Aspect of the Beast" }, "stay" } },
	WARRIOR = {
		{ "Battle Shout", { "Battle Shout" } }, { "Bloodrage", { "Bloodrage" } }, { "Berserker Rage", { "Berserker Rage" } },
		{ "Shield Block", { "Shield Block" } }, { "Shield Wall", { "Shield Wall" } }, { "Last Stand", { "Last Stand" } },
		{ "Retaliation", { "Retaliation" } }, { "Recklessness", { "Recklessness" } }, { "Death Wish", { "Death Wish" } } },
	ROGUE = {
		{ "Stealth", { "Stealth" }, "stay" }, { "Sprint", { "Sprint" } }, { "Evasion", { "Evasion" } },
		{ "Slice and Dice", { "Slice and Dice" } }, { "Blade Flurry", { "Blade Flurry" } }, { "Adrenaline Rush", { "Adrenaline Rush" } },
		{ "Cold Blood", { "Cold Blood" } }, { "Vanish", { "Vanish" } } },
}
K.BUFFS = BUFFS

local ALLY = "[@mouseover,help,nodead][help,nodead][@player] "

------------------------------------------------------------------------------------------------ small helpers
K.state = { buttons = {}, bound = {}, taken = {}, pick = {}, failed = {}, saidAt = {}, items = {}, asked = {}, last = {} }
local st = K.state
local concat, sort = table.concat, table.sort

local function Fault(where, err) K.lastError = { where = where, text = tostring(err) } end
local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d, e = pcall(f, ...)
	if ok then return a, b, c, d, e end
end
local function Secret(v)
	if type(issecretvalue) ~= "function" then return false end
	local ok, s = pcall(issecretvalue, v)
	return not ok or s == true
end
local function S(v) if v == nil or Secret(v) then return nil end if type(v) == "string" and v ~= "" then return v end end
local function N(v) if v == nil or Secret(v) then return nil end if type(v) == "number" then return v end end
local function Yes(v) if v == nil or Secret(v) then return false end return v == true or v == 1 end
local function Lib(name) local t = rawget(_G, name) return type(t) == "table" and t or {} end
local function Locked() return Yes(call(InCombatLockdown)) end
local function Now() return N(call(GetTime)) or 0 end
local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local function Say(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. msg) end
local function Class() local _, c = call(UnitClass, "player") return S(c) end

-- "CTRL-SHIFT-H" as it reads on a Mac keyboard
local function Shown(key)
	local mods, last = key:match("^(.*%-)([^%-]+)$")
	return ((mods or ""):gsub("CTRL%-", "Ctrl+"):gsub("ALT%-", "Option+"):gsub("SHIFT%-", "Shift+")) .. (last or key)
end
K.Shown = Shown

function K.Settings()
	local db = rawget(_G, "BonhommeHUDDB")
	if type(db) ~= "table" then return nil end
	if type(db.keys) ~= "table" then db.keys = {} end
	if db.keys.on == nil then db.keys.on = true end
	return db.keys
end
local function On() local s = K.Settings() return s ~= nil and s.on ~= false and BonhommeHUDDB.enabled ~= false end      -- /bhud revert switches them off too

------------------------------------------------------------------------------------------------ what an item is
local PHYSICAL = { WARRIOR = true, ROGUE = true, HUNTER = true }
local CASTER = { PRIEST = true, MAGE = true, WARLOCK = true }
local HITS = { "strength", "agility", "giants", "mongoose", "force", "ferocity", "frenzy", "firewater", "predatory" }
local CASTS = { "intellect", "wisdom", "spirit", "sages", "arcane", "mageblood", "cleric", "the owl", "the whale", "spellblasting", "mender" }
local SCHOOL = { ["fire power"] = { MAGE = true, WARLOCK = true, SHAMAN = true }, ["frost power"] = { MAGE = true, SHAMAN = true },
	["shadow power"] = { PRIEST = true, WARLOCK = true }, ["holy power"] = { PRIEST = true, PALADIN = true }, ["nature power"] = { SHAMAN = true, DRUID = true } }

local function Has(text, words)
	for _, w in ipairs(words) do if text:find(w, 1, true) then return true end end
	return false
end

-- a strength elixir is no use to a priest, and an alchemist carries many to sell: a buff that this class gets nothing from is
-- never picked. A buff this does not know counts as useful.
local function Suits(name, class)
	for power, who in pairs(SCHOOL) do if name:find(power, 1, true) then return who[class or ""] == true end end
	if CASTER[class or ""] and Has(name, HITS) then return false end
	if PHYSICAL[class or ""] and Has(name, CASTS) then return false end
	return true
end
K.Suits = Suits

local LURES = { ["shiny bauble"] = true, ["nightcrawlers"] = true, ["bright baubles"] = true, ["aquadynamic fish attractor"] = true, ["flesh eating worm"] = true, ["aquadynamic fish lens"] = true }

-- the kind of key an item belongs to, from the game's own words for it, or nil. Second value: added to its rank inside the
-- kind; third: what it fits (for the weapon key)
-- it = { name, spell, class, sub } in lower case; class and sub are the game's item class and subclass numbers
function K.Kind(it)
	local n, s, c, sub = it.name, it.spell, it.class, it.sub
	-- only things you use up: consumables (0), trade goods (7) and item enhancements (8). A recipe or a quest item with the
	-- same name is another class
	if not n or not s or (c ~= 0 and c ~= 7 and c ~= 8) then return nil end
	if n:find(":", 1, true) then return nil end              -- "Craftsman's Writ: Lesser Mana Potion": a paper that only bears the name
	if n:find("healthstone", 1, true) then return "stone" end
	if s == "first aid" or n:find("bandage$") then return "bandage" end
	if s == "food" then return "food", n:find("^conjured") and 0.6 or 0 end
	if s == "drink" then return "drink", n:find("^conjured") and 0.6 or 0 end
	if s == "nutritious food" then return "feast" end
	if s == "nutritious drink" then return "feastdrink" end
	if n:find("sharpening stone", 1, true) then return "weapon", 0, "sharp" end
	if n:find("weightstone", 1, true) then return "weapon", 0, "blunt" end
	if LURES[n] or n:find("lure$") then return "weapon", 0, "pole" end
	if Has(n, { "wizard oil", "mana oil", "shadow oil", "frost oil" }) then return "weapon", 0, "any" end
	if n:find("poison", 1, true) and Has(n, { "instant poison", "deadly poison", "crippling poison", "wound poison", "mind-numbing poison" }) then return "weapon", 0, "any" end
	if (n:find("bomb", 1, true) or n:find("dynamite", 1, true) or n:find("grenade", 1, true)) and not Has(n, { "flash bomb", "smoke bomb", "bomblet", "holy hand", "unsanctified" }) then return "bomb" end
	if Has(n, { "anti-venom", "poison cleansing", "restorative potion", "purification potion", "jungle remedy", "elemental purging" }) then return "cure" end
	if Has(n, { "water breathing" }) then return "water", 100 end
	if n == "swim speed potion" then return "water" end
	if n:find("discolored healing potion", 1, true) then return "health", -500 end      -- it takes most of it back afterwards
	if n:find("draught", 1, true) then return nil end                                  -- battleground issue: refused anywhere else
	if s == "healing potion" or n:find("^%a* ?healing potion$") then return "health" end
	if s == "restore mana" or s == "replenish mana" or n:find("mana potion$") then return "mana" end
	if n:find("rejuvenation potion", 1, true) then return "rejuvenation", -1000 end
	if n:find("^swiftness potion") then return "swift" end
	if n == "free action potion" or n == "living action potion" then return "free" end
	if n:find("invisibility potion", 1, true) then return "invis" end
	if n:find("^flask of") and c == 0 and sub == 3 then return "flask" end
	if n:find("^scroll of ") then
		if Has(n, { "of strength", "of agility", "of stamina", "of spirit", "of intellect", "of protection" }) then return "scroll" end
		return nil
	end
	if c == 0 and (sub == 2 or n:find("elixir", 1, true)) then
		if Has(n, { "detect", "dream vision", "water walking", "catseye", "noggenfogger", "zanza", "slaying" }) then return nil end
		return "elixir"
	end
	if c == 0 and sub == 1 and n:find("potion", 1, true) then
		if Has(n, { "experience", "sleep", "shrouding" }) then return nil end
		return "potion"
	end
	return nil
end

-- "Elixir of Lesser Defense" and "Elixir of Defense" are one family, and so are the ranks of a scroll: the stronger one is on
-- you, so the weaker is not offered
local function Family(name)
	local f = " " .. name .. " "
	for _, w in ipairs({ "minor", "lesser", "greater", "superior", "major", "ii", "iii", "iv", "v" }) do f = f:gsub(" " .. w .. " ", " ") end
	return (f:gsub("^%s+", ""):gsub("%s+$", ""))
end
K.Family = Family

-- everything the game says of an item, read once and kept; nil while the game is still fetching it
local function Item(id)
	local it = st.items[id]
	if it ~= nil then return it or nil end
	local C = Lib("C_Item")
	local get = C.GetItemInfo or rawget(_G, "GetItemInfo")
	if type(get) ~= "function" then return nil end
	local ok, name, _, _, level, need, _, _, _, _, _, _, class, sub = pcall(get, id)
	name = ok and S(name) or nil
	if not name then
		if not st.asked[id] then st.asked[id] = true call(C.RequestLoadItemDataByID, id) end
		return nil
	end
	local spell, spellID = call(C.GetItemSpell or rawget(_G, "GetItemSpell"), id)
	it = { id = id, title = name, name = name:lower(), spell = (S(spell) or ""):lower(), spellID = N(spellID), level = N(level) or 0, need = N(need) or 0, class = N(class), sub = N(sub) }
	if it.spell == "" then
		-- nothing happens on use (cloth, a grey), or the game has not said yet: a consumable is asked again, the rest is settled
		if it.class == 0 and not st.asked[id] then st.asked[id] = true call(C.RequestLoadItemDataByID, id) return nil end
		st.items[id] = false
		return nil
	end
	it.kind, it.extra, it.fits = K.Kind(it)
	if not it.kind then st.items[id] = false return nil end
	it.family = Family(it.name)
	st.items[id] = it
	return it
end

local function Usable(it, level)
	if it.need > level then return false end
	local can = Lib("C_PlayerInfo").CanUseItem
	if type(can) == "function" then
		local ok, yes = pcall(can, it.id)                -- a skill, a class or a reputation it asks for
		if ok and not Secret(yes) and yes == false then return false end
	end
	return true
end

-- is what this item gives still on you?
local function Up(spellID)
	if not spellID then return false end
	local a = call(Lib("C_UnitAuras").GetPlayerAuraBySpellID, spellID)
	return a ~= nil and not Secret(a) and type(a) == "table"
end

local SHARP = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }
local BLUNT = { [4] = true, [5] = true, [10] = true, [13] = true }
-- what is in the main hand: "sharp", "blunt", "pole" (for fishing) or nil
local function Hand()
	local id = N(call(GetInventoryItemID, "player", 16))
	if not id then return nil end
	local C = Lib("C_Item")
	local ok, _, _, _, _, _, class, sub = pcall(C.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant") or error, id)
	class, sub = ok and N(class) or nil, ok and N(sub) or nil
	if class ~= 2 or not sub then return nil end
	return sub == 20 and "pole" or (SHARP[sub] and "sharp") or (BLUNT[sub] and "blunt") or nil
end

-- the bags, sorted into kinds: kind -> items, best first
local function Carried()
	local C = Lib("C_Container")
	local slots, idOf = C.GetContainerNumSlots or rawget(_G, "GetContainerNumSlots"), C.GetContainerItemID or rawget(_G, "GetContainerItemID")
	local kinds, seen, class, level = {}, {}, Class(), N(call(UnitLevel, "player")) or 1
	for bag = 0, 5 do
		for slot = 1, math.min(N(call(slots, bag)) or 0, 60) do
			local id = N(call(idOf, bag, slot))
			if id and not seen[id] then
				seen[id] = true
				local it = Item(id)
				if it and Usable(it, level) then
					kinds[it.kind] = kinds[it.kind] or {}
					table.insert(kinds[it.kind], it)
				end
			end
		end
	end
	-- the item's own level says which is stronger. The level it asks for does not: Forever's Minor Healing Potion asks for 10 and
	-- the Lesser one for 3. The battle potions are the other way round, nearly all item level 25
	local function rank(it)
		if it.kind == "potion" then return it.need * 100 + it.level end
		return it.level * 100 + it.need + (it.extra or 0) * 1000
	end
	for _, list in pairs(kinds) do
		sort(list, function(a, b) local x, y = rank(a), rank(b) if x ~= y then return x > y end return a.id > b.id end)      -- every bandage is item level 1 in Forever; the better one has the higher number
	end
	return kinds, class
end

local function Suited(list, class)
	local out = {}
	for _, it in ipairs(list or {}) do if Suits(it.name, class) then out[#out + 1] = it end end
	return out
end

-- the next elixir or scroll whose family is not on you yet; the first one when all are
local function Next(list)
	local up = {}
	for _, it in ipairs(list) do if Up(it.spellID) then up[it.family] = true end end
	for family, id in pairs(st.last) do if Up(id) then up[family] = true end end    -- the last of its kind, used up and still on you
	for _, it in ipairs(list) do if not up[it.family] then return it end end
	return nil, #list > 0
end

-- what every item key uses now: id -> { items, best first }, and the ones whose buff is already on you
local function Choose()
	local kinds, class = Carried()
	local out, already = {}, {}
	local function first(list, n)
		local t = {}
		for i = 1, math.min(n or 1, list and #list or 0) do t[i] = list[i] end
		return #t > 0 and t or nil
	end
	local function plus(a, b)
		local t = {}
		for _, it in ipairs(a or {}) do t[#t + 1] = it end
		for _, it in ipairs(b or {}) do t[#t + 1] = it end
		return t
	end
	out.health = first(plus(kinds.health, kinds.rejuvenation), 3)
	out.mana = first(plus(kinds.mana, kinds.rejuvenation), 3)
	for _, k in ipairs({ "stone", "bandage", "swift", "free", "bomb", "cure", "invis", "water", "flask" }) do out[k] = first(kinds[k]) end
	out.potion = first(Suited(kinds.potion, class))
	out.food = first(plus(kinds.food, kinds.feast))
	out.drink = first(plus(kinds.drink, kinds.feastdrink))
	out.feast = first(plus(kinds.feast, kinds.feastdrink))
	for _, k in ipairs({ "elixir", "scroll" }) do
		local it, any = Next(Suited(kinds[k], class))
		if it then out[k] = { it } elseif any then already[k] = true end
	end
	local hand, fits = Hand(), {}
	for _, it in ipairs(kinds.weapon or {}) do
		if hand and (it.fits == hand or (it.fits == "any" and hand ~= "pole")) then fits[#fits + 1] = it end
	end
	out.weapon = first(fits)
	return out, already
end
K.Choose = Choose

------------------------------------------------------------------------------------------------ the buttons
local ITEM_KEYS = { "health", "stone", "mana", "bandage", "swift", "free", "bomb", "cure", "potion", "food", "drink", "feast", "elixir", "scroll", "weapon", "invis", "water", "flask" }
local LABEL = {}
for _, k in ipairs(KEYS) do LABEL[k[1]] = k[4] end

-- attributes are written only when they change, and never in a fight
local function Set(b, name, value)
	if b.set[name] == value then return end
	b.set[name] = value
	b:SetAttribute(name, value)
end
local function Load(id, t)
	local b = st.buttons[id]
	if not b then return end
	Set(b, "type", t.type) Set(b, "item", t.item) Set(b, "unit", t.unit) Set(b, "macro", t.macro) Set(b, "macrotext", t.text) Set(b, "target-slot", t.slot)
end

local function LoadItems()
	local picks, already = Choose()
	st.already = already
	for _, id in ipairs(ITEM_KEYS) do
		local list = picks[id]
		st.pick[id] = list
		if not list then Load(id, {})
		elseif id == "bomb" then Load(id, { type = "macro", text = "/use [@cursor] item:" .. list[1].id })
		elseif #list > 1 then
			local lines = {}
			for i, it in ipairs(list) do lines[i] = "/use item:" .. it.id end
			Load(id, { type = "macro", text = concat(lines, "\n") })
		elseif id == "weapon" then Load(id, { type = "item", item = "item:" .. list[1].id, slot = "16" })
		else Load(id, { type = "item", item = "item:" .. list[1].id, unit = (id == "bandage" or id == "scroll" or id == "cure") and "player" or nil }) end
	end
end

local function Known(name)
	local B = ns.Bless
	if type(B) ~= "table" or type(B.Trained) ~= "function" then return false end
	local book = st.book
	if book and book[name] then return true end
	local yes = B.Trained(name)
	if yes == nil and not book then return type(ns.Core) == "table" and type(ns.Core.Known) == "function" and call(ns.Core.Known, name) and true or false end
	return yes == true
end

local function LoadBuffs()
	local class = Class()
	st.class = class
	local list = BUFFS[class or ""] or {}
	st.book = type(ns.Bless) == "table" and call(ns.Bless.Book) or nil
	for i = 1, 9 do
		local id, b = "buff" .. i, list[i]
		local spell
		for _, name in ipairs(b and b[2] or {}) do if Known(name) then spell = name break end end
		st.pick[id] = spell and { spell = spell } or nil
		if b and spell and b[3] == "bless" and (N(call(GetMacroIndexByName, "Bless")) or 0) > 0 then
			st.pick[id].spell = "the Bless macro"
			Load(id, { type = "macro", macro = "Bless" })
		elseif spell then
			local how = b[3]
			Load(id, { type = "macro", text = "/cast " .. ((how == "ally" or how == "bless") and ALLY or "") .. (how == "stay" and "!" or "") .. spell })
		else Load(id, {}) end
	end
end

-- choose again; in a fight it waits for the end of it
local function Refresh()
	if not st.built or not On() then return end
	if Locked() then st.pending = true return end
	st.pending, st.dirty = false, false
	LoadItems()
	LoadBuffs()
end
local function Guarded(where, f, ...) local ok, err = pcall(f, ...) if not ok then Fault(where, err) end return ok end
K.Refresh = function() return Guarded("refresh", Refresh) end

local function Soon()
	st.dirty = true
	if st.waiting then return end
	st.waiting = true
	local go = function() st.waiting = false if st.dirty then K.Refresh() end end
	local T = Lib("C_Timer")
	if type(T.After) ~= "function" or not pcall(T.After, 0.4, go) then go() end
end

-- a press on a key that has nothing to use says so, once in three seconds; a press in a fight is answered the same way
local function Nothing(id)
	local now = Now()
	if st.saidAt[id] and now - st.saidAt[id] < 3 then return end
	st.saidAt[id] = now
	local i = tonumber(id:match("^buff(%d)$"))
	if i then
		local b = (BUFFS[st.class or ""] or {})[i]
		if b then Say(b[1] .. ": not learned on this character yet (" .. b[2][#b[2]] .. ").") else Say("no buff on this key for this class.") end
	elseif st.already and st.already[id] then Say("every " .. LABEL[id] .. " you carry for your class is already on you.")
	elseif id == "weapon" then Say("no stone, oil or lure in your bags that fits what is in your main hand.")
	else Say("no " .. LABEL[id] .. " in your bags that this character can use.") end
end

local function Pressed(b)
	local id = b.keyID
	local pick = st.pick[id]
	if not pick then Nothing(id) return end
	if (id == "elixir" or id == "scroll") and pick[1].spellID then st.last[pick[1].family] = pick[1].spellID end
end

local function Build()
	if st.built then return end
	local owner = CreateFrame("Frame", nil, UIParent)
	st.owner = owner
	for _, k in ipairs(KEYS) do
		local id = k[1]
		local b = CreateFrame("Button", "BonhommeHUDKey_" .. id, UIParent, "SecureActionButtonTemplate")
		b.keyID, b.set = id, {}
		b:RegisterForClicks("AnyDown")                           -- one press, one click: nothing on the way up
		b:SetAttribute("useOnKeyDown", true)                     -- whatever the game's own setting for its bars is
		st.buttons[id] = b
		-- the Hearthstone and the emotes never change; every other key is loaded by Refresh
		if id == "hearth" then Load(id, { type = "item", item = "item:" .. HEARTHSTONE })
		elseif id:find("^e_") then Load(id, { type = "macro", text = k[4] })
		else b:SetScript("PostClick", function(self) Guarded("press", Pressed, self) end) end
	end
	st.built = true
end

-- the shortcuts. One that already does something of yours stays yours
local function Bind()
	if type(SetOverrideBindingClick) ~= "function" then K.unsupported = true return end
	if st.boundAll then return end
	st.taken, st.failed = {}, {}
	for _, k in ipairs(KEYS) do
		local id, key = k[1], k[2]
		local has = S(call(GetBindingAction, key))
		if has == "" then has = nil end
		if has and id == "hearth" and (has == "ITEM item:" .. HEARTHSTONE or has:lower() == "item hearthstone") then
			st.bound[id] = "yours"                                -- the Hearthstone line of 22 Dec was run here: it does the same
		elseif has then st.taken[id] = has
		else
			local ok, err = pcall(SetOverrideBindingClick, st.owner, false, key, "BonhommeHUDKey_" .. id, "LeftButton")
			if ok then st.bound[id] = "ours" else st.failed[id] = true Fault("shortcut " .. key, err) end
		end
	end
	st.boundAll = true
end

local function Unbind()
	if st.owner and type(ClearOverrideBindings) == "function" then pcall(ClearOverrideBindings, st.owner) end
	st.bound, st.taken, st.failed, st.boundAll = {}, {}, {}, false
end

K.Stop = function() if not Locked() then Unbind() end end

local function Start()
	if not On() then return end
	if type(SetOverrideBindingClick) ~= "function" then K.unsupported = true return end
	if Locked() then st.pending = true return end
	Build() Bind() Refresh()
end
K.Start = function() return Guarded("start", Start) end

------------------------------------------------------------------------------------------------ events
local EVENTS = { "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "SPELLS_CHANGED",
	"PLAYER_EQUIPMENT_CHANGED", "ITEM_DATA_LOAD_RESULT", "UPDATE_MACROS", "UNIT_AURA" }
K.EVENTS = EVENTS
local driver = CreateFrame("Frame")
K.driver = driver
for _, e in ipairs(EVENTS) do
	if e ~= "UNIT_AURA" then pcall(driver.RegisterEvent, driver, e)
	elseif type(driver.RegisterUnitEvent) ~= "function" or not pcall(driver.RegisterUnitEvent, driver, e, "player") then pcall(driver.RegisterEvent, driver, e) end
end

local function OnEvent(_, e, a)
	if e == "PLAYER_LOGIN" or e == "PLAYER_ENTERING_WORLD" then
		K.Start() Soon()
		-- and once more when the other parts have settled: Bless.lua makes its macros a few seconds after the login
		if e == "PLAYER_ENTERING_WORLD" then pcall(Lib("C_Timer").After, 15, Soon) end
	elseif e == "PLAYER_REGEN_ENABLED" then
		if On() and not st.boundAll then K.Start() elseif st.pending then K.Refresh() end
	elseif e == "PLAYER_REGEN_DISABLED" then if st.dirty then K.Refresh() end          -- the last moment before the lock
	elseif e == "UNIT_AURA" then
		-- an elixir or a scroll ran out or went up: only when you carry one, and never in a fight
		if a == "player" and st.built and (st.pick.elixir or st.pick.scroll or (st.already and next(st.already))) and not Locked() then Soon() end
	elseif e == "UPDATE_MACROS" then
		-- Bless.lua rewrites its macro each time the cursor crosses a player: only its first appearance matters here
		if st.class == "PALADIN" and st.buttons.buff1 and not st.buttons.buff1.set.macro then Soon() end
	elseif e == "ITEM_DATA_LOAD_RESULT" then if st.asked[a or 0] then Soon() end
	else Soon() end
end
driver:SetScript("OnEvent", function(...) Guarded("event", OnEvent, ...) end)

------------------------------------------------------------------------------------------------ /bhud keys
local function Count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

function K.Lines()
	local lines = {}
	local function add(l) lines[#lines + 1] = l end
	if K.unsupported then add("console keys: this client lets no addon answer a shortcut, so none is on.") return lines end
	if not On() then add(BonhommeHUDDB.enabled == false and "console keys: off with the rest of the HUD (/bhud apply)" or "console keys: off (/bhud keys on)") return lines end
	if not st.boundAll then add("console keys: waiting for the fight to end, then they are on.") return lines end
	local n = Count(st.bound)
	add("console keys: " .. n .. " of " .. #KEYS .. " on. Hearthstone " .. Shown(KEYS[1][2]) .. ".")
	for _, p in ipairs({ "fight", "ready" }) do
		local t = {}
		for _, k in ipairs(KEYS) do
			if k[3] == p then
				local pick = st.pick[k[1]]
				t[#t + 1] = k[4] .. ": " .. (pick and pick[1].title or ((st.already and st.already[k[1]]) and "all on you" or "none"))
			end
		end
		add("  " .. (p == "fight" and "In a fight. " or "Before one. ") .. concat(t, "; ") .. ".")
	end
	local t = {}
	for i, b in ipairs(BUFFS[st.class or ""] or {}) do
		local pick = st.pick["buff" .. i]
		t[#t + 1] = i .. " " .. (pick and pick.spell or (b[1] .. " (not learned)"))
	end
	add("  Buffs. " .. (#t > 0 and concat(t, "; ") or "none for this class") .. ".")
	add("  Emotes: 36. /bhud keys list prints every shortcut.")
	if next(st.taken) then
		local u = {}
		for _, k in ipairs(KEYS) do if st.taken[k[1]] then u[#u + 1] = Shown(k[2]) .. " (" .. st.taken[k[1]] .. ")" end end
		add("  Already yours, left alone: " .. concat(u, ", ") .. ".")
	end
	if next(st.failed) then add("  The game refused " .. Count(st.failed) .. " of them; /bhud check has the reason.") end
	return lines
end

local USAGE = "usage: /bhud keys  |  /bhud keys list  |  /bhud keys on|off"
function K.Command(arg, out)
	local s = K.Settings()
	if not s then out("still loading, try again in a second") return end
	arg = arg or ""
	if arg == "" or arg == "status" then
		if not Locked() then K.Start() end
		local lines = K.Lines()
		out(lines[1])
		for i = 2, #lines do print(lines[i]) end
	elseif arg == "list" then
		out("every console key and the shortcut it sends:")
		for _, p in ipairs(PAGES) do
			local t = {}
			for _, k in ipairs(KEYS) do
				if k[3] == p[1] then
					local i = tonumber(k[1]:match("^buff(%d)$"))
					local b = i and (BUFFS[Class() or ""] or {})[i]
					t[#t + 1] = (i and (b and b[1] or "nothing") or k[4]) .. " " .. Shown(k[2])
				end
			end
			print("  " .. p[2] .. ": " .. concat(t, ", "))
		end
	elseif arg == "on" or arg == "off" then
		if Locked() then out("not in a fight: the game locks key bindings until it ends.") return end
		s.on = arg == "on"
		if s.on then K.Start() out(K.Lines()[1])
		else Unbind() out("console keys off: their shortcuts do what they did before. /bhud keys on brings them back.") end
	else out(USAGE) end
end
