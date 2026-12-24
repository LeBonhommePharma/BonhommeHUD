-- BonhommeHUD 1.16.0 (15 Dec 2026): Check.lua, "/bhud check": the addon looks itself over.
--
-- WHY IT EXISTS. Every test of this addon runs in a mock of the game, written from the client's exported interface
-- code. The mock cannot say what LP's own client really has: whether the game call a part leans on is there, whether an
-- event it waits for exists, whether a file was left behind by a half-finished install. Each changelog entry so far ends
-- "not seen in game" for that reason. This command is the part of the test that can only run in the game: it asks the
-- client itself, in one go, and says the answer in plain words.
--
-- WHAT IT CHECKS
--   1. THE FILES: every part of the addon loaded (the gold plan and its data, the swing bars, the blessings, the record,
--      Polestar's part, the panels, the highlight), and every file says the version the .toc says. Files of two versions
--      mean an install that stopped half way.
--   2. THE GAME CALLS each part leans on: found, or not. Where a part has a second way to read the same thing (the
--      Forever call, then the Classic one), one of them is enough and the line says which answered. A missing call is a
--      PROBLEM when the part cannot work without it, a NOTE when the part carries on with less.
--   3. THE EVENTS each part waits for: asked of the client's own C_EventUtils.IsEventValid. An event this client does not
--      have is a part that never hears it: without PLAYER_SWING the swing bars cannot move. A client that cannot be
--      asked is said to be one, never taken for "all there".
--   4. THIS SESSION'S FAULTS, which each part keeps to itself: the swing bars stopped after errors, the blessing keys
--      stopped, the record's last failed handler and the parts it could not read, Polestar's last fault, the gold plan's,
--      the portrait's, the low-health edge's.
--   5. THE SETTINGS: a saved number that is not a number (the game cannot read one back from the saved file) is named
--      and removed; client settings (CVars) this client does not have or refused; macro names already taken; whether a
--      HUD profile is the one in use (1.20.0: the client settings and macros no longer depend on it).
--
-- WHAT IT NEVER DOES. It changes no setting of the game, of ElvUI or of another addon, casts and sends nothing, and
-- draws nothing. It reads plain globals only, so it answers in a fight. The one thing it writes, besides removing a
-- broken saved number of this addon's own, is its result: kept beside the characters in the silent record
-- (BonhommeHUDState.check, through State.Keep), so the page a Claude session reads carries it after the next /reload or
-- logout. With the record off nothing is kept.
--
-- ISOLATION, as for every other part: the whole command runs behind pcall, and every value from another part is
-- type-checked before use. A fault here says so in one line and cannot reach the rest of BonhommeHUD.
local ADDON_NAME, ns = ...
ns = ns or {}
local Check = {}
ns.Check = Check

local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local function Say(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. msg) end
local RED, TANGERINE, MINT, GREY = "ff4d4d", "ff9300", "45e0a8", "8d8cb0"      -- mint: "good", as everywhere else
local function Col(hex, text) return "|cff" .. hex .. text .. "|r" end

-- "C_Timer.After" -> the function, or nil. rawget: a table with a catch-all metatable must not answer for a missing name
local function Path(name)
	local v = _G
	for part in string.gmatch(name, "[^.]+") do
		if type(v) ~= "table" then return nil end
		v = rawget(v, part)
	end
	return v
end
Check.Path = Path

-- THE GAME CALLS. { part, what it is for, { one of these is enough }, what happens without it, optional }
-- optional = true: the part carries on with less (a NOTE). Otherwise the part cannot do that job (a PROBLEM).
local CALLS = {
	{ "core", "timers", { "C_Timer.After" }, "nothing waits or tries again: settings, macros and the record never start" },
	{ "core", "reading a client setting", { "C_CVar.GetCVar", "GetCVar" }, "no client setting can be read or set" },
	{ "core", "setting a client setting", { "C_CVar.SetCVar", "SetCVar" }, "no client setting can be set" },
	{ "core", "the nameplate bit settings", { "C_CVar.GetCVarBitfield" }, "three nameplate bit settings are left as they are", true },
	{ "core", "the fight lock", { "InCombatLockdown" }, "a fight cannot be told from peace, so nothing protected is ever touched" },
	{ "core", "making a macro", { "CreateMacro" }, "no macro is made" },
	{ "core", "updating a macro", { "EditMacro" }, "a macro of this addon is never brought up to date" },
	{ "core", "reading a macro", { "GetMacroInfo" }, "this addon cannot tell its own macros from yours, so it touches none" },
	{ "core", "finding a macro by name", { "GetMacroIndexByName" }, "a general macro of the same name is not seen" },
	{ "core", "your name", { "UnitName" }, "the characters cannot be told apart, so nothing is applied or saved" },
	{ "core", "your class", { "UnitClass" }, "no class macros, and the highlight stays magnesium" },
	{ "core", "spell lookup", { "C_Spell.GetSpellInfo" }, "macros name the first rank they know of (Cure Disease, Purify)", true },
	{ "core", "following ElvUI's layout", { "hooksecurefunc" }, "the portrait does not follow a frame you move", true },
	{ "core", "the screen's size", { "GetPhysicalScreenSize" }, "no hint when the screen and the profile do not match", true },
	{ "lowhp", "your health", { "UnitHealth" }, "the low-health edge cannot show" },
	{ "lowhp", "your full health", { "UnitHealthMax" }, "the low-health edge cannot show" },
	{ "swing", "weapon speeds", { "UnitAttackSpeed" }, "a swing the game gives no duration for is timed from the swing before", true },
	{ "swing", "reach of your target", { "C_SwingTimer.IsTargetWithinSwingRange" }, "the bars do not dim out of reach", true },
	{ "swing", "the off hand", { "OffhandHasWeapon" }, "the off-hand bar goes by the off-hand speed alone", true },
	{ "swing", "your spec", { "C_SpecializationInfo.GetSpecialization", "GetSpecialization" }, "the class alone decides which bars are on", true },
	{ "swing", "whether you move", { "GetUnitSpeed" }, "HELD shows from the move events alone", true },
	{ "bless", "the blessings you have", { "C_SpellBook.GetSpellBookItemName", "C_SpellBook.IsSpellKnown", "C_Spell.GetSpellInfo" }, "no blessing is found, so no key is made" },
	{ "bless", "who carries a blessing", { "C_UnitAuras.GetBuffDataByIndex", "UnitBuff" }, "nobody's blessings can be read: the panel says hidden" },
	{ "bless", "who you can help", { "UnitCanAssist" }, "the cursor and target places always fall back to you" },
	{ "bless", "who is in reach", { "C_Spell.IsSpellInRange" }, "the Bless key never goes to the next ally by itself", true },
	{ "bless", "your group", { "GetNumGroupMembers" }, "a raid's members are not looked at", true },
	{ "record", "skills and professions", { "C_SkillInfo.GetSkillLineInfo", "GetSkillLineInfo", "GetProfessionInfo" }, "no skill is recorded, and the gold plan has no profession lines" },
	{ "record", "bag sizes", { "C_Container.GetContainerNumSlots", "GetContainerNumSlots" }, "no bag is recorded, and the gold plan counts nothing in them" },
	{ "record", "bag items", { "C_Container.GetContainerItemInfo", "GetContainerItemInfo" }, "no item is recorded, and the gold plan counts nothing in the bags" },
	{ "record", "the quest log", { "C_QuestLog.GetInfo", "GetQuestLogTitle" }, "no quest is recorded" },
	{ "record", "quests handed in", { "C_QuestLog.GetAllCompletedQuestIDs", "GetQuestsCompleted" }, "finished quests are not recorded", true },
	{ "record", "reputation", { "C_Reputation.GetFactionDataByIndex", "GetFactionInfo" }, "no reputation is recorded", true },
	{ "record", "the spell book", { "C_SpellBook.GetSpellBookItemInfo", "GetSpellBookItemName" }, "no spell is recorded", true },
	{ "record", "talents", { "GetTalentInfo", "C_Traits.GetNodeInfo" }, "no talent is recorded", true },
	{ "record", "gear", { "GetInventoryItemID" }, "no worn item is recorded", true },
	{ "record", "where you are", { "C_Map.GetBestMapForUnit" }, "the zone is kept, the map and position are not", true },
	{ "record", "time played", { "RequestTimePlayed" }, "/played is noted only when you type it", true },
	{ "record", "auction prices", { "C_AuctionHouse.GetBrowseResults" }, "no price is kept from the auction house", true },
	{ "record", "your auctions", { "C_AuctionHouse.GetOwnedAuctionInfo" }, "your own auctions are not recorded", true },
	{ "record", "auction invoices", { "GetInboxInvoiceInfo" }, "sales and purchases in the mailbox are not recorded", true },
	{ "record", "its own cost", { "debugprofilestop" }, "/bhud state cost has nothing to show", true },
	{ "keys", "a shortcut of its own", { "SetOverrideBindingClick" }, "no console key does anything", true },
	{ "keys", "what a shortcut already does", { "GetBindingAction" }, "a shortcut of yours could be covered while you play", true },
	{ "keys", "what an item does", { "C_Item.GetItemSpell", "GetItemSpell" }, "no item key finds anything to use", true },
	{ "keys", "what is still on you", { "C_UnitAuras.GetPlayerAuraBySpellID" }, "the elixir and scroll keys may offer one that is already on you", true },
	{ "prices", "the auction house's list", { "C_AuctionHouse.GetBrowseResults" }, "no price is remembered", true },
	{ "prices", "an item's tooltip", { "TooltipDataProcessor.AddTooltipPostCall" }, "prices are remembered, and only /bhud prices shows them", true },
	{ "plan", "your gold", { "GetMoney" }, "the gold goal reads zero" },
	{ "plan", "your level", { "UnitLevel" }, "the plan cannot place you in a level band" },
	{ "plan", "a profession window", { "GetTradeSkillInfo", "C_TradeSkillUI.GetRecipeInfo" }, "the brews and crafts you know are never read", true },
	{ "plan", "the transmute's clock", { "GetTradeSkillCooldown", "C_TradeSkillUI.GetRecipeCooldown" }, "the Arcanite clock runs from your own cast alone", true },
}
Check.CALLS = CALLS

-- what an event this client does not have costs; any other event: "that part does not hear it"
local EVENT_COST = {
	PLAYER_SWING = "the swing and wand bars cannot move",
	PLAYER_ENTER_COMBAT = "the swing bars do not know when you start to attack",
	PLAYER_LEAVE_COMBAT = "the swing bars do not know when you stop attacking",
	START_AUTOREPEAT_SPELL = "the wand bar does not know when you start to shoot",
	STOP_AUTOREPEAT_SPELL = "the wand bar does not know when you stop",
	PLAYER_REGEN_ENABLED = "nothing knows when a fight ends, so what waited for it stays waiting",
	PLAYER_REGEN_DISABLED = "the Bless key is not set for the fight as it starts",
	UPDATE_MOUSEOVER_UNIT = "the Bless key follows your cursor a moment late",
	UNIT_AURA = "the blessing panel sees a new blessing only every few seconds",
	UNIT_HEALTH = "the low-health edge does not follow your health",
	PLAYER_MONEY = "the gold ledger and the gold plan do not follow your gold",
	BAG_UPDATE_DELAYED = "bags are read at login and logout only",
	QUEST_TURNED_IN = "hand-ins and their gold are not recorded as they happen",
	TIME_PLAYED_MSG = "time played is never recorded",
	UNIT_COMBAT = "no number of the combat text gets the colour of its school",
	UNIT_SPELLCAST_SUCCEEDED = "the Arcanite transmute's clock does not start from your cast, and a spell that hits you may fly toward the wrong enemy",
}

local PART_NAME = { core = "settings and macros", lowhp = "low-health edge", portrait = "portrait", swing = "swing and wand bars",
	bless = "blessings", sync = "shared profile (/bhud sync)", record = "record", plan = "gold plan", polestar = "Polestar", all = "login pass (/bhud all)",
	haptics = "haptics signal squares (off by default)", keys = "console keys (/bhud keys)", plates = "nameplate icons", party = "party frame icons", soft = "the softened corners of the whole screen (/bhud corners)",
	near = "bars under your own bar (/bhud near)", effects = "your own effects (/bhud effects)", text = "combat text (/bhud text)", missing = "missing buffs (/bhud missing)", levels = "players' levels (/bhud levels)",
	prices = "auction prices (/bhud prices)" }

-- every event each part registers, from the lists the parts themselves register from
function Check.Events()
	local out = {}
	local function add(part, list)
		if type(list) ~= "table" then return end
		for k, v in pairs(list) do
			local e = type(k) == "string" and k or v            -- a list of names, or a table of handlers by name
			if type(e) == "string" then out[#out + 1] = { part, e } end
		end
	end
	local core = ns.Core and ns.Core.EVENTS
	if type(core) == "table" then add("core", core.core) add("lowhp", core.lowhp) add("portrait", core.portrait) end
	add("swing", ns.Swing and ns.Swing.handlers)
	add("bless", ns.Bless and ns.Bless.EVENTS)
	add("record", ns.State and ns.State.EVENTS)
	add("plan", ns.Plan and ns.Plan.EVENTS)
	add("sync", ns.Uniform and ns.Uniform.EVENTS)
	add("all", ns.All and ns.All.EVENTS)
	add("haptics", ns.Haptics and ns.Haptics.EVENTS)                 -- 1.18.0
	add("keys", ns.Keys and ns.Keys.EVENTS)                          -- 1.27.0
	add("plates", ns.Plates and ns.Plates.EVENTS)                    -- 1.28.0
	add("party", ns.Party and ns.Party.EVENTS)                       -- 1.31.0
	add("around", ns.Around and ns.Around.EVENTS)                    -- 1.38.0
	add("near", ns.Near and ns.Near.EVENTS)                          -- 1.32.0, and the three below
	add("soft", ns.Soft and ns.Soft.EVENTS)                          -- 1.34.0
	add("effects", ns.Effects and ns.Effects.EVENTS)
	add("text", ns.Text and ns.Text.EVENTS)
	add("missing", ns.Missing and ns.Missing.EVENTS)
	add("levels", ns.Levels and ns.Levels.EVENTS)                    -- 1.36.0
	add("prices", ns.Prices and ns.Prices.EVENTS)                    -- 1.37.0
	table.sort(out, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
	return out
end

-- 1.19.0: events of one part that bring the same news: { part = { { "A", "B" }, ... } }, from the parts themselves.
-- A part that registers two names for one thing (the Classic name and the newer one) hears it through either, so a
-- client that has one of them is missing nothing. As for the game calls above: one of these is enough.
function Check.EventGroups()
	local out = {}
	local function add(part, groups)
		if type(groups) ~= "table" then return end
		for _, g in ipairs(groups) do
			if type(g) == "table" then
				local names = {}
				for _, e in ipairs(g) do if type(e) == "string" then names[#names + 1] = e end end
				if #names > 1 then out[part] = out[part] or {} table.insert(out[part], names) end
			end
		end
	end
	add("plan", ns.Plan and ns.Plan.EVENT_ANY)
	return out
end

-- true, false, or nil when this client cannot be asked
local function EventValid(e)
	local ask = Path("C_EventUtils.IsEventValid")
	if type(ask) ~= "function" then return nil end
	local ok, v = pcall(ask, e)
	if not ok or type(v) ~= "boolean" then return nil end
	return v
end

local function Meta(addon, field)
	local get = Path("C_AddOns.GetAddOnMetadata") or rawget(_G, "GetAddOnMetadata")
	if type(get) ~= "function" then return nil end
	local ok, v = pcall(get, addon, field)
	if ok and type(v) == "string" and v ~= "" then return v end
end

local function Loaded(addon)
	local is = Path("C_AddOns.IsAddOnLoaded") or rawget(_G, "IsAddOnLoaded")
	if type(is) ~= "function" then return nil end
	local ok, v = pcall(is, addon)
	if not ok then return nil end
	return v and true or false
end

-- numbers the game cannot write to a saved file and read back (not-a-number, infinity): found, named, and removed.
-- Returns the paths removed.
function Check.BadNumbers(root, name)
	local found = {}
	local function walk(t, path, depth, seen)
		if depth > 8 or seen[t] then return end
		seen[t] = true
		for k, v in pairs(t) do
			local here = path .. "." .. tostring(k)
			if type(v) == "number" and (v ~= v or v == math.huge or v == -math.huge) then
				found[#found + 1] = here
				t[k] = nil
			elseif type(v) == "table" then
				walk(v, here, depth + 1, seen)
			end
		end
	end
	if type(root) == "table" then walk(root, name, 1, {}) end
	table.sort(found)
	return found
end

local function Now() return type(date) == "function" and date("!%Y-%m-%dT%H:%M:%SZ") or nil end

-- The whole check. Returns one table: problems and notes as plain lines, the counts, and the lists behind them.
function Check.Run()
	local R = { at = Now(), problems = {}, notes = {}, found = {}, missingCalls = {}, missingEvents = {}, sparedEvents = {}, companions = {} }
	local function problem(text) R.problems[#R.problems + 1] = text end
	local function note(text) R.notes[#R.notes + 1] = text end

	-- 1. the files
	local parts = { { "Core", "the settings and macros" }, { "Highlight", "the highlight colour" }, { "Panels", "the panel code" }, { "PLAN", "the gold plan's prices" },
		{ "Plan", "the gold plan" }, { "Swing", "the swing and wand bars" }, { "Bless", "the blessing keys" }, { "Uniform", "the shared profile and colours (/bhud sync)" }, { "State", "the record" },
		{ "Polestar", "Polestar's part" }, { "All", "the login pass (/bhud all)" }, { "Haptics", "the haptics signal squares (/bhud haptics)" }, { "Keys", "the console keys (/bhud keys)" },
		{ "Plates", "the icons on players' nameplates (/bhud plates)" }, { "Party", "the icons on party frames (/bhud party)" },
		{ "Around", "your bars under your character on any screen (/bhud around)" }, { "Under", "your own bar under your feet (/bhud under)" }, { "Near", "the cast bar and swing bars under your own bar (/bhud near)" },
		{ "Round", "the icons' softened corners (/bhud corners)" }, { "Soft", "the softened corners of the rest of the screen (/bhud corners)" }, { "Windows", "the softened corners of tooltips, bags and the character sheet (/bhud corners)" }, { "Effects", "your own effects beside your bar (/bhud effects)" }, { "Text", "the combat text on yourself (/bhud text)" },
		{ "Missing", "the buffs your friends are missing (/bhud missing)" }, { "Levels", "players' levels on nameplates (/bhud levels)" }, { "Prices", "the auction prices you browsed (/bhud prices)" } }
	R.parts, R.partsLoaded = #parts + 1, 1             -- this file is the last, and it is running
	for _, p in ipairs(parts) do
		if type(ns[p[1]]) == "table" then R.partsLoaded = R.partsLoaded + 1
		else problem(p[2] .. " did not load (a file of the addon is missing or stopped on an error at login)") end
	end
	local health = ns.Core and type(ns.Core.Health) == "function" and ns.Core.Health() or nil
	R.version = health and health.version or nil
	local toc = Meta(ADDON_NAME or "BonhommeHUD", "Version")
	R.toc = toc
	local versions = { ["BonhommeHUD.lua"] = R.version, ["State.lua"] = ns.State and ns.State.VERSION, ["Polestar.lua"] = ns.Polestar and ns.Polestar.VERSION,
		["All.lua"] = ns.All and ns.All.VERSION }
	local odd = {}
	for file, v in pairs(versions) do
		if type(v) == "string" and ((toc and v ~= toc) or (R.version and v ~= R.version)) then odd[#odd + 1] = file .. " " .. v end
	end
	table.sort(odd)
	if #odd > 0 then
		problem("files of two versions are installed (the .toc says " .. tostring(toc or R.version) .. "; " .. table.concat(odd, ", ") .. "): an install stopped half way, run the installer again")
	end
	local getBuild = rawget(_G, "GetBuildInfo")
	if type(getBuild) == "function" then
		local okB, v, b, _, interface = pcall(getBuild)
		if okB then R.client = { version = type(v) == "string" and v or nil, build = type(b) == "string" and b or nil, toc = type(interface) == "number" and interface or nil } end
	end

	-- 2. the game calls
	R.calls = #CALLS
	for _, c in ipairs(CALLS) do
		local got
		for _, name in ipairs(c[3]) do
			if type(Path(name)) == "function" then got = name break end
		end
		if got then
			R.found[#R.found + 1] = { c[1], c[2], got }
		else
			R.missingCalls[#R.missingCalls + 1] = c[3][1]
			local line = (PART_NAME[c[1]] or c[1]) .. ": this client has no " .. table.concat(c[3], " or ") .. " (" .. c[2] .. "), so " .. c[4]
			if c[5] then note(line) else problem(line) end
		end
	end
	R.callsFound = #R.found

	-- 3. the events
	local events = Check.Events()
	R.events, R.eventsAsked = #events, true
	local seen = {}
	local groups = Check.EventGroups()
	-- the event of the same group that this client does have, or nil
	local function Stand(part, e)
		for _, g in ipairs(groups[part] or {}) do
			local inGroup = false
			for _, name in ipairs(g) do if name == e then inGroup = true end end
			if inGroup then
				for _, name in ipairs(g) do if name ~= e and EventValid(name) == true then return name end end
			end
		end
	end
	for _, pe in ipairs(events) do
		local valid = EventValid(pe[2])
		if valid == nil then R.eventsAsked = false break end
		local stand = valid == false and Stand(pe[1], pe[2]) or nil
		if stand and not seen[pe[1] .. pe[2]] then
			-- 1.19.0: missing, and nothing is lost: the part hears the same news by the other name. Listed by
			-- /bhud check all, counted as missing in the summary (it is), and neither a problem nor a note.
			seen[pe[1] .. pe[2]] = true
			R.missingEvents[#R.missingEvents + 1] = pe[2]
			R.sparedEvents[#R.sparedEvents + 1] = { pe[1], pe[2], stand }
		elseif valid == false and not seen[pe[1] .. pe[2]] then
			seen[pe[1] .. pe[2]] = true
			R.missingEvents[#R.missingEvents + 1] = pe[2]
			-- 1.18.0: the haptics squares are off by default and register behind pcall, so an event this client
			-- lacks costs one signal and breaks nothing: a note, where every other part's is a problem
			if pe[1] == "haptics" then note(PART_NAME.haptics .. ": this client has no " .. pe[2] .. " event, so the signal that waits for it never shows")
			else problem((PART_NAME[pe[1]] or pe[1]) .. ": this client has no " .. pe[2] .. " event, so " .. (EVENT_COST[pe[2]] or "that part never hears it")) end
		end
	end
	if not R.eventsAsked then note("this client cannot be asked which events it has (no C_EventUtils.IsEventValid), so the " .. #events .. " events the addon waits for are unchecked") end

	-- 4. this session's faults
	local S = ns.Swing and ns.Swing.S
	if type(S) == "table" then
		if S.fault then problem("the swing and wand bars stopped after repeated errors and are hidden: /bhud swing on starts them again")
		elseif S.errSaid then note("a swing bar update hit an error once this session and was skipped; the bars carry on") end
	end
	local B = ns.Bless
	if type(B) == "table" and type(B.Stopped) == "function" and B.Stopped() then
		problem("the blessing keys stopped on an error this session (" .. tostring(B.fault or "no text kept") .. "): /reload starts them again")
	end
	local sh = ns.State and type(ns.State.Health) == "function" and ns.State.Health() or nil
	if sh then
		if not sh.loaded then problem("the record's saved table did not load")
		elseif not sh.on then note("the record is off (/bhud state on): nothing is read or saved, this check included") end
		if sh.lastError then note("the record's last failed handler: " .. sh.lastError) end
		if sh.unread and #sh.unread > 0 then note("the record could not read on this character: " .. table.concat(sh.unread, ", ")) end
	end
	local Br = ns.Polestar
	if type(Br) == "table" and type(Br.lastError) == "table" then
		note("Polestar's part: last fault at " .. tostring(Br.lastError.where) .. " (" .. tostring(Br.lastError.text) .. ")")
	end
	if type(ns.Plan) == "table" and ns.Plan.fault then note("the gold plan hit an error this session: " .. tostring(ns.Plan.fault)) end
	local Hp = ns.Haptics
	if type(Hp) == "table" and type(Hp.lastError) == "table" then
		note("the haptics squares: last fault at " .. tostring(Hp.lastError.where) .. " (" .. tostring(Hp.lastError.text) .. ")")
	end
	local Ky = ns.Keys
	if type(Ky) == "table" and type(Ky.lastError) == "table" then
		note("the console keys: last fault at " .. tostring(Ky.lastError.where) .. " (" .. tostring(Ky.lastError.text) .. ")")
	end
	local Pl = ns.Plates
	if type(Pl) == "table" and type(Pl.lastError) == "table" then
		note("the nameplate icons: last fault at " .. tostring(Pl.lastError.where) .. " (" .. tostring(Pl.lastError.text) .. ")")
	end
	local Pa = ns.Party
	if type(Pa) == "table" and type(Pa.lastError) == "table" then
		note("the party frame icons: last fault at " .. tostring(Pa.lastError.where) .. " (" .. tostring(Pa.lastError.text) .. ")")
	end
	local Un = ns.Under
	if type(Un) == "table" and type(Un.lastError) == "table" then
		note("your own bar: it stopped following your zoom, a fault while " .. tostring(Un.lastError.where) .. " (" .. tostring(Un.lastError.text) .. ")")
	end
	for _, p in ipairs({ { "Around", "your bars under your character" }, { "Near", "the bars under your own bar" }, { "Round", "the icons' corners" }, { "Soft", "the corners of the rest of the screen" }, { "Effects", "your own effects" }, { "Text", "the combat text" }, { "Missing", "the missing buffs" }, { "Levels", "players' levels" }, { "Prices", "the auction prices" } }) do
		local part = ns[p[1]]
		if type(part) == "table" and type(part.lastError) == "table" then note(p[2] .. ": last fault while " .. tostring(part.lastError.where) .. " (" .. tostring(part.lastError.text) .. ")") end
	end
	if type(Un) == "table" and Un.lookError then note("your own bar: the game refused its look (" .. tostring(Un.lookError) .. ")") end
	if health then
		if type(health.s8Faults) == "table" then
			for i = 1, #health.s8Faults do note("the ViewFinity S8 layout: this step failed this session, " .. tostring(health.s8Faults[i])) end
		end
		if health.portraitFault then note("the portrait hit an error this session and keeps trying quietly") end
		if health.lowhpFault then problem("the low-health edge hit an error and switched itself off until /reload: " .. tostring(health.lowhpFault)) end
	end

	-- 5. the settings
	local bad = Check.BadNumbers(rawget(_G, "BonhommeHUDDB"), "BonhommeHUDDB")
	if #bad > 0 then
		R.badNumbers = bad
		note(#bad .. " saved setting" .. (#bad == 1 and " was" or "s were") .. " not a number the game can save and went back to the default: " .. table.concat(bad, ", "))
	end
	if health then
		if not health.loaded then problem("the saved settings did not load")
		elseif not health.keyed then problem("this character's first name and surname could not be read, so nothing is applied or saved for it")
		elseif not health.enabled then note("the HUD is switched off (/bhud apply turns it on)")
		-- 1.20.0: client settings and macros apply on any ElvUI profile and without ElvUI (through 1.19.0 only on a HUD one)
		elseif health.elvui ~= false and health.profile == nil then note("ElvUI is loaded but its profile cannot be read: client settings and macros are on, the HUD's look may not be")
		elseif health.elvui ~= false and not health.hud then note("the ElvUI profile in use (" .. tostring(health.profile) .. ") is not a HUD profile: client settings and macros are on, the HUD's look is not in use (/bhud mac, /bhud desk, /bhud tv)") end
		if #health.failed > 0 then note("client settings the game refused to change: " .. table.concat(health.failed, ", ")) end
		if #health.missing > 0 then note(#health.missing .. " client setting" .. (#health.missing == 1 and "" or "s") .. " this client does not have, skipped: " .. table.concat(health.missing, ", ")) end
		if #health.taken > 0 then note("macro names already used by a macro of yours, left alone: " .. table.concat(health.taken, ", ")) end
		if health.waiting then note("settings wait for the fight to end") end
	end

	-- the addons beside it, for the page: loaded or not, and their versions
	for _, a in ipairs({ "ElvUI", "Polestar", "BonhommeGuide", "N64HUD", "BonhommeSync" }) do
		local l = Loaded(a)
		if l ~= nil then R.companions[#R.companions + 1] = a .. (l and (" " .. (Meta(a, "Version") or "loaded")) or " not loaded") end
	end
	R.ok = #R.problems == 0
	return R
end

-- the first line: what was looked at and how it came out
function Check.Summary(R)
	local bits = { R.partsLoaded .. " of " .. R.parts .. " parts loaded", R.callsFound .. " of " .. R.calls .. " game calls found",
		R.eventsAsked and ((R.events - #R.missingEvents) .. " of " .. R.events .. " events known to this client") or (R.events .. " events unchecked") }
	local verdict
	if #R.problems == 0 and #R.notes == 0 then verdict = Col(MINT, "all good")
	elseif #R.problems == 0 then verdict = Col(MINT, "nothing broken") .. ", " .. #R.notes .. (#R.notes == 1 and " note" or " notes")
	else verdict = Col(RED, #R.problems .. (#R.problems == 1 and " problem" or " problems")) .. (#R.notes > 0 and (", " .. #R.notes .. (#R.notes == 1 and " note" or " notes")) or "") end
	return "check, version " .. tostring(R.version or "?") .. ": " .. verdict .. ". " .. table.concat(bits, ", ") .. "."
end

local NOTES_SHOWN = 8

function Check.Command(arg, out)
	out = type(out) == "function" and out or Say
	arg = type(arg) == "string" and arg or ""
	if arg ~= "" and arg ~= "all" and arg ~= "full" then
		out("usage: /bhud check  (what loaded, what this client has and lacks, what failed this session)  |  /bhud check all  (every line, the found ones too)")
		return
	end
	local ok, R = pcall(Check.Run)
	if not ok then out("the self-check itself hit an error: " .. tostring(R)) return end
	Check.last = R
	out(Check.Summary(R))
	for _, p in ipairs(R.problems) do print("  " .. Col(RED, "!") .. " " .. p) end
	local all = arg ~= ""
	for i, n in ipairs(R.notes) do
		if all or i <= NOTES_SHOWN then print("  " .. Col(TANGERINE, "-") .. " " .. n) end
	end
	if not all and #R.notes > NOTES_SHOWN then print("  " .. Col(GREY, "+ " .. (#R.notes - NOTES_SHOWN) .. " more notes: /bhud check all")) end
	if all then
		local by = {}
		for _, f in ipairs(R.found) do by[f[1]] = by[f[1]] or {} table.insert(by[f[1]], f[3]) end
		for _, part in ipairs({ "core", "lowhp", "swing", "bless", "record", "plan" }) do
			if by[part] then print("  " .. Col(MINT, "found") .. " " .. (PART_NAME[part] or part) .. ": " .. table.concat(by[part], ", ")) end
		end
		for _, sp in ipairs(R.sparedEvents or {}) do
			print("  " .. Col(MINT, "found") .. " " .. (PART_NAME[sp[1]] or sp[1]) .. ": this client has no " .. sp[2] .. " event and loses nothing, the same news comes by " .. sp[3])
		end
		if R.client then print("  client " .. tostring(R.client.version) .. " build " .. tostring(R.client.build) .. ", interface " .. tostring(R.client.toc)) end
		if #R.companions > 0 then print("  beside it: " .. table.concat(R.companions, ", ")) end
	end
	-- kept beside the characters in the record, for the page a Claude session reads
	local kept = false
	local St = ns.State
	if type(St) == "table" and type(St.Keep) == "function" then
		local okK, did = pcall(St.Keep, "check", { at = R.at, version = R.version, toc = R.toc, ok = R.ok, summary = (string.gsub(Check.Summary(R), "|c%x%x%x%x%x%x%x%x(.-)|r", "%1")),
			problems = R.problems, notes = R.notes, missingCalls = R.missingCalls, missingEvents = R.missingEvents, eventsAsked = R.eventsAsked,
			parts = R.parts, partsLoaded = R.partsLoaded, calls = R.calls, callsFound = R.callsFound, events = R.events, client = R.client, companions = R.companions })
		kept = okK and did == true
	end
	print("  " .. Col(GREY, kept and "Kept in the record: it is on the page after your next /reload or logout." or "Not kept: the record is off or not loaded (/bhud state on)."))
end
