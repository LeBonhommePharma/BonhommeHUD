#!/bin/bash
# install_elvui_profile.sh - put a prepared ElvUI.lua (a HUD design built by hud/designs) in place, with a backup and a verified copy.
# Runs on macOS /bin/bash 3.2. Writes nothing unless --apply is given.
#
#   bash install_elvui_profile.sh --new FILE --live-sha SHA --new-sha SHA          dry run: every gate, no writes
#   bash install_elvui_profile.sh --new FILE --live-sha SHA --new-sha SHA --apply  install
#   bash install_elvui_profile.sh --list                                           backups made by this script
#   bash install_elvui_profile.sh --revert STAMP [--apply]                         put a backup back (itself backed up first)
#   bash install_elvui_profile.sh --selftest                                       fake game tree, injected faults
#
# Gates, in this order; any failure stops before the first write:
#   1 the game is closed: the process list is read (at least 50 lines) and holds no WoW process
#   2 the game folder is real and exactly one account folder holds bindings-cache.wtf
#   3 the live ElvUI.lua is the exact file the new one was built from (SHA-256)
#   4 the new file is the exact file that was verified (SHA-256)
#   5 at least 50 MB free on the game disk
#   6 no other run holds the lock; then gate 1 runs again right before the write
# Backup: ~/WoW-backups/ElvUI/<STAMP>/ElvUI.lua + manifest.tsv. A failed write puts the backup back and checks it.
# The account folder name is never printed or written.
# ====
set -u
SELF="$0"
ROOT="${BPLUS_ROOT:-/Applications/World of Warcraft/_forever_}"
BKROOT="${BPLUS_BACKUP_DIR:-$HOME/WoW-backups/ElvUI}"
PS_CMD="${BPLUS_PS_CMD:-ps -axo comm=}"        # overridable for --selftest only
# The game, in a process list: a program inside an .app bundle whose name starts with "World of Warcraft" or "Wow".
# Every installer of this repository holds this same line (tests/test_installers.sh checks it). A line that merely names
# the game folder in its arguments, like the state page watcher's or an editor's, is not the game (16 Dec 2026).
GAME_RE='\.app/Contents/MacOS/(World of Warcraft|Wow)'
MIN_FREE_KB=51200
LOCK="$BKROOT/.lock"

APPLY=0; NEW=""; LIVE_SHA=""; NEW_SHA=""; MODE="install"; REV=""
SVDIR=""; LIVE=""; HAVE_LOCK=0

say() { printf '%s\n' "$*"; }
die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,/^# ====/p' "$SELF" | sed '$d' | sed 's/^# \{0,1\}//'; }
sha() { shasum -a 256 "$1" 2>/dev/null | cut -c1-64; }

copy_verified() {  # src dst: copy beside dst, compare, rename over dst, compare again
  _t="$2.bplustmp.$$"
  cp -p "$1" "$_t" || { rm -f "$_t"; return 1; }
  if [ -n "${BPLUS_FAIL_AT:-}" ]; then   # --selftest fault injection: a glob on the destination path
    case "$2" in
      $BPLUS_FAIL_AT)
        if [ -z "${BPLUS_FAIL_ONCE:-}" ] || [ -e "$BPLUS_FAIL_ONCE" ]; then
          [ -n "${BPLUS_FAIL_ONCE:-}" ] && rm -f "$BPLUS_FAIL_ONCE"
          rm -f "$_t"; return 1
        fi ;;
    esac
  fi
  cmp -s "$1" "$_t" || { rm -f "$_t"; return 1; }
  mv -f "$_t" "$2" || { rm -f "$_t"; return 1; }
  cmp -s "$1" "$2"
}

new_backup_dir() {  # $1 = suffix ("" or "-before-revert"); sets BDIR to a fresh folder
  _base=$(date +%Y%m%dT%H%M%S)$1
  BDIR="$BKROOT/$_base"; _k=2
  while ! mkdir "$BDIR" 2>/dev/null; do
    [ "$_k" -le 9 ] || die "cannot create a backup folder under $BKROOT."
    BDIR="$BKROOT/$_base-$_k"; _k=$((_k + 1))
  done
}

release_lock() { [ "$HAVE_LOCK" -eq 1 ] && rmdir "$LOCK" 2>/dev/null; HAVE_LOCK=0; }

take_lock() {
  mkdir -p "$BKROOT" || die "cannot create the backup folder $BKROOT."
  mkdir "$LOCK" 2>/dev/null || die "another run holds $LOCK. If none is running, remove that empty folder by hand."
  HAVE_LOCK=1
  trap release_lock EXIT
}

