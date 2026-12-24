#!/bin/bash
# ===========================================================================
#  install_@@SLUG@@.sh -- @@ADDON@@ @@VERSION@@ installer for WoW Forever (macOS)
#  bash 3.2 compatible (macOS /bin/bash).  DRY RUN BY DEFAULT.
#
#  USAGE
#    bash install_@@SLUG@@.sh                        dry run: what --apply would do
#    bash install_@@SLUG@@.sh --apply                install or update the addon
#    bash install_@@SLUG@@.sh --revert --apply       undo the newest install run
#    bash install_@@SLUG@@.sh --revert STAMP --apply undo one named run
#    bash install_@@SLUG@@.sh --list-backups         list runs you can revert
#    bash install_@@SLUG@@.sh --verify               read only: is the installed addon this version,
#                                                    file for file (SHA-256)? Safe while the game runs.
#    bash install_@@SLUG@@.sh --selftest             prove every gate on a fake game
#
#  OPTIONS
#    --install-root PATH  game folder (default /Applications/World of Warcraft/_forever_)
#    --allow-volume       accept an --install-root on an external /Volumes drive
#
#  GATES (each one stops the run, nothing is written before all pass)
#    1 the game is closed (read with ps; an unreadable process list also stops). The game is a
#      program inside an .app bundle (.app/Contents/MacOS/World of Warcraft or Wow...); a line that
#      only names the game folder, like the state page watcher's, is not the game
#      (2026-12-16: the watcher used to stop installs while the game was closed)
#    2 the game folder is real: Interface/AddOns and WTF exist
#    3 at least 50 MB free on the game drive and on the backup drive
#    4 no other run of this script is active (lock). A lock left by a run that was killed
#      (its process is gone) is taken over and said so
#    5 every embedded file matches its SHA-256 before it is copied anywhere
#
#  SAFETY
#    * nothing is deleted. A file is replaced by an atomic rename of a verified
#      copy; a folder that has to go is moved into the backup run.
#    * before any write, the current addon folder is copied to
#      ~/WoW-backups/@@ADDON@@/<run>/ and the copy is checked byte for byte.
#    * a failed write rolls back to that copy at once, and so does Ctrl-C or a closed
#      Terminal window in the middle of the writes.
#    * --revert with no run named undoes the newest run that really wrote something
#      (a run that found nothing to write, or was rolled back, is skipped).
#    * --revert first backs up the current state too, so a revert can be undone.
#    * saved settings (WTF) are never touched.
#
#  EXIT CODES  0 done (--verify: identical)   1 stopped by a gate or a check (--verify: differs)
#              2 wrong arguments
# ===========================================================================
set -u
set -o pipefail
umask 022
export LC_ALL=C

VERSION="@@VERSION@@"
SELF="$0"
DEFAULT_ROOT="/Applications/World of Warcraft/_forever_"
BACKUP_BASE="${BH_BACKUP_DIR:-$HOME/WoW-backups/@@ADDON@@}"
PS_CMD="${BH_PS_CMD:-ps -axo command=}"          # overridable for --selftest only
VOLUMES_PREFIX="${BH_VOLUMES_PREFIX:-/Volumes/}"  # overridable for --selftest only
MIN_FREE_KB=51200

APPLY=0; ROOT=""; ALLOW_VOLUME=0; ADDON=1; REVERT=0; REVERT_RUN="latest"; LIST=0; SELFTEST=0; VERIFY=0

usage() { sed -n '2,/^# ====/p' "$SELF" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --apply)         APPLY=1 ;;
    --install-root)  [ $# -ge 2 ] || { echo "--install-root needs a path" >&2; exit 2; }; ROOT="$2"; shift ;;
    --allow-volume)  ALLOW_VOLUME=1 ;;
    --revert)        REVERT=1
                     if [ $# -ge 2 ]; then case "$2" in --*) ;; *) REVERT_RUN="$2"; shift ;; esac; fi ;;
    --list-backups)  LIST=1 ;;
    --verify)        VERIFY=1 ;;
    --selftest)      SELFTEST=1 ;;
    -h|--help)       usage; exit 0 ;;
    *) echo "unknown argument: $1  (try --help)" >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
