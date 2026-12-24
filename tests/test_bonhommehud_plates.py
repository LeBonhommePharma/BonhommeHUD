"""BonhommeHUD, the buffs and debuffs on players' nameplates (Plates.lua, /bhud plates) and where friendly plates show
(/bhud friendly). Mock game under Lua 5.1, no game needed. Exit 1 when a check fails.

What each plate would show is worked out by tests/plates_model.py, which follows the client's own rules for what an addon may
pick. A spell the game does not class as crowd control or as a big defensive is played here too, both ways, because only a
login can say which ones Forever classes."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, check, finish, HERE
from plates_model import GAME

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
TOC = open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua', 'Uniform.lua', 'Plates.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() if os.path.isfile(os.path.join(ADDON, n)) else 'local _ = ...' for n in FILES}
E = 'ElvUI[1].db.nameplates.units.'
F, N = E + 'FRIENDLY_PLAYER.', E + 'ENEMY_PLAYER.'
FP = 'cvars.nameplateShowFriendlyPlayers'


class World:
    def __init__(self, setup='', elvui=True, saved='', login=True):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute('resting, inside, kind = false, false, "none"  function IsResting() return resting end  function IsInInstance() return inside, kind end')
        self.lua.execute(GAME if elvui else 'ElvUI, ElvDB = nil, nil')
        if saved:
            self.lua.execute(saved)
        if setup:
            self.lua.execute(setup)
        self.lua.execute('NS = {}')
        for name in FILES:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        if login:
            self.login()

    def login(self):
        for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
            self.fire(e, 'BonhommeHUD')
        self.advance(12)

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)

    def slash(self, t):
        self.clear()
        self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)

    def said(self, t): return bool(self.lua.globals().said(t))
    def text(self): return self.ev('table.concat(printed, "\\n")')
    def clear(self): self.lua.execute('printed = {}')

    def plate(self, side, auras):
        t = self.ev('Plate')(side, self.ev('{ ' + ', '.join(auras) + ' }'))
        return (t.auras, t.debuffs, t.buffs)

    def learn(self, *ids, clazz=None):
        """what this character is and knows, as the game would say it after a visit to the trainer"""
        if clazz:
            self.run('units.player.class = "%s" known = {}' % clazz)
        for i in ids:
            self.run('known[%d] = true' % i)
        self.fire('SPELLS_CHANGED')
        self.advance(10)

    def go(self, resting=False, inside=False, kind='none'):
        """walk somewhere: the zone and the rest state change, and the addon's own second passes"""
        self.run('resting, inside, kind = %s, %s, "%s"' % (str(resting).lower(), str(inside).lower(), kind))
        self.fire('ZONE_CHANGED_NEW_AREA')
        self.advance(2)


# auras: what the game says of each (cc = it classes it as crowd control, big/ext = a big or external defensive)
POLY = '{ name = "Polymorph", id = 118, lasts = 20, cc = true, dispel = true, canRemove = true }'
GOUGE = '{ name = "Gouge", id = 1776, lasts = 4 }'                                   # not classed
STOMP = '{ name = "War Stomp", id = 20549, lasts = 2, mine = true }'                 # my own, not classed
PAIN = '{ name = "my Pain", id = 589, lasts = 18, mine = true, dispel = true }'
THEIR_PAIN = '{ name = "their Pain", id = 594, lasts = 18, dispel = true }'
HAMSTRING = '{ name = "Hamstring", id = 7372, lasts = 15 }'
SUNDER = '{ name = "Sunder", id = 7386, lasts = 30 }'
MORTAL = '{ name = "Mortal Strike", id = 12294, lasts = 10 }'
BUBBLE = '{ name = "Divine Shield", id = 642, lasts = 10, helpful = true, big = true }'
BUBBLE2 = '{ name = "Divine Shield 2", id = 1020, lasts = 12, helpful = true }'      # a rank the game does not class
BOP = '{ name = "Protection", id = 5599, lasts = 8, helpful = true, ext = true, dispel = true }'
RENEW = '{ name = "Renew", id = 6074, lasts = 15, helpful = true, dispel = true }'
FORT = '{ name = "Fortitude", id = 1244, lasts = 1800, helpful = true, dispel = true }'
SPRINT = '{ name = "Sprint", id = 2983, lasts = 15, helpful = true }'
STANCE = '{ name = "Stance", id = 2457, lasts = 0, helpful = true }'
FREEDOM = '{ name = "Freedom", id = 1044, lasts = 10, helpful = true, dispel = true }'
MOTW = '{ name = "Mark of the Wild", id = 5232, lasts = 1800, helpful = true, dispel = true }'
MIGHT = '{ name = "Might", id = 19835, lasts = 300, helpful = true, dispel = true }'
STRENGTH = '{ name = "Strength of Earth", id = 8076, lasts = 0, helpful = true }'
MY_RENEW = '{ name = "my Renew", id = 139, lasts = 15, helpful = true, dispel = true, mine = true }'
MY_NEW = '{ name = "my new spell", id = 999001, lasts = 60, helpful = true, dispel = true, mine = true }'
CASTABLE = '{ name = "a buff the game says I can cast", id = 999002, lasts = 60, helpful = true, dispel = true, canCast = true }'
SHIELD = '{ name = "Shield", id = 592, lasts = 30, helpful = true, dispel = true }'
MY_FORT = '{ name = "my Fortitude", id = 1244, lasts = 1800, helpful = true, dispel = true, mine = true }'
MY_MIGHT = '{ name = "my Might", id = 19834, lasts = 300, helpful = true, dispel = true, mine = true }'
FLAG = '{ name = "Flag", id = 23335, lasts = 0, helpful = true }'
PLAGUE = '{ name = "a disease I can cure", id = 3429, lasts = 60, dispel = true, canRemove = true }'
CURSE = '{ name = "a curse only a mage removes", id = 1714, lasts = 30, dispel = true }'
ENEMY = [POLY, GOUGE, STOMP, PAIN, THEIR_PAIN, HAMSTRING, SUNDER, MORTAL, BUBBLE, BUBBLE2, BOP, RENEW, FORT, SPRINT, STANCE]
FRIEND = [POLY, GOUGE, PLAGUE, CURSE, BUBBLE, BUBBLE2, RENEW, FREEDOM, FORT, MIGHT, MOTW, CASTABLE, MY_NEW, MY_FORT, FLAG, STANCE]
DISPEL_MAGIC, PURGE = 527, 370

