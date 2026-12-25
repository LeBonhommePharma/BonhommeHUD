-- BonhommeHUD 1.32.0 (23 Dec 2026): Near.lua, your cast bar and your swing and wand bars right under your own bar. /bhud near.
-- On the ViewFinity S8 layout, where that bar stands under your feet (Under.lua), and since 1.38.0 wherever /bhud around on puts it there.
-- So what you cast and when you swing stands where your eyes are, not down at the unit frames.
--
-- WHAT IT DOES. ElvUI's cast bar hangs from your own bar's bottom edge, as wide as it and as high as your ElvUI profile has it,
-- icon, name, ticks and colours as they are. Under it come the swing and wand bars (Swing.lua places itself by N.Spot), and
-- while you are not casting they close the gap. All of it follows your own bar, wherever that goes and whatever its size.
--
-- THE LETTERS on all of them are as high as those on your own bar. That size is the game's own, read from the text on that bar, and it shrinks with the bar as you zoom out; ElvUI's cast bar
-- and the swing bars had one size at every zoom, the cast bar the one of your unit frames.
--
-- WHAT IT TOUCHES. The two anchors of ElvUI's cast bar and the size of its two texts while you play, nothing else: not its settings, not its mover, not the
-- frame it hangs in, which stays in its corner and still tells where ElvUI wants the bar. ElvUI writes those anchors itself at
-- each update (Configure_Castbar), so this file looks again right after it does, and after each font ElvUI gives them. /bhud near off
-- puts all of it back.
-- WITHOUT ELVUI (1.38.0) it is the game's own cast bar, in its own look and height, as wide as your own bar. The game places that one anew
-- at each cast (its lower frames are stacked by a container) and at each Edit Mode layout: right after it has, the bar is hung under yours
-- again, and what the game wrote is kept, for /bhud near off. Locked to your unit frame in Edit Mode, or while Edit Mode is open, it is left alone.
-- A cast bar is no protected frame, so it may move in a fight. Nothing here runs on every frame.

local _, ns = ...
local N = { EVENTS = { "PLAYER_ENTERING_WORLD" } }
ns.Near = N

local FRAME = "PersonalResourceDisplayFrame"
N.GAP, N.BETWEEN = 4, 2          -- under your own bar; between one bar and the next
local st = {}                    -- at: the place and size ElvUI gave the cast bar; tall: the height it takes with its border; why: what is in the way
local hooked = false

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d, e = pcall(f, ...)
	if ok then return a, b, c, d, e end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Number(v) if not Secret(v) and type(v) == "number" and v == v then return v end end
local function Core() return type(ns.Core) == "table" and ns.Core or {} end
local function DB() local db = call(Core().DB) return type(db) == "table" and db or nil end
local function UF() local e = type(ElvUI) == "table" and ElvUI[1] return type(e) == "table" and type(e.UnitFrames) == "table" and e.UnitFrames or nil end
local function CastBar()
	local p = rawget(_G, "ElvUF_Player")
	local c = type(p) == "table" and p.Castbar
	return type(c) == "table" and type(c.SetPoint) == "function" and type(c.GetPoint) == "function" and c or nil
end

-- without ElvUI's: the game's
local function GameBar()
	local c = rawget(_G, "PlayerCastingBarFrame")
	return not CastBar() and type(c) == "table" and type(c.SetPoint) == "function" and type(c.ClearAllPoints) == "function" and type(c.GetPoint) == "function" and c or nil
end

-- your own bar, where it stands under you
function N.Own()
	local k, f, db = Core().S8Frames, rawget(_G, FRAME), DB()
	return db and db.enabled ~= false and k and k.CanPlace(f) and call(Core().Around or Core().S8Active) == true and f or nil          -- enabled is false after /bhud revert
end
-- the same, when the bars are to hang from it
function N.Spot()
	local db = DB()
	return db and not db.nearOff and N.Own() or nil
end

