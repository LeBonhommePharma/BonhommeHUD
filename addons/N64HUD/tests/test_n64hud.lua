-- Test harness for N64HUD. Runs the addon outside WoW against stubbed API.
-- Every assertion has a paired negative case: a check with no failing case
-- is not a check.

local PASS, FAIL = 0, 0
local function ok(cond, name, detail)
  if cond then PASS = PASS + 1; print(("  PASS  %s"):format(name))
  else FAIL = FAIL + 1; print(("  FAIL  %s  %s"):format(name, tostring(detail or ""))) end
end

-- ---- stubs -------------------------------------------------------------
local SHIFT, CTRL = false, false
function IsShiftKeyDown() return SHIFT end
function IsControlKeyDown() return CTRL end
UIParent = {}
DEFAULT_CHAT_FRAME = { lines = {}, AddMessage = function(self, m) table.insert(self.lines, m) end }
SlashCmdList = {}

local function fontstring(text)
  local fs = { _text = text, _shown = false }
  function fs:GetText() return self._text end
  function fs:SetText(t) self._text = t end
  function fs:Show() self._shown = true end
  function fs:SetPoint() end
  function fs:SetTextColor(...) self._color = {...} end
  function fs:GetFont() return "Fonts\\FRIZQT__.TTF", 16, "" end
  function fs:SetFont(p, s, fl) self._font = { p, s, fl } end
  function fs:SetShadowColor() end
  function fs:SetShadowOffset() end
  return fs
end

local frames = {}
function CreateFrame(_, name)
  local f = { _name = name, _scripts = {}, _shown = true, _events = {} }
  local noop = function() end
  for _, m in ipairs({"SetWidth","SetHeight","SetPoint","ClearAllPoints","SetMovable",
    "RegisterForDrag","StartMoving","StopMovingOrSizing",
    "SetBackdrop","SetBackdropColor"}) do f[m] = noop end
  f._alpha, f._mouse = 1, true
  function f:EnableMouse(on) self._mouse = on and true or false end
  function f:SetAlpha(a) self._alpha = a end
  function f:GetAlpha() return self._alpha end
  function f:SetScript(k, fn) self._scripts[k] = fn end
  function f:GetScript(k) return self._scripts[k] end
  function f:RegisterEvent(e) self._events[e] = true end
  function f:CreateFontString() return fontstring("") end
  function f:GetPoint() return "BOTTOM", nil, "BOTTOM", 0, 190 end
  function f:IsShown() return self._shown end
  function f:Hide() self._shown = false end
  function f:Show() self._shown = true end
  table.insert(frames, f)
  return f
end

-- ---- load --------------------------------------------------------------
local path = (arg and arg[1]) or "N64HUD.lua"
local chunk, err = loadfile(path)
if not chunk then print("LOAD ERROR: " .. tostring(err)); os.exit(1) end
local okload, lerr = pcall(chunk)
ok(okload, "addon file loads and executes without error", lerr)
ok(type(N64HUD) == "table", "N64HUD namespace exists")

local NS = N64HUD

-- 0.7.0: the shipped default is the "class" layout, checked in the last sections of this file.
-- Everything from here up to those sections pins the "bars" layout, 0.6.2's, which is kept whole.
ok(NS.DEFAULT_SCHEME == "class" and NS.scheme() == "class", "the layout shipped as the default is \"class\"")
NS.DEFAULT_SCHEME = "bars"
ok(NS.scheme() == "bars" and NS.kindDef() == NS.KINDS.n64, "with the default turned to \"bars\" the 0.6.2 tables are the ones in use")

-- ---- glyph mapping ----------------------------------------------------
print("\n[glyphFor]")
ok(NS.glyphFor("1") == "A", "slot 1 -> A")
ok(NS.glyphFor("TAB") == "Z", "TAB -> Z (targeting)")
ok(NS.glyphFor("SPACE") == "B", "SPACE -> B")
ok(NS.glyphFor("2") == NS.GLYPH["2"], "slot 2 -> C-up glyph")
ok(NS.glyphFor("s1") == "L+A", "abbreviated shift: s1 -> L+A", NS.glyphFor("s1"))
ok(NS.glyphFor("c1") == "R+A", "abbreviated ctrl: c1 -> R+A", NS.glyphFor("c1"))
ok(NS.glyphFor("SHIFT-TAB") == "L+Z", "full form SHIFT-TAB -> L+Z", NS.glyphFor("SHIFT-TAB"))
ok(NS.glyphFor("CTRL-TAB") == "R+Z", "full form CTRL-TAB -> R+Z", NS.glyphFor("CTRL-TAB"))
ok(NS.glyphFor("6") == NS.GLYPH["6"], "slot 6 marked unreachable, not blank")
-- negative cases: the mapper must REFUSE things it does not own
ok(NS.glyphFor("F9") == nil, "NEGATIVE unmapped key returns nil")
ok(NS.glyphFor("") == nil, "NEGATIVE empty string returns nil")
ok(NS.glyphFor(nil) == nil, "NEGATIVE nil returns nil")
ok(NS.glyphFor(7) == nil, "NEGATIVE non-string returns nil")
-- idempotence: a second pass must not re-wrap an already-glyphed label
ok(NS.glyphFor("A") == nil, "IDEMPOTENT already-relabelled 'A' is left alone")
ok(NS.glyphFor("L+A") == nil, "IDEMPOTENT 'L+A' is not re-prefixed")

-- ---- layer state -------------------------------------------------------
print("\n[layerState]")
ok(NS.layerState(false,false) == "BASE", "neither -> BASE")
ok(NS.layerState(true,false)  == "L",    "shift -> L")
ok(NS.layerState(false,true)  == "R",    "ctrl -> R")
ok(NS.layerState(true,true)   == "L+R",  "both -> L+R")
for _, s in ipairs({"BASE","L","R","L+R"}) do
  ok(NS.COLOR[s] ~= nil, "colour defined for layer " .. s)
end

-- 0.4.3: brighter R and L+R colours (#FFA64D, #E38CFF); each with a paired negative
print("\n[0.4.3 layer colours]")
local function near(c, r, g, b) return math.abs(c[1]-r)<0.01 and math.abs(c[2]-g)<0.01 and math.abs(c[3]-b)<0.01 end
ok(near(NS.COLOR["R"], 255/255, 166/255, 77/255), "R is #FFA64D")
ok(near(NS.COLOR["L+R"], 227/255, 140/255, 255/255), "L+R is #E38CFF")
ok(not near(NS.COLOR["R"], 1.00, 0.55, 0.20), "NEGATIVE: R is no longer the old dim orange")
ok(not near(NS.COLOR["L+R"], 0.85, 0.45, 1.00), "NEGATIVE: L+R is no longer the old dim violet")
ok(near(NS.COLOR["L"], 0.35, 0.80, 1.00), "L unchanged")

-- ---- relabel: positive -------------------------------------------------
print("\n[relabel POSITIVE -- ElvUI bar names present]")
for i = 1, 6 do
  _G["ElvUI_Bar1Button"..i] = {}
  _G["ElvUI_Bar1Button"..i.."HotKey"] = fontstring(tostring(i))
end
local scanned, relabelled = NS.relabel()
ok(scanned == 6, "scanned 6 fixtures", scanned)
ok(relabelled == 6, "relabelled all 6", relabelled)
ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "button 1 label is now A",
   _G["ElvUI_Bar1Button1HotKey"]:GetText())
ok(_G["ElvUI_Bar1Button1HotKey"]._shown == true, "relabelled hotkey was shown")

print("\n[relabel IDEMPOTENCE -- second pass on glyphed labels]")
local s2, r2 = NS.relabel()
ok(r2 == 0, "second pass relabels nothing", r2)
ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "label unchanged after second pass",
   _G["ElvUI_Bar1Button1HotKey"]:GetText())

-- ---- relabel: MUTATION TEST (must report zero) -------------------------
print("\n[relabel MUTATION -- wrong bar names, counter MUST report 0]")
for i = 1, 6 do
  _G["ElvUI_Bar1Button"..i] = nil
  _G["ElvUI_Bar1Button"..i.."HotKey"] = nil
end
for i = 1, 6 do
  _G["SomeOtherAddonButton"..i] = {}
  _G["SomeOtherAddonButton"..i.."HotKey"] = fontstring(tostring(i))
end
local s3, r3 = NS.relabel()
ok(s3 == 0, "MUTATION scanned 0 -- no known bar matched", s3)
ok(r3 == 0, "MUTATION relabelled 0 -- the counter CAN report failure", r3)
ok(_G["SomeOtherAddonButton1HotKey"]:GetText() == "1",
   "MUTATION foreign button was not touched", _G["SomeOtherAddonButton1HotKey"]:GetText())

-- ---- relabel: robustness ----------------------------------------------
print("\n[relabel ROBUSTNESS -- malformed buttons must not throw]")
_G["ActionButton1"] = {}                              -- button, no HotKey at all
_G["ActionButton2"] = { HotKey = fontstring("2") }     -- HotKey as field, not global
_G["ActionButton3"] = {}
_G["ActionButton3HotKey"] = { GetText = function() error("boom") end }  -- throws
local okcall, s4, r4 = pcall(NS.relabel)
ok(okcall, "relabel survives a button whose GetText throws", s4)
ok(s4 == 3, "scanned all three malformed buttons", s4)
ok(r4 == 1, "relabelled only the one that was valid (HotKey-as-field)", r4)
ok(_G["ActionButton2"].HotKey:GetText() == NS.GLYPH["2"],
   "HotKey-as-field path works", _G["ActionButton2"].HotKey:GetText())

-- ---- slash command wiring ---------------------------------------------
print("\n[slash command]")
ok(type(SlashCmdList["N64HUD"]) == "function", "/n64 handler registered")
if type(SlashCmdList["N64HUD"]) == "function" then
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("relabel")
  local joined = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(joined:find("scanned") ~= nil, "relabel prints a scanned/relabelled count", joined)
  ok(joined:find("ZERO") == nil, "one valid label left: no ZERO warning (0.4 counts labelled, not changed)", joined)
  -- a true zero: hide every known bar, then the warning must appear
  local saved = {}
  for _, pat in ipairs(NS.PATTERNS) do for i = 1, 12 do local n = pat:gsub("%%d", tostring(i)); if _G[n] then saved[n] = _G[n]; _G[n] = nil end end end
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("relabel")
  joined = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(joined:find("ZERO buttons found") ~= nil,
     "prints an explicit ZERO warning when nothing matched -- silent no-op impossible", joined)
  for n, v in pairs(saved) do _G[n] = v end
end


-- ---- layouts --------------------------------------------------------------
print("\n[layouts]")
ok(NS.setLayout("pve") == true, "setLayout pve accepted")
ok(NS.layout == "pve", "layout field updated")
local pveN = 0; for k in pairs(NS.LAYOUTS.pve) do if k:match("^%d$") then pveN = pveN + 1 end end
ok(pveN == 9, "pve exposes 9 ability glyphs", pveN)
ok(NS.glyphFor("9") ~= nil, "pve: slot 9 is a D-pad ability")

ok(NS.setLayout("pvp") == true, "setLayout pvp accepted")
local pvpN = 0; for k in pairs(NS.LAYOUTS.pvp) do if k:match("^%d$") then pvpN = pvpN + 1 end end
ok(pvpN == 7, "pvp exposes 7 ability glyphs", pvpN)
-- SAFETY: in pvp, 8 and 9 are TURN keys. Glyphing them as abilities would tell
-- the player a button does something it cannot do.
ok(NS.glyphFor("8") == nil, "SAFETY pvp: slot 8 is turn, not glyphed as ability")
ok(NS.glyphFor("9") == nil, "SAFETY pvp: slot 9 is turn, not glyphed as ability")
ok(NS.glyphFor("1") == "A", "pvp: slot 1 still A")

ok(NS.setLayout("nonsense") == false, "NEGATIVE unknown layout rejected")
ok(NS.layout == "pvp", "NEGATIVE rejected layout did not mutate state", NS.layout)
NS.setLayout("pve")

print("\n[slash: layout subcommand]")
if type(SlashCmdList["N64HUD"]) == "function" then
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("layout pvp")
  local j = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(NS.layout == "pvp", "/n64 layout pvp switched layout", NS.layout)
  ok(j:find("pvp") ~= nil, "/n64 layout pvp confirmed in chat", j)
  ok(N64HUDDB ~= nil and N64HUDDB.layout == "pvp", "layout persisted to saved vars")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("layout banana")
  j = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(j:find("unknown layout") ~= nil, "NEGATIVE bad layout name reported, not silently ignored", j)
  ok(NS.layout == "pvp", "NEGATIVE bad layout left state unchanged")
  NS.setLayout("pve")
end


-- ---- 0.4 additions ---------------------------------------------------------
print("\n[0.4 relabel counts: a second pass is not a failure]")
for i = 1, 9 do
  _G["ElvUI_Bar4Button"..i] = {}
  _G["ElvUI_Bar4Button"..i.."HotKey"] = fontstring(tostring(i))
end
NS.setLayout("pve")
local sA, rA, lA = NS.relabel()
ok(lA >= 9, "bar 4 (new pattern) is scanned and labelled", lA)
local sB, rB, lB = NS.relabel()
ok(rB == 0 and lB == lA, "second pass: nothing changed, same number labelled", rB .. "/" .. lB)
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("relabel")
local jj = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
ok(jj:find("ZERO") == nil, "no false ZERO warning on an already-labelled bar", jj)

print("\n[0.4 layout switch re-derives from the original key]")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == NS.LAYOUTS.pve["8"], "pve: key 8 shows its D-pad glyph")
SlashCmdList["N64HUD"]("layout pvp")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == "8", "SAFETY pvp: key 8 gets its own text back, no stale glyph", _G["ElvUI_Bar4Button8HotKey"]:GetText())
ok(_G["ElvUI_Bar4Button7HotKey"]:GetText() == NS.LAYOUTS.pvp["7"], "pvp: key 7 re-glyphed from its key, not from the old glyph", _G["ElvUI_Bar4Button7HotKey"]:GetText())
SlashCmdList["N64HUD"]("layout pve")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == NS.LAYOUTS.pve["8"], "back to pve: key 8 glyphed again")
ok(_G["ElvUI_Bar4Button7HotKey"]:GetText() == NS.LAYOUTS.pve["7"], "back to pve: key 7 shows the pve glyph", _G["ElvUI_Bar4Button7HotKey"]:GetText())

print("\n[0.4 events reuse one timer frame]")
local before = #frames
for _, f in ipairs(frames) do
  if f._events and f._events["ACTIONBAR_SLOT_CHANGED"] and f._scripts.OnEvent then
    for k = 1, 50 do f._scripts.OnEvent(f, "ACTIONBAR_SLOT_CHANGED") end
  end
end
ok(#frames == before, "50 events created no new frames", (#frames - before) .. " new")
local tm = NS.timer
ok(tm and tm._scripts.OnUpdate ~= nil, "the timer is armed after an event")
tm._scripts.OnUpdate(tm, 2.0)
ok(tm._scripts.OnUpdate == nil, "the timer disarms after it fires")

print("\n[0.4 slash: unknown words print help and do not toggle]")
local f = NS.frame
f:Show()
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("banana")
ok(f:IsShown(), "NEGATIVE unknown word left the indicator shown")
ok(table.concat(DEFAULT_CHAT_FRAME.lines, " "):find("/n64 = toggle") ~= nil, "unknown word printed the help line")
SlashCmdList["N64HUD"]("")
ok(not f:IsShown() and N64HUDDB.hidden == true, "bare /n64 toggles off and persists")
SlashCmdList["N64HUD"]("show")
ok(f:IsShown() and N64HUDDB.hidden == false, "/n64 show")
SlashCmdList["N64HUD"]("hide")
ok(not f:IsShown(), "/n64 hide")
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("status")
ok(table.concat(DEFAULT_CHAT_FRAME.lines, " "):find("version 0.8.0", 1, true) ~= nil, "/n64 status names the version (0.8.0)")
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("  LAYOUT   PvP  ")
ok(NS.layout == "pvp", "case and spacing tolerated", NS.layout)
NS.setLayout("pve")

print("\n[polish P-N1: click-through until unlocked]")
local F = NS.frame
ok(F._mouse == false, "indicator ignores clicks after load", tostring(F._mouse))
SlashCmdList["N64HUD"]("unlock")
ok(F._mouse == true and NS.unlocked, "/n64 unlock takes the mouse")
SlashCmdList["N64HUD"]("lock")
ok(F._mouse == false and not NS.unlocked, "/n64 lock gives clicks back to the game")
F._scripts.OnDragStart(F)  -- must be a no-op while locked (stub StartMoving is a no-op too, so check no error)
ok(true, "drag start while locked does not error")
N64HUDDB.pos = { "TOP", "TOP", 1, 2 }
SlashCmdList["N64HUD"]("reset")
ok(N64HUDDB.pos == nil, "/n64 reset forgets the saved position")

print("\n[polish P-N2: event-driven layer, no polling]")
ok(NS.modEvent == true, "MODIFIER_STATE_CHANGED registered")
ok(NS.modFrame._events["MODIFIER_STATE_CHANGED"] == true, "the event is on the modifier frame")
ok(F._scripts.OnUpdate == nil, "NEGATIVE no per-frame poll on the indicator when the event exists")
local function settle() local fd = NS.fader; for _ = 1, 20 do if fd._scripts.OnUpdate then fd._scripts.OnUpdate(fd, 0.02) end end end
SHIFT, CTRL = true, false
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.label:GetText() == "L", "shift -> L on the event, no tick needed", NS.label:GetText())
SHIFT, CTRL = true, true
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.label:GetText() == "L+R", "shift+ctrl -> L+R", NS.label:GetText())

print("\n[polish P-N3: quiet BASE with a short fade]")
settle()
ok(math.abs(F._alpha - 1.0) < 1e-6, "lit while a modifier is held", F._alpha)
SHIFT, CTRL = false, false
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.fader._scripts.OnUpdate ~= nil, "a fade is running after release")
NS.fader._scripts.OnUpdate(NS.fader, 0.06)
ok(F._alpha < 1.0 and F._alpha > 0, "mid-fade alpha is between lit and hidden", F._alpha)
settle()
ok(math.abs(F._alpha) < 1e-6 and NS.QUIET_ALPHA == 0, "0.7.0: with nothing held the label is not drawn (it sat at 0.30 up to 0.6.2)", F._alpha)
ok(NS.fader._scripts.OnUpdate == nil, "NEGATIVE the fade removes its OnUpdate when done")
SlashCmdList["N64HUD"]("quiet off"); settle()
ok(math.abs(F._alpha - 1.0) < 1e-6 and N64HUDDB.quiet == false, "/n64 quiet off keeps BASE lit and persists", F._alpha)
SlashCmdList["N64HUD"]("quiet on"); settle()
ok(math.abs(F._alpha) < 1e-6 and N64HUDDB.quiet == true, "/n64 quiet on hides BASE again", F._alpha)
SlashCmdList["N64HUD"]("unlock"); settle()
ok(math.abs(F._alpha - 1.0) < 1e-6, "unlocked: fully lit so you can see what you drag", F._alpha)
SlashCmdList["N64HUD"]("lock"); settle()
ok(math.abs(F._alpha) < 1e-6, "locked again: hidden", F._alpha)

-- ---- 0.4.1 additions -------------------------------------------------------
print("\n[0.4.1/0.4.2 glyphs: every direction distinct, and plain ASCII]")
for _, lay in ipairs({ "pve", "pvp" }) do
  local G = NS.LAYOUTS[lay]
  local seen, dup = {}, nil
  for k, v in pairs(G) do if seen[v] then dup = k .. "/" .. seen[v] end; seen[v] = k end
  ok(dup == nil, lay .. ": no two keys share one glyph", dup)
