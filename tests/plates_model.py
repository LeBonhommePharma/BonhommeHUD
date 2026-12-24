"""The nameplates of ElvUI on WoW Forever, as the plates test needs them, in our own words: a profile's nameplate settings
(the shape and the names of ElvUI v16.04's keys) and the rules by which a plate picks its icons.

The rules, read on 22 Dec 2026 in the client's own interface code (1.60.1.71619, Blizzard_AuraContainer) and in ElvUI:
  * a plate set to "name only" shows no icon at all, and neither does a row that is switched off;
  * a row has up to 8 groups. A group takes an aura that passes every word of its filter ("!" turns a word round), its time
    limit (which leaves out what never ends) and its spell lists; each group stops at the row's number of icons;
  * the client lets an addon pick BY SPELL only buffs on somebody you can help and debuffs on somebody you cannot. Anywhere
    else a list to show shows nothing, and a list to hide hides nothing;
  * a list ElvUI does not find, or finds empty, counts as no list: the group then shows everything its words let through;
  * inside a group the order is by time left: DESCENDING puts what lasts longest first (what never ends before all), ASCENDING
    what ends soonest. The order comes before the cut, so with DESCENDING it is the short ones that fall off a full row;
  * a group knows nothing of the others: an aura that passes two groups of a row is drawn twice.

1.31.0: ElvUI's party and raid frames too. Their rows are made of the same groups and follow the same rules; on somebody of your
group the client always lets an addon pick buffs by spell, a dungeon, a raid or a fight changes nothing about that."""

