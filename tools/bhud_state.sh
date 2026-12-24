#!/bin/bash
# bhud_state.sh - BonhommeHUD's state record on the Mac: turn the game's saved file into the page a Claude session
# reads, by hand, or by itself each time the game writes its saved files.
# Runs on macOS /bin/bash 3.2. Reads the game folder; writes only in ~/WoW-backups/state and, for the watcher, one
# file in ~/Library/LaunchAgents. Deletes nothing but that one file, on unwatch. Never prints an account, realm or
# character name. The game may be running: nothing is written in its folder, and it only writes its saved files when
# you log out or type /reload.
#
#   bash tools/bhud_state.sh                   read the saved file now and write the pages
#   bash tools/bhud_state.sh status            when the game wrote its file, how old the pages are, watcher on or off
#   bash tools/bhud_state.sh watch             dry run: says what turning the watcher on would do
#   bash tools/bhud_state.sh watch --apply     turn the watcher on
#   bash tools/bhud_state.sh unwatch           dry run
#   bash tools/bhud_state.sh unwatch --apply   turn it off and remove its one file (the pages and the tool's copy stay)
#   bash tools/bhud_state.sh selftest          fake game, fake launchd, injected faults
#
# The pages: ~/WoW-backups/state/bonhomme-state.md (for reading) and bonhomme-state.json.txt (the record whole).
#
# The watcher is one per-user launchd agent, com.lebonhommepharma.bhud-state. It runs a copy of tools/bhud_state.py,
# kept in ~/WoW-backups/state/bin, when the game's SavedVariables folder changes (the game writes there when you log
# out or type /reload) and once every 30 minutes in case that signal was missed. A run that finds nothing new says
# nothing and writes nothing. It runs as you, needs no password, opens no network connection, and writes only the
# two pages and one line in ~/WoW-backups/state/last-run.txt.
# ====
set -u
SELF="$0"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="${BHS_ROOT:-/Applications/World of Warcraft/_forever_}"
OUT="${BHS_OUT:-$HOME/WoW-backups/state}"
AGENTS="${BHS_AGENTS:-$HOME/Library/LaunchAgents}"
LAUNCHCTL="${BHS_LAUNCHCTL:-launchctl}"       # overridable for selftest only
TOOL="$HERE/bhud_state.py"
LABEL="com.lebonhommepharma.bhud-state"
PLIST="$AGENTS/$LABEL.plist"
PY=""

say() { printf '%s\n' "$*"; }
die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,/^# ====/p' "$SELF" | sed '$d' | sed 's/^# \{0,1\}//'; }

# a python3 that really runs: on a Mac without the developer tools /usr/bin/python3 only opens an install dialog
find_python() {
  for _p in "${BHS_PYTHON:-}" /usr/bin/python3 "$(command -v python3 2>/dev/null)"; do
    [ -n "$_p" ] && [ -x "$_p" ] || continue
    if "$_p" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 6) else 1)' >/dev/null 2>&1; then PY="$_p"; return 0; fi
  done
  die "no python3 that runs was found (tried /usr/bin/python3 and the one on your PATH)."
}

gate_tool() { [ -f "$TOOL" ] || die "bhud_state.py is not beside this script."; }

