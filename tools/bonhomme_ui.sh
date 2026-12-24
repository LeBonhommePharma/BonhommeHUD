#!/bin/bash
# bonhomme_ui.sh - save and restore the whole Bonhomme interface state of WoW: Forever, exactly as you left it.
# Runs on macOS /bin/bash 3.2. The game must be closed: it writes its settings when it quits.
#
#   bash bonhomme_ui.sh save [label]              snapshot: every addon's saved file, ElvUI profiles, key bindings,
#                                                 macros, per-character settings, client settings (Config.wtf)
#   bash bonhomme_ui.sh status                    what changed on disk since the last snapshot (file kinds, counts)
#   bash bonhomme_ui.sh list                      snapshots, newest last
#   bash bonhomme_ui.sh restore [STAMP|latest]    dry run: says what it would put back
#   bash bonhomme_ui.sh restore [STAMP|latest] --apply
#                                                 put a snapshot back; what is on disk is snapshotted first
#   bash bonhomme_ui.sh selftest                  fake game tree, injected faults
#
# Snapshots: ~/WoW-backups/UI/<STAMP>[-label]/ with Config.wtf, Account/ (a copy of the account folder in use) and
# manifest.sha256. Each snapshot is checked against its manifest when made and before it is restored.
# Restore copies files back over the ones on disk; it deletes nothing. Account, realm and character names are never
# printed: only file kinds (ElvUI.lua, AddOns.txt ...) and counts.
# ====
set -u
SELF="$0"
ROOT="${BUI_ROOT:-/Applications/World of Warcraft/_forever_}"
SNAPROOT="${BUI_SNAP_DIR:-$HOME/WoW-backups/UI}"
PS_CMD="${BUI_PS_CMD:-ps -axo comm=}"        # overridable for selftest only
MIN_FREE_KB=204800
ACC=""

say() { printf '%s\n' "$*"; }
die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,/^# ====/p' "$SELF" | sed '$d' | sed 's/^# \{0,1\}//'; }

sha_of() {  # sha256 of a file, macOS shasum or GNU sha256sum
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | cut -c1-64; else sha256sum "$1" | cut -c1-64; fi
}

gate_game() {
  _out=$($PS_CMD 2>/dev/null) || _out=""
  _n=$(printf '%s\n' "$_out" | grep -c . || true)
  [ "$_n" -ge 50 ] 2>/dev/null || die "the process list returned $_n lines, so I cannot tell whether the game is running."
  if printf '%s\n' "$_out" | grep -qiE 'World of Warcraft|/Wow\.app/|WowClassic|WowVoiceProxy'; then
    die "the game is running. Quit it fully (Cmd-Q): it writes your settings when it quits."
  fi
}

find_account() {
  [ -d "$ROOT/WTF/Account" ] || die "not a game folder: $ROOT"
  _n=0; _hit=""
  for _f in "$ROOT"/WTF/Account/*/bindings-cache.wtf; do
    [ -f "$_f" ] || continue
    _n=$((_n + 1)); _hit="$_f"
  done
  [ "$_n" -eq 1 ] || die "expected exactly one account folder holding bindings-cache.wtf, found $_n."
  ACC=$(dirname "$_hit")
}

gate_free() {
  mkdir -p "$SNAPROOT" || die "cannot create $SNAPROOT"
  _kb=$(df -k "$SNAPROOT" 2>/dev/null | awk 'NR==2 {print $4}')
  _kb=${_kb:-0}
  [ "$_kb" -ge "$MIN_FREE_KB" ] 2>/dev/null || die "less than 200 MB free where snapshots are kept."
}

# manifest of a tree laid out as Config.wtf + Account/...; relative paths, sorted
write_manifest() {  # $1 = folder holding Config.wtf and Account/
  ( cd "$1" && find Account Config.wtf -type f ! -name '.DS_Store' -print | LC_ALL=C sort | while IFS= read -r _p; do
      printf '%s  %s\n' "$(sha_of "$_p")" "$_p"
    done ) > "$1/manifest.sha256.tmp" && mv -f "$1/manifest.sha256.tmp" "$1/manifest.sha256"
}

# counts lines of a manifest whose file in folder $2 (or the live game, when $2 is "live") differs or is missing
check_against() {  # $1 = manifest, $2 = folder or "live"; prints "<bad> <total>"
  _bad=0; _tot=0
  while IFS= read -r _l; do
    _h=${_l:0:64}; _p=${_l:66}
    _tot=$((_tot + 1))
    if [ "$2" = "live" ]; then
      case "$_p" in
        Config.wtf) _f="$ROOT/WTF/Config.wtf" ;;
        Account/*)  _f="$ACC/${_p#Account/}" ;;
        *)          _f="" ;;
      esac
    else
      _f="$2/$_p"
    fi
    if [ -z "$_f" ] || [ ! -f "$_f" ] || [ "$(sha_of "$_f")" != "$_h" ]; then _bad=$((_bad + 1)); fi
  done < "$1"
  printf '%s %s\n' "$_bad" "$_tot"
}

kinds_changed() {  # $1 = manifest: basenames of files that differ live, unique (never a folder name)
  while IFS= read -r _l; do
    _h=${_l:0:64}; _p=${_l:66}
    case "$_p" in Config.wtf) _f="$ROOT/WTF/Config.wtf" ;; Account/*) _f="$ACC/${_p#Account/}" ;; *) continue ;; esac
    if [ ! -f "$_f" ] || [ "$(sha_of "$_f")" != "$_h" ]; then basename "$_p"; fi
  done < "$1" | LC_ALL=C sort -u | tr '\n' ' '
}

latest() {
  _last=""
  for _d in "$SNAPROOT"/*/; do [ -f "${_d}manifest.sha256" ] && _last=$(basename "$_d"); done
  printf '%s' "$_last"
}

