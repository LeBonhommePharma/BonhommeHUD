#!/bin/bash
# ===========================================================================
#  install_polestar.sh -- put Polestar, the free and open source levelling guide for WoW: Forever, into the game's
#  AddOns folder from its official release zip, and (when asked) take RestedXP's guide addon out. Nothing is deleted:
#  everything this script replaces or takes out is moved to a backup, and --revert puts it back.
#  bash 3.2 compatible (macOS /bin/bash). DRY RUN BY DEFAULT.
#
#    bash install_polestar.sh --zip ~/Downloads/Polestar-<version>.zip                dry run: says what it would do
#    bash install_polestar.sh --zip ... --sums ~/Downloads/SHA256SUMS                 also check the zip against the release's checksums
#    bash install_polestar.sh --zip ... --apply                                       install
#    bash install_polestar.sh --zip ... --retire-restedxp --apply                     install, and move RXPGuides and RXPGuides_Bonhomme out
#    bash install_polestar.sh --retire-restedxp --apply                               only move the two RestedXP folders out
#    bash install_polestar.sh --revert [STAMP] [--apply]                              put back what a run moved (the newest run without STAMP)
#    bash install_polestar.sh --list-backups
#    bash install_polestar.sh --selftest                                              prove the gates on a made-up game folder
#
#  WHERE THE ZIP COMES FROM. Polestar's releases: github.com/fitzforge/polestar/releases (Polestar-<version>.zip and
#  SHA256SUMS), or CurseForge ("Polestar Guides"). This script downloads nothing: you fetch the zip, it checks and
#  unpacks it. Polestar is under the GNU GPL version 3; none of it is kept in this repository.
#
#  GATES
#    * the game is closed (read with ps; an unreadable or too short process list, as in a sandboxed shell, also stops)
#    * the game folder is real (Interface/AddOns, WTF, World of Warcraft.app)
#    * the zip is a Polestar release: it holds Polestar/Polestar.toc with a version line, every entry sits in a folder
#      named Polestar or Polestar_<Name> (Polestar_Guides, Polestar_Nav_EK, Polestar_deDE ...), and no entry is an absolute path or climbs out with ".."
#    * with --sums, the zip's SHA-256 is the one SHA256SUMS lists for a file of its name; without, the SHA-256 is printed
#      and the run says it was not checked against anything
#    * a fingerprint of the WTF folder (SavedVariables included) is taken before and after: this script never writes
#      there, and any difference is a failure
#  BACKUP: ~/WoW-backups/Polestar/<stamp>/   replaced/ (Polestar folders that were there), retired/ (the RestedXP
#  folders), manifest.txt (what was put in). --revert moves the put-in folders to <stamp>/undone/ and the others back.
# ===========================================================================
ROOT="/Applications/World of Warcraft/_forever_"
BACKUPS="$HOME/WoW-backups/Polestar"
ZIP=""; SUMS=""; APPLY=0; RETIRE=0; REVERT=0; REVERT_STAMP=""; LIST=0; SELFTEST=0
RETIRED_NAMES="RXPGuides RXPGuides_Bonhomme"
case "$0" in /*) SELF="$0" ;; *) SELF="$PWD/$0" ;; esac
BASH_BIN="${BASH:-/bin/bash}"
usage() { sed -n 8,15p "$SELF" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --zip) [ $# -ge 2 ] || usage; ZIP="$2"; shift ;;
    --sums) [ $# -ge 2 ] || usage; SUMS="$2"; shift ;;
    --apply) APPLY=1 ;;
    --retire-restedxp) RETIRE=1 ;;
    --revert) REVERT=1; case "${2:-}" in ""|--*) ;; *) REVERT_STAMP="$2"; shift ;; esac ;;
    --list-backups) LIST=1 ;;
    --selftest) SELFTEST=1 ;;
    --install-root) [ $# -ge 2 ] || usage; ROOT="$2"; shift ;;
    --backup-root) [ $# -ge 2 ] || usage; BACKUPS="$2"; shift ;;
    *) usage ;;
  esac; shift
done

PS_CMD="ps -axww -o command="
# The game, in a process list: a program inside an .app bundle whose name starts with "World of Warcraft" or "Wow".
# Every installer of this repository holds this same line (tests/test_installers.sh checks it). A line that merely names
# the game folder in its arguments, like the state page watcher's or an editor's, is not the game (16 Dec 2026).
GAME_RE='\.app/Contents/MacOS/(World of Warcraft|Wow)'
case "$ROOT" in */ps-selftest.*/*) [ -n "${PS_PS_CMD:-}" ] && PS_CMD="$PS_PS_CMD" ;; esac
say()  { printf '%s\n' "$*"; }
step() { say ""; say "== $*"; }
die()  { printf '\nSTOP: %s\n' "$*" >&2; exit 1; }
sha()  { shasum -a 256 < "$1" | cut -d' ' -f1; }
toc_version() { # $1 folder holding <name>.toc, $2 name
  grep -m1 '^## Version' "$1/$2.toc" 2>/dev/null | sed -E 's/^## Version: *//' | tr -d '\r'
}
wtf_fingerprint() {
  [ -d "$ROOT/WTF" ] || { echo none; return; }
  ( cd "$ROOT/WTF" && find . -type f -print | LC_ALL=C sort | while IFS= read -r f; do
      printf '%s %s\n' "$(shasum -a 256 < "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1 )
}
polestar_name() { # is $1 "Polestar" or "Polestar_<letters, digits, underscores>" (Polestar_Nav_EK, Polestar_deDE)?
  case "$1" in Polestar) return 0 ;; Polestar_*) case "${1#Polestar_}" in ""|*[!A-Za-z0-9_]*) return 1 ;; *) return 0 ;; esac ;; *) return 1 ;; esac
}

