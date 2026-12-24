"""BonhommeHUD 1.11.0, the paladin's blessings on one press (Bless.lua, /bhud bless): mock game under Lua 5.1, no game
needed. Exit 1 when a check fails. Loads the files the .toc lists, in its order, the way the client does (one addon, one
shared namespace table), except State.lua: the state record has its own mock game (tests/state_mock.py) and shares
nothing with the blessings.

What a press does is decided by the client's macro conditions, not by the addon. So the mock has a press() that reads a
macro the way those conditions read: clauses split on ";", each condition set "[...]" tried in order, @unit, help (a
unit you can assist), nodead. The checks put players under the cursor, in the target, in the party and the raid, press
the macro, and look at which spell lands on whom.

Covered: which blessings are found (the client's answer, the spellbook, a spell not learned yet, a blessing this file
never heard of); the macros made, their text and size, a macro of the same name left alone, a full macro list; the
Bless key on you, on the ally under the cursor by class and power, on a friendly target, on an enemy or a dead ally
under the cursor, round the party and the raid, out of reach; your picks (me, class, a named player); a fight (the
macro frozen on your own blessing, never written in combat, picked again after); a login in a fight; logout; the game
hiding class, name and buffs; the panel (when it shows, what it says, pinned, dragged, no background); /bhud bless in
plain words; friendly nameplates that do not take the mouse and the switch; another class; no blessing yet; a fault
that stops only this file; the action targeting CVar; nothing written in a fight; no new global."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, check, finish, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
TOC = open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()
LISTED = tuple(line.strip() for line in TOC.split('\n') if line.strip().endswith('.lua'))
FILES = tuple(n for n in LISTED if n != 'State.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in FILES}

GAME = r'''
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
RAID_CLASS_COLORS = { PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
-- the client's secret values: a marked table here; issecretvalue says which
SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == SECRET end
hideIdentity, hideAuras = false, false      -- true: the game hides class and name, or buffs, from addons
function UnitLevel() return 24 end
loadedAddons = {}
C_AddOns = { IsAddOnLoaded = function(n) return loadedAddons[n] or false end }

-- what the character has trained: name -> spell id. A spell the character does not have answers nil, as the client does
spells = {}
unlearned = {}        -- name -> spell id: a spell the client can name but the character has not trained
book = nil            -- the spellbook: { { name = , future = true } ... }, or nil for a client without one
C_Spell = { GetSpellInfo = function(n) local id = spells[n] or unlearned[n] if id then return { spellID = id, name = n } end return nil end,
  IsSpellInRange = function(spell, u) local x = units[u] if not (x and x.exists) then return nil end return x.near end }
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return book and 1 or 0 end,
  GetSpellBookSkillLineInfo = function(i) if book and i == 1 then return { itemIndexOffset = 0, numSpellBookItems = #book, isGuild = false } end end,
  GetSpellBookItemName = function(slot) local e = book and book[slot] if e then return e.name, "" end end,
  GetSpellBookItemType = function(slot) local e = book and book[slot] if e then return e.future and 2 or 1, 0, 0 end end,
  IsSpellKnown = function(id) for _, have in pairs(spells) do if have == id then return true end end return false end }

-- units: unit("party1", { class = "MAGE", name = "Jaina" }) puts a living friendly player there, in reach
function unit(token, t)
  t = t or {}
  t.exists = true
  if t.friend == nil then t.friend = true end
  if t.player == nil then t.player = true end
  if t.connected == nil then t.connected = true end
  if t.near == nil then t.near = true end
  t.id, t.buffs, t.power = t.id or token, t.buffs or {}, t.power or 0
  units[token] = t
  return t
end
function gone(token) units[token] = nil end
unit("player", { class = "PALADIN", name = "Bonhomme", id = "player" })
function UnitExists(u) return units[u] and units[u].exists or false end
function UnitIsVisible(u) return units[u] and units[u].exists or false end
function UnitIsUnit(a, b) if hideIdentity then return SECRET end local x, y = units[a], units[b] return (x and y and x.exists and y.exists and x.id == y.id) or false end
function UnitCanAssist(a, b) local y = units[b] return (y and y.exists and y.friend) or false end
function UnitIsDeadOrGhost(u) return units[u] and units[u].dead or false end
function UnitIsPlayer(u) return units[u] and units[u].exists and units[u].player or false end
function UnitIsConnected(u) return units[u] and units[u].connected or false end
function UnitClass(u) local x = units[u] if not (x and x.exists) then return nil end if hideIdentity and x.id ~= "player" then return SECRET, SECRET end return "Class", x.class end
function UnitName(u) local x = units[u] if not (x and x.exists) then return nil end
  if x.id == "player" then return "Bonhomme", "Enthalpic" end
  if hideIdentity then return SECRET, SECRET end
  return x.name, x.surname or "Other" end
function UnitPowerType(u) local x = units[u] if not (x and x.exists) then return nil end return x.power, "POWER" end
function UnitInRange() return SECRET, SECRET end          -- always secret on this client: must not be used
raid = false
function IsInRaid() return raid end
function GetNumGroupMembers() local n = 0 for i = 1, 40 do if units["raid" .. i] then n = i end end return n end
C_UnitAuras = { GetBuffDataByIndex = function(u, i)
  local x = units[u]
  if not (x and x.exists) then return nil end
  if hideAuras then return SECRET end
  return x.buffs[i]
end }
-- a blessing on a unit: bless("party1", "Blessing of Might", 3000, true) = from you, 3000 s left of an hour.
-- isFromPlayerOrPlayerPet is true for ANY player's cast, as in the client, so it says nothing about whose it is
function bless(u, name, left, mine)
  local x = units[u]
  x.buffs[#x.buffs + 1] = { name = name, expirationTime = left and (clock + left) or 0, duration = 3600, sourceUnit = mine and "player" or "party4", isFromPlayerOrPlayerPet = true }
  fire("UNIT_AURA", u)
end
function unbless(u) units[u].buffs = {} fire("UNIT_AURA", u) end

-- macros: count every write, and every write made in a fight (the client refuses those)
macroCap = 18
edits, editsInFight, makesInFight = 0, 0, 0
function CreateMacro(n, icon, body, perCharacter)
  if combat then makesInFight = makesInFight + 1 error("CreateMacro in combat") end
  local first, last = perCharacter and 121 or 1, perCharacter and (120 + macroCap) or 120
  for i = first, last do if not macros[i] then macros[i] = { n, body } return i end end
  return nil
end
function EditMacro(i, n, icon, body)
  if combat then editsInFight = editsInFight + 1 error("EditMacro in combat") end
  edits = edits + 1
  macros[i][2] = body
end
function body(name) local i = GetMacroIndexByName(name) if i == 0 then return nil end return macros[i][2] end

-- a press, read the way the client's macro conditions read: returns the spell and the unit it lands on
local function cond(c)
  local u, ok = "target", true
  for word in string.gmatch(c, "[^,]+") do
    word = string.match(word, "^%s*(.-)%s*$")
    local x = units[u]
    if string.sub(word, 1, 1) == "@" then u = string.sub(word, 2)
    elseif word == "help" then ok = ok and x ~= nil and x.exists and x.friend == true
    elseif word == "harm" then ok = ok and x ~= nil and x.exists and x.friend == false
    elseif word == "nodead" then ok = ok and not (x and x.dead)
    elseif word == "exists" then ok = ok and x ~= nil and x.exists
    else error("the mock does not know the macro condition '" .. word .. "'") end
  end
  if u ~= "target" and u ~= "player" and not (units[u] and units[u].exists) and not string.find(c, "help") then ok = false end
  return ok, u
end
function press(name)
  local text = body(name)
  if not text then return nil end
  for line in string.gmatch(text, "[^\n]+") do
    local rest = string.match(line, "^/cast%s+(.*)$")
    if rest then
      for clause in string.gmatch(rest .. ";", "(.-);") do
        local spell, sets = string.match(clause, "^%s*(.-)%s*$"), {}
        while true do
          local c, r = string.match(spell, "^%[(.-)%]%s*(.*)$")
          if not c then break end
          sets[#sets + 1] = c
          spell = r
        end
        if #sets == 0 then return spell, "target" end
        for _, c in ipairs(sets) do
          local ok, u = cond(c)
          if ok then return spell, u end
        end
      end
    end
  end
  return nil
end
function pressed(name) local s, u = press(name) return tostring(s) .. " > " .. tostring(u) end

-- record what the panel draws
local orig = NewObject
function NewObject(...)
  local o = orig(...)
  o.SetText = function(self, t) self.text = t end
  o.SetTextColor = function(self, r, g, b) self.textColor = { r, g, b } end
  o.StartMoving = function(self) self.moving = true end
  o.StopMovingOrSizing = function(self) self.moving = false end
  o.GetPoint = function(self) return "CENTER", UIParent, "CENTER", 10, 20 end
  o.UnregisterAllEvents = function(self) self.ev = {} end
  o.GetFont = function(self) return self.font or "Fonts\\FRIZQT__.TTF", self.fontSize or 10, self.fontFlags or "" end
  o.SetFont = function(self, file, size, flags) self.font, self.fontSize, self.fontFlags = file, size, flags end
  o.SetShadowColor = function(self, ...) self.shadow = { ... } end
  return o
end
function panel() return BonhommeHUDBlessings end
function panelText()
  local p, t = BonhommeHUDBlessings, {}
  if not (p and p.shown) then return "" end
  for _, f in ipairs(created) do
    if f.kind == "FontString" and f.text and f.text ~= "" then
      local q = f.parent
      if q == p or (q and q.parent == p and q.shown) then t[#t + 1] = f.text end
    end
  end
  return (string.gsub(table.concat(t, " | "), "|c%x%x%x%x%x%x%x%x(.-)|r", "%1"))
end
function plain() local t = {} for i = 1, #printed do t[i] = (string.gsub(printed[i], "|c%x%x%x%x%x%x%x%x(.-)|r", "%1")) end return table.concat(t, "\n") end

-- friendly nameplates: the hit test insets ElvUI sets (10000 = no mouse at all), and ElvUI's own switch
plateInset = 10000
C_NamePlateManager = { GetNamePlateHitTestInsets = function(kind) return plateInset, plateInset, plateInset, plateInset end }
function elvPlates(through)
  local E = ElvUI[1]
  E.db = E.db or {}
  E.db.nameplates = { clickThrough = { friendly = through, enemy = false } }
  E.NamePlates = { SetNamePlateClickThrough = function(self) plateInset = E.db.nameplates.clickThrough.friendly and 10000 or -10000 clickThroughCalls = (clickThroughCalls or 0) + 1 end }
  function E:GetModule(name) return name == "NamePlates" and E.NamePlates or nil end
end
'''

L24 = '''spells = { ["Blessing of Might"] = 19835, ["Blessing of Wisdom"] = 19850, ["Blessing of Kings"] = 20217,
  ["Blessing of Protection"] = 5599, ["Blessing of Freedom"] = 1044, ["Purify"] = 1152, ["Hammer of Justice"] = 5588 }'''


class BlessWorld:
    def __init__(self, cls='PALADIN', setup=L24, load=FILES, login=True, saved=None):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute(GAME)
        self.lua.execute('units.player.class = "%s"' % cls)
        if saved:
            self.lua.execute(saved)
        if setup:
            self.lua.execute(setup)
        self.before = self.names()
        self.lua.execute('NS = {}')
        for name in load:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        if login:
            self.login()

    def names(self):
        return set(self.lua.eval('(function() local t = {} for k in pairs(_G) do t[#t + 1] = tostring(k) end return table.concat(t, "\\n") end)()').split('\n'))

    def login(self):
        for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
            self.fire(e, 'BonhommeHUD')
        self.advance(10)
        self.tick(1)

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def advance(self, s): self.lua.globals().advance(s)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, t): self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)
    def said(self, t): return t in self.ev('plain()')
    def clear(self): self.lua.execute('printed = {}')
    def body(self, name): return self.ev('body("%s")' % name)
    def press(self, name='Bless'): return self.ev('pressed("%s")' % name)
    def panel(self): return self.ev('panelText()')
    def shown(self): return bool(self.ev('BonhommeHUDBlessings ~= nil and BonhommeHUDBlessings.shown == true'))

    def tick(self, seconds=1.0, step=0.05):
        """Frames go by: the clock moves and the addon's own clock runs, as OnUpdate does in the game."""
        n = int(round(seconds / step))
        for _ in range(n):
            self.advance(step)
            self.run('if NS.Bless then NS.Bless.Tick(%r) end' % step)

    def hover(self, spec):
        """Put a unit under the cursor (the client fires UPDATE_MOUSEOVER_UNIT), or take it away (it fires nothing)."""
        if spec is None:
            self.run('gone("mouseover")')
        else:
            self.run('unit("mouseover", %s)' % spec)
            self.fire('UPDATE_MOUSEOVER_UNIT')
        self.tick(0.3)

    def target(self, spec):
        self.run('gone("target")' if spec is None else 'unit("target", %s)' % spec)
        self.fire('PLAYER_TARGET_CHANGED')
        self.tick(0.3)

    def fight(self, on):
        if on:
            self.fire('PLAYER_REGEN_DISABLED')      # the client sends this BEFORE it locks protected calls
            self.run('combat = true')
        else:
            self.run('combat = false')
            self.fire('PLAYER_REGEN_ENABLED')
        self.tick(0.6)


