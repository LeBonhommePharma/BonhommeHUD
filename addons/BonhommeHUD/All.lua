-- BonhommeHUD 1.17.1 (16 Dec 2026): All.lua, "/bhud all": the login pass.
--
-- WHY IT EXISTS. One command for everything, and a look at every login on every character. Through 1.16.0 the look took eight lines typed in order on the first character (/bhud check, /bhud sync
-- check, /bhud sync, /bhud trim, /bhud polestar, /bhud polestar look, /bhud polestar slim, and /n64 for the controller),
-- and nothing on a login said whether a character had all of it. Each part already knew how to do its own job once and
-- how to say where it stands; nothing asked them all at once.
--
-- WHAT IT IS: one name for the whole of it, "the login pass", and one line to type.
--   by itself   At every login, on every character, about ten seconds in (after the shared profile's own run at 5 s and
--               the trim's at 6 s, and after a fight if you log in inside one), it READS every part and says in ONE chat
--               line where this character stands: all set, or what is left and the one line that does it. It writes
--               nothing: what runs by itself at a login is still each part's own (the client settings, the shared
--               profile once per character, the trim once, the controller whenever a pad connects).
--   /bhud all        does what is left, each through the part's own command, then lists every part on its own line:
--                    the shared profile, class colours and chat names (/bhud sync) when this character has not had
--                    them; the trim on a Mac profile when it was never run; Polestar's look once you have picked the
--                    Bonhomme skin, and its small window; the controller put on again when one is set up and connected.
--   /bhud all check  the same list and nothing done.
--   /bhud all auto off | on   stops or brings back the line at login. /bhud all still works.
--
-- WHAT IT NEVER DOES. It moves no character other than the one you are on (/bhud sync all stays its own line). It does
-- not write colours over ones you changed after the shared profile's run: those are listed as yours, and /bhud sync
-- writes them again if you want that. It brings nothing back after /bhud revert, /bhud sync undo or /bhud polestar slim
-- undo: what you undid is listed as your choice. It picks no skin in Polestar's settings (that choice is yours, as
-- Polestar.lua says) and learns no controller button (/n64 setup asks for them once). It does nothing in a fight.
--
-- ISOLATION, as for every other part: every read and every step behind pcall, every value from another part or another
-- addon type-checked before use. A fault here says so in one line and cannot reach the rest of BonhommeHUD.
local ADDON_NAME, ns = ...
ns = ns or {}
local All = {}
ns.All = All

local VERSION = "1.37.1"
All.VERSION = VERSION
All.EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }     -- for /bhud check (the second only while a pass waits)
local LOGIN_DELAY = 10

local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local function Say(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. tostring(msg)) end
local RED, TANGERINE, MINT, GREY = "f5232b", "ff9300", "45e0a8", "8d8cb0"      -- mint: "good, done", as everywhere else
local function Col(hex, text) return "|cff" .. hex .. text .. "|r" end

local function call(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
	return nil
end
local function InFight() return call(rawget(_G, "InCombatLockdown")) == true end

-- BonhommeHUDDB.all (account wide, like the rest): { auto = true|false }
local function Store()
	local db = rawget(_G, "BonhommeHUDDB")
	if type(db) ~= "table" then return nil end
	if type(db.all) ~= "table" then db.all = {} end
	if db.all.auto == nil then db.all.auto = true end
	return db.all, db
end

-- the controller addon beside this one, or nil. It is another addon: nothing of it is taken for granted.
local function Pad()
	local P = rawget(_G, "N64HUD")
	if type(P) == "table" and type(P.statusLine) == "function" then return P end
	return nil
end

-- 1.19.0  THE EDIT MODE LAYOUT, ON EVERY CHARACTER ----------------------------------------------------------------
-- On 17 Dec 2026 /bhud all read 'Edit Mode: layout "dG"' on the paladin and 'layout Modern (the game's own)' on the
-- shaman. The shared look carries "dG" to every character since.
-- The game keeps the layout in use per character. A layout saved for the whole account is on every character's list;
-- one saved as character specific is on its own character's list only, and no addon can put it on another's.
-- What this part does: when the layout named here (BonhommeHUDDB.all.layout, "dG" unless changed) is on this
-- character's list and is not the one in use, the login pass puts it on, by the game's own call
-- (C_EditMode.SetActiveLayout, the call N64HUD has used since its 0.7.0), outside a fight. It is the one thing the
-- pass writes by itself at a login, so that every character looks the same at every login. It creates, changes
-- and deletes no layout. While the game's own Gamepad interface is on it leaves the layout alone (the game puts its own
-- gamepad layout on there). A character whose list has no layout of that name is told so, with what to pick.
local LAYOUT = "dG"
local PRESET_NAME = { "Modern (the game's own)", "Classic (the game's own)" }
local function Lower(s) return type(s) == "string" and string.lower(s) or nil end

