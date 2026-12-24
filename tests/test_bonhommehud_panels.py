"""BonhommeHUD: no panel draws a background ("/bhud panels"). Mock game under Lua 5.1, no game needed. Exit 1 when a
check fails. Covers the three panels the addon owns (the gold plan, the blessing panel, the portrait square): bare
by default with outlined text, the old plates back by degree with /bhud panels 0 to 100, the outline shown only while
you drag a panel, and that the choice is saved. The swing and wand bars are bars, not panels: their look is not touched."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, World, check, finish, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua', 'Bless.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in FILES}

GAME = r'''
level, xp, xpMax, money = 15, 0, 1000, 120000
function time() return 1797131340 + math.floor(clock) end
function UnitLevel() return level end
function UnitXP() return xp end
function UnitXPMax() return xpMax end
function GetMoney() return money end
LOOT_ITEM_SELF = "You receive loot: %s."
function IsInRaid() return false end
function IsInGroup() return false end
function GetNumGroupMembers() return 0 end
function GetNumSubgroupMembers() return 0 end
function UnitIsPlayer(u) return u == "player" end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitName(u) return u == "player" and "Enthalpic" or nil end
RAID_CLASS_COLORS = { PALADIN = { r = 0.96, g = 0.55, b = 0.73 } }
-- colours and fonts are recorded on the object, the way the swing tests record them
local New = NewObject
function NewObject(kind, name, parent)
  local o = New(kind, name, parent)
  o.SetColorTexture = function(self, r, g, b, a) self.color = { r, g, b, a } end
  if kind == "FontString" then
    o.font = { "Fonts\\FRIZQT__.TTF", 10, "" }
    o.SetFont = function(self, f, s, fl) self.font = { f, s, fl } return true end
    o.GetFont = function(self) return self.font[1], self.font[2], self.font[3] end
  end
  return o
end
-- find a panel: the gold plan is the 394-wide frame, the blessing panel has a name
function planFrame() for i = #created, 1, -1 do local fr = created[i] if fr.kind == "Frame" and fr.scripts.OnUpdate and fr.w == 394 then return fr end end end
function blessFrame() return BonhommeHUDBlessings end
function plate(fr) if not fr.backdrop then return "none" end
  local s = fr.backdrop.bgFile and string.format("fill %.2f", fr.backdropColor[4]) or "no fill"
  return s .. string.format(" edge %.2f", fr.borderColor[4]) end
-- every piece of text a frame owns, as "n outlined of m"
function outlined(fr) local n, m = 0, 0 for _, o in ipairs(created) do
    local p = o.parent
    if o.kind == "FontString" and (p == fr or (p and p.parent == fr)) then m = m + 1 if o.font and string.find(o.font[3] or "", "OUTLINE", 1, true) then n = n + 1 end end
  end return n .. " of " .. m end
'''


class Game:
    """BonhommeHUD with its plan, swing bars and blessings, loaded like the client loads one addon."""

    def __init__(self, cls='PRIEST', setup='', db=None):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute(GAME)
        self.lua.execute('units.player.class = "%s"' % cls)
        if setup:
            self.lua.execute(setup)
        if db:
            self.lua.execute('BonhommeHUDDB = ' + db)
        self.lua.execute('NS = {}')
        for name in FILES:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        self.lua.execute('NS_KEEP = NS; NS = nil')
        for e, a in (('ADDON_LOADED', 'BonhommeHUD'), ('PLAYER_LOGIN', None), ('PLAYER_ENTERING_WORLD', None)):
            self.lua.globals().fire(e, a) if a else self.lua.globals().fire(e)
        self.advance(10)

    def advance(self, s):
        self.lua.globals().advance(s)

    def frames(self, seconds=1.0, step=0.05):
        """Frames go by for the blessings: their clock runs on a frame of its own, as OnUpdate does in the game."""
        for _ in range(int(round(seconds / step))):
            self.advance(step)
            self.lua.execute('if NS_KEEP.Bless then NS_KEEP.Bless.Tick(%r) end' % step)

    def slash(self, text):
        self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(text)
        self.advance(0.2)

    def ev(self, expr):
        return self.lua.eval(expr)

    def run(self, code):
        self.lua.execute(code)

    def said(self, text):
        return bool(self.lua.globals().said(text))

    def clear(self):
        self.lua.execute('printed = {}')


# 1. the gold plan: no plate, outlined text --------------------------------------------------------------------------------
g = Game()                                   # a priest: the plan is on by default
check('1 the gold plan is shown', g.ev('planFrame().shown'), True)
check('1 and draws no background and no edge', g.ev('plate(planFrame())'), 'none')
check('1 every line of it is outlined, so it reads with nothing behind it', g.ev('(function() local s = outlined(planFrame()) local n, m = s:match("(%d+) of (%d+)") return n == m and tonumber(m) > 3 end)()'), True)
check('1 it still takes no click', g.ev('planFrame().mouse'), False)

# 2. /bhud panels: the plates back by degree -----------------------------------------------------------------------------
g.clear(); g.slash('panels')
check('2 /bhud panels says where it stands and how to change it', (g.said('no backgrounds'), g.said('/bhud panels 0 to 100')), (True, True))
g.slash('panels 100')
check('2 100: the plate and its violet edge as they were', g.ev('plate(planFrame())'), 'fill 0.80 edge 0.60')
check('2 100: the text as it was, no outline added', g.ev('outlined(planFrame())').startswith('0 of'), True)
g.slash('panels 50')
check('2 50: half of that', g.ev('plate(planFrame())'), 'fill 0.40 edge 0.30')
check('2 the choice is saved with the addon', g.ev('BonhommeHUDDB.panels'), 50)
g.slash('panels 0')
check('2 0: bare again, outlined again', (g.ev('plate(planFrame())'), g.ev('outlined(planFrame())').startswith('0 of')), ('none', False))
g.clear(); g.slash('panels 250')
check('2 a number out of range changes nothing and says so', (g.ev('BonhommeHUDDB.panels'), g.said('0 to 100')), (0, True))
g.clear(); g.slash('panels banana')
check('2 nor does a word', (g.ev('BonhommeHUDDB.panels'), g.said('0 to 100')), (0, True))

# 3. dragging: an outline while you hold it, nothing once pinned ---------------------------------------------------------
g.slash('plan unlock')
check('3 unlocked: a thin outline shows what you drag, still no fill', (g.ev('plate(planFrame())'), g.ev('planFrame().mouse')), ('no fill edge 0.60', True))
g.slash('plan lock')
check('3 pinned: nothing again', (g.ev('plate(planFrame())'), g.ev('planFrame().mouse')), ('none', False))

# 4. the choice survives a login ------------------------------------------------------------------------------------------
again = Game(db='{ panels = 100 }')
check('4 a saved 100 is the plate at login', again.ev('plate(planFrame())'), 'fill 0.80 edge 0.60')
old = Game(db='{ plan = { unlocked = true } }')
check('4 a panel left unlocked by an older version shows no outline at login', (old.ev('plate(planFrame())'), old.ev('planFrame().mouse')), ('none', True))

# 5. the blessing panel (Bless.lua since 1.11.0; the 1.3.0 tracker it replaces drew the same plate) ---------------------------
PAL = ('C_Spell.GetSpellInfo = function(n) if n == "Blessing of Might" then return { name = n } end end\n'
       'C_UnitAuras = { GetBuffDataByIndex = function() return nil end }')          # buffs can be read, and you carry none
p = Game(cls='PALADIN', setup=PAL)
p.frames(1)
check('5 a paladin without a blessing sees the panel', (p.ev('blessFrame() ~= nil'), p.ev('blessFrame() and blessFrame().shown')), (True, True))
check('5 with no background, and pinned: it takes no click', (p.ev('plate(blessFrame())'), p.ev('blessFrame().mouse')), ('none', False))
check('5 its first line and its rows are outlined', p.ev('(function() local s = outlined(blessFrame()) local n, m = s:match("(%d+) of (%d+)") return n == m and tonumber(m) >= 3 end)()'), True)
p.slash('bless unlock')
check('5 /bhud bless unlock shows the outline to drag by', p.ev('plate(blessFrame())'), 'no fill edge 0.60')
p.slash('bless lock')
check('5 /bhud bless lock takes it away', p.ev('plate(blessFrame())'), 'none')
p.slash('panels 100'); p.frames(0.5)
check('5 100: the plate as the tracker had it', p.ev('plate(blessFrame())'), 'fill 0.78 edge 1.00')
p.slash('panels 0'); p.frames(0.5)
was = Game(cls='PALADIN', setup=PAL, db='{ bless = { on = true, unlocked = true } }')
was.frames(1)
check('5 a tracker left unlocked since 1.3.0 comes back pinned, with no outline and no mouse', (was.ev('plate(blessFrame())'), was.ev('blessFrame().mouse'), was.ev('BonhommeHUDDB.bless.unlocked')), ('none', False, False))

# 6. the portrait square -----------------------------------------------------------------------------------------------------
q = World(setup='RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 } }')
q.slash('portrait on'); q.advance(0.1)
BOX = '(function() for _, o in ipairs(created) do if o.parent == ElvUF_Player and o.kind == "Frame" and o.w == 44 then return o end end end)()'
check('6 the square is built beside the player frame', q.ev(BOX + ' ~= nil'), True)
check('6 and is a bare head: no ink square, no edge', q.ev(BOX + '.backdrop'), None)
q.slash('panels 100'); q.advance(0.1)
check('6 100: the ink as it was, and the edge in the class colour (1.14.0, was mint 0.271 0.878 0.659): the priest\'s white', (q.ev(BOX + '.backdropColor[4]'), q.ev('string.format("%.3f %.3f %.3f", ' + BOX + '.borderColor[1], ' + BOX + '.borderColor[2], ' + BOX + '.borderColor[3])')), (1, '1.000 1.000 1.000'))
q.slash('panels 0'); q.advance(0.1)
check('6 0: bare again', q.ev(BOX + '.backdrop'), None)

# 7. what is left alone ---------------------------------------------------------------------------------------------------------
g.slash('swing test')
check('7 the swing and wand bars keep their own track and border', g.ev('(function() local n = 0 for _, o in ipairs(created) do if o.kind == "Texture" and o.color and o.color[4] == 0.85 then n = n + 1 end end return n > 0 end)()'), True)
check('7 /bhud help lists the command', (g.clear(), g.slash('help'), g.said('/bhud panels'))[2], True)
g.clear(); g.slash('status')
check('7 the rest of the addon still answers', g.said('BonhommeHUD'), True)
finish()
