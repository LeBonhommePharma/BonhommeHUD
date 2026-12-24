#!/bin/bash
# ===========================================================================
#  install_n64hud_v2.sh -- N64HUD 0.8.0 installer for WoW Forever (macOS)
#  bash 3.2 compatible (macOS /bin/bash).  DRY RUN BY DEFAULT.
#
#  USAGE
#    bash install_n64hud_v2.sh                       dry run: what --apply would do
#    bash install_n64hud_v2.sh --apply               install or update the addon
#    bash install_n64hud_v2.sh --bindings pve        dry run of the keybinding merge
#    bash install_n64hud_v2.sh --bindings pve --apply   merge the N64 keys (opt-in)
#    bash install_n64hud_v2.sh --revert --apply      undo the newest install run
#    bash install_n64hud_v2.sh --revert STAMP --apply   undo one named run
#    bash install_n64hud_v2.sh --list-backups        list runs you can revert
#    bash install_n64hud_v2.sh --selftest            prove every gate on a fake game
#
#  OPTIONS
#    --install-root PATH  game folder (default /Applications/World of Warcraft/_forever_)
#    --allow-volume       accept an --install-root on an external /Volumes drive
#    --addon-skip         with --bindings: change the keybindings only
#
#  GATES (each one stops the run, nothing is written before all pass)
#    1 the game is closed (read with ps; an unreadable process list also stops)
#    2 the game folder is real: Interface/AddOns and WTF exist
#    3 at least 50 MB free on the game drive and on the backup drive
#    4 no other run of this script is active (lock)
#    5 every embedded file matches its SHA-256 before it is copied anywhere
#
#  SAFETY
#    * nothing is deleted. A file is replaced by an atomic rename of a verified
#      copy; a folder that has to go is moved into the backup run.
#    * before any write, the current state is copied to
#      ~/WoW-backups/N64HUD/<run>/ and the copy is checked byte for byte.
#    * a failed write rolls back to that copy at once.
#    * --revert first backs up the current state too, so a revert can be undone.
#    * keybindings change only with --bindings, as a MERGE: your other keys stay;
#      only the keys the N64 layout uses are rebound, and the dry run lists each
#      one with its old and new action first.
#
#  EXIT CODES  0 done   1 stopped by a gate or a check   2 wrong arguments
# ===========================================================================
set -u
set -o pipefail
umask 022
export LC_ALL=C

VERSION="0.8.0"
SELF="$0"
DEFAULT_ROOT="/Applications/World of Warcraft/_forever_"
BACKUP_BASE="${N64HUD_BACKUP_DIR:-$HOME/WoW-backups/N64HUD}"
PS_CMD="${N64HUD_PS_CMD:-ps -axo command=}"          # overridable for --selftest only
# The game, in a process list: a program inside an .app bundle whose name starts with "World of Warcraft" or "Wow".
# Every installer of this repository holds this same line (tests/test_installers.sh checks it). A line that merely names
# the game folder in its arguments, like the state page watcher's or an editor's, is not the game (16 Dec 2026).
GAME_RE='\.app/Contents/MacOS/(World of Warcraft|Wow)'
VOLUMES_PREFIX="${N64HUD_VOLUMES_PREFIX:-/Volumes/}"  # overridable for --selftest only
MIN_FREE_KB=51200

APPLY=0; ROOT=""; ALLOW_VOLUME=0; BINDINGS=""; ADDON=1; REVERT=0; REVERT_RUN="latest"; LIST=0; SELFTEST=0

usage() { sed -n '2,/^# ====/p' "$SELF" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)         APPLY=1 ;;
    --install-root)  [ $# -ge 2 ] || { echo "--install-root needs a path" >&2; exit 2; }; ROOT="$2"; shift ;;
    --allow-volume)  ALLOW_VOLUME=1 ;;
    --bindings)      [ $# -ge 2 ] || { echo "--bindings needs pve or pvp" >&2; exit 2; }; BINDINGS="$2"; shift ;;
    --addon-skip)    ADDON=0 ;;
    --revert)        REVERT=1
                     if [ $# -ge 2 ]; then case "$2" in --*) ;; *) REVERT_RUN="$2"; shift ;; esac; fi ;;
    --list-backups)  LIST=1 ;;
    --selftest)      SELFTEST=1 ;;
    -h|--help)       usage; exit 0 ;;
    # 0.2 flags, kept so old notes still work
    --addon-only)    BINDINGS="" ;;
    --layout)        echo "--layout is now chosen in game: /n64 layout pve|pvp (keybindings: --bindings pve|pvp)" >&2; exit 2 ;;
    --bindings-only) echo "use --bindings pve|pvp --addon-skip" >&2; exit 2 ;;
    *) echo "unknown argument: $1  (try --help)" >&2; exit 2 ;;
  esac
  shift
done
case "$BINDINGS" in ""|pve|pvp) ;; *) echo "--bindings must be pve or pvp (got '$BINDINGS')" >&2; exit 2 ;; esac
if [ "$ADDON" -eq 0 ] && [ -z "$BINDINGS" ] && [ "$REVERT" -eq 0 ]; then echo "--addon-skip without --bindings does nothing" >&2; exit 2; fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
die()  { printf '\nSTOP: %s\n' "$*" >&2; exit 1; }
sha()  { shasum -a 256 "$1" 2>/dev/null | awk '{print $1}'; }

# The lock: a folder holding the pid of the run that took it. A run that was killed leaves it behind; the next run takes
# it over once that pid is gone (or, for a lock with no pid, once it is a minute old).
LOCK_HELD=0
take_lock() {  # $1 lock folder
  if mkdir "$1" 2>/dev/null; then echo "$$" > "$1/pid"; LOCK_HELD=1; return 0; fi
  _p=$(cat "$1/pid" 2>/dev/null | tr -cd '0-9')
  if [ -n "$_p" ] && kill -0 "$_p" 2>/dev/null; then
    die "another run of this installer is going on now (process $_p). Wait for it to finish."
  fi
  if [ -z "$_p" ] && [ -z "$(find "$1" -maxdepth 0 -mmin +1 2>/dev/null)" ]; then
    die "another run holds $1 and is just starting. Wait a minute and run this again."
  fi
  say "   a lock left by a run that is no longer running (${_p:+process $_p, }taken $(date -r "$1" 2>/dev/null || echo 'earlier')): taking it over"
  rm -f "$1/pid"; rmdir "$1" 2>/dev/null
  mkdir "$1" 2>/dev/null || die "another run holds $1. If none is running, remove that folder by hand."
  echo "$$" > "$1/pid"; LOCK_HELD=1
}
drop_lock() { [ "$LOCK_HELD" -eq 1 ] || return 0; rm -f "$1/pid"; rmdir "$1" 2>/dev/null; LOCK_HELD=0; }

payload_toc() {
cat <<'N64HUD_PAYLOAD_END_toc'
## Interface: 16001
## Title: N64HUD
## Notes: Puts an N64 or Super Nintendo controller (Switch Online) on your own action bars: learns its buttons, binds them next to your keys, switches the pad settings on and off with the pad, and shows the held layer. A jumps and the thumb buttons cast your class's own attacks (/n64 spells; /n64 scheme bars for the rows of your bars). On the Super Nintendo pad the D-pad moves you. /n64 pick puts a spell, an item or a macro on a button for one character: point at it and press the button, or by name.
## Author: built with Claude for LP
## Version: 0.8.0
## OptionalDeps: ElvUI
## SavedVariables: N64HUDDB

N64HUD.lua
N64HUD_PAYLOAD_END_toc
}

payload_lua() {
cat <<'N64HUD_PAYLOAD_END_lua'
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
N64HUD_PAYLOAD_END_lua
}

payload_readme() {
cat <<'N64HUD_PAYLOAD_END_readme'
# N64HUD 0.8.0

The controller side of the HUD for WoW Forever. It puts a Nintendo Switch Online
N64 controller, or the Switch Online Super Nintendo controller, on the action
bars that are already on screen (ElvUI's or the default ones), next to the
keyboard keys, and shows which layer is held.

## Picks: your own spell, item or macro on a button, per character (0.8.0)

Point at a spell, press a button, and the button has it.

`/n64 pick` (out of a fight, with the pad on), then point the mouse at a spell in
the spellbook, an item in a bag or a button of your bars, and press the pad
button that should have it. Hold R (or ZR on the N64 pad) with it for that row.
The chat says what the button now does. The mode stays on for the next one;
`/n64 pick stop`, a second `/n64 pick`, sixty seconds without a press or the
start of a fight ends it. While it is on the pad's buttons fire nothing.

By name, one or several at once, with or without a pad connected:

    /n64 pick B=Smite; Y=Mind Blast; R+B=item:Minor Healing Potion; X=macro:Bless

A name alone is a spell; `item:` and `macro:` say otherwise. `B=` with no name
takes that pick off.

- A pick is kept for the character you are on, for this pad and this layout
  (`class` or `bars`). Another character on the same pad keeps its own.
- It is laid over the list every time the pad's bindings are written, so the
  rewrite at each connect and each login puts it on again.
- A spell has to be in the spellbook and a macro has to exist, or the pick is
  refused. A picked spell that leaves the spellbook later gives the button back
  to the list until it returns. A picked button does not follow training the
  way the list's own buttons do: it stays on what you picked.
- R and ZR (the buttons that hold a row) take no pick themselves.
- `/n64 pick list` names this character's picks and says whether each is on,
  `/n64 pick clear B` takes one off, `/n64 pick reset` all of this character's
  on this pad. `/n64 spells` and `/n64 bind` mark them "your pick".
- `/n64 bind` is unchanged: keys and commands, one list for every character.

What it reads when you point: the bar button under the mouse first (its slot
says spell, item or macro exactly; a macro is taken by its name), else the
tooltip on show (spell or item). A macro in the macro window shows no tooltip:
use `X=macro:Name`. Passive spells are refused.

## The class layout (0.7.0, the default)

The thumb buttons were copies of keys 1 to 4 of the first action bar. Now A
jumps, and the attacks that kill a mob are under the thumb: the built-in layout
is by class. `/n64 scheme bars`
brings back 0.6.2's layout whole (one layer per bar row, described further
down); `/n64 scheme class` returns. What `/n64 bind` and `/n64 mods` changed is
kept per layout.

A spell button is bound to the spell by name, and only when the spell is in the
character's spellbook. A button whose spell is not trained yet does what its
key of the bars does (the key in brackets), and takes the spell by itself the
day it is trained. `/n64 spells` lists the buttons of the character you are on.

### N64 pad

| Button | Does | With R held | With ZR held |
|---|---|---|---|
| A | jump | support 1 [Q] | key 1 |
| B | attack 1 [1] | support 2 [E] | key 2 |
| C down | attack 2 [2] | support 3 [R] | key 3 |
| C left | attack 3 [3] | support 4 [T] | key 4 |
| C up | attack 4 [4] | support 5 [Y] | key 5 |
| C right | attack 5 [5] | support 6 [H] | key 6 |
| Z | center the camera behind you | | |
| Start | nearest enemy | nearest enemy player | start the attack |
| L | interact with what you face | | |
| D-pad up, right, down, left | keys V, B, the backtick, u-grave | auto-run, character, map, bags | |
| R | holds Ctrl (the layer) | | |
| ZR | holds Alt (the layer), where the game can make a pad button hold Alt | | |

Z no longer holds a layer. Up to 0.6.2 it held Shift, and a button that holds a
layer loses its own binding at every login, which is what kept undoing the
Center Camera binding made in the game's options. With one stick the camera
follows by itself and Z puts it behind the character at once. In a fight the
stick steers as it does outside one (the game's in-combat face angle takes the
out-of-combat value while the pad is connected); `/n64 unset
GamePadFaceMovementMaxAngleCombat` gives the game's own value back.

### Super Nintendo pad

| Button | Does | With R held |
|---|---|---|
| D-pad up / down | walk forward / back | the same |
| D-pad left / right | turn left / right | the same |
| ZL / ZR | sidestep left / right | the same |
| A | jump | support 2 [T] |
| B | attack 1 [1] | attack 4 [Q] |
| Y | attack 2 [2] | attack 5 [E] |
| X | attack 3 [3] | support 1 [R] |
| Select | run by itself, until pressed again | the map |
| Start | nearest enemy | nearest enemy player |
| L | interact with what you face | start the attack |
| R | holds Ctrl (the layer) | |

The D-pad moves the character and carries no ability. Up to 0.6.2 left and
right sidestepped and only ZL and ZR turned; on LP's pad ZR arrived as A's
signal (14 Dec), which left no way to turn right. With the turn on the D-pad the
D-pad alone goes anywhere. To have the old arrangement: `/snes bind DL
STRAFELEFT`, `/snes bind DR STRAFERIGHT`, `/snes bind ZL TURNLEFT`, `/snes bind
ZR TURNRIGHT`, then `/snes setup`. A D-pad direction the learn left without a
name takes the game's own name for that direction (PADDUP, PADDRIGHT, PADDDOWN,
PADDLEFT), in this session's table only; `/snes pad` says which were taken that
way and `/snes learn DU DR DD DL` asks for them again.

### The spells

Attacks 1 to 5 and support 1 to 6. In each cell the first spell the character
has is the one bound. A spell sits on one button only.

| | Priest (Shadow) | Paladin (Retribution) | Shaman (Enhancement) |
|---|---|---|---|
| attack 1 | Mind Flay, else Smite | Judgement | Earth Shock |
| attack 2 | Mind Blast | Holy Strike, else Crusader Strike | Stormstrike, else Lightning Bolt |
| attack 3 | Shadow Word: Pain | Seal of Command, else Seal of Righteousness | Flame Shock |
| attack 4 | Shoot (the wand) | Hammer of Justice | Lightning Shield |
| attack 5 | Power Word: Shield | Consecration, else Exorcism | Searing Totem, else Lightning Bolt |
| support 1 | Flash Heal, else Heal, else Lesser Heal | Holy Light | Lesser Healing Wave, else Healing Wave |
| support 2 | Renew | Flash of Light | Windfury, else Flametongue, else Rockbiter Weapon |
| support 3 | Psychic Scream | Divine Shield, else Divine Protection | Earthbind Totem |
| support 4 | Devouring Plague | Lay on Hands | Stoneskin Totem |
| support 5 | Inner Fire | Seal of the Crusader | Purge |
| support 6 | Power Word: Fortitude | the Bless macro, else Blessing of Kings, else Might | Ghost Wolf |

Since 0.8.0 the priest's attacks are in the order of presses in one kill, so
that the three pressed most (the filler, Mind Blast, Shadow Word: Pain) are
attacks 1 to 3: the three plain buttons of the Super Nintendo pad, and B, C
down and C left on the N64 pad. In 0.7.0 the filler was attack 5, under R on
the Super Nintendo pad. The paladin's order already was that and is unchanged.

The priest's and the paladin's lists follow the Icy Veins Forever levelling
guides as read on 16 Dec 2026. The shaman's is the same reasoning from the
era's spell names, which no Forever source was read for: a name the game does
not have is simply never bound. Any other class: A jumps and the spell buttons
copy their keys.

To change a button: `/n64 bind B SHIFT-1` makes it copy a key, `/n64 bind L
JUMP` makes it run a command, then `/n64 setup` applies it; `/n64 bind reset`
goes back to the list above.

### The game's Gamepad option, and Edit Mode

