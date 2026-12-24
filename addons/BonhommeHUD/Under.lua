-- BonhommeHUD 1.30.0 (23 Dec 2026): Under.lua, your own health and mana bar under your character, wherever the camera is.
-- /bhud under. On the ViewFinity S8 layout, and since 1.38.0 on any screen with /bhud around on (Around.lua).
-- It stays under your feet as the camera moves, and takes a size that blocks neither the other nameplates nor the rest of the
-- screen.
--
-- WHAT THE GAME GIVES (1.60.1.71619). Your own nameplate is the Personal Resource Display, a bar at a fixed place on the
-- screen: this client has no nameplate for you that follows your character, and no call that says where you are on the screen.
-- It keeps your character's head in the middle of the screen, so how far down the feet are is a matter of three things:
--   the zoom          GetCameraZoom gives the zoom you set, in yards
--   what is behind    a ceiling or a wall pushes the camera in, and GetCameraZoom does not tell (its documentation says so)
--   the tilt          no call gives it
-- So: outdoors the bar follows the zoom. Indoors, where the real distance is not known, it takes the place that is right when
-- the ceiling is low; under a high one it stands lower than your feet, never on you. And it is placed for a rather flat camera,
-- so a steep one leaves a gap under the feet.
--
-- WHAT IT COSTS. Ten times a second it reads the zoom and four yes-or-no answers; nothing is written while they stay the same.
-- A script runs on every frame only while the bar is moving, which is about half a second after you zoom.
--
-- IT IS THE GAME'S OWN BAR, moved and dressed: absorbs, the mana a cast will take and a rogue's points stay. Nothing is
-- written into the game's tables, only its frames are told where to stand, so it goes on reading your health in a fight.

local _, ns = ...
local U = { SET = "1.30.0" }
ns.Under = U

