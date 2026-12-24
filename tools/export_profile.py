#!/usr/bin/env python3
"""Refresh elvui/Bonhomme-HUD.lua from the game's own settings file, after you changed the interface in game.

  python3 tools/export_profile.py                              uses the most recently saved ElvUI.lua of the default client
  python3 tools/export_profile.py /path/to/ElvUI.lua
  python3 tools/export_profile.py /path/to/ElvUI.lua Bonhomme-TV-Desk     any profile; writes elvui/<profile>.lua
"""
import glob, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from svedit import SV  # noqa: E402

PROFILE = sys.argv[2] if len(sys.argv) > 2 else "Bonhomme-HUD"
if len(sys.argv) > 1:
    path = sys.argv[1]
else:
    files = glob.glob("/Applications/World of Warcraft/_forever_/WTF/Account/*/SavedVariables/ElvUI.lua")
    if not files:
        sys.exit("no ElvUI.lua found")
    path = max(files, key=os.path.getmtime)
s = SV(path)
a = s.resolve("ElvDB", ['["profiles"]', '["%s"]' % PROFILE], create=False)
if a is None:
    sys.exit('profile "%s" not found' % PROFILE)
lines = s.L[a:s.end(a) + 1]
out = os.path.join(HERE, "..", "elvui", PROFILE + ".lua")
open(out, "w", encoding="utf8", newline="\n").write("\n".join(lines) + "\n")
print("wrote elvui/%s.lua, %d lines" % (PROFILE, len(lines)))
