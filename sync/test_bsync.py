"""Mock-game test of BonhommeSync under Lua 5.1, then the saved table through the JSON exporter. No game needed.

usage: python3 test_bsync.py [--keep DIR]
The addon and the exporter are the ones beside this file. The sample files go to a temporary folder, or to DIR with --keep.
The stricter tests (timer queue, secret values, bank, exporter failures) are in tests/test_bsync_audit.py.
"""
import json, os, re, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
ADDON_DIR = next(p for p in (os.path.join(HERE, 'BonhommeSync'), os.path.join(HERE, '..', 'addons', 'BonhommeSync')) if os.path.isdir(p))
ADDON = os.path.join(ADDON_DIR, 'BonhommeSync.lua')
EXPORTER = os.path.join(HERE, 'bsync_export.py')
SCRATCH = sys.argv[sys.argv.index('--keep') + 1] if '--keep' in sys.argv else tempfile.mkdtemp(prefix='bsync-test-')
os.makedirs(SCRATCH, exist_ok=True)
TOC_VERSION = re.search(r'^## Version: (\S+)', open(os.path.join(ADDON_DIR, 'BonhommeSync.toc'), encoding='utf-8').read(), re.M).group(1)
from lupa import lua51
from lupa.lua51 import LuaRuntime

SRC = open(ADDON, encoding='utf-8').read()
lua = LuaRuntime(unpack_returned_tuples=True)

COMMON = r'''
clock = 1000
function GetTime() return clock end
function time() return 1795500000 + math.floor(clock) end
function date(fmt) return string.format("2026-11-23T03:%02d:%02dZ", math.floor(clock / 60) % 60, clock % 60) end
printed = {}
function print(s) printed[#printed + 1] = tostring(s) end
frames = {}
function CreateFrame()
  local f = { ev = {} }
  function f:RegisterEvent(e) self.ev[e] = true end
  function f:SetScript(_, fn) self.fn = fn end
  frames[#frames + 1] = f
  return f
end
C_Timer = { After = function(_, f) f() end }
SlashCmdList = {}
combat = false
function InCombatLockdown() return combat end
requested = 0
function RequestTimePlayed() requested = requested + 1 end
function GetBuildInfo() return "1.60.1", "70938", "Nov 10 2026", 16001 end
function link(id, name) return "|cffffffff|Hitem:" .. id .. "::::::::12:::::|h[" .. name .. "]|h|r" end
function who_api()
  function UnitName() return "Firstname", who.name end   -- Forever: first name and surname; LP's three share the first
  function UnitClass() return who.class, who.classFile, 5 end
  function UnitRace() return who.race, "x" end
  function UnitFactionGroup() return "Horde", "Horde" end
  function UnitLevel() return who.level end
  function UnitXP() return who.xp end
  function UnitXPMax() return who.xpMax end
  function GetXPExhaustion() return who.rested end
  function IsResting() return true end
  function GetMoney() return who.money end
  function UnitHealthMax() return 540 end
  function UnitPowerMax() return 820 end
  function UnitStat(_, i) local v = ({ 20, 22, 30, 45, 48 })[i]; if not v then error("bad stat") end return v, v + 2, 2, 0 end
  function UnitArmor() return 100, 180, 180, 80, 0 end
  function GetSpellBonusDamage(i) return 10 + i end
  function GetSpellBonusHealing() return 15 end
  function GetCritChance() return 3.456 end
  function GetSpellCritChance() return 4.2 end
  function UnitAttackPower() return 30, 2, 0 end
  function GetManaRegen() return 2.512, 0.3 end
  function GetDodgeChance() return 3.1 end
  function GetParryChance() return 0 end
  function GetBlockChance() return 0 end
  function GetRealZoneText() return who.zone end
  function GetSubZoneText() return who.sub end
  function GetBindLocation() return "Orgrimmar" end
  function IsInInstance() return false, "none" end
  equip = { [1] = { 1001, "Cloth Cap", 1 }, [16] = { 2001, "Lesser Magic Wand", 2 } }
  function GetInventoryItemID(_, i) return equip[i] and equip[i][1] end
  function GetInventoryItemLink(_, i) return equip[i] and link(equip[i][1], equip[i][2]) end
  function GetInventoryItemQuality(_, i) return equip[i] and equip[i][3] end
  C_Map = { GetBestMapForUnit = function() return 1413 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.5199, 0.2989 end } end,
    GetMapInfo = function() return { name = "The Barrens" } end }
end
MAINLINE_ONLY = { "GetProfessions", "GetProfessionInfo", "C_Container", "C_SpellBook", "C_QuestLog", "C_ClassTalents", "C_Traits", "C_Spell", "Enum", "UnitHonor", "NUM_BAG_SLOTS", "issecretvalue" }
CLASSIC_ONLY = { "GetNumSkillLines", "GetSkillLineInfo", "GetContainerNumSlots", "GetContainerNumFreeSlots", "GetContainerItemInfo", "GetNumSpellTabs", "GetSpellTabInfo", "GetSpellBookItemName",
  "GetNumTalentTabs", "GetNumTalents", "GetTalentInfo", "GetNumQuestLogEntries", "GetQuestLogTitle", "UnitCharacterPoints", "UnitPVPRank", "GetPVPRankInfo" }
function wipe_api() for _, n in ipairs(MAINLINE_ONLY) do _G[n] = nil end for _, n in ipairs(CLASSIC_ONLY) do _G[n] = nil end end
'''

