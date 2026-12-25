-- BonhommeHUD 1.16.0 (15 Dec 2026), the last pass. Fixed: "/bhud state off" then "on" no longer books the gold that moved in
-- between as one gain or loss under "other" (the ledger starts again from the gold you hold when it is switched on); the
-- guide part takes BonhommeGuide's record for this character by name before it falls back to the first of its class.
-- New: the result of /bhud check is kept beside the characters (BonhommeHUDState.check), so the page a Claude session
-- reads says what this client has and what it lacks. Nothing else about what is read, or when, changed.
-- BonhommeHUD 1.10.0 (14 Dec 2026, gold ledger corrected in 1.10.1): State.lua, the silent record of the character you are on.
-- So that a helper outside the game can know where a character stands, with nothing showing on the screen.
--
-- What it does. It keeps one saved table, BonhommeHUDState, with a record per character: level and XP, gold and where
-- gold came from and went, place, stats, skills and professions, the recipes of a profession window you open, spells,
-- talents, gear, the bags and each bag itself (slots, free, rarity), the bank (while its window is open), the quest
-- log with its objectives, every quest already handed in, reputation, the step BonhommeGuide is on, your own auctions,
-- the auction house invoices in your mailbox, and the prices your own browsing of the auction house brings back.
-- The game writes the table to disk when you log out or reload; tools/bhud_state.py turns that file into a page a
-- Claude session can read. STATE.md beside this file is the format.
--
-- What it never does. It draws nothing and prints nothing unless you type /bhud state. It has no OnUpdate: every read is
-- started by a game event and waits a few seconds, so a burst of events costs one read. It reads nothing in combat and
-- catches up when the fight ends. It sends nothing to the game's servers but one /played request per login (whose two
-- chat lines it keeps out of the chat). At the auction house it only looks at what your own searches and tabs bring
-- back: it runs no search, posts, bids, buys and cancels nothing. It changes no setting, in the game or in ElvUI.
-- It records no realm name, no account name and nothing about another player: no seller, buyer, bidder or mail sender.
--
-- ISOLATION, as for the gold plan and the swing bars: own frame, own events, every handler behind pcall. A fault here
-- is noted in the saved table (lastError) and cannot reach the rest of BonhommeHUD.
--
-- Where the reads come from: the collectors for level, place, stats, skills, spells, talents, gear, bags, bank and
-- quests are BonhommeSync 1.1.0's (addons/BonhommeSync, 23 Nov 2026), moved here; reputation, completed quests, the bags
-- themselves, recipes, the guide step, auctions, invoices and the gold ledger are new. Every game call was looked up in
-- the client's own interface code (Gethe/wow-ui-source, branch forever, 1.60.1 build 71346): none of the calls used
-- is marked restricted there, and every value goes through S, N, T or B first, because a value the client marks secret
-- may be stored and passed on but never compared, tested or indexed.
local ADDON_NAME, ns = ...
ns = ns or {}
-- 1.14.0: the highlight is your class colour (BonhommeHUD.lua, Highlight); magnesium if that file is not loaded
local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local State = {}
ns.State = State

local VERSION, SCHEMA = "1.41.0", 1
State.VERSION = VERSION          -- 1.16.0: /bhud check compares every file's version with the .toc's
-- how much of each list is kept; the saved file stays small and one read stays short
local CAP = { spells = 400, quests = 40, objectives = 8, talents = 120, levels = 80, sessions = 60, factions = 150,
	recipes = 400, prices = 250, obs = 8, owned = 100, sales = 80, turnins = 60, days = 45, browse = 500, rows = 30,
	log = 60, inbox = 50 }

local floor, min, max = math.floor, math.min, math.max

local db, key                 -- BonhommeHUDState, and this character's key in db.characters
local who = {}
local played = {}             -- total0, level0: seconds given by the last /played answer; t0, tL: GetTime() when read
local pendingLevel            -- index in levels[] that still waits for a /played answer
local dirty = {}              -- parts that changed during a fight and wait for it to end
local queued = {}             -- parts with a timer running
local open = {}               -- which windows are open: bank, auction, mail, vendor, trainer, flight, trade, craft
local flow = { ctx = nil, untilT = 0, quest = 0, questUntil = 0, last = nil, gain = nil }   -- the gold ledger's moving parts
local pend = { commodity = {}, item = {} }                      -- auction results waiting to be read
local sessionOpen = false
local hush                    -- chat frames whose "Time played" lines are held back until the answer came
local frame

local function Out(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. tostring(msg)) end
local function pack(...) return { n = select("#", ...), ... } end

-- call a game function that may be missing or may fail; returns its results, or nothing
local function call(fn, ...)
	if type(fn) ~= "function" then return end
	local r = pack(pcall(fn, ...))
	if not r[1] then return end
	return unpack(r, 2, r.n)
end

local function field(space, name)
	local t = _G[space]
	if type(t) == "table" then return t[name] end
end

-- true when v is one of the client's secret values. This is asked before anything else is done with v.
local function IsSecret(v)
	local secret = issecretvalue
	if type(secret) ~= "function" then return false end
	local good, is = pcall(secret, v)
	if not good then return true end
	return is and true or false
end

-- a plain number, string or boolean, or nil; never a secret value
local function S(v)
	if IsSecret(v) then return nil end
	local t = type(v)
	if t == "number" or t == "string" or t == "boolean" then return v end
	return nil
end

local function N(v)
	v = S(v)
	if type(v) == "number" then return v end
	return nil
end

-- a text that is not empty, or nil
local function Str(v)
	v = S(v)
	if type(v) == "string" and v ~= "" then return v end
	return nil
end

local function T(v)
	if IsSecret(v) then return nil end
	if type(v) == "table" then return v end
	return nil
end

-- a flag: true or false for a plain value, nil for a secret one. Unknown is not the same as false.
local function B(v)
	if IsSecret(v) then return nil end
	return v and true or false
end

local function R(v, digits)
	v = N(v)
	if not v then return nil end
	local m = 10 ^ (digits or 2)
	return floor(v * m + 0.5) / m
end

local function InCombat() return S((call(InCombatLockdown))) and true or false end
local function Now() return date("!%Y-%m-%dT%H:%M:%SZ") end
local function Epoch() return N((call(time))) or 0 end
local function Day() return date("!%Y-%m-%d") end

local function ItemName(link)
	link = Str(link)
	return link and link:match("%[(.-)%]") or nil
end

local function NameOfItem(id)
	return Str((call(field("C_Item", "GetItemNameByID"), id)))
end

local function Char() return db and key and db.characters[key] or nil end

-- level plus the fraction of the bar, cut to two decimals: 12.99 stays 12.99 until the level itself changes
local function LevelFrac()
	local l, x, m = N((call(UnitLevel, "player"))), N((call(UnitXP, "player"))), N((call(UnitXPMax, "player")))
	if not l then return nil end
	if x and m and m > 0 and x >= 0 and x < m then return l + floor(x * 100 / m) / 100 end
	return l
end

local function PlayedNow()
	if not played.total0 then return nil end
	local now = GetTime()
	return {
		total = played.total0 + floor(now - played.t0 + 0.5),
		level = played.level0 and (played.level0 + floor(now - played.tL + 0.5)) or nil,
		at = Now(),
	}
end