CHAIN = '[@mouseover,help,nodead][help,nodead][@player]'
MIGHT, WISDOM, KINGS = 'Blessing of Might', 'Blessing of Wisdom', 'Blessing of Kings'


print('== 0. loads, and the game\'s action targeting option')
w = BlessWorld()
check('the .toc lists Bless.lua, before State.lua (after which only the Polestar part, the login pass and the self-check load)', ('Bless.lua' in LISTED and LISTED.index('Bless.lua') < LISTED.index('State.lua'), LISTED[LISTED.index('State.lua'):]), (True, ('State.lua', 'Polestar.lua', 'All.lua', 'Check.lua')))
check('no error line in chat at login', any(('error' in x.lower() or 'Bless.lua:' in x) for x in w.ev('plain()').split('\n')), False)
w2 = BlessWorld(setup=L24 + '\ncvars.SoftTargetEnemy = "2"')
check('SoftTargetEnemy: a 2 is moved to 3 at login (the game option "Enable Action Targeting" reads as on only at 3) and the 2 is remembered for /bhud revert', (w2.ev('cvars.SoftTargetEnemy'), w2.ev('BonhommeHUDDB.prev.A.SoftTargetEnemy')), ('3', '2'))
without = BlessWorld(load=tuple(n for n in FILES if n != 'Bless.lua'))
check('the one global Bless.lua adds is the panel\'s frame name, as the 1.3.0 tracker did', sorted((w.names() - w.before) - (without.names() - without.before)), ['BonhommeHUDBlessings'])
check('the old tracker is gone from the main file', any(k in SRC['BonhommeHUD.lua'] for k in ('BlessToggle', 'DiscoverBlessings', 'bFrame')), False)

print('== 1. which blessings this character has')
check('found by the client\'s own answer: Might, Wisdom, Kings to hand out; Freedom, Protection on demand',
      w.ev('(function() local t = {} for _, f in ipairs(NS.Bless.Known()) do t[#t + 1] = f.key .. ":" .. f.kind end table.sort(t) return table.concat(t, " ") end)()'),
      'freedom:now kings:long might:long protection:now wisdom:long')