MAINLINE = r'''
wipe_api(); who_api()
function GetProfessions() return 1, 2, nil, nil, 5 end
function GetProfessionInfo(i) local p = ({ [1] = { "Herbalism", 70, 150 }, [2] = { "Alchemy", 70, 150 }, [5] = { "Cooking", 12, 75 } })[i]; return p[1], 134939, p[2], p[3] end
NUM_BAG_SLOTS = 4
bagdata = { [0] = { size = 16, free = 3, { 2589, 20, 1, "Linen Cloth" }, { 2589, 7, 1, "Linen Cloth" }, { 2447, 12, 1, "Peacebloom" }, { 765, 5, 1, "Silverleaf" } },
            [1] = { size = 6, free = 1, { 118, 3, 1, "Minor Healing Potion" }, { 2450, 9, 1, "Briarthorn" } } }
bankdata = { [6] = { size = 28, free = 27, { 2840, 14, 1, "Copper Bar" } }, [12] = { size = 28, free = 27, { 9999, 1, 1, "Account Thing" } } }
bankOpen = false
local function bag(b) return bagdata[b] or (bankOpen and bankdata[b]) or nil end
C_Container = {
  GetContainerNumSlots = function(b) local d = bag(b); return d and d.size or 0 end,
  GetContainerNumFreeSlots = function(b) local d = bag(b); return d and d.free or 0 end,
  GetContainerItemInfo = function(b, s) local d = bag(b); local it = d and d[s]; if not it then return nil end
    return { itemID = it[1], stackCount = it[2], quality = it[3], hyperlink = link(it[1], it[4]) } end }
Enum = { SpellBookSpellBank = { Player = 0, Pet = 1 }, SpellBookItemType = { Spell = 1, FutureSpell = 2 }, BagIndex = { Backpack = 0, Bag_1 = 1, ReagentBag = 5, CharacterBankTab_1 = 6, CharacterBankTab_2 = 7, AccountBankTab_1 = 12 } }
C_SpellBook = { GetNumSpellBookSkillLines = function() return 2 end,
  GetSpellBookSkillLineInfo = function(i) return ({ { name = "General", itemIndexOffset = 0, numSpellBookItems = 2 }, { name = "Priest", itemIndexOffset = 2, numSpellBookItems = 4 } })[i] end,
  GetSpellBookItemInfo = function(i) return ({ { name = "Attack", subName = "", spellID = 6603 }, { name = "Find Herbs", subName = "", spellID = 2383 }, { name = "Shadow Word: Pain", subName = "Rank 2", spellID = 594 },
    { name = "Power Word: Shield", subName = "Rank 2", spellID = 592 }, { name = "Spirit Tap", subName = "Passive", spellID = 15270, isPassive = true }, { name = "Mind Blast", subName = "Rank 3", spellID = 8104, itemType = 2 } })[i] end }
C_QuestLog = { GetNumQuestLogEntries = function() return 3 end,
  GetInfo = function(i) return ({ { title = "The Barrens", isHeader = true }, { title = "Plainstrider Menace", questID = 844, level = 12 }, { title = "Raptor \"Thieves\"", questID = 869, level = 13 } })[i] end,
  IsComplete = function(id) return id == 869 end }
C_ClassTalents = { GetActiveConfigID = function() return 77 end }
C_Traits = { GetConfigInfo = function() return { treeIDs = { 1 } } end, GetTreeNodes = function() return { 11, 12, 13 } end,
  GetNodeInfo = function(_, n) return ({ [11] = { ranksPurchased = 2, maxRanks = 2, entryIDs = { 111 } }, [12] = { ranksPurchased = 0, maxRanks = 5, entryIDs = { 112 } }, [13] = { ranksPurchased = 1, maxRanks = 5, activeEntry = { entryID = 113 } } })[n] end,
  GetEntryInfo = function(_, e) return { definitionID = e + 1000 } end, GetDefinitionInfo = function(d) return { spellID = d + 10000 } end }
C_Spell = { GetSpellName = function(id) return ({ [11111] = "Wand Specialization", [11113] = "Spirit Tap" })[id] end }
function UnitHonor() return 120 end
'''

