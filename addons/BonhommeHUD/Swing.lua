-- BonhommeHUD 1.26.0 (22 Dec 2026). The game's Ranged and Main Hand bars stood on top of each other above ours. One bar for each
-- weapon now, in Edit Mode too, and a wand timer closer to the game's own.
--   * THE GAME'S OWN SWING BARS GO OFF BY THEMSELVES while any of these bars is on for the class: the game's option "Swing
--     Timer" (the CVar showSwingTimer, Options > Advanced) is switched off, which also takes them out of Edit Mode (its Swing Timer
--     box asks that CVar: EditModeManager.xml, shouldEnableCVarName). His Edit Mode layout is not touched. What the CVar was is kept
--     per character; "/bhud swing game on" brings them back, "/bhud revert" too.
--   * THE LOOK OF THE ORIGINAL: a wide bar in the middle, dark behind, the name on the left and the seconds on the right in larger
--     type, in your class colour. Bars stack and never lie on each other. On the ViewFinity S8 they stand under the aura icons,
--     between your frame and your target's, clear of the scrolling combat text; elsewhere where the game's Ranged bar stood.
--     "/bhud swing look slim" is the thin bar under the cast bar as before, for all three bars and every character.
--   * YOUR CAST BAR is your class colour on every HUD profile at login (Swing.FollowCharacter), not only on a profile where /bhud
--     cast apply was once typed: a fixed colour of another character left in the shared profile is what LP saw on the priest.
--
-- BonhommeHUD 1.16.0 (15 Dec 2026), the last pass. Nothing about what the bars measure, when they show or how they look
-- changed. Lighter: with no bar on screen and none due, a frame costs four comparisons and no game call (through 1.14.0
-- every frame read the holder's width, your speed and, five times a second, the range to your target, bars or no bars);
-- UNIT_ATTACK_SPEED reaches this file for your own unit only, where the client can filter it. "/bhud swing timeout" and
-- other words that merely begin with height, title or time get the usage line, not a setting's.
--
-- BonhommeHUD 1.9.6 (13 Dec 2026): the bars polished to sit as part of the cast bar. Nothing about what the bars measure or when they show changed; only how they look and three settings.
--   * THE LOOK IS HIS CAST BAR'S: the fill uses the very bar texture of ElvUI's player cast bar, the labels its font and
--     outline, the backdrop and border ElvUI's own colours, and every edge ElvUI's pixel size (E.mult), so the 1-pixel
--     border is one real pixel. All read only, at login and on each /bhud swing command; nothing of ElvUI's is written.
--     Without ElvUI or its cast bar the 1.9.5 look stays (solid colour, the game font, a black backdrop).
--   * SMOOTHER: a textured fill is revealed (its texture coordinates follow the fill), not squeezed, so the texture
--     does not shift while the bar grows; the spark is a 1-pixel core with a faint halo; the time text is rebuilt only
--     when the tenth of a second it shows changes, not on every frame.
--   * SETTINGS like the game's own swing bar panel, for all three bars at once: /bhud swing height 6-20 (pixels, 10 by
--     default), /bhud swing title on|off (the SWING / OFF HAND / WAND label), /bhud swing time on|off (the seconds left).
--     The width, place and scale follow the cast bar on purpose, so they are not settings.
--
-- BonhommeHUD 1.9.5 (13 Dec 2026): after a /reload mid-fight, with the swing duration and every weapon speed hidden,
-- the swing bars counted nothing until the fight ended: the time-since-last-swing fallback measured from the last swing
-- that had a duration, and after a reload there was none. Every swing's time is now kept (T[k].last), known duration or
-- not, so the second swing after the reload is timed from the first. Found by the Codex review of PR 19 and reproduced
-- by the audit; it needs PLAYER_SWING to carry a hidden duration, which the client's docs say it never does.
--
-- BonhommeHUD 1.9.4 (13 Dec 2026): three fixes from the review of 1.9.3.
--   * ONE ERROR NO LONGER HIDES EVERY BAR: an event or a frame that hits an error is skipped, said once in chat, and the
--     bars carry on. Only 5 errors within 10 seconds stop them, and /bhud swing on (or /bhud wand on, or auto) starts
--     them again without a /reload.
--   * ZONING AND DYING clear "attacking" and "wanding", so a full bar can no longer sit frozen on screen until your next
--     attack (PLAYER_ENTERING_WORLD and PLAYER_DEAD).
--   * THE SPEC is read from C_SpecializationInfo first, the global GetSpecialization only where that is missing.
--   The wand bar stays on the game's ranged swing alone: LP saw the game's own ranged bar fill on every wand shot on
--   Entropic, and that bar starts a swing only on PLAYER_SWING (Blizzard_SwingTimer.lua, SwingTimerMixin:OnEvent), so
--   the event fires per wand shot; a second trigger would only add double starts.
--
-- BonhommeHUD 1.9.3 (13 Dec 2026): main hand, off hand and wand bars, back on purpose, on the game's own swing event.
-- Drawn for this purpose, as smooth as the frame rate and in the look of the HUD. 1.9.2 had removed the melee bar because it read the combat log, which this client forbids.
-- This client hands every auto-attack to UI code through its own event instead:
--   PLAYER_SWING(swingDuration, swingType), swingType MainHand 0, OffHand 1, Ranged 2
-- (Blizzard_APIDocumentationGenerated/SwingTimerDocumentation.lua in the client's exported UI, which lists no restriction
-- on it; the game's own Edit Mode swing bars, Blizzard_SwingTimer, run on the same event, and LP saw them move in combat).
-- So every bar here starts on the swing itself, with the duration the game gives, and nothing else is read to time it:
--   * SWING (main hand) and OFF HAND: on by default for a melee class (warrior, rogue, paladin, shaman, druid, hunter)
--     unless the spec's main stat is intellect or its role is healer; off for priest, mage and warlock. OFF HAND only
--     shows once an off-hand swing happens, so a two-hander never sees it.
--   * WAND (RANGED for a hunter): on by default for priest, mage, warlock and hunter. It now starts on the game's ranged
--     swing too, not on the Shoot cast, so a spell ID is no longer compared.
-- /bhud swing on|off|auto and /bhud wand on|off|auto are kept per class (auto = the class and spec default).
-- SMOOTH: the fill is drawn from GetTime() on every frame (no ticker, no smoothing lag), a new swing starts the bar at
-- zero in the same frame the game sends it, a speed change mid-swing keeps the part already done, bars fade in (0.12 s)
-- and out (0.35 s) instead of popping, and when a bar comes or goes the others slide to their new place. Out of reach of
-- your target (the game's own C_SwingTimer.IsTargetWithinSwingRange, read 5 times a second) the bar dims.
-- READ ONLY toward the game's own swing bars: their CVar and Edit Mode settings are never touched; /bhud swing says
-- whether one of them is showing too, so you can hide it in Edit Mode yourself.
-- HIDDEN IN COMBAT: this client may hide your attack speed from addons in combat (a secret value). Nothing here takes a
-- hidden speed for "no weapon": the off-hand bar stays, and a swing whose duration is hidden takes the equipped speed,
-- else the last swing's duration, else the speed read before the fight, else the time since the last swing.
-- CORRECTION to the 1.9.1 and 1.9.2 notes below: the melee swing bars LP saw were the game's own Edit Mode swing bars
-- (Blizzard_SwingTimer), not ElvUI's. Nothing the addon prints says ElvUI draws a swing bar.
--
-- BonhommeHUD 1.9.2 (13 Dec 2026): the "blocked from an action only available to the Blizzard UI" popup on load is gone.
-- Its cause was this file: 1.9.0 registered COMBAT_LOG_EVENT_UNFILTERED at load to time the melee swing bar, and this
-- client, like retail since 12.0.0, no longer gives the combat log to addons: registering it fires ADDON_ACTION_FORBIDDEN
-- (warcraft.wiki.gg, COMBAT_LOG_EVENT: "Fires ADDON_ACTION_FORBIDDEN when attempting to register this event"). The
-- client named BonhommeHUD and showed Disable / Ignore on every login, on every character, whatever the switches said.
-- The melee swing bar read nothing but the combat log, so it cannot work here and is removed: ElvUI draws your melee swing
-- timer. /bhud swing on says so and stays off. The wand bar never needed the combat log (your
-- own Shoot and Auto Shot casts, UNIT_SPELLCAST_SUCCEEDED) and is unchanged. Nothing in BonhommeHUD registers the combat
-- log now; tests/test_bonhommehud_swing.py fails if any file does.
--
-- BonhommeHUD 1.9.1 (13 Dec 2026): the melee swing bar and the wand bar get a switch each, since ElvUI
-- already draws a melee swing timer. So the melee bar now starts OFF and the wand bar stays ON:
--   /bhud swing on|off   the melee swing bar only (main hand and off hand). Off by default: ElvUI draws yours.
--   /bhud wand on|off    the wand bar only (Shoot and Auto Shot). On by default.
--   /bhud swing test     (or /bhud wand test) shows, for 8 seconds, the bars that are switched on.
--   /bhud swing          (or /bhud wand) says which bar is on.
-- In 1.9.0 one switch, BonhommeHUDDB.swing.on, held both bars, so "/bhud swing off" hid the wand bar too. The first load of
-- 1.9.1 replaces it with .melee (false) and .wand (true, unless another swing timer addon is loaded) and says so once.
--
-- BonhommeHUD 1.9.0 (13 Dec 2026): a swing timer, a wand timer and your own cast bar's colour.
--
-- 1.8.1 had none of the three. What it adds:
--   * SWING: a thin bar right under ElvUI's player cast bar that fills from your last melee swing to the next one
--     (main hand, and a second bar for the off hand if you hold one). It shows while auto-attack is on and fades out
--     when you stop.
--   * WAND: the same bar for Shoot (a wand) and Auto Shot. It fills from your last shot to the next one. Moving holds a
--     ready shot, so a ready bar turns grey and reads HELD while you move.
--   * YOUR CAST BAR: "/bhud cast" (preview, apply, undo, same machinery as /bhud colors) gives ElvUI's player cast bar
--     your character's own colour instead of class colour. On the priest class colour is white, the same white as the
--     "you were kicked" flash, so the two could not be told apart.
--
-- COLOURS, one per character, from the design system (thebonhomme.com tokens.css), so all three bars are "yours":
--   Entropic (priest) violet #8B5CF6, Enthalpic (paladin) mint #45E0A8, Energetic (shaman) tangerine #FF9300.
--   1.15.0: replaced by the class colour (priest white, paladin pink, shaman blue); the kicked flash is tangerine.
--   Keyed by class, so any other character of the same class gets the same colour; other classes get magnesium.
--   Grey #8E8E9E is "held" (a ready wand shot while you move), white #E6E6E6 is "interrupted", as in the 1.6.0 palette.
--   Red stays reserved for the low-health edge.
--
-- WHAT IT READS (1.9.0; since 1.9.2 the combat log is not read or registered at all, see the top): your own melee swings and
-- parries from the combat log (only events whose source or target is you), your
-- own Shoot and Auto Shot casts, your weapon speeds (UnitAttackSpeed, UnitRangedDamage) and whether you are moving. It
-- writes BonhommeHUDDB.swing, and, only on /bhud cast apply, the player cast bar keys of ElvUI's live profile.
--
-- TIMING RULES, Classic's, not checked in Forever's game: every melee swing (hit or miss, Windfury's extra swings too)
-- restarts its hand's timer; a weapon speed change rescales the time left; a weapon swap restarts the timer; a parry by
-- you cuts 40% of your swing time from the time left, never below 20% of it.
--
-- ISOLATION, as for the gold plan: own frames, own events, every handler behind pcall. A fault here hides the bars and says
-- so once; it cannot reach the CVar, macro, portrait or plan code.
local _, ns = ...
ns = ns or {}
-- 1.14.0: the highlight is your class colour (BonhommeHUD.lua, Highlight); magnesium if that file is not loaded
local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local Swing = {}
ns.Swing = Swing

local max, min, abs, format, floor = math.max, math.min, math.abs, string.format, math.floor

-- 1.15.0: the bars and your cast bar are your CLASS colour, read from the game
-- (RAID_CLASS_COLORS through BonhommeHUD.lua's Highlight) each time; this table is only the fallback when the game's table
-- cannot be read. 1.9.0 to 1.14.0: violet (priest), mint (paladin), tangerine (shaman). Mint is now only for what has no class.
local KEY = { PRIEST = "FFFFFF", PALADIN = "F58CBA", SHAMAN = "0070DE" }
local KEY_NAME = { PRIEST = "priest white, Entropic", PALADIN = "paladin pink, Enthalpic", SHAMAN = "shaman blue, Energetic" }
-- 1.15.0: the kicked flash is tangerine (was white #E6E6E6): the priest's class colour is white, and the flash must differ
local MAGNESIUM, HELD, INTERRUPTED, NO_INTERRUPT, INK = "DCDCE4", "8E8E9E", "FF9300", "8E8E9E", "000000"
Swing.KEY = KEY

local BAR_H, GAP = 10, 2                    -- bar height (the default; /bhud swing height) and the gap between bars
local NEAR_H = 16                            -- 1.32.0: the height of the original's look under your own bar
local BIG_H, BIG_W, BIG_TOP = 20, 340, 267    -- 1.26.0: the original's look: height, width, and its top edge on the 4K layout
local H_MIN, H_MAX = 6, 30                  -- 1.9.6: the heights /bhud swing height takes
local FADE_IN, FADE_OUT = 0.12, 0.35        -- seconds for a bar to fade fully in or out
local LINGER = 0.6                          -- seconds a bar stays after auto-attack or the wand stops
local SLIDE = 14                            -- how fast a bar slides to a new slot (per second, exponential)
local DIM = 0.45                            -- a bar's alpha while your target is out of its reach
local RANGE_EVERY = 0.2                     -- seconds between two range reads

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d, e, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v = pcall(f, ...)
	if ok then return a, b, c, d, e, g, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v end
end
-- this client can hand addons "secret" values, which may be stored but not compared or computed with: asked first
local function Secret(v)
	if type(issecretvalue) ~= "function" then return false end
	local ok, s = pcall(issecretvalue, v)
	return not ok or s == true
end
local function N(v) if v == nil or Secret(v) then return nil end return type(v) == "number" and v or nil end
local function Hex(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end
local function Say(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. msg) end
local function Now() return N(call(GetTime)) or 0 end
local function Class() local _, c = call(UnitClass, "player") return c end
-- 1.15.0: the game's own class colour (unlifted: a bar is not small text), else the fallback table, else magnesium
function Swing.KeyHex(class)
	class = class or Class()
	local h = ns.Highlight
	if h and type(h.ClassRGB) == "function" then
		local r, g, b = h.ClassRGB(class)
		if r then return format("%02X%02X%02X", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)) end
	end
	return KEY[class] or MAGNESIUM
end

-- the game's swing types (Enum.PlayerSwingType), with the documented numbers when the enum is not there; read once
local KIND, IDS
local function SwingTypes()
	if not KIND then
		local e = type(Enum) == "table" and rawget(Enum, "PlayerSwingType")
		local function v(name, n) local x = type(e) == "table" and rawget(e, name) return type(x) == "number" and x or n end
		KIND = { [v("MainHand", 0)] = "mh", [v("OffHand", 1)] = "oh", [v("Ranged", 2)] = "ranged" }
		IDS = { mh = v("MainHand", 0), oh = v("OffHand", 1), ranged = v("Ranged", 2) }
	end
	return KIND, IDS
end

-- another swing timer addon already on screen would be a second one over the top: if one of these is loaded the first
-- time this runs, the bars start off for that class and say so once. /bhud swing on and /bhud wand on still turn them on.
local OTHERS = { "WeaponSwingTimer", "SwingTimer", "ElvUI_SwingBar", "Quartz", "MeleeSwingTimer", "SwingBar", "SwedgeTimer", "SuperSwingTimer" }
function Swing.OtherTimer()
	for _, n in ipairs(OTHERS) do
		local loaded = (C_AddOns and call(C_AddOns.IsAddOnLoaded, n)) or call(IsAddOnLoaded, n)
		if loaded then return n end
	end
end

-- which bars a class gets when you have not chosen: melee classes the swing bars, casters and hunters the ranged one
local MELEE_CLASS = { WARRIOR = true, ROGUE = true, PALADIN = true, SHAMAN = true, DRUID = true, HUNTER = true }
local RANGED_CLASS = { PRIEST = true, MAGE = true, WARLOCK = true, HUNTER = true }
Swing.MELEE_CLASS, Swing.RANGED_CLASS = MELEE_CLASS, RANGED_CLASS

-- true when the current spec is a caster or a healer (main stat intellect, or role healer), false when it is not, nil
-- when this client has no specs to ask about (then the class alone decides)
local function CasterSpec()
	local si = type(C_SpecializationInfo) == "table" and C_SpecializationInfo or nil   -- 1.9.4: the namespaced API first
	local getSpec = si and type(si.GetSpecialization) == "function" and si.GetSpecialization or GetSpecialization
	local getInfo = si and type(si.GetSpecializationInfo) == "function" and si.GetSpecializationInfo or GetSpecializationInfo
	local spec = N(call(getSpec))
	if not spec or spec <= 0 then return nil end
	local _, _, _, _, role, stat = call(getInfo, spec)
	stat = N(stat)
	if Secret(role) then role = nil end
	if role == "HEALER" or stat == 4 then return true end   -- 4 = LE_UNIT_STAT_INTELLECT
	if stat or role == "DAMAGER" or role == "TANK" then return false end
	return nil
end

-- the saved switches. 1.9.3 (v = 4): cls[class] = { melee = true|false|nil, ranged = true|false|nil }; nil follows the
-- class and spec. 1.9.0 to 1.9.2 kept one switch for every character (v 1 to 3); they are dropped once, with one line,
-- because those switches were about bars that 1.9.3 replaces.
local function DB()
	if type(BonhommeHUDDB) ~= "table" then return nil end
	local d = BonhommeHUDDB.swing
	if type(d) ~= "table" then
		d = { v = 4, cls = {} }
		BonhommeHUDDB.swing = d
		local other, cls = Swing.OtherTimer(), Class()
		if other and cls then
			d.cls[cls] = { melee = false, ranged = false }
			Say(other .. " is loaded and may draw its own swing bars, so these start off on this class. /bhud swing on and /bhud wand on turn them on.")
		end
	elseif d.v ~= 4 then
		d.melee, d.wand, d.on, d.v = nil, nil, nil, 4
		d.cls = type(d.cls) == "table" and d.cls or {}
		d.migrated = true
	end
	if type(d.cls) ~= "table" then d.cls = {} end
	return d
end
Swing.DB = DB

-- does this character get the melee bars ("melee") or the ranged bar ("ranged")? and why ("you" or "class")
function Swing.Wants(kind)
	local cls = Class()
	local d = DB()
	local o = d and cls and d.cls[cls]
	if type(o) == "table" and o[kind] ~= nil then return o[kind] == true, "you" end
	if kind == "melee" then
		if not MELEE_CLASS[cls] then return false, "class" end
		return CasterSpec() ~= true, "class"
	end
	return RANGED_CLASS[cls] == true, "class"
end

---------------------------------------------------------------------------------------------------- your cast bar (/bhud cast)

-- rows for BonhommeHUD.lua's ColorsPreview / ColorsApply: { label, hex or value, path, ... }. Every key is one ElvUI
-- ships for the player cast bar (Defaults/Profile.lua, UF_Castbar); DbSet refuses a key this ElvUI does not have.
function Swing.CastSet(class)
	class = class or Class()
	local p = "unitframe.units.player.castbar."
	local c = p .. "customColor."
	local key = Swing.KeyHex(class)
	return {
		{ "Your cast bar in your own colour, not reaction",      true, c .. "enable" },
		{ "  ... and that colour is your class colour (1.15.0)", true, c .. "useClassColor" },
		{ "  ... and reaction colour is off on it",            false, c .. "useReactionColor" },
		{ "Your colour (" .. (KEY_NAME[class] or "magnesium") .. ")", key, c .. "color" },
		{ "Interrupted: tangerine flash (white is the priest's class colour)", INTERRUPTED, c .. "colorInterrupted" },
		{ "Not interruptible: grey",                             NO_INTERRUPT, c .. "colorNoInterrupt" },
		{ "Empty part black, as on your other bars",            true, c .. "useCustomBackdrop" },
		{ "Empty part colour",                                   INK, c .. "colorBackdrop" },
		{ "Solid, not see-through",                              false, c .. "transparent" },
		{ "Latency shown at the end (queue the next cast there)", true, p .. "latency" },
		{ "Channel ticks shown (Mind Flay)",                    true, p .. "ticks" },
		{ "Tick lines 2 wide",                                   2, p .. "tickWidth" },
		{ "Spark on the moving edge",                            true, p .. "spark" },
		{ "No smoothing: the bar is where the cast is",          false, p .. "smoothbars" },
		{ "Keep a kicked cast up 0.5 s, so the white shows",     0.5, p .. "timeToHold" },
		{ "Cast bar text in magnesium",                          MAGNESIUM, p .. "textColor" },
	}
end

-- One ElvUI profile serves all three characters, so the bar's colour follows whoever logs in.
-- 1.26.0: on every HUD profile. Through 1.25.0 this returned at once unless /bhud cast apply had been typed on the very profile in
-- use, so a profile that held a fixed colour with class colour off (what 1.9.0 to 1.14.0 wrote, or a copy of it) showed one
-- character's colour on all of them, the paladin's on the priest too. Now a fixed colour that is a class colour or
-- one of this addon's old ones is taken for what it is: class colour goes on. A colour of your own is left alone, and so is
-- everything after /bhud cast undo. /bhud cast undo puts back what was there.
local OLD_KEYS = { "8B5CF6", "45E0A8", "FF9300" }
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER" }
local function OurColour(r, g, b)
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return false end
	local function near(hex) local x, y, z = Hex(hex) return abs(x - r) < 0.02 and abs(y - g) < 0.02 and abs(z - b) < 0.02 end
	for _, hex in ipairs(OLD_KEYS) do if near(hex) then return true end end
	for _, hex in pairs(KEY) do if near(hex) then return true end end
	for _, c in ipairs(CLASSES) do local hex = Swing.KeyHex(c) if hex ~= MAGNESIUM and near(hex) then return true end end
	return false
end
Swing.OurColour = OurColour
function Swing.FollowCharacter(elv)
	local hud = BonhommeHUDDB
	if type(elv) ~= "table" or type(hud) ~= "table" or (hud.castPrev ~= nil and type(hud.castPrev) ~= "table") then return false end
	if hud.enabled == false then return false end
	if call(InCombatLockdown) then return false end
	local prof, E = elv.Profile()
	if not prof or not E or type(E.db) ~= "table" then return false end
	local applied = type(hud.castPrev) == "table" and type(hud.castPrev[prof]) == "table"
	if not applied and (type(hud.castOff) == "table" and hud.castOff[prof] or not (ns.Core and call(ns.Core.IsHud, prof) == true)) then return false end
	local c = "unitframe.units.player.castbar.customColor."
	if elv.Get(E.db, c .. "enable") ~= true then return false end
	local ours = OurColour(elv.Get(E.db, c .. "color.r"), elv.Get(E.db, c .. "color.g"), elv.Get(E.db, c .. "color.b"))
	local byClass = elv.Get(E.db, c .. "useClassColor")
	if byClass == false and not ours then return false end     -- picked by you, after /bhud cast apply or a login of ours too
	if not applied and not ours then return false end          -- a colour of your own, or class colour on already with nothing of ours under it
	local moved, before = false, {}
	local function set(path, v, near)
		local cur = elv.Get(E.db, path)
		if cur == nil or cur == v or (near and type(cur) == "number" and abs(cur - v) <= 0.003) then return end
		before[path] = cur
		elv.Set(E.db, path, v)
		moved = true
	end
	if ours and byClass == false then set(c .. "useClassColor", true) set(c .. "useReactionColor", false) end
	local r, g, b = Hex(Swing.KeyHex())
	for k, v in pairs({ r = r, g = g, b = b }) do set(c .. "color." .. k, v, true) end
	if moved and not applied then                               -- so that /bhud cast undo puts it back
		hud.castPrev = hud.castPrev or {}
		hud.castPrev[prof] = before
	elseif moved then
		for path, was in pairs(before) do if hud.castPrev[prof][path] == nil then hud.castPrev[prof][path] = was end end
	end
	if moved then elv.Apply() end
	return moved
end


---------------------------------------------------------------------------------------------------- the timers

-- one timer per hand: start (GetTime of the swing) and dur (seconds); dur 0 means no swing yet
local T = { mh = { start = 0, dur = 0 }, oh = { start = 0, dur = 0 }, ranged = { start = 0, dur = 0 } }
local S = { attacking = false, autoRepeat = false, meleeStopped = 0, rangedStopped = 0, testUntil = 0, fault = false,
	melee = false, ranged = false, outOfRange = {}, rangeAt = 0, swings = 0, speed = {}, moving = false,
	look = { h = BAR_H, title = true, time = true }, media = nil }
Swing.T, Swing.S = T, S

-- the speed your gear gives a hand right now: UnitAttackSpeed's main and off hand, and its third return (or
-- UnitRangedDamage) for the ranged slot. Returns seconds or nil, and a second value true when the game hid the speed
-- (a secret value, in combat): nil with "hidden" means "not known now", never "no weapon". A plain reading is kept in
-- S.speed so a swing in combat can still be timed when everything else is hidden.
local function Equipped(k)
	local mh, oh, rs = call(UnitAttackSpeed, "player")
	local v
	if k == "mh" then v = mh elseif k == "oh" then v = oh
	else
		v = rs
		if v == nil or (not Secret(v) and not ((N(v) or 0) > 0)) then v = (call(UnitRangedDamage, "player")) end
	end
	if Secret(v) then return nil, true end
	v = N(v)
	if v and v > 0 then S.speed[k] = v return v, false end
	return nil, false
end
Swing.Equipped = Equipped

-- read every hand's speed while the game still shows it (login, auto-attack on and off, weapon changes)
local function Remember() Equipped("mh") Equipped("oh") Equipped("ranged") end

-- true only when the game plainly says there is no off-hand weapon; a hidden answer keeps the off-hand bar
local function NoOffhand()
	local has = call(OffhandHasWeapon)
	if has ~= nil and not Secret(has) then return not has end
	local v, hidden = Equipped("oh")
	return v == nil and not hidden
end
Swing.NoOffhand = NoOffhand

local function Restart(t, dur, now)
	if not dur or dur <= 0 then return false end
	t.start, t.dur = now or Now(), dur
	return true
end
function Swing.Left(t, now) if t.dur <= 0 then return 0 end return max(0, t.start + t.dur - (now or Now())) end

-- a speed change mid-swing keeps the part already done (haste, slows)
local function Rescale(t, new, now)
	if not new or new <= 0 or t.dur <= 0 or abs(new - t.dur) < 1e-3 then return end
	now = now or Now()
	if now >= t.start + t.dur then return end
	local frac = min(1, max(0, (now - t.start) / t.dur))
	t.start, t.dur = now - frac * new, new
end

-- the game's own swing: the only thing that starts a bar
function Swing.OnSwing(duration, swingType, now)
	local kind = N(swingType)
	if kind == nil then return false end
	local k = (SwingTypes())[kind]
	if not k then return false end
	now = now or Now()
	local prev = T[k].last or 0                         -- 1.9.5: every swing's time is kept, even one with no usable
	T[k].last = now                                     -- duration, so the gap below has a first swing to measure from
	local dur = N(duration)
	if not dur or dur <= 0 then                         -- a secret or missing duration
		dur = Equipped(k) or (T[k].dur > 0 and T[k].dur) or S.speed[k]
		if not dur and prev > 0 then                      -- last resort: the time since this hand's last swing
			local gap = now - prev
			if gap >= 0.8 and gap <= 6 then dur = gap end
		end
	end
	if Restart(T[k], dur, now) then S.swings = S.swings + 1 return true end
	return false
end

-- what decides the defaults: called at login, on a spec change and after every switch
local function Recompute()
	S.melee = (Swing.Wants("melee"))
	S.ranged = (Swing.Wants("ranged"))
end
Swing.Recompute = Recompute

---------------------------------------------------------------------------------------------------- the bars

local holder, bars, order = nil, {}, { "mh", "oh", "ranged" }

local function Anchor()
	return _G.ElvUF_PlayerCastbarMover or (_G.ElvUF_Player_CastBar and (_G.ElvUF_Player_CastBar.Holder or _G.ElvUF_Player_CastBar))
end

local function RangedLabel() return Class() == "HUNTER" and "RANGED" or "WAND" end

-- 1.9.6, the look. Read only from his ElvUI: the player cast bar's own bar texture and font, ElvUI's backdrop and border
-- colours and its pixel size, so the three bars read as part of the cast bar. Every read falls back to the 1.9.5 look.
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local function ElvE() local e = type(ElvUI) == "table" and ElvUI[1] return type(e) == "table" and e or nil end
local function CastBar()
	local p = _G.ElvUF_Player
	if type(p) == "table" and type(p.Castbar) == "table" then return p.Castbar end
	local c = _G.ElvUF_Player_CastBar
	return type(c) == "table" and c or nil
end
-- ElvUI keeps a colour as { r, g, b(, a) } or { r = , g = , b = (, a = ) }
local function RGBA(t, a)
	if type(t) ~= "table" then return nil end
	local r, g, b = N(t.r or t[1]), N(t.g or t[2]), N(t.b or t[3])
	if not (r and g and b) then return nil end
	return { r, g, b, N(t.a or t[4]) or a or 1 }
end
local function Plain(v) return v ~= nil and not Secret(v) end
function Swing.Media()
	local m = { font = FONT, outline = "OUTLINE", tex = nil, bg = { 0, 0, 0, 0.85 }, border = { 0, 0, 0, 1 }, px = 1, from = "1.9.5 look" }
	local E = ElvE()
	if E then
		local mult = N(E.mult)
		if mult and mult > 0 and mult <= 4 then m.px = mult end
		local med = type(E.media) == "table" and E.media or nil
		if med then
			if Plain(med.normFont) and type(med.normFont) == "string" and med.normFont ~= "" then m.font = med.normFont end
			if Plain(med.normTex) and type(med.normTex) == "string" and med.normTex ~= "" then m.tex = med.normTex end
			m.bg = RGBA(med.backdropfadecolor) or RGBA(med.backdropcolor, 0.85) or m.bg
			m.border = RGBA(med.bordercolor) or m.border
			m.from = "ElvUI"
		end
	end
	local cb = CastBar()
	if cb then
		local t = call(cb.GetStatusBarTexture, cb)
		local file = type(t) == "table" and call(t.GetTexture, t) or nil
		if Plain(file) and ((type(file) == "string" and file ~= "") or type(file) == "number") then m.tex = file end
		local txt = cb.Text
		if type(txt) == "table" then
			local f, _, flags = call(txt.GetFont, txt)
			if Plain(f) and type(f) == "string" and f ~= "" then m.font = f end
			if Plain(flags) and type(flags) == "string" then m.outline = flags end
		end
		m.from = "your ElvUI cast bar"
	end
	return m
end

-- the saved look: { slim = true (the thin bars), h = 6..30, title = false (hidden), time = false (hidden) }; anything else is the default
local function Look(near)
	local d = DB()
	local l = d and type(d.look) == "table" and d.look or {}
	local h = N(l.h)
	local big = l.slim ~= true
	return { h = (h and h >= H_MIN and h <= H_MAX) and floor(h) or (big and (near and NEAR_H or BIG_H) or BAR_H), usual = big and (near and NEAR_H or BIG_H) or BAR_H, title = l.title ~= false, time = l.time ~= false, big = big }
end
Swing.Look = Look

local function NewBar(label)
	local f = CreateFrame("Frame", nil, holder)
	f:SetHeight(BAR_H)
	local edge = f:CreateTexture(nil, "BACKGROUND", nil, -1)  -- the 1-pixel border: the frame itself, in border colour
	edge:SetAllPoints(f)
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, 0)     -- the backdrop, one pixel in from the edge
	local fill = f:CreateTexture(nil, "ARTWORK")
	fill:SetColorTexture(1, 1, 1, 1)
	local glow = f:CreateTexture(nil, "OVERLAY", nil, 0)     -- the spark: a faint halo round a 1-pixel core
	glow:SetColorTexture(1, 1, 1, 0.22)
	glow:SetPoint("TOP", fill, "TOPRIGHT", 0, 0)
	glow:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, 0)
	local spark = f:CreateTexture(nil, "OVERLAY", nil, 1)
	spark:SetColorTexture(1, 1, 1, 0.95)
	spark:SetPoint("TOP", fill, "TOPRIGHT", 0, 0)
	spark:SetPoint("BOTTOM", fill, "BOTTOMRIGHT", 0, 0)
	local name = f:CreateFontString(nil, "OVERLAY")
	name:SetFont(FONT, 8, "OUTLINE")
	name:SetPoint("LEFT", f, "LEFT", 3, 0)
	name:SetText(label)
	name:SetTextColor(Hex(MAGNESIUM))
	local time = f:CreateFontString(nil, "OVERLAY")
	time:SetFont(FONT, 8, "OUTLINE")
	time:SetPoint("RIGHT", f, "RIGHT", -3, 0)
	time:SetTextColor(Hex(MAGNESIUM))
	f.edge, f.bg, f.fill, f.glow, f.spark, f.label, f.time, f.labelText = edge, bg, fill, glow, spark, name, time, label
	f.a, f.y, f.ty, f.shownText, f.color, f.tenths, f.px = 0, nil, 0, nil, nil, nil, 1
	f:SetAlpha(0)
	f:Hide()
	return f
end

-- puts the look on one bar: height, border, backdrop, fill texture, spark, fonts, title and time shown or not
local function Skin(bar)
	local m, l = S.media or Swing.Media(), S.look
	local px = m.px
	bar.px = px
	bar:SetHeight(l.h)
	bar.edge:SetColorTexture(m.border[1], m.border[2], m.border[3], m.border[4])
	bar.bg:ClearAllPoints()
	bar.bg:SetPoint("TOPLEFT", bar, "TOPLEFT", px, -px)
	bar.bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -px, px)
	bar.bg:SetColorTexture(m.bg[1], m.bg[2], m.bg[3], m.bg[4])
	bar.fill:ClearAllPoints()
	bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", px, -px)
	bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", px, px)
	if m.tex then bar.fill:SetTexture(m.tex) bar.textured = true
	else bar.fill:SetColorTexture(1, 1, 1, 1) bar.textured = false end
	bar.color = nil                                       -- repaint the colour on the next frame
	bar.spark:SetWidth(px)
	bar.glow:SetWidth(4 * px)
	local size = S.high and min(S.high, l.h) or l.big and max(9, min(17, floor(l.h * 0.62 + 0.5))) or max(7, min(12, floor(l.h * 0.8 + 0.5)))
	bar.label:SetFont(m.font, size, m.outline)
	bar.time:SetFont(m.font, size, m.outline)
	local inset = l.big and 8 or 3 * px + 1
	bar.label:ClearAllPoints() bar.label:SetPoint("LEFT", bar, "LEFT", inset, 0)
	bar.time:ClearAllPoints() bar.time:SetPoint("RIGHT", bar, "RIGHT", -inset, 0)
	if l.title then bar.label:Show() else bar.label:Hide() end
	if l.time then bar.time:Show() else bar.time:Hide() end
	if ns.Soft then call(ns.Soft.Swing, bar) end          -- 1.34.0: round ends
end

local function Build()
	if holder then return holder end
	holder = CreateFrame("Frame", "BonhommeHUDSwing", UIParent)
	holder:SetFrameStrata("MEDIUM")
	holder:EnableMouse(false)
	bars.mh, bars.oh, bars.ranged = NewBar("SWING"), NewBar("OFF HAND"), NewBar(RangedLabel())
	Swing.bars = bars
	return holder
end

-- 1.26.0: where the game's own Ranged bar stands: middle, top edge and width in UIParent's units, or nothing
local function GameSpot()
	local f = _G.SwingTimerRangedFrame
	if type(f) ~= "table" then return nil end
	local x, y = call(f.GetCenter, f)
	x, y = N(x), N(y)
	local w, h = N(call(f.GetWidth, f)), N(call(f.GetHeight, f))
	local fs, us = N(call(f.GetEffectiveScale, f)), N(call(UIParent.GetEffectiveScale, UIParent))
	if not (x and y and w and h and fs and us) or us <= 0 or w < 60 then return nil end
	local k = fs / us
	return x * k, (y + h / 2) * k, max(160, min(420, w * k))
end

local function Place()
	Build()
	local a = Anchor()
	holder:ClearAllPoints()
	local near = ns.Near and call(ns.Near.Spot)          -- 1.32.0: your own bar, when they are to hang from it (/bhud near)
	S.look = Look(near)
	local x, top, wide
	if near then
	elseif S.look.big then
		if ns.Core and call(ns.Core.S8Active) == true then top, wide = BIG_TOP, BIG_W
		else x, top, wide = GameSpot() end
	end
	S.placed = near and "near" or top and (x and "game" or "middle") or a and "castbar" or "centre"
	if near then
		holder:SetPoint("TOPLEFT", near, "BOTTOMLEFT", -1, -ns.Near.GAP)
		holder:SetPoint("TOPRIGHT", near, "BOTTOMRIGHT", 1, -ns.Near.GAP)
		wide = N(call(near.GetWidth, near))
	elseif top then
		if x then holder:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, top) else holder:SetPoint("TOP", UIParent, "BOTTOM", 0, top) end
	elseif a then
		holder:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 0, -GAP)
		holder:SetPoint("TOPRIGHT", a, "BOTTOMRIGHT", 0, -GAP)
	else
		holder:SetPoint("TOP", UIParent, "BOTTOM", 0, 200)
	end
	local w = wide or a and N(call(a.GetWidth, a)) or 0
	holder:SetWidth(w > 0 and w or 220)
	S.media = Swing.Media()              -- 1.9.6: read again on every Place (login, zoning, commands)
	holder:SetHeight(3 * (S.look.h + GAP))
	for _, k in ipairs(order) do Skin(bars[k]) bars[k].placedY = nil end
	local names = S.look.big and { mh = "Main Hand", oh = "Off Hand", ranged = RangedLabel() == "WAND" and "Wand" or "Ranged" } or { mh = "SWING", oh = "OFF HAND", ranged = RangedLabel() }
	for _, k in ipairs(order) do bars[k].labelText = names[k] bars[k].label:SetText(names[k]) end
	return holder
