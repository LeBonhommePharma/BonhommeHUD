-- BonhommeHUD 1.15.0 (15 Dec 2026): Uniform.lua, /bhud sync.
--
-- One command brings every character to the same profile and colours: the class colour wherever something belongs to a
-- class, mint everywhere else.
--
-- WHY THE CLASS COLOURS DID NOT SHOW ON ENTROPIC (read in 1.14.0):
--   * 1.14.0 coloured only this addon's own marks (the chat prefix, a held panel's outline, the bless header, Polestar's
--     accent). ElvUI's frames, plates and chat were never part of it.
--   * ElvUI's class colours sat in /bhud colors and /bhud bars, which write only when typed, only into the ElvUI profile in
--     use at that moment, and refuse Bonhomme-Merged. The three characters were on different profiles (docs/STATUS.md:
--     Entropic on Bonhomme-HUD, Enthalpic and Energetic on Bonhomme-TV-Desk), so a change made on one never reached Entropic.
--   * Swing.lua's /bhud cast set the player cast bar to violet / mint / tangerine with class colour switched OFF.
--
-- WHAT /bhud sync DOES, on the character you are on, out of combat (in combat it waits for the fight to end):
--   1. the PROFILE: puts this character on the shared ("canonical") ElvUI profile through BonhommeHUD's own switch (the same
--      one /bhud mac uses, so the UI scale and CVars follow). The canonical profile is the one chosen with /bhud sync use,
--      else Bonhomme-Mac, else Bonhomme-HUD2, else Bonhomme-HUD (the 14-inch Mac first). The profile it was on is
--      remembered (BonhommeHUDDB.sync.from) and NEVER deleted or changed: /bhud sync undo puts the character back on it.
--      Key bindings and action bars are not part of an ElvUI profile and are not touched.
--   2. the COLOURS, written into the canonical profile (shared by all three, so done once per profile per version):
--      class colour on unit-frame health (party and raid too), player nameplates, unit-frame and plate names, and the
--      player cast bar; mint #45E0A8 on what has no class (ElvUI's value colour, the mouseover glow). Reaction colours
--      for NPCs, power colours by type and the debuff colours are left as they are. Every value it replaces is kept
--      (BonhommeHUDDB.sync.prev[profile]) for /bhud sync undo. A key this ElvUI does not have is skipped, never created.
--   3. CHAT: player names in chat in their class colour, per chat type (that setting is per character in the game).
--   Run by itself once per character per BonhommeHUD version, a few seconds after the login (/bhud sync auto off stops it).
local _, NS = ...
if type(NS) ~= "table" then return end
local U = {}
NS.Uniform = U

local MINT = "45E0A8"
local AUTO_DELAY = 5
U.MINT = MINT
-- 1.16.0: the automatic run follows the colour scheme, not the addon's version. Through 1.15.0 each new BonhommeHUD
-- version re-ran /bhud sync once on every character at login: a release that changed nothing here (1.16.0, the self-check)
-- would have moved a character back onto the shared profile and rewritten colours you had changed since. Raise SCHEME
-- only when what /bhud sync writes changes.
U.SCHEME = "1.15.0"
U.EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }   -- for /bhud check (the second only while a run waits)
local function Scheme() return U.SCHEME end

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
local function Core() return type(NS.Core) == "table" and NS.Core or nil end
local function Elv() return type(NS.Elv) == "table" and NS.Elv or nil end
local function Version() local C = Core() return C and C.Version or "?" end
local function Say(msg) local C = Core() if C and C.Out then C.Out(msg) else print("BonhommeHUD: " .. msg) end end
local function Locked() return call(InCombatLockdown) == true end
local function Hex(h) return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 end

-- BonhommeHUDDB.sync (account wide, like the rest of BonhommeHUDDB)
local function Store()
	local db = type(BonhommeHUDDB) == "table" and BonhommeHUDDB or nil
	if not db then return nil end
	local s = type(db.sync) == "table" and db.sync or {}
	db.sync = s
	for _, k in ipairs({ "done", "from", "prev", "colored", "chat", "keys" }) do
		if type(s[k]) ~= "table" then s[k] = {} end
	end
	if s.auto == nil then s.auto = true end
	return s, db
end

local function Profile()
	local E = Elv()
	if not E then return nil end
	return E.Profile()
end