CLASSIC = r'''
wipe_api(); who_api()
function GetNumSkillLines() return 6 end
function GetSkillLineInfo(i) local t = { { "Class Skills", 1 }, { "Retribution", nil, 1, 1 }, { "Professions", 1 }, { "Mining", nil, 110, 150 }, { "Engineering", nil, 105, 150 }, { "Weapon Skills", 1 } }
  local r = t[i]; return r[1], r[2], true, r[3], 0, 0, r[4] end
cbags = { [0] = { size = 16, free = 14, { 2840, 20, 1, "Copper Bar" }, { 3576, 4, 1, "Tin Bar" } } }
function GetContainerNumSlots(b) return cbags[b] and cbags[b].size or 0 end
function GetContainerNumFreeSlots(b) return cbags[b] and cbags[b].free or 0 end
function GetContainerItemInfo(b, s) local it = cbags[b] and cbags[b][s]; if not it then return nil end return "tex", it[2], false, it[3], false, false, link(it[1], it[4]), false, false, it[1] end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "Paladin", "icon", 0, 2 end
function GetSpellBookItemName(i) return ({ "Redemption", "Seal of Command" })[i], ({ "", "Rank 1" })[i] end
function GetNumTalentTabs() return 3 end
function GetNumTalents() return 2 end
function GetTalentInfo(tab, i) if tab == 3 then return ({ "Benediction", "Improved Blessing of Might" })[i], "icon", 1, i, ({ 5, 3 })[i], 5 end return "Unused " .. tab .. i, "icon", 1, i, 0, 5 end
function GetNumQuestLogEntries() return 2 end
function GetQuestLogTitle(i) if i == 1 then return "Hillsbrad", 0, nil, true end return "Battle of Hillsbrad", 22, nil, false, false, 1, 0, 527 end
function UnitCharacterPoints() return 3 end
function UnitPVPRank() return 5 end
function GetPVPRankInfo() return "Scout", 1 end
'''