b = BlessWorld(setup='spells = { ["Blessing of Might"] = 19740 }\nbook = { { name = "Blessing of Might" }, { name = "Blessing of Wisdom", future = true }, { name = "Holy Light" }, { name = "Blessing of Zeal" } }')
check('the spellbook counts too; a spell not learned yet does not; a blessing this file never heard of gets a macro',
      (b.ev('(function() local t = {} for _, f in ipairs(NS.Bless.Known()) do t[#t + 1] = f.key end table.sort(t) return table.concat(t, " ") end)()'), b.body('bZeal') is not None, b.body('bWisdom')),
      ('might zeal', True, None))
check('the unknown blessing is cast on demand, never handed out by the Bless key', (b.body('bZeal'), b.press()), ('#showtooltip Blessing of Zeal\n/stopcasting\n/cast %s Blessing of Zeal' % CHAIN, MIGHT + ' > player'))
n = BlessWorld(setup='spells = {}')
check('a level 1 paladin: no macro, no panel, no clock', (n.body('Bless'), n.shown(), n.ev('NS.Bless.Macros().Bless')), (None, False, None))
n.slash('bless')
check('... and /bhud bless says so', n.said('no blessing trained yet'), True)
n.run(L24)
n.fire('SPELLS_CHANGED'); n.advance(3); n.tick(1)
check('... and training them starts it without a reload', (n.body('Bless') is not None, n.press()), (True, MIGHT + ' > player'))

print('== 2. the macros')
names = ['Bless', 'bFree', 'bProt', 'bKings', 'bMight', 'bWisdom']
check('made on this character, after the four of 1.1.0: the one key, then on demand, then the rest', [w.ev('macros[%d] and macros[%d][1]' % (i, i)) for i in range(121, 132)],
      ['moPurify', 'moHoJ', 'moRepent', 'Bubble', 'Bless', 'bFree', 'bProt', 'bKings', 'bMight', 'bWisdom', None])