end
Swing.Place = Place
-- 1.33.1: letters as high as those on your own bar while they hang under it (Near.lua); nil: the size that goes with their height
function Swing.Fit(high)
	if S.high == high then return end
	S.high = high
	if holder then for _, k in ipairs(order) do Skin(bars[k]) end end
end
-- 1.32.0: the height the bars that are on for you may take together, for the room under your own bar
function Swing.Room()
	local n = (S.melee and (T.oh.dur > 0 and 2 or 1) or 0) + (S.ranged and 1 or 0)
	return n * (S.look.h + GAP) - (n > 0 and GAP or 0)
end

-- is the target out of reach of this hand? Only a plain false from the game dims a bar; nil (no target, no check) never does
local function ReadRange(now)
	if now < S.rangeAt then return end
	S.rangeAt = now + RANGE_EVERY
	local f = type(C_SwingTimer) == "table" and C_SwingTimer.IsTargetWithinSwingRange
	local _, ids = SwingTypes()
	for _, k in ipairs(order) do
		local r
		if type(f) == "function" then r = call(f, ids[k]) end
		S.outOfRange[k] = (not Secret(r)) and r == false or false
	end
end

-- paints one bar's fill, colour, spark and text for this frame
local function Paint(bar, t, held, now, width)
	local left = Swing.Left(t, now)
	local frac = t.dur > 0 and min(1, max(0, 1 - left / t.dur)) or 1
	local px = bar.px or 1
	bar.fill:SetWidth(max(px, (width - 2 * px) * frac))
	if bar.textured then bar.fill:SetTexCoord(0, max(0.001, frac), 0, 1) end   -- reveal the texture, do not squeeze it
	local ready = left <= 0
	local color, text
	if held and ready then
		color, text = HELD, "HELD"
	elseif ready then
		color, text = Swing.KeyHex(), ""
	else
		color = Swing.KeyHex()
		local tenths = floor(left * 10 + 0.5)              -- the text changes ten times a second, not every frame
		if tenths ~= bar.tenths then bar.tenths = tenths bar.tenthText = format("%.1f", tenths / 10) end
		text = bar.tenthText
	end
	if ready then bar.tenths = nil end
	local running = not ready
	if bar.sparkOn ~= running then
		bar.sparkOn = running
		if running then bar.spark:Show() bar.glow:Show() else bar.spark:Hide() bar.glow:Hide() end
	end
	if bar.color ~= color then
		bar.color = color
		if bar.textured then bar.fill:SetVertexColor(Hex(color)) else bar.fill:SetColorTexture(Hex(color)) end
	end
	if bar.shownText ~= text then bar.shownText = text bar.time:SetText(text) end
