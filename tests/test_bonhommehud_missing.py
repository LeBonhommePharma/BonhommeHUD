"""BonhommeHUD 1.32.0: a faded icon on a friend for the buff they do not have and you can cast (Missing.lua, /bhud missing).

The game never tells an addon what is on somebody else in a fight, so nothing here asks. A row of the game's own that takes that
one buff is one unit wide when it is empty and an icon wide when it is not; the faded icon hangs from its edge inside a window as
large as itself, so the buff, when it comes, pushes the faded icon out of the window. tests/aura_mock.py gives the rows their
sizes by the client's rules; this file works out what is left in each window. Not seen in the running game. Exit 1 on a failure.
1.37.2: section 5 plays the party frames of a fresh ElvUI on Forever, where the row of buffs is off. FRESH (elvui_code.py) has
the values; test_bonhommehud_elvui_code.py reads them in ElvUI's own defaults and sets the rows up with ElvUI's own code."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aura_mock import AURAS  # noqa: E402
from bhud_mock import check, finish  # noqa: E402
from elvui_code import FRESH  # noqa: E402
from s8_mock import s8, said, world  # noqa: E402

GAME = AURAS + r'''
friends.party1, friends.party2, friends.party3, friends.party4, friends.target = true, true, true, true, true
known = { [1243] = true, [1244] = true }          -- Power Word: Fortitude, two ranks
C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end }
C_Spell = C_Spell or {}
function C_Spell.GetSpellTexture(id) return "icon" .. id end
group = { party1 = "WARRIOR", party2 = "MAGE", party3 = "PALADIN", party4 = "ROGUE" }
for u, c in pairs(group) do units[u] = { exists = true, visible = true, class = c } end
units.target = { exists = false }
gone, dead, players = {}, {}, { target = true }
function IsInGroup() return next(group) ~= nil end
function IsInRaid() return raid or false end
function UnitIsConnected(u) return not gone[u] end
function UnitIsDeadOrGhost(u) return dead[u] or false end
function UnitIsPlayer(u) return players[u] or group[u] ~= nil or u == "player" end
function UnitCanAssist(_, u) return friends[u] == true end
-- ElvUI's party frames: a button for each, with its own rows of buffs and debuffs. A row that is off is hidden, never filled and never given a
-- size, so nothing that hangs from it is taken for seen here. Unless a test says otherwise the buffs are on and right of the frame, as /bhud party has them
PARTY = PARTY or { growthDirection = "UP_RIGHT", buffs = { enable = true, hung = "BOTTOMLEFT" }, debuffs = { enable = true, hung = "TOPLEFT", size = 20 } }
UF = {}
function UF:Configure_Auras(b, which) local row, db = b[which], b.db[which:lower()] row.db, row.initialAnchor, row.size = db, db.hung, db.size if db.enable then row:Show() else row:Hide() end end
do local E = ElvUI[1] local was = E.GetModule function E:GetModule(name, ...) if name == "UnitFrames" and not noFrames then return UF end if was then return was(self, name, ...) end end end
function Options() for i = 1, 5 do for _, which in ipairs({ "Buffs", "Debuffs" }) do UF:Configure_Auras(_G["ElvUF_PartyGroup1UnitButton" .. i], which) end end end
ElvUF_Party = CreateFrame("Frame", "ElvUF_Party")
for i = 1, 5 do
  local b = CreateFrame("Button", "ElvUF_PartyGroup1UnitButton" .. i, ElvUF_Party)
  -- the unit is an attribute, written by the client's group header; ElvUI's own copy is __unit, and there is no field "unit"
  function b:GetAttribute(k) if k == "unit" then return self.hold end end
  b.hold = i == 1 and "player" or group["party" .. (i - 1)] and "party" .. (i - 1) or nil
  b.__unit = b.hold
  b.Buffs, b.Debuffs, b.db, b.unitframeType = CreateFrame("Frame", nil, b), CreateFrame("Frame", nil, b), PARTY, "party"
  if not b.hold then b:Hide() end
end
Options()
plates = {}
C_NamePlate = { GetNamePlateForUnit = function(u) if u == nil then error("no unit") end return plates[u] end }
function Plate(u) local p = { unitFrame = CreateFrame("Button", nil) } p.unitFrame.frameType = "FRIENDLY_PLAYER" p.unitFrame.Buffs = CreateFrame("Frame", nil, p.unitFrame) p.unitFrame.AuraContainer = { Buffs = CreateFrame("Frame", nil, p.unitFrame) } p.unitFrame.AuraContainer.Buffs.db, p.unitFrame.AuraContainer.Buffs.initialAnchor = { enable = not plateRowOff }, "BOTTOMLEFT" plates[u] = p return p end
function buff(id, more) local a = { name = tostring(id), id = id, helpful = true, lasts = 1800 } for k, v in pairs(more or {}) do a[k] = v end return a end
-- left and right edge of a piece, counted from the holder's left edge; rows have the width the client gives them
function Edge(f, holder)
  if f == holder then return 0, 0 end
  local p = f.points[1]
  local L, R = Edge(p[2], holder)
  local x = (p[3]:find("LEFT") and L or R) + (p[4] or 0)
  local w = f.order and select(2, f:Now()) or f.w
  if p[1]:find("LEFT") then return x, x + w end
  return x - w, x
end
-- what can be seen of each faded icon of a mark: its name and where it starts, when all of it is inside its window
function Seen(mark)
  if not mark or not mark.holder.shown or not (mark.holder.parent == nil or mark.holder.parent.shown) then return "" end
  local from = mark.holder.points[1][2]
  if type(from.db) == "table" and from.db.enable == false then return "nothing: hung from a row that is off" end
  local out = {}
  for _, s in ipairs(mark.slots) do
    local wl, wr = Edge(s.window, mark.holder)
    local l, r = Edge(s.icon, mark.holder)
    local a, b = math.max(wl, l), math.min(wr, r)
    if not s.window.clips then error("the window does not cut") end
    if b - a > 0.01 then out[#out + 1] = s.name .. "@" .. a .. (math.abs((b - a) - s.window.w) < 1.01 and "" or " cut") end
  end
  return table.concat(out, ", ")
end
do local m = getmetatable(UIParent) local make = CreateFrame function CreateFrame(...) local f = make(...) function f:SetClipsChildren(v) self.clips = v end return f end end
'''
MARK = 'NS.Missing.frames[%d]'


def on(extra='', clazz='PRIEST'):
    w = s8(GAME + 'units.player.class = "%s" ' % clazz + extra)
    w.advance(6)
    return w


def seen(w, i):
    return w.ev('Seen(NS.Missing.frames[%d])' % i)


def plate(w, u):
    return w.ev('Seen(NS.Missing.On("%s"))' % u)


FORT = 'Power Word: Fortitude'
print('== 1. the party frames')
w = on()
check('1 nobody has Fortitude: a faded one beside each of the five, right after their buffs', [seen(w, i) for i in range(1, 6)], [FORT + '@0'] * 5)
w.run('auras.party1 = { buff(1244) }')
check('1 the one you cast it on: gone at once, no message from the game needed', [seen(w, i) for i in (1, 2, 3)], [FORT + '@0', '', FORT + '@0'])
w.run('auras.party2 = { buff(10938) } auras.party3 = { buff(21562) } auras.party4 = { buff(1126) }')
check('1 any rank and the group prayer count, whoever cast them; a druid\'s Mark does not', [seen(w, i) for i in (3, 4, 5)], ['', '', FORT + '@0'])
w.run('auras.party1 = {}')
check('1 it runs out: the faded one is back', seen(w, 2), FORT + '@0')
p = w.ev('(function() local m = NS.Missing.frames[2] local q = m.holder.points[1] return ("%s %s %s %d"):format(q[1], q[2] == ElvUF_PartyGroup1UnitButton2.Buffs and "their buffs" or "?", q[3], q[4]) end)()')
check('1 it hangs from the end of the row of buffs', p, 'BOTTOMLEFT their buffs BOTTOMRIGHT 2')
for side, size, want in (('BOTTOMLEFT', 14, 'BOTTOMLEFT BOTTOMRIGHT 14'), ('LEFT', 22, 'LEFT RIGHT 22'), ('TOPLEFT', 80, 'TOPLEFT TOPRIGHT 26'), ('CENTER', None, 'LEFT RIGHT 18')):
    x = on('ElvUF_PartyGroup1UnitButton2.Buffs.initialAnchor = "%s" ElvUF_PartyGroup1UnitButton2.Buffs.size = %s' % (side, size or 'nil'))
    got = x.ev('(function() local m = NS.Missing.frames[2] local q = m.holder.points[1] return ("%s %s %d"):format(q[1], q[3], m.slots[1].window.w) end)()')
    check('1 a row that starts %s, icons of %s: the mark stands level with them, as large' % (side, size), got, want)
check('1 it is the grey picture of your own rank, half seen through, so nobody takes it for a buff', (w.ev(MARK % 2 + '.slots[1].icon.picture.texture'), w.ev(MARK % 2 + '.slots[1].icon.picture.desaturated'), 0.4 <= w.ev(MARK % 2 + '.slots[1].icon.alpha') <= 0.7), ('icon1244', True, True))
check('1 it lets the mouse through', w.ev(MARK % 2 + '.slots[1].icon.mouse'), False)
check('1 every piece that hangs from a row of the game is made for it', w.ev('''(function() local m = NS.Missing.frames[2] for _, f in ipairs({ m.holder, m.slots[1].window, m.slots[1].icon, m.slots[1].row }) do
  if not (f.template or ""):find("DisableUntrustedLayoutScriptsTemplate") then return false end end return true end)()'''), True)

print('== 2. who is asked for what')
w.run('dead.party4 = true gone.party1 = true units.party3.visible = false'); w.advance(3)
check('2 dead, away or too far for the game to say: nothing', [seen(w, i) for i in (2, 4, 5)], ['', '', ''])
w.run('dead, gone = {}, {} units.party3.visible = true auras = {}'); w.advance(3)
check('2 ... and back with them', [seen(w, i) for i in (2, 4, 5)], [FORT + '@0'] * 3)
w = on('known[14752] = true')
check('2 a priest with Divine Spirit: two side by side for who has mana, one for who has not', [seen(w, i) for i in (2, 3)], [FORT + '@0', FORT + '@0, Divine Spirit@19'])
w.run('auras.party2 = { buff(1244) }')
check('2 one of two is there: the other closes the gap', seen(w, 3), 'Divine Spirit@0')
w.run('auras.party2 = { buff(27681) }')
check('2 the other way round', seen(w, 3), FORT + '@0')
w.run('auras.party2 = { buff(1244), buff(27681) }')
check('2 both: nothing', seen(w, 3), '')
w = on('known = { [19740] = true, [19742] = true }', 'PALADIN')
check('2 the paladin: Wisdom for who has mana, Might for the others', [seen(w, i) for i in (2, 3)], ['Blessing of Might@0', 'Blessing of Wisdom@0'])
w.run('auras.party1 = { buff(20217, { mine = true }) } auras.party2 = { buff(19742) }')
check('2 a blessing of yours, whichever, is enough; one from another paladin is not yours', [seen(w, i) for i in (2, 3)], ['', 'Blessing of Wisdom@0'])
w = on('known = { [19740] = true }', 'PALADIN')
check('2 before you know Wisdom: Might for all', seen(w, 3), 'Blessing of Might@0')
w = on('known = {}', 'SHAMAN')
w.slash('missing')
check('2 the shaman has no buff to give: nothing is made, and it says so', (w.ev('#NS.Missing.frames'), w.ev('#containers') - w.ev('NS.Effects.row and 1 or 0'), said(w, 'no such buff')), (0, 0, True))
w = on('known = {}')
check('2 a priest who has not learnt it: nothing', [seen(w, i) for i in (1, 2)], ['', ''])
w.run('known[1243] = true'); w.fire('SPELLS_CHANGED'); w.advance(5)
check('2 ... the day it is learnt', seen(w, 2), FORT + '@0')

print('== 3. nameplates: your group and your target, never a crowd')
w = on('Plate("party1") Plate("target") plates.nameplate9 = plates.target Plate("nameplate3")')
check('3 a member of your group: on the plate too', plate(w, 'party1'), FORT + '@0')
check('3 it hangs from the end of the plate\'s own row of buffs', w.ev('NS.Missing.On("party1").holder.points[1][2] == plates.party1.unitFrame.AuraContainer.Buffs'), True)
check('3 no target: nothing', plate(w, 'target'), '')
w.run('units.target = { exists = true, visible = true, class = "DRUID" }'); w.fire('PLAYER_TARGET_CHANGED'); w.advance(0.5)
check('3 a friendly player you target: there', plate(w, 'target'), FORT + '@0')
w.run('auras.target = { buff(1244) }')
check('3 ... who has it: nothing', plate(w, 'target'), '')
w.run('swap("target", {}) units.target.class = "WARRIOR"'); w.fire('PLAYER_TARGET_CHANGED'); w.advance(0.5)
check('3 from one friend with it straight to another without: the mark is of the new one', plate(w, 'target'), FORT + '@0')
w.run('swap("target", {})')
w.run('friends.target = nil'); w.fire('PLAYER_TARGET_CHANGED'); w.advance(0.5)
check('3 an enemy: nothing', plate(w, 'target'), '')
w.run('friends.target = true players.target = nil'); w.fire('PLAYER_TARGET_CHANGED'); w.advance(0.5)
check('3 a guard or a beast: nothing', plate(w, 'target'), '')
w.run('plates.party1 = nil'); w.fire('NAME_PLATE_UNIT_REMOVED', 'nameplate1'); w.advance(0.5)
check('3 a plate that goes takes its mark along', plate(w, 'party1'), '')
w.run('Plate("party1")'); w.fire('NAME_PLATE_UNIT_ADDED', 'nameplate2'); w.advance(0.5)
check('3 and one that comes gets it', plate(w, 'party1'), FORT + '@0')
c = on('group = {} plates = {} for i = 1, 5 do _G["ElvUF_PartyGroup1UnitButton" .. i].hold = nil _G["ElvUF_PartyGroup1UnitButton" .. i]:Hide() end')
c.run('asked = 0 local f = C_NamePlate.GetNamePlateForUnit C_NamePlate.GetNamePlateForUnit = function(u) asked = asked + 1 return f(u) end')
for i in range(300):
    c.fire('NAME_PLATE_UNIT_ADDED', 'nameplate%d' % (i % 40 + 1)); c.advance(0.01)
check('3 alone in a crowded capital, three hundred plates come and go: not one question asked', c.ev('asked'), 0)
c.run('units.target = { exists = true, visible = true, class = "DRUID" } Plate("target")'); c.fire('PLAYER_TARGET_CHANGED'); c.advance(1); c.run('asked = 0')
for i in range(300):
    c.fire('NAME_PLATE_UNIT_ADDED', 'nameplate%d' % (i % 40 + 1)); c.advance(0.01)
check('3 with a friendly target: a handful a second at most, for three seconds of it', c.ev('asked') <= 40, True)

print('== 4. off, on, a fight, what is not there')
w = on('Plate("party1")')
w.slash('missing off')
check('4 off: none anywhere, told in one line', ([seen(w, i) for i in (1, 2)], plate(w, 'party1'), said(w, '/bhud missing on')), (['', ''], '', True))
w.login(); w.advance(8)
check('4 and at the next login', (seen(w, 2), w.ev('BonhommeHUDDB.missingOff')), ('', True))
w.slash('missing on'); w.advance(1)
check('4 on again', (seen(w, 2), plate(w, 'party1')), (FORT + '@0', FORT + '@0'))
w.slash('missing')
check('4 /bhud missing says what is looked for, where, and how to stop it', (said(w, 'Power Word: Fortitude'), said(w, 'your target'), said(w, '/bhud missing off')), (True, True, True))
w.slash('missing sideways'); check('4 a word it does not know', said(w, 'usage: /bhud missing'), True)
w.run('combat = true'); w.fire('GROUP_ROSTER_UPDATE'); w.fire('PLAYER_TARGET_CHANGED'); w.advance(3)
check('4 in a fight it goes on, and changes nothing the game guards there', (seen(w, 2), w.ev('denied'), w.ev('NS.Missing.lastError')), (FORT + '@0', 0, None))
w.run('ElvUF_PartyGroup1UnitButton2.hold = "party3" auras.party3 = { buff(1244) }'); w.fire('GROUP_ROSTER_UPDATE'); w.advance(1)
check('4 the group changes places in a fight: it follows', seen(w, 2), '')
g = on('known[14752] = true')
g.run('auras.party1 = { buff(1244) } group.party1 = "WARRIOR"'); g.run('swap("party1", {}) group.party1, units.party1.class = "PRIEST", "PRIEST"'); g.fire('GROUP_ROSTER_UPDATE'); g.advance(1)
check('4 a friend leaves and another takes the place: the marks are for the new one, and for the mana they have', seen(g, 2), FORT + '@0, Divine Spirit@19')
h = on('Plate("party1")')
h.run('auras.party1 = { buff(1244) }'); h.fire('NAME_PLATE_UNIT_ADDED', 'nameplate3'); h.advance(0.2); h.fire('GROUP_ROSTER_UPDATE'); h.advance(0.1); h.run('swap("party1", {})'); h.advance(1)
check('4 the frames change hands just after the news of the group, a plate in between: still the new one', (seen(h, 2), plate(h, 'party1')), (FORT + '@0', FORT + '@0'))
n = g.ev('NS.Missing.frames[2].slots[1].row.refreshed'); g.advance(30)
check('4 and nobody is looked at again without news', g.ev('NS.Missing.frames[2].slots[1].row.refreshed') - n, 0)
w.run('combat = false raid = true'); w.fire('GROUP_ROSTER_UPDATE'); w.advance(3)
check('4 in a raid the party frames are not up and there is no room on the small ones: nothing', [seen(w, i) for i in (1, 2, 3)], ['', '', ''])
w = on('combat = true')
check('4 a login in a fight: it waits', (w.ev('denied'), seen(w, 2)), (0, ''))
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED'); w.advance(4)
check('4 ... and comes when it ends', seen(w, 2), FORT + '@0')
for name, code in (('without such rows', 'noContainers = true'), ("without ElvUI's party frames", 'for i = 1, 5 do _G["ElvUF_PartyGroup1UnitButton" .. i] = nil end'), ('without nameplates', 'C_NamePlate = nil')):
    x = on(code); x.fire('PLAYER_TARGET_CHANGED'); x.fire('GROUP_ROSTER_UPDATE'); x.advance(3); x.slash('missing')
    check('4 a client %s: no fault' % name, x.ev('NS.Missing.lastError'), None)
w = on(); w.slash('revert'); w.slash('revert'); w.advance(2)
check('4 /bhud revert takes them away', seen(w, 2), '')

print('== 5. what it hangs from, on profiles that are not ours')


def party(way='UP_RIGHT', buffs=(True, 'BOTTOMLEFT', 20), debuffs=(True, 'TOPLEFT', 20), extra=''):
    row = lambda r: '{ enable = %s, hung = "%s", size = %d }' % (str(r[0]).lower(), r[1], r[2])          # noqa: E731
    return s8('PARTY = { growthDirection = "%s", buffs = %s, debuffs = %s } ' % (way, row(buffs), row(debuffs)) + GAME + 'units.player.class = "PRIEST" ' + extra)


def hangs(w, i=2, what='NS.Missing.frames[%d]', frame='ElvUF_PartyGroup1UnitButton2'):
    return w.ev('''(function() local m, b = %s, %s local q = m and m.holder.points[1] if not q then return "nowhere" end
      local on = q[2] == b and "the frame" or q[2] == b.Debuffs and "their debuffs" or (q[2] == b.Buffs or b.AuraContainer and q[2] == b.AuraContainer.Buffs) and "their buffs" or "?"
      return #m.holder.points .. ": " .. q[1] .. " on " .. on .. " " .. q[3] .. " " .. q[4] .. " " .. q[5] end)()''' % (what % i if '%' in what else what, frame))


w = party(**FRESH)
w.advance(6)
check('5 a fresh ElvUI: a faded one on each of the five', [seen(w, i) for i in range(1, 6)], [FORT + '@0'] * 5)
check('5 ... after the debuffs, which are on, level with them and as large as fits', (hangs(w), w.ev(MARK % 2 + '.slots[1].window.w')), ('1: LEFT on their debuffs RIGHT 2 0', 26))
w.run('auras.party1 = { buff(1244) }')
check('5 ... it goes when the buff is there, and only on that friend', [seen(w, i) for i in (2, 3)], ['', FORT + '@0'])
w.run('auras.party1 = {} PARTY.buffs.enable = true Options()'); w.advance(1)
check('5 the row of buffs switched on, where ElvUI has it, growing to the left: that is no end to stand at', (hangs(w), seen(w, 2)), ('1: LEFT on their debuffs RIGHT 2 0', FORT + '@0'))
w.run('PARTY.buffs.hung = "BOTTOMLEFT" Options()'); w.advance(1)
check('5 ... moved to the right of the frame, in ElvUI or by /bhud party: the mark goes to its end by itself', (hangs(w), seen(w, 2)), ('1: BOTTOMLEFT on their buffs BOTTOMRIGHT 2 0', FORT + '@0'))
w.run('PARTY.buffs.enable = false PARTY.debuffs.enable = false Options()'); w.advance(1)
check('5 ... both rows off: the frame itself', (hangs(w), seen(w, 2)), ('1: LEFT on the frame RIGHT 2 0', FORT + '@0'))
off, away = (False, 'RIGHT', 0), (True, 'RIGHT', 30)
for way, want in (('UP_RIGHT', 'LEFT on the frame RIGHT 2 0'), ('DOWN_LEFT', 'LEFT on the frame RIGHT 2 0'), ('OUT_UP_RIGHT', 'LEFT on the frame RIGHT 2 0'), ('RIGHT_UP', 'BOTTOMLEFT on the frame TOPLEFT 0 2'),
                  ('LEFT_DOWN', 'BOTTOMLEFT on the frame TOPLEFT 0 2'), ('OUT_RIGHT_UP', 'BOTTOMLEFT on the frame TOPLEFT 0 2')):
    w = party(way, off, off)
    w.advance(6)
    check('5 both rows off, a party that grows %s: %s' % (way, 'above, the next friend stands beside' if 'TOP' in want else 'beside'), (hangs(w), seen(w, 2)), ('1: ' + want, FORT + '@0'))
w = party('UP_RIGHT', off, away)
w.advance(6)
check('5 debuffs that grow away to the left: the other side is free', (hangs(w), seen(w, 2)), ('1: LEFT on the frame RIGHT 2 0', FORT + '@0'))
w = party(extra=' for i = 1, 5 do local b = _G["ElvUF_PartyGroup1UnitButton" .. i] b.Buffs, b.Debuffs, b.db = nil, nil, nil end')
w.advance(6)
check('5 an ElvUI without such rows: the frame', (hangs(w), seen(w, 2), w.ev('NS.Missing.lastError')), ('1: LEFT on the frame RIGHT 2 0', FORT + '@0', None))
w = party(extra=' noFrames = true')
w.advance(6)
check('5 an ElvUI that keeps its frames to itself: no fault, the mark is there', (seen(w, 2), w.ev('NS.Missing.lastError')), (FORT + '@0', None))
w = on('plateRowOff = true Plate("party1")')
check("5 a friend's plate with its row of buffs off: above the plate", (hangs(w, 0, 'NS.Missing.On("party1")', 'plates.party1.unitFrame'), plate(w, 'party1')), ('1: BOTTOMLEFT on the frame TOPLEFT 0 2', FORT + '@0'))
w = on('Plate("party1") plates.party1.unitFrame.AuraContainer = nil plates.party1.unitFrame.Buffs = nil')
check('5 ... or without any', plate(w, 'party1'), FORT + '@0')
w = party(**FRESH)
w.advance(6)
n = w.ev('NS.Missing.frames[2].slots[1].row.refreshed')
for _ in range(20):
    w.run('Options()')
w.advance(2)
check("5 ElvUI's options redraw the party frames twenty times: the friends are looked at once more at most", w.ev('NS.Missing.frames[2].slots[1].row.refreshed') - n <= 1, True)

print('== 6. what it costs')
w = on('Plate("party1")')
check('6 nothing runs on every frame', w.ev('NS.Missing.frame.scripts.OnUpdate'), None)
rows = w.ev('(function() local n = 0 for _, l in ipairs({ NS.Missing.frames, NS.Missing.plates }) do for _, m in pairs(l) do n = n + #m.all end end return n end)()')
loose = w.ev('(function() local n = 0 for _, c in ipairs(containers) do if c.parent == UIParent and c.name == nil then n = n + 1 end end return n end)()')
check('6 five rows for the party frames, one for a plate, and none made only to try', (rows, loose), (6, 0))
n = w.ev('#created'); w.advance(60)
check('6 a minute in a group makes nothing new', w.ev('#created') - n, 0)
finish()