local SLOT, FRAME = "Personal Resource Display", "PersonalResourceDisplayFrame"
-- All in units of the 2560 x 1440 canvas of this screen, counted down from its middle.
-- CAMERA: the feet are CAMERA / (zoom + 1) under the middle. In LP's pictures of 22 and 23 Dec they are 54 to 70 with the
-- camera at its furthest (39 yards) and 282 in an inn. 2800 gives 70 and, at LOW yards, 295.
U.CAMERA, U.LOW, U.GAP = 2800, 8.5, 10
-- a Tauren stands taller than the Undead of the pictures. An estimate: no picture of one yet
U.TALL = { Tauren = 1.3 }
U.FLOOR = 394            -- the cooldown icons under it start at 398
U.BUTTON = 320           -- the extra action button, a zone's button and the one to leave a vehicle start at 324, when they show
U.STUN = 122             -- the "you are stunned" icon ends at 118, when it shows
-- its size: three quarters where your character is small, whole from the middle distance on, down to LEAST where room is short
U.FAR, U.LEAST = 0.75, 0.6
local SMALL, LARGE = 70, 180
local EVERY, SPEED = 0.1, 12
local ROWS = { "UtilityCooldownViewer", "EssentialCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }

local st = {}            -- what is going on: points (the game's place), y (ours), top, size, on
local scales = {}        -- frame -> { base = the size the game gave it, wrote = the one we did }
local looping = false

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Number(v) if not Secret(v) and type(v) == "number" and v == v and v >= 0 and v < 1000 then return v end end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function Kit() return Core().S8Frames end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
-- it is to stand under you: the 4K layout is on this screen, or you asked for it (/bhud around on)
local function On() return call(Core().Around or Core().S8Active) == true end
local function Bar() local k, f = Kit(), rawget(_G, FRAME) return k and k.CanPlace(f) and f or nil end
local function Shows(name) local f = rawget(_G, name) return type(f) == "table" and call(f.IsShown, f) == true end
local function Editing() local em = rawget(_G, "EditModeManagerFrame") return type(em) == "table" and call(em.IsEditModeActive, em) == true end

---- the place ----

-- zoom in yards (nil: the game did not say), inside, and which of the things that come and go are up; tall: 1, or more for a
-- taller race; height: the bar's own at full size; room: what your cast bar and swing bars take under it (Near.lua); g: the distances of
-- another screen (Around.lua). Gives how far under the middle its top goes, and its size
function U.Want(zoom, inside, stunned, button, tall, height, room, g)
	g = g or { k = 1, floor = U.FLOOR, button = U.BUTTON, stun = U.STUN }
	if not zoom or inside then zoom = math.min(zoom or U.LOW, U.LOW) end
	local feet = U.CAMERA * g.k * (tall or 1) / (zoom + 1)
	local top, floor = feet + U.GAP * g.k, (button and g.button or g.floor) - (room or 0)
	if stunned then top = math.max(top, g.stun) end
	local size = U.FAR + (1 - U.FAR) * math.min(1, math.max(0, (feet / g.k - SMALL) / (LARGE - SMALL)))
	if top + height * size > floor then
		size = math.max(U.LEAST, math.min(size, (floor - top) / height))
		top = math.min(top, floor - height * size)         -- closer than that the feet come lower than there is room: just above the floor
	end
	return top, size
end

local function Read()
	local zoom, inside = Number(call(rawget(_G, "GetCameraZoom"))), call(rawget(_G, "IsIndoors"))
	return zoom, not Secret(inside) and inside == true
end
local function Goal(f)
	local zoom, inside = Read()
	local _, race = call(rawget(_G, "UnitRace"), "player")
	local base = scales[f] and scales[f].base or 1
	local height = (Number(call(f.GetHeight, f)) or 0) * base
	if height < 10 or height > 90 then height = 34 end
	local stunned, button = Shows("LossOfControlFrame"), Shows("ExtraActionBarFrame") or Shows("ZoneAbilityFrame") or Shows("MainMenuBarVehicleLeaveButton")
	local room = type(ns.Near) == "table" and Number(call(ns.Near.Room)) or 0
	local g = call(Core().S8Active) ~= true and type(ns.Around) == "table" and ns.Around.Ground(height, room, U.LEAST, stunned, button) or nil
	return U.Want(zoom, inside, stunned, button, not Secret(race) and U.TALL[race] or 1, height, room, g)
end

---- the frames: Edit Mode's own calls, the ones it wraps, so it is never told its layout changed ----

local function Scale(f, size)
	if type(f.GetScale) ~= "function" or type(f.SetScale) ~= "function" then return 1 end
	local now, s = tonumber(f:GetScale()) or 1, scales[f]
	if now <= 0 then now = 1 end
	if not s then s = { base = now } scales[f] = s
	elseif math.abs(now - s.wrote) > 0.0005 then s.base = now end          -- the game gave it another size since
	s.wrote = s.base * size
	if math.abs(now - s.wrote) > 0.00005 then (f.SetScaleBase or f.SetScale)(f, s.wrote) end
	return s.wrote
end

local function Put(f, top, size)
	st.top, st.size = top, size
	local scale, ours = Scale(f, size), st.y
	st.y = -top / scale
	if ours then (f.SetPointBase or f.SetPoint)(f, "TOP", UIParent, "CENTER", 0, st.y)          -- the same anchor at another height
	else Kit().SetPoints(f, { { "TOP", "UIParent", "CENTER", 0, st.y } }) end
	for _, v in ipairs(st.rows or {}) do Scale(v, size) end
	if type(ns.Near) == "table" then call(ns.Near.Fit) end          -- the letters on what hangs under it stay as high as its own
end

-- not where we put it, so it is where the game did: that is what it gets back
local function Observe(f)
	local now = Kit().Points(f)
	local p = now[1]
	if not (st.y and #now == 1 and p[1] == "TOP" and p[3] == "CENTER" and p[4] == 0 and math.abs(p[5] - st.y) < 0.05) then st.points, st.y = now, nil end
	st.rows = {}
	for _, name in ipairs(ROWS) do          -- the rows of cooldown icons that hang on it
		local v = rawget(_G, name)
		if Kit().CanPlace(v) and type(v.GetScale) == "function" and select(2, v:GetPoint(1)) == f then st.rows[#st.rows + 1] = v end
	end
end

local function Fault(where, err)
	U.lastError = { where = where, text = tostring(err) }
	st.on = false
	U.frame:Hide()
end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then Fault(where, err) end
	return ok
end

-- may it be written now? Edit Mode and a drag that is not saved yet have it to themselves; and the game may guard a frame in a fight
local function Free(f)
	if Editing() or Kit().Touched(f) then return false end
	if call(InCombatLockdown) ~= true then return true end
	for _, v in ipairs(st.rows or {}) do if call(v.IsProtected, v) == true then return false end end
	return call(f.IsProtected, f) ~= true
end

local function Check()
	if not On() then U.Stop() if type(ns.Near) == "table" then call(ns.Near.Sync) end return end          -- another profile, or another screen
	local f = Bar()
	if not f or not Free(f) then return end
	local top, size = Goal(f)
	if math.abs(top - st.top) > 2 or math.abs(size - st.size) > 0.02 then U.frame:Show() end
end
local function Look()
	if not st.on then looping = false return end
	C_Timer.After(EVERY, Look)
	Guard("reading the zoom", Check)
end

-- a spring that never swings past: it starts and stops softly, and follows a place that is itself moving
local function Spring(x, v, goal, dt)
	local off = x - goal
	local a, e = (v + SPEED * off) * dt, math.exp(-SPEED * dt)
	return goal + (off + a) * e, (v - SPEED * a) * e
end
local function Glide(dt)
	local f = Bar()
	if not st.on or not f or not Free(f) then U.frame:Hide() return end
	local top, size = Goal(f)
	dt = math.min(dt, 0.1)
	local t, s
	t, st.vTop = Spring(st.top, st.vTop or 0, top, dt)
	s, st.vSize = Spring(st.size, st.vSize or 0, size, dt)
	if math.abs(top - t) < 0.3 and math.abs(size - s) < 0.004 and math.abs(st.vTop) < 12 then t, s, st.vTop, st.vSize = top, size, 0, 0 U.frame:Hide() end
	Put(f, t, s)
end

---- the look: the bars, font and colours of your other frames ----

local BACK, FILL = "UI-HUD-CoolDownManager-Bar-BG", "UI-HUD-CoolDownManager-Bar"
local skin = {}          -- on, and per bar what the game had
local function Bars(f)
	local h = type(f.HealthBarsContainer) == "table" and f.HealthBarsContainer.healthBar
	return { health = type(h) == "table" and h or nil, power = f.PowerBar, other = f.AlternatePowerBar }
end
local function RGB(t)
	if type(t) ~= "table" then return end
	local r, g, b = t.r or t[1], t.g or t[2], t.b or t[3]
	if type(r) == "number" and type(g) == "number" and type(b) == "number" then return r, g, b end
end
local function Paint()
	local f = Bar()
	if not skin.on or not f then return end
	local colors = type(ElvUF) == "table" and type(ElvUF.colors) == "table" and ElvUF.colors or {}
	local bars = Bars(f)
	local _, class = call(UnitClass, "player")
	local _, power = call(UnitPowerType, "player")
	local function paint(bar, own, key, game)
		if type(bar) ~= "table" or Secret(key) or not key then return end
		local r, g, b = RGB(type(own) == "table" and own[key] or type(game) == "table" and game[key])
		if r then bar:SetStatusBarColor(r, g, b) end
	end
	paint(bars.health, colors.class, class, RAID_CLASS_COLORS)
	paint(bars.power, colors.power, power)
end
local function DressBar(name, bar, m)
	local k = skin[name]
	if not k then
		k = { bar = bar, hid = {}, fonts = {}, made = {}, color = { bar:GetStatusBarColor() } }
		local tex = bar:GetStatusBarTexture()
		k.fill = type(tex) == "table" and call(tex.GetAtlas, tex) or FILL
		for _, r in ipairs({ bar:GetRegions() }) do if call(r.GetAtlas, r) == BACK then k.hid[#k.hid + 1] = r end end
		for _, t in ipairs({ "TextString", "LeftText", "RightText" }) do
			local s = bar[t]
			local file, size, flags = nil, nil, nil
			if type(s) == "table" and type(s.GetFont) == "function" then file, size, flags = s:GetFont() end
			if file and size then k.fonts[#k.fonts + 1] = { s, file, size, flags } end
		end
		skin[name] = k
		local edge, back = bar:CreateTexture(nil, "BACKGROUND", nil, -8), bar:CreateTexture(nil, "BACKGROUND", nil, -7)
		k.made = { edge, back }
		edge:SetPoint("TOPLEFT", bar, "TOPLEFT", -m.px, m.px)
		edge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", m.px, -m.px)
		back:SetAllPoints(bar)
	end
	k.made[1]:SetColorTexture(unpack(m.border))
	k.made[2]:SetColorTexture(unpack(m.bg))
	for _, t in ipairs(k.made) do t:Show() end
	for _, r in ipairs(k.hid) do r:SetAlpha(0) end
	for _, s in ipairs(k.fonts) do s[1]:SetFont(m.font, s[3], m.outline) end
	if m.tex then bar:SetStatusBarTexture(m.tex) end
	if ns.Soft then call(ns.Soft.Own, bar, k.made, true) end          -- 1.34.0: round ends
end
local function Dress(f)
	local m = type(ns.Swing) == "table" and type(ns.Swing.Media) == "function" and ns.Swing.Media()
	if type(m) ~= "table" then return end
	skin.on = true
	for name, bar in pairs(Bars(f)) do if type(bar) == "table" and type(bar.SetStatusBarTexture) == "function" then DressBar(name, bar, m) end end
	if not skin.hooked and type(hooksecurefunc) == "function" then
		skin.hooked = true
		for _, name in ipairs({ "UpdateHealthColor", "UpdatePowerBar" }) do
			if type(f[name]) == "function" then hooksecurefunc(f, name, function() pcall(Paint) end) end
		end
	end
	Paint()
end
local function Undress()
	if not skin.on then return end
	skin.on = false
	for _, name in ipairs({ "health", "power", "other" }) do
		local k = skin[name]
		if k then
			if ns.Soft then call(ns.Soft.Own, k.bar, k.made, false) end
			for _, t in ipairs(k.made) do t:Hide() end
			for _, r in ipairs(k.hid) do r:SetAlpha(1) end
			for _, s in ipairs(k.fonts) do s[1]:SetFont(s[2], s[3], s[4]) end
			k.bar:SetStatusBarTexture(k.fill)
			if RGB(k.color) then k.bar:SetStatusBarColor(RGB(k.color)) end
		end
	end
end

---- on and off ----

-- a place you saved in Edit Mode before this version: LP asked for the bar under the feet after that, so it is taken over once
local function TakeOver(db)
	if db.underSeen then return end
	db.underSeen = U.SET
	local saved = Kit().Yours(SLOT)
	if saved then Kit().Free(SLOT) end
	call(Core().Out, "your own health and mana bar " .. (saved and "leaves the place you saved in Edit Mode and goes back" or "stands") .. " under your feet, and it follows your zoom now. Indoors it keeps one low place, "
		.. "because the game does not say how close the ceiling pushes the camera. Drag it in Edit Mode and save, and it stays where you put it. /bhud under off stops it.")
end

-- called whenever the 4K layout, or Around.lua, puts the game's own frames in their places: a login, a zone change, Edit Mode opened or closed
local function Begin()
	local f, db = Bar(), DB()
	if not f or not db or U.lastError then return end
	if db.underOff then U.Stop() return end
	if call(Core().S8Active) == true then TakeOver(db) end
	local ok, err = pcall(Dress, f)
	if not ok then U.lookError = tostring(err) end
	if Kit().Touched(f) then return end
	if Kit().Yours(SLOT) then st, scales = {}, {} U.frame:Hide() return end
	Observe(f)
	Scale(f, st.size or 1)          -- the size Edit Mode gave it is known from here on
	local top, size = Goal(f)
	st.on = true
	if Editing() then Put(f, st.top or top, 1)          -- what you drag there has the size Edit Mode knows
	else Put(f, st.top or top, st.top and st.size or size) end
	if not looping then looping = true C_Timer.After(EVERY, Look) end
end
function U.Start() Guard("putting it under you", Begin) return st.on == true end

-- everything as the game had it. forget: you saved a place in Edit Mode, so its place is yours and only the watching ends
function U.Stop(forget)
	local f, had = Bar(), st.points
	U.frame:Hide()
	if f and had and not forget then
		pcall(function()
			for v, s in pairs(scales) do (v.SetScaleBase or v.SetScale)(v, s.base) end
			Kit().SetPoints(f, had)
		end)
	end
	st, scales = {}, {}
	if not forget then pcall(Undress) end
	return had ~= nil and not forget
end

---- /bhud under ----

function U.Line()
	local db = DB()
	if not db then return "your own bar: the settings are not loaded yet" end
	if db.underOff then return "your own bar: where Edit Mode has it (/bhud under on: under your feet, following your zoom)" end
	if not On() then return "your own bar: where Edit Mode has it. Under your feet, following your zoom: /bhud around on, on any screen, or the ViewFinity S8 layout (/bhud s8)" end
	if U.lastError then return "your own bar: stopped this session by a fault while " .. U.lastError.where .. " (" .. U.lastError.text .. ")" end
	if Kit().Yours(SLOT) then return "your own bar: where you saved it in Edit Mode (/bhud under on: back under your feet, following your zoom)" end
	local zoom, inside = Read()
	return ("your own bar: under your feet, zoom %s, %s; its top is %d under the middle of the screen, at %d%% of its size (/bhud under off: back where Edit Mode has it)"):format(
		zoom and ("%.1f"):format(zoom) or "not given by this client", inside and "indoors" or "outdoors", math.floor((st.top or 0) + 0.5), math.floor((st.size or 1) * 100 + 0.5))
end

function U.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then
		db.underOff, U.lastError = nil, nil
		if Kit().Yours(SLOT) then Kit().Free(SLOT) end
		if On() then U.Start() end
		Out(U.Line())
	elseif arg == "off" then
		db.underOff = true
		U.Stop()
		Out(U.Line())
	elseif arg == "" or arg == "status" then Out(U.Line())
	else Out("usage: /bhud under  |  /bhud under on  |  /bhud under off") end
end

U.frame = CreateFrame("Frame")
U.frame:Hide()
U.frame:SetScript("OnUpdate", function(_, dt) Guard("moving it", Glide, dt) end)