end

-- should this bar be on screen this frame? While you attack (or wand), yes; after that it stays LINGER seconds past
-- whichever came last, the end of its swing or the moment you stopped, then fades out.
local function Live(k, now, test)
	local t = T[k]
	local on, engaged, stopped
	if k == "ranged" then on, engaged, stopped = S.ranged, S.autoRepeat, S.rangedStopped
	else on, engaged, stopped = S.melee, S.attacking, S.meleeStopped end
	if not on then return false end
	if k == "oh" and t.dur <= 0 then return false end      -- no off-hand swing yet: a two-hander never sees this bar
	if engaged or (test and t.dur > 0) then return true end
	if t.dur <= 0 then return false end
	return now - max(stopped, t.start + t.dur) < LINGER
end

-- one frame: which bars are live, where each one goes, how faded it is, and what it shows. dt nil (a direct call)
-- snaps every fade and slide to its end, so a command or a test sees the settled picture at once.
function Swing.Update(now, dt)
	if not holder then return 0 end
	if S.fault then holder:Hide() return 0 end            -- stopped after repeated errors: nothing draws until "on"
	now = now or Now()
	if not DB() then holder:Hide() return 0 end
	local test = now < S.testUntil
	-- 1.16.0: nothing on screen and nothing due: no width, speed or range is read, and no bar is touched
	local l1, l2, l3 = Live("mh", now, test), Live("oh", now, test), Live("ranged", now, test)
	if not (l1 or l2 or l3) and bars.mh.a <= 0 and bars.oh.a <= 0 and bars.ranged.a <= 0 then
		S.idle = (S.idle or 0) + 1
		if holder:IsShown() then holder:Hide() end
		return 0
	end
	local liveOf = { mh = l1, oh = l2, ranged = l3 }
	local width = N(call(holder.GetWidth, holder)) or 220
	-- the move events, or a plain speed: asked only while the wand bar is up, the one bar it greys
	local moving = (l3 or bars.ranged.a > 0) and (S.moving or (N(call(GetUnitSpeed, "player")) or 0) > 0) or false
	ReadRange(now)
	local slot, shown = 0, 0
	local lift = S.placed == "near" and call(ns.Near.Lift) or 0          -- under your cast bar while it shows
	for _, k in ipairs(order) do
		local bar = bars[k]
		local live = liveOf[k]
		local target = live and (S.outOfRange[k] and DIM or 1) or 0
		if live then
			bar.ty = -lift - slot * (S.look.h + GAP)
			slot = slot + 1
		end
		if dt then
			local step = dt / (target > bar.a and FADE_IN or FADE_OUT)
			bar.a = target > bar.a and min(target, bar.a + step) or max(target, bar.a - step)
		else
			bar.a = target
		end
		if bar.a > 0 then
			if bar.y == nil or not dt then bar.y = bar.ty
			else bar.y = bar.y + (bar.ty - bar.y) * min(1, dt * SLIDE) end
			if abs(bar.y - bar.ty) < 0.05 then bar.y = bar.ty end
			if bar.placedY ~= bar.y then
				bar:ClearAllPoints()
				bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, bar.y)
				bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, bar.y)
				bar.placedY = bar.y
			end
			Paint(bar, T[k], k == "ranged" and moving, now, width)
			bar:SetAlpha(bar.a)
			if not bar:IsShown() then bar:Show() end
			shown = shown + 1
		elseif bar:IsShown() then
			bar:Hide()
			bar.y = nil
		end
	end
	if shown > 0 then if not holder:IsShown() then holder:Show() end elseif holder:IsShown() then holder:Hide() end
	return slot