-- the layout the shared look carries: its name, or nil when that is switched off (/bhud all layout off)
function All.LayoutWanted()
	local s = rawget(_G, "BonhommeHUDDB")
	s = type(s) == "table" and type(s.all) == "table" and s.all or nil
	if s and s.layout == false then return nil end
	if s and type(s.layout) == "string" and s.layout ~= "" then return s.layout end
	return LAYOUT
end

-- how many layouts of the game's own come before his in Edit Mode's numbering (as N64HUD counts them)
local function LayoutPresets()
	local M = rawget(_G, "EditModePresetLayoutManager")
	if type(M) == "table" and type(M.presetLayoutInfo) == "table" then return #M.presetLayoutInfo end
	local n, E = 0, rawget(_G, "Enum")
	if type(E) == "table" and type(E.EditModePresetLayouts) == "table" then
		for _ in pairs(E.EditModePresetLayouts) do n = n + 1 end
	end
	return n
end

-- true while the game's own Gamepad interface is on (the setting InputDeviceInterfaceStyle), false when it is off, nil
-- when it cannot be read
local function GamepadInterface()
	local get = rawget(_G, "C_CVar")
	get = type(get) == "table" and get.GetCVar or rawget(_G, "GetCVar")
	local style = tonumber((call(get, "InputDeviceInterfaceStyle")))
	if not style then return nil end
	local E = rawget(_G, "Enum")
	local pad = type(E) == "table" and type(E.InputDeviceInterfaceType) == "table" and tonumber(E.InputDeviceInterfaceType.Gamepad) or 1
	return style == pad
end

