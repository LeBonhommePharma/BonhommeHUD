"""BonhommeHUD 1.31.0: what you can take off and the buffs you cast, on your party and raid frames (Party.lua, /bhud party).

In a dungeon the game draws friendly
nameplates itself and lets no addon near them, but ElvUI's party frames stay open there.
What each frame would show is worked out by tests/plates_model.py, by the client's own rules. Nothing here has been seen in the
running game. Exit 1 when a check fails."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime  # noqa: E402
from bhud_mock import MOCK, check, finish, HERE  # noqa: E402
from plates_model import GAME  # noqa: E402

ADDON = os.path.join(HERE, '..', 'addons', 'BonhommeHUD')
if os.path.isdir(os.path.join(HERE, 'BonhommeHUD')):
    ADDON = os.path.join(HERE, 'BonhommeHUD')
TOC = open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua', 'Uniform.lua', 'Plates.lua', 'Party.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() if os.path.isfile(os.path.join(ADDON, n)) else 'local _ = ...' for n in FILES}
U = 'ElvUI[1].db.unitframe.units.'
P = U + 'party.'
CD = 'ElvUI[1].db.cooldown.unitframe.override.party.'
LISTS = 'ElvUI[1].global.unitframe.aurafilters'
ALL = 'deep(ElvUI[1].db) .. deep(ElvUI[1].global)'


class World:
    def __init__(self, setup='', elvui=True, saved='', clazz='PRIEST', login=True):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute('fighting = false function InCombatLockdown() return fighting end function IsInInstance() return false, "none" end function IsResting() return false end')
        self.lua.execute(GAME if elvui else 'ElvUI, ElvDB = nil, nil')
        self.lua.execute('units.player.class = "%s"' % clazz)
        self.before = self.ev(ALL) if elvui else ''
        self.dbBefore = self.ev('deep(ElvUI[1].db)') if elvui else ''
        for code in (saved, setup):
            if code:
                self.lua.execute(code)
        self.lua.execute('NS = {}')
        for name in FILES:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        if login:
            self.login()

    def login(self):
        self.clear()
        for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
            self.fire(e, 'BonhommeHUD')
        self.advance(12)

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, t): self.clear(); self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)
    def said(self, t): return bool(self.lua.globals().said(t))
    def text(self): return self.ev('table.concat(printed, "\\n")')
    def clear(self): self.lua.execute('printed = {}')

    def member(self, auras, unit='party'):
        t = self.ev('Member')(unit, self.ev('{ ' + ', '.join(auras) + ' }'))
        return (t.auras, t.debuffs, t.buffs)


def aura(name, id, lasts, **k):
    return '{ name = "%s", id = %d, lasts = %d%s }' % (name, id, lasts, ''.join(', %s = true' % w for w, v in k.items() if v))


PLAGUE = aura('disease', 3429, 60, canRemove=True, dispel=True)
FEVER = aura('second disease', 8600, 40, canRemove=True, dispel=True)
CURSE = aura('curse', 1714, 30, dispel=True)
WOUND = aura('wound', 13218, 15)
POLY = aura('Polymorph', 118, 20, cc=True, canRemove=True, dispel=True)
SAP = aura('Sap', 6770, 45, cc=True)
MY_SHIELD = aura('my shield', 592, 30, helpful=True, mine=True)
MY_RENEW = aura('my Renew', 139, 15, helpful=True, mine=True)
MY_FORT = aura('my Fortitude', 1244, 1800, helpful=True, mine=True)
FORT = aura('Fortitude', 1244, 1700, helpful=True)
MY_MIGHT = aura('my Might', 19834, 300, helpful=True, mine=True)
KINGS = aura('Kings', 20217, 300, helpful=True)
MY_TOTEM = aura('my Strength', 8076, 0, helpful=True, mine=True)
RIPTIDE = aura('Riptide', 408521, 15, helpful=True)
WALL = aura('Shield Wall', 871, 10, helpful=True, big=True)
BOP = aura('Protection', 1022, 8, helpful=True, ext=True)
REJUV = aura('Rejuvenation', 774, 12, helpful=True)
FORM = aura('my Shadowform', 15473, 0, helpful=True, mine=True)
FIRE = aura('my Inner Fire', 588, 600, helpful=True, mine=True)
FOOD = aura('my food', 19705, 900, helpful=True, mine=True)
MOTW = aura('Mark of the Wild', 1126, 1800, helpful=True)
STANCE = aura('Stance', 2457, 0, helpful=True)

print('== 0. the file')
check('the .toc loads Party.lua after Plates.lua and before the self-check', 0 < TOC.find('\nPlates.lua') < TOC.find('\nParty.lua') < TOC.find('\nCheck.lua'), True)
w = World(login=False)
check('it is there', w.ev('type(NS.Party)'), 'table')
if w.ev('type(NS.Party)') != 'table':
    finish()

print("== 1. before: ElvUI's own frames, as they are in LP's profiles")
check('a friend with a disease, a curse, a sap and Fortitude: a row of debuffs, no buff', w.member([PLAGUE, CURSE, SAP, FORT]), ('', 'disease, Sap, curse', ''))

print('== 2. the first login puts it on by itself')
w.login()
check('one line in the chat, with the way back', (w.said('party frames'), w.said('/bhud party off'), sum('party frames' in str(l) for l in w.text().split('\n'))), (True, True, 1))
calls = w.ev('updateAll')
now = w.ev(ALL)
w.login()
check('the login after says and changes nothing', (w.said('party frames'), w.ev('updateAll') - calls, w.ev(ALL) == now), (False, 0, True))

print('== 3. the priest')
check('the disease you can cure is on the portrait, once; the rest in the first line, what stops them first',
      w.member([CURSE, PLAGUE, SAP, WOUND])[:2], ('disease', 'Sap, curse, wound'))
check('one icon there and never two: a second would land on the face of the next one', w.member([PLAGUE, FEVER])[0].count(','), 0)
check('nothing to take off: the portrait is clear', w.member([CURSE, WOUND])[0], '')
check('a polymorph you can take off: on the portrait, and with its time where crowd control always is', w.member([POLY])[:2], ('Polymorph', 'Polymorph'))
check('behind another one it is not lost', w.member([PLAGUE, POLY])[1], 'Polymorph')
check('second line: yours first, what ends soonest before; then the saves, your class\'s from others, shields and heals',
      w.member([FORT.replace('1244', '1245'), REJUV, BOP, WALL, MY_FORT, MY_RENEW, MY_SHIELD])[2], 'my Renew, my shield, my Fortitude, Shield Wall, Protection, Fortitude, Rejuvenation')
check('what you cannot cast and what nobody presses stays off', w.member([MOTW, STANCE, KINGS])[2], '')
check('on your own frame: not your form, your armour or your food, which are beside the minimap', w.member([FORM, FIRE, FOOD, MY_FORT])[2], 'my Fortitude')

print('== 4. three characters, one profile')
w.run('units.player.class = "PALADIN"')
w.login()
check('the paladin logs in: blessings, from you and from others; Fortitude is the priest\'s', w.member([MY_MIGHT, KINGS, FORT])[2], 'my Might, Kings')
check('and nothing is said', w.said('party frames'), False)
w.run('units.player.class = "SHAMAN"')
w.login()
check('the shaman: totems, Riptide', w.member([MY_TOTEM, RIPTIDE, KINGS])[2], 'my Strength, Riptide')
w.run('units.player.class = "PRIEST"')
w.login()
check('the priest again', w.member([MY_FORT, KINGS])[2], 'my Fortitude')

print('== 5. raid frames, a dungeon group of six or more, a battleground')
for unit in ('raid1', 'raid2', 'raid3'):
    check('%s: the one you can take off, no rows, ElvUI\'s small squares for your buffs stay' % unit,
          (w.member([PLAGUE, FEVER, CURSE, MY_FORT], unit), w.ev(U + unit + '.buffIndicator.enable')), (('disease', '', ''), True))
check('party: the squares are off, the icons say the same', w.ev(P + 'buffIndicator.enable'), False)
check("ElvUI's own tint of the health bar stays", w.ev(P + 'debuffHighlight.enable'), True)

print('== 6. where the icons are: every one beside its own friend')
GROW = {'UP': 'BOTTOM', 'DOWN': 'TOP', 'RIGHT': 'LEFT', 'LEFT': 'RIGHT'}


def boxes(w, unit, row, n):
    """the first n icons of a row as (left, top, right, bottom), from the frame's top left corner, down is plus; by ElvUI's rules"""
    g = lambda k, u=U + unit + '.': w.ev(u + k)
    r = row + '.'
    fw, fh = g('width'), g('height') + (g('infoPanel.height') if g('infoPanel.enable') else 0)
    per, size, gap = g(r + 'perrow'), g(r + 'sizeOverride'), g(r + 'spacing')
    tall = size if g(r + 'keepSizeRatio') else g(r + 'height')
    at, gx, gy = g(r + 'anchorPoint'), g(r + 'growthX'), g(r + 'growthY')
    assert g(r + 'attachTo') == 'FRAME' and at in ('TOPLEFT', 'TOPRIGHT', 'BOTTOMRIGHT')
    x0 = (fw if 'RIGHT' in at else 0) + g(r + 'xOffset')
    y0 = (fh if 'BOTTOM' in at else 0) - g(r + 'yOffset')
    out = []
    for i in range(n):
        x, y = x0 + (i % per) * (size + gap), i // per * (tall + gap)
        assert gx == 'RIGHT'
        out.append((x, y0 + y, x + size, y0 + y + tall) if gy == 'DOWN' else (x, y0 - y - tall, x + size, y0 - y))
    return out


check('the portrait is covered whole: 34 x 38', boxes(w, 'party', 'auras', 1), [(0, 0, 34, 38)])
check('it lets the mouse through, for a click or a macro at your cursor', w.ev(P + 'auras.clickThrough'), True)
deb, buf = boxes(w, 'party', 'debuffs', 5), boxes(w, 'party', 'buffs', 5)
check('two lines right of the frame, the debuffs above, the buffs below, one clear of the other', (deb[0][1] >= 0, deb[0][3] <= buf[0][1], buf[0][3] <= 38), (True, True, True))
check('they start beside the frame and take no more room than the old row did (96)', (130 <= deb[0][0] <= 134, max(b[2] for b in deb + buf) - 130 <= 96), (True, True))
many = boxes(w, 'party', 'debuffs', 10) + boxes(w, 'party', 'buffs', 10)
check('even ten and ten stay beside their own friend, 3 above the next one', (min(b[1] for b in many) >= 0, max(b[3] for b in many) <= 38 + 3), (True, True))
check('the numbers on the small icons are small too, those on the portrait are not', [w.ev(CD + k) for k in ('debuffs.enable', 'debuffs.fontSize', 'buffs.enable', 'buffs.fontSize', 'auras.enable')], [True, 10, True, 10, False])
size = w.ev(P + 'buffs.sizeOverride')
for row in ('debuffs', 'buffs'):
    hid, below = w.ev('Hidden')('unitframe', 'party', row, size)
    check("%s, %d wide: the time sits on the icon's bottom edge, hides a quarter of it at most and hangs 2 below it at most" % (row, size), (hid <= 25, below <= 2), (True, True))
for unit, fw, fh in (('raid1', 76, 34), ('raid2', 82, 38), ('raid3', 82, 24)):
    b = boxes(w, unit, 'auras', 1)[0]
    check('%s: at its left end, as tall as the frame, a third of its width at most' % unit, (b[0], b[1], b[3], b[2] <= fw / 3 + 1, b[2] >= 14), (0, 0, fh, True, True))
v = World(setup=P + 'portrait.enable = false ' + P + 'height = 99 ' + P + 'width = 401')
b = boxes(v, 'party', 'auras', 1)[0]
check('a tall frame without a portrait: a square of 36 in its corner', b, (0, 0, 36, 36))
v = World(setup=P + 'height = 40 ' + P + 'portrait.width = 40 ' + P + 'width = 200')
check('the television one: 40 x 40, lines of 19', (boxes(v, 'party', 'auras', 1), v.ev(P + 'buffs.sizeOverride')), ([(0, 0, 40, 40)], 19))

print('== 7. /bhud party, off and on')
w.slash('party')
check('it says what the frames show and that it is on', all(w.said(x) for x in ('on (Bonhomme-Mac)', 'portrait', 'raid', '/bhud party off')), True)
check('and changes nothing', w.ev(ALL) == now, True)
w.slash('party off')
check('off: every setting as it was before, the lists gone', w.ev(ALL) == w.before, True)
check('said in one line', w.said('party frames'), True)
w.login()
check('the next login leaves it off', (w.ev(ALL) == w.before, w.said('party frames')), (True, False))
w.slash('party off')
check('off twice says there is nothing to undo', w.said('nothing to undo'), True)
w.slash('party on')
check('on again', (w.ev(ALL) == now, w.member([PLAGUE])[0]), (True, 'disease'))
w.slash('party on')
check('on twice changes nothing and says so', w.said('already on'), True)
w.slash('party what')
check('a word it does not know: the usage', w.said('usage: /bhud party'), True)

print('== 8. what you change yourself')
c = World()
c.run(P + 'buffs.sizeOverride = 24 ' + P + 'buffs.filterLists.group5.enable = false')
c.login()
check('a size or a filter you changed in ElvUI stays from login to login', (c.ev(P + 'buffs.sizeOverride'), c.ev(P + 'buffs.filterLists.group5.enable')), (24, False))
c.run('units.player.class = "PALADIN"'); c.login()
check('... and with another character only the class\'s own list changes', (c.ev(P + 'buffs.sizeOverride'), c.member([KINGS])[2]), (24, 'Kings'))
c.run(LISTS + ' = { Blacklist = { type = "Blacklist", spells = {} }, Whitelist = { type = "Whitelist", spells = {} } }'); c.login()
check("lists that ElvUI's own reset threw away are back", c.member([KINGS, MOTW, STANCE])[2], 'Kings')

print('== 9. a fight, a battleground')
f = World(setup='fighting = true')
check('a login in a fight changes nothing', (f.ev(ALL) == f.before, f.said('party frames')), (True, False))
f.run('fighting = false'); f.fire('PLAYER_REGEN_ENABLED'); f.advance(5)
check('and it goes on when the fight ends', (f.member([PLAGUE])[0], f.said('party frames')), ('disease', True))
f.run('fighting = true'); f.slash('party off')
check('typed in a fight: it says so and changes nothing', (f.said('you are in a fight'), f.member([PLAGUE])[0]), (True, 'disease'))
g = World(setup='restricted = true')
check('a login into a battleground changes nothing there', g.ev(ALL) == g.before, True)
g.run('restricted = false'); g.fire('PLAYER_ENTERING_WORLD'); g.advance(12)
check('and it goes on when you leave', g.member([PLAGUE])[0], 'disease')

print('== 10. other profiles')
o = World()
o.run('current = "Mine" ElvDB.profiles["Mine"] = PlateProfile() ElvUI[1].db = ElvDB.profiles["Mine"]')
o.login()
check('a profile that is not one of ours is left alone at a login', (o.ev('current'), o.ev(P + 'auras.enable'), o.said('party frames')), ('Mine', False, False))
o.slash('party on')
check('... and takes it when you ask', o.member([PLAGUE])[0], 'disease')
n = World(elvui=False)
n.slash('party'); a = n.said('ElvUI is not loaded'); n.slash('party on')
check('without ElvUI: it says so, no error', (a, n.said('ElvUI is not loaded'), n.ev('NS.Party.lastError')), (True, True, None))
m = World(setup=P + 'buffs.filterLists = nil')
check('an ElvUI without these filters: nothing is changed, nothing is said at the login', (m.ev(P + 'auras.enable'), m.said('party frames')), (False, False))
m.slash('party on')
check('... and typed, it names what is missing', m.said('does not have'), True)
r = World(setup=U + 'raid3 = nil')
check('a frame this ElvUI does not have is passed over, the others get it', (r.member([PLAGUE])[0], r.member([PLAGUE], 'raid1')[0]), ('disease', 'disease'))
r.slash('party off')
check('... and off is still exact', r.ev(P + 'auras.enable'), False)
k = World()
k.run('''local function copy(t) local o = {} for a, b in pairs(t) do o[a] = type(b) == "table" and copy(b) or b end return o end
  ElvDB.profiles["Bonhomme-S8"] = copy(ElvDB.profiles[current]) current = "Bonhomme-S8" ElvUI[1].db = ElvDB.profiles[current]''')
k.login()
check('a profile copied from one that has it, like the 4K one: nothing to say', (k.member([PLAGUE])[0], k.said('party frames')), ('disease', False))
k.slash('party off')
check('... off works there too, to what was there before', k.ev('deep(ElvUI[1].db)') == k.dbBefore, True)
check('... and until you log in on it the first profile keeps its icons and its lists', (k.ev('ElvDB.profiles["Bonhomme-Mac"].unitframe.units.party.auras.enable'), k.ev(LISTS + '["Bonhomme Saves"] ~= nil')), (True, True))

k.run('current = "Bonhomme-Mac" ElvUI[1].db = ElvDB.profiles[current]')
k.login()
check('... then it is off there too, said once: off is off on every screen', (k.ev('deep(ElvUI[1].db)') == k.dbBefore, k.said('party frames off (Bonhomme-Mac)'), k.ev(LISTS + '["Bonhomme Saves"]')), (True, True, None))
k.slash('party on')
k.run('current = "Bonhomme-S8" ElvUI[1].db = ElvDB.profiles[current]')
k.login()
check('... and on again on one brings it to the other at its login', k.member([PLAGUE])[0], 'disease')

print('== 11. beside the icons on nameplates')
b = World()
b.slash('plates on')
both = b.ev(ALL)
b.slash('plates off')
check('/bhud plates off leaves the party frames and the lists they use', (b.member([MY_FORT])[2], b.ev(LISTS + '["Bonhomme Saves"] ~= nil')), ('my Fortitude', True))
b.slash('plates on')
check('... on again: as before', b.ev(ALL) == both, True)
b.slash('party off')
check('/bhud party off leaves the nameplates', b.ev('Plate')('FRIENDLY_PLAYER', b.ev('{ ' + MY_FORT + ' }')).buffs, 'my Fortitude')
b.slash('plates off')
check('both off: everything as it was', b.ev(ALL) == b.before, True)

print('== 12. what it costs')
q = World()
check('one event, a login (and the end of a fight that was in its way); nothing on every frame', q.ev('''(function() local ev, up = {}, 0
  for e in pairs(NS.Party.frame.ev) do ev[#ev + 1] = e end if NS.Party.frame.scripts.OnUpdate then up = 1 end table.sort(ev) return table.concat(ev, ",") .. " " .. up end)()'''), 'PLAYER_ENTERING_WORLD 0')
q.run('n0 = delivered fire("UNIT_AURA", "party1") fire("GROUP_ROSTER_UPDATE")')
check('an aura on a friend wakes nothing here: the game draws these icons', q.ev('delivered - n0') <= 1, True)
check('nothing failed in all of the above', [t.ev('NS.Party.lastError and NS.Party.lastError.text') for t in (w, v, c, f, g, o, n, m, r, k, b, q)], [None] * 12)

print('== 13. from 1.31.0, whose numbers stood in the middle of the icons')
o = World()
MID = CD + 'buffs.position = "CENTER" ' + CD + 'buffs.offsetY = 0 ' + CD + 'debuffs.position = "CENTER" ' + CD + 'debuffs.offsetY = 0 '
FORGET = 'BonhommeHUDDB.partyOn["Bonhomme-Mac"] = "1.31.0" for _, r in ipairs({ "buffs", "debuffs" }) do for _, k in ipairs({ "position", "offsetY" }) do BonhommeHUDDB.partyPrev["Bonhomme-Mac"]["cooldown.unitframe.override.party." .. r .. "." .. k] = nil end end '
o.run(MID + FORGET + P + 'buffs.sizeOverride = 21')
o.login()
check('the first login moves them down, and leaves the size you changed', (o.ev(CD + 'buffs.position'), o.ev(CD + 'debuffs.position'), o.ev(P + 'buffs.sizeOverride')), ('BOTTOM', 'BOTTOM', 21))
check('and says nothing: the nameplates\' line tells it', o.said('party frames'), False)
o.slash('party off')
check('off is still everything from before 1.31.0', o.ev(ALL) == o.before, True)
o = World()
o.run(MID + FORGET + CD + 'buffs.fontSize = 13')
o.login()
check('a number you made larger yourself is left alone, place and all', (o.ev(CD + 'buffs.position'), o.ev(CD + 'debuffs.position')), ('CENTER', 'BOTTOM'))

finish()