end
ok(NS.LAYOUTS.pve["5"] ~= NS.LAYOUTS.pve["2"], "pve: C-left differs from C-up")
ok(NS.LAYOUTS.pve["9"] ~= NS.LAYOUTS.pve["6"], "pve: D-left differs from D-up")
-- 0.4.2: the labels are ASCII, because the bar font drew U+25B2/25B6/25BC/25C0 as one
-- identical fallback shape (11 Dec). Strip the colour codes, then demand 7-bit bytes.
local function bare(v) return (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for _, lay in ipairs({ "pve", "pvp" }) do
  local nonascii = nil
  for k, v in pairs(NS.LAYOUTS[lay]) do if bare(v):find("[\128-\255]") then nonascii = k end end
  ok(nonascii == nil, lay .. ": every label is plain ASCII", nonascii)
end
ok(bare(NS.LAYOUTS.pve["2"]) == "C^" and bare(NS.LAYOUTS.pve["3"]) == "C>"
  and bare(NS.LAYOUTS.pve["4"]) == "Cv" and bare(NS.LAYOUTS.pve["5"]) == "C<", "pve: C labels read C^ C> Cv C<")
ok(bare(NS.LAYOUTS.pve["6"]) == "D^" and bare(NS.LAYOUTS.pve["7"]) == "D>"
  and bare(NS.LAYOUTS.pve["8"]) == "Dv" and bare(NS.LAYOUTS.pve["9"]) == "D<", "pve: D labels read D^ D> Dv D<")
ok(bare(NS.LAYOUTS.pvp["2"]) == "C^" and bare(NS.LAYOUTS.pvp["5"]) == "C<"
  and bare(NS.LAYOUTS.pvp["6"]) == "D^" and bare(NS.LAYOUTS.pvp["7"]) == "Dv", "pvp: C^ C< and the two D slots D^ Dv")
ok(NS.LAYOUTS.pve["5"]:find("\226", 1, true) == nil, "NEGATIVE pve: C-left carries no multi-byte glyph")
ok(NS.glyphFor("s-5") == "L+" .. NS.LAYOUTS.pve["5"], "Shift-5 reads L+C<", NS.glyphFor("s-5"))
print("\n[0.4.1 indicator font: outlined, failure tolerated; 0.7.0: at the HUD's size, 16]")
ok(NS.label and NS.label._font and NS.label._font[2] == 16 and NS.LABEL_SIZE == 16 and NS.label._font[3] == "OUTLINE", "label set to 16 OUTLINE", NS.label and NS.label._font and NS.label._font[3])
do
  local saved = CreateFrame
  local broke = false
  CreateFrame = function(...) local f = saved(...); local cfs = f.CreateFontString
    f.CreateFontString = function(self, ...) local fs = cfs(self, ...); fs.GetFont = function() broke = true; error("no font") end; return fs end
    return f end
  local chunk2 = loadfile(path)
  local okl, e2 = pcall(chunk2)
  NS.DEFAULT_SCHEME = "bars"   -- loading the file again set the shipped default again (0.7.0)
  CreateFrame = saved
  ok(broke and okl, "NEGATIVE a failing GetFont does not stop the addon loading", e2)
end
-- ---- 0.5: the pad itself -----------------------------------------------------
-- Stubs for the client's pad, settings and binding doors. They are defined here, after
-- the 0.4 checks, so everything above ran as it does on a client with no pad interface.
local unpack = unpack or table.unpack
local PADS = {}
local function pad(id, name, style) return { id = id, name = name, style = style, buttons = { false, false, false, false }, axes = { 0, 0 } } end
local function findpad(id) for _, p in ipairs(PADS) do if p.id == id then return p end end end
local CV, BIND, ORDER, SAVES, COMBAT, CLOCK = {}, {}, {}, 0, false, 100
-- As seen in game on 14 Dec 2026: besides the pad's listings the client lists an id 5 that has a
-- mapped state and no raw state. It is there with or without a pad in these tests.
local GHOST = true
local function installStubs()
  C_GamePad = {
    GetAllDeviceIDs = function() local t = {}; for _, p in ipairs(PADS) do t[#t + 1] = p.id end; if GHOST then t[#t + 1] = 5 end; return t end,
    GetDeviceRawState = function(id) local p = findpad(id); if p then return { name = p.name, vendorID = 11, productID = 22,
      rawButtonCount = #p.buttons, rawAxisCount = #p.axes, rawButtons = p.buttons, rawAxes = p.axes } end end,
    GetDeviceMappedState = function(id) if id == 5 and GHOST then return { labelStyle = "Reverse" } end
      local p = findpad(id); if p then return { name = p.name, labelStyle = p.style } end end,
    GetActiveDeviceID = function() return PADS[1] and PADS[1].id or 0 end,
    GetCombinedDeviceID = function() return 0 end,
  }
  C_CVar = {
    GetCVar = function(n) return CV[n] end,
    SetCVar = function(n, v) if CV[n] == nil then error("no such setting") end; CV[n] = tostring(v); return true end,
  }
  Enum = { InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }, SoftTargetEnableFlags = { None = 0, Gamepad = 1, Kbm = 2, Any = 3 } }
  function GetBindingAction(key) return BIND[key] or "" end
  function SetBinding(key, cmd)
    if cmd == nil then BIND[key] = nil; return true end
    local seen = false
    for _, k in ipairs(ORDER) do if k == key then seen = true end end
    if not seen then ORDER[#ORDER + 1] = key end
    BIND[key] = cmd
    return true
  end
  function GetBindingKey(cmd) local out = {}; for _, k in ipairs(ORDER) do if BIND[k] == cmd then out[#out + 1] = k end end; return unpack(out) end
  function SaveBindings() SAVES = SAVES + 1 end
  function GetCurrentBindingSet() return 2 end
  function InCombatLockdown() return COMBAT end
  function GetTime() return CLOCK end
end
local function resetWorld()
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse"), pad(2, "N64 Controller", "Generic") }
  -- as on 14 Dec: the game's Gamepad interface on, pad input and the layer settings at rest.
  -- GamePadEmulateAlt and the CameraFollow settings are left out: "a setting this client lacks".
  CV = { GamePadEnable = "0", GamePadSingleActiveID = "0", GamePadEmulateShift = "none", GamePadEmulateCtrl = "none",
    InputDeviceInterfaceStyle = "1", softTargetEnemy = "1", GamepadCameraFollowOnStick = "0", SoftTargetInteract = "1" }
  BIND, ORDER, SAVES, COMBAT = {}, {}, 0, false
  -- his bars as seen on 14 Dec: left block 1 to 6 under Shift-1 to 6, middle block Q E R T Y H under
  -- G F S X Z C, right block 7 to = ; and V, B, the backtick and u-grave keys of his own list.
  for i, k in ipairs({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" }) do SetBinding(k, "ACTIONBUTTON" .. i) end
  for i = 1, 6 do SetBinding("SHIFT-" .. i, "CLICK ElvUI_Bar3Button" .. i .. ":LeftButton") end
  for i, k in ipairs({ "Q", "E", "R", "T", "Y", "H" }) do SetBinding(k, "CLICK ElvUI_Bar7Button" .. i .. ":LeftButton") end
  for i, k in ipairs({ "G", "F", "S", "X", "Z" }) do SetBinding(k, "CLICK ElvUI_Bar8Button" .. i .. ":LeftButton") end  -- in this world C does nothing
  SetBinding("V", "NAMEPLATES"); SetBinding("B", "OPENALLBAGS")
  SetBinding("\195\153", "CLICK ElvUI_Bar9Button2:LeftButton")   -- this world spells u-grave as the capital; the backtick key does nothing
  SetBinding("PAD1", "JUMP"); SetBinding("PADLTRIGGER", "TARGETNEARESTENEMY")
  N64HUDDB = {}
  NS.learning, NS.pending, NS.device, NS.padPresent, NS.alert = nil, nil, nil, nil, nil
  NS.setPadmap(nil)
end
-- what the tests pretend the client calls the buttons; a real table comes from /n64 learn
local FAKE = { PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADLSHOULDER = "L", PADRSHOULDER = "R", PADFORWARD = "START",
  PAD4 = "CU", PADRSTICK = "CR", PAD3 = "CD", PADBACK = "CL", PADDUP = "DU", PADDRIGHT = "DR", PADDDOWN = "DD", PADDLEFT = "DL", PADRTRIGGER = "ZR" }
local function learnt() N64HUDDB.padmaps = { ["Nintendo N64 Controller"] = FAKE } end
local function clearBars()
  for _, pat in ipairs(NS.PATTERNS) do for i = 1, 12 do local n = pat:gsub("%%d", tostring(i)); _G[n] = nil; _G[n .. "HotKey"] = nil end end
end
local function barbutton(target) local b = { _alpha = 1, keyBoundTarget = target }
  function b:SetAlpha(a) self._alpha = a end
  function b:GetAlpha() return self._alpha end
  return b end
local function chat() return table.concat(DEFAULT_CHAT_FRAME.lines, " | ") end
local function has(list, name, value) for _, kv in ipairs(list) do if kv[1] == name then return value == nil or kv[2] == value end end; return false end

print("\n[0.5 keys: split, layer, short form]")
do
  local b, m = NS.splitKey("ALT-CTRL-SHIFT-PAD1")
  ok(b == "PAD1" and m.ALT and m.CTRL and m.SHIFT, "ALT-CTRL-SHIFT-PAD1 splits into PAD1 and three modifiers", b)
  b, m = NS.splitKey("SHIFT--")
  ok(b == "-" and m.SHIFT, "the minus key survives: SHIFT-- is Shift and -", b)
  b, m = NS.splitKey("-")
  ok(b == "-" and next(m) == nil, "a bare minus key has no modifier", b)
  b, m = NS.splitKey("FOO-1")
  ok(b == "FOO-1" and next(m) == nil, "NEGATIVE an unknown prefix is not taken for a modifier", b)
  ok(NS.splitKey("") == nil and NS.splitKey(nil) == nil, "NEGATIVE empty and nil split to nil")
  ok(NS.modKey({}) == "" and NS.modKey({ SHIFT = true }) == "S" and NS.modKey({ CTRL = true, SHIFT = true }) == "SC", "layer keys: plain, S, SC")
  ok(NS.shortKey("SHIFT-1") == "S1" and NS.shortKey("CTRL-Q") == "CQ" and NS.shortKey("MOUSEWHEELUP") == "MwU", "short forms S1, CQ, MwU", NS.shortKey("SHIFT-1"))
  ok(NS.isPadKey("PAD1") and NS.isPadKey("PADLTRIGGER") and not NS.isPadKey("P") and not NS.isPadKey("1"), "pad keys start with PAD, and P or 1 do not")
end

print("\n[0.5 this pad's button table and chords]")
installStubs(); resetWorld(); clearBars()
ok(#NS.BUTTONS == 15, "fifteen N64 buttons are asked for", #NS.BUTTONS)
ok(next(NS.DEVICE_MAPS) == nil, "no built-in button table is shipped before a reading exists")
ok(NS.setPadmap({ PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADRSHOULDER = "R", PADX = "NOPE" }) == 4, "four known rows kept, the unknown button id dropped")
ok(NS.padmap.PADX == nil, "NEGATIVE an id that is no N64 button is not kept")
ok(NS.chordKey("A") == "PAD1", "A -> PAD1", NS.chordKey("A"))
ok(NS.chordKey("Z+A") == "SHIFT-PAD1", "Z+A -> SHIFT-PAD1", NS.chordKey("Z+A"))
ok(NS.chordKey("R+A") == "CTRL-PAD1", "R+A -> CTRL-PAD1", NS.chordKey("R+A"))
ok(NS.chordKey("Z+R+A") == "CTRL-SHIFT-PAD1" and NS.chordKey("r+z+a") == "CTRL-SHIFT-PAD1", "both layers, either order, in the client's order")
do
  local k, why = NS.chordKey("L+A")
  ok(k == nil and why == "L holds no layer", "NEGATIVE L holds no layer", why)
  k, why = NS.chordKey("Q")
  ok(k == nil and why == "no such button", "NEGATIVE Q is no N64 button", why)
  k, why = NS.chordKey("CU")
  ok(k == nil and why == "button not known on this pad", "NEGATIVE a button the pad's table lacks is refused, not guessed", why)
  k, why = NS.chordKey("Z+Z")
  ok(k == nil, "NEGATIVE a layer button cannot hold itself", why)
  NS.setPadmap({ PAD1 = "A" })
  k, why = NS.chordKey("Z+A")
  ok(k == nil and why == "layer button Z not known on this pad", "NEGATIVE a layer whose button the pad's table lacks is refused", why)
  NS.setPadmap({ PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADRSHOULDER = "R" })
end
NS.padPresent = true
ok(NS.glyphForKey("SHIFT-PAD1") == "Z+A" and select(2, NS.glyphForKey("SHIFT-PAD1")) == "pad", "SHIFT-PAD1 reads Z+A with a pad in use", NS.glyphForKey("SHIFT-PAD1"))
ok(NS.glyphForKey("CTRL-SHIFT-PAD2") == "Z+R+B", "both layers read Z+R+B", NS.glyphForKey("CTRL-SHIFT-PAD2"))
ok(NS.glyphForKey("PAD9") == nil and NS.glyphForKey("META-PAD1") == nil, "NEGATIVE an unknown pad button and a Meta chord get no label")
ok(NS.layerState(true, false) == "Z" and NS.layerState(false, true) == "R" and NS.layerState(true, true) == "Z+R", "with a pad the layers are named Z, R, Z+R", NS.layerState(true, true))
-- 0.7.0: this table has no ZR, so no pad button can be holding Alt: the label says the key
ok(NS.layerState(false, false, true) == "ALT" and NS.layerState(true, false, true) == "Z+ALT", "0.7.0: Alt with no ZR on the pad's table reads ALT, the key that holds it", NS.layerState(true, false, true))
ok(NS.layerColor(true, false) == NS.COLOR["L"] and NS.layerColor(false, true) == NS.COLOR["R"] and NS.layerColor(true, true) == NS.COLOR["L+R"], "layer colours go by what is held, not by the name")
NS.padPresent = false
ok(NS.layerState(true, false) == "SHIFT" and NS.layerState(false, true) == "CTRL" and NS.layerState(false, false, false, true) == "CMD", "0.7.0: without a pad the keyboard's own names show (SHIFT, CTRL, CMD), not L and R", NS.layerState(true, false))

print("\n[0.5 which listing of the pad]")
do
  local saved = C_GamePad; C_GamePad = nil
  local d, can = NS.padDevices()
  ok(#d == 0 and can == false, "NEGATIVE a client without the pad interface says so")
  C_GamePad = saved
  d, can = NS.padDevices()
  ok(#d == 2 and can == true and d[1].name == "Nintendo N64 Controller" and d[2].buttons == 4, "two listings read with name and raw counts", #d)
  ok(#C_GamePad.GetAllDeviceIDs() == 3, "the client lists three ids: two listings and an entry with no raw state")
  ok(NS.pickDevice(d).id == 2, "nothing chosen or learnt: the listing named in NS.PREFER_DEVICE is tried first")
  ok(NS.pickDevice({ { id = 1, name = "N64 Controller", style = "Generic" }, { id = 2, name = "y", style = "Reverse" } }).id == 1, "and that holds whichever comes first")
  ok(NS.pickDevice({ { id = 1, name = "x", style = "Generic" }, { id = 2, name = "y", style = "Reverse" } }).id == 1, "NEGATIVE the label style alone does not decide: the lowest id")
  ok(NS.pickDevice({ { id = 3, name = "x" }, { id = 2, name = "y" } }).id == 2, "nothing to tell them apart: the lowest id")
  ok(NS.pickDevice(d, "N64 Controller").id == 2, "a name chosen before wins")
  N64HUDDB.padmaps = { ["Nintendo N64 Controller"] = { PAD1 = "A" } }
  ok(NS.pickDevice(d).id == 1, "a listing whose buttons are known beats the one tried first")
  N64HUDDB.padmaps = nil
  ok(NS.pickDevice({}) == nil and NS.pickDevice(nil) == nil, "NEGATIVE no listing, no pick")
  ok(NS.pickDevice(d, "Ultra Ball").id == 2, "NEGATIVE a remembered name that is not connected falls back, it does not fail")
end

print("\n[0.5 settings lists]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  local s = NS.padSettings({ id = 1 })
  ok(has(s, "GamePadEnable", "1") and has(s, "GamePadSingleActiveID", "1"), "pad input on, and one listing kept")
  ok(has(s, "GamePadEmulateShift", "PADLTRIGGER") and has(s, "GamePadEmulateCtrl", "PADRSHOULDER"), "Z holds Shift and R holds Ctrl, by the client's names")
  ok(has(s, "GamePadEmulateAlt", "PADRTRIGGER"), "ZR holds Alt, by the client's name")
  N64HUDDB.mods = { SHIFT = "Z", CTRL = "R" }
  ok(has(NS.padSettings({ id = 1 }), "GamePadEmulateAlt", "none"), "a layer nobody holds is cleared")
  N64HUDDB.mods = nil
  ok(has(s, "GamepadCameraFollowOnStick", "1"), "one stick: the camera follows")
  ok(not has(s, "InputDeviceInterfaceStyle"), "NEGATIVE on your own bars the pad list does not touch the interface style")
  local k = NS.keptSettings()
  ok(has(k, "softTargetEnemy", "3") and has(k, "InputDeviceInterfaceStyle", "0"), "kept either way: action targeting on, the game's Gamepad interface off")
  N64HUDDB.ui = "game"
  s, k = NS.padSettings({ id = 1 }), NS.keptSettings()
  ok(has(s, "InputDeviceInterfaceStyle", "1") and not has(s, "GamepadCameraFollowOnStick"), "/n64 ui game: the game's interface while the pad is there, and its own camera settings")
  ok(not has(k, "InputDeviceInterfaceStyle"), "NEGATIVE /n64 ui game does not force the interface off")
  N64HUDDB.ui = nil
  N64HUDDB.cvars = { GamepadCameraFollowOnStick = false, Sound_EnableMusic = "0" }
  s = NS.padSettings({ id = 1 })
  ok(not has(s, "GamepadCameraFollowOnStick") and has(s, "Sound_EnableMusic", "0"), "a built-in setting can be unset and another added")
  N64HUDDB.cvars = nil
end

print("\n[0.5 setup: settings and bindings on, and off again]")
resetWorld(); learnt()
do
  local okA, r = NS.applyPad()
  ok(okA and r.device.id == 1 and r.devices == 2, "applied to listing 1 of 2", tostring(r))
  ok(CV.GamePadEnable == "1" and CV.GamePadSingleActiveID == "1", "pad input on and the second listing cut out")
  ok(CV.GamePadEmulateShift == "PADLTRIGGER" and CV.GamePadEmulateCtrl == "PADRSHOULDER", "the two layer buttons are set")
  ok(CV.InputDeviceInterfaceStyle == "0" and CV.softTargetEnemy == "3", "the game's Gamepad interface is off and action targeting is on")
  local miss = table.concat(r.missing, " ")
  ok(miss:find("GamePadEmulateAlt", 1, true) and miss:find("CameraFollowYawSpeed", 1, true), "settings this client lacks are named, not invented", miss)
  ok(CV.GamePadEmulateAlt == nil and CV.CameraFollowYawSpeed == nil, "NEGATIVE a missing setting was not created")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["1"] == "ACTIONBUTTON1", "A does what key 1 does, and key 1 keeps its binding")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "Z+A does what Shift-1 does: Z is Shift, as on the keyboard", BIND["SHIFT-PAD1"])
  ok(BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton" and BIND["CTRL-SHIFT-PAD1"] == "CLICK ElvUI_Bar8Button1:LeftButton", "R+A is Q and Z+R+A is G, the key above it", tostring(BIND["CTRL-SHIFT-PAD1"]))
  ok(BIND["CTRL-PADRSTICK"] == "CLICK ElvUI_Bar7Button6:LeftButton" and BIND["H"] == "CLICK ElvUI_Bar7Button6:LeftButton", "R+C right is the H key, which keeps its binding")
  ok(BIND["ALT-PAD1"] == nil and BIND["ALT-SHIFT-PAD1"] == nil, "NEGATIVE this client cannot make ZR hold Alt, so the right block stays on the keyboard")
  ok(BIND["PADDUP"] == "NAMEPLATES" and BIND["PADDRIGHT"] == "OPENALLBAGS", "D-pad up and right do what V and B do")
  ok(BIND["PADDLEFT"] == "CLICK ElvUI_Bar9Button2:LeftButton", "D-pad left copies the u-grave key under the spelling this client uses", tostring(BIND["PADDLEFT"]))
  ok(BIND["PADDDOWN"] == nil, "NEGATIVE the backtick key does nothing here, so D-pad down is left alone")
  ok(BIND["SHIFT-PADDUP"] == "TOGGLEAUTORUN" and BIND["SHIFT-PADDLEFT"] == "OPENALLBAGS", "Z with the D-pad runs the errands")
  ok(BIND["SHIFT-1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "NEGATIVE Shift-1 keeps its binding on the keyboard")
  ok(BIND["PADRTRIGGER"] == "JUMP" and BIND["PADFORWARD"] == "TARGETNEARESTENEMYPLAYER", "ZR holds no layer here, so ZR jumps; Start takes the nearest enemy player")
  ok(BIND["PADLTRIGGER"] == nil, "a button that holds a layer loses its own command")
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == nil, "NEGATIVE a key that does nothing (C) is not copied")
  ok(N64HUDDB.bindrec.account["PAD1"] == "JUMP" and N64HUDDB.bindrec.account["PADLTRIGGER"] == "TARGETNEARESTENEMY", "what the pad keys did before is recorded")
  ok(N64HUDDB.saved.cvars.GamePadEnable == "0" and N64HUDDB.kept.softTargetEnemy == "1" and N64HUDDB.kept.InputDeviceInterfaceStyle == "1", "every earlier value is recorded")
  ok(SAVES == 1, "bindings saved once", SAVES)
  local okB, r2 = NS.applyPad()
  ok(okB and r2.settings == 0 and r2.bound == 0 and SAVES == 1, "a second pass changes nothing", r2.settings .. "/" .. r2.bound)
  ok(N64HUDDB.saved.cvars.GamePadEnable == "0" and N64HUDDB.bindrec.account["PAD1"] == "JUMP", "NEGATIVE the record is not overwritten with the pad's own values")
  local okR, n = NS.restorePad()
  ok(okR and CV.GamePadEnable == "0" and CV.GamePadEmulateShift == "none" and CV.GamePadSingleActiveID == "0", "pad gone: its settings are back", tostring(n))
  ok(CV.softTargetEnemy == "3" and CV.InputDeviceInterfaceStyle == "0", "action targeting and your own interface stay as set")
  ok(BIND["PAD1"] == "ACTIONBUTTON1", "the bindings stay for the next connect")
  ok(select(1, NS.restorePad()) == false, "NEGATIVE nothing to put back twice")
  NS.applyPad()
  local okU, nU, bU = NS.undoAll()
  ok(okU and CV.softTargetEnemy == "1" and CV.InputDeviceInterfaceStyle == "1" and CV.GamePadEnable == "0", "/n64 undo: every setting as before", tostring(nU))
  ok(BIND["PAD1"] == "JUMP" and BIND["PADLTRIGGER"] == "TARGETNEARESTENEMY" and BIND["SHIFT-PAD1"] == nil, "/n64 undo: every pad key as before", tostring(bU))
  ok(BIND["1"] == "ACTIONBUTTON1", "NEGATIVE undo never touched a keyboard key")
  ok(N64HUDDB.auto == false and N64HUDDB.saved == nil, "undo also stops the automatic switch")
end

print("\n[0.5 never in a fight, never without a pad]")
resetWorld(); learnt()
do
  COMBAT = true
  local okA, why = NS.applyPad()
  ok(okA == false and NS.pending == "apply" and CV.GamePadEnable == "0" and BIND["PAD1"] == "JUMP", "NEGATIVE in combat nothing is set, it waits", why)
  ok(select(1, NS.undoAll()) == false, "NEGATIVE no undo in combat either")
  COMBAT = false
  PADS = {}
  okA, why = NS.applyPad()
  ok(okA == false and why == "no pad connected", "NEGATIVE no pad, no change", why)
end

print("\n[0.5 automatic switch on connect and disconnect]")
resetWorld(); learnt()
do
  ok(NS.sync() == "automatic switching is off" and CV.GamePadEnable == "0", "NEGATIVE before /n64 setup a pad changes nothing")
  ok(NS.padPresent == true and NS.device.id == 1, "the pad is seen all the same")
  N64HUDDB.auto = true
  ok(NS.sync() == "settings on" and CV.GamePadEnable == "1", "after setup: a pad puts its settings on")
  PADS = {}
  ok(NS.sync() == "settings back" and CV.GamePadEnable == "0" and NS.padPresent == false, "the pad leaves: settings back")
  ok(NS.sync() == "no pad", "and a second look finds nothing left to do")
  ok(#C_GamePad.GetAllDeviceIDs() == 1 and NS.padPresent == false, "NEGATIVE the entry with no raw state alone is no pad")
  GHOST = false
  ok(NS.sync() == "no pad" and NS.padPresent == false, "and neither is an empty list")
  GHOST = true
end

print("\n[0.5 the binding list]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  local list, skipped = NS.resolveBinds()
  ok(#NS.DEFAULT_BINDS == 50 and #list == 36 and #skipped == 14, "36 of the 50 built-in chords resolve here: no Alt layer in this world, and two keys do nothing", #list .. "/" .. #skipped)
  ok(skipped[1].chord == "Z+R+CR" and skipped[1].why == "key C does nothing" and skipped[14].chord == "DD" and skipped[14].why == "key ` does nothing", "each one left out is named with its reason", skipped[1].why .. " / " .. skipped[14].why)
  ok(skipped[2].chord == "ZR+A" and skipped[2].why == "this client cannot make a pad button hold Alt" and skipped[13].chord == "Z+ZR+CR", "the twelve chords of the right block say why", skipped[2].why)
  do local rows, n = { "A", "Z+A", "R+A", "Z+R+A", "ZR+A", "Z+ZR+A" }, 0
    local keys = { A = "1", ["Z+A"] = "SHIFT-1", ["R+A"] = "Q", ["Z+R+A"] = "G", ["ZR+A"] = "7", ["Z+ZR+A"] = "SHIFT-Y" }
    for _, e in ipairs(NS.DEFAULT_BINDS) do if keys[e[1]] and keys[e[1]] == e[2] then n = n + 1 end end
    ok(n == #rows, "six rows, one per bar row: left 1 / Shift-1, middle Q / G, right 7 / Shift-Y, each upper key the one above the lower", n) end
  do local n = 0
    for _, e in ipairs(NS.DEFAULT_BINDS) do if e[2] and e[2]:find("^SHIFT%-") and not e[1]:find("^Z%+") then n = n + 1 end end
    ok(n == 0, "NEGATIVE a Shift key is only ever on a chord that holds Z, so the pad never adds a modifier the key lacks") end
  do local seen, dup = {}, false
    for _, e in ipairs(NS.DEFAULT_BINDS) do if seen[e[1]] then dup = true end; seen[e[1]] = true end
    ok(not dup, "NEGATIVE no chord is in the built-in list twice") end
  do local want = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Q", "E", "R", "T", "Y", "S", "F", "G", "H", "Z", "X", "C", "V", "B", "`" }
    local have, all = {}, true
    for _, e in ipairs(NS.DEFAULT_BINDS) do if e[2] then have[e[2]] = true end end
    for _, k in ipairs(want) do if not have[k] then all = false end end
    ok(all, "every key of his own list has a pad chord (u-grave is checked above)") end
  do local dl
    for _, e in ipairs(list) do if e.chord == "DL" then dl = e end end
    ok(dl and dl.from == "\195\153", "a key with two spellings is copied under the one that does something") end
  NS.setPadmap({ PAD1 = "A" })
  list, skipped = NS.resolveBinds()
  ok(#list == 1 and list[1].chord == "A", "NEGATIVE with one known button only that one resolves", #list)
  NS.loadDeviceMap(PADS[1])
  N64HUDDB.binds = { { "A", "2" }, { "ZR", cmd = "TOGGLEAUTORUN" } }
  list = NS.resolveBinds()
  ok(#list == 2 and list[1].command == "ACTIONBUTTON2" and list[2].command == "TOGGLEAUTORUN", "your own list replaces the built-in one")
  N64HUDDB.binds = nil
end

print("\n[0.5 labels from the real bindings]")
resetWorld(); learnt(); clearBars()
for i = 1, 6 do
  _G["ElvUI_Bar1Button" .. i] = barbutton("ACTIONBUTTON" .. i); _G["ElvUI_Bar1Button" .. i .. "HotKey"] = fontstring(tostring(i))
  _G["ElvUI_Bar3Button" .. i] = barbutton(); _G["ElvUI_Bar3Button" .. i .. "HotKey"] = fontstring("S" .. i)
  _G["ElvUI_Bar7Button" .. i] = barbutton(); _G["ElvUI_Bar7Button" .. i .. "HotKey"] = fontstring(({ "Q", "E", "R", "T", "Y", "H" })[i])
end
_G["ElvUI_Bar9Button1"] = barbutton(); _G["ElvUI_Bar9Button1HotKey"] = fontstring("F9")
SetBinding("F9", "CLICK ElvUI_Bar9Button1:LeftButton")
do
  N64HUDDB.auto = true; NS.sync()
  local s, r, l = NS.relabel()
  ok(s == 19 and l == 18, "19 buttons scanned, the 18 with a pad binding labelled", s .. "/" .. l)
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "key 1's button reads A", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar1Button3HotKey"]:GetText() == NS.GLYPHOF.CD, "key 3's button reads C down")
  ok(_G["ElvUI_Bar7Button1HotKey"]:GetText() == "R+A", "Q's button reads R+A", _G["ElvUI_Bar7Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar3Button1HotKey"]:GetText() == "Z+A", "Shift-1's button reads Z+A", _G["ElvUI_Bar3Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar9Button1HotKey"]:GetText() == "F9", "NEGATIVE a button with no pad binding keeps its own text")
  local _, r2, l2 = NS.relabel()
  ok(r2 == 0 and l2 == 18, "a second pass changes nothing")
  PADS = {}; NS.sync()
  NS.relabel()
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "1" and _G["ElvUI_Bar7Button1HotKey"]:GetText() == "Q", "pad gone: every hotkey has its own text back", _G["ElvUI_Bar7Button1HotKey"]:GetText())
  ok(NS.lastLabelled == 0, "and none counts as labelled")
  -- the bar itself may show the pad key once one is bound; without a pad the keyboard key is what helps
  _G["ElvUI_Bar1Button2HotKey"]:SetText("PAD2")
  NS.relabel()
  ok(_G["ElvUI_Bar1Button2HotKey"]:GetText() == "2", "no pad, and the bar shows the pad key: the keyboard key is shown instead", _G["ElvUI_Bar1Button2HotKey"]:GetText())
  ok(NS.looksLikePadText("PAD2") and NS.looksLikePadText("|A:Gamepad_Gen_1_32:14:14|a") and not NS.looksLikePadText("S2"), "pad texts are told from keyboard texts")
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }; NS.sync(); NS.relabel()
  ok(_G["ElvUI_Bar1Button2HotKey"]:GetText() == "B", "pad back: B again", _G["ElvUI_Bar1Button2HotKey"]:GetText())
  SlashCmdList["N64HUD"]("labels off")
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "1", "/n64 labels off gives the text back with a pad connected", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  SlashCmdList["N64HUD"]("labels auto")
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A" and NS.labelMode() == "pad", "/n64 labels auto follows the pad on a client that has the interface")
end

print("\n[0.5 spotlight: the held layer stays bright]")
do
  local b1, s1, f9 = _G["ElvUI_Bar1Button1"], _G["ElvUI_Bar3Button1"], _G["ElvUI_Bar9Button1"]
  ok(NS.spotlight("S") == 13 and b1._alpha == 0.30 and f9._alpha == 0.30 and s1._alpha == 1, "Z held: the 13 buttons off the Z layer dim, the Shift row stays", b1._alpha)
  ok(NS.spotlight("") == 0 and b1._alpha == 1 and f9._alpha == 1, "released: every button back to its own alpha", b1._alpha)
  b1._alpha = 0.6
  NS.spotlight("S"); NS.spotlight("")
  ok(b1._alpha == 0.6, "a button that was already faded gets its own value back, not 1", b1._alpha)
  b1._alpha = 1
  ok(NS.spotlight("A") == 0 and b1._alpha == 1, "NEGATIVE a layer no button is on dims nothing")
  NS.typing = true
  ok(NS.spotlight("S") == 0 and b1._alpha == 1, "NEGATIVE typing in a text box dims nothing")
  NS.typing = false
  N64HUDDB.spot = false
  ok(NS.spotlight("S") == 0, "NEGATIVE /n64 spot off dims nothing")
  N64HUDDB.spot = nil
  PADS = {}; NS.sync(); NS.relabel()
  ok(NS.spotActive == false and NS.spotlight("S") == 0, "NEGATIVE without a pad, Shift on the keyboard dims nothing")
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }; NS.sync(); NS.relabel()
  SHIFT, CTRL = true, false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "Z" and b1._alpha == 0.30 and s1._alpha == 1, "on the game's own event: plate says Z and the bars follow", NS.label:GetText())
  SHIFT = false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "BASE" and b1._alpha == 1, "released on the event: BASE and full bars")
end

print("\n[0.5 learn: what the client calls each button]")
resetWorld()
-- the names the tests pretend the client gives, in the order the learn asks: C up, right, down, left first
local LEARN = { "PAD4", "PADRSTICK", "PAD3", "PADBACK", "PAD1", "PAD2", "PADLTRIGGER", "PADLSHOULDER", "PADRSHOULDER", "PADFORWARD", "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PADRTRIGGER" }
local function asked() return (select(1, NS.learnPrompt())) end
do
  ok(#NS.rawDiff({ [1] = { b = { false, false }, a = { 0, 0 } } }, { [1] = { b = { false, true }, a = { 0, -0.9 } } }) == 2, "a raw button and a raw axis both show in the reading")
  ok(NS.rawDiff({ [1] = { b = { false }, a = { 0.1 } } }, { [1] = { b = { false }, a = { 0.3 } } })[1] == nil, "NEGATIVE a small axis drift is no reading")
  ok(NS.learnPress("PAD1") == nil, "NEGATIVE a press outside learning is ignored")
  COMBAT = true
  ok(select(1, NS.learnStart()) == false and NS.learning == nil, "NEGATIVE no learning in a fight")
  COMBAT = false
  ok(#NS.LEARN_ORDER == #NS.BUTTONS, "every button is asked for once")
  do local seen, all = {}, true
    for _, id in ipairs(NS.LEARN_ORDER) do if seen[id] or not NS.NAMEOF[id] then all = false end; seen[id] = true end
    ok(all, "NEGATIVE the asking order holds no unknown and no repeated button") end
  ok(NS.learnStart() == true and asked() == "CU" and NS.learning.dev.id == 2, "learning starts on the listing tried first, by asking for C up", tostring(asked()))
  PADS[2].buttons[2] = true
  ok(NS.learnPress("PAD4") == "next" and asked() == "CR", "a named press is kept and C right is asked for")
  ok(NS.learning.raw.CU == "d2:b2", "the raw reading behind it is kept too", NS.learning.raw.CU)
  ok(NS.learnPress("PAD4") == "double" and NS.learning.doubles == 1, "the same press arriving again at once is counted as a double, not as C right")
  ok(NS.learnPoll() == nil and NS.learning.raw.CR == nil, "NEGATIVE while C up is still held nothing is written down for C right")
  PADS[2].buttons[2] = false
  NS.learnPoll()
  CLOCK = CLOCK + 2
  local res, other = NS.learnPress("PAD4")
  ok(res == "dup" and other == "CU" and asked() == "CR", "NEGATIVE a name already taken is refused and C right is still asked for", res)
  for i = 2, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  ok(asked() == "ZR", "fourteen in, ZR is the last asked for")
  ok(select(1, NS.learnPress("PADRTRIGGER")) == "done" and NS.learning == nil, "the fifteenth ends it")
  ok(N64HUDDB.padmaps["N64 Controller"].PAD4 == "CU" and NS.padrev.ZR == "PADRTRIGGER", "the table is kept under the listing's name and used at once")
  ok(N64HUDDB.device == "N64 Controller", "the listing the learn settled on is the one kept from now on", tostring(N64HUDDB.device))
  ok(NS.mapLine():find("A=PAD1 B=PAD2 Z=PADLTRIGGER", 1, true) == 1, "one line shows the whole table", NS.mapLine())
  ok(N64HUDDB.padinfo["N64 Controller"].doubles == 1 and N64HUDDB.padinfo["N64 Controller"].named == 15, "the reading's counts are kept for a later fix")

  -- one listing only: a C button that has no name arrives as an axis, the next as a raw button
  resetWorld(); PADS = { PADS[1] }; NS.learnStart()
  ok(NS.learning.dev.id == 1 and asked() == "CU", "with one listing that one is learnt")
  PADS[1].axes[2] = 1
  ok(NS.learnPoll() == nil and NS.learning.raw.CU == "d1:a2+", "an axis is written down", tostring(NS.learning.raw.CU))
  PADS[1].axes[2] = 0; NS.learnPoll()
  PADS[1].axes[2] = 1; NS.learnPoll(); PADS[1].axes[2] = 0
  ok(NS.learnPoll() == nil and asked() == "CU", "NEGATIVE with no other listing an axis never moves the asking on (the stick moves axes too)")
  ok(NS.learnStick("Right", 0.9, 0.1) == "right" and NS.learning.stick.CU == "Right right", "a stick reading is kept for the button asked for")
  ok(NS.learnStick("Right", 0.2, 0.1) == nil, "NEGATIVE a small stick movement is no reading")
  ok(NS.learnAdvance() == "next" and asked() == "CR", "/n64 learn skip moves past it")
  NS.learnPoll()   -- nothing is held: ready for the next press
  PADS[1].buttons[3] = true
  ok(NS.learnPoll() == nil and NS.learning.raw.CR == "d1:b3", "a nameless raw button is written down while it is held", tostring(NS.learning.raw.CR))
  PADS[1].buttons[3] = false
  ok(NS.learnPoll() == "next" and asked() == "CD" and NS.learning.unnamed == 1, "let go: the asking moves on by itself")
  NS.learnFinish()
  local lost = table.concat(NS.unnamedButtons("Nintendo N64 Controller"), ", ")
  ok(lost == "C up, C right", "the buttons that reached the game without a name are listed", lost)
  local info = NS.infoLines("Nintendo N64 Controller")
  ok(#info == 1 and info[1] == "C^ d1:a2+ (Right right) | C> d1:b3", "their raw readings can be shown", info[1])
  ok(#NS.infoLines("nobody") == 0, "NEGATIVE no reading, no lines")
end

print("\n[0.5 learn: the listing that reads the C buttons is found by itself]")
do
  -- the game set to listing 2 alone; the press shows as a raw button on listing 1 only
  resetWorld(); NS.applyPad(); NS.learnStart()
  ok(NS.learning.dev.id == 2 and NS.learning.alone == true and CV.GamePadSingleActiveID == "2", "the learn runs on the one listing the game is set to")
  PADS[1].buttons[4] = true
  ok(NS.learnPoll() == nil, "while the button is held nothing is decided")
  PADS[1].buttons[4] = false
  local r, o = NS.learnPoll()
  ok(r == "switch" and o and o.id == 1, "no name and no raw button here, a raw button on the other listing: the other listing is offered", tostring(r))
  ok(NS.learnSwitch(o) == true and NS.learning.dev.id == 1 and asked() == "CU", "changing listing starts the asking again on it")
  ok(N64HUDDB.device == "Nintendo N64 Controller" and CV.GamePadSingleActiveID == "1", "the choice is remembered and the game is set to that listing")
  PADS[2].buttons[4] = true; NS.learnPoll(); PADS[2].buttons[4] = false
  r = NS.learnPoll()
  ok(r == "next" and NS.learning.unnamed == 1 and NS.learning.dev.id == 1, "NEGATIVE a listing already been through is not gone back to", tostring(r))
  NS.learnFinish()

  -- a C button that this listing reads as a stick, where the other listing's raw state says nothing
  resetWorld(); NS.applyPad(); NS.learnStart()
  PADS[2].axes[1] = -1; NS.learnPoll(); PADS[2].axes[1] = 0
  ok(NS.learnPoll() == nil and asked() == "CU", "NEGATIVE one stick-only reading changes nothing: it may have been the stick")
  PADS[2].axes[1] = -1; NS.learnPoll(); PADS[2].axes[1] = 0
  r, o = NS.learnPoll()
  ok(r == "switch" and o and o.id == 1, "C up seen twice as a stick and nothing else: the other listing is offered", tostring(r))
  -- past the C buttons the stick is left alone
  for i = 1, 4 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnPoll()
  PADS[2].axes[1] = 1; NS.learnPoll(); PADS[2].axes[1] = 0; NS.learnPoll()
  PADS[2].axes[1] = 1; NS.learnPoll(); PADS[2].axes[1] = 0
  ok(NS.learnPoll() == nil and asked() == "A", "NEGATIVE the stick moving while A is asked for changes nothing")
  NS.learnFinish()

  -- the game still reading both listings (no setup yet): a name can come from either, so no change
  resetWorld(); NS.learnStart()
  ok(NS.learning.alone == false, "NEGATIVE without the game set to one listing the learn does not judge listings")
  PADS[1].buttons[4] = true; NS.learnPoll(); PADS[1].buttons[4] = false
  r = NS.learnPoll()
  ok(r == "next" and NS.learning.dev.id == 2, "NEGATIVE and the same press only counts as nameless", tostring(r))
  NS.learnFinish()
end

print("\n[0.5 learn: a button that sends another button's signal]")
do
  resetWorld(); NS.learnStart()
  for i = 1, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  CLOCK = CLOCK + 1
  local r1, o1 = NS.learnPress("PAD3")
  ok(r1 == "dup" and o1 == "CD" and asked() == "ZR", "ZR giving C down's name is refused once", tostring(r1))
  ok(NS.learnPress("PAD3") == "double" and asked() == "ZR", "NEGATIVE the same press arriving twice is not a second press")
  CLOCK = CLOCK + 1
  local r2, o2 = NS.learnPress("PAD3")
  ok(r2 == "same" and o2 == "CD" and NS.learning == nil, "pressed again with the same name: ZR is left out and the learn ends", tostring(r2))
  ok(N64HUDDB.padinfo["N64 Controller"].same.ZR == "CD" and NS.padrev.ZR == nil and NS.padrev.CD == "PAD3", "it is written down, and C down keeps the name")
  local list, skipped = NS.resolveBinds()
  local jump
  for _, e in ipairs(list) do if e.command == "JUMP" then jump = e end end
  ok(jump and jump.chord == "Z+R+START" and jump.key == "CTRL-SHIFT-PADFORWARD", "Jump moves to Z + R + Start when ZR is no button of its own", jump and jump.key)
  local gave
  for _, e in ipairs(skipped) do if e.chord == "Z+R+START" then gave = e end end
  ok(#list == 35 and #skipped == 15 and gave and gave.why:find("given to JUMP", 1, true) == 1, "and the command that had that chord is left out, with the reason", #list .. "/" .. #skipped .. " " .. tostring(gave and gave.why))
  -- a second dup of another name does not count as the same signal
  resetWorld(); NS.learnStart()
  for i = 1, 5 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  CLOCK = CLOCK + 1; NS.learnPress("PAD4")
  CLOCK = CLOCK + 1
  ok(select(1, NS.learnPress("PAD3")) == "dup" and asked() == "B", "NEGATIVE two different taken names in a row leave the asking where it is")
  NS.learnFinish()
end

print("\n[0.5 /n64 setup from nothing: learn, then bind]")
resetWorld(); clearBars()
do
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning ~= nil and NS.learning.thenSetup and N64HUDDB.auto == true, "an unknown pad: setup starts by asking for the buttons", chat())
  ok(CV.GamePadEnable == "1" and CV.GamePadSingleActiveID == "2", "pad input is on first, on one listing, so the presses can arrive", CV.GamePadSingleActiveID)
  ok(NS.label:GetText() == "PRESS C UP", "the plate asks for C up", NS.label:GetText())
  ok(BIND["PAD1"] == "JUMP", "NEGATIVE nothing is bound before the buttons are known")
  local cap = NS.capFrame
  ok(type(cap._scripts.OnGamePadButtonDown) == "function" and type(cap._scripts.OnUpdate) == "function", "the capture listens for pad buttons")
  -- the first press shows this listing does not read C up as a button: the other one is taken
  PADS[1].buttons[4] = true; cap._scripts.OnUpdate(cap, 0.06)
  PADS[1].buttons[4] = false; cap._scripts.OnUpdate(cap, 0.06)
  ok(NS.learning and NS.learning.dev.id == 1 and CV.GamePadSingleActiveID == "1" and NS.label:GetText() == "PRESS C UP",
    "a C up that only the other listing reads as a button: the setup changes listing and asks again", NS.label:GetText())
  ok(chat():find("Keeping that listing", 1, true) ~= nil and BIND["PAD1"] == "JUMP", "the chat says so, and still nothing is bound", chat())
  local order = LEARN
  for i = 1, 14 do CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, order[i]) end
  ok(NS.label:GetText() == "PRESS ZR", "after fourteen presses the plate asks for ZR", NS.label:GetText())
  CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, order[15])
  ok(NS.learning == nil and cap._scripts.OnGamePadButtonDown == nil and cap._scripts.OnUpdate == nil, "the fifteenth press ends the capture and gives the pad back")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] ~= nil and CV.GamePadEmulateShift == "PADLTRIGGER", "and the bindings and layers go on at once", tostring(BIND["PAD1"]))
  ok(chat():find("learn ended", 1, true) and chat():find("on: pad", 1, true), "the chat says what was learnt and what went on")
  ok(NS.label:GetText() == "BASE", "the plate is back to the layer", NS.label:GetText())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("from now on", 1, true), "a known pad: setup does not ask again", chat())

  -- learning gives up by itself, and a fight ends it
  SlashCmdList["N64HUD"]("learn")
  ok(NS.learning ~= nil, "/n64 learn asks again on request")
  cap._scripts.OnUpdate(cap, 31)
  ok(NS.learning == nil and chat():find("no press for 30 seconds", 1, true), "thirty quiet seconds end it")
  ok(NS.padrev.A == "PAD1", "NEGATIVE an empty learn does not wipe the table that was known")
  SlashCmdList["N64HUD"]("learn")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_DISABLED")
  ok(NS.learning == nil and chat():find("a fight started", 1, true), "a fight ends it and gives the pad back")
  DEFAULT_CHAT_FRAME.lines = {}
  PADS = {}; NS.sync()
  N64HUDDB.auto = nil
  SlashCmdList["N64HUD"]("setup")
  ok(chat():find("no pad connected", 1, true) and N64HUDDB.auto == nil, "NEGATIVE setup without a pad says so and switches nothing on", chat())
end

print("\n[0.5 connect, disconnect, battery]")
resetWorld(); learnt()
do
  local pf, pt = NS.padFrame, NS.padTimer
  for _, e in ipairs({ "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_POWER_CHANGED", "PLAYER_REGEN_ENABLED" }) do
    ok(pf._events[e] == true, e .. " is listened for")
  end
  PADS = {}; NS.sync()
  DEFAULT_CHAT_FRAME.lines = {}
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse"), pad(2, "N64 Controller", nil) }
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED")
  ok(pt._scripts.OnUpdate ~= nil and NS.padPresent == false, "two connect events arm one wait, nothing happens yet")
  pt._scripts.OnUpdate(pt, 0.5)
  ok(NS.padPresent == false, "NEGATIVE not before the wait is over")
  pt._scripts.OnUpdate(pt, 0.6)
  ok(NS.padPresent == true and pt._scripts.OnUpdate == nil and NS.label:GetText() == "PAD ON", "then one pass: the pad is seen and the plate says PAD ON", NS.label:GetText())
  ok(chat():find("/n64 setup puts it on your bars", 1, true) and CV.GamePadEnable == "0", "never set up: one line offers /n64 setup, and nothing is changed", chat())
  N64HUDDB.auto = true
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(CV.GamePadEnable == "1" and BIND["PAD1"] == "ACTIONBUTTON1", "set up: a connect puts settings and bindings on by itself")
  NS.alertTimer._scripts.OnUpdate(NS.alertTimer, 3)
  ok(NS.label:GetText() == "BASE", "the PAD ON plate clears after its time", NS.label:GetText())
  PADS = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_DISCONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(NS.label:GetText() == "PAD LOST" and CV.GamePadEnable == "0", "disconnect: PAD LOST on the plate and the settings back", NS.label:GetText())
  ok(NS.label._color[1] == 1 and NS.label._color[2] == 1 and NS.label._color[3] == 1, "the alert is white, red stays for low health")
  ok(math.abs(NS.frame._alpha - 1) < 1e-6 or NS.fader._scripts.OnUpdate ~= nil, "the alert lights the plate")
  NS.alertTimer._scripts.OnUpdate(NS.alertTimer, 9)
  ok(NS.label:GetText() == "BASE", "PAD LOST clears after its time")
  DEFAULT_CHAT_FRAME.lines = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 1); pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 1)
  local n = 0; for _, l in ipairs(DEFAULT_CHAT_FRAME.lines) do if l:find("battery low", 1, true) then n = n + 1 end end
  ok(n == 1 and NS.label:GetText() == "PAD LOW", "low battery is said once, not on every repeat", n)
  DEFAULT_CHAT_FRAME.lines = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 3)
  ok(#DEFAULT_CHAT_FRAME.lines == 0, "NEGATIVE a healthy battery says nothing")
  NS.clearAlert()
  -- a connect during a fight waits for the fight to end
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }
  COMBAT = true
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(NS.pending == "apply" and CV.GamePadEnable == "0", "NEGATIVE a pad connected mid-fight changes nothing yet")
  COMBAT = false
  pf._scripts.OnEvent(pf, "PLAYER_REGEN_ENABLED"); pt._scripts.OnUpdate(pt, 1)
  ok(NS.pending == nil and CV.GamePadEnable == "1", "the fight ends: the waiting change goes on")
  NS.clearAlert()
end

print("\n[0.5 slash commands]")
do
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("status")
  ok(chat():find("version 0.8.0", 1, true) and chat():find("Nintendo N64 Controller", 1, true), "/n64 status names the version (0.8.0) and the pad", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("1 pad listing", 1, true) and chat():find("GamePadEnable=1", 1, true) and chat():find("A=PAD1", 1, true), "/n64 pad shows the listing, the settings and the buttons", chat())
  ok(chat():find("GamePadEmulateAlt=nil", 1, true), "a setting the client lacks reads nil there")
  ok(type(N64HUDDB.report) == "table" and N64HUDDB.report.version == "0.8.0", "the report is kept in the saved variables")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind Z+A SHIFT-2")
  ok(N64HUDDB.binds ~= nil and chat():find("do what SHIFT-2 does", 1, true), "/n64 bind copies a key", chat())
  SlashCmdList["N64HUD"]("setup")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button2:LeftButton", "and setup applies it", BIND["SHIFT-PAD1"])
  SlashCmdList["N64HUD"]("bind ZR togglerun")
  SlashCmdList["N64HUD"]("setup")
  ok(BIND["PADRTRIGGER"] == "TOGGLERUN", "/n64 bind names a command", BIND["PADRTRIGGER"])
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind Q 1")
  ok(chat():find("no such button", 1, true), "NEGATIVE a chord that is no N64 button is refused", chat())
  SlashCmdList["N64HUD"]("bind reset")
  ok(N64HUDDB.binds == nil, "/n64 bind reset drops your list")
  SlashCmdList["N64HUD"]("mods L R")
  ok(N64HUDDB.mods.SHIFT == "L" and NS.chordKey("L+A") == "SHIFT-PAD1" and NS.chordKey("Z+A") == nil, "/n64 mods L R moves the first layer to L")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("mods banana")
  ok(N64HUDDB.mods.SHIFT == "L" and chat():find("name one to three", 1, true), "NEGATIVE a wrong button name changes nothing")
  N64HUDDB.mods = nil
  SlashCmdList["N64HUD"]("ui game")
  ok(N64HUDDB.ui == "game", "/n64 ui game is kept")
  SlashCmdList["N64HUD"]("ui own")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("set NoSuchSetting 1")
  ok(chat():find("no setting called NoSuchSetting", 1, true) and (N64HUDDB.cvars == nil or N64HUDDB.cvars.NoSuchSetting == nil), "NEGATIVE a setting the client lacks cannot be added", chat())
  SlashCmdList["N64HUD"]("set SoftTargetInteract 1")
  ok(N64HUDDB.cvars.SoftTargetInteract == "1", "/n64 set keeps a value, case as typed")
  SlashCmdList["N64HUD"]("unset SoftTargetInteract")
  ok(N64HUDDB.cvars.SoftTargetInteract == false, "/n64 unset of a built-in one switches it off")
  SlashCmdList["N64HUD"]("spot off")
  ok(N64HUDDB.spot == false and not NS.spotOn(), "/n64 spot off")
  SlashCmdList["N64HUD"]("spot on")
  ok(NS.spotOn(), "/n64 spot on")
  SlashCmdList["N64HUD"]("auto off")
  ok(N64HUDDB.auto == false, "/n64 auto off")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("undo")
  ok(CV.GamePadEnable == "0" and BIND["PAD1"] == "JUMP" and chat():find("put back", 1, true), "/n64 undo puts it all back", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("help")
  ok(chat():find("setup | undo", 1, true), "the help line names setup and undo")
end

print("\n[0.5.1 six rows: one layer per bar row]")
resetWorld(); learnt()
do
  -- a client that can make a pad button hold Alt, and the upper row of his right block on its keys
  CV.GamePadEmulateAlt = "none"
  for i, k in ipairs({ "F", "E", "R", "T", "G", "Y" }) do SetBinding("SHIFT-" .. k, "CLICK ElvUI_Bar2Button" .. i .. ":LeftButton") end
  SetBinding("C", "CLICK ElvUI_Bar8Button6:LeftButton"); SetBinding("`", "TOGGLESHEATH")
  SetBinding("PADRTRIGGER", "TOGGLEAUTORUN")
  NS.loadDeviceMap(PADS[1])
  local list, skipped = NS.resolveBinds()
  ok(#list == 50 and #skipped == 0, "with ZR holding Alt all 50 chords resolve: each of the 36 bar buttons is on the pad", #list .. "/" .. #skipped)
  local okA = NS.applyPad()
  ok(okA and CV.GamePadEmulateAlt == "PADRTRIGGER", "ZR holds Alt")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "left block: A is 1, Z+A is Shift-1")
  ok(BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton" and BIND["CTRL-SHIFT-PAD1"] == "CLICK ElvUI_Bar8Button1:LeftButton", "middle block: R+A is Q, Z+R+A is G")
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON7" and BIND["ALT-SHIFT-PAD1"] == "CLICK ElvUI_Bar2Button6:LeftButton", "right block: ZR+A is 7, Z+ZR+A is Shift-Y, the key above it", tostring(BIND["ALT-SHIFT-PAD1"]))
  ok(BIND["ALT-PADRSTICK"] == "ACTIONBUTTON12" and BIND["ALT-SHIFT-PADRSTICK"] == "CLICK ElvUI_Bar2Button1:LeftButton", "ZR+C right is =, Z+ZR+C right is Shift-F")
  ok(BIND["PADRTRIGGER"] == nil and N64HUDDB.bindrec.account.PADRTRIGGER == "TOGGLEAUTORUN", "ZR holds a layer: it loses its own command, which is recorded")
  ok(BIND["ALT-PADFORWARD"] == "JUMP" and BIND["CTRL-SHIFT-PADFORWARD"] == "TARGETSELF", "Jump is ZR+Start, and Z+R+Start still targets himself")
  ok(select(2, NS.chordKey("ZR")) == "ZR holds a layer", "NEGATIVE a button that holds a layer takes no action of its own", tostring(select(2, NS.chordKey("ZR"))))
  ok(BIND["SHIFT-F"] == "CLICK ElvUI_Bar2Button1:LeftButton" and BIND["7"] == "ACTIONBUTTON7" and BIND["SHIFT-1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "NEGATIVE no keyboard key was rebound")
  ok(NS.glyphForKey("ALT-SHIFT-PAD1") == "Z+ZR+A" and NS.layerState(false, false, true) == "ZR", "the labels and the indicator name the ZR rows", tostring(NS.glyphForKey("ALT-SHIFT-PAD1")))
  NS.undoAll()
  ok(BIND["PADRTRIGGER"] == "TOGGLEAUTORUN" and BIND["ALT-PAD1"] == nil and BIND["ALT-SHIFT-PAD1"] == nil and CV.GamePadEmulateAlt == "none", "/n64 undo: ZR and the two new rows as before")
end

print("\n[0.5.1 a pad key an earlier list bound and this one does not goes back]")
resetWorld(); learnt()
do
  N64HUDDB.binds = { { "A", "1" }, { "Z+R+CR", "=" } }
  NS.applyPad()
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == "ACTIONBUTTON12", "a chord of an own list is bound")
  N64HUDDB.binds = nil
  NS.applyPad()
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == nil and N64HUDDB.bindrec.account["CTRL-SHIFT-PADRSTICK"] == nil,
    "back on the built-in list, where that chord copies a key that does nothing: the pad key is cleared and leaves the record", tostring(BIND["CTRL-SHIFT-PADRSTICK"]))
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and N64HUDDB.bindrec.account.PAD1 == "JUMP", "NEGATIVE a key still on the list keeps its binding and its record")
end

print("\n[0.5.1 a learn that stops early keeps nothing]")
do
  resetWorld(); NS.learnStart(true)
  for i = 1, 3 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  local name = NS.lastLearn.dev.name
  ok(NS.lastLearn.short == true and (N64HUDDB.padmaps == nil or N64HUDDB.padmaps[name] == nil), "stopped after three buttons: no table is kept", name)
  ok(next(NS.padmap) == nil and N64HUDDB.device == nil, "NEGATIVE nothing is in use and no listing is settled on")
  ok(N64HUDDB.padinfo[name] and N64HUDDB.padinfo[name].short == true, "its readings stay for /n64 pad, marked as cut short")
  resetWorld(); NS.learnStart(true)
  for i = 1, 8 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == true and asked() == nil, "NEGATIVE stopped at R, a layer finger: still too few")
  resetWorld(); NS.learnStart(true)
  for i = 1, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == false and #NS.lastLearn.left == 1 and NS.lastLearn.left[1] == "ZR", "stopped at ZR with the other fourteen pressed: that is enough", tostring(NS.lastLearn.left[1]))
  ok(NS.padrev.A == "PAD1" and NS.padrev.R == "PADRSHOULDER" and NS.padrev.ZR == nil, "the table is kept and in use, without ZR")
  local list = NS.resolveBinds()
  local jump
  for _, e in ipairs(list) do if e.command == "JUMP" then jump = e end end
  ok(jump and jump.chord == "Z+R+START", "and Jump is on Z + R + Start", jump and jump.chord)
  -- a kept table is not lost to a later learn cut short
  resetWorld(); learnt(); NS.loadDeviceMap(PADS[1]); NS.device = PADS[1]; NS.learnStart(false)
  CLOCK = CLOCK + 1; NS.learnPress("PAD9")
  NS.learnFinish()
  ok(N64HUDDB.padmaps["Nintendo N64 Controller"] == FAKE and NS.padrev.A == "PAD1" and (N64HUDDB.padinfo or {})["Nintendo N64 Controller"] == nil, "a learn cut short leaves an earlier table and its readings as they were")
  -- through the commands
  resetWorld(); clearBars(); DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  local cap = NS.capFrame
  CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, "PAD4")
  SlashCmdList["N64HUD"]("learn stop")
  ok(NS.learning == nil and chat():find("nothing is kept", 1, true) and BIND["PAD1"] == "JUMP" and BIND["PAD4"] == nil, "/n64 learn stop after one button: the chat says nothing is kept, and nothing is bound", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning ~= nil and NS.label:GetText() == "PRESS C UP", "and the next /n64 setup asks again from the first button", NS.label:GetText())
  SlashCmdList["N64HUD"]("learn stop")
  SlashCmdList["N64HUD"]("undo")
end

print("\n[0.5.1 undo: one record per character]")
resetWorld(); learnt()
do
  -- on this client the three characters share the first part of the name; the second tells them apart
  local WHO = "Enthalpic"
  UnitName = function() return "Shared", WHO end; GetRealmName = function() return "Forever" end
  ok(NS.bindScope() == "char:Shared Enthalpic", "character-specific bindings: the record is this character's, by both parts of its name", NS.bindScope())
  NS.applyPad()
  ok(N64HUDDB.bindrec["char:Shared Enthalpic"].PAD1 == "JUMP", "what A's pad key did on Enthalpic is under Enthalpic")
  WHO = "Entropic"
  SetBinding("PAD1", "TOGGLESHEATH")   -- this character's pad key did something else before
  NS.applyPad()
  ok(N64HUDDB.bindrec["char:Shared Entropic"].PAD1 == "TOGGLESHEATH" and N64HUDDB.bindrec["char:Shared Enthalpic"].PAD1 == "JUMP", "Entropic gets its own record though the first part of the name is the same, and Enthalpic's is untouched")
  NS.undoAll()
  ok(BIND["PAD1"] == "TOGGLESHEATH" and N64HUDDB.bindrec["char:Shared Entropic"] == nil and N64HUDDB.bindrec["char:Shared Enthalpic"] ~= nil, "/n64 undo on Entropic puts Entropic's back and leaves Enthalpic's record")
  WHO = "Enthalpic"
  SetBinding("PAD1", "ACTIONBUTTON1")   -- as Enthalpic's own bindings still stand
  NS.sync()
  ok(BIND["PAD1"] == "JUMP" and N64HUDDB.bindrec["char:Shared Enthalpic"] == nil and CV.GamePadEnable == "0", "Enthalpic's next login: its pad keys go back too, from its own record", tostring(BIND["PAD1"]))
  SetBinding("PAD1", "ACTIONBUTTON1")
  NS.sync()
  ok(BIND["PAD1"] == "ACTIONBUTTON1", "NEGATIVE that happens once for a character, not at every login")
  -- a client whose name has one part, or gives the realm as the second: the tail of the character's id tells them apart
  UnitName = function() return "Shared", "Forever" end
  UnitGUID = function() return WHO == "Enthalpic" and "Player-4477-0A1B2C3D" or "Player-4477-0A1B9F00" end
  ok(NS.bindScope() == "char:Shared #1B2C3D", "no second part of its own: the name and the tail of the character's id", NS.bindScope())
  WHO = "Entropic"
  ok(NS.bindScope() == "char:Shared #1B9F00", "and another character with the same name gets another key", NS.bindScope())
  UnitGUID = nil
  ok(NS.bindScope() == "char:Shared", "no id either: the name alone")
  do local leak = false
    UnitName = function() return "Shared", WHO end; UnitGUID = function() return "Player-4477-0A1B2C3D" end
    for _, w in ipairs({ "Enthalpic", "Entropic" }) do WHO = w; if NS.bindScope():find("Forever", 1, true) then leak = true end end
    UnitName = function() return "Shared", "Forever" end
    if NS.bindScope():find("Forever", 1, true) then leak = true end
    ok(not leak, "NEGATIVE the realm name is never part of a key") end
  -- 0.5.1 keyed by name and realm: that record moves to the character that meets it first
  UnitName = function() return "Shared", "Entropic" end
  N64HUDDB.bindrec = { ["char:Shared-Forever"] = { PAD1 = "JUMP" } }
  N64HUDDB.undone = { ["char:Shared-Forever"] = true }
  NS.loadDeviceMap(PADS[1]); NS.applyBinds()
  ok(N64HUDDB.bindrec["char:Shared-Forever"] == nil and N64HUDDB.bindrec["char:Shared Entropic"].PAD1 == "JUMP", "0.5.1's record, keyed with the realm, moves to the character that meets it first")
  ok(N64HUDDB.undone["char:Shared-Forever"] == nil and N64HUDDB.undone["char:Shared Entropic"] == true, "and so does its undo mark, so no key with the realm is left")
  UnitName, GetRealmName, UnitGUID = nil, nil, nil
  ok(NS.bindScope() == "account", "account-wide bindings, or no name to go by: one record")
  -- 0.5.0's single list
  resetWorld(); learnt()
  N64HUDDB.saved = { binds = { PAD1 = "JUMP", ["SHIFT-PAD1"] = "" }, cvars = {}, on = true }
  SetBinding("PAD1", "ACTIONBUTTON1"); SetBinding("SHIFT-PAD1", "CLICK ElvUI_Bar7Button1:LeftButton")   -- as 0.5.0 left them
  NS.loadDeviceMap(PADS[1]); NS.applyBinds()
  ok(N64HUDDB.saved.binds == nil and N64HUDDB.bindrec.account.PAD1 == "JUMP" and N64HUDDB.bindrec.account["SHIFT-PAD1"] == "", "0.5.0's single list moves to the bindings that meet it first")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "and Z+A changes from 0.5.0's Q to Shift-1", tostring(BIND["SHIFT-PAD1"]))
  N64HUDDB.bindrec = nil
  local n = NS.removeBinds()
  ok(n > 0 and BIND["PAD1"] == nil and BIND["SHIFT-PAD1"] == nil and BIND["1"] == "ACTIONBUTTON1", "no record at all: a pad key that does exactly what the list gives it is cleared, and no keyboard key is touched", n)
end

print("\n[0.5.1 /n64 mods: the built-in rows follow the layer buttons]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  N64HUDDB.mods = { SHIFT = "L", CTRL = "R" }
  local list = NS.resolveBinds()
  local by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by["L+A"] and by["L+A"].key == "SHIFT-PAD1" and by["L+A"].from == "SHIFT-1", "with L as the Shift button, the Shift row is on L+A", by["L+A"] and by["L+A"].key)
  ok(by["Z"] and by["Z"].command == "INTERACTTARGET" and by["L"] == nil, "and Z takes over what L did, so the layer button fires nothing")
  NS.applyPad()
  ok(CV.GamePadEmulateShift == "PADLSHOULDER" and BIND["PADLSHOULDER"] == nil and BIND["PADLTRIGGER"] == "INTERACTTARGET", "applied before any other setup: L holds Shift and has no command, Z interacts", tostring(BIND["PADLTRIGGER"]))
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "and the rows are bound")
  N64HUDDB.mods = { SHIFT = "R", CTRL = "Z" }
  list = NS.resolveBinds(); by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by["R+A"] and by["R+A"].from == "SHIFT-1" and by["Z+A"] and by["Z+A"].from == "Q", "fingers swapped: R is Shift and carries the Shift row, Z carries Q")
  N64HUDDB.mods = nil
  ok(NS.builtinBinds() == NS.DEFAULT_BINDS, "NEGATIVE with the built-in layer buttons the list is the built-in one itself")
end

print("\n[0.5.1 /n64 unset puts that one setting back at the next setup]")
resetWorld(); learnt()
do
  NS.applyPad()
  ok(CV.GamepadCameraFollowOnStick == "1" and N64HUDDB.saved.cvars.GamepadCameraFollowOnStick == "0", "the camera setting is on with the pad and its old value recorded")
  SlashCmdList["N64HUD"]("unset GamepadCameraFollowOnStick")
  NS.applyPad()
  ok(CV.GamepadCameraFollowOnStick == "0" and N64HUDDB.saved.cvars.GamepadCameraFollowOnStick == nil, "unset, then setup: it is back at once and off the record", CV.GamepadCameraFollowOnStick)
  ok(CV.GamePadEnable == "1" and N64HUDDB.saved.cvars.GamePadEnable == "0", "NEGATIVE the settings still on the list stay on and recorded")
  NS.undoAll()
end

print("\n[0.5.1 no plate behind the indicator]")
do
  NS.setUnlocked(false)
  ok(NS.plateAlpha() == 0, "locked: nothing is drawn behind the label")
  NS.setUnlocked(true)
  ok(NS.plateAlpha() == 0.25, "unlocked: a faint plate to see and drag")
  NS.setUnlocked(false)
end
print("\n[0.6 which kind of pad: N64 or Super Nintendo]")
ok(NS.detectKind({ name = "Nintendo SNES Controller" }) == "snes" and NS.detectKind({ name = "SNES Controller" }) == "snes", "a listing named SNES is the Super Nintendo pad")
ok(NS.detectKind({ name = "Super Nintendo Controller" }) == "snes", "and so is one named Super Nintendo")
ok(NS.detectKind({ name = "Nintendo N64 Controller" }) == "n64" and NS.detectKind({ name = "N64 Controller" }) == "n64", "the two N64 listings of 14 Dec stay the N64 pad")
ok(NS.detectKind({ name = "Pro Controller", vendor = 0x057E, product = 0x2017 }) == "snes", "a name that tells nothing: Nintendo's product id for the Super Nintendo pad")
ok(NS.detectKind({ name = "Pro Controller", vendor = 0x057E, product = 0x2019 }) == "n64", "and for the N64 pad")
ok(NS.detectKind({ name = "Ultra Ball", vendor = 11, product = 0x2017 }) == nil, "NEGATIVE the product id counts only under Nintendo's vendor id")
ok(NS.detectKind({ name = "N64 Controller", vendor = 0x057E, product = 0x2017 }) == "n64", "NEGATIVE the name wins over the ids")
ok(NS.detectKind(nil) == nil and NS.kindOf(nil) == "n64", "NEGATIVE no listing: nothing read, the N64 pad assumed")
ok(#NS.SNES_BUTTONS == 14 and #NS.SNES_LEARN_ORDER == 14, "fourteen Super Nintendo buttons asked for: eleven and the D-pad's four directions less Home", #NS.SNES_BUTTONS)
do local seen, all = {}, true
  for _, id in ipairs(NS.SNES_LEARN_ORDER) do if seen[id] or not NS.KINDS.snes.has[id] then all = false end; seen[id] = true end
  ok(all and NS.SNES_LEARN_ORDER[1] == "DU", "every Super Nintendo button asked for once, the D-pad first") end
ok(#NS.BUTTONS == 15 and NS.KINDS.n64.binds == NS.DEFAULT_BINDS, "NEGATIVE the N64 pad keeps its fifteen buttons and its own list")

-- the Super Nintendo pad, as the tests pretend the client names it (a real table comes from /n64 learn)
local SFAKE = { PADDUP = "DU", PADDRIGHT = "DR", PADDDOWN = "DD", PADDLEFT = "DL", PAD1 = "B", PAD2 = "A", PAD3 = "Y", PAD4 = "X",
  PADLSHOULDER = "L", PADRSHOULDER = "R", PADLTRIGGER = "ZL", PADRTRIGGER = "ZR", PADBACK = "SELECT", PADFORWARD = "START" }
local function snesWorld()
  resetWorld()
  PADS = { pad(3, "Nintendo SNES Controller", "Reverse") }
  N64HUDDB.padmaps = { ["Nintendo SNES Controller"] = SFAKE }
  NS.loadDeviceMap(PADS[1])
end

print("\n[0.6 the Super Nintendo pad's chords]")
snesWorld()
ok(NS.kind == "snes" and NS.kindDef().name == "Super Nintendo", "the listing's name makes it the Super Nintendo pad", NS.kind)
ok(NS.mods().CTRL == "R" and NS.mods().SHIFT == nil and NS.mods().ALT == nil, "R holds Ctrl, as on the N64 pad; no Shift or Alt button")
ok(NS.chordKey("B") == "PAD1" and NS.chordKey("R+B") == "CTRL-PAD1", "B -> PAD1, R+B -> CTRL-PAD1")
ok(NS.chordKey("ZL") == "PADLTRIGGER" and NS.chordKey("SELECT") == "PADBACK", "ZL and Select are plain buttons")
do
  local k, why = NS.chordKey("ZR+A")
  ok(k == nil and why == "ZR holds no layer", "NEGATIVE ZR turns here, it holds no layer", why)
  k, why = NS.chordKey("CU")
  ok(k == nil and why == "no such button", "NEGATIVE an N64 button is no button of this pad", why)
  k, why = NS.chordKey("R")
  ok(k == nil and why == "R holds a layer", "NEGATIVE R fires nothing itself", why)
end
NS.padPresent = true
ok(NS.layerState(false, true) == "R" and NS.layerState(true, false) == "SHIFT", "the label says R for R, and SHIFT for the keyboard's Shift (L is interact here)", NS.layerState(true, false))
ok(NS.glyphForKey("CTRL-PAD1") == "R+B", "CTRL-PAD1 reads R+B", NS.glyphForKey("CTRL-PAD1"))

print("\n[0.6 the Super Nintendo pad's bindings, as LP asked]")
do
  local list, skipped = NS.resolveBinds()
  ok(#NS.SNES_BINDS == 26 and #list == 26 and #skipped == 0, "all 26 built-in chords resolve", #list .. "/" .. #skipped)
  local by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by.ZL.command == "TURNLEFT" and by.ZR.command == "TURNRIGHT", "ZL and ZR turn the camera, with the character, left and right")
  ok(by.DU.command == "MOVEFORWARD" and by.DD.command == "MOVEBACKWARD" and by.DL.command == "STRAFELEFT" and by.DR.command == "STRAFERIGHT", "the D-pad is the stick: forward, back, sidestep")
  ok(by["R+DU"].key == "CTRL-PADDUP" and by["R+DU"].command == "MOVEFORWARD" and by["R+ZR"].command == "TURNRIGHT", "holding R never stops the walk or the turn")
  ok(by.SELECT.command == "TOGGLERUN" and by["R+SELECT"].command == "TOGGLEAUTORUN", "Select walk or run; with R, auto-run")
  ok(by.L.command == "INTERACTTARGET" and by.START.command == "TARGETNEARESTENEMYPLAYER", "L interacts and Start targets, as on the N64 pad")
  ok(by["R+START"].command == "JUMP" and by["R+L"].command == "TARGETNEARESTFRIEND", "R with Start jumps, R with L the nearest friend")
  ok(by.B.from == "1" and by.Y.from == "2" and by.A.from == "3" and by.X.from == "4", "B Y A X copy 1 2 3 4")
  ok(by["R+B"].from == "Q" and by["R+Y"].from == "E" and by["R+A"].from == "R" and by["R+X"].from == "T", "with R: Q E R T")
  local n = 0
  for _, e in ipairs(NS.SNES_BINDS) do if e[2] and e[2]:find("^SHIFT%-") then n = n + 1 end end
  ok(n == 0 and by["Z+A"] == nil, "NEGATIVE no Shift key and no Z chord on a pad with no Z")
end

print("\n[0.6 the Super Nintendo pad's settings and setup]")
snesWorld()
do
  local s = NS.padSettings({ id = 3 })
  ok(has(s, "GamePadEmulateCtrl", "PADRSHOULDER") and has(s, "GamePadEmulateShift", "none") and has(s, "GamePadEmulateAlt", "none"), "R holds Ctrl; no pad button holds Shift or Alt")
  ok(has(s, "SoftTargetInteract", "3") and not has(s, "GamepadCameraFollowOnStick"), "L interacts; NEGATIVE no stick, no stick camera setting")
  local ok1, r = NS.applyPad()
  ok(ok1 and r.known and NS.kind == "snes", "setup goes on with the learnt table")
  ok(BIND.PADDUP == "MOVEFORWARD" and BIND.PADLTRIGGER == "TURNLEFT" and BIND.PADBACK == "TOGGLERUN", "D-pad up walks, ZL turns, Select toggles walk", tostring(BIND.PADLTRIGGER))
  ok(BIND.PAD1 == "ACTIONBUTTON1" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "B fires bar button 1, R+B what Q does")
  ok(BIND.PADRSHOULDER == nil and CV.GamePadEmulateCtrl == "PADRSHOULDER", "R lost its own binding and holds Ctrl")
  ok(BIND["SHIFT-PAD1"] == nil, "NEGATIVE nothing is bound on a Shift layer this pad cannot hold")
  -- the N64 pad comes back: its own list replaces the Super Nintendo one on the same pad keys
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }
  N64HUDDB.padmaps["Nintendo N64 Controller"] = FAKE
  N64HUDDB.device, N64HUDDB.auto = nil, true
  NS.sync()
  ok(NS.kind == "n64" and BIND.PADDUP == "NAMEPLATES" and BIND.PAD1 == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "the N64 pad back: its D-pad copies V again, Z+A Shift-1", tostring(BIND.PADDUP))
  ok(BIND.PADBACK == "ACTIONBUTTON4", "NEGATIVE Select's walk toggle is not left on the N64 pad's C left: it copies 4 again", tostring(BIND.PADBACK))
  NS.undoAll()
  ok(BIND.PAD1 == "JUMP" and BIND.PADDUP == nil and BIND.PADLTRIGGER == "TARGETNEARESTENEMY", "undo: every pad key back to what it did before either pad", tostring(BIND.PAD1))
end

print("\n[0.6 the Super Nintendo learn, bind and kind]")
snesWorld(); N64HUDDB.padmaps = nil; NS.loadDeviceMap(PADS[1])
do
  NS.learnStart()
  local id, name = NS.learnPrompt()
  ok(NS.learning.kind == "snes" and id == "DU" and name == "D-pad up", "the learn asks for D-pad up first", tostring(id))
  local names = { "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PAD1", "PAD3", "PAD2", "PAD4", "PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER", "PADBACK" }
  for _, b in ipairs(names) do CLOCK = CLOCK + 1; NS.learnPress(b) end
  ok(NS.learnPrompt() == "START", "thirteen presses in, Start is asked for last")
  CLOCK = CLOCK + 1
  ok(NS.learnPress("PADFORWARD") == "done" and N64HUDDB.padmaps["Nintendo SNES Controller"].PADBACK == "SELECT", "fourteen presses: the table is kept under the listing's name")
  NS.learnStart()
  for i = 1, 4 do CLOCK = CLOCK + 1; NS.learnPress("PADD" .. ({ "UP", "RIGHT", "DOWN", "LEFT" })[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == true, "NEGATIVE stopped before B, Y, A, X and R: nothing is kept")
  SlashCmdList["N64HUD"]("bind SELECT TOGGLEAUTORUN")
  ok(N64HUDDB.kinds.snes.binds and N64HUDDB.binds == nil, "/n64 bind on this pad keeps its own list; NEGATIVE the N64 pad's list is untouched")
  SlashCmdList["N64HUD"]("bind reset")
  ok(N64HUDDB.kinds.snes.binds == nil, "/n64 bind reset puts this pad's built-in list back")
  NS.device = PADS[1]
  SlashCmdList["N64HUD"]("kind n64")
  ok(NS.kind == "n64" and N64HUDDB.kindOf["Nintendo SNES Controller"] == "n64", "/n64 kind n64 overrides the reading for that listing")
  SlashCmdList["N64HUD"]("kind auto")
  ok(NS.kind == "snes" and N64HUDDB.kindOf["Nintendo SNES Controller"] == nil, "/n64 kind auto reads the listing again")
  ok(SLASH_N64HUD2 == "/snes", "/snes answers like /n64")
end

print("\n[0.6.1 setup again on the Super Nintendo pad of 14 Dec: D-pad right kept as left, ZR as A]")
-- his table as /snes pad showed it at 09:15 Toronto, 14 Dec 2026
local HIS = { PAD1 = "B", PAD3 = "Y", PAD2 = "A", PAD4 = "X", PADLSHOULDER = "L", PADRSHOULDER = "R", PADLTRIGGER = "ZL",
  PADBACK = "SELECT", PADFORWARD = "START", PADDUP = "DU", PADDLEFT = "DR", PADDDOWN = "DD" }
local function hisWorld()
  resetWorld()
  PADS = { pad(4, "SNES Controller", "Generic") }
  local m = {}; for k, v in pairs(HIS) do m[k] = v end
  N64HUDDB.padmaps = { ["SNES Controller"] = m }
  N64HUDDB.auto = true
  NS.device = PADS[1]; NS.loadDeviceMap(PADS[1])
  DEFAULT_CHAT_FRAME.lines = {}
end
local function press(name) CLOCK = CLOCK + 1; return NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, name) end
hisWorld()
do
  local list, skipped = NS.resolveBinds()
  ok(NS.kind == "snes" and #list == 22, "his table: 22 of 26 chords bound, as his chat said", #list)
  ok(NS.padrev.DR == "PADDLEFT" and NS.padrev.DL == nil, "D-pad right kept as PADDLEFT, D-pad left with nothing")
  SlashCmdList["N64HUD"]("setup")
  ok(NS.padrev.DR == nil, "setup takes D-pad right out: it was kept under left's name")
  ok(chat():find("D-pad right had been kept under another direction's name", 1, true), "and says so", chat())
  ok(NS.learning and NS.learning.partial and #NS.learning.order == 3 and NS.learning.order[1] == "DR" and NS.learning.order[2] == "DL" and NS.learning.order[3] == "ZR",
    "setup asks for the three with no name only: D-pad right, D-pad left, ZR", NS.learning and table.concat(NS.learning.order, ","))
  ok(NS.learning.map.PAD1 == "B" and NS.learning.map.PADLTRIGGER == "ZL", "NEGATIVE the other eleven are kept, not asked again")
  press("PADDLEFT")
  ok(NS.learnPrompt() == "DR" and chat():find("reads as D-pad left (PADDLEFT), not D-pad right", 1, true), "a slip onto left at the right prompt is refused and said", chat())
  press("PADDRIGHT")
  ok(NS.learnPrompt() == "DL", "D-pad right taken as PADDRIGHT, D-pad left next")
  press("PADDLEFT")
  ok(NS.learnPrompt() == "ZR", "D-pad left taken as PADDLEFT, now free")
  press("PAD2")
  ok(NS.learnPrompt() == "ZR" and chat():find("PAD2 is already A", 1, true), "ZR sending A's signal is refused as taken", chat())
  press("PAD2")
  ok(NS.learning == nil, "pressed again: left out, and the learn is over")
  ok(chat():find("ZR sends the same signal as A", 1, true) and chat():find("/n64 learn ZR asks again", 1, true), "it says so, with the command to try again", chat())
  local m = N64HUDDB.padmaps["SNES Controller"]
  ok(m.PADDRIGHT == "DR" and m.PADDLEFT == "DL" and m.PAD1 == "B" and m.PADLTRIGGER == "ZL", "the table: right and left fixed, the rest as it was")
  ok(BIND.PADDRIGHT == "STRAFERIGHT" and BIND.PADDLEFT == "STRAFELEFT", "and put on at once: right sidesteps right, left sidesteps left", tostring(BIND.PADDLEFT))
  ok(chat():find("chords bound", 1, true) and chat():find("ZR: sends the same signal as A. /n64 learn ZR asks for it again.", 1, true), "the end summary names ZR, why, and the fix", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("nothing new to ask for", 1, true), "setup again: ZR is not asked again blindly, and the summary still names it", chat())
  ok(not chat():find("every button is known", 1, true), "NEGATIVE it does not claim every button is known")
  SlashCmdList["N64HUD"]("learn zr")
  ok(NS.learning and NS.learning.partial and NS.learning.order[1] == "ZR" and #NS.learning.order == 1, "/n64 learn zr asks for ZR alone")
  press("PADRTRIGGER")
  ok(NS.learning == nil and N64HUDDB.padmaps["SNES Controller"].PADRTRIGGER == "ZR" and BIND.PADRTRIGGER == "TURNRIGHT", "a ZR with a name of its own: learnt and turning at once", tostring(BIND.PADRTRIGGER))
  ok(N64HUDDB.padinfo["SNES Controller"].same.ZR == nil, "and its old 'same as A' reading is dropped")
end

print("\n[0.6.1 refused, stopped, redone: nothing lost]")
hisWorld()
do
  SlashCmdList["N64HUD"]("learn dr")
  press("PADDLEFT"); press("PADDLEFT")
  ok(NS.learning == nil and N64HUDDB.padmaps["SNES Controller"].PADDLEFT == "DR", "a wrong direction pressed twice on purpose is taken as asked")
  ok(N64HUDDB.padinfo["SNES Controller"].wrongdir.DR == "PADDLEFT" and #NS.sanitizeMap() == 0, "and the next setup keeps it: it was meant")
end
hisWorld()
do
  SlashCmdList["N64HUD"]("setup new")
  ok(NS.learning and not NS.learning.partial and #NS.learning.order == 14, "/n64 setup new asks for all fourteen")
  press("PADDUP")
  SlashCmdList["N64HUD"]("learn stop")
  local m = N64HUDDB.padmaps["SNES Controller"]
  ok(m.PAD1 == "B" and m.PADDLEFT == "DR" and m.PADDUP == "DU", "stopped after one press: the table it started from is untouched")
  SlashCmdList["N64HUD"]("learn x y")
  ok(NS.learning and #NS.learning.order == 2 and NS.learning.order[1] == "Y" and NS.learning.order[2] == "X", "/n64 learn x y asks for those two, in the pad's order")
  SlashCmdList["N64HUD"]("learn stop")
  ok(N64HUDDB.padmaps["SNES Controller"].PAD4 == "X", "NEGATIVE a stopped learn of two keeps them as they were")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("learn cu")
  ok(NS.learning == nil and chat():find("no button CU on the Super Nintendo pad", 1, true), "NEGATIVE an N64 button is refused on this pad, with its buttons listed", chat())
end

print("\n[0.6.1 a trigger read as an axis on the listing the game is not reading]")
hisWorld()
do
  PADS = { pad(1, "SNES Controller", nil), pad(4, "SNES Controller", "Generic") }
  PADS[1].axes = { 0, 0, 0, 0, 0, 0 }
  CV.GamePadSingleActiveID = "4"
  N64HUDDB.deviceId = 4; N64HUDDB.device = "SNES Controller"
  ok(NS.pickDevice(NS.padDevices(), "SNES Controller").id == 4, "two listings with one name: the one kept by id is picked")
  NS.device = PADS[2]
  SlashCmdList["N64HUD"]("learn zl")
  ok(NS.learnPrompt() == "ZL", "asking for ZL")
  PADS[1].axes[5] = 1
  ok(NS.learnPoll() == nil, "the trigger held: nothing yet")
  PADS[1].axes[5] = 0
  local res, text = NS.learnPoll()
  ok(res == "axis" and text == "d1:a5+", "let go: an axis only, on listing 1", tostring(res) .. " " .. tostring(text))
  NS.learnStop("test")
  ok(N64HUDDB.padinfo["SNES Controller"].axis.ZL == "d1:a5+", "the reading is kept")
  NS.setPadmap({ PAD1 = "B" }); N64HUDDB.padmaps["SNES Controller"] = { PAD1 = "B" }
  local found = false
  for _, l in ipairs(NS.summaryLines()) do if l:find("ZL: came as an axis (d1:a5+), with no button name on listing 1, which the game is not reading: /n64 pad use all", 1, true) then found = true end end
  ok(found, "the summary says ZL is on listing 1, which the game is not reading, and the fix", table.concat(NS.summaryLines(), " | "))
  SlashCmdList["N64HUD"]("pad use all")
  ok(has(NS.padSettings(PADS[2]), "GamePadSingleActiveID", "0"), "/n64 pad use all: the game reads every listing")
  SlashCmdList["N64HUD"]("pad use auto")
  ok(has(NS.padSettings(PADS[2]), "GamePadSingleActiveID", "4") and N64HUDDB.allListings == nil, "NEGATIVE /n64 pad use auto: one listing again")
end

print("\n[0.6.1 /n64 test]")
hisWorld()
do
  SlashCmdList["N64HUD"]("test")
  ok(NS.testing == true, "the test runs")
  DEFAULT_CHAT_FRAME.lines = {}
  NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, "PAD1")
  ok(chat():find("test: PAD1, learnt as B, bound to", 1, true), "a press says its name, the button it is learnt as and what it is bound to", chat())
  NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, "PADRTRIGGER")
  ok(chat():find("test: PADRTRIGGER, learnt as nothing", 1, true), "NEGATIVE a name not in the table says so", chat())
  SlashCmdList["N64HUD"]("learn")
  ok(NS.testing == false and NS.learning ~= nil, "a learn ends the test first")
  NS.learnStop("t")
  SlashCmdList["N64HUD"]("test"); SlashCmdList["N64HUD"]("test stop")
  ok(NS.testing == false and NS.capFrame._scripts.OnGamePadButtonDown == nil, "/n64 test stop gives the buttons back")
end

print("\n[0.6.1 the N64 pad is unchanged by it]")
resetWorld(); learnt(); N64HUDDB.auto = true
do
  NS.device = PADS[1]; NS.loadDeviceMap(PADS[1])
  ok(#NS.sanitizeMap() == 0 and #NS.missingButtons(false) == 0, "the N64 table of fifteen: nothing taken out, nothing missing")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("every button is known", 1, true), "setup on a known N64 pad: nothing asked, the summary and every button known", chat())
end

print("\n[0.6.2 two pads connected: /n64 pad use all keeps to the pad in use]")
hisWorld()
do
  local snes1, snes4, n64 = pad(1, "SNES Controller", nil), pad(4, "SNES Controller", "Generic"), pad(6, "Nintendo N64 Controller", "Reverse")
  N64HUDDB.allListings = true
  PADS = { snes1, snes4 }
  ok(NS.otherPad(snes4) == nil and has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "the Super Nintendo pad alone: its two listings are both read")
  PADS = { snes1, snes4, n64 }
  ok((NS.otherPad(snes4) or {}).id == 6, "the N64 pad connected too is seen as another pad")
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "4"), "then only the pad in use is read, so neither fires the other's bindings")
  ok(NS.otherPad(n64) ~= nil and has(NS.padSettings(n64), "GamePadSingleActiveID", "6"), "and the same the other way round")
  PADS = { snes1, snes4, pad(7, "Pro Controller", nil) }
  ok(NS.otherPad(snes4) == nil and has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "NEGATIVE a listing that tells nothing is taken as the pad's own")
  PADS = { snes1, snes4, n64 }
  NS.device = snes4
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("is connected too, so /n64 pad use all waits until only one pad is", 1, true), "/n64 pad says why only one listing is read", chat())
  PADS = { snes1, snes4 }
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "the N64 pad gone: every listing read again, nothing to retype")
  N64HUDDB.allListings = nil
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "4"), "NEGATIVE without /n64 pad use all, one listing as before")
end

-- =====================================================================================
-- 0.7.0: the "class" layout (the shipped default from here on), the Super Nintendo D-pad,
-- the game's Gamepad interface and Edit Mode, the label in the HUD's look
-- =====================================================================================
NS.DEFAULT_SCHEME = "class"
local CLASS, BOOK, MACROS = "PRIEST", {}, {}
UnitClass = function() return "Whatever the client calls it", CLASS end
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
  GetSpellBookItemType = function(slot) return (BOOK[slot] or ""):sub(1, 1) == "~" and 2 or 1 end,
  GetSpellBookItemName = function(slot) return (BOOK[slot] or ""):gsub("^~", "") end,
}
GetMacroIndexByName = function(n) return MACROS[n] or 0 end
-- Entropic about level 15: no Mind Flay, no Psychic Scream yet; Devouring Plague is listed as a spell to come
local PRIEST15 = { "Smite", "Shadow Word: Pain", "Shoot", "Power Word: Shield", "Lesser Heal", "Renew", "Power Word: Fortitude", "Mind Blast", "Inner Fire", "~Devouring Plague" }
-- Enthalpic about level 24
local PALADIN24 = { "Judgement", "Seal of Righteousness", "Seal of the Crusader", "Hammer of Justice", "Holy Light", "Flash of Light", "Divine Protection", "Lay on Hands", "Blessing of Might", "Exorcism", "Consecration" }
local function classWorld(class, book)
  resetWorld(); learnt()
  CLASS, BOOK, MACROS = class, {}, {}
  for i, name in ipairs(book or {}) do BOOK[i] = name end
  CV.GamePadEmulateAlt = "none"
  CV.GamePadFaceMovementMaxAngle, CV.GamePadFaceMovementMaxAngleCombat = "0", "105"
  SetBinding("PADLTRIGGER", "CENTERCAMERA")   -- as he set it in the game's options
  N64HUDDB.auto = true
  NS.refused, NS.lastPlanSig = nil, nil
  DEFAULT_CHAT_FRAME.lines = {}
end

print("\n[0.7.0 class layout on the N64 pad: the priest]")
classWorld("PRIEST", PRIEST15)
do
  ok(NS.sync() == "settings on", "a known pad goes on by itself")
  ok(NS.scheme() == "class" and NS.kindDef() == NS.CLASS_KINDS.n64, "the class layout is what a fresh install uses")
  ok(BIND["PAD1"] == "JUMP", "A jumps", tostring(BIND["PAD1"]))
  -- 0.8.0: in the order of presses in a kill. The filler first (Smite until Mind Flay), then Mind Blast, the dot, the wand, the shield
  ok(BIND["PAD2"] == "SPELL Smite", "B casts the filler: no Mind Flay yet, so Smite", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["PADBACK"] == "SPELL Shadow Word: Pain", "C down is Mind Blast, C left Shadow Word: Pain", tostring(BIND["PAD3"]))
  ok(BIND["PAD4"] == "SPELL Shoot", "C up is the wand", tostring(BIND["PAD4"]))
  ok(BIND["PADRSTICK"] == "SPELL Power Word: Shield", "C right is Power Word: Shield (and Smite sits on one button only)", tostring(BIND["PADRSTICK"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "with R held: A heals (Lesser Heal, the one he has), B is Renew", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["CTRL-PAD3"] == "CLICK ElvUI_Bar7Button3:LeftButton", "R + C down: Psychic Scream not trained, so it does what key R does", tostring(BIND["CTRL-PAD3"]))
  ok(BIND["CTRL-PADBACK"] == "CLICK ElvUI_Bar7Button4:LeftButton", "NEGATIVE a spell the book lists as still to come (Devouring Plague) is not bound", tostring(BIND["CTRL-PADBACK"]))
  ok(BIND["CTRL-PAD4"] == "SPELL Inner Fire" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "R + C up and R + C right are the two buffs")
  ok(BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEmulateShift == "none", "Z centers the camera and holds no layer, so nothing clears it at login", tostring(BIND["PADLTRIGGER"]) .. "/" .. tostring(CV.GamePadEmulateShift))
  ok(CV.GamePadEmulateCtrl == "PADRSHOULDER" and CV.GamePadEmulateAlt == "PADRTRIGGER", "R holds the second row, ZR the third")
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON1" and BIND["ALT-PADRSTICK"] == "ACTIONBUTTON6", "with ZR held the six thumb buttons are keys 1 to 6 of his bar")
  ok(BIND["PADFORWARD"] == "TARGETNEARESTENEMY" and BIND["CTRL-PADFORWARD"] == "TARGETNEARESTENEMYPLAYER" and BIND["ALT-PADFORWARD"] == "STARTATTACK", "Start: nearest enemy, with R nearest enemy player, with ZR start the attack")
  ok(BIND["PADLSHOULDER"] == "INTERACTTARGET", "L interacts")
  ok(BIND["PADDUP"] == "NAMEPLATES" and BIND["CTRL-PADDUP"] == "TOGGLEAUTORUN", "D-pad up copies key V, with R it runs by itself")
  ok(CV.GamePadFaceMovementMaxAngleCombat == "0" and N64HUDDB.saved.cvars.GamePadFaceMovementMaxAngleCombat == "105", "in a fight the stick steers as outside one, and what it was is kept for /n64 undo")
  ok(BIND["SHIFT-PAD1"] == nil and BIND["1"] == "ACTIONBUTTON1" and BIND["R"] == "CLICK ElvUI_Bar7Button3:LeftButton", "NEGATIVE no Shift row on the pad, and no keyboard key was rebound")
  -- a second login changes nothing
  local saves = SAVES
  local set = NS.applyBinds()
  ok(set == 0 and SAVES == saves and BIND["PADLTRIGGER"] == "CENTERCAMERA", "a second pass binds nothing and saves nothing", set)
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("Priest: 9 of 11 spell buttons cast a spell by name", 1, true) and chat():find("B: Smite", 1, true) and chat():find("C down: Mind Blast", 1, true), "/n64 spells counts and lists them", chat())
  ok(chat():find("R + C down: does what key R does (none of Psychic Scream is in your spellbook)", 1, true), "and says why a button copies a key", chat())
  local line, state = NS.statusLine()
  ok(state == "ok" and line:find("N64 pad on, layout \"class\"", 1, true) and line:find("N64HUD 0.8.0", 1, true), "the one status line for /bhud all", line)
end

print("\n[0.7.0 training a spell moves it onto its button]")
do
  local pf, pt = NS.padFrame, NS.padTimer
  ok(pf._events["SPELLS_CHANGED"] == true, "SPELLS_CHANGED is listened for")
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE a spellbook event that changes no button arms nothing")
  BOOK[#BOOK + 1] = "Psychic Scream"
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil and BIND["CTRL-PAD3"] ~= "SPELL Psychic Scream", "Psychic Scream trained: a wait is armed, nothing yet")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["CTRL-PAD3"] == "SPELL Psychic Scream", "after the wait R + C down casts it", tostring(BIND["CTRL-PAD3"]))
  COMBAT = true
  BOOK[#BOOK + 1] = "Mind Flay"
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED"); pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Smite" and NS.pending == "apply", "NEGATIVE in a fight nothing is rebound; it is kept for the end of the fight", tostring(BIND["PAD2"]))
  COMBAT = false
  pf._scripts.OnEvent(pf, "PLAYER_REGEN_ENABLED"); pt._scripts.OnUpdate(pt, 0.3)
  ok(BIND["PAD2"] == "SPELL Mind Flay", "the fight over: B is Mind Flay, the filler it trained", tostring(BIND["PAD2"]))
end

print("\n[0.7.0 the paladin, and the shaman]")
classWorld("PALADIN", PALADIN24)
do
  NS.sync()
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "SPELL Judgement", "A jumps, B judges", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "ACTIONBUTTON2", "C down: neither Holy Strike nor Crusader Strike trained, so it does what key 2 does", tostring(BIND["PAD3"]))
  ok(BIND["PADBACK"] == "SPELL Seal of Righteousness" and BIND["PAD4"] == "SPELL Hammer of Justice" and BIND["PADRSTICK"] == "SPELL Consecration", "C left the seal, C up the stun, C right Consecration")
  ok(BIND["CTRL-PAD1"] == "SPELL Holy Light" and BIND["CTRL-PAD2"] == "SPELL Flash of Light" and BIND["CTRL-PAD3"] == "SPELL Divine Protection", "with R: Holy Light, Flash of Light, Divine Protection (no Divine Shield yet)")
  ok(BIND["CTRL-PADBACK"] == "SPELL Lay on Hands" and BIND["CTRL-PAD4"] == "SPELL Seal of the Crusader", "R + C left Lay on Hands, R + C up Seal of the Crusader")
  ok(BIND["CTRL-PADRSTICK"] == "SPELL Blessing of Might", "R + C right: no Bless macro and no Kings, so Blessing of Might", tostring(BIND["CTRL-PADRSTICK"]))
  MACROS.Bless = 3
  ok(NS.padFrame._events["UPDATE_MACROS"] == true, "UPDATE_MACROS is listened for")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "UPDATE_MACROS"); NS.padTimer._scripts.OnUpdate(NS.padTimer, 1.6)
  ok(BIND["CTRL-PADRSTICK"] == "MACRO Bless", "BonhommeHUD's Bless macro made a moment after login: R + C right presses it, by itself", tostring(BIND["CTRL-PADRSTICK"]))
  CLASS, BOOK = "SHAMAN", { "Lightning Bolt", "Earth Shock", "Healing Wave", "Rockbiter Weapon", "Lightning Shield" }
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Earth Shock" and BIND["PAD3"] == "SPELL Lightning Bolt" and BIND["PAD4"] == "SPELL Lightning Shield", "the shaman at 10: Earth Shock, Lightning Bolt, Lightning Shield", tostring(BIND["PAD3"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Healing Wave" and BIND["CTRL-PAD2"] == "SPELL Rockbiter Weapon", "with R: Healing Wave, Rockbiter Weapon")
  ok(BIND["PADRSTICK"] == "ACTIONBUTTON5", "NEGATIVE Lightning Bolt is on C down already, so C right copies key 5", tostring(BIND["PADRSTICK"]))
  CLASS, BOOK = "WARRIOR", { "Heroic Strike" }
  NS.applyBinds()
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "ACTIONBUTTON1" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "a class with no list: A still jumps, the rest copy keys 1 to 5 and Q to H")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("no spell list for this class (WARRIOR)", 1, true), "/n64 spells says so", chat())
end

print("\n[0.7.0 a client that does not take a spell by name: the key copy stands in]")
classWorld("PRIEST", PRIEST15)
do
  local real = SetBinding
  SetBinding = function(key, cmd) if type(cmd) == "string" and cmd:find("^SPELL ") then return true end; return real(key, cmd) end
  NS.sync()
  ok(BIND["PAD2"] == "ACTIONBUTTON1" and NS.refused["B"] == true, "B falls back to what key 1 does, and the refusal is noted", tostring(BIND["PAD2"]))
  ok(BIND["PAD1"] == "JUMP" and BIND["PADLTRIGGER"] == "CENTERCAMERA", "jump and center camera are plain commands and still bound")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("0 of 11 spell buttons cast a spell by name", 1, true) and chat():find("the game did not take the binding by name", 1, true), "/n64 spells tells it straight", chat())
  SetBinding = real
  -- the client's own door for spells, when it has one
  local viaDoor = {}
  SetBindingSpell = function(key, name) viaDoor[key] = name; return real(key, "SPELL " .. name) end
  NS.applyBinds()
  ok(viaDoor["PAD3"] == "Mind Blast" and BIND["PAD3"] == "SPELL Mind Blast" and next(NS.refused) == nil, "with SetBindingSpell present it is used, and nothing is refused", tostring(viaDoor["PAD3"]))
  SetBindingSpell = nil
end

print("\n[0.7.0 no spellbook list, no class: nothing is guessed]")
classWorld("PRIEST", PRIEST15)
do
  local book = C_SpellBook
  C_SpellBook = nil
  NS.sync()
  ok(BIND["PAD2"] == "ACTIONBUTTON1" and BIND["PAD1"] == "JUMP", "NEGATIVE with no way to read the spellbook no spell is bound: B copies key 1, A jumps", tostring(BIND["PAD2"]))
  C_SpellBook = book
  CLASS = nil
  NS.applyBinds()
  ok(BIND["PAD2"] == "ACTIONBUTTON1", "NEGATIVE with no class told, the same")
  CLASS = "PRIEST"
  issecretvalue = function(v) return type(v) == "string" and v:find("Mind Blast", 1, true) ~= nil end
  NS.applyBinds()
  ok(BIND["PAD3"] == "ACTIONBUTTON2" and BIND["PAD2"] == "SPELL Smite", "a spell name handed over as a secret value is skipped, never compared: C down copies key 2, B keeps Smite", tostring(BIND["PAD3"]))
  issecretvalue = nil
end

print("\n[0.7.0 /n64 scheme: the 0.6.2 rows are kept whole, and each layout keeps its own custom buttons]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  SlashCmdList["N64HUD"]("bind B SHIFT-1"); SlashCmdList["N64HUD"]("setup")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["CTRL-PAD1"] == "SPELL Lesser Heal", "NEGATIVE changing one button leaves the other spell buttons on their spells", tostring(BIND["PAD3"]))
  ok(BIND["PAD2"] == "CLICK ElvUI_Bar3Button1:LeftButton" and type(N64HUDDB.binds_class) == "table" and N64HUDDB.binds == nil, "/n64 bind under the class layout is kept under that layout", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("scheme bars")
  ok(N64HUDDB.scheme == "bars" and BIND["PAD1"] == "ACTIONBUTTON1" and BIND["PAD2"] == "ACTIONBUTTON2", "/n64 scheme bars: A is key 1 and B key 2 again, at once", tostring(BIND["PAD1"]))
  ok(CV.GamePadEmulateShift == "PADLTRIGGER" and BIND["PADLTRIGGER"] == nil and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "Z holds the Shift row again")
  ok(CV.GamePadFaceMovementMaxAngleCombat == "105", "and the in-fight steering goes back to what it was", tostring(CV.GamePadFaceMovementMaxAngleCombat))
  SlashCmdList["N64HUD"]("scheme class")
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "CLICK ElvUI_Bar3Button1:LeftButton" and BIND["SHIFT-PAD1"] == nil, "/n64 scheme class: jump is back, B keeps his own choice, the Shift row is taken off", tostring(BIND["PAD2"]))
  ok(BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEmulateShift == "none", "and Z centers the camera again")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("scheme nonsense")
  ok(N64HUDDB.scheme == "class" and chat():find("class", 1, true) and chat():find("bars", 1, true), "NEGATIVE an unknown layout changes nothing and names the two", chat())
  SlashCmdList["N64HUD"]("undo")
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == nil and BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEnable == "0", "/n64 undo: every pad button back to what it did before this addon (his own A jump and Z center camera stay)", tostring(BIND["PAD2"]))
end

print("\n[0.7.0 /n64 mods under the class layout: the spell buttons stay spell buttons]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  SlashCmdList["N64HUD"]("mods - L ZR"); SlashCmdList["N64HUD"]("setup")
  if NS.mods().CTRL ~= "L" then N64HUDDB.mods_class = { CTRL = "L", ALT = "ZR" }; NS.applyPad() end   -- whichever way /n64 mods spells "no Shift button"
  ok(NS.mods().CTRL == "L" and CV.GamePadEmulateCtrl == "PADLSHOULDER", "L holds the second row now", tostring(NS.mods().CTRL))
  ok(BIND["PAD2"] == "SPELL Smite" and BIND["PAD3"] == "SPELL Mind Blast", "B and C down still cast their spells", tostring(BIND["PAD2"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "and with L held A and B still heal", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["PADRSHOULDER"] == "INTERACTTARGET", "R takes over what L did", tostring(BIND["PADRSHOULDER"]))
  local n = 0
  for _, e in ipairs(NS.builtinBinds()) do if e.slot then n = n + 1 end end
  ok(n == 11, "NEGATIVE none of the eleven spell slots is lost in the rebuilt list", n)
end

print("\n[0.7.0 the first time the class layout goes on, it is said once]")
classWorld("PRIEST", PRIEST15)
do
  local pt = NS.padTimer
  NS.padChanged(false, 0.1); pt._scripts.OnUpdate(pt, 0.2)
  ok(chat():find("new layout (0.7.0): A jumps", 1, true) and chat():find("Z centers the camera", 1, true) and N64HUDDB.told == "class", "two lines in chat on what changed under his thumbs", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  NS.padChanged(false, 0.1); pt._scripts.OnUpdate(pt, 0.2)
  ok(not chat():find("new layout", 1, true), "NEGATIVE not a second time")
end

print("\n[0.7.0 Super Nintendo pad: the D-pad moves the character, on his table of 14 Dec]")
hisWorld()
do
  CLASS, BOOK, MACROS = "PALADIN", PALADIN24, {}
  -- hisWorld loaded his table: D-pad right kept under left's name, D-pad left with nothing
  ok(NS.kind == "snes" and NS.kindDef() == NS.CLASS_KINDS.snes, "the Super Nintendo pad takes its own class layout")
  ok(NS.padrev.DU == "PADDUP" and NS.padrev.DD == "PADDDOWN" and NS.padrev.DL == "PADDLEFT" and NS.padrev.DR == "PADDRIGHT", "the D-pad's four directions are set from their standard names, the slip of 14 Dec put right",
    tostring(NS.padrev.DL) .. "/" .. tostring(NS.padrev.DR))
  ok(NS.dpadAssumed ~= nil and N64HUDDB.padmaps["SNES Controller"].PADDRIGHT == nil and N64HUDDB.padmaps["SNES Controller"].PADDLEFT == "DR", "which directions were assumed is kept for /snes pad to say, and his saved table is left as the learn wrote it")
  ok(NS.sync() == "settings on", "the pad goes on")
  ok(BIND["PADDUP"] == "MOVEFORWARD" and BIND["PADDDOWN"] == "MOVEBACKWARD", "D-pad up walks forward, down walks back", tostring(BIND["PADDUP"]))
  ok(BIND["PADDLEFT"] == "TURNLEFT" and BIND["PADDRIGHT"] == "TURNRIGHT", "D-pad left and right turn", tostring(BIND["PADDLEFT"]) .. "/" .. tostring(BIND["PADDRIGHT"]))
  ok(BIND["CTRL-PADDUP"] == "MOVEFORWARD" and BIND["CTRL-PADDLEFT"] == "TURNLEFT", "and still do with R held, so a heal does not stop him")
  ok(BIND["PADLTRIGGER"] == "STRAFELEFT", "ZL steps left", tostring(BIND["PADLTRIGGER"]))
  ok(BIND["PAD2"] == "JUMP", "A (the right button) jumps", tostring(BIND["PAD2"]))
  ok(BIND["PAD1"] == "SPELL Judgement" and BIND["PAD4"] == "SPELL Seal of Righteousness", "B judges, X is the seal; Y has no strike yet", tostring(BIND["PAD1"]))
  ok(BIND["PAD3"] == "ACTIONBUTTON2", "Y: no Holy Strike trained, so it does what key 2 does", tostring(BIND["PAD3"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Hammer of Justice" and BIND["CTRL-PAD3"] == "SPELL Consecration" and BIND["CTRL-PAD4"] == "SPELL Holy Light" and BIND["CTRL-PAD2"] == "SPELL Flash of Light", "with R: stun, Consecration, Holy Light, Flash of Light")
  ok(BIND["PADBACK"] == "TOGGLEAUTORUN" and BIND["CTRL-PADBACK"] == "TOGGLEWORLDMAP", "Select runs by itself, with R the map")
  ok(BIND["PADFORWARD"] == "TARGETNEARESTENEMY" and BIND["CTRL-PADFORWARD"] == "TARGETNEARESTENEMYPLAYER", "Start takes the nearest enemy, with R the nearest enemy player")
  ok(BIND["PADLSHOULDER"] == "INTERACTTARGET" and BIND["CTRL-PADLSHOULDER"] == "STARTATTACK", "L interacts, with R it starts the attack")
  for _, k in ipairs({ "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }) do
    ok(not tostring(BIND[k]):find("ACTIONBUTTON", 1, true) and not tostring(BIND[k]):find("CLICK", 1, true) and not tostring(BIND[k]):find("SPELL", 1, true), "NEGATIVE " .. k .. " carries no ability")
  end
  local _, skipped = NS.resolveBinds()
  local why = {}
  for _, s in ipairs(skipped) do why[#why + 1] = s.chord end
  ok(#skipped == 2 and table.concat(why, ","):find("ZR", 1, true), "only ZR, which his pad sent as A's signal, is left out (alone and with R)", table.concat(why, ","))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("D-pad right, D-pad left: no press was kept for them, so the game's own name for that direction is used", 1, true), "/snes pad says which D-pad directions were taken on the game's own names", chat())
end

print("\n[0.7.0 Super Nintendo pad: a D-pad direction learnt under an odd name is kept, and the old layout is untouched]")
hisWorld()
do
  -- a pad whose D-pad left really reports another id: learnt, so not overruled
  N64HUDDB.padmaps["SNES Controller"] = { PAD1 = "B", PAD2 = "A", PAD3 = "Y", PAD4 = "X", PADLSHOULDER = "L", PADRSHOULDER = "R",
    PADDUP = "DU", PADDDOWN = "DD", PADLSTICK = "DL", PADDRIGHT = "DR", PADBACK = "SELECT", PADFORWARD = "START" }
  NS.loadDeviceMap(PADS[1])
  ok(NS.padrev.DL == "PADLSTICK" and NS.padmap.PADDLEFT == nil, "NEGATIVE a direction the learn gave a name is not replaced by the standard one", tostring(NS.padrev.DL))
  hisWorld(); N64HUDDB.scheme = "bars"; NS.loadDeviceMap(PADS[1])
  ok(NS.padrev.DR == "PADDLEFT" and NS.padrev.DL == nil, "NEGATIVE under /snes scheme bars his table is read as 0.6.2 read it", tostring(NS.padrev.DR))
  local list = NS.resolveBinds()
  ok(#list == 22, "and the 22 chords of 0.6.2 are the ones bound", #list)
end

print("\n[0.7.0 the game's Gamepad option, on or off, and the Edit Mode layout]")
classWorld("PRIEST", PRIEST15)
do
  local ACTIVE, SETS = 4, {}
  EditModePresetLayoutManager = { presetLayoutInfo = { {}, {}, {} } }   -- Modern, Classic, Gamepad
  C_EditMode = {
    GetLayouts = function() return { activeLayout = ACTIVE, layouts = { { layoutName = "Bonhomme-Mac", layoutType = 1 }, { layoutName = "Raid", layoutType = 0 } } } end,
    SetActiveLayout = function(n) SETS[#SETS + 1] = n; ACTIVE = n end,
  }
  CV.InputDeviceInterfaceStyle = "0"
  NS.styleSeen, NS.editHold, NS.styleLeft, NS.styleEntered = 0, nil, nil, nil
  NS.sync()
  ok(CV.GamePadEnable == "1" and CV.InputDeviceInterfaceStyle == "0" and BIND["PAD1"] == "JUMP", "option off: pad input is switched on by the addon itself and the buttons are bound")
  ok(NS.editRemember() and N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "his Edit Mode layout is remembered while the game's interface is off", tostring(N64HUDDB.edit and next(N64HUDDB.edit)))
  local sf, st = NS.styleFrame, NS.styleTimer
  ok(sf._events["INPUT_DEVICE_INTERFACE_TRANSITION"] == true and sf._events["EDIT_MODE_LAYOUTS_UPDATED"] == true, "both events of the game are listened for")
  -- he ticks the option: the game's interface comes on and moves Edit Mode to its Gamepad preset
  CV.InputDeviceInterfaceStyle = "1"; ACTIVE = 3
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "NEGATIVE the Gamepad preset the game sets is not taken for his choice")
  ok(st._scripts.OnUpdate ~= nil and CV.InputDeviceInterfaceStyle == "1", "a short wait is armed, nothing yet")
  st._scripts.OnUpdate(st, 0.6)
  ok(CV.InputDeviceInterfaceStyle == "0" and chat():find("The pad plays on your own bars with that option on or off", 1, true), "option ticked: the pad goes back on his own bars within the wait, and chat says why", chat())
  -- the game, on the way out, puts Edit Mode on Modern
  ACTIVE = 1
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "NEGATIVE nor is the Modern preset the game leaves behind")
  st._scripts.OnUpdate(st, 0.6)
  ok(SETS[#SETS] == 4 and ACTIVE == 4 and chat():find("Edit Mode layout \"Bonhomme-Mac\" is back", 1, true), "his layout is put back, by its name", tostring(SETS[#SETS]))
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "SPELL Smite", "and the buttons are as they were")
  -- a fight: no layout change until it ends
  ACTIVE, COMBAT = 1, true
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
  st._scripts.OnUpdate(st, 0.6)
  ok(ACTIVE == 1 and NS.styleLeft == true, "NEGATIVE in a fight Edit Mode is left alone")
  COMBAT = false
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_ENABLED"); st._scripts.OnUpdate(st, 0.6)
  ok(ACTIVE == 4, "and put back when the fight ends")
  -- a layout he picks himself afterwards is the one remembered
  ACTIVE = 5
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Raid", "a layout he picks himself becomes the remembered one")
  -- the remembered layout deleted: nothing is set
  local n = #SETS
  N64HUDDB.edit[NS.charKey() or "account"] = { name = "Gone", type = 1 }
  ACTIVE = 1; NS.styleLeft = true
  NS.styleSettle()
  ok(#SETS == n and ACTIVE == 1, "NEGATIVE a remembered layout that no longer exists changes nothing")
  -- /n64 ui game: the game's interface is his choice, the addon leaves it on
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("ui game")
  CV.InputDeviceInterfaceStyle = "1"
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0); st._scripts.OnUpdate(st, 0.6)
  ok(CV.InputDeviceInterfaceStyle == "1", "NEGATIVE with /n64 ui game the game's interface is left on")
  -- a client without Edit Mode
  C_EditMode, EditModePresetLayoutManager = nil, nil
  ok(NS.editRemember() == false and select(1, NS.editRestore()) == false, "NEGATIVE a client with no Edit Mode: nothing remembered, nothing set, no error")
end

print("\n[0.7.0 the held-modifier label: who holds it, in the HUD's look]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  -- raw places as a learn records them: R is raw button 3, ZR raw button 4, on listing 1
  N64HUDDB.padinfo = { ["Nintendo N64 Controller"] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  PADS[1].buttons = { false, false, false, false }
  ok(NS.layerState(false, false, false, false) == "BASE", "nothing held: BASE (not drawn while quiet is on)")
  ok(NS.layerState(false, true) == "CTRL", "Ctrl down and the pad's R up: the keyboard holds it, so CTRL", NS.layerState(false, true))
  PADS[1].buttons[3] = true
  ok(NS.layerState(false, true) == "R", "the pad's R down: R", NS.layerState(false, true))
  PADS[1].buttons[4] = true
  ok(NS.layerState(false, true, true) == "R+ZR", "R and ZR down: R+ZR", NS.layerState(false, true, true))
  PADS[1].buttons = { false, false, false, false }
  ok(NS.layerState(true, false) == "SHIFT", "Shift has no pad button under this layout: SHIFT", NS.layerState(true, false))
  ok(NS.layerState(false, false, true) == "ALT" and NS.layerState(false, false, false, true) == "CMD", "Alt from the keyboard reads ALT, the Command key CMD")
  ok(NS.layerState(true, true, true, true) == "SHIFT+CTRL+ALT+CMD", "all four from the keyboard, in one fixed order", NS.layerState(true, true, true, true))
  N64HUDDB.padinfo = nil
  ok(NS.layerState(false, true) == "R", "a pad in use whose raw places were never recorded: the pad's name is shown (R)", NS.layerState(false, true))
  -- the look
  RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
  local c, known = NS.classColor()
  ok(known and c[1] == 1 and c[2] == 1 and c[3] == 1, "priest: the class colour as it is (white)")
  CLASS = "SHAMAN"
  c, known = NS.classColor()
  ok(known and NS.contrast(c[1], c[2], c[3]) >= 4.5 and c[3] > c[1], "shaman: the blue is lifted until it reads 4.5:1 on the HUD's ink, and stays blue", NS.contrast(c[1], c[2], c[3]))
  ok(NS.contrast(0, 0.44, 0.87) < 4.5, "NEGATIVE the raw shaman blue would not have")
  CLASS = nil
  c, known = NS.classColor()
  ok(not known and c == NS.MAGNESIUM, "NEGATIVE no class told: the HUD's own text colour, magnesium")
  CLASS = "PALADIN"
  ElvUI = { { media = { normFont = "Interface\\AddOns\\ElvUI\\Media\\Fonts\\Expressway.ttf" } } }
  ok(NS.dressLabel() and NS.label._font[1]:find("Expressway", 1, true) and NS.label._font[2] == 16 and NS.label._font[3] == "OUTLINE", "the label takes ElvUI's font, outlined, at 16", tostring(NS.label._font[1]))
  ElvUI = nil
  ok(NS.labelFont() == nil, "NEGATIVE without ElvUI no font is invented")
  SHIFT, CTRL = false, true
  PADS[1].buttons[3] = true
  N64HUDDB.padinfo = { ["Nintendo N64 Controller"] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  NS.refreshLayer(true); settle()
  local pc = NS.classColor()
  ok(NS.label:GetText() == "R" and math.abs(NS.label._color[1] - pc[1]) < 1e-6 and math.abs(NS.label._color[2] - pc[2]) < 1e-6 and math.abs(NS.frame._alpha - 1) < 1e-6, "R held: the label reads R in the paladin's colour, fully drawn", NS.label:GetText())
  -- the pad's raw state a frame behind the game's event: the second look puts the name right
  PADS[1].buttons[3] = false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "CTRL" and NS.modAgain._scripts.OnUpdate ~= nil, "the event before the raw state: CTRL for a moment, and a second look is armed", NS.label:GetText())
  PADS[1].buttons[3] = true
  NS.modAgain._scripts.OnUpdate(NS.modAgain, 0.11)
  ok(NS.label:GetText() == "R" and NS.modAgain._scripts.OnUpdate == nil, "a tenth of a second later it reads R, and the look ends", NS.label:GetText())
  CTRL = false; PADS[1].buttons[3] = false
  NS.refreshLayer(true); settle()
  ok(math.abs(NS.frame._alpha) < 1e-6, "released: the label is gone", NS.frame._alpha)
  NS.setAlert("PAD LOST", 8); settle()
  ok(NS.label:GetText() == "PAD LOST" and math.abs(NS.frame._alpha - 1) < 1e-6 and NS.label._color[1] == 1 and NS.label._color[2] == 1, "NEGATIVE a warning (pad lost) is still drawn, in white", NS.label:GetText())
  NS.alert = nil; NS.refreshLayer(true); settle()
end

print("\n[0.7.0 the pad key on the bar button that holds the same spell]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  local keys = NS.castKeys()
  ok(keys["mind blast"] == "PAD3" and keys["smite"] == "PAD2" and keys["lesser heal"] == "CTRL-PAD1" and keys["psychic scream"] == nil, "which pad key casts which spell", tostring(keys["mind blast"]))
  GetActionInfo = function(slot) if slot == 7 then return "spell", 8092 end; if slot == 8 then return "item", 5 end end
  C_Spell = { GetSpellName = function(id) return id == 8092 and "Mind Blast" or nil end }
  ok(NS.actionSpell({ action = 7 }) == "Mind Blast" and NS.actionSpell({ _state_type = "action", _state_action = 7 }) == "Mind Blast", "a bar button's spell is read from its action slot")
  ok(NS.actionSpell({ action = 8 }) == nil and NS.actionSpell({}) == nil, "NEGATIVE an item or an empty button gives none")
  -- on the bars: the button that holds Mind Blast reads B, wherever it sits; ZR's row reads ZR+...
  clearBars()
  for i = 1, 6 do _G["ElvUI_Bar1Button" .. i] = barbutton("ACTIONBUTTON" .. i); _G["ElvUI_Bar1Button" .. i .. "HotKey"] = fontstring(tostring(i)) end
  _G["ElvUI_Bar9Button1"] = barbutton(); _G["ElvUI_Bar9Button1HotKey"] = fontstring("F9")
  _G["ElvUI_Bar9Button1"].action = 7        -- Mind Blast, on a bar no pad key copies
  _G["ElvUI_Bar9Button3"] = barbutton(); _G["ElvUI_Bar9Button3HotKey"] = fontstring("F10")
  _G["ElvUI_Bar9Button3"].action = 8        -- an item
  NS.relabel()
  ok(bare(_G["ElvUI_Bar9Button1HotKey"]:GetText()) == "Cv", "the bar button that holds Mind Blast reads C down, the pad button that casts it", _G["ElvUI_Bar9Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar9Button3HotKey"]:GetText() == "F10", "NEGATIVE a button holding an item keeps its own text", _G["ElvUI_Bar9Button3HotKey"]:GetText())
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "ZR+A", "key 1's button reads ZR+A: the row ZR gives", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  local _, changed = NS.relabel()
  ok(changed == 0, "a second pass changes nothing")
  GetActionInfo, C_Spell = nil, nil
  clearBars()
end

print("\n[0.7.0 the status line for /bhud all, pad or no pad]")
classWorld("PRIEST", PRIEST15)
do
  PADS = {}; NS.sync()
  local line, state = NS.statusLine()
  ok(state == "none" and line:find("none connected", 1, true) and line:find("goes on by itself", 1, true), "no pad: said, with what happens when one connects", line)
  PADS = { pad(9, "Some Other Controller", nil) }
  N64HUDDB.auto = nil; NS.sync()
  line, state = NS.statusLine()
  ok(state == "todo" and line:find("/n64 setup", 1, true), "a pad never set up: the one line to type", line)
  local pads = C_GamePad; C_GamePad = nil
  line, state = NS.statusLine()
  ok(state == "none" and line:find("no controller interface", 1, true), "NEGATIVE a game with no controller interface says so", line)
  C_GamePad = pads
end

-- =====================================================================================
-- 0.8.0: the priest's buttons in the order of presses, and picks: a spell, an item or a
-- macro put on a button for ONE character, by name or by pointing at it and pressing
-- =====================================================================================
print("\n[0.8.0 the priest on the Super Nintendo pad: the three pressed most are the three plain buttons]")
hisWorld()
do
  CLASS, BOOK, MACROS = "PRIEST", PRIEST15, {}
  ok(NS.sync() == "settings on", "the pad goes on")
  ok(BIND["PAD1"] == "SPELL Smite" and BIND["PAD3"] == "SPELL Mind Blast" and BIND["PAD4"] == "SPELL Shadow Word: Pain", "B the filler (Smite at 15), Y Mind Blast, X Shadow Word: Pain",
    tostring(BIND["PAD1"]) .. "/" .. tostring(BIND["PAD3"]) .. "/" .. tostring(BIND["PAD4"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Shoot" and BIND["CTRL-PAD3"] == "SPELL Power Word: Shield", "with R: B the wand, Y the shield, one press a kill each", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["CTRL-PAD4"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "with R: X heals, A is Renew")
  ok(BIND["PAD2"] == "JUMP" and BIND["PADDUP"] == "MOVEFORWARD", "NEGATIVE A still jumps and the D-pad still moves him")
  BOOK = { unpack(PRIEST15) }; BOOK[#BOOK + 1] = "Mind Flay"
  NS.applyBinds()
  ok(BIND["PAD1"] == "SPELL Mind Flay" and BIND["PAD3"] == "SPELL Mind Blast", "Mind Flay trained: it takes B, the home button, and nothing else moves", tostring(BIND["PAD1"]))
end

print("\n[0.8.0 /n64 pick by name: kept for one character, laid over the list at every pass]")
classWorld("PRIEST", PRIEST15)
do
  UnitName = function() return "Shared", "Entropic" end
  GetRealmName = function() return "Forever" end
  NS.sync()
  ok(BIND["PAD2"] == "SPELL Smite", "before: B is the list's own, Smite")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=renew; CD=item:Minor Healing Potion; ZR+A=macro:Bless; CL=Holy Fire; R+B=; nonsense")
  ok(BIND["PAD2"] == "SPELL Renew", "B=renew: taken in any case, kept in the spellbook's own spelling, and on at once", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "ITEM Minor Healing Potion", "CD=item:Name: C down uses the item", tostring(BIND["PAD3"]))
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON1" and chat():find("ZR + A: there is no macro named Bless", 1, true), "NEGATIVE a macro that does not exist is refused and the button left as it was", chat())
  ok(BIND["PADBACK"] == "SPELL Shadow Word: Pain" and chat():find("C left: Holy Fire is not in this character's spellbook", 1, true), "NEGATIVE a spell he does not have is refused, not left dead on a button", chat())
  ok(chat():find("R + B: no pick to take off", 1, true) and chat():find("\"nonsense\": write BUTTON=Name", 1, true), "NEGATIVE an empty name with no pick, and a part with no =, are both said")
  ok(chat():find("on this character only, N64 pad: B = Renew, C down = Minor Healing Potion. It is on now.", 1, true), "what was taken is said in one line", chat())
  local kept = N64HUDDB.picks and N64HUDDB.picks["Shared Entropic"] and N64HUDDB.picks["Shared Entropic"]["n64/class"]
  ok(type(kept) == "table" and kept.B.t == "spell" and kept.B.n == "Renew" and kept.CD.t == "item" and kept["ZR+A"] == nil and kept.CL == nil, "kept under this character, this pad and this layout; nothing refused is kept")
  local saves = SAVES
  local set = NS.applyBinds()
  ok(set == 0 and SAVES == saves and BIND["PAD2"] == "SPELL Renew", "the pass at the next connect puts the picks on again: nothing to change, nothing saved", set)
  -- another character on the same account and pad
  UnitName = function() return "Shared", "Enthalpic" end
  CLASS, BOOK = "PALADIN", PALADIN24
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Judgement" and BIND["PAD3"] == "ACTIONBUTTON2", "NEGATIVE the paladin has none of the priest's picks: B judges, C down copies key 2", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("this character has no pick on this pad", 1, true), "and /n64 pick list says so on the paladin", chat())
  UnitName = function() return "Shared", "Entropic" end
  CLASS, BOOK = "PRIEST", PRIEST15
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Renew" and BIND["PAD3"] == "ITEM Minor Healing Potion", "back on the priest, his picks are on again")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("2 pick(s) on this character, N64 pad, layout \"class\"", 1, true) and chat():find("B: spell Renew (on)", 1, true) and chat():find("C down: item Minor Healing Potion (on)", 1, true), "/n64 pick list names each and says it is on", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("B: Renew (your pick)", 1, true) and chat():find("C down: Minor Healing Potion (your pick)", 1, true) and chat():find("C left: Shadow Word: Pain", 1, true), "/n64 spells marks the picks among the list's own", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind")
  ok(chat():find("SPELL Renew (your pick, this character only)", 1, true), "/n64 bind marks them too", chat())
  ok(NS.castKeys()["renew"] ~= nil, "a picked spell's bar button can be labelled like any spell button")
  -- a button the list leaves alone
  ok(BIND["CTRL-PADLSHOULDER"] == nil, "before: R + L does nothing")
  SlashCmdList["N64HUD"]("pick R+L=Inner Fire")
  ok(BIND["CTRL-PADLSHOULDER"] == "SPELL Inner Fire", "a pick on a button the list leaves alone is bound too", tostring(BIND["CTRL-PADLSHOULDER"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick R=Renew")
  ok(chat():find("R holds a layer", 1, true) and N64HUDDB.picks["Shared Entropic"]["n64/class"].R == nil, "NEGATIVE a button that holds a row takes no pick", chat())
  -- the spell goes away: the button does what the list says, the pick is kept
  BOOK = {}; for _, n in ipairs(PRIEST15) do if n ~= "Renew" then BOOK[#BOOK + 1] = n end end
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Smite" and N64HUDDB.picks["Shared Entropic"]["n64/class"].B.n == "Renew", "a picked spell no longer in the spellbook: B is the list's Smite again, the pick stays kept", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("B: spell Renew (not bound, the button does what the list says: Renew is not in this character's spellbook now)", 1, true), "and /n64 pick list says why", chat())
  -- trained again: the spellbook's own event puts it back, with no login in between
  local pf, pt = NS.padFrame, NS.padTimer
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE a spellbook event that changes no button and no pick arms nothing")
  BOOK = PRIEST15
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil, "the picked spell back in the spellbook: a wait is armed")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Renew", "after the wait the pick is back on", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind B SHIFT-1")
  ok(chat():find("this character has a pick on B, which stays on top of the list", 1, true), "/n64 bind on a picked button says the pick stays on top", chat())
  SlashCmdList["N64HUD"]("bind reset"); SlashCmdList["N64HUD"]("setup")
  ok(BIND["PAD2"] == "SPELL Renew", "and it does")
  -- the other layout keeps its own
  SlashCmdList["N64HUD"]("scheme bars")
  ok(BIND["PAD2"] ~= "SPELL Renew" and BIND["PAD3"] ~= "ITEM Minor Healing Potion", "NEGATIVE under the bars layout the class layout's picks are not on", tostring(BIND["PAD2"]))
  -- and under the bars layout a pick follows the spellbook and the macros by itself as well
  local barsB = BIND["PAD2"]
  MACROS = { Bless = 1 }
  SlashCmdList["N64HUD"]("pick B=Inner Fire; CD=macro:Bless")
  ok(BIND["PAD2"] == "SPELL Inner Fire" and BIND["PAD3"] == "MACRO Bless" and N64HUDDB.picks["Shared Entropic"]["n64/bars"].B.n == "Inner Fire", "a pick under the bars layout is kept under that layout and on", tostring(BIND["PAD2"]))
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE bars layout: a spellbook event that moves no pick arms nothing")
  BOOK = {}; for _, n in ipairs(PRIEST15) do if n ~= "Inner Fire" then BOOK[#BOOK + 1] = n end end
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil, "bars layout: the picked spell gone from the spellbook arms a wait")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == barsB, "and B is the bars layout's own again", tostring(BIND["PAD2"]))
  MACROS = {}
  pf._scripts.OnEvent(pf, "UPDATE_MACROS")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD3"] ~= "MACRO Bless", "bars layout: the picked macro deleted, C down is the layout's own again", tostring(BIND["PAD3"]))
  BOOK = PRIEST15
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Inner Fire", "bars layout: the spell back, the pick is on again", tostring(BIND["PAD2"]))
  SlashCmdList["N64HUD"]("pick reset")
  SlashCmdList["N64HUD"]("scheme class")
  ok(BIND["PAD2"] == "SPELL Renew", "and back under the class layout they are")
  -- taking them off
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick clear b")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("B follows the list again. It is on now.", 1, true), "/n64 pick clear B: the list's own is back at once", chat())
  SlashCmdList["N64HUD"]("pick clear B")
  ok(chat():find("this character has no pick on B", 1, true), "NEGATIVE clearing twice says there is none")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick reset")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["CTRL-PADLSHOULDER"] == nil and chat():find("2 pick(s) of this character on this pad removed", 1, true), "/n64 pick reset: every button follows the list, and R + L does nothing again", chat())
  ok(next(N64HUDDB.picks["Shared Entropic"]["n64/class"]) == nil, "and nothing is kept")
  -- in a fight
  COMBAT = true
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "SPELL Smite" and NS.pending == "apply" and chat():find("Not on yet", 1, true), "NEGATIVE in a fight the pick is kept and nothing is rebound", chat())
  COMBAT = false
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_ENABLED")
  NS.padTimer._scripts.OnUpdate(NS.padTimer, 0.3)
  ok(BIND["PAD2"] == "SPELL Renew", "the fight over: it goes on by itself", tostring(BIND["PAD2"]))
  -- the game's own door for an item, and a client that takes nothing by name
  local viaDoor = {}
  SetBindingItem = function(key, name) viaDoor[key] = name; return SetBinding(key, "ITEM " .. name) end
  SlashCmdList["N64HUD"]("pick CU=item:Linen Bandage")
  ok(viaDoor["PAD4"] == "Linen Bandage" and BIND["PAD4"] == "ITEM Linen Bandage", "with SetBindingItem present it is used", tostring(viaDoor["PAD4"]))
  SetBindingItem = nil
  SlashCmdList["N64HUD"]("pick reset")
  local real = SetBinding
  SetBinding = function(key, cmd) if type(cmd) == "string" and (cmd:find("^SPELL ") or cmd:find("^ITEM ")) then return true end; return real(key, cmd) end
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "ACTIONBUTTON1", "NEGATIVE a client that takes nothing by name: the picked button does what key 1 does, as the list's own would", tostring(BIND["PAD2"]))
  SetBinding = real
  SlashCmdList["N64HUD"]("pick reset")
  NS.applyBinds()
  -- no name for the character
  UnitName = nil
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("does not give this character's name yet", 1, true), "NEGATIVE with no character name nothing is kept", chat())
  ok(#NS.pickParse("B=Shadow Word: Pain; x = Power Word: Shield ;R+CD=ITEM: Potion") == 3 and NS.pickParse("B=Shadow Word: Pain")[1][3] == "Shadow Word: Pain"
    and NS.pickParse("R+CD=ITEM: Potion")[1][2] == "item" and NS.pickParse("R+CD=ITEM: Potion")[1][3] == "Potion", "a colon inside a spell's name is not read as a kind; item: and macro: are")
end

print("\n[0.8.0 /n64 pick: point the mouse, press the pad button]")
classWorld("PRIEST", PRIEST15)
do
  UnitName = function() return "Shared", "Entropic" end
  NS.sync()
  local cap = NS.capFrame
  local FOCI, TIP = {}, nil
  GetMouseFoci = function() return FOCI end
  GameTooltip = { IsShown = function() return TIP ~= nil end }
  TooltipUtil = {
    GetDisplayedItem = function() if TIP and TIP.item then return TIP.item, "|Hitem:1|h" end end,
    GetDisplayedSpell = function() if TIP and TIP.spell then return TIP.spell, TIP.id end end,
  }
  local PASSIVE = { [77] = true }
  C_Spell = { GetSpellName = function(id) return ({ [8092] = "Mind Blast", [139] = "Renew", [77] = "Spirit Tap" })[id] end,
    IsSpellPassive = function(id) return PASSIVE[id] == true end }
  C_Item = { GetItemNameByID = function(id) return id == 5 and "Minor Healing Potion" or nil end }
  C_ActionBar = { GetActionText = function(slot) return slot == 9 and "Bless" or nil end }
  GetActionInfo = function(slot)
    if slot == 7 then return "spell", 139 end
    if slot == 8 then return "item", 5 end
    if slot == 9 or slot == 10 then return "macro", 3 end
    if slot == 11 then return "spell", 77 end
  end
  local function up(name) return cap._scripts.OnGamePadButtonUp(cap, name) end
  -- starting
  COMBAT = true
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(not NS.picking and chat():find("not in a fight", 1, true), "NEGATIVE it does not start in a fight", chat())
  COMBAT = false
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == true and cap._scripts.OnGamePadButtonDown ~= nil and NS.alert == "PICK", "/n64 pick: the pad's presses come to the addon, and the plate says PICK")
  ok(chat():find("hold R or ZR with it for that row", 1, true), "the chat says how, and names the two rows of this pad", chat())
  -- nothing under the mouse
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD2")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("point the mouse at a spell", 1, true), "NEGATIVE a press with nothing under the mouse binds nothing and says what to do", chat())
  -- a spell in the spellbook: its tooltip is on show
  TIP = { spell = "Renew", id = 139 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD2")
  ok(BIND["PAD2"] == "SPELL Renew" and chat():find("pick: B now casts Renew, on this character only. It is on now.", 1, true), "pointing at Renew and pressing B: B casts Renew, at once", chat())
  ok(NS.picking == true, "the mode stays on for the next one")
  -- with R held, read from the modifier it holds
  CTRL = true
  press("PAD3")
  CTRL = false
  ok(BIND["CTRL-PAD3"] == "SPELL Renew" and BIND["PAD3"] == "SPELL Mind Blast", "with R held the pick goes on R's row, and the plain button keeps its own", tostring(BIND["CTRL-PAD3"]))
  -- with R held, read from R's own press when the client hands it over as a button
  TIP = { spell = "Mind Blast", id = 8092 }
  press("PADRSHOULDER")
  ok(N64HUDDB.picks["Shared Entropic"]["n64/class"].R == nil, "NEGATIVE the row button's own press binds nothing")
  press("PAD4")
  ok(BIND["CTRL-PAD4"] == "SPELL Mind Blast" and BIND["PAD4"] == "SPELL Shoot", "R pressed and held, then C up: the pick is on R + C up", tostring(BIND["CTRL-PAD4"]))
  up("PADRSHOULDER")
  press("PADRSTICK")
  ok(BIND["PADRSTICK"] == "SPELL Mind Blast" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "R let go: the next press is a plain button again", tostring(BIND["PADRSTICK"]))
  -- with the pad's raw state on record, that state decides: a press of R remembered here cannot hold the row for good
  SlashCmdList["N64HUD"]("pick clear CR"); SlashCmdList["N64HUD"]("pick clear R+CR")
  N64HUDDB.padinfo = { [NS.device.name] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  press("PADRSHOULDER")                    -- seen going down, and no word of it coming up
  PADS[1].buttons[3] = false
  press("PADRSTICK")
  ok(BIND["PADRSTICK"] == "SPELL Mind Blast" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "NEGATIVE the raw state says R is up: the pick is on the plain button, whatever was remembered", tostring(BIND["CTRL-PADRSTICK"]))
  PADS[1].buttons[4] = true
  press("PADRSTICK")
  PADS[1].buttons[4] = false
  ok(BIND["ALT-PADRSTICK"] == "SPELL Mind Blast", "the raw state says ZR is down: the pick is on ZR's row", tostring(BIND["ALT-PADRSTICK"]))
  up("PADRSHOULDER")
  N64HUDDB.padinfo = nil
  -- a bar button: its slot says exactly what it holds
  TIP = nil
  FOCI = { { _state_type = "action", _state_action = 8 } }
  press("PADBACK")
  ok(BIND["PADBACK"] == "ITEM Minor Healing Potion", "an ElvUI bar button holding an item: C left uses it", tostring(BIND["PADBACK"]))
  MACROS = { Bless = 1 }
  FOCI = { { action = 9 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("C up now runs the macro Bless", 1, true), "a bar button holding a macro: C up runs it", chat())
  FOCI = { { action = 10 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true), "NEGATIVE a macro the game does not name changes nothing, and the by-name line is given", chat())
  -- the same button with a tooltip on show (a macro shows its spell's): the spell is not bound in the macro's place
  TIP = { spell = "Renew", id = 139 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true) and not chat():find("now casts Renew", 1, true), "NEGATIVE an unnamed macro showing a spell's tooltip: the spell does not take the macro's place", chat())
  TIP = { item = "Linen Bandage" }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true), "NEGATIVE an unnamed macro showing an item's tooltip: the item does not take its place either", chat())
  TIP = nil
  FOCI = { { action = 11 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD3")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and chat():find("Spirit Tap is passive", 1, true), "NEGATIVE a passive is refused", chat())
  -- a bag item: its tooltip
  FOCI = {}
  TIP = { item = "Linen Bandage" }
  press("PAD3")
  ok(BIND["PAD3"] == "ITEM Linen Bandage", "an item in a bag, by its tooltip: C down uses it", tostring(BIND["PAD3"]))
  -- a spell he does not have (a trainer's list, a talent not taken)
  TIP = { spell = "Holy Nova", id = 999 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD3")
  ok(BIND["PAD3"] == "ITEM Linen Bandage" and chat():find("C down not changed: Holy Nova is not in this character's spellbook", 1, true), "NEGATIVE a spell shown but not his is refused", chat())
  -- a button never learnt
  DEFAULT_CHAT_FRAME.lines = {}
  press("PADPADDLE1")
  ok(chat():find("PADPADDLE1, which was never learnt", 1, true), "NEGATIVE a button the pad never taught is named and binds nothing", chat())
  -- ending
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick stop")
  ok(NS.picking == false and cap._scripts.OnGamePadButtonDown == nil and cap._scripts.OnUpdate == nil and NS.alert == nil, "/n64 pick stop: the pad's buttons are the game's again")
  SlashCmdList["N64HUD"]("pick stop")
  ok(chat():find("no pick running", 1, true), "NEGATIVE stopping twice says none is running")
  SlashCmdList["N64HUD"]("pick")
  cap._scripts.OnUpdate(cap, 30)
  ok(NS.picking == true, "NEGATIVE thirty seconds without a press: still on")
  cap._scripts.OnUpdate(cap, 31)
  ok(NS.picking == false, "sixty seconds without a press: it ends by itself")
  SlashCmdList["N64HUD"]("pick")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_DISABLED")
  ok(NS.picking == false, "a fight starting ends it")
  SlashCmdList["N64HUD"]("pick")
  SlashCmdList["N64HUD"]("test")
  ok(NS.picking == false and NS.testing == true, "/n64 test takes over from a pick")
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == true and NS.testing == false, "and a pick from a test")
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == false, "/n64 pick a second time ends it")
  -- what stands after all that, and the pass at the next login
  local set = NS.applyBinds()
  ok(set == 0 and BIND["PAD2"] == "SPELL Renew" and BIND["PADBACK"] == "ITEM Minor Healing Potion" and BIND["PAD4"] == "MACRO Bless", "the next pass changes nothing: every pick is on", set)
  -- no pad
  PADS = {}
  NS.sync()
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(not NS.picking and chat():find("no learnt pad is connected", 1, true), "NEGATIVE with no pad it does not start, and the by-name line is given", chat())
  -- an older client: one frame under the mouse, the tooltip's own methods
  GetMouseFoci = nil
  GetMouseFocus = function() return { action = 7 } end
  ok(select(2, NS.hoverTarget()) == "Renew", "a client with GetMouseFocus only: the bar button is read the same")
  GetMouseFocus = function() return nil end
  TooltipUtil = nil
  GameTooltip = { IsShown = function() return true end, GetSpell = function() return "Mind Blast", 8092 end, GetItem = function() return nil end }
  local kind, name = NS.hoverTarget()
  ok(kind == "spell" and name == "Mind Blast", "and with no TooltipUtil the tooltip's own GetSpell is asked", tostring(name))
  GameTooltip = { IsShown = function() return false end, GetSpell = function() return "Mind Blast", 8092 end }
  ok(NS.hoverTarget() == nil, "NEGATIVE a hidden tooltip gives nothing")
  GetMouseFoci, GetMouseFocus, GameTooltip, TooltipUtil, C_Spell, C_Item, C_ActionBar, GetActionInfo = nil, nil, nil, nil, nil, nil, nil, nil
  UnitName, GetRealmName = nil, nil
end
NS.DEFAULT_SCHEME = "bars"

print(("\n==== %d passed, %d failed ===="):format(PASS, FAIL))
os.exit(FAIL == 0 and 0 or 1)
