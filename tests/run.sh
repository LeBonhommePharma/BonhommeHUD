#!/bin/bash
# Every check that needs no game, from the repository root. Needs python3 with lupa (python3 -m pip install lupa).
# Exit 1 when any check fails.
#
# No version number is written in this file. Each addon's version is the "## Version:" line of its .toc, read here
# when the checks run ($(v BonhommeHUD)), so a release changes its .toc and never this file. Each addon has its own
# block below: put a new check at the end of its addon's block, so two addons' pull requests never edit
# neighbouring lines (git refuses that, which is how pull requests 14 and 15 collided on 13 Dec 2026).
# tools/check_versions.py, run first, fails if a version number is written here or in README.md.
set -u
cd "$(dirname "$0")/.." || exit 2
fail=0
run() {
  name="$1"; shift
  printf '\n== %s\n' "$name"
  if "$@" > /tmp/bonhomme-check.$$ 2>&1; then tail -n 2 /tmp/bonhomme-check.$$; else cat /tmp/bonhomme-check.$$; echo "FAILED: $name"; fail=1; fi
}
v() { python3 -B tools/check_versions.py --get "$1" 2>/dev/null || echo "(no version in $1.toc)"; }

printf '== versions, read from each addon'"'"'s .toc\n'
python3 -B tools/check_versions.py --list | sed 's/^/   /'

# whole repository
run "privacy check (names, realms, account folder, e-mail)" python3 -B tools/privacy_check.py .
run "versions: each .toc is the one place a version is written" python3 -B tools/check_versions.py
run "versions: the check catches each fault put in"       python3 -B tools/check_versions.py --selftest
run "commands: every slash command is on docs/WOW_UI_COMMANDS.md" python3 -B tools/check_commands.py
run "commands: the check catches a missing one"           python3 -B tools/check_commands.py --selftest

# BonhommeHUD
run "BonhommeHUD $(v BonhommeHUD), mock game"            python3 -B tests/test_bonhommehud.py
run "BonhommeHUD $(v BonhommeHUD) portrait, ElvUI portrait, migration, bars" python3 -B tests/test_bonhommehud_174.py
run "BonhommeHUD $(v BonhommeHUD) wand, cast bar, no combat log"  python3 -B tests/test_bonhommehud_swing.py
run "BonhommeHUD $(v BonhommeHUD) swing and wand bars, adversarial pass" python3 -B tests/test_bonhommehud_swing_audit.py
run "BonhommeHUD $(v BonhommeHUD) blessings on one press, mock game" python3 -B tests/test_bonhommehud_bless.py
run "BonhommeHUD $(v BonhommeHUD) state record, mock game" python3 -B tests/test_bonhommehud_state.py
run "BonhommeHUD $(v BonhommeHUD) /bhud sync, one profile, class colours, mint for the rest, mock game" python3 -B tests/test_bonhommehud_uniform.py
run "BonhommeHUD state record, from the game to the page" python3 -B tests/test_bhud_state_export.py
run "state page writer self-test"             python3 -B tools/bhud_state.py --selftest
run "state page script and watcher self-test" bash tools/bhud_state.sh selftest
run "BonhommeHUD $(v BonhommeHUD) panels: no backgrounds, /bhud panels" python3 -B tests/test_bonhommehud_panels.py
run "BonhommeHUD $(v BonhommeHUD), Polestar: the skin, the record, /bhud polestar" python3 -B tests/test_bonhommehud_polestar.py
run "BonhommeHUD $(v BonhommeHUD), the highlight is the class colour" python3 -B tests/test_bonhommehud_highlight.py
run "BonhommeHUD $(v BonhommeHUD), the last pass: fixes, quieter handlers, /bhud check, help by word" python3 -B tests/test_bonhommehud_check.py
run "BonhommeHUD $(v BonhommeHUD), every command and every event with good and bad input" python3 -B tests/test_bonhommehud_sweep.py
run "BonhommeHUD $(v BonhommeHUD), /bhud all: the login pass, one line at login, one line to type" python3 -B tests/test_bonhommehud_all.py
run "BonhommeHUD $(v BonhommeHUD), haptics signal squares and the Mac helper's decoder" python3 -B tests/test_bonhommehud_haptics.py
run "BonhommeHUD $(v BonhommeHUD), client settings and class macros with ElvUI on a HUD profile, on another, and without it" python3 -B tests/test_bonhommehud_noelvui.py
run "BonhommeHUD $(v BonhommeHUD), Samsung ViewFinity S8 (4K 60Hz HDMI) screen profile and /bhud auto" python3 -B tests/test_bonhommehud_s8.py
run "BonhommeHUD $(v BonhommeHUD) ViewFinity S8 layout: real sizes, undo, your own changes, the game's frames" python3 -B tests/test_bonhommehud_s8_layout.py
run "BonhommeHUD $(v BonhommeHUD) ViewFinity S8 commands on a key: stray, repeated and badly timed presses" python3 -B tests/test_bonhommehud_s8_failsafe.py
run "BonhommeHUD $(v BonhommeHUD) ViewFinity S8 login on another profile, three characters in turn, /bhud speed" python3 -B tests/test_bonhommehud_s8_login.py
run "BonhommeHUD $(v BonhommeHUD) ViewFinity S8 side action bars level with the middle one, and the way back" python3 -B tests/test_bonhommehud_s8_level.py
run "BonhommeHUD $(v BonhommeHUD) console keys: the best item carried, buffs by class, emotes, in and out of a fight" python3 -B tests/test_bonhommehud_keys.py
run "BonhommeHUD $(v BonhommeHUD) buffs and debuffs on players' nameplates, friendly nameplates off in cities" python3 -B tests/test_bonhommehud_plates.py
run "BonhommeHUD $(v BonhommeHUD) party and raid frames: what you can take off, the buffs you cast" python3 -B tests/test_bonhommehud_party.py
run "BonhommeHUD $(v BonhommeHUD) your own bar: under your feet at every zoom, its glide, its size, Edit Mode" python3 -B tests/test_bonhommehud_under.py
run "BonhommeHUD $(v BonhommeHUD) cast bar and swing bars under your own bar: places, room for a cast, ElvUI's frames, off" python3 -B tests/test_bonhommehud_near.py
run "BonhommeHUD $(v BonhommeHUD) your own effects beside your bar: which, the shield, off" python3 -B tests/test_bonhommehud_effects.py
run "BonhommeHUD $(v BonhommeHUD) combat text on yourself: every kind of news, a crowded fight, off" python3 -B tests/test_bonhommehud_text.py
run "BonhommeHUD $(v BonhommeHUD) the three fonts of the combat text: one width, one place, the same line all round" python3 -B tests/test_text_fonts.py
run "BonhommeHUD $(v BonhommeHUD) softened corners on icons: ElvUI's and ours, off, a client without the pieces" python3 -B tests/test_bonhommehud_round.py
run "BonhommeHUD $(v BonhommeHUD) softened corners on the whole screen: buttons, bars, frames, nameplates, off and on" python3 -B tests/test_bonhommehud_soft.py
run "BonhommeHUD $(v BonhommeHUD) softened corners on tooltips, bags and the character sheet, off and on" python3 -B tests/test_bonhommehud_windows.py
run "BonhommeHUD $(v BonhommeHUD) the buff a friend is missing: party frames and nameplates, never a crowd" python3 -B tests/test_bonhommehud_missing.py
run "BonhommeHUD $(v BonhommeHUD) players' levels on nameplates, in the colour of the game's difficulty" python3 -B tests/test_bonhommehud_levels.py
run "BonhommeHUD $(v BonhommeHUD) your bars under your character on any screen: 1080p, 1440p, 4K, an ultrawide, with and without ElvUI, on and off again" python3 -B tests/test_bonhommehud_around.py
run "BonhommeHUD $(v BonhommeHUD) on ElvUI's own code: a level held back on its target frame and tooltip, the party frames of a fresh profile" python3 -B tests/test_bonhommehud_elvui_code.py
run "BonhommeHUD $(v BonhommeHUD) auction prices: what an item asks now beside its own other days, on the tooltip and in the list" python3 -B tests/test_bonhommehud_prices.py
run "BonhommeHUD $(v BonhommeHUD) on somebody else's computer: no price table, none of the HUD's ElvUI profiles" python3 -B tests/test_bonhommehud_friend.py

