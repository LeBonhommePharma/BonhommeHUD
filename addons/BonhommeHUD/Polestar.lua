-- 1.13.1 (14 Dec 2026): "/bhud polestar slim": Polestar's window took up much of the left side of the screen. The one place this file writes Polestar's settings, and only when that command is
-- typed: see SLIM below.
-- BonhommeHUD 1.12.0 (14 Dec 2026): Polestar.lua, where BonhommeHUD meets Polestar, the free and open source levelling
-- guide for World of Warcraft: Forever (github.com/fitzforge/polestar, GNU GPL version 3).
-- It takes RestedXP's place: RestedXP has to be paid for, Polestar is open source. /bhud stays what the rest is built on.
--
-- What it does, and only when Polestar is installed and loaded beside BonhommeHUD:
--   1. THE LOOK. It offers Polestar a skin called "Bonhomme": the HUD's own ink, panels, text and your class colour, in the
--      interface's own typeface. You pick it once in Polestar's settings (Look, Theme); "/bhud polestar look" then
--      applies what the skin recommends (no window background, outlined text) and "/bhud polestar look undo" takes
--      that back. Nothing in Polestar's settings is written by this file: the skin is only offered, the choice of it
--      is yours, and the two look settings go through Polestar's own preset call, which remembers what they were.
--   2. THE RECORD. It listens to Polestar's own messages for the guide and the step you are on and hands them to the
--      silent record (State.lua), so the page a Claude session reads says where each character stands in the route.
--   3. "/bhud polestar": what was found (Polestar's version, its two interface versions, the guide and step, the skin
--      in use), and what to do when something is missing.
--
-- What it never does. It draws nothing. It has no OnUpdate and no timer of its own. Unless you type
-- "/bhud polestar slim" (or its undo) it changes no Polestar setting,
-- starts, skips or closes no guide step, and touches neither Polestar's arrow nor its window. It reads nothing in a
-- fight that Polestar did not send it. Without Polestar it is one table and three functions that answer "not here".
--
-- HOW IT TALKS TO POLESTAR: only through the calls Polestar documents for other addons and promises to keep:
--   docs/API.md           Polestar.API.version == 1, Polestar.On / Polestar.Off, the messages GUIDE_CHANGED,
--                         STEP_CHANGED and TABS_CHANGED
--   docs/skins/reference.md  Polestar.Theme (Skin API version 2): RegisterScheme, RegisterSkin, SkinId,
--                         ApplySkinPreset, UndoSkinPreset, SkinPresetApplied
-- Two reads go past that promise and say so: Polestar.Engine.GetGuide() for the guide's title and GetStepCount() for
-- "step 34 of 212". Both are behind pcall and type checks; when a later Polestar moves them the record keeps the
-- guide's id and the step number, which the promise covers, and the title and the count are simply left out.
--
-- LICENCE. No line of Polestar's code, data or guide text is copied here or anywhere in this repository. This file
-- calls an addon that is installed beside it. The skin part is what Polestar's LICENSE-EXCEPTION.md calls a skin
-- addon ("changes Polestar's look only by calling the documented Skin API"); BonhommeHUD stays under its MIT licence,
-- which the GPL accepts beside it.
--
-- ISOLATION, as for the gold plan, the swing bars and the record: every handler behind pcall, every value from
-- Polestar type-checked before use. A fault here is kept in Bridge.lastError and cannot reach the rest of BonhommeHUD.
local ADDON_NAME, ns = ...
ns = ns or {}
local Bridge = {}
ns.Polestar = Bridge

local VERSION = "1.41.0"
Bridge.VERSION = VERSION           -- 1.16.0: /bhud check compares every file's version with the .toc's
local SKIN_ID = "bonhomme"                 -- never changes: Polestar saves the choice under this id
local WANT_API, WANT_SKIN_API = 1, 2