gate_game() {
  _out=$($PS_CMD 2>/dev/null) || _out=""
  _n=$(printf '%s\n' "$_out" | grep -c . || true)
  [ "$_n" -ge 50 ] 2>/dev/null || die "the process list returned $_n lines, so I cannot tell whether the game is running."
  if printf '%s\n' "$_out" | grep -qiE "$GAME_RE"; then
    die "the game is running. Quit it fully (Cmd-Q), wait for it to close, then run this again."
  fi
}

find_live() {
  [ -d "$ROOT/WTF/Account" ] && [ -d "$ROOT/Interface/AddOns" ] || die "not a game folder: $ROOT"
  _n=0; _hit=""
  for _f in "$ROOT"/WTF/Account/*/bindings-cache.wtf; do
    [ -f "$_f" ] || continue
    _n=$((_n + 1)); _hit="$_f"
  done
  [ "$_n" -eq 1 ] || die "expected exactly one account folder holding bindings-cache.wtf, found $_n."
  SVDIR="$(dirname "$_hit")/SavedVariables"
  LIVE="$SVDIR/ElvUI.lua"
  [ -d "$SVDIR" ] || die "the SavedVariables folder is missing."
  [ -f "$LIVE" ] || die "ElvUI.lua is missing from SavedVariables."
}

gate_free() {
  _kb=$(df -k "$SVDIR" 2>/dev/null | awk 'NR==2 {print $4}')
  _kb=${_kb:-0}
  [ "$_kb" -ge "$MIN_FREE_KB" ] 2>/dev/null || die "less than 50 MB free on the game disk."
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)    APPLY=1 ;;
    --new)      [ $# -ge 2 ] || die "--new needs a file"; NEW="$2"; shift ;;
    --live-sha) [ $# -ge 2 ] || die "--live-sha needs a SHA-256"; LIVE_SHA="$2"; shift ;;
    --new-sha)  [ $# -ge 2 ] || die "--new-sha needs a SHA-256"; NEW_SHA="$2"; shift ;;
    --revert)   [ $# -ge 2 ] || die "--revert needs a backup stamp (see --list)"; MODE="revert"; REV="$2"; shift ;;
    --list)     MODE="list" ;;
    --selftest) MODE="selftest" ;;
    -h|--help)  usage; exit 0 ;;
    *)          die "unknown option $1 (see --help)" ;;
  esac
  shift
done

do_install() {
  [ -n "$NEW" ] && [ -n "$LIVE_SHA" ] && [ -n "$NEW_SHA" ] || die "need --new FILE --live-sha SHA --new-sha SHA."
  [ "${#LIVE_SHA}" -eq 64 ] && [ "${#NEW_SHA}" -eq 64 ] || die "a SHA-256 must be 64 hex characters."
  [ -f "$NEW" ] || die "the new file is not there: $NEW"
  say "Gate 1: is the game closed?"; gate_game; say "   closed"
  say "Gate 2: the game folder"; find_live; say "   Account/<your account>/SavedVariables/ElvUI.lua"
  [ "$NEW" -ef "$LIVE" ] && die "the new file is the live file."
  say "Gate 3: the live file is the one the new file was built from"
  _ls=$(sha "$LIVE")
  [ "$_ls" = "$LIVE_SHA" ] || die "ElvUI.lua changed since the build (now ${_ls:0:16}, built on ${LIVE_SHA:0:16}). It must be rebuilt on the current file."
  say "   ${_ls:0:16} as expected"
  say "Gate 4: the new file is the verified one"
  _ns=$(sha "$NEW")
  [ "$_ns" = "$NEW_SHA" ] || die "the new file is ${_ns:0:16}, not the verified ${NEW_SHA:0:16}."
  say "   ${_ns:0:16} as expected"
  say "Gate 5: free space"; gate_free; say "   ok"
  if [ "$APPLY" -ne 1 ]; then
    say "Dry run: every gate passes. Nothing was written. Add --apply to install."
    exit 0
  fi
  take_lock
  gate_game
  new_backup_dir ""
  _b="$BDIR"; _stamp=$(basename "$BDIR")
  copy_verified "$LIVE" "$_b/ElvUI.lua" || die "the backup copy failed. Nothing in the game folder was changed."
  [ "$(sha "$_b/ElvUI.lua")" = "$_ls" ] || die "the backup does not match the live file. Nothing in the game folder was changed."
  printf 'file\tsha256\tbytes\nAccount/<this account>/SavedVariables/ElvUI.lua\t%s\t%s\n' "$_ls" "$(wc -c < "$LIVE" | tr -d ' ')" > "$_b/manifest.tsv"
  say "Backup: $_b/ElvUI.lua"
  if copy_verified "$NEW" "$LIVE" && [ "$(sha "$LIVE")" = "$NEW_SHA" ]; then
    say "INSTALLED: ElvUI.lua is now ${NEW_SHA:0:16}."
    say "Revert: /bin/bash \"$SELF\" --revert $_stamp --apply"
    exit 0
  fi
  if copy_verified "$_b/ElvUI.lua" "$LIVE" && [ "$(sha "$LIVE")" = "$_ls" ]; then
    die "the write failed; the original ElvUI.lua is back in place and verified."
  fi
  printf 'ALARM: the write failed and the restore did not verify. Your original is at %s\n' "$_b/ElvUI.lua" >&2
  exit 3
}

do_revert() {
  case "$REV" in *[!0-9A-Za-z-]*|"") die "a backup stamp looks like 20261123T091500 (see --list)." ;; esac
  _src="$BKROOT/$REV/ElvUI.lua"
  [ -f "$_src" ] || die "no backup $REV in $BKROOT."
  say "Gate 1: is the game closed?"; gate_game; say "   closed"
  say "Gate 2: the game folder"; find_live; say "   Account/<your account>/SavedVariables/ElvUI.lua"
  gate_free
  _want=$(sha "$_src")
  if [ "$APPLY" -ne 1 ]; then
    say "Dry run: would put back backup $REV (${_want:0:16}). Nothing was written. Add --apply."
    exit 0
  fi
  take_lock
  gate_game
  new_backup_dir "-before-revert"
  _b="$BDIR"
  _ls=$(sha "$LIVE")
  copy_verified "$LIVE" "$_b/ElvUI.lua" || die "the backup copy failed. Nothing in the game folder was changed."
  [ "$(sha "$_b/ElvUI.lua")" = "$_ls" ] || die "the backup does not match the live file. Nothing in the game folder was changed."
  if copy_verified "$_src" "$LIVE" && [ "$(sha "$LIVE")" = "$_want" ]; then
    say "REVERTED to backup $REV (${_want:0:16}). What was live is kept at $_b/ElvUI.lua"
    exit 0
  fi
  if copy_verified "$_b/ElvUI.lua" "$LIVE" && [ "$(sha "$LIVE")" = "$_ls" ]; then
    die "the revert failed; the file that was live is back in place and verified."
  fi
  printf 'ALARM: the revert failed and the restore did not verify. The file that was live is at %s\n' "$_b/ElvUI.lua" >&2
  exit 3
}

do_list() {
  [ -d "$BKROOT" ] || { say "No backups yet ($BKROOT does not exist)."; exit 0; }
  for _d in "$BKROOT"/*/; do
    [ -f "${_d}ElvUI.lua" ] || continue
    say "$(basename "$_d")  $(sha "${_d}ElvUI.lua" | cut -c1-16)"
  done
  exit 0
}