# ---------------------------------------------------------------- self-test
if [ "$SELFTEST" -eq 1 ]; then
  PASS=0; FAIL=0
  ok() { if [ "$1" -eq 0 ]; then PASS=$((PASS+1)); echo "  ok    $2"; else FAIL=$((FAIL+1)); echo "  FAIL  $2"; fi; }
  command -v zip >/dev/null 2>&1 || { echo "selftest needs the zip command to make its made-up release"; exit 1; }
  T="$(mktemp -d "${TMPDIR:-/tmp}/ps-selftest.XXXXXX")"; G="$T/g"; A="$G/Interface/AddOns"; B="$T/backups"
  PSOK="$T/ps_ok.sh"; { echo '#!/bin/bash'; echo 'i=0; while [ $i -lt 80 ]; do echo "/usr/libexec/proc$i"; i=$((i+1)); done'; } > "$PSOK"; chmod +x "$PSOK"
  PSWOW="$T/ps_wow.sh"; { cat "$PSOK"; echo 'echo "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/World of Warcraft"'; } > "$PSWOW"; chmod +x "$PSWOW"
  PSBAD="$T/ps_bad.sh"; printf '#!/bin/bash\necho one\necho two\n' > "$PSBAD"; chmod +x "$PSBAD"   # a sandbox that shows only its own few processes
  fresh() { # a game folder with ElvUI, BonhommeHUD, RestedXP and (when $1 is given) an older Polestar
    rm -rf "$G" "$B"; mkdir -p "$A" "$G/WTF/Account/TESTACCT/SavedVariables" "$G/World of Warcraft.app/Contents/MacOS"
    for a in ElvUI:v16.04 BonhommeHUD:1.12.0 RXPGuides:v4.11.43 RXPGuides_Bonhomme:0.10; do
      n="${a%%:*}"; mkdir -p "$A/$n"; printf '## Interface: 16001\n## Version: %s\n' "${a##*:}" > "$A/$n/$n.toc"; done
    echo "guide text" > "$A/RXPGuides/Guide.lua"
    echo "x=1" > "$G/WTF/Account/TESTACCT/SavedVariables/Polestar.lua"
    if [ -n "${1:-}" ]; then for n in Polestar Polestar_Nav Polestar_Old; do mkdir -p "$A/$n"; printf '## Interface: 16001\n## Title: Polestar\n## Version: %s\n' "$1" > "$A/$n/$n.toc"; done; fi
  }
  mkzip() { # $1 zip name, $2 version, then extra top-level entries to add (made as files)
    z="$T/$1"; v="$2"; shift 2; rm -rf "$T/src" "$z"; mkdir -p "$T/src"
    for n in Polestar Polestar_Guides Polestar_Nav_EK; do mkdir -p "$T/src/$n/Core"; printf '## Interface: 16001\n## Title: Polestar\n## X-License: GPL-3.0-only\n## Version: %s\n' "$v" > "$T/src/$n/$n.toc"; echo "-- $n $v" > "$T/src/$n/Core/Init.lua"; done
    for extra in "$@"; do mkdir -p "$T/src/$(dirname "$extra")"; echo extra > "$T/src/$extra"; done
    ( cd "$T/src" && zip -q -r "$z" . )
  }
  run() { PS_PS_CMD="${PSX:-$PSOK}" "$BASH_BIN" "$SELF" --install-root "$G" --backup-root "$B" "$@" > "$T/out.txt" 2>&1; return $?; }
  tree() { ( cd "$1" && find . -type f -print | LC_ALL=C sort | while IFS= read -r f; do printf '%s %s\n' "$(shasum -a 256 < "$f" | cut -d' ' -f1)" "$f"; done | shasum -a 256 | cut -d' ' -f1 ); }
  echo "install_polestar selftest"
  mkzip Polestar-0.4.5.1.zip 0.4.5.1
  Z="$T/Polestar-0.4.5.1.zip"
  fresh; before="$(tree "$G")"
  run --zip "$Z"; rc=$?; [ $rc = 0 ] && [ "$(tree "$G")" = "$before" ] && [ ! -d "$B" ]; ok $? "a dry run writes nothing, in the game folder or in the backups"
  grep -q "Polestar 0.4.5.1" "$T/out.txt" && grep -q "not checked against" "$T/out.txt"; ok $? "it names the version in the zip and says the zip was not checked against checksums"
  run --zip "$Z" --apply; rc=$?; [ $rc = 0 ] && [ "$(toc_version "$A/Polestar" Polestar)" = "0.4.5.1" ] && [ -f "$A/Polestar_Guides/Core/Init.lua" ] && [ -f "$A/Polestar_Nav_EK/Polestar_Nav_EK.toc" ]; ok $? "--apply puts the three folders of the zip into AddOns (a name with two underscores, Polestar_Nav_EK, among them)"
  [ -d "$A/RXPGuides" ] && [ -d "$A/RXPGuides_Bonhomme" ] && [ "$(toc_version "$A/ElvUI" ElvUI)" = "v16.04" ] && [ "$(toc_version "$A/BonhommeHUD" BonhommeHUD)" = "1.12.0" ]; ok $? "RestedXP, ElvUI and BonhommeHUD are left as they are without --retire-restedxp"
  [ "$(cat "$G/WTF/Account/TESTACCT/SavedVariables/Polestar.lua")" = "x=1" ]; ok $? "nothing under WTF changed"
  ! grep -q TESTACCT "$T/out.txt"; ok $? "no output names the account folder"
  S1="$(ls -1 "$B" | head -1)"; [ -n "$S1" ] && grep -q "^installed Polestar$" "$B/$S1/manifest.txt" && [ "$(grep -c '^installed ' "$B/$S1/manifest.txt")" = 3 ]; ok $? "the backup's manifest lists the three folders put in"
  fresh 0.4.4; run --zip "$Z" --apply; rc=$?; S="$(ls -1 "$B" | head -1)"
  [ $rc = 0 ] && [ "$(toc_version "$A/Polestar" Polestar)" = "0.4.5.1" ] && [ "$(toc_version "$B/$S/replaced/Polestar" Polestar)" = "0.4.4" ] && [ -d "$B/$S/replaced/Polestar_Nav" ]; ok $? "over an older Polestar: the old folders go to the backup, the new ones in"
  [ ! -d "$A/Polestar_Old" ] && [ -d "$B/$S/replaced/Polestar_Old" ]; ok $? "a Polestar folder the new release no longer has is moved out too (Polestar's own install step)"
  run --revert; rc=$?; [ $rc = 0 ] && [ "$(toc_version "$A/Polestar" Polestar)" = "0.4.5.1" ]; ok $? "--revert alone is a dry run"
  run --revert --apply; rc=$?; [ $rc = 0 ] && [ "$(toc_version "$A/Polestar" Polestar)" = "0.4.4" ] && [ -d "$A/Polestar_Old" ] && [ ! -d "$A/Polestar_Guides" ] && [ "$(toc_version "$B/$S/undone/Polestar" Polestar)" = "0.4.5.1" ]; ok $? "--revert --apply puts the old Polestar back and keeps the new one under undone/"
  run --revert --apply; rc=$?; [ $rc = 1 ] && grep -q "already" "$T/out.txt"; ok $? "a run that was already reverted is not reverted twice"
  fresh; run --zip "$Z" --retire-restedxp --apply; rc=$?; S="$(ls -1 "$B" | head -1)"
  [ $rc = 0 ] && [ ! -d "$A/RXPGuides" ] && [ ! -d "$A/RXPGuides_Bonhomme" ] && [ "$(cat "$B/$S/retired/RXPGuides/Guide.lua")" = "guide text" ] && [ -d "$B/$S/retired/RXPGuides_Bonhomme" ]; ok $? "--retire-restedxp moves RXPGuides and RXPGuides_Bonhomme to the backup, whole"
  [ -d "$A/ElvUI" ] && [ -d "$A/BonhommeHUD" ]; ok $? "and no other addon"
  run --revert "$S" --apply; rc=$?; [ $rc = 0 ] && [ "$(cat "$A/RXPGuides/Guide.lua")" = "guide text" ] && [ -d "$A/RXPGuides_Bonhomme" ] && [ ! -d "$A/Polestar" ]; ok $? "--revert STAMP --apply brings RestedXP back and takes Polestar out"
  fresh; run --retire-restedxp --apply; rc=$?; [ $rc = 0 ] && [ ! -d "$A/RXPGuides" ] && [ ! -d "$A/Polestar" ]; ok $? "--retire-restedxp without a zip only moves the two RestedXP folders"
  fresh; run --retire-restedxp; rc=$?; [ $rc = 0 ] && [ -d "$A/RXPGuides" ]; ok $? "and is a dry run without --apply"
  rm -rf "$A/RXPGuides" "$A/RXPGuides_Bonhomme"; run --retire-restedxp --apply; rc=$?; [ $rc = 0 ] && grep -q "not installed" "$T/out.txt"; ok $? "with no RestedXP folder there is nothing to move, and that is said"
  fresh; PSX="$PSWOW" run --zip "$Z" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ] && grep -q "closed" "$T/out.txt"; ok $? "STOP when the game is running"
  PSWATCH="$T/ps_watch.sh"; { cat "$PSOK"; echo 'echo "/usr/bin/python3 -I -B /Users/x/WoW-backups/state/bin/bhud_state.py --if-newer --find /Applications/World of Warcraft/_forever_ /Users/x/WoW-backups/state"'; } > "$PSWATCH"; chmod +x "$PSWATCH"
  fresh; PSX="$PSWATCH" run --zip "$Z"; rc=$?; [ $rc = 0 ] && ! grep -q "is running" "$T/out.txt"; ok $? "the state page watcher is not the game (16 Dec 2026)"
  fresh; PSX="$PSBAD" run --zip "$Z" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ] && grep -q "cannot tell whether the game is running" "$T/out.txt"; ok $? "STOP when the process list is too short to trust, as in a sandbox (fail closed)"
  fresh; PSX="$PSBAD" run --zip "$Z"; rc=$?; [ $rc = 1 ] && grep -q "cannot tell whether the game is running" "$T/out.txt"; ok $? "... and the dry run stops there too, so a sandboxed run says so at once"
  fresh; rm -rf "$G/World of Warcraft.app"; run --zip "$Z" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP when the folder is not a game folder"
  fresh; run --apply; rc=$?; [ $rc = 2 ] || [ $rc = 1 ]; ok $? "STOP with neither a zip nor --retire-restedxp"
  fresh; run --zip "$T/nothing.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP when the zip is not there"
  echo "not a zip" > "$T/bad.zip"; run --zip "$T/bad.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP when the file is not a zip"
  mkzip Evil-1.zip 0.4.5.1 "ElvUI/ElvUI.toc"; run --zip "$T/Evil-1.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ] && [ "$(toc_version "$A/ElvUI" ElvUI)" = "v16.04" ]; ok $? "STOP when the zip holds a folder that is not Polestar's (it would have overwritten ElvUI)"
  mkzip Evil-2.zip 0.4.5.1 "loose.lua"; run --zip "$T/Evil-2.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP when the zip holds a file outside any folder"
  mkzip Evil-3.zip 0.4.5.1 "Polestar_Bad Name/x.lua"; run --zip "$T/Evil-3.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP on a folder name with anything but letters, digits and underscores after Polestar_"
  rm -rf "$T/src"; mkdir -p "$T/src/Polestar_Guides"; echo x > "$T/src/Polestar_Guides/Polestar_Guides.toc"; ( cd "$T/src" && zip -q -r "$T/Evil-4.zip" . ); run --zip "$T/Evil-4.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar_Guides" ]; ok $? "STOP when the zip has no Polestar/Polestar.toc"
  rm -rf "$T/src"; mkdir -p "$T/src/Polestar"; printf '## Title: Polestar\n' > "$T/src/Polestar/Polestar.toc"; ( cd "$T/src" && zip -q -r "$T/Evil-5.zip" . ); run --zip "$T/Evil-5.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "STOP when Polestar.toc has no version line"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1],"w"); z.writestr("Polestar/Polestar.toc","## Title: Polestar\n## Version: 9\n"); z.writestr("Polestar/../../climbed.lua","x"); z.close()' "$T/Evil-6.zip"
    run --zip "$T/Evil-6.zip" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ] && [ ! -f "$G/climbed.lua" ] && [ ! -f "$G/Interface/climbed.lua" ]; ok $? "STOP when an entry climbs out with .. (nothing is unpacked)"
  fi
  mkzip Polestar-0.4.5.1.zip 0.4.5.1; fresh
  printf '%s  Polestar-0.4.5.1.zip\n%s  Polestar_Recorder-0.4.5.1.zip\n' "$(sha "$Z")" "0000000000000000000000000000000000000000000000000000000000000000" > "$T/SHA256SUMS"
  run --zip "$Z" --sums "$T/SHA256SUMS" --apply; rc=$?; [ $rc = 0 ] && grep -q "matches SHA256SUMS" "$T/out.txt" && [ -d "$A/Polestar" ]; ok $? "--sums: a zip whose SHA-256 is the listed one is installed"
  fresh; printf '%s  Polestar-0.4.5.1.zip\n' "1111111111111111111111111111111111111111111111111111111111111111" > "$T/SHA256SUMS"
  run --zip "$Z" --sums "$T/SHA256SUMS" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "--sums: STOP when the SHA-256 is not the listed one"
  printf '%s  Other.zip\n' "$(sha "$Z")" > "$T/SHA256SUMS"; run --zip "$Z" --sums "$T/SHA256SUMS" --apply; rc=$?; [ $rc = 1 ] && [ ! -d "$A/Polestar" ]; ok $? "--sums: STOP when SHA256SUMS does not list a file of the zip's name"
  fresh; run --list-backups; rc=$?; [ $rc = 0 ]; ok $? "--list-backups with no backup yet"
  [ "$(sed -n '/^A="\$ROOT\/Interface\/AddOns"$/,$p' "$SELF" | grep -c 'rm -rf')" = 1 ] && sed -n '/^A="\$ROOT\/Interface\/AddOns"$/,$p' "$SELF" | grep 'rm -rf' | grep -q 'rm -rf "\$WORK"'; ok $? "the real run removes one thing only: its own temporary unpack folder"
  rm -rf "$T"; echo ""; echo "==== $PASS passed, $FAIL failed ===="; [ "$FAIL" -eq 0 ]; exit $?
