# BonhommeSync

Its version is the `## Version:` line of [`addons/BonhommeSync/BonhommeSync.toc`](../addons/BonhommeSync/BonhommeSync.toc).

A small addon for WoW Forever (interface 16001) that saves a snapshot of the character being played, so progress can be read outside the game. One saved file holds all characters.

## What it saves, and when

- **When:** at login, at logout, at each level-up, and on `/bsync`. While playing it also refreshes the part that changed (bags, skills, spells, gear, quests, gold) a few seconds after the change. It skips its scans in combat and catches up when the fight ends.
- **What:** level and XP, rested XP, gold, zone and coordinates, hearth location, stats, skills and professions, known spells, talents, equipped gear, bag contents, bank contents (read while the bank window is open, and again as it closes), the quest log, PvP rank, /played, one line per level-up with /played at that moment, and one line per session (login and logout time, level, zone, gold, /played).
- **What it leaves out:** the realm name, the account name, chat, other players.
- **What it does to the game:** nothing. It reads; it changes no setting and sends nothing. It asks for /played once per login, so two "Time played" lines show in chat.

The game writes the file when you log out or type `/reload`: `WTF/Account/<account>/SavedVariables/BonhommeSync.lua` under the game folder.

## Commands

- `/bsync` saves now and says what it saved. The file on disk still only changes at logout or `/reload`.

## From the saved file to JSON

`bsync_export.py BonhommeSync.lua state.json [probe.json]` parses the saved file (it does not run it) and writes the same data as JSON. Python 3, no packages.
It ends with 0 when the JSON was written, 1 when the saved file could not be read (missing, cut short, not BonhommeSync's), 2 when it was called wrongly. It never writes over its input, and it writes each output to a temporary file first, so a failure leaves the earlier JSON whole.

```
{ "exported_at", "schema": 1, "addon", "client": { "version", "build", "toc" }, "updated",
  "characters": { "<first name> <surname>": {
      "name", "firstName", "surname", "class", "classFile", "race", "faction", "level", "levelFrac", "xp", "xpMax", "rested", "resting", "money",
      "played":   { "total", "level", "at" },                       seconds
      "location": { "zone", "subzone", "map", "mapID", "x", "y", "bind", "instance" },
      "stats":    { "strength", ..., "spirit", "armor", "healthMax", "manaMax", "spellPower": { "shadow", ... }, "healing", "crit", "manaRegen", ... },
      "skills":   [ { "name", "rank", "max", "group", "id" } ],      "skillsFrom": which game call answered
      "spells":   [ { "name", "rank", "id", "passive", "tab" } ],    "spellsFrom"
      "talents":  [ { "name", "rank", "max", ... } ],                "talentsFrom", "talentPoints": { "spent": [..], "unspent" }
      "equipment":[ { "slot", "id", "name", "quality" } ],
      "bags":     { "items": [ { "id", "name", "count", "quality" } ], "slots": { "total", "free" }, "at" },
      "bank":     same shape, present once the bank has been opened,
      "quests":   [ { "id", "title", "level", "complete" } ],
      "pvp":      { "rank", "rankName", "honor", ... },
      "levels":   [ { "level", "at", "epoch", "played" } ],
      "sessions": [ { "login", "logout", "levelIn", "levelOut", "zoneIn", "zoneOut", "moneyIn", "moneyOut", "playedIn", "playedOut" } ],
      "updated", "updatedEpoch", "reason", "fullAt",
      "errors":   { "<part>": "why that part could not be read, or that the earlier data was kept" } } },
  "probeError": present when the one-time listing of function names failed,
  "legacy":     { "<first name>": a table 1.0.0 filed under the first name alone, kept as it was } }
```

Each character is filed under its first name and surname. Forever gives every character two names and only the two together are unique; LP's three characters share the first name, so a table keyed by the first name alone (as in 1.0.0) held one character at a time, with parts of another one's (the bank). Look characters up by surname: Entropic, Enthalpic, Energetic. If the client gives no surname, the key is the first name and `#` with the last six hex digits of the character's GUID; if it gives neither, nothing is saved.

`money` is in copper. `x` and `y` are map percent. `levelFrac` is level plus the fraction of the bar.

## Limits

- Tested against a mock of the game, not in the client: `python3 test_bsync.py` (42 checks) and the audit tests `tests/test_bsync_audit.py` with `tests/wowmock.py` (secret values, the bank, skills, timers, the exporter). Every call is guarded: a call this client lacks leaves a gap in the snapshot, not an error. `skillsFrom`, `spellsFrom` and `talentsFrom` show which calls answered on the first login.
- Skills are read with Forever's own `C_SkillInfo` first (professions, First Aid, weapon and class skills), then with the older calls.
- A part that cannot be read keeps what was saved before, and `errors` says so. `/bsync` lists those parts.
- On first login after each patch it also lists the names of the game's function groups about Legacy, ranks, honor, favor, camps, talents and skills (`probe`), so a later version can read Legacy points and Rank Points. Names only.
- A crash or a forced quit skips the save, like for every addon.

## Changes

- 1.1.0: characters are filed under first name and surname, not the first name alone; a table 1.0.0 filed that way moves to `legacy`. Secret values are recognised before anything else is done with a value; skills through `C_SkillInfo`; the bank is read again while it is open; a failed part no longer wipes the other parts' error notes; no full scan after every fight; level fraction no longer rounds up to the next level; the exporter refuses to write over its input and writes atomically.
- 1.0.0: first version.