die()  { printf '\nSTOP: %s\n' "$*" >&2; exit 1; }
sha()  { shasum -a 256 "$1" 2>/dev/null | awk '{print $1}'; }

# The game, in a process list: a program inside an .app bundle whose name starts with "World of Warcraft" or "Wow"
# (World of Warcraft, World of Warcraft Classic, Wow, WowClassic, WowVoiceProxy). Every installer of this repository
# holds this same line (tests/test_installers.sh checks it). A line that merely names the game folder in its arguments,
# like the state page watcher's or an editor's, is not the game.
GAME_RE='\.app/Contents/MacOS/(World of Warcraft|Wow)'
game_lines() { printf '%s\n' "$1" | grep -iE "$GAME_RE" || true; }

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

@@PAYLOADS@@

payload_sha() {
  case "$1" in
@@SHAS@@
    *) echo "" ;;
  esac
}
PAYLOAD_FILES="@@FILES@@"
# a case statement inside $( ) is a syntax error in bash 3.2: keep it in a function
NFILES=$(echo "$PAYLOAD_FILES" | wc -w | tr -d ' ')
LAST_FILE=$(echo "$PAYLOAD_FILES" | awk '{print $NF}')
is_payload() {
  case " $PAYLOAD_FILES " in
    *" $1 "*) return 0 ;;
  esac
  return 1
}

