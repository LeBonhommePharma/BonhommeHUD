-- BonhommeHUD 1.38.0 (24 Dec 2026): Around.lua, your own bars under your character on any screen, with or without ElvUI. /bhud around.
-- Through 1.37 they stood there on one 4K screen with the HUD's own ElvUI profile. Now one command does it for everybody:
--   /bhud around on    your health and mana, your cast bar and your swing or wand bars under your character, what is on you beside them
--   /bhud around off   everything back where it was
-- It is on by itself from the first login of somebody new, whose computer has no settings of this addon yet, and one line says what moved
-- and how to put it back. Who had the addon before keeps what they have: nothing moves before they type it, and one line says it is there.
--
-- WHERE THINGS GO is worked out from your own screen, once: at a login, and again when the screen, the interface scale or the game's
-- Edit Mode layout changes. There is one rule for every screen and no list of screens:
--   the feet       your character is a part of the picture, so how far they are under the middle goes with the picture's height (and
--                  with the camera's angle, the setting cameraFov). Under.lua has that distance for one height; here it is scaled
--   the sizes      are the game's own, in the interface scale you chose; Under.lua makes them smaller where the room is short
--   the room       ends at the highest thing that stands under your character: every frame Edit Mode knows and every one ElvUI moves is
--                  asked where it is. One so high that the bars could never pass above it is not counted
--
-- WHAT IT WRITES: the game's switch for your own bar (nameplateShowSelf, off in a new game), whose value from before is kept per
-- character and put back. No ElvUI setting, no Edit Mode layout. What moves the frames is in Under.lua, Near.lua and Effects.lua.