HOSTILE = r'''
wipe_api(); who_api()
local secret = { __secret = true }
issecretvalue = function(v) return type(v) == "table" and rawget(v, "__secret") == true end
local function boom() error("boom") end
local function sec() return secret, secret, secret end
UnitLevel, UnitXP, UnitXPMax, GetXPExhaustion, GetMoney, UnitHealthMax, UnitPowerMax = sec, sec, sec, sec, sec, sec, sec
UnitClass, UnitRace, UnitStat, UnitArmor, GetSpellBonusDamage, GetCritChance, GetManaRegen, UnitAttackPower = boom, boom, sec, sec, sec, sec, sec, sec
GetRealZoneText, GetSubZoneText, GetBindLocation, IsInInstance = sec, boom, sec, boom
C_Map = { GetBestMapForUnit = sec, GetPlayerMapPosition = boom }
C_Container = { GetContainerNumSlots = sec, GetContainerNumFreeSlots = boom, GetContainerItemInfo = boom }
C_SpellBook = { GetNumSpellBookSkillLines = function() return 2 end, GetSpellBookSkillLineInfo = function() return { name = secret, itemIndexOffset = 0, numSpellBookItems = 2 } end, GetSpellBookItemInfo = function() return { name = secret } end }
C_QuestLog = { GetNumQuestLogEntries = function() return "x" end, GetInfo = boom }
GetProfessions = function() return 1, secret end
GetProfessionInfo = boom
GetInventoryItemID, GetInventoryItemLink = sec, boom
Enum = "not a table"
C_Timer = { After = function(_, f) f() end }
'''

SER = r'''
function serialize(name, t)
  local out = {}
  local function val(v)
    local tv = type(v)
    if tv == "table" then
      out[#out + 1] = "{\n"
      local n = #v
      for i = 1, n do val(v[i]) out[#out + 1] = ", -- [" .. i .. "]\n" end
      for k, x in pairs(v) do
        if not (type(k) == "number" and k >= 1 and k <= n and math.floor(k) == k) then
          out[#out + 1] = (type(k) == "number" and ("[" .. k .. "]") or string.format("[%q]", k)) .. " = "
          val(x) out[#out + 1] = ",\n"
        end
      end
      out[#out + 1] = "}"
    elseif tv == "string" then out[#out + 1] = string.format("%q", v)
    else out[#out + 1] = tostring(v) end
  end
  out[#out + 1] = "\n" .. name .. " = "
  val(t)
  out[#out + 1] = "\n"
  return table.concat(out)
end
'''

lua.execute(COMMON)
lua.execute(SER)
load = lua.eval('function(src) local before = {} for k in pairs(_G) do before[k] = true end local f = assert(loadstring(src)); f("BonhommeSync"); local new = {} for k in pairs(_G) do if not before[k] then new[#new + 1] = k end end table.sort(new) return table.concat(new, ",") end')
fire = lua.eval('function(e, a, b) local f = frames[#frames]; local good, err = pcall(f.fn, f, e, a, b); return good, tostring(err) end')
G = lua.globals()
ev = lua.eval
res = []
def check(name, got, want):
    res.append((name, got, want, got == want))

