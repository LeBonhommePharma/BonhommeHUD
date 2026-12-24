-- BonhommeHUD 1.16.0 (15 Dec 2026), the last pass: nothing about the keys or the panel changed. Each event is registered
-- behind pcall like every other file's (one the client did not have would have stopped this file from loading), two
-- locals nothing read are gone, and Bless.Stopped() tells /bhud check whether this file stopped on an error.
-- BonhommeHUD 1.11.0 (14 Dec 2026): Bless.lua, the paladin's blessings on one press: every
-- blessing, on the ally under the mouse (in the world, on a party or raid frame) or on yourself when there is none, with
-- nothing to check first. /bhud bless says what it does and why.
--
-- Through 1.10.0 the blessing tracker (1.3.0) was a grid of three-letter codes that cast nothing. This file replaces it.
--
-- WHAT YOU PRESS. Plain character macros, the same kind the addon has made since 1.1.0 (moPurify, moHoJ), so they work
-- in a fight, sit on any bar, and bind to a key or a pad button like any other macro:
--   Bless     the one key. It casts the blessing a player should get from you, on:
--               1. the ally under your cursor (the body in the world, a party or raid frame, a nameplate that takes the
--                  mouse), else
--               2. your friendly target (how an ally is picked on a controller), else
--               3. the next one in your group who has no blessing from you, yourself first (/bhud bless round off stops
--                  at you), else
--               4. you.
--   bMight, bWisdom, bKings, ...  one macro per long blessing you have trained, same order of targets, that blessing.
--   bProt, bFree, bSac            the blessings you cast on demand (Protection, Freedom, Sacrifice), same order.
-- Which blessings exist is asked of the client at login and whenever your spells change, never hard-coded, and any
-- spell named "Blessing of ..." found in your spellbook that this file does not know gets a macro too.
--
-- WHO GETS WHAT from the Bless key: you Might; warriors, rogues, hunters and anyone on rage, energy or focus Might;
-- everyone else Wisdom; whichever of the two is not trained falls back to Kings, then to the other. All of it yours to
-- change: /bhud bless me kings, /bhud bless class druid might, /bhud bless set kings (the player under your cursor or
-- your target, kept by name). A player who already carries one of YOUR long blessings counts as covered, whatever it
-- is, because the game keeps one blessing per paladin on a player: the round in place 3 never goes looking for someone
-- you blessed by hand with another one. Point at that player and press, and they get the set one.
--
-- HOW ONE MACRO PICKS A BLESSING PER PLAYER. A macro cannot ask a unit's class. So, out of a fight, this file rewrites
-- the Bless macro whenever the answer changes: each of its four clauses names the blessing for whoever is in that place
-- right now. The macro's own conditions still choose the target when you press, so what you point at is what gets it.
--   /cast [@mouseover,help,nodead] Blessing of Wisdom; [help,nodead][@player] Blessing of Might
-- IN A FIGHT a macro cannot be rewritten (the client forbids it), so at the moment a fight starts the Bless macro is put
-- back to one blessing for every place, the one you wear: cursor ally, friendly target, else you. bWisdom and the others
-- are there for the ally who needs another one mid-fight. The text is then read back, so the panel and /bhud bless say
-- what the macro holds, not what was meant. On logout it is put back the same way, so a saved macro never names a group
-- member who is gone.
--
-- /bhud bless says all of it in plain words: the blessings you have, what the next press casts and on whom, who gets
-- what, which macros exist, whether friendly nameplates take the mouse, and who in the group lacks one. The panel says
-- the same on screen, one line a player, and by default shows only while someone lacks a blessing or one of yours is
-- about to run out (the last tenth of it, five minutes at most) (/bhud bless show always). It has no background and no
-- border: outlined text on the game itself, drawn by the addon's one panel code (/bhud panels gives every panel its
-- plate back by degree). In a fight it steps aside, or is one line when it is always shown.
--
-- A BLESSING OF YOURS ALREADY ON SOMEONE IS RENEWED AS IT IS, never swapped: on a group member when it runs out, and on
-- you whenever you press with nobody pointed at. Pointing (cursor or target, yourself included) is how you swap it.
-- Whose a blessing is comes from its caster, never from the aura's "from a player" flag, which any paladin's cast sets.
--
-- A MACRO OF OURS THAT YOU REWRITE BY HAND IS YOURS from then on and is left alone, like one you made under the same name.
-- Nothing is rewritten while the game's macro window is open, because the client reloads what you are typing there.
--
-- CHECKED AGAINST THE CLIENT'S OWN INTERFACE CODE (Gethe/wow-ui-source, branch forever, 1.60.1.71346):
--   * /cast is SecureCmdOptionParse then CastSpellByName(action, target) (Blizzard_ChatFrameBase/Shared/SlashCommands.lua).
--     The condition words themselves (help, nodead, @mouseover) are read by the engine and appear nowhere in that code.
--   * A macro body holds 255 letters (Blizzard_MacroUI.xml); a character has 30 macros (Constants.MacroConsts).
--   * A nameplate meets the mouse only inside its hit test area (C_NamePlateManager.SetNamePlateHitTestInsets). ElvUI
--     shrinks that area to nothing for friendly plates when its "click through, friendly" setting is on (oUF, ouf.lua,
--     updateDriver). With that setting on, a hovered friendly nameplate is NOT your mouseover; the body under it still
--     is. /bhud bless says which it is and /bhud bless plates on|off switches it, old value kept.
--   * On a controller the D-pad's group targeting clicks the party frame, which targets the ally
--     (Blizzard_GamepadTargeting/GroupTargeting.lua), which is why a friendly target is the second place.
--   * UnitClass, UnitName, UnitIsUnit and every aura read can come back as secret values while the client restricts
--     addons (UnitDocumentation.lua, UnitAuraDocumentation.lua). Each is asked first and never compared when secret: a
--     hidden class falls back to the power type, a hidden aura list reads "hidden", never "missing".
--   * UnitInRange always answers with secrets here, so reach is asked of C_Spell.IsSpellInRange.
-- NOT CHECKED IN THE GAME: all of it. The mock game in tests/test_bonhommehud_bless.py presses each macro the way the
-- client's conditions read; nobody has pressed one in Forever yet.
--
-- WHAT IT READS: your spellbook; class, name, power type and buffs of you, your group, your target and your mouseover,
-- out of a fight only. WHAT IT WRITES: this character's own macros named above (never a macro of the same name that
-- you made), BonhommeHUDDB.bless, and, only on /bhud bless plates, one ElvUI profile key with its old value kept.
--
-- ISOLATION, as for the swing bars and the gold plan: own frames, own events, every handler behind pcall. A fault here
-- says so once and stops this file; it cannot reach the CVar, macro, portrait, plan, swing or record code.
local _, ns = ...
ns = ns or {}
-- 1.14.0: the highlight is your class colour (BonhommeHUD.lua, Highlight); magnesium if that file is not loaded
local function HL() local h = ns.Highlight return h and h.Hex() or "dcdce4" end
local Bless = {}
ns.Bless = Bless

local floor, max, min = math.floor, math.max, math.min

local SMART = "Bless"                                 -- the one key
local MO, TG, ME = "[@mouseover,help,nodead]", "[help,nodead]", "[@player]"
local BODY_MAX = 255                                  -- letters a macro body holds (Blizzard_MacroUI.xml)
local SOON_MAX, SOON_MIN, SOON_PART = 300, 30, 0.1    -- "running out": the last tenth of a blessing, 30 s to 5 min
local ROWS_MAX = 10
local PLAN_EVERY, SURVEY_EVERY, SURVEY_IDLE = 0.1, 0.5, 5

