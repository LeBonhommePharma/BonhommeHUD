"""BonhommeHUD 1.37.2 on ElvUI's own code: a level the game holds back on the target frame and the tooltip, and the party frames of a fresh ElvUI.

The other tests play ElvUI with stand-ins. This one cuts the pieces out of a clone of ElvUI at run time (elvui_code.py): its defaults for Forever,
the engine that writes its tags, its rules for a level's colour, the part of its tooltip that writes the level, and the part that sets up a row of
buffs. Only the game under them is made up.
  1. the fresh values the other tests go by are ElvUI's (FRESH, in elvui_code.py)
  2. the target frame, with the format ElvUI ships, and a format of somebody's own
  3. the tooltip
  4. the missing buff on a fresh ElvUI's party frames, whose rows ElvUI's own code sets up
Without a clone it says NOT RUN. Not seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from elvui_code import FRESH, SRC, cut, lua, read  # noqa: E402

if not SRC:
    print('NOT RUN: no clone of ElvUI here (set ELVUI_SRC to one)')
    sys.exit(0)
from aura_mock import AURAS  # noqa: E402
from bhud_mock import check, finish  # noqa: E402
from s8_mock import s8  # noqa: E402

GAME = AURAS + r'''
---- what the pieces ask of the game ----
strmatch, strfind, strlower, strlen, gsub, gmatch, format, tinsert, max, min, floor, ceil, huge = string.match, string.find, string.lower, string.len, string.gsub, string.gmatch, string.format, table.insert, math.max, math.min, math.floor, math.ceil, math.huge
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function CopyTable(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and CopyTable(v) or v end return o end
function Mixin(t, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do t[k] = v end end return t end
SECRET = setmetatable({}, { __lt = function() error("compared a hidden value") end, __sub = function() error("counted with a hidden value") end })
function issecretvalue(v) return rawequal(v, SECRET) end
level, players = { player = 18 }, {}
function UnitEffectiveLevel(u) return level[u] or 0 end
function UnitLevel(u) return level[u] or 0 end
function UnitIsPlayer(u) return players[u] == true or u == "player" end
function UnitIsWildBattlePet() return false end function UnitIsBattlePetCompanion() return false end
do local was = UnitExists function UnitExists(u) return level[u] ~= nil or was(u) end end
function UnitClassification() return "normal" end function UnitCanAttack() return true end
function UnitName(u) return "Name" end function UnitClass(u) local x = units[u] return "Class", x and x.class or "ROGUE" end
C_QuestLog = { GetTrivialRange = function() return 5 end } C_QuestLog_GetTrivialRange = C_QuestLog.GetTrivialRange
INK = { grey = { r = 0.5, g = 0.5, b = 0.5 }, green = { r = 0.25, g = 0.75, b = 0.25 }, yellow = { r = 1, g = 0.82, b = 0 }, orange = { r = 1, g = 0.5, b = 0.25 }, red = { r = 1, g = 0.1, b = 0.1 } }
IMPOSSIBLE_DIFFICULTY_COLOR = INK.red
QuestDifficultyColors = { impossible = INK.red, verydifficult = INK.orange, difficult = INK.yellow, standard = INK.green, trivial = INK.grey }
local function code(c) return ("ff%02x%02x%02x"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5) end
C_ColorUtil = { GenerateTextColorCode = code }
function Named(s) for name, c in pairs(INK) do s = s:gsub("|c" .. code(c), name .. " ") s = s:gsub(("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255), name .. " ") end return (s:gsub("|r", "")) end

---- ElvUI: what it says of itself on Forever ----
E = ElvUI[1]
E.Modern, E.Forever, E.Retail, E.Classic, E.TBC, E.Wrath, E.Mists = true, true, false, false, false, false, false
E.filterMax, E.Spacing, E.Border, E.myclass, E.TagInfo, E.media = 10, 1, 1, "PRIEST", {}, { unitframeBorderColor = { 0, 0, 0 } }
function E:CopyTable(to, from) for k, v in pairs(from) do to[k] = type(v) == "table" and E:CopyTable({}, v) or v end return to end
function E:IsSecretValue(v) return issecretvalue(v) end function E:NotSecretValue(v) return not issecretvalue(v) end function E:NotSecretUnit() return true end
L = setmetatable({}, { __index = function(_, k) return k end })
P = {}
DEFAULT_CHAT_FRAME = { GetName = function() return "ChatFrame1" end }
ElvUI[2], ElvUI[3], ElvUI[4], ElvUI[5] = L, {}, P, {}
'''
PROFILE = 'ElvUI/Game/Shared/Defaults/Profile.lua'
GAME += lua(read(PROFILE), '"ElvUI"') + r'''
FRESH = P

---- the engine of its tags ----
SPEC_MAGE_ARCANE = 1
Enum = setmetatable({ PowerType = {} }, { __index = Enum })
C_SpecializationInfo, CurveConstants, C_ClassColor = {}, {}, {}
C_Timer.NewTimer = function(t, f) C_Timer.After(t, f) return { Cancel = function() end } end
Meta = {}
oUF = { isModern = true, isForever = true, Private = { validateEvent = function() return true end, validateUnit = function(u) return level[u] ~= nil end, isUnitEvent = function(e) return e:find("^UNIT") ~= nil end },
  objects = {}, RegisterMetaFunction = function(_, name, f) Meta[name] = f end, UnitExists = function(_, u) return level[u] ~= nil end,
  IsSecretValue = function(_, v) return issecretvalue(v) end, NotSecretValue = function(_, v) return not issecretvalue(v) end }
E.oUF = oUF
''' + lua(read('ElvUI_Libraries/Game/Shared/oUF/elements/tags.lua'), '"ElvUI"', '{ oUF = oUF }')
GAME += cut('ElvUI_Libraries/Game/Shared/oUF/init.lua', 'function oUF:GetCreatureDifficultyColor(level)') + r'''
E.GetCreatureDifficultyColor = oUF.GetCreatureDifficultyColor
Tags, RefreshNewTags = oUF.Tags, true
''' + cut('ElvUI/Game/Shared/Tags/API.lua', 'function E:AddTag(')
SHARED = 'ElvUI/Game/Shared/Tags/Shared.lua'
GAME += cut(SHARED, "E:AddTag('difficultycolor'", '\nend)') + cut(SHARED, "E:AddTag('smartlevel'", '\nend)') + r'''
E:AddTag("classcolor", "UNIT_NAME_UPDATE", function() return "|cff0070de" end)
E:AddTag("name", "UNIT_NAME_UPDATE", function(u) return "Name" end)
E:AddTag("shortclassification", "UNIT_CLASSIFICATION_CHANGED", function() return "" end)
function UnitFrame(unit, format)
  local f = NewObject("Button") f.__unit, f.__elements, f.Name = unit, {}, NewObject("FontString")
  for k, v in pairs(Meta) do f[k] = v end
  function f:IsVisible() return self.shown end function f.Name:IsVisible() return f.shown end
  function f.Name:SetFormattedText(p, ...) self.text = p:format(...) end
  f:Tag(f.Name, format or FRESH.unitframe.units.target.name.text_format) f:UpdateTags()
  oUF.objects[#oUF.objects + 1] = f
  return f
end
function Frame(...) return Named(UnitFrame(...).Name.text) end

---- the part of its tooltip that writes the level ----
strings = {}
TT = { db = { gender = false } }
LEVEL1, LEVEL2, UNKNOWN, AFK_LABEL, DND_LABEL, genderTable, englishRaces = "level", "level", "Unknown", "", "", {}, {}
local colour = { WrapTextInColorCode = function(_, t) return "|cff0070de" .. t .. "|r" end } PRIEST_COLOR = colour
function E:ClassColor() return colour end function E:UnitIsAFK() return false end function E:UnitIsDND() return false end
function E:GetUnitBattlefieldFaction() return nil, nil end function E:UnitEffectiveLevel(u) return UnitEffectiveLevel(u) end
guild = nil function GetGuildInfo() return guild, "Rank" end
function UnitPVPName() end function UnitSex() return 2 end function UnitRealmRelationship() end function IsShiftKeyDown() return false end function UnitRace() return "Tauren", "Tauren" end
function UnitCreatureType() return "Beast" end function UnitIsPVP() return false end function UnitIsTapDenied() return false end function UnitReaction() return 2 end
GameTooltip = { IsForbidden = function() return false end, NumLines = function() return #strings end, AddLine = function(_, t) strings[#strings + 1] = t end,
  GetTooltipData = function() local d = { lines = {} } for i, t in ipairs(strings) do d.lines[i] = { leftText = t } end return d end }
for i = 1, 6 do _G["GameTooltipTextLeft" .. i] = { GetText = function() return strings[i] end, SetText = function(_, t) strings[i] = t end, SetFormattedText = function(_, p, ...) strings[i] = p:format(...) end } end
''' + cut('ElvUI/Game/Shared/General/Math.lua', 'function E:RGBToHex(')
TOOLTIP = 'ElvUI/Game/Shared/Modules/Tooltip/Tooltip.lua'
GAME += cut(TOOLTIP, 'function TT:GetLevelLine(') + cut(TOOLTIP, 'function TT:SetUnitText(') + r'''
function Tip(unit)
  strings = guild and { "Name", guild, "Level ?? Tauren (Player)", "Rogue", "Horde" } or { "Name", "Level ?? Tauren (Player)", "Rogue", "Horde" }
  TT:SetUnitText(GameTooltip, unit, UnitIsPlayer(unit))
  local out = {} for i, t in ipairs(strings) do out[i] = Named(t) end return table.concat(out, " / ")
end

---- the part that sets up a row of buffs ----
UF = { BORDER = 1, SPACING = 0, db = { colors = {} }, SortAuraFuncs = {} }
E.AuraContainerSortMethod, E.AuraContainerSortDirection = {}, {}
''' + cut('ElvUI/Game/Shared/General/Core.lua', 'E.CenterPoint = {', '\n}') + cut('ElvUI/Game/Shared/General/Core.lua', 'E.InversePoints = {', '\n}') + cut('ElvUI/Game/Shared/General/Math.lua', 'function E:GetXYOffset(')
AURAS_LUA = 'ElvUI/Game/Shared/Modules/UnitFrames/Elements/Auras.lua'
for piece in ('UF.SideAnchor = ', 'UF.GrowthPoints = ', 'UF.MatchGrowthY = ', 'UF.MatchGrowthX = '):
    GAME += cut(AURAS_LUA, piece, '}')
GAME += cut(AURAS_LUA, 'function UF:Configure_Auras(') + r'''
function UF:SetSmartPosition() end function UF:GetAuraAnchorFrame(f) return f end
function UF:GroupFilters() end function E:Auras_SetContainer() end function E:Auras_SetLineSize() end function E:Auras_UpdateButtons() end
-- a row that is on gets its unit and is shown (Containers.lua, Auras_GroupUnit); one that is off is never told of anybody
function E:Auras_GroupUnit(row, unit) row.unit = unit row:Show() end
do local was = E.GetModule function E:GetModule(name, ...) return name == "UnitFrames" and UF or name == "Tooltip" and TT or was and was(self, name, ...) or nil end end

friends.party1, friends.party2, friends.party3, friends.party4 = true, true, true, true
C_SpellBook = { IsSpellKnown = function(id) return id == 1243 end }
C_Spell = C_Spell or {} function C_Spell.GetSpellTexture(id) return "icon" .. id end
for i, c in ipairs({ "WARRIOR", "MAGE", "PALADIN", "ROGUE" }) do units["party" .. i] = { exists = true, visible = true, class = c } end
function IsInGroup() return true end function IsInRaid() return false end function UnitIsConnected() return true end function UnitIsDeadOrGhost() return false end
units.player.class = "PRIEST"
party = CopyTable(FRESH.unitframe.units.party)
Buttons = {}
for i = 1, 5 do
  local b = CreateFrame("Button", "ElvUF_PartyGroup1UnitButton" .. i, UIParent) Buttons[i] = b
  b.hold = i == 1 and "player" or "party" .. (i - 1) b.__unit = b.hold
  function b:GetAttribute(k) if k == "unit" then return self.hold end end
  b.db, b.unitframeType, b.ORIENTATION, b.UNIT_WIDTH, b.UNIT_HEIGHT, b.RaisedElementParent = party, "party", party.orientation, party.width, party.height, { AuraLevel = 20 }
  for _, which in ipairs({ "Buffs", "Debuffs" }) do
    local row = CreateFrame("Frame", nil, b) row:Hide() row.known = {} b[which] = row
    function row:Point(...) self:SetPoint(...) end function row:SetFrameStrata() end
  end
end
function Options() for _, b in ipairs(Buttons) do UF:Configure_Auras(b, "Buffs") UF:Configure_Auras(b, "Debuffs") end end
Options()
-- what the mark of a friend hangs from, and whether that is something the game keeps in its place
function Hangs(i)
  local m, b = NS.Missing.frames[i], Buttons[i]
  if not m or not m.holder.shown then return "no mark" end
  local q = m.holder.points[1]
  local on = q[2] == b and "frame" or q[2] == b.Buffs and "buffs" or q[2] == b.Debuffs and "debuffs" or "?"
  return on .. " " .. q[3] .. (on ~= "frame" and not (q[2].shown and q[2].unit == b.hold) and " (a row that is off)" or "")
end
'''


def on(after=''):
    w = s8(GAME)
    w.advance(6)
    w.run(after)
    return w


NAME = '|cff0070deName '
print('== 1. the fresh values')
w = on()
check('1 the party frames: the way they grow, the row of buffs, the row of debuffs', (w.ev('party.growthDirection'), (w.ev('party.buffs.enable'), w.ev('Buttons[2].Buffs.initialAnchor')),
      (w.ev('party.debuffs.enable'), w.ev('Buttons[2].Debuffs.initialAnchor'), w.ev('Buttons[2].Debuffs.size'))), (FRESH['way'], FRESH['buffs'][:2], FRESH['debuffs']))
check('1 the row of buffs is hidden and never told whose it is', (w.ev('Buttons[2].Buffs.shown'), w.ev('Buttons[2].Buffs.unit')), (False, None))

print('== 2. the target frame')
w.run('level.target, players.target = -1, true')
w.slash('levels off')
check('2 ElvUI alone: a player far above you, in grey', (w.ev('Frame("target")').strip(), w.ev('Tip("target")')), (NAME + 'grey ??', '|cff0070deName / grey ?? Tauren / |cff0070deRogue / Horde'))
w.run('KEPT = UnitFrame("target")')
w.slash('levels on')
check('2 with the addon: red, and at once on the frame that shows', (w.ev('Frame("target")').strip(), w.ev('Named(KEPT.Name.text)').strip()), (NAME + 'red ??', NAME + 'red ??'))
check("2 a format of somebody's own with the same tag", w.ev('Frame("target", "[difficultycolor][smartlevel] [name]")'), 'red ?? Name')
check('2 ... with a word before it and one after', w.ev('Frame("target", "[difficultycolor][level >smartlevel< !]")'), 'red level ?? !')
for lv, colour in ((8, 'grey'), (13, 'green'), (17, 'yellow'), (21, 'orange'), (23, 'red'), (27, 'red')):
    w.run('level.target = %d' % lv)
    check('2 level %d, told: %s, as ElvUI has it' % (lv, colour), (w.ev('Frame("target")').strip(), w.ev('Tip("target")')), (NAME + '%s %d' % (colour, lv), '|cff0070deName / %s %d Tauren / |cff0070deRogue / Horde' % (colour, lv)))
w.run('level.target, players.target = -1, nil')
check("2 a monster with a skull: ElvUI's own grey", w.ev('Frame("target")').strip(), NAME + 'grey ??')

print('== 3. the tooltip')
w.run('players.target = true')
check('3 a player far above you: red, all else as ElvUI wrote it', w.ev('Tip("target")'), '|cff0070deName / red ?? Tauren / |cff0070deRogue / Horde')
w.run('guild = "Guild"')
check('3 ... in a guild: the level is a line lower', w.ev('Tip("target")').split(' / ')[2], 'red ?? Tauren')
w.run('guild = nil')
check('3 no fault', w.ev('NS.Levels.lastError'), None)

print('== 4. the missing buff on a fresh party')
check('4 every friend has the mark, and it hangs from a row that is on', [w.ev('Hangs(%d)' % i) for i in range(1, 6)], ['debuffs RIGHT'] * 5)
w.run('party.debuffs.enable = false Options()')
w.advance(1)
check('4 the debuffs switched off too: from the frame', w.ev('Hangs(2)'), 'frame RIGHT')
w.run('party.buffs.enable = true Options()')
w.advance(1)
check("4 the buffs switched on where ElvUI has them, left of the frame: still from the frame's free side", w.ev('Hangs(2)'), 'frame RIGHT')
w.run('party.buffs.anchorPoint, party.buffs.growthX, party.buffs.growthY = "BOTTOMRIGHT", "RIGHT", "UP" Options()')
w.advance(1)
check('4 ... where /bhud party has them: from their end', w.ev('Hangs(2)'), 'buffs BOTTOMRIGHT')
check('4 no fault', w.ev('NS.Missing.lastError'), None)
finish()
