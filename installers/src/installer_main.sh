#!/bin/bash
# ===========================================================================
#  install_n64hud_v2.sh -- N64HUD @@VERSION@@ installer for WoW Forever (macOS)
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

VERSION="@@VERSION@@"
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

@@PAYLOADS@@

payload_sha() {
  case "$1" in
@@SHAS@@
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
