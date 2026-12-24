"""Mock of the game for BonhommeHUD's state record (State.lua), on top of the shared bhud_mock: a character with a
level, gold, skills, bags, a bank, a quest log, finished quests, reputations, spells, gear, an auction house, a
mailbox and a profession window. Every game call the record may make is counted in `calls`, so a test can say how
many reads one event costs. `dump()` writes a table the way the game writes a saved-variables file."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
TOC = [l.strip() for l in open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8') if l.strip().endswith('.lua')]
TOC.insert(TOC.index('Plan.lua'), 'PlanData.lua')      # not in the .toc: the tests put the made-up prices in, the game never does
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in TOC}
EPOCH = 1797206400             # 14 Dec 2026 00:00:00 UTC

GAME = r'''
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == SECRET end
calls = setmetatable({}, { __index = function() return 0 end })
local function tick(name) calls[name] = calls[name] + 1 end
function total(prefix) local n = 0 for k, v in pairs(calls) do if k:sub(1, #prefix) == prefix then n = n + v end end return n end

epochBase = %d
function time(t) if t then return os.time(t) end return epochBase + math.floor(clock) end
function date(fmt, t) return os.date(fmt, t or time()) end
-- a millisecond timer that really measures (the Lua here is not the client's: the numbers show shape, not the game)
function debugprofilestop() return os.clock() * 1000 end
readsAt = {}                                   -- clock value of every timer that ran, to check that reads are spread out
do local after = C_Timer.After C_Timer.After = function(t, f) after(t, function() readsAt[#readsAt + 1] = clock f() end) end end

first, surname = "Bonhomme", "Enthalpic"
level, xp, xpMax, money, rested, resting = 24, 2500, 10000, 153075, 1200, false
function UnitName() tick("UnitName") return first, surname end
function UnitGUID() return "Player-0000-0000ABCD" end
function UnitLevel() tick("UnitLevel") return level end
function UnitXP() return xp end
function UnitXPMax() return xpMax end
function GetMoney() tick("GetMoney") return money end
function GetXPExhaustion() return rested end
function IsResting() return resting end
function UnitRace() return "Undead", "Scourge" end
function UnitFactionGroup() return "Horde", "Horde" end
units.player.class = "PALADIN"
function GetNormalizedRealmName() return "Realm1" end
zone, subzone = "Hillsbrad Foothills", "Tarren Mill"
function GetRealZoneText() return zone end
function GetZoneText() return zone end
function GetSubZoneText() return subzone end
function GetBindLocation() return "Tarren Mill" end
function IsInInstance() return false, "none" end
function GetBuildInfo() return "1.60.1", "71346", "Dec 8 2026", 16001 end
C_Map = { GetBestMapForUnit = function() return 1424 end,
  GetPlayerMapPosition = function() return { GetXY = function() return 0.6014, 0.1862 end } end,
  GetMapInfo = function() return { name = "Hillsbrad Foothills" } end }
function UnitStat(_, i) return 20 + i, 30 + i end
function UnitArmor() return 900, 1100 end
function UnitPowerMax() return 1500 end
function UnitAttackPower() return 200, 20, 0 end

-- skills, as the Forever skill window lists them
skills = { { "Professions", true }, { "Engineering", false, 132, 150, 202 }, { "Mining", false, 119, 150, 186 },
  { "Secondary Skills", true }, { "Cooking", false, 140, 150, 185 }, { "First Aid", false, 85, 150, 129 }, { "Fishing", false, 91, 150, 356 },
  { "Weapon Skills", true }, { "Two-Handed Axes", false, 115, 120, 172 }, { "Defense", false, 115, 120, 95 } }
C_SkillInfo = {}
function C_SkillInfo.GetNumSkillLines() tick("skill") return #skills end
function C_SkillInfo.GetSkillLineInfo(i) tick("skill") local s = skills[i] if s then return { name = s[1], isHeader = s[2], rank = s[3], maxRank = s[4], skillID = s[5] } end end

-- spells
spells = { { "Seal of Righteousness", "Rank 3", 20287 }, { "Judgement", nil, 20271 }, { "Devotion Aura", "Rank 3", 10291, true } }
C_SpellBook = {}
function C_SpellBook.GetNumSpellBookSkillLines() tick("spell") return 1 end
function C_SpellBook.GetSpellBookSkillLineInfo() tick("spell") return { name = "Retribution", isGuild = false, itemIndexOffset = 0, numSpellBookItems = #spells } end
function C_SpellBook.GetSpellBookItemInfo(i) tick("spell") local s = spells[i] if s then return { name = s[1], subName = s[2], spellID = s[3], isPassive = s[4] or false, isOffSpec = false, itemType = 1 } end end

-- gear and the bags you equipped: inventory slots 1 to 19 are gear, 31 to 35 the bag slots
gear = { [1] = { 7915, "Barbaric Iron Helm", 2 }, [16] = { 3201, "Barbarian War Axe", 3 } }
bagItem = {}                                  -- bag number -> { item number, name, rarity } of the bag itself
function GetInventoryItemID(_, i) tick("inventory") local g = gear[i] or bagItem[i - 30] return g and g[1] end
function GetInventoryItemLink(_, i) tick("inventory") local g = gear[i] or bagItem[i - 30] return g and ("|cff1eff00|Hitem:" .. g[1] .. "|h[" .. g[2] .. "]|h|r") end
function GetInventoryItemQuality(_, i) tick("inventory") local g = gear[i] or bagItem[i - 30] return g and g[3] end

-- containers: bags[bag] = { size = n, family = n or nil, [slot] = { item number, count, rarity, name } }
bags = {}
NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4, 5
C_Container = {}
function C_Container.GetContainerNumSlots(b) tick("container.slots") return bags[b] and bags[b].size or 0 end
function C_Container.GetContainerNumFreeSlots(b)
  tick("container.free")
  local t = bags[b] if not t then return 0, 0 end
  local used = 0 for s = 1, t.size do if t[s] then used = used + 1 end end
  return t.size - used, t.family or 0
end
function C_Container.GetContainerItemInfo(b, s)
  tick("container.item")
  if failBags then error("container read failed") end
  local x = bags[b] and bags[b][s]
  if x then return { itemID = x[1], stackCount = x[2], quality = x[3], itemName = x[4], hyperlink = "|cffffffff|Hitem:" .. tostring(x[1]) .. "|h[" .. tostring(x[4]) .. "]|h|r", isBound = false } end
end
function C_Container.GetBagName(b) tick("container.name") if b == 0 then return "Backpack" end local g = bagItem[b] return g and g[2] or (bags[b] and bags[b].name) end
function C_Container.ContainerIDToInventoryID(b) if b >= 1 and b <= 5 then return 30 + b end end
rawset(Enum, "BagIndex", { Accountbanktab = -3, Characterbanktab = -2, Keyring = -1, Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 5,
  CharacterBankTab_1 = 6, CharacterBankTab_2 = 7, CharacterBankTab_3 = 8, AccountBankTab_1 = 15 })
function fill(bag, size, from, n, quality)    -- n slots of a bag filled with one stack each of items from, from+1, ...
  bags[bag] = bags[bag] or { size = size }
  bags[bag].size = size
  for s = 1, n do bags[bag][s] = { from + s - 1, 1, quality or 1, "Item " .. (from + s - 1) } end
end

-- the quest log, and every quest handed in
questLog = {
  { title = "Hillsbrad Foothills", isHeader = true },
  { title = "Battle of Hillsbrad", questID = 527, level = 22, isHeader = false, isHidden = false, suggestedGroup = 0 },
  { title = "Elixir of Pain", questID = 502, level = 24, isHeader = false, isHidden = false, suggestedGroup = 0 },
  { title = "Silverpine Forest", isHeader = true },
  { title = "Arugal Must Die", questID = 1014, level = 27, isHeader = false, isHidden = false, suggestedGroup = 5 },
  { title = "hidden tracker", questID = 99999, level = 1, isHeader = false, isHidden = true },
}
questComplete = { [527] = true }
questObjectives = { [527] = { { text = "Hillsbrad Farmer slain: 10/10", finished = true, numFulfilled = 10, numRequired = 10 } },
  [502] = { { text = "Mudsnout Blossom: 3/8", finished = false, numFulfilled = 3, numRequired = 8 } } }
questsDone = { 364, 363, 365, 376, 404, 5481, 5482, 427, 426, 358 }
C_QuestLog = {}
function C_QuestLog.GetNumQuestLogEntries() tick("quest") return #questLog end
function C_QuestLog.GetInfo(i) tick("quest") return questLog[i] end
function C_QuestLog.IsComplete(id) tick("quest") return questComplete[id] or false end
function C_QuestLog.GetQuestObjectives(id) tick("quest") return questObjectives[id] end
function C_QuestLog.GetAllCompletedQuestIDs() tick("questsDone") if doneFails then return nil end local t = {} for i, v in ipairs(questsDone) do t[i] = v end return t end
function C_QuestLog.GetMaxNumQuestsCanAccept() return 25 end
function C_QuestLog.GetTitleForQuestID(id) for _, q in ipairs(questLog) do if q.questID == id then return q.title end end end

-- reputation, as the reputation window lists it; a folded heading hides its factions
factions = {
  { name = "Horde", isHeader = true, isCollapsed = false },
  { name = "Undercity", factionID = 68, reaction = 5, currentStanding = 4200, currentReactionThreshold = 3000, nextReactionThreshold = 9000, isHeader = false, under = "Horde" },
  { name = "Orgrimmar", factionID = 76, reaction = 5, currentStanding = 3100, currentReactionThreshold = 3000, nextReactionThreshold = 9000, isHeader = false, under = "Horde", isWatched = true },
  { name = "Steamwheedle Cartel", isHeader = true, isCollapsed = false },
  { name = "Booty Bay", factionID = 21, reaction = 4, currentStanding = 500, currentReactionThreshold = 0, nextReactionThreshold = 3000, isHeader = false, under = "Steamwheedle Cartel" },
  { name = "Ratchet", factionID = 470, reaction = 4, currentStanding = 1250, currentReactionThreshold = 0, nextReactionThreshold = 3000, isHeader = false, under = "Steamwheedle Cartel" },
}
C_Reputation = {}
local function shownFactions()
  local out, folded = {}, {}
  for _, f in ipairs(factions) do
    if f.isHeader then folded[f.name] = f.isCollapsed out[#out + 1] = f
    elseif not folded[f.under] then out[#out + 1] = f end
  end
  return out
end
function C_Reputation.GetNumFactions() tick("reputation") return #shownFactions() end
function C_Reputation.GetFactionDataByIndex(i) tick("reputation") return shownFactions()[i] end
function C_Reputation.ExpandFactionHeader() tick("reputation.changed") end
function C_Reputation.ExpandAllFactionHeaders() tick("reputation.changed") end
function C_Reputation.CollapseFactionHeader() tick("reputation.changed") end

-- the auction house: what the game's own window has in hand after your searches; the query calls only count
C_AuctionHouse = {}
browse, commodity, itemRows, owned = {}, {}, {}, {}
function C_AuctionHouse.GetBrowseResults() tick("ah.read") return browse end
function C_AuctionHouse.GetNumCommoditySearchResults(id) tick("ah.read") return commodity[id] and #commodity[id] or 0 end
function C_AuctionHouse.GetCommoditySearchResultInfo(id, i) tick("ah.read") return commodity[id] and commodity[id][i] end
function C_AuctionHouse.GetCommoditySearchResultsQuantity(id) tick("ah.read") local n = 0 for _, r in ipairs(commodity[id] or {}) do n = n + r.quantity end return n end
function C_AuctionHouse.GetNumItemSearchResults(k) tick("ah.read") return itemRows[k.itemID] and #itemRows[k.itemID] or 0 end
function C_AuctionHouse.GetItemSearchResultInfo(k, i) tick("ah.read") return itemRows[k.itemID] and itemRows[k.itemID][i] end
function C_AuctionHouse.GetNumOwnedAuctions() tick("ah.read") return #owned end
function C_AuctionHouse.GetOwnedAuctionInfo(i) tick("ah.read") return owned[i] end
for _, name in ipairs({ "SendBrowseQuery", "SendSearchQuery", "SendSellSearchQuery", "QueryOwnedAuctions", "QueryBids", "ReplicateItems", "SearchForFavorites",
  "PostItem", "PostCommodity", "PlaceBid", "CancelAuction", "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase", "RequestMoreBrowseResults" }) do
  C_AuctionHouse[name] = function() tick("ah.sent") end
end
itemNames = { [2447] = "Peacebloom", [765] = "Silverleaf", [2589] = "Linen Cloth", [4306] = "Silk Cloth" }
C_Item = { GetItemNameByID = function(id) tick("item.name") return itemNames[id] end }

-- the mailbox: inbox[i] = { sender, subject, money, daysLeft, invoice = { kind, item, player, bid, buyout, deposit, cut, count } }
inbox = {}
function GetInboxNumItems() tick("mail") return #inbox, #inbox end
function GetInboxHeaderInfo(i) tick("mail") local m = inbox[i] if m then return nil, nil, m.sender, m.subject, m.money or 0, 0, m.daysLeft or 29.5 end end
function GetInboxInvoiceInfo(i) tick("mail") local v = inbox[i] and inbox[i].invoice if v then return v[1], v[2], v[3], v[4], v[5], v[6], v[7], 0, 0, 0, v[8] end end
for _, name in ipairs({ "TakeInboxMoney", "TakeInboxItem", "DeleteInboxItem", "SendMail", "AutoLootMailItem", "ReturnInboxItem" }) do _G[name] = function() tick("mail.changed") end end

-- a profession window
craftWindow = { name = "Engineering", linked = false, recipes = { { 3918, "Rough Blasting Powder", 3 }, { 3922, "Handful of Copper Bolts", 3 }, { 3941, "Small Bronze Bomb", 1 }, { 3950, "Big Bronze Bomb", 0 }, { 12584, "Gold Power Core", 0, false } } }
C_TradeSkillUI = {}
function C_TradeSkillUI.GetBaseProfessionInfo() tick("craft") return { professionName = craftWindow.name, skillLevel = 132, maxSkillLevel = 150 } end
function C_TradeSkillUI.GetAllRecipeIDs() tick("craft") local t = {} for i, r in ipairs(craftWindow.recipes) do t[i] = r[1] end return t end
function C_TradeSkillUI.GetRecipeInfo(id) tick("craft") for _, r in ipairs(craftWindow.recipes) do if r[1] == id then return { recipeID = id, name = r[2], relativeDifficulty = r[3], learned = r[4] ~= false } end end end
function C_TradeSkillUI.IsTradeSkillLinked() return craftWindow.linked end
function C_TradeSkillUI.IsNPCCrafting() return false end

-- /played: the request is counted; the chat frame prints a line for every answer it hears
playedAsked, chatLines = 0, 0
function RequestTimePlayed() playedAsked = playedAsked + 1 end
NUM_CHAT_WINDOWS = 2
ChatFrame1 = CreateFrame("ScrollingMessageFrame", "ChatFrame1")
ChatFrame1.IsEventRegistered = function(self, e) return self.ev[e] == true end
ChatFrame1:RegisterEvent("TIME_PLAYED_MSG")
ChatFrame1:SetScript("OnEvent", function(_, e) if e == "TIME_PLAYED_MSG" then chatLines = chatLines + 2 end end)

-- the guide's own saved table, as BonhommeGuide keeps it
_G.BonhommeGuideDB = { schema = 1, characters = { Enthalpic = { class = "PALADIN", step = 31, of = 96, head = "Levels 24 to 26: Hillsbrad", zone = "Hillsbrad Foothills",
  done = { [1] = true, [2] = true, [5] = true }, guideVersion = "11", addon = "0.15.0", updated = "2026-12-13 15:40:00" } } }

-- writes a table the way the game writes a saved-variables file
local function q(s) return '"' .. s:gsub('[\\"]', "\\%%0"):gsub("\n", "\\n") .. '"' end
local function write(v, depth, out)
  local pad = string.rep("\t", depth)
  if type(v) == "table" then
    out[#out + 1] = "{\n"
    local n = #v
    for i = 1, n do out[#out + 1] = pad .. "\t" write(v[i], depth + 1, out) out[#out + 1] = ", -- [" .. i .. "]\n" end
    local keys = {}
    for k in pairs(v) do if not (type(k) == "number" and k >= 1 and k <= n and math.floor(k) == k) then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
      out[#out + 1] = pad .. "\t[" .. (type(k) == "number" and tostring(k) or q(k)) .. "] = "
      write(v[k], depth + 1, out)
      out[#out + 1] = ",\n"
    end
    out[#out + 1] = pad .. "}"
  elseif type(v) == "string" then out[#out + 1] = q(v)
  else out[#out + 1] = tostring(v) end
end
function dump(name) local out = { "\n" .. name .. " = " } write(_G[name], 0, out) out[#out + 1] = "\n" return table.concat(out) end
''' % EPOCH


def lua_literal(text):
    """A Lua long string holding text exactly."""
    for n in range(1, 9):
        eq = '=' * n
        if (']%s]' % eq) not in text:
            return '[%s[\n%s]%s]' % (eq, text, eq)
    raise ValueError('no long-string level free')


class StateWorld:
    """BonhommeHUD loaded like the client loads one addon (same name and namespace table for every file of the .toc),
    in the state-record mock. saved: text of a saved-variables file from an earlier session, loaded first."""

    def __init__(self, setup='', load=TOC, saved='', login=True, wait=12):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute(GAME)
        if saved:
            self.lua.execute(saved)
        if setup:
            self.lua.execute(setup)
        self.globals_before = self.globals()
        self.lua.execute('NS = {}')
        self.created_before = {}
        for name in load:
            self.created_before[name] = (self.ev('#frames'), self.ev('#created'))
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        self.created_after = (self.ev('#frames'), self.ev('#created'))
        if login:
            self.login(wait)

    def login(self, wait=12):
        self.fire('ADDON_LOADED', 'BonhommeHUD')
        self.fire('PLAYER_LOGIN')
        self.fire('PLAYER_ENTERING_WORLD')
        if wait:
            self.advance(wait)

    def globals(self):
        return set(self.lua.eval('(function() local t = {} for k in pairs(_G) do t[#t + 1] = tostring(k) end return table.concat(t, "\\n") end)()').split('\n'))

    def fire(self, event, *args): self.lua.globals().fire(event, *args)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, text): self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(text)
    def said(self, text): return bool(self.lua.globals().said(text))
    def clear(self): self.lua.execute('printed = {}')
    def calls(self, prefix=''): return int(self.ev('total(%r)' % prefix))
    def reset(self): self.lua.execute('for k in pairs(calls) do calls[k] = nil end')
    def dump(self, name='BonhommeHUDState'): return self.ev('dump(%r)' % name)

    def char(self, expr='', who='Bonhomme Enthalpic'):
        return self.ev('BonhommeHUDState.characters["%s"]%s' % (who, expr))

    def money(self, delta):
        """Gold changes by delta copper and the game says so."""
        self.run('money = money + (%d)' % delta)
        self.fire('PLAYER_MONEY')