fi

A="$ROOT/Interface/AddOns"

# ---------------------------------------------------------------- list
if [ "$LIST" -eq 1 ]; then
  [ -d "$BACKUPS" ] || { say "no backup yet under $BACKUPS"; exit 0; }
  for d in "$BACKUPS"/*/; do [ -f "$d/manifest.txt" ] || continue
    say "$(basename "$d"): $(grep -c '^installed ' "$d/manifest.txt") put in, $(grep -c '^replaced ' "$d/manifest.txt") replaced, $(grep -c '^retired ' "$d/manifest.txt") retired$([ -f "$d/reverted.txt" ] && echo ', reverted')"
  done; exit 0
fi

# ---------------------------------------------------------------- gates shared by every run that writes
gates() {
  step "Gate 1: the game is closed"
  PSOUT="$($PS_CMD 2>/dev/null)" || PSOUT=""
  NPS=$(printf '%s\n' "$PSOUT" | grep -c . || true)
  # a Mac shows hundreds of processes. A sandboxed shell shows only its own few: then nothing here can say the game is
  # closed, so nothing is touched (the other installers of this repository hold the same line, at 50).
  [ "$NPS" -ge 50 ] || die "the process list returned $NPS lines, so I cannot tell whether the game is running. Not touching anything. In a Claude Code session, run this in the Mac's Terminal panel, not in the session's own shell."
  if printf '%s\n' "$PSOUT" | grep -iE "$GAME_RE" >/dev/null; then
    die "World of Warcraft is running. The game must be closed: quit it, then run this again."
  fi
  say "   game is closed"
  step "Gate 2: the game folder"
  { [ -d "$A" ] && [ -d "$ROOT/WTF" ] && [ -d "$ROOT/World of Warcraft.app" ]; } || die "'$ROOT' is not a game folder"
  say "   $ROOT"
}

# ---------------------------------------------------------------- revert
if [ "$REVERT" -eq 1 ]; then
  gates
  if [ -z "$REVERT_STAMP" ]; then REVERT_STAMP="$(ls -1 "$BACKUPS" 2>/dev/null | LC_ALL=C sort | tail -1)"; fi
  D="$BACKUPS/$REVERT_STAMP"
  { [ -n "$REVERT_STAMP" ] && [ -f "$D/manifest.txt" ]; } || die "no backup '$REVERT_STAMP' under $BACKUPS (--list-backups lists them)"
  [ ! -f "$D/reverted.txt" ] || die "the run $REVERT_STAMP was already reverted"
  step "Revert of the run $REVERT_STAMP"
  grep '^installed ' "$D/manifest.txt" | while IFS=' ' read -r _ n; do say "   take out   $n  (to $REVERT_STAMP/undone/)"; done
  grep -E '^(replaced|retired) ' "$D/manifest.txt" | while IFS=' ' read -r kind n; do say "   put back   $n  (was $kind)"; done
  if [ "$APPLY" -ne 1 ]; then step "Next"; say "   Dry run. Add --apply to do it."; exit 0; fi
  FP0="$(wtf_fingerprint)"
  mkdir -p "$D/undone" || die "could not write to $D"
  grep '^installed ' "$D/manifest.txt" | while IFS=' ' read -r _ n; do
    polestar_name "$n" || continue
    [ -d "$A/$n" ] && { mv "$A/$n" "$D/undone/$n" || exit 1; }
  done || die "could not move a folder out; look at $A and $D"
  grep -E '^(replaced|retired) ' "$D/manifest.txt" | while IFS=' ' read -r kind n; do
    [ -d "$D/$kind/$n" ] || continue
    [ ! -e "$A/$n" ] || { echo "   $n is in AddOns already: the backup's copy stays in $D/$kind/" >&2; continue; }
    mv "$D/$kind/$n" "$A/$n" || exit 1
  done || die "could not move a folder back; look at $A and $D"
  date -u '+%Y-%m-%dT%H:%M:%SZ' > "$D/reverted.txt"
  [ "$(wtf_fingerprint)" = "$FP0" ] || die "the WTF folder changed during the revert. Stop and look."
  step "Done"; say "   The run $REVERT_STAMP is undone. Nothing under WTF was touched."; exit 0
fi

[ -n "$ZIP" ] || [ "$RETIRE" -eq 1 ] || usage
gates

# ---------------------------------------------------------------- the zip
WORK=""; NEWV=""; NAMES=""
cleanup() { [ -n "$WORK" ] && [ -d "$WORK" ] && rm -rf "$WORK"; }
trap cleanup EXIT
if [ -n "$ZIP" ]; then
  step "Gate 3: the zip is a Polestar release"
  [ -f "$ZIP" ] || die "no file at $ZIP"
  LISTING="$(unzip -Z1 "$ZIP" 2>/dev/null)" || die "$ZIP is not a zip this machine can read"
  [ -n "$LISTING" ] || die "$ZIP is empty"
  BAD="$(printf '%s\n' "$LISTING" | awk -F/ '
    /^\// || /(^|\/)\.\.(\/|$)/ || /\\/ { print "path: " $0; next }
    NF < 2 { print "outside a folder: " $0; next }
    $1 != "Polestar" && $1 !~ /^Polestar_[A-Za-z0-9_]+$/ { print "not a Polestar folder: " $0 }' | head -5)"
  [ -z "$BAD" ] || die "the zip holds entries a Polestar release does not have, nothing was unpacked:
$BAD"
  printf '%s\n' "$LISTING" | grep -qx 'Polestar/Polestar.toc' || die "the zip has no Polestar/Polestar.toc"
  ZSHA="$(sha "$ZIP")"
  if [ -n "$SUMS" ]; then
    [ -f "$SUMS" ] || die "no file at $SUMS"
    WANT="$(awk -v n="$(basename "$ZIP")" '{ f = $2; sub(/^\*/, "", f); if (f == n) { print $1; exit } }' "$SUMS")"
    [ -n "$WANT" ] || die "$(basename "$SUMS") does not list a file named $(basename "$ZIP")"
    [ "$WANT" = "$ZSHA" ] || die "the zip's SHA-256 ($ZSHA) is not the one $(basename "$SUMS") lists ($WANT). Fetch it again."
    say "   SHA-256 $ZSHA matches SHA256SUMS"
  else
    say "   SHA-256 $ZSHA: not checked against anything (give --sums with the release's SHA256SUMS to check it)"
  fi
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/polestar-unzip.XXXXXX")" || die "no temporary folder"
  unzip -q "$ZIP" -d "$WORK" || die "could not unpack $ZIP"
  [ -z "$(find "$WORK" -type l -print | head -1)" ] || die "the zip holds a symbolic link; a Polestar release has none"
  NEWV="$(toc_version "$WORK/Polestar" Polestar)"
  [ -n "$NEWV" ] || die "Polestar/Polestar.toc has no version line"
  NAMES="$(cd "$WORK" && ls -1 | LC_ALL=C sort)"
  for n in $NAMES; do polestar_name "$n" || die "unexpected folder '$n' in the zip"; done
  say "   Polestar $NEWV: $(printf '%s\n' "$NAMES" | wc -l | tr -d ' ') folders ($(printf '%s' "$NAMES" | tr '\n' ' '))"