print('== 0. the file')
check('the .toc loads Plates.lua after the core and before the self-check', 0 < TOC.find('\nBonhommeHUD.lua') < TOC.find('\nPlates.lua') < TOC.find('\nCheck.lua'), True)
w = World()
check('it is there', w.ev('type(NS.Plates)'), 'table')
if w.ev('type(NS.Plates)') != 'table':
    finish()

print('== 1. before: why friendly players show nothing')
check('a plate set to names only shows no icon, whatever is on the player', w.plate('FRIENDLY_PLAYER', FRIEND), ('', '', ''))

print('== 2. /bhud plates looks and changes nothing')
before = w.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)')
w.slash('plates')
check('nothing written', w.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before, True)
check('it says what each kind of plate will show', all(w.said(x) for x in ('Enemy players', 'Friendly players', 'crowd control', '/bhud plates on')), True)
check('and that they are off here', w.said('icons are off (Bonhomme-Mac)'), True)

print('== 3. /bhud plates on, enemy players, before you know a spell that takes a buff off them')
w.slash('plates on')
cc, deb, buf = w.plate('ENEMY_PLAYER', ENEMY)
check('on the right: crowd control, the ones the game does not class included', cc, 'Polymorph, Gouge, War Stomp')
check('first row, on the plate: what you put on them and nothing else', deb, 'my Pain')
check('second row: big saves, slows and healing cuts from others, what they just pressed', buf, 'Divine Shield, Protection, Mortal Strike, Hamstring, Divine Shield 2, Renew, Sprint')
check('somebody else\'s Pain, Sunder, a long Fortitude and a stance stay off', any(x in deb + buf for x in ('their', 'Sunder', 'Fortitude', 'Stance')), False)
check('an enemy with nothing on them shows nothing', w.plate('ENEMY_PLAYER', [STANCE, FORT]), ('', '', ''))

print('== 3b. an enemy\'s buffs you can take off: the day you learn Dispel Magic or Purge')
d = World()
d.slash('plates on')
was = d.plate('ENEMY_PLAYER', ENEMY)
d.clear(); d.fire('SPELLS_CHANGED'); d.advance(10)
check('a change in the spellbook that is not it changes nothing', (d.plate('ENEMY_PLAYER', ENEMY) == was, d.text()), (True, ''))
d.learn(DISPEL_MAGIC)
cc, deb, buf = d.plate('ENEMY_PLAYER', ENEMY)
check('learnt while you play: what you can dispel comes first, ending soonest first, long ones too, before saves, slows and the rest', buf,
      'Protection, Renew, Fortitude, Divine Shield, Mortal Strike, Hamstring, Divine Shield 2, Sprint')