-- The HUD's design system (Le Bonhomme Pharma palette v2, option 6A, as thebonhomme.com's tokens.css has it; the copy
-- under companion/design-system is the older palette): page ink #08091A, panel #111226, the two text inks #E4E3F5 and
-- #8D8CB0, and the brand's mint #45E0A8. textDim is the midpoint of the two text inks, and panelAlt, sidebar, footer
-- and sky are steps of the same ink: Polestar asks for six grounds and three steps of text, the design system names
-- two of each.
local INK = {
	bg = "#08091af7", panel = "#111226fa", panelAlt = "#1a1b36", sidebar = "#0c0d1e", footer = "#0c0d1e", sky = "#231d37",
	text = "#e4e3f5", textDim = "#b9b8d3", textMuted = "#8d8cb0",
}
local MINT, TANGERINE, FAIL = "#45e0a8", "#ff9300", "#f5232b"   -- 1.15.0: fail is palette v2's firetruck (was #ff6b6b)   -- mint stays Polestar's "success" colour
-- 1.14.0: the skin's accent is your class colour (it was mint), read when the skin is offered, lifted to read on the ink
local function Accent() local h = ns.Highlight return "#" .. (h and h.Hex() or "dcdce4") end
-- the typeface the rest of the interface is set in (ElvUI's), used only when this client can load it
local FONT = [[Interface\AddOns\ElvUI\Game\Shared\Media\Fonts\Expressway.ttf]]
-- what the skin recommends; applied only by "/bhud polestar look" (or Polestar's own "Apply Bonhomme's layout")
local PRESET = { ["ui.bgOpacity"] = 0, ["ui.fontOutline"] = "outline" }

local Start                 -- defined at the end of the file
local st = {
	look = nil,            -- nil: not tried; true: the skin is registered; a string: why it is not
	lookNote = nil,        -- what Polestar said when it accepted the scheme with a change, if it did
	guide = nil, step = nil, at = nil,
	handles = {},
	listening = false,
}
Bridge.state = st

local function Now() return date and date("!%Y-%m-%dT%H:%M:%SZ") or nil end
local function Note(where, err) Bridge.lastError = { at = Now(), where = where, text = tostring(err):sub(1, 200) } end

-- call something of Polestar's that may be missing or may fail; returns ok, then its results
local function try(where, fn, ...)
	if type(fn) ~= "function" then return false end
	local r = { pcall(fn, ...) }
	if not r[1] then Note(where, r[2]) return false end
	return true, unpack(r, 2, 8)
end

-- Polestar's table, when the addon is loaded. rawget: a missing global must not trip a strict-globals guard.
local function PS()
	local p = rawget(_G, "Polestar")
	if type(p) == "table" then return p end
end

-- The parts this file may use, each nil when it is not there in the version it was written for.
--   api    Polestar.API at version 1, with Polestar.On
--   theme  Polestar.Theme at Skin API version 2 or later, with RegisterScheme and RegisterSkin
function Bridge.Parts()
	local p = PS()
	if not p then return nil end
	local api = type(p.API) == "table" and p.API.version == WANT_API and type(p.On) == "function" and p.API or nil
	local t = type(p.Theme) == "table" and p.Theme or nil
	local theme = t and type(t.RegisterScheme) == "function" and type(t.RegisterSkin) == "function"
		and type(t.API_VERSION) == "number" and t.API_VERSION >= WANT_SKIN_API and t or nil
	return p, api, theme
end

function Bridge.Present() return PS() ~= nil end

-- Polestar's version, as its .toc gives it
function Bridge.Version()
	local get = type(C_AddOns) == "table" and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
	local ok, v = try("version", get, "Polestar", "Version")
	if ok and type(v) == "string" and v ~= "" then return v end
end


------------------------------------------------------------------------------------------------ the look

local function FontLoads(path)
	if type(CreateFrame) ~= "function" then return false end
	local ok, probe = pcall(function() return CreateFrame("Frame"):CreateFontString(nil, "OVERLAY") end)
	if not ok or type(probe) ~= "table" or type(probe.SetFont) ~= "function" then return false end
	local good, loaded = pcall(probe.SetFont, probe, path, 11, "")
	return good and loaded ~= false and loaded ~= nil
end

-- The two specs, as plain tables: tests read them, and Polestar keeps what it is given, so each call builds new ones.
function Bridge.SchemeSpec()
	local tokens = {}
	for k, v in pairs(INK) do tokens[k] = v end
	return { api = WANT_SKIN_API, name = "Bonhomme", addon = ADDON_NAME, author = "Le Bonhomme Pharma", version = VERSION,
		desc = "The Bonhomme HUD's ink, panels and text.", tokens = tokens, accent = Accent(), strict = true }
end

-- 24 Dec 2026: the guide's own buttons and small windows in the shape of the rest (Windows.lua). An error here would switch the skin off for the session, so none
-- gets out; what the base look draws comes first and is the guide's own
local function Hand(what, ...)
	local w = ns.Windows
	if type(w) == "table" and type(w[what]) == "function" then try("the shape of the guide's pieces", w[what], ...) end
end

function Bridge.SkinSpec(font)
	local preset = {}
	for k, v in pairs(PRESET) do preset[k] = v end
	return { api = WANT_SKIN_API, name = "Bonhomme", addon = ADDON_NAME, author = "Le Bonhomme Pharma", version = VERSION,
		desc = "Polestar in the Bonhomme HUD's colours and typeface. /bhud polestar look takes the window background away.",
		base = "polestar", scheme = SKIN_ID, font = font or "inter",
		tokens = { accent = Accent(), success = MINT, warning = TANGERINE, danger = FAIL },
		preset = preset,
		hooks = { actionButton = function(...) Hand("Button", ...) end },
		paint = { toast = function(frame, base, kit) base(frame) Hand("Toast", frame, kit) end },
		onLeave = function() Hand("Leave") end }
end

-- Offer the skin to Polestar, once a session. Returns true, or false and why.
function Bridge.RegisterLook()
	if st.look == true then return true end
	local _, _, theme = Bridge.Parts()
	if not theme then st.look = PS() and "this Polestar has no Skin API version 2" or "Polestar is not loaded" return false, st.look end
	local ok, good, note = try("scheme", theme.RegisterScheme, SKIN_ID, Bridge.SchemeSpec())
	if not ok then st.look = "Polestar's RegisterScheme failed" return false, st.look end
	if good ~= true then st.look = "Polestar refused the colours: " .. tostring(note) return false, st.look end
	st.lookNote = type(note) == "string" and note or nil
	local font = FontLoads(FONT) and { regular = FONT } or "inter"
	local ok2, good2, note2 = try("skin", theme.RegisterSkin, SKIN_ID, Bridge.SkinSpec(font))
	if not ok2 then st.look = "Polestar's RegisterSkin failed" return false, st.look end
	if good2 ~= true then st.look = "Polestar refused the skin: " .. tostring(note2) return false, st.look end
	st.look, st.font = true, type(font) == "table" and "the interface's own" or "Polestar's Inter"
	return true
end

-- the id of the skin Polestar draws in now, or nil
function Bridge.SkinInUse()
	local _, _, theme = Bridge.Parts()
	if not theme then return nil end
	local ok, id = try("skin id", theme.SkinId)
	if ok and type(id) == "string" then return id end
end

-- "/bhud polestar look" and "look undo": the skin's two recommended settings, through Polestar's own preset calls
local function Look(arg, out)
	local _, _, theme = Bridge.Parts()
	if not theme then out("Polestar is not loaded, so there is no look to set.") return end
	local okLook, why = Bridge.RegisterLook()
	if not okLook then out("the Bonhomme skin is not there: " .. tostring(why)) return end
	if arg == "undo" or arg == "off" then
		if type(theme.UndoSkinPreset) ~= "function" then out("nothing to undo: Polestar's settings have not been opened this session.") return end
		local ok, done = try("undo preset", theme.UndoSkinPreset)
		if ok and done == true and type(_G.BonhommeHUDDB) == "table" then BonhommeHUDDB.polestarLook = false end   -- 1.17.0: /bhud all leaves it off
		out(ok and done == true and "Polestar's window background and text outline are back as they were." or "nothing to undo.")
		return
	end
	if arg ~= "" and arg ~= "apply" and arg ~= "on" then out("usage: /bhud polestar look  |  /bhud polestar look undo") return end
	if Bridge.SkinInUse() ~= SKIN_ID then
		out("pick the skin first: /polestar options, Look, Theme, then Bonhomme. After that, /bhud polestar look.")
		return
	end
	if type(theme.ApplySkinPreset) ~= "function" then
		out("open Polestar's settings once (/polestar options), then /bhud polestar look again: Polestar loads its preset call with its settings window.")
		return
	end
	local ok, done, reason = try("apply preset", theme.ApplySkinPreset, SKIN_ID)
	if ok and done == true and type(_G.BonhommeHUDDB) == "table" then BonhommeHUDDB.polestarLook = true end
	if ok and done == true then out("Polestar: no window background, outlined text. /bhud polestar look undo takes it back.")
	else out("Polestar did not apply it" .. (reason and (": " .. tostring(reason)) or ".")) end
end

------------------------------------------------------------------------------------------------ slim

-- "/bhud polestar slim": Polestar's guide window made small and see-through, from Polestar's own window settings:
-- its Compact preset (only the header and the step's goals, narrower), its Transparent preset (no background or
-- border, outlined text over the world), plus a smaller scale, a shorter window, a fade while the mouse is elsewhere
-- and the window hidden in a fight. The values are Polestar's own and stay inside the ranges its settings window
-- offers. "/bhud polestar slim undo" puts back exactly what each setting held before.
-- Past the promise, said plainly: Polestar.Get, Polestar.Set, Polestar.GetStored and Polestar.Batch are Polestar's own
-- settings calls, not in docs/API.md. So every key is checked to exist in this Polestar before anything is written,
-- nothing is written in a fight, every call is behind pcall, and the old values are kept in BonhommeHUDDB.polestarSlim.
local SLIM = {
	{ "ui.compact", true },                -- Polestar's Compact preset
	{ "ui.width", 260 },                   -- Compact says 300; 260 is inside its slider (and its own narrowest look)
	{ "guideWindow.padding", 8 },          -- Compact preset
	{ "guideWindow.rowSpacing", 2 },       -- Compact preset
	{ "ui.style", "transparent" },         -- Polestar's Transparent preset
	{ "ui.backing", "soft" },              -- Transparent preset: a soft shade behind each line, so text reads
	{ "ui.scale", 0.85 },                  -- slider 0.6 to 1.6
	{ "ui.maxHeight", 0.3 },               -- slider 0.3 to 1 of the screen: the shortest it offers
	{ "guideWindow.idleAlpha", 0.6 },      -- "Opacity when not pointed at", 0.1 to 1
	{ "ui.combat", "hide" },               -- "In combat": the window goes in a fight and comes back after
}
Bridge.SLIM = SLIM

local function SlimDB()
	if type(_G.BonhommeHUDDB) ~= "table" then return nil end
	if type(BonhommeHUDDB.polestarSlim) ~= "table" then BonhommeHUDDB.polestarSlim = nil end
	return BonhommeHUDDB
end

local function SlimParts()
	local p, api = Bridge.Parts()
	if not (p and api) then return nil, "Polestar is not loaded (or not at the interface this was written for)" end
	for _, f in ipairs({ "Get", "Set", "GetStored" }) do
		if type(p[f]) ~= "function" then return nil, "this Polestar has no " .. f .. " call for its settings" end
	end
	return p
end

function Bridge.SlimApplied()
	local db = SlimDB()
	return db ~= nil and db.polestarSlim ~= nil
end

local AT_DEFAULT = "<polestar default>"   -- kept for a setting that held Polestar's default (it stores nothing then)

-- put each setting back as "before" says: its old value, or Polestar's default
local function Restore(p, before)
	local function write()
		for _, kv in ipairs(SLIM) do
			local v = before[kv[1]]
			if v == nil or v == AT_DEFAULT then
				local d
				if type(p.GetDefault) == "function" then local okD, got = pcall(p.GetDefault, kv[1]) if okD then d = got end end
				p.Set(kv[1], d)                 -- Set with the default (or nil) stores nothing, as before
			else
				p.Set(kv[1], v)
			end
		end
	end
	if type(p.Batch) == "function" then return pcall(p.Batch, write) end
	return pcall(write)
end

local function InFight() return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false end

function Bridge.Slim(out)
	local p, why = SlimParts()
	if not p then out(why) return false end
	if InFight() then out("not in a fight: /bhud polestar slim again once it ends.") return false end
	local db = SlimDB()
	if not db then out("BonhommeHUD's saved settings are not loaded yet.") return false end
	for _, kv in ipairs(SLIM) do      -- every key must be one this Polestar knows, before anything is written
		local ok, v = try("slim read " .. kv[1], p.Get, kv[1])
		if not ok or v == nil then out("this Polestar has no setting " .. kv[1] .. ": nothing was changed.") return false end
	end
	local before = db.polestarSlim
	if not before then
		before = {}
		for _, kv in ipairs(SLIM) do
			local ok, v = try("slim stored " .. kv[1], p.GetStored, kv[1])
			if not ok then out("could not read Polestar's " .. kv[1] .. ": nothing was changed.") return false end
			if v == nil then before[kv[1]] = AT_DEFAULT else before[kv[1]] = v end
		end
	end
	local function write()
		for _, kv in ipairs(SLIM) do p.Set(kv[1], kv[2]) end
	end
	local ok, err
	if type(p.Batch) == "function" then ok, err = pcall(p.Batch, write) else ok, err = pcall(write) end
	if not ok then
		Note("slim", err)
		Restore(p, before)
		out("Polestar refused a setting, so everything was put back: " .. tostring(err):sub(1, 120))
		return false
	end
	db.polestarSlim = before
	db.polestarSlimOff = nil
	if ns.Core and ns.Core.S8Polestar then ns.Core.S8Polestar() end      -- 1.24.0: its width changed, so its left edge does
	out("Polestar's window: compact, see-through, 85% size, a third of the screen at most, faded while the mouse is elsewhere, hidden in a fight. Move it with /polestar unlock. /bhud polestar slim undo puts it back as it was.")
	return true
end

function Bridge.SlimUndo(out)
	local p, why = SlimParts()
	if not p then out(why) return false end
	if InFight() then out("not in a fight: /bhud polestar slim undo again once it ends.") return false end
	local db = SlimDB()
	if not (db and db.polestarSlim) then out("nothing to undo: /bhud polestar slim has not changed Polestar's window.") return false end
	local ok, err = Restore(p, db.polestarSlim)
	if not ok then Note("slim undo", err) out("Polestar refused a setting while putting it back: " .. tostring(err):sub(1, 120)) return false end
	db.polestarSlim = nil
	db.polestarSlimOff = true          -- 1.17.0: your choice, so /bhud all does not make it small again
	if ns.Core and ns.Core.S8Polestar then ns.Core.S8Polestar() end      -- 1.24.0: its width changed, so its left edge does
	out("Polestar's window is back as it was before /bhud polestar slim.")
	return true
end

------------------------------------------------------------------------------------------------ the record

-- the guide's title and its number of steps: past Polestar's promise, so every step is checked (see the header)
local function Extra(p)
	local title, of
	local E = type(p.Engine) == "table" and p.Engine or nil
	if E then
		local ok, g = try("guide title", E.GetGuide)
		if ok and type(g) == "table" and type(g.title) == "string" and g.title ~= "" then title = g.title:sub(1, 80) end
		local ok2, n = try("step count", E.GetStepCount)
		if ok2 and type(n) == "number" and n > 0 then of = n end
	end
	return title, of
end

local function Touch()
	local S = ns.State
	if S and type(S.Touch) == "function" then pcall(S.Touch, "polestar") end
end

local function OnGuide(id)
	st.guide = type(id) == "string" and id:sub(1, 120) or nil
	if not st.guide then st.step = nil end
	st.at = Now()
	Touch()
end

local function OnStep(index)
	st.step = type(index) == "number" and index or nil
	st.at = Now()
	Touch()
end

-- the active tab, from TABS_CHANGED(tabs, activeIndex): the same two facts, for a login where the first two messages
-- were fired before this file listened
local function OnTabs(tabs, active)
	local tab = type(tabs) == "table" and type(active) == "number" and tabs[active] or nil
	if type(tab) ~= "table" then return end
	if type(tab.guideId) == "string" then st.guide = tab.guideId:sub(1, 120) end
	if type(tab.stepIndex) == "number" then st.step = tab.stepIndex end
	st.at = Now()
	Touch()
end

-- Start listening, once. Returns true when Polestar's messages are being heard.
function Bridge.Listen()
	if st.listening then return true end
	local p, api = Bridge.Parts()
	if not api then return false end
	for msg, fn in pairs({ GUIDE_CHANGED = OnGuide, STEP_CHANGED = OnStep, TABS_CHANGED = OnTabs }) do
		local ok, h = try("listen " .. msg, p.On, msg, function(...) local good, err = pcall(fn, ...) if not good then Note(msg, err) end end)
		if ok and h ~= nil then st.handles[msg] = h end
	end
	st.listening = next(st.handles) ~= nil
	return st.listening
end

-- What the silent record keeps (State.lua, part "polestar"): nil without Polestar, so the record says nothing.
function Bridge.Snapshot()
	Start()
	local p, api, theme = Bridge.Parts()
	if not p then return nil end
	local out = { addon = Bridge.Version(), api = api and api.version or nil, skinApi = theme and theme.API_VERSION or nil,
		guide = st.guide, step = st.step, seen = st.at, skin = Bridge.SkinInUse(), at = Now() }
	if st.guide then out.title, out.of = Extra(p) end
	return out
end

------------------------------------------------------------------------------------------------ the command

function Bridge.Lines()
	Start()
	local p, api, theme = Bridge.Parts()
	if not p then
		return { "Polestar is not installed or not ticked on the AddOns screen. It is the free, open source levelling guide (CurseForge: Polestar Guides; source: github.com/fitzforge/polestar).",
			"BonhommeHUD needs nothing from it: with it, the record keeps your guide and step, and Polestar can wear the HUD's look." }
	end
	local lines = {}
	lines[#lines + 1] = "Polestar " .. (Bridge.Version() or "(version not read)") .. " is loaded. "
		.. (api and "Its addon interface answers at version 1" or "Its addon interface is not version 1, so the guide step is not recorded")
		.. (theme and (", its skin interface at version " .. tostring(theme.API_VERSION) .. ".") or ", and it has no skin interface version 2.")
	if api then
		if st.guide then
			local title, of = Extra(p)
			lines[#lines + 1] = "guide: " .. (title and (title .. " (" .. st.guide .. ")") or st.guide)
				.. (st.step and (", step " .. st.step .. (of and (" of " .. of) or "")) or ", finished or no step shown")
		else
			lines[#lines + 1] = "guide: none open yet (Polestar has not said which; /polestar guides picks one)"
		end
	end
	if theme then
		if st.look == true then
			local using = Bridge.SkinInUse()
			lines[#lines + 1] = using == SKIN_ID and ("look: Polestar wears the Bonhomme skin, in " .. tostring(st.font) .. " typeface. /bhud polestar look takes its window background away; look undo puts it back.")
				or ("look: the Bonhomme skin is offered, Polestar wears \"" .. tostring(using) .. "\". Pick it under /polestar options, Look, Theme.")
			if st.lookNote then lines[#lines + 1] = "Polestar adjusted the colours so the text reads: " .. st.lookNote end
		else
			lines[#lines + 1] = "look: the Bonhomme skin is not offered (" .. tostring(st.look or "not tried yet") .. ")"
		end
	end
	if Bridge.SlimApplied() then lines[#lines + 1] = "window: slim (compact, see-through, hidden in a fight). /bhud polestar slim undo puts it back."
	elseif api then lines[#lines + 1] = "window: as Polestar draws it. /bhud polestar slim makes it small and see-through." end
	if Bridge.lastError then lines[#lines + 1] = "last fault: " .. tostring(Bridge.lastError.where) .. " (" .. tostring(Bridge.lastError.text) .. ")" end
	return lines
end

Bridge.Look = Look       -- 1.17.0, for /bhud all

function Bridge.Command(arg, out)
	arg = arg or ""
	local sub, rest = string.match(arg, "^(%S*)%s*(.-)$")
	if sub == "" or sub == "status" then
		for _, l in ipairs(Bridge.Lines()) do out(l) end
	elseif sub == "look" or sub == "skin" then
		Look(rest, out)
	elseif sub == "slim" or sub == "small" then
		if rest == "undo" or rest == "off" then Bridge.SlimUndo(out)
		elseif rest == "" or rest == "on" then Bridge.Slim(out)
		else out("usage: /bhud polestar slim  |  /bhud polestar slim undo") end
	else
		out("usage: /bhud polestar  (what was found)  |  /bhud polestar slim  (a small, see-through guide window)  |  /bhud polestar slim undo  |  /bhud polestar look  (no window background, outlined text)  |  /bhud polestar look undo")
	end
end

------------------------------------------------------------------------------------------------ start

-- Polestar loads before BonhommeHUD when both are ticked (OptionalDeps in the .toc), so this works as the file loads.
-- For any other order nothing is created to wait with: the first read of the record (8 s after login), /bhud polestar
-- and /bhud status each try again, and the first try that finds Polestar offers the look and starts listening.
Start = function()
	if st.started then return true end
	if not PS() then return false end
	st.started = true
	local ok1, err1 = pcall(Bridge.RegisterLook)
	if not ok1 then Note("register look", err1) end
	local ok2, err2 = pcall(Bridge.Listen)
	if not ok2 then Note("listen", err2) end
	return true
end
Bridge.Start = Start
Start()