-- where ElvUI has it: beside its icon, in the holder that its mover carries. nil and why, when it is not there
local function Read(cb)
	local h = cb.Holder
	if type(h) ~= "table" then return nil, "this ElvUI builds it another way" end
	local n, at, rel, to, x, y = call(cb.GetNumPoints, cb), call(cb.GetPoint, cb, 1)
	if Secret(n) or Secret(at) or Secret(rel) or not Number(x) or not Number(y) or type(at) ~= "string" then return nil, "the game does not say where it is" end
	if n ~= 1 or rel ~= h then return nil, "it lies over your unit frame, as set in ElvUI" end
	local w, t, hw, ht = Number(call(cb.GetWidth, cb)), Number(call(cb.GetHeight, cb)), Number(call(h.GetWidth, h)), Number(call(h.GetHeight, h))
	if not (w and t and hw and ht) or w < 20 or t < 4 then return nil, "it has no size yet" end
	local left = at:find("RIGHT") and hw - w + x or x
	return { at = at, rel = rel, to = to, x = x, y = y, w = w, h = t, left = left, right = hw - w - left, top = ht - t - y, tall = ht }
end

local function Guarded(cb) return call(InCombatLockdown) == true and call(cb.IsProtected, cb) == true end

---- the letters ----

local theirs, writing = {}, false          -- text -> the font, size and outline ElvUI gave it last
-- how high the letters on your own bar are, in the screen's units, to the half unit: a slow zoom then writes a size five times, not at each step
local function High(own)
	local h = type(own.HealthBarsContainer) == "table" and own.HealthBarsContainer.healthBar
	for _, bar in ipairs({ type(h) == "table" and h or {}, type(own.PowerBar) == "table" and own.PowerBar or {} }) do
		for _, k in ipairs({ "LeftText", "RightText", "TextString" }) do
			local s = bar[k]
			local _, size = nil, nil
			if type(s) == "table" then _, size = call(s.GetFont, s) end
			local mine, all = Number(call(own.GetEffectiveScale, own)), Number(call(UIParent.GetEffectiveScale, UIParent))
			if Number(size) and size > 0 and mine and all and all > 0 then return math.max(5, math.floor(size * mine / all * 2 + 0.5) / 2) end
		end
	end
end
local function Write(s, file, size, flags)
	writing = true
	call(s.SetFont, s, file, size, flags)
	writing = false
end
-- all of them as high as those; a cast bar that is not there, or a text the game does not tell of, keeps its size
local function Letters(again)
	local own, cb = N.Own() and N.Spot(), CastBar()
	local high = own and High(own) or nil
	if high == st.high and not again then return end
	st.high = high
	if cb then
		local mine, all = Number(call(cb.GetEffectiveScale, cb)), Number(call(UIParent.GetEffectiveScale, UIParent))
		local scale = mine and all and all > 0 and mine > 0 and mine / all or 1
		for _, k in ipairs({ "Text", "Time" }) do
			local s = cb[k]
			if type(s) == "table" and type(s.GetFont) == "function" and type(s.SetFont) == "function" then
				if not theirs[s] then
					local file, size, flags = call(s.GetFont, s)
					if file ~= nil and Number(size) and not Secret(file) then
						theirs[s] = { file, size, flags }
						-- whichever way ElvUI writes it again (an update, its font settings), that is the one to go back to
						if type(hooksecurefunc) == "function" then
							call(hooksecurefunc, s, "SetFont", function(_, f, z, o) if not writing and theirs[s] then theirs[s] = { f, z, o } call(Letters, true) end end)
						end
					end
				end
				local t = theirs[s]
				if t and (high or t.ours) then Write(s, t[1], high and high / scale or t[2], t[3]) t.ours = high ~= nil end
			end
		end
	end
	local sw = ns.Swing
	if type(sw) == "table" then call(sw.Fit, high) end
end
-- called while your own bar changes its size with the zoom (Under.lua)
function N.Fit() local ok, err = pcall(Letters) if not ok then N.lastError = { where = "matching the letters", text = tostring(err) } end end
function N.High() local own = N.Spot() return own and High(own) or nil end

local function Back(cb)
	local at = st.at
	st.at = nil
	if not at then return end
	cb:ClearAllPoints()
	cb:SetPoint(at.at, at.rel, at.to, at.x, at.y)
	cb:SetSize(at.w, at.h)
end

---- frames the game itself places: its own cast bar, and its rows of cooldown icons ----