The pad plays on your own bars with the game's "Gamepad" option off: the addon
switches pad input on itself (the setting GamePadEnable) and writes ordinary
key bindings for the pad's buttons. With the option ticked the game runs its own
controller interface, whose cross bars take the pad's buttons ahead of any key
binding, and Edit Mode goes to a gamepad layout with no bottom action bars
(read in the client's interface code, build 71427). The two cannot share the
buttons. So when the option is ticked while a pad is in use, the addon puts the
pad back on your bars within a second and says so; `/n64 ui game` keeps the
game's interface instead, and then this layout does not apply. On the way out
the game always puts Edit Mode on its Modern layout: the layout you were using
is remembered per character and put back.

### The held-layer label

Above the action bars (drag it after `/n64 unlock`). In ElvUI's font, outlined,
in your class colour (lifted toward white where it would read under 4.5:1 on
the HUD's ink). With nothing held it is not drawn (`/n64 quiet off` shows BASE).
It names who holds the modifier: the pad's button (R, ZR, or Z under `/n64
scheme bars`) when the pad holds it; SHIFT, CTRL, ALT or CMD when the keyboard
does. Warnings (PAD LOST, PAD LOW, PRESS ...) are white.

Not seen in the game: any of 0.7.0 or 0.8.0. `tests/test_n64hud.lua` runs it against a
stand-in for the client.

## 0.6.2's layout: `/n64 scheme bars`

Everything from here down describes the layout of 0.6.2 and the parts that did
not change (setup, learn, the pad's settings, the hotkey labels).

## The Super Nintendo pad (0.6.0)

The pad connects over Bluetooth like the N64 pad and goes through the same
`/n64 setup` (or `/snes setup`, the same command). The addon reads which pad it
is from the listing's name (one with "SNES" or "Super Nintendo" in it), else
from Nintendo's USB ids, and picks that pad's own buttons, learn and bindings.
`/n64 kind snes` says it by hand if the name tells nothing; `/n64 pad` shows
which kind was read. The N64 pad's layout does not change.

The layout: ZL and ZR turn the camera, L and R stay as on the
N64 pad, Select toggles walk and run, the D-pad is the stick.

| Button | Does | With R held |
|---|---|---|
| D-pad up / down | walk forward / back | the same |
| D-pad left / right | sidestep left / right | the same |
| ZL / ZR | turn left / right | the same |
| B | copies 1 | copies Q |
| Y | copies 2 | copies E |
| A | copies 3 | copies R |
| X | copies 4 | copies T |
| L | interact with what you face | nearest friend |
| R | holds Ctrl (the layer) | |
| Select | walk or run | auto-run |
| Start | nearest enemy player | jump |

- The keyboard has no key that swings the camera alone, so ZL and ZR turn the
  character and the camera together, as A and D do on a keyboard.
- A, B, X and Y were not in his list. They copy keys by where they sit under
  the thumb: B is where the N64 pad's A is, Y where its B is, then A and X.
  `/n64 bind` changes any of them (`/n64 bind A 5`).
- With no stick, no Z and no Alt layer, the pad reaches 1 to 4 and Q E R T.
  5, 6, Y, H, the Shift rows and the right block stay on the keyboard.
- Each move and turn is bound again under R, so holding R does not stop you.
- The learn asks for 14 presses, the D-pad first: D-pad up, right, down, left,
  B, Y, A, X, L, R, ZL, ZR, Select, Start. Stopped before B, Y, A, X and R are
  done, nothing is kept.
- `/n64 bind` and `/n64 mods` keep a list for each pad, so changing one leaves
  the other as it is. With both pads connected, the one kept is the one named
  before (`/n64 pad use N`).

## What it does

- **Learns the pad.** `/n64 setup` asks for each of the fifteen buttons once and
  records what the client calls it. Nothing about the button names is assumed.
- **One listing.** macOS shows this pad to the game twice ("Nintendo N64
  Controller" and "N64 Controller"). The addon keeps one and tells the game to
  read only that one. The learn asks for the four C buttons first: if the
  listing it started on does not read C up as a button and the other one does,
  it changes listing by itself and asks again from the start.
- **Binds next to your keys.** A pad button is bound as a copy of a keyboard
  key: it does whatever that key does. The keyboard key keeps its binding.
- **Six layers on six buttons.** The right thumb has A, B and the four C
  buttons. Six holds make 36 slots, one for each of the 36 buttons of your
  three bar blocks, Shift rows included.
- **Keyboard, mouse and pad together.** The game's own Gamepad interface stays
  off, so the keyboard keeps every key and the mouse keeps unit frames,
  nameplates, mouseover and ground targeting. A pad button does exactly what
  the key it copies does, so a key that holds a mouseover macro casts on the
  unit under the mouse when it is pressed from the pad too.
- **Switches by itself.** When a pad connects, its settings go on. When it
  leaves, every one is put back to the value it had. In a fight nothing is
  changed: the change waits for the fight to end.
- **Shows the layer.** The label above the bars names the held layer (Z, R,
  Z+R, ZR, Z+ZR), the hotkeys of the bound buttons show the pad button, and
  while a layer is held the bar buttons that are not on it dim. Nothing is
  drawn behind the label; a faint plate shows only while it is unlocked.
- **Says when the pad drops.** PAD LOST and PAD LOW show there in white.

## The layout it binds

LP's bars, read from his own screenshots of 13 Dec 2026 (Enthalpic and Entropic,
the same keys on both), are 36 buttons: three blocks of six columns and two rows.
The pad has six buttons under the right thumb and two index fingers, so each bar
row is one layer:

- **The right index picks the block.** Nothing held is the left block, R is the
  middle block, ZR is the right block. R and ZR are under the same finger, so
  they are never held together.
- **The left index picks the row.** Z held is the button right above, in every
  block: Shift-1 above 1, G above Q, Shift-Y above 7.

| Held | A | B | C down | C left | C up | C right | On your bars |
|---|---|---|---|---|---|---|---|
| nothing | 1 | 2 | 3 | 4 | 5 | 6 | left block, bottom row |
| Z | Shift-1 | Shift-2 | Shift-3 | Shift-4 | Shift-5 | Shift-6 | left block, top row |
| R | Q | E | R | T | Y | H | middle block, bottom row |
| Z and R | G | F | S | X | Z | C | middle block, top row |
| ZR | 7 | 8 | 9 | 0 | - | = | right block, bottom row |
| Z and ZR | Shift-Y | Shift-G | Shift-T | Shift-R | Shift-E | Shift-F | right block, top row |

Each cell is a keyboard key the pad button copies. Nothing on the keyboard is
rebound: the keyboard's layout is the one thing the pad never changes.
Z is Shift itself, so Z with A is Shift-1 exactly as on the keyboard. The order
follows the thumb: A and B are home, C down and C left are the nearest C
buttons, C up and C right the farthest.

Outside the rows: Start targets the nearest enemy player, Z+Start the nearest
enemy, R+Start the nearest friend, Z+R+Start yourself. ZR+Start jumps. L
interacts with what you face. The D-pad is for standing still, since the stick
hand has to let go: up, right, down and left copy V, B, the backtick key and
the u-grave key, the four keys of his list that are on none of the blocks. With
Z held the D-pad is auto-run, character pane, map and bags.

Two things follow from how the game makes a layer. A held layer button is a
modifier key to the game: Z is Shift, R is Ctrl, ZR is Alt.

- A macro that reads modifiers sees them. A key on an R row is pressed with
  Ctrl down, a key on a ZR row with Alt down, and a key on the Z and R row with
  Shift and Ctrl down.
- Alt is the game's default self-cast key. With that default, a plain helpful
  spell on a ZR row lands on yourself.

If ZR is no button of its own on this pad (the learn leaves it out when it
sends another button's signal, or when it is never pressed), or the game cannot
make a pad button hold Alt, the right block stays on the keyboard and the other
four rows are unchanged. Jump then sits on ZR itself where ZR is a plain button,
and on Z and R with Start, in place of targeting yourself, where there is no ZR.

The u-grave key is tried under two spellings, small and capital, since the
client's name for it has not been seen. A key that does nothing is skipped and
named by `/n64 bind`.

Change any of it with `/n64 bind`, and the three layer buttons with `/n64 mods`:
the built-in rows follow the buttons named there.

## First run

1. Pad connected, out of combat, type `/n64 setup`.
2. The plate asks for each button in turn, C buttons first (PRESS C UP, PRESS
   C RIGHT ...). Press it once and keep off the stick. `/n64 learn skip` passes
   a button that does nothing. If the chat says it is keeping the other
   listing, the asking starts again from C up: that happens once at most. If
   the asking stops before the six thumb buttons, Z and R are done (no press
   for a while, or `/n64 learn stop`), nothing is kept: `/n64 setup` again.
3. After the fifteenth press the bindings and settings go on. `/n64 pad` shows
   what was read.

`/n64 undo` puts every setting and every pad binding back and switches the
automatic part off.

## Settings it changes

While a pad is connected (put back when it leaves): `GamePadEnable` 1,
`GamePadSingleActiveID` (the listing kept), `GamePadEmulateShift`,
`GamePadEmulateCtrl` and `GamePadEmulateAlt` (the three layer buttons: Z, R, ZR),
`GamepadCameraFollowOnStick` 1 with the `CameraFollow*` speeds the game's own
Gamepad interface uses, and `SoftTargetInteract` 3.

Kept on, pad or no pad (put back only by `/n64 undo`): action targeting
(`softTargetEnemy` 3), and the game's Gamepad interface off
(`InputDeviceInterfaceStyle` 0) so your own bars stay. `/n64 ui game` uses the
game's Gamepad interface instead while a pad is connected.

A setting this client does not have is skipped and named by `/n64 pad`. It is
never created. Bindings are saved with the game's own `SaveBindings`.

## Commands

    /n64 setup            learn the pad if needed, then settings and bindings on, now and on every connect
    /n64 undo             everything back as it was, automatic switching off
    /n64 auto on|off      switch by itself when a pad connects or leaves
    /n64 pad              listings, the one in use, settings, buttons, raw readings, bindings
    /n64 pad use N|auto   keep listing N (remembered by name), or let the addon choose
    /n64 learn            ask for the buttons again; skip | stop | clear
    /n64 bind             list the bindings; /n64 bind Z+A SHIFT-1 copies a key; /n64 bind L JUMP names a command; reset
    /n64 mods Z R         the buttons that hold Shift and Ctrl (a third is Alt)
    /n64 ui own|game      your own bars (default) or the game's Gamepad interface
    /n64 set NAME VALUE   one more client setting while a pad is connected; /n64 unset NAME
    /n64 labels auto|pad|keys|off   what the hotkey text follows
    /n64 spot on|off      dim the bar buttons that are not on the held layer (default on)
    /n64                  toggle the layer plate; show | hide | unlock | lock | reset | quiet on|off
    /n64 relabel          refresh now; prints scanned / labelled / changed counts
    /n64 status           version, mode, plate state, pad, last counts
    /n64 help             the list; any unknown word prints it and changes nothing

`/n64 labels keys` and `/n64 layout pve|pvp` are the 0.4 mode, for a helper app
that turns the pad into keyboard keys (1 to 9, Tab, Space, Escape, Shift = L,
Ctrl = R). On a client without the pad interface that mode is the default.

## Why this is not an ElvUI edit

ElvUI overwrites its own directory on every update, so source edits would be
erased on the next upgrade. This addon sits beside ElvUI and feature-detects
it. It has no hard dependency and also works on the default bars.

## Install

`installers/install_n64hud.sh` in this repository: a dry run first, then
`--apply`, with the game closed. It keeps a backup and `--revert` undoes it. The
.toc declares `## Interface: 16001`, the value every working addon on this
client declares.

## Changes in 0.6.2 (14 Dec 2026)

- `/n64 pad use all` reads every listing only while one pad is connected. With the N64
  and the Super Nintendo pad both connected it reads the pad in use alone: both pads'
  buttons carry the same names (PAD1 ...), so each would fire the other's bindings.
  `/n64 pad` and the setup line say so, and every listing is read again once the other
  pad leaves. With both connected, the pad in use is the one set up last; `/n64 pad use
  N` picks another.

## Changes in 0.6.1 (14 Dec 2026)

After the first `/snes setup` on the real pad left ZL, ZR and D-pad left without an
action, the setup on both pads was made so that it cannot leave one behind.

- `/n64 setup` can always be run again. On a known pad it asks for every button with
  no name yet and keeps the rest; `/n64 setup new` asks for all of them; `/n64 learn ZR`
  (or `/n64 learn DR DL`) asks for those only; `/n64 learn` asks for all and puts them
  on at once. A learn that is stopped keeps the table it started from.
- A D-pad press the game names as another direction (a slip onto a diagonal) is
  refused once and said; pressing the same again keeps it, for a pad wired that way.
  A direction kept under another direction's name is asked for again at the next setup.
- A press that moves only an axis (a trigger the game reads as a trigger axis) is said
  in the chat with its listing, instead of a silent wait.
- `/n64 pad use all` lets the game read every listing of the pad. On 14 Dec the Super
  Nintendo pad's ZL came only on listing 1 while the game read listing 4. `/n64 pad`
  and the setup line say which listing the game reads. Two listings with one name are
  told apart by id.
- Every setup and learn ends with a summary: chords bound, buttons known, and for each
  button missing, why and the command that fixes it.
- `/n64 test` prints what the game reads for each press, with nothing learnt or fired.

## Changes in 0.6.0 (14 Dec 2026)

- The Switch Online Super Nintendo pad, with its own buttons, learn, layer
  button and bindings (the section above). `/n64 kind snes|n64|auto` and the
  `/snes` alias. `/n64 pad` and `/n64 status` name the kind of pad.
- The label names a layer the pad cannot hold by the key's own name (SHIFT),
  since L is a pad button on the Super Nintendo pad.
- When a pad whose buttons are not known yet connects with automatic switching
  on, the chat says that `/n64 setup` asks for them.

## Changes in 0.5.2 (14 Dec 2026)

- With character-specific key bindings, the record of what each pad key did
  before is kept per character by both parts of its name, or by its name and
  the tail of its id where the name has one part. 0.5.1 used the first part of
  the name and the realm: on this client the three characters share that first
  part, so they shared one record, and the realm name was written to the saved
  variables. A record 0.5.1 wrote moves to the character that meets it first.
  Nothing changes with account-wide key bindings.

## Changes in 0.5.1 (14 Dec 2026)

- The built-in layout is one layer per bar row, all 36 buttons: Z is Shift and
  carries the upper rows, R the middle block, ZR the right block. 0.5.0 had
  four rows (1 to 6, Q to H, G to C, 7 to =) and left the Shift rows out.
- A learn that stops before the six thumb buttons, Z and R were all asked for
  keeps nothing, and the next `/n64 setup` asks again. 0.5.0 kept the few
  buttons it had, switched the pad on with them and never asked again.
- What each pad key did before is recorded per set of key bindings: one record
  for account-wide bindings, one per character for character-specific ones.
  After `/n64 undo` on one character, each other character's pad bindings come
  off at its next login. 0.5.0 kept one list for the whole account.
- A pad key that an earlier list bound and the current one does not goes back
  to what it did.
- `/n64 mods` with other buttons: the built-in rows follow them, and the old
  layer button takes over what the new one did.
- `/n64 unset NAME`, then `/n64 setup`: that setting goes back at once.
- No plate behind the layer label.

## Changes in 0.5.0 (14 Dec 2026)

- The addon talks to the pad through the client (`C_GamePad`), where 0.4 only
  relabelled keyboard keys for a helper app.
- `/n64 setup`, `/n64 undo`, `/n64 auto`, `/n64 pad`, `/n64 learn`, `/n64 bind`,
  `/n64 mods`, `/n64 ui`, `/n64 set`, `/n64 labels`, `/n64 spot`.
- Labels come from each bar button's real bindings. ElvUI bars 13 to 15 and the
  default bars 5 to 7 are scanned too.
- With a pad in use the layers are named after the buttons held (Z, R, Z+R).
- The built-in layout copies LP's own key rows (1 to 6, Q to H, G to C, 7 to =)
  and puts V, B, the backtick and the u-grave key on the D-pad. An earlier
  draft of 0.5.0 had Shift-1 to 6 on the Z layer and left 7 to = out.
- Seen in game on 14 Dec (screenshots of a chat reading): the client has
  `GamePadEnable`, `GamePadSingleActiveID`, `GamePadEmulateShift` and
  `GamePadEmulateCtrl`; it lists the pad as 1 "Nintendo N64 Controller" and
  2 "N64 Controller" and reads both; a third id in its list has no raw state
  and is not a pad.
- Seen in game on 14 Dec, both listings read at once, C up, right, down, left
  pressed in that order: PAD4, PADBACK, PADRTRIGGER, PAD3, each once. The four
  D-pad presses that followed gave PADDUP, PADDRIGHT, PADDDOWN and PADDLEFT,
  eight events for four presses. So the C buttons are buttons of their own,
  apart from the D-pad, on one listing at least. Which listing gave which name
  the capture cannot say.
- Inferred from that, not seen: the C names are what a plain in-order numbering
  of the pad's buttons gives, so the learn starts on the listing the client
  labels "Generic" ("N64 Controller") and checks it on the first press.
- Read from the client's interface code, not yet seen in game: the pad events,
  the camera and interact settings, the binding calls. Not known until the
  first `/n64 setup`: what each listing calls the other eleven buttons, and
  whether ZR is a button of its own. `/n64 pad` prints what was read.

## Changes in 0.4.4 (12 Dec 2026)

0.4.3 as it ran on the Mac, plus the three polish items that were merged into the
repo on 12 Dec against 0.4 and were not yet in the Mac's copy. Not seen in game yet.

- The indicator is click-through until `/n64 unlock`. `/n64 lock` makes it
  click-through again and `/n64 reset` puts it back above the action bars.
- The layer follows the modifier-key event instead of checking 12 times a second.
- On BASE the indicator dims to 30% and lights up while L or R is held.
  `/n64 quiet off` keeps it fully lit.
- Kept from 0.4.3: ASCII direction labels, the brighter R and L+R colours, the
  22-unit outlined label and the 34-high plate.

## Changes in 0.4.3 (12 Dec 2026)

- Layer colours made brighter so they read on the TV: R is now #FFA64D and L+R is
  #E38CFF (L stays #59CCFF-ish blue, BASE grey). Nothing else changed from 0.4.2:
  the ASCII direction labels and the guarded GetFont call are kept.
- Version string bumped to 0.4.3.

## Changes in 0.4.2 (11 Dec 2026)

- Direction labels are plain ASCII: C^ C> Cv C< and D^ D> Dv D<. The ElvUI
  hotkey font has no U+25B2/25B6/25BC/25C0, so on 11 Dec the four C labels
  drew one identical fallback glyph, and so did the D labels.
- Version string bumped to 0.4.2. 0.4.1, built into `install_n64hud_v3.sh`,
  was never installed.
- Tests: every label must be 7-bit ASCII, and each direction is checked by name.

## Changes in 0.4.1 (6 Dec 2026)

- Keeps the 28 Nov fixes that were made by hand on the installed copy:
  C-left and D-left are now U+25C0 (left triangle), not U+25B4 (small up
  triangle, which looked like C-up); the indicator text is 22 units with an
  outline and shadow so it reads over bright terrain; the plate is 34 high.
- `GetFont` is called through pcall like every other frame call.
- Version string bumped, so `/n64 status` tells 0.4.1 from 0.4.
- Tests: font stubs added (the 28 Nov edit crashed the old harness), plus
  glyph-uniqueness and font checks.

## Changes from 0.2/0.3

- Interface 11404 (a guess) → 16001 (measured on this client).
- One timer frame for the whole session. Before, every UPDATE_BINDINGS and
  ACTIONBAR_SLOT_CHANGED event created a new frame that the client never frees.
- Scans ElvUI bars 1-10 and every Blizzard bar, not ElvUI bars 1-3 only.
- A second `relabel` no longer raises a false ZERO alarm.
- Switching layout re-derives each label from the key it replaced, and a key
  the new layout cannot send gets its own text back instead of a stale glyph.
- Unknown `/n64` words print help instead of toggling the indicator.

## Verification

Assertions in `tests/test_n64hud.lua`, every check paired with a negative
case. The 0.5 checks run against a stand-in for the client's pad, settings and
binding calls, so they prove the logic and not the client: the first
`/n64 setup` in game is the real test.

Run the tests from the repository root (Python with lupa):

    python3 -B tests/run_lua_tests.py --lua51 addons/N64HUD/N64HUD.lua addons/N64HUD/tests/test_n64hud.lua
N64HUD_PAYLOAD_END_readme
}

payload_tests() {
cat <<'N64HUD_PAYLOAD_END_tests'
-- Test harness for N64HUD. Runs the addon outside WoW against stubbed API.
-- Every assertion has a paired negative case: a check with no failing case
-- is not a check.

local PASS, FAIL = 0, 0
local function ok(cond, name, detail)
  if cond then PASS = PASS + 1; print(("  PASS  %s"):format(name))
  else FAIL = FAIL + 1; print(("  FAIL  %s  %s"):format(name, tostring(detail or ""))) end
end

-- ---- stubs -------------------------------------------------------------
local SHIFT, CTRL = false, false
function IsShiftKeyDown() return SHIFT end
function IsControlKeyDown() return CTRL end
UIParent = {}
DEFAULT_CHAT_FRAME = { lines = {}, AddMessage = function(self, m) table.insert(self.lines, m) end }
SlashCmdList = {}

local function fontstring(text)
  local fs = { _text = text, _shown = false }
  function fs:GetText() return self._text end
  function fs:SetText(t) self._text = t end
  function fs:Show() self._shown = true end
  function fs:SetPoint() end
  function fs:SetTextColor(...) self._color = {...} end
  function fs:GetFont() return "Fonts\\FRIZQT__.TTF", 16, "" end
  function fs:SetFont(p, s, fl) self._font = { p, s, fl } end
  function fs:SetShadowColor() end
  function fs:SetShadowOffset() end
  return fs
end

local frames = {}
function CreateFrame(_, name)
  local f = { _name = name, _scripts = {}, _shown = true, _events = {} }
  local noop = function() end
  for _, m in ipairs({"SetWidth","SetHeight","SetPoint","ClearAllPoints","SetMovable",
    "RegisterForDrag","StartMoving","StopMovingOrSizing",
    "SetBackdrop","SetBackdropColor"}) do f[m] = noop end
  f._alpha, f._mouse = 1, true
  function f:EnableMouse(on) self._mouse = on and true or false end
  function f:SetAlpha(a) self._alpha = a end
  function f:GetAlpha() return self._alpha end
  function f:SetScript(k, fn) self._scripts[k] = fn end
  function f:GetScript(k) return self._scripts[k] end
  function f:RegisterEvent(e) self._events[e] = true end
  function f:CreateFontString() return fontstring("") end
  function f:GetPoint() return "BOTTOM", nil, "BOTTOM", 0, 190 end
  function f:IsShown() return self._shown end
  function f:Hide() self._shown = false end
  function f:Show() self._shown = true end
  table.insert(frames, f)
  return f
end

-- ---- load --------------------------------------------------------------
local path = (arg and arg[1]) or "N64HUD.lua"
local chunk, err = loadfile(path)
if not chunk then print("LOAD ERROR: " .. tostring(err)); os.exit(1) end
local okload, lerr = pcall(chunk)
ok(okload, "addon file loads and executes without error", lerr)
ok(type(N64HUD) == "table", "N64HUD namespace exists")

local NS = N64HUD

-- 0.7.0: the shipped default is the "class" layout, checked in the last sections of this file.
-- Everything from here up to those sections pins the "bars" layout, 0.6.2's, which is kept whole.
ok(NS.DEFAULT_SCHEME == "class" and NS.scheme() == "class", "the layout shipped as the default is \"class\"")
NS.DEFAULT_SCHEME = "bars"
ok(NS.scheme() == "bars" and NS.kindDef() == NS.KINDS.n64, "with the default turned to \"bars\" the 0.6.2 tables are the ones in use")

-- ---- glyph mapping ----------------------------------------------------
print("\n[glyphFor]")
ok(NS.glyphFor("1") == "A", "slot 1 -> A")
ok(NS.glyphFor("TAB") == "Z", "TAB -> Z (targeting)")
ok(NS.glyphFor("SPACE") == "B", "SPACE -> B")
ok(NS.glyphFor("2") == NS.GLYPH["2"], "slot 2 -> C-up glyph")
ok(NS.glyphFor("s1") == "L+A", "abbreviated shift: s1 -> L+A", NS.glyphFor("s1"))
ok(NS.glyphFor("c1") == "R+A", "abbreviated ctrl: c1 -> R+A", NS.glyphFor("c1"))
ok(NS.glyphFor("SHIFT-TAB") == "L+Z", "full form SHIFT-TAB -> L+Z", NS.glyphFor("SHIFT-TAB"))
ok(NS.glyphFor("CTRL-TAB") == "R+Z", "full form CTRL-TAB -> R+Z", NS.glyphFor("CTRL-TAB"))
ok(NS.glyphFor("6") == NS.GLYPH["6"], "slot 6 marked unreachable, not blank")
-- negative cases: the mapper must REFUSE things it does not own
ok(NS.glyphFor("F9") == nil, "NEGATIVE unmapped key returns nil")
ok(NS.glyphFor("") == nil, "NEGATIVE empty string returns nil")
ok(NS.glyphFor(nil) == nil, "NEGATIVE nil returns nil")
ok(NS.glyphFor(7) == nil, "NEGATIVE non-string returns nil")
-- idempotence: a second pass must not re-wrap an already-glyphed label
ok(NS.glyphFor("A") == nil, "IDEMPOTENT already-relabelled 'A' is left alone")
ok(NS.glyphFor("L+A") == nil, "IDEMPOTENT 'L+A' is not re-prefixed")

-- ---- layer state -------------------------------------------------------
print("\n[layerState]")
ok(NS.layerState(false,false) == "BASE", "neither -> BASE")
ok(NS.layerState(true,false)  == "L",    "shift -> L")
ok(NS.layerState(false,true)  == "R",    "ctrl -> R")
ok(NS.layerState(true,true)   == "L+R",  "both -> L+R")
for _, s in ipairs({"BASE","L","R","L+R"}) do
  ok(NS.COLOR[s] ~= nil, "colour defined for layer " .. s)
end

-- 0.4.3: brighter R and L+R colours (#FFA64D, #E38CFF); each with a paired negative
print("\n[0.4.3 layer colours]")
local function near(c, r, g, b) return math.abs(c[1]-r)<0.01 and math.abs(c[2]-g)<0.01 and math.abs(c[3]-b)<0.01 end
ok(near(NS.COLOR["R"], 255/255, 166/255, 77/255), "R is #FFA64D")
ok(near(NS.COLOR["L+R"], 227/255, 140/255, 255/255), "L+R is #E38CFF")
ok(not near(NS.COLOR["R"], 1.00, 0.55, 0.20), "NEGATIVE: R is no longer the old dim orange")
ok(not near(NS.COLOR["L+R"], 0.85, 0.45, 1.00), "NEGATIVE: L+R is no longer the old dim violet")
ok(near(NS.COLOR["L"], 0.35, 0.80, 1.00), "L unchanged")

-- ---- relabel: positive -------------------------------------------------
print("\n[relabel POSITIVE -- ElvUI bar names present]")
for i = 1, 6 do
  _G["ElvUI_Bar1Button"..i] = {}
  _G["ElvUI_Bar1Button"..i.."HotKey"] = fontstring(tostring(i))
end
local scanned, relabelled = NS.relabel()
ok(scanned == 6, "scanned 6 fixtures", scanned)
ok(relabelled == 6, "relabelled all 6", relabelled)
ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "button 1 label is now A",
   _G["ElvUI_Bar1Button1HotKey"]:GetText())
ok(_G["ElvUI_Bar1Button1HotKey"]._shown == true, "relabelled hotkey was shown")

print("\n[relabel IDEMPOTENCE -- second pass on glyphed labels]")
local s2, r2 = NS.relabel()
ok(r2 == 0, "second pass relabels nothing", r2)
ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "label unchanged after second pass",
   _G["ElvUI_Bar1Button1HotKey"]:GetText())

-- ---- relabel: MUTATION TEST (must report zero) -------------------------
print("\n[relabel MUTATION -- wrong bar names, counter MUST report 0]")
for i = 1, 6 do
  _G["ElvUI_Bar1Button"..i] = nil
  _G["ElvUI_Bar1Button"..i.."HotKey"] = nil
end
for i = 1, 6 do
  _G["SomeOtherAddonButton"..i] = {}
  _G["SomeOtherAddonButton"..i.."HotKey"] = fontstring(tostring(i))
end
local s3, r3 = NS.relabel()
ok(s3 == 0, "MUTATION scanned 0 -- no known bar matched", s3)
ok(r3 == 0, "MUTATION relabelled 0 -- the counter CAN report failure", r3)
ok(_G["SomeOtherAddonButton1HotKey"]:GetText() == "1",
   "MUTATION foreign button was not touched", _G["SomeOtherAddonButton1HotKey"]:GetText())

-- ---- relabel: robustness ----------------------------------------------
print("\n[relabel ROBUSTNESS -- malformed buttons must not throw]")
_G["ActionButton1"] = {}                              -- button, no HotKey at all
_G["ActionButton2"] = { HotKey = fontstring("2") }     -- HotKey as field, not global
_G["ActionButton3"] = {}
_G["ActionButton3HotKey"] = { GetText = function() error("boom") end }  -- throws
local okcall, s4, r4 = pcall(NS.relabel)
ok(okcall, "relabel survives a button whose GetText throws", s4)
ok(s4 == 3, "scanned all three malformed buttons", s4)
ok(r4 == 1, "relabelled only the one that was valid (HotKey-as-field)", r4)
ok(_G["ActionButton2"].HotKey:GetText() == NS.GLYPH["2"],
   "HotKey-as-field path works", _G["ActionButton2"].HotKey:GetText())

-- ---- slash command wiring ---------------------------------------------
print("\n[slash command]")
ok(type(SlashCmdList["N64HUD"]) == "function", "/n64 handler registered")
if type(SlashCmdList["N64HUD"]) == "function" then
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("relabel")
  local joined = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(joined:find("scanned") ~= nil, "relabel prints a scanned/relabelled count", joined)
  ok(joined:find("ZERO") == nil, "one valid label left: no ZERO warning (0.4 counts labelled, not changed)", joined)
  -- a true zero: hide every known bar, then the warning must appear
  local saved = {}
  for _, pat in ipairs(NS.PATTERNS) do for i = 1, 12 do local n = pat:gsub("%%d", tostring(i)); if _G[n] then saved[n] = _G[n]; _G[n] = nil end end end
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("relabel")
  joined = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(joined:find("ZERO buttons found") ~= nil,
     "prints an explicit ZERO warning when nothing matched -- silent no-op impossible", joined)
  for n, v in pairs(saved) do _G[n] = v end
end


-- ---- layouts --------------------------------------------------------------
print("\n[layouts]")
ok(NS.setLayout("pve") == true, "setLayout pve accepted")
ok(NS.layout == "pve", "layout field updated")
local pveN = 0; for k in pairs(NS.LAYOUTS.pve) do if k:match("^%d$") then pveN = pveN + 1 end end
ok(pveN == 9, "pve exposes 9 ability glyphs", pveN)
ok(NS.glyphFor("9") ~= nil, "pve: slot 9 is a D-pad ability")

ok(NS.setLayout("pvp") == true, "setLayout pvp accepted")
local pvpN = 0; for k in pairs(NS.LAYOUTS.pvp) do if k:match("^%d$") then pvpN = pvpN + 1 end end
ok(pvpN == 7, "pvp exposes 7 ability glyphs", pvpN)
-- SAFETY: in pvp, 8 and 9 are TURN keys. Glyphing them as abilities would tell
-- the player a button does something it cannot do.
ok(NS.glyphFor("8") == nil, "SAFETY pvp: slot 8 is turn, not glyphed as ability")
ok(NS.glyphFor("9") == nil, "SAFETY pvp: slot 9 is turn, not glyphed as ability")
ok(NS.glyphFor("1") == "A", "pvp: slot 1 still A")

ok(NS.setLayout("nonsense") == false, "NEGATIVE unknown layout rejected")
ok(NS.layout == "pvp", "NEGATIVE rejected layout did not mutate state", NS.layout)
NS.setLayout("pve")

print("\n[slash: layout subcommand]")
if type(SlashCmdList["N64HUD"]) == "function" then
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("layout pvp")
  local j = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(NS.layout == "pvp", "/n64 layout pvp switched layout", NS.layout)
  ok(j:find("pvp") ~= nil, "/n64 layout pvp confirmed in chat", j)
  ok(N64HUDDB ~= nil and N64HUDDB.layout == "pvp", "layout persisted to saved vars")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("layout banana")
  j = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
  ok(j:find("unknown layout") ~= nil, "NEGATIVE bad layout name reported, not silently ignored", j)
  ok(NS.layout == "pvp", "NEGATIVE bad layout left state unchanged")
  NS.setLayout("pve")
end


-- ---- 0.4 additions ---------------------------------------------------------
print("\n[0.4 relabel counts: a second pass is not a failure]")
for i = 1, 9 do
  _G["ElvUI_Bar4Button"..i] = {}
  _G["ElvUI_Bar4Button"..i.."HotKey"] = fontstring(tostring(i))
end
NS.setLayout("pve")
local sA, rA, lA = NS.relabel()
ok(lA >= 9, "bar 4 (new pattern) is scanned and labelled", lA)
local sB, rB, lB = NS.relabel()
ok(rB == 0 and lB == lA, "second pass: nothing changed, same number labelled", rB .. "/" .. lB)
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("relabel")
local jj = table.concat(DEFAULT_CHAT_FRAME.lines, " | ")
ok(jj:find("ZERO") == nil, "no false ZERO warning on an already-labelled bar", jj)

print("\n[0.4 layout switch re-derives from the original key]")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == NS.LAYOUTS.pve["8"], "pve: key 8 shows its D-pad glyph")
SlashCmdList["N64HUD"]("layout pvp")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == "8", "SAFETY pvp: key 8 gets its own text back, no stale glyph", _G["ElvUI_Bar4Button8HotKey"]:GetText())
ok(_G["ElvUI_Bar4Button7HotKey"]:GetText() == NS.LAYOUTS.pvp["7"], "pvp: key 7 re-glyphed from its key, not from the old glyph", _G["ElvUI_Bar4Button7HotKey"]:GetText())
SlashCmdList["N64HUD"]("layout pve")
ok(_G["ElvUI_Bar4Button8HotKey"]:GetText() == NS.LAYOUTS.pve["8"], "back to pve: key 8 glyphed again")
ok(_G["ElvUI_Bar4Button7HotKey"]:GetText() == NS.LAYOUTS.pve["7"], "back to pve: key 7 shows the pve glyph", _G["ElvUI_Bar4Button7HotKey"]:GetText())

print("\n[0.4 events reuse one timer frame]")
local before = #frames
for _, f in ipairs(frames) do
  if f._events and f._events["ACTIONBAR_SLOT_CHANGED"] and f._scripts.OnEvent then
    for k = 1, 50 do f._scripts.OnEvent(f, "ACTIONBAR_SLOT_CHANGED") end
  end
end
ok(#frames == before, "50 events created no new frames", (#frames - before) .. " new")
local tm = NS.timer
ok(tm and tm._scripts.OnUpdate ~= nil, "the timer is armed after an event")
tm._scripts.OnUpdate(tm, 2.0)
ok(tm._scripts.OnUpdate == nil, "the timer disarms after it fires")

print("\n[0.4 slash: unknown words print help and do not toggle]")
local f = NS.frame
f:Show()
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("banana")
ok(f:IsShown(), "NEGATIVE unknown word left the indicator shown")
ok(table.concat(DEFAULT_CHAT_FRAME.lines, " "):find("/n64 = toggle") ~= nil, "unknown word printed the help line")
SlashCmdList["N64HUD"]("")
ok(not f:IsShown() and N64HUDDB.hidden == true, "bare /n64 toggles off and persists")
SlashCmdList["N64HUD"]("show")
ok(f:IsShown() and N64HUDDB.hidden == false, "/n64 show")
SlashCmdList["N64HUD"]("hide")
ok(not f:IsShown(), "/n64 hide")
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("status")
ok(table.concat(DEFAULT_CHAT_FRAME.lines, " "):find("version 0.8.0", 1, true) ~= nil, "/n64 status names the version (0.8.0)")
DEFAULT_CHAT_FRAME.lines = {}
SlashCmdList["N64HUD"]("  LAYOUT   PvP  ")
ok(NS.layout == "pvp", "case and spacing tolerated", NS.layout)
NS.setLayout("pve")

print("\n[polish P-N1: click-through until unlocked]")
local F = NS.frame
ok(F._mouse == false, "indicator ignores clicks after load", tostring(F._mouse))
SlashCmdList["N64HUD"]("unlock")
ok(F._mouse == true and NS.unlocked, "/n64 unlock takes the mouse")
SlashCmdList["N64HUD"]("lock")
ok(F._mouse == false and not NS.unlocked, "/n64 lock gives clicks back to the game")
F._scripts.OnDragStart(F)  -- must be a no-op while locked (stub StartMoving is a no-op too, so check no error)
ok(true, "drag start while locked does not error")
N64HUDDB.pos = { "TOP", "TOP", 1, 2 }
SlashCmdList["N64HUD"]("reset")
ok(N64HUDDB.pos == nil, "/n64 reset forgets the saved position")

print("\n[polish P-N2: event-driven layer, no polling]")
ok(NS.modEvent == true, "MODIFIER_STATE_CHANGED registered")
ok(NS.modFrame._events["MODIFIER_STATE_CHANGED"] == true, "the event is on the modifier frame")
ok(F._scripts.OnUpdate == nil, "NEGATIVE no per-frame poll on the indicator when the event exists")
local function settle() local fd = NS.fader; for _ = 1, 20 do if fd._scripts.OnUpdate then fd._scripts.OnUpdate(fd, 0.02) end end end
SHIFT, CTRL = true, false
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.label:GetText() == "L", "shift -> L on the event, no tick needed", NS.label:GetText())
SHIFT, CTRL = true, true
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.label:GetText() == "L+R", "shift+ctrl -> L+R", NS.label:GetText())

print("\n[polish P-N3: quiet BASE with a short fade]")
settle()
ok(math.abs(F._alpha - 1.0) < 1e-6, "lit while a modifier is held", F._alpha)
SHIFT, CTRL = false, false
NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
ok(NS.fader._scripts.OnUpdate ~= nil, "a fade is running after release")
NS.fader._scripts.OnUpdate(NS.fader, 0.06)
ok(F._alpha < 1.0 and F._alpha > 0, "mid-fade alpha is between lit and hidden", F._alpha)
settle()
ok(math.abs(F._alpha) < 1e-6 and NS.QUIET_ALPHA == 0, "0.7.0: with nothing held the label is not drawn (it sat at 0.30 up to 0.6.2)", F._alpha)
ok(NS.fader._scripts.OnUpdate == nil, "NEGATIVE the fade removes its OnUpdate when done")
SlashCmdList["N64HUD"]("quiet off"); settle()
ok(math.abs(F._alpha - 1.0) < 1e-6 and N64HUDDB.quiet == false, "/n64 quiet off keeps BASE lit and persists", F._alpha)
SlashCmdList["N64HUD"]("quiet on"); settle()
ok(math.abs(F._alpha) < 1e-6 and N64HUDDB.quiet == true, "/n64 quiet on hides BASE again", F._alpha)
SlashCmdList["N64HUD"]("unlock"); settle()
ok(math.abs(F._alpha - 1.0) < 1e-6, "unlocked: fully lit so you can see what you drag", F._alpha)
SlashCmdList["N64HUD"]("lock"); settle()
ok(math.abs(F._alpha) < 1e-6, "locked again: hidden", F._alpha)

-- ---- 0.4.1 additions -------------------------------------------------------
print("\n[0.4.1/0.4.2 glyphs: every direction distinct, and plain ASCII]")
for _, lay in ipairs({ "pve", "pvp" }) do
  local G = NS.LAYOUTS[lay]
  local seen, dup = {}, nil
  for k, v in pairs(G) do if seen[v] then dup = k .. "/" .. seen[v] end; seen[v] = k end
  ok(dup == nil, lay .. ": no two keys share one glyph", dup)
