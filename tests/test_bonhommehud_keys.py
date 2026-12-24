"""BonhommeHUD 1.27.0: the console keys (addons/BonhommeHUD/Keys.lua, /bhud keys). Lua 5.1, no game needed. Exit 1 when a
check fails.

Keys of their own for the emotes and consumables that matter, and a page of buffs for each class, for yourself or for a friend.

The mock game answers a press the way the client's own code does (Blizzard_FrameXML/SecureTemplates.lua of 1.60.1): it looks
the shortcut up, clicks the button on the way down, reads the button's attributes, runs them, then calls PostClick; and it
refuses every change to a protected button or a binding in a fight, with an error, as the client does.

What it proves:
  1. the table: 64 keys, no shortcut twice, no id twice, none that macOS or the game already uses;
  2. what an item is: the names of WoW Forever's own item lists fall in the right kind, and look-alikes in none;
  3. the best one carried, on LP's three characters, and that it follows bags, level and weapon;
  4. in a fight nothing is changed, the choice made before it still works, and what waited is done after it;
  5. one press does one thing, once, and only on a press;
  6. buffs by class: only learned spells, the ally order, no key for a spell not learned;
  7. a shortcut of LP's stays LP's; the Hearthstone line of 22 Dec, if it was run, is respected;
  8. off, on, revert, a client without the calls, secret values, a fault: each says so and breaks nothing.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from state_mock import StateWorld, ROOT  # noqa: E402
from bhud_mock import check, finish  # noqa: E402

SRC = open(os.path.join(ROOT, 'addons', 'BonhommeHUD', 'Keys.lua'), encoding='utf-8').read()
CODE = '\n'.join(line.split('--')[0] for line in SRC.split('\n'))   # comments left out

# id: (name, use spell, class, subclass, level asked for, item level, use spell id). The first block is read from Wowhead's
# WoW Forever tooltips, 22 Dec 2026; the rest are made for a test and marked so by an id above 900000
ITEMS = {
    118: ('Minor Healing Potion', 'Healing Potion', 0, 1, 10, 5, 439), 858: ('Lesser Healing Potion', 'Healing Potion', 0, 1, 3, 13, 440),
    929: ('Healing Potion', 'Healing Potion', 0, 1, 12, 22, 441), 1710: ('Greater Healing Potion', 'Healing Potion', 0, 1, 21, 31, 2024),
    247239: ('Lesser Discolored Healing Potion', 'Lesser Discolored Healing Potion', 0, 1, 3, 13, 1244864),
    247240: ('Discolored Healing Potion', 'Discolored Healing Potion', 0, 1, 12, 22, 1244865),
    2456: ('Minor Rejuvenation Potion', 'Rejuvenation Potion', 0, 1, 5, 15, 2370),
    2455: ('Minor Mana Potion', 'Restore Mana', 0, 1, 5, 15, 437), 3385: ('Lesser Mana Potion', 'Restore Mana', 0, 1, 14, 24, 438),
    5512: ('Minor Healthstone', 'Minor Healthstone', 0, 8, 0, 10, 6262), 5509: ('Healthstone', 'Healthstone', 0, 8, 24, 34, 5720),
    250939: ('Lesser Frenzy Potion', 'Lesser Frenzy Potion', 0, 1, 15, 25, 1251934),
    1251: ('Linen Bandage', 'First Aid', 0, 7, 0, 1, 746), 3530: ('Wool Bandage', 'First Aid', 0, 7, 0, 1, 3267), 6450: ('Silk Bandage', 'First Aid', 0, 7, 0, 1, 7926),
    4536: ('Shiny Red Apple', 'Food', 0, 5, 0, 5, 433), 5349: ('Conjured Muffin', 'Food', 0, 5, 0, 5, 433), 1179: ('Ice Cold Milk', 'Drink', 0, 5, 5, 15, 431),
    724: ('Goretusk Liver Pie', 'Nutritious Food', 0, 5, 5, 15, 1248384), 249866: ('Royal Tea', 'Nutritious Drink', 0, 5, 5, 15, 1249921),
    2596: ('Skin of Dwarven Stout', 'Standard Alcohol', 0, 5, 0, 15, 11008), 3386: ('Potion of Poison Cleansing', 'Cure Poison', 0, 1, 14, 55, 26677),
    4380: ('Big Bronze Bomb', 'Big Bronze Bomb', 0, 0, 0, 33, 4067), 4360: ('Rough Copper Bomb', 'Rough Copper Bomb', 0, 0, 0, 14, 4064),
    954: ('Scroll of Strength', 'Strength', 0, 4, 10, 20, 8118), 1180: ('Scroll of Stamina', 'Stamina', 0, 4, 5, 15, 8099), 1711: ('Scroll of Stamina II', 'Stamina', 0, 4, 20, 30, 8100),
    955: ('Scroll of Intellect', 'Intellect', 0, 4, 5, 15, 8096),
    2871: ('Heavy Sharpening Stone', 'Sharpen Blade III', 0, 6, 15, 25, 2830), 3241: ('Heavy Weightstone', 'Enhance Blunt Weapon III', 0, 6, 15, 25, 3114),
    6529: ('Shiny Bauble', 'Shiny Bauble', 0, 6, 0, 10, 8087), 20744: ('Minor Wizard Oil', 'Minor Wizard Oil', 0, 6, 5, 15, 25117),
    2454: ('Elixir of Minor Strength', 'Lesser Strength', 0, 2, 4, 5, 2367), 2457: ('Elixir of Minor Agility', 'Lesser Agility', 0, 2, 2, 12, 2374),
    5997: ('Elixir of Minor Defense', 'Minor Armor', 0, 2, 0, 5, 673), 3389: ('Elixir of Lesser Defense', 'Armor', 0, 2, 16, 26, 3220),
    3383: ('Elixir of Wisdom', 'Lesser Intellect', 0, 2, 10, 20, 3166),
    5996: ('Draught of Water Breathing', 'Water Breathing', 0, 2, 8, 18, 7178), 6372: ('Swim Speed Potion', 'Swim Speed', 0, 1, 10, 20, 7840),
    2459: ('Swiftness Potion', 'Speed', 0, 1, 5, 15, 2379), 5634: ('Free Action Potion', 'Free Action', 0, 1, 20, 30, 6615),
    3823: ('Lesser Invisibility Potion', 'Lesser Invisibility', 0, 1, 23, 33, 3680), 250938: ('Minor Frenzy Potion', 'Minor Frenzy Potion', 0, 1, 5, 25, 1251933),
    6948: ('Hearthstone', 'Hearthstone', 15, 0, 0, 1, 8690), 2589: ('Linen Cloth', None, 7, 5, 0, 5, None), 10646: ('Goblin Sapper Charge', 'Goblin Sapper Charge', 0, 0, 5, 41, 13241),
    900001: ('Recipe: Elixir of Minor Agility', 'Elixir of Minor Agility', 9, 6, 1, 15, 1), 900002: ('Elixir of Suffering', 'Suffering', 12, 0, 0, 20, 2),
    900003: ("Craftsman's Writ: Lesser Mana Potion", "Craftsman's Writ", 0, 8, 0, 20, 3), 900010: ('Two-Handed Axe', None, 2, 1, 0, 20, None),
    900011: ('Mace', None, 2, 4, 0, 20, None), 900012: ('Fishing Pole', None, 2, 20, 0, 1, None), 900013: ('Wand', None, 2, 19, 0, 1, None),
}


def lua(v):
    return 'nil' if v is None else (('%r' % v) if not isinstance(v, str) else '"%s"' % v)


GAME = r'''
ITEM = {%s}
bags = {}                 -- item ids, in one bag
loaded = {}               -- id -> false: the game has not fetched it yet
noskill = {}              -- id -> true: asks for a skill this character has not
level, mainhand = 16, nil
asked = {}
C_Item = C_Item or {}
C_Item.GetItemInfo = function(id) local i = ITEM[id] if not i or loaded[id] == false then return nil end
  return i[1], "link", 1, i[6], i[5], "t", "s", 20, "", 1, 1, i[3], i[4] end
C_Item.GetItemInfoInstant = function(id) local i = ITEM[id] if not i then return nil end return id, "t", "s", "", 1, i[3], i[4] end
C_Item.GetItemSpell = function(id) local i = ITEM[id] if i and i[2] and loaded[id] ~= false then return i[2], i[7] end end
C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
C_PlayerInfo = { CanUseItem = function(id) return not noskill[id] end }
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return b == 0 and #bags or 0 end
C_Container.GetContainerItemID = function(b, s) return b == 0 and bags[s] or nil end
function UnitLevel() return level end
function GetInventoryItemID(_, s) return s == 16 and mainhand or nil end
auras = {}
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetPlayerAuraBySpellID = function(id) return auras[id] and { spellId = id } or nil end
spells = {}               -- what this character has learned, by name
C_Spell = { GetSpellInfo = function(n) if spells[n] then return { name = n, spellID = spells[n] } end end }
C_SpellBook = { IsSpellKnown = function(id) for _, v in pairs(spells) do if v == id then return true end end return false end }
function UnitName() return "Bonhomme", "Enthalpic" end

-- bindings, as the client keeps them
own = {}                  -- shortcut -> action: the player's own
over = {}                 -- shortcut -> button name: an addon's
function GetBindingAction(k) return own[k] or "" end
function SetOverrideBindingClick(owner, priority, key, button, mouse)
  assert(owner, "no owner") if combat then error("ADDON_ACTION_BLOCKED: SetOverrideBindingClick") end
  over[key] = { button, mouse, priority } end
function ClearOverrideBindings() if combat then error("ADDON_ACTION_BLOCKED: ClearOverrideBindings") end over = {} end

-- buttons: a protected one refuses a change in a fight
realCreate = CreateFrame
function CreateFrame(kind, name, parent, template)
  local f = realCreate(kind, name, parent, template)
  if kind == "Button" then
    f.attr, f.secure = {}, template == "SecureActionButtonTemplate"
    f.RegisterForClicks = function(self, ...) self.clicks = { ... } end
    f.SetAttribute = function(self, k, v)
      if combat and self.secure then error("ADDON_ACTION_BLOCKED: SetAttribute " .. k) end
      self.attr[k] = v writes = (writes or 0) + 1 end
  end
  return f
end
did = {}                  -- what the game was asked to do, in order
-- SecureActionButton_OnClick and SECURE_ACTIONS, reduced to the kinds used here
local function click(b, down)
  local reg = {} for _, c in ipairs(b.clicks or {}) do reg[c] = true end
  if not (down and reg.AnyDown or (not down and reg.AnyUp)) then return end
  assert(b.secure, "a key that is not a protected button")
  local useOnKeyDown = b.attr.useOnKeyDown
  if useOnKeyDown == nil then useOnKeyDown = keyDownCVar end
  if (down and useOnKeyDown) or (not down and not useOnKeyDown) then
    local a = b.attr
    if a.type == "item" then did[#did + 1] = "use " .. a.item .. (a.unit and (" on " .. a.unit) or "") .. (a["target-slot"] and (" to slot " .. a["target-slot"]) or "")
    elseif a.type == "macro" then did[#did + 1] = a.macro and ("run macro " .. a.macro) or ("macro " .. a.macrotext) end
  end
  if b.scripts.PostClick then b.scripts.PostClick(b, "LeftButton", down) end
end
function press(key)
  did = {}
  local o = over[key]
  if not o then return "the game's own: " .. (own[key] or "nothing") end
  assert(o[2] == "LeftButton")
  click(_G[o[1]], true) click(_G[o[1]], false)
  return table.concat(did, " | ")
end
''' % ', '.join('[%d] = {%s}' % (k, ', '.join(lua(x) for x in v)) for k, v in ITEMS.items())

KEYDEF = dict(re.findall(r'\{ "(\w+)", (A?CS \.\. "\w")', SRC))
KEYDEF = {k: ('ALT-CTRL-SHIFT-' if v.startswith('ACS') else 'CTRL-SHIFT-') + v[-2] for k, v in KEYDEF.items()}


def world(cls='PALADIN', level=25, bags=(), spells=(), hand=None, extra='', saved=''):
    known = ', '.join('["%s"] = %d' % (s, 5000 + i) for i, s in enumerate(spells))
    return StateWorld(setup=GAME + 'units.player.class = "%s" level = %d bags = {%s} spells = {%s} mainhand = %s\n' % (
        cls, level, ', '.join(map(str, bags)), known, lua(hand)) + extra, saved=saved)


def press(w, key):
    return str(w.ev('press(%r)' % KEYDEF[key]))


def rebag(w, *ids):
    w.run('bags = {%s}' % ', '.join(map(str, ids)))
    w.fire('BAG_UPDATE_DELAYED')
    w.advance(1)


# 1. the table -----------------------------------------------------------------------------------------
w = world()
ids = [str(x) for x in w.ev('(function() local t = {} for i, k in ipairs(NS.Keys.KEYS) do t[i] = k[1] .. " " .. k[2] .. " " .. k[3] end return t end)()').values()]
keys = [x.split()[1] for x in ids]
pages = [x.split()[2] for x in ids]
check('1 64 keys, no id and no shortcut twice', (len(ids), len({x.split()[0] for x in ids}), len(set(keys))), (64, 64, 64))
check('1 the test reads the same table as the game', sorted(x.split()[0] + x.split()[1] for x in ids), sorted(k + v for k, v in KEYDEF.items()))
check('1 pages of nine: 9 in a fight, 9 before one, 9 buffs, 36 emotes and the Hearthstone', {p: pages.count(p) for p in dict.fromkeys(pages)},
      {'play': 1, 'fight': 9, 'ready': 9, 'buffs': 9, 'talk': 9, 'group': 9, 'fun': 9, 'gesture': 9})
check('1 only Ctrl+Shift and Ctrl+Option+Shift with a letter or a digit: never Command, a bare key, Tab, Escape or a number of the bars alone',
      [k for k in keys if not re.fullmatch(r'(ALT-)?CTRL-SHIFT-[A-Z0-9]', k)], [])
check('1 the Hearthstone is on Ctrl+Shift+H, the key already on the console', KEYDEF['hearth'], 'CTRL-SHIFT-H')
check('1 all of them answer after the login, without a line typed', w.ev('NS.Keys.Lines()[1]'), 'console keys: 64 of 64 on. Hearthstone Ctrl+Shift+H.')
check('1 no key binding of yours is written', re.findall(r'\b(SetBinding\w*|SaveBindings|LoadBindings)\b', CODE), [])
check('1 the login prints nothing about the keys', w.said('console key'), False)
check('1 the globals it adds are its buttons', [g for g in sorted(w.globals() - w.globals_before) if 'Key' in g and not g.startswith('BonhommeHUDKey_')], [])
check('1 nothing it never does: text, a target, an update loop', [x for x in ('SendChatMessage', 'OnUpdate', 'TargetUnit', 'CastSpellByName', 'UseAction', 'SendAddonMessage', 'RunScript') if x in CODE], [])

# 2. what an item is -------------------------------------------------------------------------------------
# names from Wowhead's WoW Forever lists (1,001 consumables, read 22 Dec 2026); spell = the item's own name where not read
KINDS = {
    'health': 'Minor Healing Potion;Greater Healing Potion;Major Healing Potion;Combat Healing Potion;Minor Discolored Healing Potion', 'mana': 'Minor Mana Potion;Mana Potion;Major Mana Potion;Combat Mana Potion;Restored Mana Potion',
    'rejuvenation': 'Minor Rejuvenation Potion;Major Rejuvenation Potion', 'stone': 'Healthstone;Major Healthstone', 'bandage': 'Heavy Linen Bandage;Crystal Infused Bandage',
    'swift': 'Swiftness Potion', 'free': 'Free Action Potion;Living Action Potion', 'invis': 'Lesser Invisibility Potion;Invisibility Potion',
    'bomb': 'Rough Dynamite;Rough Copper Bomb;Big Bronze Bomb;Iron Grenade;Ez-Thro Dynamite;SAF-T Bomb;EZ-Thro Mana Bomb;Hi-Explosive Bomb',
    'cure': 'Anti-Venom;Strong Anti-Venom;Potion of Poison Cleansing;Restorative Potion;Purification Potion;Jungle Remedy',
    'potion': 'Rage Potion;Lesser Stoneshield Potion;Shadow Protection Potion;Minor Frenzy Potion;Spellblasting Potion;Minor Magic Resistance Potion;Limited Invulnerability Potion;Mender\'s Potion',
    'elixir': "Elixir of Minor Force;Minor Arcane Elixir;Minor Troll's Blood Elixir;Lesser Cleric's Elixir;Elixir of the Mongoose;Winterfall Firewater;Gift of Arthas",
    'water': 'Draught of Water Breathing;Draught of Greater Water Breathing;Swim Speed Potion', 'flask': 'Flask of the Titans;Flask of Natural Swiftness',
    'scroll': 'Scroll of Strength;Scroll of Protection IV;Scroll of Agility', 'weapon': "Rough Sharpening Stone;Dense Weightstone;Shadow Oil;Minor Mana Oil;Shiny Bauble;Camper's Lure;Instant Poison;Deadly Poison V",
}
SUB = {'stone': 8, 'bandage': 7, 'bomb': 0, 'elixir': 2, 'flask': 3, 'scroll': 4, 'weapon': 6}
kind = w.ev('function(n, s, c, b) return (NS.Keys.Kind({ name = n:lower(), spell = s:lower(), class = c, sub = b })) end')
for k, names in KINDS.items():
    check('2 %s' % k, [n for n in names.split(';') if kind(n, n, 0, SUB.get(k, 1)) != k], [])
NONE = {0: 'Goblin Sapper Charge;Flash Bomb;Holy Hand Grenade of Alterac;Large Seaforium Charge;Explosive Sheep', 1: 'Dreamless Sleep Potion;Flask of Petrification;Major Healing Draught;Potion of Experience - Level 23;Light of Elune',
        2: 'Noggenfogger Elixir;Draught of Detect Undead;Draught of Dream Vision;Draught of Water Walking;Potion of Demon Slaying', 4: "Scroll of Khadgar's Unlocking;Scroll of Imbue Frost;Scroll of Comprehension",
        8: "Craftsman's Writ: Lesser Mana Potion;Craftsman's Writ: Elixir of Defense;Craftsman's Writ: Big Bronze Bomb;Craftsman's Writ: Shadow Oil;Soulstone;Goblin Fishing Pole"}
check('2 look-alikes, a bomb that hurts you and what puts you to sleep are on no key', [n for b, names in NONE.items() for n in names.split(';') if kind(n, n, 0, b)], [])
check('2 a recipe, a weapon, armour and a quest item with the same name are on no key', [c for c in (1, 2, 4, 9, 12, 15) if kind('Elixir of Minor Agility', 'x', c, 2) or kind('Healing Potion', 'Healing Potion', c, 1)], [])
check('2 food, drink, food that buffs and beer by what they do', [kind('Pie', s, 0, 5) for s in ('Food', 'Drink', 'Nutritious Food', 'Nutritious Drink', 'Standard Alcohol')], ['food', 'drink', 'feast', 'feastdrink', None])

# 3. the best one carried --------------------------------------------------------------------------------
# Enthalpic, paladin 25, Engineering, First Aid, a two-handed axe
PAL = ('Blessing of Might', 'Blessing of Wisdom', 'Blessing of Protection', 'Blessing of Freedom', 'Blessing of Kings', 'Seal of Righteousness', 'Devotion Aura', 'Retribution Aura', 'Divine Protection')
w = world('PALADIN', 25, (118, 858, 929, 1710, 247240, 2456, 2455, 3385, 5512, 5509, 1251, 3530, 6450, 4360, 4380, 3386, 2459, 5634, 4536, 724, 1179, 2454, 954, 2871, 3241, 5996, 6372, 3823, 250938, 6948, 2589, 2596, 10646), PAL, 900010, 'noskill = { [6450] = true }')
check('3 paladin: the healing key drinks the best, with the next two behind it', press(w, 'health'), 'macro /use item:1710\n/use item:929\n/use item:858')
check('3 mana', press(w, 'mana'), 'macro /use item:3385\n/use item:2455\n/use item:2456')
check('3 the healthstone', press(w, 'stone'), 'use item:5509')
check('3 a bandage on yourself, whoever is targeted; silk needs a skill this character has not', press(w, 'bandage'), 'use item:3530 on player')
check('3 the bomb goes where the cursor is; the sapper charge, which hurts you, never', press(w, 'bomb'), 'macro /use [@cursor] item:4380')
check('3 swiftness, free action, poison cure', [press(w, k) for k in ('swift', 'free', 'cure')], ['use item:2459', 'use item:5634', 'use item:3386 on player'])
check('3 other potion', press(w, 'potion'), 'use item:250938')
check('3 food and drink; beer is neither', [press(w, k) for k in ('food', 'drink', 'feast')], ['use item:4536', 'use item:1179', 'use item:724'])
check('3 elixir and scroll, the scroll on yourself', [press(w, k) for k in ('elixir', 'scroll')], ['use item:2454', 'use item:954 on player'])
check('3 an axe takes the sharpening stone, in the main hand', press(w, 'weapon'), 'use item:2871 to slot 16')
check('3 invisibility, water', [press(w, k) for k in ('invis', 'water')], ['use item:3823', 'use item:5996'])
check('3 the Hearthstone', press(w, 'hearth'), 'use item:6948')
w.clear()
check('3 no flask: the press does nothing and says so', (press(w, 'flask'), w.said('no flask in your bags that this character can use.')), ('', True))
w.clear()
press(w, 'flask'); press(w, 'flask')
check('3 said once in three seconds, not at every press', w.ev('#printed'), 0)
w.advance(4); press(w, 'flask')
check('3 and again later', w.ev('#printed'), 1)
w.run('mainhand = 900011'); w.fire('PLAYER_EQUIPMENT_CHANGED', 16, False); w.advance(1)
check('3 a mace takes the weightstone', press(w, 'weapon'), 'use item:3241 to slot 16')
rebag(w, 6529, 2871, 20744)
check('3 a mace with only a sharpening stone and an oil: the oil', press(w, 'weapon'), 'use item:20744 to slot 16')
w.run('mainhand = 900012'); w.fire('PLAYER_EQUIPMENT_CHANGED', 16, False); w.advance(1)
check('3 a fishing pole takes the lure, not the oil', press(w, 'weapon'), 'use item:6529 to slot 16')
w.run('mainhand = nil'); w.fire('PLAYER_EQUIPMENT_CHANGED', 16, True); w.advance(1); w.clear()
check('3 bare hands: nothing, and it says why', (press(w, 'weapon'), w.said('fits what is in your main hand')), ('', True))
rebag(w, 247240, 118)
check('3 a plain potion before a stronger discolored one, which takes most of it back', press(w, 'health'), 'macro /use item:118\n/use item:247240')
rebag(w, 1710)
w2 = world('PALADIN', 25, (250939, 250938), PAL)
check('3 two battle potions of one item level: the one for the higher level', press(w2, 'potion'), 'use item:250939')
check('3 one potion left: no list, one item', press(w, 'health'), 'use item:1710')
rebag(w, 724, 249866)
check('3 only food that buffs: the food and drink keys take it', [press(w, k) for k in ('food', 'drink')], ['use item:724', 'use item:249866'])
rebag(w, 5349, 4536)
check('3 conjured food first: it is free', press(w, 'food'), 'use item:5349')

# Entropic, priest 16, an alchemist with elixirs to sell
w = world('PRIEST', 16, (2454, 2457, 5997, 3389, 3383, 954, 1180, 955, 250938, 929, 1710), ('Power Word: Fortitude', 'Power Word: Shield', 'Renew', 'Inner Fire', 'Touch of Weakness'))
check('3 priest 16: a potion for level 21 is left in the bag', press(w, 'health'), 'use item:929')
check('3 the elixir key: the strongest that a priest gets something from', press(w, 'elixir'), 'use item:3389')
w.run('auras[3220] = true'); w.fire('UNIT_AURA', 'player'); w.advance(1)
check('3 defense is on: the weaker one of its family is skipped, wisdom is next', press(w, 'elixir'), 'use item:3383')
w.run('auras[3166] = true'); w.fire('UNIT_AURA', 'player'); w.advance(1); w.clear()
check('3 all that help are on: strength and agility are not drunk, and it says so', (press(w, 'elixir'), w.said('every elixir you carry for your class is already on you')), ('', True))
w.run('auras = {}'); w.fire('UNIT_AURA', 'player'); w.advance(1)
check('3 they ran out: from the top again', press(w, 'elixir'), 'use item:3389')
w.run('auras[3220] = true'); rebag(w, 5997)
w.clear()
check('3 the last stronger one drunk and still on: the weaker one stays in the bag', press(w, 'elixir'), '')
check('3 the scrolls: no strength for a priest', [press(world('PRIEST', 16, (954, 955)), 'scroll'), press(world('WARRIOR', 16, (954, 955)), 'scroll')], ['use item:955 on player', 'use item:954 on player'])
check('3 a frenzy potion is no use to a priest', press(w, 'potion'), '')
w = world('PRIEST', 20, (1710,)); w.clear()
none = press(w, 'health')
w.run('level = 21'); w.fire('PLAYER_LEVEL_UP', 21); w.advance(1)
check('3 a level up opens the better potion by itself', (none, press(w, 'health')), ('', 'use item:1710'))
# an item the game is still fetching
w = world('PRIEST', 16, (858,), extra='loaded[858] = false')
before = press(w, 'health')
w.run('loaded[858] = nil'); w.fire('ITEM_DATA_LOAD_RESULT', 858, True); w.advance(1)
check('3 an item not fetched yet is asked for once and used when it comes', (before, w.ev('#asked'), press(w, 'health')), ('', 1, 'use item:858'))

w = world('PRIEST', 16, (118, 858))
check('3 Forever asks level 10 for the Minor Healing Potion and 3 for the Lesser: the Lesser is still the stronger', press(w, 'health'), 'macro /use item:858\n/use item:118')

# 4. in a fight --------------------------------------------------------------------------------------------
w = world('PALADIN', 25, (929, 858), PAL)
writes = w.ev('writes')
w.fire('PLAYER_REGEN_DISABLED'); w.run('combat = true')
w.run('bags = { 858, 1710 }'); w.fire('BAG_UPDATE_DELAYED'); w.fire('UNIT_AURA', 'player'); w.fire('SPELLS_CHANGED'); w.advance(2)
check('4 nothing is written in a fight, and no error is kept', (w.ev('writes') - writes, w.ev('NS.Keys.lastError')), (0, None))
check('4 the potion chosen before the fight is still on the key, the weaker one behind it', press(w, 'health'), 'macro /use item:929\n/use item:858')
w.slash('keys off')
check('4 /bhud keys off waits for the end of the fight', (w.said('not in a fight'), press(w, 'stone'), w.ev('NS.Keys.Settings().on')), (True, '', True))
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED')
check('4 the moment it ends, the new best is on the key', press(w, 'health'), 'macro /use item:1710\n/use item:858')
w.run('bags = { 1710 }'); w.fire('BAG_UPDATE_DELAYED'); w.fire('PLAYER_REGEN_DISABLED'); w.run('combat = true')
check('4 a change just before a fight is in time', press(w, 'health'), 'use item:1710')
w = world('PALADIN', 25, (929,), PAL, extra='combat = true')
check('4 a login in a fight waits', (w.ev('next(over)'), w.ev('NS.Keys.Lines()[1]')), (None, 'console keys: waiting for the fight to end, then they are on.'))
w.run('combat = false'); w.fire('PLAYER_REGEN_ENABLED'); w.advance(1)
check('4 and is done when it ends', (press(w, 'health'), press(w, 'hearth')), ('use item:929', 'use item:6948'))

# 5. one press, one thing ------------------------------------------------------------------------------------
for cvar in ('true', 'false'):
    w = world('PALADIN', 25, (929, 3530), PAL, extra='keyDownCVar = %s' % cvar)
    n = [press(w, k).count(' | ') + (1 if press(w, k) else 0) for k in ('health', 'bandage', 'buff2', 'hearth', 'e_hello', 'e_dance')]
    check('5 down and up together do one thing, with the game\'s press-down setting %s' % ('on' if cvar == 'true' else 'off'), n, [1] * 6)
emotes = dict(re.findall(r'\{ "(e_\w+)", A?CS \.\. "\w", "\w+", "(/\w+)" \}', SRC))
# each word and the emote it plays: the client's own strings (EMOTE*_CMD) and tokens (EMOTE*_TOKEN) of WoW Forever 1.60.1, read
# 22 Dec 2026. None of the words is a chat command of the game (SLASH_*): "/follow", for one, follows a player
WORDS = '''hello HELLO bye BYE thank THANK nod NOD no NO apologize APOLOGIZE welcome WELCOME congratulate CONGRATULATE laugh LAUGH helpme HELPME healme HEALME oom OOM
followme FOLLOW wait WAIT charge CHARGE incoming INCOMING flee FLEE attacktarget ATTACKMYTARGET dance DANCE cheer CHEER silly JOKE flirt FLIRT train TRAIN roar ROAR chicken CHICKEN
flex FLEX forthehorde FORTHEHORDE wave WAVE bow BOW salute SALUTE kiss KISS clap CLAP point POINT cry CRY rude RUDE sit SIT'''.split()
check('5 36 emotes, each a word the game has', (len(emotes), sorted(emotes.values()) == sorted('/' + x for x in WORDS[::2])), (36, True))
check('5 each plays its own, and nothing else', [e for e, word in emotes.items() if press(w, e) != 'macro ' + word], [])
check('5 the call behind an emote, which the game keeps from addons, is never made by this file', [x for x in ('PerformEmote', 'DoEmote', 'RunMacroText', 'RunMacro(') if x in CODE], [])
w = world('PALADIN', 25, (929,), PAL)
w.run('did = {}')
for e in ('BAG_UPDATE_DELAYED', 'PLAYER_REGEN_DISABLED', 'PLAYER_REGEN_ENABLED', 'SPELLS_CHANGED', 'PLAYER_LEVEL_UP', 'PLAYER_ENTERING_WORLD'):
    w.fire(e)
w.advance(5)
check('5 no event uses, casts or emotes anything', w.ev('#did'), 0)

# 6. buffs by class -------------------------------------------------------------------------------------------
ALLY = '/cast [@mouseover,help,nodead][help,nodead][@player] '
w = world('PRIEST', 16, (), ('Power Word: Fortitude', 'Power Word: Shield', 'Renew', 'Inner Fire', 'Touch of Weakness'))
check('6 priest 16', [press(w, 'buff%d' % i) for i in range(1, 10)], ['macro ' + ALLY + 'Power Word: Fortitude', 'macro ' + ALLY + 'Power Word: Shield', 'macro ' + ALLY + 'Renew', 'macro /cast Inner Fire', '', '', '', 'macro /cast Touch of Weakness', ''])
check('6 a spell not learned yet is named', w.said('Levitate: not learned on this character yet (Levitate).'), True)
w.run('spells["Shadowform"] = 7777'); w.fire('SPELLS_CHANGED'); w.advance(1)
check('6 learned: on its key at once, and a second press does not take the form off', press(w, 'buff7'), 'macro /cast !Shadowform')
w = world('PALADIN', 25, (), PAL)
w.advance(8)
check('6 paladin 25: the smart Bless macro on the first key', press(w, 'buff1'), 'run macro Bless')
check('6 the rest of the paladin\'s', [press(w, 'buff%d' % i) for i in range(2, 10)], ['macro ' + ALLY + s for s in ('Blessing of Might', 'Blessing of Wisdom')] + ['macro /cast Seal of Righteousness'] + ['macro ' + ALLY + s for s in ('Blessing of Kings', 'Blessing of Freedom')]
      + ['macro /cast !Retribution Aura', 'macro ' + ALLY + 'Blessing of Protection', 'macro /cast Divine Protection'])
w.run('for i = 121, 138 do macros[i] = nil end'); w.fire('SPELLS_CHANGED'); w.run('NS.Keys.Refresh()')
check('6 without that macro the key gives Might, in the same order', press(w, 'buff1'), 'macro ' + ALLY + 'Blessing of Might')
w = world('SHAMAN', 10, (), ('Lightning Shield', 'Rockbiter Weapon', 'Flametongue Weapon', 'Strength of Earth Totem', 'Stoneskin Totem'))
check('6 shaman 10: the best weapon spell learned', [press(w, 'buff%d' % i) for i in range(1, 10)], ['macro /cast Lightning Shield', 'macro /cast Flametongue Weapon', '', 'macro /cast Strength of Earth Totem', 'macro /cast Stoneskin Totem', '', '', '', ''])
w = world('ROGUE', 1); w.clear()
check('6 a class with fewer than nine says so', (press(w, 'buff9'), w.said('no buff on this key for this class.')), ('', True))
check('6 nine classes, at most nine keys each, no macro longer than the game takes', w.ev('''(function() local bad, n = {}, 0 for c, l in pairs(NS.Keys.BUFFS) do n = n + 1 if #l > 9 then bad[#bad + 1] = c end
  for _, b in ipairs(l) do for _, s in ipairs(b[2]) do if #s + 70 > 255 then bad[#bad + 1] = s end end end end return n .. " " .. table.concat(bad) end)()'''), '9 ')

# 7. what is yours stays yours ---------------------------------------------------------------------------------
w = world('PALADIN', 25, (929,), PAL, extra='own["CTRL-SHIFT-A"] = "TOGGLEWORLDMAP" own["CTRL-SHIFT-H"] = "ITEM item:6948"')
check('7 a shortcut of yours keeps its job', press(w, 'health'), "the game's own: TOGGLEWORLDMAP")
check('7 the Hearthstone line was run before: it stays, and counts', (press(w, 'hearth'), w.ev('NS.Keys.Lines()[1]')), ("the game's own: ITEM item:6948", 'console keys: 63 of 64 on. Hearthstone Ctrl+Shift+H.'))
w.clear(); w.slash('keys')
check('7 /bhud keys names the one it left alone', w.said('Already yours, left alone: Ctrl+Shift+A (TOGGLEWORLDMAP)'), True)

# 8. off, on, revert, odd clients --------------------------------------------------------------------------------
w = world('PALADIN', 25, (929,), PAL)
w.clear(); w.slash('keys')
check('8 /bhud keys says what each key uses now', (w.said('healing potion: Healing Potion'), w.said('bandage: none'), w.said('1 the Bless macro')), (True, True, True))
w.clear(); w.slash('keys list')
check('8 /bhud keys list has every shortcut', w.ev('(function() local t = table.concat(printed, " ") local n = 0 for _, k in ipairs(NS.Keys.KEYS) do if t:find(NS.Keys.Shown(k[2]), 1, true) then n = n + 1 end end return n end)()'), 64)
w.slash('keys off')
check('8 off: the shortcuts are given back', (w.ev('next(over)'), press(w, 'health')), (None, "the game's own: nothing"))
off = w.ev('dump("BonhommeHUDDB")')
w2 = world('PALADIN', 25, (929,), PAL, saved=str(off))
check('8 and it stays off at the next login', (w2.ev('next(over)'), w2.ev('NS.Keys.Lines()[1]')), (None, 'console keys: off (/bhud keys on)'))
w2.slash('keys on')
check('8 on again', press(w2, 'health'), 'use item:929')
w2.clear(); w2.slash('keys banana')
check('8 a wrong word prints how', w2.said('usage: /bhud keys'), True)
w2.slash('revert'); w2.slash('revert')
check('8 /bhud revert takes them off with the rest', w2.ev('next(over)'), None)
w = world('PALADIN', 25, (929,), PAL, extra='SetOverrideBindingClick = nil')
w.clear(); w.slash('keys')
check('8 a client that lets no addon answer a shortcut: it says so, and no button is made', (w.said('lets no addon answer a shortcut'), w.ev('BonhommeHUDKey_health'), w.ev('NS.Keys.lastError')), (True, None, None))
w = world('PALADIN', 25, (929,), PAL, extra='for _, n in ipairs({ "C_Item", "C_Container", "C_PlayerInfo", "C_UnitAuras", "C_Spell", "C_SpellBook" }) do _G[n] = nil end')
check('8 a client without the item and spell calls: the Hearthstone still works, nothing throws', (press(w, 'hearth'), press(w, 'health'), w.ev('NS.Keys.lastError')), ('use item:6948', '', None))
w = world('PALADIN', 25, (929,), PAL, extra='SECRET = SECRET or {} issecretvalue = function(v) return v == SECRET end UnitLevel = function() return SECRET end C_UnitAuras.GetPlayerAuraBySpellID = function() return SECRET end')
check('8 values the game marks secret are never compared', (press(w, 'health'), w.ev('NS.Keys.lastError')), ('', None))
w = world('PALADIN', 25, (929,), PAL, extra='C_Container.GetContainerItemID = function() error("bags") end')
check('8 a call that throws costs its own answer only', (press(w, 'health'), press(w, 'hearth'), press(w, 'buff2')), ('', 'use item:6948', 'macro ' + ALLY + 'Blessing of Might'))
w = world('PALADIN', 25, (929,), PAL)
r = w.ev('NS.Check.Run()')
check('8 /bhud check: the part is there, with no problem of its own', [str(p) for p in r.problems.values() if 'console key' in str(p)], [])
w.run('NS.Keys.lastError = { where = "press", text = "planted" }')
check('8 /bhud check names a fault it kept', any('the console keys: last fault at press (planted)' in str(n) for n in w.ev('NS.Check.Run()').notes.values()), True)
# cost: a quiet minute, and a paladin's cursor crossing players (Bless.lua rewrites its macro each time)
w = world('PALADIN', 25, (929,), PAL)
w.advance(8)
w.run('scans = 0 local f = C_Container.GetContainerNumSlots C_Container.GetContainerNumSlots = function(b) if b == 5 then scans = scans + 1 end return f(b) end')
for _ in range(50):
    w.fire('UPDATE_MACROS'); w.fire('UNIT_AURA', 'player'); w.advance(0.1)
w.advance(60)
check('8 fifty auras and macro changes with no elixir carried: the bags are not read once', w.ev('scans'), 0)
finish()