local _, ns = ...
local A = { EVENTS = { "PLAYER_ENTERING_WORLD", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" } }
ns.Around = A

local CANVAS = 1440                    -- the height of the picture that the distances of Under.lua are for
local FURTHEST = 39                    -- yards: the camera at its usual furthest, where the feet are nearest to the middle
local CLEAR = 4                        -- between the bars and what stands under them
local SWITCH = "nameplateShowSelf"
local COMES = { "ExtraActionBarFrame", "ZoneAbilityFrame", "MainMenuBarVehicleLeaveButton" }          -- not there when the room is measured
local OURS = { PersonalResourceDisplayFrame = true, PlayerCastingBarFrame = true, SwingTimerMainHandFrame = true, SwingTimerOffHandFrame = true, SwingTimerRangedFrame = true }

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Number(v) if not Secret(v) and type(v) == "number" and v == v then return v end end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
local function Kit() return Core().S8Frames end
local function Setting(name) return call(type(C_CVar) == "table" and C_CVar.GetCVar or rawget(_G, "GetCVar"), name) end

function A.On() local db = DB() return db ~= nil and db.enabled ~= false and db.around == true end

---- the screen ----

-- left, right, top and bottom of a frame in the screen's units, from the middle of the screen, down is plus
local function Rect(f)
	if type(f) ~= "table" then return end
	local x, y, w, h = call(f.GetRect, f)
	x, y, w, h = Number(x), Number(y), Number(w), Number(h)
	local mine, all = Number(call(f.GetEffectiveScale, f)), Number(call(UIParent.GetEffectiveScale, UIParent))
	local W, H = Number(call(UIParent.GetWidth, UIParent)), Number(call(UIParent.GetHeight, UIParent))
	if not (x and y and w and h and mine and all and W and H) or all <= 0 then return end
	local k = mine / all
	return x * k - W / 2, (x + w) * k - W / 2, H / 2 - (y + h) * k, H / 2 - y * k
end

-- how much farther apart things are in this picture than in the one the distances are for
local function Factor()
	local H, fov = Number(call(UIParent.GetHeight, UIParent)) or CANVAS, tonumber(Setting("cameraFov"))
	return H / CANVAS * (fov and fov > 0 and fov < 180 and math.tan(math.rad(45)) / math.tan(math.rad(fov / 2)) or 1)
end

-- ElvUI keeps an empty frame for what may come (the button to leave a vehicle, a zone's button): only one with something in it counts
local function Filled(f)
	if type(f) ~= "table" or call(f.IsVisible, f) ~= true then return false end
	for _, list in ipairs({ { pcall(f.GetChildren, f) }, { pcall(f.GetRegions, f) } }) do
		for i = 2, list[1] and #list or 0 do if call(list[i].IsVisible, list[i]) == true then return true end end
	end
	return false
end

-- { left, right, top, bottom, whether it shows now } of all that has a place on the screen: what the game's Edit Mode places, and what ElvUI does
local function Others()
	local out = {}
	local function add(f, there)
		if type(f) ~= "table" or type(f.GetRect) ~= "function" or OURS[call(f.GetName, f) or ""] or ns.Near and call(ns.Near.Takes, f) == true then return end
		local l, r, t, b = Rect(f)
		if l and r > l and b > t then out[#out + 1] = { l, r, t, b, there } end
	end
	local em = rawget(_G, "EditModeManagerFrame")
	for _, f in ipairs(type(em) == "table" and type(em.registeredSystemFrames) == "table" and em.registeredSystemFrames or {}) do
		if type(f) == "table" then add(f, call(f.IsVisible, f) == true) end
	end
	local e = type(ElvUI) == "table" and ElvUI[1]
	for name, h in pairs(type(e) == "table" and type(e.CreatedMovers) == "table" and e.CreatedMovers or {}) do
		if type(h) == "table" and name ~= "ElvUF_PlayerCastbarMover" then add(h.parent, Filled(h.parent)) end
	end
	return out
end

local st = {}          -- k, half the bar's width, others: the screen as it was measured

function A.Measure()
	local f = rawget(_G, "PersonalResourceDisplayFrame")
	st = { k = Factor(), half = st.half or 100, others = Others() }
	local w, s = type(f) == "table" and Number(call(f.GetWidth, f)), type(f) == "table" and Number(call(f.GetScale, f))
	if w and s and w * s > 20 and not A.running then st.half = w * s / 2 end          -- while it runs its size is ours, not the one it has
	return st
end

-- for Under.lua: the distances on this screen. height, room: what your own bar takes, and what hangs under it; least: the smallest it
-- gets; stunned, button: which of the things that come and go are up
function A.Ground(height, room, least, stunned, button)
	local U = ns.Under
	if not st.k then A.Measure() end
	local H = Number(call(UIParent.GetHeight, UIParent)) or CANVAS
	local need = U.CAMERA * st.k / (FURTHEST + 1) + U.GAP * st.k + height * least + room + CLEAR          -- above that they never fit
	local floor = H / 2
	local function under(l, r, t) if l and l < st.half and r > -st.half and t >= need and t < floor then floor = t end end
	for _, o in ipairs(st.others) do if o[5] then under(o[1], o[2], o[3]) end end
	if button then
		for _, name in ipairs(COMES) do
			local f = rawget(_G, name)
			if type(f) == "table" and call(f.IsShown, f) == true then under(Rect(f)) end
		end
	end
	local stun = 0
	if stunned then stun = select(4, Rect(rawget(_G, "LossOfControlFrame"))) or 0 end
	return { k = st.k, floor = floor - CLEAR, button = floor - CLEAR, stun = stun > 0 and stun + CLEAR or 0 }
end

-- for Effects.lua and Near.lua: how wide the space left (-1) or right (1) of your own bar is, up to the nearest frame beside where it may
-- stand, one that is not there yet too (your target's)
function A.Side(way)
	if not st.k then A.Measure() end
	local U, W, H = ns.Under, Number(call(UIParent.GetWidth, UIParent)) or 2560, Number(call(UIParent.GetHeight, UIParent)) or CANVAS
	local high, low, edge = U.CAMERA * st.k / (FURTHEST + 1), U.CAMERA * st.k / (U.LOW + 1) + 2 * U.GAP * st.k, W / 2
	for _, o in ipairs(st.others) do
		local near = way < 0 and -o[2] or o[1]          -- its edge toward the middle
		if near >= st.half and near < edge and o[4] > high and o[3] < low then edge = near end
	end
	return edge - st.half - 2 * 6          -- as far from that frame as the row is from your own bar
end

---- the game's switch for your own bar ----

local function Switch(on)
	local db, key = DB(), call(Core().Key)
	if not db or not key then return end
	db.aroundWas = type(db.aroundWas) == "table" and db.aroundWas or {}
	local now, was = Setting(SWITCH), db.aroundWas[key]
	local set = type(C_CVar) == "table" and C_CVar.SetCVar or rawget(_G, "SetCVar")
	if on and was == nil and now ~= nil then
		db.aroundWas[key] = tostring(now)
		if tostring(now) ~= "1" then call(set, SWITCH, "1") end
	elseif not on and was ~= nil then
		if tostring(now) ~= was then call(set, SWITCH, was) end
		db.aroundWas[key] = nil
	end
end

---- on and off ----

local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then A.lastError = { where = where, text = tostring(err) } end
	return ok
end

local function Put()
	local active = call(Core().S8Active) == true          -- the 4K layout has them there already, its own way
	if call(InCombatLockdown) == true then A.frame:RegisterEvent("PLAYER_REGEN_ENABLED") return end
	if A.On() then
		Switch(true)
		if not active then A.Measure() end
		A.running = true
		if active then return end
		if Kit() and type(Kit().Hook) == "function" then Kit().Hook() end
		if ns.Under then call(ns.Under.Start) end
		if ns.Near then call(ns.Near.Sync) end
		if A.due then call(A.News) end
	else
		local was = A.running
		A.running = nil
		if was and not active then
			if ns.Under then call(ns.Under.Stop) end
			if ns.Near then call(ns.Near.Sync) end
		end
		Switch(false)
	end
end
function A.Sync() Guard("placing your bars", Put) end
-- Edit Mode was opened or closed, or loaded a layout
function A.Again() if A.On() or A.running then A.Sync() end end

---- /bhud around ----

function A.Line()
	local db = DB()
	if not db then return "your bars under your character: the settings are not loaded yet" end
	if call(Core().S8Active) == true then return "your bars under your character: on, a part of the 4K layout of this screen" end
	if not A.On() then return "your bars under your character: off. /bhud around on puts your health, mana, cast and swing bars there, on any screen" end
	if A.lastError then return "your bars under your character: a fault while " .. A.lastError.where .. " (" .. A.lastError.text .. ")" end
	local f = rawget(_G, "PersonalResourceDisplayFrame")
	if type(f) ~= "table" then return "your bars under your character: this client has no bar of your own to put there" end
	if call(f.IsShown, f) ~= true and call(InCombatLockdown) ~= true then
		return "your bars under your character: on, but the game hides your own bar now. Edit Mode, Personal Resource Display, says when it shows"
	end
	return "your bars under your character: on (/bhud around off: everything back where it was)"
end

function A.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" or arg == "off" then
		if call(Core().S8Active) == true then Out(A.Line() .. ". Nothing changed") return end
		if arg == "on" and db.enabled == false then Out("/bhud revert has switched this addon off. /bhud apply first, then /bhud around on") return end
		db.around, db.aroundNews, A.lastError = arg == "on" or nil, true, nil
		if arg == "on" and Kit() and Kit().Yours("Personal Resource Display") then Kit().Free("Personal Resource Display") end          -- a place you saved for it: you asked for this one now
		A.Sync()
		Out(call(InCombatLockdown) == true and "your bars under your character: " .. arg .. " when this fight ends" or A.Line())
	elseif arg == "" or arg == "status" then Out(A.Line())
	else Out("usage: /bhud around  |  /bhud around on  |  /bhud around off") end
end

-- once: to somebody new, what moved, as soon as it has (a login in a fight waits for its end); to who does not have it, that it exists
function A.News()
	local db = DB()
	if not db or db.enabled == false or db.aroundNews or call(Core().S8Active) == true then return end
	if db.around and not (A.running and type(rawget(_G, "PersonalResourceDisplayFrame")) == "table") then return end
	db.aroundNews = true
	call(Core().Out, db.around and "your health, mana, cast and swing bars stand under your character now, what is on you and your cooldown icons beside them. /bhud around off puts everything back."
		or "your health, mana, cast and swing bars can stand under your character: /bhud around on. /bhud around off puts everything back.")
end

A.frame = CreateFrame("Frame")
for _, e in ipairs(A.EVENTS) do A.frame:RegisterEvent(e) end
A.frame:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event) end
	C_Timer.After(event == "PLAYER_REGEN_ENABLED" and 0 or 2, function()          -- once the frames have their places
		local db, key = DB(), call(Core().Key)
		if A.On() or A.running or db and type(db.aroundWas) == "table" and key and db.aroundWas[key] ~= nil then A.Sync() end
	end)
	if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(12, function() A.due = true Guard("saying what is new", A.News) end) end
end)