-- the shared profile: chosen, else the Mac's, else HUD2, else the first HUD; nil and why when none exists
function U.Canonical()
	local s, C = Store(), Core()
	if not (s and C and C.HasProfile) then return nil, "BonhommeHUD did not load its helpers" end
	if type(s.profile) == "string" and C.HasProfile(s.profile) then return s.profile, "chosen with /bhud sync use" end
	local P = C.Profiles or {}
	for _, p in ipairs({ { P.MAC, "the Mac screen's profile" }, { P.HUD2, "the Mac screen's profile (HUD2)" }, { P.HUD, "the first HUD profile" } }) do
		if p[1] and C.HasProfile(p[1]) then return p[1], p[2] end
	end
	return nil, "none of Bonhomme-Mac, Bonhomme-HUD2 or Bonhomme-HUD exists"
end

-- a name format with a name in it and no colour tag of its own gets [classcolor] in front (players: class; NPCs: reaction)
local function ClassTag(v)
	if type(v) ~= "string" or v == "" or not v:find("%[name") then return nil end
	if v:find("color%]") then return nil end
	return "[classcolor]" .. v
end

local UF_UNITS = { "player", "target", "targettarget", "targettargettarget", "focus", "pet", "party", "raid1", "raid2", "raid3", "tank", "assist", "arena", "boss" }
local PLATE_UNITS = { "PLAYER", "FRIENDLY_PLAYER", "ENEMY_PLAYER" }