# ---- 1. priest, mainline-family calls: login
lua.execute('who = { name = "Entropic", class = "Priest", classFile = "PRIEST", race = "Undead", level = 12, xp = 3131, xpMax = 10100, rested = 4200, money = 123456, zone = "The Barrens", sub = "The Crossroads" }')
lua.execute(MAINLINE)
check('globals created by loading the file', load(SRC), 'SLASH_BONHOMMESYNC1')
ok = [fire('ADDON_LOADED', 'SomethingElse')[0], fire('ADDON_LOADED', 'BonhommeSync')[0], fire('PLAYER_LOGIN')[0], fire('PLAYER_ENTERING_WORLD')[0], fire('TIME_PLAYED_MSG', 36900, 1200)[0]]
check('login events run without error', ok, [True] * 5)
E = 'BonhommeSyncDB.characters["Firstname Entropic"]'
check('level and fraction', [ev(E + '.level'), ev(E + '.levelFrac')], [12, 12.31])
check('xp, rested, gold', [ev(E + '.xp'), ev(E + '.xpMax'), ev(E + '.rested'), ev(E + '.money')], [3131, 10100, 4200, 123456])
check('class, race, faction, resting', [ev(E + '.class'), ev(E + '.classFile'), ev(E + '.race'), ev(E + '.faction'), ev(E + '.resting')], ['Priest', 'PRIEST', 'Undead', 'Horde', True])
check('place', [ev(E + '.location.zone'), ev(E + '.location.subzone'), ev(E + '.location.mapID'), ev(E + '.location.x'), ev(E + '.location.y'), ev(E + '.location.bind'), ev(E + '.location.instance')], ['The Barrens', 'The Crossroads', 1413, 52.0, 29.9, 'Orgrimmar', None])
check('stats', [ev(E + '.stats.intellect'), ev(E + '.stats.spirit'), ev(E + '.stats.armor'), ev(E + '.stats.spellPower.shadow'), ev(E + '.stats.crit'), ev(E + '.stats.manaRegen'), ev(E + '.stats.attackPower'), ev(E + '.stats.healthMax')], [47, 50, 180, 16, 3.46, 2.51, 32, 540])
check('skills, mainline calls', [ev(E + '.skillsFrom'), ev('#' + E + '.skills'), ev(E + '.skills[1].name'), ev(E + '.skills[1].rank'), ev(E + '.skills[1].max'), ev(E + '.skills[1].group'), ev(E + '.skills[3].name'), ev(E + '.skills[3].group')], ['GetProfessionInfo', 3, 'Herbalism', 70, 150, 'primary', 'Cooking', 'secondary'])
check('spells', [ev(E + '.spellsFrom'), ev('#' + E + '.spells'), ev(E + '.spells[3].name'), ev(E + '.spells[3].rank'), ev(E + '.spells[1].rank'), ev(E + '.spells[5].passive'), ev(E + '.spells[3].tab')], ['C_SpellBook', 5, 'Shadow Word: Pain', 'Rank 2', None, True, 'Priest'])
check('talents, trait trees', [ev(E + '.talentsFrom'), ev('#' + E + '.talents'), ev(E + '.talents[1].name'), ev(E + '.talents[1].rank'), ev(E + '.talents[2].name'), ev(E + '.talents[2].rank')], ['C_Traits', 2, 'Wand Specialization', 2, 'Spirit Tap', 1])
check('gear', [ev('#' + E + '.equipment'), ev(E + '.equipment[1].slot'), ev(E + '.equipment[1].name'), ev(E + '.equipment[2].slot'), ev(E + '.equipment[2].quality')], [2, 'head', 'Cloth Cap', 'mainhand', 2])
names = [ev(E + '.bags.items[%d].name' % i) for i in range(1, 6)]
check('bags sorted, stacks merged', [names, ev(E + '.bags.items[2].count'), ev('#' + E + '.bags.items'), ev(E + '.bags.slots.total'), ev(E + '.bags.slots.free')], [['Briarthorn', 'Linen Cloth', 'Minor Healing Potion', 'Peacebloom', 'Silverleaf'], 27, 5, 22, 4])
check('quests', [ev('#' + E + '.quests'), ev(E + '.quests[1].title'), ev(E + '.quests[1].complete'), ev(E + '.quests[2].complete'), ev(E + '.quests[2].id')], [2, 'Plainstrider Menace', None, True, 869])
check('/played read once at login', [ev('requested'), ev(E + '.played.total'), ev(E + '.played.level')], [1, 36900, 1200])
check('session opened', [ev('#' + E + '.sessions'), ev(E + '.sessions[1].levelIn'), ev(E + '.sessions[1].zoneIn'), ev(E + '.sessions[1].playedIn'), ev(E + '.sessions[1].moneyIn')], [1, 12.31, 'The Barrens', 36900, 123456])
check('client and probe', [ev('BonhommeSyncDB.client.build'), ev('BonhommeSyncDB.client.toc'), ev('BonhommeSyncDB.probe.groups.C_ClassTalents[1]'), ev('BonhommeSyncDB.schema'), ev('BonhommeSyncDB.addon')], ['70938', 16001, 'GetActiveConfigID', 1, TOC_VERSION])
check('no read errors, no handler error', [ev(E + '.errors'), ev('BonhommeSyncDB.lastError'), ev(E + '.reason')], [None, None, 'move'])

