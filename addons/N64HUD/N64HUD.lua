--[[ N64HUD 0.8.0 -- the controller side of the HUD

WHAT 0.8.0 CHANGES: the buttons follow the paladin's and the priest's usual order of attacks, and a
button can be given a spell by pointing at it with the mouse and pressing the button.
  * the priest's attack buttons are in the order of presses in one kill: the filler first (Smite,
    Mind Flay once trained), Mind Blast, Shadow Word: Pain, then the wand and the shield. On the
    Super Nintendo pad the three plain buttons are now the three pressed most; in 0.7.0 Smite sat
    under R. The paladin's order already was that (Judgement, the strike, the seal) and is unchanged.
  * /n64 pick: point the mouse at a spell, an item or a bar button and press a pad button, alone or
    with R or ZR held: the button has it. Or by name, several at once:
    /n64 pick B=Smite; R+B=item:Name; X=macro:Name. A pick is kept per character, per pad and per
    layout, is laid over the list at every connect (so the rewrite does not undo it), and gives way
    to the list whenever the spell is not in the spellbook. /n64 pick list | clear B | reset | stop.
    /n64 bind stays what it was: keys and commands, one list for every character.

WHAT 0.7.0 CHANGES: the thumb buttons were only copies of keys 1 to 4 of the first action bar. Now A
jumps, the attacks that kill a mob are under the thumb, and the pad plays with one stick:
  * a second built-in layout, "class", is the default (/n64 scheme class|bars). A jumps. The other
    thumb buttons cast this character's own attacks by name, in the order a mob is killed, and with R
    held its heals and other support spells. A spell is bound only when it is in the spellbook; a
    button whose spell is not there copies a key of the bars as before. Which spells: NS.CLASS_SPELLS.
  * Z is an ordinary button and centers the camera (the binding he set himself, CENTERCAMERA). Up to
    0.6.2 Z held Shift for a row of the bars and the addon cleared whatever Z was bound to at every
    login and every time the pad connected, which undid his binding each time.
  * one stick: in a fight the stick steers as it does outside one (the game's in-combat face angle
    takes the out-of-combat value while the pad is connected), since no second stick can turn you.
  * ZR held gives keys 1 to 6 of the bars; Start takes the nearest enemy (with ZR it starts the
    attack); the errands moved from Z to R.
  * the Super Nintendo pad: A jumps; B, Y and X are the first three attacks; with R held, B Y X A are
    the next two and the first two support spells. Its D-pad moves the character and carries nothing
    else: up and
    down walk, left and right turn, ZL and ZR sidestep. A direction the learn left without a name
    takes the game's own name for it, so the D-pad works whatever the learn missed. Select runs by
    itself (with R the map), Start takes the nearest enemy (with R the nearest enemy player), R with
    L starts the attack.
  * the game's "Gamepad" option: the pad works with it on or off, and with Edit Mode. It plays on his
    own bars with that option off, as it always did, since
    the addon switches pad input on itself. Ticked while a pad is in use, the game's own controller
    interface takes the buttons; the addon puts the pad back on his bars within a second and says so
    (/n64 ui game keeps the game's interface instead). The Edit Mode layout he uses is remembered
    per character and put back each time the game replaces it with its Modern layout on the way out.
  * the held-layer label wears the HUD's look: ElvUI's font, outlined, at 16; his class colour; not drawn at all
    with nothing held. It names who holds the modifier: the pad's button (R, ZR) when the pad holds
    it, SHIFT, CTRL, ALT or CMD when the keyboard does.
  * /n64 spells says which spell each button casts on this character and why one is missing.
  * 0.6.2's layout (one layer per bar row, Z as Shift) is kept whole: /n64 scheme bars. What /n64 bind
    and /n64 mods changed is kept per layout.
NOT SEEN IN THE GAME: any of it. The binding names (JUMP, CENTERCAMERA, STARTATTACK) and the setting
names were read in the client's own interface code (Gethe/wow-ui-source, branch forever, 1.60.1 build
71427); the spell names come from public Forever guides (Icy Veins, 16 Dec 2026). That the client takes
a key binding to a spell by name ("SPELL name") is how every earlier client works and is checked after
each one is set: a binding the client did not take falls back to the key copy and /n64 spells says so.

WHAT 0.6.2 CHANGES: a guard. /n64 pad use all reads every listing
only while one pad is connected. With the N64 and the Super Nintendo pad both connected it
reads the pad in use alone, since both pads' buttons carry the same names and each would fire
the other's bindings. /n64 pad and the setup line say so.

WHAT 0.6.1 CHANGES: a setup that cannot leave a button behind, as the first run on the Super
Nintendo pad left ZL, ZR and D-pad left without an action:
  * /n64 setup can always be run again: it asks for every button with no name yet and keeps
    the rest; /n64 setup new asks for them all; /n64 learn ZR asks for one; /n64 learn asks for
    all and puts them on at once. A stopped learn keeps the table it started from.
  * a D-pad press the client names as another direction is refused once (a slip onto a
    diagonal), and a direction kept that way is taken out at the next setup;
  * a press that moves only an axis (a trigger read as a trigger axis) is said in the chat,
    with the listing, instead of a silent wait;
  * /n64 pad use all lets the game read every listing of the pad, for a pad whose listings
    each see part of it; /n64 pad and the setup line say which listing the game reads;
  * every setup and learn ends with what is bound and, for each button missing, why and the
    command that fixes it;
  * /n64 test prints what the game reads for each press, with nothing learnt or fired.

WHAT 0.6 ADDS: the Nintendo Switch Online Super Nintendo pad, beside the N64 pad. The kind
of pad is read from the listing (its name, else Nintendo's USB ids) and picks its own button
list, learn, layer buttons and bindings: the D-pad moves, ZL and ZR turn, R holds Ctrl and L
interacts as on the N64 pad, Select toggles walk and run, B Y A X copy 1 2 3 4 (with R, Q E R
T). /n64 kind snes|n64|auto overrides the reading; /snes answers like /n64. The N64 layout is
unchanged.

WHAT 0.5 CHANGES: up to 0.4 this addon never talked to a controller. It assumed a
helper app turned the pad into keyboard keys, and it relabelled those keys. The
Forever client hears a pad by itself (C_GamePad, PAD* button names, pad buttons in
the ordinary key bindings), so 0.5 works from what the client reports:
  * /n64 setup asks for each N64 button once and records what the client calls it;
  * a pad the client lists twice is cut down to one listing (GamePadSingleActiveID);
  * the pad's settings go on when a pad connects and come off when it leaves, every
    earlier value recorded first and put back after;
  * the pad's buttons are bound next to the keyboard keys (a key keeps its binding),
    as copies of the keys the bars already use: six thumb buttons times four layers
    (plain, Z, R, Z+R) are the 24 keys of his bars that need no Shift;
  * labels come from the real bindings of each action button, and while a layer is
    held the bar buttons that are not on it dim.
The game's own Gamepad interface (its cross bars) is NOT what this drives by default:
the pad is bound onto the bars that are already there (/n64 ui own).

WHAT IS KNOWN FROM THE GAME (LP's screenshots, 14 Dec 2026): the client has
GamePadEnable, GamePadSingleActiveID, GamePadEmulateShift (PADLTRIGGER as it stood) and
GamePadEmulateCtrl (PADLSHOULDER); it lists the one pad twice and reads both listings.
With both read, C up, right, down and left arrived once each as PAD4, PADBACK,
PADRTRIGGER and PAD3, apart from the D-pad's PADDUP, PADDRIGHT, PADDDOWN, PADDLEFT.
NOT KNOWN YET: which listing gave those names, what each listing calls the other
buttons, and whether ZR is a button of its own. Nothing here guesses a name: a setting
the client lacks is skipped and named by /n64 pad, the button names come from /n64 learn
(C buttons first; it changes listing by itself when the one it is on does not read them
as buttons), and the raw readings are kept for a later fix.

WHY THIS IS NOT AN ELVUI EDIT: ElvUI overwrites its own directory on every
update, so source edits are erased on the next upgrade while continuing to
look shipped. This addon sits beside ElvUI and feature-detects it.

FAILURE POLICY: this client is unverified. Every frame interaction is wrapped;
the addon degrades to doing nothing rather than erroring in combat. Settings and
bindings are never touched in combat: the change waits for the fight to end.

TESTABILITY: pure logic is exposed on the N64HUD namespace so it can be
executed outside WoW against stubbed API. See tests/test_n64hud.lua.

/n64                  toggle the layer indicator (show/hide)
/n64 show | hide      show or hide it explicitly
/n64 unlock | lock    let it be dragged / make it click-through again (default)
/n64 reset            put it back above the action bars
/n64 quiet on|off     dim it on BASE so it only lights up while a layer is held (default on)
/n64 setup            learn the pad if needed, then put its settings and bindings on, now and each time a pad connects
/n64 undo             put every setting and binding back as it was, and stop doing it on connect
/n64 auto on|off      switch by itself when a pad connects or leaves (on after /n64 setup)
/n64 pad              what the client sees: listings, the one in use, settings, buttons, bindings
/n64 pad use N|auto   keep listing N (remembered by name), or let the addon choose
/n64 learn            press each N64 button when asked; records what the client calls it
/n64 learn skip|stop|clear
/n64 bind             list the pad's bindings; /n64 bind Z+A SHIFT-1 copies a key; /n64 bind L JUMP names a command
/n64 bind reset       back to the built-in list
/n64 mods Z R ZR      which buttons hold the layers (Shift, Ctrl, Alt); name two and there is no third
/n64 ui own|game      the pad on your own bars (default) or the game's Gamepad interface
/n64 set NAME VALUE   one more client setting for the pad (put back when it leaves); /n64 unset NAME
/n64 labels auto|pad|keys|off   what the hotkey text follows
/n64 spot on|off      while a layer is held, dim the bar buttons that are not on it (default on)
/n64 layout pve|pvp   glyph set of the keyboard-helper mode (/n64 labels keys)
/n64 relabel          force a hotkey refresh and print scanned/labelled counts
/n64 status           version, mode, indicator state, last counts
/n64 kind snes|n64|auto   which pad this listing is (read from its name by default)
/n64 setup new        ask for every button again, then put them on
/n64 learn ZR         ask for one button (or a few: /n64 learn DR DL), the rest kept
/n64 test | test stop what the game reads for each press; nothing is learnt or fired
/n64 pad use all      let the game read every listing of the pad
/snes                 the same command as /n64
/n64 scheme class|bars   the built-in layout: by class (jump on A, your attacks, Z centers the camera) or one layer per bar row
/n64 spells           which spell each button casts on this character, and why one is missing
/n64 pick             point the mouse at a spell, an item or a bar button, press a pad button: it has it, on this character only
/n64 pick B=Smite; R+B=item:Name; X=macro:Name   the same by name, several at once; /n64 pick list | clear B | reset | stop
/n64 help             this list; any unknown word prints it too
]]

local unpack = unpack or table.unpack

N64HUD = N64HUD or {}
local NS = N64HUD
NS.VERSION = "0.8.0"

local function DB()
	N64HUDDB = N64HUDDB or {}
	return N64HUDDB
end
NS.DB = DB

-- ---------- thin, guarded doors to the client ----------

local function getcvar(name)
	local f = (type(C_CVar) == "table" and C_CVar.GetCVar) or GetCVar
	if type(f) ~= "function" then return nil end
	local ok, v = pcall(f, name)
	if ok and v ~= nil then return tostring(v) end
	return nil
end

local function setcvar(name, value)
	local f = (type(C_CVar) == "table" and C_CVar.SetCVar) or SetCVar
	if type(f) ~= "function" then return false end
	return (pcall(f, name, tostring(value)))
end

-- true only when the client can be asked and says it has no such setting
local function cvarMissing(name)
	local f = (type(C_CVar) == "table" and C_CVar.GetCVar) or GetCVar
	if type(f) ~= "function" or not name then return false end
	local ok, v = pcall(f, name)
	return ok and v == nil
end

-- "1" and "1.0" are one value: the client hands numbers back in its own format
local function same(a, b)
	if a == b then return true end
	local x, y = tonumber(a), tonumber(b)
	return x ~= nil and y ~= nil and math.abs(x - y) < 1e-6
end

local function gp(fn, ...)
	if type(C_GamePad) ~= "table" or type(C_GamePad[fn]) ~= "function" then return nil end
	local ok, a = pcall(C_GamePad[fn], ...)
	if ok then return a end
	return nil
end

local function inCombat()
	if type(InCombatLockdown) ~= "function" then return false end
	local ok, v = pcall(InCombatLockdown)
	return ok and v and true or false
end

local function now()
	if type(GetTime) ~= "function" then return nil end
	local ok, v = pcall(GetTime)
	return ok and tonumber(v) or nil
end

NS.getcvar, NS.setcvar = getcvar, setcvar

-- ---------- the N64 buttons ----------

-- id, text on a hotkey, text in a sentence. The order is the order /n64 learn asks in.
-- 0.4.2: direction marks are plain ASCII ^ > v <. The ElvUI hotkey font has no
-- U+25B2/25B6/25BC/25C0: on 11 Dec the four C labels drew one identical fallback glyph.
NS.BUTTONS = {
	{ "A", "A", "A" }, { "B", "B", "B" }, { "Z", "Z", "Z" }, { "L", "L", "L" }, { "R", "R", "R" },
	{ "START", "ST", "Start" },
	{ "CU", "C|cff88ccff^|r", "C up" }, { "CR", "C|cff88ccff>|r", "C right" },
	{ "CD", "C|cff88ccffv|r", "C down" }, { "CL", "C|cff88ccff<|r", "C left" },
	{ "DU", "D|cffffcc55^|r", "D-pad up" }, { "DR", "D|cffffcc55>|r", "D-pad right" },
	{ "DD", "D|cffffcc55v|r", "D-pad down" }, { "DL", "D|cffffcc55<|r", "D-pad left" },
	{ "ZR", "ZR", "ZR" },
}
-- 0.6: the Nintendo Switch Online Super Nintendo pad. Eleven buttons and a D-pad, no stick:
-- A, B, X, Y, L, R, ZL, ZR, Select, Start. A, B, L, R, ZR, Start and the D-pad share the
-- N64 pad's ids (same names, same glyphs); X, Y, ZL and Select are its own.
NS.SNES_BUTTONS = {
	{ "B", "B", "B" }, { "Y", "Y", "Y" }, { "A", "A", "A" }, { "X", "X", "X" },
	{ "L", "L", "L" }, { "R", "R", "R" }, { "ZL", "ZL", "ZL" }, { "ZR", "ZR", "ZR" },
	{ "SELECT", "SE", "Select" }, { "START", "ST", "Start" },
	{ "DU", "D|cffffcc55^|r", "D-pad up" }, { "DR", "D|cffffcc55>|r", "D-pad right" },
	{ "DD", "D|cffffcc55v|r", "D-pad down" }, { "DL", "D|cffffcc55<|r", "D-pad left" },
}
-- glyph, name and plain text of every id of every pad this addon knows
NS.GLYPHOF, NS.NAMEOF, NS.PLAIN = {}, {}, {}
for _, list in ipairs({ NS.BUTTONS, NS.SNES_BUTTONS }) do
	for _, b in ipairs(list) do
		NS.GLYPHOF[b[1]], NS.NAMEOF[b[1]] = b[2], b[3]
		NS.PLAIN[b[1]] = (b[2]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	end
end

-- what the client calls each D-pad direction (the same on every pad read so far)
NS.DPAD_NAME = { DU = "PADDUP", DR = "PADDRIGHT", DD = "PADDDOWN", DL = "PADDLEFT" }
NS.DPAD_OF = { PADDUP = "DU", PADDRIGHT = "DR", PADDDOWN = "DD", PADDLEFT = "DL" }

-- ---------- which kind of pad: N64 or Super Nintendo ----------

-- The kind decides the button list, the layer buttons, the built-in bindings, the order of
-- the learn and the settings. NS.KINDS is filled further down, once those lists exist.
NS.kind = "n64"

-- From what the client reports of a listing. The name first: macOS called the N64 pad
-- "Nintendo N64 Controller" and "N64 Controller" (14 Dec 2026), so the Super Nintendo pad is
-- taken to carry "SNES" in its name (not seen in game yet). Then Nintendo's USB ids for these
-- two pads (vendor 0x057E; product 0x2017 the Super Nintendo pad, 0x2019 the N64 pad), from
-- public lists of the Switch Online pads, not read in game either. Nil when neither tells.
function NS.detectKind(dev)
	if type(dev) ~= "table" then return nil end
	local n = tostring(dev.name or ""):lower()
	if n:find("snes", 1, true) or n:find("super nintendo", 1, true) or n:find("super famicom", 1, true) then return "snes" end
	if n:find("n64", 1, true) or n:find("nintendo 64", 1, true) then return "n64" end
	if tonumber(dev.vendor) == 0x057E then
		if tonumber(dev.product) == 0x2017 then return "snes" end
		if tonumber(dev.product) == 0x2019 then return "n64" end
	end
	return nil
end

-- the kind of a listing: what /n64 kind set for that name, else what it tells, else N64
function NS.kindOf(dev)
	local set = dev and dev.name and N64HUDDB and type(N64HUDDB.kindOf) == "table" and N64HUDDB.kindOf[dev.name]
	if set == "n64" or set == "snes" then return set, "set" end
	local k = NS.detectKind(dev)
	if k then return k, "seen" end
	return "n64", "default"
end

-- Another pad connected beside dev: a listing that reads as the other kind (by its name or
-- Nintendo's ids). A listing that tells nothing is taken as dev's own second listing.
function NS.otherPad(dev, list)
	if type(dev) ~= "table" then return nil end
	local mine = NS.kindOf(dev)
	for _, d in ipairs(list or NS.padDevices()) do
		if d.id ~= dev.id then
			local k = NS.detectKind(d)
			if k and k ~= mine then return d end
		end
	end
	return nil
end

-- 0.7.0: two built-in layouts for each kind. "class": A jumps, the thumb buttons cast this
-- character's own spells, Z centers the camera. "bars": 0.6.2's layout, one layer per row of the bars.
NS.DEFAULT_SCHEME = "class"
function NS.scheme()
	local s = N64HUDDB and N64HUDDB.scheme
	if s == "class" or s == "bars" then return s end
	return NS.DEFAULT_SCHEME
end

function NS.kindDef(kind)
	local set = (NS.scheme() == "class") and NS.CLASS_KINDS or NS.KINDS
	return set[kind or NS.kind] or set.n64
end
function NS.kindHas(id) return NS.kindDef().has[id] == true end

-- what /n64 bind and /n64 mods changed belongs to the layout it was made in
local function schemeField(field)
	if (field == "binds" or field == "mods") and NS.scheme() == "class" then return field .. "_class" end
	return field
end

-- What is kept per kind: the N64 pad's in N64HUDDB itself, as 0.5 kept it, the others in
-- N64HUDDB.kinds[kind], so /n64 bind and /n64 mods on one pad leave the other pad's alone.
function NS.kread(field)
	local db = N64HUDDB
	if type(db) ~= "table" then return nil end
	field = schemeField(field)
	if NS.kind == "n64" then return db[field] end
	return type(db.kinds) == "table" and type(db.kinds[NS.kind]) == "table" and db.kinds[NS.kind][field] or nil
end
function NS.kwrite(field, value)
	local db = DB()
	field = schemeField(field)
	if NS.kind == "n64" then db[field] = value; return end
	db.kinds = db.kinds or {}
	db.kinds[NS.kind] = db.kinds[NS.kind] or {}
	db.kinds[NS.kind][field] = value
end

-- What the client calls each N64 button, per listing name (C_GamePad.GetDeviceRawState(id).name),
-- as name = { PAD1 = "A", ... }. Filled from a reading taken in game, never from memory:
-- a wrong row would put the wrong letter on a button in a fight. Empty until such a
-- reading exists; until then /n64 learn fills N64HUDDB.padmaps on the player's side.
NS.DEVICE_MAPS = {
}

-- Which of two listings of one pad to try first when nothing was chosen or learnt yet.
-- 14 Dec 2026, LP's Mac, both listings read at once: the four C buttons each arrived once,
-- as PAD4, PADBACK, PADRTRIGGER and PAD3 in the order C up, right, down, left. Those are
-- the names a plain in-order numbering of the pad's buttons gives, so they are taken to
-- come from the listing the client labels "Generic" (an inference: the capture cannot say
-- which listing spoke). /n64 learn checks it on the first press and changes listing by
-- itself when this one does not read the C buttons as buttons.
NS.PREFER_DEVICE = {
	"N64 Controller",
}

NS.padmap, NS.padrev = {}, {}

-- map: client button name -> N64 id. Unknown ids are dropped, not guessed.
function NS.setPadmap(map)
	NS.padmap, NS.padrev = {}, {}
	local n = 0
	for k, v in pairs(map or {}) do
		if type(k) == "string" and NS.GLYPHOF[v] and not NS.padrev[v] then
			NS.padmap[k:upper()] = v
			NS.padrev[v] = k:upper()
			n = n + 1
		end
	end
	return n
end

-- ---------- keyboard-helper mode (0.4): a helper app sends these keys ----------

-- Physical inventory: A + four C + four D-pad = NINE base-layer buttons in the
-- PVE layout. In PVP the stick strafes, so D-pad left/right become turn and
-- only two D-pad slots remain for abilities. The glyph table follows the
-- layout so the HUD never labels a key the controller cannot send.
NS.LAYOUTS = {
	pve = {
		["1"] = "A",
		["2"] = "C|cff88ccff^|r", ["3"] = "C|cff88ccff>|r",
		["4"] = "C|cff88ccffv|r", ["5"] = "C|cff88ccff<|r",
		["6"] = "D|cffffcc55^|r", ["7"] = "D|cffffcc55>|r",
		["8"] = "D|cffffcc55v|r", ["9"] = "D|cffffcc55<|r",
		["TAB"] = "Z", ["SPACE"] = "B", ["ESCAPE"] = "ST",
	},
	pvp = {
		["1"] = "A",
		["2"] = "C|cff88ccff^|r", ["3"] = "C|cff88ccff>|r",
		["4"] = "C|cff88ccffv|r", ["5"] = "C|cff88ccff<|r",
		["6"] = "D|cffffcc55^|r", ["7"] = "D|cffffcc55v|r",
		["TAB"] = "Z", ["SPACE"] = "B", ["ESCAPE"] = "ST",
	},
}

NS.layout = "pve"
NS.GLYPH = NS.LAYOUTS.pve

function NS.setLayout(name)
	if not NS.LAYOUTS[name] then return false end
	NS.layout = name
	NS.GLYPH = NS.LAYOUTS[name]
	return true
end

NS.PREFIX = { s = "L+", S = "L+", c = "R+", C = "R+" }

-- 0.4's reading of a hotkey TEXT ("1", "s1", "S-5", "SHIFT-TAB"). Kept for the
-- keyboard-helper mode, where the keys are keyboard keys and L, R are Shift, Ctrl.
function NS.glyphFor(text)
	if type(text) ~= "string" or text == "" then return nil end
	local up = text:upper()
	if NS.GLYPH[up] then return NS.GLYPH[up] end
	local mod, rest = text:match("^([sScC])%-?(.+)$")
	if mod and rest and NS.GLYPH[rest:upper()] and NS.PREFIX[mod] then
		return NS.PREFIX[mod] .. NS.GLYPH[rest:upper()]
	end
	local rest2 = up:match("^SHIFT%-(.+)$")
	if rest2 and NS.GLYPH[rest2] then return "L+" .. NS.GLYPH[rest2] end
	rest2 = up:match("^CTRL%-(.+)$")
	if rest2 and NS.GLYPH[rest2] then return "R+" .. NS.GLYPH[rest2] end
	return nil
end

-- ---------- keys, modifiers, layers ----------

NS.MODNAMES = {
	SHIFT = "SHIFT", LSHIFT = "SHIFT", RSHIFT = "SHIFT",
	CTRL = "CTRL", LCTRL = "CTRL", RCTRL = "CTRL",
	ALT = "ALT", LALT = "ALT", RALT = "ALT",
	META = "META", LMETA = "META", RMETA = "META",
}
NS.MODORDER = { "SHIFT", "CTRL", "ALT" }
NS.EMULATE = { SHIFT = "GamePadEmulateShift", CTRL = "GamePadEmulateCtrl", ALT = "GamePadEmulateAlt" }

-- "ALT-CTRL-SHIFT-PAD1" -> "PAD1", { ALT = true, CTRL = true, SHIFT = true }.
-- Only known modifier names are split off, so the minus key ("-", "SHIFT--") survives.
function NS.splitKey(key)
	if type(key) ~= "string" or key == "" then return nil end
	local rest, mods = key:upper(), {}
	while true do
		local m, r = rest:match("^(%u+)%-(.+)$")
		if m and NS.MODNAMES[m] then
			mods[NS.MODNAMES[m]] = true
			rest = r
		else
			break
		end
	end
	return rest, mods
end

-- "", "S", "C", "SC", "A", "SA", "CA", "SCA": the layer a chord is on
function NS.modKey(mods)
	return (mods.SHIFT and "S" or "") .. (mods.CTRL and "C" or "") .. (mods.ALT and "A" or "")
end

function NS.isPadKey(base)
	return type(base) == "string" and base:sub(1, 3) == "PAD"
end

-- a keyboard key in the short form the bars use: "SHIFT-1" -> "S1", "CTRL-Q" -> "CQ"
function NS.shortKey(key)
	local base, mods = NS.splitKey(key)
	if not base then return nil end
	base = base:gsub("^MOUSEWHEELUP$", "MwU"):gsub("^MOUSEWHEELDOWN$", "MwD"):gsub("^BUTTON(%d+)$", "M%1")
		:gsub("^NUMPAD(%d)$", "N%1"):gsub("^SPACE$", "Sp")
	return (mods.ALT and "A" or "") .. (mods.CTRL and "C" or "") .. (mods.SHIFT and "S" or "") .. base
end

-- Which N64 button holds each modifier. The stick hand's index finger is on Z and the
-- button hand's on R, with the small ZR next to it (one finger: R or ZR, never both);
-- L sits on the grip nobody holds while steering, so L and the D-pad are kept for things
-- done standing still. Z is Shift because his bars' upper rows are Shift rows.
NS.DEFAULT_MODS = { SHIFT = "Z", CTRL = "R", ALT = "ZR" }
NS.MODWORD = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt" }

function NS.mods()
	local m = NS.kread("mods")
	if type(m) == "table" and (m.SHIFT or m.CTRL or m.ALT) then return m end
	return NS.kindDef().mods
end

-- A layer is live when its button is known on this pad and the client has the setting
-- that makes a pad button hold that modifier. A button that holds no live layer is an
-- ordinary button.
function NS.layerLive(mod)
	local id = NS.mods()[mod]
	if not id or not NS.padrev[id] then return false end
	return not cvarMissing(NS.EMULATE[mod])
end

NS.padPresent = nil   -- true/false once the client has been asked; nil = cannot tell

-- what the label calls a modifier the KEYBOARD holds (0.7.0; Cmd is the Mac's Meta key)
NS.KEYWORD = { SHIFT = "SHIFT", CTRL = "CTRL", ALT = "ALT", META = "CMD" }

-- the keyboard-helper mode of 0.4 (a client with no pad interface, or /n64 labels keys): a helper
-- app sends keyboard keys for the pad, and Shift and Ctrl ARE the pad's L and R there
local function helperMode()
	local want = (N64HUDDB and N64HUDDB.labels) or "auto"
	if want == "keys" then return true end
	if want == "pad" or want == "off" then return false end
	return type(C_GamePad) ~= "table"
end

-- the short text for a modifier on a chord of the pad ("Z+A" on a bar button): the pad button
-- that holds it, else the key's own name
function NS.modLabel(mod)
	if NS.padPresent and next(NS.padmap) then
		local id = NS.mods()[mod]
		if id and NS.PLAIN[id] then return NS.PLAIN[id] end
		return NS.KEYWORD[mod] or mod
	end
	if helperMode() then
		if mod == "SHIFT" then return "L" elseif mod == "CTRL" then return "R" end
	end
	return NS.KEYWORD[mod] or mod
end

-- Is the pad's own button for this modifier down right now? true, false, or nil when that cannot
-- be told. Read from the pad's raw state at the place the learn saw that button (padinfo.raw,
-- "d1:b7": listing and raw button), on every listing of the pad, since a listing's number can
-- change from one session to the next.
function NS.padHolds(mod)
	if not (NS.padPresent and next(NS.padmap)) then return false end
	local id = NS.mods()[mod]
	if not id or not NS.padrev[id] then return false end
	local info = NS.device and N64HUDDB and type(N64HUDDB.padinfo) == "table" and N64HUDDB.padinfo[NS.device.name]
	local raw = type(info) == "table" and type(info.raw) == "table" and info.raw[id]
	if type(raw) ~= "string" then return nil end
	local snap = NS.rawSnapshot()
	if not snap then return nil end
	local any = false
	for n in raw:gmatch("d[^:%s]+:b(%d+)") do
		any = true
		local b = tonumber(n)
		for _, d in pairs(snap) do if d.b[b] then return true end end
	end
	if not any then return nil end
	return false
end

-- 0.7.0: the text for a modifier that is HELD, named for what holds it. Up to 0.6.2 the label
-- said Z, R or ZR for Shift, Ctrl and Alt whenever a pad was connected, also when the keyboard
-- held them, said L and R for the keyboard's Shift and Ctrl with no pad, and knew no Cmd.
--   the pad's button is down (or a pad is in use and its raw state does not tell): the button's name
--   else: the key's name, SHIFT, CTRL, ALT, CMD
function NS.heldLabel(mod)
	if helperMode() and not (NS.padPresent and next(NS.padmap)) then
		if mod == "SHIFT" then return "L" elseif mod == "CTRL" then return "R" end
		return NS.KEYWORD[mod] or mod
	end
	local held = NS.padHolds(mod)
	if held == true or held == nil then
		local id = NS.mods()[mod]
		if id and NS.PLAIN[id] then return NS.PLAIN[id] end
	end
	return NS.KEYWORD[mod] or mod
end

function NS.layerState(shift, ctrl, alt, meta)
	local parts = {}
	if shift then parts[#parts + 1] = NS.heldLabel("SHIFT") end
	if ctrl then parts[#parts + 1] = NS.heldLabel("CTRL") end
	if alt then parts[#parts + 1] = NS.heldLabel("ALT") end
	if meta then parts[#parts + 1] = NS.heldLabel("META") end
	if #parts == 0 then return "BASE" end
	return table.concat(parts, "+")
end

NS.COLOR = {
	BASE  = { 0.75, 0.75, 0.75 },
	["L"] = { 0.35, 0.80, 1.00 },
	["R"] = { 1.00, 0.65, 0.30 },   -- #FFA64D (0.4.3: was 1.00,0.55,0.20, too faint on the TV)
	["L+R"] = { 0.89, 0.55, 1.00 }, -- #E38CFF (0.4.3: was 0.85,0.45,1.00)
	ALT = { 0.36, 0.88, 0.72 },     -- mint, the highlight of the ElvUI profile
	MIX = { 1.00, 1.00, 1.00 },
	ALERT = { 1.00, 1.00, 1.00 },   -- white: red stays reserved for "about to die" (BonhommeHUD palette)
}

-- colour by which modifiers are held, not by what the layer is called
function NS.layerColor(shift, ctrl, alt, meta)
	if meta then return NS.COLOR.MIX end   -- Cmd is no layer of the pad: plain white, alone or with others
	if alt then return (shift or ctrl) and NS.COLOR.MIX or NS.COLOR.ALT end
	if shift and ctrl then return NS.COLOR["L+R"] end
	if shift then return NS.COLOR["L"] end
	if ctrl then return NS.COLOR["R"] end
	return NS.COLOR.BASE
end

-- the label of a real key chord: a pad button this pad's table knows, or (keyboard-helper
-- mode) a key of the layout. Returns the text and "pad" or "key".
function NS.glyphForKey(key)
	local base, mods = NS.splitKey(key)
	if not base or mods.META then return nil end
	local g, family
	local id = NS.padmap[base]
	if id then
		g, family = NS.GLYPHOF[id], "pad"
	elseif NS.GLYPH[base] then
		g, family = NS.GLYPH[base], "key"
	end
	if not g then return nil end
	local pre = ""
	for _, m in ipairs(NS.MODORDER) do
		if mods[m] then pre = pre .. NS.modLabel(m) .. "+" end
	end
	return pre .. g, family
end

-- an N64 chord as written by a person ("A", "Z+A", "R+CD", "Z+R+START") -> the client
-- key that sends it ("PAD1", "SHIFT-PAD1", "CTRL-SHIFT-PADSTART"...), or nil and why
function NS.chordKey(chord)
	if type(chord) ~= "string" or chord == "" then return nil, "empty" end
	local parts = {}
	for p in chord:upper():gmatch("[^+]+") do parts[#parts + 1] = p end
	local button = table.remove(parts)
	if not button or not NS.kindHas(button) then return nil, "no such button" end
	local modOf = {}
	for mod, id in pairs(NS.mods()) do modOf[id] = mod end
	local held = {}
	for _, p in ipairs(parts) do
		if not modOf[p] then return nil, p .. " holds no layer" end
		if p == button then return nil, "a layer button cannot hold itself" end
		held[modOf[p]] = true
	end
	local key = NS.padrev[button]
	if not key then return nil, "button not known on this pad" end
	-- a button that holds a layer is a modifier while it is down: it fires nothing itself
	if modOf[button] and NS.layerLive(modOf[button]) then return nil, button .. " holds a layer" end
	-- a layer nobody can hold is no layer: its button has to be known on this pad too,
	-- and the client has to be able to make a pad button hold that modifier
	for _, p in ipairs(parts) do
		if not NS.padrev[p] then return nil, "layer button " .. p .. " not known on this pad" end
		if cvarMissing(NS.EMULATE[modOf[p]]) then
			return nil, "this client cannot make a pad button hold " .. NS.MODWORD[modOf[p]]
		end
	end
	-- the client writes modifiers in this order
	return (held.ALT and "ALT-" or "") .. (held.CTRL and "CTRL-" or "") .. (held.SHIFT and "SHIFT-" or "") .. key
end

-- ---------- which pad ----------

-- every pad the client lists: { id, name, buttons, axes, style }. Second return: can the client tell at all.
function NS.padDevices()
	local out = {}
	local ids = gp("GetAllDeviceIDs")
	if type(ids) ~= "table" then return out, false end
	for _, id in ipairs(ids) do
		local raw, map = gp("GetDeviceRawState", id), gp("GetDeviceMappedState", id)
		-- An entry with no raw state is no controller. Seen 14 Dec 2026: ids 1 and 2 were the
		-- pad's two listings and id 5 had a mapped state and no raw one (the combined reading).
		if type(raw) == "table" then
			map = type(map) == "table" and map or {}
			out[#out + 1] = {
				id = id, name = raw.name or map.name or "?",
				vendor = raw.vendorID, product = raw.productID,
				buttons = raw.rawButtonCount, axes = raw.rawAxisCount, style = map.labelStyle,
			}
		end
	end
	return out, true
end

local function knownMap(name)
	return (name and N64HUDDB and N64HUDDB.padmaps and N64HUDDB.padmaps[name]) or (name and NS.DEVICE_MAPS[name]) or nil
end

-- Which listing to keep. One pad is listed twice on LP's Mac (14 Dec 2026: 1 "Nintendo
-- N64 Controller", label style Reverse, and 2 "N64 Controller", label style Generic, 21
-- raw buttons each), and with GamePadSingleActiveID at 0 the game reads both. Order: the
-- name chosen before (/n64 pad use, or the listing the last learn settled on), then by
-- points: a listing whose buttons are known (4), a name of NS.PREFER_DEVICE (2), one the
-- client gives a label style at all (1), the lowest id.
function NS.pickDevice(list, wantName)
	if type(list) ~= "table" or #list == 0 then return nil end
	if wantName then
		local wantId = N64HUDDB and N64HUDDB.deviceId
		for _, d in ipairs(list) do if d.name == wantName and d.id == wantId then return d end end
		for _, d in ipairs(list) do if d.name == wantName then return d end end
	end
	local prefer = {}
	for _, name in ipairs(NS.PREFER_DEVICE) do prefer[name] = true end
	local function score(d)
		return (knownMap(d.name) and 4 or 0) + (prefer[d.name] and 2 or 0) + (d.style ~= nil and 1 or 0)
	end
	local best
	for _, d in ipairs(list) do
		if not best or score(d) > score(best) or (score(d) == score(best) and d.id < best.id) then best = d end
	end
	return best
end

-- load the button names of a listing: learnt in game first, else the built-in table
function NS.loadDeviceMap(dev)
	if dev then NS.kind = (NS.kindOf(dev)) end
	local name = dev and dev.name
	local learnt = name and N64HUDDB and N64HUDDB.padmaps and N64HUDDB.padmaps[name]
	local map = learnt or (name and NS.DEVICE_MAPS[name])
	NS.setPadmap(map)
	NS.mapSource = (learnt and "learnt") or (map and "built in") or nil
	NS.dpadAssumed = NS.fillDpad(dev, map)
	return map ~= nil
end

-- 0.7.0, "class" layout, a pad with no stick (the Super Nintendo pad): its D-pad is how the
-- character moves, so it must not hang on four presses of a learn having gone well. On 14 Dec 2026
-- a press that slid onto a diagonal left D-pad right kept as PADDLEFT and D-pad left with nothing.
-- So, on a pad whose table exists:
--   a direction kept under another direction's name is taken out (as /n64 setup does), and
--   a direction with no name takes the name the client gives that direction, which has been the
--   same on every listing read so far (NS.DPAD_NAME), unless another button of the table has it.
-- Returns the directions filled in that way, or nil.
function NS.fillDpad(dev, map)
	if not dev or type(map) ~= "table" or NS.scheme() ~= "class" or NS.kindDef().stick ~= false then return nil end
	-- in this session's table only: his saved table is left as the learn wrote it (/n64 setup is
	-- what rewrites it), so /n64 scheme bars still reads it as 0.6.2 did
	local info = N64HUDDB and type(N64HUDDB.padinfo) == "table" and N64HUDDB.padinfo[dev.name]
	local meant = type(info) == "table" and type(info.wrongdir) == "table" and info.wrongdir or {}
	local wrong = {}
	for key, id in pairs(NS.padmap) do
		local want = NS.DPAD_NAME[id]
		if want and NS.DPAD_OF[key] and key ~= want and meant[id] ~= key then wrong[#wrong + 1] = key end
	end
	for _, key in ipairs(wrong) do
		local id = NS.padmap[key]
		NS.padmap[key] = nil
		if NS.padrev[id] == key then NS.padrev[id] = nil end
	end
	local filled
	for _, id in ipairs({ "DU", "DR", "DD", "DL" }) do
		local std = NS.DPAD_NAME[id]
		if NS.kindHas(id) and not NS.padrev[id] and not NS.padmap[std] then
			NS.padmap[std], NS.padrev[id] = id, std
			filled = filled or {}
			filled[#filled + 1] = id
		end
	end
	return filled
end

-- ---------- the pad's settings: on when a pad is there, back when it leaves ----------

local function enumValue(group, field)
	if type(Enum) == "table" and type(Enum[group]) == "table" and Enum[group][field] ~= nil then
		return Enum[group][field]
	end
	return nil
end

-- With the pad on your own bars the game's Gamepad interface is off, so the camera and
-- interact helpers that interface switches on (Blizzard_Gamepad/Core.lua,
-- SetupCVarsForInputMode, and the Gamepad options page) are set here instead. One stick
-- means no second stick for the camera: the camera has to follow.
NS.DEFAULT_CVARS = {
	GamepadCameraFollowOnStick = "1",
	CameraFollowYawSpeed = "1.0", CameraFollowPitchSpeed = "0.5",
	CameraFollowPitchStrength = "1.0", CameraFollowPitchDeadZone = "0.0",
	SoftTargetInteract = "3",   -- L interacts with what you face (Enum.SoftTargetEnableFlags.Any)
}

-- name, value pairs, in a fixed order. A setting this client does not have is skipped
-- when it is applied (and named by /n64 pad), never invented.
function NS.padSettings(dev)
	local list = {}
	local function add(n, v) if v ~= nil then list[#list + 1] = { n, tostring(v) } end end
	local db = DB()
	local own = (db.ui or "own") ~= "game"
	if not own then add("InputDeviceInterfaceStyle", enumValue("InputDeviceInterfaceType", "Gamepad")) end
	add("GamePadEnable", 1)
	-- /n64 pad use all: the game reads every listing (0). A pad whose listings each see only part
	-- of it needs that (14 Dec 2026: the Super Nintendo pad's triggers came only on one listing,
	-- the D-pad's up only on the other).
	-- 0.6.2: never with two different pads connected, since both pads' buttons carry the same
	-- names (PAD1 ...) and each would fire the other's bindings: the pad in use only, then.
	if dev then add("GamePadSingleActiveID", (db.allListings and not NS.otherPad(dev)) and 0 or dev.id) end
	local mods = NS.mods()
	for _, m in ipairs(NS.MODORDER) do
		local id = mods[m]
		-- a modifier nobody holds is cleared, so no other button doubles as one
		add(NS.EMULATE[m], (id and NS.padrev[id]) or "none")
	end
	local extra, seen = {}, {}
	local builtin = NS.kindDef().cvars
	if own then for n in pairs(builtin) do extra[#extra + 1] = n; seen[n] = true end end
	for n in pairs(db.cvars or {}) do if not seen[n] then extra[#extra + 1] = n end end
	table.sort(extra)
	for _, n in ipairs(extra) do
		local v = db.cvars and db.cvars[n]
		if v == nil then v = builtin[n] end
		-- "=NAME": the value NAME has now (left out when the client has no such setting)
		if type(v) == "string" and v:sub(1, 1) == "=" then v = getcvar(v:sub(2)) end
		if v ~= false then add(n, v) end   -- false: /n64 unset of a built-in one
	end
	return list
end

-- Settings that are simply wanted, pad or no pad, and are not put back when the pad
-- leaves: the game's "Enable Action Targeting", on, and with
-- the pad on your own bars, the game's Gamepad interface off.
function NS.keptSettings()
	local list = {}
	local any = enumValue("SoftTargetEnableFlags", "Any")
	if any ~= nil then list[#list + 1] = { "softTargetEnemy", tostring(any) } end
	if (DB().ui or "own") ~= "game" then
		local mkb = enumValue("InputDeviceInterfaceType", "Mkb")
		if mkb ~= nil then list[#list + 1] = { "InputDeviceInterfaceStyle", tostring(mkb) } end
	end
	return list
end

-- ---------- the pad's bindings ----------

-- chord, then the keyboard key it copies (the pad button does whatever that key does
-- when the list is applied) or cmd = a binding name. keys = { ... } in place of the key:
-- the first of those keys that does something is the one copied (a key whose name the
-- client may spell in more than one way). alt = the chord, or the chords in order, an entry
-- moves to when its own cannot be pressed on this pad; an entry that had that chord is left out.
--
-- The layout is his bars, row for row. Read from his own screenshots of 13 Dec 2026
-- (Enthalpic and Entropic, the same keys on both): 36 buttons in three blocks of six
-- columns and two rows,
--   left    1 2 3 4 5 6        under  Shift-1 to Shift-6
--   middle  Q E R T Y H        under  G F S X Z C
--   right   7 8 9 0 - =        under  Shift-Y Shift-G Shift-T Shift-R Shift-E Shift-F
-- (each upper key written over the lower key it stands above on screen: the right block's
-- lower row runs = to 7 from left to right and its upper row Shift-F to Shift-Y)
-- The keyboard's layout stays as it is, and the pad's scheme follows from those bars. Six rows of six, and the pad has
-- six buttons under the right thumb (nearest first: A, B, C down, C left, C up, C right)
-- and two index fingers. So one layer per row:
--   the right index picks the block: nothing held = left, R = middle, ZR = right
--   the left index picks the row:    Z held = the button right above, in every block
-- Z is Shift itself, so Z + A is Shift-1 exactly as on the keyboard. Nothing on the
-- keyboard is rebound: every key keeps what it does and the pad copies it.
-- If ZR is no button of its own, or the client cannot make it hold Alt, the right block
-- stays on the keyboard and the other four rows are unchanged.
NS.DEFAULT_BINDS = {
	{ "A", "1" }, { "B", "2" }, { "CD", "3" }, { "CL", "4" }, { "CU", "5" }, { "CR", "6" },
	{ "Z+A", "SHIFT-1" }, { "Z+B", "SHIFT-2" }, { "Z+CD", "SHIFT-3" }, { "Z+CL", "SHIFT-4" }, { "Z+CU", "SHIFT-5" }, { "Z+CR", "SHIFT-6" },
	{ "R+A", "Q" }, { "R+B", "E" }, { "R+CD", "R" }, { "R+CL", "T" }, { "R+CU", "Y" }, { "R+CR", "H" },
	{ "Z+R+A", "G" }, { "Z+R+B", "F" }, { "Z+R+CD", "S" }, { "Z+R+CL", "X" }, { "Z+R+CU", "Z" }, { "Z+R+CR", "C" },
	{ "ZR+A", "7" }, { "ZR+B", "8" }, { "ZR+CD", "9" }, { "ZR+CL", "0" }, { "ZR+CU", "-" }, { "ZR+CR", "=" },
	{ "Z+ZR+A", "SHIFT-Y" }, { "Z+ZR+B", "SHIFT-G" }, { "Z+ZR+CD", "SHIFT-T" }, { "Z+ZR+CL", "SHIFT-R" }, { "Z+ZR+CU", "SHIFT-E" }, { "Z+ZR+CR", "SHIFT-F" },
	{ "START", cmd = "TARGETNEARESTENEMYPLAYER" }, { "Z+START", cmd = "TARGETNEARESTENEMY" },
	{ "R+START", cmd = "TARGETNEARESTFRIEND" }, { "Z+R+START", cmd = "TARGETSELF" },
	-- Jump: with ZR held; on ZR itself where ZR holds no layer; on Z + R + Start where there is no ZR
	{ "ZR+START", cmd = "JUMP", alt = { "ZR", "Z+R+START" } },
	{ "L", cmd = "INTERACTTARGET" },
	-- the D-pad, for standing still (the stick hand has to let go): the four keys of his
	-- list that are on none of the three blocks, then with Z the errands
	{ "DU", "V" }, { "DR", "B" }, { "DD", "`" }, { "DL", keys = { "\195\185", "\195\153" } },   -- u-grave, small then capital
	{ "Z+DU", cmd = "TOGGLEAUTORUN" }, { "Z+DR", cmd = "TOGGLECHARACTER0" },
	{ "Z+DD", cmd = "TOGGLEWORLDMAP" }, { "Z+DL", cmd = "OPENALLBAGS" },
}

-- The built-in list is written with the built-in layer buttons. With other layer buttons
-- (/n64 mods) each one trades places with the button it replaces, in every chord, so the
-- rows follow the new buttons and the old layer button takes over what the new one did.
function NS.builtinBinds()
	local K = NS.kindDef()
	local m = NS.mods()
	if m == K.mods then return K.binds end
	local swap = {}
	for _, role in ipairs(NS.MODORDER) do
		local d, a = K.mods[role], m[role]
		if d and a and d ~= a and not swap[d] and not swap[a] then swap[d], swap[a] = a, d end
	end
	if not next(swap) then return K.binds end
	local function tr(chord)
		local parts = {}
		for part in chord:gmatch("[^+]+") do parts[#parts + 1] = swap[part] or part end
		return table.concat(parts, "+")
	end
	local out = {}
	for _, e in ipairs(K.binds) do
		local alt = e.alt
		if type(alt) == "table" then
			local t = {}
			for i, c in ipairs(alt) do t[i] = tr(c) end
			alt = t
		elseif alt then
			alt = tr(alt)
		end
		out[#out + 1] = { tr(e[1]), e[2], cmd = e.cmd, keys = e.keys, alt = alt, slot = e.slot }   -- slot: a spell button stays one (0.7.0)
	end
	return out
end

function NS.binds()
	local b = NS.kread("binds")
	if type(b) == "table" and #b > 0 then return b end
	return NS.builtinBinds()
end

-- The Super Nintendo pad: ZL and ZR turn the camera, L and R do what they do on the N64 pad,
-- Select switches between walking and running, and the D-pad is the stick. So:
--   the D-pad moves: up forward, down back, left and right sidestep (the N64 stick's job);
--   ZL and ZR turn left and right. The keyboard has no key that swings the camera alone: a
--   turn key turns the character and the camera with it, as A and D do on a keyboard;
--   R holds Ctrl, as on the N64 pad, and L interacts, as on the N64 pad;
--   Select toggles walk and run (with R, auto-run, the other reading of "toggle or run").
-- A, B, X and Y were not in his list. They sit where the N64 pad's thumb buttons sit: B where
-- the N64 A is (the thumb's home), Y up and left of it where the N64 B is, then A and X. So
-- B Y A X copy 1 2 3 4, and with R held Q E R T: the first four keys of the N64 pad's plain
-- and R rows. With no stick there is no Z, no ZR layer and no D-pad left for keys, so 5, 6,
-- Y, H, the Shift rows and the right block stay on the keyboard.
-- Each move and turn is bound again under R, so holding R never stops the walk.
NS.SNES_MODS = { CTRL = "R" }
NS.SNES_CVARS = {
	SoftTargetInteract = "3",   -- L interacts with what you face, as on the N64 pad
}
NS.SNES_BINDS = {
	{ "B", "1" }, { "Y", "2" }, { "A", "3" }, { "X", "4" },
	{ "R+B", "Q" }, { "R+Y", "E" }, { "R+A", "R" }, { "R+X", "T" },
	{ "DU", cmd = "MOVEFORWARD" }, { "DD", cmd = "MOVEBACKWARD" }, { "DL", cmd = "STRAFELEFT" }, { "DR", cmd = "STRAFERIGHT" },
	{ "ZL", cmd = "TURNLEFT" }, { "ZR", cmd = "TURNRIGHT" },
	{ "R+DU", cmd = "MOVEFORWARD" }, { "R+DD", cmd = "MOVEBACKWARD" }, { "R+DL", cmd = "STRAFELEFT" }, { "R+DR", cmd = "STRAFERIGHT" },
	{ "R+ZL", cmd = "TURNLEFT" }, { "R+ZR", cmd = "TURNRIGHT" },
	{ "SELECT", cmd = "TOGGLERUN" }, { "R+SELECT", cmd = "TOGGLEAUTORUN" },
	{ "START", cmd = "TARGETNEARESTENEMYPLAYER" }, { "R+START", cmd = "JUMP" },
	{ "L", cmd = "INTERACTTARGET" }, { "R+L", cmd = "TARGETNEARESTFRIEND" },
}

-- ---------- 0.7.0: the layout by class ----------

-- The N64 pad. The right thumb rests on A and B; C down and C left are the nearest C buttons,
-- C up and C right the farthest. One finger holds R or ZR, never both.
--   A jumps.
--   B, C down, C left, C up, C right: this character's attacks 1 to 5 (NS.CLASS_SPELLS), in the
--     order a mob is killed, so the three nearest buttons alone kill one.
--   R held: support spells 1 to 6, heals first, on A, B, C down, C left, C up, C right.
--   ZR held: keys 1 to 6 of the bars, whatever he keeps there.
--   Z centers the camera and holds no layer. With one stick the camera only follows, and Z puts it
--     behind the character at once: the binding he made himself in the game's options. A button
--     that holds a layer cannot keep a binding of its own (applyBinds clears it), which is why Z
--     gives up its Shift row here.
--   Start: the nearest enemy; with R the nearest enemy player; with ZR, attack (the melee swing).
--   L and the D-pad as in 0.6.2 (they need the stick hand); the errands moved from Z to R.
-- Each spell button also names the key it copies when this character has no spell for it.
NS.CLASS_MODS = { CTRL = "R", ALT = "ZR" }
NS.CLASS_BINDS = {
	{ "A", cmd = "JUMP" },
	{ "B", "1", slot = 1 }, { "CD", "2", slot = 2 }, { "CL", "3", slot = 3 }, { "CU", "4", slot = 4 }, { "CR", "5", slot = 5 },
	{ "R+A", "Q", slot = 6 }, { "R+B", "E", slot = 7 }, { "R+CD", "R", slot = 8 }, { "R+CL", "T", slot = 9 }, { "R+CU", "Y", slot = 10 }, { "R+CR", "H", slot = 11 },
	{ "ZR+A", "1" }, { "ZR+B", "2" }, { "ZR+CD", "3" }, { "ZR+CL", "4" }, { "ZR+CU", "5" }, { "ZR+CR", "6" },
	{ "Z", cmd = "CENTERCAMERA" },
	{ "START", cmd = "TARGETNEARESTENEMY" }, { "R+START", cmd = "TARGETNEARESTENEMYPLAYER" }, { "ZR+START", cmd = "STARTATTACK" },
	{ "L", cmd = "INTERACTTARGET" },
	{ "DU", "V" }, { "DR", "B" }, { "DD", "`" }, { "DL", keys = { "\195\185", "\195\153" } },   -- u-grave, small then capital
	{ "R+DU", cmd = "TOGGLEAUTORUN" }, { "R+DR", cmd = "TOGGLECHARACTER0" },
	{ "R+DD", cmd = "TOGGLEWORLDMAP" }, { "R+DL", cmd = "OPENALLBAGS" },
}

-- One stick. The game sets the stick apart in and out of a fight: out of one it turns you toward
-- where you push, in one it sidesteps (its Gamepad options page, "movement face angle": 0 out of
-- combat, 105 in combat, as read in Blizzard_SettingsDefinitions_Shared/Gamepad.lua and described
-- in public controller guides). A sidestep needs a second stick to turn with, and this pad has
-- none, so while the pad is connected the in-combat angle takes whatever the out-of-combat one is:
-- the stick steers in a fight exactly as it does outside one. /n64 unset
-- GamePadFaceMovementMaxAngleCombat gives the game's own value back.
NS.CLASS_CVARS = { GamePadFaceMovementMaxAngleCombat = "=GamePadFaceMovementMaxAngle" }
for name, value in pairs(NS.DEFAULT_CVARS) do NS.CLASS_CVARS[name] = value end

-- The Super Nintendo pad: four thumb buttons, R the only layer. A jumps; B (the thumb's home), Y
-- and X are attacks 1 to 3, which is the whole of killing a mob on each class below; with R held,
-- B and Y are attacks 4 and 5, X and A support 1 and 2 (the heals).
-- The D-pad moves the character and carries nothing else: up forward, down back, left and right TURN. Up to
-- 0.6.2 left and right sidestepped and only ZL and ZR turned, and on his pad ZR arrived as A's
-- signal (14 Dec), which left no way to turn right. With the turn on the D-pad the D-pad alone goes
-- anywhere; ZL and ZR take the sidestep, so a shoulder button the game does not read costs a
-- sidestep and never the steering. Every move is bound again under R: holding R never changes the walk.
-- Select and Start have work too: Select runs by itself until
-- pressed again (the long roads, with no stick to hold) and with R opens the map; Start takes the
-- nearest enemy, with R the nearest enemy player. L interacts, and with R starts the attack on the
-- target (a paladin's swing does not start from Judgement; the game's own "Start Attack" never
-- switches it off again, as "Attack Target" pressed twice would).
NS.SNES_CLASS_BINDS = {
	{ "A", cmd = "JUMP" },
	{ "B", "1", slot = 1 }, { "Y", "2", slot = 2 }, { "X", "3", slot = 3 },
	{ "R+B", "Q", slot = 4 }, { "R+Y", "E", slot = 5 }, { "R+X", "R", slot = 6 }, { "R+A", "T", slot = 7 },
	{ "DU", cmd = "MOVEFORWARD" }, { "DD", cmd = "MOVEBACKWARD" }, { "DL", cmd = "TURNLEFT" }, { "DR", cmd = "TURNRIGHT" },
	{ "ZL", cmd = "STRAFELEFT" }, { "ZR", cmd = "STRAFERIGHT" },
	{ "R+DU", cmd = "MOVEFORWARD" }, { "R+DD", cmd = "MOVEBACKWARD" }, { "R+DL", cmd = "TURNLEFT" }, { "R+DR", cmd = "TURNRIGHT" },
	{ "R+ZL", cmd = "STRAFELEFT" }, { "R+ZR", cmd = "STRAFERIGHT" },
	{ "SELECT", cmd = "TOGGLEAUTORUN" }, { "R+SELECT", cmd = "TOGGLEWORLDMAP" },
	{ "START", cmd = "TARGETNEARESTENEMY" }, { "R+START", cmd = "TARGETNEARESTENEMYPLAYER" },
	{ "L", cmd = "INTERACTTARGET" }, { "R+L", cmd = "STARTATTACK" },
}

-- What each spell button casts, per class: slots 1 to 5 the attacks, 6 to 11 the support spells.
-- A slot is a list: the first name in the character's spellbook is the one bound, so a button
-- follows the character as it trains (Smite gives way to Mind Flay). A spell goes on one button
-- only. "macro:Name" is a macro of that name when the character has one.
-- PRIEST (Shadow, levelling) and PALADIN (Retribution, levelling) follow the Icy Veins Forever
-- guides as read on 16 Dec 2026: shield, Mind Blast, Shadow Word: Pain, then the wand; a seal,
-- Judgement and Holy Strike on cooldown, Consecration when mana allows. "Bless" is BonhommeHUD's
-- one-press blessing macro. SHAMAN (Enhancement) is the same reasoning from the era's spell
-- names, which no Forever source was read for: a name the game lacks is simply never bound.
NS.CLASS_SPELLS = {
	PRIEST = {
		-- 0.8.0: in the order of presses in one kill, so the three pressed most are the three plain
		-- buttons of the Super Nintendo pad: the filler (Smite, Mind Flay once trained), Mind Blast on
		-- its cooldown, Shadow Word: Pain once; then the wand and the shield, one press a kill each.
		{ "Mind Flay", "Smite" }, { "Mind Blast" }, { "Shadow Word: Pain" }, { "Shoot" }, { "Power Word: Shield" },
		{ "Flash Heal", "Heal", "Lesser Heal" }, { "Renew" }, { "Psychic Scream" }, { "Devouring Plague" },
		{ "Inner Fire" }, { "Power Word: Fortitude" },
	},
	PALADIN = {
		{ "Judgement" }, { "Holy Strike", "Crusader Strike" }, { "Seal of Command", "Seal of Righteousness" },
		{ "Hammer of Justice" }, { "Consecration", "Exorcism" },
		{ "Holy Light" }, { "Flash of Light" }, { "Divine Shield", "Divine Protection" }, { "Lay on Hands" },
		{ "Seal of the Crusader" }, { "macro:Bless", "Blessing of Kings", "Blessing of Might" },
	},
	SHAMAN = {
		{ "Earth Shock" }, { "Stormstrike", "Lightning Bolt" }, { "Flame Shock" }, { "Lightning Shield" }, { "Searing Totem", "Lightning Bolt" },
		{ "Lesser Healing Wave", "Healing Wave" }, { "Windfury Weapon", "Flametongue Weapon", "Rockbiter Weapon" },
		{ "Earthbind Totem" }, { "Stoneskin Totem" }, { "Purge" }, { "Ghost Wolf" },
	},
}

local function call(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end
-- this client can hand an addon "secret" values, which may be kept but never compared: asked first
local function secret(v)
	if type(issecretvalue) ~= "function" then return false end
	local ok, s = pcall(issecretvalue, v)
	return not ok or s == true
end
local function str(v) if v == nil or secret(v) then return nil end; return type(v) == "string" and v ~= "" and v or nil end
local function num(v) if v == nil or secret(v) then return nil end; return type(v) == "number" and v or nil end

-- "PRIEST", "PALADIN"...: the class token, or nil when the game does not say
function NS.playerClass()
	local _, token = call(UnitClass, "player")
	token = str(token)
	return token and token:upper() or nil
end

-- every spell name in the spellbook, or nil when the client has no such list (read as
-- BonhommeHUD's blessings read it: C_SpellBook, skill line by skill line, future spells left out)
function NS.spellBook()
	local B = type(C_SpellBook) == "table" and C_SpellBook or nil
	if not (B and type(B.GetNumSpellBookSkillLines) == "function" and type(B.GetSpellBookSkillLineInfo) == "function"
		and type(B.GetSpellBookItemName) == "function") then return nil end
	local E = type(Enum) == "table" and Enum or {}
	local bank = type(E.SpellBookSpellBank) == "table" and E.SpellBookSpellBank.Player or 0
	local future = type(E.SpellBookItemType) == "table" and E.SpellBookItemType.FutureSpell or 2
	local names, any = {}, false
	for line = 1, math.min(num((call(B.GetNumSpellBookSkillLines))) or 0, 40) do
		local info = call(B.GetSpellBookSkillLineInfo, line)
		if type(info) == "table" and not secret(info) then
			local first, count, guild = num(info.itemIndexOffset), num(info.numSpellBookItems), info.isGuild
			if first and count and not (not secret(guild) and guild == true) then
				for slot = first + 1, first + math.min(count, 400) do
					local kind = num((call(B.GetSpellBookItemType, slot, bank)))
					if kind ~= future then
						local name = str((call(B.GetSpellBookItemName, slot, bank)))
						if name then names[name] = true; any = true end
					end
				end
			end
		end
	end
	return any and names or nil
end

-- is this spell trained? true, false, or nil when the client cannot say
local function trained(name)
	local get = type(C_Spell) == "table" and C_Spell.GetSpellInfo
	if type(get) ~= "function" then
		-- a client from before C_Spell: a name resolves only for a spell the character has
		if type(GetSpellInfo) == "function" then return str((call(GetSpellInfo, name))) ~= nil end
		return nil
	end
	local info = call(get, name)
	if type(info) ~= "table" or secret(info) then return false end
	local id = num(info.spellID)
	local isKnown = type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown
	if not id or type(isKnown) ~= "function" then return nil end
	local answer = call(isKnown, id)
	if answer == nil or secret(answer) then return nil end
	return answer == true or answer == 1
end

-- A spell is bound only when the game says the character has it: in the spellbook list, else
-- known by its id. When the game can say neither, it is not bound (the key copy stands in).
function NS.spellKnown(name, book)
	if book and book[name] then return true end
	return trained(name) == true
end

function NS.macroExists(name)
	local i = num((call(GetMacroIndexByName, name)))
	return i ~= nil and i > 0
end

-- ---------- 0.8.0: picks, a button's spell, item or macro chosen for ONE character ----------
-- /n64 bind is one list for every character on a pad and takes keys and commands only. A pick is
-- kept per character, per pad and per layout: { t = "spell" | "item" | "macro", n = name }, under
-- the chord as a person writes it ("B", "R+CD"). NS.resolveBinds lays it over the list, so the
-- rewrite at every connect puts it on again, and the button does what the list says whenever the
-- spell is not in the spellbook or the macro is gone.
function NS.pickScope() return tostring(NS.kind or "n64") .. "/" .. NS.scheme() end
function NS.picks(create)
	local who = NS.charKey()
	if not who then return nil end
	local db = create and DB() or N64HUDDB
	if type(db) ~= "table" then return nil end
	if type(db.picks) ~= "table" then if not create then return nil end; db.picks = {} end
	local mine = db.picks[who]
	if type(mine) ~= "table" then if not create then return nil end; mine = {}; db.picks[who] = mine end
	local scope = NS.pickScope()
	local t = mine[scope]
	if type(t) ~= "table" then if not create then return nil end; t = {}; mine[scope] = t end
	return t
end

-- the command a pick binds right now, or nil and why it cannot
function NS.pickCommand(p, book)
	if type(p) ~= "table" or type(p.n) ~= "string" or p.n == "" then return nil, "nothing kept" end
	if p.t == "spell" then
		if NS.spellKnown(p.n, book) then return "SPELL " .. p.n end
		return nil, p.n .. " is not in this character's spellbook now"
	elseif p.t == "macro" then
		if NS.macroExists(p.n) then return "MACRO " .. p.n end
		return nil, "there is no macro named " .. p.n .. " now"
	elseif p.t == "item" then
		return "ITEM " .. p.n
	end
	return nil, "nothing kept"
end

-- the spellbook's own spelling of a spell name typed in any case, or nil when the character lacks it
local function bookName(name, book)
	if type(name) ~= "string" then return nil end
	if book then
		if book[name] then return name end
		local low = name:lower()
		for n in pairs(book) do if n:lower() == low then return n end end
	end
	if trained(name) == true then return name end
	return nil
end

local function tidyChord(chord) return (tostring(chord or ""):upper():gsub("%s+", "")) end

-- Keep a pick. Chord as a person writes it; kind "spell", "item" or "macro". Returns true and the
-- name kept, or false and why. A spell has to be in this character's spellbook and a macro has to
-- exist: a name the game cannot use is refused here, not left dead on a button.
function NS.pickSet(chord, kind, name)
	chord = tidyChord(chord)
	local key, why = NS.chordKey(chord)
	if not key and why ~= "button not known on this pad" then return false, "cannot read \"" .. chord .. "\" (" .. tostring(why) .. ")" end
	if type(name) ~= "string" or name == "" then return false, "no name given" end
	if kind == "spell" then
		local real = bookName(name, NS.spellBook())
		if not real then return false, name .. " is not in this character's spellbook" end
		name = real
	elseif kind == "macro" then
		if not NS.macroExists(name) then return false, "there is no macro named " .. name end
	elseif kind ~= "item" then
		return false, "say spell, item or macro"
	end
	local t = NS.picks(true)
	if not t then return false, "the game does not give this character's name yet" end
	-- one pick per button: another way of writing the same chord gives way
	if key then for c in pairs(t) do if c ~= chord and NS.chordKey(c) == key then t[c] = nil end end end
	t[chord] = { t = kind, n = name }
	return true, name
end

function NS.pickClear(chord)
	local t = NS.picks()
	if not t then return false end
	chord = tidyChord(chord)
	local key = NS.chordKey(chord)
	local any = false
	for c in pairs(t) do
		if c == chord or (key and NS.chordKey(c) == key) then t[c] = nil; any = true end
	end
	return any
end

function NS.pickReset()
	local t = NS.picks()
	if not t then return 0 end
	local n = 0
	for c in pairs(t) do t[c] = nil; n = n + 1 end
	return n
end

-- "B=Smite; R+B=item:Healing Potion; X=macro:Bless; Y=" -> { { chord, kind, name } ... } (an empty
-- name takes the pick off) and the parts that could not be read
function NS.pickParse(line)
	local out, bad = {}, {}
	for part in tostring(line or ""):gmatch("[^;]+") do
		if part:match("%S") then
			local chord, name = part:match("^%s*([^=]-)%s*=%s*(.-)%s*$")
			if not chord or chord == "" then
				bad[#bad + 1] = (part:gsub("^%s+", ""):gsub("%s+$", ""))
			else
				local kind = "spell"
				local k, rest = name:match("^(%a+):%s*(.+)$")
				k = k and k:lower()
				if k == "item" or k == "macro" or k == "spell" then kind, name = k, rest end
				out[#out + 1] = { chord, kind, name }
			end
		end
	end
	return out, bad
end

-- This character's spell buttons: { class =, slots = { [n] = "SPELL name" | "MACRO name" },
-- names = { [n] = name }, book = was the spellbook readable }
function NS.classPlan()
	local class = NS.playerClass()
	local plan = { class = class, slots = {}, names = {} }
	local lists = class and NS.CLASS_SPELLS[class]
	if not lists then return plan end
	local book = NS.spellBook()
	plan.book = book ~= nil
	local used = {}
	for i, candidates in ipairs(lists) do
		for _, name in ipairs(candidates) do
			if not used[name] then
				local macro = name:match("^macro:(.+)$")
				local have
				if macro then have = NS.macroExists(macro) else have = NS.spellKnown(name, book) end
				if have then
					used[name] = true
					plan.slots[i] = (macro and "MACRO " or "SPELL ") .. (macro or name)
					plan.names[i] = macro or name
					break
				end
			end
		end
	end
	return plan
end

-- the plan as one text, to tell whether training a spell changed it
function NS.planSig(plan)
	local parts
	if NS.scheme() == "class" then
		plan = plan or NS.classPlan()
		parts = { plan.class or "?" }
		for i = 1, #(NS.CLASS_SPELLS[plan.class or ""] or {}) do parts[#parts + 1] = plan.slots[i] or "-" end
	else
		parts = { "bars" }      -- no spell button under this layout: only the picks can change with the spellbook
	end
	-- 0.8.0: and this character's picks, so a picked spell that leaves or returns is seen as well
	local picks = NS.picks()
	if picks and next(picks) then
		local book, chords = NS.spellBook(), {}
		for c in pairs(picks) do chords[#chords + 1] = c end
		table.sort(chords)
		for _, c in ipairs(chords) do parts[#parts + 1] = c .. "=" .. (NS.pickCommand(picks[c], book) or "-") end
	end
	return table.concat(parts, "|")
end

-- ---------- 0.7.0: the held-modifier label in the HUD's look ----------

-- Which button is held, shown as a part of the HUD. Up to 0.6.2 the label was the game's own large font at 22, in a colour
-- of its own per layer (blue, orange, violet, mint), and sat dimmed as "BASE" with nothing held.
-- Now it follows the rest of the HUD:
--   the font is ElvUI's (the one his frames and bars are set in), outlined, at 16;
--   the colour is BonhommeHUD's highlight, his class colour, lifted toward white where it would
--     read under 4.5:1 on the HUD's ink (the shaman's blue), and magnesium while the class cannot
--     be read. One colour: the text says what is held, the bars' spotlight says which row;
--   with nothing held it is not drawn at all (/n64 quiet off shows BASE again);
--   no plate, as before; /n64 unlock still lets it be dragged.
NS.LABEL_SIZE = 16
NS.INK = { 0.031, 0.035, 0.102 }          -- the HUD's ink, #08091A
NS.MAGNESIUM = { 0.863, 0.863, 0.894 }    -- the HUD's own text colour, #DCDCE4
NS.MIN_CONTRAST = 4.5

local function lin(c) if c <= 0.03928 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
local function lum(r, g, b) return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) end
function NS.contrast(r, g, b)
	local k = NS.INK
	return (lum(r, g, b) + 0.05) / (lum(k[1], k[2], k[3]) + 0.05)
end

-- { r, g, b } and true: the class colour as the HUD shows it; magnesium and false when the class
-- or its colour cannot be read
function NS.classColor()
	local class = NS.playerClass()
	local t = class and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[class] or nil
	if type(t) ~= "table" and class and type(C_ClassColor) == "table" then t = call(C_ClassColor.GetClassColor, class) end
	local r, g, b
	if type(t) == "table" and not secret(t) then r, g, b = num(t.r), num(t.g), num(t.b) end
	if not (r and g and b) or r < 0 or g < 0 or b < 0 or r > 1 or g > 1 or b > 1 then return NS.MAGNESIUM, false end
	local k = 0
	while k < 1 and NS.contrast(r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k) < NS.MIN_CONTRAST do k = k + 0.05 end
	if k > 1 then k = 1 end
	return { r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k }, true
end

-- ElvUI's font file, or nil when ElvUI is not there (or not up yet)
function NS.labelFont()
	local E = type(ElvUI) == "table" and ElvUI[1] or nil
	local media = type(E) == "table" and type(E.media) == "table" and E.media or nil
	local font = media and media.normFont
	if type(font) == "string" and font ~= "" and not secret(font) then return font end
	return nil
end

-- ---------- 0.7.0: the game's Gamepad interface, and the Edit Mode layout ----------

-- The pad works with the game's Gamepad option on or off, and with Edit Mode. Read in the client's own code (Gethe/wow-ui-source, branch forever, build 71427):
--   * the option ("Enable Gamepad UI", Blizzard_SettingsDefinitions_Shared/Gamepad.lua) is the
--     setting InputDeviceInterfaceStyle. Switched on, the game runs its own controller interface:
--     its cross bars take the pad's buttons with priority bindings of their own
--     (Blizzard_GamepadSharedUtility/InputBindingStack) and Edit Mode goes to a gamepad layout,
--     which has no bottom action bars (Blizzard_EditMode/Camelot/EditModeUtil.lua).
--   * switched off again, the game puts Edit Mode on its Modern preset, whatever layout was in
--     use before (Blizzard_Gamepad/Core.lua, RegisterGamepadUninit).
-- So this addon does not need that option: it switches pad input on itself (GamePadEnable) and
-- plays the pad on his own bars, with the game's interface off (NS.keptSettings, since 0.5).
-- What 0.7.0 adds: when the option is ticked while a pad is in use, the pad goes back on his own
-- bars within a second instead of at the next login, and the Edit Mode layout he had is put back
-- each time the game replaces it with Modern. /n64 ui game is still how to use the game's own
-- interface with the pad; this addon's layout does not apply there.

local function styleNow() return tonumber(getcvar("InputDeviceInterfaceStyle")) end
local function padStyle() return tonumber(enumValue("InputDeviceInterfaceType", "Gamepad")) or 1 end

-- how many layouts of the game's own come before his in Edit Mode's numbering
function NS.editPresets()
	local M = EditModePresetLayoutManager
	if type(M) == "table" and type(M.presetLayoutInfo) == "table" then return #M.presetLayoutInfo end
	local n = 0
	if type(Enum) == "table" and type(Enum.EditModePresetLayouts) == "table" then
		for _ in pairs(Enum.EditModePresetLayouts) do n = n + 1 end
	end
	return n
end

local function editInfo()
	if type(C_EditMode) ~= "table" or type(C_EditMode.GetLayouts) ~= "function" then return nil end
	local ok, info = pcall(C_EditMode.GetLayouts)
	if not ok or type(info) ~= "table" or secret(info) then return nil end
	return info
end

-- the Edit Mode layout in use: { preset = n } for one of the game's own, { name =, type = } for
-- one of his. Second return: its number.
function NS.editActive()
	local info = editInfo()
	local active = info and num(info.activeLayout)
	if not active then return nil end
	local presets = NS.editPresets()
	if active <= presets then return { preset = active }, active end
	local l = type(info.layouts) == "table" and info.layouts[active - presets]
	local name = type(l) == "table" and str(l.layoutName)
	if not name then return nil end
	return { name = name, type = num(l.layoutType) }, active
end

-- the number a remembered layout has now, or nil when it is gone
function NS.editIndex(rec)
	if type(rec) ~= "table" then return nil end
	local presets = NS.editPresets()
	if rec.preset then return (rec.preset >= 1 and rec.preset <= presets) and rec.preset or nil end
	local info = editInfo()
	if not info or type(info.layouts) ~= "table" then return nil end
	for i, l in ipairs(info.layouts) do
		if type(l) == "table" and str(l.layoutName) == rec.name and (rec.type == nil or num(l.layoutType) == rec.type) then return presets + i end
	end
	return nil
end

local function editWho() return (NS.charKey and NS.charKey()) or "account" end

NS.styleSeen = nil   -- the interface style as this addon last saw it change
NS.editHold = nil    -- true from the game's interface going off until the layout is put back

-- Remember the Edit Mode layout in use, per character, only while the game's own interface is
-- off and no change of interface is under way (the Modern preset the game sets on the way out
-- must not be taken for his choice).
function NS.editRemember()
	local style = styleNow()
	if style == nil or style == padStyle() or NS.editHold then return false end
	if NS.styleSeen ~= nil and NS.styleSeen ~= style then return false end
	local rec = NS.editActive()
	if not rec then return false end
	local db = DB()
	db.edit = type(db.edit) == "table" and db.edit or {}
	db.edit[editWho()] = rec
	return true
end

-- Put the remembered layout back. Returns true and its name when it was changed.
function NS.editRestore()
	if inCombat() then return false, "combat" end
	local db = DB()
	local rec = type(db.edit) == "table" and db.edit[editWho()] or nil
	if not rec then return false, "none remembered" end
	local want = NS.editIndex(rec)
	local _, now = NS.editActive()
	if not want or not now or want == now then return false, "nothing to change" end
	if type(C_EditMode.SetActiveLayout) ~= "function" then return false, "no way to set it" end
	if not pcall(C_EditMode.SetActiveLayout, want) then return false, "the game refused" end
	return true, rec.name or (rec.preset == 2 and "Classic" or "preset " .. tostring(rec.preset))
end

-- the interface style changed (the game's event INPUT_DEVICE_INTERFACE_TRANSITION: new, old)
function NS.styleChanged(new, old)
	local pad = padStyle()
	new, old = num(new), num(old)
	NS.styleSeen = new
	if old == pad and new ~= pad then NS.editHold, NS.styleLeft = true, true end
	if new == pad then NS.styleEntered = true end
end

-- A moment after the last change: back on his own bars if the game's interface came on under a
-- pad in use, and his Edit Mode layout back if the game's interface went off. Returns what to say.
function NS.styleSettle()
	local lines = {}
	local db = DB()
	if NS.styleEntered then
		NS.styleEntered = nil
		if (db.ui or "own") ~= "game" and db.auto and NS.padPresent then
			NS.applyPad()   -- NS.keptSettings switches the game's interface off again; in a fight it waits
			lines[#lines + 1] = "the game's Gamepad interface was switched on. The pad plays on your own bars with that option on or off, so it is off again; /n64 ui game keeps the game's interface instead."
		end
	end
	if NS.styleLeft then
		if inCombat() then return lines end   -- tried again when the fight ends
		NS.styleLeft, NS.editHold = nil, nil
		local ok, what = NS.editRestore()
		if ok then
			lines[#lines + 1] = "Edit Mode layout \"" .. tostring(what) .. "\" is back: the game goes to its Modern layout whenever its Gamepad interface is switched off."
		end
	end
	return lines
end

-- "C down", "R + A": a chord in words
function NS.chordText(chord)
	local parts = {}
	for part in tostring(chord):gmatch("[^+]+") do parts[#parts + 1] = NS.NAMEOF[part] or part end
	return table.concat(parts, " + ")
end

local function bindingOf(key)
	if type(GetBindingAction) ~= "function" then return nil end
	local ok, act = pcall(GetBindingAction, key)
	if ok and type(act) == "string" then return act end
	return nil
end

-- Resolve the list against this pad and these key bindings. Returns
-- { { chord =, key =, command =, from = } ... } and { { chord =, why = } ... } for what cannot be bound.
function NS.resolveBinds()
	local out, skipped = {}, {}
	local moved, taken = {}, {}
	local binds = NS.binds()
	for _, e in ipairs(binds) do
		if e.alt and not NS.chordKey(e[1]) then
			for _, c in ipairs(type(e.alt) == "table" and e.alt or { e.alt }) do
				if NS.chordKey(c) and not taken[c] then moved[e] = c; taken[c] = e; break end
			end
		end
	end
	-- 0.8.0: this character's picks, by the key each one's chord sends
	local pickAt, pickLeft, book = {}, {}, nil
	local picks = NS.picks()
	if picks and next(picks) then
		book = NS.spellBook()
		for c, p in pairs(picks) do
			local k = NS.chordKey(c)
			if k then pickAt[k] = { chord = c, pick = p } else pickLeft[#pickLeft + 1] = c end
		end
	end
	local plan
	for _, e in ipairs(binds) do
		local chord = moved[e] or e[1]
		local key, why = NS.chordKey(chord)
		if taken[chord] and taken[chord] ~= e then
			key, why = nil, "given to " .. tostring(taken[chord].cmd or taken[chord][2]) .. ", whose own button this pad lacks"
		end
		local command, from, cast, fallback
		if key then
			if e.cmd then
				command, from = e.cmd, e.cmd
			else
				-- the key this button copies (for a spell button: when the character has no spell for it)
				local keyCommand, keyFrom, keyWhy
				if e[2] or e.keys then
					local names = type(e.keys) == "table" and e.keys or { e[2] }
					for _, k in ipairs(names) do
						local act = bindingOf(k)
						if act == nil then keyWhy = "no way to read key bindings"; break end
						if act ~= "" then keyCommand, keyFrom = act, k; break end
					end
					if not keyCommand and not keyWhy then keyWhy = "key " .. tostring(names[1]) .. " does nothing" end
				end
				if e.slot then
					plan = plan or NS.classPlan()
					if plan.slots[e.slot] then
						command, from, cast, fallback = plan.slots[e.slot], plan.names[e.slot], plan.names[e.slot], keyCommand
					end
				end
				if not command then command, from, why = keyCommand, keyFrom, keyWhy end
			end
		end
		local picked
		local pk = key and pickAt[key]
		if pk then
			pk.seen = true
			local pc = NS.pickCommand(pk.pick, book)
			if pc then
				-- should the game not take the pick: what the list does, by key when the list's own is by name too
				if not (cast and fallback) then fallback = command end
				command, from, cast, picked = pc, pk.pick.n, pk.pick.n, true
			end
		end
		if key and command then
			out[#out + 1] = { chord = chord, key = key, command = command, from = from, slot = e.slot, cast = cast, fallback = fallback, pick = picked }
		else
			skipped[#skipped + 1] = { chord = chord, why = why or "?", slot = e.slot }
		end
	end
	-- picks on a button the list leaves alone, in a steady order
	local extra = {}
	for k, pk in pairs(pickAt) do if not pk.seen then extra[#extra + 1] = k end end
	table.sort(extra)
	for _, k in ipairs(extra) do
		local pk = pickAt[k]
		local pc, pwhy = NS.pickCommand(pk.pick, book)
		if pc then
			out[#out + 1] = { chord = pk.chord, key = k, command = pc, from = pk.pick.n, cast = pk.pick.n, pick = true }
		else
			skipped[#skipped + 1] = { chord = pk.chord, why = pwhy, pick = true }
		end
	end
	table.sort(pickLeft)
	for _, c in ipairs(pickLeft) do
		local _, w = NS.chordKey(c)
		skipped[#skipped + 1] = { chord = c, why = w or "?", pick = true }
	end
	return out, skipped, plan
end

-- two command texts name one command when they differ only in case (the client may hand a
-- binding back in its own spelling)
local function sameCommand(a, b)
	if a == b then return true end
	return type(a) == "string" and type(b) == "string" and a:lower() == b:lower()
end

-- Set one binding. A spell or a macro by name goes through the client's own door for it when
-- there is one, else as the command text ("SPELL name", "MACRO name").
local function setBinding(key, command)
	if not command then return (pcall(SetBinding, key)) end
	local spell, macro, item = command:match("^SPELL (.+)$"), command:match("^MACRO (.+)$"), command:match("^ITEM (.+)$")
	if spell and type(SetBindingSpell) == "function" then return (pcall(SetBindingSpell, key, spell)) end
	if macro and type(SetBindingMacro) == "function" then return (pcall(SetBindingMacro, key, macro)) end
	if item and type(SetBindingItem) == "function" then return (pcall(SetBindingItem, key, item)) end
	return (pcall(SetBinding, key, command))
end

-- /n64 pick list: this character's picks on this pad and layout, and whether each is on
function NS.pickLines()
	local t = NS.picks()
	local chords = {}
	for c in pairs(t or {}) do chords[#chords + 1] = c end
	table.sort(chords)
	if #chords == 0 then
		return { "this character has no pick on this pad. /n64 pick, then point at a spell and press a button; or by name: /n64 pick B=Smite." }
	end
	local book = NS.spellBook()
	local lines = { ("%d pick(s) on this character, %s pad, layout \"%s\":"):format(#chords, NS.kindDef().name, NS.scheme()) }
	for _, c in ipairs(chords) do
		local p = t[c]
		local key, why = NS.chordKey(c)
		local cmd, cwhy = NS.pickCommand(p, book)
		local state
		if not key then state = "not bound: " .. tostring(why)
		elseif not cmd then state = "not bound, the button does what the list says: " .. tostring(cwhy)
		elseif sameCommand(bindingOf(key) or "", cmd) then state = "on"
		else state = "kept, not on the pad right now: /n64 setup" end
		lines[#lines + 1] = ("  %s: %s %s (%s)"):format(NS.chordText(c), tostring(p.t), tostring(p.n), state)
	end
	lines[#lines + 1] = "/n64 pick clear B takes one off, /n64 pick reset all of this character's on this pad."
	return lines
end

-- the picks that sit on no spell button, for /n64 spells
local function pickExtras(list, skipped, all)
	local out = {}
	for _, b in ipairs(list) do
		if b.pick and (all or not b.slot) then out[#out + 1] = ("  %s: %s (your pick)"):format(NS.chordText(b.chord), tostring(b.cast)) end
	end
	for _, k in ipairs(skipped) do
		if k.pick then out[#out + 1] = ("  %s: your pick is not bound: %s"):format(NS.chordText(k.chord), tostring(k.why)) end
	end
	return out
end

-- /n64 spells: which spell each spell button casts on this character, and why when it casts none
function NS.spellLines()
	local lines = {}
	if NS.scheme() ~= "class" then
		lines[1] = "the layout is \"bars\": every button copies a key of your bars. /n64 scheme class puts this character's spells on the thumb buttons."
		local list, skipped = NS.resolveBinds()
		for _, l in ipairs(pickExtras(list, skipped, true)) do lines[#lines + 1] = l end
		return lines
	end
	local list, skipped, plan = NS.resolveBinds()
	plan = plan or NS.classPlan()
	local class = plan.class
	local lists = class and NS.CLASS_SPELLS[class]
	local at = {}
	for _, b in ipairs(list) do at[b.chord] = b end
	for _, k in ipairs(skipped) do at[k.chord] = k end
	local cast, total, body = 0, 0, {}
	for _, e in ipairs(NS.binds()) do
		if e.slot then
			total = total + 1
			local b = at[e[1]]
			local name = NS.chordText(e[1])
			local wanted = lists and lists[e.slot] and table.concat(lists[e.slot], ", "):gsub("macro:", "the macro ") or nil
			if b and b.cast and not (NS.refused and NS.refused[b.chord]) then
				cast = cast + 1
				body[#body + 1] = ("  %s: %s%s"):format(name, b.cast, b.pick and " (your pick)" or "")
			elseif b and b.cast then
				body[#body + 1] = ("  %s: %s is in your spellbook but the game did not take the binding by name, so it does what key %s does"):format(name, b.cast, tostring(e[2]))
			elseif b and b.key then
				body[#body + 1] = ("  %s: does what key %s does (%s)"):format(name, tostring(b.from),
					wanted and ("none of " .. wanted .. " is in your spellbook") or "no spell listed for it")
			else
				body[#body + 1] = ("  %s: not bound: %s"):format(name, tostring(b and b.why or "?"))
			end
		end
	end
	if not class then
		lines[1] = "the game does not say this character's class right now, so the spell buttons copy keys of your bars. Out of a fight, /n64 setup reads it again."
	elseif not lists then
		lines[1] = ("no spell list for this class (%s): the spell buttons copy keys of your bars. /n64 bind B SHIFT-1 puts any key on a button."):format(class)
	else
		lines[1] = ("%s: %d of %d spell buttons cast a spell by name%s."):format(class:sub(1, 1) .. class:sub(2):lower(), cast, total,
			plan.book == false and " (the game gave no spellbook list, so each spell was asked for by name)" or "")
	end
	for _, l in ipairs(body) do lines[#lines + 1] = l end
	for _, l in ipairs(pickExtras(list, skipped, false)) do lines[#lines + 1] = l end
	lines[#lines + 1] = "a button follows your spellbook by itself. /n64 pick puts a spell, an item or a macro of your choice on a button for this character only; /n64 bind B SHIFT-1 makes one copy a key for every character, /n64 bind reset goes back to this list, /n64 scheme bars to the rows of your bars."
	return lines
end

-- One line on where the pad stands, for BonhommeHUD's /bhud all. Second return: "ok", "todo" or "none".
function NS.statusLine()
	local db = DB()
	if type(C_GamePad) ~= "table" then return "controller: this game has no controller interface", "none" end
	if not NS.padPresent then
		return "controller: none connected" .. (db.auto and " (set up: it goes on by itself when one connects)" or ""), "none"
	end
	local K = NS.kindDef()
	if db.auto ~= true or next(NS.padmap) == nil then
		return ("controller: %s pad connected, not set up yet: /n64 setup asks for its buttons once"):format(K.name), "todo"
	end
	local list, skipped = NS.resolveBinds()
	return ("controller: %s pad on, layout \"%s\", %d of %d buttons and chords bound (N64HUD %s)"):format(K.name, NS.scheme(), #list, #list + #skipped, NS.VERSION), "ok"
end

-- Said once, the first time the "class" layout goes on: what changed under his thumbs.
function NS.schemeNotice()
	local db = DB()
	if NS.scheme() ~= "class" or db.told == "class" then return nil end
	db.told = "class"
	local n64 = NS.kindDef().stick ~= false
	return {
		"new layout (0.7.0): A jumps, the other thumb buttons cast this character's own attacks, and with R held its heals"
			.. (n64 and "; Z centers the camera." or "; the D-pad moves you, Select runs by itself, Start takes the nearest enemy."),
		"/n64 spells lists the spells, /n64 bind every button, and /n64 scheme bars brings back the rows of your bars.",
	}
end

local function saveBindings()
	if type(SaveBindings) ~= "function" then return false end
	local set = 1
	if type(GetCurrentBindingSet) == "function" then
		local ok, v = pcall(GetCurrentBindingSet)
		if ok and v then set = v end
	end
	return (pcall(SaveBindings, set))
end

-- What each pad key did before is kept apart for each set of key bindings: one list for
-- account-wide bindings, one per character for character-specific ones. (0.5.0 kept a
-- single list, so /n64 undo on one character left the others with nothing to put back.)
local function ask(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end
local function text(v) return type(v) == "string" and v ~= "" and v or nil end

-- Which character: the name the client gives, with its second part when that part is no
-- realm name, else with the tail of the character's id. On this client the three
-- characters share the first part (the gold plan found that on 14 Dec 2026; BonhommeHUD's
-- Plan.lua keys the same way), so the first part alone would give them one record. The
-- realm name is never part of a key: the repository keeps it out of saved variables.
-- Second return: the key 0.5.1 used (name and realm), for moving its record over.
function NS.charKey()
	local a, b = ask(UnitName, "player")
	a, b = text(a), text(b)
	if not a then return nil end
	local realm, normal = text((ask(GetRealmName))), text((ask(GetNormalizedRealmName)))
	local was = "char:" .. a .. "-" .. (realm or "?")
	if b and b ~= realm and b ~= normal then return a .. " " .. b, was end
	local guid = text((ask(UnitGUID, "player")))
	local tail = guid and guid:match("%-(%x+)$")
	if tail then return a .. " #" .. tail:sub(-6), was end
	return a, was
end

function NS.bindScope()
	local set = 1
	if type(GetCurrentBindingSet) == "function" then
		local ok, v = pcall(GetCurrentBindingSet)
		if ok and v then set = v end
	end
	local who, was = NS.charKey()
	if set ~= 2 or not who then return "account" end
	return "char:" .. who, was
end

local function bindRecord(db, create)
	local scope, was = NS.bindScope()
	db.bindrec = db.bindrec or {}
	-- 0.5.1 keyed a character by name and realm: its record goes to the character that
	-- meets it first, and the realm name leaves the saved variables
	if was and was ~= scope then
		if type(db.bindrec[was]) == "table" then
			db.bindrec[scope] = db.bindrec[scope] or {}
			for k, v in pairs(db.bindrec[was]) do if db.bindrec[scope][k] == nil then db.bindrec[scope][k] = v end end
			db.bindrec[was] = nil
		end
		if type(db.undone) == "table" and db.undone[was] then db.undone[scope], db.undone[was] = true, nil end
	end
	local old = type(db.saved) == "table" and db.saved.binds
	if type(old) == "table" then   -- 0.5.0's single list goes to the bindings that meet it first
		db.bindrec[scope] = db.bindrec[scope] or {}
		for k, v in pairs(old) do if db.bindrec[scope][k] == nil then db.bindrec[scope][k] = v end end
		db.saved.binds = nil
	end
	if not db.bindrec[scope] and create then db.bindrec[scope] = {} end
	return db.bindrec[scope], scope
end

local function setOld(key, old)
	if old == "" then return (pcall(SetBinding, key)) end
	return (pcall(SetBinding, key, old))
end

-- Bind the pad's buttons. A keyboard key keeps its binding: the pad button is added
-- next to it. The command each pad key had before (usually none) is recorded once, and
-- a button that holds a layer loses its own command so holding it fires nothing.
function NS.applyBinds()
	if type(SetBinding) ~= "function" or type(GetBindingAction) ~= "function" then return 0, 0 end
	local db = DB()
	local rec = bindRecord(db, true)
	local list, skipped, plan = NS.resolveBinds()
	local set = 0
	local want = {}
	-- false only when the client did not take a binding by name: read back, the key still does
	-- what it did. (Any other binding counts as set when the call went through, as before.)
	local function put(key, command)
		want[key] = true
		local old = bindingOf(key) or ""
		if sameCommand(old, command or "") then return true end
		if rec[key] == nil then rec[key] = old end
		local ok = setBinding(key, command)
		if command and (command:find("^SPELL ") or command:find("^MACRO ") or command:find("^ITEM ")) and (bindingOf(key) or "") == old then
			pcall(SetBinding, key, command)   -- the other door, once
			if (bindingOf(key) or "") == old then return false end
			ok = true
		end
		if ok then set = set + 1 end
		return true
	end
	if next(NS.padmap) then
		for mod, id in pairs(NS.mods()) do
			if NS.padrev[id] and NS.layerLive(mod) then put(NS.padrev[id], nil) end
		end
	end
	local refused = {}
	for _, b in ipairs(list) do
		if not put(b.key, b.command) then
			-- the client would not bind that spell by name: the button copies its key instead
			refused[b.chord] = true
			if b.fallback then put(b.key, b.fallback) end
		end
	end
	NS.refused = refused
	NS.lastPlanSig = NS.planSig(plan)
	-- a pad key an earlier list bound and this one does not goes back to what it did
	if next(NS.padmap) then
		for key, old in pairs(rec) do
			if not want[key] then
				if setOld(key, old) then set = set + 1 end
				rec[key] = nil
			end
		end
	end
	if set > 0 then saveBindings() end
	NS.lastBound, NS.lastSkipped = #list, skipped
	return set, #skipped
end

function NS.removeBinds()
	local db = DB()
	if type(SetBinding) ~= "function" then return 0 end
	local rec, scope = bindRecord(db, false)
	local n = 0
	if rec then
		for key, old in pairs(rec) do
			if setOld(key, old) then n = n + 1 end
		end
		db.bindrec[scope] = nil
	else
		-- No record for these bindings (0.5.0 kept one list for the whole account, and another
		-- character used it up): a pad key that still does exactly what the list gives it is cleared.
		if not next(NS.padmap) then
			local m = knownMap(db.device)
			if m then NS.setPadmap(m) end
		end
		for _, b in ipairs((NS.resolveBinds())) do
			if bindingOf(b.key) == b.command and pcall(SetBinding, b.key) then n = n + 1 end
		end
	end
	if n > 0 then saveBindings() end
	return n
end

-- ---------- on and off ----------

NS.pending = nil   -- "apply" or "restore" asked for during a fight

-- Returns true and a summary table, or false and why.
function NS.applyPad()
	if inCombat() then NS.pending = "apply"; return false, "in combat: done when the fight ends" end
	local devs, can = NS.padDevices()
	if not can then return false, "this client has no pad interface (C_GamePad)" end
	local db = DB()
	local dev = NS.pickDevice(devs, db.device)
	if not dev then return false, "no pad connected" end
	NS.padPresent = true
	NS.device = dev
	NS.loadDeviceMap(dev)
	db.saved = db.saved or {}
	db.saved.cvars = db.saved.cvars or {}
	db.undone = nil
	local changed, missing = 0, {}
	local settings, listed = NS.padSettings(dev), {}
	for _, kv in ipairs(settings) do listed[kv[1]] = true end
	-- a setting taken off the pad's list since it was set (/n64 unset) goes back to what it was
	for name, old in pairs(db.saved.cvars) do
		if not listed[name] then
			if setcvar(name, old) then changed = changed + 1 end
			db.saved.cvars[name] = nil
		end
	end
	for _, kv in ipairs(settings) do
		local cur = getcvar(kv[1])
		if cur == nil then
			missing[#missing + 1] = kv[1]
		elseif not same(cur, kv[2]) then
			if db.saved.cvars[kv[1]] == nil then db.saved.cvars[kv[1]] = cur end
			if setcvar(kv[1], kv[2]) then changed = changed + 1 end
		end
	end
	for _, kv in ipairs(NS.keptSettings()) do
		local cur = getcvar(kv[1])
		if cur ~= nil and not same(cur, kv[2]) then
			db.kept = db.kept or {}
			if db.kept[kv[1]] == nil then db.kept[kv[1]] = cur end
			if setcvar(kv[1], kv[2]) then changed = changed + 1 end
		end
	end
	local bound, skipped = NS.applyBinds()
	db.saved.on = true
	NS.pending = nil
	NS.missing = missing
	return true, { device = dev, devices = #devs, settings = changed, missing = missing, bound = bound, skipped = skipped, known = next(NS.padmap) ~= nil }
end

-- put the settings back (the bindings stay: a pad button bound while no pad is
-- connected does nothing, and the keys were never taken from the keyboard)
function NS.restorePad()
	if inCombat() then NS.pending = "restore"; return false, "in combat: done when the fight ends" end
	local db = DB()
	local saved = db.saved
	NS.padPresent = false
	NS.device = nil
	if type(saved) ~= "table" or not saved.on then return false, "nothing to put back" end
	local n = 0
	for name, old in pairs(saved.cvars or {}) do
		if setcvar(name, old) then n = n + 1 end
	end
	saved.cvars, saved.on = nil, nil
	NS.pending = nil
	return true, n
end

-- /n64 undo: settings, bindings and action targeting all back, and no more automatic switching
function NS.undoAll()
	if inCombat() then return false, "in combat: try again after the fight" end
	local db = DB()
	local n = 0
	if type(db.saved) == "table" then
		for name, old in pairs(db.saved.cvars or {}) do if setcvar(name, old) then n = n + 1 end end
	end
	for name, old in pairs(db.kept or {}) do if setcvar(name, old) then n = n + 1 end end
	local b = NS.removeBinds()
	db.saved, db.kept, db.auto = nil, nil, false
	-- with character-specific key bindings the other characters still hold their pad
	-- bindings: each one's come off when it next logs in (NS.sync)
	db.undone = { [NS.bindScope()] = true }
	NS.pending = nil
	return true, n, b
end

-- A pad came or went, or we just logged in. Only acts when /n64 setup switched it on.
function NS.sync()
	local db = DB()
	if type(db.undone) == "table" and not db.auto and not inCombat() then
		local scope = NS.bindScope()
		if not db.undone[scope] then
			db.undone[scope] = true
			NS.undoneHere = NS.removeBinds()
		end
	end
	local devs, can = NS.padDevices()
	if not can then NS.padPresent = nil; return "no interface" end
	NS.padPresent = #devs > 0
	if #devs > 0 then
		local dev = NS.pickDevice(devs, db.device)
		NS.device = dev
		NS.loadDeviceMap(dev)
		if db.auto then
			local ok, why = NS.applyPad()
			return ok and "settings on" or why
		end
		return "automatic switching is off"
	end
	NS.device = nil
	if type(db.saved) == "table" and db.saved.on then
		local ok, why = NS.restorePad()
		return ok and "settings back" or why
	end
	return "no pad"
end

-- ---------- hotkey labels ----------

-- Widest-first candidates. ElvUI bars are detected, never assumed.
NS.PATTERNS = {
	"ElvUI_Bar1Button%d", "ElvUI_Bar2Button%d", "ElvUI_Bar3Button%d", "ElvUI_Bar4Button%d", "ElvUI_Bar5Button%d",
	"ElvUI_Bar6Button%d", "ElvUI_Bar7Button%d", "ElvUI_Bar8Button%d", "ElvUI_Bar9Button%d", "ElvUI_Bar10Button%d",
	"ElvUI_Bar13Button%d", "ElvUI_Bar14Button%d", "ElvUI_Bar15Button%d",
	"ActionButton%d", "MultiBarBottomLeftButton%d", "MultiBarBottomRightButton%d",
	"MultiBarRightButton%d", "MultiBarLeftButton%d", "MultiBar5Button%d", "MultiBar6Button%d", "MultiBar7Button%d",
}

-- the binding name behind a default bar's button (ElvUI's buttons carry their own)
NS.BINDPREFIX = {
	["ActionButton%d"] = "ACTIONBUTTON",
	["MultiBarBottomLeftButton%d"] = "MULTIACTIONBAR1BUTTON", ["MultiBarBottomRightButton%d"] = "MULTIACTIONBAR2BUTTON",
	["MultiBarRightButton%d"] = "MULTIACTIONBAR3BUTTON", ["MultiBarLeftButton%d"] = "MULTIACTIONBAR4BUTTON",
	["MultiBar5Button%d"] = "MULTIACTIONBAR5BUTTON", ["MultiBar6Button%d"] = "MULTIACTIONBAR6BUTTON",
	["MultiBar7Button%d"] = "MULTIACTIONBAR7BUTTON",
}

local function field(t, k)
	local ok, v = pcall(function() return t[k] end)
	if ok then return v end
	return nil
end

-- every key bound to a bar button, through each binding name the button may carry
function NS.keysFor(btn, name, pat, i)
	local keys = {}
	if type(GetBindingKey) ~= "function" then return keys end
	local seen, have = {}, {}
	local function take(cmd)
		if type(cmd) ~= "string" or cmd == "" or seen[cmd] then return end
		seen[cmd] = true
		local r = { pcall(GetBindingKey, cmd) }
		if r[1] then
			for k = 2, 9 do
				if type(r[k]) == "string" and r[k] ~= "" and not have[r[k]] then
					have[r[k]] = true
					keys[#keys + 1] = r[k]
				end
			end
		end
	end
	take(field(btn, "bindingAction"))
	take(field(btn, "keyBoundTarget"))
	take(field(btn, "commandName"))
	local cfg = field(btn, "config")
	if type(cfg) == "table" then take(field(cfg, "keyBoundTarget")) end
	if pat and NS.BINDPREFIX[pat] then take(NS.BINDPREFIX[pat] .. i) end
	take("CLICK " .. name .. ":LeftButton")
	return keys
end

-- 0.7.0: the spell an action bar button holds, by name, or nil. A pad button bound to a spell
-- by name is on no bar button's own binding, so the bar button is found by its spell instead.
-- Read from the button's action slot: ElvUI's buttons (LibActionButton) keep it in _state_action,
-- the game's own in .action.
function NS.actionSpell(btn)
	local slot = field(btn, "_state_type") == "action" and field(btn, "_state_action") or nil
	if type(slot) ~= "number" then slot = field(btn, "action") end
	if type(slot) ~= "number" or secret(slot) or type(GetActionInfo) ~= "function" then return nil end
	local ok, kind, id = pcall(GetActionInfo, slot)
	if not ok or str(kind) ~= "spell" then return nil end
	id = num(id)
	if not id then return nil end
	local name
	if type(C_Spell) == "table" then
		name = str((call(C_Spell.GetSpellName, id)))
		if not name then
			local info = call(C_Spell.GetSpellInfo, id)
			if type(info) == "table" and not secret(info) then name = str(info.name) end
		end
	end
	if not name then name = str((call(GetSpellInfo, id))) end
	return name
end

-- 0.8.0, for /n64 pick: what a bar slot holds, as "spell" | "item" | "macro", its name and id; or
-- nil, and why when it holds something that cannot be bound by name.
local function nameOfSpell(id)
	local name
	if type(C_Spell) == "table" then
		name = str((call(C_Spell.GetSpellName, id)))
		if not name then
			local info = call(C_Spell.GetSpellInfo, id)
			if type(info) == "table" and not secret(info) then name = str(info.name) end
		end
	end
	if not name then name = str((call(GetSpellInfo, id))) end
	return name
end
local function nameOfItem(id)
	local name
	if type(C_Item) == "table" then
		name = str((call(C_Item.GetItemNameByID, id)))
		if not name then name = str((call(C_Item.GetItemInfo, id))) end
	end
	if not name then name = str((call(GetItemInfo, id))) end
	return name
end
local function passive(spell)
	if spell == nil then return false end
	local v
	if type(C_Spell) == "table" and type(C_Spell.IsSpellPassive) == "function" then v = call(C_Spell.IsSpellPassive, spell)
	elseif type(IsPassiveSpell) == "function" then v = call(IsPassiveSpell, spell) end
	if v == nil or secret(v) then return false end
	return v == true or v == 1
end
function NS.slotTarget(slot)
	if type(slot) ~= "number" or secret(slot) or type(GetActionInfo) ~= "function" then return nil end
	local ok, kind, id = pcall(GetActionInfo, slot)
	kind = ok and str(kind) or nil
	if kind == "spell" then
		id = num(id)
		local name = id and nameOfSpell(id)
		if name then return "spell", name, id end
	elseif kind == "item" then
		id = num(id)
		local name = id and nameOfItem(id)
		if name then return "item", name, id end
	elseif kind == "macro" then
		local name
		if type(C_ActionBar) == "table" then name = str((call(C_ActionBar.GetActionText, slot))) end
		if not name then name = str((call(GetActionText, slot))) end
		if name and NS.macroExists(name) then return "macro", name end
		return nil, "that bar button holds a macro whose name the game does not give (by name: /n64 pick B=macro:Name)"
	end
	return nil
end

-- What the mouse points at: "spell" | "item" | "macro" and its name, or nil and why. A bar button
-- first (its slot says exactly which of the three), then the tooltip on show: the spellbook, a
-- bag, the character sheet and whatever else shows a spell's or an item's tooltip.
function NS.hoverTarget()
	local foci
	if type(GetMouseFoci) == "function" then
		local t = call(GetMouseFoci)
		if type(t) == "table" then foci = t end
	end
	if not foci and type(GetMouseFocus) == "function" then
		local f = call(GetMouseFocus)
		if f ~= nil then foci = { f } end
	end
	for _, f in ipairs(foci or {}) do
		if type(f) == "table" then
			local slot = field(f, "_state_type") == "action" and field(f, "_state_action") or nil
			if type(slot) ~= "number" then slot = field(f, "action") end
			local kind, name, id = NS.slotTarget(slot)
			if kind then
				if kind == "spell" and passive(id) then return nil, name .. " is passive: there is nothing to press" end
				return kind, name
			elseif name then
				-- A bar button it could not name: say so and stop. Its tooltip may show the spell or
				-- the item the macro shows, and binding that in the macro's place would drop the
				-- macro's targets, conditions and order without a word.
				return nil, name
			end
		end
	end
	local tip = GameTooltip
	local shown = type(tip) == "table" and call(field(tip, "IsShown"), tip) or nil
	if shown ~= nil and not secret(shown) and shown ~= false then
		local U = type(TooltipUtil) == "table" and TooltipUtil or nil
		local item = U and str((call(U.GetDisplayedItem, tip))) or nil
		if not item then item = str((call(field(tip, "GetItem"), tip))) end
		if item then return "item", item end
		local spell, id
		if U then spell, id = call(U.GetDisplayedSpell, tip) end
		if not str(spell) then spell, id = call(field(tip, "GetSpell"), tip) end
		spell, id = str(spell), num(id)
		if spell then
			if passive(id or spell) then return nil, spell .. " is passive: there is nothing to press" end
			return "spell", spell
		end
	end
	return nil
end

-- { [spell name, lower case] = pad key } for the spell buttons that are bound by name right now
function NS.castKeys()
	local map, any = {}, false
	for _, b in ipairs((NS.resolveBinds())) do
		if b.cast and b.command:sub(1, 6) == "SPELL " and sameCommand(bindingOf(b.key) or "", b.command) then
			map[b.cast:lower()] = b.key
			any = true
		end
	end
	return any and map or nil
end

-- the layer a hotkey TEXT is on, for a button whose binding cannot be read
function NS.textLayer(text)
	if type(text) ~= "string" or text == "" then return nil end
	local up = text:upper()
	if up:match("^SHIFT%-.") then return "S" end
	if up:match("^CTRL%-.") then return "C" end
	if up:match("^ALT%-.") then return "A" end
	local mod, rest = text:match("^([sScC])%-?(.+)$")
	if mod and NS.GLYPH[rest:upper()] then return (mod == "s" or mod == "S") and "S" or "C" end
	return ""
end

-- does this hotkey text show a pad button? (the bar wrote a pad key where a keyboard key was)
function NS.looksLikePadText(text)
	if type(text) ~= "string" then return false end
	return text:upper():find("PAD", 1, true) ~= nil or text:find("|A:", 1, true) ~= nil or text:find("|T", 1, true) ~= nil
end

-- "pad": label the buttons a connected pad is bound to. "keys": 0.4's keyboard-helper
-- labels. "off": give every hotkey its own text back.
function NS.labelMode()
	local want = (N64HUDDB and N64HUDDB.labels) or "auto"
	if want == "pad" or want == "keys" or want == "off" then return want end
	if type(C_GamePad) == "table" then return "pad" end
	return "keys"
end

NS.spots = {}
NS.spotActive = false

-- Returns scanned, changed, labelled. "labelled" counts buttons that show a glyph
-- after the pass, so a second pass (nothing left to change) is not reported as
-- a failure. A label we wrote remembers the text it replaced: a button that loses
-- its glyph (other layout, pad gone, labels off) gets its own text back.
function NS.relabel()
	local mode = NS.labelMode()
	local padOn = (mode == "pad") and NS.padPresent and next(NS.padmap) ~= nil
	local scanned, relabelled, labelled = 0, 0, 0
	local spots = {}
	local castKey = nil
	if padOn then
		local ok, map = pcall(NS.castKeys)
		if ok then castKey = map end
	end
	for _, pat in ipairs(NS.PATTERNS) do
		for i = 1, 12 do
			local name = pat:gsub("%%d", tostring(i))
			local btn = _G[name]
			if btn then
				scanned = scanned + 1
				local keys = NS.keysFor(btn, name, pat, i)
				if castKey then
					-- the pad button that casts this bar button's spell by name comes first
					local ok, spell = pcall(NS.actionSpell, btn)
					local k = ok and spell and castKey[spell:lower()]
					if k then table.insert(keys, 1, k) end
				end
				local layers, any, plainKey = {}, false, nil
				for _, k in ipairs(keys) do
					local base, mods = NS.splitKey(k)
					if base then
						layers[NS.modKey(mods)] = true
						any = true
						if not plainKey and not NS.isPadKey(base) then plainKey = k end
					end
				end
				local hk = _G[name .. "HotKey"] or field(btn, "HotKey")
				if type(hk) == "table" and hk.GetText then
					local ok, cur = pcall(hk.GetText, hk)
					if ok then
						local key = cur
						if hk.n64Glyph ~= nil and cur == hk.n64Glyph then key = hk.n64Key end
						local g, counts = nil, true
						if padOn then
							for _, k in ipairs(keys) do
								local gg, family = NS.glyphForKey(k)
								if gg and family == "pad" then g = gg; break end
							end
						elseif mode == "keys" then
							g = NS.glyphFor(key)
						elseif mode == "pad" and plainKey and NS.looksLikePadText(key) then
							-- no pad in use, and the bar shows the pad key: show the keyboard key
							g, counts = NS.shortKey(plainKey), false
						end
						if not any then
							local tl = NS.textLayer(key)
							if tl then layers[tl] = true; any = true end
						end
						if g then
							if cur ~= g then
								pcall(hk.SetText, hk, g)
								relabelled = relabelled + 1
							end
							hk.n64Glyph, hk.n64Key = g, key
							pcall(hk.Show, hk)
							if counts then labelled = labelled + 1 end
						elseif hk.n64Glyph ~= nil and cur == hk.n64Glyph then
							pcall(hk.SetText, hk, key)
							hk.n64Glyph, hk.n64Key = nil, nil
							relabelled = relabelled + 1
						end
					end
				end
				spots[#spots + 1] = { btn = btn, layers = layers, known = any }
			end
		end
	end
	NS.spots = spots
	-- the layers only mean something while the pad (or the keyboard helper) is what plays
	NS.spotActive = (padOn or mode == "keys") and true or false
	NS.lastScanned, NS.lastRelabelled, NS.lastLabelled = scanned, relabelled, labelled
	return scanned, relabelled, labelled
end

-- ---------- spotlight: while a layer is held, the buttons on it stay bright ----------

NS.SPOT_DIM = 0.30

function NS.spotOn()
	return not (N64HUDDB and N64HUDDB.spot == false)
end

-- layer: "", "S", "C", "SC"... Nothing is dimmed on the plain layer, in a text box,
-- or when no button on the bars is on the held layer (then Shift is held for something else).
function NS.spotlight(layer)
	local dim = NS.spotOn() and NS.spotActive and layer ~= "" and not NS.typing
	if dim then
		local some = false
		for _, s in ipairs(NS.spots) do if s.layers[layer] then some = true; break end end
		dim = some
	end
	local n = 0
	for _, s in ipairs(NS.spots) do
		local btn = s.btn
		if type(btn) == "table" and type(btn.SetAlpha) == "function" then
			if dim and not s.layers[layer] then
				if btn.n64Alpha == nil then
					local ok, a = pcall(btn.GetAlpha, btn)
					btn.n64Alpha = (ok and type(a) == "number") and a or 1
				end
				pcall(btn.SetAlpha, btn, math.min(btn.n64Alpha, NS.SPOT_DIM))
				n = n + 1
			elseif btn.n64Alpha ~= nil then
				pcall(btn.SetAlpha, btn, btn.n64Alpha)
				btn.n64Alpha = nil
			end
		end
	end
	return n
end

-- ---------- learning what the client calls each button ----------

NS.RAW_AXIS = 0.5     -- an axis has moved when it is this far from where it rested
NS.DOUBLE_WINDOW = 0.3

-- the raw state of every listing: { [id] = { b = { bool... }, a = { number... } } }, or nil
function NS.rawSnapshot()
	local ids = gp("GetAllDeviceIDs")
	if type(ids) ~= "table" then return nil end
	local snap, any = {}, false
	for _, id in ipairs(ids) do
		local raw = gp("GetDeviceRawState", id)
		if type(raw) == "table" then
			local b, a = {}, {}
			for i, v in ipairs(type(raw.rawButtons) == "table" and raw.rawButtons or {}) do b[i] = v and true or false end
			for i, v in ipairs(type(raw.rawAxes) == "table" and raw.rawAxes or {}) do a[i] = tonumber(v) or 0 end
			snap[id] = { b = b, a = a }
			any = true
		end
	end
	return any and snap or nil
end

-- what differs from the resting state: { "d1:b3", "d2:a4+" } (listing, raw button or raw axis and its direction)
function NS.rawDiff(base, cur)
	local out = {}
	if type(base) ~= "table" or type(cur) ~= "table" then return out end
	local ids = {}
	for id in pairs(cur) do ids[#ids + 1] = id end
	table.sort(ids, function(x, y) return tostring(x) < tostring(y) end)
	for _, id in ipairs(ids) do
		local n, b = cur[id], base[id] or { b = {}, a = {} }
		for i, v in ipairs(n.b) do
			if v and not b.b[i] then out[#out + 1] = "d" .. tostring(id) .. ":b" .. i end
		end
		for i, v in ipairs(n.a) do
			local d = v - (b.a[i] or 0)
			if d > NS.RAW_AXIS then out[#out + 1] = "d" .. tostring(id) .. ":a" .. i .. "+"
			elseif d < -NS.RAW_AXIS then out[#out + 1] = "d" .. tostring(id) .. ":a" .. i .. "-" end
		end
	end
	return out
end

NS.learning = nil

-- The order the buttons are asked for. The four C buttons come first: they are the ones
-- the two listings of LP's pad disagree on (14 Dec 2026), so the first press already
-- shows whether this listing is the one to keep.
NS.LEARN_ORDER = { "CU", "CR", "CD", "CL", "A", "B", "Z", "L", "R", "START", "DU", "DR", "DD", "DL", "ZR" }
local C_BUTTON = { CU = true, CR = true, CD = true, CL = true }
NS.AXIS_ONLY_TRIES = 2   -- a C button seen this often as a stick and nothing else: try the other listing

function NS.learnPrompt()
	local L = NS.learning
	if not L then return nil end
	local id = (L.order or NS.LEARN_ORDER)[L.i]
	return id, id and NS.NAMEOF[id]
end

-- tried: the listings (by id, as text) this learn has already been through.
-- only: a list of button ids to ask for, the rest of the table kept as it is (0.6.1: /n64 learn ZR,
-- and /n64 setup asking for the buttons not read yet). Such a learn changes no listing.
function NS.learnStart(thenSetup, tried, only)
	if inCombat() then return false, "not in a fight: the pad does nothing else while it is being learnt" end
	local devs = NS.padDevices()
	local dev = NS.device or NS.pickDevice(devs, DB().device)
	if dev then NS.kind = (NS.kindOf(dev)) end
	local K = NS.kindDef()
	local base = NS.rawSnapshot()
	local order, probe, core, map, partial = K.learn, K.probe, K.core, {}, nil
	if type(only) == "table" and #only > 0 then
		local want = {}
		for _, id in ipairs(only) do if K.has[id] then want[id] = true end end
		order = {}
		for _, id in ipairs(K.learn) do if want[id] then order[#order + 1] = id end end
		if #order == 0 then return false, "no button of this pad named" end
		-- the rest of the table stays: a name another button holds is refused as taken
		local kept = dev and dev.name and N64HUDDB and N64HUDDB.padmaps and N64HUDDB.padmaps[dev.name]
		for k, v in pairs(type(kept) == "table" and kept or NS.padmap) do if not want[v] then map[k] = v end end
		probe, core, partial = {}, {}, true
	end
	NS.learning = {
		kind = NS.kind, order = order, probe = probe, core = core, partial = partial,
		i = 1, map = map, raw = {}, stick = {}, same = {}, wrongdir = {}, axisAt = {}, idle = 0, dev = dev, base = base,
		armed = true, named = 0, unnamed = 0, doubles = 0, thenSetup = thenSetup and true or false,
		tried = type(tried) == "table" and tried or {}, rawBy = {}, axisOnly = 0,
		-- Only while the game reads this listing alone does "no name here" say anything
		-- about the listing: with both read, a name can come from either.
		alone = (dev ~= nil and same(getcvar("GamePadSingleActiveID"), dev.id)) and true or false,
	}
	return true
end

-- Another listing of the pad that this learn has not been through yet. With onlyRaw:
-- one that showed the press just made as a raw button.
local function otherListing(L, onlyRaw)
	local mine = L.dev and tostring(L.dev.id)
	if not mine or not L.alone or L.partial then return nil end
	for _, d in ipairs(NS.padDevices()) do
		local id = tostring(d.id)
		if id ~= mine and not L.tried[id] and (not onlyRaw or L.rawBy[id]) then return d end
	end
	return nil
end

-- Keep the other listing and ask from the start again. Returns true when the learn runs on it.
function NS.learnSwitch(other)
	local L = NS.learning
	if not L or type(other) ~= "table" then return false end
	local tried = L.tried or {}
	if L.dev then tried[tostring(L.dev.id)] = true end
	DB().device = other.name
	NS.learning = nil
	NS.applyPad()   -- the settings follow the listing (GamePadSingleActiveID)
	NS.device = other
	return (NS.learnStart(L.thenSetup, tried))
end

-- keep the fullest raw reading seen for the button being asked for
local function noteRaw(L, diff)
	local id = NS.learnPrompt()
	if not id or #diff == 0 then return end
	local text = table.concat(diff, " ")
	if not L.raw[id] or #text > #L.raw[id] then L.raw[id] = text end
end

function NS.learnAdvance()
	local L = NS.learning
	if not L then return nil end
	L.i = L.i + 1
	L.rawDown, L.rawBy, L.axisOnly, L.axisDown, L.dupName, L.dupAt = false, {}, 0, false, nil, nil
	L.wrongName, L.axisSaid, L.lastAxis = nil, nil, nil
	L.armed = (L.base == nil)   -- with raw readings: wait for the button to be let go
	if L.i > #(L.order or NS.LEARN_ORDER) then return NS.learnFinish() end
	return "next"
end

-- a named button came in. Returns "next", "done", "dup" (that name is taken: second
-- return is the N64 button that has it), "same" (the button asked for sends the signal
-- of the button in the second return: it was pressed twice and gave that name twice, so
-- it is left out and the asking has moved on), "double" (one press arrived twice) or nil.
function NS.learnPress(button)
	local L = NS.learning
	if not L or type(button) ~= "string" or button == "" then return nil end
	button = button:upper()
	L.idle = 0
	local t = now()
	-- A D-pad direction the client names as another direction (a press that slid onto a
	-- diagonal: 14 Dec 2026, D-pad right was learnt as PADDLEFT and D-pad left then refused).
	-- Refused once; the same name pressed again is taken as asked, for a pad wired that way.
	local asked = NS.learnPrompt()
	local want = NS.DPAD_NAME[asked or ""]
	if want and NS.DPAD_OF[button] and button ~= want and not (button == L.lastButton and t and L.lastAt and (t - L.lastAt) < NS.DOUBLE_WINDOW) then
		if L.wrongName ~= button then
			L.wrongName = button
			return "wrongdir", NS.DPAD_OF[button]
		end
		L.wrongdir[asked] = button
	end
	if L.map[button] then
		if button == L.lastButton and t and L.lastAt and (t - L.lastAt) < NS.DOUBLE_WINDOW then
			L.doubles = L.doubles + 1
			return "double"
		end
		local owner = L.map[button]
		if L.dupName == button then
			if t and L.dupAt and (t - L.dupAt) < NS.DOUBLE_WINDOW then
				L.doubles = L.doubles + 1
				return "double"
			end
			local id = NS.learnPrompt()
			if id then L.same[id] = owner end
			NS.lastAsked = id
			NS.learnAdvance()
			return "same", owner
		end
		L.dupName, L.dupAt = button, t
		return "dup", owner
	end
	if L.base then noteRaw(L, NS.rawDiff(L.base, NS.rawSnapshot())) end
	L.map[button] = (NS.learnPrompt())
	L.named = L.named + 1
	L.lastButton, L.lastAt = button, t
	return NS.learnAdvance()
end

-- a stick moved while a button was asked for: kept as a reading, never as a button
function NS.learnStick(stick, x, y)
	local L = NS.learning
	if not L or not L.armed then return nil end
	x, y = tonumber(x) or 0, tonumber(y) or 0
	local dir
	if math.abs(x) >= math.abs(y) then
		if x > 0.6 then dir = "right" elseif x < -0.6 then dir = "left" end
	else
		if y > 0.6 then dir = "up" elseif y < -0.6 then dir = "down" end
	end
	if not dir then return nil end
	local id = NS.learnPrompt()
	if id and not L.stick[id] then L.stick[id] = tostring(stick) .. " " .. dir end
	L.idle = 0
	return dir
end

-- Called a few times a second while learning. A raw BUTTON that goes down and comes
-- back up without a name moves the asking on (returns "next" or "done"); a raw axis is
-- only written down, because the movement stick moves axes too.
-- Returns "switch" and a listing when the press shows that the other listing is the one
-- to keep: this listing gave the press no name and did not see it as a raw button while
-- the other one did, or a C button came in as a stick and nothing else NS.AXIS_ONLY_TRIES
-- times. The caller changes listing with NS.learnSwitch.
function NS.learnPoll()
	local L = NS.learning
	if not L or not L.base then return nil end
	local diff = NS.rawDiff(L.base, NS.rawSnapshot())
	if not L.armed then
		if #diff == 0 then L.armed = true end
		return nil
	end
	if #diff > 0 then
		noteRaw(L, diff)
		L.idle = 0
		local button = false
		for _, d in ipairs(diff) do
			local id = d:match("^d(.-):b")
			if id then button = true; L.rawDown = true; L.rawBy[id] = true end
		end
		if not button then L.axisDown = true; L.lastAxis = table.concat(diff, " ") end
		return nil
	end
	if L.rawDown then
		local mine = L.dev and tostring(L.dev.id)
		if mine and not L.rawBy[mine] then
			local other = otherListing(L, true)
			if other then return "switch", other end
		end
		L.unnamed = L.unnamed + 1
		local res = NS.learnAdvance()
		if NS.learning then NS.learning.armed = true end   -- it was let go just now: ready for the next
		return res
	end
	if L.axisDown then
		L.axisDown = false
		local id = NS.learnPrompt()
		if (L.probe or C_BUTTON)[id or ""] then
			L.axisOnly = L.axisOnly + 1
			if L.axisOnly >= NS.AXIS_ONLY_TRIES then
				local other = otherListing(L, false)
				if other then return "switch", other end
			end
		end
		-- A pad with no stick moves an axis only when a button is pressed: a trigger that the
		-- client reads as a trigger axis and names nothing. Said once per button, with the listing.
		if id and NS.kindDef(L.kind).stick == false then
			L.axisAt[id] = L.lastAxis
			if not L.axisSaid then L.axisSaid = true; return "axis", L.lastAxis end
		end
	end
	return nil
end

-- keep what was learnt, under the listing's name, and use it at once
-- the buttons no layout works without: the six under the thumb and the two index fingers
NS.LEARN_CORE = { A = true, B = true, CU = true, CR = true, CD = true, CL = true, Z = true, R = true }

-- The Super Nintendo pad: the D-pad first, since a pad listed twice may give it as a hat (a
-- stick) on one listing and as four buttons on the other, so the first press shows which
-- listing to keep, as the C buttons do on the N64 pad. Then the thumb, the shoulders, Select, Start.
NS.SNES_LEARN_ORDER = { "DU", "DR", "DD", "DL", "B", "Y", "A", "X", "L", "R", "ZL", "ZR", "SELECT", "START" }
NS.SNES_LEARN_CORE = { B = true, Y = true, A = true, X = true, R = true }

local function idset(list) local t = {}; for _, b in ipairs(list) do t[b[1] or b] = true end; return t end
NS.KINDS = {
	n64 = { name = "N64", buttons = NS.BUTTONS, has = idset(NS.BUTTONS), learn = NS.LEARN_ORDER, probe = C_BUTTON,
		core = NS.LEARN_CORE, mods = NS.DEFAULT_MODS, binds = NS.DEFAULT_BINDS, cvars = NS.DEFAULT_CVARS,
		probeText = "C buttons first", coreText = "the six thumb buttons, Z and R", stick = true },
	snes = { name = "Super Nintendo", buttons = NS.SNES_BUTTONS, has = idset(NS.SNES_BUTTONS), learn = NS.SNES_LEARN_ORDER,
		probe = { DU = true, DR = true, DD = true, DL = true }, core = NS.SNES_LEARN_CORE, mods = NS.SNES_MODS,
		binds = NS.SNES_BINDS, cvars = NS.SNES_CVARS, probeText = "D-pad first", coreText = "B, Y, A, X and R", stick = false },
}

-- the same pads under the "class" layout: other layer buttons, bindings and settings
local function variant(base, over)
	local t = {}
	for k, v in pairs(base) do t[k] = v end
	for k, v in pairs(over) do t[k] = v end
	return t
end
NS.CLASS_KINDS = {
	n64 = variant(NS.KINDS.n64, { mods = NS.CLASS_MODS, binds = NS.CLASS_BINDS, cvars = NS.CLASS_CVARS }),
	snes = variant(NS.KINDS.snes, { binds = NS.SNES_CLASS_BINDS }),
}

function NS.learnFinish()
	local L = NS.learning
	NS.learning = nil
	if not L then return nil end
	NS.lastLearn = L
	local db = DB()
	local name = (L.dev and L.dev.name) or "?"
	-- Stopped before those were all asked for: nothing is kept, so the next /n64 setup asks
	-- again. (0.5.0 kept the few it had, switched the pad on with them and never asked again.)
	L.left, L.short = {}, false
	local order, core = L.order or NS.LEARN_ORDER, L.core or NS.LEARN_CORE
	for i = L.i, #order do
		L.left[#L.left + 1] = order[i]
		if core[order[i]] then L.short = true end
	end
	local info = { raw = L.raw, stick = L.stick, same = L.same, named = L.named, unnamed = L.unnamed, doubles = L.doubles,
		axis = L.axisAt, wrongdir = L.wrongdir, at = type(time) == "function" and time() or nil, version = NS.VERSION }
	db.padinfo = db.padinfo or {}
	if L.partial then
		-- a learn of a few buttons: what it read joins the readings kept; the table changes only
		-- when a name came, and only for the buttons asked for
		local old = type(db.padinfo[name]) == "table" and db.padinfo[name] or {}
		local from = { raw = L.raw, stick = L.stick, same = L.same, axis = L.axisAt, wrongdir = L.wrongdir }
		for f, src in pairs(from) do
			old[f] = type(old[f]) == "table" and old[f] or {}
			-- each button asked for again: its new reading replaces the old one, or clears it
			for _, id in ipairs(L.order) do old[f][id] = src[id] end
		end
		old.at, old.version = info.at, info.version
		db.padinfo[name] = old
		if L.named > 0 then
			db.padmaps = db.padmaps or {}
			db.padmaps[name] = L.map
			NS.setPadmap(L.map)
			NS.mapSource = "learnt"
			db.device = name
		end
		return "done", L.named
	end
	if L.short then
		-- its readings are still worth a look (/n64 pad), unless a kept table's own are there
		if not (db.padmaps and db.padmaps[name]) then info.short = true; db.padinfo[name] = info end
		return "done", 0
	end
	if L.named > 0 then
		db.padmaps = db.padmaps or {}
		db.padmaps[name] = L.map
		NS.setPadmap(L.map)
		NS.mapSource = "learnt"
	end
	db.padinfo[name] = info
	if L.named > 0 then db.device = name end   -- the listing this learn settled on is the one kept
	return "done", L.named
end

-- "A=PAD2 B=PAD1 ..." in the order of NS.BUTTONS, for the chat and for a screenshot
function NS.mapLine()
	local parts = {}
	for _, b in ipairs(NS.kindDef().buttons) do
		if NS.padrev[b[1]] then parts[#parts + 1] = NS.PLAIN[b[1]] .. "=" .. NS.padrev[b[1]] end
	end
	return table.concat(parts, " ")
end

-- ---------- what is known, what is missing, and the fix for each (0.6.1) ----------

-- The buttons of this pad with no name in the table. With skipSame, those the last learn
-- found sending another button's signal are left out (asking again would only refuse them).
function NS.missingButtons(skipSame)
	local info = NS.device and N64HUDDB and N64HUDDB.padinfo and N64HUDDB.padinfo[NS.device.name]
	local same = skipSame and type(info) == "table" and info.same or {}
	local out = {}
	for _, id in ipairs(NS.kindDef().learn) do
		if not NS.padrev[id] and not same[id] then out[#out + 1] = id end
	end
	return out
end

-- A D-pad direction kept under another direction's name (the slip of 14 Dec 2026, D-pad
-- right kept as PADDLEFT) is taken out of the table, so the next setup asks for it again.
-- A direction learnt twice that way on purpose (learnPress's second press) is left alone.
-- Returns the directions taken out.
function NS.sanitizeMap()
	local dev = NS.device
	local db = N64HUDDB
	local map = dev and db and db.padmaps and db.padmaps[dev.name]
	if type(map) ~= "table" then return {} end
	local info = db.padinfo and db.padinfo[dev.name]
	local meant = type(info) == "table" and type(info.wrongdir) == "table" and info.wrongdir or {}
	local out = {}
	for key, id in pairs(map) do
		local want = NS.DPAD_NAME[id]
		if want and NS.DPAD_OF[key] and key ~= want and meant[id] ~= key then
			map[key] = nil
			out[#out + 1] = id
		end
	end
	if #out > 0 then table.sort(out); NS.setPadmap(map) end
	return out
end

-- What the chat says at the end of a setup or a learn: what is bound, and for each thing
-- missing, why and the command that fixes it. Never a silent gap.
function NS.summaryLines()
	local lines = {}
	local K = NS.kindDef()
	local list, skipped = NS.resolveBinds()
	lines[#lines + 1] = ("%s pad: %d of %d chords bound, %d of %d buttons known."):format(K.name, #list, #list + #skipped,
		#K.learn - #NS.missingButtons(false), #K.learn)
	local info = NS.device and N64HUDDB and N64HUDDB.padinfo and N64HUDDB.padinfo[NS.device.name]
	info = type(info) == "table" and info or {}
	for _, id in ipairs(NS.missingButtons(false)) do
		local why
		if info.same and info.same[id] then
			why = "sends the same signal as " .. tostring(NS.NAMEOF[info.same[id]] or info.same[id])
		elseif info.axis and info.axis[id] then
			why = "came as an axis (" .. tostring(info.axis[id]) .. "), with no button name"
			local l = tostring(info.axis[id]):match("^d(%d+):")
			if l and NS.device and tostring(NS.device.id) ~= l and not (N64HUDDB and N64HUDDB.allListings) then
				why = why .. " on listing " .. l .. ", which the game is not reading: /n64 pad use all, then /n64 learn " .. id
			end
		else
			why = "not pressed or not read"
		end
		lines[#lines + 1] = ("  %s: %s. /n64 learn %s asks for it again."):format(NS.NAMEOF[id], why, id)
	end
	return lines
end

-- the raw and stick readings of the last learn of a listing, a few buttons to a line
function NS.infoLines(name)
	local info = name and N64HUDDB and N64HUDDB.padinfo and N64HUDDB.padinfo[name]
	local lines = {}
	if type(info) ~= "table" then return lines end
	local parts = {}
	for _, b in ipairs(NS.kindDef().buttons) do
		local id = b[1]
		local r, s = info.raw and info.raw[id], info.stick and info.stick[id]
		if r or s then
			parts[#parts + 1] = NS.PLAIN[id] .. " " .. (r or "-") .. (s and (" (" .. s .. ")") or "")
		end
	end
	for i = 1, #parts, 4 do
		lines[#lines + 1] = table.concat(parts, " | ", i, math.min(i + 3, #parts))
	end
	return lines
end

-- the N64 buttons the last learn of a listing saw only as a stick or raw reading, no name
function NS.unnamedButtons(name)
	local out = {}
	local info = name and N64HUDDB and N64HUDDB.padinfo and N64HUDDB.padinfo[name]
	local map = name and N64HUDDB and N64HUDDB.padmaps and N64HUDDB.padmaps[name]
	if type(info) ~= "table" then return out end
	local named = {}
	for _, id in pairs(map or {}) do named[id] = true end
	for _, b in ipairs(NS.kindDef().buttons) do
		local id = b[1]
		if not named[id] and ((info.raw and info.raw[id]) or (info.stick and info.stick[id])) then out[#out + 1] = NS.NAMEOF[id] end
	end
	return out
end

-- ---------- UI layer (skipped when no WoW API is present) ----------

if type(CreateFrame) == "function" then
	-- Polish 2026-12-12 (P-N1..P-N3, see PR): the indicator is click-through until
	-- /n64 unlock, follows MODIFIER_STATE_CHANGED instead of polling, and sits
	-- quiet (dim) on BASE so it only draws the eye while L or R is held.
	local DEFAULT_POS = { "BOTTOM", "BOTTOM", 0, 190 }
	-- 0.7.0: with nothing held the label is not drawn (it sat at 0.30 as "BASE" up to 0.6.2)
	local QUIET_ALPHA, LIT_ALPHA, FADE_TIME = 0, 1.0, 0.12
	NS.QUIET_ALPHA = QUIET_ALPHA

	local f = CreateFrame("Frame", "N64HUDLayer", UIParent)
	NS.frame = f
	f:SetWidth(96); f:SetHeight(34)
	f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	-- P-N1: locked (click-through) by default. 0.4 took every click on a 96x26
	-- box right above the action bars, in the middle of the game world.
	f:EnableMouse(false)
	f:SetScript("OnDragStart", function(self) if NS.unlocked then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local p, _, rp, x, y = self:GetPoint()
		DB().pos = { p, rp, x, y }
	end)
	-- No plate behind the label, as no part of the HUD has a solid panel behind it;
	-- the label's dark outline carries it. A faint one shows only while the indicator is
	-- unlocked, so there is something to see and drag.
	function NS.plateAlpha() return NS.unlocked and 0.25 or 0 end
	if f.SetBackdrop then
		pcall(f.SetBackdrop, f, { bgFile = "Interface\\Buttons\\WHITE8X8" })
		pcall(f.SetBackdropColor, f, 0, 0, 0, NS.plateAlpha())
	end

	local label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	label:SetPoint("CENTER"); label:SetText("BASE")
	-- GameFontNormalLarge is 16 units with a shadow and NO outline. This label is the only
	-- modal thing on screen -- which ability set the buttons will fire -- and it is
	-- colour-coded type. Measured over bright terrain through the 0.45 plate: "L+R"
	-- #d973ff is 2.07:1 and "R" #ff8c33 is 2.39:1 against a 4.55 body target. Raising the
	-- plate to 0.60 only reaches 3.21:1, so the plate is not the fix; a dark outline is.
	-- 22 units also clears the ~18 px couch floor: at UI scale 0.68 on 1080p one unit is
	-- 0.956 physical pixels, so the old 16 rendered at 15.3.
	do
		-- 0.4.1: GetFont itself is wrapped too (the failure policy above); 0.4's
		-- 28 Nov edit called it bare, which also crashed the test harness.
		local okFont, path, _, flags = pcall(label.GetFont, label)
		if okFont and path then
			NS.gameFont = path
			if not pcall(label.SetFont, label, path, NS.LABEL_SIZE, "OUTLINE") then
				pcall(label.SetFont, label, path, NS.LABEL_SIZE, flags or "")
			end
			-- a shadow under the outline: the outline carries the contrast, the shadow gives
			-- the glyph an edge against terrain whose luminance happens to match the outline
			pcall(label.SetShadowColor, label, 0, 0, 0, 0.9)
			pcall(label.SetShadowOffset, label, 1, -1)
		end
	end
	NS.label = label

	-- 0.7.0: ElvUI's font once ElvUI has it (its media is not there yet when this file loads);
	-- asked again at each login and reload, so a font changed in ElvUI is followed
	function NS.dressLabel()
		local font = NS.labelFont() or NS.gameFont
		if not font then return false end
		if not pcall(label.SetFont, label, font, NS.LABEL_SIZE, "OUTLINE") then return false end
		NS.labelFontNow = font
		return true
	end

	local function say(m) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("N64HUD: " .. m) end end
	NS.say = say

	function NS.setUnlocked(on)
		NS.unlocked = on and true or false
		pcall(f.EnableMouse, f, NS.unlocked)
		if f.SetBackdropColor then pcall(f.SetBackdropColor, f, 0, 0, 0, NS.plateAlpha()) end
	end

	function NS.resetPosition()
		f:ClearAllPoints()
		pcall(f.SetPoint, f, DEFAULT_POS[1], UIParent, DEFAULT_POS[2], DEFAULT_POS[3], DEFAULT_POS[4])
		if N64HUDDB then N64HUDDB.pos = nil end
	end

	-- P-N3: alpha tween. The OnUpdate exists only while a fade runs (~7 frames),
	-- then removes itself; nothing ticks while the layer is steady.
	local fader = CreateFrame("Frame")
	NS.fader = fader
	local fromA, toA, t = 1, 1, 0
	local function FadeStep(self, e)
		t = t + (e or 0)
		local k = t >= FADE_TIME and 1 or t / FADE_TIME
		pcall(f.SetAlpha, f, fromA + (toA - fromA) * k)
		if k >= 1 then self:SetScript("OnUpdate", nil) end
	end
	local function FadeTo(a)
		local cur = (f.GetAlpha and select(2, pcall(f.GetAlpha, f))) or toA
		if type(cur) ~= "number" then cur = toA end
		if math.abs(cur - a) < 0.01 then
			-- already there: also cancel a fade still heading elsewhere
			fader:SetScript("OnUpdate", nil); toA = a
			pcall(f.SetAlpha, f, a); return
		end
		fromA, toA, t = cur, a, 0
		fader:SetScript("OnUpdate", FadeStep)
	end

	function NS.quietOn()
		return not (N64HUDDB and N64HUDDB.quiet == false)
	end

	local function down(fn)
		if type(fn) ~= "function" then return false end
		local ok, v = pcall(fn)
		return ok and v and true or false
	end

	-- An alert (pad lost, pad low, a learn prompt) takes the plate over until it ends.
	NS.alert = nil

	local last = nil
	-- P-N2: one refresh per modifier change instead of a 12.5 Hz poll.
	function NS.refreshLayer(force)
		local s, c, a, m = down(IsShiftKeyDown), down(IsControlKeyDown), down(IsAltKeyDown), down(IsMetaKeyDown)
		NS.typing = false
		if type(GetCurrentKeyBoardFocus) == "function" then
			local ok, box = pcall(GetCurrentKeyBoardFocus)
			NS.typing = ok and box ~= nil
		end
		local state = NS.layerState(s, c, a, m)
		pcall(NS.spotlight, NS.modKey({ SHIFT = s, CTRL = c, ALT = a }))
		local shown = NS.alert or state
		if shown == last and not force then return state end
		last = shown
		label:SetText(shown)
		local col = NS.alert and NS.COLOR.ALERT or (NS.classColor())
		label:SetTextColor(col[1], col[2], col[3])
		FadeTo((not NS.alert and state == "BASE" and NS.quietOn() and not NS.unlocked) and QUIET_ALPHA or LIT_ALPHA)
		return state
	end

	local alertTimer = CreateFrame("Frame")
	NS.alertTimer = alertTimer
	local alertLeft = 0
	local function AlertTick(_, e)
		alertLeft = alertLeft - (e or 0)
		if alertLeft <= 0 then NS.clearAlert() end
	end
	-- seconds = nil keeps it up until NS.clearAlert(). An alert shows even when the indicator is hidden.
	function NS.setAlert(text, seconds)
		NS.alert = text
		if seconds then
			alertLeft = seconds
			alertTimer:SetScript("OnUpdate", AlertTick)
		else
			alertTimer:SetScript("OnUpdate", nil)
		end
		pcall(f.Show, f)
		NS.refreshLayer(true)
	end
	function NS.clearAlert()
		alertTimer:SetScript("OnUpdate", nil)
		NS.alert = nil
		if DB().hidden then pcall(f.Hide, f) end
		NS.refreshLayer(true)
	end

	local mod = CreateFrame("Frame")
	NS.modFrame = mod
	local evOk = pcall(mod.RegisterEvent, mod, "MODIFIER_STATE_CHANGED")
	if evOk then
		-- 0.7.0: with a pad in use the label also says WHO holds the modifier, read from the pad's
		-- raw state, and that state may still be a frame behind the game's event. One second look a
		-- moment later settles it (R against CTRL); with no pad there is nothing to look at again.
		local again = CreateFrame("Frame")
		NS.modAgain = again
		local wait = 0
		local function Again(self, e)
			wait = wait - (e or 0)
			if wait > 0 then return end
			self:SetScript("OnUpdate", nil)
			NS.refreshLayer()
		end
		mod:SetScript("OnEvent", function()
			NS.refreshLayer()
			if NS.padPresent and next(NS.padmap) then
				wait = 0.1
				again:SetScript("OnUpdate", Again)
			end
		end)
	else
		-- fallback for a client without the event: the 0.4 poll
		local elapsed = 0
		f:SetScript("OnUpdate", function(_, e)
			elapsed = elapsed + (e or 0)
			if elapsed < 0.08 then return end
			elapsed = 0
			NS.refreshLayer()
		end)
	end
	NS.modEvent = evOk
	f:SetScript("OnShow", function() NS.refreshLayer(true) end)

	local timer = CreateFrame("Frame")
	local pendingT = 0
	local function Tick(self, e)
		pendingT = pendingT + (e or 0)
		if pendingT > 1.5 then self:SetScript("OnUpdate", nil); pcall(NS.relabel) end
	end
	NS.timer = timer
	local function relabelSoon()
		pendingT = 0
		timer:SetScript("OnUpdate", Tick)
	end

	-- ----- the pad: connect, disconnect, battery -----

	local function describe(ok, r)
		if not ok then return tostring(r) end
		local d = r.device
		local s = ("pad \"%s\" (%s, %d listing(s) in all): %d setting(s) changed, %d button(s) newly bound"):format(tostring(d.name),
			(DB().allListings and not NS.otherPad(d)) and "every listing read" or ("listing " .. tostring(d.id) .. " read"), r.devices, r.settings, r.bound)
		if DB().allListings and NS.otherPad(d) then s = s .. ". Another pad is connected, so only this one is read: each would fire the other's bindings" end
		if not r.known then s = s .. ". This pad's buttons are not known yet: /n64 setup asks for them" end
		if #r.missing > 0 then s = s .. ". Not on this client: " .. table.concat(r.missing, ", ") end
		return s
	end
	NS.describe = describe

	-- one pass a moment after the last pad event: a pad listed twice sends two events
	local padTimer = CreateFrame("Frame")
	NS.padTimer = padTimer
	local padWait, padSay = 0, false
	local hinted = false
	local function PadTick(self, e)
		padWait = padWait - (e or 0)
		if padWait > 0 then return end
		self:SetScript("OnUpdate", nil)
		local was = NS.padPresent
		pcall(NS.editRemember)
		local ok, res = pcall(NS.sync)
		if ok and res == "settings on" then
			for _, line in ipairs(NS.schemeNotice() or {}) do say(line) end
		end
		if ok and padSay then
			if NS.padPresent and not was then
				NS.setAlert("PAD ON", 2)
				say("controller connected" .. (NS.device and (": " .. tostring(NS.device.name)) or "") .. ", " .. NS.kindDef().name .. " pad (" .. tostring(res) .. ").")
				if DB().auto and next(NS.padmap) == nil then
					say("this pad's buttons are not known yet: /n64 setup asks for them (" .. #NS.kindDef().learn .. " presses).")
				end
			elseif was and NS.padPresent == false then
				NS.setAlert("PAD LOST", 8)
				say("controller disconnected (" .. tostring(res) .. ").")
				if type(PlaySound) == "function" and type(SOUNDKIT) == "table" and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING) end
			end
		end
		if ok and NS.padPresent and DB().auto == nil and not hinted then
			hinted = true
			say("a controller is connected (" .. NS.kindDef().name .. " pad). /n64 setup puts it on your bars (" .. #NS.kindDef().learn .. " presses the first time); /n64 undo takes it all off.")
		end
		pcall(NS.relabel)
		NS.refreshLayer(true)
	end
	function NS.padChanged(announce, delay)
		padWait, padSay = delay or 1.0, announce and true or false
		padTimer:SetScript("OnUpdate", PadTick)
	end

	-- ----- learn mode -----

	local cap = CreateFrame("Frame", "N64HUDLearn", UIParent)
	NS.capFrame = cap
	local LEARN_IDLE, POLL = 30, 0.05
	local pollT = 0

	local function learnShow()
		local _, name = NS.learnPrompt()
		if name then NS.setAlert("PRESS " .. name:upper()) end
	end

	local function capture(on)
		pcall(cap.EnableGamePadButton, cap, on)
		pcall(cap.EnableGamePadStick, cap, on)
	end

	-- the learn is over (NS.learnFinish has run): say what came of it, then carry on with the setup
	local function learnEnd(why)
		capture(false)
		pcall(cap.SetScript, cap, "OnGamePadButtonDown", nil)
		pcall(cap.SetScript, cap, "OnGamePadStick", nil)
		cap:SetScript("OnUpdate", nil)
		NS.clearAlert()
		local L = NS.lastLearn or {}
		local name = L.dev and L.dev.name
		local named, unnamed = L.named or 0, L.unnamed or 0
		if L.short then
			say("learn ended" .. (why and (" (" .. why .. ")") or "") .. ". It stopped before " .. NS.kindDef(L.kind).coreText .. " were all asked for, so nothing is kept"
				.. (next(NS.padmap) and " and the earlier table stays" or "") .. ". /n64 setup asks again from the first button.")
			pcall(NS.relabel)
			NS.refreshLayer(true)
			return
		end
		say("learn ended" .. (why and (" (" .. why .. ")") or "") .. ". " .. ((named > 0 or L.partial) and ("This pad: " .. NS.mapLine()) or "No button name was recorded."))
		if named > 0 and #(L.left or {}) > 0 then
			local t = {}
			for _, id in ipairs(L.left) do t[#t + 1] = NS.NAMEOF[id] end
			say(table.concat(t, ", ") .. (#t == 1 and " was not pressed, so it has" or " were not pressed, so they have") .. " no action yet. /n64 learn asks for every button again.")
		end
		if L.partial then
			-- the rest is the summary's
		elseif named == 0 and unnamed > 0 then
			say("the game sees presses on this listing but gives them no names. Try the other one: /n64 pad lists them, /n64 pad use N keeps one, then /n64 setup.")
		elseif named == 0 then
			say("no press reached the addon. If the pad is on, the game may only hear it through its own Gamepad interface: /n64 ui game, then /n64 setup.")
		end
		if (L.doubles or 0) > 0 then say(("%d press(es) arrived twice: the pad is still read from two listings."):format(L.doubles)) end
		local lost = NS.unnamedButtons(name)
		if #lost > 0 and named > 0 then
			say(table.concat(lost, ", ") .. " reached the game without a button name, so they cannot be bound yet. A screenshot of /n64 pad shows what is needed to fix that.")
		end
		if L.thenSetup and (named > 0 or L.partial) then
			local ok, res = NS.applyPad()
			say((ok and "on: " or "not done: ") .. describe(ok, res))
			if ok then say("from now on this happens when a pad connects, and is put back when it leaves. /n64 undo takes it all off.") end
			if ok then for _, line in ipairs(NS.schemeNotice() or {}) do say(line) end end
		end
		for _, line in ipairs(NS.summaryLines()) do say(line) end
		pcall(NS.relabel)
		NS.refreshLayer(true)
	end

	local function learnStep(res, other, button, asked)
		if res == "dup" then
			say(tostring(button) .. " is already " .. tostring(NS.NAMEOF[other]) .. ". If you did press " .. tostring(asked or "the button asked for")
				.. ", press it once more and it is left out; else press the button asked for, or /n64 learn skip.")
		elseif res == "wrongdir" then
			say("that press reads as " .. tostring(NS.NAMEOF[other]) .. " (" .. tostring(button) .. "), not " .. tostring(asked)
				.. ". Press " .. tostring(asked) .. " straight, away from the diagonals. Pressing the same again keeps it as " .. tostring(asked) .. ".")
		elseif res == "axis" then
			local l = tostring(other):match("^d(%d+):")
			local mine = NS.learning and NS.learning.dev and tostring(NS.learning.dev.id)
			say(tostring(asked) .. " moved an axis (" .. tostring(other) .. "), not a button, and the game gave it no button name"
				.. ((l and mine and l ~= mine and not DB().allListings) and (": that is listing " .. l .. ", which the game is not reading. /n64 learn skip, then /n64 pad use all and /n64 learn " .. tostring(NS.learnPrompt() or "")) or ". Press it once more, or /n64 learn skip.") .. ".")
		elseif res == "same" then
			say(tostring(asked or "that button") .. " sends the same signal as " .. tostring(NS.NAMEOF[other]) .. " on this pad, so it gets no action of its own. If you pressed " .. tostring(NS.NAMEOF[other]) .. " by mistake, /n64 learn " .. tostring(NS.lastAsked or "") .. " asks again.")
			if NS.learning then learnShow() else learnEnd() end
		elseif res == "switch" then
			local from = NS.learning and NS.learning.dev and NS.learning.dev.name
			if NS.learnSwitch(other) then
				say("\"" .. tostring(from) .. "\" does not read that button as a button, and \"" .. tostring(other.name)
					.. "\" does. Keeping that listing: the asking starts again from the first button.")
				learnShow()
			else
				NS.learnStop("the other listing could not be used")
			end
		elseif res == "done" then
			learnEnd()
		elseif res == "next" then
			learnShow()
		end
	end

	function NS.learnStop(why)
		if not NS.learning then return end
		NS.learnFinish()
		learnEnd(why)
	end

	local function LearnTick(_, e)
		local L = NS.learning
		if not L then return end
		L.idle = L.idle + (e or 0)
		if L.idle > LEARN_IDLE then NS.learnStop("no press for " .. LEARN_IDLE .. " seconds"); return end
		pollT = pollT + (e or 0)
		if pollT >= POLL then
			pollT = 0
			learnStep(NS.learnPoll())
		end
	end

	-- ----- /n64 test: what the game reads, press by press, nothing learnt or bound -----
	-- The pad's presses go to this frame while the test runs, so a bound button fires nothing.
	-- A press with a name says the name, the button it is learnt as and what it is bound to; an
	-- axis that moves with no name (a trigger read as a trigger axis) says which listing and axis.
	local TEST_IDLE = 60
	local testT, testIdle, testBase, testAxis = 0, 0, nil, nil
	local function TestTick(_, e)
		testIdle = testIdle + (e or 0)
		if testIdle > TEST_IDLE then NS.testStop("no press for " .. TEST_IDLE .. " seconds"); return end
		testT = testT + (e or 0)
		if testT < POLL or not testBase then return end
		testT = 0
		local diff = NS.rawDiff(testBase, NS.rawSnapshot())
		local axes = {}
		for _, d in ipairs(diff) do if d:match(":a%d+[+-]$") then axes[#axes + 1] = d end end
		if #axes > 0 then
			testIdle = 0
			testAxis = (testAxis and #testAxis >= #table.concat(axes, " ")) and testAxis or table.concat(axes, " ")
		elseif testAxis then
			say("test: an axis moved, " .. testAxis .. " (listing:axis). If no button name came with it, the game reads that press as an axis only.")
			testAxis = nil
		end
	end
	function NS.testStop(why)
		if not NS.testing then return end
		NS.testing = false
		capture(false)
		pcall(cap.SetScript, cap, "OnGamePadButtonDown", nil)
		cap:SetScript("OnUpdate", nil)
		NS.clearAlert()
		say("test ended" .. (why and (" (" .. why .. ")") or "") .. ". The pad's buttons do what they are bound to again.")
	end
	function NS.testBegin()
		if NS.learning then say("a learn is running: /n64 learn stop first."); return false end
		if inCombat() then say("not in a fight: the pad's buttons fire nothing while the test runs."); return false end
		if NS.picking then NS.pickStop() end
		NS.testing = true
		testIdle, testT, testAxis, testBase = 0, 0, nil, NS.rawSnapshot()
		capture(true)
		pcall(cap.SetScript, cap, "OnGamePadButtonDown", function(_, button)
			testIdle = 0
			button = tostring(button):upper()
			local id = NS.padmap[button]
			local act = bindingOf(button)
			say(("test: %s, learnt as %s, bound to %s."):format(button, id and NS.NAMEOF[id] or "nothing",
				(act and act ~= "") and act or "nothing"))
		end)
		cap:SetScript("OnUpdate", TestTick)
		NS.setAlert("TEST")
		say("test: press any button, one at a time. The chat says what the game reads. /n64 test stop ends it (it ends by itself after " .. TEST_IDLE .. " seconds without a press).")
		return true
	end

	-- ----- 0.8.0, /n64 pick: point at a spell, an item or a bar button, press a pad button -----
	-- The pad's presses go to this frame while it runs, as in /n64 test, so a press binds and fires
	-- nothing. A layer button held with it (R, ZR) puts the pick on that row: read from the
	-- modifier it holds, from the pad's raw state and from its own press, whichever the client gives.
	local PICK_IDLE = 60
	local pickIdle, pickHeld, pickUps = 0, {}, false
	local function PickTick(_, e)
		pickIdle = pickIdle + (e or 0)
		if pickIdle > PICK_IDLE then NS.pickStop("no press for " .. PICK_IDLE .. " seconds") end
	end
	local function keyDown(mod)
		local f = (mod == "CTRL" and IsControlKeyDown) or (mod == "ALT" and IsAltKeyDown) or (mod == "SHIFT" and IsShiftKeyDown) or nil
		if type(f) ~= "function" then return false end
		local ok, v = pcall(f)
		return ok and (v == true or v == 1)
	end
	-- put a changed pick on the pad: at once when the pad is on, after the fight when one is on
	function NS.pickApply()
		local db = DB()
		if not (db.auto and NS.padPresent) then return "/n64 setup applies it." end
		local ok, res = NS.applyPad()
		pcall(NS.relabel)
		if ok then return "It is on now." end
		return "Not on yet: " .. tostring(NS.describe and NS.describe(ok, res) or res) .. "."
	end
	function NS.pickStop(why)
		if not NS.picking then return end
		NS.picking = false
		capture(false)
		pcall(cap.SetScript, cap, "OnGamePadButtonDown", nil)
		pcall(cap.SetScript, cap, "OnGamePadButtonUp", nil)
		cap:SetScript("OnUpdate", nil)
		NS.clearAlert()
		pickHeld = {}
		say("pick ended" .. (why and (" (" .. why .. ")") or "") .. ". The pad's buttons do what they are bound to again. /n64 pick list shows this character's picks.")
	end
	function NS.pickPress(button)
		pickIdle = 0
		button = tostring(button):upper()
		local id = NS.padmap[button]
		if not id then say("pick: the game calls that button " .. button .. ", which was never learnt. /n64 learn asks for it."); return false end
		local mods, rowOf = NS.mods(), {}
		for mod, b in pairs(mods) do if NS.layerLive(mod) then rowOf[b] = mod end end
		if rowOf[id] then pickHeld[id] = true; return false end      -- a layer button: held, it names the row
		-- Is the row's button down? The modifier it holds says yes; else the pad's raw state says yes
		-- or no; only when that cannot be read, its own press seen here and not yet let go (and only
		-- on a client that also tells when a button is let go, or one press would hold the row for good).
		local parts = {}
		for _, mod in ipairs({ "ALT", "CTRL", "SHIFT" }) do
			local b = mods[mod]
			if b and rowOf[b] then
				local down = keyDown(mod)
				if not down then
					local raw = NS.padHolds(mod)
					if raw ~= nil then down = raw == true else down = pickUps and pickHeld[b] == true end
				end
				if down then parts[#parts + 1] = b end
			end
		end
		parts[#parts + 1] = id
		local chord = table.concat(parts, "+")
		local kind, name = NS.hoverTarget()
		if not kind then
			say("pick: " .. (name or "point the mouse at a spell in your spellbook, an item in a bag or a button of your bars, then press the pad button") .. ".")
			return false
		end
		local ok, res = NS.pickSet(chord, kind, name)
		if not ok then say("pick: " .. NS.chordText(chord) .. " not changed: " .. tostring(res) .. "."); return false end
		say(("pick: %s now %s %s, on this character only. %s"):format(NS.chordText(chord),
			kind == "item" and "uses" or (kind == "macro" and "runs the macro" or "casts"), res, NS.pickApply()))
		return true
	end
	function NS.pickBegin()
		if NS.learning then say("a learn is running: /n64 learn stop first."); return false end
		if inCombat() then say("not in a fight: the game changes no binding during one."); return false end
		if not (NS.padPresent and next(NS.padmap)) then say("no learnt pad is connected: /n64 setup first. By name it works without one: /n64 pick B=Smite."); return false end
		if not NS.charKey() then say("the game does not give this character's name yet: try again in a moment."); return false end
		if NS.testing then NS.testStop() end
		NS.picking = true
		pickIdle, pickHeld = 0, {}
		capture(true)
		local got = pcall(cap.SetScript, cap, "OnGamePadButtonDown", function(_, button) NS.pickPress(button) end)
		pickUps = pcall(cap.SetScript, cap, "OnGamePadButtonUp", function(_, button)
			local id = NS.padmap[tostring(button):upper()]
			if id then pickHeld[id] = nil end
		end)
		cap:SetScript("OnUpdate", PickTick)
		NS.setAlert("PICK")
		local rows = {}
		for _, mod in ipairs({ "CTRL", "ALT", "SHIFT" }) do
			local b = NS.mods()[mod]
			if b and NS.layerLive(mod) then rows[#rows + 1] = NS.NAMEOF[b] or b end
		end
		say("pick: point the mouse at a spell, an item or a bar button, then press the pad button that should have it"
			.. (#rows > 0 and (" (hold " .. table.concat(rows, " or ") .. " with it for that row)") or "")
			.. ". It is kept for this character only. /n64 pick stop ends it, and so do " .. PICK_IDLE .. " seconds without a press."
			.. (got and "" or " This client would not hand pad buttons to an addon: use /n64 pick B=Name."))
		return true
	end

	function NS.learnBegin(thenSetup, only)
		if NS.testing then NS.testStop() end
		if NS.picking then NS.pickStop() end
		local ok, why = NS.learnStart(thenSetup, nil, only)
		if not ok then say(why); return false end
		capture(true)
		local got = pcall(cap.SetScript, cap, "OnGamePadButtonDown", function(_, button)
			local _, asked = NS.learnPrompt()
			local res, other = NS.learnPress(button)
			learnStep(res, other, button, asked)
		end)
		pcall(cap.SetScript, cap, "OnGamePadStick", function(_, stick, x, y) NS.learnStick(stick, x, y) end)
		pollT = 0
		cap:SetScript("OnUpdate", LearnTick)
		local K = NS.kindDef()
		local L = NS.learning
		if L.partial then
			local t = {}
			for _, id in ipairs(L.order) do t[#t + 1] = NS.NAMEOF[id] end
			say(K.name .. " pad: asking for " .. table.concat(t, ", ") .. " only; the other buttons stay as learnt. /n64 learn skip passes one, /n64 learn stop ends it and keeps what is known."
				.. (got and "" or " This client would not hand pad buttons to an addon."))
			learnShow()
			return true
		end
		say(K.name .. " pad: press each button as the plate asks, " .. #K.learn .. " in all, " .. K.probeText .. (K.name == "N64" and ", and keep off the stick." or ".")
			.. " /n64 learn skip for a button that does nothing, /n64 learn stop to end early."
			.. (got and "" or " This client would not hand pad buttons to an addon."))
		learnShow()
		return true
	end

	local padEv = CreateFrame("Frame")
	NS.padFrame = padEv
	NS.padEvents = {}
	for _, e in ipairs({ "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_POWER_CHANGED", "GAME_PAD_ACTIVE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELLS_CHANGED", "UPDATE_MACROS" }) do
		NS.padEvents[e] = pcall(padEv.RegisterEvent, padEv, e)
	end
	padEv:SetScript("OnEvent", function(_, event, a1)
		if event == "GAME_PAD_CONNECTED" or event == "GAME_PAD_DISCONNECTED" then
			NS.padChanged(true)
		elseif event == "GAME_PAD_POWER_CHANGED" then
			-- 0 critical, 1 low (Enum.GamePadPowerLevel); say it once per drop
			if type(a1) == "number" and a1 <= 1 and NS.lastPower ~= a1 then
				NS.setAlert("PAD LOW", 6)
				say("controller battery " .. (a1 == 0 and "critical" or "low") .. ".")
			end
			NS.lastPower = a1
		elseif event == "GAME_PAD_ACTIVE_CHANGED" then
			relabelSoon()
		elseif event == "PLAYER_REGEN_DISABLED" then
			if NS.learning then NS.learnStop("a fight started") end
			if NS.testing then NS.testStop("a fight started") end
			if NS.picking then NS.pickStop("a fight started") end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if NS.pending then NS.padChanged(false, 0.2) end
			if NS.styleLeft then NS.styleSoon() end
		elseif event == "SPELLS_CHANGED" or event == "UPDATE_MACROS" then
			-- a spell was trained, the spellbook arrived after the login, or a macro a button waits for
			-- (the paladin's Bless) was made: under the "class" layout a button may have a spell now.
			-- Only when the list really changed, and never during a learn.
			-- (0.8.0: under the "bars" layout too, where a pick is the only thing a spellbook or macro change can move)
			if DB().auto and NS.padPresent and NS.lastPlanSig ~= nil and not NS.learning and not NS.testing then
				local ok, sig = pcall(NS.planSig)
				if ok and sig ~= NS.lastPlanSig then NS.padChanged(false, 1.5) end
			end
		end
	end)

	-- ----- the game's Gamepad interface going on or off, and the Edit Mode layout -----
	local styleEv = CreateFrame("Frame")
	NS.styleFrame = styleEv
	NS.styleEvents = {}
	for _, e in ipairs({ "INPUT_DEVICE_INTERFACE_TRANSITION", "EDIT_MODE_LAYOUTS_UPDATED" }) do
		NS.styleEvents[e] = pcall(styleEv.RegisterEvent, styleEv, e)
	end
	local styleTimer = CreateFrame("Frame")
	NS.styleTimer = styleTimer
	local styleWait = 0
	local function StyleTick(self, e)
		styleWait = styleWait - (e or 0)
		if styleWait > 0 then return end
		self:SetScript("OnUpdate", nil)
		local ok, lines = pcall(NS.styleSettle)
		if ok then for _, line in ipairs(lines) do say(line) end end
		pcall(NS.relabel)
	end
	function NS.styleSoon()
		styleWait = 0.5
		styleTimer:SetScript("OnUpdate", StyleTick)
	end
	styleEv:SetScript("OnEvent", function(_, event, new, old)
		if event == "INPUT_DEVICE_INTERFACE_TRANSITION" then
			pcall(NS.styleChanged, new, old)
			NS.styleSoon()
		else
			pcall(NS.editRemember)
		end
	end)

	-- ----- login, bindings, bars -----

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("UPDATE_BINDINGS")
	ev:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" then
			if N64HUDDB and N64HUDDB.pos then
				local p, rp, x, y = unpack(N64HUDDB.pos)
				f:ClearAllPoints(); pcall(f.SetPoint, f, p, UIParent, rp, x, y)
			end
			if N64HUDDB and N64HUDDB.hidden then f:Hide() end
			if N64HUDDB and N64HUDDB.layout then NS.setLayout(N64HUDDB.layout) end
			NS.setUnlocked(false)
			pcall(NS.dressLabel)
			NS.refreshLayer(true)
			if NS.styleSeen == nil then NS.styleSeen = tonumber(getcvar("InputDeviceInterfaceStyle")) end
			-- the pad may have been connected or pulled while logged out
			NS.padChanged(false, 2.0)
		end
		-- ElvUI builds its bars after login: wait, then relabel once. One timer frame
		-- for the whole session: these events fire often, and a frame made per event
		-- is never freed by the client.
		relabelSoon()
	end)

	local HELP = "/n64 = toggle indicator | show | hide | lock | unlock | reset | quiet on|off | setup | undo | auto on|off | pad | pad use N|auto | learn | bind | mods | ui own|game | set | labels | spot on|off | layout pve|pvp | relabel | status | kind snes|n64|auto | test | setup new | learn ZR | pad use all | scheme class|bars | spells | help (/snes = /n64)"
	local function report(s, r, l)
		say(("scanned %d buttons, %d now show a glyph (%d changed this pass)."):format(s, l, r))
		if s == 0 then
			say("ZERO buttons found -- no known bar name matched this client. Report this.")
		elseif l == 0 then
			if NS.labelMode() == "pad" then
				say("ZERO labelled -- " .. ((not NS.padPresent) and "no pad is connected." or (next(NS.padmap) == nil) and "this pad's buttons are not known yet: /n64 setup." or "no pad button is bound to a bar button yet: /n64 setup."))
			elseif NS.labelMode() == "keys" then
				say("ZERO labelled -- no hotkey on those bars is a controller key in layout " .. NS.layout .. ".")
			end
		end
	end

	local SHOWN_CVARS = { "GamePadEnable", "GamePadSingleActiveID", "InputDeviceInterfaceStyle", "softTargetEnemy",
		"GamePadEmulateShift", "GamePadEmulateCtrl", "GamePadEmulateAlt", "GamepadCameraFollowOnStick",
		"GamePadFaceMovementMaxAngle", "GamePadFaceMovementMaxAngleCombat" }

	local function padReport()
		local devs, can = NS.padDevices()
		if not can then say("this client has no pad interface (C_GamePad)."); return end
		local db = DB()
		say(("%d pad listing(s)%s. Active %s, combined %s."):format(#devs, #devs > 1 and " (one controller can be listed twice)" or "",
			tostring(gp("GetActiveDeviceID")), tostring(gp("GetCombinedDeviceID"))))
		local pick = NS.pickDevice(devs, db.device)
		for _, d in ipairs(devs) do
			say(("  %s%s: \"%s\", %s buttons, %s axes, labels %s, vendor %s product %s"):format(pick and d.id == pick.id and "> " or "  ", tostring(d.id), tostring(d.name),
				tostring(d.buttons or "?"), tostring(d.axes or "?"), tostring(d.style or "none"), tostring(d.vendor or "?"), tostring(d.product or "?")))
		end
		local other = pick and NS.otherPad(pick, devs)
		say("  the game reads: " .. ((db.allListings and not other) and "every listing (/n64 pad use all)" or ("listing " .. tostring(pick and pick.id or "?") .. " only"))
			.. ((db.allListings and other) and (": \"" .. tostring(other.name) .. "\" is connected too, so /n64 pad use all waits until only one pad is") or ""))
		local line = {}
		for _, n in ipairs(SHOWN_CVARS) do line[#line + 1] = n .. "=" .. tostring(getcvar(n)) end
		local settings = table.concat(line, " ")
		say("  settings: " .. settings)
		if pick then
			local k, how = NS.kindOf(pick)
			say("  kind: " .. NS.kindDef(k).name .. " pad (" .. (how == "set" and "set by /n64 kind" or how == "seen" and "read from the listing" or "nothing tells, N64 assumed") .. ")")
		end
		local map = NS.mapLine()
		say("  buttons (" .. tostring(NS.mapSource or "not known") .. "): " .. (map ~= "" and map or "none: /n64 setup"))
		if NS.dpadAssumed then
			local t = {}
			for _, id in ipairs(NS.dpadAssumed) do t[#t + 1] = NS.NAMEOF[id] end
			say("  " .. table.concat(t, ", ") .. ": no press was kept for " .. (#t == 1 and "it" or "them") .. ", so the game's own name for that direction is used. /n64 learn DU DR DD DL asks for the D-pad again.")
		end
		say("  layout: " .. NS.scheme() .. " (/n64 scheme class|bars); the game's Gamepad interface is " .. ((getcvar("InputDeviceInterfaceStyle") == tostring(enumValue("InputDeviceInterfaceType", "Gamepad") or 1)) and "on" or "off") .. ".")
		local raw = NS.infoLines(pick and pick.name)
		for _, l in ipairs(raw) do say("  raw: " .. l) end
		local list, skipped = NS.resolveBinds()
		say(("  bindings: %d of %d can be bound; automatic switching %s; pad settings on: %s."):format(#list, #list + #skipped,
			db.auto and "on" or "off", (type(db.saved) == "table" and db.saved.on) and "yes" or "no"))
		db.report = { at = type(time) == "function" and time() or nil, version = NS.VERSION, devices = devs, map = map, settings = settings, raw = raw }
	end

	local function listBinds()
		local list, skipped = NS.resolveBinds()
		for _, b in ipairs(list) do
			say(("  %-8s %s -> %s%s"):format(b.chord, b.key, b.command, b.pick and " (your pick, this character only)"
				or ((not b.cast and b.from ~= b.command) and (" (what " .. tostring(b.from) .. " does)") or "")))
		end
		for _, s in ipairs(skipped) do say(("  %-8s not bound: %s"):format(s.chord, s.why)) end
		say(("%d can be bound, %d cannot. /n64 bind Z+A SHIFT-1 copies a key, /n64 bind L JUMP names a command, /n64 bind reset."):format(#list, #skipped))
	end

	SLASH_N64HUD1 = "/n64"
	SLASH_N64HUD2 = "/snes"
	SlashCmdList["N64HUD"] = function(msg)
		local db = DB()
		local raw = (msg or ""):match("^%s*(.-)%s*$")
		local cmd, arg, arg2 = raw:lower():match("^(%S*)%s*(%S*)%s*(.-)$")
		local _, rawArg, rawArg2 = raw:match("^(%S*)%s*(%S*)%s*(.-)$")
		if cmd == "" then
			if f:IsShown() then f:Hide(); db.hidden = true else f:Show(); db.hidden = false end
		elseif cmd == "show" then
			f:Show(); db.hidden = false
		elseif cmd == "hide" then
			f:Hide(); db.hidden = true
		elseif cmd == "layout" then
			if NS.setLayout(arg) then
				db.layout = arg
				say("layout set to " .. arg .. ".")
				report(NS.relabel())
			else
				say("unknown layout '" .. tostring(arg) .. "' (use pve or pvp).")
			end
		elseif cmd == "unlock" then
			NS.setUnlocked(true); f:Show(); db.hidden = false
			NS.refreshLayer(true)
			say("unlocked: drag the indicator, then /n64 lock. It ignores clicks while locked.")
		elseif cmd == "lock" then
			NS.setUnlocked(false)
			NS.refreshLayer(true)
			say("locked: clicks pass through to the game.")
		elseif cmd == "reset" then
			NS.resetPosition()
			say("indicator back to its default place above the action bars.")
		elseif cmd == "quiet" then
			if arg == "on" or arg == "off" then
				db.quiet = (arg == "on")
				NS.refreshLayer(true)
				say("quiet BASE " .. arg .. (arg == "on" and ": the indicator dims until a layer button or a modifier key is held." or ": the indicator stays fully lit."))
			else
				say("quiet BASE is " .. (NS.quietOn() and "on" or "off") .. " (use /n64 quiet on|off).")
			end
		elseif cmd == "relabel" then
			report(NS.relabel())
		elseif cmd == "pad" then
			if arg == "use" then
				if arg2 == "auto" or arg2 == "" then
					db.device, db.deviceId, db.allListings = nil, nil, nil
					say("the addon chooses the pad listing again, and the game reads that one listing.")
				elseif arg2 == "all" or arg2 == "both" then
					db.allListings = true
					say("the game reads every listing of the pad (GamePadSingleActiveID 0): for a pad whose listings each see part of it. If a press then fires twice, /n64 pad use auto. /n64 setup new learns the buttons again."
						.. " While two different pads are connected, only the one in use is read.")
				else
					local want, found = tonumber(arg2), nil
					for _, d in ipairs(NS.padDevices()) do if d.id == want then found = d end end
					if found then db.device, db.deviceId, db.allListings = found.name, found.id, nil; say("keeping \"" .. tostring(found.name) .. "\" (listing " .. tostring(found.id) .. "), remembered by name.")
					else say("no pad listing " .. tostring(arg2) .. ". /n64 pad lists them.") end
				end
				NS.padChanged(false, 0.1)
			else
				padReport()
			end
		elseif cmd == "setup" then
			if inCombat() then say("not in a fight: try again after it."); return end
			local devs, can = NS.padDevices()
			if not can then say("this client has no pad interface (C_GamePad)."); return end
			if #devs == 0 then say("no pad connected. Connect it, then /n64 setup."); return end
			if NS.learning then NS.learnStop("setup started again") end
			if NS.testing then NS.testStop() end
			db.auto = true
			local ok, res = NS.applyPad()
			say((ok and "on: " or "not done: ") .. describe(ok, res))
			if not ok then return end
			if res.known then for _, line in ipairs(NS.schemeNotice() or {}) do say(line) end end
			-- 0.6.1: setup can always be run again. "new" asks for every button; otherwise a known
			-- pad is checked: a D-pad direction kept under another direction's name is taken out,
			-- and every button with no name yet is asked for, the rest kept.
			if arg == "new" or not res.known then
				NS.learnBegin(true)
			else
				local fixed = NS.sanitizeMap()
				local miss = NS.missingButtons(true)
				if #fixed > 0 then
					local t = {}
					for _, id in ipairs(fixed) do t[#t + 1] = NS.NAMEOF[id] end
					say(table.concat(t, ", ") .. " had been kept under another direction's name, so " .. (#t == 1 and "it is" or "they are") .. " asked for again.")
				end
				if #miss > 0 then
					NS.learnBegin(true, miss)
				else
					say("from now on this happens when a pad connects, and is put back when it leaves. /n64 undo takes it all off.")
					for _, line in ipairs(NS.summaryLines()) do say(line) end
					say((#NS.missingButtons(false) == 0 and "every button is known." or "nothing new to ask for: the buttons above send another button's signal.")
						.. " /n64 setup new asks for all of them again; /n64 learn ZR (any button) asks for one; /n64 test shows what the game reads.")
				end
			end
			pcall(NS.relabel)
			NS.refreshLayer(true)
		elseif cmd == "undo" then
			if NS.learning then NS.learnStop("undo") end
			if NS.testing then NS.testStop() end
			local ok, n, b = NS.undoAll()
			if ok then say(("%d setting(s) and %d pad binding(s) put back; automatic switching off."):format(n, b)) else say(tostring(n)) end
			pcall(NS.relabel)
		elseif cmd == "auto" then
			if arg == "on" or arg == "off" then
				db.auto = (arg == "on")
				say("automatic switching " .. arg .. ".")
				NS.padChanged(false, 0.1)
			else
				say("automatic switching is " .. (db.auto and "on" or "off") .. " (use /n64 auto on|off).")
			end
		elseif cmd == "learn" then
			if arg == "stop" then
				if NS.learning then NS.learnStop("stopped") else say("not learning.") end
			elseif arg == "skip" then
				if NS.learning then learnStep(NS.learnAdvance()) else say("not learning.") end
			elseif arg == "clear" then
				local name = NS.device and NS.device.name
				if name and db.padmaps then db.padmaps[name] = nil end
				if name and db.padinfo then db.padinfo[name] = nil end
				NS.loadDeviceMap(NS.device)
				say("what was learnt for this pad is forgotten" .. (NS.mapSource and "; the built-in table is back." or "."))
				pcall(NS.relabel)
			elseif arg ~= "" then
				-- one or more buttons by name: /n64 learn zr, /n64 learn dr dl
				local ids, bad = {}, nil
				for w in (rawArg .. " " .. rawArg2):upper():gmatch("%S+") do
					if NS.kindHas(w) then ids[#ids + 1] = w else bad = w end
				end
				if bad or #ids == 0 then
					local t = {}
					for _, id in ipairs(NS.kindDef().learn) do t[#t + 1] = id end
					say("no button " .. tostring(bad) .. " on the " .. NS.kindDef().name .. " pad. Its buttons: " .. table.concat(t, " ") .. ".")
				else
					NS.learnBegin(db.auto and true or false, ids)
				end
			else
				-- every button again; the old table stays until the new one is complete
				NS.learnBegin(db.auto and true or false)
			end
		elseif cmd == "test" then
			if arg == "stop" then
				if NS.testing then NS.testStop("stopped") else say("no test running.") end
			else
				NS.testBegin()
			end
		elseif cmd == "bind" then
			if arg == "" then
				listBinds()
			elseif arg == "reset" then
				NS.kwrite("binds", nil)
				say("the built-in binding list is back. /n64 setup applies it.")
			else
				local chord, target = rawArg:upper(), rawArg2:upper()
				local key, why = NS.chordKey(chord)
				if target == "" then
					say("say what it does: /n64 bind " .. chord .. " SHIFT-1 (copy a key) or /n64 bind " .. chord .. " JUMP (a command).")
				elseif not key and why ~= "button not known on this pad" then
					say("cannot read \"" .. chord .. "\": " .. tostring(why) .. ".")
				else
					-- a private copy of the list, with this chord replaced or added
					local list = {}
					-- (a chord named here is no longer a place another entry may fall back to)
					for _, e in ipairs(NS.binds()) do
						if e[1] ~= chord then
							local alt = e.alt
							if alt then
								local t = {}
								for _, c in ipairs(type(alt) == "table" and alt or { alt }) do if c ~= chord then t[#t + 1] = c end end
								alt = #t > 0 and t or nil
							end
							list[#list + 1] = { e[1], e[2], cmd = e.cmd, alt = alt, keys = e.keys, slot = e.slot }
						end
					end
					local act = bindingOf(target)
					local isKey = act ~= nil and act ~= ""
					if isKey then list[#list + 1] = { chord, target } else list[#list + 1] = { chord, cmd = target } end
					NS.kwrite("binds", list)
					say(chord .. " will " .. (isKey and ("do what " .. target .. " does") or ("run " .. target)) .. ". /n64 setup applies it.")
					local mine = NS.picks()
					if mine and key then
						for c in pairs(mine) do
							if NS.chordKey(c) == key then say("this character has a pick on " .. chord .. ", which stays on top of the list: /n64 pick clear " .. chord .. " takes it off."); break end
						end
					end
				end
			end
		elseif cmd == "mods" then
			if arg == "" then
				local m = NS.mods()
				say(("layers are held with Shift = %s, Ctrl = %s, Alt = %s. /n64 mods Z R ZR sets all three, /n64 mods Z R the first two only."):format(tostring(m.SHIFT or "-"), tostring(m.CTRL or "-"), tostring(m.ALT or "-")))
			else
				local ids, bad = {}, nil
				for w in (rawArg .. " " .. rawArg2):upper():gmatch("%S+") do
					if NS.kindHas(w) then ids[#ids + 1] = w else bad = w end
				end
				if bad or #ids == 0 or #ids > 3 then
					say("name one to three buttons of this pad, for Shift, Ctrl and Alt: /n64 mods Z R")
				else
					NS.kwrite("mods", { SHIFT = ids[1], CTRL = ids[2], ALT = ids[3] })
					say(("layers: Shift = %s, Ctrl = %s, Alt = %s. /n64 setup applies it."):format(ids[1], tostring(ids[2] or "-"), tostring(ids[3] or "-")))
				end
			end
		elseif cmd == "ui" then
			if arg == "own" or arg == "game" then
				db.ui = arg
				say(arg == "own" and "the pad goes on your own bars; the game's Gamepad interface stays off. /n64 setup applies it."
					or "the pad uses the game's Gamepad interface while it is connected. /n64 setup applies it.")
			else
				say("the pad uses " .. ((db.ui or "own") == "own" and "your own bars" or "the game's Gamepad interface") .. " (use /n64 ui own|game).")
			end
		elseif cmd == "set" or cmd == "unset" then
			if rawArg == "" then
				local n = {}
				for _, kv in ipairs(NS.padSettings(NS.device)) do n[#n + 1] = kv[1] .. "=" .. kv[2] end
				say("while a pad is connected: " .. table.concat(n, " ") .. ". /n64 set NAME VALUE, /n64 unset NAME.")
			elseif cmd == "unset" then
				db.cvars = db.cvars or {}
				if NS.kindDef().cvars[rawArg] ~= nil then db.cvars[rawArg] = false else db.cvars[rawArg] = nil end
				say(rawArg .. " is no longer set for the pad. /n64 setup applies it.")
			elseif rawArg2 == "" then
				say(rawArg .. " is " .. tostring(getcvar(rawArg)) .. " now. Give a value: /n64 set " .. rawArg .. " 1")
			elseif getcvar(rawArg) == nil then
				say("this client has no setting called " .. rawArg .. ".")
			else
				db.cvars = db.cvars or {}
				db.cvars[rawArg] = rawArg2
				say(rawArg .. " = " .. rawArg2 .. " while a pad is connected. /n64 setup applies it.")
			end
		elseif cmd == "labels" then
			if arg == "auto" or arg == "pad" or arg == "keys" or arg == "off" then
				db.labels = arg
				say("hotkey labels: " .. arg .. ".")
				report(NS.relabel())
				NS.refreshLayer(true)
			else
				say("hotkey labels follow " .. NS.labelMode() .. " (use /n64 labels auto|pad|keys|off).")
			end
		elseif cmd == "spot" then
			if arg == "on" or arg == "off" then
				db.spot = (arg == "on")
				NS.refreshLayer(true)
				say("spotlight " .. arg .. (arg == "on" and ": while a layer is held, the buttons that are not on it dim." or "."))
			else
				say("spotlight is " .. (NS.spotOn() and "on" or "off") .. " (use /n64 spot on|off).")
			end
		elseif cmd == "kind" then
			local dev = NS.device or NS.pickDevice(NS.padDevices(), db.device)
			if arg == "snes" or arg == "n64" or arg == "auto" then
				if not dev then say("no pad connected: connect it, then /n64 kind " .. arg .. "."); return end
				db.kindOf = db.kindOf or {}
				db.kindOf[dev.name] = (arg ~= "auto") and arg or nil
				NS.kind = (NS.kindOf(dev))
				say("\"" .. tostring(dev.name) .. "\" is the " .. NS.kindDef().name .. " pad" .. (arg == "auto" and ", as read from the listing" or "") .. ". /n64 setup applies it.")
				NS.padChanged(false, 0.1)
			else
				local k, how = NS.kindOf(dev)
				say(dev and ("\"" .. tostring(dev.name) .. "\" is the " .. NS.kindDef(k).name .. " pad (" .. (how == "set" and "set by /n64 kind" or how == "seen" and "read from the listing" or "nothing tells, N64 assumed") .. "). /n64 kind snes|n64|auto.")
					or "no pad connected. /n64 kind snes|n64|auto names the one connected.")
			end
		elseif cmd == "scheme" then
			if arg == "class" or arg == "bars" then
				if inCombat() then say("not in a fight: try again after it."); return end
				db.scheme = arg
				if arg == "class" then db.told = "class" end
				say(arg == "class" and "layout by class: A jumps, the thumb buttons cast this character's own spells" .. (NS.kindDef().stick ~= false and ", Z centers the camera" or ", the D-pad moves you") .. ". /n64 spells lists them."
					or "layout by bar row, as up to 0.6.2: every button copies a key of your bars, and on the N64 pad Z holds Shift.")
				if db.auto and NS.padPresent then
					if NS.device then NS.loadDeviceMap(NS.device) end
					local ok, res = NS.applyPad()
					say((ok and "on: " or "not done: ") .. describe(ok, res))
				else
					say("/n64 setup applies it.")
				end
				pcall(NS.relabel)
				NS.refreshLayer(true)
			else
				say("the layout is \"" .. NS.scheme() .. "\" (use /n64 scheme class|bars). class: jump on A and this character's own spells; bars: one layer per row of your bars.")
			end
		elseif cmd == "spells" then
			for _, line in ipairs(NS.spellLines()) do say(line) end
		elseif cmd == "pick" then
			local rest = raw:match("^%S+%s+(.-)$") or ""
			if arg == "" then
				if NS.picking then NS.pickStop() else NS.pickBegin() end
			elseif arg == "stop" then
				if NS.picking then NS.pickStop() else say("no pick running.") end
			elseif arg == "list" then
				for _, line in ipairs(NS.pickLines()) do say(line) end
			elseif arg == "reset" then
				local n = NS.pickReset()
				say(n > 0 and (n .. " pick(s) of this character on this pad removed: its buttons follow the list again. " .. NS.pickApply())
					or "this character has no pick on this pad.")
			elseif arg == "clear" then
				if rawArg2 == "" then
					say("name the button: /n64 pick clear B, or /n64 pick clear R+B.")
				elseif NS.pickClear(rawArg2) then
					say(NS.chordText((rawArg2:upper():gsub("%s+", ""))) .. " follows the list again. " .. NS.pickApply())
				else
					say("this character has no pick on " .. rawArg2:upper() .. ".")
				end
			elseif rest:find("=", 1, true) then
				local sets, bad = NS.pickParse(rest)
				local done, refused = {}, {}
				for _, s in ipairs(sets) do
					local shown = NS.chordText((s[1]:upper():gsub("%s+", "")))
					if s[3] == "" then
						if NS.pickClear(s[1]) then done[#done + 1] = shown .. " follows the list again"
						else refused[#refused + 1] = shown .. ": no pick to take off" end
					else
						local ok, res = NS.pickSet(s[1], s[2], s[3])
						if ok then done[#done + 1] = shown .. " = " .. res
						else refused[#refused + 1] = shown .. ": " .. tostring(res) end
					end
				end
				for _, b in ipairs(bad) do refused[#refused + 1] = "\"" .. b .. "\": write BUTTON=Name" end
				if #done > 0 then say("on this character only, " .. NS.kindDef().name .. " pad: " .. table.concat(done, ", ") .. ". " .. NS.pickApply()) end
				if #refused > 0 then say("not taken: " .. table.concat(refused, "; ") .. ".") end
				if #done == 0 and #refused == 0 then say("write BUTTON=Name: /n64 pick B=Smite; R+B=item:Healing Potion; X=macro:Bless.") end
			else
				say("/n64 pick: point and press. By name: /n64 pick B=Smite; R+B=item:Healing Potion; X=macro:Bless. Also /n64 pick list, /n64 pick clear B, /n64 pick reset, /n64 pick stop.")
			end
		elseif cmd == "status" then
			say(("version %s, layout %s, indicator %s%s, quiet BASE %s, labels %s, spotlight %s, pad %s, last pass: scanned %s, labelled %s."):format(
				NS.VERSION .. " (" .. NS.kindDef().name .. " pad)", NS.layout, f:IsShown() and "shown" or "hidden", NS.unlocked and " (unlocked)" or "",
				NS.quietOn() and "on" or "off", NS.labelMode(), NS.spotOn() and "on" or "off",
				NS.padPresent and ("\"" .. tostring(NS.device and NS.device.name) .. "\"") or (NS.padPresent == false and "none" or "unknown"),
				tostring(NS.lastScanned or "-"), tostring(NS.lastLabelled or "-")))
		else
			say(HELP)
		end
	end
end