fi

# ---------------------------------------------------------------- the plan
step "Plan"
OLD=""
if [ -n "$ZIP" ]; then
  for d in "$A"/Polestar "$A"/Polestar_*; do [ -d "$d" ] || continue; n="$(basename "$d")"; polestar_name "$n" && OLD="$OLD $n"; done
  OLDV="$(toc_version "$A/Polestar" Polestar)"
  say "   Polestar installed now: ${OLDV:-not installed}$([ -n "$OLD" ] && echo " ($(echo $OLD | wc -w | tr -d ' ') folders, all moved to the backup)")"
  say "   to put in: Polestar $NEWV"
fi
RET=""
if [ "$RETIRE" -eq 1 ]; then
  for n in $RETIRED_NAMES; do if [ -d "$A/$n" ]; then RET="$RET $n"; say "   to move out: $n $(toc_version "$A/$n" "$n")"; else say "   $n: not installed, nothing to move"; fi; done
else
  for n in $RETIRED_NAMES; do [ -d "$A/$n" ] && say "   $n stays (add --retire-restedxp to move it to the backup)"; done
fi
say "   ElvUI, Overlord, BonhommeHUD, BonhommeGuide, N64HUD and the WTF folder: not touched"
if [ "$APPLY" -ne 1 ]; then step "Next"; say "   Dry run complete, nothing was written. Add --apply to do it."; exit 0; fi
[ -n "$ZIP" ] || [ -n "$RET" ] || { step "Done"; say "   Nothing to do."; exit 0; }