end
ok(NS.LAYOUTS.pve["5"] ~= NS.LAYOUTS.pve["2"], "pve: C-left differs from C-up")
ok(NS.LAYOUTS.pve["9"] ~= NS.LAYOUTS.pve["6"], "pve: D-left differs from D-up")
-- 0.4.2: the labels are ASCII, because the bar font drew U+25B2/25B6/25BC/25C0 as one
-- identical fallback shape (11 Dec). Strip the colour codes, then demand 7-bit bytes.
local function bare(v) return (v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for _, lay in ipairs({ "pve", "pvp" }) do
  local nonascii = nil
  for k, v in pairs(NS.LAYOUTS[lay]) do if bare(v):find("[\128-\255]") then nonascii = k end end
  ok(nonascii == nil, lay .. ": every label is plain ASCII", nonascii)
end
ok(bare(NS.LAYOUTS.pve["2"]) == "C^" and bare(NS.LAYOUTS.pve["3"]) == "C>"
  and bare(NS.LAYOUTS.pve["4"]) == "Cv" and bare(NS.LAYOUTS.pve["5"]) == "C<", "pve: C labels read C^ C> Cv C<")
ok(bare(NS.LAYOUTS.pve["6"]) == "D^" and bare(NS.LAYOUTS.pve["7"]) == "D>"
  and bare(NS.LAYOUTS.pve["8"]) == "Dv" and bare(NS.LAYOUTS.pve["9"]) == "D<", "pve: D labels read D^ D> Dv D<")
ok(bare(NS.LAYOUTS.pvp["2"]) == "C^" and bare(NS.LAYOUTS.pvp["5"]) == "C<"
  and bare(NS.LAYOUTS.pvp["6"]) == "D^" and bare(NS.LAYOUTS.pvp["7"]) == "Dv", "pvp: C^ C< and the two D slots D^ Dv")
ok(NS.LAYOUTS.pve["5"]:find("\226", 1, true) == nil, "NEGATIVE pve: C-left carries no multi-byte glyph")
ok(NS.glyphFor("s-5") == "L+" .. NS.LAYOUTS.pve["5"], "Shift-5 reads L+C<", NS.glyphFor("s-5"))
print("\n[0.4.1 indicator font: outlined, failure tolerated; 0.7.0: at the HUD's size, 16]")
ok(NS.label and NS.label._font and NS.label._font[2] == 16 and NS.LABEL_SIZE == 16 and NS.label._font[3] == "OUTLINE", "label set to 16 OUTLINE", NS.label and NS.label._font and NS.label._font[3])
do
  local saved = CreateFrame
  local broke = false
  CreateFrame = function(...) local f = saved(...); local cfs = f.CreateFontString
    f.CreateFontString = function(self, ...) local fs = cfs(self, ...); fs.GetFont = function() broke = true; error("no font") end; return fs end
    return f end
  local chunk2 = loadfile(path)
  local okl, e2 = pcall(chunk2)
  NS.DEFAULT_SCHEME = "bars"   -- loading the file again set the shipped default again (0.7.0)
  CreateFrame = saved
  ok(broke and okl, "NEGATIVE a failing GetFont does not stop the addon loading", e2)
end
-- ---- 0.5: the pad itself -----------------------------------------------------
-- Stubs for the client's pad, settings and binding doors. They are defined here, after
-- the 0.4 checks, so everything above ran as it does on a client with no pad interface.
local unpack = unpack or table.unpack
local PADS = {}
local function pad(id, name, style) return { id = id, name = name, style = style, buttons = { false, false, false, false }, axes = { 0, 0 } } end
local function findpad(id) for _, p in ipairs(PADS) do if p.id == id then return p end end end
local CV, BIND, ORDER, SAVES, COMBAT, CLOCK = {}, {}, {}, 0, false, 100
-- As seen in game on 14 Dec 2026: besides the pad's listings the client lists an id 5 that has a
-- mapped state and no raw state. It is there with or without a pad in these tests.
local GHOST = true
local function installStubs()
  C_GamePad = {
    GetAllDeviceIDs = function() local t = {}; for _, p in ipairs(PADS) do t[#t + 1] = p.id end; if GHOST then t[#t + 1] = 5 end; return t end,
    GetDeviceRawState = function(id) local p = findpad(id); if p then return { name = p.name, vendorID = 11, productID = 22,
      rawButtonCount = #p.buttons, rawAxisCount = #p.axes, rawButtons = p.buttons, rawAxes = p.axes } end end,
    GetDeviceMappedState = function(id) if id == 5 and GHOST then return { labelStyle = "Reverse" } end
      local p = findpad(id); if p then return { name = p.name, labelStyle = p.style } end end,
    GetActiveDeviceID = function() return PADS[1] and PADS[1].id or 0 end,
    GetCombinedDeviceID = function() return 0 end,
  }
  C_CVar = {
    GetCVar = function(n) return CV[n] end,
    SetCVar = function(n, v) if CV[n] == nil then error("no such setting") end; CV[n] = tostring(v); return true end,
  }
  Enum = { InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 }, SoftTargetEnableFlags = { None = 0, Gamepad = 1, Kbm = 2, Any = 3 } }
  function GetBindingAction(key) return BIND[key] or "" end
  function SetBinding(key, cmd)
    if cmd == nil then BIND[key] = nil; return true end
    local seen = false
    for _, k in ipairs(ORDER) do if k == key then seen = true end end
    if not seen then ORDER[#ORDER + 1] = key end
    BIND[key] = cmd
    return true
  end
  function GetBindingKey(cmd) local out = {}; for _, k in ipairs(ORDER) do if BIND[k] == cmd then out[#out + 1] = k end end; return unpack(out) end
  function SaveBindings() SAVES = SAVES + 1 end
  function GetCurrentBindingSet() return 2 end
  function InCombatLockdown() return COMBAT end
  function GetTime() return CLOCK end
end
local function resetWorld()
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse"), pad(2, "N64 Controller", "Generic") }
  -- as on 14 Dec: the game's Gamepad interface on, pad input and the layer settings at rest.
  -- GamePadEmulateAlt and the CameraFollow settings are left out: "a setting this client lacks".
  CV = { GamePadEnable = "0", GamePadSingleActiveID = "0", GamePadEmulateShift = "none", GamePadEmulateCtrl = "none",
    InputDeviceInterfaceStyle = "1", softTargetEnemy = "1", GamepadCameraFollowOnStick = "0", SoftTargetInteract = "1" }
  BIND, ORDER, SAVES, COMBAT = {}, {}, 0, false
  -- his bars as seen on 14 Dec: left block 1 to 6 under Shift-1 to 6, middle block Q E R T Y H under
  -- G F S X Z C, right block 7 to = ; and V, B, the backtick and u-grave keys of his own list.
  for i, k in ipairs({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" }) do SetBinding(k, "ACTIONBUTTON" .. i) end
  for i = 1, 6 do SetBinding("SHIFT-" .. i, "CLICK ElvUI_Bar3Button" .. i .. ":LeftButton") end
  for i, k in ipairs({ "Q", "E", "R", "T", "Y", "H" }) do SetBinding(k, "CLICK ElvUI_Bar7Button" .. i .. ":LeftButton") end
  for i, k in ipairs({ "G", "F", "S", "X", "Z" }) do SetBinding(k, "CLICK ElvUI_Bar8Button" .. i .. ":LeftButton") end  -- in this world C does nothing
  SetBinding("V", "NAMEPLATES"); SetBinding("B", "OPENALLBAGS")
  SetBinding("\195\153", "CLICK ElvUI_Bar9Button2:LeftButton")   -- this world spells u-grave as the capital; the backtick key does nothing
  SetBinding("PAD1", "JUMP"); SetBinding("PADLTRIGGER", "TARGETNEARESTENEMY")
  N64HUDDB = {}
  NS.learning, NS.pending, NS.device, NS.padPresent, NS.alert = nil, nil, nil, nil, nil
  NS.setPadmap(nil)
end
-- what the tests pretend the client calls the buttons; a real table comes from /n64 learn
local FAKE = { PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADLSHOULDER = "L", PADRSHOULDER = "R", PADFORWARD = "START",
  PAD4 = "CU", PADRSTICK = "CR", PAD3 = "CD", PADBACK = "CL", PADDUP = "DU", PADDRIGHT = "DR", PADDDOWN = "DD", PADDLEFT = "DL", PADRTRIGGER = "ZR" }
local function learnt() N64HUDDB.padmaps = { ["Nintendo N64 Controller"] = FAKE } end
local function clearBars()
  for _, pat in ipairs(NS.PATTERNS) do for i = 1, 12 do local n = pat:gsub("%%d", tostring(i)); _G[n] = nil; _G[n .. "HotKey"] = nil end end
end
local function barbutton(target) local b = { _alpha = 1, keyBoundTarget = target }
  function b:SetAlpha(a) self._alpha = a end
  function b:GetAlpha() return self._alpha end
  return b end
local function chat() return table.concat(DEFAULT_CHAT_FRAME.lines, " | ") end
local function has(list, name, value) for _, kv in ipairs(list) do if kv[1] == name then return value == nil or kv[2] == value end end; return false end

print("\n[0.5 keys: split, layer, short form]")
do
  local b, m = NS.splitKey("ALT-CTRL-SHIFT-PAD1")
  ok(b == "PAD1" and m.ALT and m.CTRL and m.SHIFT, "ALT-CTRL-SHIFT-PAD1 splits into PAD1 and three modifiers", b)
  b, m = NS.splitKey("SHIFT--")
  ok(b == "-" and m.SHIFT, "the minus key survives: SHIFT-- is Shift and -", b)
  b, m = NS.splitKey("-")
  ok(b == "-" and next(m) == nil, "a bare minus key has no modifier", b)
  b, m = NS.splitKey("FOO-1")
  ok(b == "FOO-1" and next(m) == nil, "NEGATIVE an unknown prefix is not taken for a modifier", b)
  ok(NS.splitKey("") == nil and NS.splitKey(nil) == nil, "NEGATIVE empty and nil split to nil")
  ok(NS.modKey({}) == "" and NS.modKey({ SHIFT = true }) == "S" and NS.modKey({ CTRL = true, SHIFT = true }) == "SC", "layer keys: plain, S, SC")
  ok(NS.shortKey("SHIFT-1") == "S1" and NS.shortKey("CTRL-Q") == "CQ" and NS.shortKey("MOUSEWHEELUP") == "MwU", "short forms S1, CQ, MwU", NS.shortKey("SHIFT-1"))
  ok(NS.isPadKey("PAD1") and NS.isPadKey("PADLTRIGGER") and not NS.isPadKey("P") and not NS.isPadKey("1"), "pad keys start with PAD, and P or 1 do not")
end

print("\n[0.5 this pad's button table and chords]")
installStubs(); resetWorld(); clearBars()
ok(#NS.BUTTONS == 15, "fifteen N64 buttons are asked for", #NS.BUTTONS)
ok(next(NS.DEVICE_MAPS) == nil, "no built-in button table is shipped before a reading exists")
ok(NS.setPadmap({ PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADRSHOULDER = "R", PADX = "NOPE" }) == 4, "four known rows kept, the unknown button id dropped")
ok(NS.padmap.PADX == nil, "NEGATIVE an id that is no N64 button is not kept")
ok(NS.chordKey("A") == "PAD1", "A -> PAD1", NS.chordKey("A"))
ok(NS.chordKey("Z+A") == "SHIFT-PAD1", "Z+A -> SHIFT-PAD1", NS.chordKey("Z+A"))
ok(NS.chordKey("R+A") == "CTRL-PAD1", "R+A -> CTRL-PAD1", NS.chordKey("R+A"))
ok(NS.chordKey("Z+R+A") == "CTRL-SHIFT-PAD1" and NS.chordKey("r+z+a") == "CTRL-SHIFT-PAD1", "both layers, either order, in the client's order")
do
  local k, why = NS.chordKey("L+A")
  ok(k == nil and why == "L holds no layer", "NEGATIVE L holds no layer", why)
  k, why = NS.chordKey("Q")
  ok(k == nil and why == "no such button", "NEGATIVE Q is no N64 button", why)
  k, why = NS.chordKey("CU")
  ok(k == nil and why == "button not known on this pad", "NEGATIVE a button the pad's table lacks is refused, not guessed", why)
  k, why = NS.chordKey("Z+Z")
  ok(k == nil, "NEGATIVE a layer button cannot hold itself", why)
  NS.setPadmap({ PAD1 = "A" })
  k, why = NS.chordKey("Z+A")
  ok(k == nil and why == "layer button Z not known on this pad", "NEGATIVE a layer whose button the pad's table lacks is refused", why)
  NS.setPadmap({ PAD1 = "A", PAD2 = "B", PADLTRIGGER = "Z", PADRSHOULDER = "R" })
end
NS.padPresent = true
ok(NS.glyphForKey("SHIFT-PAD1") == "Z+A" and select(2, NS.glyphForKey("SHIFT-PAD1")) == "pad", "SHIFT-PAD1 reads Z+A with a pad in use", NS.glyphForKey("SHIFT-PAD1"))
ok(NS.glyphForKey("CTRL-SHIFT-PAD2") == "Z+R+B", "both layers read Z+R+B", NS.glyphForKey("CTRL-SHIFT-PAD2"))
ok(NS.glyphForKey("PAD9") == nil and NS.glyphForKey("META-PAD1") == nil, "NEGATIVE an unknown pad button and a Meta chord get no label")
ok(NS.layerState(true, false) == "Z" and NS.layerState(false, true) == "R" and NS.layerState(true, true) == "Z+R", "with a pad the layers are named Z, R, Z+R", NS.layerState(true, true))
-- 0.7.0: this table has no ZR, so no pad button can be holding Alt: the label says the key
ok(NS.layerState(false, false, true) == "ALT" and NS.layerState(true, false, true) == "Z+ALT", "0.7.0: Alt with no ZR on the pad's table reads ALT, the key that holds it", NS.layerState(true, false, true))
ok(NS.layerColor(true, false) == NS.COLOR["L"] and NS.layerColor(false, true) == NS.COLOR["R"] and NS.layerColor(true, true) == NS.COLOR["L+R"], "layer colours go by what is held, not by the name")
NS.padPresent = false
ok(NS.layerState(true, false) == "SHIFT" and NS.layerState(false, true) == "CTRL" and NS.layerState(false, false, false, true) == "CMD", "0.7.0: without a pad the keyboard's own names show (SHIFT, CTRL, CMD), not L and R", NS.layerState(true, false))

print("\n[0.5 which listing of the pad]")
do
  local saved = C_GamePad; C_GamePad = nil
  local d, can = NS.padDevices()
  ok(#d == 0 and can == false, "NEGATIVE a client without the pad interface says so")
  C_GamePad = saved
  d, can = NS.padDevices()
  ok(#d == 2 and can == true and d[1].name == "Nintendo N64 Controller" and d[2].buttons == 4, "two listings read with name and raw counts", #d)
  ok(#C_GamePad.GetAllDeviceIDs() == 3, "the client lists three ids: two listings and an entry with no raw state")
  ok(NS.pickDevice(d).id == 2, "nothing chosen or learnt: the listing named in NS.PREFER_DEVICE is tried first")
  ok(NS.pickDevice({ { id = 1, name = "N64 Controller", style = "Generic" }, { id = 2, name = "y", style = "Reverse" } }).id == 1, "and that holds whichever comes first")
  ok(NS.pickDevice({ { id = 1, name = "x", style = "Generic" }, { id = 2, name = "y", style = "Reverse" } }).id == 1, "NEGATIVE the label style alone does not decide: the lowest id")
  ok(NS.pickDevice({ { id = 3, name = "x" }, { id = 2, name = "y" } }).id == 2, "nothing to tell them apart: the lowest id")
  ok(NS.pickDevice(d, "N64 Controller").id == 2, "a name chosen before wins")
  N64HUDDB.padmaps = { ["Nintendo N64 Controller"] = { PAD1 = "A" } }
  ok(NS.pickDevice(d).id == 1, "a listing whose buttons are known beats the one tried first")
  N64HUDDB.padmaps = nil
  ok(NS.pickDevice({}) == nil and NS.pickDevice(nil) == nil, "NEGATIVE no listing, no pick")
  ok(NS.pickDevice(d, "Ultra Ball").id == 2, "NEGATIVE a remembered name that is not connected falls back, it does not fail")
end

print("\n[0.5 settings lists]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  local s = NS.padSettings({ id = 1 })
  ok(has(s, "GamePadEnable", "1") and has(s, "GamePadSingleActiveID", "1"), "pad input on, and one listing kept")
  ok(has(s, "GamePadEmulateShift", "PADLTRIGGER") and has(s, "GamePadEmulateCtrl", "PADRSHOULDER"), "Z holds Shift and R holds Ctrl, by the client's names")
  ok(has(s, "GamePadEmulateAlt", "PADRTRIGGER"), "ZR holds Alt, by the client's name")
  N64HUDDB.mods = { SHIFT = "Z", CTRL = "R" }
  ok(has(NS.padSettings({ id = 1 }), "GamePadEmulateAlt", "none"), "a layer nobody holds is cleared")
  N64HUDDB.mods = nil
  ok(has(s, "GamepadCameraFollowOnStick", "1"), "one stick: the camera follows")
  ok(not has(s, "InputDeviceInterfaceStyle"), "NEGATIVE on your own bars the pad list does not touch the interface style")
  local k = NS.keptSettings()
  ok(has(k, "softTargetEnemy", "3") and has(k, "InputDeviceInterfaceStyle", "0"), "kept either way: action targeting on, the game's Gamepad interface off")
  N64HUDDB.ui = "game"
  s, k = NS.padSettings({ id = 1 }), NS.keptSettings()
  ok(has(s, "InputDeviceInterfaceStyle", "1") and not has(s, "GamepadCameraFollowOnStick"), "/n64 ui game: the game's interface while the pad is there, and its own camera settings")
  ok(not has(k, "InputDeviceInterfaceStyle"), "NEGATIVE /n64 ui game does not force the interface off")
  N64HUDDB.ui = nil
  N64HUDDB.cvars = { GamepadCameraFollowOnStick = false, Sound_EnableMusic = "0" }
  s = NS.padSettings({ id = 1 })
  ok(not has(s, "GamepadCameraFollowOnStick") and has(s, "Sound_EnableMusic", "0"), "a built-in setting can be unset and another added")
  N64HUDDB.cvars = nil
end

print("\n[0.5 setup: settings and bindings on, and off again]")
resetWorld(); learnt()
do
  local okA, r = NS.applyPad()
  ok(okA and r.device.id == 1 and r.devices == 2, "applied to listing 1 of 2", tostring(r))
  ok(CV.GamePadEnable == "1" and CV.GamePadSingleActiveID == "1", "pad input on and the second listing cut out")
  ok(CV.GamePadEmulateShift == "PADLTRIGGER" and CV.GamePadEmulateCtrl == "PADRSHOULDER", "the two layer buttons are set")
  ok(CV.InputDeviceInterfaceStyle == "0" and CV.softTargetEnemy == "3", "the game's Gamepad interface is off and action targeting is on")
  local miss = table.concat(r.missing, " ")
  ok(miss:find("GamePadEmulateAlt", 1, true) and miss:find("CameraFollowYawSpeed", 1, true), "settings this client lacks are named, not invented", miss)
  ok(CV.GamePadEmulateAlt == nil and CV.CameraFollowYawSpeed == nil, "NEGATIVE a missing setting was not created")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["1"] == "ACTIONBUTTON1", "A does what key 1 does, and key 1 keeps its binding")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "Z+A does what Shift-1 does: Z is Shift, as on the keyboard", BIND["SHIFT-PAD1"])
  ok(BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton" and BIND["CTRL-SHIFT-PAD1"] == "CLICK ElvUI_Bar8Button1:LeftButton", "R+A is Q and Z+R+A is G, the key above it", tostring(BIND["CTRL-SHIFT-PAD1"]))
  ok(BIND["CTRL-PADRSTICK"] == "CLICK ElvUI_Bar7Button6:LeftButton" and BIND["H"] == "CLICK ElvUI_Bar7Button6:LeftButton", "R+C right is the H key, which keeps its binding")
  ok(BIND["ALT-PAD1"] == nil and BIND["ALT-SHIFT-PAD1"] == nil, "NEGATIVE this client cannot make ZR hold Alt, so the right block stays on the keyboard")
  ok(BIND["PADDUP"] == "NAMEPLATES" and BIND["PADDRIGHT"] == "OPENALLBAGS", "D-pad up and right do what V and B do")
  ok(BIND["PADDLEFT"] == "CLICK ElvUI_Bar9Button2:LeftButton", "D-pad left copies the u-grave key under the spelling this client uses", tostring(BIND["PADDLEFT"]))
  ok(BIND["PADDDOWN"] == nil, "NEGATIVE the backtick key does nothing here, so D-pad down is left alone")
  ok(BIND["SHIFT-PADDUP"] == "TOGGLEAUTORUN" and BIND["SHIFT-PADDLEFT"] == "OPENALLBAGS", "Z with the D-pad runs the errands")
  ok(BIND["SHIFT-1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "NEGATIVE Shift-1 keeps its binding on the keyboard")
  ok(BIND["PADRTRIGGER"] == "JUMP" and BIND["PADFORWARD"] == "TARGETNEARESTENEMYPLAYER", "ZR holds no layer here, so ZR jumps; Start takes the nearest enemy player")
  ok(BIND["PADLTRIGGER"] == nil, "a button that holds a layer loses its own command")
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == nil, "NEGATIVE a key that does nothing (C) is not copied")
  ok(N64HUDDB.bindrec.account["PAD1"] == "JUMP" and N64HUDDB.bindrec.account["PADLTRIGGER"] == "TARGETNEARESTENEMY", "what the pad keys did before is recorded")
  ok(N64HUDDB.saved.cvars.GamePadEnable == "0" and N64HUDDB.kept.softTargetEnemy == "1" and N64HUDDB.kept.InputDeviceInterfaceStyle == "1", "every earlier value is recorded")
  ok(SAVES == 1, "bindings saved once", SAVES)
  local okB, r2 = NS.applyPad()
  ok(okB and r2.settings == 0 and r2.bound == 0 and SAVES == 1, "a second pass changes nothing", r2.settings .. "/" .. r2.bound)
  ok(N64HUDDB.saved.cvars.GamePadEnable == "0" and N64HUDDB.bindrec.account["PAD1"] == "JUMP", "NEGATIVE the record is not overwritten with the pad's own values")
  local okR, n = NS.restorePad()
  ok(okR and CV.GamePadEnable == "0" and CV.GamePadEmulateShift == "none" and CV.GamePadSingleActiveID == "0", "pad gone: its settings are back", tostring(n))
  ok(CV.softTargetEnemy == "3" and CV.InputDeviceInterfaceStyle == "0", "action targeting and your own interface stay as set")
  ok(BIND["PAD1"] == "ACTIONBUTTON1", "the bindings stay for the next connect")
  ok(select(1, NS.restorePad()) == false, "NEGATIVE nothing to put back twice")
  NS.applyPad()
  local okU, nU, bU = NS.undoAll()
  ok(okU and CV.softTargetEnemy == "1" and CV.InputDeviceInterfaceStyle == "1" and CV.GamePadEnable == "0", "/n64 undo: every setting as before", tostring(nU))
  ok(BIND["PAD1"] == "JUMP" and BIND["PADLTRIGGER"] == "TARGETNEARESTENEMY" and BIND["SHIFT-PAD1"] == nil, "/n64 undo: every pad key as before", tostring(bU))
  ok(BIND["1"] == "ACTIONBUTTON1", "NEGATIVE undo never touched a keyboard key")
  ok(N64HUDDB.auto == false and N64HUDDB.saved == nil, "undo also stops the automatic switch")
end

print("\n[0.5 never in a fight, never without a pad]")
resetWorld(); learnt()
do
  COMBAT = true
  local okA, why = NS.applyPad()
  ok(okA == false and NS.pending == "apply" and CV.GamePadEnable == "0" and BIND["PAD1"] == "JUMP", "NEGATIVE in combat nothing is set, it waits", why)
  ok(select(1, NS.undoAll()) == false, "NEGATIVE no undo in combat either")
  COMBAT = false
  PADS = {}
  okA, why = NS.applyPad()
  ok(okA == false and why == "no pad connected", "NEGATIVE no pad, no change", why)
end

print("\n[0.5 automatic switch on connect and disconnect]")
resetWorld(); learnt()
do
  ok(NS.sync() == "automatic switching is off" and CV.GamePadEnable == "0", "NEGATIVE before /n64 setup a pad changes nothing")
  ok(NS.padPresent == true and NS.device.id == 1, "the pad is seen all the same")
  N64HUDDB.auto = true
  ok(NS.sync() == "settings on" and CV.GamePadEnable == "1", "after setup: a pad puts its settings on")
  PADS = {}
  ok(NS.sync() == "settings back" and CV.GamePadEnable == "0" and NS.padPresent == false, "the pad leaves: settings back")
  ok(NS.sync() == "no pad", "and a second look finds nothing left to do")
  ok(#C_GamePad.GetAllDeviceIDs() == 1 and NS.padPresent == false, "NEGATIVE the entry with no raw state alone is no pad")
  GHOST = false
  ok(NS.sync() == "no pad" and NS.padPresent == false, "and neither is an empty list")
  GHOST = true
end

print("\n[0.5 the binding list]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  local list, skipped = NS.resolveBinds()
  ok(#NS.DEFAULT_BINDS == 50 and #list == 36 and #skipped == 14, "36 of the 50 built-in chords resolve here: no Alt layer in this world, and two keys do nothing", #list .. "/" .. #skipped)
  ok(skipped[1].chord == "Z+R+CR" and skipped[1].why == "key C does nothing" and skipped[14].chord == "DD" and skipped[14].why == "key ` does nothing", "each one left out is named with its reason", skipped[1].why .. " / " .. skipped[14].why)
  ok(skipped[2].chord == "ZR+A" and skipped[2].why == "this client cannot make a pad button hold Alt" and skipped[13].chord == "Z+ZR+CR", "the twelve chords of the right block say why", skipped[2].why)
  do local rows, n = { "A", "Z+A", "R+A", "Z+R+A", "ZR+A", "Z+ZR+A" }, 0
    local keys = { A = "1", ["Z+A"] = "SHIFT-1", ["R+A"] = "Q", ["Z+R+A"] = "G", ["ZR+A"] = "7", ["Z+ZR+A"] = "SHIFT-Y" }
    for _, e in ipairs(NS.DEFAULT_BINDS) do if keys[e[1]] and keys[e[1]] == e[2] then n = n + 1 end end
    ok(n == #rows, "six rows, one per bar row: left 1 / Shift-1, middle Q / G, right 7 / Shift-Y, each upper key the one above the lower", n) end
  do local n = 0
    for _, e in ipairs(NS.DEFAULT_BINDS) do if e[2] and e[2]:find("^SHIFT%-") and not e[1]:find("^Z%+") then n = n + 1 end end
    ok(n == 0, "NEGATIVE a Shift key is only ever on a chord that holds Z, so the pad never adds a modifier the key lacks") end
  do local seen, dup = {}, false
    for _, e in ipairs(NS.DEFAULT_BINDS) do if seen[e[1]] then dup = true end; seen[e[1]] = true end
    ok(not dup, "NEGATIVE no chord is in the built-in list twice") end
  do local want = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "Q", "E", "R", "T", "Y", "S", "F", "G", "H", "Z", "X", "C", "V", "B", "`" }
    local have, all = {}, true
    for _, e in ipairs(NS.DEFAULT_BINDS) do if e[2] then have[e[2]] = true end end
    for _, k in ipairs(want) do if not have[k] then all = false end end
    ok(all, "every key of his own list has a pad chord (u-grave is checked above)") end
  do local dl
    for _, e in ipairs(list) do if e.chord == "DL" then dl = e end end
    ok(dl and dl.from == "\195\153", "a key with two spellings is copied under the one that does something") end
  NS.setPadmap({ PAD1 = "A" })
  list, skipped = NS.resolveBinds()
  ok(#list == 1 and list[1].chord == "A", "NEGATIVE with one known button only that one resolves", #list)
  NS.loadDeviceMap(PADS[1])
  N64HUDDB.binds = { { "A", "2" }, { "ZR", cmd = "TOGGLEAUTORUN" } }
  list = NS.resolveBinds()
  ok(#list == 2 and list[1].command == "ACTIONBUTTON2" and list[2].command == "TOGGLEAUTORUN", "your own list replaces the built-in one")
  N64HUDDB.binds = nil
end

print("\n[0.5 labels from the real bindings]")
resetWorld(); learnt(); clearBars()
for i = 1, 6 do
  _G["ElvUI_Bar1Button" .. i] = barbutton("ACTIONBUTTON" .. i); _G["ElvUI_Bar1Button" .. i .. "HotKey"] = fontstring(tostring(i))
  _G["ElvUI_Bar3Button" .. i] = barbutton(); _G["ElvUI_Bar3Button" .. i .. "HotKey"] = fontstring("S" .. i)
  _G["ElvUI_Bar7Button" .. i] = barbutton(); _G["ElvUI_Bar7Button" .. i .. "HotKey"] = fontstring(({ "Q", "E", "R", "T", "Y", "H" })[i])
end
_G["ElvUI_Bar9Button1"] = barbutton(); _G["ElvUI_Bar9Button1HotKey"] = fontstring("F9")
SetBinding("F9", "CLICK ElvUI_Bar9Button1:LeftButton")
do
  N64HUDDB.auto = true; NS.sync()
  local s, r, l = NS.relabel()
  ok(s == 19 and l == 18, "19 buttons scanned, the 18 with a pad binding labelled", s .. "/" .. l)
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A", "key 1's button reads A", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar1Button3HotKey"]:GetText() == NS.GLYPHOF.CD, "key 3's button reads C down")
  ok(_G["ElvUI_Bar7Button1HotKey"]:GetText() == "R+A", "Q's button reads R+A", _G["ElvUI_Bar7Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar3Button1HotKey"]:GetText() == "Z+A", "Shift-1's button reads Z+A", _G["ElvUI_Bar3Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar9Button1HotKey"]:GetText() == "F9", "NEGATIVE a button with no pad binding keeps its own text")
  local _, r2, l2 = NS.relabel()
  ok(r2 == 0 and l2 == 18, "a second pass changes nothing")
  PADS = {}; NS.sync()
  NS.relabel()
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "1" and _G["ElvUI_Bar7Button1HotKey"]:GetText() == "Q", "pad gone: every hotkey has its own text back", _G["ElvUI_Bar7Button1HotKey"]:GetText())
  ok(NS.lastLabelled == 0, "and none counts as labelled")
  -- the bar itself may show the pad key once one is bound; without a pad the keyboard key is what helps
  _G["ElvUI_Bar1Button2HotKey"]:SetText("PAD2")
  NS.relabel()
  ok(_G["ElvUI_Bar1Button2HotKey"]:GetText() == "2", "no pad, and the bar shows the pad key: the keyboard key is shown instead", _G["ElvUI_Bar1Button2HotKey"]:GetText())
  ok(NS.looksLikePadText("PAD2") and NS.looksLikePadText("|A:Gamepad_Gen_1_32:14:14|a") and not NS.looksLikePadText("S2"), "pad texts are told from keyboard texts")
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }; NS.sync(); NS.relabel()
  ok(_G["ElvUI_Bar1Button2HotKey"]:GetText() == "B", "pad back: B again", _G["ElvUI_Bar1Button2HotKey"]:GetText())
  SlashCmdList["N64HUD"]("labels off")
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "1", "/n64 labels off gives the text back with a pad connected", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  SlashCmdList["N64HUD"]("labels auto")
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "A" and NS.labelMode() == "pad", "/n64 labels auto follows the pad on a client that has the interface")
end

print("\n[0.5 spotlight: the held layer stays bright]")
do
  local b1, s1, f9 = _G["ElvUI_Bar1Button1"], _G["ElvUI_Bar3Button1"], _G["ElvUI_Bar9Button1"]
  ok(NS.spotlight("S") == 13 and b1._alpha == 0.30 and f9._alpha == 0.30 and s1._alpha == 1, "Z held: the 13 buttons off the Z layer dim, the Shift row stays", b1._alpha)
  ok(NS.spotlight("") == 0 and b1._alpha == 1 and f9._alpha == 1, "released: every button back to its own alpha", b1._alpha)
  b1._alpha = 0.6
  NS.spotlight("S"); NS.spotlight("")
  ok(b1._alpha == 0.6, "a button that was already faded gets its own value back, not 1", b1._alpha)
  b1._alpha = 1
  ok(NS.spotlight("A") == 0 and b1._alpha == 1, "NEGATIVE a layer no button is on dims nothing")
  NS.typing = true
  ok(NS.spotlight("S") == 0 and b1._alpha == 1, "NEGATIVE typing in a text box dims nothing")
  NS.typing = false
  N64HUDDB.spot = false
  ok(NS.spotlight("S") == 0, "NEGATIVE /n64 spot off dims nothing")
  N64HUDDB.spot = nil
  PADS = {}; NS.sync(); NS.relabel()
  ok(NS.spotActive == false and NS.spotlight("S") == 0, "NEGATIVE without a pad, Shift on the keyboard dims nothing")
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }; NS.sync(); NS.relabel()
  SHIFT, CTRL = true, false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "Z" and b1._alpha == 0.30 and s1._alpha == 1, "on the game's own event: plate says Z and the bars follow", NS.label:GetText())
  SHIFT = false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "BASE" and b1._alpha == 1, "released on the event: BASE and full bars")
end

print("\n[0.5 learn: what the client calls each button]")
resetWorld()
-- the names the tests pretend the client gives, in the order the learn asks: C up, right, down, left first
local LEARN = { "PAD4", "PADRSTICK", "PAD3", "PADBACK", "PAD1", "PAD2", "PADLTRIGGER", "PADLSHOULDER", "PADRSHOULDER", "PADFORWARD", "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PADRTRIGGER" }
local function asked() return (select(1, NS.learnPrompt())) end
do
  ok(#NS.rawDiff({ [1] = { b = { false, false }, a = { 0, 0 } } }, { [1] = { b = { false, true }, a = { 0, -0.9 } } }) == 2, "a raw button and a raw axis both show in the reading")
  ok(NS.rawDiff({ [1] = { b = { false }, a = { 0.1 } } }, { [1] = { b = { false }, a = { 0.3 } } })[1] == nil, "NEGATIVE a small axis drift is no reading")
  ok(NS.learnPress("PAD1") == nil, "NEGATIVE a press outside learning is ignored")
  COMBAT = true
  ok(select(1, NS.learnStart()) == false and NS.learning == nil, "NEGATIVE no learning in a fight")
  COMBAT = false
  ok(#NS.LEARN_ORDER == #NS.BUTTONS, "every button is asked for once")
  do local seen, all = {}, true
    for _, id in ipairs(NS.LEARN_ORDER) do if seen[id] or not NS.NAMEOF[id] then all = false end; seen[id] = true end
    ok(all, "NEGATIVE the asking order holds no unknown and no repeated button") end
  ok(NS.learnStart() == true and asked() == "CU" and NS.learning.dev.id == 2, "learning starts on the listing tried first, by asking for C up", tostring(asked()))
  PADS[2].buttons[2] = true
  ok(NS.learnPress("PAD4") == "next" and asked() == "CR", "a named press is kept and C right is asked for")
  ok(NS.learning.raw.CU == "d2:b2", "the raw reading behind it is kept too", NS.learning.raw.CU)
  ok(NS.learnPress("PAD4") == "double" and NS.learning.doubles == 1, "the same press arriving again at once is counted as a double, not as C right")
  ok(NS.learnPoll() == nil and NS.learning.raw.CR == nil, "NEGATIVE while C up is still held nothing is written down for C right")
  PADS[2].buttons[2] = false
  NS.learnPoll()
  CLOCK = CLOCK + 2
  local res, other = NS.learnPress("PAD4")
  ok(res == "dup" and other == "CU" and asked() == "CR", "NEGATIVE a name already taken is refused and C right is still asked for", res)
  for i = 2, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  ok(asked() == "ZR", "fourteen in, ZR is the last asked for")
  ok(select(1, NS.learnPress("PADRTRIGGER")) == "done" and NS.learning == nil, "the fifteenth ends it")
  ok(N64HUDDB.padmaps["N64 Controller"].PAD4 == "CU" and NS.padrev.ZR == "PADRTRIGGER", "the table is kept under the listing's name and used at once")
  ok(N64HUDDB.device == "N64 Controller", "the listing the learn settled on is the one kept from now on", tostring(N64HUDDB.device))
  ok(NS.mapLine():find("A=PAD1 B=PAD2 Z=PADLTRIGGER", 1, true) == 1, "one line shows the whole table", NS.mapLine())
  ok(N64HUDDB.padinfo["N64 Controller"].doubles == 1 and N64HUDDB.padinfo["N64 Controller"].named == 15, "the reading's counts are kept for a later fix")

  -- one listing only: a C button that has no name arrives as an axis, the next as a raw button
  resetWorld(); PADS = { PADS[1] }; NS.learnStart()
  ok(NS.learning.dev.id == 1 and asked() == "CU", "with one listing that one is learnt")
  PADS[1].axes[2] = 1
  ok(NS.learnPoll() == nil and NS.learning.raw.CU == "d1:a2+", "an axis is written down", tostring(NS.learning.raw.CU))
  PADS[1].axes[2] = 0; NS.learnPoll()
  PADS[1].axes[2] = 1; NS.learnPoll(); PADS[1].axes[2] = 0
  ok(NS.learnPoll() == nil and asked() == "CU", "NEGATIVE with no other listing an axis never moves the asking on (the stick moves axes too)")
  ok(NS.learnStick("Right", 0.9, 0.1) == "right" and NS.learning.stick.CU == "Right right", "a stick reading is kept for the button asked for")
  ok(NS.learnStick("Right", 0.2, 0.1) == nil, "NEGATIVE a small stick movement is no reading")
  ok(NS.learnAdvance() == "next" and asked() == "CR", "/n64 learn skip moves past it")
  NS.learnPoll()   -- nothing is held: ready for the next press
  PADS[1].buttons[3] = true
  ok(NS.learnPoll() == nil and NS.learning.raw.CR == "d1:b3", "a nameless raw button is written down while it is held", tostring(NS.learning.raw.CR))
  PADS[1].buttons[3] = false
  ok(NS.learnPoll() == "next" and asked() == "CD" and NS.learning.unnamed == 1, "let go: the asking moves on by itself")
  NS.learnFinish()
  local lost = table.concat(NS.unnamedButtons("Nintendo N64 Controller"), ", ")
  ok(lost == "C up, C right", "the buttons that reached the game without a name are listed", lost)
  local info = NS.infoLines("Nintendo N64 Controller")
  ok(#info == 1 and info[1] == "C^ d1:a2+ (Right right) | C> d1:b3", "their raw readings can be shown", info[1])
  ok(#NS.infoLines("nobody") == 0, "NEGATIVE no reading, no lines")
end

print("\n[0.5 learn: the listing that reads the C buttons is found by itself]")
do
  -- the game set to listing 2 alone; the press shows as a raw button on listing 1 only
  resetWorld(); NS.applyPad(); NS.learnStart()
  ok(NS.learning.dev.id == 2 and NS.learning.alone == true and CV.GamePadSingleActiveID == "2", "the learn runs on the one listing the game is set to")
  PADS[1].buttons[4] = true
  ok(NS.learnPoll() == nil, "while the button is held nothing is decided")
  PADS[1].buttons[4] = false
  local r, o = NS.learnPoll()
  ok(r == "switch" and o and o.id == 1, "no name and no raw button here, a raw button on the other listing: the other listing is offered", tostring(r))
  ok(NS.learnSwitch(o) == true and NS.learning.dev.id == 1 and asked() == "CU", "changing listing starts the asking again on it")
  ok(N64HUDDB.device == "Nintendo N64 Controller" and CV.GamePadSingleActiveID == "1", "the choice is remembered and the game is set to that listing")
  PADS[2].buttons[4] = true; NS.learnPoll(); PADS[2].buttons[4] = false
  r = NS.learnPoll()
  ok(r == "next" and NS.learning.unnamed == 1 and NS.learning.dev.id == 1, "NEGATIVE a listing already been through is not gone back to", tostring(r))
  NS.learnFinish()

  -- a C button that this listing reads as a stick, where the other listing's raw state says nothing
  resetWorld(); NS.applyPad(); NS.learnStart()
  PADS[2].axes[1] = -1; NS.learnPoll(); PADS[2].axes[1] = 0
  ok(NS.learnPoll() == nil and asked() == "CU", "NEGATIVE one stick-only reading changes nothing: it may have been the stick")
  PADS[2].axes[1] = -1; NS.learnPoll(); PADS[2].axes[1] = 0
  r, o = NS.learnPoll()
  ok(r == "switch" and o and o.id == 1, "C up seen twice as a stick and nothing else: the other listing is offered", tostring(r))
  -- past the C buttons the stick is left alone
  for i = 1, 4 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnPoll()
  PADS[2].axes[1] = 1; NS.learnPoll(); PADS[2].axes[1] = 0; NS.learnPoll()
  PADS[2].axes[1] = 1; NS.learnPoll(); PADS[2].axes[1] = 0
  ok(NS.learnPoll() == nil and asked() == "A", "NEGATIVE the stick moving while A is asked for changes nothing")
  NS.learnFinish()

  -- the game still reading both listings (no setup yet): a name can come from either, so no change
  resetWorld(); NS.learnStart()
  ok(NS.learning.alone == false, "NEGATIVE without the game set to one listing the learn does not judge listings")
  PADS[1].buttons[4] = true; NS.learnPoll(); PADS[1].buttons[4] = false
  r = NS.learnPoll()
  ok(r == "next" and NS.learning.dev.id == 2, "NEGATIVE and the same press only counts as nameless", tostring(r))
  NS.learnFinish()
end

print("\n[0.5 learn: a button that sends another button's signal]")
do
  resetWorld(); NS.learnStart()
  for i = 1, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  CLOCK = CLOCK + 1
  local r1, o1 = NS.learnPress("PAD3")
  ok(r1 == "dup" and o1 == "CD" and asked() == "ZR", "ZR giving C down's name is refused once", tostring(r1))
  ok(NS.learnPress("PAD3") == "double" and asked() == "ZR", "NEGATIVE the same press arriving twice is not a second press")
  CLOCK = CLOCK + 1
  local r2, o2 = NS.learnPress("PAD3")
  ok(r2 == "same" and o2 == "CD" and NS.learning == nil, "pressed again with the same name: ZR is left out and the learn ends", tostring(r2))
  ok(N64HUDDB.padinfo["N64 Controller"].same.ZR == "CD" and NS.padrev.ZR == nil and NS.padrev.CD == "PAD3", "it is written down, and C down keeps the name")
  local list, skipped = NS.resolveBinds()
  local jump
  for _, e in ipairs(list) do if e.command == "JUMP" then jump = e end end
  ok(jump and jump.chord == "Z+R+START" and jump.key == "CTRL-SHIFT-PADFORWARD", "Jump moves to Z + R + Start when ZR is no button of its own", jump and jump.key)
  local gave
  for _, e in ipairs(skipped) do if e.chord == "Z+R+START" then gave = e end end
  ok(#list == 35 and #skipped == 15 and gave and gave.why:find("given to JUMP", 1, true) == 1, "and the command that had that chord is left out, with the reason", #list .. "/" .. #skipped .. " " .. tostring(gave and gave.why))
  -- a second dup of another name does not count as the same signal
  resetWorld(); NS.learnStart()
  for i = 1, 5 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  CLOCK = CLOCK + 1; NS.learnPress("PAD4")
  CLOCK = CLOCK + 1
  ok(select(1, NS.learnPress("PAD3")) == "dup" and asked() == "B", "NEGATIVE two different taken names in a row leave the asking where it is")
  NS.learnFinish()
end

print("\n[0.5 /n64 setup from nothing: learn, then bind]")
resetWorld(); clearBars()
do
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning ~= nil and NS.learning.thenSetup and N64HUDDB.auto == true, "an unknown pad: setup starts by asking for the buttons", chat())
  ok(CV.GamePadEnable == "1" and CV.GamePadSingleActiveID == "2", "pad input is on first, on one listing, so the presses can arrive", CV.GamePadSingleActiveID)
  ok(NS.label:GetText() == "PRESS C UP", "the plate asks for C up", NS.label:GetText())
  ok(BIND["PAD1"] == "JUMP", "NEGATIVE nothing is bound before the buttons are known")
  local cap = NS.capFrame
  ok(type(cap._scripts.OnGamePadButtonDown) == "function" and type(cap._scripts.OnUpdate) == "function", "the capture listens for pad buttons")
  -- the first press shows this listing does not read C up as a button: the other one is taken
  PADS[1].buttons[4] = true; cap._scripts.OnUpdate(cap, 0.06)
  PADS[1].buttons[4] = false; cap._scripts.OnUpdate(cap, 0.06)
  ok(NS.learning and NS.learning.dev.id == 1 and CV.GamePadSingleActiveID == "1" and NS.label:GetText() == "PRESS C UP",
    "a C up that only the other listing reads as a button: the setup changes listing and asks again", NS.label:GetText())
  ok(chat():find("Keeping that listing", 1, true) ~= nil and BIND["PAD1"] == "JUMP", "the chat says so, and still nothing is bound", chat())
  local order = LEARN
  for i = 1, 14 do CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, order[i]) end
  ok(NS.label:GetText() == "PRESS ZR", "after fourteen presses the plate asks for ZR", NS.label:GetText())
  CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, order[15])
  ok(NS.learning == nil and cap._scripts.OnGamePadButtonDown == nil and cap._scripts.OnUpdate == nil, "the fifteenth press ends the capture and gives the pad back")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] ~= nil and CV.GamePadEmulateShift == "PADLTRIGGER", "and the bindings and layers go on at once", tostring(BIND["PAD1"]))
  ok(chat():find("learn ended", 1, true) and chat():find("on: pad", 1, true), "the chat says what was learnt and what went on")
  ok(NS.label:GetText() == "BASE", "the plate is back to the layer", NS.label:GetText())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("from now on", 1, true), "a known pad: setup does not ask again", chat())

  -- learning gives up by itself, and a fight ends it
  SlashCmdList["N64HUD"]("learn")
  ok(NS.learning ~= nil, "/n64 learn asks again on request")
  cap._scripts.OnUpdate(cap, 31)
  ok(NS.learning == nil and chat():find("no press for 30 seconds", 1, true), "thirty quiet seconds end it")
  ok(NS.padrev.A == "PAD1", "NEGATIVE an empty learn does not wipe the table that was known")
  SlashCmdList["N64HUD"]("learn")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_DISABLED")
  ok(NS.learning == nil and chat():find("a fight started", 1, true), "a fight ends it and gives the pad back")
  DEFAULT_CHAT_FRAME.lines = {}
  PADS = {}; NS.sync()
  N64HUDDB.auto = nil
  SlashCmdList["N64HUD"]("setup")
  ok(chat():find("no pad connected", 1, true) and N64HUDDB.auto == nil, "NEGATIVE setup without a pad says so and switches nothing on", chat())
end

print("\n[0.5 connect, disconnect, battery]")
resetWorld(); learnt()
do
  local pf, pt = NS.padFrame, NS.padTimer
  for _, e in ipairs({ "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GAME_PAD_POWER_CHANGED", "PLAYER_REGEN_ENABLED" }) do
    ok(pf._events[e] == true, e .. " is listened for")
  end
  PADS = {}; NS.sync()
  DEFAULT_CHAT_FRAME.lines = {}
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse"), pad(2, "N64 Controller", nil) }
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED")
  ok(pt._scripts.OnUpdate ~= nil and NS.padPresent == false, "two connect events arm one wait, nothing happens yet")
  pt._scripts.OnUpdate(pt, 0.5)
  ok(NS.padPresent == false, "NEGATIVE not before the wait is over")
  pt._scripts.OnUpdate(pt, 0.6)
  ok(NS.padPresent == true and pt._scripts.OnUpdate == nil and NS.label:GetText() == "PAD ON", "then one pass: the pad is seen and the plate says PAD ON", NS.label:GetText())
  ok(chat():find("/n64 setup puts it on your bars", 1, true) and CV.GamePadEnable == "0", "never set up: one line offers /n64 setup, and nothing is changed", chat())
  N64HUDDB.auto = true
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(CV.GamePadEnable == "1" and BIND["PAD1"] == "ACTIONBUTTON1", "set up: a connect puts settings and bindings on by itself")
  NS.alertTimer._scripts.OnUpdate(NS.alertTimer, 3)
  ok(NS.label:GetText() == "BASE", "the PAD ON plate clears after its time", NS.label:GetText())
  PADS = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_DISCONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(NS.label:GetText() == "PAD LOST" and CV.GamePadEnable == "0", "disconnect: PAD LOST on the plate and the settings back", NS.label:GetText())
  ok(NS.label._color[1] == 1 and NS.label._color[2] == 1 and NS.label._color[3] == 1, "the alert is white, red stays for low health")
  ok(math.abs(NS.frame._alpha - 1) < 1e-6 or NS.fader._scripts.OnUpdate ~= nil, "the alert lights the plate")
  NS.alertTimer._scripts.OnUpdate(NS.alertTimer, 9)
  ok(NS.label:GetText() == "BASE", "PAD LOST clears after its time")
  DEFAULT_CHAT_FRAME.lines = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 1); pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 1)
  local n = 0; for _, l in ipairs(DEFAULT_CHAT_FRAME.lines) do if l:find("battery low", 1, true) then n = n + 1 end end
  ok(n == 1 and NS.label:GetText() == "PAD LOW", "low battery is said once, not on every repeat", n)
  DEFAULT_CHAT_FRAME.lines = {}
  pf._scripts.OnEvent(pf, "GAME_PAD_POWER_CHANGED", 3)
  ok(#DEFAULT_CHAT_FRAME.lines == 0, "NEGATIVE a healthy battery says nothing")
  NS.clearAlert()
  -- a connect during a fight waits for the fight to end
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }
  COMBAT = true
  pf._scripts.OnEvent(pf, "GAME_PAD_CONNECTED"); pt._scripts.OnUpdate(pt, 2)
  ok(NS.pending == "apply" and CV.GamePadEnable == "0", "NEGATIVE a pad connected mid-fight changes nothing yet")
  COMBAT = false
  pf._scripts.OnEvent(pf, "PLAYER_REGEN_ENABLED"); pt._scripts.OnUpdate(pt, 1)
  ok(NS.pending == nil and CV.GamePadEnable == "1", "the fight ends: the waiting change goes on")
  NS.clearAlert()
end

print("\n[0.5 slash commands]")
do
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("status")
  ok(chat():find("version 0.8.0", 1, true) and chat():find("Nintendo N64 Controller", 1, true), "/n64 status names the version (0.8.0) and the pad", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("1 pad listing", 1, true) and chat():find("GamePadEnable=1", 1, true) and chat():find("A=PAD1", 1, true), "/n64 pad shows the listing, the settings and the buttons", chat())
  ok(chat():find("GamePadEmulateAlt=nil", 1, true), "a setting the client lacks reads nil there")
  ok(type(N64HUDDB.report) == "table" and N64HUDDB.report.version == "0.8.0", "the report is kept in the saved variables")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind Z+A SHIFT-2")
  ok(N64HUDDB.binds ~= nil and chat():find("do what SHIFT-2 does", 1, true), "/n64 bind copies a key", chat())
  SlashCmdList["N64HUD"]("setup")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button2:LeftButton", "and setup applies it", BIND["SHIFT-PAD1"])
  SlashCmdList["N64HUD"]("bind ZR togglerun")
  SlashCmdList["N64HUD"]("setup")
  ok(BIND["PADRTRIGGER"] == "TOGGLERUN", "/n64 bind names a command", BIND["PADRTRIGGER"])
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind Q 1")
  ok(chat():find("no such button", 1, true), "NEGATIVE a chord that is no N64 button is refused", chat())
  SlashCmdList["N64HUD"]("bind reset")
  ok(N64HUDDB.binds == nil, "/n64 bind reset drops your list")
  SlashCmdList["N64HUD"]("mods L R")
  ok(N64HUDDB.mods.SHIFT == "L" and NS.chordKey("L+A") == "SHIFT-PAD1" and NS.chordKey("Z+A") == nil, "/n64 mods L R moves the first layer to L")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("mods banana")
  ok(N64HUDDB.mods.SHIFT == "L" and chat():find("name one to three", 1, true), "NEGATIVE a wrong button name changes nothing")
  N64HUDDB.mods = nil
  SlashCmdList["N64HUD"]("ui game")
  ok(N64HUDDB.ui == "game", "/n64 ui game is kept")
  SlashCmdList["N64HUD"]("ui own")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("set NoSuchSetting 1")
  ok(chat():find("no setting called NoSuchSetting", 1, true) and (N64HUDDB.cvars == nil or N64HUDDB.cvars.NoSuchSetting == nil), "NEGATIVE a setting the client lacks cannot be added", chat())
  SlashCmdList["N64HUD"]("set SoftTargetInteract 1")
  ok(N64HUDDB.cvars.SoftTargetInteract == "1", "/n64 set keeps a value, case as typed")
  SlashCmdList["N64HUD"]("unset SoftTargetInteract")
  ok(N64HUDDB.cvars.SoftTargetInteract == false, "/n64 unset of a built-in one switches it off")
  SlashCmdList["N64HUD"]("spot off")
  ok(N64HUDDB.spot == false and not NS.spotOn(), "/n64 spot off")
  SlashCmdList["N64HUD"]("spot on")
  ok(NS.spotOn(), "/n64 spot on")
  SlashCmdList["N64HUD"]("auto off")
  ok(N64HUDDB.auto == false, "/n64 auto off")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("undo")
  ok(CV.GamePadEnable == "0" and BIND["PAD1"] == "JUMP" and chat():find("put back", 1, true), "/n64 undo puts it all back", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("help")
  ok(chat():find("setup | undo", 1, true), "the help line names setup and undo")
end

print("\n[0.5.1 six rows: one layer per bar row]")
resetWorld(); learnt()
do
  -- a client that can make a pad button hold Alt, and the upper row of his right block on its keys
  CV.GamePadEmulateAlt = "none"
  for i, k in ipairs({ "F", "E", "R", "T", "G", "Y" }) do SetBinding("SHIFT-" .. k, "CLICK ElvUI_Bar2Button" .. i .. ":LeftButton") end
  SetBinding("C", "CLICK ElvUI_Bar8Button6:LeftButton"); SetBinding("`", "TOGGLESHEATH")
  SetBinding("PADRTRIGGER", "TOGGLEAUTORUN")
  NS.loadDeviceMap(PADS[1])
  local list, skipped = NS.resolveBinds()
  ok(#list == 50 and #skipped == 0, "with ZR holding Alt all 50 chords resolve: each of the 36 bar buttons is on the pad", #list .. "/" .. #skipped)
  local okA = NS.applyPad()
  ok(okA and CV.GamePadEmulateAlt == "PADRTRIGGER", "ZR holds Alt")
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "left block: A is 1, Z+A is Shift-1")
  ok(BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton" and BIND["CTRL-SHIFT-PAD1"] == "CLICK ElvUI_Bar8Button1:LeftButton", "middle block: R+A is Q, Z+R+A is G")
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON7" and BIND["ALT-SHIFT-PAD1"] == "CLICK ElvUI_Bar2Button6:LeftButton", "right block: ZR+A is 7, Z+ZR+A is Shift-Y, the key above it", tostring(BIND["ALT-SHIFT-PAD1"]))
  ok(BIND["ALT-PADRSTICK"] == "ACTIONBUTTON12" and BIND["ALT-SHIFT-PADRSTICK"] == "CLICK ElvUI_Bar2Button1:LeftButton", "ZR+C right is =, Z+ZR+C right is Shift-F")
  ok(BIND["PADRTRIGGER"] == nil and N64HUDDB.bindrec.account.PADRTRIGGER == "TOGGLEAUTORUN", "ZR holds a layer: it loses its own command, which is recorded")
  ok(BIND["ALT-PADFORWARD"] == "JUMP" and BIND["CTRL-SHIFT-PADFORWARD"] == "TARGETSELF", "Jump is ZR+Start, and Z+R+Start still targets himself")
  ok(select(2, NS.chordKey("ZR")) == "ZR holds a layer", "NEGATIVE a button that holds a layer takes no action of its own", tostring(select(2, NS.chordKey("ZR"))))
  ok(BIND["SHIFT-F"] == "CLICK ElvUI_Bar2Button1:LeftButton" and BIND["7"] == "ACTIONBUTTON7" and BIND["SHIFT-1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "NEGATIVE no keyboard key was rebound")
  ok(NS.glyphForKey("ALT-SHIFT-PAD1") == "Z+ZR+A" and NS.layerState(false, false, true) == "ZR", "the labels and the indicator name the ZR rows", tostring(NS.glyphForKey("ALT-SHIFT-PAD1")))
  NS.undoAll()
  ok(BIND["PADRTRIGGER"] == "TOGGLEAUTORUN" and BIND["ALT-PAD1"] == nil and BIND["ALT-SHIFT-PAD1"] == nil and CV.GamePadEmulateAlt == "none", "/n64 undo: ZR and the two new rows as before")
end

print("\n[0.5.1 a pad key an earlier list bound and this one does not goes back]")
resetWorld(); learnt()
do
  N64HUDDB.binds = { { "A", "1" }, { "Z+R+CR", "=" } }
  NS.applyPad()
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == "ACTIONBUTTON12", "a chord of an own list is bound")
  N64HUDDB.binds = nil
  NS.applyPad()
  ok(BIND["CTRL-SHIFT-PADRSTICK"] == nil and N64HUDDB.bindrec.account["CTRL-SHIFT-PADRSTICK"] == nil,
    "back on the built-in list, where that chord copies a key that does nothing: the pad key is cleared and leaves the record", tostring(BIND["CTRL-SHIFT-PADRSTICK"]))
  ok(BIND["PAD1"] == "ACTIONBUTTON1" and N64HUDDB.bindrec.account.PAD1 == "JUMP", "NEGATIVE a key still on the list keeps its binding and its record")
end

print("\n[0.5.1 a learn that stops early keeps nothing]")
do
  resetWorld(); NS.learnStart(true)
  for i = 1, 3 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  local name = NS.lastLearn.dev.name
  ok(NS.lastLearn.short == true and (N64HUDDB.padmaps == nil or N64HUDDB.padmaps[name] == nil), "stopped after three buttons: no table is kept", name)
  ok(next(NS.padmap) == nil and N64HUDDB.device == nil, "NEGATIVE nothing is in use and no listing is settled on")
  ok(N64HUDDB.padinfo[name] and N64HUDDB.padinfo[name].short == true, "its readings stay for /n64 pad, marked as cut short")
  resetWorld(); NS.learnStart(true)
  for i = 1, 8 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == true and asked() == nil, "NEGATIVE stopped at R, a layer finger: still too few")
  resetWorld(); NS.learnStart(true)
  for i = 1, 14 do CLOCK = CLOCK + 1; NS.learnPress(LEARN[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == false and #NS.lastLearn.left == 1 and NS.lastLearn.left[1] == "ZR", "stopped at ZR with the other fourteen pressed: that is enough", tostring(NS.lastLearn.left[1]))
  ok(NS.padrev.A == "PAD1" and NS.padrev.R == "PADRSHOULDER" and NS.padrev.ZR == nil, "the table is kept and in use, without ZR")
  local list = NS.resolveBinds()
  local jump
  for _, e in ipairs(list) do if e.command == "JUMP" then jump = e end end
  ok(jump and jump.chord == "Z+R+START", "and Jump is on Z + R + Start", jump and jump.chord)
  -- a kept table is not lost to a later learn cut short
  resetWorld(); learnt(); NS.loadDeviceMap(PADS[1]); NS.device = PADS[1]; NS.learnStart(false)
  CLOCK = CLOCK + 1; NS.learnPress("PAD9")
  NS.learnFinish()
  ok(N64HUDDB.padmaps["Nintendo N64 Controller"] == FAKE and NS.padrev.A == "PAD1" and (N64HUDDB.padinfo or {})["Nintendo N64 Controller"] == nil, "a learn cut short leaves an earlier table and its readings as they were")
  -- through the commands
  resetWorld(); clearBars(); DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  local cap = NS.capFrame
  CLOCK = CLOCK + 1; cap._scripts.OnGamePadButtonDown(cap, "PAD4")
  SlashCmdList["N64HUD"]("learn stop")
  ok(NS.learning == nil and chat():find("nothing is kept", 1, true) and BIND["PAD1"] == "JUMP" and BIND["PAD4"] == nil, "/n64 learn stop after one button: the chat says nothing is kept, and nothing is bound", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning ~= nil and NS.label:GetText() == "PRESS C UP", "and the next /n64 setup asks again from the first button", NS.label:GetText())
  SlashCmdList["N64HUD"]("learn stop")
  SlashCmdList["N64HUD"]("undo")
end

print("\n[0.5.1 undo: one record per character]")
resetWorld(); learnt()
do
  -- on this client the three characters share the first part of the name; the second tells them apart
  local WHO = "Enthalpic"
  UnitName = function() return "Shared", WHO end; GetRealmName = function() return "Forever" end
  ok(NS.bindScope() == "char:Shared Enthalpic", "character-specific bindings: the record is this character's, by both parts of its name", NS.bindScope())
  NS.applyPad()
  ok(N64HUDDB.bindrec["char:Shared Enthalpic"].PAD1 == "JUMP", "what A's pad key did on Enthalpic is under Enthalpic")
  WHO = "Entropic"
  SetBinding("PAD1", "TOGGLESHEATH")   -- this character's pad key did something else before
  NS.applyPad()
  ok(N64HUDDB.bindrec["char:Shared Entropic"].PAD1 == "TOGGLESHEATH" and N64HUDDB.bindrec["char:Shared Enthalpic"].PAD1 == "JUMP", "Entropic gets its own record though the first part of the name is the same, and Enthalpic's is untouched")
  NS.undoAll()
  ok(BIND["PAD1"] == "TOGGLESHEATH" and N64HUDDB.bindrec["char:Shared Entropic"] == nil and N64HUDDB.bindrec["char:Shared Enthalpic"] ~= nil, "/n64 undo on Entropic puts Entropic's back and leaves Enthalpic's record")
  WHO = "Enthalpic"
  SetBinding("PAD1", "ACTIONBUTTON1")   -- as Enthalpic's own bindings still stand
  NS.sync()
  ok(BIND["PAD1"] == "JUMP" and N64HUDDB.bindrec["char:Shared Enthalpic"] == nil and CV.GamePadEnable == "0", "Enthalpic's next login: its pad keys go back too, from its own record", tostring(BIND["PAD1"]))
  SetBinding("PAD1", "ACTIONBUTTON1")
  NS.sync()
  ok(BIND["PAD1"] == "ACTIONBUTTON1", "NEGATIVE that happens once for a character, not at every login")
  -- a client whose name has one part, or gives the realm as the second: the tail of the character's id tells them apart
  UnitName = function() return "Shared", "Forever" end
  UnitGUID = function() return WHO == "Enthalpic" and "Player-4477-0A1B2C3D" or "Player-4477-0A1B9F00" end
  ok(NS.bindScope() == "char:Shared #1B2C3D", "no second part of its own: the name and the tail of the character's id", NS.bindScope())
  WHO = "Entropic"
  ok(NS.bindScope() == "char:Shared #1B9F00", "and another character with the same name gets another key", NS.bindScope())
  UnitGUID = nil
  ok(NS.bindScope() == "char:Shared", "no id either: the name alone")
  do local leak = false
    UnitName = function() return "Shared", WHO end; UnitGUID = function() return "Player-4477-0A1B2C3D" end
    for _, w in ipairs({ "Enthalpic", "Entropic" }) do WHO = w; if NS.bindScope():find("Forever", 1, true) then leak = true end end
    UnitName = function() return "Shared", "Forever" end
    if NS.bindScope():find("Forever", 1, true) then leak = true end
    ok(not leak, "NEGATIVE the realm name is never part of a key") end
  -- 0.5.1 keyed by name and realm: that record moves to the character that meets it first
  UnitName = function() return "Shared", "Entropic" end
  N64HUDDB.bindrec = { ["char:Shared-Forever"] = { PAD1 = "JUMP" } }
  N64HUDDB.undone = { ["char:Shared-Forever"] = true }
  NS.loadDeviceMap(PADS[1]); NS.applyBinds()
  ok(N64HUDDB.bindrec["char:Shared-Forever"] == nil and N64HUDDB.bindrec["char:Shared Entropic"].PAD1 == "JUMP", "0.5.1's record, keyed with the realm, moves to the character that meets it first")
  ok(N64HUDDB.undone["char:Shared-Forever"] == nil and N64HUDDB.undone["char:Shared Entropic"] == true, "and so does its undo mark, so no key with the realm is left")
  UnitName, GetRealmName, UnitGUID = nil, nil, nil
  ok(NS.bindScope() == "account", "account-wide bindings, or no name to go by: one record")
  -- 0.5.0's single list
  resetWorld(); learnt()
  N64HUDDB.saved = { binds = { PAD1 = "JUMP", ["SHIFT-PAD1"] = "" }, cvars = {}, on = true }
  SetBinding("PAD1", "ACTIONBUTTON1"); SetBinding("SHIFT-PAD1", "CLICK ElvUI_Bar7Button1:LeftButton")   -- as 0.5.0 left them
  NS.loadDeviceMap(PADS[1]); NS.applyBinds()
  ok(N64HUDDB.saved.binds == nil and N64HUDDB.bindrec.account.PAD1 == "JUMP" and N64HUDDB.bindrec.account["SHIFT-PAD1"] == "", "0.5.0's single list moves to the bindings that meet it first")
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "and Z+A changes from 0.5.0's Q to Shift-1", tostring(BIND["SHIFT-PAD1"]))
  N64HUDDB.bindrec = nil
  local n = NS.removeBinds()
  ok(n > 0 and BIND["PAD1"] == nil and BIND["SHIFT-PAD1"] == nil and BIND["1"] == "ACTIONBUTTON1", "no record at all: a pad key that does exactly what the list gives it is cleared, and no keyboard key is touched", n)
end

print("\n[0.5.1 /n64 mods: the built-in rows follow the layer buttons]")
resetWorld(); learnt(); NS.loadDeviceMap(PADS[1])
do
  N64HUDDB.mods = { SHIFT = "L", CTRL = "R" }
  local list = NS.resolveBinds()
  local by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by["L+A"] and by["L+A"].key == "SHIFT-PAD1" and by["L+A"].from == "SHIFT-1", "with L as the Shift button, the Shift row is on L+A", by["L+A"] and by["L+A"].key)
  ok(by["Z"] and by["Z"].command == "INTERACTTARGET" and by["L"] == nil, "and Z takes over what L did, so the layer button fires nothing")
  NS.applyPad()
  ok(CV.GamePadEmulateShift == "PADLSHOULDER" and BIND["PADLSHOULDER"] == nil and BIND["PADLTRIGGER"] == "INTERACTTARGET", "applied before any other setup: L holds Shift and has no command, Z interacts", tostring(BIND["PADLTRIGGER"]))
  ok(BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "and the rows are bound")
  N64HUDDB.mods = { SHIFT = "R", CTRL = "Z" }
  list = NS.resolveBinds(); by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by["R+A"] and by["R+A"].from == "SHIFT-1" and by["Z+A"] and by["Z+A"].from == "Q", "fingers swapped: R is Shift and carries the Shift row, Z carries Q")
  N64HUDDB.mods = nil
  ok(NS.builtinBinds() == NS.DEFAULT_BINDS, "NEGATIVE with the built-in layer buttons the list is the built-in one itself")
end

print("\n[0.5.1 /n64 unset puts that one setting back at the next setup]")
resetWorld(); learnt()
do
  NS.applyPad()
  ok(CV.GamepadCameraFollowOnStick == "1" and N64HUDDB.saved.cvars.GamepadCameraFollowOnStick == "0", "the camera setting is on with the pad and its old value recorded")
  SlashCmdList["N64HUD"]("unset GamepadCameraFollowOnStick")
  NS.applyPad()
  ok(CV.GamepadCameraFollowOnStick == "0" and N64HUDDB.saved.cvars.GamepadCameraFollowOnStick == nil, "unset, then setup: it is back at once and off the record", CV.GamepadCameraFollowOnStick)
  ok(CV.GamePadEnable == "1" and N64HUDDB.saved.cvars.GamePadEnable == "0", "NEGATIVE the settings still on the list stay on and recorded")
  NS.undoAll()
end

print("\n[0.5.1 no plate behind the indicator]")
do
  NS.setUnlocked(false)
  ok(NS.plateAlpha() == 0, "locked: nothing is drawn behind the label")
  NS.setUnlocked(true)
  ok(NS.plateAlpha() == 0.25, "unlocked: a faint plate to see and drag")
  NS.setUnlocked(false)
end
print("\n[0.6 which kind of pad: N64 or Super Nintendo]")
ok(NS.detectKind({ name = "Nintendo SNES Controller" }) == "snes" and NS.detectKind({ name = "SNES Controller" }) == "snes", "a listing named SNES is the Super Nintendo pad")
ok(NS.detectKind({ name = "Super Nintendo Controller" }) == "snes", "and so is one named Super Nintendo")
ok(NS.detectKind({ name = "Nintendo N64 Controller" }) == "n64" and NS.detectKind({ name = "N64 Controller" }) == "n64", "the two N64 listings of 14 Dec stay the N64 pad")
ok(NS.detectKind({ name = "Pro Controller", vendor = 0x057E, product = 0x2017 }) == "snes", "a name that tells nothing: Nintendo's product id for the Super Nintendo pad")
ok(NS.detectKind({ name = "Pro Controller", vendor = 0x057E, product = 0x2019 }) == "n64", "and for the N64 pad")
ok(NS.detectKind({ name = "Ultra Ball", vendor = 11, product = 0x2017 }) == nil, "NEGATIVE the product id counts only under Nintendo's vendor id")
ok(NS.detectKind({ name = "N64 Controller", vendor = 0x057E, product = 0x2017 }) == "n64", "NEGATIVE the name wins over the ids")
ok(NS.detectKind(nil) == nil and NS.kindOf(nil) == "n64", "NEGATIVE no listing: nothing read, the N64 pad assumed")
ok(#NS.SNES_BUTTONS == 14 and #NS.SNES_LEARN_ORDER == 14, "fourteen Super Nintendo buttons asked for: eleven and the D-pad's four directions less Home", #NS.SNES_BUTTONS)
do local seen, all = {}, true
  for _, id in ipairs(NS.SNES_LEARN_ORDER) do if seen[id] or not NS.KINDS.snes.has[id] then all = false end; seen[id] = true end
  ok(all and NS.SNES_LEARN_ORDER[1] == "DU", "every Super Nintendo button asked for once, the D-pad first") end
ok(#NS.BUTTONS == 15 and NS.KINDS.n64.binds == NS.DEFAULT_BINDS, "NEGATIVE the N64 pad keeps its fifteen buttons and its own list")

-- the Super Nintendo pad, as the tests pretend the client names it (a real table comes from /n64 learn)
local SFAKE = { PADDUP = "DU", PADDRIGHT = "DR", PADDDOWN = "DD", PADDLEFT = "DL", PAD1 = "B", PAD2 = "A", PAD3 = "Y", PAD4 = "X",
  PADLSHOULDER = "L", PADRSHOULDER = "R", PADLTRIGGER = "ZL", PADRTRIGGER = "ZR", PADBACK = "SELECT", PADFORWARD = "START" }
local function snesWorld()
  resetWorld()
  PADS = { pad(3, "Nintendo SNES Controller", "Reverse") }
  N64HUDDB.padmaps = { ["Nintendo SNES Controller"] = SFAKE }
  NS.loadDeviceMap(PADS[1])
end

print("\n[0.6 the Super Nintendo pad's chords]")
snesWorld()
ok(NS.kind == "snes" and NS.kindDef().name == "Super Nintendo", "the listing's name makes it the Super Nintendo pad", NS.kind)
ok(NS.mods().CTRL == "R" and NS.mods().SHIFT == nil and NS.mods().ALT == nil, "R holds Ctrl, as on the N64 pad; no Shift or Alt button")
ok(NS.chordKey("B") == "PAD1" and NS.chordKey("R+B") == "CTRL-PAD1", "B -> PAD1, R+B -> CTRL-PAD1")
ok(NS.chordKey("ZL") == "PADLTRIGGER" and NS.chordKey("SELECT") == "PADBACK", "ZL and Select are plain buttons")
do
  local k, why = NS.chordKey("ZR+A")
  ok(k == nil and why == "ZR holds no layer", "NEGATIVE ZR turns here, it holds no layer", why)
  k, why = NS.chordKey("CU")
  ok(k == nil and why == "no such button", "NEGATIVE an N64 button is no button of this pad", why)
  k, why = NS.chordKey("R")
  ok(k == nil and why == "R holds a layer", "NEGATIVE R fires nothing itself", why)
end
NS.padPresent = true
ok(NS.layerState(false, true) == "R" and NS.layerState(true, false) == "SHIFT", "the label says R for R, and SHIFT for the keyboard's Shift (L is interact here)", NS.layerState(true, false))
ok(NS.glyphForKey("CTRL-PAD1") == "R+B", "CTRL-PAD1 reads R+B", NS.glyphForKey("CTRL-PAD1"))

print("\n[0.6 the Super Nintendo pad's bindings, as LP asked]")
do
  local list, skipped = NS.resolveBinds()
  ok(#NS.SNES_BINDS == 26 and #list == 26 and #skipped == 0, "all 26 built-in chords resolve", #list .. "/" .. #skipped)
  local by = {}
  for _, e in ipairs(list) do by[e.chord] = e end
  ok(by.ZL.command == "TURNLEFT" and by.ZR.command == "TURNRIGHT", "ZL and ZR turn the camera, with the character, left and right")
  ok(by.DU.command == "MOVEFORWARD" and by.DD.command == "MOVEBACKWARD" and by.DL.command == "STRAFELEFT" and by.DR.command == "STRAFERIGHT", "the D-pad is the stick: forward, back, sidestep")
  ok(by["R+DU"].key == "CTRL-PADDUP" and by["R+DU"].command == "MOVEFORWARD" and by["R+ZR"].command == "TURNRIGHT", "holding R never stops the walk or the turn")
  ok(by.SELECT.command == "TOGGLERUN" and by["R+SELECT"].command == "TOGGLEAUTORUN", "Select walk or run; with R, auto-run")
  ok(by.L.command == "INTERACTTARGET" and by.START.command == "TARGETNEARESTENEMYPLAYER", "L interacts and Start targets, as on the N64 pad")
  ok(by["R+START"].command == "JUMP" and by["R+L"].command == "TARGETNEARESTFRIEND", "R with Start jumps, R with L the nearest friend")
  ok(by.B.from == "1" and by.Y.from == "2" and by.A.from == "3" and by.X.from == "4", "B Y A X copy 1 2 3 4")
  ok(by["R+B"].from == "Q" and by["R+Y"].from == "E" and by["R+A"].from == "R" and by["R+X"].from == "T", "with R: Q E R T")
  local n = 0
  for _, e in ipairs(NS.SNES_BINDS) do if e[2] and e[2]:find("^SHIFT%-") then n = n + 1 end end
  ok(n == 0 and by["Z+A"] == nil, "NEGATIVE no Shift key and no Z chord on a pad with no Z")
end

print("\n[0.6 the Super Nintendo pad's settings and setup]")
snesWorld()
do
  local s = NS.padSettings({ id = 3 })
  ok(has(s, "GamePadEmulateCtrl", "PADRSHOULDER") and has(s, "GamePadEmulateShift", "none") and has(s, "GamePadEmulateAlt", "none"), "R holds Ctrl; no pad button holds Shift or Alt")
  ok(has(s, "SoftTargetInteract", "3") and not has(s, "GamepadCameraFollowOnStick"), "L interacts; NEGATIVE no stick, no stick camera setting")
  local ok1, r = NS.applyPad()
  ok(ok1 and r.known and NS.kind == "snes", "setup goes on with the learnt table")
  ok(BIND.PADDUP == "MOVEFORWARD" and BIND.PADLTRIGGER == "TURNLEFT" and BIND.PADBACK == "TOGGLERUN", "D-pad up walks, ZL turns, Select toggles walk", tostring(BIND.PADLTRIGGER))
  ok(BIND.PAD1 == "ACTIONBUTTON1" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "B fires bar button 1, R+B what Q does")
  ok(BIND.PADRSHOULDER == nil and CV.GamePadEmulateCtrl == "PADRSHOULDER", "R lost its own binding and holds Ctrl")
  ok(BIND["SHIFT-PAD1"] == nil, "NEGATIVE nothing is bound on a Shift layer this pad cannot hold")
  -- the N64 pad comes back: its own list replaces the Super Nintendo one on the same pad keys
  PADS = { pad(1, "Nintendo N64 Controller", "Reverse") }
  N64HUDDB.padmaps["Nintendo N64 Controller"] = FAKE
  N64HUDDB.device, N64HUDDB.auto = nil, true
  NS.sync()
  ok(NS.kind == "n64" and BIND.PADDUP == "NAMEPLATES" and BIND.PAD1 == "ACTIONBUTTON1" and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "the N64 pad back: its D-pad copies V again, Z+A Shift-1", tostring(BIND.PADDUP))
  ok(BIND.PADBACK == "ACTIONBUTTON4", "NEGATIVE Select's walk toggle is not left on the N64 pad's C left: it copies 4 again", tostring(BIND.PADBACK))
  NS.undoAll()
  ok(BIND.PAD1 == "JUMP" and BIND.PADDUP == nil and BIND.PADLTRIGGER == "TARGETNEARESTENEMY", "undo: every pad key back to what it did before either pad", tostring(BIND.PAD1))
end

print("\n[0.6 the Super Nintendo learn, bind and kind]")
snesWorld(); N64HUDDB.padmaps = nil; NS.loadDeviceMap(PADS[1])
do
  NS.learnStart()
  local id, name = NS.learnPrompt()
  ok(NS.learning.kind == "snes" and id == "DU" and name == "D-pad up", "the learn asks for D-pad up first", tostring(id))
  local names = { "PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", "PAD1", "PAD3", "PAD2", "PAD4", "PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER", "PADBACK" }
  for _, b in ipairs(names) do CLOCK = CLOCK + 1; NS.learnPress(b) end
  ok(NS.learnPrompt() == "START", "thirteen presses in, Start is asked for last")
  CLOCK = CLOCK + 1
  ok(NS.learnPress("PADFORWARD") == "done" and N64HUDDB.padmaps["Nintendo SNES Controller"].PADBACK == "SELECT", "fourteen presses: the table is kept under the listing's name")
  NS.learnStart()
  for i = 1, 4 do CLOCK = CLOCK + 1; NS.learnPress("PADD" .. ({ "UP", "RIGHT", "DOWN", "LEFT" })[i]) end
  NS.learnFinish()
  ok(NS.lastLearn.short == true, "NEGATIVE stopped before B, Y, A, X and R: nothing is kept")
  SlashCmdList["N64HUD"]("bind SELECT TOGGLEAUTORUN")
  ok(N64HUDDB.kinds.snes.binds and N64HUDDB.binds == nil, "/n64 bind on this pad keeps its own list; NEGATIVE the N64 pad's list is untouched")
  SlashCmdList["N64HUD"]("bind reset")
  ok(N64HUDDB.kinds.snes.binds == nil, "/n64 bind reset puts this pad's built-in list back")
  NS.device = PADS[1]
  SlashCmdList["N64HUD"]("kind n64")
  ok(NS.kind == "n64" and N64HUDDB.kindOf["Nintendo SNES Controller"] == "n64", "/n64 kind n64 overrides the reading for that listing")
  SlashCmdList["N64HUD"]("kind auto")
  ok(NS.kind == "snes" and N64HUDDB.kindOf["Nintendo SNES Controller"] == nil, "/n64 kind auto reads the listing again")
  ok(SLASH_N64HUD2 == "/snes", "/snes answers like /n64")
end

print("\n[0.6.1 setup again on the Super Nintendo pad of 14 Dec: D-pad right kept as left, ZR as A]")
-- his table as /snes pad showed it at 09:15 Toronto, 14 Dec 2026
local HIS = { PAD1 = "B", PAD3 = "Y", PAD2 = "A", PAD4 = "X", PADLSHOULDER = "L", PADRSHOULDER = "R", PADLTRIGGER = "ZL",
  PADBACK = "SELECT", PADFORWARD = "START", PADDUP = "DU", PADDLEFT = "DR", PADDDOWN = "DD" }
local function hisWorld()
  resetWorld()
  PADS = { pad(4, "SNES Controller", "Generic") }
  local m = {}; for k, v in pairs(HIS) do m[k] = v end
  N64HUDDB.padmaps = { ["SNES Controller"] = m }
  N64HUDDB.auto = true
  NS.device = PADS[1]; NS.loadDeviceMap(PADS[1])
  DEFAULT_CHAT_FRAME.lines = {}
end
local function press(name) CLOCK = CLOCK + 1; return NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, name) end
hisWorld()
do
  local list, skipped = NS.resolveBinds()
  ok(NS.kind == "snes" and #list == 22, "his table: 22 of 26 chords bound, as his chat said", #list)
  ok(NS.padrev.DR == "PADDLEFT" and NS.padrev.DL == nil, "D-pad right kept as PADDLEFT, D-pad left with nothing")
  SlashCmdList["N64HUD"]("setup")
  ok(NS.padrev.DR == nil, "setup takes D-pad right out: it was kept under left's name")
  ok(chat():find("D-pad right had been kept under another direction's name", 1, true), "and says so", chat())
  ok(NS.learning and NS.learning.partial and #NS.learning.order == 3 and NS.learning.order[1] == "DR" and NS.learning.order[2] == "DL" and NS.learning.order[3] == "ZR",
    "setup asks for the three with no name only: D-pad right, D-pad left, ZR", NS.learning and table.concat(NS.learning.order, ","))
  ok(NS.learning.map.PAD1 == "B" and NS.learning.map.PADLTRIGGER == "ZL", "NEGATIVE the other eleven are kept, not asked again")
  press("PADDLEFT")
  ok(NS.learnPrompt() == "DR" and chat():find("reads as D-pad left (PADDLEFT), not D-pad right", 1, true), "a slip onto left at the right prompt is refused and said", chat())
  press("PADDRIGHT")
  ok(NS.learnPrompt() == "DL", "D-pad right taken as PADDRIGHT, D-pad left next")
  press("PADDLEFT")
  ok(NS.learnPrompt() == "ZR", "D-pad left taken as PADDLEFT, now free")
  press("PAD2")
  ok(NS.learnPrompt() == "ZR" and chat():find("PAD2 is already A", 1, true), "ZR sending A's signal is refused as taken", chat())
  press("PAD2")
  ok(NS.learning == nil, "pressed again: left out, and the learn is over")
  ok(chat():find("ZR sends the same signal as A", 1, true) and chat():find("/n64 learn ZR asks again", 1, true), "it says so, with the command to try again", chat())
  local m = N64HUDDB.padmaps["SNES Controller"]
  ok(m.PADDRIGHT == "DR" and m.PADDLEFT == "DL" and m.PAD1 == "B" and m.PADLTRIGGER == "ZL", "the table: right and left fixed, the rest as it was")
  ok(BIND.PADDRIGHT == "STRAFERIGHT" and BIND.PADDLEFT == "STRAFELEFT", "and put on at once: right sidesteps right, left sidesteps left", tostring(BIND.PADDLEFT))
  ok(chat():find("chords bound", 1, true) and chat():find("ZR: sends the same signal as A. /n64 learn ZR asks for it again.", 1, true), "the end summary names ZR, why, and the fix", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("nothing new to ask for", 1, true), "setup again: ZR is not asked again blindly, and the summary still names it", chat())
  ok(not chat():find("every button is known", 1, true), "NEGATIVE it does not claim every button is known")
  SlashCmdList["N64HUD"]("learn zr")
  ok(NS.learning and NS.learning.partial and NS.learning.order[1] == "ZR" and #NS.learning.order == 1, "/n64 learn zr asks for ZR alone")
  press("PADRTRIGGER")
  ok(NS.learning == nil and N64HUDDB.padmaps["SNES Controller"].PADRTRIGGER == "ZR" and BIND.PADRTRIGGER == "TURNRIGHT", "a ZR with a name of its own: learnt and turning at once", tostring(BIND.PADRTRIGGER))
  ok(N64HUDDB.padinfo["SNES Controller"].same.ZR == nil, "and its old 'same as A' reading is dropped")
end

print("\n[0.6.1 refused, stopped, redone: nothing lost]")
hisWorld()
do
  SlashCmdList["N64HUD"]("learn dr")
  press("PADDLEFT"); press("PADDLEFT")
  ok(NS.learning == nil and N64HUDDB.padmaps["SNES Controller"].PADDLEFT == "DR", "a wrong direction pressed twice on purpose is taken as asked")
  ok(N64HUDDB.padinfo["SNES Controller"].wrongdir.DR == "PADDLEFT" and #NS.sanitizeMap() == 0, "and the next setup keeps it: it was meant")
end
hisWorld()
do
  SlashCmdList["N64HUD"]("setup new")
  ok(NS.learning and not NS.learning.partial and #NS.learning.order == 14, "/n64 setup new asks for all fourteen")
  press("PADDUP")
  SlashCmdList["N64HUD"]("learn stop")
  local m = N64HUDDB.padmaps["SNES Controller"]
  ok(m.PAD1 == "B" and m.PADDLEFT == "DR" and m.PADDUP == "DU", "stopped after one press: the table it started from is untouched")
  SlashCmdList["N64HUD"]("learn x y")
  ok(NS.learning and #NS.learning.order == 2 and NS.learning.order[1] == "Y" and NS.learning.order[2] == "X", "/n64 learn x y asks for those two, in the pad's order")
  SlashCmdList["N64HUD"]("learn stop")
  ok(N64HUDDB.padmaps["SNES Controller"].PAD4 == "X", "NEGATIVE a stopped learn of two keeps them as they were")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("learn cu")
  ok(NS.learning == nil and chat():find("no button CU on the Super Nintendo pad", 1, true), "NEGATIVE an N64 button is refused on this pad, with its buttons listed", chat())
end

print("\n[0.6.1 a trigger read as an axis on the listing the game is not reading]")
hisWorld()
do
  PADS = { pad(1, "SNES Controller", nil), pad(4, "SNES Controller", "Generic") }
  PADS[1].axes = { 0, 0, 0, 0, 0, 0 }
  CV.GamePadSingleActiveID = "4"
  N64HUDDB.deviceId = 4; N64HUDDB.device = "SNES Controller"
  ok(NS.pickDevice(NS.padDevices(), "SNES Controller").id == 4, "two listings with one name: the one kept by id is picked")
  NS.device = PADS[2]
  SlashCmdList["N64HUD"]("learn zl")
  ok(NS.learnPrompt() == "ZL", "asking for ZL")
  PADS[1].axes[5] = 1
  ok(NS.learnPoll() == nil, "the trigger held: nothing yet")
  PADS[1].axes[5] = 0
  local res, text = NS.learnPoll()
  ok(res == "axis" and text == "d1:a5+", "let go: an axis only, on listing 1", tostring(res) .. " " .. tostring(text))
  NS.learnStop("test")
  ok(N64HUDDB.padinfo["SNES Controller"].axis.ZL == "d1:a5+", "the reading is kept")
  NS.setPadmap({ PAD1 = "B" }); N64HUDDB.padmaps["SNES Controller"] = { PAD1 = "B" }
  local found = false
  for _, l in ipairs(NS.summaryLines()) do if l:find("ZL: came as an axis (d1:a5+), with no button name on listing 1, which the game is not reading: /n64 pad use all", 1, true) then found = true end end
  ok(found, "the summary says ZL is on listing 1, which the game is not reading, and the fix", table.concat(NS.summaryLines(), " | "))
  SlashCmdList["N64HUD"]("pad use all")
  ok(has(NS.padSettings(PADS[2]), "GamePadSingleActiveID", "0"), "/n64 pad use all: the game reads every listing")
  SlashCmdList["N64HUD"]("pad use auto")
  ok(has(NS.padSettings(PADS[2]), "GamePadSingleActiveID", "4") and N64HUDDB.allListings == nil, "NEGATIVE /n64 pad use auto: one listing again")
end

print("\n[0.6.1 /n64 test]")
hisWorld()
do
  SlashCmdList["N64HUD"]("test")
  ok(NS.testing == true, "the test runs")
  DEFAULT_CHAT_FRAME.lines = {}
  NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, "PAD1")
  ok(chat():find("test: PAD1, learnt as B, bound to", 1, true), "a press says its name, the button it is learnt as and what it is bound to", chat())
  NS.capFrame._scripts.OnGamePadButtonDown(NS.capFrame, "PADRTRIGGER")
  ok(chat():find("test: PADRTRIGGER, learnt as nothing", 1, true), "NEGATIVE a name not in the table says so", chat())
  SlashCmdList["N64HUD"]("learn")
  ok(NS.testing == false and NS.learning ~= nil, "a learn ends the test first")
  NS.learnStop("t")
  SlashCmdList["N64HUD"]("test"); SlashCmdList["N64HUD"]("test stop")
  ok(NS.testing == false and NS.capFrame._scripts.OnGamePadButtonDown == nil, "/n64 test stop gives the buttons back")
end

print("\n[0.6.1 the N64 pad is unchanged by it]")
resetWorld(); learnt(); N64HUDDB.auto = true
do
  NS.device = PADS[1]; NS.loadDeviceMap(PADS[1])
  ok(#NS.sanitizeMap() == 0 and #NS.missingButtons(false) == 0, "the N64 table of fifteen: nothing taken out, nothing missing")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("setup")
  ok(NS.learning == nil and chat():find("every button is known", 1, true), "setup on a known N64 pad: nothing asked, the summary and every button known", chat())
end

print("\n[0.6.2 two pads connected: /n64 pad use all keeps to the pad in use]")
hisWorld()
do
  local snes1, snes4, n64 = pad(1, "SNES Controller", nil), pad(4, "SNES Controller", "Generic"), pad(6, "Nintendo N64 Controller", "Reverse")
  N64HUDDB.allListings = true
  PADS = { snes1, snes4 }
  ok(NS.otherPad(snes4) == nil and has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "the Super Nintendo pad alone: its two listings are both read")
  PADS = { snes1, snes4, n64 }
  ok((NS.otherPad(snes4) or {}).id == 6, "the N64 pad connected too is seen as another pad")
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "4"), "then only the pad in use is read, so neither fires the other's bindings")
  ok(NS.otherPad(n64) ~= nil and has(NS.padSettings(n64), "GamePadSingleActiveID", "6"), "and the same the other way round")
  PADS = { snes1, snes4, pad(7, "Pro Controller", nil) }
  ok(NS.otherPad(snes4) == nil and has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "NEGATIVE a listing that tells nothing is taken as the pad's own")
  PADS = { snes1, snes4, n64 }
  NS.device = snes4
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("is connected too, so /n64 pad use all waits until only one pad is", 1, true), "/n64 pad says why only one listing is read", chat())
  PADS = { snes1, snes4 }
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "0"), "the N64 pad gone: every listing read again, nothing to retype")
  N64HUDDB.allListings = nil
  ok(has(NS.padSettings(snes4), "GamePadSingleActiveID", "4"), "NEGATIVE without /n64 pad use all, one listing as before")
end

-- =====================================================================================
-- 0.7.0: the "class" layout (the shipped default from here on), the Super Nintendo D-pad,
-- the game's Gamepad interface and Edit Mode, the label in the HUD's look
-- =====================================================================================
NS.DEFAULT_SCHEME = "class"
local CLASS, BOOK, MACROS = "PRIEST", {}, {}
UnitClass = function() return "Whatever the client calls it", CLASS end
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
  GetSpellBookItemType = function(slot) return (BOOK[slot] or ""):sub(1, 1) == "~" and 2 or 1 end,
  GetSpellBookItemName = function(slot) return (BOOK[slot] or ""):gsub("^~", "") end,
}
GetMacroIndexByName = function(n) return MACROS[n] or 0 end
-- Entropic about level 15: no Mind Flay, no Psychic Scream yet; Devouring Plague is listed as a spell to come
local PRIEST15 = { "Smite", "Shadow Word: Pain", "Shoot", "Power Word: Shield", "Lesser Heal", "Renew", "Power Word: Fortitude", "Mind Blast", "Inner Fire", "~Devouring Plague" }
-- Enthalpic about level 24
local PALADIN24 = { "Judgement", "Seal of Righteousness", "Seal of the Crusader", "Hammer of Justice", "Holy Light", "Flash of Light", "Divine Protection", "Lay on Hands", "Blessing of Might", "Exorcism", "Consecration" }
local function classWorld(class, book)
  resetWorld(); learnt()
  CLASS, BOOK, MACROS = class, {}, {}
  for i, name in ipairs(book or {}) do BOOK[i] = name end
  CV.GamePadEmulateAlt = "none"
  CV.GamePadFaceMovementMaxAngle, CV.GamePadFaceMovementMaxAngleCombat = "0", "105"
  SetBinding("PADLTRIGGER", "CENTERCAMERA")   -- as he set it in the game's options
  N64HUDDB.auto = true
  NS.refused, NS.lastPlanSig = nil, nil
  DEFAULT_CHAT_FRAME.lines = {}
end

print("\n[0.7.0 class layout on the N64 pad: the priest]")
classWorld("PRIEST", PRIEST15)
do
  ok(NS.sync() == "settings on", "a known pad goes on by itself")
  ok(NS.scheme() == "class" and NS.kindDef() == NS.CLASS_KINDS.n64, "the class layout is what a fresh install uses")
  ok(BIND["PAD1"] == "JUMP", "A jumps", tostring(BIND["PAD1"]))
  -- 0.8.0: in the order of presses in a kill. The filler first (Smite until Mind Flay), then Mind Blast, the dot, the wand, the shield
  ok(BIND["PAD2"] == "SPELL Smite", "B casts the filler: no Mind Flay yet, so Smite", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["PADBACK"] == "SPELL Shadow Word: Pain", "C down is Mind Blast, C left Shadow Word: Pain", tostring(BIND["PAD3"]))
  ok(BIND["PAD4"] == "SPELL Shoot", "C up is the wand", tostring(BIND["PAD4"]))
  ok(BIND["PADRSTICK"] == "SPELL Power Word: Shield", "C right is Power Word: Shield (and Smite sits on one button only)", tostring(BIND["PADRSTICK"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "with R held: A heals (Lesser Heal, the one he has), B is Renew", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["CTRL-PAD3"] == "CLICK ElvUI_Bar7Button3:LeftButton", "R + C down: Psychic Scream not trained, so it does what key R does", tostring(BIND["CTRL-PAD3"]))
  ok(BIND["CTRL-PADBACK"] == "CLICK ElvUI_Bar7Button4:LeftButton", "NEGATIVE a spell the book lists as still to come (Devouring Plague) is not bound", tostring(BIND["CTRL-PADBACK"]))
  ok(BIND["CTRL-PAD4"] == "SPELL Inner Fire" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "R + C up and R + C right are the two buffs")
  ok(BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEmulateShift == "none", "Z centers the camera and holds no layer, so nothing clears it at login", tostring(BIND["PADLTRIGGER"]) .. "/" .. tostring(CV.GamePadEmulateShift))
  ok(CV.GamePadEmulateCtrl == "PADRSHOULDER" and CV.GamePadEmulateAlt == "PADRTRIGGER", "R holds the second row, ZR the third")
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON1" and BIND["ALT-PADRSTICK"] == "ACTIONBUTTON6", "with ZR held the six thumb buttons are keys 1 to 6 of his bar")
  ok(BIND["PADFORWARD"] == "TARGETNEARESTENEMY" and BIND["CTRL-PADFORWARD"] == "TARGETNEARESTENEMYPLAYER" and BIND["ALT-PADFORWARD"] == "STARTATTACK", "Start: nearest enemy, with R nearest enemy player, with ZR start the attack")
  ok(BIND["PADLSHOULDER"] == "INTERACTTARGET", "L interacts")
  ok(BIND["PADDUP"] == "NAMEPLATES" and BIND["CTRL-PADDUP"] == "TOGGLEAUTORUN", "D-pad up copies key V, with R it runs by itself")
  ok(CV.GamePadFaceMovementMaxAngleCombat == "0" and N64HUDDB.saved.cvars.GamePadFaceMovementMaxAngleCombat == "105", "in a fight the stick steers as outside one, and what it was is kept for /n64 undo")
  ok(BIND["SHIFT-PAD1"] == nil and BIND["1"] == "ACTIONBUTTON1" and BIND["R"] == "CLICK ElvUI_Bar7Button3:LeftButton", "NEGATIVE no Shift row on the pad, and no keyboard key was rebound")
  -- a second login changes nothing
  local saves = SAVES
  local set = NS.applyBinds()
  ok(set == 0 and SAVES == saves and BIND["PADLTRIGGER"] == "CENTERCAMERA", "a second pass binds nothing and saves nothing", set)
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("Priest: 9 of 11 spell buttons cast a spell by name", 1, true) and chat():find("B: Smite", 1, true) and chat():find("C down: Mind Blast", 1, true), "/n64 spells counts and lists them", chat())
  ok(chat():find("R + C down: does what key R does (none of Psychic Scream is in your spellbook)", 1, true), "and says why a button copies a key", chat())
  local line, state = NS.statusLine()
  ok(state == "ok" and line:find("N64 pad on, layout \"class\"", 1, true) and line:find("N64HUD 0.8.0", 1, true), "the one status line for /bhud all", line)
end

print("\n[0.7.0 training a spell moves it onto its button]")
do
  local pf, pt = NS.padFrame, NS.padTimer
  ok(pf._events["SPELLS_CHANGED"] == true, "SPELLS_CHANGED is listened for")
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE a spellbook event that changes no button arms nothing")
  BOOK[#BOOK + 1] = "Psychic Scream"
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil and BIND["CTRL-PAD3"] ~= "SPELL Psychic Scream", "Psychic Scream trained: a wait is armed, nothing yet")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["CTRL-PAD3"] == "SPELL Psychic Scream", "after the wait R + C down casts it", tostring(BIND["CTRL-PAD3"]))
  COMBAT = true
  BOOK[#BOOK + 1] = "Mind Flay"
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED"); pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Smite" and NS.pending == "apply", "NEGATIVE in a fight nothing is rebound; it is kept for the end of the fight", tostring(BIND["PAD2"]))
  COMBAT = false
  pf._scripts.OnEvent(pf, "PLAYER_REGEN_ENABLED"); pt._scripts.OnUpdate(pt, 0.3)
  ok(BIND["PAD2"] == "SPELL Mind Flay", "the fight over: B is Mind Flay, the filler it trained", tostring(BIND["PAD2"]))
end

print("\n[0.7.0 the paladin, and the shaman]")
classWorld("PALADIN", PALADIN24)
do
  NS.sync()
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "SPELL Judgement", "A jumps, B judges", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "ACTIONBUTTON2", "C down: neither Holy Strike nor Crusader Strike trained, so it does what key 2 does", tostring(BIND["PAD3"]))
  ok(BIND["PADBACK"] == "SPELL Seal of Righteousness" and BIND["PAD4"] == "SPELL Hammer of Justice" and BIND["PADRSTICK"] == "SPELL Consecration", "C left the seal, C up the stun, C right Consecration")
  ok(BIND["CTRL-PAD1"] == "SPELL Holy Light" and BIND["CTRL-PAD2"] == "SPELL Flash of Light" and BIND["CTRL-PAD3"] == "SPELL Divine Protection", "with R: Holy Light, Flash of Light, Divine Protection (no Divine Shield yet)")
  ok(BIND["CTRL-PADBACK"] == "SPELL Lay on Hands" and BIND["CTRL-PAD4"] == "SPELL Seal of the Crusader", "R + C left Lay on Hands, R + C up Seal of the Crusader")
  ok(BIND["CTRL-PADRSTICK"] == "SPELL Blessing of Might", "R + C right: no Bless macro and no Kings, so Blessing of Might", tostring(BIND["CTRL-PADRSTICK"]))
  MACROS.Bless = 3
  ok(NS.padFrame._events["UPDATE_MACROS"] == true, "UPDATE_MACROS is listened for")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "UPDATE_MACROS"); NS.padTimer._scripts.OnUpdate(NS.padTimer, 1.6)
  ok(BIND["CTRL-PADRSTICK"] == "MACRO Bless", "BonhommeHUD's Bless macro made a moment after login: R + C right presses it, by itself", tostring(BIND["CTRL-PADRSTICK"]))
  CLASS, BOOK = "SHAMAN", { "Lightning Bolt", "Earth Shock", "Healing Wave", "Rockbiter Weapon", "Lightning Shield" }
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Earth Shock" and BIND["PAD3"] == "SPELL Lightning Bolt" and BIND["PAD4"] == "SPELL Lightning Shield", "the shaman at 10: Earth Shock, Lightning Bolt, Lightning Shield", tostring(BIND["PAD3"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Healing Wave" and BIND["CTRL-PAD2"] == "SPELL Rockbiter Weapon", "with R: Healing Wave, Rockbiter Weapon")
  ok(BIND["PADRSTICK"] == "ACTIONBUTTON5", "NEGATIVE Lightning Bolt is on C down already, so C right copies key 5", tostring(BIND["PADRSTICK"]))
  CLASS, BOOK = "WARRIOR", { "Heroic Strike" }
  NS.applyBinds()
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "ACTIONBUTTON1" and BIND["CTRL-PAD1"] == "CLICK ElvUI_Bar7Button1:LeftButton", "a class with no list: A still jumps, the rest copy keys 1 to 5 and Q to H")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("no spell list for this class (WARRIOR)", 1, true), "/n64 spells says so", chat())
end

print("\n[0.7.0 a client that does not take a spell by name: the key copy stands in]")
classWorld("PRIEST", PRIEST15)
do
  local real = SetBinding
  SetBinding = function(key, cmd) if type(cmd) == "string" and cmd:find("^SPELL ") then return true end; return real(key, cmd) end
  NS.sync()
  ok(BIND["PAD2"] == "ACTIONBUTTON1" and NS.refused["B"] == true, "B falls back to what key 1 does, and the refusal is noted", tostring(BIND["PAD2"]))
  ok(BIND["PAD1"] == "JUMP" and BIND["PADLTRIGGER"] == "CENTERCAMERA", "jump and center camera are plain commands and still bound")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("0 of 11 spell buttons cast a spell by name", 1, true) and chat():find("the game did not take the binding by name", 1, true), "/n64 spells tells it straight", chat())
  SetBinding = real
  -- the client's own door for spells, when it has one
  local viaDoor = {}
  SetBindingSpell = function(key, name) viaDoor[key] = name; return real(key, "SPELL " .. name) end
  NS.applyBinds()
  ok(viaDoor["PAD3"] == "Mind Blast" and BIND["PAD3"] == "SPELL Mind Blast" and next(NS.refused) == nil, "with SetBindingSpell present it is used, and nothing is refused", tostring(viaDoor["PAD3"]))
  SetBindingSpell = nil
end

print("\n[0.7.0 no spellbook list, no class: nothing is guessed]")
classWorld("PRIEST", PRIEST15)
do
  local book = C_SpellBook
  C_SpellBook = nil
  NS.sync()
  ok(BIND["PAD2"] == "ACTIONBUTTON1" and BIND["PAD1"] == "JUMP", "NEGATIVE with no way to read the spellbook no spell is bound: B copies key 1, A jumps", tostring(BIND["PAD2"]))
  C_SpellBook = book
  CLASS = nil
  NS.applyBinds()
  ok(BIND["PAD2"] == "ACTIONBUTTON1", "NEGATIVE with no class told, the same")
  CLASS = "PRIEST"
  issecretvalue = function(v) return type(v) == "string" and v:find("Mind Blast", 1, true) ~= nil end
  NS.applyBinds()
  ok(BIND["PAD3"] == "ACTIONBUTTON2" and BIND["PAD2"] == "SPELL Smite", "a spell name handed over as a secret value is skipped, never compared: C down copies key 2, B keeps Smite", tostring(BIND["PAD3"]))
  issecretvalue = nil
end

print("\n[0.7.0 /n64 scheme: the 0.6.2 rows are kept whole, and each layout keeps its own custom buttons]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  SlashCmdList["N64HUD"]("bind B SHIFT-1"); SlashCmdList["N64HUD"]("setup")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["CTRL-PAD1"] == "SPELL Lesser Heal", "NEGATIVE changing one button leaves the other spell buttons on their spells", tostring(BIND["PAD3"]))
  ok(BIND["PAD2"] == "CLICK ElvUI_Bar3Button1:LeftButton" and type(N64HUDDB.binds_class) == "table" and N64HUDDB.binds == nil, "/n64 bind under the class layout is kept under that layout", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("scheme bars")
  ok(N64HUDDB.scheme == "bars" and BIND["PAD1"] == "ACTIONBUTTON1" and BIND["PAD2"] == "ACTIONBUTTON2", "/n64 scheme bars: A is key 1 and B key 2 again, at once", tostring(BIND["PAD1"]))
  ok(CV.GamePadEmulateShift == "PADLTRIGGER" and BIND["PADLTRIGGER"] == nil and BIND["SHIFT-PAD1"] == "CLICK ElvUI_Bar3Button1:LeftButton", "Z holds the Shift row again")
  ok(CV.GamePadFaceMovementMaxAngleCombat == "105", "and the in-fight steering goes back to what it was", tostring(CV.GamePadFaceMovementMaxAngleCombat))
  SlashCmdList["N64HUD"]("scheme class")
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "CLICK ElvUI_Bar3Button1:LeftButton" and BIND["SHIFT-PAD1"] == nil, "/n64 scheme class: jump is back, B keeps his own choice, the Shift row is taken off", tostring(BIND["PAD2"]))
  ok(BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEmulateShift == "none", "and Z centers the camera again")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("scheme nonsense")
  ok(N64HUDDB.scheme == "class" and chat():find("class", 1, true) and chat():find("bars", 1, true), "NEGATIVE an unknown layout changes nothing and names the two", chat())
  SlashCmdList["N64HUD"]("undo")
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == nil and BIND["PADLTRIGGER"] == "CENTERCAMERA" and CV.GamePadEnable == "0", "/n64 undo: every pad button back to what it did before this addon (his own A jump and Z center camera stay)", tostring(BIND["PAD2"]))
end

print("\n[0.7.0 /n64 mods under the class layout: the spell buttons stay spell buttons]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  SlashCmdList["N64HUD"]("mods - L ZR"); SlashCmdList["N64HUD"]("setup")
  if NS.mods().CTRL ~= "L" then N64HUDDB.mods_class = { CTRL = "L", ALT = "ZR" }; NS.applyPad() end   -- whichever way /n64 mods spells "no Shift button"
  ok(NS.mods().CTRL == "L" and CV.GamePadEmulateCtrl == "PADLSHOULDER", "L holds the second row now", tostring(NS.mods().CTRL))
  ok(BIND["PAD2"] == "SPELL Smite" and BIND["PAD3"] == "SPELL Mind Blast", "B and C down still cast their spells", tostring(BIND["PAD2"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "and with L held A and B still heal", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["PADRSHOULDER"] == "INTERACTTARGET", "R takes over what L did", tostring(BIND["PADRSHOULDER"]))
  local n = 0
  for _, e in ipairs(NS.builtinBinds()) do if e.slot then n = n + 1 end end
  ok(n == 11, "NEGATIVE none of the eleven spell slots is lost in the rebuilt list", n)
end

print("\n[0.7.0 the first time the class layout goes on, it is said once]")
classWorld("PRIEST", PRIEST15)
do
  local pt = NS.padTimer
  NS.padChanged(false, 0.1); pt._scripts.OnUpdate(pt, 0.2)
  ok(chat():find("new layout (0.7.0): A jumps", 1, true) and chat():find("Z centers the camera", 1, true) and N64HUDDB.told == "class", "two lines in chat on what changed under his thumbs", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  NS.padChanged(false, 0.1); pt._scripts.OnUpdate(pt, 0.2)
  ok(not chat():find("new layout", 1, true), "NEGATIVE not a second time")
end

print("\n[0.7.0 Super Nintendo pad: the D-pad moves the character, on his table of 14 Dec]")
hisWorld()
do
  CLASS, BOOK, MACROS = "PALADIN", PALADIN24, {}
  -- hisWorld loaded his table: D-pad right kept under left's name, D-pad left with nothing
  ok(NS.kind == "snes" and NS.kindDef() == NS.CLASS_KINDS.snes, "the Super Nintendo pad takes its own class layout")
  ok(NS.padrev.DU == "PADDUP" and NS.padrev.DD == "PADDDOWN" and NS.padrev.DL == "PADDLEFT" and NS.padrev.DR == "PADDRIGHT", "the D-pad's four directions are set from their standard names, the slip of 14 Dec put right",
    tostring(NS.padrev.DL) .. "/" .. tostring(NS.padrev.DR))
  ok(NS.dpadAssumed ~= nil and N64HUDDB.padmaps["SNES Controller"].PADDRIGHT == nil and N64HUDDB.padmaps["SNES Controller"].PADDLEFT == "DR", "which directions were assumed is kept for /snes pad to say, and his saved table is left as the learn wrote it")
  ok(NS.sync() == "settings on", "the pad goes on")
  ok(BIND["PADDUP"] == "MOVEFORWARD" and BIND["PADDDOWN"] == "MOVEBACKWARD", "D-pad up walks forward, down walks back", tostring(BIND["PADDUP"]))
  ok(BIND["PADDLEFT"] == "TURNLEFT" and BIND["PADDRIGHT"] == "TURNRIGHT", "D-pad left and right turn", tostring(BIND["PADDLEFT"]) .. "/" .. tostring(BIND["PADDRIGHT"]))
  ok(BIND["CTRL-PADDUP"] == "MOVEFORWARD" and BIND["CTRL-PADDLEFT"] == "TURNLEFT", "and still do with R held, so a heal does not stop him")
  ok(BIND["PADLTRIGGER"] == "STRAFELEFT", "ZL steps left", tostring(BIND["PADLTRIGGER"]))
  ok(BIND["PAD2"] == "JUMP", "A (the right button) jumps", tostring(BIND["PAD2"]))
  ok(BIND["PAD1"] == "SPELL Judgement" and BIND["PAD4"] == "SPELL Seal of Righteousness", "B judges, X is the seal; Y has no strike yet", tostring(BIND["PAD1"]))
  ok(BIND["PAD3"] == "ACTIONBUTTON2", "Y: no Holy Strike trained, so it does what key 2 does", tostring(BIND["PAD3"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Hammer of Justice" and BIND["CTRL-PAD3"] == "SPELL Consecration" and BIND["CTRL-PAD4"] == "SPELL Holy Light" and BIND["CTRL-PAD2"] == "SPELL Flash of Light", "with R: stun, Consecration, Holy Light, Flash of Light")
  ok(BIND["PADBACK"] == "TOGGLEAUTORUN" and BIND["CTRL-PADBACK"] == "TOGGLEWORLDMAP", "Select runs by itself, with R the map")
  ok(BIND["PADFORWARD"] == "TARGETNEARESTENEMY" and BIND["CTRL-PADFORWARD"] == "TARGETNEARESTENEMYPLAYER", "Start takes the nearest enemy, with R the nearest enemy player")
  ok(BIND["PADLSHOULDER"] == "INTERACTTARGET" and BIND["CTRL-PADLSHOULDER"] == "STARTATTACK", "L interacts, with R it starts the attack")
  for _, k in ipairs({ "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }) do
    ok(not tostring(BIND[k]):find("ACTIONBUTTON", 1, true) and not tostring(BIND[k]):find("CLICK", 1, true) and not tostring(BIND[k]):find("SPELL", 1, true), "NEGATIVE " .. k .. " carries no ability")
  end
  local _, skipped = NS.resolveBinds()
  local why = {}
  for _, s in ipairs(skipped) do why[#why + 1] = s.chord end
  ok(#skipped == 2 and table.concat(why, ","):find("ZR", 1, true), "only ZR, which his pad sent as A's signal, is left out (alone and with R)", table.concat(why, ","))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pad")
  ok(chat():find("D-pad right, D-pad left: no press was kept for them, so the game's own name for that direction is used", 1, true), "/snes pad says which D-pad directions were taken on the game's own names", chat())
end

print("\n[0.7.0 Super Nintendo pad: a D-pad direction learnt under an odd name is kept, and the old layout is untouched]")
hisWorld()
do
  -- a pad whose D-pad left really reports another id: learnt, so not overruled
  N64HUDDB.padmaps["SNES Controller"] = { PAD1 = "B", PAD2 = "A", PAD3 = "Y", PAD4 = "X", PADLSHOULDER = "L", PADRSHOULDER = "R",
    PADDUP = "DU", PADDDOWN = "DD", PADLSTICK = "DL", PADDRIGHT = "DR", PADBACK = "SELECT", PADFORWARD = "START" }
  NS.loadDeviceMap(PADS[1])
  ok(NS.padrev.DL == "PADLSTICK" and NS.padmap.PADDLEFT == nil, "NEGATIVE a direction the learn gave a name is not replaced by the standard one", tostring(NS.padrev.DL))
  hisWorld(); N64HUDDB.scheme = "bars"; NS.loadDeviceMap(PADS[1])
  ok(NS.padrev.DR == "PADDLEFT" and NS.padrev.DL == nil, "NEGATIVE under /snes scheme bars his table is read as 0.6.2 read it", tostring(NS.padrev.DR))
  local list = NS.resolveBinds()
  ok(#list == 22, "and the 22 chords of 0.6.2 are the ones bound", #list)
end

print("\n[0.7.0 the game's Gamepad option, on or off, and the Edit Mode layout]")
classWorld("PRIEST", PRIEST15)
do
  local ACTIVE, SETS = 4, {}
  EditModePresetLayoutManager = { presetLayoutInfo = { {}, {}, {} } }   -- Modern, Classic, Gamepad
  C_EditMode = {
    GetLayouts = function() return { activeLayout = ACTIVE, layouts = { { layoutName = "Bonhomme-Mac", layoutType = 1 }, { layoutName = "Raid", layoutType = 0 } } } end,
    SetActiveLayout = function(n) SETS[#SETS + 1] = n; ACTIVE = n end,
  }
  CV.InputDeviceInterfaceStyle = "0"
  NS.styleSeen, NS.editHold, NS.styleLeft, NS.styleEntered = 0, nil, nil, nil
  NS.sync()
  ok(CV.GamePadEnable == "1" and CV.InputDeviceInterfaceStyle == "0" and BIND["PAD1"] == "JUMP", "option off: pad input is switched on by the addon itself and the buttons are bound")
  ok(NS.editRemember() and N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "his Edit Mode layout is remembered while the game's interface is off", tostring(N64HUDDB.edit and next(N64HUDDB.edit)))
  local sf, st = NS.styleFrame, NS.styleTimer
  ok(sf._events["INPUT_DEVICE_INTERFACE_TRANSITION"] == true and sf._events["EDIT_MODE_LAYOUTS_UPDATED"] == true, "both events of the game are listened for")
  -- he ticks the option: the game's interface comes on and moves Edit Mode to its Gamepad preset
  CV.InputDeviceInterfaceStyle = "1"; ACTIVE = 3
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0)
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "NEGATIVE the Gamepad preset the game sets is not taken for his choice")
  ok(st._scripts.OnUpdate ~= nil and CV.InputDeviceInterfaceStyle == "1", "a short wait is armed, nothing yet")
  st._scripts.OnUpdate(st, 0.6)
  ok(CV.InputDeviceInterfaceStyle == "0" and chat():find("The pad plays on your own bars with that option on or off", 1, true), "option ticked: the pad goes back on his own bars within the wait, and chat says why", chat())
  -- the game, on the way out, puts Edit Mode on Modern
  ACTIVE = 1
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Bonhomme-Mac", "NEGATIVE nor is the Modern preset the game leaves behind")
  st._scripts.OnUpdate(st, 0.6)
  ok(SETS[#SETS] == 4 and ACTIVE == 4 and chat():find("Edit Mode layout \"Bonhomme-Mac\" is back", 1, true), "his layout is put back, by its name", tostring(SETS[#SETS]))
  ok(BIND["PAD1"] == "JUMP" and BIND["PAD2"] == "SPELL Smite", "and the buttons are as they were")
  -- a fight: no layout change until it ends
  ACTIVE, COMBAT = 1, true
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 0, 1)
  st._scripts.OnUpdate(st, 0.6)
  ok(ACTIVE == 1 and NS.styleLeft == true, "NEGATIVE in a fight Edit Mode is left alone")
  COMBAT = false
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_ENABLED"); st._scripts.OnUpdate(st, 0.6)
  ok(ACTIVE == 4, "and put back when the fight ends")
  -- a layout he picks himself afterwards is the one remembered
  ACTIVE = 5
  sf._scripts.OnEvent(sf, "EDIT_MODE_LAYOUTS_UPDATED")
  ok(N64HUDDB.edit[NS.charKey() or "account"].name == "Raid", "a layout he picks himself becomes the remembered one")
  -- the remembered layout deleted: nothing is set
  local n = #SETS
  N64HUDDB.edit[NS.charKey() or "account"] = { name = "Gone", type = 1 }
  ACTIVE = 1; NS.styleLeft = true
  NS.styleSettle()
  ok(#SETS == n and ACTIVE == 1, "NEGATIVE a remembered layout that no longer exists changes nothing")
  -- /n64 ui game: the game's interface is his choice, the addon leaves it on
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("ui game")
  CV.InputDeviceInterfaceStyle = "1"
  sf._scripts.OnEvent(sf, "INPUT_DEVICE_INTERFACE_TRANSITION", 1, 0); st._scripts.OnUpdate(st, 0.6)
  ok(CV.InputDeviceInterfaceStyle == "1", "NEGATIVE with /n64 ui game the game's interface is left on")
  -- a client without Edit Mode
  C_EditMode, EditModePresetLayoutManager = nil, nil
  ok(NS.editRemember() == false and select(1, NS.editRestore()) == false, "NEGATIVE a client with no Edit Mode: nothing remembered, nothing set, no error")
end

print("\n[0.7.0 the held-modifier label: who holds it, in the HUD's look]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  -- raw places as a learn records them: R is raw button 3, ZR raw button 4, on listing 1
  N64HUDDB.padinfo = { ["Nintendo N64 Controller"] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  PADS[1].buttons = { false, false, false, false }
  ok(NS.layerState(false, false, false, false) == "BASE", "nothing held: BASE (not drawn while quiet is on)")
  ok(NS.layerState(false, true) == "CTRL", "Ctrl down and the pad's R up: the keyboard holds it, so CTRL", NS.layerState(false, true))
  PADS[1].buttons[3] = true
  ok(NS.layerState(false, true) == "R", "the pad's R down: R", NS.layerState(false, true))
  PADS[1].buttons[4] = true
  ok(NS.layerState(false, true, true) == "R+ZR", "R and ZR down: R+ZR", NS.layerState(false, true, true))
  PADS[1].buttons = { false, false, false, false }
  ok(NS.layerState(true, false) == "SHIFT", "Shift has no pad button under this layout: SHIFT", NS.layerState(true, false))
  ok(NS.layerState(false, false, true) == "ALT" and NS.layerState(false, false, false, true) == "CMD", "Alt from the keyboard reads ALT, the Command key CMD")
  ok(NS.layerState(true, true, true, true) == "SHIFT+CTRL+ALT+CMD", "all four from the keyboard, in one fixed order", NS.layerState(true, true, true, true))
  N64HUDDB.padinfo = nil
  ok(NS.layerState(false, true) == "R", "a pad in use whose raw places were never recorded: the pad's name is shown (R)", NS.layerState(false, true))
  -- the look
  RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
  local c, known = NS.classColor()
  ok(known and c[1] == 1 and c[2] == 1 and c[3] == 1, "priest: the class colour as it is (white)")
  CLASS = "SHAMAN"
  c, known = NS.classColor()
  ok(known and NS.contrast(c[1], c[2], c[3]) >= 4.5 and c[3] > c[1], "shaman: the blue is lifted until it reads 4.5:1 on the HUD's ink, and stays blue", NS.contrast(c[1], c[2], c[3]))
  ok(NS.contrast(0, 0.44, 0.87) < 4.5, "NEGATIVE the raw shaman blue would not have")
  CLASS = nil
  c, known = NS.classColor()
  ok(not known and c == NS.MAGNESIUM, "NEGATIVE no class told: the HUD's own text colour, magnesium")
  CLASS = "PALADIN"
  ElvUI = { { media = { normFont = "Interface\\AddOns\\ElvUI\\Media\\Fonts\\Expressway.ttf" } } }
  ok(NS.dressLabel() and NS.label._font[1]:find("Expressway", 1, true) and NS.label._font[2] == 16 and NS.label._font[3] == "OUTLINE", "the label takes ElvUI's font, outlined, at 16", tostring(NS.label._font[1]))
  ElvUI = nil
  ok(NS.labelFont() == nil, "NEGATIVE without ElvUI no font is invented")
  SHIFT, CTRL = false, true
  PADS[1].buttons[3] = true
  N64HUDDB.padinfo = { ["Nintendo N64 Controller"] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  NS.refreshLayer(true); settle()
  local pc = NS.classColor()
  ok(NS.label:GetText() == "R" and math.abs(NS.label._color[1] - pc[1]) < 1e-6 and math.abs(NS.label._color[2] - pc[2]) < 1e-6 and math.abs(NS.frame._alpha - 1) < 1e-6, "R held: the label reads R in the paladin's colour, fully drawn", NS.label:GetText())
  -- the pad's raw state a frame behind the game's event: the second look puts the name right
  PADS[1].buttons[3] = false
  NS.modFrame._scripts.OnEvent(NS.modFrame, "MODIFIER_STATE_CHANGED")
  ok(NS.label:GetText() == "CTRL" and NS.modAgain._scripts.OnUpdate ~= nil, "the event before the raw state: CTRL for a moment, and a second look is armed", NS.label:GetText())
  PADS[1].buttons[3] = true
  NS.modAgain._scripts.OnUpdate(NS.modAgain, 0.11)
  ok(NS.label:GetText() == "R" and NS.modAgain._scripts.OnUpdate == nil, "a tenth of a second later it reads R, and the look ends", NS.label:GetText())
  CTRL = false; PADS[1].buttons[3] = false
  NS.refreshLayer(true); settle()
  ok(math.abs(NS.frame._alpha) < 1e-6, "released: the label is gone", NS.frame._alpha)
  NS.setAlert("PAD LOST", 8); settle()
  ok(NS.label:GetText() == "PAD LOST" and math.abs(NS.frame._alpha - 1) < 1e-6 and NS.label._color[1] == 1 and NS.label._color[2] == 1, "NEGATIVE a warning (pad lost) is still drawn, in white", NS.label:GetText())
  NS.alert = nil; NS.refreshLayer(true); settle()
end

print("\n[0.7.0 the pad key on the bar button that holds the same spell]")
classWorld("PRIEST", PRIEST15)
do
  NS.sync()
  local keys = NS.castKeys()
  ok(keys["mind blast"] == "PAD3" and keys["smite"] == "PAD2" and keys["lesser heal"] == "CTRL-PAD1" and keys["psychic scream"] == nil, "which pad key casts which spell", tostring(keys["mind blast"]))
  GetActionInfo = function(slot) if slot == 7 then return "spell", 8092 end; if slot == 8 then return "item", 5 end end
  C_Spell = { GetSpellName = function(id) return id == 8092 and "Mind Blast" or nil end }
  ok(NS.actionSpell({ action = 7 }) == "Mind Blast" and NS.actionSpell({ _state_type = "action", _state_action = 7 }) == "Mind Blast", "a bar button's spell is read from its action slot")
  ok(NS.actionSpell({ action = 8 }) == nil and NS.actionSpell({}) == nil, "NEGATIVE an item or an empty button gives none")
  -- on the bars: the button that holds Mind Blast reads B, wherever it sits; ZR's row reads ZR+...
  clearBars()
  for i = 1, 6 do _G["ElvUI_Bar1Button" .. i] = barbutton("ACTIONBUTTON" .. i); _G["ElvUI_Bar1Button" .. i .. "HotKey"] = fontstring(tostring(i)) end
  _G["ElvUI_Bar9Button1"] = barbutton(); _G["ElvUI_Bar9Button1HotKey"] = fontstring("F9")
  _G["ElvUI_Bar9Button1"].action = 7        -- Mind Blast, on a bar no pad key copies
  _G["ElvUI_Bar9Button3"] = barbutton(); _G["ElvUI_Bar9Button3HotKey"] = fontstring("F10")
  _G["ElvUI_Bar9Button3"].action = 8        -- an item
  NS.relabel()
  ok(bare(_G["ElvUI_Bar9Button1HotKey"]:GetText()) == "Cv", "the bar button that holds Mind Blast reads C down, the pad button that casts it", _G["ElvUI_Bar9Button1HotKey"]:GetText())
  ok(_G["ElvUI_Bar9Button3HotKey"]:GetText() == "F10", "NEGATIVE a button holding an item keeps its own text", _G["ElvUI_Bar9Button3HotKey"]:GetText())
  ok(_G["ElvUI_Bar1Button1HotKey"]:GetText() == "ZR+A", "key 1's button reads ZR+A: the row ZR gives", _G["ElvUI_Bar1Button1HotKey"]:GetText())
  local _, changed = NS.relabel()
  ok(changed == 0, "a second pass changes nothing")
  GetActionInfo, C_Spell = nil, nil
  clearBars()
end

print("\n[0.7.0 the status line for /bhud all, pad or no pad]")
classWorld("PRIEST", PRIEST15)
do
  PADS = {}; NS.sync()
  local line, state = NS.statusLine()
  ok(state == "none" and line:find("none connected", 1, true) and line:find("goes on by itself", 1, true), "no pad: said, with what happens when one connects", line)
  PADS = { pad(9, "Some Other Controller", nil) }
  N64HUDDB.auto = nil; NS.sync()
  line, state = NS.statusLine()
  ok(state == "todo" and line:find("/n64 setup", 1, true), "a pad never set up: the one line to type", line)
  local pads = C_GamePad; C_GamePad = nil
  line, state = NS.statusLine()
  ok(state == "none" and line:find("no controller interface", 1, true), "NEGATIVE a game with no controller interface says so", line)
  C_GamePad = pads
end

-- =====================================================================================
-- 0.8.0: the priest's buttons in the order of presses, and picks: a spell, an item or a
-- macro put on a button for ONE character, by name or by pointing at it and pressing
-- =====================================================================================
print("\n[0.8.0 the priest on the Super Nintendo pad: the three pressed most are the three plain buttons]")
hisWorld()
do
  CLASS, BOOK, MACROS = "PRIEST", PRIEST15, {}
  ok(NS.sync() == "settings on", "the pad goes on")
  ok(BIND["PAD1"] == "SPELL Smite" and BIND["PAD3"] == "SPELL Mind Blast" and BIND["PAD4"] == "SPELL Shadow Word: Pain", "B the filler (Smite at 15), Y Mind Blast, X Shadow Word: Pain",
    tostring(BIND["PAD1"]) .. "/" .. tostring(BIND["PAD3"]) .. "/" .. tostring(BIND["PAD4"]))
  ok(BIND["CTRL-PAD1"] == "SPELL Shoot" and BIND["CTRL-PAD3"] == "SPELL Power Word: Shield", "with R: B the wand, Y the shield, one press a kill each", tostring(BIND["CTRL-PAD1"]))
  ok(BIND["CTRL-PAD4"] == "SPELL Lesser Heal" and BIND["CTRL-PAD2"] == "SPELL Renew", "with R: X heals, A is Renew")
  ok(BIND["PAD2"] == "JUMP" and BIND["PADDUP"] == "MOVEFORWARD", "NEGATIVE A still jumps and the D-pad still moves him")
  BOOK = { unpack(PRIEST15) }; BOOK[#BOOK + 1] = "Mind Flay"
  NS.applyBinds()
  ok(BIND["PAD1"] == "SPELL Mind Flay" and BIND["PAD3"] == "SPELL Mind Blast", "Mind Flay trained: it takes B, the home button, and nothing else moves", tostring(BIND["PAD1"]))
end

print("\n[0.8.0 /n64 pick by name: kept for one character, laid over the list at every pass]")
classWorld("PRIEST", PRIEST15)
do
  UnitName = function() return "Shared", "Entropic" end
  GetRealmName = function() return "Forever" end
  NS.sync()
  ok(BIND["PAD2"] == "SPELL Smite", "before: B is the list's own, Smite")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=renew; CD=item:Minor Healing Potion; ZR+A=macro:Bless; CL=Holy Fire; R+B=; nonsense")
  ok(BIND["PAD2"] == "SPELL Renew", "B=renew: taken in any case, kept in the spellbook's own spelling, and on at once", tostring(BIND["PAD2"]))
  ok(BIND["PAD3"] == "ITEM Minor Healing Potion", "CD=item:Name: C down uses the item", tostring(BIND["PAD3"]))
  ok(BIND["ALT-PAD1"] == "ACTIONBUTTON1" and chat():find("ZR + A: there is no macro named Bless", 1, true), "NEGATIVE a macro that does not exist is refused and the button left as it was", chat())
  ok(BIND["PADBACK"] == "SPELL Shadow Word: Pain" and chat():find("C left: Holy Fire is not in this character's spellbook", 1, true), "NEGATIVE a spell he does not have is refused, not left dead on a button", chat())
  ok(chat():find("R + B: no pick to take off", 1, true) and chat():find("\"nonsense\": write BUTTON=Name", 1, true), "NEGATIVE an empty name with no pick, and a part with no =, are both said")
  ok(chat():find("on this character only, N64 pad: B = Renew, C down = Minor Healing Potion. It is on now.", 1, true), "what was taken is said in one line", chat())
  local kept = N64HUDDB.picks and N64HUDDB.picks["Shared Entropic"] and N64HUDDB.picks["Shared Entropic"]["n64/class"]
  ok(type(kept) == "table" and kept.B.t == "spell" and kept.B.n == "Renew" and kept.CD.t == "item" and kept["ZR+A"] == nil and kept.CL == nil, "kept under this character, this pad and this layout; nothing refused is kept")
  local saves = SAVES
  local set = NS.applyBinds()
  ok(set == 0 and SAVES == saves and BIND["PAD2"] == "SPELL Renew", "the pass at the next connect puts the picks on again: nothing to change, nothing saved", set)
  -- another character on the same account and pad
  UnitName = function() return "Shared", "Enthalpic" end
  CLASS, BOOK = "PALADIN", PALADIN24
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Judgement" and BIND["PAD3"] == "ACTIONBUTTON2", "NEGATIVE the paladin has none of the priest's picks: B judges, C down copies key 2", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("this character has no pick on this pad", 1, true), "and /n64 pick list says so on the paladin", chat())
  UnitName = function() return "Shared", "Entropic" end
  CLASS, BOOK = "PRIEST", PRIEST15
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Renew" and BIND["PAD3"] == "ITEM Minor Healing Potion", "back on the priest, his picks are on again")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("2 pick(s) on this character, N64 pad, layout \"class\"", 1, true) and chat():find("B: spell Renew (on)", 1, true) and chat():find("C down: item Minor Healing Potion (on)", 1, true), "/n64 pick list names each and says it is on", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("spells")
  ok(chat():find("B: Renew (your pick)", 1, true) and chat():find("C down: Minor Healing Potion (your pick)", 1, true) and chat():find("C left: Shadow Word: Pain", 1, true), "/n64 spells marks the picks among the list's own", chat())
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind")
  ok(chat():find("SPELL Renew (your pick, this character only)", 1, true), "/n64 bind marks them too", chat())
  ok(NS.castKeys()["renew"] ~= nil, "a picked spell's bar button can be labelled like any spell button")
  -- a button the list leaves alone
  ok(BIND["CTRL-PADLSHOULDER"] == nil, "before: R + L does nothing")
  SlashCmdList["N64HUD"]("pick R+L=Inner Fire")
  ok(BIND["CTRL-PADLSHOULDER"] == "SPELL Inner Fire", "a pick on a button the list leaves alone is bound too", tostring(BIND["CTRL-PADLSHOULDER"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick R=Renew")
  ok(chat():find("R holds a layer", 1, true) and N64HUDDB.picks["Shared Entropic"]["n64/class"].R == nil, "NEGATIVE a button that holds a row takes no pick", chat())
  -- the spell goes away: the button does what the list says, the pick is kept
  BOOK = {}; for _, n in ipairs(PRIEST15) do if n ~= "Renew" then BOOK[#BOOK + 1] = n end end
  NS.applyBinds()
  ok(BIND["PAD2"] == "SPELL Smite" and N64HUDDB.picks["Shared Entropic"]["n64/class"].B.n == "Renew", "a picked spell no longer in the spellbook: B is the list's Smite again, the pick stays kept", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick list")
  ok(chat():find("B: spell Renew (not bound, the button does what the list says: Renew is not in this character's spellbook now)", 1, true), "and /n64 pick list says why", chat())
  -- trained again: the spellbook's own event puts it back, with no login in between
  local pf, pt = NS.padFrame, NS.padTimer
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE a spellbook event that changes no button and no pick arms nothing")
  BOOK = PRIEST15
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil, "the picked spell back in the spellbook: a wait is armed")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Renew", "after the wait the pick is back on", tostring(BIND["PAD2"]))
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("bind B SHIFT-1")
  ok(chat():find("this character has a pick on B, which stays on top of the list", 1, true), "/n64 bind on a picked button says the pick stays on top", chat())
  SlashCmdList["N64HUD"]("bind reset"); SlashCmdList["N64HUD"]("setup")
  ok(BIND["PAD2"] == "SPELL Renew", "and it does")
  -- the other layout keeps its own
  SlashCmdList["N64HUD"]("scheme bars")
  ok(BIND["PAD2"] ~= "SPELL Renew" and BIND["PAD3"] ~= "ITEM Minor Healing Potion", "NEGATIVE under the bars layout the class layout's picks are not on", tostring(BIND["PAD2"]))
  -- and under the bars layout a pick follows the spellbook and the macros by itself as well
  local barsB = BIND["PAD2"]
  MACROS = { Bless = 1 }
  SlashCmdList["N64HUD"]("pick B=Inner Fire; CD=macro:Bless")
  ok(BIND["PAD2"] == "SPELL Inner Fire" and BIND["PAD3"] == "MACRO Bless" and N64HUDDB.picks["Shared Entropic"]["n64/bars"].B.n == "Inner Fire", "a pick under the bars layout is kept under that layout and on", tostring(BIND["PAD2"]))
  pt._scripts.OnUpdate = nil
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate == nil, "NEGATIVE bars layout: a spellbook event that moves no pick arms nothing")
  BOOK = {}; for _, n in ipairs(PRIEST15) do if n ~= "Inner Fire" then BOOK[#BOOK + 1] = n end end
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  ok(pt._scripts.OnUpdate ~= nil, "bars layout: the picked spell gone from the spellbook arms a wait")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == barsB, "and B is the bars layout's own again", tostring(BIND["PAD2"]))
  MACROS = {}
  pf._scripts.OnEvent(pf, "UPDATE_MACROS")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD3"] ~= "MACRO Bless", "bars layout: the picked macro deleted, C down is the layout's own again", tostring(BIND["PAD3"]))
  BOOK = PRIEST15
  pf._scripts.OnEvent(pf, "SPELLS_CHANGED")
  pt._scripts.OnUpdate(pt, 1.6)
  ok(BIND["PAD2"] == "SPELL Inner Fire", "bars layout: the spell back, the pick is on again", tostring(BIND["PAD2"]))
  SlashCmdList["N64HUD"]("pick reset")
  SlashCmdList["N64HUD"]("scheme class")
  ok(BIND["PAD2"] == "SPELL Renew", "and back under the class layout they are")
  -- taking them off
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick clear b")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("B follows the list again. It is on now.", 1, true), "/n64 pick clear B: the list's own is back at once", chat())
  SlashCmdList["N64HUD"]("pick clear B")
  ok(chat():find("this character has no pick on B", 1, true), "NEGATIVE clearing twice says there is none")
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick reset")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and BIND["CTRL-PADLSHOULDER"] == nil and chat():find("2 pick(s) of this character on this pad removed", 1, true), "/n64 pick reset: every button follows the list, and R + L does nothing again", chat())
  ok(next(N64HUDDB.picks["Shared Entropic"]["n64/class"]) == nil, "and nothing is kept")
  -- in a fight
  COMBAT = true
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "SPELL Smite" and NS.pending == "apply" and chat():find("Not on yet", 1, true), "NEGATIVE in a fight the pick is kept and nothing is rebound", chat())
  COMBAT = false
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_ENABLED")
  NS.padTimer._scripts.OnUpdate(NS.padTimer, 0.3)
  ok(BIND["PAD2"] == "SPELL Renew", "the fight over: it goes on by itself", tostring(BIND["PAD2"]))
  -- the game's own door for an item, and a client that takes nothing by name
  local viaDoor = {}
  SetBindingItem = function(key, name) viaDoor[key] = name; return SetBinding(key, "ITEM " .. name) end
  SlashCmdList["N64HUD"]("pick CU=item:Linen Bandage")
  ok(viaDoor["PAD4"] == "Linen Bandage" and BIND["PAD4"] == "ITEM Linen Bandage", "with SetBindingItem present it is used", tostring(viaDoor["PAD4"]))
  SetBindingItem = nil
  SlashCmdList["N64HUD"]("pick reset")
  local real = SetBinding
  SetBinding = function(key, cmd) if type(cmd) == "string" and (cmd:find("^SPELL ") or cmd:find("^ITEM ")) then return true end; return real(key, cmd) end
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "ACTIONBUTTON1", "NEGATIVE a client that takes nothing by name: the picked button does what key 1 does, as the list's own would", tostring(BIND["PAD2"]))
  SetBinding = real
  SlashCmdList["N64HUD"]("pick reset")
  NS.applyBinds()
  -- no name for the character
  UnitName = nil
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick B=Renew")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("does not give this character's name yet", 1, true), "NEGATIVE with no character name nothing is kept", chat())
  ok(#NS.pickParse("B=Shadow Word: Pain; x = Power Word: Shield ;R+CD=ITEM: Potion") == 3 and NS.pickParse("B=Shadow Word: Pain")[1][3] == "Shadow Word: Pain"
    and NS.pickParse("R+CD=ITEM: Potion")[1][2] == "item" and NS.pickParse("R+CD=ITEM: Potion")[1][3] == "Potion", "a colon inside a spell's name is not read as a kind; item: and macro: are")
end

print("\n[0.8.0 /n64 pick: point the mouse, press the pad button]")
classWorld("PRIEST", PRIEST15)
do
  UnitName = function() return "Shared", "Entropic" end
  NS.sync()
  local cap = NS.capFrame
  local FOCI, TIP = {}, nil
  GetMouseFoci = function() return FOCI end
  GameTooltip = { IsShown = function() return TIP ~= nil end }
  TooltipUtil = {
    GetDisplayedItem = function() if TIP and TIP.item then return TIP.item, "|Hitem:1|h" end end,
    GetDisplayedSpell = function() if TIP and TIP.spell then return TIP.spell, TIP.id end end,
  }
  local PASSIVE = { [77] = true }
  C_Spell = { GetSpellName = function(id) return ({ [8092] = "Mind Blast", [139] = "Renew", [77] = "Spirit Tap" })[id] end,
    IsSpellPassive = function(id) return PASSIVE[id] == true end }
  C_Item = { GetItemNameByID = function(id) return id == 5 and "Minor Healing Potion" or nil end }
  C_ActionBar = { GetActionText = function(slot) return slot == 9 and "Bless" or nil end }
  GetActionInfo = function(slot)
    if slot == 7 then return "spell", 139 end
    if slot == 8 then return "item", 5 end
    if slot == 9 or slot == 10 then return "macro", 3 end
    if slot == 11 then return "spell", 77 end
  end
  local function up(name) return cap._scripts.OnGamePadButtonUp(cap, name) end
  -- starting
  COMBAT = true
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(not NS.picking and chat():find("not in a fight", 1, true), "NEGATIVE it does not start in a fight", chat())
  COMBAT = false
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == true and cap._scripts.OnGamePadButtonDown ~= nil and NS.alert == "PICK", "/n64 pick: the pad's presses come to the addon, and the plate says PICK")
  ok(chat():find("hold R or ZR with it for that row", 1, true), "the chat says how, and names the two rows of this pad", chat())
  -- nothing under the mouse
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD2")
  ok(BIND["PAD2"] == "SPELL Smite" and chat():find("point the mouse at a spell", 1, true), "NEGATIVE a press with nothing under the mouse binds nothing and says what to do", chat())
  -- a spell in the spellbook: its tooltip is on show
  TIP = { spell = "Renew", id = 139 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD2")
  ok(BIND["PAD2"] == "SPELL Renew" and chat():find("pick: B now casts Renew, on this character only. It is on now.", 1, true), "pointing at Renew and pressing B: B casts Renew, at once", chat())
  ok(NS.picking == true, "the mode stays on for the next one")
  -- with R held, read from the modifier it holds
  CTRL = true
  press("PAD3")
  CTRL = false
  ok(BIND["CTRL-PAD3"] == "SPELL Renew" and BIND["PAD3"] == "SPELL Mind Blast", "with R held the pick goes on R's row, and the plain button keeps its own", tostring(BIND["CTRL-PAD3"]))
  -- with R held, read from R's own press when the client hands it over as a button
  TIP = { spell = "Mind Blast", id = 8092 }
  press("PADRSHOULDER")
  ok(N64HUDDB.picks["Shared Entropic"]["n64/class"].R == nil, "NEGATIVE the row button's own press binds nothing")
  press("PAD4")
  ok(BIND["CTRL-PAD4"] == "SPELL Mind Blast" and BIND["PAD4"] == "SPELL Shoot", "R pressed and held, then C up: the pick is on R + C up", tostring(BIND["CTRL-PAD4"]))
  up("PADRSHOULDER")
  press("PADRSTICK")
  ok(BIND["PADRSTICK"] == "SPELL Mind Blast" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "R let go: the next press is a plain button again", tostring(BIND["PADRSTICK"]))
  -- with the pad's raw state on record, that state decides: a press of R remembered here cannot hold the row for good
  SlashCmdList["N64HUD"]("pick clear CR"); SlashCmdList["N64HUD"]("pick clear R+CR")
  N64HUDDB.padinfo = { [NS.device.name] = { raw = { R = "d1:b3", ZR = "d1:b4" } } }
  press("PADRSHOULDER")                    -- seen going down, and no word of it coming up
  PADS[1].buttons[3] = false
  press("PADRSTICK")
  ok(BIND["PADRSTICK"] == "SPELL Mind Blast" and BIND["CTRL-PADRSTICK"] == "SPELL Power Word: Fortitude", "NEGATIVE the raw state says R is up: the pick is on the plain button, whatever was remembered", tostring(BIND["CTRL-PADRSTICK"]))
  PADS[1].buttons[4] = true
  press("PADRSTICK")
  PADS[1].buttons[4] = false
  ok(BIND["ALT-PADRSTICK"] == "SPELL Mind Blast", "the raw state says ZR is down: the pick is on ZR's row", tostring(BIND["ALT-PADRSTICK"]))
  up("PADRSHOULDER")
  N64HUDDB.padinfo = nil
  -- a bar button: its slot says exactly what it holds
  TIP = nil
  FOCI = { { _state_type = "action", _state_action = 8 } }
  press("PADBACK")
  ok(BIND["PADBACK"] == "ITEM Minor Healing Potion", "an ElvUI bar button holding an item: C left uses it", tostring(BIND["PADBACK"]))
  MACROS = { Bless = 1 }
  FOCI = { { action = 9 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("C up now runs the macro Bless", 1, true), "a bar button holding a macro: C up runs it", chat())
  FOCI = { { action = 10 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true), "NEGATIVE a macro the game does not name changes nothing, and the by-name line is given", chat())
  -- the same button with a tooltip on show (a macro shows its spell's): the spell is not bound in the macro's place
  TIP = { spell = "Renew", id = 139 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true) and not chat():find("now casts Renew", 1, true), "NEGATIVE an unnamed macro showing a spell's tooltip: the spell does not take the macro's place", chat())
  TIP = { item = "Linen Bandage" }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD4")
  ok(BIND["PAD4"] == "MACRO Bless" and chat():find("a macro whose name the game does not give", 1, true), "NEGATIVE an unnamed macro showing an item's tooltip: the item does not take its place either", chat())
  TIP = nil
  FOCI = { { action = 11 } }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD3")
  ok(BIND["PAD3"] == "SPELL Mind Blast" and chat():find("Spirit Tap is passive", 1, true), "NEGATIVE a passive is refused", chat())
  -- a bag item: its tooltip
  FOCI = {}
  TIP = { item = "Linen Bandage" }
  press("PAD3")
  ok(BIND["PAD3"] == "ITEM Linen Bandage", "an item in a bag, by its tooltip: C down uses it", tostring(BIND["PAD3"]))
  -- a spell he does not have (a trainer's list, a talent not taken)
  TIP = { spell = "Holy Nova", id = 999 }
  DEFAULT_CHAT_FRAME.lines = {}
  press("PAD3")
  ok(BIND["PAD3"] == "ITEM Linen Bandage" and chat():find("C down not changed: Holy Nova is not in this character's spellbook", 1, true), "NEGATIVE a spell shown but not his is refused", chat())
  -- a button never learnt
  DEFAULT_CHAT_FRAME.lines = {}
  press("PADPADDLE1")
  ok(chat():find("PADPADDLE1, which was never learnt", 1, true), "NEGATIVE a button the pad never taught is named and binds nothing", chat())
  -- ending
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick stop")
  ok(NS.picking == false and cap._scripts.OnGamePadButtonDown == nil and cap._scripts.OnUpdate == nil and NS.alert == nil, "/n64 pick stop: the pad's buttons are the game's again")
  SlashCmdList["N64HUD"]("pick stop")
  ok(chat():find("no pick running", 1, true), "NEGATIVE stopping twice says none is running")
  SlashCmdList["N64HUD"]("pick")
  cap._scripts.OnUpdate(cap, 30)
  ok(NS.picking == true, "NEGATIVE thirty seconds without a press: still on")
  cap._scripts.OnUpdate(cap, 31)
  ok(NS.picking == false, "sixty seconds without a press: it ends by itself")
  SlashCmdList["N64HUD"]("pick")
  NS.padFrame._scripts.OnEvent(NS.padFrame, "PLAYER_REGEN_DISABLED")
  ok(NS.picking == false, "a fight starting ends it")
  SlashCmdList["N64HUD"]("pick")
  SlashCmdList["N64HUD"]("test")
  ok(NS.picking == false and NS.testing == true, "/n64 test takes over from a pick")
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == true and NS.testing == false, "and a pick from a test")
  SlashCmdList["N64HUD"]("pick")
  ok(NS.picking == false, "/n64 pick a second time ends it")
  -- what stands after all that, and the pass at the next login
  local set = NS.applyBinds()
  ok(set == 0 and BIND["PAD2"] == "SPELL Renew" and BIND["PADBACK"] == "ITEM Minor Healing Potion" and BIND["PAD4"] == "MACRO Bless", "the next pass changes nothing: every pick is on", set)
  -- no pad
  PADS = {}
  NS.sync()
  DEFAULT_CHAT_FRAME.lines = {}
  SlashCmdList["N64HUD"]("pick")
  ok(not NS.picking and chat():find("no learnt pad is connected", 1, true), "NEGATIVE with no pad it does not start, and the by-name line is given", chat())
  -- an older client: one frame under the mouse, the tooltip's own methods
  GetMouseFoci = nil
  GetMouseFocus = function() return { action = 7 } end
  ok(select(2, NS.hoverTarget()) == "Renew", "a client with GetMouseFocus only: the bar button is read the same")
  GetMouseFocus = function() return nil end
  TooltipUtil = nil
  GameTooltip = { IsShown = function() return true end, GetSpell = function() return "Mind Blast", 8092 end, GetItem = function() return nil end }
  local kind, name = NS.hoverTarget()
  ok(kind == "spell" and name == "Mind Blast", "and with no TooltipUtil the tooltip's own GetSpell is asked", tostring(name))
  GameTooltip = { IsShown = function() return false end, GetSpell = function() return "Mind Blast", 8092 end }
  ok(NS.hoverTarget() == nil, "NEGATIVE a hidden tooltip gives nothing")
  GetMouseFoci, GetMouseFocus, GameTooltip, TooltipUtil, C_Spell, C_Item, C_ActionBar, GetActionInfo = nil, nil, nil, nil, nil, nil, nil, nil
  UnitName, GetRealmName = nil, nil
end
NS.DEFAULT_SCHEME = "bars"

print(("\n==== %d passed, %d failed ===="):format(PASS, FAIL))
os.exit(FAIL == 0 and 0 or 1)
N64HUD_PAYLOAD_END_tests
}

payload_binds_pve() {
cat <<'N64HUD_PAYLOAD_END_binds_pve'
bind W MOVEFORWARD
bind S MOVEBACKWARD
bind A TURNLEFT
bind D TURNRIGHT
bind TAB TARGETNEARESTENEMY
bind SHIFT-TAB TARGETPREVIOUSENEMY
bind CTRL-TAB TARGETNEARESTFRIEND
bind SPACE JUMP
bind ESCAPE TOGGLEGAMEMENU
bind SHIFT-ESCAPE OPENALLBAGS
bind CTRL-ESCAPE TOGGLESHEATH
bind 1 ACTIONBUTTON1
bind 2 ACTIONBUTTON2
bind 3 ACTIONBUTTON3
bind 4 ACTIONBUTTON4
bind 5 ACTIONBUTTON5
bind 6 ACTIONBUTTON6
bind 7 ACTIONBUTTON7
bind 8 ACTIONBUTTON8
bind 9 ACTIONBUTTON9
bind SHIFT-1 MULTIACTIONBAR1BUTTON1
bind SHIFT-2 MULTIACTIONBAR1BUTTON2
bind SHIFT-3 MULTIACTIONBAR1BUTTON3
bind SHIFT-4 MULTIACTIONBAR1BUTTON4
bind SHIFT-5 MULTIACTIONBAR1BUTTON5
bind SHIFT-6 MULTIACTIONBAR1BUTTON6
bind SHIFT-7 MULTIACTIONBAR1BUTTON7
bind SHIFT-8 MULTIACTIONBAR1BUTTON8
bind SHIFT-9 MULTIACTIONBAR1BUTTON9
bind CTRL-1 MULTIACTIONBAR2BUTTON1
bind CTRL-2 MULTIACTIONBAR2BUTTON2
bind CTRL-3 MULTIACTIONBAR2BUTTON3
bind CTRL-4 MULTIACTIONBAR2BUTTON4
bind CTRL-5 MULTIACTIONBAR2BUTTON5
bind CTRL-6 MULTIACTIONBAR2BUTTON6
bind CTRL-7 MULTIACTIONBAR2BUTTON7
bind CTRL-8 MULTIACTIONBAR2BUTTON8
bind CTRL-9 MULTIACTIONBAR2BUTTON9
N64HUD_PAYLOAD_END_binds_pve
}

payload_binds_pvp() {
cat <<'N64HUD_PAYLOAD_END_binds_pvp'
bind W MOVEFORWARD
bind S MOVEBACKWARD
bind A STRAFELEFT
bind D STRAFERIGHT
bind 8 TURNLEFT
bind 9 TURNRIGHT
bind TAB TARGETNEARESTENEMY
bind SHIFT-TAB TARGETPREVIOUSENEMY
bind CTRL-TAB TARGETNEARESTFRIEND
bind SPACE JUMP
bind ESCAPE TOGGLEGAMEMENU
bind SHIFT-ESCAPE OPENALLBAGS
bind CTRL-ESCAPE TOGGLESHEATH
bind 1 ACTIONBUTTON1
bind 2 ACTIONBUTTON2
bind 3 ACTIONBUTTON3
bind 4 ACTIONBUTTON4
bind 5 ACTIONBUTTON5
bind 6 ACTIONBUTTON6
bind 7 ACTIONBUTTON7
bind SHIFT-1 MULTIACTIONBAR1BUTTON1
bind SHIFT-2 MULTIACTIONBAR1BUTTON2
bind SHIFT-3 MULTIACTIONBAR1BUTTON3
bind SHIFT-4 MULTIACTIONBAR1BUTTON4
bind SHIFT-5 MULTIACTIONBAR1BUTTON5
bind SHIFT-6 MULTIACTIONBAR1BUTTON6
bind SHIFT-7 MULTIACTIONBAR1BUTTON7
bind CTRL-1 MULTIACTIONBAR2BUTTON1
bind CTRL-2 MULTIACTIONBAR2BUTTON2
bind CTRL-3 MULTIACTIONBAR2BUTTON3
bind CTRL-4 MULTIACTIONBAR2BUTTON4
bind CTRL-5 MULTIACTIONBAR2BUTTON5
bind CTRL-6 MULTIACTIONBAR2BUTTON6
bind CTRL-7 MULTIACTIONBAR2BUTTON7
N64HUD_PAYLOAD_END_binds_pvp
}


payload_sha() {
  case "$1" in
    "N64HUD.toc") echo d360ce5e6a8c44d782917c4c88cf13f811a099f9439dccf704e71371054b5ff4 ;;
    "N64HUD.lua") echo 8bb2fbdb315254745d5eb339d461c5e441c40f493a3480abb2164df22e932414 ;;
    "README.md") echo 9efbb2bc323e92e29be3755a836fc47d8bf3260c8a6141b67d2564fdb5d7377e ;;
    "tests/test_n64hud.lua") echo bbbb4005d6e5cce616e2dfc4dfa9bb3fc81089067566f9c950f5cace44ed1206 ;;
    "binds_pve") echo 8dc604029e372af3e68cbe5d7b3a54f4bc5f223da14ea7c5b93a63f28808d543 ;;
    "binds_pvp") echo 7da12b25cf993aa85fb9f15bcb6f915892abea7a3917f558efe860c7be4f34d9 ;;
    *) echo "" ;;
  esac
}
PAYLOAD_FILES="N64HUD.toc N64HUD.lua README.md tests/test_n64hud.lua"
# a case statement inside $( ) is a syntax error in bash 3.2: keep it in a function
is_payload() {
  case " $PAYLOAD_FILES " in
    *" $1 "*) return 0 ;;
  esac
  return 1
}

# ---------------------------------------------------------------- selftest
if [ "$SELFTEST" -eq 1 ]; then
  T=$(mktemp -d "${TMPDIR:-/tmp}/n64hud-selftest.XXXXXX") || die "mktemp failed"
  PASS=0; FAIL=0
  ok() { if [ "$1" = 0 ]; then PASS=$((PASS+1)); printf '  ok    %s\n' "$2"; else FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$2"; fi; }
  tree() { ( cd "$1" && find . -type f | sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | awk '{print $1}')" "$f"; done ) | shasum -a 256 | awk '{print $1}'; }
  G="$T/game"; B="$T/backups"; mkdir -p "$G/Interface/AddOns/BonhommeHUD" "$G/WTF/Account/TEST" "$B"
  printf '## Interface: 16001\n## Title: BonhommeHUD\n' > "$G/Interface/AddOns/BonhommeHUD/BonhommeHUD.toc"
  printf 'bind S ACTIONBUTTON9\nbind Q ACTIONBUTTON1\nbind 1 MULTIACTIONBAR3BUTTON6\nbind , Toggle Chat (Left)\nbind SHIFT-TAB TARGETNEARESTENEMYPLAYER\nbind \302\247 INTERACTTARGET\n' > "$G/WTF/Account/TEST/bindings-cache.wtf"
  PSOK="$T/ps_ok.sh"; { echo '#!/bin/bash'; echo 'i=0; while [ $i -lt 80 ]; do echo "/usr/libexec/proc$i"; i=$((i+1)); done'; } > "$PSOK"; chmod +x "$PSOK"
  PSWOW="$T/ps_wow.sh"; { cat "$PSOK"; echo 'echo "/Applications/World of Warcraft/_forever_/World of Warcraft Classic.app/Contents/MacOS/World of Warcraft Classic"'; } > "$PSWOW"; chmod +x "$PSWOW"
  PSBAD="$T/ps_bad.sh"; printf '#!/bin/bash\necho one\necho two\n' > "$PSBAD"; chmod +x "$PSBAD"
  run() { N64HUD_BACKUP_DIR="$B" N64HUD_PS_CMD="${PSX:-$PSOK}" N64HUD_VOLUMES_PREFIX="$T/vol/" /bin/bash "$SELF" --install-root "$G" "$@" > "$T/out.txt" 2>&1; }
  BF="$G/WTF/Account/TEST/bindings-cache.wtf"; ORIG_BIND=$(sha "$BF")
  H0=$(tree "$G")
  echo "selftest in $T"

  rmdir "$B"; run; ok $? "dry run exits 0";                       [ "$(tree "$G")" = "$H0" ]; ok $? "dry run changed nothing"
  [ ! -e "$B" ]; ok $? "dry run did not even create the backup folder"
  run --apply; ok $? "apply exits 0"
  for f in $PAYLOAD_FILES; do [ "$(sha "$G/Interface/AddOns/N64HUD/$f")" = "$(payload_sha "$f")" ]; ok $? "installed $f matches its embedded SHA-256"; done
  grep -q '^## Interface: 16001' "$G/Interface/AddOns/N64HUD/N64HUD.toc"; ok $? "installed .toc declares 16001"
  [ "$(sha "$BF")" = "$ORIG_BIND" ]; ok $? "addon install left keybindings untouched"
  H1=$(tree "$G")
  run --apply; ok $? "second apply exits 0";                     [ "$(tree "$G")" = "$H1" ]; ok $? "second apply is idempotent"
  run --bindings pve; ok $? "bindings dry run exits 0";          [ "$(tree "$G")" = "$H1" ]; ok $? "bindings dry run changed nothing"
  grep -q 'S: ACTIONBUTTON9 -> MOVEBACKWARD' "$T/out.txt"; ok $? "dry run names each key it would take from you (S)"
  ! grep -q 'TEST' "$T/out.txt"; ok $? "output never names the account folder"
  run --bindings pve --addon-skip --apply; ok $? "bindings merge exits 0"
  grep -q '^bind , Toggle Chat (Left)$' "$BF"; ok $? "merge kept an unrelated key (comma, chat)"
  grep -q '^bind Q ACTIONBUTTON1$' "$BF"; ok $? "merge kept an unrelated key (Q)"
  grep -q "^bind $(printf '\302\247') INTERACTTARGET\$" "$BF"; ok $? "merge kept a non-ASCII key"
  grep -q '^bind S MOVEBACKWARD$' "$BF" && ! grep -q '^bind S ACTIONBUTTON9$' "$BF"; ok $? "merge rebound S once, no duplicate"
  [ "$(awk '{print $2}' "$BF" | sort | uniq -d | wc -l | tr -d ' ')" = 0 ]; ok $? "no key bound twice"
  run --revert --apply; ok $? "revert of the bindings run exits 0"
  [ "$(sha "$BF")" = "$ORIG_BIND" ]; ok $? "revert restored the keybindings byte for byte"
  [ "$(tree "$G")" = "$H1" ]; ok $? "revert restored the whole game folder to the state before that run"
  FIRST=$(ls "$B" | grep -v '^\.' | sort | head -1)
  run --revert "$FIRST" --apply; ok $? "revert of the first install exits 0"
  [ "$(tree "$G")" = "$H0" ]; ok $? "reverting the first install returns the game folder to its original state"
  [ -n "$(find "$B" -path '*N64HUD.lua' | head -1)" ]; ok $? "the removed addon folder is kept in the backups, not deleted"
  PSX="$PSWOW" run --apply; [ $? = 1 ] && grep -q "the game is running" "$T/out.txt"; ok $? "STOP when the game is running"
  PSX="$PSBAD" run --apply; [ $? = 1 ] && grep -q "cannot tell whether the game is running" "$T/out.txt"; ok $? "STOP when the process list cannot be read (fail closed)"
  mkdir -p "$B/.lock"; run --apply; [ $? = 1 ] && grep -q "another run holds" "$T/out.txt"; ok $? "STOP when another run holds the lock"; rmdir "$B/.lock"
  sleep 30 & LIVE=$!; mkdir -p "$B/.lock"; echo "$LIVE" > "$B/.lock/pid"; run --apply; [ $? = 1 ] && grep -q "going on now" "$T/out.txt"; ok $? "STOP when the lock's run is still going"; kill "$LIVE" 2>/dev/null; rm -f "$B/.lock/pid"
  echo 999999 > "$B/.lock/pid"; run; [ $? = 0 ] && [ -d "$B/.lock" ]; ok $? "a dry run leaves a lock alone"
  run --apply; [ $? = 0 ] && grep -q "taking it over" "$T/out.txt" && [ ! -e "$B/.lock" ]; ok $? "a lock left by a killed run is taken over, and released after"; run --revert --apply; ok $? "and that install is reverted"
  N64HUD_CORRUPT=1 run --apply; [ $? = 1 ] && grep -q "does not match its embedded SHA-256" "$T/out.txt"; ok $? "STOP when an embedded file fails its SHA-256"
  [ "$(tree "$G")" = "$H0" ]; ok $? "a corrupt payload wrote nothing"
  N64HUD_FAIL_AT=N64HUD.lua run --apply; [ $? = 1 ] && grep -q "rolled back" "$T/out.txt"; ok $? "a failed write stops the run"
  [ "$(tree "$G")" = "$H0" ]; ok $? "a failed write rolled back completely"
  mkdir -p "$T/vol/x"; N64HUD_BACKUP_DIR="$B" N64HUD_PS_CMD="$PSOK" N64HUD_VOLUMES_PREFIX="$T/vol/" /bin/bash "$SELF" --install-root "$T/vol/x" --apply > "$T/out.txt" 2>&1; [ $? = 1 ] && grep -q "external drive" "$T/out.txt"; ok $? "STOP on an external-drive root without --allow-volume"
  /bin/bash "$SELF" --bindings banana > /dev/null 2>&1; [ $? = 2 ]; ok $? "wrong arguments exit 2"
  printf '\n==== %d passed, %d failed ====\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ] && exit 0 || { echo "work folder kept: $T"; exit 1; }
fi

[ "$APPLY" -eq 1 ] || say "*** DRY RUN -- nothing will be written.  Re-run with --apply. ***"

# ---------------------------------------------------------------- list
if [ "$LIST" -eq 1 ]; then
  step "Backup runs in $BACKUP_BASE"
  [ -d "$BACKUP_BASE" ] || { say "   none"; exit 0; }
  ls "$BACKUP_BASE" | grep -v '^\.' | sort | while IFS= read -r r; do
    [ -f "$BACKUP_BASE/$r/manifest.tsv" ] || continue
    printf '   %s  %s\n' "$r" "$(head -1 "$BACKUP_BASE/$r/manifest.tsv")"
  done
  exit 0
fi

# ---------------------------------------------------------------- gates
step "Gate 1: is the game closed?"
PSOUT=$($PS_CMD 2>/dev/null) || PSOUT=""
NPS=$(printf '%s\n' "$PSOUT" | grep -c . || true)
[ "$NPS" -ge 50 ] || die "the process list returned $NPS lines, so I cannot tell whether the game is running. Not touching anything."
RUNNING=$(printf '%s\n' "$PSOUT" | grep -iE "$GAME_RE" || true)
if [ -n "$RUNNING" ]; then
  printf '%s\n' "$RUNNING" | cut -c1-120 | sed 's/^/   /'
  die "the game is running. Quit it fully: it rewrites its files at logout and would undo or corrupt this change."
fi
say "   closed ($NPS processes read)"

step "Gate 2: the game folder"
[ -n "$ROOT" ] || ROOT="$DEFAULT_ROOT"
case "$ROOT" in /*) ;; *) die "--install-root must be an absolute path (got '$ROOT')" ;; esac
ROOT="${ROOT%/}"
[ -d "$ROOT" ] || die "'$ROOT' is not a folder"
case "$ROOT/" in "$VOLUMES_PREFIX"*)
  [ "$ALLOW_VOLUME" -eq 1 ] || die "'$ROOT' is on an external drive. The game you play runs from $DEFAULT_ROOT. Add --allow-volume only if you mean that copy." ;;
esac
ADDONS="$ROOT/Interface/AddOns"
[ -d "$ADDONS" ] || die "'$ADDONS' does not exist: not a game folder"
[ -d "$ROOT/WTF" ] || die "'$ROOT/WTF' does not exist: not a game folder"
IFACE=$(grep -h '^## Interface:' "$ADDONS"/*/*.toc 2>/dev/null | grep -o '16001' | head -1 || true)
say "   $ROOT"
if [ -n "$IFACE" ]; then say "   other addons here declare Interface 16001: matches N64HUD"
else say "   WARNING: no addon here declares 16001; if N64HUD shows as out of date, tick 'Load out of date AddOns'"; fi

step "Gate 3: free space"
if [ "$APPLY" -eq 1 ]; then mkdir -p "$BACKUP_BASE" || die "cannot create $BACKUP_BASE"; fi
BK_PROBE="$BACKUP_BASE"; while [ ! -d "$BK_PROBE" ]; do BK_PROBE=$(dirname "$BK_PROBE"); done
for d in "$ROOT" "$BK_PROBE"; do
  kb=$(df -Pk "$d" 2>/dev/null | awk 'NR==2{print $4}')
  kb=${kb:-0}
  [ "$kb" -ge "$MIN_FREE_KB" ] || die "only ${kb} KB free on the drive holding $d (need $MIN_FREE_KB)"
  say "   $(( kb / 1024 )) MB free for $d"
done

step "Gate 4: one run at a time"
LOCK="$BACKUP_BASE/.lock"
if [ "$APPLY" -eq 1 ]; then
  take_lock "$LOCK"
  trap 'drop_lock "$LOCK"' EXIT
  say "   lock taken"
else
  say "   dry run: no lock needed"
fi

# ---------------------------------------------------------------- run folder
STAMP=$(date +%Y%m%dT%H%M%S)
RUN="$BACKUP_BASE/$STAMP"; n=0
while [ -e "$RUN" ]; do n=$((n+1)); RUN="$BACKUP_BASE/$STAMP.$n"; done
if [ "$APPLY" -eq 1 ]; then mkdir -p "$RUN/before" "$RUN/new" || die "cannot create $RUN"; fi
MAN="$RUN/manifest.tsv"

copy_verified() {  # src dst: copy beside dst, compare, atomic rename
  _tmp="$2.n64tmp.$$"
  cp -p "$1" "$_tmp" || return 1
  [ "${N64HUD_FAIL_AT:-}" = "$(basename "$2")" ] && return 1
  cmp -s "$1" "$_tmp" || return 1
  mv -f "$_tmp" "$2" || return 1
  cmp -s "$1" "$2"
}

tree_copy_verified() {  # src_dir dst_dir (dst must not exist)
  cp -Rp "$1" "$2" || return 1
  ( cd "$1" && find . -type f ) | sort > "$RUN/.a" || return 1
  ( cd "$2" && find . -type f ) | sort > "$RUN/.b" || return 1
  cmp -s "$RUN/.a" "$RUN/.b" || return 1
  while IFS= read -r f; do cmp -s "$1/$f" "$2/$f" || return 1; done < "$RUN/.a"
  return 0
}

# ---------------------------------------------------------------- revert
if [ "$REVERT" -eq 1 ]; then
  step "Revert"
  if [ "$REVERT_RUN" = "latest" ]; then
    SRC=$(ls "$BACKUP_BASE" 2>/dev/null | grep -v '^\.' | sort | while IFS= read -r r; do
            [ -f "$BACKUP_BASE/$r/manifest.tsv" ] && head -1 "$BACKUP_BASE/$r/manifest.tsv" | grep -q '^type install' && echo "$r"
          done | tail -1)
    [ -n "$SRC" ] || die "no install run with a manifest in $BACKUP_BASE"
  else
    SRC="$REVERT_RUN"
  fi
  SM="$BACKUP_BASE/$SRC/manifest.tsv"
  [ -f "$SM" ] || die "no manifest for run '$SRC' (see --list-backups)"
  grep -Fxq "root	$ROOT" "$SM" || die "run '$SRC' was made for another game folder"
  say "   undoing run $SRC: $(head -1 "$SM")"
  if [ "$APPLY" -eq 0 ]; then
    grep -E '^(addon|bindings)	' "$SM" | while IFS='	' read -r kind rel state h; do
      case "$kind" in bindings) rel="keybinding file" ;; esac
      printf '   [dry-run] would restore %s %s (%s before that run)\n' "$kind" "$rel" "$state"
    done
    say ""; say "Dry run complete. Re-run with --apply."; exit 0
  fi
  printf 'type revert of %s, %s\nroot\t%s\n' "$SRC" "$(date)" "$ROOT" > "$MAN"
  while IFS='	' read -r kind rel state h; do
    case "$kind" in
      addon)
        if [ -d "$ADDONS/N64HUD" ]; then
          mv "$ADDONS/N64HUD" "$RUN/before/N64HUD" || die "could not move the current N64HUD aside"
          printf 'addon\tN64HUD\tpresent\t-\n' >> "$MAN"
        else
          printf 'addon\tN64HUD\tabsent\t-\n' >> "$MAN"
        fi
        if [ "$state" = present ]; then
          tree_copy_verified "$BACKUP_BASE/$SRC/before/N64HUD" "$ADDONS/N64HUD" || die "restore of N64HUD failed; the state before this revert is in $RUN/before"
          say "   N64HUD restored to the version before run $SRC (verified)"
        else
          say "   N64HUD was not installed before run $SRC: moved into $RUN/before (not deleted)"
        fi ;;
      bindings)
        dst="$ROOT/WTF/$rel"
        if [ -f "$dst" ]; then mkdir -p "$RUN/before/$(dirname "$rel")"; cp -p "$dst" "$RUN/before/$rel" || die "backup before revert failed"; fi
        printf 'bindings\t%s\tpresent\t%s\n' "$rel" "$(sha "$dst")" >> "$MAN"
        copy_verified "$BACKUP_BASE/$SRC/before/$rel" "$dst" || die "restore of the keybinding file failed"
        [ "$(sha "$dst")" = "$h" ] || die "the restored keybinding file does not match its recorded SHA-256"
        say "   keybindings restored and verified" ;;
    esac
  done < "$SM"
  step "Revert complete. To undo it: --revert $(basename "$RUN") --apply"
  exit 0
fi

# ---------------------------------------------------------------- stage payload
step "Gate 5: embedded files"
STAGE="$RUN/new/N64HUD"
[ "$APPLY" -eq 1 ] || STAGE=$(mktemp -d "${TMPDIR:-/tmp}/n64hud-stage.XXXXXX")/N64HUD
mkdir -p "$STAGE/tests" || die "cannot create $STAGE"
payload_toc    > "$STAGE/N64HUD.toc"            || die "extract failed: toc"
payload_lua    > "$STAGE/N64HUD.lua"            || die "extract failed: lua"
payload_readme > "$STAGE/README.md"             || die "extract failed: readme"
payload_tests  > "$STAGE/tests/test_n64hud.lua" || die "extract failed: tests"
[ "${N64HUD_CORRUPT:-0}" = 1 ] && printf ' ' >> "$STAGE/N64HUD.lua"
for f in $PAYLOAD_FILES; do
  [ "$(sha "$STAGE/$f")" = "$(payload_sha "$f")" ] || die "$f does not match its embedded SHA-256: this installer file is damaged. Nothing was written."
done
say "   4 files extracted, each matches its SHA-256"

[ "$APPLY" -eq 1 ] && printf 'type install N64HUD %s%s, %s\nroot\t%s\n' "$VERSION" "${BINDINGS:+ + bindings $BINDINGS}" "$(date)" "$ROOT" > "$MAN"

# ---------------------------------------------------------------- addon
if [ "$ADDON" -eq 1 ]; then
  step "N64HUD $VERSION"
  TARGET="$ADDONS/N64HUD"
  if [ -d "$TARGET" ]; then
    say "   installed now: $(grep -h '^## Version' "$TARGET/N64HUD.toc" 2>/dev/null | head -1)"
    extra=$( (cd "$TARGET" && find . -type f | sed 's#^\./##' | sort) | while IFS= read -r f; do
               is_payload "$f" || echo "$f"; done)
    [ -n "$extra" ] && say "   kept as they are (not part of this version): $(echo $extra)"
  else
    say "   not installed yet"
  fi
  same=1; for f in $PAYLOAD_FILES; do [ "$(sha "$TARGET/$f" 2>/dev/null)" = "$(payload_sha "$f")" ] || same=0; done
  if [ "$same" -eq 1 ]; then
    say "   already identical to $VERSION: nothing to write"
  elif [ "$APPLY" -eq 0 ]; then
    say "   [dry-run] would back up the current folder, then write the 4 files"
  else
    if [ -d "$TARGET" ]; then
      tree_copy_verified "$TARGET" "$RUN/before/N64HUD" || die "backup of $TARGET failed; nothing was written"
      printf 'addon\tN64HUD\tpresent\t-\n' >> "$MAN"
      say "   backup verified: $RUN/before/N64HUD"
    else
      printf 'addon\tN64HUD\tabsent\t-\n' >> "$MAN"
    fi
    rollback_addon() {
      say "   write failed: rolling back"
      if [ -d "$RUN/before/N64HUD" ]; then
        mv "$TARGET" "$RUN/failed-N64HUD" 2>/dev/null
        tree_copy_verified "$RUN/before/N64HUD" "$TARGET" || die "ROLLBACK FAILED: your previous N64HUD is safe in $RUN/before/N64HUD"
      else
        mv "$TARGET" "$RUN/failed-N64HUD" 2>/dev/null
      fi
      find "$ADDONS" -name '*.n64tmp.*' -exec mv {} "$RUN/" \; 2>/dev/null
      die "the addon write failed and was rolled back. The game folder is as it was."
    }
    mkdir -p "$TARGET/tests" || rollback_addon
    for f in $PAYLOAD_FILES; do copy_verified "$STAGE/$f" "$TARGET/$f" || rollback_addon; done
    for f in $PAYLOAD_FILES; do [ "$(sha "$TARGET/$f")" = "$(payload_sha "$f")" ] || rollback_addon; done
    say "   installed and verified: 4 files"
  fi
fi

# ---------------------------------------------------------------- bindings (opt-in)
if [ -n "$BINDINGS" ]; then
  step "Keybindings: merge the N64 $BINDINGS keys"
  LIST_B=$(find "$ROOT/WTF/Account" -maxdepth 2 -name 'bindings-cache.wtf' 2>/dev/null | sort)
  NB=$(printf '%s\n' "$LIST_B" | grep -c . || true)
  [ "$NB" -eq 1 ] || die "found $NB account keybinding files (need exactly 1). Log in and out once if 0."
  BF="$LIST_B"; REL="${BF#"$ROOT"/WTF/}"
  REL_SHOW="Account/<your account>/bindings-cache.wtf"   # never print the account folder name
  NEWB="${RUN}/new/bindings-cache.wtf"; [ "$APPLY" -eq 1 ] || NEWB="$(dirname "$STAGE")/bindings-cache.wtf"
  if [ "$BINDINGS" = pvp ]; then payload_binds_pvp > "$NEWB.payload"; else payload_binds_pve > "$NEWB.payload"; fi
  [ "$(sha "$NEWB.payload")" = "$(payload_sha "binds_$BINDINGS")" ] || die "the $BINDINGS key list does not match its SHA-256"
  # merge: your lines stay in order; a key the layout uses is rebound in place; new keys are appended
  awk 'NR==FNR { if ($1=="bind") { k=$2; sub(/^bind [^ ]+ /,""); want[k]=$0; order[++n]=k } next }
       $1=="bind" && ($2 in want) { if (!($2 in done)) { print "bind " $2 " " want[$2]; done[$2]=1 } next }
       { print }
       END { for (i=1;i<=n;i++) if (!(order[i] in done)) print "bind " order[i] " " want[order[i]] }' \
       "$NEWB.payload" "$BF" > "$NEWB" || die "merge failed"
  awk 'NR==FNR { if ($1=="bind") { k=$2; sub(/^bind [^ ]+ /,""); old[k]=$0 } next }
       $1=="bind" { k=$2; sub(/^bind [^ ]+ /,"");
                    if (!(k in old)) printf "   + %s: %s\n", k, $0;
                    else if (old[k]!=$0) printf "   ! %s: %s -> %s   (yours, replaced)\n", k, old[k], $0 }' "$BF" "$NEWB"
  kept=$(awk 'NR==FNR{if($1=="bind")w[$2]=1;next} $1=="bind" && !($2 in w)' "$NEWB.payload" "$BF" | wc -l | tr -d ' ')
  say "   $kept of your other key lines stay as they are"
  dup=$(awk '$1=="bind"{print $2}' "$NEWB" | sort | uniq -d | head -3)
  [ -z "$dup" ] || die "merge produced a key bound twice ($dup); nothing written"
  if [ "$APPLY" -eq 0 ]; then
    say "   [dry-run] would back up $REL_SHOW and write the merged file"
  else
    mkdir -p "$RUN/before/$(dirname "$REL")"
    cp -p "$BF" "$RUN/before/$REL" && cmp -s "$BF" "$RUN/before/$REL" || die "backup of $REL_SHOW failed; nothing written"
    printf 'bindings\t%s\tpresent\t%s\n' "$REL" "$(sha "$BF")" >> "$MAN"
    copy_verified "$NEWB" "$BF" || { copy_verified "$RUN/before/$REL" "$BF"; die "keybinding write failed and was rolled back"; }
    say "   merged, written and verified (backup in $RUN/before)"
  fi
fi

step "Next"
if [ "$APPLY" -eq 1 ]; then
  say "   Launch the game. If N64HUD is missing at character select: AddOns > tick 'Load out of date AddOns'."
  say "   In game, pad connected and out of combat: /n64 setup   (asks for each button once; /n64 undo takes it all off)"
  say "   Undo this run:   bash \"$SELF\" --revert $(basename "$RUN") --apply"
else
  say "   Dry run complete. Re-run the same command with --apply."
fi
exit 0
