"""BonhommeHUD 1.36.1: a player's level on the nameplate, readable in a fight (Levels.lua, /bhud levels).

The level has the game's difficulty colours and shows however far above you the player is, as far as the game gives it. The class colours come
first and stay as they are, on friend and enemy.
  1. every distance between two levels, for Entropic (17) and Enthalpic (25), in the game's own colour
  2. the skull: beside the number when there is one, "??" in the hardest colour when the game gives none
  3. class colours, the guild, the class picture and monsters are not touched
  4. where it stands, how large, a raid mark, another profile
  5. levels change, plates change hands, off and on, a fault, a client or an ElvUI without the pieces
  6. /bhud levels, and one line at the first login
  7. nothing of it is written to ElvUI's saved settings
  8. 1.36.1, from LP's two screenshots of 1.36.0: the guild beside a long name, the icon of a cast beside the portrait
  9. 1.37.2: a level the game holds back on ElvUI's target frame and tooltip (test_bonhommehud_elvui_code.py plays it on ElvUI's own code)
The stand-in's plates follow ElvUI v16.04 (Nameplates/Elements/Tags.lua, oUF tags.lua) and its colour rule the client's own for the level on a
nameplate (Camelot/Blizzard_NamePlateLevelFrame.lua, 1.60.1.71619). Whether the client gives a number for somebody far above you is the game's to
say: here both cases are played. Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from s8_mock import dumped, s8, said  # noqa: E402

GAME = r'''
SECRET = setmetatable({}, { __eq = function() error("compared a hidden value") end, __lt = function() error("compared a hidden value") end, __sub = function() error("counted with a hidden value") end })
function issecretvalue(v) return rawequal(v, SECRET) end
level, level2, foe = { player = 17 }, {}, {}
function UnitEffectiveLevel(u) return level[u] end
function UnitLevel(u) if level2[u] ~= nil then return level2[u] end return level[u] end
function UnitCanAttack(me, u) if foe[u] == "hidden" then return SECRET end return foe[u] == true end
function UnitIsPlayer(u) return level[u] ~= nil end
do local was = UnitExists function UnitExists(u) return level[u] ~= nil or was(u) end end
-- the game's rule for the level on its own nameplates, and its colours
trivial = 6
C_QuestLog = C_QuestLog or {} C_QuestLog.GetTrivialRange = function() return trivial end
INK = { grey = { r = 0.5, g = 0.5, b = 0.5 }, green = { r = 0.25, g = 0.75, b = 0.25 }, yellow = { r = 1, g = 0.82, b = 0 }, orange = { r = 1, g = 0.5, b = 0.25 }, red = { r = 1, g = 0.1, b = 0.1 } }
IMPOSSIBLE_DIFFICULTY_COLOR = INK.red
QuestDifficultyColors = { impossible = INK.red, verydifficult = INK.orange, difficult = INK.yellow, standard = INK.green, trivial = INK.grey }
function Rule(d) if d < -C_QuestLog.GetTrivialRange() then return INK.grey elseif d <= -3 then return INK.green elseif d <= 2 then return INK.yellow elseif d <= 4 then return INK.orange end return INK.red end
asked = 0
if not noRule then NameplateLevelFrameMixin = { GetDifficultyColor = function(_, d) asked = asked + 1 return Rule(d) end } end
C_Texture = { GetAtlasInfo = function(a) if a == "ui-hud-nameplates-levelindicator-skull" and not noAtlas then return { width = 32 } end end }

---- ElvUI: a tag engine that writes a text, and the plates ----
local E = ElvUI[1]
E.InversePoints = { TOPLEFT = "BOTTOMLEFT", TOPRIGHT = "BOTTOMRIGHT", LEFT = "RIGHT", RIGHT = "LEFT" }
Methods, Events = {}, {}
if not noTags then function E:AddTag(name, events, f) Methods[name], Events[name] = f, events end end
function E:CallTag(name, ...) return Methods[name](...) end
function E:GetCreatureDifficultyColor(l) return Rule(l - level.player) end
local function hex(c) return ("|cff%02x%02x%02x"):format(c.r * 255 + 0.5, c.g * 255 + 0.5, c.b * 255 + 0.5) end
Methods.difficultycolor = function(u) return hex(E:GetCreatureDifficultyColor(level[u])) end
ElvUIs = Methods.difficultycolor
Methods.level = function(u) return level[u] > 0 and level[u] or "??" end
Methods.classcolor = function() return "|cff0070de" end
Methods.name = function(u) return "Name of " .. u end
Methods["guild:brackets"] = function() return "<Guild>" end
NP = { Plates = {} }
do local was = E.GetModule function E:GetModule(name, ...) if name == "NamePlates" and not noPlates then return NP end if was then return was(self, name, ...) end end end
function NP:PlateDB(plate) return E.db.nameplates.units[plate.frameType] or {} end
function NP:Update_TagText(plate, text, db, hide)
  if not db then return end
  if db.enable and not hide then
    plate:Tag(text, db.format or "") text:FontTemplate(db.font, db.fontSize, db.fontOutline) text:UpdateTag() text:ClearAllPoints()
    text:Point(E.InversePoints[db.position], plate, db.position, db.xOffset, db.yOffset) text:Show()
  else plate:Untag(text) text:Hide() end
end
function NP:Update_Tags(plate)
  local db = NP:PlateDB(plate)
  NP:Update_TagText(plate, plate.Name, db.name) NP:Update_TagText(plate, plate.Title, db.title) NP:Update_TagText(plate, plate.Level, db.level, db.nameOnly)
end
-- the icon of a cast, as ElvUI places it (Elements/CastBar.lua)
if not noCast then function NP:Update_Castbar(plate)
  local db, b = NP:PlateDB(plate).castbar, plate.Castbar.Button
  if not db then return end
  local at = db.iconPosition == "RIGHT" and "RIGHT" or "LEFT"
  b:ClearAllPoints() b:SetPoint("BOTTOM" .. (at == "RIGHT" and "LEFT" or "RIGHT"), plate.Castbar, "BOTTOM" .. at, db.iconOffsetX, db.iconOffsetY)
end end
local function Text(plate)
  local t = NewObject("FontString", nil, plate) t.touched = 0
  function t:FontTemplate(f, s, o) self.font = f .. " " .. s .. " " .. o self.touched = self.touched + 1 end
  function t:Point(...) self.points = { { ... } } end
  function t:UpdateTag()
    if not self.tag then return end
    _FRAME = plate
    local out, hidden = {}, nil
    for name in self.tag:gmatch("%[(.-)%]") do
      if type(Methods[name]) ~= "function" then error("ElvUI has no tag " .. name) end
      local v = Methods[name](plate.unit) if issecretvalue(v) then hidden = v else out[#out + 1] = tostring(v or "") end
    end
    self:SetFormattedText("%s", hidden or table.concat(out))
  end
  function t:SetFormattedText(_, s) self.text = s end
  function t:SetWidth(w) self.wide = w ~= 0 and w or nil end
  function t:SetWordWrap(v) self.wrap = v end
  function t:SetAlpha(a) self.alpha = a end
  -- as wide as half its height for each letter, or as it was made; how long a hidden text is, is hidden too
  function t:GetStringWidth()
    if issecretvalue(self.text) then return SECRET end
    local n = #tostring(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return math.min(n * tonumber(self.font:match(" (%d+) ")) / 2, self.wide or 9999)
  end
  return t
end
-- ElvUI's unit frames: a text with tags on each, written again by UpdateTags (oUF tags.lua). And its tooltip, which has no tags (Tooltip.lua)
Methods.smartlevel = function(u) local l = level[u] if l == level.player then return nil end return l > 0 and l or "??" end
Events.difficultycolor = "UNIT_LEVEL PLAYER_LEVEL_UP"
if not noFrames then E.oUF = { Tags = { Methods = Methods, Events = Events }, objects = {} } end
function UnitFrame(u, format)
  local f = NewObject("Button") f.unit = u
  f.Name = Text(f) f.Name.tag = format or "[classcolor][name] [difficultycolor][smartlevel]"
  function f:UpdateTags() self.Name:UpdateTag() end
  function f:IsVisible() return self.shown end
  E.oUF.objects[#E.oUF.objects + 1] = f f:UpdateTags() return f
end
TT, lines = {}, {}
do local was = E.GetModule function E:GetModule(name, ...) if name == "Tooltip" and not noTip then return TT end return was(self, name, ...) end end
GameTooltip = GameTooltip or {} function GameTooltip:NumLines() return #lines end
for i = 1, 4 do _G["GameTooltipTextLeft" .. i] = { GetText = function() return lines[i] end, SetText = function(_, t) lines[i] = t end } end
function TT:SetUnitText(tip, u, player)
  lines = { Methods.classcolor(u) .. "Name of " .. u .. "|r", "<Guild>", hex(E:GetCreatureDifficultyColor(level[u])) .. (level[u] > 0 and level[u] or "??") .. "|r Tauren", "Horde" }
  if hideTip then lines[3] = SECRET end
  return "colour"
end
-- the level on the frame and on the tooltip, the colour by its name
local function Named(s) if issecretvalue(s) then return "hidden" end s = s:gsub("|r", "") for name, c in pairs(INK) do s = s:gsub(hex(c), name .. " ") end return s end
function Frame(u) return Named(UnitFrame(u).Name.text) end
function Tip(u) local got = TT:SetUnitText(GameTooltip, u, UnitIsPlayer(u)) return got .. ": " .. Named(lines[3]) end
-- a plate of one kind; what else stands on it must stay as ElvUI made it
function Plate(kind, unit)
  local p = NewObject("Button") p.frameType, p.unit, p.width = kind, unit, 170
  function p:Tag(t, s) t.tag = s end
  function p:Untag(t) t.tag = nil end
  p.Name, p.Title, p.Level = Text(p), Text(p), Text(p)
  p.Health = { color = "class", border = "ink" } p.Portrait = { picture = "class" } p.Castbar = { Button = NewObject("Frame") }
  local mark = NewObject("Texture", nil, p) mark.shown = false p.RaidTargetIndicator = mark
  function mark:Show() self.shown = true end function mark:Hide() self.shown = false end
  if badPlate then p.Tag = function(_, t, s) if s:find("bonhomme") then error("this plate takes no tag") end t.tag = s end end
  NP.Plates[p] = true NP:Update_Tags(p) if NP.Update_Castbar then NP:Update_Castbar(p) end return p
end
-- LP's profile, as exported
local function unit()
  local function text(over) local t = { enable = true, position = "TOPRIGHT", parent = "Nameplate", xOffset = 0, yOffset = -7, font = "Expressway", fontOutline = "OUTLINE" } for k, v in pairs(over) do t[k] = v end return t end
  return { enable = true, nameOnly = false, health = { enable = true, width = 170, height = 20, useClassColor = true }, portrait = { enable = true, position = "RIGHT", width = 28, height = 28, xOffset = 3, yOffset = -5 },
    pvpindicator = { enable = true, position = "RIGHT", size = 36, xOffset = 0 }, raidTargetIndicator = { enable = true, position = "LEFT", size = 32, xOffset = -4 },
    castbar = { enable = true, showIcon = true, iconPosition = "RIGHT", iconSize = 30, iconOffsetX = 0, iconOffsetY = 0 },
    level = text({ format = "[difficultycolor][level]", fontSize = 12 }), name = text({ format = "[classcolor][name]", position = "TOPLEFT", fontSize = 18 }), title = text({ format = "[guild:brackets]", fontSize = 11 }) }
end
local profile = ElvDB.profiles["Bonhomme-Mac"]
profile.nameplates = profile.nameplates or {}
profile.nameplates.clickSize = { enemyWidth = 170, enemyHeight = 44, friendlyWidth = 170, friendlyHeight = 24 }
profile.nameplates.units = profile.nameplates.units or {}
for _, k in ipairs({ "ENEMY_PLAYER", "FRIENDLY_PLAYER", "ENEMY_NPC", "FRIENDLY_NPC", "PLAYER" }) do profile.nameplates.units[k] = unit() end
-- what somebody sees: the number, the colour by its name, a skull or not
function See(p)
  local s = p.Level.text
  if issecretvalue(s) then return "hidden" end
  local out = s:gsub("|[AT].-|[at]", "skull"):gsub("|r", "")
  for name, c in pairs(INK) do out = out:gsub(hex(c), name .. " ") end
  return p.Level.shown and out or "nothing"
end
function Meet(kind, l, l2) local u = kind .. tostring(l) .. tostring(l2) level[u], level2[u], foe[u] = l, l2, kind:find("ENEMY") ~= nil return Plate(kind, u) end
-- what ElvUI's own colour cannot count with comes once the plate is ours
function Later(l, l2) local p = Meet("ENEMY_PLAYER", 10) level[p.unit], level2[p.unit] = l, l2 p.Level:UpdateTag() return See(p) end
'''


def on(extra='', after=''):
    w = s8(extra + GAME)
    w.run(after)
    w.advance(10)
    return w


def see(w, kind, *levels):
    return w.ev('See(Meet("%s", %s))' % (kind, ', '.join(str(x) for x in levels)))


def fault(w):
    return w.ev('NS.Levels.lastError and (NS.Levels.lastError.where .. ": " .. NS.Levels.lastError.text)')


def band(d, trivial=6):
    return 'grey' if d < -trivial else 'green' if d <= -3 else 'yellow' if d <= 2 else 'orange' if d <= 4 else 'red'


print('== 1. every distance, on both characters, in the game\'s colour')
w = on()
check('1 it is ready, without a fault', (w.ev('NS.Levels.ready'), fault(w)), (True, None))
for who, mine in (('Entropic', 17), ('Enthalpic', 25)):
    w.run('level.player = %d' % mine)
    got = [see(w, 'ENEMY_PLAYER', x) for x in range(1, 61)]
    check('1 %s, %d: enemies of level 1 to 60, each number in the colour the game gives that distance' % (who, mine), got, ['%s %d' % (band(x - mine), x) for x in range(1, 61)])
    got = [see(w, 'ENEMY_PLAYER', mine + d) for d in (-10, -3, 0, 2, 3, 5, 9, 10, 11, 25)]
    check('1 %s: below, even and above, by hand' % who, got, ['grey %d' % (mine - 10), 'green %d' % (mine - 3), 'yellow %d' % mine, 'yellow %d' % (mine + 2), 'orange %d' % (mine + 3)] + ['red %d' % (mine + d) for d in (5, 9, 10, 11, 25)])
    check('1 %s: a friend\'s level reads by the same colours' % who, [see(w, 'FRIENDLY_PLAYER', mine + d) for d in (-10, -3, 0, 4, 11)], ['grey %d' % (mine - 10), 'green %d' % (mine - 3), 'yellow %d' % mine, 'orange %d' % (mine + 4), 'red %d' % (mine + 11)])
w.run('asked = 0 level.player = 17')
see(w, 'ENEMY_PLAYER', 20)
check('1 the game is asked, once for each writing', w.ev('asked') >= 1, True)
w.run('local r = Rule Rule = function(d) if d >= 1 then return INK.red end return INK.green end')
check('1 should the game move its bands, the text moves with them: none is written in the addon', [see(w, 'ENEMY_PLAYER', x) for x in (16, 18)], ['green 16', 'red 18'])
w = on('noRule = true ')
check('1 a client without that rule: ElvUI\'s copy of it, the one behind the levels of monsters', [see(w, 'ENEMY_PLAYER', x) for x in (9, 14, 17, 20, 22, 40)], ['grey 9', 'green 14', 'yellow 17', 'orange 20', 'red 22', 'red 40'])

print('== 2. the skull')
w = on()
for who, mine in (('Entropic', 17), ('Enthalpic', 25)):
    w.run('level.player = %d' % mine)
    check('2 %s: the game holds the level back (-1): a skull and "??" in the hardest colour, never grey' % who, see(w, 'ENEMY_PLAYER', -1), 'skull red ??')
    check('2 %s: ElvUI alone wrote exactly that player in the easiest colour' % who, w.ev('ElvUIs((function() level.x = -1 return "x" end)()) == "|cff808080"'), True)
    check('2 %s: the other call gives the number: it stands beside the skull, at 11, 25 and 40 above' % who, [see(w, 'ENEMY_PLAYER', -1, mine + d) for d in (11, 25, 40)], ['skull red %d' % (mine + d) for d in (11, 25, 40)])
check('2 the calls disagree the other way round: what the game\'s own nameplate would show', see(w, 'ENEMY_PLAYER', 30, -1), 'red 30')
check('2 the skull is the game\'s own, as high as the number', w.ev('Meet("ENEMY_PLAYER", -1).Level.text:match("|A:.-|a")'), '|A:ui-hud-nameplates-levelindicator-skull:24:24|a')
check('2 a client without that picture: the skull of the target frame', on('noAtlas = true ').ev('Meet("ENEMY_PLAYER", -1).Level.text:match("|T.-|t")'), '|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:24:24|t')
check('2 no call gives anything', w.ev('Later(nil, nil)'), 'skull red ??')
check('2 a level the game hides from addons is shown as it comes, and nothing counts with it', (w.ev('Later(SECRET, SECRET)'), fault(w)), ('hidden', None))
check('2 the skull, and the other number hidden: no number is made up', (w.ev('Later(-1, SECRET)'), fault(w)), ('skull red ??', None))
check('2 whether you can attack them is hidden: the level still shows', (w.run('foe.y = "hidden" level.y = 30') or w.ev('See(Plate("ENEMY_PLAYER", "y"))'), fault(w)), ('red 30', None))
w.run('MINE = Meet("ENEMY_PLAYER", 20) level.player = SECRET MINE.Level:UpdateTag()')
check('2 your own level hidden: the number, without a colour', (w.ev('See(MINE)'), fault(w)), ('20', None))

print('== 3. what is not touched')
w = on()
w.run('E1 = Meet("ENEMY_PLAYER", 22) F1 = Meet("FRIENDLY_PLAYER", 22) N1 = Meet("ENEMY_NPC", 22) N2 = Meet("FRIENDLY_NPC", 22) ME = Meet("PLAYER", 17)')
for p, who in (('E1', 'an enemy'), ('F1', 'a friend')):
    check('3 %s: the name in its class colour, where it was, written once by ElvUI and by nobody after' % who, (w.ev(p + '.Name.text:sub(1, 10)'), w.ev(p + '.Name.font'), w.ev(p + '.Name.points[1][1]'), w.ev(p + '.Name.touched')), ('|cff0070de', 'Expressway 18 OUTLINE', 'BOTTOMLEFT', 1))
    check('3 %s: the guild stays in its corner' % who, (w.ev(p + '.Title.text'), w.ev(p + '.Title.points[1][1]'), w.ev(p + '.Title.touched')), ('<Guild>', 'BOTTOMRIGHT', 1))
    check('3 %s: the bar\'s class colour, its border and the class picture' % who, (w.ev(p + '.Health.color'), w.ev(p + '.Health.border'), w.ev(p + '.Portrait.picture')), ('class', 'ink', 'class'))
    check('3 %s: no class colour is in the level, and none was taken from it' % who, '0070de' in w.ev(p + '.Level.text'), False)
for p, who in (('N1', 'a monster'), ('N2', 'a friendly character of the game'), ('ME', 'your own plate')):
    check('3 %s keeps ElvUI\'s level' % who, (w.ev(p + '.Level.tag'), w.ev(p + '.Level.font'), w.ev(p + '.Level.points[1][1]')), ('[difficultycolor][level]', 'Expressway 12 OUTLINE', 'BOTTOMRIGHT'))

print('== 4. where it stands and how large')
at = lambda p: w.ev('(function() local q = %s.Level.points[1] return #%s.Level.points .. " " .. q[1] .. " " .. (q[2] == %s and "plate" or "?") .. " " .. q[3] .. " " .. q[4] .. " " .. q[5] end)()' % (p, p, p))          # noqa: E731
check('4 left of the bar, level with it, clear of name and guild', (at('E1'), at('F1')), ('1 RIGHT plate LEFT -5 0',) * 2)
check('4 an enemy\'s a third higher than the name, a friend\'s as high', (w.ev('E1.Level.font'), w.ev('F1.Level.font')), ('Expressway 24 OUTLINE', 'Expressway 18 OUTLINE'))
w.run('E1.RaidTargetIndicator:Show()')
check('4 a raid mark comes: the number makes room', at('E1'), '1 RIGHT plate LEFT -41 0')
w.run('E1.RaidTargetIndicator:Show() E1.RaidTargetIndicator:Hide()')
check('4 the mark goes: the number is back at the bar', at('E1'), '1 RIGHT plate LEFT -5 0')
w.run('MARKED = NewObject and Meet("ENEMY_PLAYER", 23) MARKED.RaidTargetIndicator:Show() NP:Update_Tags(MARKED)')
check('4 a plate that is dressed with the mark on it', at('MARKED'), '1 RIGHT plate LEFT -41 0')
w.run('local u = ElvUI[1].db.nameplates.units.ENEMY_PLAYER u.portrait.position, u.portrait.xOffset = "LEFT", -3 E2 = Meet("ENEMY_PLAYER", 24)')
check('4 a profile with the class picture on the left: left of the picture', at('E2'), '1 RIGHT plate LEFT -36 0')
w.run('local u = ElvUI[1].db.nameplates.units.ENEMY_PLAYER u.portrait.position, u.health.width = "RIGHT", 150 E3 = Meet("ENEMY_PLAYER", 24)')
check('4 a bar narrower than the plate: at the bar', at('E3'), '1 RIGHT plate LEFT 5 0')

print('== 5. things change')
w = on()
w.run('A = Meet("ENEMY_PLAYER", 19)')
check('5 ElvUI writes it again when a level changes, theirs or yours', w.ev('Events["bonhomme:level"]'), 'UNIT_LEVEL PLAYER_LEVEL_UP')
got = [w.ev('See(A)')]
w.run('level[A.unit] = 20 A.Level:UpdateTag()')
got.append(w.ev('See(A)'))
w.run('level.player = 18 A.Level:UpdateTag()')
got.append(w.ev('See(A)'))
check('5 they gain a level, then you do', got, ['yellow 19', 'orange 20', 'yellow 20'])
w.run('A.frameType = "ENEMY_NPC" NP:Update_Tags(A)')
check('5 the plate goes to a monster: ElvUI\'s level, ElvUI\'s place', (w.ev('A.Level.tag'), w.ev('A.Level.font'), w.ev('A.Level.points[1][1]')), ('[difficultycolor][level]', 'Expressway 12 OUTLINE', 'BOTTOMRIGHT'))
w.run('A.RaidTargetIndicator:Show()')
check('5 and a raid mark on the monster moves nothing', w.ev('A.Level.points[1][1]'), 'BOTTOMRIGHT')
w.run('A.frameType = "FRIENDLY_PLAYER" NP:Update_Tags(A)')
check('5 then to a friend', w.ev('A.Level.font'), 'Expressway 18 OUTLINE')
w.run('B = Meet("ENEMY_PLAYER", 25) printed = {}')
w.slash('levels off')
check('5 /bhud levels off: ElvUI\'s own on every plate at once', (w.ev('B.Level.tag'), w.ev('B.Level.font'), w.ev('A.Level.tag'), said(w, "ElvUI's own")), ('[difficultycolor][level]', 'Expressway 12 OUTLINE', '[difficultycolor][level]', True))
check('5 and on those that come after', w.ev('Meet("ENEMY_PLAYER", 26).Level.tag'), '[difficultycolor][level]')
w.slash('levels on')
check('5 /bhud levels on: ours again', (w.ev('B.Level.tag'), w.ev('B.Level.font')), ('[bonhomme:level]', 'Expressway 24 OUTLINE'))
w.run('BonhommeHUDDB.enabled = false C = Meet("ENEMY_PLAYER", 27) BonhommeHUDDB.enabled = nil')
check('5 the addon switched off as a whole: ElvUI\'s own', w.ev('C.Level.tag'), '[difficultycolor][level]')
w.run('local u = ElvUI[1].db.nameplates.units u.FRIENDLY_PLAYER.level.enable = false u.ENEMY_PLAYER.level.enable = false D1, D2 = Meet("FRIENDLY_PLAYER", 20), Meet("ENEMY_PLAYER", 20)')
check('5 a profile without levels: none on friends, a look of its own; on enemies it shows', (w.ev('See(D2)'), w.ev('D1.Level.shown')), ('yellow 20', False))
w.run('ElvUI[1].db.nameplates.units.ENEMY_PLAYER.nameOnly = true D3 = Meet("ENEMY_PLAYER", 20)')
check('5 a profile with nothing but names on enemies: names only', w.ev('D3.Level.shown'), False)
w = on('badPlate = true ')
w.run('X1 = Meet("ENEMY_PLAYER", 22)')
check('5 a fault on a plate: ElvUI\'s level stays readable there, and /bhud levels names it', (w.ev('X1.Level.tag'), w.ev('X1.Level.text ~= nil'), 'takes no tag' in w.ev('NS.Levels.Line()')), ('[difficultycolor][level]', True, True))
w = on()
w.run('NS.Levels.Read = function() error("no answer") end X2 = Meet("ENEMY_PLAYER", 22)')
check('5 a fault while reading a level: the plain number, no error on the screen', (w.ev('X2.Level.text'), 'no answer' in fault(w)), ('22', True))
for name, extra in (('no nameplate module', 'noPlates = true '), ('no tags', 'noTags = true ')):
    w = on(extra)
    w.run('printed = {}')
    w.slash('levels')
    check('5 an ElvUI with %s: nothing is hooked, and the command says what it needs' % name, (w.ev('NS.Levels.ready'), fault(w), said(w, "needs ElvUI's nameplates")), (None, None, True))

print('== 6. /bhud levels')
w = on()
check('6 one line at the first login', len([x for x in w.ev('printed').values() if 'left end of the bar' in str(x)]), 1)
check('6 never again', w.ev('BonhommeHUDDB.levelsTold'), True)
w.run('printed = {}')
w.slash('levels')
lines = [str(x) for x in w.ev('printed').values()]
legend = next(x for x in lines if 'at your level' in x)
check('6 which level has which colour, for you, by asking the game', [t in legend for t in ('at your level, 17', '|cff808080up to 10|r', '|cff40bf4011 to 14|r', '|cffffd10015 to 19|r', '|cffff804020 to 21|r', '|cffff1a1a22 and up|r')], [True] * 6)
check('6 nobody met, nobody targeted: nothing said of either', (len(lines), any('your target' in x or 'so far' in x for x in lines)), (2, False))
w.run('level.target = 23 printed = {} Meet("ENEMY_PLAYER", 24) Meet("ENEMY_PLAYER", 12)')
w.slash('levels')
check('6 what the game told of your target, by both calls', said(w, 'your target: level 23 (UnitEffectiveLevel 23, UnitLevel 23)'), True)
check('6 how far above you the game has told a level this session', said(w, 'the highest level the game told was 7 above yours; none came without a number'), True)
w.run('level.target = -1 printed = {} Meet("ENEMY_PLAYER", -1) Meet("FRIENDLY_PLAYER", 60)')
w.slash('levels')
check('6 a target without a number is said as it is', said(w, 'your target: the game gives no number (UnitEffectiveLevel -1, UnitLevel -1)'), True)
check('6 an enemy without one is counted, a friend\'s level is not', said(w, 'was 7 above yours; at least one came without a number'), True)
w.run('level.target = SECRET printed = {}')
w.slash('levels')
check('6 a target whose level is hidden from addons', (said(w, 'the game hides the number from addons (UnitEffectiveLevel hidden, UnitLevel hidden)'), fault(w)), (True, None))
w.run('printed = {}')
w.slash('levels up')
check('6 a word it does not know', said(w, 'usage: /bhud levels'), True)
w.run('printed = {}')
w.slash('level')
check('6 one letter short: it names the command', said(w, '/bhud levels') or said(w, 'levels'), True)
w.run('printed = {}')
w.slash('status')
check('6 /bhud status has its line', said(w, "players' levels: large, left of the bar"), True)

print('== 7. nothing in ElvUI\'s settings')
w = on()
before = dumped(w, 'ElvDB')
w.run('for l = 1, 60 do Meet("ENEMY_PLAYER", l) Meet("FRIENDLY_PLAYER", l) end Meet("ENEMY_PLAYER", -1)')
w.slash('levels off')
w.slash('levels on')
w.slash('levels')
check('7 ElvUI\'s saved settings, before and after', dumped(w, 'ElvDB') == before, True)
check('7 no fault in all of it', fault(w), None)

print('== 8. the guild beside a long name, the icon of a cast beside the portrait')
w = on()
w.run('''called, guilds = {}, {}
Methods.name = function(u) return called[u] or "Name" end
Methods["guild:brackets"] = function(u) return guilds[u] and (issecretvalue(guilds[u]) and SECRET or "<" .. guilds[u] .. ">") or "" end
function Who(kind, u, name, guild) level[u], foe[u], called[u], guilds[u] = 19, kind == "ENEMY_PLAYER", name, guild return Plate(kind, u) end
-- how the guild shows: whole, cut to a width, or not at all; and whether it touches the name
function Guild(p)
  local t = p.Title if t.alpha == 0 then return "none" end
  local n, g = p.Name:GetStringWidth(), t:GetStringWidth()
  return (t.wide and "cut" or "whole") .. (n + g <= p.width and " free" or " OVER")
end''')
seen = (('Walnut Oaks', 'Quiet Embers', 'cut free'), ('Tobin Birch', 'The Second Guild', 'cut free'), ('Stormhorn Mapleleaf', 'Far Trades', 'none'), ('Mirel', 'Quiet Embers', 'whole free'), ('Drogan', None, 'whole free'))
for kind, who in (('FRIENDLY_PLAYER', 'a friend'), ('ENEMY_PLAYER', 'an enemy')):
    got = [w.ev('Guild(Who("%s", "%s%d", "%s", %s))' % (kind, kind, i, n, 'nil' if g is None else '"%s"' % g)) for i, (n, g, _) in enumerate(seen)]
    check('8 %s: names as long as those of LP\'s screenshots, each guild has what its name leaves' % who, got, [x[2] for x in seen])
check("8 ElvUI alone laid that guild on the name", w.ev('(function() local p = Who("FRIENDLY_NPC", "n", "Walnut Oaks", "Quiet Embers") return Guild(p) end)()'), 'whole OVER')
w.run('P = Who("FRIENDLY_PLAYER", "p", "Walnut Oaks", "Quiet Embers")')
check('8 one line, cut short by the game, 5 clear of the name; the name itself as ElvUI made it', (w.ev('P.Title.wrap'), w.ev('P.Title.wide'), w.ev('P.Name.wide'), w.ev('P.Name.alpha'), w.ev('P.Name.font'), w.ev('P.Title.points[1][1]')), (False, 170 - 99 - 5, None, 1, 'Expressway 18 OUTLINE', 'BOTTOMRIGHT'))
w.run('called.p = "Bo" P.Name:UpdateTag()')
check('8 another player on the same plate, with a short name: whole again', w.ev('Guild(P)'), 'whole free')
w.run('called.p = "Stormhorn Mapleleaf" P.Name:UpdateTag()')
check('8 ... and one with a long name: none, only seen through, so ElvUI goes on updating it', (w.ev('Guild(P)'), w.ev('P.Title.shown')), ('none', True))
w.run('called.p = SECRET P.Name:UpdateTag()')
check('8 a name the game hides: the guild as ElvUI has it, nothing counts with it', (w.ev('P.Title.alpha'), w.ev('P.Title.wide'), fault(w)), (1, None, None))
w.run('called.p, guilds.p = "Walnut Oaks", SECRET P.Name:UpdateTag() P.Title:UpdateTag()')
check('8 a guild the game hides: the same', (w.ev('P.Title.alpha'), w.ev('P.Title.wide'), fault(w)), (1, None, None))
w.run('guilds.p = "Quiet Embers" P.Title:UpdateTag() CUT = Guild(P) P.frameType = "FRIENDLY_NPC" NP:Update_Tags(P)')
check('8 the plate goes to a character of the game: its line is ElvUI\'s again', (w.ev('CUT'), w.ev('P.Title.wide'), w.ev('P.Title.wrap'), w.ev('P.Title.alpha')), ('cut free', None, True, 1))
w.run('P.frameType = "FRIENDLY_PLAYER" NP:Update_Tags(P)')
w.slash('levels off')
check('8 off: ElvUI\'s', (w.ev('P.Title.wide'), w.ev('P.Title.alpha')), (None, 1))
w.run('P.Name:UpdateTag()')
check('8 ... and it stays so', w.ev('P.Title.wide'), None)
w.slash('levels on')
check('8 on: cut again', w.ev('Guild(P)'), 'cut free')
w.run('ElvUI[1].db.nameplates.units.FRIENDLY_PLAYER.title.position = "BOTTOMRIGHT" NP:Update_Tags(P)')
check('8 a profile with the guild on another line: left alone', w.ev('P.Title.wide'), None)

w = on()
icon = lambda p: w.ev('(function() local b = %s.Castbar.Button local q = b.points[1] return #b.points .. " " .. q[1] .. " " .. (q[2] == %s.Level and "level" or q[2] == %s and "plate" or q[2] == %s.Castbar and "bar" or "?") .. " " .. q[3] .. " " .. q[4] end)()' % ((p,) * 4))          # noqa: E731
w.run('E1, F1, N1 = Meet("ENEMY_PLAYER", 22), Meet("FRIENDLY_PLAYER", 22), Meet("ENEMY_NPC", 22)')
check('8 a cast: the icon stands left of the level, off the portrait, on both sides', (icon('E1'), icon('F1')), ('1 RIGHT level LEFT -5',) * 2)
check('8 a monster\'s stays where ElvUI has it', icon('N1'), '1 BOTTOMLEFT bar BOTTOMRIGHT 0')
w.run('E1.RaidTargetIndicator:Show() NP:Update_Castbar(E1)')
check('8 a raid mark, or ElvUI placing it again: still left of the level, which makes room itself', icon('E1'), '1 RIGHT level LEFT -5')
w.slash('levels off')
check('8 off: where ElvUI has it', (icon('E1'), icon('F1')), ('1 BOTTOMLEFT bar BOTTOMRIGHT 0',) * 2)
w.slash('levels on')
w.run('E1.RaidTargetIndicator:Hide() E1.frameType = "ENEMY_NPC" NP:Update_Tags(E1) NP:Update_Castbar(E1)')
check('8 on, and the plate goes to a monster: ElvUI\'s', icon('E1'), '1 BOTTOMLEFT bar BOTTOMRIGHT 0')
w.run('local u = ElvUI[1].db.nameplates.units u.FRIENDLY_PLAYER.level.enable = false u.ENEMY_PLAYER.portrait.enable = false F2, E2 = Meet("FRIENDLY_PLAYER", 23), Meet("ENEMY_PLAYER", 23)')
check('8 a profile without levels on friends: left of the bar; one without a portrait: ElvUI\'s place', (icon('F2'), icon('E2')), ('1 RIGHT plate LEFT -5', '1 BOTTOMLEFT bar BOTTOMRIGHT 0'))
w.run('F2.RaidTargetIndicator:Show()')
check('8 ... and there it makes room for a raid mark', icon('F2'), '1 RIGHT plate LEFT -41')
w.run('local u = ElvUI[1].db.nameplates.units u.FRIENDLY_PLAYER.castbar.iconPosition = "LEFT" F3 = Meet("FRIENDLY_PLAYER", 24)')
check('8 a profile with the icon on the other side already: ElvUI\'s place', icon('F3'), '1 BOTTOMRIGHT bar BOTTOMLEFT 0')
check('8 no fault in all of it', fault(w), None)
print("== 9. ElvUI's target frame and tooltip")
w = on()
w.run('NS.Levels.Read = function() error("no answer") end level.target = -1')
check("9 a fault while reading a level: ElvUI's text goes on, and /bhud levels names the fault", (w.ev('Frame("target")'), w.ev('Tip("target")'), 'no answer' in fault(w)), ('|cff0070deName of targetgrey ??', 'colour: grey ?? Tauren', True))
w = on()
NAME = '|cff0070deName of target'
w.run('level.target = -1')
check('9 a player whose level the game holds back: "??" in the hardest colour, on both', (w.ev('Frame("target")'), w.ev('Tip("target")')), (NAME + 'red ??', 'colour: red ?? Tauren'))
check('9 the name keeps its class colour, the guild and the last line are as ElvUI wrote them', [w.ev('lines[%d]' % i) for i in (1, 2, 4)], ['|cff0070deName of target|r', '<Guild>', 'Horde'])
got = []
for x in range(1, 61):
    w.run('level.target = %d' % x)
    got += [w.ev('Frame("target")') == NAME + ('%s %d' % (band(x - 17), x) if x != 17 else 'yellow '), w.ev('Tip("target")') == 'colour: %s %d Tauren' % (band(x - 17), x)]
check('9 a level that is told, 1 to 60: every one as ElvUI has it', (len(got), all(got)), (120, True))
w.run('level.target = -1 local was = UnitIsPlayer UnitIsPlayer = function(u) if beast == u then return false end return was(u) end beast = "target"')
check("9 a monster with a skull: ElvUI's own colour, as before", (w.ev('Frame("target")'), w.ev('Tip("target")')), (NAME + 'grey ??', 'colour: grey ?? Tauren'))
w.run('beast = nil group = "target" UnitInParty = function(u) return u == group end')
check('9 somebody of your group whose level is not known yet: nobody to run from', w.ev('Frame("target")'), NAME + 'grey ??')
w.run('group = nil UnitInRaid = function(u) if u == raid then return 7 end end raid = "target"')
check('9 ... of your raid', w.ev('Frame("target")'), NAME + 'grey ??')
w.run('raid = nil UnitInParty = function() return SECRET end')
check('9 the game hides whether they are of your group: red', w.ev('Frame("target")'), NAME + 'red ??')
w.run('UnitInParty = nil F = UnitFrame("target") H = UnitFrame("target") H.Name.text = "old" H.shown = false')
w.slash('levels off')
check("9 /bhud levels off: ElvUI's own at once, on what shows", (w.ev('F.Name.text'), w.ev('H.Name.text'), w.ev('Tip("target")')), (NAME + '|cff808080??', 'old', 'colour: grey ?? Tauren'))
w.slash('levels on')
check('9 on: red at once', (w.ev('F.Name.text'), w.ev('Tip("target")')), (NAME + '|cffff1a1a??', 'colour: red ?? Tauren'))
w.run('BonhommeHUDDB.enabled = false')
check("9 the addon switched off as a whole: ElvUI's own", (w.ev('Frame("target")'), w.ev('Tip("target")')), (NAME + 'grey ??', 'colour: grey ?? Tauren'))
w.run('BonhommeHUDDB.enabled = nil hideTip = true')
check('9 a line the game hides from addons is not touched', (w.ev('Tip("target")'), fault(w)), ('colour: hidden', None))
w.run('hideTip = nil level.target = SECRET')
check('9 a hidden level: ElvUI\'s own rule is asked, and nothing of ours counts with it', (w.ev('(select(2, NS.Levels.Read("target")))'), fault(w)), (False, None))
w.run('level.target = -1 IMPOSSIBLE_DIFFICULTY_COLOR = nil QuestDifficultyColors = nil')
check('9 a client without such a colour: as ElvUI has it', (w.ev('Frame("target")'), fault(w)), (NAME + 'grey ??', None))
w = on()
w.run('printed = {}')
w.slash('levels')
check('9 /bhud levels says so', said(w, "one the game holds back is red on ElvUI's target frame and tooltip too"), True)
for name, extra, has, line in (('no unit frames', 'noFrames = true ', ('grey', 'red'), "red on ElvUI's tooltip too"), ('no tooltip', 'noTip = true ', ('red', 'grey'), "red on ElvUI's target frame too")):
    w = on(extra, 'if noFrames then ElvUI[1].oUF = { objects = {} } end level.target = -1')
    w.run('printed = {}')
    w.slash('levels')
    w.slash('levels off')
    w.slash('levels on')
    check('9 an ElvUI with %s: the other one is right all the same, no fault' % name, (w.ev('Frame("target")'), w.ev('Tip("target")'), said(w, line), fault(w)), (NAME + has[0] + ' ??', 'colour: %s ?? Tauren' % has[1], True, None))
before = dumped(w, 'ElvDB')
w.run('for l = -1, 60 do level.target = l if l ~= 0 then Frame("target") Tip("target") end end')
check("9 nothing of it is written to ElvUI's saved settings", dumped(w, 'ElvDB') == before, True)

w = on('noCast = true ')
w.run('E1 = Meet("ENEMY_PLAYER", 22)')
check('8 an ElvUI that places it another way: the level is there all the same', (w.ev('See(E1)'), fault(w)), ('red 22', None))
finish()