# N64HUD
run "N64HUD, Lua tests"                       python3 -B tests/run_lua_tests.py addons/N64HUD/N64HUD.lua addons/N64HUD/tests/test_n64hud.lua
run "N64HUD $(v N64HUD), on Lua 5.1 as the game runs it" python3 -B tests/run_lua_tests.py --lua51 addons/N64HUD/N64HUD.lua addons/N64HUD/tests/test_n64hud.lua

# BonhommeSync
run "BonhommeSync, mock game"                 python3 -B sync/test_bsync.py
run "BonhommeSync, character names"           python3 -B sync/test_names.py
run "BonhommeSync, reader"                    python3 -B sync/test_read.py

# installers and tools
run "installers carry the addon folders"      python3 -B installers/src/build_hud_installers.py --check
run "installer self-test: ElvUI profile"      bash installers/install_elvui_profile.sh --selftest
run "installer self-test: BonhommeHUD"        bash installers/install_bonhommehud.sh --selftest
run "installer self-test: N64HUD"             bash installers/install_n64hud.sh --selftest
run "installer self-test: Polestar"           bash installers/install_polestar.sh --selftest
run "installers: one rule tells the game from other programs" bash tests/test_installers.sh
run "snapshot tool self-test"                 bash tools/bonhomme_ui.sh selftest
run "the shared line for somebody else, Mac half on made-up games" python3 -B share/test_share.py --only mac
if command -v pwsh >/dev/null 2>&1; then run "the shared line for somebody else, Windows half" python3 -B share/test_share.py --only win
else printf '\n== the shared line for somebody else, Windows half\nNOT RUN: no PowerShell (pwsh) here\n'; fi
rm -f /tmp/bonhomme-check.$$
printf '\n%s\n' "$([ $fail -eq 0 ] && echo 'ALL CHECKS PASSED' || echo 'SOME CHECKS FAILED')"
exit $fail
