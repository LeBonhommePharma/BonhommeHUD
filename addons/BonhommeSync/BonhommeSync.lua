-- BonhommeSync 1.1.0 for WoW Forever (interface 16001).
-- Writes a snapshot of the character you are on into one saved table, BonhommeSyncDB, shared by all your characters:
-- at login, at logout, at each level-up, and when you type /bsync. While you play it also refreshes the part that changed
-- (bags, skills, spells, gear, quests, gold), a few seconds after the change, so the logout save has little left to do.
-- It only reads. It changes no setting, sends nothing, and skips its scans while you are in combat.
-- The game writes the table to disk when you log out or reload the interface; nothing leaves the computer by itself.
-- It records no realm name and no account name. Each character is filed under its first name and surname (see CharacterKey).
-- Every game call is guarded, so a call this client lacks leaves a gap, not an error.
-- Every value the game returns goes through S, N or T before it is compared, tested or indexed: the client's secret values
-- may be stored and passed on by an addon, and may not be compared, tested or indexed (warcraft.wiki.gg, "Secret Values").

local ADDON_NAME = ...
local VERSION, SCHEMA = "1.1.0", 1
local MAX_SPELLS, MAX_QUESTS, MAX_SESSIONS, MAX_TALENTS, MAX_LEVELS = 400, 60, 100, 120, 80

local db, key
local played = {}        -- total0, level0: seconds given by the last /played answer; t0, tL: GetTime() when they were read
local pendingLevel       -- index in levels[] that still waits for a /played answer
local dirty = {}         -- parts that changed during a fight and wait for it to end; dirty.full: a full scan was asked for
local sessionOpen = false
local bankOpen = false

local function Out(msg) print("|cff7fd4c1BonhommeSync|r: " .. tostring(msg)) end
local function pack(...) return { n = select("#", ...), ... } end

-- call a game function that may be missing or may fail; returns its results, or nothing
local function call(fn, ...)
	if type(fn) ~= "function" then return end
	local r = pack(pcall(fn, ...))
	if not r[1] then return end
	return unpack(r, 2, r.n)
end

local function ns(space, name)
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

-- a plain number, or nil
local function N(v)
	v = S(v)
	if type(v) == "number" then return v end
	return nil
end

-- a table that is not secret, or nil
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
	return math.floor(v * m + 0.5) / m
end

local function InCombat() return S((call(InCombatLockdown))) and true or false end

local function Now() return date("!%Y-%m-%dT%H:%M:%SZ") end

local function ItemName(link)
	link = S(link)
	if type(link) ~= "string" then return nil end
	return link:match("%[(.-)%]")
end

-- level plus the fraction of the bar, cut to two decimals: 12.99 stays 12.99 until the level itself changes
local function LevelFrac()
	local l, x, m = N((call(UnitLevel, "player"))), N((call(UnitXP, "player"))), N((call(UnitXPMax, "player")))
	if not l then return nil end
	if x and m and m > 0 and x >= 0 and x < m then return l + math.floor(x * 100 / m) / 100 end
	return l
end

local function PlayedNow()
	if not played.total0 then return nil end
	local now = GetTime()
	return {
		total = played.total0 + math.floor(now - played.t0 + 0.5),
		level = played.level0 and (played.level0 + math.floor(now - played.tL + 0.5)) or nil,
		at = Now(),
	}
end

-- ---------------------------------------------------------------- collectors: each fills one part of the character table
-- A collector returns nothing when it has written its part. It returns a short text when it could not read the part
-- and has kept the earlier one; Collect files that text under errors, like a failure.

-- the key of this character's table, and the names it is made of.
-- Forever gives every character a first name and a surname, and only the two together are unique: "two characters
-- could share the same first name as long as their full names are different" (worldofwarcraft.blizzard.com/news/24304161).
-- LP's three characters share their first name. RestedXP's Forever branch reads the two names as the two returns of
-- UnitName("player"). A key made of the first name alone would file the three characters in one table.
-- Without a surname the end of the character's GUID tells the characters apart (its realm part is not used); with
-- neither, there is no key and nothing is saved, rather than mixing two characters.
local who = {}
local function CharacterKey()
	local first, second = call(UnitName, "player")
	first, second = S(first), S(second)
	if type(first) ~= "string" or first == "" then return nil end
	local realm, normal = S((call(GetRealmName))), S((call(GetNormalizedRealmName)))
	if type(second) == "string" and second ~= "" and second ~= realm and second ~= normal then
		return first .. " " .. second, first, second
	end
	local guid = S((call(UnitGUID, "player")))
	local tail = type(guid) == "string" and guid:match("%-(%x+)$")
	if tail then return first .. " #" .. tail:sub(-6), first, nil end
	return nil