check('your own debuffs keep the row on the plate', (cc, deb), was[:2])
check('nothing twice', len(set(buf.split(', '))) == len(buf.split(', ')), True)
check('it says so, once', (d.said('Dispel Magic'), len(d.text().split('\n'))), (True, 1))
d.clear(); d.learn(988)
check('a second rank says nothing', d.text(), '')
d.slash('plates')
check('/bhud plates says they are on and what your dispel adds', (d.said('icons are on (Bonhomme-Mac)'), d.said('Dispel Magic'), d.said('changed since')), (True, True, False))
ALONE = '{ name = "Fortitude", id = 1244, lasts = 1800, helpful = true, isStealable = true }'
check('should the game mean only a raid by "your raid can dispel": alone, its own mark on the buff still shows it, first and once', d.plate('ENEMY_PLAYER', [SPRINT, BUBBLE, ALONE])[2], 'Fortitude, Divine Shield, Sprint')
check('... and before you know the spell that mark shows nothing', w.plate('ENEMY_PLAYER', [ALONE])[2], '')
long = ['{ name = "long %d", id = %d, lasts = %d, helpful = true, dispel = true }' % (n, 900000 + n, 600 + n) for n in range(9)]
check('with more of them than the row holds, the long ones fall off, not the shield', d.plate('ENEMY_PLAYER', long + [SHIELD])[2].split(', ')[0], 'Shield')
d.slash('plates off')
check('off puts everything back from there too', d.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before, True)
d.learn(clazz='SHAMAN'); d.slash('plates on')
check('a shaman without Purge: not yet', d.plate('ENEMY_PLAYER', [FORT])[2], '')
d.learn(PURGE)
check('... with Purge: yes, and it is named', (d.plate('ENEMY_PLAYER', [FORT])[2], d.said('Purge')), ('Fortitude', True))
d.learn(clazz='PALADIN')
check('a paladin has none, whatever the others learnt', d.plate('ENEMY_PLAYER', [FORT])[2], '')
f = World(); f.slash('plates on'); f.run('combat = true'); f.learn(DISPEL_MAGIC)
check('learnt in a fight: not touched there', f.plate('ENEMY_PLAYER', [FORT])[2], '')
f.run('combat = false'); f.fire('PLAYER_REGEN_ENABLED'); f.advance(10)
check('... and done when the fight ends', f.plate('ENEMY_PLAYER', [FORT])[2], 'Fortitude')
check('... after which the end of a fight wakes nothing here', f.ev('(function() for _, x in ipairs(frames) do if x == NS.Plates.frame then return x.ev.PLAYER_REGEN_ENABLED == true end end end)()'), False)
v = World(); v.run('NS.Bless = { Trained = function(name) return name == "Dispel Magic" and known[7777777] == true end }'); v.slash('plates on'); v.learn(7777777)
check('Dispel Magic under a number this file does not know: found by its name', v.plate('ENEMY_PLAYER', [FORT])[2], 'Fortitude')
v = World(setup='C_SpellBook = nil'); v.slash('plates on'); v.fire('SPELLS_CHANGED'); v.advance(10)
check('a client that cannot say what you know: as before you know it', (v.plate('ENEMY_PLAYER', [FORT])[2], v.ev('NS.Plates.lastError')), ('', None))
v = World(setup='C_SpellBook.IsSpellKnown = function() return "secret" end issecretvalue = function(x) return x == "secret" end'); v.slash('plates on')
check('... the same for an answer the game hides', (v.plate('ENEMY_PLAYER', [FORT])[2], v.ev('NS.Plates.lastError')), ('', None))

print('== 4. friendly players, seen by a priest')
cc, deb, buf = w.plate('FRIENDLY_PLAYER', FRIEND)
check('crowd control on the right; the game does not let an addon name one it does not class', cc, 'Polymorph')
check('only the debuffs you can take off', deb, 'a disease I can cure')
check('what you cast first, whatever it is; then saves, the flag, what you could cast yourself, and shields and heals of others', buf,
      'my new spell, my Fortitude, Divine Shield, Flag, a buff the game says I can cast, Fortitude, Freedom, Divine Shield 2, Renew')
check('a paladin\'s Might, a druid\'s Mark and a stance stay off', any(x in buf for x in ('Might', 'Mark', 'Stance')), False)
check('a buff of yours that is also a heal shows once', w.plate('FRIENDLY_PLAYER', [MY_RENEW])[2], 'my Renew')
w.learn(clazz='PALADIN')
buf = w.plate('FRIENDLY_PLAYER', [FORT, MIGHT, STRENGTH, MY_MIGHT])[2]
check('seen by a paladin: blessings, whoever cast them, and no Fortitude', buf, 'my Might, Might')
w.learn(clazz='SHAMAN')
check('seen by a shaman: what totems give', w.plate('FRIENDLY_PLAYER', [FORT, MIGHT, STRENGTH])[2], 'Strength of Earth')
w.learn(clazz='WARRIOR')
check('a class with no list here: its own and what the game says it can cast, never everything', w.plate('FRIENDLY_PLAYER', [FORT, MIGHT, STRENGTH, CASTABLE])[2], 'a buff the game says I can cast')
check('back on the priest, the profile is the priest\'s again', (w.learn(clazz='PRIEST'), w.plate('FRIENDLY_PLAYER', [FORT, MIGHT, STRENGTH])[2])[1], 'Fortitude')

print('== 5. the names-only look is kept')
check('no bar, no level, no portrait, no cast bar, no badge', [w.ev(F + k + '.enable') for k in ('health', 'health.text', 'power', 'power.text', 'castbar', 'level', 'portrait', 'pvpindicator')], [False] * 8)
check('the name stays in the middle, the guild under it', (w.ev(F + 'name.position'), w.ev(F + 'name.xOffset'), w.ev(F + 'name.yOffset'), w.ev(F + 'title.position')), ('CENTER', 0, 0, 'BOTTOM'))
check('enemy plates keep their bars', all(w.ev(N + k + '.enable') for k in ('health', 'castbar', 'level', 'portrait')), True)

