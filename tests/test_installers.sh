#!/bin/bash
# Every installer of this repository tells the game from other programs the same way (16 Dec 2026).
# The game is a program inside an .app bundle whose name starts with "World of Warcraft" or "Wow"; a process line that
# only names the game folder in its arguments (the state page watcher, an editor, this repository's own installers) is
# not the game. Before 16 Dec the installers matched "World of Warcraft" anywhere in a line, so the state page watcher,
# which runs every 30 minutes with the game folder in its arguments, stopped installs while the game was closed.
cd "$(dirname "$0")/.." || exit 2
PASS=0; FAIL=0
ok() { if [ "$1" = 0 ]; then PASS=$((PASS+1)); printf '  ok    %s\n' "$2"; else FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$2"; fi; }
LINE="GAME_RE='\\.app/Contents/MacOS/(World of Warcraft|Wow)'"
for f in installers/src/installer_generic.sh installers/src/installer_main.sh installers/install_polestar.sh \
         installers/install_elvui_profile.sh installers/install_bonhommehud.sh installers/install_n64hud.sh; do
  grep -qxF "$LINE" "$f"; ok $? "$f holds the one game rule"
  ! grep -q "World of Warcraft|/Wow" "$f"; ok $? "$f no longer matches the game folder's name anywhere in a line"
done
eval "$LINE"
is_game() { printf '%s\n' "$1" | grep -qiE "$GAME_RE"; }
for l in "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/World of Warcraft" \
         "/Applications/World of Warcraft/_forever_/World of Warcraft.app/Contents/MacOS/Wow -launcherlogin" \
         "/Applications/World of Warcraft/_classic_/World of Warcraft Classic.app/Contents/MacOS/World of Warcraft Classic" \
         "/Applications/World of Warcraft/_forever_/Wow.app/Contents/MacOS/Wow" \
         "/Applications/X/World of Warcraft.app/Contents/Helpers/WowVoiceProxy.app/Contents/MacOS/WowVoiceProxy"; do
  is_game "$l"; ok $? "the game: ${l##*/MacOS/}"
done
for l in "/usr/bin/python3 -I -B /Users/x/WoW-backups/state/bin/bhud_state.py --if-newer --find /Applications/World of Warcraft/_forever_ /Users/x/WoW-backups/state" \
         "vim /Applications/World of Warcraft/_forever_/WTF/Config.wtf" \
         "/bin/bash installers/install_bonhommehud.sh --install-root /Applications/World of Warcraft/_forever_ --apply" \
         "/Applications/Battle.net.app/Contents/MacOS/Battle.net" \
         "tail -f /Applications/World of Warcraft/_forever_/Logs/FrameXML.log"; do
  ! is_game "$l"; ok $? "not the game: ${l:0:70}"
done
printf '\n==== %d passed, %d failed ====\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