# ---------------------------------------------------------------- selftest
if [ "$SELFTEST" -eq 1 ]; then
  T=$(mktemp -d "${TMPDIR:-/tmp}/@@SLUG@@-selftest.XXXXXX") || die "mktemp failed"
  PASS=0; FAIL=0
  ok() { if [ "$1" = 0 ]; then PASS=$((PASS+1)); printf '  ok    %s\n' "$2"; else FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$2"; fi; }
  tree() { ( cd "$1" && find . -type f | sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 "$f" | awk '{print $1}')" "$f"; done ) | shasum -a 256 | awk '{print $1}'; }
  G="$T/game"; B="$T/backups"; mkdir -p "$G/Interface/AddOns/BonhommeHUD" "$G/WTF/Account/TEST" "$B"
  printf 'X = 1\n' > "$G/WTF/Account/TEST/keep.lua"; KEEP=$(sha "$G/WTF/Account/TEST/keep.lua")
  printf '## Interface: 16001\n## Title: BonhommeHUD\n' > "$G/Interface/AddOns/BonhommeHUD/BonhommeHUD.toc"
  PSOK="$T/ps_ok.sh"; { echo '#!/bin/bash'; echo 'i=0; while [ $i -lt 80 ]; do echo "/usr/libexec/proc$i"; i=$((i+1)); done'; } > "$PSOK"; chmod +x "$PSOK"
  PSWOW="$T/ps_wow.sh"; { cat "$PSOK"; echo 'echo "/Applications/World of Warcraft/_forever_/World of Warcraft Classic.app/Contents/MacOS/World of Warcraft Classic"'; } > "$PSWOW"; chmod +x "$PSWOW"
  PSBAD="$T/ps_bad.sh"; printf '#!/bin/bash\necho one\necho two\n' > "$PSBAD"; chmod +x "$PSBAD"
  run() { BH_BACKUP_DIR="$B" BH_PS_CMD="${PSX:-$PSOK}" BH_VOLUMES_PREFIX="$T/vol/" /bin/bash "$SELF" --install-root "$G" "$@" > "$T/out.txt" 2>&1; }
  H0=$(tree "$G")
  echo "selftest in $T"

  rmdir "$B"; run; ok $? "dry run exits 0";                       [ "$(tree "$G")" = "$H0" ]; ok $? "dry run changed nothing"
  [ ! -e "$B" ]; ok $? "dry run did not even create the backup folder"
  run --apply; ok $? "apply exits 0"
  for f in $PAYLOAD_FILES; do [ "$(sha "$G/Interface/AddOns/@@ADDON@@/$f")" = "$(payload_sha "$f")" ]; ok $? "installed $f matches its embedded SHA-256"; done
  grep -q '^## Interface: 16001' "$G/Interface/AddOns/@@ADDON@@/@@ADDON@@.toc"; ok $? "installed .toc declares 16001"
  [ "$(sha "$G/WTF/Account/TEST/keep.lua")" = "$KEEP" ]; ok $? "saved settings (WTF) untouched"
  H1=$(tree "$G")
  run --apply; ok $? "second apply exits 0";                     [ "$(tree "$G")" = "$H1" ]; ok $? "second apply is idempotent"
  FIRST=$(ls "$B" | grep -v '^\.' | sort | head -1)
  run --revert "$FIRST" --apply; ok $? "revert of the first install exits 0"
  [ "$(tree "$G")" = "$H0" ]; ok $? "reverting the first install returns the game folder to its original state"
  [ -n "$(find "$B" -path '*/before/@@ADDON@@/*' -type f | head -1)" ]; ok $? "the removed addon folder is kept in the backups, not deleted"
  PSX="$PSWOW" run --apply; [ $? = 1 ] && grep -q "the game is running" "$T/out.txt"; ok $? "STOP when the game is running"
  PSX="$PSBAD" run --apply; [ $? = 1 ] && grep -q "cannot tell whether the game is running" "$T/out.txt"; ok $? "STOP when the process list cannot be read (fail closed)"
  mkdir -p "$B/.lock"; run --apply; [ $? = 1 ] && grep -q "another run holds" "$T/out.txt"; ok $? "STOP when another run holds the lock"; rmdir "$B/.lock"
  BH_CORRUPT=1 run --apply; [ $? = 1 ] && grep -q "does not match its embedded SHA-256" "$T/out.txt"; ok $? "STOP when an embedded file fails its SHA-256"
  [ "$(tree "$G")" = "$H0" ]; ok $? "a corrupt payload wrote nothing"
  BH_FAIL_AT=$(basename "$LAST_FILE") run --apply; [ $? = 1 ] && grep -q "rolled back" "$T/out.txt"; ok $? "a failed write stops the run"
  [ "$(tree "$G")" = "$H0" ]; ok $? "a failed write rolled back completely"
  mkdir -p "$T/vol/x"; BH_BACKUP_DIR="$B" BH_PS_CMD="$PSOK" BH_VOLUMES_PREFIX="$T/vol/" /bin/bash "$SELF" --install-root "$T/vol/x" --apply > "$T/out.txt" 2>&1; [ $? = 1 ] && grep -q "external drive" "$T/out.txt"; ok $? "STOP on an external-drive root without --allow-volume"
  # 2026-12-16: the state page watcher names the game folder in its command line; it is not the game
  PSWATCH="$T/ps_watch.sh"; { cat "$PSOK"; echo 'echo "/usr/bin/python3 -I -B /Users/x/WoW-backups/state/bin/bhud_state.py --if-newer --find /Applications/World of Warcraft/_forever_ /Users/x/WoW-backups/state"'; echo 'echo "vim /Applications/World of Warcraft/_forever_/WTF/Config.wtf"'; } > "$PSWATCH"; chmod +x "$PSWATCH"
  PSX="$PSWATCH" run; [ $? = 0 ] && ! grep -q "the game is running" "$T/out.txt"; ok $? "the state page watcher and an editor on a game file are not the game"
  PSW2="$T/ps_wow2.sh"; { cat "$PSOK"; echo 'echo "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/Wow -launcherlogin"'; } > "$PSW2"; chmod +x "$PSW2"
  PSX="$PSW2" run --apply; [ $? = 1 ] && grep -q "the game is running" "$T/out.txt"; ok $? "STOP when the game runs as Wow inside World of Warcraft.app"
  # revert with no run named: the newest run that wrote, never a run that found nothing to write
  run --apply; ok $? "install again after the revert"; H2=$(tree "$G"); N0=$(ls "$B" | grep -v '^\.' | wc -l | tr -d ' ')
  run --apply; [ "$(ls "$B" | grep -v '^\.' | wc -l | tr -d ' ')" = "$N0" ] && grep -q "nothing to undo" "$T/out.txt"; ok $? "a run with nothing to write leaves no run folder and says there is nothing to undo"
  run --revert --apply; ok $? "revert with no run named exits 0"
  [ "$(tree "$G")" = "$H0" ]; ok $? "revert with no run named undid the last real install, not the run that wrote nothing"
  run --apply; ok $? "install once more"
  # a lock left by a killed run
  mkdir -p "$B/.lock"; echo 999999 > "$B/.lock/pid"; run --apply; [ $? = 0 ] && grep -q "taking it over" "$T/out.txt" && [ ! -e "$B/.lock" ]; ok $? "a lock left by a run that is gone is taken over, and released after"
  sleep 30 & LIVE=$!; mkdir -p "$B/.lock"; echo "$LIVE" > "$B/.lock/pid"; run --apply; [ $? = 1 ] && grep -q "going on now" "$T/out.txt"; ok $? "STOP when the lock's run is still going"; kill "$LIVE" 2>/dev/null; rm -rf "$B/.lock"
  # interrupted in the middle of the writes (Ctrl-C, a closed window, a kill)
  run --revert --apply; ok $? "revert, to have something to install"; H3=$(tree "$G")
  BH_SIGNAL_AT=$(basename "$LAST_FILE") run --apply; [ $? = 1 ] && grep -q "rolled back" "$T/out.txt"; ok $? "an install stopped in the middle of the writes rolls back"
  [ "$(tree "$G")" = "$H3" ]; ok $? "the stopped install left the game folder exactly as it was"
  [ ! -e "$B/.lock" ]; ok $? "the stopped install released its lock"
  run --revert --apply; [ $? = 0 ] && [ "$(tree "$G")" = "$H3" ]; ok $? "revert with no run named skips the rolled-back run"
  # --verify, read only, safe while the game runs
  PSX="$PSWOW" run --verify; [ $? = 1 ] && [ "$(tree "$G")" = "$H3" ]; ok $? "--verify says differs (exit 1) and changes nothing, even with the game running"
  run --apply; PSX="$PSWOW" run --verify; [ $? = 0 ] && grep -q "all $NFILES files match" "$T/out.txt"; ok $? "--verify after an install: every file matches (exit 0)"
  printf ' ' >> "$G/Interface/AddOns/@@ADDON@@/$LAST_FILE"; run --verify; [ $? = 1 ] && grep -q "differs  $LAST_FILE" "$T/out.txt"; ok $? "--verify names a changed file"
  # a dry run cleans up after itself
  n1=$(ls -d "${TMPDIR:-/tmp}"/@@SLUG@@-stage.* 2>/dev/null | wc -l | tr -d ' '); run; n2=$(ls -d "${TMPDIR:-/tmp}"/@@SLUG@@-stage.* 2>/dev/null | wc -l | tr -d ' ')
  [ "$n1" = "$n2" ]; ok $? "a dry run leaves no scratch folder behind"
  /bin/bash "$SELF" --banana > /dev/null 2>&1; [ $? = 2 ]; ok $? "wrong arguments exit 2"
  printf '\n==== %d passed, %d failed ====\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ] && exit 0 || { echo "work folder kept: $T"; exit 1; }
fi

# ---------------------------------------------------------------- verify (read only, no gate needed)
if [ "$VERIFY" -eq 1 ]; then
  [ -n "$ROOT" ] || ROOT="$DEFAULT_ROOT"
  ROOT="${ROOT%/}"; TARGET="$ROOT/Interface/AddOns/@@ADDON@@"
  step "Is the installed @@ADDON@@ exactly $VERSION?"
  [ -d "$TARGET" ] || { say "   no @@ADDON@@ folder in $ROOT/Interface/AddOns"; exit 1; }
  say "   installed: $(grep -h '^## Version' "$TARGET/@@ADDON@@.toc" 2>/dev/null | head -1)"
  bad=0
  for f in $PAYLOAD_FILES; do
    if [ ! -f "$TARGET/$f" ]; then say "   missing  $f"; bad=$((bad+1))
    elif [ "$(sha "$TARGET/$f")" != "$(payload_sha "$f")" ]; then say "   differs  $f"; bad=$((bad+1)); fi
  done
  extra=$( (cd "$TARGET" && find . -type f | sed 's#^\./##' | sort) | while IFS= read -r f; do is_payload "$f" || echo "$f"; done)
  [ -n "$extra" ] && say "   not part of $VERSION (left as they are): $(echo $extra)"
  if [ "$bad" -eq 0 ]; then say "   all $NFILES files match $VERSION by SHA-256"; exit 0; fi
  say "   $bad of $NFILES files are not those of $VERSION"; exit 1
fi

[ "$APPLY" -eq 1 ] || say "*** DRY RUN -- nothing will be written.  Re-run with --apply. ***"

# ---------------------------------------------------------------- list
if [ "$LIST" -eq 1 ]; then
  step "Backup runs in $BACKUP_BASE"
  [ -d "$BACKUP_BASE" ] || { say "   none"; exit 0; }
  ls "$BACKUP_BASE" | grep -v '^\.' | sort | while IFS= read -r r; do
    m="$BACKUP_BASE/$r/manifest.tsv"
    [ -f "$m" ] || continue
    note=""; grep -q '^rolled-back' "$m" && note="  (failed, rolled back: nothing to undo)"
    grep -q '^addon	' "$m" || note="  (wrote nothing)"
    printf '   %s  %s%s\n' "$r" "$(head -1 "$m")" "$note"
  done
  exit 0
fi

# ---------------------------------------------------------------- gates
step "Gate 1: is the game closed?"
PSOUT=$($PS_CMD 2>/dev/null) || PSOUT=""
NPS=$(printf '%s\n' "$PSOUT" | grep -c . || true)
[ "$NPS" -ge 50 ] || die "this shell sees only $NPS programs, so I cannot tell whether the game is running. Not touching anything. It is probably a sandbox: run this in the Terminal app, or in a Claude Code session's Terminal panel."
RUNNING=$(game_lines "$PSOUT")
if [ -n "$RUNNING" ]; then
  printf '%s\n' "$RUNNING" | cut -c1-120 | sed 's/^/   /'
  die "the game is running (the line above). Quit it fully (Cmd-Q) and wait for it to close: it rewrites its files at logout and would undo or corrupt this change."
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
if [ -n "$IFACE" ]; then say "   other addons here declare Interface 16001: matches @@ADDON@@"
else say "   WARNING: no addon here declares 16001; if @@ADDON@@ shows as out of date, tick 'Load out of date AddOns'"; fi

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
  _tmp="$2.bhtmp.$$"
  cp -p "$1" "$_tmp" || return 1
  [ "${BH_FAIL_AT:-}" = "$(basename "$2")" ] && return 1
  [ "${BH_SIGNAL_AT:-}" = "$(basename "$2")" ] && kill -TERM $$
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
            m="$BACKUP_BASE/$r/manifest.tsv"
            [ -f "$m" ] && head -1 "$m" | grep -q '^type install' && grep -q '^addon	' "$m" && ! grep -q '^rolled-back' "$m" && echo "$r"
          done | tail -1)
    [ -n "$SRC" ] || die "no install run that wrote something in $BACKUP_BASE (see --list-backups)"
  else
    SRC="$REVERT_RUN"
  fi
  SM="$BACKUP_BASE/$SRC/manifest.tsv"
  [ -f "$SM" ] || die "no manifest for run '$SRC' (see --list-backups)"
  grep -q '^addon	' "$SM" || die "run '$SRC' wrote nothing, so there is nothing to undo (see --list-backups)"
  grep -q '^rolled-back' "$SM" && die "run '$SRC' failed and was already rolled back: there is nothing to undo"
  grep -Fxq "root	$ROOT" "$SM" || die "run '$SRC' was made for another game folder"
  say "   undoing run $SRC: $(head -1 "$SM")"
  if [ "$APPLY" -eq 0 ]; then
    grep -E '^addon	' "$SM" | while IFS='	' read -r kind rel state h; do
      printf '   [dry-run] would restore %s %s (%s before that run)\n' "$kind" "$rel" "$state"
    done
    say ""; say "Dry run complete. Re-run with --apply."; exit 0
  fi
  printf 'type revert of %s, %s\nroot\t%s\n' "$SRC" "$(date)" "$ROOT" > "$MAN"
  while IFS='	' read -r kind rel state h; do
    case "$kind" in
      addon)
        if [ -d "$ADDONS/@@ADDON@@" ]; then
          mv "$ADDONS/@@ADDON@@" "$RUN/before/@@ADDON@@" || die "could not move the current @@ADDON@@ aside"
          printf 'addon\t@@ADDON@@\tpresent\t-\n' >> "$MAN"
        else
          printf 'addon\t@@ADDON@@\tabsent\t-\n' >> "$MAN"
        fi
        if [ "$state" = present ]; then
          tree_copy_verified "$BACKUP_BASE/$SRC/before/@@ADDON@@" "$ADDONS/@@ADDON@@" || die "restore of @@ADDON@@ failed; the state before this revert is in $RUN/before"
          say "   @@ADDON@@ restored to the version before run $SRC (verified)"
        else
          say "   @@ADDON@@ was not installed before run $SRC: moved into $RUN/before (not deleted)"
        fi ;;
    esac
  done < "$SM"
  printf 'done\n' >> "$MAN"
  step "Revert complete. To undo it: --revert $(basename "$RUN") --apply"
  exit 0