check('all six blessing macros exist and are this addon\'s own', [w.ev('NS.Bless.Macros()["%s"]' % x) for x in names], ['ours'] * 6)
check('the paladin macros of 1.1.0 are still made', [w.body(x) is not None for x in ('moPurify', 'moHoJ', 'Bubble')], [True, True, True])
check('bMight', w.body('bMight'), '#showtooltip Blessing of Might\n/cast %s Blessing of Might' % CHAIN)
check('bFree stops a cast first, since you press it in a hurry', w.body('bFree'), '#showtooltip Blessing of Freedom\n/stopcasting\n/cast %s Blessing of Freedom' % CHAIN)
check('Bless, alone: one blessing for every place', w.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
check('every body fits a macro (255) and every name fits (16)', all(len(w.body(x)) <= 255 and len(x) <= 16 for x in names), True)
check('filed as this addon\'s own for this character, like the 1.1.0 macros', [bool(w.ev('BonhommeHUDDB.macros["Bonhomme Enthalpic"]["%s"]' % x)) for x in names], [True] * 6)
check('said once in chat', w.said('new macros for your blessings: Bless, bFree, bKings, bMight, bProt, bWisdom'), True)
t = BlessWorld(saved='macros[121] = { "Bless", "/say mine" }')
check('a macro of yours named Bless is left alone', (t.body('Bless'), t.ev('NS.Bless.Macros().Bless'), t.body('bMight') is not None), ('/say mine', 'taken', True))
t.hover('{ class = "MAGE", name = "Jaina" }')
check('... and never rewritten', (t.body('Bless'), t.ev('edits')), ('/say mine', 0))
t.clear(); t.slash('bless')
check('... /bhud bless names it', t.said('A macro of yours already has the name, left alone: Bless'), True)
f = BlessWorld(setup=L24 + '\nmacroCap = 6')
check('two free slots left: the one key and Freedom get them', [f.ev('NS.Bless.Macros()["%s"]' % x) for x in names], ['ours', 'ours', 'full', 'full', 'full', 'full'])
check('... and the ones without a slot are named once', (f.said('no free character macro slot for: bKings, bMight, bProt, bWisdom'), f.ev('plain()').count('no free character macro slot')), (True, 1))
f.run('macros[121] = nil macros[122] = nil'); f.slash('bless keys on'); f.tick(1)
check('... two macros deleted, /bhud bless keys on: the next two are made', [f.ev('NS.Bless.Macros()["%s"]' % x) for x in names], ['ours', 'ours', 'ours', 'ours', 'full', 'full'])
k = BlessWorld(saved='BonhommeHUDDB = { trimmed = true, bless = { on = true, keys = false } }')
check('/bhud bless keys off, saved: no blessing macro is made', (k.body('Bless'), k.body('bMight'), k.body('moPurify') is not None), (None, None, True))
k.slash('bless keys on'); k.tick(1)
check('... keys on makes them', (k.body('Bless') is not None, k.press()), (True, MIGHT + ' > player'))
d = BlessWorld(saved='BonhommeHUDDB = { trimmed = true, enabled = false }')
check('after /bhud revert (addon disabled) no blessing macro is made', d.body('Bless'), None)

print('== 3. one press, alone')
check('nothing under the cursor, no target: Might on you', w.press(), MIGHT + ' > player')
check('bWisdom alone: Wisdom on you', w.press('bWisdom'), WISDOM + ' > player')
check('bFree alone: Freedom on you', w.press('bFree'), 'Blessing of Freedom > player')
w.target('{ class = "WARRIOR", name = "Orc", friend = false }')
check('an enemy targeted: still you', (w.press(), w.press('bProt')), (MIGHT + ' > player', 'Blessing of Protection > player'))
w.target(None)

print('== 4. the ally under the cursor: the body, a party or raid frame, a nameplate that takes the mouse')
w.run('edits = 0')
w.hover('{ class = "MAGE", name = "Jaina" }')
check('a mage: Wisdom, on her', w.press(), WISDOM + ' > mouseover')
check('... the macro names a blessing per place', w.body('Bless'), '#showtooltip\n/cast [@mouseover,help,nodead] Blessing of Wisdom; [help,nodead][@player] Blessing of Might')
check('... written once', w.ev('edits'), 1)
w.hover(None)
check('the cursor leaves her (the client sends no event): you, Might, at once', w.press(), MIGHT + ' > player')
w.hover('{ class = "WARRIOR", name = "Garrosh", power = 1 }')
check('a warrior: Might', w.press(), MIGHT + ' > mouseover')
w.hover('{ class = "ROGUE", name = "Valeera", power = 3 }')
check('a rogue: Might', w.press(), MIGHT + ' > mouseover')
w.hover('{ class = "HUNTER", name = "Rexxar" }')
check('a hunter: Might', w.press(), MIGHT + ' > mouseover')
w.hover('{ class = "DRUID", name = "Hamuul", power = 3 }')
check('a druid in cat form (energy): Might', w.press(), MIGHT + ' > mouseover')
w.hover('{ class = "DRUID", name = "Hamuul", power = 0 }')
check('the same druid as a caster: Wisdom', w.press(), WISDOM + ' > mouseover')
for cls in ('PRIEST', 'WARLOCK', 'SHAMAN', 'PALADIN'):
    w.hover('{ class = "%s", name = "Ally" }' % cls)
    check('a %s: Wisdom' % cls.lower(), w.press(), WISDOM + ' > mouseover')
check('each specific macro goes to the ally under the cursor too', (w.press('bKings'), w.press('bFree'), w.press('bProt')), (KINGS + ' > mouseover', 'Blessing of Freedom > mouseover', 'Blessing of Protection > mouseover'))
w.hover('{ class = "MAGE", name = "Enemy", friend = false }')
check('an enemy under the cursor: you', w.press(), MIGHT + ' > player')
w.hover('{ class = "MAGE", name = "Jaina", dead = true }')
check('a dead ally under the cursor: you', w.press(), MIGHT + ' > player')
w.hover('{ class = "PALADIN", name = "Bonhomme", id = "player" }')
check('your own frame under the cursor: your own blessing', w.press(), MIGHT + ' > mouseover')
w.hover(None)

print('== 5. a friendly target (how an ally is picked on a controller)')
w.target('{ class = "PRIEST", name = "Anduin" }')
check('a priest targeted, nothing under the cursor: Wisdom on the target', w.press(), WISDOM + ' > target')
w.hover('{ class = "WARRIOR", name = "Garrosh", power = 1 }')
check('cursor on a warrior AND a priest targeted: the cursor wins, Might', w.press(), MIGHT + ' > mouseover')
check('... the macro holds both', w.body('Bless'), '#showtooltip\n/cast [@mouseover,help,nodead] Blessing of Might; [help,nodead] Blessing of Wisdom; [@player] Blessing of Might')
w.hover(None)
check('... the cursor leaves: back to the target', w.press(), WISDOM + ' > target')
w.target(None)
check('... the target is dropped: you', w.press(), MIGHT + ' > player')

print('== 6. round the party with nothing pointed at')
p = BlessWorld()
p.run('unit("party1", { class = "WARRIOR", name = "Garrosh", power = 1 }) unit("party2", { class = "MAGE", name = "Jaina" }) unit("party3", { class = "PRIEST", name = "Anduin" }) unit("party4", { class = "ROGUE", name = "Valeera", power = 3, near = false })')
p.run('bless("party3", "Blessing of Wisdom", 3000, false)')
p.fire('GROUP_ROSTER_UPDATE'); p.tick(1)
check('you have none yet: you first', p.press(), MIGHT + ' > player')
p.run('bless("player", "Blessing of Might", 3600, true)'); p.tick(1)
check('then the warrior, Might', p.press(), MIGHT + ' > party1')
check('... the macro names him and still ends on you', p.body('Bless'), '#showtooltip\n/cast [@mouseover,help,nodead][help,nodead][@party1,help,nodead][@player] Blessing of Might')
p.run('bless("party1", "Blessing of Might", 3600, true)'); p.tick(1)
check('then the mage, Wisdom', p.press(), WISDOM + ' > party2')
p.run('bless("party2", "Blessing of Wisdom", 3600, true)'); p.tick(1)
check('the priest has another paladin\'s Wisdom and the rogue is out of reach: back to you', p.press(), MIGHT + ' > player')
check('... the panel stays up for the rogue and says why', (p.shown(), 'Valeera | ! needs Might  out of reach' in p.panel()), (True, True))
p.run('units.party4.near = true'); p.tick(6)
check('the rogue comes into reach: Might on her', p.press(), MIGHT + ' > party4')
p.run('bless("party4", "Blessing of Might", 3600, true)'); p.tick(1)
check('everyone covered: you, and the panel goes away', (p.press(), p.shown()), (MIGHT + ' > player', False))
p.hover('{ class = "MAGE", name = "Jaina", id = "party2" }')
check('pointing still wins over the round', p.press(), WISDOM + ' > mouseover')
p.hover(None)
p.run('units.party2.buffs = {} units.party2.dead = true'); p.fire('UNIT_AURA', 'party2'); p.tick(1)
check('a dead party member is skipped', p.press(), MIGHT + ' > player')
p.run('units.party2.dead = false units.party2.connected = false'); p.tick(6)
check('an offline one too', p.press(), MIGHT + ' > player')
p.run('units.party2.connected = true'); p.tick(6)
check('back online without a blessing: her again', p.press(), WISDOM + ' > party2')
p.run('units.party2.dead = true'); p.tick(0)
check('she dies between the look and the press: the macro falls to you with YOUR blessing, never hers on you', p.press(), MIGHT + ' > player')
p.run('units.party2.dead = false')
p.slash('bless round off'); p.tick(1)
check('/bhud bless round off: with nothing pointed at, always you', (p.press(), p.body('Bless')), (MIGHT + ' > player', '#showtooltip\n/cast %s Blessing of Might' % CHAIN))
check('... the panel still shows who lacks one', 'Jaina | ! needs Wisdom' in p.panel(), True)
p.slash('bless round on'); p.tick(1)
check('/bhud bless round on: her again', p.press(), WISDOM + ' > party2')
p.run('bless("party2", "Blessing of Kings", 3600, true)'); p.tick(1)
check('you gave her Kings by hand: she counts as covered, the round does not come back for her', (p.press(), p.shown(), p.ev('(function() for _, r in ipairs(NS.Bless.Rows()) do if r.name == "Jaina" then return r.state .. " " .. r.has.label end end end)()')), (MIGHT + ' > player', False, 'ok Kings'))
p.run('units.player.buffs = {} bless("player", "Blessing of Might", 200, true)'); p.tick(1)
check('your own Might has 3 minutes left of an hour: the panel comes up and says so', (p.shown(), 'You | Might 3m left' in p.panel(), p.press()), (True, True, MIGHT + ' > player'))
p.run('units.party3.buffs = {} bless("party3", "Blessing of Wisdom", 100, false)'); p.tick(1)
check('another paladin\'s blessing running out is not yours to renew', 'Anduin | Wisdom, another paladin\'s' in p.panel(), True)

print('== 7. a raid')
r = BlessWorld()
r.run('raid = true')
r.run('unit("raid1", { class = "WARRIOR", name = "Garrosh", power = 1 }) unit("raid2", { class = "PALADIN", name = "Bonhomme", id = "player" }) unit("raid3", { class = "MAGE", name = "Jaina" })')
r.run('for i = 4, 14 do unit("raid" .. i, { class = "PRIEST", name = "P" .. i }) end')
r.run('units.raid2.buffs = units.player.buffs')
r.fire('GROUP_ROSTER_UPDATE'); r.tick(1)
check('you are found among the raid units and come first', (r.press(), r.ev('(function() for _, x in ipairs(NS.Bless.Rows()) do if x.own then return x.unit end end end)()')), (MIGHT + ' > player', 'raid2'))
r.run('bless("player", "Blessing of Might", 3600, true)'); r.tick(1)
check('then raid1, the warrior', r.press(), MIGHT + ' > raid1')
r.run('bless("raid1", "Blessing of Might", 3600, true)'); r.tick(1)
check('then raid3, the mage', r.press(), WISDOM + ' > raid3')
check('the panel shows ten rows and counts the rest', ('+4 more' in r.panel(), r.panel().count('needs')), (True, 10))
r.run('unit("raid40", { class = "MAGE", name = "Far" }) for i = 3, 14 do units["raid" .. i].near = false end units.raid40.near = true'); r.fire('GROUP_ROSTER_UPDATE'); r.tick(1)
check('raid40: the longest macro this can write still fits', (r.press(), len(r.body('Bless')) <= 255), (WISDOM + ' > raid40', True))

print('== 8. your picks')
s = BlessWorld()
s.slash('bless me kings'); s.tick(0.5)
check('/bhud bless me kings', (s.press(), s.said('you now give yourself Kings')), (KINGS + ' > player', True))
s.slash('bless me auto'); s.tick(0.5)
check('/bhud bless me auto: the default, Might', s.press(), MIGHT + ' > player')
s.slash('bless class mage kings')
s.hover('{ class = "MAGE", name = "Jaina" }')
check('/bhud bless class mage kings', s.press(), KINGS + ' > mouseover')
s.hover('{ class = "SHAMAN", name = "Thrall" }')
check('a shaman: Wisdom by default', s.press(), WISDOM + ' > mouseover')
s.slash('bless set might'); s.tick(0.5)
check('/bhud bless set might with the cursor on him: kept by name', (s.press(), s.ev('BonhommeHUDDB.bless.who.Thrall'), s.said('Thrall now gets Might')), (MIGHT + ' > mouseover', 'might', True))
s.hover('{ class = "SHAMAN", name = "Rehgar" }')
check('... another shaman keeps the default', s.press(), WISDOM + ' > mouseover')
s.hover('{ class = "SHAMAN", name = "Thrall" }')
s.slash('bless set auto'); s.tick(0.5)
check('/bhud bless set auto puts his default back', (s.press(), s.ev('BonhommeHUDDB.bless.who.Thrall')), (WISDOM + ' > mouseover', None))
s.clear(); s.slash('bless me freedom')
check('Freedom is not handed out by the Bless key, and the answer says where it is', (s.said('Freedom is cast on demand, with its own macro bFree'), s.ev('BonhommeHUDDB.bless.me')), (True, None))
s.clear(); s.slash('bless me sanctuary')
check('a blessing you have not trained is refused', (s.said('you have not trained Blessing of Sanctuary yet'), s.ev('BonhommeHUDDB.bless.me')), (True, None))
s.clear(); s.slash('bless class gnome might')
check('an unknown class gets the usage line', s.said('usage: /bhud bless class druid might'), True)
s.hover(None); s.clear(); s.slash('bless set kings')
check('/bhud bless set with nobody pointed at says what to do', s.said('put your cursor on a friendly player or target one first'), True)
nw = BlessWorld(setup='spells = { ["Blessing of Might"] = 19740, ["Blessing of Kings"] = 20217 }')
nw.hover('{ class = "MAGE", name = "Jaina" }')
check('Wisdom not trained: a mage gets Kings, the next best', nw.press(), KINGS + ' > mouseover')
nm = BlessWorld(setup='spells = { ["Blessing of Wisdom"] = 19742 }')
check('only Wisdom trained: you get Wisdom', nm.press(), WISDOM + ' > player')

print('== 9. a fight')
c = BlessWorld()
c.run('unit("party1", { class = "MAGE", name = "Jaina" })'); c.fire('GROUP_ROSTER_UPDATE')
c.run('bless("player", "Blessing of Might", 3600, true)'); c.tick(1)
check('before the fight the macro points at the mage', (c.press(), c.body('Bless')), (WISDOM + ' > party1', '#showtooltip\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Might; [@party1,help,nodead] Blessing of Wisdom; [@player] Blessing of Might'))
c.fight(True)
check('the moment the fight starts it is put back to your own blessing for every place', c.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
c.run('edits = 0')
c.hover('{ class = "MAGE", name = "Jaina", id = "party1" }')
c.run('unbless("player")'); c.fire('GROUP_ROSTER_UPDATE'); c.fire('SPELLS_CHANGED'); c.advance(5); c.tick(2)
c.slash('bless me kings'); c.slash('bless class mage kings'); c.slash('bless keys on'); c.slash('bless plates on'); c.tick(1)
check('in the fight nothing is written, whatever happens', (c.ev('edits'), c.ev('editsInFight'), c.ev('makesInFight')), (0, 0, 0))
check('... a press on the mage under the cursor gives her your blessing, as /bhud bless says', c.press(), MIGHT + ' > mouseover')
check('... and bWisdom is the key for her', c.press('bWisdom'), WISDOM + ' > mouseover')
check('the panel steps aside in a fight: its rows would be the ones from before the pull', c.shown(), False)
c.slash('bless show always'); c.tick(0.5)
check('... kept always up, it is one line in a fight, read back from the macro, and no stale row', c.panel(), 'Bless: Might  in a fight: cursor ally, target, else you')
c.slash('bless show needed'); c.tick(0.5)
c.clear(); c.slash('bless')
check('/bhud bless says it too', c.said('Bless key, in a fight:'), True)
c.hover(None)
c.fight(False)
check('after the fight it picks per player again (you chose Kings for yourself during it)', c.press(), KINGS + ' > player')
c.run('bless("player", "Blessing of Kings", 3600, true)'); c.tick(1)
check('... then the mage, Kings as picked for mages', c.press(), KINGS + ' > party1')
lf = BlessWorld(login=False)
lf.run('combat = true')
lf.login()
check('logging in during a fight: no macro is made in it', (lf.body('Bless'), lf.ev('makesInFight')), (None, 0))
lf.fight(False); lf.advance(3); lf.tick(1)
check('... they are made when it ends', (lf.body('Bless') is not None, lf.press()), (True, MIGHT + ' > player'))
lo = BlessWorld()
lo.hover('{ class = "MAGE", name = "Jaina" }')
lo.fire('PLAYER_LOGOUT')
check('logging out with a mage under the cursor: the saved macro is the plain one', lo.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)

print('== 10. the game hiding things')
h = BlessWorld()
h.run('unit("party1", { class = "MAGE", name = "Jaina" }) unit("party2", { class = "WARRIOR", name = "Garrosh", power = 1 })'); h.fire('GROUP_ROSTER_UPDATE')
h.run('bless("player", "Blessing of Might", 3600, true)'); h.tick(1)
h.run('hideAuras = true'); h.fire('UNIT_AURA', 'party1'); h.tick(1)
check('buffs hidden: nobody is called "missing", and a press goes to you', (h.press(), 'needs' in h.panel(), [x for x in h.ev('(function() local t = {} for _, r in ipairs(NS.Bless.Rows()) do t[#t + 1] = r.state end return table.concat(t, " ") end)()').split()]), (MIGHT + ' > player', False, ['hidden', 'hidden', 'hidden']))
h.run('hideAuras = false hideIdentity = true'); h.fire('UNIT_AURA', 'party1'); h.tick(1)
check('class and name hidden: the power type decides, no error', (h.press(), h.ev('#printed > 0 and string.find(printed[#printed], "error") ~= nil')), (WISDOM + ' > party1', False))
h.hover('{ class = "WARRIOR", name = "Garrosh", power = 1 }')
check('... a rage user under the cursor still gets Might', h.press(), MIGHT + ' > mouseover')
h.hover(None)
check('UnitInRange (always secret on this client) is never called by this file', 'UnitInRange' in re.sub(r'--[^\n]*', '', SRC['Bless.lua']), False)

print('== 11. the panel')
a = BlessWorld()
check('alone with no blessing on you: the panel is up and says what a press does', (a.shown(), a.panel()), (True, 'Bless: Might on you | You | ! needs Might'))
a.run('bless("player", "Blessing of Might", 3600, true)'); a.tick(1)
check('blessed: it goes away', a.shown(), False)
a.slash('bless show always'); a.tick(0.5)
check('/bhud bless show always keeps it up', (a.shown(), a.panel()), (True, 'Bless: Might on you | You | Might 59m'))
a.hover('{ class = "MAGE", name = "Jaina" }')
check('the first line follows the cursor', a.panel().split(' | ')[0], 'Bless: Wisdom on Jaina  under your cursor')
a.hover(None)
a.target('{ class = "PRIEST", name = "Anduin" }')
check('... and the target', a.panel().split(' | ')[0], 'Bless: Wisdom on Anduin  your target')
a.target(None)
a.slash('bless show needed'); a.tick(0.5)
check('/bhud bless show needed: away again', a.shown(), False)
a.slash('bless unlock')
check('/bhud bless unlock shows it and gives it the mouse', (a.shown(), a.ev('panel().mouse'), a.ev('BonhommeHUDDB.bless.unlocked')), (True, True, True))
check('... with a thin outline to drag by and still no fill (the addon\'s one panel code, as for the gold plan)', (a.ev('panel().backdrop.bgFile'), a.ev('panel().backdrop.edgeFile ~= nil'), a.ev('panel().borderColor[4]')), (None, True, 0.6))
a.run('panel().scripts.OnDragStart(panel()) panel().scripts.OnDragStop(panel())')
check('a drag is remembered', (a.ev('BonhommeHUDDB.bless.point[1]'), a.ev('BonhommeHUDDB.bless.point[3]')), ('CENTER', 10))
a.slash('bless lock'); a.tick(0.5)
check('/bhud bless lock: no mouse, and away since nobody needs anything', (a.ev('panel().mouse'), a.shown()), (False, False))
check('the panel has no background and no border: nothing solid over the game', a.ev('panel().backdrop'), None)
a.slash('bless show always'); a.tick(0.5)
check('... its text is outlined instead, every line of it', a.ev('(function() local n, bare = 0, 0 for _, f in ipairs(created) do if f.kind == "FontString" and (f.parent == panel() or (f.parent and f.parent.parent == panel())) then n = n + 1 if not string.find(f.fontFlags or "", "OUTLINE", 1, true) then bare = bare + 1 end end end return n .. " lines, " .. bare .. " without an outline" end)()'), '3 lines, 0 without an outline')
a.slash('panels 100'); a.tick(0.5)
check('/bhud panels 100 gives it the plate the old tracker had, and the text its own font back', (a.ev('panel().backdropColor[4]'), a.ev('panel().borderColor[4]'), a.ev('(function() local n, bare = 0, 0 for _, f in ipairs(created) do if f.kind == "FontString" and (f.parent == panel() or (f.parent and f.parent.parent == panel())) then n = n + 1 if not string.find(f.fontFlags or "", "OUTLINE", 1, true) then bare = bare + 1 end end end return n .. " lines, " .. bare .. " without an outline" end)()')), (0.78, 1, '3 lines, 3 without an outline'))
a.slash('panels 50'); a.tick(0.5)
check('/bhud panels 50: half of that', a.ev('string.format("%.2f", panel().backdropColor[4])'), '0.39')
a.slash('panels 0'); a.tick(0.5)
check('/bhud panels 0: bare and outlined again', (a.ev('panel().backdrop'), a.ev('(function() local n, bare = 0, 0 for _, f in ipairs(created) do if f.kind == "FontString" and (f.parent == panel() or (f.parent and f.parent.parent == panel())) then n = n + 1 if not string.find(f.fontFlags or "", "OUTLINE", 1, true) then bare = bare + 1 end end end return n .. " lines, " .. bare .. " without an outline" end)()')), (None, '3 lines, 0 without an outline'))
a.clear(); a.slash('bless')
check('/bhud bless says so', a.said('no backgrounds (/bhud panels)'), True)
a.clear(); a.slash('bless alpha 0.2')
check('/bhud bless alpha has no setting of its own: it names /bhud panels and changes nothing', (a.said('/bhud panels 0 to 100 sets the background of every panel'), a.ev('panel().backdrop'), a.ev('BonhommeHUDDB.bless.alpha')), (True, None, None))
a.slash('bless show needed'); a.tick(0.5)
a.slash('bless off'); a.run('unbless("player")'); a.tick(1)
check('/bhud bless off: no panel even when you lack one; the key still works', (a.shown(), a.press()), (False, MIGHT + ' > player'))
a.slash('bless on'); a.tick(0.5)
check('/bhud bless on', a.shown(), True)
old = BlessWorld(saved='BonhommeHUDDB = { trimmed = true, bless = { on = true, unlocked = true, point = { "TOP", "TOP", 5, -5 } } }')
check('a 1.10.0 saved table (unlocked by default then): pinned once, place kept', (old.ev('BonhommeHUDDB.bless.unlocked'), old.ev('BonhommeHUDDB.bless.v'), old.ev('BonhommeHUDDB.bless.point[1]')), (False, 2, 'TOP'))
check('... and the panel does not take the mouse', old.ev('panel() and panel().mouse'), False)

print('== 12. /bhud bless in plain words')
q = BlessWorld()
q.run('elvPlates(true)')
q.run('unit("party1", { class = "MAGE", name = "Jaina" })'); q.fire('GROUP_ROSTER_UPDATE'); q.tick(1)
q.clear(); q.slash('bless')
out = q.ev('plain()')
for want in ('blessings you have: Might, Wisdom, Kings (kept up, one from you on each player); on demand: Freedom, Protection',
             'Bless key, next press: Might on you.',
             'Order: the ally under your cursor (body, party or raid frame), else your friendly target, else the next one in your group without a blessing from you, you first, else you.',
             'Who gets what: you Might; warriors, rogues, hunters and anyone on rage or energy Might; everyone else Wisdom.',
             'Macros on this character (Esc, Macros): Bless, bFree, bKings, bMight, bProt, bWisdom.',
             'Friendly nameplates do not take the mouse here',
             'Group, 2 players: no blessing from you on you (Might), Jaina (Wisdom).',
             'Panel: shown only while someone lacks a blessing or one of yours is about to run out'):
    check('says: ' + want[:70], want in out, True)
q.clear(); q.slash('bless help')
check('/bhud bless help lists the words', all(x in q.ev('plain()') for x in ('/bhud bless me X', '/bhud bless class C X', '/bhud bless round on|off', '/bhud bless keys on|off', '/bhud bless plates on|off', '/bhud bless show always|needed')), True)
q.clear(); q.slash('bless nonsense')
check('an unknown word says so and lists them', (q.said('unknown: /bhud bless nonsense'), q.said('/bhud bless me X')), (True, True))
q.clear(); q.slash('help')
check('/bhud help has the paladin line', q.said('/bhud bless  what each blessing key does right now'), True)
q.clear(); q.slash('blessings')
check('/bhud blessings is the same command', q.said('blessings you have:'), True)

print('== 13. friendly nameplates')
check('ElvUI click-through on: they do not take the mouse', (q.ev('NS.Bless.PlatesHover()'), q.ev('ElvUI[1].db.nameplates.clickThrough.friendly')), (False, True))
q.clear(); q.slash('bless plates on')
check('/bhud bless plates on: ElvUI\'s setting off, its own function called, the old value kept', (q.ev('ElvUI[1].db.nameplates.clickThrough.friendly'), q.ev('clickThroughCalls'), q.ev('BonhommeHUDDB.bless.platesPrev'), q.ev('NS.Bless.PlatesHover()')), (False, 1, True, True))
check('... and it says what that costs', q.said('a click on one targets that ally'), True)
q.clear(); q.slash('bless')
check('... /bhud bless now says a hovered nameplate counts', q.said('Friendly nameplates take the mouse: a blessing lands on a hovered nameplate.'), True)
q.clear(); q.slash('bless plates on')
check('... a second "on" changes nothing', (q.said('already take the mouse'), q.ev('BonhommeHUDDB.bless.platesPrev')), (True, True))
q.slash('bless plates off')
check('/bhud bless plates off puts it back', (q.ev('ElvUI[1].db.nameplates.clickThrough.friendly'), q.ev('BonhommeHUDDB.bless.platesPrev'), q.ev('NS.Bless.PlatesHover()')), (True, None, False))
e = BlessWorld()
e.clear(); e.slash('bless plates on')
check('no such ElvUI setting: nothing is invented, and it says so', (e.said('was not found, so nothing was changed'), e.ev('ElvUI[1].db')), (True, None))
e.run('plateInset = 0'); e.clear(); e.slash('bless plates')
check('the game\'s own answer alone is enough to say they take the mouse', e.said('Friendly nameplates take the mouse'), True)

print('== 14. another class, a fault, isolation')
pr = BlessWorld(cls='PRIEST', setup='')
check('a priest: no blessing macro, no panel', (pr.body('Bless'), pr.shown(), pr.body('moShield') is not None), (None, False, True))
pr.clear(); pr.slash('bless')
check('... /bhud bless says it is a paladin\'s', pr.said('blessings are a paladin\'s'), True)
x = BlessWorld()
x.hover('{ class = "MAGE", name = "Jaina" }')
x.run('local real = UnitCanAssist function UnitCanAssist(...) error("boom") end')
x.tick(1)
check('a game call that errors is taken as "cannot tell": your own blessing for every place, and nothing stops', (x.body('Bless'), x.said('stopped')), ('#showtooltip\n/cast %s Blessing of Might' % CHAIN, False))
x.run('function UnitCanAssist(a, b) local y = units[b] return (y and y.exists and y.friend) or false end')
x.tick(1)
check('... and when the call answers again, the mage gets Wisdom', x.press(), WISDOM + ' > mouseover')
x.run('panel().SetHeight = function() error("boom in the panel") end')
x.tick(1)
check('a fault inside this file is said once and stops only this file', (x.said('the blessing keys hit an error and stopped'), x.ev('plain()').count('hit an error and stopped')), (True, 1))
check('... the Bless macro is left on the plain order', x.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
x.clear(); x.slash('status')
check('... and the rest of /bhud still answers', x.said('version ' + re.search(r'^## Version: (\S+)$', TOC, re.M).group(1)), True)
wb = BlessWorld(load=tuple(n for n in FILES if n != 'Bless.lua'))
wb.clear(); wb.slash('bless')
check('without Bless.lua the command says so and nothing breaks', wb.said('the blessing keys did not load'), True)

print('== 15. quiet when nothing changes')
z = BlessWorld()
z.run('bless("player", "Blessing of Might", 3600, true)'); z.tick(1)
z.run('edits = 0'); z.tick(30)
check('thirty idle seconds: no macro write', z.ev('edits'), 0)
z.hover('{ class = "WARRIOR", name = "Garrosh", power = 1 }'); z.hover(None); z.hover('{ class = "ROGUE", name = "Valeera", power = 3 }')
check('cursor over allies who get the same blessing as you: still no write', z.ev('edits'), 0)

print('== 16. writes the client refuses, switches mid-session, loading screens')
rf = BlessWorld()
rf.run('refuse = true local real = EditMacro function EditMacro(...) if refuse then refused = (refused or 0) + 1 return end return real(...) end')
rf.hover('{ class = "MAGE", name = "Jaina" }')
check('a write the client silently refuses is not believed: the macro text is read back', (rf.body('Bless'), rf.ev('refused') >= 1), ('#showtooltip\n/cast %s Blessing of Might' % CHAIN, True))
n1 = rf.ev('refused'); rf.tick(1)
check('... and not hammered: at most one more try in the next second', rf.ev('refused') - n1 <= 1, True)
rf.run('refuse = false'); rf.tick(3)
check('... and it goes through once the client allows it', rf.press(), WISDOM + ' > mouseover')
ko = BlessWorld()
ko.hover('{ class = "MAGE", name = "Jaina" }')
ko.slash('bless keys off'); ko.tick(1)
check('/bhud bless keys off with a mage under the cursor: the macro is put on the plain order and stays there', (ko.body('Bless'), ko.said('blessing macros off')), ('#showtooltip\n/cast %s Blessing of Might' % CHAIN, True))
ko.run('edits = 0'); ko.hover('{ class = "PRIEST", name = "Anduin" }'); ko.hover(None); ko.tick(2)
check('... and is not rewritten again', ko.ev('edits'), 0)
rv = BlessWorld()
rv.hover('{ class = "MAGE", name = "Jaina" }')
rv.run('BonhommeHUDDB.enabled = false'); rv.tick(1)
check('the addon disabled mid-session (/bhud revert): the macro goes back to the plain order', rv.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
kf = BlessWorld(saved='BonhommeHUDDB = { trimmed = true, bless = { on = true, keys = false } }')
kf.fight(True); kf.slash('bless keys on'); kf.tick(1)
check('/bhud bless keys on in a fight: nothing made in it', (kf.body('Bless'), kf.ev('makesInFight'), kf.said('they are made when the fight ends')), (None, 0, True))
kf.fight(False); kf.advance(2); kf.tick(1)
check('... made when it ends', kf.press(), MIGHT + ' > player')
ls = BlessWorld()
ls.run('bless("player", "Blessing of Might", 3600, true)'); ls.tick(1)
ls.run('units.player.buffs = {}')                      # a loading screen: for a moment the game lists no buff
ls.fire('PLAYER_ENTERING_WORLD'); ls.tick(1)
check('right after a loading screen the panel does not flash "needs Might"', ls.shown(), False)
ls.run('bless("player", "Blessing of Might", 3500, true)'); ls.tick(4)
check('... the buffs arrive: still nothing to show', ls.shown(), False)
ls.run('unbless("player")'); ls.tick(1)
check('... and a blessing really gone shows it', ls.shown(), True)

print('== 17. whose blessing it is, a blessing you chose by hand, and what the second review found')
SMARTLY = '#showtooltip\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Might; [@party1,help,nodead] %s; [@player] Blessing of Might'
o = BlessWorld()
o.run('bless("player", "Blessing of Might", 3600, true)')
o.run('unit("party1", { class = "MAGE", name = "Jaina" })'); o.fire('GROUP_ROSTER_UPDATE')
o.run('bless("party1", "Blessing of Kings", 3000, false)'); o.tick(1)
check('another paladin\'s Kings on the mage is not taken for yours: she still gets your Wisdom', (o.press(), o.ev('NS.Bless.Rows()[2].state')), (WISDOM + ' > party1', 'missing'))
o.run('unbless("party1") bless("party1", "Blessing of Wisdom", 100, false)'); o.tick(1)
check('another paladin\'s Wisdom about to run out is theirs to renew: no press goes to her', (o.press(), o.ev('NS.Bless.Rows()[2].state'), o.ev('NS.Bless.Rows()[2].mine')), (MIGHT + ' > player', 'ok', False))
o.run('unbless("party1") bless("party1", "Blessing of Kings", 3000, true)'); o.tick(1)
check('your own Kings on her, given by hand: covered, the round leaves her alone', (o.press(), o.ev('NS.Bless.Rows()[2].state')), (MIGHT + ' > player', 'ok'))
o.run('unbless("party1") bless("party1", "Blessing of Kings", 250, true)'); o.tick(1)
check('... and when it runs out it is renewed as Kings, not swapped for the default', (o.press(), o.ev('NS.Bless.Rows()[2].state'), o.body('Bless')), (KINGS + ' > party1', 'soon', SMARTLY % KINGS))
o.hover('{ class = "MAGE", name = "Jaina", id = "party1", buffs = units.party1.buffs }')
check('... pointing at her is how you swap it: the one set for a mage', o.press(), WISDOM + ' > mouseover')
o.hover(None)
s2 = BlessWorld()
s2.run('bless("player", "Blessing of Kings", 3000, true)'); s2.tick(1)
check('Kings on yourself by hand: a press with nobody pointed at renews Kings, it does not go back to Might', (s2.press(), s2.panel()), (KINGS + ' > player', ''))
s2.fight(True)
check('... and in a fight the one blessing for every place is the one you wear', s2.body('Bless'), '#showtooltip\n/cast %s Blessing of Kings' % CHAIN)
s2.fight(False)
s2.target('{ class = "PALADIN", name = "Bonhomme", id = "player", buffs = units.player.buffs }')
check('... targeting yourself is pointing: the one set for you', s2.press(), MIGHT + ' > target')

fs = BlessWorld(setup='spells = { ["Blessing of Might"] = 19835 }\nunlearned = { ["Blessing of Wisdom"] = 19850 }')
check('a spell the client can name but you have not trained is not a blessing you have', (fs.ev('#NS.Bless.Known()'), fs.body('bWisdom'), fs.body('bMight') is not None), (1, None, True))
fs.run('unit("mouseover", { class = "MAGE", name = "Jaina" })'); fs.fire('UPDATE_MOUSEOVER_UNIT')
check('... so a mage gets Might, never a spell you cannot cast', fs.press(), MIGHT + ' > mouseover')
old = BlessWorld(setup='C_SpellBook = nil\n' + L24)
check('a client with no spellbook list and no IsSpellKnown still finds them by name, as 1.1.0 does', old.ev('#NS.Bless.Known()'), 5)

im = BlessWorld()
im.run('bless("player", "Blessing of Might", 3600, true)'); im.tick(1)
im.run('unit("mouseover", { class = "MAGE", name = "Jaina" })'); im.fire('UPDATE_MOUSEOVER_UNIT')
check('the macro is rewritten at the event itself: a press in the same frame as the hover is already right', im.press(), WISDOM + ' > mouseover')
im.run('gone("mouseover") unit("target", { class = "PRIEST", name = "Anduin" })'); im.fire('PLAYER_TARGET_CHANGED')
check('... the same for a target picked on the pad', im.press(), WISDOM + ' > target')
im.run('gone("target")'); im.fire('PLAYER_TARGET_CHANGED')
im.run('unit("party1", { class = "MAGE", name = "Jaina" })'); im.fire('GROUP_ROSTER_UPDATE'); im.tick(1)
check('(a mage joins: she is next)', im.press(), WISDOM + ' > party1')
im.run('unit("party1", { class = "WARRIOR", name = "Garrosh", power = 1 })'); im.fire('GROUP_ROSTER_UPDATE')
check('the group changes: the place that named party1 is dropped from the macro at once, so the newcomer never gets her blessing', (im.press(), im.body('Bless')), (MIGHT + ' > player', '#showtooltip\n/cast %s Blessing of Might' % CHAIN))
im.tick(1)
check('... and after the next look it is back, with his own', im.press(), MIGHT + ' > party1')

hd = BlessWorld()
hd.run('raid = true units.raid1 = units.player unit("raid2", { class = "MAGE", name = "Jaina" })'); hd.fire('GROUP_ROSTER_UPDATE')
hd.run('hideIdentity = true'); hd.tick(1)
check('the game hiding who is who: you are still found in the raid, by first name and surname', [bool(hd.ev('NS.Bless.Rows()[%d].own' % i)) for i in (1, 2)], [True, False])
sa = BlessWorld()
sa.run('unit("party1", { class = "MAGE", name = "Jaina" })'); sa.fire('GROUP_ROSTER_UPDATE')
sa.run('units.party1.buffs[1] = { name = SECRET, expirationTime = SECRET, duration = SECRET, sourceUnit = SECRET }'); sa.fire('UNIT_AURA', 'party1'); sa.tick(1)
check('a buff whose fields the game hides reads "hidden", never "missing"', sa.ev('NS.Bless.Rows()[2].state'), 'hidden')
sa.run('units.party1.buffs[1] = { name = "Blessing of Wisdom", expirationTime = clock + 3000, duration = 3600, sourceUnit = SECRET }'); sa.fire('UNIT_AURA', 'party1'); sa.tick(1)
check('a blessing whose caster the game hides counts as not yours: there, but never renewed or kept by you', (sa.ev('NS.Bless.Rows()[2].state'), sa.ev('NS.Bless.Rows()[2].mine')), ('ok', False))

pw = BlessWorld()
pw.run('bless("player", "Blessing of Might", 3600, true)')
pw.run('unit("party1", { class = "MAGE", name = "Jaina" })'); pw.fire('GROUP_ROSTER_UPDATE'); pw.tick(1)
pw.run('refuse = true local real = EditMacro function EditMacro(...) if refuse then return end return real(...) end')
pw.hover('{ class = "PRIEST", name = "Anduin" }'); pw.tick(0.5)       # a refused write: the retry clock is running
pw.run('refuse = false'); pw.hover(None)
pw.fight(True)
check('a pull right after a refused write still gets the plain text in: the write before a fight waits for nothing', pw.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
pw.fight(False)
pw.run('refuse = true'); pw.fight(True)
check('the write before a fight refused: the macro keeps its text', pw.body('Bless'), SMARTLY % WISDOM)
pw.slash('bless show always'); pw.tick(0.5)
check('... and the panel says so instead of claiming the plain order', pw.panel(), 'Bless: as it was before the fight  /bhud bless shows it')
pw.clear(); pw.slash('bless')
check('... /bhud bless prints the text the macro really holds', (pw.said('it kept the text it had before the fight'), pw.said('/cast [@mouseover,help,nodead][help,nodead] Blessing of Might; [@party1,help,nodead] Blessing of Wisdom; [@player] Blessing of Might'), pw.said('Group: not read during a fight')), (True, True, True))
pw.run('refuse = false'); pw.fight(False)
check('... after the fight it is in step again', (pw.press(), pw.panel().startswith('Bless: Wisdom on Jaina')), (WISDOM + ' > party1', True))
lag = BlessWorld()
lag.run('bless("player", "Blessing of Might", 3600, true)')
lag.run('unit("party1", { class = "MAGE", name = "Jaina" })'); lag.fire('GROUP_ROSTER_UPDATE'); lag.tick(1)
lag.fire('PLAYER_REGEN_DISABLED'); lag.tick(1)
check('the fight event came but the client\'s lock is a second late: the plain text is not undone meanwhile', lag.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
lag.tick(3)
check('... a fight event with no lock and no end after three seconds is taken as over', lag.press(), WISDOM + ' > party1')
st = BlessWorld(saved='macros[121] = { "Bless", "#showtooltip\\n/cast [@mouseover,help,nodead][help,nodead] Blessing of Might; [@party1,help,nodead] Blessing of Wisdom; [@player] Blessing of Might" }\nBonhommeHUDDB = { trimmed = true, bless = { on = true, show = "always" }, macros = { ["Bonhomme Enthalpic"] = { Bless = true } } }', login=False)
st.run('combat = true'); st.login()
check('logging in during a fight with last session\'s text still in the macro: the panel does not claim the plain order', st.panel(), 'Bless: as it was before the fight  /bhud bless shows it')
pe = BlessWorld(setup='spells = { ["Blessing of Might"] = 19835, ["Blessing of Wisdom"] = 19850 }')
pe.fight(True)
pe.run('spells["Blessing of Kings"] = 20217'); pe.fire('SPELLS_CHANGED'); pe.advance(3); pe.tick(1)
check('a blessing trained in a fight: no macro is made in it', (pe.body('bKings'), pe.ev('makesInFight')), (None, 0))
pe.fight(False); pe.advance(2); pe.tick(1)
check('... it is made when the fight ends', pe.body('bKings') is not None, True)

hm = BlessWorld()
hm.run('macros[GetMacroIndexByName("Bless")][2] = "/say my own text"')
hm.hover('{ class = "MAGE", name = "Jaina" }'); hm.tick(1)
check('you rewrite the Bless macro by hand: from then on it is yours and is left alone', (hm.body('Bless'), hm.ev('NS.Bless.Macros().Bless'), hm.ev('BonhommeHUDDB.macros["Bonhomme Enthalpic"].Bless')), ('/say my own text', 'taken', None))
hm.fire('SPELLS_CHANGED'); hm.advance(3); hm.tick(1); hm.fire('PLAYER_LOGOUT')
check('... through a spell change and a logout too', hm.body('Bless'), '/say my own text')
hm2 = BlessWorld()
hm2.run('macros[GetMacroIndexByName("bMight")][2] = "/cast Blessing of Might"')
hm2.fire('SPELLS_CHANGED'); hm2.advance(3); hm2.tick(1)
check('... the same for bMight rewritten by hand', (hm2.body('bMight'), hm2.ev('NS.Bless.Macros().bMight')), ('/cast Blessing of Might', 'taken'))
mw = BlessWorld()
mw.run('MacroFrame = { shown = true, IsShown = function(self) return self.shown end } edits = 0')
mw.hover('{ class = "MAGE", name = "Jaina" }'); mw.tick(1)
check('the game\'s macro window is open: nothing is rewritten under your typing', (mw.ev('edits'), mw.body('Bless')), (0, '#showtooltip\n/cast %s Blessing of Might' % CHAIN))
mw.run('MacroFrame.shown = false'); mw.tick(0.5)
check('... closed: the macro catches up', mw.press(), WISDOM + ' > mouseover')
mw.run('MacroFrame.shown = true'); mw.fight(True)
check('... a fight starting with the window open still gets the plain text', mw.body('Bless'), '#showtooltip\n/cast %s Blessing of Might' % CHAIN)
np = BlessWorld(cls='MAGE')
check('another class stops listening altogether: no event is left registered by this file', np.ev('(function() local n = 0 for i = 1, #frames do if frames[i].ev.UNIT_AURA and frames[i].ev.UPDATE_MOUSEOVER_UNIT then n = n + 1 end end return n end)()'), 0)

finish()