end

-- the game's own swing bars (Edit Mode), read only: which of them is showing right now
local GAME_BARS = { "SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame" }
function Swing.GameBarsShowing()
	local out = {}
	for _, n in ipairs(GAME_BARS) do
		local f = _G[n]
		if type(f) == "table" and call(f.IsShown, f) == true and (N(call(f.GetAlpha, f)) or 1) > 0 then out[#out + 1] = n end
	end
	return out
end

-- 1.26.0: are the game's own swing bars to be off? While one of these bars is on for this class, unless you asked for them
function Swing.HidesGame()
	local d, hud = DB(), BonhommeHUDDB
	return d ~= nil and d.game ~= true and type(hud) == "table" and hud.enabled ~= false and (S.melee or S.ranged) and true or false
end

-- puts the game's option where it belongs, never in a fight. What it was is kept per character (the client may keep it so) and
-- goes back when these bars are off, on /bhud swing game on and on /bhud revert. "back" forces that
local GAME_CVAR = "showSwingTimer"
local function CVarOf() return type(C_CVar) == "table" and C_CVar or {} end
function Swing.GameBars(back)
	local d = DB()
	local key = ns.Core and call(ns.Core.Key)
	if not d or not key then return nil end
	if call(InCombatLockdown) then S.gameDue = true return nil end
	S.gameDue = nil
	local get, set = CVarOf().GetCVar or GetCVar, CVarOf().SetCVar or SetCVar
	local cur = call(get, GAME_CVAR)
	local hide = not back and Swing.HidesGame()
	d.gameWas = type(d.gameWas) == "table" and d.gameWas or {}
	if hide then
		if cur ~= nil and cur ~= "0" and cur ~= false then
			if d.gameWas[key] == nil then d.gameWas[key] = tostring(cur) end
			call(set, GAME_CVAR, "0")
		elseif cur == "0" and d.gameWas[key] == nil then
			-- off already. Where the option is the account's, another character's login may have done it: what it was then is kept for
			-- this one too. Where the client says that it is per character, it was this character's own choice
			local _, _, _, perChar = call(CVarOf().GetCVarInfo or GetCVarInfo, GAME_CVAR)
			if perChar ~= true then for _, was in pairs(d.gameWas) do d.gameWas[key] = was break end end
		end
	else
		local was = d.gameWas[key]
		if was ~= nil then
			if cur == "0" then call(set, GAME_CVAR, was) end
			d.gameWas[key] = nil
		end
	end
	if next(d.gameWas) == nil then d.gameWas = nil end
	-- a client that draws them all the same: see-through instead, looked at again on each swing
	for _, n in ipairs(GAME_BARS) do
		local f = _G[n]
		if type(f) == "table" and type(f.SetAlpha) == "function" then
			S.faded = S.faded or {}
			if hide and call(f.IsShown, f) == true and (N(call(f.GetAlpha, f)) or 1) > 0 then
				if S.faded[n] == nil then S.faded[n] = N(call(f.GetAlpha, f)) or 1 end
				call(f.SetAlpha, f, 0)
			elseif not hide and S.faded[n] then
				call(f.SetAlpha, f, S.faded[n])
				S.faded[n] = nil
			end
		end
	end
	return hide
end
-- on a swing, in a fight too: alpha is no protected call. Three reads, and only while the game's bars are to be off
local function StillShowing()
	if not Swing.HidesGame() then return end
	for _, n in ipairs(GAME_BARS) do
		local f = _G[n]
		if type(f) == "table" and call(f.IsShown, f) == true and (N(call(f.GetAlpha, f)) or 1) > 0 then
			S.faded = S.faded or {}
			if S.faded[n] == nil then S.faded[n] = N(call(f.GetAlpha, f)) or 1 end
			call(f.SetAlpha, f, 0)
		end
	end
end

---------------------------------------------------------------------------------------------------- events

local ev = CreateFrame("Frame")
-- 1.9.4: one error skips that event or frame and is said once; ERR_LIMIT errors within ERR_WINDOW seconds stop the
-- bars (a fault on every frame reaches that in a few frames). /bhud swing on|auto or /bhud wand on|auto start them again.
local ERR_LIMIT, ERR_WINDOW = 5, 10
local function Fault(err)
	if S.fault then return end
	local now = Now()
	local kept = {}
	for _, t in ipairs(S.errs or {}) do if now - t < ERR_WINDOW then kept[#kept + 1] = t end end
	kept[#kept + 1] = now
	S.errs = kept
	if #kept >= ERR_LIMIT then
		S.fault = true
		if holder then pcall(holder.Hide, holder) end
		Say("the swing and wand bars stopped after repeated errors and are hidden; /bhud swing on or /bhud wand on starts them again (" .. tostring(err) .. ")")
	elseif not S.errSaid then
		S.errSaid = true
		Say("a swing bar update hit an error and was skipped; the bars carry on (" .. tostring(err) .. ")")
	end
end
Swing.Fault = Fault

local handlers = {}
function handlers.PLAYER_LOGIN()
	local d = DB()
	Recompute()
	Place()
	if d and d.migrated then
		d.migrated = nil
		Say(("1.9.3: the swing bars are back, on the game's own swing event. On this %s: swing bar %s, wand bar %s. /bhud swing and /bhud wand on|off|auto switch them per class."):format(
			string.lower(tostring(Class() or "character")), S.melee and "ON" or "OFF", S.ranged and "ON" or "OFF"))
	end
end
-- 1.9.4: zoning or dying ends auto-attack and Shoot without a stop event, so the flags are cleared here
local function Disengage()
	local now = Now()
	if S.attacking then S.attacking = false S.meleeStopped = now end
	if S.autoRepeat then S.autoRepeat = false S.rangedStopped = now end
end
function handlers.PLAYER_DEAD() Disengage() end
function handlers.PLAYER_ENTERING_WORLD()
	Disengage()
	Remember()
	Recompute()
	Place()
	Swing.GameBars()
	if C_Timer then C_Timer.After(3, function() pcall(Swing.GameBars) end) end         -- the name is not always there at once
	if C_Timer and type(ns.Elv) == "table" then C_Timer.After(5, function() pcall(Swing.FollowCharacter, ns.Elv) end) end
end
function handlers.PLAYER_REGEN_ENABLED() if S.gameDue then Swing.GameBars() end end
function handlers.PLAYER_SWING(duration, swingType) Swing.OnSwing(duration, swingType) StillShowing() end
function handlers.PLAYER_ENTER_COMBAT() S.attacking = true Remember() end            -- auto-attack switched on
function handlers.PLAYER_LEAVE_COMBAT() S.attacking = false S.meleeStopped = Now() Remember() end
function handlers.START_AUTOREPEAT_SPELL() S.autoRepeat = true end         -- Shoot or Auto Shot switched on
function handlers.STOP_AUTOREPEAT_SPELL() S.autoRepeat = false S.rangedStopped = Now() end
function handlers.UNIT_ATTACK_SPEED(unit)
	if unit ~= "player" then return end
	local now = Now()
	Rescale(T.mh, Equipped("mh"), now) Rescale(T.oh, Equipped("oh"), now)   -- a hidden speed: kept until the next swing
	if NoOffhand() then T.oh.dur = 0 end
end
-- a weapon swap: a running swing restarts at the new weapon's speed, as the game's own bars do
local function Swapped(only)
	local now = Now()
	Remember()
	for _, k in ipairs(order) do
		if (not only or only == k) and Swing.Left(T[k], now) > 0 then Restart(T[k], Equipped(k), now) end
	end
	if NoOffhand() then T.oh.dur = 0 end                  -- no off-hand weapon any more: its bar goes
end
function handlers.WEAPON_SLOT_CHANGED() Swapped() end
function handlers.PLAYER_EQUIPMENT_CHANGED(slot)
	if slot == 16 then Swapped("mh") elseif slot == 17 then Swapped("oh") elseif slot == 18 then Swapped("ranged") end
end
function handlers.PLAYER_STARTED_MOVING() S.moving = true end
function handlers.PLAYER_STOPPED_MOVING() S.moving = false end
function handlers.PLAYER_SPECIALIZATION_CHANGED(unit) if unit == nil or unit == "player" then Recompute() Swing.GameBars() end end
function handlers.ACTIVE_TALENT_GROUP_CHANGED() Recompute() Swing.GameBars() end
-- NO combat log handler, and none may come back: COMBAT_LOG_EVENT_UNFILTERED (and COMBAT_LOG_EVENT) are forbidden to
-- addons in this client, and the attempt alone shows the "blocked from an action" popup naming BonhommeHUD (1.9.2).

local function Valid(e)
	if type(C_EventUtils) == "table" and type(C_EventUtils.IsEventValid) == "function" then
		local ok, v = pcall(C_EventUtils.IsEventValid, e)
		if ok and v == false then return false end
	end
	return true
end
-- 1.16.0: your own unit's speed changes only, where the client can filter them (every unit's reached this file before)
local function OwnUnitEvent(f, e)
	if type(f.RegisterUnitEvent) == "function" and pcall(f.RegisterUnitEvent, f, e, "player") then return true end
	return (pcall(f.RegisterEvent, f, e))
end
for e in pairs(handlers) do
	if Valid(e) then
		if e == "UNIT_ATTACK_SPEED" then OwnUnitEvent(ev, e) else pcall(ev.RegisterEvent, ev, e) end
	end
end
ev:SetScript("OnEvent", function(_, e, ...)
	if S.fault then return end
	local h = handlers[e]
	if not h then return end
	local ok, err = pcall(h, ...)
	if not ok then Fault(err) end
end)
ev:SetScript("OnUpdate", function(_, elapsed)
	if S.fault or not holder then return end
	local ok, err = pcall(Swing.Update, nil, N(elapsed) or 0.016)
	if not ok then Fault(err) end
end)
Swing.handlers = handlers

---------------------------------------------------------------------------------------------------- /bhud swing, /bhud wand

local function OnOff(b) return b and "ON" or "OFF" end
local function State()
	local m, mw = Swing.Wants("melee")
	local r, rw = Swing.Wants("ranged")
	local why = function(w) return w == "you" and "your choice" or "class default" end
	return ("swing bar %s (%s), %s bar %s (%s)"):format(OnOff(m), why(mw), string.lower(RangedLabel()), OnOff(r), why(rw))
end

-- which = "melee" (/bhud swing) or "ranged" (/bhud wand). on, off and auto are kept for this class only.
function Swing.Command(arg, out, which)
	out = out or Say
	which = which == "wand" and "ranged" or which == "ranged" and "ranged" or "melee"
	arg = arg or ""
	local cmd = which == "ranged" and "/bhud wand" or "/bhud swing"
	if S.fault then
		if arg ~= "on" and arg ~= "auto" then out("the swing and wand bars stopped after repeated errors; " .. cmd .. " on starts them again") return end
		S.fault, S.errs, S.errSaid = false, {}, false            -- 1.9.4: on or auto starts them again, no /reload
	end
	local d = DB()
	if not d then out("still loading -- try again in a second") return end
	local cls = Class() or "?"
	if arg == "on" or arg == "off" or arg == "auto" then
		d.cls[cls] = type(d.cls[cls]) == "table" and d.cls[cls] or {}
		if arg == "auto" then d.cls[cls][which] = nil else d.cls[cls][which] = arg == "on" end
		if next(d.cls[cls]) == nil then d.cls[cls] = nil end
		Recompute()
		Place()
		Swing.GameBars()
		local ok, err = pcall(Swing.Update)
		if not ok then Fault(err) return end
		out(State() .. " on this " .. string.lower(cls) .. ".")
	elseif arg == "game" or arg == "game on" or arg == "game off" then
		if arg ~= "game" then
			d.game = arg == "game on" or nil
			if call(InCombatLockdown) then S.gameDue = true out("the game's own swing bars: changed as soon as the fight ends.") return end
			Swing.GameBars()
		end
		out("the game's own swing bars (Main Hand, Off Hand, Ranged) are " .. (d.game and "left to the game: Edit Mode and Options > Advanced show and hide them."
			or Swing.HidesGame() and "switched off, in Edit Mode too, because these bars time the same swings. /bhud swing game on brings them back."
			or "left as they are: no bar of BonhommeHUD is on for this class.") .. " Your Edit Mode layout is not changed.")
	elseif arg:match("^look%f[%A]") then
		local val = arg:match("^look%s*(.-)$")
		if val ~= "big" and val ~= "slim" then out("usage: " .. cmd .. " look big|slim   (now " .. (S.look.big and "big, like the game's own bar" or "slim, under your cast bar") .. ")") return end
		d.look = type(d.look) == "table" and d.look or {}
		d.look.slim = val == "slim" or nil
		d.look.h = nil
		if next(d.look) == nil then d.look = nil end
		Place()
		local ok, err = pcall(Swing.Update)
		if not ok then Fault(err) return end
		out("swing, off hand and wand bars: " .. (S.look.big and "big, like the game's own bar, in the middle" or "slim, under your cast bar") .. " (every character).")
	elseif arg == "test" then
		if not (S.melee or S.ranged) then out("both bars are off on this class: /bhud swing on or /bhud wand on first") return end
		Place()
		local now = Now()
		if S.melee then
			Restart(T.mh, Equipped("mh") or 3.0, now - 1.2)
			local oh = Equipped("oh")
			if oh then Restart(T.oh, oh, now - 0.4) end
		end
		if S.ranged then Restart(T.ranged, Equipped("ranged") or 1.8, now - 0.6) end
		S.testUntil = now + 8
		local ok, err = pcall(Swing.Update)
		if not ok then Fault(err) return end
		out("showing the bars that are on for 8 seconds, in " .. (KEY_NAME[Class()] or "magnesium") .. " -- " .. State())
	elseif arg == "" or arg == "status" then
		local mh, oh, rs = Equipped("mh"), Equipped("oh"), Equipped("ranged")
		local game = Swing.GameBarsShowing()
		out(("%s. Colour #%s (%s). Speeds: main hand %s s%s, ranged %s s. Timed by the game's own swing event (%d swings seen). Under: %s.%s"):format(
			State(), Swing.KeyHex(), KEY_NAME[Class()] or "magnesium",
			mh and format("%.2f", mh) or "?", oh and format(", off hand %.2f s", oh) or "", rs and format("%.2f", rs) or "?", S.swings,
			S.placed == "near" and "your own bar (/bhud near off: back in their own place)" or S.placed == "middle" and "the aura icons, in the middle of the 4K layout" or S.placed == "game" and "nothing, where the game's own Ranged bar stood" or Anchor() and "your ElvUI cast bar" or "the screen centre (no ElvUI cast bar found)",
			#game > 0 and (" The game's own swing bars are showing too (" .. table.concat(game, ", ") .. "): " .. (d.game and "/bhud swing game off hides them." or "/bhud swing game says why.")) or Swing.HidesGame() and " The game's own swing bars are off (/bhud swing game on brings them back)." or ""))
		local l, m = S.look, S.media or Swing.Media()
		out(("Look: %d px high, title %s, time %s; texture, font and border from %s."):format(l.h, OnOff(l.title), OnOff(l.time), m.from))
	elseif arg:match("^height%f[%A]") or arg:match("^title%f[%A]") or arg:match("^time%f[%A]") then
		-- 1.9.6: the look, for all three bars at once (like the game's own swing bar panel); kept for every character
		-- 1.16.0: the whole word, so "timeout" or "titles" fall through to the usage line
		local word, val = arg:match("^(%a+)%s*(.-)$")
		d.look = type(d.look) == "table" and d.look or {}
		if word == "height" then
			local h = tonumber(val)
			if not h or h ~= floor(h) or h < H_MIN or h > H_MAX then out(("usage: %s height %d-%d   (now %d; %d is the default)"):format(cmd, H_MIN, H_MAX, S.look.h, S.look.usual)) return end
			d.look.h = h ~= S.look.usual and h or nil
		elseif val == "on" or val == "off" then
			if val == "off" then d.look[word] = false else d.look[word] = nil end
		else
			out(("usage: %s %s on|off   (now %s)"):format(cmd, word, OnOff(S.look[word]))) return
		end
		if next(d.look) == nil then d.look = nil end
		Place()
		local ok, err = pcall(Swing.Update)
		if not ok then Fault(err) return end
		out(("swing, off hand and wand bars: %d px high, title %s, time %s (every character)."):format(S.look.h, OnOff(S.look.title), OnOff(S.look.time)))
	else
		out("usage: " .. cmd .. "  |  " .. cmd .. " on  |  " .. cmd .. " off  |  " .. cmd .. " auto  |  " .. cmd .. " test  |  " .. cmd .. " height 6-30  |  " .. cmd .. " look big|slim  |  " .. cmd .. " game on|off  |  " .. cmd .. " title on|off  |  " .. cmd .. " time on|off   (/bhud swing: main and off hand; /bhud wand: wand or ranged; on, off and auto per class; height, title and time for all three bars)")
	end
end