# ---- 2. level-up during a fight: history at once, the full scan after the fight
lua.execute('clock = clock + 3600; combat = true; who.level = 13; who.xp = 50; who.xpMax = 11400')
full_before = ev(E + '.fullAt')
r = fire('PLAYER_LEVEL_UP', 13)
check('level history', [r[0], ev('#' + E + '.levels'), ev(E + '.levels[1].level'), ev(E + '.levels[1].played')], [True, 1, 13, 40500])
check('full scan held back in combat', [ev(E + '.fullAt') == full_before, ev(E + '.level'), ev(E + '.reason')], [True, 13, 'levelup'])
lua.execute('clock = clock + 60; combat = false; equip[5] = { 3001, "Robe of the Test", 2 }')
r = fire('PLAYER_REGEN_ENABLED')
check('full scan after the fight', [r[0], ev(E + '.fullAt') != full_before, ev('#' + E + '.equipment'), ev(E + '.reason'), ev(E + '.played.level')], [True, True, 3, 'after combat', 60])

# ---- 2b. parts refresh while playing
lua.execute('bagdata[1][3] = { 2589, 3, 1, "Linen Cloth" }; who.money = 124000')
r = [fire('BAG_UPDATE_DELAYED')[0], fire('PLAYER_MONEY')[0], fire('SPELLS_CHANGED')[0], fire('QUEST_LOG_UPDATE')[0], fire('SKILL_LINES_CHANGED')[0], fire('PLAYER_EQUIPMENT_CHANGED')[0], fire('PLAYER_XP_UPDATE')[0]]
check('bags and gold refresh after a change', [r, ev(E + '.bags.items[2].count'), ev(E + '.money'), ev(E + '.reason')], [[True] * 7, 30, 124000, 'after combat'])
lua.execute('combat = true; bagdata[1][4] = { 2589, 1, 1, "Linen Cloth" }')
fire('BAG_UPDATE_DELAYED')
held = ev(E + '.bags.items[2].count')
lua.execute('combat = false')
fire('PLAYER_REGEN_ENABLED')
check('no bag scan in combat, caught up after', [held, ev(E + '.bags.items[2].count')], [30, 31])

# ---- 3. zone change, bank, /bsync
lua.execute('who.zone = "Stonetalon Mountains"; who.sub = "Sun Rock Retreat"')
fire('ZONE_CHANGED_NEW_AREA')
check('zone change', [ev(E + '.location.zone'), ev(E + '.reason')], ['Stonetalon Mountains', 'move'])
lua.execute('bankOpen = true')
fire('BANKFRAME_OPENED')
check('bank, own tabs only', [ev('#' + E + '.bank.items'), ev(E + '.bank.items[1].name'), ev(E + '.bank.items[1].count'), ev(E + '.bank.slots.total')], [1, 'Copper Bar', 14, 28])
lua.execute('bankOpen = false; printed = {}; SlashCmdList["BONHOMMESYNC"]("")')
check('/bsync says what it saved', ['Entropic saved: level 13' in ev('printed[1]'), ev('#printed'), ev(E + '.reason')], [True, 1, 'manual'])

# ---- 4. logout
lua.execute('clock = clock + 1740; who.money = 130000')
r = fire('PLAYER_LOGOUT')
check('logout', [r[0], ev(E + '.reason'), ev(E + '.sessions[1].levelOut'), ev(E + '.sessions[1].zoneOut'), ev(E + '.sessions[1].moneyOut'), ev(E + '.sessions[1].playedOut'), ev(E + '.played.total')], [True, 'logout', 13.0, 'Stonetalon Mountains', 130000, 42300, 42300])

