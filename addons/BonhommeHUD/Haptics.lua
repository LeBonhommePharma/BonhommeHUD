-- BonhommeHUD 1.18.0 (16 Dec 2026; written 14 Dec as a draft): Haptics.lua, a signal square for a haptic mouse. OFF BY DEFAULT.
-- The mouse can answer to what the pointer is over and to what happens in the game: not directly, through a small
-- bridge. This file is the game's half of that bridge.
--
-- WHAT IT DOES, and only after "/bhud haptics on":
--   Two small squares in the top-left corner of the screen, a few physical pixels each, above everything else.
--   The left one is the MARKER, always cyan while the module is on: it tells a reader "the signal is here".
--   The right one is the CODE: black when nothing happens, and for a tenth of a second a colour that names an event:
--       red      you point at something you can attack                     (UPDATE_MOUSEOVER_UNIT)
--       green    you point at a friendly player                            (UPDATE_MOUSEOVER_UNIT)
--       magenta  a tooltip opens for an interface element you point at     (GameTooltip OnShow)
--       yellow   a party or raid member falls under the line (35%)         (UNIT_HEALTH)
--       blue     a spell of yours lights up (a proc)                       (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW)
--       white    /bhud haptics test
--   Each colour is all-or-nothing per channel (0 or 255), so a reader survives colour management, scaling and
--   compression: 8 codes, decoded with a threshold, never a shade.
--   A helper on the Mac (helpers/haptics/, its own README) reads those two squares from the screen and asks the
--   mouse for a buzz. The helper is a separate program; this file knows nothing of it.
--
-- WHAT IT NEVER DOES. It sends no input and calls nothing protected: it draws two textures and moves no frame in a
-- fight. It reads no value the client marks secret: a secret health, reaction or name is skipped, never guessed, so in
-- a fight where the client hides an ally's health there is simply no yellow. It has no OnUpdate: one timer per pulse.
-- It takes no mouse clicks (the squares are not mouse-enabled). Off, it creates no frame and registers no event
-- beyond the one it needs to read its setting.
--
-- ISOLATION, as for the other parts: every handler behind pcall; a fault is kept in H.lastError and cannot reach the
-- rest of BonhommeHUD. Settings live in BonhommeHUDDB.haptics.
local ADDON_NAME, ns = ...
ns = ns or {}
local H = {}
ns.Haptics = H

-- the codes: { r, g, b } in 0 or 1, and a priority (a higher one replaces a lower one that is still showing)
local CODES = {
	enemy  = { 1, 0, 0, prio = 3, label = "red: you point at something you can attack" },
	friend = { 0, 1, 0, prio = 2, label = "green: you point at a friendly player" },
	ui     = { 1, 0, 1, prio = 1, label = "magenta: a tooltip for an interface element" },
	ally   = { 1, 1, 0, prio = 5, label = "yellow: a party or raid member under the line" },
	proc   = { 0, 0, 1, prio = 4, label = "blue: a spell of yours lights up" },
	test   = { 1, 1, 1, prio = 6, label = "white: /bhud haptics test" },
}
H.CODES = CODES
H.MARKER = { 0, 1, 1 }            -- cyan; the reader looks for it before reading the code
local ORDER = { "enemy", "friend", "ui", "ally", "proc" }
H.ORDER = ORDER

local HOLD, GAP = 0.10, 0.08      -- a code shows for HOLD seconds, then black for at least GAP before the next one
local THROTTLE = { enemy = 0.25, friend = 0.25, ui = 0.12, ally = 3.0, proc = 1.0 }   -- per source key
H.HOLD, H.GAP, H.THROTTLE = HOLD, GAP, THROTTLE
local DEFAULTS = { on = false, px = 4, low = 35, enemy = true, friend = true, ui = true, ally = true, proc = true }
H.DEFAULTS = DEFAULTS