print('== 6. places and sizes')
check('on an enemy your own debuffs are as big as crowd control, and bigger than the rest', w.ev(N + 'debuffs.size') == w.ev(N + 'auras.size') > w.ev(N + 'buffs.size'), True)
check('on a friend crowd control is the biggest', w.ev(F + 'auras.size') > max(w.ev(F + 'debuffs.size'), w.ev(F + 'buffs.size')), True)
check('no row is wider than the plate (170)', [r for u in (N, F) for r in ('debuffs', 'buffs') if w.ev(u + r + '.numAuras') * (w.ev(u + r + '.size') + 2) - 2 > 170], [])
check('an enemy\'s sits past the class picture and the PvP badge (36 wide), not on them', w.ev(N + 'auras.xOffset') >= 36, True)
check('buffs stand on the debuffs, so neither row covers the other', (w.ev(N + 'buffs.attachTo'), w.ev(F + 'buffs.attachTo'), w.ev(N + 'debuffs.attachTo')), ('DEBUFFS', 'DEBUFFS', 'FRAME'))
check('the first row clears the name (18 high, 7 under the edge)', w.ev(N + 'debuffs.yOffset') >= 11, True)
check('time left shows as numbers', w.ev('ElvUI[1].db.cooldown.nameplates.hideNumbers'), False)

# Seen at the first look: the time covered the 20 wide buff icons, because ElvUI writes it 16 high in the middle
for unit, u, rows in (('FRIENDLY_PLAYER', F, ('debuffs', 'buffs')), ('ENEMY_PLAYER', N, ('buffs',))):
    for row in rows:
        size = w.ev(u + row + '.size')
        hid, below = w.ev('Hidden')('nameplates', unit, row, size)
        check("%s %s, %d wide: the time sits on the icon's bottom edge, hides a quarter of it at most and hangs 2 below it at most" % (unit, row, size), (hid <= 25, below <= 2), (True, True))
for unit, u, row in (('FRIENDLY_PLAYER', F, 'auras'), ('ENEMY_PLAYER', N, 'auras'), ('ENEMY_PLAYER', N, 'debuffs')):
    check('%s %s: large icons keep the large number in the middle' % (unit, row), w.ev('ElvUI[1].db.cooldown.nameplates.override.%s.%s.enable' % (unit, row)), False)

print('== 7. told in one line, and once is enough')
w.slash('plates off'); w.slash('plates on')
check('it says how to take it back and to reload once', w.said('/bhud plates off') and w.said('/reload'), True)
w.slash('plates on')
check('a second time changes nothing', w.said('already on'), True)
w.slash('plates')
check('/bhud plates says they are on', w.said('icons are on (Bonhomme-Mac)'), True)

print('== 8. /bhud plates off')
w.slash('plates off')
check('every setting is what it was, ElvUI\'s lists too', w.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before, True)
check('where friendly nameplates show was never touched', w.ev('BonhommeHUDDB.friendlyPlates'), None)
w.slash('plates off')
check('a second time says there is nothing to undo', w.said('nothing to undo'), True)
for old, new in (('plates apply', 'plates undo'), ('plates on', 'plates revert')):
    w.slash(old)
    changed = w.ev('deep(ElvUI[1].db)') != before
    w.slash(new)
    check('/bhud %s and /bhud %s still work' % (old, new), (changed, w.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before), (True, True))
w.slash('plates sideways')
check('a word it does not know gets the usage line', w.said('usage: /bhud plates'), True)

print('== 9. the set of 1.6.0, put on before this version')
o = World(saved='ElvUI[1].db.nameplates.units.ENEMY_PLAYER.debuffs.numAuras = 4  BonhommeHUDDB.platesPrev = { ["Bonhomme-Mac"] = { ["nameplates.units.ENEMY_PLAYER.debuffs.numAuras"] = 5, ["nameplates.units.ENEMY_PLAYER.castbar.height"] = 9 } }')
o.slash('plates')
check('it is seen as the older set', o.said('an older set is on'), True)
o.slash('plates on'); o.slash('plates off')
check('off goes back to before the older set, not to it', (o.ev(N + 'debuffs.numAuras'), o.ev(N + 'castbar.height'), o.ev('BonhommeHUDDB.platesPrev["Bonhomme-Mac"]')), (5, 9, None))