# ---- 5. the paladin, classic-family calls, a new game session on the same saved table
lua.execute('who = { name = "Enthalpic", class = "Paladin", classFile = "PALADIN", race = "Undead", level = 20, xp = 0, xpMax = 23200, rested = 6960, money = 55000, zone = "Orgrimmar", sub = "Valley of Honor" }')
lua.execute(CLASSIC)
load(SRC)
ok = [fire('ADDON_LOADED', 'BonhommeSync')[0], fire('PLAYER_LOGIN')[0], fire('TIME_PLAYED_MSG', 147600, 300)[0], fire('PLAYER_LOGOUT')[0]]
A = 'BonhommeSyncDB.characters["Firstname Enthalpic"]'
check('second character, classic calls: events', ok, [True] * 4)
check('both characters kept', [ev(E + '.level'), ev(A + '.level'), ev(A + '.reason')], [13, 20, 'logout'])
check('skills, classic calls', [ev(A + '.skillsFrom'), ev('#' + A + '.skills'), ev(A + '.skills[2].name'), ev(A + '.skills[2].rank'), ev(A + '.skills[2].max'), ev(A + '.skills[2].group'), ev(A + '.skills[3].name'), ev(A + '.skills[1].group')], ['GetSkillLineInfo', 3, 'Mining', 110, 150, 'Professions', 'Engineering', 'Class Skills'])
check('spells, classic calls', [ev(A + '.spellsFrom'), ev(A + '.spells[1].name'), ev(A + '.spells[2].rank')], ['GetSpellBookItemName', 'Redemption', 'Rank 1'])
check('talents, classic calls', [ev(A + '.talentsFrom'), ev('#' + A + '.talents'), ev(A + '.talents[1].name'), ev(A + '.talentPoints.spent[3]'), ev(A + '.talentPoints.spent[1]'), ev(A + '.talentPoints.unspent')], ['GetTalentInfo', 2, 'Benediction', 8, 0, 3])
check('bags, classic calls', [ev('#' + A + '.bags.items'), ev(A + '.bags.items[1].name'), ev(A + '.bags.items[1].count'), ev(A + '.bags.items[2].name'), ev(A + '.bags.slots.free')], [2, 'Copper Bar', 20, 'Tin Bar', 14])
check('quests and rank, classic calls', [ev('#' + A + '.quests'), ev(A + '.quests[1].title'), ev(A + '.quests[1].complete'), ev(A + '.pvp.rankName'), ev(A + '.pvp.rank')], [1, 'Battle of Hillsbrad', True, 'Scout', 1])
check('session with /played', [ev(A + '.sessions[1].playedIn'), ev(A + '.sessions[1].playedOut'), ev(A + '.rested')], [147600, 147600, 6960])