# how many account folders hold a SavedVariables folder; their names are never printed
count_accounts() {
  _n=0
  for _d in "$ROOT"/WTF/Account/*/SavedVariables; do [ -d "$_d" ] && _n=$((_n + 1)); done
  printf '%s' "$_n"
}

xml() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }

write_plist() {  # $1: where to write it
  {
    printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>'
    printf '%s\n' '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    printf '%s\n' '<plist version="1.0">' '<dict>'
    printf '\t<key>Label</key>\n\t<string>%s</string>\n' "$LABEL"
    printf '\t<key>ProgramArguments</key>\n\t<array>\n'
    for _a in "$PY" -I -B "$OUT/bin/bhud_state.py" --if-newer --find "$ROOT" "$OUT"; do printf '\t\t<string>%s</string>\n' "$(xml "$_a")"; done
    printf '\t</array>\n\t<key>WatchPaths</key>\n\t<array>\n'
    for _d in "$ROOT"/WTF/Account/*/SavedVariables; do [ -d "$_d" ] && printf '\t\t<string>%s</string>\n' "$(xml "$_d")"; done
    printf '\t</array>\n'
    printf '\t<key>StartInterval</key>\n\t<integer>1800</integer>\n'
    printf '\t<key>RunAtLoad</key>\n\t<true/>\n'
    printf '\t<key>ProcessType</key>\n\t<string>Background</string>\n'
    printf '\t<key>LowPriorityIO</key>\n\t<true/>\n'
    printf '\t<key>Nice</key>\n\t<integer>10</integer>\n'
    printf '\t<key>StandardOutPath</key>\n\t<string>/dev/null</string>\n'
    printf '\t<key>StandardErrorPath</key>\n\t<string>/dev/null</string>\n'
    printf '%s\n' '</dict>' '</plist>'
  } > "$1"
}

watcher_state() {
  if [ ! -f "$PLIST" ]; then say "watcher: off (no agent file)"; return 0; fi
  if $LAUNCHCTL print "gui/$(id -u)/$LABEL" >/dev/null 2>&1; then say "watcher: on (launchd has it loaded)"
  else say "watcher: its file is there but launchd has not loaded it (bash tools/bhud_state.sh watch --apply loads it)"; fi
}

cmd_export() {
  gate_tool; find_python
  "$PY" -I -B "$TOOL" --find "$ROOT" "$OUT"
}

cmd_status() {
  gate_tool; find_python
  "$PY" -I -B "$TOOL" --status "$ROOT" "$OUT"
  watcher_state
}

cmd_watch() {
  gate_tool; find_python
  [ -d "$ROOT/WTF/Account" ] || die "not a game folder: no WTF/Account under the game folder."
  _n=$(count_accounts)
  [ "$_n" -ge 1 ] || die "no account folder with saved files yet: log in to the game once first."
  say "The watcher would be one launchd agent of your own user, $LABEL:"
  say "  runs      $PY, a copy of bhud_state.py kept in the state folder's bin"
  say "  when      the game's SavedVariables folder changes ($_n account folder(s) watched), at login, and every 30 minutes"
  say "  reads     the game's saved BonhommeHUD.lua"
  say "  writes    bonhomme-state.md, bonhomme-state.json.txt and last-run.txt in the state folder under WoW-backups"
  say "  network   none.  password: none.  Turn it off with: bash tools/bhud_state.sh unwatch --apply"
  if [ "${1:-}" != "--apply" ]; then say "DRY RUN: nothing was installed. Add --apply to turn it on."; return 0; fi
  mkdir -p "$OUT/bin" "$AGENTS" || die "could not create the state folder or the LaunchAgents folder."
  cp "$TOOL" "$OUT/bin/bhud_state.py.new" && cmp -s "$TOOL" "$OUT/bin/bhud_state.py.new" && mv -f "$OUT/bin/bhud_state.py.new" "$OUT/bin/bhud_state.py" \
    || { rm -f "$OUT/bin/bhud_state.py.new"; die "could not copy the tool into the state folder. Nothing was turned on."; }
  "$PY" -I -B "$OUT/bin/bhud_state.py" --selftest >/dev/null 2>&1 || die "the copied tool fails its own self-test here. Nothing was turned on."
  write_plist "$PLIST.new" || { rm -f "$PLIST.new"; die "could not write the agent file. Nothing was turned on."; }
  grep -q '<string>--if-newer</string>' "$PLIST.new" && grep -q 'SavedVariables</string>' "$PLIST.new" \
    || { rm -f "$PLIST.new"; die "the agent file came out wrong. Nothing was turned on."; }
  $LAUNCHCTL bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1     # an earlier copy, if any; not having one is fine
  mv -f "$PLIST.new" "$PLIST" || die "could not put the agent file in place."
  if ! $LAUNCHCTL bootstrap "gui/$(id -u)" "$PLIST" >/dev/null 2>&1; then
    $LAUNCHCTL load -w "$PLIST" >/dev/null 2>&1 || { rm -f "$PLIST"; die "launchd refused the agent. Its file was removed again; nothing is running."; }
  fi
  say "DONE: the watcher is on."
  "$PY" -I -B "$OUT/bin/bhud_state.py" --find "$ROOT" "$OUT" || true
  watcher_state
}