-- every leaf the sync wants: { path, value, label, group }. Dynamic rows (name formats, a forced-off class colour) are
-- read from the profile in use, so only what needs it is listed.
function U.Rows(db)
	local E, rows = Elv(), {}
	local function add(path, value, label, group) rows[#rows + 1] = { path, value, label, group } end
	local function color(path, hex, label, group)
		local r, g, b = Hex(hex)
		add(path .. ".r", r, label, group) add(path .. ".g", g, label, group) add(path .. ".b", b, label, group)
	end
	-- class
	add("unitframe.colors.healthclass", true, "unit-frame health in class colour (players; party and raid too)", "class")
	add("unitframe.colors.forcehealthreaction", false, "  ... players keep class, NPCs keep reaction", "class")
	add("unitframe.colors.healthselection", false, "  ... class and reaction, not the selection palette", "class")
	for _, u in ipairs(PLATE_UNITS) do
		add("nameplates.units." .. u .. ".health.useClassColor", true, u .. " plate health in class colour", "class")
	end
	add("unitframe.units.player.castbar.customColor.enable", true, "your cast bar: own colour on", "class")
	add("unitframe.units.player.castbar.customColor.useClassColor", true, "  ... and it is your class colour", "class")
	add("unitframe.units.player.castbar.customColor.useReactionColor", false, "  ... not reaction", "class")
	add("chat.classColorMentionsChat", true, "names mentioned in chat in class colour", "class")
	if E and type(db) == "table" then
		for _, u in ipairs(UF_UNITS) do
			local p = "unitframe.units." .. u .. ".name.text_format"
			local want = ClassTag(E.Get(db, p))
			if want then add(p, want, u .. " name in class colour", "class") end
			local o = "unitframe.units." .. u .. ".colorOverride"
			if E.Get(db, o) == "FORCE_OFF" then add(o, "USE_DEFAULT", u .. " frame: class colour no longer forced off", "class") end
		end
		for _, u in ipairs(PLATE_UNITS) do
			local p = "nameplates.units." .. u .. ".name.format"
			local want = ClassTag(E.Get(db, p))
			if want then add(p, want, u .. " plate name in class colour", "class") end
		end
	end
	-- mint: what has no class
	color("general.valuecolor", MINT, "ElvUI's accent (value colour) in mint", "mint")
	add("unitframe.colors.frameGlow.mouseoverGlow.class", false, "mouseover glow: fixed, not class", "mint")
	color("unitframe.colors.frameGlow.mouseoverGlow.color", MINT, "mouseover glow in mint", "mint")
	return rows
end

local function Near(a, b)
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.003 end
	return a == b
end

-- compares (and with write, writes) the rows on the profile in use. Returns changed, missing, list of differing labels
local function Colors(write, prof)
	local E = Elv()
	if not E then return 0, 0, {} end
	local _, ElvE = E.Profile()          -- (an "E and E.Profile()" would keep only the first of the two values)
	local db = ElvE and ElvE.db
	if type(db) ~= "table" then return 0, 0, {} end
	local s = Store()
	local prev = s and (type(s.prev[prof]) == "table" and s.prev[prof] or {}) or {}
	local changed, missing, seen, list = 0, 0, {}, {}
	for _, row in ipairs(U.Rows(db)) do
		local cur = E.Get(db, row[1])
		if cur == nil then
			missing = missing + 1
		elseif not Near(cur, row[2]) then
			if not seen[row[3]] then seen[row[3]] = true list[#list + 1] = row[3] end
			if write then
				local ok, _, before = E.Set(db, row[1], row[2])
				if ok then
					if prev[row[1]] == nil then prev[row[1]] = before end
					changed = changed + 1
				end
			else
				changed = changed + 1
			end
		end
	end
	if write and s and prof then s.prev[prof] = prev end
	return changed, missing, list
end

-- the chat types whose names can be shown in class colour (the game keeps this per character)
local CHAT = { "SAY", "YELL", "EMOTE", "WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "GUILD",
	"OFFICER", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "CHANNEL1", "CHANNEL2", "CHANNEL3", "CHANNEL4", "CHANNEL5" }
local function ChatState(t)
	local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[t]
	if type(info) == "table" and type(info.colorNameByClass) == "boolean" then return info.colorNameByClass end
	return nil
end
local function ChatSet(t, on)
	if type(SetChatColorNameByClass) == "function" then
		return pcall(SetChatColorNameByClass, t, on)
	elseif type(ToggleChatColorNamesByClassGroup) == "function" then
		return pcall(ToggleChatColorNamesByClassGroup, on, t)
	end
	return false
end
local function Chat(write, key, undo)
	local s = Store()
	if not s then return 0 end
	local mine = type(s.chat[key]) == "table" and s.chat[key] or {}
	local n = 0
	for _, t in ipairs(CHAT) do
		local cur = ChatState(t)
		if undo then
			if mine[t] ~= nil and cur ~= mine[t] and ChatSet(t, mine[t]) then n = n + 1 end
		elseif cur == false then
			n = n + 1
			if write and ChatSet(t, true) and mine[t] == nil then mine[t] = cur end
		end
	end
	if undo then s.chat[key] = nil elseif write then s.chat[key] = mine end
	return n
end

-- true at the 1080p TV on a TV profile: the automatic run leaves the profile alone there (it only colours)
local function AtTheTV(prof)
	local C = Core()
	local P = C and C.Profiles or {}
	if prof ~= P.DESK and prof ~= P.COUCH then return false end
	local ok, _, h = pcall(GetPhysicalScreenSize)
	return ok and h == 1080
end

-- 1.21.0: true on the 4K Samsung ViewFinity S8 on its profile: the automatic run leaves the profile alone there (it only colours)
-- 1.26.0: and on the 4K screen on any profile while the login puts the 4K layout on by itself (a fight can delay that)
local function AtS8(prof)
	local C = Core()
	local P = C and C.Profiles or {}
	if C and call(C.S8Owns) == true then return true end
	if prof ~= P.S8 then return false end
	local ok, w, h = pcall(GetPhysicalScreenSize)
	return ok and type(w) == "number" and type(h) == "number" and w >= 3200 and h >= 1800
end

local pending = nil
local frame = CreateFrame("Frame")

-- mode: "auto" (once per character per version), "now" (typed). Returns true when it ran to the end.
function U.Run(mode)
	local s, hud = Store()
	local C, E = Core(), Elv()
	if not (s and C and E) then Say("sync: BonhommeHUD's helpers or ElvUI are not loaded") return false end
	local key = C.Key and C.Key()
	if not key then return false end
	local prof, ElvE = E.Profile()
	if not (prof and ElvE and type(ElvE.db) == "table") then
		if mode ~= "auto" then Say("sync: ElvUI is not loaded, nothing done") end
		return false
	end
	if mode == "auto" and hud.enabled == false then return false end      -- after /bhud revert nothing comes back by itself
	if Locked() then
		pending = mode
		frame:RegisterEvent("PLAYER_REGEN_ENABLED")
		Say("sync: in combat, it runs as soon as the fight ends")
		return false
	end
	local target, why = U.Canonical()
	local moved = false
	if target and prof ~= target then
		if mode == "auto" and AtTheTV(prof) then
			Say("sync: at the TV on " .. prof .. ", so the profile stays; /bhud sync on the Mac moves this character to " .. target)
		elseif mode == "auto" and AtS8(prof) then
			Say("sync: on the ViewFinity S8 on " .. prof .. ", so the profile stays; /bhud sync on the Mac moves this character to " .. target)
		else
			if s.from[key] == nil then s.from[key] = prof end
			C.Switch(target)                                   -- may reload the interface when the UI scale differs
			prof = E.Profile()
			moved = prof == target
		end
	end
	if prof == (C.Profiles and C.Profiles.OLD) then
		Say("sync: \"" .. prof .. "\" is your untouched fallback, so no colour is written there")
		return false
	end
	local changed, missing = 0, 0
	if mode ~= "auto" or s.colored[prof] ~= Scheme() then
		changed, missing = Colors(true, prof)
		s.colored[prof] = Scheme()
		if changed > 0 then E.Apply() end
	end
	local chat = Chat(true, key)
	if NS.Swing and type(NS.Swing.FollowCharacter) == "function" then pcall(NS.Swing.FollowCharacter, E) end
	s.done[key] = Scheme()
	Say(("sync %s: profile %s%s, %d colour value(s) set, %d chat type(s) now in class colour%s. /bhud sync undo goes back.")
		:format(Version(), tostring(prof), moved and " (moved here; the old profile is kept)" or "", changed, chat,
		missing > 0 and (", " .. missing .. " key(s) not on this ElvUI, skipped") or ""))
	if not target then Say("sync: no shared profile: " .. tostring(why) .. ". The colours went on " .. tostring(prof) .. ".") end
	return true
end

-- what /bhud sync would do, without doing it
function U.Check()
	local s = Store()
	local C, E = Core(), Elv()
	if not (s and C and E) then Say("sync: BonhommeHUD's helpers or ElvUI are not loaded") return end
	local key = C.Key and C.Key()
	local prof = E.Profile()
	local target, why = U.Canonical()
	Say("sync check (nothing is changed):")
	print("   shared profile: " .. tostring(target or "none") .. " (" .. tostring(why) .. ")")
	print("   this character: " .. tostring(prof) .. (target and prof ~= target and ("  -> would move to " .. target .. ", " .. tostring(prof) .. " kept") or "  (already on it)"))
	local changed, missing, list = Colors(false, prof)
	print(("   colours on %s: %d value(s) differ%s"):format(tostring(prof), changed, missing > 0 and (", " .. missing .. " key(s) not on this ElvUI") or ""))
	for i = 1, math.min(#list, 14) do print("     - " .. list[i]) end
	if #list > 14 then print("     ... and " .. (#list - 14) .. " more") end
	if target and prof ~= target then print("   (after the move the same list is read on " .. target .. ")") end
	print("   chat types not yet in class colour on this character: " .. Chat(false, key))
	print("   automatic run: " .. (s.auto and "on" or "off") .. ", done here for version " .. tostring(s.done[key] or "none"))
	local others = 0
	if type(ElvDB) == "table" and type(ElvDB.profileKeys) == "table" and target then
		for _, p in pairs(ElvDB.profileKeys) do if p ~= target then others = others + 1 end end
	end
	print("   characters not on the shared profile (all of them, /bhud sync all moves them): " .. others)
end

-- every character ElvUI knows onto the shared profile. Their colours were written on that profile already; their chat
-- names follow at their next login (the automatic run).
function U.All()
	local s, C = Store(), Core()
	if not (s and C) then return end
	if Locked() then Say("sync all: leave combat first") return end
	local target = U.Canonical()
	if not target then Say("sync all: no shared profile exists (Bonhomme-Mac, -HUD2 or -HUD); nothing done") return end
	if type(ElvDB) ~= "table" or type(ElvDB.profileKeys) ~= "table" then Say("sync all: ElvUI's profile list is not loaded") return end
	local n = 0
	for k, p in pairs(ElvDB.profileKeys) do
		if p ~= target then
			if s.keys[k] == nil then s.keys[k] = p end
			ElvDB.profileKeys[k] = target
			n = n + 1
		end
	end
	U.Run("now")
	Say(("sync all: %d other character(s) now point to %s (their old profiles kept). /bhud sync undo all points them back."):format(n, target))
end

function U.Undo(all)
	local s, C, E = Store(), Core(), Elv()
	if not (s and C and E) then return end
	if Locked() then Say("sync undo: leave combat first") return end
	local key = C.Key and C.Key()
	local prof, ElvE = E.Profile()
	local back = 0
	local prev = prof and s.prev[prof]
	if type(prev) == "table" and ElvE and type(ElvE.db) == "table" then
		for path, before in pairs(prev) do if E.Set(ElvE.db, path, before) then back = back + 1 end end
		s.prev[prof], s.colored[prof] = nil, nil
		E.Apply()
	end
	local chat = key and Chat(true, key, true) or 0
	if all and type(ElvDB) == "table" and type(ElvDB.profileKeys) == "table" then
		local n = 0
		for k, p in pairs(s.keys) do
			if C.HasProfile(p) then ElvDB.profileKeys[k] = p n = n + 1 end
		end
		s.keys = {}
		Say("sync undo all: " .. n .. " character(s) point to their old profile again")
	end
	if key then s.done[key] = "undone " .. Scheme() end    -- the automatic run does not redo what you undid
	Say(("sync undo: %d colour value(s) on %s put back (every character on that profile sees it), %d chat type(s) put back.")
		:format(back, tostring(prof), chat))
	local from = key and s.from[key]
	if from and from ~= prof and C.HasProfile(from) then
		s.from[key] = nil
		C.Switch(from)
	end
end

-- 1.17.0, for /bhud all (All.lua): where this character stands, read only and nothing printed.
-- { target, profile, move, tv, colours, missing, chat, done, undone, auto }, or nil when ElvUI or the helpers are not there.
function U.Pending()
	local s = Store()
	local C, E = Core(), Elv()
	if not (s and C and E) then return nil end
	local key = C.Key and C.Key()
	local prof, ElvE = E.Profile()
	if not (key and prof and ElvE and type(ElvE.db) == "table") then return nil end
	local target = U.Canonical()
	local colours, missing = Colors(false, prof)
	return { target = target, profile = prof, move = target ~= nil and prof ~= target, tv = AtTheTV(prof), s8 = AtS8(prof), colours = colours, missing = missing,
		chat = Chat(false, key), done = s.done[key] == Scheme(), undone = s.done[key] == "undone " .. Scheme(), auto = s.auto and true or false }
end

function U.Line()
	local s, C = Store(), Core()
	if not (s and C) then return nil end
	local key = C.Key and C.Key()
	local target = U.Canonical()
	return ("sync: shared profile %s, automatic %s, done here for %s"):format(tostring(target or "none"), s.auto and "on" or "off", tostring(key and s.done[key] or "none"))
end

function U.Command(arg, out)
	arg = arg or ""
	local s = Store()
	if not s then return end
	if arg == "" or arg == "now" or arg == "run" then U.Run("now")
	elseif arg == "check" or arg == "preview" or arg == "dry" then U.Check()
	elseif arg == "all" then U.All()
	elseif arg == "undo" then U.Undo(false)
	elseif arg == "undo all" then U.Undo(true)
	elseif arg == "use" then
		local prof = Profile()
		if not prof then Say("sync use: ElvUI is not loaded") return end
		if prof == (Core().Profiles or {}).OLD then Say("sync use: \"" .. prof .. "\" is the untouched fallback, pick a HUD profile") return end
		s.profile = prof
		Say("sync use: " .. prof .. " is now the shared profile. /bhud sync all puts every character on it; /bhud sync use default goes back to the Mac's.")
	elseif arg == "use default" then s.profile = nil Say("sync use: the shared profile is the Mac's again (" .. tostring((U.Canonical())) .. ")")
	elseif arg == "auto on" then s.auto = true Say("sync: runs by itself once per character per version")
	elseif arg == "auto off" then s.auto = false Say("sync: no longer runs by itself; /bhud sync still works")
	else (out or Say)("usage: /bhud sync  |  sync check  |  sync all  |  sync use [default]  |  sync undo [all]  |  sync auto on|off") end
end

local scheduled = false
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_ENABLED" then
		frame:UnregisterEvent("PLAYER_REGEN_ENABLED")
		local m = pending
		pending = nil
		if m then local ok, err = pcall(U.Run, m) if not ok then Say("sync failed: " .. tostring(err)) end end
		return
	end
	if scheduled or type(C_Timer) ~= "table" then return end
	scheduled = true
	C_Timer.After(AUTO_DELAY, function()
		local s = Store()
		local C = Core()
		local key = C and C.Key and C.Key()
		local v = Scheme()
		if not (s and key and s.auto) or s.done[key] == v or s.done[key] == "undone " .. v then return end
		local ok, err = pcall(U.Run, "auto")
		if not ok then Say("sync failed: " .. tostring(err)) end
	end)
end)