snapshot() {  # $1 = label suffix; sets SNAP
  _base=$(date +%Y%m%dT%H%M%S)$1
  SNAP="$SNAPROOT/$_base"; _k=2
  while ! mkdir "$SNAP" 2>/dev/null; do
    [ "$_k" -le 9 ] || die "cannot create a snapshot folder under $SNAPROOT."
    SNAP="$SNAPROOT/$_base-$_k"; _k=$((_k + 1))
  done
  mkdir "$SNAP/Account" || die "cannot create $SNAP/Account"
  cp -Rp "$ACC/." "$SNAP/Account/" || die "copying the account folder failed; the partial snapshot is $SNAP"
  if [ -f "$ROOT/WTF/Config.wtf" ]; then cp -p "$ROOT/WTF/Config.wtf" "$SNAP/Config.wtf" || die "copying Config.wtf failed"; else : > "$SNAP/Config.wtf"; fi
  write_manifest "$SNAP"
  set -- $(check_against "$SNAP/manifest.sha256" "$SNAP")
  [ "$1" -eq 0 ] || die "the snapshot does not match its manifest ($1 of $2 files); it is $SNAP"
  set -- $(check_against "$SNAP/manifest.sha256" live)
  [ "$1" -eq 0 ] || die "a file changed on disk while it was copied ($1 of $2); quit the game and run save again"
  SNAP_FILES=$2
}

cmd_save() {
  _label=""
  if [ -n "${1:-}" ]; then
    _label="-$(printf '%s' "$1" | tr -c 'A-Za-z0-9_-' '-' | cut -c1-40)"
  fi
  gate_game; find_account; gate_free
  snapshot "$_label"
  say "SAVED: $(basename "$SNAP")  ($SNAP_FILES files, each checked against the copy on disk)"
  say "Restore it later with:  bash \"$SELF\" restore $(basename "$SNAP") --apply"
}