local st = {
	frame = nil, marker = nil, code = nil,
	showing = nil,        -- name of the code on screen now, or nil (black)
	showingUntil = 0,     -- GetTime() when the code turns black
	readyAt = 0,          -- GetTime() from which a new code may show
	pending = nil,        -- the best code that came while busy
	last = {},            -- source key -> GetTime() of its last pulse
	lastMouse = nil,      -- GUID of the unit last pointed at
	below = {},           -- unit -> true while it is under the line (a crossing pulses once)
	gen = 0,              -- timer generation, so an old timer does nothing after off/on
	sent = {},            -- name -> how many pulses (for /bhud haptics and the tests)
}
H.state = st

local function Now() return date and date("!%Y-%m-%dT%H:%M:%SZ") or nil end
local function Note(where, err) H.lastError = { at = Now(), where = where, text = tostring(err):sub(1, 200) } end
local function Guard(where, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then Note(where, err) end
end

-- this client can hand addons "secret" values, which may be kept but never compared: asked first, always
local function Secret(v)
	if type(issecretvalue) ~= "function" then return false end
	local ok, s = pcall(issecretvalue, v)
	return ok and s == true
end
local function Yes(v) if v == nil or Secret(v) then return nil end return v == true or v == 1 end
local function Num(v) if v == nil or Secret(v) then return nil end return type(v) == "number" and v or nil end
local function Str(v) if v == nil or Secret(v) then return nil end return type(v) == "string" and v ~= "" and v or nil end
local function call(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b = pcall(fn, ...) if ok then return a, b end end
local function T() return (type(GetTime) == "function" and GetTime()) or 0 end

function H.Settings()
	if type(_G.BonhommeHUDDB) ~= "table" then return nil end
	local h = BonhommeHUDDB.haptics
	if type(h) ~= "table" then h = {} BonhommeHUDDB.haptics = h end
	for k, v in pairs(DEFAULTS) do if h[k] == nil or type(h[k]) ~= type(v) then h[k] = v end end
	-- "not (a and b)" and never "a or b": a nan (this client's Lua reads "nan" as a number) fails every comparison,
	-- so it has to fall on the refusing side. 1.16.0 fixed the same thing for the other numbers.
	if not (h.px >= 2 and h.px <= 16) then h.px = DEFAULTS.px end
	if not (h.low >= 10 and h.low <= 90) then h.low = DEFAULTS.low end
	return h
end
local function On() local h = H.Settings() return h and h.on == true end

------------------------------------------------------------------------------------------------ the squares

-- one physical pixel in UIParent's units: the screen is 768 units high at scale 1
function H.PixelUnit()
	local _, ph = call(GetPhysicalScreenSize)
	ph = Num(ph)
	local s = UIParent and Num(call(UIParent.GetEffectiveScale, UIParent)) or 1
	if not ph or ph <= 0 or not s or s <= 0 then return 1 end
	return 768 / (ph * s)
end

local function Paint(tex, rgb)
	if not tex then return end
	tex:SetColorTexture(rgb[1], rgb[2], rgb[3], 1)
	if tex == st.code then st.codeRGB = rgb elseif tex == st.marker then st.markerRGB = rgb end   -- what is on screen, for status and tests
end

function H.Layout()
	local f, h = st.frame, H.Settings()
	if not f or not h then return end
	local side = h.px * H.PixelUnit()
	f:SetSize(side * 2, side)
	st.marker:SetSize(side, side)
	st.code:SetSize(side, side)
	st.side = side
end

local function Build()
	if st.frame then return st.frame end
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetFrameStrata("TOOLTIP")
	f:SetFrameLevel(10000)
	f:EnableMouse(false)
	f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
	local m = f:CreateTexture(nil, "OVERLAY")
	m:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	local c = f:CreateTexture(nil, "OVERLAY")
	c:SetPoint("TOPLEFT", m, "TOPRIGHT", 0, 0)
	st.frame, st.marker, st.code = f, m, c
	Paint(m, H.MARKER)
	Paint(c, { 0, 0, 0 })
	H.Layout()
	return f
end

------------------------------------------------------------------------------------------------ pulses

local Show
local function After(t, fn)
	if not (C_Timer and C_Timer.After) then return end
	local g = st.gen
	C_Timer.After(t, function() if g == st.gen then Guard("timer", fn) end end)
end

local function Black()
	st.showing = nil
	Paint(st.code, { 0, 0, 0 })
	st.readyAt = T() + GAP
	After(GAP, function()
		local p = st.pending
		st.pending = nil
		if p and On() then Show(p) end
	end)
end

Show = function(name)
	local c = CODES[name]
	if not c or not st.frame then return end
	st.showing, st.showingUntil = name, T() + HOLD
	Paint(st.code, c)
	st.sent[name] = (st.sent[name] or 0) + 1
	After(HOLD, function() if st.showing == name then Black() end end)
end

-- ask for one pulse; key throttles one source (a unit, a spell, a tooltip owner)
function H.Pulse(name, key)
	local h = H.Settings()
	if not h or h.on ~= true or not CODES[name] or not st.frame then return false end
	if name ~= "test" and h[name] ~= true then return false end
	local now = T()
	local k = name .. ":" .. tostring(key or "")
	local gap = THROTTLE[name] or 0
	if st.last[k] and now - st.last[k] < gap then return false end
	st.last[k] = now
	if st.showing then
		-- a higher priority replaces what is showing (the reader sees a change of colour, which is a new event)
		if CODES[name].prio > CODES[st.showing].prio then Show(name) return true end
		if not st.pending or CODES[name].prio > CODES[st.pending].prio then st.pending = name end
		return true
	end
	if now < st.readyAt then
		if not st.pending or CODES[name].prio > CODES[st.pending].prio then st.pending = name end
		return true
	end
	Show(name)
	return true
end

------------------------------------------------------------------------------------------------ the sources

local function OnMouseover()
	if not Yes(call(UnitExists, "mouseover")) then st.lastMouse = nil return end
	local guid = Str(call(UnitGUID, "mouseover"))
	if Yes(call(UnitIsUnit, "mouseover", "player")) then return end
	if guid and guid == st.lastMouse then return end      -- the event fires again on the same unit
	st.lastMouse = guid
	local attack = Yes(call(UnitCanAttack, "player", "mouseover"))
	if attack == true then H.Pulse("enemy", guid) return end
	if attack == nil then return end                        -- secret or unknown: no guess
	if Yes(call(UnitIsFriend, "player", "mouseover")) and Yes(call(UnitIsPlayer, "mouseover")) then H.Pulse("friend", guid) end
end

local function Grouped(unit)
	if type(unit) ~= "string" then return false end
	return unit:match("^party%d$") ~= nil or unit:match("^raid%d%d?$") ~= nil
end

local function OnHealth(unit)
	if not Grouped(unit) then return end
	local h = H.Settings()
	local hp, max = Num(call(UnitHealth, unit)), Num(call(UnitHealthMax, unit))
	if not hp or not max or max <= 0 then return end          -- hidden (secret) or unknown: nothing
	if Yes(call(UnitIsDeadOrGhost, unit)) then st.below[unit] = nil return end
	local pct = hp * 100 / max
	if pct < h.low then
		if not st.below[unit] then st.below[unit] = true H.Pulse("ally", unit) end
	elseif pct >= h.low + 10 then
		st.below[unit] = nil                                   -- back up: the next fall pulses again
	end
end

local function OnTooltip(tip)
	if not On() then return end
	local owner = tip and call(tip.GetOwner, tip)
	if not owner or owner == UIParent or owner == WorldFrame then return end   -- a world unit: the mouseover has it
	H.Pulse("ui", tostring(owner))
end

local driver = CreateFrame("Frame")
H.driver = driver
local EVENTS = { "UPDATE_MOUSEOVER_UNIT", "UNIT_HEALTH", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "GROUP_ROSTER_UPDATE" }
H.EVENTS = EVENTS
local hooked = false

local function Listen(want)
	for _, e in ipairs(EVENTS) do
		if want then pcall(driver.RegisterEvent, driver, e) else pcall(driver.UnregisterEvent, driver, e) end
	end
	if want and not hooked and GameTooltip and GameTooltip.HookScript then
		hooked = pcall(GameTooltip.HookScript, GameTooltip, "OnShow", function(tip) Guard("tooltip", OnTooltip, tip) end)
	end
end

local function OnEvent(_, event, a)
	if event == "ADDON_LOADED" then
		if a == ADDON_NAME then
			driver:UnregisterEvent("ADDON_LOADED")
			if On() then H.Start() end
		end
		return
	end
	if not On() then return end
	if event == "UPDATE_MOUSEOVER_UNIT" then OnMouseover()
	elseif event == "UNIT_HEALTH" then OnHealth(a)
	elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then H.Pulse("proc", Num(a) or a)
	elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then H.Layout()
	elseif event == "GROUP_ROSTER_UPDATE" then st.below = {}
	end
end
driver:SetScript("OnEvent", function(...) Guard("event", OnEvent, ...) end)
driver:RegisterEvent("ADDON_LOADED")

function H.Start()
	Build()
	st.frame:Show()
	Paint(st.code, { 0, 0, 0 })
	st.showing, st.pending, st.readyAt = nil, nil, 0
	Listen(true)
end

function H.Stop()
	st.gen = st.gen + 1                     -- every timer still waiting now does nothing
	st.showing, st.pending, st.below, st.lastMouse = nil, nil, {}, nil
	Listen(false)
	if st.frame then st.frame:Hide() end
end

------------------------------------------------------------------------------------------------ /bhud haptics

function H.Lines()
	local h = H.Settings()
	if not h then return { "haptics: still loading" } end
	local ch = {}
	for _, n in ipairs(ORDER) do ch[#ch + 1] = n .. " " .. (h[n] and "on" or "off") end
	local lines = { "haptics: " .. (h.on and "on" or "off (the default)") .. ", squares " .. h.px .. " px in the top-left corner, ally line " .. h.low .. "%" }
	lines[#lines + 1] = "  signals: " .. table.concat(ch, ", ")
	if H.lastError then lines[#lines + 1] = "  last fault: " .. H.lastError.where .. ": " .. H.lastError.text end
	return lines
end

local USAGE = "usage: /bhud haptics on|off|test  |  /bhud haptics enemy|friend|ui|ally|proc on|off  |  /bhud haptics size 2-16  |  /bhud haptics low 10-90"

function H.Command(arg, out)
	local h = H.Settings()
	if not h then out("still loading, try again in a second") return end
	arg = arg or ""
	if arg == "" or arg == "status" then
		for _, l in ipairs(H.Lines()) do out(l) end
		out("the Mac helper reads the squares and buzzes the mouse; nothing here sends a key or a click. Setup: helpers/haptics/README.md")
		return
	end
	if arg == "on" then
		h.on = true H.Start()
		out("haptics on: two small squares in the top-left corner. /bhud haptics test to see them, /bhud haptics off to take them away.")
		return
	end
	if arg == "off" then h.on = false H.Stop() out("haptics off: the squares are gone and no event is read.") return end
	if arg == "test" then
		if not h.on then out("turn it on first: /bhud haptics on") return end
		local seq = { "test", "enemy", "friend", "ui", "ally", "proc" }
		for i, n in ipairs(seq) do
			After((i - 1) * 0.4, function()
				st.last["test:" .. i] = nil
				local c = CODES[n]
				if st.frame then Show(n) end
				out(n .. " -- " .. c.label)
			end)
		end
		return
	end
	local which, v = arg:match("^(%a+)%s+(%S+)$")
	if which and CODES[which] and which ~= "test" and (v == "on" or v == "off") then
		h[which] = v == "on"
		out(which .. " " .. v .. " (" .. CODES[which].label .. ")")
		return
	end
	if which == "size" and tonumber(v) then
		local n = math.floor(tonumber(v))
		if not (n >= 2 and n <= 16) then out("size is 2 to 16 physical pixels") return end      -- nan and inf refused too
		h.px = n H.Layout() out("squares " .. n .. " physical pixels each") return
	end
	if which == "low" and tonumber(v) then
		local n = math.floor(tonumber(v))
		if not (n >= 10 and n <= 90) then out("the line is 10 to 90 percent") return end
		h.low = n st.below = {} out("an ally under " .. n .. "% pulses yellow once, and again after climbing back over " .. (n + 10) .. "%") return
	end
	out(USAGE)
end