GAME = r'''
local CAND = { "canApplyAura", "isBossAura", "isBossOrRoleAura", "isFromPlayerOrPlayerPet", "isPriorityAura", "isRoleAura", "isStealable", "nameplateShowAll", "nameplateShowPersonal" }
local function lists()
  local t = {}
  for i = 1, 8 do
    local c = {}
    for _, k in ipairs(CAND) do c[k] = false end
    t["group" .. i] = { enable = false, filter = "HELPFUL", maxDuration = 0, allowList = "Whitelist", blockList = "Blacklist", useAllowlist = false, useBlocklist = false, candidates = c }
  end
  return t
end
local function row(over)
  local t = { enable = true, numAuras = 5, numRows = 1, size = 27, height = 23, keepSizeRatio = true, spacing = 1, attachTo = "FRAME", anchorPoint = "TOPLEFT",
    growthX = "RIGHT", growthY = "UP", xOffset = 0, yOffset = 5, sortMethod = "TIME_REMAINING", sortDirection = "DESCENDING", filterLists = lists() }
  for k, v in pairs(over or {}) do t[k] = v end
  return t
end
local function group(r, i, filter, more)
  local g = r.filterLists["group" .. i]
  g.enable, g.filter = true, filter
  for k, v in pairs(more or {}) do if k == "candidates" then for c, x in pairs(v) do g.candidates[c] = x end else g[k] = v end end
end
local function text(over)
  local t = { enable = true, format = "[name]", fontSize = 11, position = "TOPLEFT", parent = "Nameplate", xOffset = 0, yOffset = -7 }
  for k, v in pairs(over or {}) do t[k] = v end
  return t
end
local function unit()
  return { enable = true, nameOnly = false, showTitle = true, smartAuraPosition = "DISABLED",
    health = { enable = true, height = 10, width = 170, useClassColor = true, text = text({ position = "CENTER" }) }, power = { enable = true, height = 8, text = text({ enable = false }) },
    castbar = { enable = true, height = 8, iconSize = 30 }, level = text({ position = "TOPRIGHT" }), name = text({ fontSize = 18, format = "[classcolor][name]" }),
    title = text({ position = "TOPRIGHT", format = "[guild:brackets]" }), portrait = { enable = true, position = "RIGHT", width = 28, height = 28, xOffset = 3, yOffset = -5 },
    pvpindicator = { enable = true, position = "RIGHT", size = 36, xOffset = 0, yOffset = 0 },
    auras = row({ numAuras = 2, anchorPoint = "RIGHT", xOffset = 2, yOffset = 0 }), buffs = row(), debuffs = row({ anchorPoint = "TOPRIGHT", growthX = "LEFT", yOffset = 35 }) }
end
-- the party and raid frames of the profiles LP exported (party 130 x 38 with a portrait 34 wide, raid 76 x 34), the rest ElvUI's
local function uf(over)
  local t = { enable = false, perrow = 8, numrows = 1, sizeOverride = 0, height = 30, keepSizeRatio = true, spacing = 1, attachTo = "FRAME", anchorPoint = "TOPLEFT", clickThrough = false,
    countFontSize = 12, desaturate = true, growthX = "RIGHT", growthY = "UP", xOffset = 0, yOffset = 0, sortMethod = "TIME_REMAINING", sortDirection = "DESCENDING", maxDuration = 0, filterLists = lists() }
  for k, v in pairs(over or {}) do t[k] = v end
  return t
end
function FrameProfile()
  local function frame(w, h, party)
    local t = { enable = true, width = w, height = h, orientation = party and "LEFT" or "MIDDLE", smartAuraPosition = "DISABLED", infoPanel = { enable = false, height = 15 }, buffIndicator = { enable = true, size = 8 },
      debuffHighlight = { enable = true }, portrait = { enable = party, overlay = false, width = party and 34 or 45 }, auras = uf(), buffs = uf({ anchorPoint = "LEFT", maxDuration = 300 }),
      debuffs = uf({ enable = party, anchorPoint = "RIGHT", perrow = 3, sizeOverride = party and 30 or 0, xOffset = party and 3 or 0 }) }
    group(t.buffs, 1, "HELPFUL||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE")
    group(t.buffs, 2, "HELPFUL||EXTERNAL_DEFENSIVE")
    group(t.debuffs, 1, "HARMFUL||RAID", { useBlocklist = true })
    group(t.debuffs, 2, "HARMFUL||!RAID", { useBlocklist = true })
    return t
  end
  return { units = { party = frame(130, 38, true), raid1 = frame(76, 34, false), raid2 = frame(82, 38, false), raid3 = frame(82, 24, false) } }
end
-- the time on an icon, for each row that may have its own (ElvUI's defaults: 16 high, in the middle)
local function numbers()
  local t = {}
  for _, row in ipairs({ "auras", "buffs", "debuffs" }) do t[row] = { enable = false, fontSize = 16, position = "CENTER", offsetX = 0, offsetY = 0 } end
  return t
end
-- how much of an icon its number hides, in hundredths, and how far it hangs below: two digits, Expressway's 0.62 wide and 0.72 high
function Hidden(module, unit, row, size)
  local cd = ElvUI[1].db.cooldown[module]
  local n = cd.override[unit][row]
  if not n.enable then n = cd end
  local w, h = math.min(size, 2 * 0.62 * n.fontSize), 0.72 * n.fontSize
  local mid = (n.position == "BOTTOM" and 0 or size / 2) + n.offsetY
  local low, high = math.max(0, mid - h / 2), math.min(size, mid + h / 2)
  return math.floor(100 * w * (high - low) / (size * size) + 0.5), math.max(0, h / 2 - mid)
end
-- a desk profile of the kind LP exported: friendly players are names only, a design he chose
function PlateProfile()
  local f, e = unit(), unit()
  f.nameOnly, f.smartAuraPosition = true, "FLUID_BUFFS_ON_DEBUFFS"
  f.auras.enable = false
  f.buffs.attachTo, f.buffs.yOffset, f.buffs.numAuras = "DEBUFFS", 48, 3
  group(f.auras, 1, "HARMFUL||CROWD_CONTROL", { useBlocklist = true })
  group(f.buffs, 3, "HELPFUL||RAID_IN_COMBAT||PLAYER||!BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE")
  group(f.debuffs, 1, "HARMFUL||RAID_PLAYER_DISPELLABLE", { useBlocklist = true })
  group(f.debuffs, 2, "HARMFUL||CROWD_CONTROL")
  group(e.auras, 1, "HARMFUL||CROWD_CONTROL", { useBlocklist = true })
  group(e.debuffs, 1, "HARMFUL||PLAYER||!CROWD_CONTROL", { useBlocklist = true })
  group(e.debuffs, 2, "HARMFUL||CROWD_CONTROL", { candidates = { nameplateShowAll = true, nameplateShowPersonal = 1 } })
  group(e.buffs, 1, "HELPFUL||BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE")
  group(e.buffs, 2, "HELPFUL||EXTERNAL_DEFENSIVE")
  group(e.buffs, 3, "HELPFUL||RAID_PLAYER_DISPELLABLE||!BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE")
  group(e.buffs, 4, "HELPFUL||!BIG_DEFENSIVE||!EXTERNAL_DEFENSIVE||!RAID_PLAYER_DISPELLABLE", { candidates = { isStealable = true } })
  return { unitframe = FrameProfile(), nameplates = { clickSize = { enemyWidth = 170, enemyHeight = 44, friendlyWidth = 170, friendlyHeight = 24 }, units = { FRIENDLY_PLAYER = f, ENEMY_PLAYER = e } },
    cooldown = { enable = true, nameplates = { hideNumbers = false, fontSize = 16, position = "CENTER", offsetX = 0, offsetY = 0, override = { FRIENDLY_PLAYER = numbers(), ENEMY_PLAYER = numbers() } },
      unitframe = { hideNumbers = false, fontSize = 16, position = "CENTER", offsetX = 0, offsetY = 0, override = { party = numbers() } } } }
end
local E = ElvUI[1]
ElvDB.profiles["Bonhomme-Mac"] = PlateProfile()
ElvDB.global.unitframe = { aurafilters = { Blacklist = { type = "Blacklist", spells = {} }, Whitelist = { type = "Whitelist", spells = {} } } }
E.db, E.global = ElvDB.profiles[current], ElvDB.global
-- what this character is and has learned: known[spell id] = true
known = {}
C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end }
restricted = false
E.IsRestrictedAuras = function() return restricted end

function deep(t, at, out)
  at, out = at or "", out or {}
  for k, v in pairs(t) do
    if type(v) == "table" then deep(v, at .. tostring(k) .. ".", out) else out[#out + 1] = at .. tostring(k) .. "=" .. tostring(v) end
  end
  if at == "" then table.sort(out) return table.concat(out, "\n") end
end

-- the plate: what each row would show of the auras on one player. side "ENEMY_PLAYER" or "FRIENDLY_PLAYER".
local WORD = { HELPFUL = function(a) return a.helpful == true end, HARMFUL = function(a) return not a.helpful end, PLAYER = function(a) return a.mine == true end,
  RAID = function(a) return (a.helpful and a.canCast or not a.helpful and a.canRemove) == true end, CROWD_CONTROL = function(a) return a.cc == true end, BIG_DEFENSIVE = function(a) return a.big == true end,
  EXTERNAL_DEFENSIVE = function(a) return a.ext == true end, RAID_PLAYER_DISPELLABLE = function(a) return a.dispel == true end, INCLUDE_NAME_PLATE_ONLY = function() return true end }
local function spells(name)
  local l = E.global.unitframe.aurafilters[name]
  local out
  for id, s in pairs(l and l.spells or {}) do if s.enable then out = out or {} out[id] = true end end
  return out
end
local function passes(a, g, side)
  for w in g.filter:gmatch("[^|]+") do
    local no = w:sub(1, 1) == "!"
    local f = WORD[no and w:sub(2) or w]
    if not f then error("no such filter word: " .. w) end
    if f(a) == no then return false end
  end
  if g.maxDuration > 0 and (a.lasts == 0 or a.lasts > g.maxDuration) then return false end
  for k, v in pairs(g.candidates) do if v == true and not a[k] or v == 1 and a[k] then return false end end
  local byName = (side == "FRIENDLY_PLAYER") == (a.helpful == true)      -- who may be picked by spell
  local show, hide = g.useAllowlist and spells(g.allowList), g.useBlocklist and spells(g.blockList)
  if show and not (byName and show[a.id]) then return false end
  if hide and byName and hide[a.id] then return false end
  return true
end
local function Icons(u, auras, side)
  local out = {}
  for _, r in ipairs({ "auras", "debuffs", "buffs" }) do
    local names = {}
    if u[r].enable then
      for i = 1, 8 do
        local g, n = u[r].filterLists["group" .. i], 0
        if g.enable then
          local got = {}
          for at, a in ipairs(auras) do if passes(a, g, side) then got[#got + 1] = { a = a, ends = a.lasts == 0 and math.huge or a.lasts, at = at } end end
          table.sort(got, function(x, y)
            if u[r].sortDirection == "DESCENDING" then x, y = y, x end
            if x.ends ~= y.ends then return x.ends < y.ends end
            return x.at < y.at
          end)
          for _, x in ipairs(got) do if n < (u[r].numAuras or u[r].perrow) * (u[r].numRows or u[r].numrows) then n = n + 1 names[#names + 1] = x.a.name end end
        end
      end
    end
    out[r] = table.concat(names, ", ")
  end
  return out
end
function Plate(side, auras)
  local u = E.db.nameplates.units[side]
  if u.nameOnly or not u.enable then return { auras = "", debuffs = "", buffs = "" } end
  return Icons(u, auras, side)
end
-- one member of your group: unit "party", "raid1", "raid2" or "raid3"
function Member(unit, auras) return Icons(E.db.unitframe.units[unit], auras, "FRIENDLY_PLAYER") end
'''