# ---------------------------------------------------------------- apply
STAMP="$(date '+%Y%m%dT%H%M%S')"; D="$BACKUPS/$STAMP"
[ ! -e "$D" ] || die "a backup named $STAMP exists already; run again in a second"
FP0="$(wtf_fingerprint)"
mkdir -p "$D/replaced" "$D/retired" || die "could not make $D"
: > "$D/manifest.txt"
step "Apply (backup $STAMP)"
for n in $OLD; do mv "$A/$n" "$D/replaced/$n" || die "could not move $n to the backup; nothing else was changed after it"; echo "replaced $n" >> "$D/manifest.txt"; say "   moved out   $n"; done
for n in $RET; do mv "$A/$n" "$D/retired/$n" || die "could not move $n to the backup"; echo "retired $n" >> "$D/manifest.txt"; say "   retired     $n"; done
for n in $NAMES; do
  cp -R "$WORK/$n" "$A/$n" || die "could not copy $n into AddOns. Undo with: --revert $STAMP --apply"
  echo "installed $n" >> "$D/manifest.txt"; say "   put in      $n"
done
if [ -n "$ZIP" ]; then
  for n in $NAMES; do
    [ "$(cd "$WORK/$n" && find . -type f | wc -l | tr -d ' ')" = "$(cd "$A/$n" && find . -type f | wc -l | tr -d ' ')" ] || die "$n in AddOns does not hold the files of the zip. Undo with: --revert $STAMP --apply"
  done
  [ "$(toc_version "$A/Polestar" Polestar)" = "$NEWV" ] || die "Polestar in AddOns is not $NEWV. Undo with: --revert $STAMP --apply"
  echo "zip $(basename "$ZIP") $ZSHA version $NEWV" >> "$D/manifest.txt"
fi
[ "$(wtf_fingerprint)" = "$FP0" ] || die "the WTF folder changed during the run. Stop and look. Undo with: --revert $STAMP --apply"
step "Done"
[ -n "$ZIP" ] && say "   Polestar $NEWV is in the game's AddOns folder."
[ -n "$RET" ] && say "   Moved to the backup:$RET (their saved settings under WTF are untouched)."
say "   Nothing under WTF was touched. Undo this run: bash $(basename "$SELF") --revert $STAMP --apply"
say "   In game: tick Polestar on the AddOns screen (and Load out of date AddOns if it is greyed). /polestar opens its guide,"
say "   /bhud polestar says what BonhommeHUD found, and Polestar's settings, Look, Theme has the Bonhomme skin."