fi

# ---------------------------------------------------------------- stage payload
step "Gate 5: embedded files"
STAGE="$RUN/new/@@ADDON@@"
if [ "$APPLY" -ne 1 ]; then
  DRY_TMP=$(mktemp -d "${TMPDIR:-/tmp}/@@SLUG@@-stage.XXXXXX") || die "mktemp failed"
  trap 'rm -rf "$DRY_TMP"' EXIT        # the dry run's own scratch copy, made by this run; nothing of yours
  STAGE="$DRY_TMP/@@ADDON@@"
fi
mkdir -p "$STAGE" || die "cannot create $STAGE"
for f in $PAYLOAD_FILES; do
  mkdir -p "$STAGE/$(dirname "$f")" || die "cannot create $STAGE"
  payload_for "$f" > "$STAGE/$f" || die "extract failed: $f"
done
[ "${BH_CORRUPT:-0}" = 1 ] && printf ' ' >> "$STAGE/$LAST_FILE"
for f in $PAYLOAD_FILES; do
  [ "$(sha "$STAGE/$f")" = "$(payload_sha "$f")" ] || die "$f does not match its embedded SHA-256: this installer file is damaged. Nothing was written."
done
say "   $NFILES files extracted, each matches its SHA-256"

[ "$APPLY" -eq 1 ] && printf 'type install @@ADDON@@ %s, %s
root	%s
' "$VERSION" "$(date)" "$ROOT" > "$MAN"