print('== 10. when it must not')
w.run('combat = true'); w.slash('plates on')
check('in a fight: nothing, and it says so', (w.said('fight'), w.ev('deep(ElvUI[1].db)') + w.ev('deep(ElvUI[1].global)') == before), (True, True))
w.run('combat = false restricted = true'); w.slash('plates on')
check('in a battleground: nothing, and it says when', (w.said('battleground'), w.ev('deep(ElvUI[1].db)') + w.ev('deep(ElvUI[1].global)') == before), (True, True))
w.run('restricted = false inside = true kind = "pvp"'); w.slash('plates on')
check('... also when only the game says it is one', (w.said('battleground'), w.ev('deep(ElvUI[1].db)') + w.ev('deep(ElvUI[1].global)') == before), (True, True))
w.run('inside = false kind = "none"')
m = World()      # (a login would move this character to a HUD profile, so it is put on the old one afterwards)
m.run('ElvDB.profiles["Bonhomme-Merged"] = PlateProfile() ElvUI[1].db = ElvDB.profiles["Bonhomme-Merged"] current = "Bonhomme-Merged"')
was = m.ev('deep(ElvUI[1].db)'); m.slash('plates on')
check('on the untouched fallback profile: nothing', (m.said('untouched fallback'), m.ev('deep(ElvUI[1].db)') == was), (True, True))
n = World(elvui=False); n.slash('plates on')
check('without ElvUI: it says so', n.said('ElvUI is not loaded'), True)
n.slash('plates'); n.slash('plates off'); n.slash('plates check')
check('... and the other words do not fail', n.ev('NS.Plates.lastError'), None)
x = World(setup=N + 'buffs.filterLists = nil')
was = x.ev('deep(ElvUI[1].db)'); x.slash('plates on')
check('an ElvUI without these filters: nothing half written', (x.said('does not have'), x.ev('deep(ElvUI[1].db)') == was, x.ev('BonhommeHUDDB.friendlyPlates')), (True, True, None))

print('== 11. a friendly plate that is not names only keeps its own look')
k = World(setup=F + 'nameOnly = false'); k.slash('plates on')
check('its bars, level and portrait stay', all(k.ev(F + x + '.enable') for x in ('health', 'power', 'castbar', 'level', 'portrait', 'pvpindicator')) and k.ev(F + 'name.position') == 'TOPLEFT', True)
check('and the icons show', k.plate('FRIENDLY_PLAYER', [POLY, RENEW]), ('Polymorph', '', 'Renew'))
check('the crowd control icon clears the badge there too', k.ev(F + 'auras.xOffset') >= 36, True)

print('== 12. the lists are ElvUI\'s own and never left missing')
c = World(setup='ElvDB.profiles["Bonhomme-S8"] = PlateProfile()')
c.slash('plates on')
check('seven lists in ElvUI\'s filters, named after us', c.ev('(function() local t = {} for k in pairs(ElvUI[1].global.unitframe.aurafilters) do if k:find("^Bonhomme ") then t[#t + 1] = k end end return #t end)()'), 7)
c.run('ElvDB.profiles["Bonhomme-S8"] = (function(t) local function d(x) if type(x) ~= "table" then return x end local o = {} for k, v in pairs(x) do o[k] = d(v) end return o end return d(t) end)(ElvUI[1].db)')
c.slash('plates off')
check('taken off here, they stay while another profile uses them', c.ev('type(ElvUI[1].global.unitframe.aurafilters["Bonhomme CC"])'), 'table')
c.run('ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"] current = "Bonhomme-S8" for k in pairs(ElvUI[1].global.unitframe.aurafilters) do if k:find("^Bonhomme ") then ElvUI[1].global.unitframe.aurafilters[k] = nil end end')
check('without its list a group would show everybody\'s debuffs', 'their Pain' in c.plate('ENEMY_PLAYER', ENEMY)[2], True)
c.clear(); c.fire('PLAYER_ENTERING_WORLD'); c.advance(12)
check('so a login puts missing lists back', 'their Pain' in c.plate('ENEMY_PLAYER', ENEMY)[2], False)
# a profile made from one that has the icons (/bhud s8 the first time, /bhud reset-s8) has them too, and can take them off
t = World(); was = t.ev('deep(ElvUI[1].db)'); t.slash('plates on')
t.run('local function d(x) if type(x) ~= "table" then return x end local o = {} for k, v in pairs(x) do o[k] = d(v) end return o end ElvDB.profiles["Bonhomme-S8"] = d(ElvUI[1].db) ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"] current = "Bonhomme-S8"')
t.slash('plates')
check('a profile copied from one with the icons says they are on', t.said('icons are on (Bonhomme-S8)'), True)
t.fire('PLAYER_ENTERING_WORLD'); t.advance(12)
t.run('ElvUI[1].db = ElvDB.profiles["Bonhomme-Mac"] current = "Bonhomme-Mac"'); t.slash('plates off')
check('taken off the first one, the copy keeps them', (t.ev('deep(ElvUI[1].db)') == was, t.ev('type(ElvUI[1].global.unitframe.aurafilters["Bonhomme CC"])')), (True, 'table'))
t.run('ElvUI[1].db = ElvDB.profiles["Bonhomme-S8"] current = "Bonhomme-S8"'); t.slash('plates off')
check('... and the copy goes back to what the first one was', (t.ev('deep(ElvUI[1].db)') == was, t.ev('ElvUI[1].global.unitframe.aurafilters["Bonhomme CC"]'), t.ev('BonhommeHUDDB.friendlyPlates')), (True, None, None))
u = World(); calls = u.ev('updateAll'); u.fire('PLAYER_ENTERING_WORLD'); u.advance(12)
check('a login with nothing to mend touches nothing', (u.ev('updateAll') - calls, u.ev('ElvUI[1].global.unitframe.aurafilters["Bonhomme CC"]')), (0, None))
ids = {}
lists = u.ev('NS.Plates.LISTS')
for name, rows in lists.items():
    for row in rows.values():
        for i, v in row.items():
            if i > 1:
                ids.setdefault(int(v), []).append(name)