local kept = {}          -- frame -> on; points, w, h, scale: how the game has it
local function Restores(f) return f.SetPointBase or f.SetPoint, f.ClearAllPointsBase or f.ClearAllPoints, f.SetScaleBase or f.SetScale end
-- hang(f) puts it in our place, now and right after each time the game has put it in its own
local function Keep(f, hang, level)
	local k = kept[f] or {}
	kept[f] = k
	k.hang, k.level = hang, level or nil
	if k.on then hang(f) return end
	k.on, k.points, k.w, k.h, k.scale = true, {}, Number(call(f.GetWidth, f)), Number(call(f.GetHeight, f)), Number(call(f.GetScale, f)) or 1
	for i = 1, Number(call(f.GetNumPoints, f)) or 0 do k.points[i] = { f:GetPoint(i) } end
	if not k.hooked and type(hooksecurefunc) == "function" then
		k.hooked = true
		hooksecurefunc(f, "ClearAllPoints", function() if k.on then k.points = {} end end)
		hooksecurefunc(f, "SetPoint", function(_, ...)
			if not k.on then return end
			k.points[#k.points + 1] = { ... }
			N.Guard("following the game", function() if N.Spot() then k.hang(f) end end)
		end)
	end
	hang(f)
end
local function Release(f)
	local k = kept[f]
	if not k or not k.on then return end
	k.on = nil
	local set, clear, size = Restores(f)
	clear(f)
	for _, p in ipairs(k.points) do set(f, unpack(p)) end
	if k.sized and k.w and k.h then f:SetSize(k.w, k.h) end
	if k.scaled then size(f, k.scale) k.scaled = nil end
end

local TEXT, OUT = 12, 2          -- the game's cast bar has its text in a box this far under it, and a frame this far around it
local function HangCast(cb)
	local own, k, s = N.Spot(), kept[cb], Number(call(cb.GetScale, cb)) or 1
	if s <= 0 then s = 1 end
	local set, clear = Restores(cb)
	local y = -(N.GAP / s + OUT)
	k.sized, k.tall = true, (OUT + (Number(call(cb.GetHeight, cb)) or 11) + TEXT) * s
	clear(cb)
	set(cb, "TOPLEFT", own, "BOTTOMLEFT", 0, y)
	set(cb, "TOPRIGHT", own, "BOTTOMRIGHT", 0, y)
end
local function Editing() local em = rawget(_G, "EditModeManagerFrame") return type(em) == "table" and call(em.IsEditModeActive, em) == true end
local function Later(f) if Guarded(f) then N.frame:RegisterEvent("PLAYER_REGEN_ENABLED") return true end end
local function GameCast()
	local cb, own = GameBar(), N.Spot()
	if not cb then return false end
	if own and (cb.attachedToPlayerFrame == true or Editing()) then st.why = "it is locked to your unit frame in Edit Mode" own = nil end
	if Later(cb) then return true end
	if own then Keep(cb, HangCast) else Release(cb) end
	return true
end
local function GameTall() local cb = GameBar() local k = cb and kept[cb] return k and k.on and k.tall or nil end

-- the cooldown icons stand in a stack over the action bars in the game's own layout, where these bars go: right of your own bar instead,
-- the large row beside it, the small one under that and the timed ones over it, no wider than the room there. A row you placed in Edit Mode
-- is yours, and on the 4K layout they are where that has them
local ROWS = { "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer" }
function N.Takes(f)
	if not N.Spot() or call(Core().S8Active) == true or type(f) ~= "table" then return false end
	for _, name in ipairs(ROWS) do if f == rawget(_G, name) then return kept[f] ~= nil and kept[f].on == true and not kept[f].level or call(f.IsInDefaultPosition, f) == true end end
	return false
end

-- a row you hung beside your own bar in Edit Mode: that window's magnets hold it by an edge or a corner, so icons higher than the bar stand off its middle
-- (three units too high on LP's screen, 23 Dec). It keeps its side and its distance and comes level with the bar, on the screen alone. One over the
-- bar, under it, or past its corner is where you want it
local function Span(f)
	local l, b, w, h = call(f.GetRect, f)
	local s = Number(call(f.GetEffectiveScale, f))
	if Number(l) and Number(b) and Number(w) and Number(h) and s and s > 0 then return l * s, b * s, (l + w) * s, (b + h) * s, s end
end
local function Up(f, own)
	local l, b, r, t, s = Span(f)
	local L, B, R, T = Span(own)
	if not s or not T then return 0 end
	local x, y = (l + r) / 2, (b + t) / 2
	local Y = (B + T) / 2
	return (x < L or x > R) and (y > B and y < T or Y > b and Y < t) and (Y - y) / s or 0          -- the middle of one is beside the other
end
local function Level(f)
	local own, k, set, clear = N.Spot(), kept[f], Restores(f)
	if not own or Later(f) then return end
	clear(f)
	for _, p in ipairs(k.points) do set(f, unpack(p)) end
	local up, now = Up(f, own), {}
	if up == 0 or select(2, call(f.GetPoint, f, 1)) ~= own then return end
	for i = 1, Number(call(f.GetNumPoints, f)) or 0 do now[i] = { f:GetPoint(i) } now[i][5] = (now[i][5] or 0) + up end
	clear(f)
	for _, p in ipairs(now) do set(f, unpack(p, 1, 5)) end
end
local function Hangs(f, own)
	local k = kept[f]
	local p = k and k.on and k.level and k.points[1]
	if p then return p[2] == own or p[2] == FRAME end
	return own ~= nil and select(2, call(f.GetPoint, f, 1)) == own
end
local sized = {}
local function Follow(f)          -- another size of either: level again
	if sized[f] or type(f.HookScript) ~= "function" then return end
	sized[f] = true
	call(f.HookScript, f, "OnSizeChanged", function()
		for row, k in pairs(kept) do if k.on and k.level and (row == f or f == N.Own()) then N.Guard("levelling the cooldown icons", Level, row) end end
	end)
end
local function Rows()
	local first, room = rawget(_G, ROWS[1]), type(ns.Around) == "table" and Number(call(ns.Around.Side, 1)) or 0
	local wide = 0
	for _, name in ipairs(ROWS) do local f = rawget(_G, name) if N.Takes(f) then wide = math.max(wide, (Number(call(f.GetWidth, f)) or 0) * (kept[f] and kept[f].on and kept[f].scale or Number(call(f.GetScale, f)) or 1)) end end
	local fit = wide > 0 and math.max(ns.Under and ns.Under.LEAST or 0.6, math.min(1, room / wide)) or 1
	for i, name in ipairs(ROWS) do
		local f = rawget(_G, name)
		local ours = N.Takes(f) and not Editing()
		local level = type(f) == "table" and not ours and not Editing() and N.Spot() ~= nil and Hangs(f, N.Spot())
		if type(f) == "table" and type(f.SetPoint) == "function" and (ours or level or kept[f] and kept[f].on) and not Later(f) then
			if kept[f] and kept[f].on and (kept[f].level or false) ~= level then Release(f) end
			if level then
				Keep(f, Level, true)
				Follow(f) Follow(N.Spot())
			elseif ours then
				Keep(f, function()
					local own, set, clear, size = N.Spot(), Restores(f)
					local beside = type(own.HealthBarsContainer) == "table" and own.HealthBarsContainer or own          -- not the bar itself: Under.lua gives what hangs on that its size
					kept[f].scaled = true
					size(f, kept[f].scale * fit)
					clear(f)
					if i == 1 or not N.Takes(first) then set(f, "TOPLEFT", beside, "TOPRIGHT", 6, 0)
					elseif i == 2 then set(f, "TOPLEFT", first, "BOTTOMLEFT", 0, -2)
					else set(f, "BOTTOMLEFT", first, "TOPLEFT", 0, 2) end
				end)
			else Release(f) end
		end
	end
end

-- the cast bar where it belongs now. fresh: ElvUI has just written its place, so what is there is ElvUI's
local function Cast(fresh)
	local cb, own = CastBar(), N.Spot()
	st.why = nil
	if not cb then st.at = nil if not GameCast() then st.why = "no cast bar was found" end return end
	if fresh then st.at = nil end
	if own == nil and st.at == nil then return end
	if Guarded(cb) then N.frame:RegisterEvent("PLAYER_REGEN_ENABLED") return end
	if not own then Back(cb) return end
	if st.at then return end          -- there already: it hangs from your own bar and moves with it
	local at, why = Read(cb)
	if not at then st.why = why return end
	st.at = at
	local px = 1
	local m = type(ns.Swing) == "table" and call(ns.Swing.Media)
	if type(m) == "table" and Number(m.px) then px = m.px end
	-- your own bar's border lies outside it, the holder's inside: one pixel wider, so the edges meet
	cb:ClearAllPoints()
	cb:SetPoint("TOPLEFT", own, "BOTTOMLEFT", at.left - px, -(N.GAP + at.top))
	cb:SetPoint("TOPRIGHT", own, "BOTTOMRIGHT", px - at.right, -(N.GAP + at.top))
end

local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then N.lastError = { where = where, text = tostring(err) } end
	return ok
end
N.Guard = Guard

local function Hook()
	local uf = UF()
	if hooked or not uf or type(uf.Configure_Castbar) ~= "function" or type(hooksecurefunc) ~= "function" then return end
	hooked = true
	hooksecurefunc(uf, "Configure_Castbar", function(_, frame) if frame ~= nil and frame == rawget(_G, "ElvUF_Player") then Guard("following ElvUI", Cast, true) end end)
end

-- called when the 4K layout comes or goes, at a login and by the command
function N.Sync()
	Guard("placing your cast bar", function() Hook() Cast(false) end)
	Guard("placing the cooldown icons", Rows)
	local sw = ns.Swing
	if type(sw) == "table" and type(sw.Place) == "function" then Guard("placing the swing bars", sw.Place) end
	Guard("matching the letters", Letters, true)
	if type(ns.Effects) == "table" then call(ns.Effects.Sync) end          -- what else stands by your own bar comes and goes with it
end

-- how far the swing bars stand under the first place, now: under the cast bar while it shows
function N.Lift()
	local tall = st.at and st.at.tall or GameTall()
	if not tall then return 0 end
	local cb = CastBar() or GameBar()
	local shown = cb and call(cb.IsShown, cb)
	return not Secret(shown) and shown == true and tall + N.BETWEEN or 0
end
-- the height all of it may take under your own bar (Under.lua leaves that much room above the cooldown icons)
function N.Room()
	if not N.Spot() then return 0 end
	local swing = type(ns.Swing) == "table" and call(ns.Swing.Room) or 0
	local cast = st.at and st.at.tall or GameTall() or 0
	if cast + swing == 0 then return 0 end
	return N.GAP + cast + swing + (cast > 0 and swing > 0 and N.BETWEEN or 0)
end

---- /bhud near ----

function N.Line()
	local db = DB()
	if not db then return "cast bar and swing bars: the settings are not loaded yet" end
	if db.nearOff then return "cast bar and swing bars: in their own places (/bhud near on: right under your own bar)" end
	if call(Core().Around or Core().S8Active) ~= true then return "cast bar and swing bars: in their own places. Under your own bar: /bhud around on, on any screen, or the ViewFinity S8 layout (/bhud s8)" end
	if N.lastError then return "cast bar and swing bars: a fault while " .. N.lastError.where .. " (" .. N.lastError.text .. ")" end
	if not N.Spot() then return "cast bar and swing bars: in their own places, your own bar was not found" end
	return ((st.at or GameTall()) and "cast bar and swing bars: right under your own bar" or "swing bars right under your own bar; the cast bar stays in its place, " .. (st.why or "it was not looked at yet"))
		.. " (/bhud near off: back in their own places)"
end
function N.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then db.nearOff, N.lastError = nil, nil N.Sync() Out(N.Line())
	elseif arg == "off" then db.nearOff = true N.Sync() Out(N.Line())
	elseif arg == "" or arg == "status" then Out(N.Line())
	else Out("usage: /bhud near  |  /bhud near on  |  /bhud near off") end
end

-- once, at the first login with 1.32.0: what is new on the screen and how to stop each piece
local function News()
	local db = DB()
	if not db or db.enabled == false or db.news == "1.32.0" then return end
	db.news = "1.32.0"
	local new, off = {}, {}
	local function add(text, word) new[#new + 1] = text off[#off + 1] = "/bhud " .. word .. " off" end
	add("combat text on yourself", "text")
	if N.Spot() and call(Core().S8Active) == true then add("your own effects left of your own bar", "effects") add("your cast bar and swing bars under it", "near") end
	add("a faded icon for the buff a friend is missing", "missing")
	call(Core().Out, "new here: " .. table.concat(new, ", ") .. ". To stop one: " .. table.concat(off, ", ") .. ".")
end

N.frame = CreateFrame("Frame")
for _, e in ipairs(N.EVENTS) do N.frame:RegisterEvent(e) end
N.frame:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_REGEN_ENABLED" then self:UnregisterEvent(event) N.Sync() return end
	C_Timer.After(1, N.Sync)          -- once ElvUI has made its frames
	C_Timer.After(10, function() Guard("saying what is new", News) end)
end)