cmd_unwatch() {
  if [ ! -f "$PLIST" ]; then say "the watcher is not installed: nothing to do."; return 0; fi
  say "Would stop the launchd agent $LABEL and remove its one file from LaunchAgents. The pages and the tool's copy stay."
  if [ "${1:-}" != "--apply" ]; then say "DRY RUN: nothing was changed. Add --apply to turn it off."; return 0; fi
  $LAUNCHCTL bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1 || $LAUNCHCTL unload -w "$PLIST" >/dev/null 2>&1
  rm -f "$PLIST" || die "could not remove the agent file."
  say "DONE: the watcher is off."
}

cmd_selftest() {
  T=$(mktemp -d "${TMPDIR:-/tmp}/bhs-selftest.XXXXXX") || die "mktemp failed"
  PASS=0; FAIL=0
  ok() { if [ "$1" -eq 0 ]; then PASS=$((PASS + 1)); say "  ok   $2"; else FAIL=$((FAIL + 1)); say "  FAIL $2"; fi; }
  G="$T/World of Warcraft/_forever_"; SV="$G/WTF/Account/ACCSECRET1 & Co/SavedVariables"
  mkdir -p "$SV" "$T/home"
  # a fake launchctl that records what it was asked and keeps a loaded flag
  cat > "$T/launchctl" <<'FAKE'
#!/bin/bash
echo "$*" >> "$FAKE_LOG"
case "$1" in
  bootstrap) [ -n "${FAKE_REFUSE:-}" ] && exit 5; touch "$FAKE_LOG.loaded"; exit 0 ;;
  load)      [ -n "${FAKE_REFUSE:-}" ] && exit 5; touch "$FAKE_LOG.loaded"; exit 0 ;;
  bootout|unload) rm -f "$FAKE_LOG.loaded"; exit 0 ;;
  print)     [ -f "$FAKE_LOG.loaded" ]; exit $? ;;