check('every spell id is in one list only, and once', [i for i, l in ids.items() if len(l) > 1], [])
check('a few hundred spells and ranks', 200 < len(ids) < 500, True)

print('== 13. where friendly nameplates show: everywhere, cities too, unless you say otherwise')
g = World()
g.go(resting=True)
check('before: on everywhere, cities too', g.ev(FP), '1')
g.slash('plates on')
check('with the icons on: still on in a city', (g.ev(FP), g.ev('BonhommeHUDDB.friendlyPlates')), ('1', None))
for name, where in (('a battleground', dict(inside=True, kind='pvp')), ('the open world', {}), ('an inn', dict(resting=True))):
    g.go(**where)
    check('on in ' + name, g.ev(FP), '1')
g.run('cvars.nameplateShowFriendlyPlayers = "0"'); g.advance(30)
check('Shift+V hides them on the spot and is left alone while you stay there', g.ev(FP), '0')
g.go()
check('... and they are back at the next zone', g.ev(FP), '1')
g.go(resting=True); g.slash('friendly city')
check('/bhud friendly city: off here, by your own word', (g.ev(FP), g.said('cities')), ('0', True))
g.login()
check('... and it stays so at the next login', (g.ev(FP), g.ev('BonhommeHUDDB.friendlyPlates')), ('0', 'city'))
g.go(resting=True, inside=True, kind='pvp')
check('... on in a battleground, even where the game calls it a place to rest', g.ev(FP), '1')
g.slash('friendly'); check('/bhud friendly says which', g.said('city'), True)
g.go(resting=True); g.slash('plates on')
check('... and /bhud plates on again leaves it so', (g.ev(FP), g.ev('BonhommeHUDDB.friendlyPlates')), ('0', 'city'))
g.slash('friendly on')
check('/bhud friendly on: on here, at once', g.ev(FP), '1')
g.slash('friendly off'); g.go()
check('/bhud friendly off: off everywhere', g.ev(FP), '0')
g.slash('status')
check('/bhud status says what is wanted here', g.said('friendly player nameplates: wanted 0'), True)
h = World(saved='BonhommeHUDDB.friendlyPlates = false'); h.slash('plates on')
check('plates kept off by hand come on for the icons', h.ev(FP), '1')
h.slash('friendly off'); h.slash('plates on')
check('... the first time only: off by hand after that stands', h.ev(FP), '0')
h = World(saved='BonhommeHUDDB.friendlyPlates = false'); h.slash('plates on'); h.slash('plates off')
check('... and go back off with them', (h.ev('BonhommeHUDDB.friendlyPlates'), h.ev(FP)), (False, '0'))
h = World(saved='BonhommeHUDDB.friendlyPlates = false'); h.slash('plates on'); h.slash('friendly on'); h.slash('plates off')
check('... unless you typed on yourself since', (h.ev('BonhommeHUDDB.friendlyPlates'), h.ev(FP)), (True, '1'))
s = World(setup='issecretvalue = function(v) return v == "secret" end resting = "secret"')
s.slash('friendly city'); s.go(resting=False); s.run('resting = "secret"'); s.fire('PLAYER_UPDATE_RESTING'); s.advance(2)
check('a rest state the game hides counts as not a city', s.ev(FP), '1')
b = World(); b.slash('plates on'); b.slash('friendly city'); b.run('ElvUI[1].db.nameplates.units.ENEMY_PLAYER.auras.size = 50'); b.slash('plates on')
check('typing plates on again sets the icons, not where the names show', (b.ev('BonhommeHUDDB.friendlyPlates'), b.ev(N + 'auras.size')), ('city', 30))