do_selftest() {
  T=$(mktemp -d "${TMPDIR:-/tmp}/bplus-selftest.XXXXXX") || die "mktemp failed"
  G="$T/game"; BK="$T/bk"; PASS=0; FAIL=0
  mkdir -p "$G/WTF/Account/ACCSECRET1/SavedVariables" "$G/Interface/AddOns"
  : > "$G/WTF/Account/ACCSECRET1/bindings-cache.wtf"
  LV="$G/WTF/Account/ACCSECRET1/SavedVariables/ElvUI.lua"
  printf 'ElvDB = { old = 1 }\r\n' > "$LV"; cp -p "$LV" "$T/orig.lua"
  printf 'ElvDB = { new = 2 }\r\n' > "$T/new.lua"
  _i=0; : > "$T/ps_ok"; while [ "$_i" -lt 60 ]; do say "/usr/libexec/fake$_i" >> "$T/ps_ok"; _i=$((_i + 1)); done
  cp "$T/ps_ok" "$T/ps_wow"; say "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/World of Warcraft" >> "$T/ps_wow"
  cp "$T/ps_ok" "$T/ps_voice"; say "/Applications/X/World of Warcraft.app/Contents/Helpers/WowVoiceProxy.app/Contents/MacOS/WowVoiceProxy" >> "$T/ps_voice"
  printf '/sbin/launchd\n/usr/sbin/a\n' > "$T/ps_short"
  OS=$(sha "$LV"); NS=$(sha "$T/new.lua")
  ok() { if [ "$1" -eq 0 ]; then PASS=$((PASS + 1)); say "  ok   $2"; else FAIL=$((FAIL + 1)); say "  FAIL $2"; fi; }
  run() { _ps="$1"; shift; BPLUS_ROOT="$G" BPLUS_BACKUP_DIR="$BK" BPLUS_PS_CMD="cat $T/$_ps" /bin/bash "$SELF" "$@" > "$T/out" 2>&1; }
  same() { cmp -s "$1" "$2"; }
  run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS"
  _r=$?; [ $_r -eq 0 ] && same "$LV" "$T/orig.lua" && [ ! -e "$BK" ]; ok $? "dry run passes every gate and writes nothing (no backup folder made)"
  run ps_wow --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "the game is running" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when the game is running"
  run ps_voice --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "the game is running" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when only the game's voice helper is listed"
  run ps_short --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "cannot tell" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when the process list cannot be read (fail closed)"
  run ps_ok --new "$T/new.lua" --live-sha "$NS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "changed since the build" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when the live file is not the one built on"
  run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$OS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "not the verified" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when the new file is not the verified one"
  mkdir -p "$G/WTF/Account/ACCSECRET2"; : > "$G/WTF/Account/ACCSECRET2/bindings-cache.wtf"
  run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "exactly one account folder" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when two account folders hold bindings-cache.wtf"
  rm -f "$G/WTF/Account/ACCSECRET2/bindings-cache.wtf"; rmdir "$G/WTF/Account/ACCSECRET2"
  mkdir -p "$BK/.lock"
  run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "another run holds" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "STOP when another run holds the lock"
  rmdir "$BK/.lock"
  BPLUS_FAIL_AT='*[0-9]/ElvUI.lua' run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "backup copy failed" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "injected fault at the backup copy: STOP, live file untouched"
  : > "$T/once"
  BPLUS_FAIL_AT='*/SavedVariables/ElvUI.lua' BPLUS_FAIL_ONCE="$T/once" run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 1 ] && grep -q "back in place and verified" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "injected fault at the write: original put back and verified"
  BPLUS_FAIL_AT='*/SavedVariables/ElvUI.lua' run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; [ $_r -eq 3 ] && grep -q "ALARM" "$T/out" && same "$LV" "$T/orig.lua"; ok $? "write and restore both fail: ALARM, exit 3, backup path printed"
  rm -rf "$BK"; mkdir -p "$BK"
  run ps_ok --new "$T/new.lua" --live-sha "$OS" --new-sha "$NS" --apply
  _r=$?; _st=$(sed -n 's/.*--revert \([0-9A-Za-z-]*\) --apply.*/\1/p' "$T/out")
  [ $_r -eq 0 ] && same "$LV" "$T/new.lua" && [ -n "$_st" ] && same "$BK/$_st/ElvUI.lua" "$T/orig.lua" && [ -f "$BK/$_st/manifest.tsv" ]; ok $? "install: live = new file, backup = original, manifest written"
  ! grep -q ACCSECRET "$T/out" && ! grep -rq ACCSECRET "$BK"; ok $? "the account folder name is never printed or written"
  [ ! -e "$BK/.lock" ]; ok $? "the lock is released after the run"
  ls "$G/WTF/Account/ACCSECRET1/SavedVariables" | grep -q bplustmp; [ $? -ne 0 ]; ok $? "no temporary file left in SavedVariables"
  sleep 1
  run ps_wow --revert "$_st" --apply
  _r=$?; [ $_r -eq 1 ] && same "$LV" "$T/new.lua"; ok $? "revert STOPs when the game is running"
  run ps_ok --revert "$_st"
  _r=$?; [ $_r -eq 0 ] && same "$LV" "$T/new.lua"; ok $? "revert dry run writes nothing"
  run ps_ok --revert "$_st" --apply
  _r=$?; _pre=$(ls "$BK" | grep before-revert | head -1)
  [ $_r -eq 0 ] && same "$LV" "$T/orig.lua" && [ -n "$_pre" ] && same "$BK/$_pre/ElvUI.lua" "$T/new.lua"; ok $? "revert: original back, the replaced file kept"
  run ps_ok --revert '../x' --apply
  _r=$?; [ $_r -eq 1 ] && same "$LV" "$T/orig.lua"; ok $? "revert refuses a stamp that is not a backup name"
  say "selftest: $PASS passed, $FAIL failed"
  rm -rf "$T"
  [ "$FAIL" -eq 0 ]
}

case "$MODE" in
  install)  do_install ;;
  revert)   do_revert ;;
  list)     do_list ;;
  selftest) do_selftest; exit $? ;;
esac