# ---- 6. a client where calls fail or return secret values
lua.execute('who = { name = "Energetic", class = "Shaman", classFile = "SHAMAN", race = "Tauren", level = 10, xp = 0, xpMax = 7600, rested = 7600, money = 1, zone = "Mulgore", sub = "" }')
lua.execute(HOSTILE)
load(SRC)
ok = [fire(e, a, b)[0] for e, a, b in (('ADDON_LOADED', 'BonhommeSync', None), ('PLAYER_LOGIN', None, None), ('PLAYER_ENTERING_WORLD', None, None), ('TIME_PLAYED_MSG', {'x': 1}, None), ('PLAYER_LEVEL_UP', 11, None), ('BANKFRAME_OPENED', None, None), ('ZONE_CHANGED_NEW_AREA', None, None), ('PLAYER_LOGOUT', None, None))]
N = 'BonhommeSyncDB.characters["Firstname Energetic"]'
lua.execute('printed = {}; SlashCmdList["BONHOMMESYNC"]("")')
check('failing and secret calls: no error escapes', [ok, ev('BonhommeSyncDB.lastError')], [[True] * 8, None])
check('failing and secret calls: gaps, not garbage', [ev(N + '.name'), ev(N + '.level'), ev(N + '.money'), ev(N + '.location.zone'), ev('#' + N + '.skills'), ev('#' + N + '.spells'), ev('#' + N + '.bags.items'), ev(N + '.reason'), ev('#printed') >= 1], ['Firstname Energetic', None, None, None, 0, 0, 0, 'manual', True])
check('earlier characters untouched', [ev(E + '.level'), ev(A + '.level'), ev('#' + E + '.bags.items')], [13, 20, 5])
lua.execute('function UnitName() error("boom") end')
n_before = ev('(function() local n = 0 for _ in pairs(BonhommeSyncDB.characters) do n = n + 1 end return n end)()')
load(SRC)
ok = [fire(e, a, None)[0] for e, a in (('ADDON_LOADED', 'BonhommeSync'), ('PLAYER_LOGIN', None), ('PLAYER_LOGOUT', None))]
check('no name available: nothing saved, no error', [ok, ev('(function() local n = 0 for _ in pairs(BonhommeSyncDB.characters) do n = n + 1 end return n end)()') == n_before], [[True] * 3, True])

# ---- 7. the saved table as the game writes it, through the exporter
text = lua.eval('serialize("BonhommeSyncDB", BonhommeSyncDB)')
open(os.path.join(SCRATCH, 'sample_BonhommeSync.lua'), 'w', encoding='utf-8', newline='').write(text.replace('\n', '\r\n'))
out = subprocess.run([sys.executable, EXPORTER, os.path.join(SCRATCH, 'sample_BonhommeSync.lua'), os.path.join(SCRATCH, 'sample_state.json'), os.path.join(SCRATCH, 'sample_probe.json')], capture_output=True, text=True)
state = json.load(open(os.path.join(SCRATCH, 'sample_state.json'), encoding='utf-8'))

def to_py(v):
    if lua51.lua_type(v) != 'table':
        return v
    d = {k: to_py(x) for k, x in v.items()}
    if d and all(isinstance(k, int) for k in d) and sorted(d) == list(range(1, len(d) + 1)):
        return [d[k] for k in range(1, len(d) + 1)]
    return {str(k): x for k, x in d.items()}

def norm(v):
    if isinstance(v, float):
        return round(v, 6)
    if isinstance(v, dict):
        return {k: norm(x) for k, x in sorted(v.items()) if not (isinstance(x, (dict, list)) and not x)}
    if isinstance(v, list):
        return [norm(x) for x in v]
    return v

direct = to_py(G.BonhommeSyncDB)
direct.pop('probe', None)
got = {k: v for k, v in state.items() if k not in ('exported_at', 'source')}
check('exporter runs', [out.returncode, out.stderr], [0, ''])
check('JSON equals the saved table (empty tables aside)', norm(got) == norm(direct), True)
check('an empty list in the saved table is a JSON list', state['characters']['Firstname Energetic']['spells'], [])
check('JSON spot checks', [sorted(state['characters']), state['characters']['Firstname Entropic']['bags']['items'][1], state['characters']['Firstname Entropic']['quests'][1]['title'], state['characters']['Firstname Enthalpic']['skills'][1]],
      [['Firstname Energetic', 'Firstname Enthalpic', 'Firstname Entropic'], {'count': 31, 'id': 2589, 'name': 'Linen Cloth', 'quality': 1}, 'Raptor "Thieves"', {'group': 'Professions', 'max': 150, 'name': 'Mining', 'rank': 110}])

bad = [r for r in res if not r[3]]
for name, got_, want, good in res:
    print(('PASS  ' if good else 'FAIL  ') + name + ('' if good else '\n      got  %r\n      want %r' % (got_, want)))
print('%d of %d pass' % (len(res) - len(bad), len(res)))
print('--- exporter summary ---'); print(out.stdout.strip())
sys.exit(1 if bad else 0)
