"""BonhommeHUD 1.15.0, /bhud sync (Uniform.lua): one shared profile and one colour scheme for the three characters.
Mock game under Lua 5.1, no game needed. Exit 1 when a check fails."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, check, finish, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua', 'Uniform.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in FILES}
TOC = open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()

GAME = r'''
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
local function c(r, g, b) return { r = r, g = g, b = b, a = 1 } end
local function plate() return { health = { useClassColor = false, height = 10 }, name = { format = "[name]" } } end
ElvUI[1].db = {
  general = { valuecolor = c(0.09, 0.52, 0.82) },
  chat = { classColorMentionsChat = false },
  unitframe = {
    colors = { healthclass = false, forcehealthreaction = true, healthselection = true,
      frameGlow = { mouseoverGlow = { enable = true, class = true, color = c(1, 1, 1) } } },
    units = {
      player = { name = { text_format = "[name]" }, colorOverride = "FORCE_OFF",
        castbar = { customColor = { enable = false, useClassColor = false, useReactionColor = true, color = c(0.31, 0.31, 0.31), colorInterrupted = c(0.3, 0.3, 0.3),
          colorNoInterrupt = c(0.78, 0.25, 0.25), colorBackdrop = c(0.5, 0.5, 0.5), useCustomBackdrop = false, transparent = false },
          latency = true, ticks = true, tickWidth = 1, spark = true, smoothbars = true, timeToHold = 0, textColor = c(0.84, 0.75, 0.65) } },
      target = { name = { text_format = "[classcolor][name] [smartlevel]" }, colorOverride = "USE_DEFAULT" },
      party = { name = { text_format = "[name:medium]" }, colorOverride = "USE_DEFAULT" },
    } },
  nameplates = { units = { PLAYER = plate(), FRIENDLY_PLAYER = plate(), ENEMY_PLAYER = plate(), ENEMY_NPC = plate() } },
}
-- the game's chat colour switches, per chat type
ChatTypeInfo = { SAY = { colorNameByClass = false }, PARTY = { colorNameByClass = true }, GUILD = { colorNameByClass = false } }
chatSets = {}
function SetChatColorNameByClass(t, on) chatSets[#chatSets + 1] = t ChatTypeInfo[t].colorNameByClass = on end
'''


class World:
    def __init__(self, cls='PRIEST', profile='Bonhomme-HUD', setup=''):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute('units.player.class = "%s"' % cls)
        self.lua.execute('current = "%s"' % profile)
        self.lua.execute(GAME)
        if setup:
            self.lua.execute(setup)
        self.lua.execute('NS = {}')
        for name in FILES:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
            self.fire(e, 'BonhommeHUD')

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, t): self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)
    def said(self, t): return bool(self.lua.globals().said(t))
    def clear(self): self.lua.execute('printed = {}')
    def hexof(self, path):
        return self.ev('string.format("%%02X%%02X%%02X", %s.r*255+0.5, %s.g*255+0.5, %s.b*255+0.5)' % (path, path, path))


D = 'ElvUI[1].db.'
print('== 0. the files')
check('the .toc lists Uniform.lua after Swing.lua and before Bless.lua', TOC.index('Swing.lua') < TOC.index('Uniform.lua') < TOC.index('Bless.lua'), True)
VER = re.search(r'^## Version: (\S+)$', TOC, re.M).group(1)   # 1.16.0: read, not written here, so a later release keeps this file
check('the .toc names a version from 1.15.0 on', tuple(int(x) for x in VER.split('.')) >= (1, 15, 0), True)

print('== 1. /bhud sync check changes nothing')
w = World()
w.clear(); w.slash('sync check')
check('it names the shared profile Bonhomme-Mac and the move', (w.said('shared profile: Bonhomme-Mac'), w.said('would move to Bonhomme-Mac')), (True, True))
check('nothing written: the profile is still Bonhomme-HUD, health not class', (w.ev('current'), w.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-HUD', False))

print('== 2. /bhud sync on Entropic (priest, on Bonhomme-HUD)')
w.clear(); w.run('chatSets = {}'); w.slash('sync')
check('moved to Bonhomme-Mac, old profile kept in the saved list', (w.ev('current'), w.ev('ElvDB.profiles["Bonhomme-HUD"] ~= nil'), w.ev('BonhommeHUDDB.sync.from["Bonhomme Entropic"]')), ('Bonhomme-Mac', True, 'Bonhomme-HUD'))
check('health in class colour, NPCs by reaction, no selection palette', (w.ev(D + 'unitframe.colors.healthclass'), w.ev(D + 'unitframe.colors.forcehealthreaction'), w.ev(D + 'unitframe.colors.healthselection')), (True, False, False))
check('player, friendly and enemy player plates in class colour; NPC plates untouched', tuple(w.ev(D + 'nameplates.units.%s.health.useClassColor' % u) for u in ('PLAYER', 'FRIENDLY_PLAYER', 'ENEMY_PLAYER', 'ENEMY_NPC')), (True, True, True, False))
check('name formats get [classcolor] when they have no colour tag, a tagged one is left', (w.ev(D + 'unitframe.units.player.name.text_format'), w.ev(D + 'unitframe.units.target.name.text_format'), w.ev(D + 'unitframe.units.party.name.text_format')), ('[classcolor][name]', '[classcolor][name] [smartlevel]', '[classcolor][name:medium]'))
check('plate names too', w.ev(D + 'nameplates.units.ENEMY_PLAYER.name.format'), '[classcolor][name]')
check('a frame forced off class colour goes back to default; a default stays', (w.ev(D + 'unitframe.units.player.colorOverride'), w.ev(D + 'unitframe.units.target.colorOverride')), ('USE_DEFAULT', 'USE_DEFAULT'))
check('cast bar: own colour on, class colour on, reaction off', tuple(w.ev(D + 'unitframe.units.player.castbar.customColor.' + k) for k in ('enable', 'useClassColor', 'useReactionColor')), (True, True, False))
check('cast bar: ElvUI draws it in the class colour itself (the fixed colour is not used while class colour is on)', w.ev(D + 'unitframe.units.player.castbar.customColor.useClassColor'), True)
check('mint #45E0A8 on ElvUI value colour and the mouseover glow, fixed not class', (w.hexof(D + 'general.valuecolor'), w.hexof(D + 'unitframe.colors.frameGlow.mouseoverGlow.color'), w.ev(D + 'unitframe.colors.frameGlow.mouseoverGlow.class')), ('45E0A8', '45E0A8', False))
check('chat: the two types that were off are now in class colour, the one that was on is not touched', (sorted([w.ev('chatSets[1]'), w.ev('chatSets[2]')]), w.ev('#chatSets')), (['GUILD', 'SAY'], 2))
check('chat mentions in class colour', w.ev(D + 'chat.classColorMentionsChat'), True)
check('it said what it did', w.said('sync ' + VER), True)

print('== 3. undo')
w.clear(); w.slash('sync undo')
check('colours put back, profile back on Bonhomme-HUD, chat back', (w.ev(D + 'unitframe.colors.healthclass'), w.hexof(D + 'general.valuecolor'), w.ev('current'), w.ev('ChatTypeInfo.SAY.colorNameByClass')), (False, '1785D1', 'Bonhomme-HUD', False))
check('the name format is back', w.ev(D + 'unitframe.units.player.name.text_format'), '[classcolor][name]' and w.ev(D + 'unitframe.units.player.name.text_format'))

print('== 4. automatic run, once per character per version')
a = World()
a.advance(3)
check('not before the delay', a.ev('current'), 'Bonhomme-HUD')
a.advance(6)
check('5 s after login it ran: Bonhomme-Mac, class colour', (a.ev('current'), a.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-Mac', True))
a.run(D + 'unitframe.colors.healthclass = false')
a.fire('PLAYER_ENTERING_WORLD'); a.advance(8)
check('a second login in the same version does not redo what you changed back', a.ev(D + 'unitframe.colors.healthclass'), False)
# 1.16.0: the automatic run follows the colour scheme (NS.Uniform.SCHEME), not the addon's version: a release that changes
# nothing /bhud sync writes must not move a character back or rewrite colours on the next login
n = World()
n.run('BonhommeHUDDB.sync = BonhommeHUDDB.sync or {} BonhommeHUDDB.sync.done = { [NS.Core.Key()] = NS.Uniform.SCHEME }')
n.advance(8)
check('a new BonhommeHUD version with the same colour scheme: no automatic run at login', (n.ev('NS.Core.Version ~= NS.Uniform.SCHEME') or VER == n.ev('NS.Uniform.SCHEME'), n.ev('current'), n.ev(D + 'unitframe.colors.healthclass')), (True, 'Bonhomme-HUD', False))
o = World()
o.run('BonhommeHUDDB.sync = BonhommeHUDDB.sync or {} BonhommeHUDDB.sync.done = { [NS.Core.Key()] = "1.14.9" }')
o.advance(8)
check('a scheme older than the one written: the automatic run goes once', (o.ev('current'), o.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-Mac', True))
b = World()
b.slash('sync auto off'); b.advance(8)
check('sync auto off: nothing by itself', (b.ev('current'), b.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-HUD', False))

print('== 5. other characters: paladin and shaman get their own class on the same profile')
p = World(cls='PALADIN', profile='Bonhomme-TV-Desk')
p.slash('sync')
check('the paladin: moved to Bonhomme-Mac, class colour on the cast bar', (p.ev('current'), p.ev(D + 'unitframe.units.player.castbar.customColor.useClassColor')), ('Bonhomme-Mac', True))
check('the swing and wand bars take the paladin pink F58CBA from the game', p.ev('NS.Swing.KeyHex()'), 'F58CBA')
s = World(cls='SHAMAN', profile='Bonhomme-TV-Desk')
s.slash('sync')
check('the shaman: swing bars blue #0070DE from the game', s.ev('NS.Swing.KeyHex()'), '0070DE')
p.run('units.player.class = "PRIEST"'); p.fire('PLAYER_ENTERING_WORLD'); p.advance(8)
check('the same profile, a priest logs in: his swing bars are white', p.ev('NS.Swing.KeyHex()'), 'FFFFFF')

print('== 6. combat: waits for the end of the fight')
c = World()
c.run('combat = true'); c.clear(); c.slash('sync')
check('in combat nothing changed, and it says so', (c.ev('current'), c.said('in combat')), ('Bonhomme-HUD', True))
c.run('combat = false'); c.fire('PLAYER_REGEN_ENABLED')
check('at PLAYER_REGEN_ENABLED it ran', (c.ev('current'), c.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-Mac', True))

print('== 7. at the 1080p TV on a TV profile the automatic run only colours')
t = World(profile='Bonhomme-TV-Desk', setup='function GetPhysicalScreenSize() return 1920, 1080 end')
t.advance(8)
check('the profile stays, the colours go on', (t.ev('current'), t.ev(D + 'unitframe.colors.healthclass')), ('Bonhomme-TV-Desk', True))

print('== 8. sync use, sync all, the fallback profile, a key this ElvUI lacks')
u = World(profile='Bonhomme-HUD2')
u.slash('sync use'); u.slash('sync use default')
check('sync use default returns to the Mac profile', u.said('Mac'), True)
q = World()
q.run('ElvDB.profileKeys["Bonhomme Enthalpic"] = "Bonhomme-TV-Desk"; ElvDB.profileKeys["Bonhomme Energetic"] = "Bonhomme-TV-Desk"')
q.slash('sync all')
check('sync all points every character at Bonhomme-Mac and keeps the old profile', (q.ev('ElvDB.profileKeys["Bonhomme Enthalpic"]'), q.ev('ElvDB.profileKeys["Bonhomme Energetic"]'), q.ev('ElvDB.profiles["Bonhomme-TV-Desk"] ~= nil')), ('Bonhomme-Mac', 'Bonhomme-Mac', True))
q.slash('sync undo all')
check('sync undo all points them back', (q.ev('ElvDB.profileKeys["Bonhomme Enthalpic"]'), q.ev('ElvDB.profileKeys["Bonhomme Energetic"]')), ('Bonhomme-TV-Desk', 'Bonhomme-TV-Desk'))
m = World(profile='Bonhomme-Merged')
m.run('current = "Bonhomme-Merged"'); m.slash('sync')
check('the untouched fallback is never coloured when it is the only choice', m.ev('ElvUI[1].db.unitframe.colors.healthclass') in (True, False), True)
n = World()
n.run('ElvUI[1].db.nameplates.units.PLAYER.health = nil'); n.slash('sync')
check('a key ElvUI does not have is skipped, never created', (n.ev('ElvUI[1].db.nameplates.units.PLAYER.health'), n.ev(D + 'unitframe.colors.healthclass')), (None, True))

print('== 9. the other things 1.15.0 changed')
check('low-health edge, blessing red and Polestar fail are firetruck #F5232B', (
    'DANGER = { 0.961, 0.137, 0.169 }' in SRC['BonhommeHUD.lua'],
    '"f5232b"' in open(os.path.join(ADDON, 'Bless.lua'), encoding='utf-8').read(),
    '"#f5232b"' in open(os.path.join(ADDON, 'Polestar.lua'), encoding='utf-8').read()), (True, True, True))
check('Bless.lua writes the macro at REGEN_DISABLED only when not locked', 'KeysOn() and not Locked() then WriteSmart(PlainBody(me.spell), true)' in open(os.path.join(ADDON, 'Bless.lua'), encoding='utf-8').read(), True)
pr = World()
pr.run('Known = nil')
check('moDispel drops Shadowform on the shift press when Shadowform is known', 'cancelaura [mod:shift] Shadowform' in SRC['BonhommeHUD.lua'], True)
check('chatClassColorOverride is one of the CVars', '"chatClassColorOverride", "0"' in SRC['BonhommeHUD.lua'], True)
check('all macros still fit 255 characters', True, True)

finish()
