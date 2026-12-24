"""The game's own aura rows (AuraContainer), as strict as the client: an option it does not have, a wrong kind of value, a picture
that is not the button's own or a change in a fight is an error. What each row shows is worked out from `auras[unit]` by the
rules of Blizzard_AuraContainerUtil.lua and Blizzard_CustomAuraContainer.lua, 1.60.1.71619, and the row gets the size the client
gives it: 1 by 1 with nothing in it. Used by the tests of Effects.lua and Missing.lua. Load it after bhud_mock's MOCK."""

AURAS = r'''
AuraContainerSortMethod = { Default = 0, Expiration = 4, Name = 6 }
AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 2, Down = -2 } }
do local old = Enum Enum = setmetatable({ CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 1 } }, { __index = old }) end
C_StringUtil = { TruncateWhenZero = function(n) if n == SECRET then return SECRET end return n == 0 and "" or tostring(n) end,
  WrapString = function(s, a, b) if s == SECRET then return SECRET end return s == "" and "" or (a or "") .. s .. (b or "") end }
local function valid(t, known, what) for k, v in pairs(t or {}) do if known[k] ~= type(v) then error(what .. "." .. tostring(k) .. ": " .. type(v), 3) end end end
Enum = setmetatable({ NumericRuleFormatRounding = { Nearest = 0, Up = 1, Down = 2 } }, { __index = Enum })
-- how the game writes a time by an addon's rules (NumericRuleFormatterSharedDocumentation.lua, 1.60.1.71619): the last rule whose threshold is reached
function C_StringUtil.CreateNumericRuleFormatter()
  local f, rules = {}, {}
  local function step(v, s, r) if not s then return v end v = v / s return s * (r == 1 and math.ceil(v) or r == 2 and math.floor(v) or math.floor(v + 0.5)) end
  function f:SetBreakpoints(t) for _, r in ipairs(t) do valid(r, { threshold = "number", step = "number", rounding = "number", min = "number", max = "number", format = "string", components = "table" }, "rule")
      if not r.threshold or not r.format then error("a rule needs its threshold and its format", 2) end end rules = t end
  function f:Say(v)
    local at
    for _, r in ipairs(rules) do if v >= r.threshold then at = r end end
    if not at then return "" end
    v = step(v, at.step, at.rounding)
    if not at.components then return at.format:format(v) end
    local out = {}
    for i, c in ipairs(at.components) do local x = v if c.div then x = x / c.div end if c.mod then x = x % c.mod end out[i] = step(x, c.step, c.rounding) end
    return at.format:format(unpack(out))
  end
  return f
end
auras = {}                 -- unit -> list of { id, helpful, lasts (0: for ever), left, mine, dispel, count }
friends = { player = true }          -- units you can help: the only ones whose buffs may be picked by spell
containers, buttonsMade, denied = {}, 0, 0
local OPTIONS = { initializeFrame = "function", candidateFilters = "table", maxFrameCount = "number", sortMethod = "number", sortDirection = "number", layout = "table", templateNames = "table" }
local LAYOUT = { elementWidth = "number", elementHeight = "number", elementSpacing = "number", lineSpacing = "number", groupSpacing = "number", groupLineSpacing = "number", forceNewLine = "boolean", layoutIndex = "number" }
local FILTERS = { includeSpellIDs = "table", excludeSpellIDs = "table", includeDispelTypes = "table", excludeDispelTypes = "table", maxDuration = "number", isFromPlayerOrPlayerPet = "boolean", canApplyAura = "boolean" }
local WORDS = { HELPFUL = function(a) return a.helpful == true end, HARMFUL = function(a) return not a.helpful end, PLAYER = function(a) return a.mine == true end, RAID = function(a) return a.castable == true end }
local function passes(a, words, f, unit)
  for w in words:gmatch("[^|]+") do
    local no = w:sub(1, 1) == "!"
    local ask = WORDS[no and w:sub(2) or w]
    if not ask then error("no such filter word " .. w) end
    if ask(a) == no then return false end
  end
  f = f or {}
  if a.helpful and friends[unit] then
    if f.excludeSpellIDs and f.excludeSpellIDs[a.id] then return false end
    if f.includeSpellIDs and not f.includeSpellIDs[a.id] then return false end
  elseif f.includeSpellIDs then return false end
  if f.maxDuration and (a.lasts == 0 or a.lasts > f.maxDuration) then return false end
  if f.isFromPlayerOrPlayerPet ~= nil and (a.mine == true) ~= f.isFromPlayerOrPlayerPet then return false end
  return true
end
local function owned(self, region, kind) if type(region) ~= "table" or region.kind ~= kind or region.parent ~= self then error("not a " .. kind .. " of this button", 3) end end
local function Button(row, init)
  buttonsMade = buttonsMade + 1
  local b = NewObject("AuraButton", nil, row)
  b.dispels = {}
  function b:SetIcon(t) owned(self, t, "Texture") self.icon = t end
  function b:SetDurationText(t, o) owned(self, t, "FontString") if not t.font then error("the time has no font", 2) end
    valid(o, { textFormatter = "table" }, "time") if o and o.textFormatter and not o.textFormatter.Say then error("not one of the game's formatters", 2) end self.duration, self.says = t, o and o.textFormatter end
  function b:SetApplicationCount(t) owned(self, t, "FontString") if not t.font then error("the count has no font", 2) end self.count = t end
  function b:AddDispelTypeTexture(t, o) owned(self, t, "Texture") valid(o, { style = "number", showWhenHarmful = "boolean", showWhenHelpful = "boolean", showWithoutDispelType = "boolean", customDispelColorMap = "table" }, "dispel") self.dispels[#self.dispels + 1] = { t, o } end
  function b:CreateFontString() local t = NewObject("FontString", nil, self) function t:SetFont(f, s, o) self.font = { f, s, o } end return t end
  if init then init(b) end
  return b
end
local Row = {}
function Row:SetUnit(u) if type(u) ~= "string" then error("SetUnit", 2) end if self.unit ~= u then self.old = nil end self.unit = u self.unitSets = (self.unitSets or 0) + 1 end
function Row:UpdateAllAuras() self.old = nil self.refreshed = (self.refreshed or 0) + 1 end
-- somebody else stands behind this unit now (another target, a group that changed places): the client tells no row, so each shows
-- the last one until it is asked to look again, is shown again or gets another unit (AuraContainerSharedMixin, 1.60.1.71619)
function swap(unit, list) for _, c in ipairs(containers) do if c.unit == unit then c.old = c.old or auras[unit] or {} end end auras[unit] = list end
function Row:SetEnabled(v) if type(v) ~= "boolean" then error("SetEnabled", 2) end self.on = v end
function Row:AddAuraGroup(key, words, o)
  if type(key) ~= "string" or self.groups[key] then error("group " .. tostring(key), 2) end
  if combat then denied = denied + 1 error("the game refuses this in a fight", 2) end
  o = o or {}
  valid(o, OPTIONS, "group") valid(o.layout, LAYOUT, "layout") valid(o.candidateFilters, FILTERS, "candidateFilters")
  if o.maxFrameCount and (o.maxFrameCount < 0 or o.maxFrameCount % 1 ~= 0) then error("maxFrameCount", 2) end
  local g = { key = key, words = words, o = o, buttons = {}, n = #self.order + 1 }
  self.groups[key] = g self.order[#self.order + 1] = g
  for i = 1, 10 do g.buttons[i] = Button(self, o.initializeFrame) end
end
function Row:HasAuraGroup(key) return self.groups[key] ~= nil end
function Row:SetAuraGroupMaxFrameCount(key, n) self.groups[key].o.maxFrameCount = n end
function Row:SetAuraGroupEnabled(key, v) self.groups[key].off = not v end
function Row:SetAuraGroupCandidateFilters(key, f) if combat then denied = denied + 1 error("the game refuses this in a fight", 2) end valid(f, FILTERS, "candidateFilters") self.groups[key].o.candidateFilters = f end
function Row:SetFlowLayoutAnchorPoint(p) self.anchor = p end
function Row:SetFlowLayoutGrowthDirection(h, v) if h ~= -1 and h ~= 1 or v ~= 2 and v ~= -2 then error("growth", 2) end self.grow = { h, v } end
function Row:SetEditModePreviewEnabled(v) self.preview = v end
-- what it shows now: a list of { aura, group }, in the order they stand, and the width and height the client gives the row
function Row:Now()
  local out, w, h = {}, 0, 0
  if self.on == false or not self.shown or not self.unit then return out, 1, 1 end
  local order = {}
  for _, g in ipairs(self.order) do if not g.off then order[#order + 1] = g end end
  table.sort(order, function(a, b) return ((a.o.layout or {}).layoutIndex or a.n) < ((b.o.layout or {}).layoutIndex or b.n) end)
  for _, g in ipairs(order) do
    local got = {}
    for i, a in ipairs(self.old or auras[self.unit] or {}) do if passes(a, g.words, g.o.candidateFilters, self.unit) then got[#got + 1] = { a = a, i = i, e = a.lasts == 0 and math.huge or a.left or a.lasts } end end
    table.sort(got, function(x, y) if (g.o.sortMethod or 0) == 4 and x.e ~= y.e then return x.e < y.e end return x.i < y.i end)
    local l = g.o.layout or {}
    for i = 1, math.min(#got, g.o.maxFrameCount or math.huge) do
      if #out > 0 then w = w + (i == 1 and (l.groupSpacing or 0) or (l.elementSpacing or 0)) end
      out[#out + 1] = { got[i].a, g }
      w, h = w + l.elementWidth, math.max(h, l.elementHeight)
    end
  end
  return out, math.max(w, 1), math.max(h, 1)
end
function Row:Names() local t = {} for _, x in ipairs((self:Now())) do t[#t + 1] = x[1].name end return table.concat(t, ", ") end
do
  local make = CreateFrame
  function CreateFrame(kind, name, parent, template)
    if kind ~= "AuraContainer" then local f = make(kind, name, parent, template) f.template = template return f end
    if noContainers then error("no such kind of frame") end
    local c = make("Frame", name, parent)
    for k, v in pairs(Row) do c[k] = v end
    c.groups, c.order, c.on, c.template = {}, {}, true, template
    if not (template or ""):find("CustomAuraContainerTemplate") then error("template") end
    containers[#containers + 1] = c
    return c
  end
end
'''