esac
exit 0
FAKE
  chmod +x "$T/launchctl"
  run() { BHS_ROOT="$G" BHS_OUT="$T/home/WoW-backups/state" BHS_AGENTS="$T/home/Library/LaunchAgents" BHS_LAUNCHCTL="$T/launchctl" FAKE_LOG="$T/log" bash "$SELF" "$@" > "$T/out" 2>&1; }
  P="$T/home/Library/LaunchAgents/$LABEL.plist"

  run; [ $? -eq 1 ] && grep -q "log in once" "$T/out" && [ ! -e "$T/home/WoW-backups/state/bonhomme-state.md" ]; ok $? "no saved file yet: says to log in once, writes no page"
  printf '%s = {\n' "BonhommeHUDState" > "$SV/BonhommeHUD.lua"     # not written out whole: this script must not read as a saved file
  cat >> "$SV/BonhommeHUD.lua" <<'SAVED'
	["schema"] = 1, ["addon"] = "1.10.0",
	["characters"] = { ["Aaa Bbb"] = { ["name"] = "Aaa Bbb", ["surname"] = "Bbb", ["level"] = 24, ["money"] = 153075, ["updated"] = "2026-12-14T00:01:40Z", ["updatedEpoch"] = 1797206500 } },
}
SAVED
  run; [ $? -eq 0 ] && [ -s "$T/home/WoW-backups/state/bonhomme-state.md" ] && [ -s "$T/home/WoW-backups/state/bonhomme-state.json.txt" ]; ok $? "with a saved file: the two pages are written"
  ! grep -rq "ACCSECRET1" "$T/out" "$T/home/WoW-backups/state"; ok $? "the account folder's name is neither printed nor written into a page"
  run status; [ $? -eq 0 ] && grep -q "state record in it: 1 character" "$T/out" && grep -q "watcher: off" "$T/out"; ok $? "status: what the game file holds, and that the watcher is off"
  run watch; [ $? -eq 0 ] && grep -q "DRY RUN" "$T/out" && [ ! -e "$P" ] && [ ! -e "$T/log" ] && [ ! -e "$T/home/WoW-backups/state/bin" ]; ok $? "watch without --apply installs nothing and calls launchd for nothing"
  grep -q "network   none" "$T/out" && grep -q "every 30 minutes" "$T/out"; ok $? "the dry run says what it runs, when, what it reads and writes"
  run watch --apply; [ $? -eq 0 ] && [ -f "$P" ] && grep -q "bootstrap" "$T/log" && grep -q "watcher: on" "$T/out"; ok $? "watch --apply: the agent file is in place and launchd was asked to load it"
  cmp -s "$TOOL" "$T/home/WoW-backups/state/bin/bhud_state.py"; ok $? "it runs a byte-identical copy of the tool, outside the repository"
  grep -q "<string>--if-newer</string>" "$P" && grep -q "<integer>1800</integer>" "$P" && grep -q "ACCSECRET1 &amp; Co/SavedVariables</string>" "$P"; ok $? "the agent: silent when nothing is new, every 30 minutes, the saved-files folder watched (its name XML-safe)"
  if command -v plutil >/dev/null 2>&1; then plutil -lint "$P" >/dev/null 2>&1; else python3 -c 'import plistlib,sys; d=plistlib.load(open(sys.argv[1],"rb")); assert d["Label"] and len(d["ProgramArguments"])==8 and d["WatchPaths"]' "$P"; fi; ok $? "the agent file is a well-formed property list"
  ! grep -q "KeepAlive\|Sockets\|UserName\|RootDirectory" "$P"; ok $? "it is not kept alive, opens no socket and runs as nobody else"
  run status; grep -q "watcher: on" "$T/out"; ok $? "status then says the watcher is on"
  run watch --apply; [ $? -eq 0 ] && [ "$(grep -c bootstrap "$T/log")" -eq 2 ] && [ "$(ls "$T/home/Library/LaunchAgents" | wc -l | tr -d ' ')" -eq 1 ]; ok $? "turning it on twice leaves one agent file"
  run unwatch; [ $? -eq 0 ] && grep -q "DRY RUN" "$T/out" && [ -f "$P" ]; ok $? "unwatch without --apply changes nothing"
  run unwatch --apply; [ $? -eq 0 ] && [ ! -e "$P" ] && [ -s "$T/home/WoW-backups/state/bonhomme-state.md" ] && [ -f "$T/home/WoW-backups/state/bin/bhud_state.py" ]; ok $? "unwatch --apply removes the agent file only; the pages and the copy stay"
  run unwatch --apply; [ $? -eq 0 ] && grep -q "not installed" "$T/out"; ok $? "unwatch when it is off says so"
  FAKE_REFUSE=1 run watch --apply; [ $? -eq 1 ] && [ ! -e "$P" ] && grep -q "launchd refused" "$T/out"; ok $? "launchd refuses: the agent file is removed again and it says nothing is running"
  mv "$G/WTF" "$G/WTF.away"; run watch --apply; [ $? -eq 1 ] && [ ! -e "$P" ]; ok $? "no game folder: STOP, nothing installed"; mv "$G/WTF.away" "$G/WTF"
  [ -z "$(find "$G" -newer "$T/launchctl" -type f ! -name BonhommeHUD.lua 2>/dev/null)" ]; ok $? "nothing was written in the game folder"
  rm -rf "$T"
  say "selftest: $PASS passed, $FAIL failed"
  [ "$FAIL" -eq 0 ]
}

case "${1:-export}" in
  export) cmd_export; exit $? ;;
  status) cmd_status; exit $? ;;
  watch) cmd_watch "${2:-}"; exit $? ;;
  unwatch) cmd_unwatch "${2:-}"; exit $? ;;
  selftest) cmd_selftest; exit $? ;;
  -h|--help|help) usage; exit 0 ;;
  *) usage; exit 2 ;;
esac