print('== 13b. from 1.28.0, whose icons are on: the next login brings them up to date')
# what 1.28.0 left on a profile, on the rows this version changes, and the city rule it set by itself
OLD = """(function()
  local u, db = ElvUI[1].db.nameplates.units, BonhommeHUDDB
  local prev = db.platesPrev["Bonhomme-Mac"]
  local function put(at, t, k, v)      -- as 1.28.0 did: the value from before is kept with it
    if t[k] ~= v then if prev[at .. k] == nil then prev[at .. k] = t[k] end t[k] = v end
  end
  local function groups(unit, row, t)
    local r, at = u[unit][row], "nameplates.units." .. unit .. "." .. row .. ".filterLists.group"
    for i = 1, 8 do local g, x, p = r.filterLists["group" .. i], t[i], at .. i .. "."
      put(p, g, "enable", x ~= nil)
      if x then put(p, g, "filter", x[1]) put(p, g, "useAllowlist", x[2] ~= nil) put(p, g, "maxDuration", x[3] or 0) if x[2] then put(p, g, "allowList", x[2]) end end
    end
  end
  local N = "||!BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE"
  local b1, b2 = { "HELPFUL||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE" }, { "HELPFUL||EXTERNAL_DEFENSIVE" }
  u.ENEMY_PLAYER.debuffs.size, u.ENEMY_PLAYER.buffs.numAuras, u.FRIENDLY_PLAYER.buffs.numAuras = 22, 4, 4
  for _, unit in ipairs({ "ENEMY_PLAYER", "FRIENDLY_PLAYER" }) do u[unit].buffs.sortDirection = "DESCENDING" prev["nameplates.units." .. unit .. ".buffs.sortDirection"] = nil end
  groups("ENEMY_PLAYER", "debuffs", { { "HARMFUL||PLAYER||INCLUDE_NAME_PLATE_ONLY||!CROWD_CONTROL" }, { "HARMFUL||!PLAYER||!CROWD_CONTROL", "Bonhomme Slows" } })
  groups("ENEMY_PLAYER", "buffs", { b1, b2, { "HELPFUL||RAID_PLAYER_DISPELLABLE" .. N, nil, 120 }, { "HELPFUL||!RAID_PLAYER_DISPELLABLE" .. N, nil, 30 } })
  groups("FRIENDLY_PLAYER", "buffs", { b1, b2, { "HELPFUL" .. N, "Bonhomme Saves" }, { "HELPFUL||PLAYER", "Bonhomme Mine" }, { "HELPFUL", "Bonhomme Flag" } })
  local f = ElvUI[1].global.unitframe.aurafilters
  for k in pairs(f) do if k:find("^Bonhomme P") or k:find("^Bonhomme Shaman") then f[k] = nil end end
  f["Bonhomme Mine"] = { type = "Whitelist", spells = { [1244] = { enable = true, priority = 0 } } }
  db.platesOn["Bonhomme-Mac"], db.platesFor, db.platesFriendly, db.friendlyPlates = "1.28.0", nil, { was = nil }, "city"
end)()"""
a = World(); a.go(resting=True); a.slash('plates on'); a.run(OLD); a.fire('ZONE_CHANGED_NEW_AREA'); a.advance(2)
check('as 1.28.0 left it: no friendly nameplate in a city', a.ev(FP), '0')
a.clear(); a.login()
check('the next login turns them on, in the city, and drops that rule', (a.ev(FP), a.ev('BonhommeHUDDB.friendlyPlates')), ('1', None))
check('your own debuffs are first and big', (a.plate('ENEMY_PLAYER', ENEMY)[1], a.ev(N + 'debuffs.size')), ('my Pain', 30))
check('and a friend shows what you could cast', 'Fortitude' in a.plate('FRIENDLY_PLAYER', [FORT])[2], True)
check('told in one line, with the way back', (a.said('1.32.0'), a.said('/bhud friendly city'), sum('nameplate' in l for l in a.text().split('\n'))), (True, True, 1))
check('the old list is gone with the last profile that used it', a.ev('ElvUI[1].global.unitframe.aurafilters["Bonhomme Mine"]'), None)
a.clear(); calls = a.ev('updateAll'); a.fire('PLAYER_ENTERING_WORLD'); a.advance(12)
check('once: the login after says and changes nothing', (a.said('nameplate'), a.ev('updateAll') - calls), (False, 0))
a.slash('friendly city'); a.fire('PLAYER_ENTERING_WORLD'); a.advance(12)
check('/bhud friendly city typed by you is not taken for that old rule', a.ev('BonhommeHUDDB.friendlyPlates'), 'city')
a.slash('friendly on'); a.slash('plates off')
check('and off still goes back to before 1.28.0', a.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before, True)
a = World(); a.slash('plates on'); a.run(OLD); a.run(N + 'debuffs.size = 26  ' + N + 'debuffs.yOffset = 99'); a.login()
check('a size or a place you changed yourself since is kept', (a.ev(N + 'debuffs.size'), a.ev(N + 'debuffs.yOffset'), a.plate('ENEMY_PLAYER', ENEMY)[1]), (26, 99, 'my Pain'))
a = World(); a.slash('plates on'); a.run(OLD); a.run('restricted = true'); a.login()
check('a login into a battleground changes no icon there', a.ev('BonhommeHUDDB.platesOn["Bonhomme-Mac"]'), '1.28.0')
a.run('restricted = false'); a.fire('PLAYER_ENTERING_WORLD'); a.advance(12)
check('... and does it when you leave', a.ev('BonhommeHUDDB.platesOn["Bonhomme-Mac"]'), '1.32.0')
a = World(); a.run(N + 'debuffs.size = 41'); a.login()
check('a profile where the icons were never put on is not touched', (a.ev(N + 'debuffs.size'), a.ev('ElvUI[1].global.unitframe.aurafilters["Bonhomme CC"]')), (41, None))

print('== 13c. one profile, three characters')
y = World(); y.learn(DISPEL_MAGIC); y.slash('plates on')
y.run('units.player.class = "PALADIN" known = {}'); y.clear(); y.login()
check('the paladin logs in: blessings, and nothing about dispelling an enemy', (y.plate('FRIENDLY_PLAYER', [FORT, MIGHT])[2], y.plate('ENEMY_PLAYER', [FORT])[2], y.said('nameplate')), ('Might', '', False))
y.run('units.player.class = "PRIEST" known = { [527] = true }'); y.login()
check('the priest again: Fortitude, and the enemy\'s', (y.plate('FRIENDLY_PLAYER', [FORT, MIGHT])[2], y.plate('ENEMY_PLAYER', [FORT])[2], y.said('nameplate')), ('Fortitude', 'Fortitude', False))
y.run(N + "buffs.filterLists.group6.maxDuration = 45"); y.login()
check('a filter you changed yourself stays from login to login', y.ev(N + "buffs.filterLists.group6.maxDuration"), 45)