# ---------------------------------------------------------------- addon
if [ "$ADDON" -eq 1 ]; then
  step "@@ADDON@@ $VERSION"
  TARGET="$ADDONS/@@ADDON@@"
  if [ -d "$TARGET" ]; then
    say "   installed now: $(grep -h '^## Version' "$TARGET/@@ADDON@@.toc" 2>/dev/null | head -1)"
    extra=$( (cd "$TARGET" && find . -type f | sed 's#^\./##' | sort) | while IFS= read -r f; do
               is_payload "$f" || echo "$f"; done)
    [ -n "$extra" ] && say "   kept as they are (not part of this version): $(echo $extra)"
  else
    say "   not installed yet"
  fi
  same=1; for f in $PAYLOAD_FILES; do [ "$(sha "$TARGET/$f" 2>/dev/null)" = "$(payload_sha "$f")" ] || same=0; done
  if [ "$same" -eq 1 ]; then
    say "   already identical to $VERSION: nothing to write"
    # the run folder held only this run's own staging copy: it goes, so --revert never picks a run that wrote nothing
    [ "$APPLY" -eq 1 ] && rm -rf "$RUN"
  elif [ "$APPLY" -eq 0 ]; then
    say "   [dry-run] would back up the current folder, then write the $NFILES files"
  else
    if [ -d "$TARGET" ]; then
      tree_copy_verified "$TARGET" "$RUN/before/@@ADDON@@" || die "backup of $TARGET failed; nothing was written"
      printf 'addon\t@@ADDON@@\tpresent\t-\n' >> "$MAN"
      say "   backup verified: $RUN/before/@@ADDON@@"
    else
      printf 'addon\t@@ADDON@@\tabsent\t-\n' >> "$MAN"
    fi
    rollback_addon() {
      trap '' INT TERM HUP
      printf 'rolled-back\n' >> "$MAN"
      say "   write failed or stopped: rolling back"
      if [ -d "$RUN/before/@@ADDON@@" ]; then
        mv "$TARGET" "$RUN/failed-@@ADDON@@" 2>/dev/null
        tree_copy_verified "$RUN/before/@@ADDON@@" "$TARGET" || die "ROLLBACK FAILED: your previous @@ADDON@@ is safe in $RUN/before/@@ADDON@@"
      else
        mv "$TARGET" "$RUN/failed-@@ADDON@@" 2>/dev/null
      fi
      find "$ADDONS" -name '*.bhtmp.*' -exec mv {} "$RUN/" \; 2>/dev/null
      die "the addon write failed or was stopped, and was rolled back. The game folder is as it was."
    }
    # Ctrl-C, a closed Terminal window or a kill in the middle of the writes rolls back too
    trap 'rollback_addon' INT TERM HUP
    for f in $PAYLOAD_FILES; do mkdir -p "$TARGET/$(dirname "$f")" || rollback_addon; done
    for f in $PAYLOAD_FILES; do copy_verified "$STAGE/$f" "$TARGET/$f" || rollback_addon; done
    for f in $PAYLOAD_FILES; do [ "$(sha "$TARGET/$f")" = "$(payload_sha "$f")" ] || rollback_addon; done
    trap - INT TERM HUP
    printf 'done\n' >> "$MAN"
    say "   installed and verified: $NFILES files"
  fi
fi

step "Next"
if [ "$APPLY" -eq 1 ]; then
  say "   Launch the game. If @@ADDON@@ is missing at character select: AddOns > tick 'Load out of date AddOns'."
  say "   @@NEXT@@"
  if [ -d "$RUN" ]; then say "   Undo this run:   bash \"$SELF\" --revert $(basename "$RUN") --apply"
  else say "   Nothing was written, so there is nothing to undo."; fi
  say "   Check it any time, even with the game open:   bash \"$SELF\" --verify"
else
  say "   Dry run complete. Re-run the same command with --apply."
fi
exit 0