end

local function Basic(c)
	c.name = who.key or c.name
	c.firstName, c.surname = who.first or c.firstName, who.surname
	local class, classFile = call(UnitClass, "player")
	c.class, c.classFile = S(class) or c.class, S(classFile) or c.classFile
	c.race = S((call(UnitRace, "player"))) or c.race
	c.faction = S((call(UnitFactionGroup, "player"))) or c.faction
	c.level = N((call(UnitLevel, "player")))
	c.levelFrac = LevelFrac()
	c.xp, c.xpMax = N((call(UnitXP, "player"))), N((call(UnitXPMax, "player")))
	if type(GetXPExhaustion) == "function" then
		local rested = call(GetXPExhaustion)       -- nil from the game means no rested experience
		if IsSecret(rested) then c.rested = nil else c.rested = N(rested) or 0 end
	end
	if type(IsResting) == "function" then
		local resting = call(IsResting)
		if IsSecret(resting) then c.resting = nil else c.resting = S(resting) and true or false end
	end
	c.money = N((call(GetMoney)))
end

local function Location(c)
	local L = {}
	L.zone = S((call(GetRealZoneText))) or S((call(GetZoneText)))
	L.subzone = S((call(GetSubZoneText)))
	L.bind = S((call(GetBindLocation)))
	local map = N((call(ns("C_Map", "GetBestMapForUnit"), "player")))
	if map then
		L.mapID = map
		-- nil inside instances, battlegrounds and arenas: the game does not give a position there
		local pos = T((call(ns("C_Map", "GetPlayerMapPosition"), map, "player")))
		if pos and type(pos.GetXY) == "function" then
			local x, y = call(pos.GetXY, pos)
			x, y = N(x), N(y)
			if x and y then L.x, L.y = R(x * 100, 1), R(y * 100, 1) end
		end
		local info = T((call(ns("C_Map", "GetMapInfo"), map)))
		if info then L.map = S(info.name) end
	end
	local inside, kind = call(IsInInstance)
	if S(inside) then L.instance = S(kind) or true end
	c.location = L
end

local STAT = { "strength", "agility", "stamina", "intellect", "spirit" }
local function Stats(c)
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