-- Where the layout stands, read only. nil when this client has no Edit Mode to ask.
--   { want = name or nil, now = the layout in use in words, active = its number, index = the wanted one's number or
--     nil when this character's list has none of that name, name = its name as the game spells it, gamepad = true|false|nil }
function All.Layout()
	local E = rawget(_G, "C_EditMode")
	if type(E) ~= "table" or type(E.GetLayouts) ~= "function" then return nil end
	local ok, info = pcall(E.GetLayouts)
	if not ok or type(info) ~= "table" or type(info.layouts) ~= "table" then return nil end
	local active = tonumber(info.activeLayout)
	if not active then return nil end
	local presets = LayoutPresets()
	if presets < 1 then return nil end      -- the game's own layouts could not be counted, so no number here can be trusted
	local L = { want = All.LayoutWanted(), active = active, gamepad = GamepadInterface() }
	if active <= presets then
		L.now = PRESET_NAME[active] or ("the game's own, number " .. active)
	else
		local l = info.layouts[active - presets]
		if type(l) ~= "table" or type(l.layoutName) ~= "string" then return nil end
		L.now, L.nowName = "\"" .. l.layoutName .. "\"", l.layoutName
	end
	if L.want then
		for i, l in ipairs(info.layouts) do
			if type(l) == "table" and Lower(l.layoutName) == Lower(L.want) then L.index, L.name = presets + i, l.layoutName break end
		end
	end
	return L
end

-- Put the shared layout on. Returns true and its name, or false and why not.
function All.LayoutApply()
	if InFight() then return false, "fight" end
	local L = All.Layout()
	if not L or not L.want then return false, "off" end
	if L.gamepad then return false, "gamepad" end
	if not L.index then return false, "absent" end
	if L.index == L.active then return false, "on" end
	local E = rawget(_G, "C_EditMode")
	if type(E.SetActiveLayout) ~= "function" then return false, "no call" end
	if not pcall(E.SetActiveLayout, L.index) then return false, "refused" end
	-- the call was taken. Whether the client already answers with the new layout is the fourth return: a client may
	-- say so only a moment later, and that is not a refusal.
	local after = All.Layout()
	return true, L.name, L.now, (after ~= nil and after.active == L.index)
end

-- One part's standing: { id, name, state, text, fix }.
--   ok     in place
--   todo   /bhud all does it
--   yours  only you can: fix is the line to type, or what to pick
--   off    not in place by your own choice, or not applicable here: said, never counted as left
local function item(list, id, name, state, text, fix, act)
	list[#list + 1] = { id = id, name = name, state = state, text = text, fix = fix, act = act }
end

-- Every part, read and nothing written. Returns the list.
function All.Read()
	local list = {}
	local C, U, B, K = ns.Core, ns.Uniform, ns.Polestar, ns.Check
	local key = type(C) == "table" and call(C.Key) or nil

	-- 1. the HUD itself
	local health = type(C) == "table" and call(C.Health) or nil
	if type(health) ~= "table" or not health.loaded then
		item(list, "hud", "HUD", "yours", "the saved settings did not load", "/reload")
	elseif not health.keyed then
		item(list, "hud", "HUD", "yours", "this character's name could not be read yet", "/bhud all again in a moment")
	elseif not health.enabled then
		item(list, "hud", "HUD", "off", "switched off with /bhud revert; /bhud apply turns it on")
	-- 1.20.0: the client settings and macros apply on any ElvUI profile and without ElvUI. Through 1.19.0 a profile
	-- that was not a HUD one left them alone.
	elseif health.elvui == false then
		item(list, "hud", "HUD", "ok", "client settings and macros on, without ElvUI")
	elseif health.profile == nil then
		item(list, "hud", "HUD", "ok", "client settings and macros on; ElvUI's profile cannot be read, so whether the HUD's look is in use is not known")
	elseif not health.hud then
		item(list, "hud", "HUD", "ok", "client settings and macros on; the ElvUI profile in use (" .. tostring(health.profile) .. ") is not a HUD profile, so the HUD's look is not in use")
	else
		item(list, "hud", "HUD", "ok", "client settings and macros on, profile " .. tostring(health.profile))
	end

	-- 2. the shared profile, class colours and chat names (/bhud sync)
	local p = type(U) == "table" and call(U.Pending) or nil
	if type(p) ~= "table" then
		item(list, "sync", "shared look", "off", "ElvUI or the sync part is not loaded")
	elseif p.undone then
		item(list, "sync", "shared look", "off", "you took it back with /bhud sync undo; /bhud sync puts it on again")
	elseif not p.target then
		item(list, "sync", "shared look", "off", "no shared profile exists (Bonhomme-Mac, Bonhomme-HUD2 or Bonhomme-HUD)")
	elseif p.move and (p.tv or p.s8) then
		-- 1.17.1 / 1.21.0: at the TV or ViewFinity S8 only the move is left out. The colours and chat names still go on.
		local where = p.s8 and "on the ViewFinity S8" or "at the TV"
		local stay = where .. " on " .. tostring(p.profile) .. ", so the profile stays; on the Mac this character moves to " .. p.target
		if not p.done then
			item(list, "sync", "shared look", "todo", stay .. "; class colours and chat names not run on this character yet", nil,
				function() return call(U.Run, "auto") end)
		elseif p.chat > 0 then
			item(list, "sync", "shared look", "todo", stay .. "; " .. p.chat .. " chat type(s) not yet in class colour on this character", nil,
				function() return call(U.Run, "auto") end)
		else
			item(list, "sync", "shared look", "off", stay)
		end
	elseif p.move then
		-- the automatic run's own rules: the colours are written only on a profile that never had them
		item(list, "sync", "shared look", "todo", "this character is on " .. tostring(p.profile) .. ", not on " .. p.target, nil, function() return call(U.Run, "auto") end)
	elseif not p.done then
		item(list, "sync", "shared look", "todo", "on " .. p.target .. ", not run on this character yet"
			.. (p.chat > 0 and (" (" .. p.chat .. " chat type(s) to put in class colour)") or ""), nil, function() return call(U.Run, "auto") end)
	elseif p.chat > 0 then
		item(list, "sync", "shared look", "todo", "on " .. p.target .. "; " .. p.chat .. " chat type(s) not yet in class colour on this character", nil,
			function() return call(U.Run, "auto") end)
	elseif p.colours > 0 then
		-- colours that differ after the run are yours: the automatic run never writes them twice, and neither does this
		item(list, "sync", "shared look", "ok", "on " .. p.target .. ", class colours set; " .. p.colours .. " value(s) differ since, kept as you set them (/bhud sync writes them again)")
	else
		item(list, "sync", "shared look", "ok", "on " .. p.target .. ", class colours and chat names set")
	end

	-- 3. the trim (written for the Mac profiles; once)
	if type(C) == "table" and type(C.Trimmed) == "function" then
		local P = type(C.Profiles) == "table" and C.Profiles or {}
		local prof = health and health.profile
		if call(C.Trimmed) then
			item(list, "trim", "trim", "ok", "done")
		elseif prof and (prof == P.MAC or prof == P.PVP or prof == P.S8) then
			item(list, "trim", "trim", "todo", "never run on " .. tostring(prof), nil, function() return call(C.Trim, false) end)
		else
			item(list, "trim", "trim", "off", "it is for the Mac profiles; this one is " .. tostring(prof))
		end
	end

	-- 4. Polestar: the skin is your pick; its look and its small window are /bhud all's
	local ps, api, theme
	if type(B) == "table" and type(B.Parts) == "function" then ps, api, theme = call(B.Parts) end
	if not ps then
		item(list, "polestar", "Polestar", "off", "not loaded (tick it on the AddOns screen to have the guide)")
	else
		local _, db = Store()
		if theme then
			local using = call(B.SkinInUse)
			if using ~= "bonhomme" then
				item(list, "skin", "Polestar's look", "yours", "Polestar wears \"" .. tostring(using) .. "\", not the Bonhomme skin", "/polestar options, then Look, Theme, Bonhomme; then /bhud all")
			elseif call(theme.SkinPresetApplied) == true or (db and db.polestarLook == true) then
				item(list, "skin", "Polestar's look", "ok", "the Bonhomme skin, no window background, outlined text")
			elseif db and db.polestarLook == false then
				item(list, "skin", "Polestar's look", "off", "the Bonhomme skin; you took its preset back with /bhud polestar look undo")
			elseif type(theme.ApplySkinPreset) ~= "function" then
				item(list, "skin", "Polestar's look", "yours", "the Bonhomme skin is picked; Polestar loads its preset call with its settings window", "/polestar options once, then /bhud all")
			else
				item(list, "skin", "Polestar's look", "todo", "the Bonhomme skin is picked; its window background is still on", nil,
					function() return call(B.Look, "", function(m) Say(m) end) end)
			end
		end
		if call(B.SlimApplied) then
			item(list, "slim", "Polestar's window", "ok", "small and see-through, hidden in a fight")
		elseif db and db.polestarSlimOff then
			item(list, "slim", "Polestar's window", "off", "as Polestar draws it; you took the small one back with /bhud polestar slim undo")
		elseif not api then
			item(list, "slim", "Polestar's window", "off", "this Polestar's addon interface is not version 1, so its window is left alone")
		else
			item(list, "slim", "Polestar's window", "todo", "as Polestar draws it, large", nil, function() return call(B.Slim, function(m) Say(m) end) end)
		end
	end

	-- 5. the self-check (it reads only)
	if type(K) == "table" and type(K.Run) == "function" then
		local ok, R = pcall(K.Run)
		if not ok or type(R) ~= "table" then
			item(list, "check", "self-check", "yours", "it hit an error itself", "/bhud check")
		elseif #R.problems > 0 then
			item(list, "check", "self-check", "yours", #R.problems .. (#R.problems == 1 and " problem" or " problems") .. ": " .. tostring(R.problems[1]), "/bhud check")
		else
			item(list, "check", "self-check", "ok", R.partsLoaded .. " of " .. R.parts .. " parts loaded, nothing broken" .. (#R.notes > 0 and (", " .. #R.notes .. (#R.notes == 1 and " note" or " notes") .. " (/bhud check)") or ""))
		end
	end

	-- 6. the controller (N64HUD, its own addon): on by itself when a pad it knows connects
	local N = Pad()
	if not N then
		item(list, "pad", "controller", "off", "N64HUD is not loaded (tick it on the AddOns screen to play with a pad)")
	else
		local line, state = call(N.statusLine)
		line = type(line) == "string" and line:gsub("^controller: ", "") or "its state could not be read"
		if state == "ok" then
			item(list, "pad", "controller", "ok", line, nil, nil)
			list[#list].again = function() return call(N.sync) end     -- /bhud all puts it on again: the same pass a login runs
		elseif state == "todo" then
			item(list, "pad", "controller", "yours", line, "/n64 setup")
		else
			item(list, "pad", "controller", "off", line)
		end
	end
	-- 6b. the Edit Mode layout: the shared one on every character (1.19.0), and, with N64HUD, kept when the game's
	-- Gamepad option is switched on and off. Read by this file where the client has Edit Mode, else through N64HUD.
	local kept = N and ", kept when the Gamepad option is switched on or off" or ""
	local L = call(All.Layout)
	if type(L) == "table" then
		local want = L.want
		if not want then
			item(list, "edit", "Edit Mode", "ok", "layout " .. L.now .. kept .. "; no layout is carried to every character (/bhud all layout NAME)")
		elseif L.gamepad then
			item(list, "edit", "Edit Mode", "off", "the game's Gamepad interface is on and has its own layout; \"" .. want .. "\" comes back when it goes off")
		elseif L.index and L.index == L.active then
			item(list, "edit", "Edit Mode", "ok", "layout " .. L.now .. ", the shared one" .. kept)
		elseif L.index then
			item(list, "edit", "Edit Mode", "todo", "layout " .. L.now .. "; the shared one is \"" .. L.name .. "\"", nil, function() local ok, why = All.LayoutApply() if not ok then error("the game did not take it (" .. tostring(why) .. ")") end end)
		else
			item(list, "edit", "Edit Mode", "yours", "layout " .. L.now .. "; no layout named \"" .. want .. "\" is on this character's list, so it is saved for one character only",
				"in Edit Mode on the character that has it, save it as a new layout with Character Specific Layout unticked, then /bhud all layout NAME (or /bhud all layout off)")
		end
	elseif N then
		local rec = call(N.editActive)
		if type(rec) == "table" then
			item(list, "edit", "Edit Mode", "ok", "layout " .. (type(rec.name) == "string" and ("\"" .. rec.name .. "\"") or (rec.preset == 1 and "Modern (the game's own)" or rec.preset == 2 and "Classic (the game's own)" or "the game's own, number " .. tostring(rec.preset)))
				.. ", kept when the Gamepad option is switched on or off")
		end
	end

	-- 7. the record
	local sh = type(ns.State) == "table" and call(ns.State.Health) or nil
	if type(sh) == "table" then
		if sh.loaded and sh.on then item(list, "record", "record", "ok", "on")
		else item(list, "record", "record", "off", "off (/bhud state on)") end
	end
	return list, key
end

local function counts(list)
	local todo, yours = {}, {}
	for _, it in ipairs(list) do
		if it.state == "todo" then todo[#todo + 1] = it elseif it.state == "yours" then yours[#yours + 1] = it end
	end
	return todo, yours
end

local function names(items)
	local out = {}
	for _, it in ipairs(items) do out[#out + 1] = it.name end
	return table.concat(out, ", ")
end

local function who(key)
	if type(key) ~= "string" then return "this character" end
	return key:match("(%S+)$") or key          -- the surname is the character's own name
end

-- the one line a login prints
function All.Line(list, key)
	local todo, yours = counts(list)
	local N = 0
	for _, it in ipairs(list) do if it.state == "ok" then N = N + 1 end end
	if #todo == 0 and #yours == 0 then
		return "all " .. VERSION .. ", " .. who(key) .. ": " .. Col(MINT, "all set") .. ", " .. N .. " parts in place. /bhud all check lists them."
	end
	local bits = {}
	if #todo > 0 then bits[#bits + 1] = Col(TANGERINE, "/bhud all") .. " does " .. names(todo) end
	for _, it in ipairs(yours) do bits[#bits + 1] = it.name .. " is yours: " .. Col(TANGERINE, tostring(it.fix)) end
	return "all " .. VERSION .. ", " .. who(key) .. ": " .. (#todo + #yours) .. " left. " .. table.concat(bits, "; ") .. "."
end

local MARK = { ok = { MINT, "ok  " }, todo = { TANGERINE, "todo" }, yours = { TANGERINE, "you " }, off = { GREY, "off " } }

-- every part on its own line
function All.Show(list, key, out)
	out = type(out) == "function" and out or Say
	out(All.Line(list, key))
	for _, it in ipairs(list) do
		local m = MARK[it.state] or MARK.off
		print("  " .. Col(m[1], m[2]) .. " " .. it.name .. ": " .. tostring(it.text) .. (it.fix and (". " .. Col(TANGERINE, it.fix)) or ""))
	end
end

local frame = type(CreateFrame) == "function" and CreateFrame("Frame") or nil
local waiting = nil      -- "do" or "login" while a pass waits for the fight to end

local function wait(kind)
	-- a /bhud all typed in the fight is not replaced by the login line that comes due in the same fight
	if not (waiting == "do" and kind == "login") then waiting = kind end
	if frame then pcall(frame.RegisterEvent, frame, "PLAYER_REGEN_ENABLED") end
end

-- /bhud all: do what is left, then list everything
function All.Do(out)
	out = type(out) == "function" and out or Say
	if InFight() then
		wait("do")
		out("all: in a fight, it runs as soon as the fight ends")
		return false
	end
	-- Two rounds at most: a step can make another one due (moved onto the Mac profile, the trim written for that
	-- profile applies), and each step is tried once.
	local did, tried = 0, {}
	local after, key
	for round = 1, 2 do
		local list, k = All.Read()
		local ran = false
		for _, it in ipairs(list) do
			local step = it.state == "todo" and it.act or it.again
			if type(step) == "function" and not tried[it.id] then
				tried[it.id] = true
				ran = true
				local ok, err = pcall(step)
				if ok then did = did + 1 else out("all: " .. it.name .. " failed and was left as it was: " .. tostring(err):sub(1, 160)) end
			end
		end
		if not ran then after, key = list, k break end
	end
	if not after then after, key = All.Read() end
	All.Show(after, key, out)
	local _, db = Store()
	if db then db.all.last = { did = did, version = VERSION } end
	return true
end

function All.Check(out)
	local list, key = All.Read()
	All.Show(list, key, out)
	print("  " .. Col(GREY, "Nothing was changed. /bhud all does what is marked todo."))
end

-- the line at login: read only, but for the Edit Mode layout (1.19.0), which it puts on first when this character's
-- list has the shared one and another is in use. /bhud all auto off stops the line, not the layout: /bhud all layout
-- off stops that.
function All.Login()
	local s = Store()
	if not s then return false end
	if InFight() then wait("login") return false end
	local okL, did, name, was, seen = pcall(All.LayoutApply)
	if okL and did == true then
		Say("all: Edit Mode layout \"" .. tostring(name) .. "\" " .. (seen and "is on, as on every character" or "was asked of the game, as on every character; /bhud all check says whether it took")
			.. " (it was " .. tostring(was) .. "). /bhud all layout off stops that.")
	end
	if s.auto == false then return false end
	local ok, list, key = pcall(All.Read)
	if not ok then Say("all: the login pass hit an error and did nothing: " .. tostring(list):sub(1, 160)) return false end
	Say(All.Line(list, key))
	return true
end

-- /bhud all layout: say it. /bhud all layout NAME: carry that one. /bhud all layout off: carry none.
function All.LayoutCommand(arg, out)
	local s = Store()
	if not s then return end
	if arg == "off" or arg == "none" then
		s.layout = false
		out("all: no Edit Mode layout is carried to every character any more; each keeps the one it has. /bhud all layout NAME brings it back.")
		return
	end
	if arg ~= "" then s.layout = arg end
	local L = All.Layout()
	local want = All.LayoutWanted()
	if not want then out("all: no Edit Mode layout is carried (/bhud all layout NAME)") return end
	if not L then out("all: the layout every character gets is \"" .. want .. "\"; this client's Edit Mode could not be read") return end
	if arg ~= "" and L.index and L.index ~= L.active and not L.gamepad and not InFight() then
		local okA, did = pcall(All.LayoutApply)
		if okA and did == true then L = All.Layout() or L end
	end
	out("all: the Edit Mode layout every character gets at login is \"" .. (L.name or want) .. "\". Here: " .. tostring(L.now)
		.. (L.index and "" or ("; this character's list has no layout of that name")) .. ". /bhud all layout NAME changes it, /bhud all layout off stops it.")
end

function All.Command(arg, out)
	out = type(out) == "function" and out or Say
	arg = type(arg) == "string" and arg or ""
	local s = Store()
	if not s then out("all: the saved settings are not loaded yet, try again in a second") return end
	local ok, err = true, nil
	if arg == "" or arg == "now" or arg == "run" or arg == "apply" then ok, err = pcall(All.Do, out)
	elseif arg == "check" or arg == "status" or arg == "list" or arg == "dry" then ok, err = pcall(All.Check, out)
	elseif arg == "auto on" then s.auto = true out("all: one line at every login says where this character stands")
	elseif arg == "auto off" then s.auto = false out("all: no line at login any more; /bhud all and /bhud all check still work")
	elseif arg == "layout" or arg:match("^layout%s") then ok, err = pcall(All.LayoutCommand, arg:match("^layout%s+(.-)%s*$") or "", out)
	else out("usage: /bhud all  (do what is left, then list every part)  |  /bhud all check  (list only)  |  /bhud all auto on|off  (the line at login)  |  /bhud all layout NAME|off  (the Edit Mode layout every character gets)") end
	if not ok then out("all: it hit an error and stopped: " .. tostring(err):sub(1, 200)) end
end

if frame then
	local scheduled = false
	pcall(frame.RegisterEvent, frame, "PLAYER_ENTERING_WORLD")
	frame:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			pcall(frame.UnregisterEvent, frame, "PLAYER_REGEN_ENABLED")
			local kind = waiting
			waiting = nil
			if kind == "do" then pcall(All.Do) elseif kind == "login" then pcall(All.Login) end
			return
		end
		-- once per session: a loading screen between zones fires the same event and is no login
		if scheduled or type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then return end
		scheduled = true
		C_Timer.After(LOGIN_DELAY, function() pcall(All.Login) end)
	end)
end