-- sorted whole numbers as "1-3,7,9-12": two thousand finished quests fit on one short line of the saved file
local function Ranges(list)
	local out, i, n = {}, 1, #list
	while i <= n do
		local a, b = list[i], list[i]
		while i < n and (list[i + 1] == b + 1 or list[i + 1] == b) do i = i + 1; b = list[i] end
		out[#out + 1] = (a == b) and tostring(a) or (a .. "-" .. b)
		i = i + 1
	end
	return table.concat(out, ",")
end
State.Ranges = Ranges

-- ---------------------------------------------------------------- collectors: each fills one part of the character table
-- A collector returns nothing when it has written its part. It returns a short text when it could not read the part
-- and has kept the earlier one; Collect files that text under errors, like a failure.
local P = {}

-- the key of this character's table, and the names it is made of (see BonhommeHUD.lua, CharacterKey): first name and
-- surname; without a surname the end of the GUID tells the characters apart; with neither, nothing is saved.
local function CharacterKey()
	local first, second = call(UnitName, "player")
	first, second = Str(first), Str(second)
	if not first then return nil end
	local realm, normal = S((call(GetRealmName))), S((call(GetNormalizedRealmName)))
	if second and second ~= realm and second ~= normal then return first .. " " .. second, first, second end
	local guid = Str((call(UnitGUID, "player")))
	local tail = guid and guid:match("%-(%x+)$")
	if tail then return first .. " #" .. tail:sub(-6), first, nil end
	return nil
end

function P.basic(c)
	c.name = who.key or c.name
	c.firstName, c.surname = who.first or c.firstName, who.surname
	local class, classFile = call(UnitClass, "player")
	c.class, c.classFile = S(class) or c.class, S(classFile) or c.classFile
	c.race = S((call(UnitRace, "player"))) or c.race
	c.faction = S((call(UnitFactionGroup, "player"))) or c.faction
	-- a value the client holds back for a moment never wipes the one read before
	c.level = N((call(UnitLevel, "player"))) or c.level
	c.levelFrac = LevelFrac() or c.levelFrac
	c.xp, c.xpMax = N((call(UnitXP, "player"))) or c.xp, N((call(UnitXPMax, "player"))) or c.xpMax
	if type(GetXPExhaustion) == "function" then
		local rested = call(GetXPExhaustion)       -- nil from the game means no rested experience
		if IsSecret(rested) then c.rested = nil else c.rested = N(rested) or 0 end
	end
	if type(IsResting) == "function" then
		local resting = call(IsResting)
		if IsSecret(resting) then c.resting = nil else c.resting = S(resting) and true or false end
	end
	c.money = N((call(GetMoney))) or c.money
end

function P.location(c)
	local L = {}
	L.zone = S((call(GetRealZoneText))) or S((call(GetZoneText)))
	L.subzone = S((call(GetSubZoneText)))
	L.bind = S((call(GetBindLocation)))
	local map = N((call(field("C_Map", "GetBestMapForUnit"), "player")))
	if map then
		L.mapID = map
		-- nil inside instances, battlegrounds and arenas: the game does not give a position there
		local pos = T((call(field("C_Map", "GetPlayerMapPosition"), map, "player")))
		if pos and type(pos.GetXY) == "function" then
			local x, y = call(pos.GetXY, pos)
			x, y = N(x), N(y)
			if x and y then L.x, L.y = R(x * 100, 1), R(y * 100, 1) end
		end
		local info = T((call(field("C_Map", "GetMapInfo"), map)))
		if info then L.map = S(info.name) end
	end
	local inside, kind = call(IsInInstance)
	if S(inside) then L.instance = S(kind) or true end
	c.location = L
end

local STAT = { "strength", "agility", "stamina", "intellect", "spirit" }
function P.stats(c)
	local st = {}
	for i, name in ipairs(STAT) do
		local base, effective = call(UnitStat, "player", i)
		st[name] = N(effective) or N(base)
	end
	local _, armor = call(UnitArmor, "player")
	st.armor = N(armor)
	st.healthMax, st.manaMax = N((call(UnitHealthMax, "player"))), N((call(UnitPowerMax, "player", 0)))
	if type(GetSpellBonusDamage) == "function" then
		st.spellPower = {
			holy = N((call(GetSpellBonusDamage, 2))), fire = N((call(GetSpellBonusDamage, 3))), nature = N((call(GetSpellBonusDamage, 4))),
			frost = N((call(GetSpellBonusDamage, 5))), shadow = N((call(GetSpellBonusDamage, 6))), arcane = N((call(GetSpellBonusDamage, 7))),
		}
	end
	st.healing = N((call(GetSpellBonusHealing)))
	-- the extra parentheses keep one value: R's second argument is the number of decimals, not a second return of the game call
	st.crit, st.spellCritShadow = R((call(GetCritChance))), R((call(GetSpellCritChance, 6)))
	local ap, apPos, apNeg = call(UnitAttackPower, "player")
	ap = N(ap)
	if ap then st.attackPower = ap + (N(apPos) or 0) + (N(apNeg) or 0) end
	local regen, regenCasting = call(GetManaRegen)
	st.manaRegen, st.manaRegenCasting = R(regen), R(regenCasting)
	st.dodge, st.parry, st.block = R((call(GetDodgeChance))), R((call(GetParryChance))), R((call(GetBlockChance)))
	c.stats = st
end

function P.skills(c)
	local out, how = {}, nil
	-- Forever: the skill window's own list, with professions, First Aid, weapon and class skills (C_SkillInfo, new in 1.60.1)
	local lines, lineInfo = field("C_SkillInfo", "GetNumSkillLines"), field("C_SkillInfo", "GetSkillLineInfo")
	if lines and lineInfo then
		local group
		for i = 1, N((call(lines))) or 0 do
			local a = T((call(lineInfo, i)))
			local name = a and S(a.name)
			local header = a and B(a.isHeader)
			if name and header ~= nil then
				if header then group = name
				else out[#out + 1] = { name = name, rank = N(a.rank), max = N(a.maxRank), id = N(a.skillID), group = group } end
			end
		end
		if #out > 0 then how = "C_SkillInfo" end
	end
	if #out == 0 and type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
		local group
		for i = 1, N((call(GetNumSkillLines))) or 0 do
			local name, header, _, rank, _, _, mx = call(GetSkillLineInfo, i)
			name, header = S(name), B(header)
			if name and header ~= nil then
				if header then group = name
				else out[#out + 1] = { name = name, rank = N(rank), max = N(mx), group = group } end
			end
		end
		if #out > 0 then how = "GetSkillLineInfo" end
	end
	if #out == 0 and type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
		local idx = pack(call(GetProfessions))
		for i = 1, idx.n do
			if N(idx[i]) then
				local name, _, rank, mx = call(GetProfessionInfo, idx[i])
				name = S(name)
				if name then out[#out + 1] = { name = name, rank = N(rank), max = N(mx), group = (i <= 2) and "primary" or "secondary" } end
			end
		end
		if #out > 0 then how = "GetProfessionInfo" end
	end
	if #out == 0 and c.skills and #c.skills > 0 then return "no skill could be read; kept the earlier list" end
	c.skills, c.skillsFrom = out, how
end

function P.spells(c)
	local out, how = {}, nil
	local lines, lineInfo, itemInfo = field("C_SpellBook", "GetNumSpellBookSkillLines"), field("C_SpellBook", "GetSpellBookSkillLineInfo"), field("C_SpellBook", "GetSpellBookItemInfo")
	if lines and lineInfo and itemInfo then
		local E = T(_G.Enum)
		local bank = E and T(E.SpellBookSpellBank) and N(E.SpellBookSpellBank.Player) or 0
		local future = E and T(E.SpellBookItemType) and N(E.SpellBookItemType.FutureSpell) or nil
		for l = 1, N((call(lines))) or 0 do
			local li = T((call(lineInfo, l)))
			if li and B(li.isGuild) == false and not IsSecret(li.offSpecID) and not S(li.offSpecID) then
				local offset, count = N(li.itemIndexOffset) or 0, N(li.numSpellBookItems) or 0
				for i = offset + 1, offset + count do
					local it = T((call(itemInfo, i, bank)))
					local name = it and S(it.name)
					local kind = it and N(it.itemType)
					if name and B(it.isOffSpec) == false and not IsSecret(it.itemType) and not (future ~= nil and kind == future) and #out < CAP.spells then
						local sub = S(it.subName)
						out[#out + 1] = { name = name, rank = (sub and sub ~= "") and sub or nil, id = N(it.spellID) or N(it.actionID), passive = B(it.isPassive) or nil, tab = S(li.name) }
					end
				end
			end
		end
		if #out > 0 then how = "C_SpellBook" end
	end
	if #out == 0 and type(GetNumSpellTabs) == "function" and type(GetSpellTabInfo) == "function" and type(GetSpellBookItemName) == "function" then
		for t = 1, N((call(GetNumSpellTabs))) or 0 do
			local tab, _, offset, count = call(GetSpellTabInfo, t)
			offset, count = N(offset) or 0, N(count) or 0
			for i = offset + 1, offset + count do
				local name, sub = call(GetSpellBookItemName, i, "spell")
				name, sub = S(name), S(sub)
				local kind = S((call(GetSpellBookItemInfo, i, "spell")))
				if name and kind ~= "FUTURESPELL" and #out < CAP.spells then out[#out + 1] = { name = name, rank = (sub and sub ~= "") and sub or nil, tab = S(tab) } end
			end
		end
		if #out > 0 then how = "GetSpellBookItemName" end
	end
	if #out == 0 and c.spells and #c.spells > 0 then return "no spell could be read; kept the earlier list" end
	c.spells, c.spellsFrom = out, how
end

function P.talents(c)
	local out, how, spent = {}, nil, {}
	if type(GetNumTalentTabs) == "function" and type(GetNumTalents) == "function" and type(GetTalentInfo) == "function" then
		for tab = 1, N((call(GetNumTalentTabs))) or 0 do
			local sum = 0
			for i = 1, N((call(GetNumTalents, tab))) or 0 do
				local name, _, tier, column, rank, mx = call(GetTalentInfo, tab, i)
				name, rank = S(name), N(rank)
				if type(name) == "string" and rank then
					sum = sum + rank
					if rank > 0 and #out < CAP.talents then out[#out + 1] = { name = name, rank = rank, max = N(mx), tab = tab, tier = N(tier), column = N(column) } end
				end
			end
			spent[tab] = sum
		end
		if #out > 0 or #spent > 0 then how = "GetTalentInfo" end
	end
	if not how then
		local Tr = T(_G.C_Traits)
		local cfg = N((call(field("C_ClassTalents", "GetActiveConfigID"))))
		if cfg and Tr then
			local ci = T((call(Tr.GetConfigInfo, cfg)))
			local trees = ci and T(ci.treeIDs)
			if trees then
				for _, tree in ipairs(trees) do
					local nodes = T((call(Tr.GetTreeNodes, tree)))
					if nodes then
						for _, node in ipairs(nodes) do
							local ni = T((call(Tr.GetNodeInfo, cfg, node)))
							local rank = ni and (N(ni.ranksPurchased) or N(ni.currentRank)) or 0
							if rank > 0 and #out < CAP.talents then
								local active, entries = T(ni.activeEntry), T(ni.entryIDs)
								local entry = (active and N(active.entryID)) or (entries and N(entries[1]))
								local ei = entry and T((call(Tr.GetEntryInfo, cfg, entry)))
								local def = ei and N(ei.definitionID)
								local di = def and T((call(Tr.GetDefinitionInfo, def)))
								local spell = di and N(di.spellID) or nil
								local name = (spell and S((call(field("C_Spell", "GetSpellName"), spell)))) or (di and S(di.overrideName)) or ("node " .. tostring(N(node)))
								out[#out + 1] = { name = name, rank = rank, max = N(ni.maxRanks), id = spell }
							end
						end
					end
				end
				if #out > 0 then how = "C_Traits" end
			end
		end
	end
	c.talents, c.talentsFrom = out, how
	c.talentPoints = { spent = spent, unspent = N((call(UnitCharacterPoints, "player"))) }
end

-- rarity by name, so the saved table reads without a legend: poor is grey, common white, uncommon green, rare blue
local RARITY = { [0] = "poor", "common", "uncommon", "rare", "epic", "legendary" }
local SLOT = { "head", "neck", "shoulder", "shirt", "chest", "waist", "legs", "feet", "wrist", "hands", "finger1", "finger2", "trinket1", "trinket2", "back", "mainhand", "offhand", "ranged", "tabard" }
function P.equipment(c)
	local eq = {}
	for i, slot in ipairs(SLOT) do
		local id = N((call(GetInventoryItemID, "player", i)))
		if id then
			eq[#eq + 1] = { slot = slot, id = id, name = ItemName((call(GetInventoryItemLink, "player", i))), quality = N((call(GetInventoryItemQuality, "player", i))) }
		end
	end
	c.equipment = eq
end

local function SortedItems(map)
	local list = {}
	for _, e in pairs(map) do list[#list + 1] = e end
	table.sort(list, function(a, b)
		local an, bn = a.name or "", b.name or ""
		if an == bn then return (a.id or 0) < (b.id or 0) end
		return an < bn
	end)
	return list
end

-- one bag: its items go into items (by item number), and the bag itself into containers: how many slots, how many
-- free, what it holds only (family), and for a bag you equipped, which bag it is and its rarity
local function ScanBag(bag, items, slots, containers, quality)
	local count = N((call(field("C_Container", "GetContainerNumSlots") or GetContainerNumSlots, bag))) or 0
	if count <= 0 then return end
	local free, family = call(field("C_Container", "GetContainerNumFreeSlots") or GetContainerNumFreeSlots, bag)
	free, family = N(free) or 0, N(family)
	slots.total, slots.free = slots.total + count, slots.free + free
	if containers then
		local e = { bag = bag, slots = count, free = free, family = (family and family ~= 0) and family or nil }
		e.name = Str((call(field("C_Container", "GetBagName") or GetBagName, bag)))
		local inv = N((call(field("C_Container", "ContainerIDToInventoryID") or ContainerIDToInventoryID, bag)))
		if inv then
			e.id = N((call(GetInventoryItemID, "player", inv)))
			e.quality = N((call(GetInventoryItemQuality, "player", inv)))
			e.name = e.name or ItemName((call(GetInventoryItemLink, "player", inv)))
		end
		containers[#containers + 1] = e
	end
	local info = field("C_Container", "GetContainerItemInfo")
	for slot = 1, count do
		local id, stack, q, link, name
		if info then
			local it = T((call(info, bag, slot)))
			if it then id, stack, q, link, name = N(it.itemID), N(it.stackCount), N(it.quality), S(it.hyperlink), Str(it.itemName) end
		else
			local _, n, _, q2, _, _, l, _, _, itemID = call(GetContainerItemInfo, bag, slot)
			id, stack, q, link = N(itemID), N(n), N(q2), S(l)
		end
		if id then
			local e = items[id]
			if not e then
				e = { id = id, name = name or ItemName(link), count = 0, stacks = 0, quality = q }
				items[id] = e
			end
			e.count, e.stacks = e.count + (stack or 1), e.stacks + 1
			if quality and q then
				local r = RARITY[q] or ("q" .. q)
				quality[r] = (quality[r] or 0) + 1
			end
		end
	end
end

function P.bags(c)
	local items, slots, containers, quality = {}, { total = 0, free = 0 }, {}, {}
	local last = tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(NUM_BAG_SLOTS) or 4
	for bag = 0, last do ScanBag(bag, items, slots, containers, quality) end
	-- a character always has a backpack: a scan that sees no slot at all is a failed read, and must not wipe a good one
	if slots.total == 0 and c.bags and c.bags.slots and (c.bags.slots.total or 0) > 0 then return "no bag slot could be read; kept the earlier scan" end
	local list = SortedItems(items)
	-- slots in use and not one item readable: the items could not be read this time; keep the scan that could
	if #list == 0 and slots.free < slots.total and c.bags and c.bags.items and #c.bags.items > 0 then return "no bag item could be read; kept the earlier scan" end
	-- bagSlots: how many bags can be equipped (the backpack aside); a slot with no bag in it has no line in containers
	c.bags = { items = list, slots = slots, containers = containers, quality = quality, bagSlots = last, at = Now() }
end

-- the bank can only be read while its window is open; called from the events that fire while it is
function P.bank(c)
	local items, slots, containers, quality, ids = {}, { total = 0, free = 0 }, {}, {}, {}
	local E = T(_G.Enum)
	E = E and T(E.BagIndex)
	if E then
		for name, id in pairs(E) do
			if type(name) == "string" and type(id) == "number" and (name == "Bank" or name:find("^BankBag") or name:find("^CharacterBankTab")) then ids[#ids + 1] = id end
		end
	end
	if #ids == 0 then ids = { -1, 5, 6, 7, 8, 9, 10, 11 } end
	table.sort(ids)
	for _, bag in ipairs(ids) do ScanBag(bag, items, slots, containers, quality) end
	if slots.total == 0 then return end
	local list = SortedItems(items)
	-- slots in use and not one item readable: the bank is no longer open to us; keep what was read while it was
	if #list == 0 and slots.free < slots.total and c.bank and c.bank.items and #c.bank.items > 0 then return "bank not readable; kept the earlier scan" end
	c.bank = { items = list, slots = slots, containers = containers, quality = quality, at = Now() }
end

function P.quests(c)
	local out, header = {}, nil
	local count, info = field("C_QuestLog", "GetNumQuestLogEntries"), field("C_QuestLog", "GetInfo")
	if count and info then
		local objectivesOf, completeOf = field("C_QuestLog", "GetQuestObjectives"), field("C_QuestLog", "IsComplete")
		for i = 1, N((call(count))) or 0 do
			local q = T((call(info, i)))
			local title = q and S(q.title)
			local isHeader = q and B(q.isHeader)
			if title and isHeader then
				header = title
			elseif title and isHeader == false and B(q.isHidden) ~= true and #out < CAP.quests then
				local id = N(q.questID)
				local e = { id = id, title = title, level = N(q.level), zone = header, group = ((N(q.suggestedGroup) or 0) > 1) and N(q.suggestedGroup) or nil }
				e.complete = id and S((call(completeOf, id))) and true or nil
				local list = id and T((call(objectivesOf, id)))
				if list then
					local obj = {}
					for j = 1, min(#list, CAP.objectives) do
						local o = T(list[j])
						local text = o and Str(o.text)
						if text then obj[#obj + 1] = { text = text, done = B(o.finished) or nil, have = N(o.numFulfilled), need = N(o.numRequired) } end
					end
					if #obj > 0 then e.objectives = obj end
				end
				out[#out + 1] = e
			end
		end
	elseif type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
		for i = 1, N((call(GetNumQuestLogEntries))) or 0 do
			local title, level, _, isHeader, _, complete, _, id = call(GetQuestLogTitle, i)
			title, complete = S(title), S(complete)
			if title and B(isHeader) then
				header = title
			elseif title and B(isHeader) == false and #out < CAP.quests then
				out[#out + 1] = { id = N(id), title = title, level = N(level), zone = header, complete = (complete == 1 or complete == true) and true or nil }
			end
		end
	end
	c.quests = out
	c.questLog = { held = #out, cap = N((call(field("C_QuestLog", "GetMaxNumQuestsCanAccept")))) or tonumber(_G.MAX_QUESTLOG_QUESTS) }
end

-- every quest this character has handed in, as the game's own list
function P.questsDone(c)
	local list = {}
	local ids = T((call(field("C_QuestLog", "GetAllCompletedQuestIDs"))))
	if ids then
		for i = 1, #ids do
			local id = N(ids[i])
			if id then list[#list + 1] = id end
		end
	else
		local set = T((call(_G.GetQuestsCompleted)))
		if not set then return "this client gave no list of finished quests" end
		for id, v in pairs(set) do
			if type(id) == "number" and B(v) then list[#list + 1] = id end
		end
	end
	-- a list shorter than the one before is a failed read (quests are never un-finished): keep the earlier one
	if c.questsDone and (c.questsDone.n or 0) > #list then return "the list of finished quests came back shorter; kept the earlier one" end
	table.sort(list)
	c.questsDone = { n = #list, ids = Ranges(list), at = Now() }
end

function P.reputation(c)
	local out, how, shut, group = {}, nil, {}, nil
	local num, byIndex = field("C_Reputation", "GetNumFactions"), field("C_Reputation", "GetFactionDataByIndex")
	if num and byIndex then
		for i = 1, min(N((call(num))) or 0, 400) do
			local f = T((call(byIndex, i)))
			local name = f and Str(f.name)
			if name then
				local header = B(f.isHeader)
				if header and not B(f.isChild) then group = name end
				if header and B(f.isCollapsed) then shut[name] = true end
				if (header == false or B(f.isHeaderWithRep)) and #out < CAP.factions then
					out[#out + 1] = { id = N(f.factionID), name = name, group = (group ~= name) and group or nil, standing = N(f.reaction), value = N(f.currentStanding),
						floor = N(f.currentReactionThreshold), ceiling = N(f.nextReactionThreshold), atWar = B(f.atWarWith) or nil, watched = B(f.isWatched) or nil }
				end
			end
		end
		if #out > 0 then how = "C_Reputation" end
	elseif type(GetNumFactions) == "function" and type(GetFactionInfo) == "function" then
		for i = 1, min(N((call(GetNumFactions))) or 0, 400) do
			local name, _, standing, lo, hi, value, atWar, _, header, collapsed, hasRep, watched, child, id = call(GetFactionInfo, i)
			name, header = Str(name), B(header)
			if name then
				if header and not B(child) then group = name end
				if header and B(collapsed) then shut[name] = true end
				if (header == false or B(hasRep)) and #out < CAP.factions then
					out[#out + 1] = { id = N(id), name = name, group = (group ~= name) and group or nil, standing = N(standing), value = N(value),
						floor = N(lo), ceiling = N(hi), atWar = B(atWar) or nil, watched = B(watched) or nil }
				end
			end
		end
		if #out > 0 then how = "GetFactionInfo" end
	end
	if #out == 0 and c.reputation and #c.reputation > 0 then return "no reputation could be read; kept the earlier list" end
	-- a heading you folded in the reputation window hides its factions from the game's list: the ones read before stay,
	-- marked kept, and the window is never unfolded for you
	local hidden
	if next(shut) and c.reputation then
		local have = {}
		for _, e in ipairs(out) do have[e.name] = true end
		for _, e in ipairs(c.reputation) do
			if e.group and shut[e.group] and not have[e.name] and #out < CAP.factions then
				e.kept = true
				out[#out + 1] = e
			end
		end
	end
	for name in pairs(shut) do hidden = hidden or {}; hidden[#hidden + 1] = name end
	if hidden then table.sort(hidden) end
	c.reputation, c.reputationFrom, c.reputationFolded = out, how, hidden
end

-- where BonhommeGuide stands for this character: read from the guide's own saved table, which it keeps itself
function P.guide(c)
	local g = T(_G.BonhommeGuideDB)
	local chars = g and T(g.characters)
	if not chars or not c.classFile then return end
	-- 1.16.0: the record under this character's own name first (the guide files each under its character's name, the
	-- surname here), then the first of its class in name order. pairs() alone gave whichever of two same-class records
	-- the table happened to hold first.
	local pick
	local mine = c.surname and T(chars[c.surname])
	if mine and mine.class == c.classFile then pick = c.surname end
	if not pick then
		local names = {}
		for name, rec in pairs(chars) do
			if type(name) == "string" and type(rec) == "table" and rec.class == c.classFile then names[#names + 1] = name end
		end
		table.sort(names)
		pick = names[1]
	end
	if not pick then return end
	local rec = chars[pick]
	local marked = 0
	if type(rec.done) == "table" then for _ in pairs(rec.done) do marked = marked + 1 end end
	c.guide = { character = pick, step = N(rec.step), of = N(rec.of), head = Str(rec.head), zone = Str(rec.zone), marked = marked,
		guideVersion = Str(rec.guideVersion), addon = Str(rec.addon), saved = Str(rec.updated), transmuteAt = N(rec.transmuteAt), at = Now() }
end

-- 1.12.0: where Polestar, the open source levelling guide, stands for this character: its guide, the step and the look
-- it wears, as Polestar.lua heard them from Polestar's own messages. Nothing when Polestar is not loaded.
function P.polestar(c)
	local Br = ns.Polestar
	if not Br or type(Br.Snapshot) ~= "function" then c.polestar = nil return end
	local snap = T(Br.Snapshot())
	if not snap then c.polestar = nil return end
	c.polestar = { addon = Str(snap.addon), api = N(snap.api), skinApi = N(snap.skinApi), guide = Str(snap.guide), title = Str(snap.title),
		step = N(snap.step), of = N(snap.of), skin = Str(snap.skin), seen = Str(snap.seen), at = Now() }
end

function P.pvp(c)
	local p = {}
	p.rankID = N((call(UnitPVPRank, "player")))
	if p.rankID then
		local name, number = call(GetPVPRankInfo, p.rankID)
		p.rankName, p.rank = S(name), N(number)
	end
	p.lifetimeKills = N((call(GetPVPLifetimeStats)))
	p.honor, p.honorLevel = N((call(UnitHonor, "player"))), N((call(UnitHonorLevel, "player")))
	c.pvp = p
	-- Forever's Legacy track: the level the client's own Legacy window shows (Blizzard_LegacyRewardTrack.lua)
	local consts = T(_G.Constants) and T(_G.Constants.LegacyConsts)
	local track = consts and N(consts.LEGACY_REWARD_TRACK_FACTION_ID)
	local level = track and N((call(field("C_MajorFactions", "GetCurrentRenownLevel"), track)))
	if level then c.legacy = { level = level, at = Now() } end
end

-- the recipes of the profession window that is open, with how hard each one is now (orange, yellow, green, grey)
local DIFF = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }
function P.recipes(c)
	-- somebody else's window (a link in chat, a guild member's, a crafting NPC's) is not this character's knowledge
	for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
		if B((call(field("C_TradeSkillUI", name) or _G[name]))) then return end
	end
	local prof, list = nil, {}
	local n = N((call(_G.GetNumTradeSkills))) or 0
	if n > 0 then
		prof = Str((call(_G.GetTradeSkillLine)))
		for i = 1, n do
			local name, kind = call(_G.GetTradeSkillInfo, i)
			name, kind = Str(name), Str(kind)
			if name and kind ~= "header" and kind ~= "subheader" and #list < CAP.recipes then list[#list + 1] = { name = name, difficulty = kind } end
		end
	else
		local base = T((call(field("C_TradeSkillUI", "GetBaseProfessionInfo"))))
		prof = base and (Str(base.parentProfessionName) or Str(base.professionName))
		local ids = T((call(field("C_TradeSkillUI", "GetAllRecipeIDs")))) or T((call(field("C_TradeSkillUI", "GetFilteredRecipeIDs"))))
		local info = field("C_TradeSkillUI", "GetRecipeInfo")
		if ids and info then
			for i = 1, #ids do
				local r = T((call(info, ids[i])))
				local name = r and Str(r.name)
				if name and B(r.learned) ~= false and #list < CAP.recipes then
					list[#list + 1] = { name = name, difficulty = DIFF[N(r.relativeDifficulty) or -1], id = N(r.recipeID) or N(ids[i]) }
				end
			end
		end
	end
	if not prof or #list == 0 then return end      -- nothing shown (a filter, a folded window): never erases what was read
	-- only a profession this character has: the name must be one of its own skill lines
	local mine = false
	for _, s in ipairs(c.skills or {}) do if s.name == prof then mine = true break end end
	if not mine then return end
	table.sort(list, function(a, b) return a.name < b.name end)
	c.recipes = type(c.recipes) == "table" and c.recipes or {}
	c.recipes[prof] = { n = #list, at = Now(), list = list }
end

-- ---------------------------------------------------------------- the auction house: only what your own use of it shows

local function Market()
	if type(db.market) ~= "table" then db.market = {} end
	local m = db.market
	if type(m.prices) ~= "table" then m.prices = {} end
	return m
end

-- one price seen for one item: the lowest price for one unit, in copper, and how many were on sale
local function PriceSeen(id, name, unit, qty, src)
	id, unit = N(id), N(unit)
	if not id or not unit or unit <= 0 then return end
	local m = Market()
	local p, t = m.prices[id], Epoch()
	if not p then
		local n, oldest, oldestAt = 0, nil, nil
		for k, v in pairs(m.prices) do
			n = n + 1
			local seen = type(v) == "table" and tonumber(v.seen) or 0
			if not oldestAt or seen < oldestAt then oldest, oldestAt = k, seen end
		end
		if n >= CAP.prices and oldest then m.prices[oldest] = nil end
		p = { id = id, obs = {} }
		m.prices[id] = p
	end
	p.name = p.name or name or NameOfItem(id)
	local last = p.obs[#p.obs]
	if last and last.src == src and (t - (last.t or 0)) < 600 then
		last.t, last.min, last.qty = t, floor(unit + 0.5), N(qty)        -- the same visit: the newest look replaces the one before
	else
		p.obs[#p.obs + 1] = { t = t, min = floor(unit + 0.5), qty = N(qty), src = src }
		while #p.obs > CAP.obs do table.remove(p.obs, 1) end
	end
	p.seen, m.at = t, Now()
end

function P.ahBrowse()
	local rows = T((call(field("C_AuctionHouse", "GetBrowseResults"))))
	if not rows then return end
	for i = 1, min(#rows, CAP.browse) do
		local r = T(rows[i])
		local k = r and T(r.itemKey)
		if k then PriceSeen(k.itemID, nil, r.minPrice, r.totalQuantity, "browse") end
	end
end

function P.ahCommodity()
	local ids = pend.commodity
	pend.commodity = {}
	local count, info, total = field("C_AuctionHouse", "GetNumCommoditySearchResults"), field("C_AuctionHouse", "GetCommoditySearchResultInfo"), field("C_AuctionHouse", "GetCommoditySearchResultsQuantity")
	for id in pairs(ids) do
		local low, sum = nil, 0
		for i = 1, min(N((call(count, id))) or 0, CAP.rows) do
			local r = T((call(info, id, i)))
			local unit = r and N(r.unitPrice)
			if unit and unit > 0 then
				if not low or unit < low then low = unit end
				sum = sum + (N(r.quantity) or 0)
			end
		end
		PriceSeen(id, nil, low, N((call(total, id))) or sum, "commodity")
	end
end

function P.ahItem()
	local keys = pend.item
	pend.item = {}
	local count, info = field("C_AuctionHouse", "GetNumItemSearchResults"), field("C_AuctionHouse", "GetItemSearchResultInfo")
	for id, k in pairs(keys) do
		local low, n, name = nil, 0, nil
		for i = 1, min(N((call(count, k))) or 0, CAP.rows) do
			local r = T((call(info, k, i)))
			local buyout, qty = r and N(r.buyoutAmount), r and N(r.quantity) or 1
			if buyout and buyout > 0 then
				local unit = buyout / max(qty or 1, 1)
				if not low or unit < low then low = unit end
				n = n + (qty or 1)
				name = name or ItemName(r.itemLink)
			end
		end
		PriceSeen(id, name, low, n, "item")
	end
end

-- your own auctions, as the Auctions tab of the game's window lists them
function P.ahOwned(c)
	local count, info = field("C_AuctionHouse", "GetNumOwnedAuctions"), field("C_AuctionHouse", "GetOwnedAuctionInfo")
	if not (count and info) then return end
	local list = {}
	for i = 1, min(N((call(count))) or 0, CAP.owned) do
		local a = T((call(info, i)))
		local k = a and T(a.itemKey)
		if k and N(k.itemID) then
			list[#list + 1] = { id = N(k.itemID), name = ItemName(a.itemLink) or NameOfItem(N(k.itemID)), count = N(a.quantity), buyout = N(a.buyoutAmount),
				bid = N(a.bidAmount), left = N(a.timeLeftSeconds), sold = (N(a.status) == 1) or nil, auction = N(a.auctionID) }
		end
	end
	c.auctions = { n = #list, owned = list, at = Now(), epoch = Epoch() }
end

local function Log(c, kind, auction, text)
	c.auctionLog = type(c.auctionLog) == "table" and c.auctionLog or {}
	c.auctionLog[#c.auctionLog + 1] = { t = Epoch(), kind = kind, auction = N(auction), text = text }
	while #c.auctionLog > CAP.log do table.remove(c.auctionLog, 1) end
end

-- the auction house's own letters in your mailbox: what sold or was bought, for how much, the deposit and the house cut.
-- Nothing else of the mailbox is read: no other letter, no sender, no buyer or seller name.
function P.mail(c)
	local n = min(N((call(_G.GetInboxNumItems))) or 0, CAP.inbox)
	if n == 0 or type(_G.GetInboxInvoiceInfo) ~= "function" then return end
	c.sales = type(c.sales) == "table" and c.sales or {}
	c.salesSeen = type(c.salesSeen) == "table" and c.salesSeen or {}
	local now = Epoch()
	for sig, at in pairs(c.salesSeen) do if type(at) ~= "number" or now - at > 40 * 86400 then c.salesSeen[sig] = nil end end
	for i = 1, n do
		local kind, item, _, bid, buyout, deposit, cut, _, _, _, count = call(_G.GetInboxInvoiceInfo, i)
		kind, item = Str(kind), Str(item)
		if (kind == "seller" or kind == "buyer") and item then
			bid, buyout, deposit, cut, count = N(bid) or 0, N(buyout) or 0, N(deposit) or 0, N(cut) or 0, N(count) or 1
			-- a letter has no number of its own: the hour it expires, with what it says, tells one sale from the next
			local _, _, _, _, _, _, daysLeft = call(_G.GetInboxHeaderInfo, i)
			local hour = floor((now + (N(daysLeft) or 0) * 86400) / 3600 + 0.5)
			local body = table.concat({ kind, item, bid, buyout, deposit, cut, count }, "|")
			if not (c.salesSeen[body .. "|" .. hour] or c.salesSeen[body .. "|" .. (hour - 1)] or c.salesSeen[body .. "|" .. (hour + 1)]) then
				c.salesSeen[body .. "|" .. hour] = now
				c.sales[#c.sales + 1] = { t = now, kind = (kind == "seller") and "sold" or "bought", item = item, count = count, price = max(bid, buyout),
					deposit = deposit, cut = cut }
				while #c.sales > CAP.sales do table.remove(c.sales, 1) end
			end
		end
	end
end

-- ---------------------------------------------------------------- the gold ledger: where gold came from and went, per day

local function Context()
	if open.auction then return "auction" end
	if open.mail then return "mail" end
	if open.vendor then return "vendor" end
	if open.trainer then return "trainer" end
	if open.flight then return "flight" end
	if open.trade then return "trade" end
	if open.bank then return "bank" end
	if flow.ctx and GetTime() <= flow.untilT then return flow.ctx end
	return "other"
end

local function Flow(c, ctx, delta)
	c.gold = type(c.gold) == "table" and c.gold or {}
	local day = Day()
	local d = c.gold[day]
	if type(d) ~= "table" then
		d = {}
		c.gold[day] = d
		local days = {}
		for k in pairs(c.gold) do days[#days + 1] = k end
		table.sort(days)
		for i = 1, #days - CAP.days do c.gold[days[i]] = nil end
	end
	local e = type(d[ctx]) == "table" and d[ctx] or { got = 0, spent = 0 }
	d[ctx] = e
	if delta > 0 then e.got = e.got + delta else e.spent = e.spent - delta end
end

-- gold already written under one heading of a day moves to another: a quest reward first taken for something else
local function Rebook(c, day, from, to, amount)
	local d = type(c.gold) == "table" and c.gold[day]
	local e = type(d) == "table" and d[from]
	if type(e) ~= "table" or (tonumber(e.got) or 0) < amount then return false end
	e.got = e.got - amount
	if e.got == 0 and (tonumber(e.spent) or 0) == 0 then d[from] = nil end
	local q = type(d[to]) == "table" and d[to] or { got = 0, spent = 0 }
	d[to] = q
	q.got = (tonumber(q.got) or 0) + amount
	return true
end

-- A quest reward reaches the ledger from two events, the hand-in (which names the coin) and the change of gold itself,
-- and the client's interface code does not say which comes first. Both orders are handled: a hand-in waits QUEST_WAIT
-- seconds for its gold, and gold that came with no window open waits QUEST_BACK seconds for its hand-in. After that
-- neither claims the other, so a reward whose gold event never comes cannot take the next sale for itself.
local QUEST_WAIT, QUEST_BACK = 5, 2
local function OnMoney(c)
	local now = N((call(GetMoney)))
	if not now then return end
	local delta = flow.last and (now - flow.last) or 0
	flow.last = now
	local t = GetTime()
	if flow.quest > 0 and t > flow.questUntil then flow.quest = 0 end
	if delta > 0 and flow.quest > 0 then
		local part = min(delta, flow.quest)
		flow.quest, delta = flow.quest - part, delta - part
		Flow(c, "quest", part)
	end
	if delta == 0 then return end
	local ctx = Context()
	Flow(c, ctx, delta)
	flow.gain = (delta > 0 and (ctx == "other" or ctx == "loot")) and { t = t, amount = delta, ctx = ctx, day = Day() } or nil
end

-- a window closed: gold that moves in the next moment (the flight you just paid for) still belongs to it
local function Closing(name)
	open[name] = nil
	flow.ctx, flow.untilT = name, GetTime() + 1.5
end

-- ---------------------------------------------------------------- snapshots, sessions, level history

local FULL = { "stats", "skills", "equipment", "bags", "quests", "reputation", "guide", "polestar", "talents", "spells", "questsDone", "pvp" }
local NEEDS_OPEN = { bank = "bank", ahBrowse = "auction", ahCommodity = "auction", ahItem = "auction", ahOwned = "auction", mail = "mail", recipes = "craft" }
local IN_COMBAT_TOO = { basic = true, location = true }

local function Clock()
	local v = N((call(_G.debugprofilestop)))
	return v
end

-- run one collector, timed; its failure is filed under errors[name] and stays there until that same part is read again
local function Collect(c, name)
	local t0 = Clock()
	local good, why = pcall(P[name], c)
	local t1 = Clock()
	if t0 and t1 and type(db.cost) == "table" then
		local e = db.cost.parts[name]
		if not e then e = { n = 0, ms = 0, max = 0 }; db.cost.parts[name] = e end
		local ms = t1 - t0
		e.n, e.ms, e.max = e.n + 1, R(e.ms + ms, 3), max(e.max, R(ms, 3))
	end
	if good and why == nil then
		if c.errors then
			c.errors[name] = nil
			if next(c.errors) == nil then c.errors = nil end
		end
	else
		c.errors = c.errors or {}
		c.errors[name] = tostring(why):sub(1, 160)
	end
end

local function Stamp(c, reason)
	local p = PlayedNow()
	if p then c.played = p end
	c.updated, c.updatedEpoch = Now(), Epoch()
	if reason then c.reason = reason end
	db.updated, db.updatedEpoch = c.updated, c.updatedEpoch
end

-- read one part a few seconds after the game says it changed; one timer per part at a time
local function Later(part, delay)
	if queued[part] or not db or db.enabled == false then return end
	queued[part] = true
	C_Timer.After(delay, function()
		queued[part] = nil
		local c = Char()
		if not c or db.enabled == false then return end
		local need = NEEDS_OPEN[part]
		if need and not open[need] then return end
		if InCombat() and not IN_COMBAT_TOO[part] then
			if not need then dirty[part] = true end
			return
		end
		Collect(c, part)
		Stamp(c)
	end)
end

-- every part once, one after the other with a pause between them, so that no single frame carries the whole record
local function Full(reason)
	local c = Char()
	if not c then return end
	Collect(c, "basic")
	Collect(c, "location")
	Stamp(c, reason)
	for i, part in ipairs(FULL) do Later(part, 0.2 * i) end
	c.fullAt = Now()
end

-- the fight is over: read what changed during it, and only that
local function AfterCombat()
	local parts = dirty
	dirty = {}
	local i = 0
	for part in pairs(parts) do
		i = i + 1
		Later(part, 0.5 + 0.2 * i)
	end
end

local function StartSession()
	local c = Char()
	if not c then return end
	c.sessions = type(c.sessions) == "table" and c.sessions or {}
	c.sessions[#c.sessions + 1] = { login = Now(), loginEpoch = Epoch(), levelIn = LevelFrac(), zoneIn = c.location and c.location.zone, moneyIn = c.money, playedIn = played.total0 }
	while #c.sessions > CAP.sessions do table.remove(c.sessions, 1) end
	sessionOpen = true
end

local function EndSession()
	local c = Char()
	if not c or not sessionOpen or not c.sessions then return end
	local s = c.sessions[#c.sessions]
	if not s then return end
	s.logout, s.logoutEpoch, s.levelOut, s.zoneOut, s.moneyOut = Now(), Epoch(), LevelFrac(), c.location and c.location.zone, c.money
	local p = PlayedNow()
	if p then s.playedOut = p.total end
end

-- /played without its two chat lines: the chat frames stop listening for the answer until it has come, then listen again
local function Unhush()
	local list = hush
	hush = nil
	if not list then return end
	for _, f in ipairs(list) do pcall(f.RegisterEvent, f, "TIME_PLAYED_MSG") end
end

local function AskPlayed()
	if type(RequestTimePlayed) ~= "function" then return end
	local held, seen = {}, 0
	for i = 1, tonumber(_G.NUM_CHAT_WINDOWS) or 10 do
		local f = _G["ChatFrame" .. i]
		if type(f) == "table" and type(f.IsEventRegistered) == "function" and type(f.UnregisterEvent) == "function" and type(f.RegisterEvent) == "function" then
			seen = seen + 1
			local good, listening = pcall(f.IsEventRegistered, f, "TIME_PLAYED_MSG")
			if good and listening and pcall(f.UnregisterEvent, f, "TIME_PLAYED_MSG") then held[#held + 1] = f end
		end
	end
	-- chat frames that cannot be asked whether they listen would print the two lines: then nothing is requested, and
	-- /played typed by hand is still noted
	if seen == 0 and type(_G.ChatFrame1) == "table" then return end
	hush = held
	call(RequestTimePlayed)
	C_Timer.After(15, Unhush)          -- whatever happens, the chat frames get their event back
end

local function OnPlayed(total, level)
	total, level = N(total), N(level)
	if hush then C_Timer.After(0, Unhush) end
	if not total then return end
	played.total0, played.level0, played.t0, played.tL = total, level, GetTime(), GetTime()
	local c = Char()
	if not c then return end
	c.played = PlayedNow()
	local s = sessionOpen and c.sessions and c.sessions[#c.sessions]
	if s and not s.playedIn then s.playedIn = total end
	if pendingLevel and c.levels and c.levels[pendingLevel] then
		c.levels[pendingLevel].played = total
		pendingLevel = nil
	end
end

local function LevelUp(newLevel)
	local c = Char()
	if not c then return end
	c.levels = type(c.levels) == "table" and c.levels or {}
	local p = PlayedNow()
	c.levels[#c.levels + 1] = { level = N(newLevel), at = Now(), epoch = Epoch(), played = p and p.total or nil }
	while #c.levels > CAP.levels do table.remove(c.levels, 1) end
	if played.total0 then played.level0, played.tL = 0, GetTime() else pendingLevel = #c.levels end
	C_Timer.After(3, function() Full("levelup") end)
end

local function TurnedIn(c, id, xp, money)
	id, xp, money = N(id), N(xp), N(money)
	if not id then return end
	c.turnins = type(c.turnins) == "table" and c.turnins or {}
	c.turnins[#c.turnins + 1] = { id = id, title = Str((call(field("C_QuestLog", "GetTitleForQuestID"), id))), t = Epoch(), level = LevelFrac(), xp = xp, money = money }
	while #c.turnins > CAP.turnins do table.remove(c.turnins, 1) end
	if money and money > 0 then
		local g = flow.gain
		flow.gain = nil
		-- the gold came a moment before this event and was written under "other" or "loot": it is this quest's. Only a
		-- gain of exactly the reward counts. A bigger one just before (coin looted, then a hand-in) is not the reward,
		-- which is still to come and is claimed by the wait below.
		if g and GetTime() - g.t <= QUEST_BACK and g.amount == money and Rebook(c, g.day, g.ctx, "quest", money) then return end
		flow.quest, flow.questUntil = flow.quest + money, GetTime() + QUEST_WAIT
	end
end

-- once, on the first login with this file: the level history, the sessions, the last bank scan and the /played that
-- BonhommeSync 1.1.0 kept for this character come along, so nothing recorded since November is lost. Read only.
local function Import(c)
	if c.imported ~= nil then return end
	local old = T(_G.BonhommeSyncDB)
	old = old and T(old.characters)
	old = old and key and T(old[key])
	if not old then return end
	local function copy(v, depth)
		if type(v) ~= "table" then return S(v) end
		if depth > 6 then return nil end
		local out = {}
		for k, x in pairs(v) do if type(k) == "string" or type(k) == "number" then out[k] = copy(x, depth + 1) end end
		return out
	end
	local took = {}
	for _, part in ipairs({ "levels", "sessions", "bank", "played" }) do
		if c[part] == nil and type(old[part]) == "table" then
			c[part] = copy(old[part], 1)
			took[#took + 1] = part
		end
	end
	c.imported = { from = "BonhommeSync", at = Now(), took = took }
end

-- ---------------------------------------------------------------- commands

local function Count(t) return type(t) == "table" and #t or 0 end

-- 1.12.0: another file of this addon says one of its parts changed (Polestar.lua, when Polestar names a new guide or
-- step). The part is read a few seconds later like any other, so a run of steps costs one read. Only parts on this
-- list can be asked for, and nothing happens before the character is known.
local TOUCHABLE = { polestar = 3 }
function State.Touch(part)
	local delay = TOUCHABLE[part]
	if not delay or not db or not key then return false end
	Later(part, delay)
	return true
end

-- 1.16.0: another file of this addon hands over something to keep beside the characters (Check.lua, the result of
-- /bhud check). Only names on this list are taken, only plain data is copied (never a secret value, never a function),
-- and nothing is kept while the record is off. Returns true when it was kept.
local KEEPABLE = { check = true }
local function Plain(v, depth)
	if IsSecret(v) then return nil end
	local t = type(v)
	if t == "number" then if v ~= v or v == math.huge or v == -math.huge then return nil end return v end
	if t == "string" or t == "boolean" then return v end
	if t ~= "table" or depth > 5 then return nil end
	local out = {}
	for k, x in pairs(v) do
		if type(k) == "string" or type(k) == "number" then out[k] = Plain(x, depth + 1) end
	end
	return out
end
function State.Keep(name, value)
	if not KEEPABLE[name] or not db or db.enabled == false then return false end
	db[name] = Plain(value, 1)
	db.updated, db.updatedEpoch = Now(), Epoch()
	return true
end

-- 1.16.0, for /bhud check: is the record loaded and on, the last fault of a handler, and the parts that could not be
-- read on this character
function State.Health()
	local h = { loaded = db ~= nil, on = db ~= nil and db.enabled ~= false, keyed = key ~= nil }
	if db and type(db.lastError) == "table" then h.lastError = tostring(db.lastError.event) .. ": " .. tostring(db.lastError.text) end
	local c = Char()
	if c and type(c.errors) == "table" then
		h.unread = {}
		for name in pairs(c.errors) do h.unread[#h.unread + 1] = name end
		table.sort(h.unread)
	end
	return h
end

function State.Lines()
	local lines = {}
	if not db then return { "the state record did not load" } end
	if db.enabled == false then return { "state record: off (/bhud state on)" } end
	local c = Char()
	if not c then return { "state record: on, nothing read yet for this character" } end
	lines[#lines + 1] = string.format("state record: on. %s, level %s, %d skills, %d quests in the log, %d handed in, %d reputations",
		tostring(c.surname or c.name), tostring(c.levelFrac or c.level or "?"), Count(c.skills), Count(c.quests), c.questsDone and c.questsDone.n or 0, Count(c.reputation))
	local b = c.bags
	if b and b.slots then
		lines[#lines + 1] = string.format("bags: %d of %d slots free in %d bags (%d bag slots), %d kinds of item", b.slots.free or 0, b.slots.total or 0, Count(b.containers), (b.bagSlots or 0) + 1, Count(b.items))
	end
	lines[#lines + 1] = c.bank and ("bank: read " .. tostring(c.bank.at) .. ", " .. Count(c.bank.items) .. " kinds of item") or "bank: not read yet (open the bank once on this character)"
	local nPrices = 0
	for _ in pairs(type(db.market) == "table" and type(db.market.prices) == "table" and db.market.prices or {}) do nPrices = nPrices + 1 end
	lines[#lines + 1] = (c.auctions and ("auctions: " .. (c.auctions.n or 0) .. " of yours read " .. tostring(c.auctions.at)) or "auctions: yours not read yet (open the Auctions tab once)")
		.. ", prices kept for " .. nPrices .. " items you looked at"
	if c.guide then lines[#lines + 1] = "guide: step " .. tostring(c.guide.step) .. " of " .. tostring(c.guide.of) .. (c.guide.head and (", " .. c.guide.head) or "") end
	if c.polestar and c.polestar.guide then
		lines[#lines + 1] = "Polestar: " .. tostring(c.polestar.title or c.polestar.guide) .. (c.polestar.step and (", step " .. tostring(c.polestar.step) .. (c.polestar.of and (" of " .. tostring(c.polestar.of)) or "")) or "")
	end
	if c.errors then
		local parts = {}
		for name in pairs(c.errors) do parts[#parts + 1] = name end
		table.sort(parts)
		lines[#lines + 1] = "could not read: " .. table.concat(parts, ", ")
	end
	lines[#lines + 1] = "The game writes this to disk when you log out or type /reload."
	return lines
end

function State.CostLines()
	local lines = {}
	local parts = db and type(db.cost) == "table" and db.cost.parts or {}
	local names, total = {}, 0
	for name in pairs(parts) do names[#names + 1] = name end
	table.sort(names)
	for _, name in ipairs(names) do
		local e = parts[name]
		total = total + e.ms
		lines[#lines + 1] = string.format("%s: %d reads, %.2f ms in all, longest %.2f ms", name, e.n, e.ms, e.max)
	end
	if #names == 0 then return { "no read timed yet this session (or this client has no timer)" } end
	table.insert(lines, 1, string.format("state record, this session: %.1f ms of reads in all, none in combat, none on a frame timer", total))
	return lines
end

local EVENTS = { "PLAYER_LOGOUT", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED", "TIME_PLAYED_MSG",
	"BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED", "SPELLS_CHANGED",
	"PLAYER_EQUIPMENT_CHANGED", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN", "PLAYER_MONEY", "PLAYER_XP_UPDATE", "UPDATE_FACTION",
	"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
	"COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "OWNED_AUCTIONS_UPDATED", "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_CANCELED",
	"AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "MERCHANT_SHOW", "MERCHANT_CLOSED",
	"TRAINER_SHOW", "TRAINER_CLOSED", "TAXIMAP_OPENED", "TAXIMAP_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "CHAT_MSG_MONEY",
	"TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE" }

State.EVENTS = EVENTS

local function Listen(on)
	for _, event in ipairs(EVENTS) do
		if on then pcall(frame.RegisterEvent, frame, event) else pcall(frame.UnregisterEvent, frame, event) end
	end
end

function State.Command(arg, out)
	out = out or Out
	if not db then out("the state record did not load") return end
	if arg == "off" then
		db.enabled = false
		Listen(false)
		out("state record off: nothing is read or saved any more. What was saved stays. /bhud state on brings it back.")
	elseif arg == "on" then
		db.enabled = true
		Listen(true)
		-- 1.16.0: gold that moved while the record was off was not heard; the ledger starts again from what you hold now
		flow.last, flow.quest, flow.gain, flow.ctx = N((call(GetMoney))), 0, nil, nil
		if key then Full("on") end
		out("state record on")
	elseif arg == "now" or arg == "save" then
		if db.enabled == false then out("state record: off (/bhud state on)") return end
		if InCombat() then out("in combat: the parts that changed are read when the fight ends") end
		Full("manual")
		out("reading every part now. The game writes it to disk when you log out or type /reload.")
	elseif arg == "cost" then
		for _, l in ipairs(State.CostLines()) do out(l) end
	elseif arg == "" or arg == "status" then
		for _, l in ipairs(State.Lines()) do out(l) end
	else
		out("usage: /bhud state  |  /bhud state now  |  /bhud state cost  |  /bhud state on|off")
	end
end

-- ---------------------------------------------------------------- events

-- { part, seconds to wait }: the part is read once, that long after the first event of a burst
local REFRESH = {
	BAG_UPDATE_DELAYED = { "bags", 5 }, SKILL_LINES_CHANGED = { "skills", 3 }, SPELLS_CHANGED = { "spells", 10 }, PLAYER_EQUIPMENT_CHANGED = { "equipment", 3 },
	QUEST_LOG_UPDATE = { "quests", 15 }, PLAYER_XP_UPDATE = { "basic", 5 }, UPDATE_FACTION = { "reputation", 8 },
	PLAYER_ENTERING_WORLD = { "location", 2 }, ZONE_CHANGED_NEW_AREA = { "location", 2 }, PLAYER_UPDATE_RESTING = { "basic", 2 },
	AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = { "ahBrowse", 1 }, AUCTION_HOUSE_BROWSE_RESULTS_ADDED = { "ahBrowse", 1 }, OWNED_AUCTIONS_UPDATED = { "ahOwned", 1 },
	MAIL_INBOX_UPDATE = { "mail", 1 }, TRADE_SKILL_LIST_UPDATE = { "recipes", 1 }, PLAYERBANKSLOTS_CHANGED = { "bank", 1 },
}
local OPENS = { BANKFRAME_OPENED = "bank", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail", MERCHANT_SHOW = "vendor", TRAINER_SHOW = "trainer",
	TAXIMAP_OPENED = "flight", TRADE_SHOW = "trade", TRADE_SKILL_SHOW = "craft" }
local CLOSES = { AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail", MERCHANT_CLOSED = "vendor", TRAINER_CLOSED = "trainer",
	TAXIMAP_CLOSED = "flight", TRADE_CLOSED = "trade", TRADE_SKILL_CLOSE = "craft" }

-- first name and surname are the key of the character's table; once it is known the first full read is set up, 8 s later
local function Begin()
	local full, first, surname = CharacterKey()
	if not full then return end
	key, who.key, who.first, who.surname = full, full, first, surname
	if type(db.characters[key]) ~= "table" then db.characters[key] = {} end
	local c = db.characters[key]
	flow.last = N((call(GetMoney)))
	Listen(db.enabled ~= false)
	if db.enabled == false then return end
	C_Timer.After(8, function()
		if db.enabled == false then return end
		local version, build, _, toc = call(GetBuildInfo)
		db.client = { version = S(version), build = S(build), toc = S(toc) }
		pcall(Import, c)
		Full("login")
		StartSession()
		AskPlayed()
	end)
end

local function OnEvent(event, a, b, c3)
	if event == "ADDON_LOADED" then
		if a ~= ADDON_NAME then return end
		if type(BonhommeHUDState) ~= "table" then BonhommeHUDState = {} end
		db = BonhommeHUDState
		db.schema, db.addon = SCHEMA, VERSION
		if type(db.characters) ~= "table" then db.characters = {} end
		db.cost = { since = Now(), parts = {} }          -- this session's read times; the last session's are replaced
		return
	end
	if not db then return end
	if event == "PLAYER_LOGIN" then Begin() return end
	if not key then
		if event == "PLAYER_ENTERING_WORLD" then Begin() end       -- the name was not there yet at PLAYER_LOGIN
		return
	end
	if db.enabled == false then return end
	local c = Char()
	if not c then return end
	if event == "PLAYER_LOGOUT" then
		-- no timer runs after this: the light parts, and whatever still waited, are read now
		local now = { basic = true, location = true, bags = true, quests = true, skills = true, equipment = true, reputation = true, guide = true, polestar = true }
		for part in pairs(queued) do if not NEEDS_OPEN[part] then now[part] = true end end
		for part in pairs(dirty) do now[part] = true end
		for part in pairs(now) do if P[part] then Collect(c, part) end end
		Stamp(c, "logout")
		EndSession()
	elseif event == "PLAYER_LEVEL_UP" then
		LevelUp(a)
	elseif event == "TIME_PLAYED_MSG" then
		OnPlayed(a, b)
	elseif event == "PLAYER_REGEN_ENABLED" then
		AfterCombat()
	elseif event == "PLAYER_MONEY" then
		OnMoney(c)
		Later("basic", 2)
	elseif event == "CHAT_MSG_MONEY" then
		flow.ctx, flow.untilT = "loot", GetTime() + 1.5
	elseif event == "QUEST_TURNED_IN" then
		TurnedIn(c, a, b, c3)
		Later("quests", 3)
		Later("questsDone", 20)
	elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
		if N(a) then pend.commodity[a] = true; Later("ahCommodity", 0.5) end
	elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
		local k = T(a)
		if k and N(k.itemID) then pend.item[k.itemID] = k; Later("ahItem", 0.5) end
	elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then
		Log(c, "posted", a)
	elseif event == "AUCTION_CANCELED" then
		Log(c, "cancelled", a)
	elseif event == "AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION" then
		-- 4: your auction sold, 5: it expired (Enum.AuctionHouseNotification); the game's own line names the item only
		local kind = N(a)
		if kind == 4 or kind == 5 then Log(c, kind == 4 and "sold" or "expired", c3, Str(b) and Str(b):sub(1, 120) or nil) end
	elseif event == "BANKFRAME_CLOSED" then
		-- one last look while the window closes; the bank part keeps the earlier scan if nothing can be read any more
		if open.bank and not InCombat() then Collect(c, "bank") Stamp(c) end
		Closing("bank")
	elseif OPENS[event] then
		open[OPENS[event]] = true
		if event == "BANKFRAME_OPENED" then Later("bank", 1)
		elseif event == "MAIL_SHOW" then Later("mail", 2)
		elseif event == "TRADE_SKILL_SHOW" then Later("recipes", 1) end
	elseif CLOSES[event] then
		Closing(CLOSES[event])
	end
	local r = REFRESH[event]
	if r then
		Later(r[1], r[2])
		if event == "SPELLS_CHANGED" then Later("talents", 10) end
		if event == "BAG_UPDATE_DELAYED" and open.bank then Later("bank", 1) end
		if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then Later("basic", 2) end
	end
end

frame = CreateFrame("Frame")
pcall(frame.RegisterEvent, frame, "ADDON_LOADED")
pcall(frame.RegisterEvent, frame, "PLAYER_LOGIN")
pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(_, event, a, b, c3)
	local good, err = pcall(OnEvent, event, a, b, c3)
	-- the note itself is behind pcall too: whatever broke the handler must not break out of here
	if not good and db then pcall(function() db.lastError = { at = Now(), event = tostring(event), text = tostring(err):sub(1, 200) } end) end
end)