cmd_list() {
  [ -d "$SNAPROOT" ] || { say "No snapshots yet ($SNAPROOT)."; exit 0; }
  _any=0
  for _d in "$SNAPROOT"/*/; do
    [ -f "${_d}manifest.sha256" ] || continue
    _any=1
    say "$(basename "$_d")  $(grep -c . "${_d}manifest.sha256") files"
  done
  [ "$_any" -eq 1 ] || say "No snapshots yet ($SNAPROOT)."
}

cmd_status() {
  find_account
  _l=$(latest)
  [ -n "$_l" ] || { say "No snapshot yet. Run: bash \"$SELF\" save"; exit 0; }
  set -- $(check_against "$SNAPROOT/$_l/manifest.sha256" live)
  if [ "$1" -eq 0 ]; then
    say "Same as snapshot $_l: all $2 files identical."
  else
    say "Since snapshot $_l, $1 of $2 files changed on disk: $(kinds_changed "$SNAPROOT/$_l/manifest.sha256")"
  fi
}

cmd_restore() {
  _which="${1:-latest}"
  [ "$_which" = "latest" ] && _which=$(latest)
  [ -n "$_which" ] || die "no snapshot to restore."
  case "$_which" in *[!0-9A-Za-z_-]*) die "a snapshot name looks like 20261123T101500 (see list)." ;; esac
  _src="$SNAPROOT/$_which"
  [ -f "$_src/manifest.sha256" ] || die "no snapshot $_which in $SNAPROOT."
  gate_game; find_account; gate_free
  set -- $(check_against "$_src/manifest.sha256" "$_src")
  [ "$1" -eq 0 ] || die "snapshot $_which no longer matches its manifest ($1 of $2 files): not restoring it."
  _total=$2
  set -- $(check_against "$_src/manifest.sha256" live)
  if [ "$1" -eq 0 ]; then say "Nothing to do: the game folder already matches snapshot $_which ($2 files)."; exit 0; fi
  say "Snapshot $_which differs from the game folder in $1 of $_total files: $(kinds_changed "$_src/manifest.sha256")"
  if [ "$APPLY" -ne 1 ]; then say "Dry run: nothing was written. Add --apply to put it back."; exit 0; fi
  gate_game
  snapshot "-before-restore"
  _pre="$SNAP"
  say "What was on disk is kept as snapshot $(basename "$_pre")"
  if [ "${BUI_FAIL_RESTORE:-0}" = "1" ]; then _ok=1; else
    cp -Rp "$_src/Account/." "$ACC/" && cp -p "$_src/Config.wtf" "$ROOT/WTF/Config.wtf"; _ok=$?
  fi
  set -- $(check_against "$_src/manifest.sha256" live)
  if [ "$_ok" -eq 0 ] && [ "$1" -eq 0 ]; then
    say "RESTORED: snapshot $_which, all $2 files checked."
    say "Undo: bash \"$SELF\" restore $(basename "$_pre") --apply"
    exit 0
  fi
  cp -Rp "$_pre/Account/." "$ACC/" 2>/dev/null; cp -p "$_pre/Config.wtf" "$ROOT/WTF/Config.wtf" 2>/dev/null
  set -- $(check_against "$_pre/manifest.sha256" live)
  [ "$1" -eq 0 ] && die "the restore failed; what was on disk before is back and checked."
  printf 'ALARM: the restore failed and putting back what was there did not check out. It is kept in %s\n' "$_pre" >&2
  exit 3
}

cmd_selftest() {
  T=$(mktemp -d "${TMPDIR:-/tmp}/bui-selftest.XXXXXX") || die "mktemp failed"
  G="$T/game"; S="$T/snaps"; PASS=0; FAIL=0
  A="$G/WTF/Account/ACCSECRET1"; C="$A/Realm Secret/Charsecret"
  mkdir -p "$A/SavedVariables" "$C/SavedVariables" "$G/Interface/AddOns"
  : > "$A/bindings-cache.wtf"
  printf 'ElvDB = { a = 1 }\r\n' > "$A/SavedVariables/ElvUI.lua"
  printf 'BonhommeHUDDB = { s = 0.68 }\n' > "$A/SavedVariables/BonhommeHUD.lua"
  printf 'SET uiScale "1"\n' > "$G/WTF/Config.wtf"
  printf 'ElvUI: enabled\n' > "$C/AddOns.txt"
  printf 'x = 1\n' > "$C/SavedVariables/ElvUI.lua"
  _i=0; : > "$T/ps_ok"; while [ "$_i" -lt 60 ]; do say "/usr/libexec/fake$_i" >> "$T/ps_ok"; _i=$((_i + 1)); done
  cp "$T/ps_ok" "$T/ps_wow"; say "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/World of Warcraft" >> "$T/ps_wow"
  printf '/sbin/launchd\n' > "$T/ps_short"
  ok() { if [ "$1" -eq 0 ]; then PASS=$((PASS + 1)); say "  ok   $2"; else FAIL=$((FAIL + 1)); say "  FAIL $2"; fi; }
  run() { _ps="$1"; shift; BUI_ROOT="$G" BUI_SNAP_DIR="$S" BUI_PS_CMD="cat $T/$_ps" /bin/bash "$SELF" "$@" > "$T/out" 2>&1; }
  run ps_wow save; [ $? -eq 1 ] && grep -q "the game is running" "$T/out" && [ ! -d "$S" ]; ok $? "save STOPs while the game runs, nothing made"
  run ps_short save; [ $? -eq 1 ] && grep -q "cannot tell" "$T/out"; ok $? "save STOPs when the process list cannot be read"
  run ps_ok save first; _r=$?; _s1=$(sed -n 's/^SAVED: \([^ ]*\).*/\1/p' "$T/out")
  [ $_r -eq 0 ] && [ -n "$_s1" ] && [ -f "$S/$_s1/manifest.sha256" ] && [ "$(grep -c . "$S/$_s1/manifest.sha256")" -eq 6 ]; ok $? "save: snapshot with all 6 files and a manifest"
  cmp -s "$S/$_s1/Account/Realm Secret/Charsecret/AddOns.txt" "$C/AddOns.txt"; ok $? "per-character files (folder names with spaces) are copied"
  run ps_ok status; grep -q "all 6 files identical" "$T/out"; ok $? "status: identical right after save"
  printf 'ElvDB = { a = 2 }\r\n' > "$A/SavedVariables/ElvUI.lua"; printf 'ElvUI: disabled\n' > "$C/AddOns.txt"
  run ps_ok status; grep -q "2 of 6 files changed on disk: AddOns.txt ElvUI.lua" "$T/out"; ok $? "status: names the changed kinds and counts"
  run ps_ok restore latest; [ $? -eq 0 ] && grep -q "Dry run" "$T/out" && grep -q "a = 2" "$A/SavedVariables/ElvUI.lua"; ok $? "restore dry run writes nothing"
  run ps_wow restore latest --apply; [ $? -eq 1 ] && grep -q "a = 2" "$A/SavedVariables/ElvUI.lua"; ok $? "restore STOPs while the game runs"
  sleep 1
  run ps_ok restore latest --apply; _r=$?; _pre=$(sed -n 's/^What was on disk is kept as snapshot \(.*\)$/\1/p' "$T/out")
  [ $_r -eq 0 ] && grep -q "a = 1" "$A/SavedVariables/ElvUI.lua" && grep -q "enabled" "$C/AddOns.txt" && grep -q "RESTORED" "$T/out"; ok $? "restore: files back as saved, checked"
  [ -n "$_pre" ] && grep -q "a = 2" "$S/$_pre/Account/SavedVariables/ElvUI.lua"; ok $? "restore keeps what was on disk as a snapshot first"
  run ps_ok restore "$_pre" --apply; [ $? -eq 0 ] && grep -q "a = 2" "$A/SavedVariables/ElvUI.lua"; ok $? "the undo line puts the replaced state back"
  run ps_ok restore "$_s1" --apply >/dev/null 2>&1; true
  printf 'tampered\n' >> "$S/$_s1/Account/SavedVariables/ElvUI.lua"
  run ps_ok restore "$_s1" --apply; [ $? -eq 1 ] && grep -q "no longer matches its manifest" "$T/out"; ok $? "a damaged snapshot is refused"
  run ps_ok save second; _s2=$(sed -n 's/^SAVED: \([^ ]*\).*/\1/p' "$T/out")
  printf 'ElvDB = { a = 9 }\r\n' > "$A/SavedVariables/ElvUI.lua"
  BUI_FAIL_RESTORE=1 run ps_ok restore "$_s2" --apply; [ $? -eq 1 ] && grep -q "what was on disk before is back" "$T/out" && grep -q "a = 9" "$A/SavedVariables/ElvUI.lua"; ok $? "a failed restore puts the previous state back"
  run ps_ok restore '../x' --apply; [ $? -eq 1 ]; ok $? "a name that is not a snapshot is refused"
  mkdir -p "$G/WTF/Account/ACCSECRET2"; : > "$G/WTF/Account/ACCSECRET2/bindings-cache.wtf"
  run ps_ok save; [ $? -eq 1 ] && grep -q "exactly one account folder" "$T/out"; ok $? "two active account folders: STOP"
  rm -rf "$G/WTF/Account/ACCSECRET2"
  run ps_ok list; ! grep -q -e ACCSECRET -e Secret "$T/out"; ok $? "list never prints account, realm or character names"
  run ps_ok status; ! grep -q -e ACCSECRET -e "Realm Secret" -e Charsecret "$T/out"; ok $? "status never prints account, realm or character names"
  say "selftest: $PASS passed, $FAIL failed"
  rm -rf "$T"
  [ "$FAIL" -eq 0 ]
}

APPLY=0
CMD="${1:-}"
[ $# -gt 0 ] && shift
ARGS=""
for _a in "$@"; do
  if [ "$_a" = "--apply" ]; then APPLY=1; else ARGS="$_a"; fi
done
case "$CMD" in
  save)     cmd_save "$ARGS" ;;
  status)   cmd_status ;;
  list)     cmd_list ;;
  restore)  cmd_restore "$ARGS" ;;
  selftest) cmd_selftest; exit $? ;;
  -h|--help|"") usage ;;
  *) die "unknown command $CMD (see --help)" ;;
esac