local function Skills(c)
	local out, how = {}, nil
	-- Forever: the skill window's own list, with professions, First Aid, weapon and class skills (C_SkillInfo, new in 1.60.1)
	local lines, lineInfo = ns("C_SkillInfo", "GetNumSkillLines"), ns("C_SkillInfo", "GetSkillLineInfo")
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
			local name, header, _, rank, _, _, max = call(GetSkillLineInfo, i)
			name, header = S(name), B(header)
			if name and header ~= nil then
				if header then group = name
				else out[#out + 1] = { name = name, rank = N(rank), max = N(max), group = group } end
			end
		end
		if #out > 0 then how = "GetSkillLineInfo" end
	end
	if #out == 0 and type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
		local idx = pack(call(GetProfessions))
		for i = 1, idx.n do
			if N(idx[i]) then
				local name, _, rank, max = call(GetProfessionInfo, idx[i])
				name = S(name)
				if name then out[#out + 1] = { name = name, rank = N(rank), max = N(max), group = (i <= 2) and "primary" or "secondary" } end
			end
		end
		if #out > 0 then how = "GetProfessionInfo" end
	end
	if #out == 0 then
		local ids = T((call(ns("C_TradeSkillUI", "GetAllProfessionTradeSkillLines"))))
		local info = ns("C_TradeSkillUI", "GetProfessionInfoBySkillLineID")
		if ids and info then
			for _, id in ipairs(ids) do
				local p = T((call(info, id)))
				local name = p and S(p.professionName)
				if name and (N(p.skillLevel) or 0) > 0 then
					out[#out + 1] = { name = name, rank = N(p.skillLevel), max = N(p.maxSkillLevel), id = N(id) }
				end
			end
			if #out > 0 then how = "C_TradeSkillUI" end
		end
	end
	if #out == 0 and c.skills and #c.skills > 0 then return "no skill could be read; kept the earlier list" end
	c.skills, c.skillsFrom = out, how
end

local function Spells(c)
	local out, how = {}, nil
	local lines, lineInfo, itemInfo = ns("C_SpellBook", "GetNumSpellBookSkillLines"), ns("C_SpellBook", "GetSpellBookSkillLineInfo"), ns("C_SpellBook", "GetSpellBookItemInfo")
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
					if name and B(it.isOffSpec) == false and not IsSecret(it.itemType) and not (future ~= nil and kind == future) and #out < MAX_SPELLS then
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
				if name and kind ~= "FUTURESPELL" and #out < MAX_SPELLS then out[#out + 1] = { name = name, rank = (sub and sub ~= "") and sub or nil, tab = S(tab) } end
			end
		end
		if #out > 0 then how = "GetSpellBookItemName" end
	end
	if #out == 0 and c.spells and #c.spells > 0 then return "no spell could be read; kept the earlier list" end
	c.spells, c.spellsFrom = out, how
end

local function Talents(c)
	local out, how, spent = {}, nil, {}
	if type(GetNumTalentTabs) == "function" and type(GetNumTalents) == "function" and type(GetTalentInfo) == "function" then
		for tab = 1, N((call(GetNumTalentTabs))) or 0 do
			local sum = 0
			for i = 1, N((call(GetNumTalents, tab))) or 0 do
				local name, _, tier, column, rank, max = call(GetTalentInfo, tab, i)
				name, rank = S(name), N(rank)
				if type(name) == "string" and rank then
					sum = sum + rank
					if rank > 0 and #out < MAX_TALENTS then out[#out + 1] = { name = name, rank = rank, max = N(max), tab = tab, tier = N(tier), column = N(column) } end
				end
			end
			spent[tab] = sum
		end
		if #out > 0 or #spent > 0 then how = "GetTalentInfo" end
	end
	if not how then
		local Tr = T(_G.C_Traits)
		local cfg = N((call(ns("C_ClassTalents", "GetActiveConfigID"))))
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
							if rank > 0 and #out < MAX_TALENTS then
								local active, entries = T(ni.activeEntry), T(ni.entryIDs)
								local entry = (active and N(active.entryID)) or (entries and N(entries[1]))
								local ei = entry and T((call(Tr.GetEntryInfo, cfg, entry)))
								local def = ei and N(ei.definitionID)
								local di = def and T((call(Tr.GetDefinitionInfo, def)))
								local spell = di and N(di.spellID) or nil
								local name = (spell and S((call(ns("C_Spell", "GetSpellName"), spell)))) or (di and S(di.overrideName)) or ("node " .. tostring(N(node)))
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

local SLOT = { "head", "neck", "shoulder", "shirt", "chest", "waist", "legs", "feet", "wrist", "hands", "finger1", "finger2", "trinket1", "trinket2", "back", "mainhand", "offhand", "ranged", "tabard" }
local function Equipment(c)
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

local function ScanBag(bag, items, slots)
	local count = N((call(ns("C_Container", "GetContainerNumSlots") or GetContainerNumSlots, bag))) or 0
	if count <= 0 then return end
	slots.total = slots.total + count
	slots.free = slots.free + (N((call(ns("C_Container", "GetContainerNumFreeSlots") or GetContainerNumFreeSlots, bag))) or 0)
	local info = ns("C_Container", "GetContainerItemInfo")
	for slot = 1, count do
		local id, stack, quality, link
		if info then
			local it = T((call(info, bag, slot)))
			if it then id, stack, quality, link = N(it.itemID), N(it.stackCount), N(it.quality), S(it.hyperlink) end
		else
			local _, n, _, q, _, _, l, _, _, itemID = call(GetContainerItemInfo, bag, slot)
			id, stack, quality, link = N(itemID), N(n), N(q), S(l)
		end
		if id then
			local e = items[id]
			if not e then
				e = { id = id, name = ItemName(link), count = 0, quality = quality }
				items[id] = e
			end
			e.count = e.count + (stack or 1)
		end
	end
end

local function Bags(c)
	local items, slots = {}, { total = 0, free = 0 }
	local last = tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or tonumber(NUM_BAG_SLOTS) or 4
	for bag = 0, last do ScanBag(bag, items, slots) end
	-- a character always has a backpack: a scan that sees no slot at all is a failed read, and must not wipe a good one
	if slots.total == 0 and c.bags and c.bags.slots and (c.bags.slots.total or 0) > 0 then return "no bag slot could be read; kept the earlier scan" end
	c.bags = { items = SortedItems(items), slots = slots, at = Now() }
end

-- the bank can only be read while its window is open; called from the events that fire while it is
local function Bank(c)
	local items, slots, ids = {}, { total = 0, free = 0 }, {}
	local E = T(_G.Enum)
	E = E and T(E.BagIndex)
	if E then
		for name, id in pairs(E) do
			if type(name) == "string" and type(id) == "number" and (name == "Bank" or name:find("^BankBag") or name:find("^CharacterBankTab")) then ids[#ids + 1] = id end
		end
	end
	if #ids == 0 then ids = { -1, 5, 6, 7, 8, 9, 10, 11 } end
	table.sort(ids)
	for _, bag in ipairs(ids) do ScanBag(bag, items, slots) end
	if slots.total == 0 then return end
	local list = SortedItems(items)
	-- slots in use and not one item readable: the bank is no longer open to us; keep what was read while it was
	if #list == 0 and slots.free < slots.total and c.bank and c.bank.items and #c.bank.items > 0 then return "bank not readable; kept the earlier scan" end
	c.bank = { items = list, slots = slots, at = Now() }
end

local function Quests(c)
	local out = {}
	local count, info = ns("C_QuestLog", "GetNumQuestLogEntries"), ns("C_QuestLog", "GetInfo")
	if count and info then
		for i = 1, N((call(count))) or 0 do
			local q = T((call(info, i)))
			local title = q and S(q.title)
			if title and B(q.isHeader) == false and B(q.isHidden) == false and #out < MAX_QUESTS then
				local id = N(q.questID)
				out[#out + 1] = { id = id, title = title, level = N(q.level), complete = id and S((call(ns("C_QuestLog", "IsComplete"), id))) and true or nil }
			end
		end
	elseif type(GetNumQuestLogEntries) == "function" and type(GetQuestLogTitle) == "function" then
		for i = 1, N((call(GetNumQuestLogEntries))) or 0 do
			local title, level, _, header, _, complete, _, id = call(GetQuestLogTitle, i)
			title, complete = S(title), S(complete)
			if title and B(header) == false and #out < MAX_QUESTS then
				out[#out + 1] = { id = N(id), title = title, level = N(level), complete = (complete == 1 or complete == true) and true or nil }
			end
		end
	end
	c.quests = out
end

local function PvP(c)
	local p = {}
	p.rankID = N((call(UnitPVPRank, "player")))
	if p.rankID then
		local name, number = call(GetPVPRankInfo, p.rankID)
		p.rankName, p.rank = S(name), N(number)
	end
	p.lifetimeKills = N((call(GetPVPLifetimeStats)))
	p.honor, p.honorLevel = N((call(UnitHonor, "player"))), N((call(UnitHonorLevel, "player")))
	c.pvp = p
end

-- once per client build: the names of the game's function groups that mention Legacy, ranks, honor, favor, camps, talents or skills,
-- so a later version can read those too. Names only; nothing is called.
local WORDS = { "Legacy", "Rank", "Honor", "Favor", "Camp", "Talent", "Skill", "Profession", "Rested" }
local function Probe()
	local version, build, _, toc = call(GetBuildInfo)
	local id = tostring(S(version)) .. "." .. tostring(S(build))
	db.client = { version = S(version), build = S(build), toc = S(toc) }
	if type(db.probe) == "table" and db.probe.build == id then return end
	local found = { build = id, groups = {}, functions = {} }
	for k, v in pairs(_G) do
		if type(k) == "string" then
			local hit = false
			for _, w in ipairs(WORDS) do
				if k:find(w, 1, true) then hit = true break end
			end
			if hit then
				if type(v) == "table" and k:sub(1, 2) == "C_" then
					-- one group the client will not let an addon walk must not stop the others
					local names = {}
					local good = pcall(function()
						for fk, fv in pairs(v) do
							if type(fk) == "string" and type(fv) == "function" and #names < 250 then names[#names + 1] = fk end
						end
					end)
					table.sort(names)
					found.groups[k] = good and names or { "(not readable)" }
				elseif type(v) == "function" and #found.functions < 200 and (k:find("Legacy", 1, true) or k:find("Favor", 1, true) or k:find("RankPoint", 1, true)) then
					found.functions[#found.functions + 1] = k
				end
			end
		end
	end
	table.sort(found.functions)
	db.probe = found
end

-- ---------------------------------------------------------------- snapshots, sessions, level history

local PART = { basic = Basic, location = Location, stats = Stats, skills = Skills, spells = Spells, talents = Talents,
	equipment = Equipment, bags = Bags, bank = Bank, quests = Quests, pvp = PvP }
local FULL = { "stats", "skills", "spells", "talents", "equipment", "bags", "quests", "pvp" }

-- run one collector; its failure is filed under errors[name] and stays there until that same part is read again
local function Collect(c, name)
	local good, why = pcall(PART[name], c)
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
	c.updated, c.updatedEpoch = Now(), time()
	if reason then c.reason = reason end
	db.updated = c.updated
end

local function Snapshot(reason, full)
	if not db or not key then return end
	local c = db.characters[key]
	if not c then
		c = {}
		db.characters[key] = c
	end
	Collect(c, "basic")
	Collect(c, "location")
	if full then
		if InCombat() then
			dirty.full = true
		else
			dirty = {}
			for _, name in ipairs(FULL) do Collect(c, name) end
			c.fullAt = Now()
		end
	end
	Stamp(c, reason)
	return c
end

-- refresh one part a few seconds after the game says it changed; one timer per part at a time.
-- "move" is the light snapshot (level, XP, gold, place); "full" is the full one asked for during a fight.
local REFRESH = {
	BAG_UPDATE_DELAYED = { "bags", 5 }, SKILL_LINES_CHANGED = { "skills", 3 }, SPELLS_CHANGED = { "spells", 10 }, PLAYER_EQUIPMENT_CHANGED = { "equipment", 3 },
	QUEST_LOG_UPDATE = { "quests", 15 }, PLAYER_MONEY = { "basic", 2 }, PLAYER_XP_UPDATE = { "basic", 5 },
}
local queued = {}
local function Later(part, delay)
	if queued[part] then return end
	queued[part] = true
	C_Timer.After(delay, function()
		queued[part] = nil
		if part == "move" then Snapshot("move", false) return end
		if part == "full" then Snapshot("after combat", true) return end
		local c = db and key and db.characters[key]
		if not c then return end
		if part == "bank" and not bankOpen then return end
		if InCombat() then
			if part ~= "bank" then dirty[part] = true end
			return
		end
		Collect(c, part)
		Stamp(c)
	end)
end

-- the fight is over: read again what changed during it, and only that
local function AfterCombat()
	local parts = dirty
	dirty = {}
	if parts.full then Later("full", 1) return end
	for part in pairs(parts) do Later(part, 1) end
end

local function StartSession()
	local c = db and key and db.characters[key]
	if not c then return end
	c.sessions = c.sessions or {}
	c.sessions[#c.sessions + 1] = { login = Now(), loginEpoch = time(), levelIn = LevelFrac(), zoneIn = c.location and c.location.zone, moneyIn = c.money, playedIn = played.total0 }
	while #c.sessions > MAX_SESSIONS do table.remove(c.sessions, 1) end
	sessionOpen = true
end

local function EndSession()
	local c = db and key and db.characters[key]
	if not c or not sessionOpen or not c.sessions then return end
	local s = c.sessions[#c.sessions]
	if not s then return end
	s.logout, s.logoutEpoch, s.levelOut, s.zoneOut, s.moneyOut = Now(), time(), LevelFrac(), c.location and c.location.zone, c.money
	local p = PlayedNow()
	if p then s.playedOut = p.total end
end

local function LevelUp(newLevel)
	local c = db and key and db.characters[key]
	if not c then return end
	c.levels = c.levels or {}
	local p = PlayedNow()
	c.levels[#c.levels + 1] = { level = N(newLevel), at = Now(), epoch = time(), played = p and p.total or nil }
	while #c.levels > MAX_LEVELS do table.remove(c.levels, 1) end
	if played.total0 then
		played.level0, played.tL = 0, GetTime()
	else
		pendingLevel = #c.levels
		call(RequestTimePlayed)
	end
	C_Timer.After(3, function() Snapshot("levelup", true) end)
end

local function OnPlayed(total, level)
	total, level = N(total), N(level)
	if not total then return end
	played.total0, played.level0, played.t0, played.tL = total, level, GetTime(), GetTime()
	local c = db and key and db.characters[key]
	if not c then return end
	c.played = PlayedNow()
	local s = sessionOpen and c.sessions and c.sessions[#c.sessions]
	if s and not s.playedIn then s.playedIn = total end
	if pendingLevel and c.levels and c.levels[pendingLevel] then
		c.levels[pendingLevel].played = total
		pendingLevel = nil
	end
end

local function Status(c)
	if not c then Out("nothing saved yet") return end
	local kinds = c.bags and c.bags.items and #c.bags.items or 0
	local free = c.bags and c.bags.slots and c.bags.slots.free
	Out(string.format("%s saved: level %s, %d skills, %d spells, %d kinds of item in the bags%s. The file is written when you log out or type /reload.",
		tostring(c.name), tostring(c.levelFrac or c.level), c.skills and #c.skills or 0, c.spells and #c.spells or 0, kinds, free and (", " .. free .. " slots free") or ""))
	if c.errors then
		local parts = {}
		for name in pairs(c.errors) do parts[#parts + 1] = name end
		table.sort(parts)
		Out("could not read: " .. table.concat(parts, ", "))
	end
end

SLASH_BONHOMMESYNC1 = "/bsync"
SlashCmdList["BONHOMMESYNC"] = function()
	if InCombat() then Out("in combat: the full save runs when the fight ends") end
	Status(Snapshot("manual", true))
end

local frame = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA",
	"PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED", "TIME_PLAYED_MSG", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
	"BAG_UPDATE_DELAYED", "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "QUEST_LOG_UPDATE", "PLAYER_MONEY", "PLAYER_XP_UPDATE" }) do
	pcall(frame.RegisterEvent, frame, event)
end

-- first name and surname are the key of the character's table; once it is known the first full snapshot is set up, 6 s later
local function Begin()
	local full, first, surname = CharacterKey()
	if not full then return end
	key, who.key, who.first, who.surname = full, full, first, surname
	-- 1.0.0 filed a character under its first name alone, so LP's three characters shared one table. That table is
	-- not any one character's: it moves out of the list of characters, kept as it was, under legacy.
	local old = db.characters[first]
	if first ~= full and type(old) == "table" and old.surname == nil then
		if type(db.legacy) ~= "table" then db.legacy = {} end
		local slot, n = first, 1
		while db.legacy[slot] ~= nil do n = n + 1; slot = first .. " (" .. n .. ")" end
		db.legacy[slot] = old
		db.characters[first] = nil
	end
	C_Timer.After(6, function()
		local good, err = pcall(Probe)
		db.probeError = (not good) and tostring(err):sub(1, 160) or nil
		Snapshot("login", true)
		StartSession()
		call(RequestTimePlayed)
	end)
end

local function OnEvent(event, a, b)
	if event == "ADDON_LOADED" then
		if a ~= ADDON_NAME then return end
		if type(BonhommeSyncDB) ~= "table" then BonhommeSyncDB = {} end
		db = BonhommeSyncDB
		db.schema, db.addon = SCHEMA, VERSION
		if type(db.characters) ~= "table" then db.characters = {} end
	elseif not db then
		return
	elseif event == "PLAYER_LOGIN" then
		Begin()
	elseif not key then
		if event == "PLAYER_ENTERING_WORLD" then Begin() end      -- the name was not there yet at PLAYER_LOGIN
	elseif event == "PLAYER_LOGOUT" then
		Snapshot("logout", true)
		EndSession()
	elseif event == "PLAYER_LEVEL_UP" then
		LevelUp(a)
	elseif event == "TIME_PLAYED_MSG" then
		OnPlayed(a, b)
	elseif event == "BANKFRAME_OPENED" then
		bankOpen = true
		Later("bank", 1)
	elseif event == "BANKFRAME_CLOSED" then
		-- one last look while the window closes; Bank keeps the earlier scan if nothing can be read any more
		local c = db.characters[key]
		if bankOpen and c and not InCombat() then pcall(Bank, c) end
		bankOpen = false
	elseif event == "PLAYERBANKSLOTS_CHANGED" then
		if bankOpen then Later("bank", 1) end
	elseif event == "PLAYER_REGEN_ENABLED" then
		AfterCombat()
	elseif REFRESH[event] then
		Later(REFRESH[event][1], REFRESH[event][2])
		if event == "SPELLS_CHANGED" then Later("talents", 10) end
		if event == "BAG_UPDATE_DELAYED" and bankOpen then Later("bank", 1) end
	else
		-- entering the world, a new zone, or the rest state changed: level, XP, gold and place only
		Later("move", 2)
	end
end

frame:SetScript("OnEvent", function(_, event, a, b)
	local good, err = pcall(OnEvent, event, a, b)
	if not good and db then db.lastError = { at = Now(), event = tostring(event), text = tostring(err):sub(1, 200) } end
end)