-- kind "long": a buff that is kept up (an hour in Forever, by the public spell lists), one per paladin on a player;
--              the Bless key hands these out
-- kind "now":  seconds long, cast on demand; a macro each, never chosen by the Bless key
local FAMILIES = {
	{ key = "might",      label = "Might",      macro = "bMight",  kind = "long" },
	{ key = "wisdom",     label = "Wisdom",     macro = "bWisdom", kind = "long" },
	{ key = "kings",      label = "Kings",      macro = "bKings",  kind = "long" },
	{ key = "salvation",  label = "Salvation",  macro = "bSalv",   kind = "long" },
	{ key = "light",      label = "Light",      macro = "bLight",  kind = "long" },
	{ key = "sanctuary",  label = "Sanctuary",  macro = "bSanc",   kind = "long" },
	{ key = "freedom",    label = "Freedom",    macro = "bFree",   kind = "now" },
	{ key = "protection", label = "Protection", macro = "bProt",   kind = "now" },
	{ key = "sacrifice",  label = "Sacrifice",  macro = "bSac",    kind = "now" },
}
for _, f in ipairs(FAMILIES) do
	f.spell = "Blessing of " .. f.label
	f.names = { f.spell, "Greater " .. f.spell }
end
-- when the blessing a player would get is not trained: the next best, in order
local FALLBACK = { might = { "might", "kings", "wisdom" }, wisdom = { "wisdom", "kings", "might" } }
local PHYSICAL = { WARRIOR = true, ROGUE = true, HUNTER = true }
local CLASSES = { WARRIOR = true, ROGUE = true, HUNTER = true, MAGE = true, WARLOCK = true, PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }
-- the order macros are made in, so a full macro list loses the least: the one key, then on demand, then the rest
local MAKE_FIRST = { freedom = 1, protection = 2, sacrifice = 3 }

local MINT, GREY, RED, TANGERINE = "45e0a8", "8d8cb0", "f5232b", "ff9300"   -- 1.16.0: red is palette v2's firetruck (was ff4d4d)   -- mint: "yours, on" and "nobody lacks one"

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
-- this client can hand addons "secret" values, which may be kept but never compared or computed with: asked first
local function Secret(v)
	if type(issecretvalue) ~= "function" then return false end
	local ok, s = pcall(issecretvalue, v)
	return not ok or s == true
end
local function S(v) if Secret(v) or v == nil then return nil end if type(v) == "string" and v ~= "" then return v end return nil end
local function N(v) if Secret(v) or v == nil then return nil end return type(v) == "number" and v or nil end
local function Yes(v) if Secret(v) or v == nil then return false end return v == true or v == 1 end
local function Say(msg) print("|cff" .. HL() .. "BonhommeHUD|r: " .. msg) end
local function Now() return N(call(GetTime)) or 0 end
local function Locked() return Yes(call(InCombatLockdown)) end
local function Col(hex, text) return "|cff" .. hex .. text .. "|r" end

-- state ------------------------------------------------------------------------
local isPaladin, ready, stopped = false, false, false
local known, byKey, byName, extras = {}, {}, {}, {}
local macroState, announced = {}, false       -- macro name -> "ours" | "taken" | "full"
local lastBody, fighting, retryAt = nil, false, 0
local fightStart, writeFails = 0, 0
local fightFamily, fightText, fightChecked = nil, nil, false   -- what the Bless macro really holds during this fight
local rosterStale = false                     -- the group changed since the last look: no "next in need" until the next one
local pendingEnsure, quietUntil = false, 0
local rows, plan = {}, nil                    -- the last look at the group, and what the next press does
local frame, header, lines = nil, nil, {}
local dragging = false                        -- /bhud bless unlock shows the panel until it is locked again
local ensureTimer, ensureTries = false, 0
local Guard                                   -- defined with the clock, below
local dirtyPlan, dirtySurvey, sincePlan, sinceSurvey, surveyAge = true, true, 0, 0, 0

for _, f in ipairs(FAMILIES) do byKey[f.key] = f end

local function Settings()
	local core = ns.Core
	local db = core and type(core.DB) == "function" and core.DB() or nil
	if type(db) ~= "table" then return nil end
	if type(db.bless) ~= "table" then db.bless = { on = true } end
	local b = db.bless
	if type(b.class) ~= "table" then b.class = {} end
	if type(b.who) ~= "table" then b.who = {} end
	-- 1.11.0, once: the panel starts pinned. Until now it started unlocked, and an unlocked panel takes the mouse,
	-- which did not matter while it sat still but would now take a click each time it comes up
	if (tonumber(b.v) or 0) < 2 then b.v = 2 b.unlocked = false end
	return b, db
end

-- UNITS ------------------------------------------------------------------------
local function Exists(u) return Yes(call(UnitExists, u)) end
-- you: by the unit comparison, and when the game hides that, by first name and surname together (Forever gives every
-- character both, and only the pair is unique)
local function IsSelf(u)
	if u == "player" then return true end
	local same = call(UnitIsUnit, u, "player")
	if not Secret(same) and same ~= nil then return same == true or same == 1 end
	local first, sur = call(UnitName, u)
	local myFirst, mySur = call(UnitName, "player")
	first, sur, myFirst, mySur = S(first), S(sur), S(myFirst), S(mySur)
	return first ~= nil and sur ~= nil and first == myFirst and sur == mySur
end
local function Dead(u) return Yes(call(UnitIsDeadOrGhost, u)) end
-- what the macro words "help,nodead" ask of a unit
local function Help(u) return Exists(u) and Yes(call(UnitCanAssist, "player", u)) and not Dead(u) end
local function Class(u) local _, c = call(UnitClass, u) return S(c) end
local function Name(u) return S((call(UnitName, u))) end
local function Who(u) if IsSelf(u) then return "you" end return Name(u) or "that ally" end

-- BLESSINGS: what this character has ---------------------------------------------
local function SpellBank() return type(Enum) == "table" and type(Enum.SpellBookSpellBank) == "table" and Enum.SpellBookSpellBank.Player or 0 end
local function FutureSpell() return type(Enum) == "table" and type(Enum.SpellBookItemType) == "table" and Enum.SpellBookItemType.FutureSpell or 2 end

-- every spell name in the spellbook, or nil when the client has no such list
local function Book()
	local B = type(C_SpellBook) == "table" and C_SpellBook or nil
	if not (B and type(B.GetNumSpellBookSkillLines) == "function" and type(B.GetSpellBookSkillLineInfo) == "function"
		and type(B.GetSpellBookItemName) == "function") then return nil end
	local names, any, bank, future = {}, false, SpellBank(), FutureSpell()
	for line = 1, min(N(call(B.GetNumSpellBookSkillLines)) or 0, 40) do
		local info = call(B.GetSpellBookSkillLineInfo, line)
		local first, count = type(info) == "table" and N(info.itemIndexOffset), type(info) == "table" and N(info.numSpellBookItems)
		if first and count and not Yes(info.isGuild) then
			for slot = first + 1, first + min(count, 400) do
				local kind = N((call(B.GetSpellBookItemType, slot, bank)))
				if kind ~= future then
					local name = S((call(B.GetSpellBookItemName, slot, bank)))
					if name then names[name] = true any = true end
				end
			end
		end
	end
	return any and names or nil
end

-- does the client say this spell is trained? true, false, or nil when it cannot say. The spell's name resolving is not
-- enough (a spell shown ahead of its level may resolve too), so the spell's id is asked of C_SpellBook.IsSpellKnown
local function Trained(name)
	local info = call(type(C_Spell) == "table" and C_Spell.GetSpellInfo, name)
	if Secret(info) or type(info) ~= "table" then return false end
	local id = N(info.spellID)
	local isKnown = type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown
	if not id or type(isKnown) ~= "function" then return nil end
	local answer = call(isKnown, id)
	if Secret(answer) or answer == nil then return nil end
	return answer == true or answer == 1