print('== 14. /bhud plates check: what this game says of the spells')
SPELLS = '''C_Spell.DoesSpellExist = function(id) return id ~= 13327 end
C_Spell.IsSpellCrowdControl = function(id) return id ~= 1776 and id ~= 1777 and id ~= 8629 and id ~= 11285 and id ~= 11286 end
C_UnitAuras = { AuraIsBigDefensive = function(id) return id == 642 end }
C_Spell.IsExternalDefensive = function(id) return id == 1022 or id == 5599 or id == 10278 end'''
q = World(setup=SPELLS); q.slash('plates check')
check('it counts the crowd control the game knows and names the rest', (q.said('Not tagged: Gouge.'), bool(re.search(r'crowd control: the game tags \d+ of \d+', q.text()))), (True, True))
check('... and what that means for you', q.said('allies'), True)
check('the big saves too', (q.said('Divine Shield (some ranks)'), q.said('Blessing of Protection')), (True, True))
check('spell numbers this client does not have are named', q.said('not in this client: Reckless Charge.'), True)
z = World(); z.slash('plates check')
check('a client that does not answer: it says so', z.said('does not say'), True)
check('it changes nothing', q.ev('deep(ElvUI[1].db) .. deep(ElvUI[1].global)') == before, True)

print('== 15. what it costs')
p = World()
frames0 = p.ev('#frames'); p.slash('plates on')
check('no frame of its own is made by turning it on: ElvUI draws, not this addon', p.ev('#frames') - frames0, 0)
check('two events, a login and a change in your spellbook, and nothing on every frame', p.ev('''(function() local ev, up = {}, 0
  for _, f in ipairs(frames) do if f == NS.Plates.frame then for e in pairs(f.ev) do ev[#ev + 1] = e end if f.scripts.OnUpdate then up = up + 1 end end end
  table.sort(ev) return table.concat(ev, ",") .. " " .. up end)()'''), 'PLAYER_ENTERING_WORLD,SPELLS_CHANGED 0')
p.run('auras0 = delivered fire("UNIT_AURA", "nameplate1") fire("NAME_PLATE_UNIT_ADDED", "nameplate1")')
check('an aura or a new nameplate wakes nothing here', p.ev('delivered - auras0'), 0)
check('nothing failed in all of the above', [t.ev('NS.Plates.lastError') for t in (w, o, m, n, x, k, c, t, u, g, h, s, b, q, z, p, d, f, a, y)], [None] * 20)

print('== 16. from 1.29.0, whose numbers hid the small icons')
CDN = 'ElvUI[1].db.cooldown.nameplates.override.'
BACK = ('for _, at in ipairs({ "FRIENDLY_PLAYER.debuffs.", "FRIENDLY_PLAYER.buffs.", "ENEMY_PLAYER.buffs." }) do for k, v in pairs({ enable = false, fontSize = 16, position = "CENTER", offsetY = 0 }) do '
        'local u, r = at:match("(.-)%.(.-)%.") ElvUI[1].db.cooldown.nameplates.override[u][r][k] = v BonhommeHUDDB.platesPrev["Bonhomme-Mac"]["cooldown.nameplates.override." .. at .. k] = nil end end BonhommeHUDDB.platesOn["Bonhomme-Mac"] = "1.29.0" ')
q = World(); was = q.ev('deep(ElvUI[1].db)'); q.slash('plates on')
q.run(BACK + F + 'buffs.size = 24')
q.clear(); q.login()
check('the first login makes them small, at the bottom edge, and leaves a size you changed', [q.ev(CDN + k) for k in ('FRIENDLY_PLAYER.buffs.fontSize', 'FRIENDLY_PLAYER.buffs.position', 'ENEMY_PLAYER.buffs.position')] + [q.ev(F + 'buffs.size')], [10, 'BOTTOM', 'BOTTOM', 24])
check('told in one line, about the numbers only', (q.said('time left'), q.said('your own debuffs come first'), sum('nameplate' in l for l in q.text().split('\n'))), (True, False, 1))
q.clear(); q.login()
check('the login after says nothing', q.said('time left'), False)
q.slash('plates off')
check('off is everything from before the icons', q.ev('deep(ElvUI[1].db)') == was, True)
q = World(); q.slash('plates on')
q.run(BACK + CDN + 'FRIENDLY_PLAYER.buffs.enable = true ' + CDN + 'FRIENDLY_PLAYER.buffs.fontSize = 14')
q.clear(); q.login()
check('a number you set yourself is left alone, place and all', [q.ev(CDN + k) for k in ('FRIENDLY_PLAYER.buffs.fontSize', 'FRIENDLY_PLAYER.buffs.position', 'FRIENDLY_PLAYER.debuffs.position')], [14, 'CENTER', 'BOTTOM'])

finish()