end

local function Discover()
	for i = #known, 1, -1 do known[i] = nil end
	for k in pairs(byName) do byName[k] = nil end
	local book = Book()
	local asked = ns.Core and ns.Core.Known
	-- a spell named "Blessing of ..." in your spellbook that the table above does not hold: on demand, a macro of its own
	if book then
		local found = {}
		for name in pairs(book) do
			local what = string.match(name, "^Blessing of (.+)$")
			local key = what and string.lower((string.gsub(what, "%W", "")))
			if key and key ~= "" and not byKey[key] then found[#found + 1] = { key = key, label = what, name = name } end
		end
		table.sort(found, function(a, b) return a.key < b.key end)
		for _, e in ipairs(found) do
			local f = { key = e.key, label = e.label, macro = "b" .. string.sub((string.gsub(e.label, "%W", "")), 1, 12), kind = "now",
				spell = e.name, names = { e.name, "Greater " .. e.name }, extra = true }
			byKey[f.key] = f
			extras[#extras + 1] = f
		end
	end
	local all = {}
	for _, f in ipairs(FAMILIES) do all[#all + 1] = f end
	for _, f in ipairs(extras) do all[#all + 1] = f end
	for _, f in ipairs(all) do
		for _, n in ipairs(f.names) do byName[n] = f end
		local trained = (book and book[f.spell]) and true or Trained(f.spell)
		-- only a client with neither a spellbook list nor IsSpellKnown falls back to the name resolving (as 1.1.0 does)
		if trained == nil then trained = (not book) and type(asked) == "function" and asked(f.spell) or false end
		f.known = trained and true or false
		if f.known then known[#known + 1] = f end
	end
	return #known
end

local function Longs()
	local t = {}
	for _, f in ipairs(known) do if f.kind == "long" then t[#t + 1] = f end end
	return t
end

local function FirstKnown(key)
	local order = FALLBACK[key] or { key }
	for _, k in ipairs(order) do
		local f = byKey[k]
		if f and f.known and f.kind == "long" then return f end
	end
	return Longs()[1]
end

-- WHO GETS WHAT ------------------------------------------------------------------
local function DefaultKey(u, class)
	if IsSelf(u) or (class and PHYSICAL[class]) then return "might" end
	local power = N((call(UnitPowerType, u)))
	if power == 1 or power == 2 or power == 3 then return "might" end   -- rage, focus, energy (Enum.PowerType)
	return "wisdom"
end

-- the long blessing this unit gets from the Bless key, and where that answer came from
local function Want(u)
	local b = Settings()
	local class, key, why = Class(u), nil, nil
	if b then
		if IsSelf(u) then key, why = b.me, "your pick for yourself"
		else
			local name = Name(u)
			if name and b.who[name] then key, why = b.who[name], "your pick for " .. name
			elseif class and b.class[class] then key, why = b.class[class], "your pick for the class" end
		end
	end
	local f = key and byKey[key]
	if f and f.known and f.kind == "long" then return f, why end
	return FirstKnown(DefaultKey(u, class)), "default"
end

-- BUFFS --------------------------------------------------------------------------
-- family key -> { left = seconds or nil, dur = seconds or nil, mine = bool }, and whether the list could be read at all
local function MineBy(source)
	local token = S(source)
	return token ~= nil and IsSelf(token)
end

local function Scan(u)
	local found = {}
	local modern = type(C_UnitAuras) == "table" and C_UnitAuras.GetBuffDataByIndex
	local now = Now()
	for i = 1, 40 do
		local name, expires, dur, source
		if type(modern) == "function" then
			local ok, a = pcall(modern, u, i)
			if not ok or Secret(a) then return found, false end
			if a == nil then break end
			if type(a) ~= "table" or Secret(a.name) then return found, false end
			name, expires, dur, source = S(a.name), N(a.expirationTime), N(a.duration), a.sourceUnit
		elseif type(UnitBuff) == "function" then
			local ok, n, _, _, _, d, e, src = pcall(UnitBuff, u, i)
			if not ok or Secret(n) then return found, false end
			if n == nil then break end
			name, expires, dur, source = S(n), N(e), N(d), src
		else
			return found, false
		end
		local f = name and byName[name]
		if f then
			-- yours only when you are the caster. The aura's own "from a player" flag is true for any player's cast
			-- (the client's target frame asks the caster as well: Blizzard_UnitFrame, TargetFrameAuraContainer.lua),
			-- so another paladin's blessing is never taken for yours. A caster the game hides counts as not you
			local mine = MineBy(source)
			local left = (expires and expires > 0) and max(0, expires - now) or nil
			local old = found[f.key]
			if not old or (mine and not old.mine) then found[f.key] = { left = left, dur = dur, mine = mine } end
		end
	end
	return found, true
end

local function Soon(hit)
	if not (hit and hit.left) then return false end
	local limit = max(SOON_MIN, min(SOON_MAX, (hit.dur or 3600) * SOON_PART))
	return hit.left < limit
end

local function Roster()
	local list = {}
	if Yes(call(IsInRaid)) then
		for i = 1, min(N(call(GetNumGroupMembers)) or 0, 40) do
			local u = "raid" .. i
			if Exists(u) then list[#list + 1] = u end
		end
	else
		list[1] = "player"
		for i = 1, 4 do
			local u = "party" .. i
			if Exists(u) then list[#list + 1] = u end
		end
	end
	return list
end

-- one row a player: what they should get, what they carry, and whether a press would reach them
local function Survey()
	local out = {}
	for index, u in ipairs(Roster()) do
		if Yes(call(UnitIsPlayer, u)) or IsSelf(u) then
			local row = { unit = u, own = IsSelf(u), name = Name(u), class = Class(u), order = index }
			row.want = Want(u)
			if not row.own and not Yes(call(UnitIsConnected, u)) then row.state = "offline"
			elseif Dead(u) then row.state = "dead"
			elseif not row.want then row.state = "none"
			else
				local found, readable = Scan(u)
				if not readable then row.state = "hidden"
				else
					local hit, family = found[row.want.key], row.want
					if not hit then
						-- one of your own long blessings is on them already: your choice, and the game keeps one per paladin
						for key, h in pairs(found) do
							local f = byKey[key]
							if h.mine and f and f.kind == "long" and (not hit or (h.left or 0) > (hit.left or 0)) then hit, family = h, f end
						end
					end
					if hit then
						row.has, row.mine, row.left = family, hit.mine, hit.left
						row.state = (hit.mine and Soon(hit)) and "soon" or "ok"
					else
						row.state = "missing"
					end
				end
				if row.own then row.near = true
				else
					local near = call(C_Spell and C_Spell.IsSpellInRange, row.want.spell, u)
					if not Secret(near) then if near == true or near == 1 then row.near = true elseif near == false or near == 0 then row.near = false end end
				end
			end
			out[#out + 1] = row
		end
	end
	rows = out
	rosterStale = false
	return out
end

local RANK = { missing = 1, soon = 2, hidden = 3, ok = 4, dead = 5, offline = 6, none = 7 }

-- the next one a press should go to when nothing is pointed at: yourself first, then whoever lacks one and is in reach
local function NextInNeed()
	local best
	for _, r in ipairs(rows) do
		if (r.state == "missing" or r.state == "soon") and r.near == true then
			local score = (r.state == "missing" and 0 or 100) + (r.own and 0 or 1) * 50 + r.order
			if not best or score < best.score then best = r best.score = score end
		end
	end
	return best
end

-- THE BLESS MACRO ------------------------------------------------------------------
local function Join(clauses)
	local merged = {}
	for _, c in ipairs(clauses) do
		local last = merged[#merged]
		if last and last.spell == c.spell then last.conds = last.conds .. c.conds else merged[#merged + 1] = { conds = c.conds, spell = c.spell } end
	end
	local parts = {}
	for i, c in ipairs(merged) do parts[i] = c.conds .. " " .. c.spell end
	return "#showtooltip\n/cast " .. table.concat(parts, "; ")
end

local function PlainBody(spell) return "#showtooltip\n/cast " .. MO .. TG .. ME .. " " .. spell end

-- what a press with nobody pointed at gives you: the long blessing of yours that you already wear (one you chose by
-- hand is renewed as it is, never swapped for the default), else the one set for you
local function Self()
	for _, r in ipairs(rows) do
		if r.own then
			if r.has and r.mine and r.has.kind == "long" and r.has.known then return r.has end
			break
		end
	end
	return (Want("player"))
end

-- what each place holds right now. nil when no long blessing is trained
local function Plan()
	local me = Self()
	if not me then return nil end
	local b = Settings()
	local p = { me = me }
	p.moLive = Help("mouseover")
	p.mo = p.moLive and (Want("mouseover")) or me
	p.tgLive = Help("target")
	p.tg = p.tgLive and (Want("target")) or me
	if not rosterStale and not (b and b.round == false) then
		local r = NextInNeed()
		if r and not r.own then
			-- a blessing of yours that is running out is renewed as it is; a missing one is the one set for that player
			local family = (r.state == "soon" and r.has) or r.want
			if family then p.next, p.nextFamily, p.nextName = r.unit, family, r.name end
		end
	end
	return p
end

local function Body(p, fight)
	if fight or not p then return p and PlainBody(p.me.spell) or nil end
	local clauses = { { conds = MO, spell = p.mo.spell }, { conds = TG, spell = p.tg.spell } }
	if p.next then clauses[#clauses + 1] = { conds = "[@" .. p.next .. ",help,nodead]", spell = p.nextFamily.spell } end
	clauses[#clauses + 1] = { conds = ME, spell = p.me.spell }
	local text = Join(clauses)
	if #text > BODY_MAX then return PlainBody(p.me.spell) end
	return text
end

-- what the next press casts and on whom, as the game would decide it now
local function Next(p)
	if not p then return nil end
	if p.moLive then return p.mo, Who("mouseover"), "under your cursor" end
	if p.tgLive then return p.tg, Who("target"), "your target" end
	if p.next then return p.nextFamily, p.nextName or "the next ally", "next without one" end
	return p.me, "you", nil
end

local function Mine()
	local core = ns.Core
	local db = core and core.DB and core.DB()
	local key = core and core.Key and core.Key()
	if type(db) ~= "table" or not key then return nil end
	if type(db.macros) ~= "table" then db.macros = {} end
	if type(db.macros[key]) ~= "table" then db.macros[key] = {} end
	return db.macros[key], db
end

local function KeysOn()
	local b, db = Settings()
	return b ~= nil and b.keys ~= false and db.enabled ~= false
end

-- is this text one this file writes? A macro of ours that you rewrote by hand, or deleted and made again under the
-- same name, no longer is: from then on it is yours and is left alone
local function Shape(name, text)
	if type(text) ~= "string" then return false end
	if name == SMART then return string.find(text, "#showtooltip\n/cast " .. MO, 1, true) == 1 end
	return string.find(text, "#showtooltip Blessing of ", 1, true) == 1 and string.find(text, "/cast " .. MO .. TG .. ME .. " Blessing of ", 1, true) ~= nil
end

local function Disown(name)
	local mine = Mine()
	if mine then mine[name] = nil end
	macroState[name] = "taken"
	if name == SMART then lastBody = nil end
end

-- the game's own macro window (Esc, Macros) reloads the text you are typing on every macro change
-- (Blizzard_MacroUI.lua, UPDATE_MACROS), so while it is open nothing is rewritten
local function MacroWindowOpen()
	local m = MacroFrame
	return type(m) == "table" and type(m.IsShown) == "function" and Yes(call(m.IsShown, m))
end

-- writes the Bless macro, only when it is this addon's own and its text would change. Never in a fight. Answers true
-- when the macro holds this text afterwards. The text is read back: a write the client refused is tried again later
-- (2 s, then 4, 8 ... up to a minute) instead of being believed. force: the write just before a fight, which waits for
-- nothing
local function WriteSmart(body, force)
	if not body or macroState[SMART] ~= "ours" then return false end
	if body == lastBody then return true end
	if Locked() then return false end
	local now = Now()
	if not force and (now < retryAt or MacroWindowOpen()) then return false end
	local own = ns.Core and ns.Core.Own and ns.Core.Own(SMART)
	if not own then retryAt = now + 2 return false end
	local _, _, old = call(GetMacroInfo, own)
	if type(old) ~= "string" then retryAt = now + 2 return false end
	if not Shape(SMART, old) then Disown(SMART) return false end
	if old ~= body then
		pcall(EditMacro, own, SMART, nil, body)
		_, _, old = call(GetMacroInfo, own)
	end
	lastBody = old
	if old ~= body then
		writeFails = min(writeFails + 1, 5)
		retryAt = now + min(60, 2 ^ writeFails)
		return false
	end
	writeFails, retryAt = 0, 0
	return true
end

-- what the Bless macro really holds, read back from the client (reading a macro is allowed in a fight): the blessing
-- when it is on the plain order, and its text either way. nil, nil when this character has no Bless macro of ours
local function Holds()
	local mine = Mine()
	local own = mine and mine[SMART] and ns.Core and ns.Core.Own and ns.Core.Own(SMART)
	if not own then return nil, nil end
	local _, _, text = call(GetMacroInfo, own)
	if type(text) ~= "string" then return nil, nil end
	for _, f in ipairs(known) do
		if f.kind == "long" and text == PlainBody(f.spell) then return f, text end
	end
	return nil, text
end

local function EnsureOne(name, body, mine, db, made)
	local core = ns.Core
	local own = core.Own(name)
	if own then
		local _, _, old = call(GetMacroInfo, own)
		if mine[name] and type(old) ~= "string" then
			macroState[name] = "ours"      -- not readable just now: nothing is written, nothing is given up
		elseif mine[name] and Shape(name, old) then
			if old ~= body then pcall(EditMacro, own, name, nil, body) end
			macroState[name] = "ours"
		else
			mine[name] = nil               -- a macro you made under this name, or one of ours you rewrote: left alone
			macroState[name] = "taken"
		end
	elseif (N(call(GetMacroIndexByName, name)) or 0) ~= 0 then
		macroState[name] = "taken"         -- a general macro has the name
	else
		local ok = core.Make(name, body)
		if ok then mine[name] = true macroState[name] = "ours" made[#made + 1] = name
		else macroState[name] = "full" end
	end
	if type(db.taken) == "table" then db.taken[name] = (macroState[name] == "taken") or nil end
end

local function MakeOrder()
	local list = {}
	for i, f in ipairs(known) do list[i] = f end
	table.sort(list, function(a, b)
		local ra, rb = MAKE_FIRST[a.key] or (a.kind == "now" and 9 or 20), MAKE_FIRST[b.key] or (b.kind == "now" and 9 or 20)
		if ra ~= rb then return ra < rb end
		return a.key < b.key
	end)
	return list
end

local function StaticBody(f)
	if f.kind == "now" then return "#showtooltip " .. f.spell .. "\n/stopcasting\n/cast " .. MO .. TG .. ME .. " " .. f.spell end
	return "#showtooltip " .. f.spell .. "\n/cast " .. MO .. TG .. ME .. " " .. f.spell
end

-- makes the macros that are missing and keeps this addon's own ones current. Never in a fight
local function EnsureMacros()
	ensureTimer = false
	if not (isPaladin and #known > 0) or not KeysOn() then return end
	if Locked() then pendingEnsure = true return end
	local core = ns.Core
	if not (core and core.Own and core.Make) then return end
	local mine, db = Mine()
	if not mine then
		-- the character's name was not readable yet (the macros are filed per character): a few more tries, then quiet
		ensureTries = ensureTries + 1
		if ensureTries <= 10 and type(C_Timer) == "table" and type(C_Timer.After) == "function" then
			ensureTimer = true
			C_Timer.After(5, function() Guard(EnsureMacros) end)
		end
		return
	end
	local made = {}
	for k in pairs(macroState) do macroState[k] = nil end
	if #Longs() > 0 then
		plan = Plan()
		local body = Body(plan, fighting)
		lastBody = nil
		if body then EnsureOne(SMART, body, mine, db, made) end
		if body and macroState[SMART] == "ours" then WriteSmart(body, true) end
	end
	for _, f in ipairs(MakeOrder()) do EnsureOne(f.macro, StaticBody(f), mine, db, made) end
	ready = true
	local full = {}
	for name, state in pairs(macroState) do if state == "full" then full[#full + 1] = name end end
	table.sort(full)
	if #made > 0 then
		table.sort(made)
		Say("new macros for your blessings: " .. table.concat(made, ", ") .. " (Esc, Macros, this character's tab). Put " .. SMART .. " on a key: /bhud bless says what each press does.")
	end
	if #full > 0 and not announced then
		announced = true
		Say("no free character macro slot for: " .. table.concat(full, ", ") .. ". Delete a macro you do not use, then /bhud bless keys on.")
	end
end

local function QueueEnsure(delay)
	if ensureTimer or type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then return end
	ensureTimer = true
	C_Timer.After(delay or 2, function() Guard(EnsureMacros) end)
end

-- FRIENDLY NAMEPLATES: do they take the mouse? true, false, or nil when the client does not say -----------------
local function PlatesHover()
	local mgr = type(C_NamePlateManager) == "table" and C_NamePlateManager.GetNamePlateHitTestInsets
	if type(mgr) == "function" then
		local kind = type(Enum) == "table" and type(Enum.NamePlateType) == "table" and Enum.NamePlateType.Friendly or 0
		local left, right = call(mgr, kind)
		left, right = N(left), N(right)
		if left and right then return not (left > 0 and right > 0) end
	end
	local old = type(C_NamePlate) == "table" and C_NamePlate.GetNamePlateFriendlyClickThrough
	if type(old) == "function" then
		local ok, through = pcall(old)
		if ok and not Secret(through) and through ~= nil then return not through end
	end
	return nil
end

local PLATES_PATH = "nameplates.clickThrough.friendly"
local function ElvPlates()
	local Elv = ns.Elv
	if not (Elv and Elv.Profile and Elv.Get and Elv.Set) then return nil end
	local _, E = Elv.Profile()
	if not (E and type(E.db) == "table") then return nil end
	local through = Elv.Get(E.db, PLATES_PATH)
	if type(through) ~= "boolean" then return nil end
	return through, E, Elv
end

local function PlatesLine()
	local hover, through = PlatesHover(), ElvPlates()
	if hover == nil and through ~= nil then hover = not through end
	if hover == true then return "Friendly nameplates take the mouse: a blessing lands on a hovered nameplate.", true end
	if hover == false then
		return Col(TANGERINE, "Friendly nameplates do not take the mouse here") .. " (ElvUI, NamePlates, click through, friendly), so a blessing does not land on a hovered nameplate. The body under it and the party and raid frames do count. /bhud bless plates on changes that; friendly nameplates then take your clicks too.", false
	end
	return "Friendly nameplates: this client does not say whether they take the mouse.", nil
end

local function PlatesSwitch(on, Out)
	if Locked() then Out("leave combat first, then /bhud bless plates " .. (on and "on" or "off")) return end
	local through, E, Elv = ElvPlates()
	local b = Settings()
	if through == nil or not b then Out("ElvUI's friendly nameplate click-through setting was not found, so nothing was changed. " .. (PlatesLine())) return end
	local want
	if on then want = false else want = b.platesPrev if want == nil then want = true end end
	if through == want then
		Out("friendly nameplates already " .. (want and "let the mouse through" or "take the mouse") .. ". Nothing changed.")
		if not on then b.platesPrev = nil end
		return
	end
	local ok, why = Elv.Set(E.db, PLATES_PATH, want)
	if not ok then Out("could not change ElvUI's setting (" .. tostring(why) .. "). Nothing changed.") return end
	if on then if b.platesPrev == nil then b.platesPrev = through end else b.platesPrev = nil end
	local NP = type(E.GetModule) == "function" and call(E.GetModule, E, "NamePlates", true) or E.NamePlates
	if type(NP) == "table" and type(NP.SetNamePlateClickThrough) == "function" then pcall(NP.SetNamePlateClickThrough, NP) end
	local hover = PlatesHover()
	Out("friendly nameplates now " .. (want and "let the mouse through again (as before)" or "take the mouse: a blessing lands on a hovered nameplate, and a click on one targets that ally")
		.. ((hover ~= nil and hover == want) and ". The game still reports the old state: /reload to finish." or ".")
		.. (on and " /bhud bless plates off puts it back." or ""))
end

-- THE PANEL ------------------------------------------------------------------------
local function Minutes(left)
	if not left then return "" end
	if left < 60 then return " " .. max(0, floor(left)) .. "s" end
	return " " .. floor(left / 60) .. "m"
end

local function RowText(r)
	local s = r.state
	if s == "missing" then return Col(RED, "! needs " .. r.want.label) .. (r.near == false and Col(GREY, "  out of reach") or "") end
	if s == "soon" then return Col(TANGERINE, r.has.label .. Minutes(r.left) .. " left") end
	if s == "ok" then
		if r.mine then return Col(MINT, r.has.label .. Minutes(r.left)) end
		return Col(GREY, r.has.label .. ", another paladin's")
	end
	if s == "hidden" then return Col(GREY, "hidden by the game for now") end
	if s == "dead" then return Col(GREY, "dead") end
	if s == "offline" then return Col(GREY, "offline") end
	return Col(GREY, "no long blessing trained")
end

local function HeaderText()
	if fighting or Locked() then
		-- said from what the macro really holds, read back when the fight began
		if fightFamily then return Col(HL(), "Bless: " .. fightFamily.label) .. Col(GREY, "  in a fight: cursor ally, target, else you") end
		if fightText then return Col(TANGERINE, "Bless: as it was before the fight") .. Col(GREY, "  /bhud bless shows it") end
		return Col(GREY, "Bless: picks again after the fight")
	end
	local family, who, why = Next(plan)
	if not family then return Col(GREY, "Bless: no long blessing trained") end
	return Col(HL(), "Bless: " .. family.label .. " on " .. who) .. (why and Col(GREY, "  " .. why) or "")
end

local function Needed()
	for _, r in ipairs(rows) do if r.state == "missing" or r.state == "soon" then return true end end
	return false
end

-- No background and no border: nothing the addon draws stands on a solid panel. This one is
-- drawn through the addon's one panel code (BonhommeHUD.lua, NO SOLID PANELS, 1.10.2), like the gold plan: the lines
-- stand on the game itself, each letter with an outline and a shadow, and "/bhud panels 0 to 100" gives every panel its
-- plate back by degree. The plate named here is the 1.3.0 tracker's, which is what 100 draws. While you drag the panel
-- (/bhud bless unlock) it shows a thin outline, so you can see what you hold.
local PLATE, PLATE_EDGE = { 0.03, 0.04, 0.10, 0.78 }, { 0, 0, 0, 1 }
local function Lettered(text)
	local P = ns.Panels
	if P and type(P.Text) == "function" then P.Text(text, "GameFontNormalSmall") end
	return text
end
local function Held(on)
	local P = ns.Panels
	if frame and P and type(P.Hold) == "function" then P.Hold(frame, on) end
end

local function Build()
	if frame then return frame end
	local b = Settings()
	frame = CreateFrame("Frame", "BonhommeHUDBlessings", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetSize(260, 40)
	local p = b and b.point
	if type(p) == "table" and p[1] then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER", UIParent, "CENTER", 320, 120) end
	frame:SetClampedToScreen(true)
	local P = ns.Panels
	if P and type(P.Add) == "function" then
		P.Add(frame, PLATE, PLATE_EDGE)
		if type(P.hooks) == "table" then P.hooks[#P.hooks + 1] = function() dirtyPlan = true end end   -- /bhud panels changed: draw again
	end
	header = Lettered(frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
	header:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -6)
	header:SetJustifyH("LEFT")
	frame:SetMovable(true)
	-- the mouse is on only while unlocked, so a pinned panel never takes a click meant for the world
	frame:EnableMouse(b and b.unlocked and true or false)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(f) local s = Settings() if s and s.unlocked then f:StartMoving() end end)
	frame:SetScript("OnDragStop", function(f)
		f:StopMovingOrSizing()
		local a, _, rel, x, y = f:GetPoint()
		local s = Settings()
		if s then s.point = { a, rel, x, y } end
	end)
	frame:Hide()
	if dragging then Held(true) end
	return frame
end

local function Line(n)
	if lines[n] then return lines[n] end
	local row = CreateFrame("Frame", nil, frame)
	row:SetSize(244, 14)
	row:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -22 - (n - 1) * 15)
	row.name = Lettered(row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
	row.name:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.name:SetWidth(92)
	row.name:SetJustifyH("LEFT")
	row.text = Lettered(row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
	row.text:SetPoint("LEFT", row, "LEFT", 96, 0)
	row.text:SetWidth(148)
	row.text:SetJustifyH("LEFT")
	lines[n] = row
	return row
end

local function Draw()
	local b = Settings()
	if not b then return end
	-- in a fight the group is not read (the game hides most of it and no macro can change), so the rows would be the
	-- ones from before the pull: the panel is only its first line then, and comes up only when it is always shown
	local inFight = fighting or Locked()
	local want = isPaladin and #known > 0 and b.on ~= false and (dragging or b.show == "always" or (not inFight and Needed() and Now() >= quietUntil))
	if not want then if frame and frame:IsShown() then frame:Hide() end return end
	Build()
	if not frame:IsShown() then frame:Show() end
	header:SetText(HeaderText())
	local sorted = {}
	if not inFight then for i, r in ipairs(rows) do sorted[i] = r end end
	table.sort(sorted, function(a, c)
		local ra, rc = RANK[a.state] or 9, RANK[c.state] or 9
		if ra ~= rc then return ra < rc end
		return a.order < c.order
	end)
	local shown = min(#sorted, ROWS_MAX)
	for n = 1, shown do
		local r, row = sorted[n], Line(n)
		row.name:SetText(r.own and "You" or (r.name or r.unit))
		local c = r.class and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[r.class]
		if type(c) == "table" and c.r then row.name:SetTextColor(c.r, c.g, c.b) else row.name:SetTextColor(0.9, 0.9, 0.9) end
		row.text:SetText(RowText(r))
		row:Show()
	end
	local extra = #sorted - shown
	if extra > 0 then
		local row = Line(shown + 1)
		row.name:SetText("+" .. extra .. " more")
		row.name:SetTextColor(0.553, 0.549, 0.690)
		row.text:SetText("")
		row:Show()
	end
	for n = shown + (extra > 0 and 2 or 1), #lines do lines[n]:Hide() end
	frame:SetHeight(28 + (shown + (extra > 0 and 1 or 0)) * 15)
end

-- THE CLOCK ------------------------------------------------------------------------
local driver = CreateFrame("Frame")

local function Stop(err)
	stopped = true
	Bless.fault = tostring(err)
	driver:SetScript("OnUpdate", nil)
	if frame then frame:Hide() end
	-- leave the one key on the plain order, so it never keeps naming a player from before the fault
	local me = plan and plan.me
	if me and not Locked() then pcall(WriteSmart, PlainBody(me.spell), true) end
	Say("the blessing keys hit an error and stopped; your macros stay as they are. /reload starts them again. (" .. tostring(err) .. ")")
end

local function Tick(_, elapsed)
	elapsed = N(elapsed) or 0
	sincePlan, sinceSurvey, surveyAge = sincePlan + elapsed, sinceSurvey + elapsed, surveyAge + elapsed
	if sincePlan < PLAN_EVERY then return end
	local lockdown = Locked()
	-- PLAYER_REGEN_ENABLED ends a fight. Should it ever not come, three seconds without the client's lock end it too;
	-- less than that would undo the plain text written a moment before the lock sets in
	if fighting and not lockdown and Now() - fightStart > 3 then fighting = false dirtySurvey = true end
	if not lockdown and not fighting and fightChecked then fightFamily, fightText, fightChecked = nil, nil, false end
	if lockdown and not fightChecked then fightFamily, fightText = Holds() fightChecked = true end
	local drew = false
	if not lockdown and sinceSurvey >= SURVEY_EVERY and (dirtySurvey or surveyAge >= SURVEY_IDLE) then
		sinceSurvey, surveyAge, dirtySurvey = 0, 0, false
		Survey()
		dirtyPlan = true
	end
	if dirtyPlan or sincePlan >= 0.25 then
		sincePlan, dirtyPlan = 0, false
		if not lockdown and not fighting then
			plan = Plan()
			-- with the keys off (or the addon disabled by /bhud revert) the macro is left on the plain order
			if ready and plan then WriteSmart(KeysOn() and Body(plan, false) or PlainBody(plan.me.spell)) end
		end
		drew = true
	end
	if drew then Draw() end
end

Guard = function(f, ...)
	if stopped then return end
	local ok, err = pcall(f, ...)
	if not ok then Stop(err) end
end

local function Start()
	if stopped or not isPaladin then return end
	if #known == 0 then driver:SetScript("OnUpdate", nil) if frame then frame:Hide() end return end
	driver:SetScript("OnUpdate", function(_, elapsed) Guard(Tick, nil, elapsed) end)
end

local function OnEvent(_, event, unit)
	if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
		local class = Class("player")
		isPaladin = class == "PALADIN"
		-- another class: nothing here ever runs on it, so it stops listening (your class does not change)
		if class and not isPaladin and driver.UnregisterAllEvents then pcall(driver.UnregisterAllEvents, driver) end
		if not isPaladin then return end
		Settings()
		Discover()
		Start()
		dirtySurvey, dirtyPlan = true, true
		quietUntil = Now() + 3      -- your buffs arrive a moment after a loading screen: no "needs Might" flash
		QueueEnsure(event == "PLAYER_LOGIN" and 3 or 2)
		return
	end
	if not isPaladin then return end
	if event == "SPELLS_CHANGED" then
		Discover()
		Start()
		dirtySurvey = true
		QueueEnsure(2)
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- the last moment a macro can be written before the fight: one blessing for every place, the one you wear.
		-- Then the text is read back, so the panel and /bhud bless say what the macro holds, not what was meant
		fighting, fightStart = true, Now()
		local me = Self()
		-- 1.15.0: written only while the game still allows it (REGEN_DISABLED comes just before the lockdown; never inside it)
		if me and ready and KeysOn() and not Locked() then WriteSmart(PlainBody(me.spell), true) end
		fightFamily, fightText = Holds()
		fightChecked = true
		dirtyPlan = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		fighting = false
		fightFamily, fightText, fightChecked = nil, nil, false
		dirtySurvey, dirtyPlan = true, true
		if pendingEnsure or not ready then pendingEnsure = false QueueEnsure(1) end
	elseif event == "PLAYER_LOGOUT" then
		local me = Want("player")
		if me and ready then WriteSmart(PlainBody(me.spell), true) end
	elseif event == "UNIT_AURA" then
		-- only you and your group matter; a world full of strangers must not wake this
		local u = S(unit)
		if u and (u == "player" or string.find(u, "^party%d") or string.find(u, "^raid%d")) then dirtySurvey = true end
	elseif event == "GROUP_ROSTER_UPDATE" then
		-- party2 may be somebody else now: the "next in need" place is dropped from the macro at once and comes back
		-- with the next look at the group, which is brought forward
		rosterStale, dirtySurvey, sinceSurvey = true, true, SURVEY_EVERY
		if ready and not fighting and not Locked() then
			plan = Plan()
			if plan then WriteSmart(KeysOn() and Body(plan, false) or PlainBody(plan.me.spell)) end
		end
		dirtyPlan = true
	else
		-- the cursor moved onto a unit, or the target changed: the macro is rewritten now, not at the next frame, so a
		-- press right after pointing already finds the right blessing
		if ready and not fighting and not Locked() then
			plan = Plan()
			if plan then WriteSmart(KeysOn() and Body(plan, false) or PlainBody(plan.me.spell)) end
		end
		dirtyPlan = true
	end
end

Bless.Book, Bless.Trained = Book, Trained      -- 1.27.0: the console keys (Keys.lua) ask the same two questions of the spellbook
Bless.EVENTS = { "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "GROUP_ROSTER_UPDATE", "UNIT_AURA",
	"UPDATE_MOUSEOVER_UNIT", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }
for _, e in ipairs(Bless.EVENTS) do
	pcall(driver.RegisterEvent, driver, e)   -- 1.16.0: an event this client does not have must not stop the file from loading
end
driver:SetScript("OnEvent", function(...) Guard(OnEvent, ...) end)

-- /bhud bless ------------------------------------------------------------------------
local function Labels(list)
	local t = {}
	for i, f in ipairs(list) do t[i] = f.label end
	return #t > 0 and table.concat(t, ", ") or "none"
end

local function Refresh()
	if not Locked() and not fighting then
		Survey()
		plan = Plan()
		if ready and plan then WriteSmart(KeysOn() and Body(plan, false) or PlainBody(plan.me.spell)) end
	end
	Draw()
end

local function Status(Out)
	local b = Settings()
	if not b then Out("still loading, try again in a second") return end
	if not isPaladin then Out("blessings are a paladin's; this character has none. Nothing here runs on it.") return end
	if #known == 0 then Out("no blessing trained yet. The keys and the panel start by themselves when you train one.") return end
	Refresh()
	local longs, nows = Longs(), {}
	for _, f in ipairs(known) do if f.kind == "now" then nows[#nows + 1] = f end end
	Out("blessings you have: " .. Labels(longs) .. " (kept up, one from you on each player)" .. (#nows > 0 and ("; on demand: " .. Labels(nows)) or ""))
	-- the one key
	if #longs == 0 then
		print("  The " .. SMART .. " key needs a long blessing (Might, Wisdom or Kings) and you have none yet.")
	elseif fighting or Locked() then
		if not fightChecked then fightFamily, fightText = Holds() fightChecked = true end
		if fightFamily then
			print("  " .. Col(HL(), SMART .. " key, in a fight: " .. fightFamily.label) .. " on the ally under your cursor, else your friendly target, else you. It picks per player again when the fight ends.")
		elseif fightText then
			print("  " .. Col(TANGERINE, SMART .. " key, in a fight: it kept the text it had before the fight") .. " (the game locked macros before it could be reset). It reads:")
			print("    " .. (string.gsub((string.gsub(fightText, "^#showtooltip\n", "")), "\n", " ")))
			print("  It picks per player again when the fight ends.")
		else
			print("  " .. SMART .. " key: the macro is not made yet; it is made when the fight ends.")
		end
	else
		local family, who, why = Next(plan)
		print("  " .. Col(HL(), SMART .. " key, next press: " .. family.label .. " on " .. who) .. (why and (" (" .. why .. ")") or "") .. ".")
		print("  Order: the ally under your cursor (body, party or raid frame), else your friendly target, else "
			.. ((b.round == false) and "you." or "the next one in your group without a blessing from you, you first, else you. /bhud bless round off stops at you."))
	end
	-- who gets what
	local me = Want("player")
	local picks = {}
	for class, key in pairs(b.class) do if byKey[key] then picks[#picks + 1] = string.lower(class) .. " " .. byKey[key].label end end
	for name, key in pairs(b.who) do if byKey[key] then picks[#picks + 1] = name .. " " .. byKey[key].label end end
	table.sort(picks)
	if me then
		print("  Who gets what: you " .. me.label .. "; warriors, rogues, hunters and anyone on rage or energy " .. (FirstKnown("might") or me).label
			.. "; everyone else " .. (FirstKnown("wisdom") or me).label .. "." .. (#picks > 0 and (" Your picks: " .. table.concat(picks, ", ") .. ".") or ""))
		print("  Change it: /bhud bless me kings   /bhud bless class druid might   /bhud bless set kings (cursor or target player)   auto in place of a blessing puts the default back")
	end
	-- the macros
	if b.keys == false then
		print("  Macros: off (/bhud bless keys on). Existing ones are left as they are.")
	elseif not ready then
		print("  Macros: not made yet" .. (Locked() and " (in a fight; they are made when it ends)" or " (a few seconds after login)") .. ".")
	else
		local ours, taken, full = {}, {}, {}
		for name, state in pairs(macroState) do
			local t = state == "ours" and ours or (state == "taken" and taken or full)
			t[#t + 1] = name
		end
		table.sort(ours) table.sort(taken) table.sort(full)
		print("  Macros on this character (Esc, Macros): " .. (#ours > 0 and table.concat(ours, ", ") or "none")
			.. (#taken > 0 and (". A macro of yours already has the name, left alone: " .. table.concat(taken, ", ")) or "")
			.. (#full > 0 and (". No free slot for: " .. table.concat(full, ", ")) or "") .. ".")
	end
	print("  " .. (PlatesLine()))
	-- the group
	local lacking, soon, hidden = {}, {}, 0
	for _, r in ipairs(rows) do
		local who = r.own and "you" or (r.name or r.unit)
		if r.state == "missing" then lacking[#lacking + 1] = who .. " (" .. r.want.label .. (r.near == false and ", out of reach" or "") .. ")"
		elseif r.state == "soon" then soon[#soon + 1] = who .. " (" .. r.has.label .. "," .. Minutes(r.left) .. " left)"
		elseif r.state == "hidden" then hidden = hidden + 1 end
	end
	if fighting or Locked() then
		print("  Group: not read during a fight (the game hides most of it then); it is read again when the fight ends.")
	else
	print("  Group, " .. #rows .. (#rows == 1 and " player: " or " players: ")
		.. (#lacking > 0 and Col(RED, "no blessing from you on " .. table.concat(lacking, ", ")) or Col(MINT, "nobody lacks a blessing"))
		.. (#soon > 0 and ("; " .. Col(TANGERINE, "running out on " .. table.concat(soon, ", "))) or "")
		.. (hidden > 0 and ("; " .. hidden .. " hidden by the game for now") or "") .. ".")
	end
	print("  Panel: " .. ((b.on == false) and "off (/bhud bless on)" or ((b.show == "always") and "always shown (/bhud bless show needed)" or "shown only while someone lacks a blessing or one of yours is about to run out (/bhud bless show always)"))
		.. "; " .. (b.unlocked and "unlocked, drag it, then /bhud bless lock" or "pinned (/bhud bless unlock to drag)") .. "; " .. ((ns.Panels and type(ns.Panels.Where) == "function") and (ns.Panels.Where() .. " (/bhud panels)") or "no background") .. ".")
end

local function HelpLines(Out)
	Out("blessings: /bhud bless says what each key does right now")
	print("  /bhud bless on|off          the panel          /bhud bless show always|needed")
	print("  /bhud bless unlock|lock     drag the panel     /bhud panels 0-100      a background for every panel (none unless you ask)")
	print("  /bhud bless me X            what you give yourself (might, wisdom, kings; auto = the default)")
	print("  /bhud bless class C X       what a class gets (druid might)      /bhud bless set X   the player under your cursor or your target")
	print("  /bhud bless round on|off    with nothing pointed at: the next one in your group without a blessing, or always you")
	print("  /bhud bless keys on|off     make and keep the macros (" .. SMART .. ", bMight, bWisdom, bKings, bFree, bProt, bSac)")
	print("  /bhud bless plates on|off   friendly nameplates take the mouse, so a hovered nameplate counts (ElvUI setting, old value kept)")
end

-- a long blessing named in a command: the family, or nil with the reason said
local function Named(word, Out)
	local f = byKey[word]
	if not f then
		for _, k in ipairs(known) do if string.lower(k.label) == word then f = k end end
	end
	if not f then Out("no blessing called \"" .. tostring(word) .. "\". You have: " .. string.lower(Labels(Longs())) .. ".") return nil end
	if f.kind ~= "long" then Out(f.label .. " is cast on demand, with its own macro " .. f.macro .. "; the " .. SMART .. " key hands out the long ones: " .. string.lower(Labels(Longs())) .. ".") return nil end
	if not f.known then Out("you have not trained Blessing of " .. f.label .. " yet. You have: " .. string.lower(Labels(Longs())) .. ".") return nil end
	return f
end

function Bless.Command(arg, Out)
	Out = type(Out) == "function" and Out or Say
	if stopped then Out("the blessing keys stopped on an error this session; /reload starts them again") return end
	local ok, err = pcall(function()
		arg = type(arg) == "string" and arg or ""
		local sub, rest = string.match(arg, "^(%S*)%s*(.-)$")
		local b = Settings()
		if not b then Out("still loading, try again in a second") return end
		if sub == "" or sub == "status" then Status(Out)
		elseif sub == "help" or sub == "?" then HelpLines(Out)
		elseif sub == "on" or sub == "off" then
			b.on = sub == "on"
			Out("blessing panel " .. sub .. ((b.on and b.show ~= "always") and ": it shows while someone lacks a blessing or one of yours is about to run out (/bhud bless show always keeps it up)" or ""))
			Refresh()
		elseif sub == "show" then
			if rest ~= "always" and rest ~= "needed" then Out("usage: /bhud bless show always|needed  (now " .. ((b.show == "always") and "always" or "needed") .. ")") return end
			b.show = rest
			Out("blessing panel: " .. (rest == "always" and "always shown" or "shown only while someone lacks a blessing or one of yours is about to run out"))
			Refresh()
		elseif sub == "unlock" then
			b.unlocked, dragging = true, true
			if b.on == false then b.on = true end
			Build() frame:EnableMouse(true)
			Held(true)
			Out("blessing panel unlocked and shown: drag it, then /bhud bless lock")
			Refresh()
		elseif sub == "lock" then
			b.unlocked, dragging = false, false
			if frame then frame:EnableMouse(false) end
			Held(false)
			Out("blessing panel pinned; it no longer takes the mouse")
			Refresh()
		elseif sub == "alpha" then
			Out("the blessing panel has no setting of its own for that: /bhud panels 0 to 100 sets the background of every panel (0 none, the default)")
		elseif sub == "round" then
			if rest ~= "on" and rest ~= "off" then Out("usage: /bhud bless round on|off  (now " .. ((b.round == false) and "off: with nothing pointed at, always you" or "on: with nothing pointed at, the next one in your group without a blessing, you first") .. ")") return end
			b.round = rest == "on"
			Out(b.round and "with nothing pointed at, the Bless key goes to the next one in your group without a blessing from you, you first" or "with nothing pointed at, the Bless key always goes to you")
			Refresh()
		elseif sub == "keys" or sub == "macros" then
			if rest ~= "on" and rest ~= "off" then Out("usage: /bhud bless keys on|off  (now " .. ((b.keys == false) and "off" or "on") .. ")") return end
			if rest == "off" then
				local me = Want("player")
				if me and ready and not Locked() then WriteSmart(PlainBody(me.spell), true) end
				b.keys = false
				Out("blessing macros off: none is made or rewritten from now on. The ones that exist stay; the " .. SMART .. " macro now casts " .. (me and me.label or "your blessing") .. " for every place.")
			else
				b.keys = true
				announced = false
				if Locked() then pendingEnsure = true Out("blessing macros on: they are made when the fight ends")
				else EnsureMacros() Out("blessing macros on") end
			end
		elseif sub == "me" then
			if rest == "" then Out("you give yourself " .. ((Want("player") or {}).label or "nothing yet") .. ". /bhud bless me might|wisdom|kings|auto") return end
			if rest == "auto" or rest == "default" then b.me = nil
			else local f = Named(rest, Out) if not f then return end b.me = f.key end
			Refresh()
			Out("you now give yourself " .. ((Want("player") or {}).label or "nothing") .. (b.me and "" or " (the default)"))
		elseif sub == "class" then
			local class, word = string.match(rest, "^(%a+)%s+(%S+)$")
			class = class and string.upper(class)
			if not (class and CLASSES[class]) then Out("usage: /bhud bless class druid might  (a class, then might, wisdom, kings or auto)") return end
			if word == "auto" or word == "default" then b.class[class] = nil
			else local f = Named(word, Out) if not f then return end b.class[class] = f.key end
			Refresh()
			Out(string.lower(class) .. "s now get " .. (b.class[class] and byKey[b.class[class]].label or "the default") .. " from the " .. SMART .. " key")
		elseif sub == "set" then
			local u = (Help("mouseover") and Yes(call(UnitIsPlayer, "mouseover")) and "mouseover") or (Help("target") and Yes(call(UnitIsPlayer, "target")) and "target")
			if not u or IsSelf(u) then Out("put your cursor on a friendly player or target one first, then /bhud bless set kings. For yourself: /bhud bless me kings") return end
			local name = Name(u)
			if not name then Out("the game hides that player's name right now; try again out of the fight") return end
			if rest == "auto" or rest == "default" then b.who[name] = nil
			else local f = Named(rest, Out) if not f then return end b.who[name] = f.key end
			Refresh()
			Out(name .. " now gets " .. ((Want(u) or {}).label or "nothing") .. " from the " .. SMART .. " key" .. (b.who[name] and "" or " (the default)"))
		elseif sub == "plates" or sub == "nameplates" then
			if rest == "on" then PlatesSwitch(true, Out)
			elseif rest == "off" then PlatesSwitch(false, Out)
			else Out((PlatesLine())) end
		else
			Out("unknown: /bhud bless " .. arg)
			HelpLines(Out)
		end
	end)
	if not ok then Out("the blessing command hit an error: " .. tostring(err)) end
end

-- for the tests and for anyone reading the state from /run
Bless.Known = function() return known end
Bless.Rows = function() return rows end
Bless.Plan = function() return plan end
Bless.Macros = function() return macroState end
Bless.Tick = function(elapsed) Guard(Tick, nil, elapsed) end
Bless.Ensure = function() Guard(EnsureMacros) end
Bless.PlatesHover = PlatesHover
Bless.Stopped = function() return stopped end          -- 1.16.0, for /bhud check
Bless.IsPaladin = function() return isPaladin end
