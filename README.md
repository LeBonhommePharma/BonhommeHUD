# BonhommeHUD

An add-on for World of Warcraft: Forever (interface 16001), by Le Bonhomme Pharma. Free, MIT licence.

It works by itself on the game's own interface. With ElvUI or [Polestar](https://github.com/fitzforge/polestar) installed it dresses
and reads those too; both come from their own authors, and none of their code is in here.

## What it does

- **Nameplates:** the buffs and debuffs that matter on players, a player's level in the game's own difficulty colours, and class colour left
  alone.
- **Your own bar, cast bar and swing timers** close under your character, with what is on you beside them.
- **Party and raid frames:** what you can take off, the buffs you cast, and the buff a friend is missing.
- **One press for a paladin's blessings,** and class macros that aim at the friend under your cursor.
- **Auction prices you have seen before,** on an item's tooltip and in a list beside the auction house.
- **Combat text on yourself, softened corners, larger or smaller text,** each with its own off switch.

`/bhud help` lists every command in the game, `/bhud check` says what loaded, and [docs/WOW_UI_COMMANDS.md](docs/WOW_UI_COMMANDS.md) is the full page.

## Install or update, on Windows or a Mac

1. Close the game.
2. Download this repository (Code, Download ZIP) and unzip it.
3. Put its folder `addons/BonhommeHUD` into `World of Warcraft/_forever_/Interface/AddOns`. To update, delete the BonhommeHUD folder that is there
   first. Your settings are kept elsewhere.
4. Start the game. BonhommeHUD is in the AddOns list on the character screen.

It is made and played on a Mac, and has not been tried in the game on Windows.

[share/README.md](share/README.md) is about the one short line that does this by itself.

## What it changes by itself

At the first login it sets some of the game's own settings (nameplates, targeting, mouseover casting, combat text) and gives a priest, a
paladin or a shaman a few macros. It keeps what was there: `/bhud revert`, typed twice within 15 seconds, puts the settings back. It keeps a
record of your characters in the game's own saved settings on your computer and sends it nowhere.

## What is in here

| Path | What it is |
| --- | --- |
| `addons/BonhommeHUD` | the add-on |
| `addons/N64HUD` | shows a Nintendo 64 or Super Nintendo controller's buttons on the action bars |
| `addons/BonhommeSync`, `sync/` | saves a snapshot of a character, and turns it into JSON outside the game |
| `elvui/`, `hud/` | the author's own ElvUI profiles, and the scripts and drawings behind them |
| `helpers/haptics` | reads the add-on's signal squares and passes them on as vibration |
| `installers/`, `share/` | installers for a Mac, and the one short line for a Mac or Windows |
| `tools/`, `tests/` | makes the pictures and letters, reads saved files, and checks everything without the game |

The code speaks of three characters, Entropic (priest), Enthalpic (paladin) and Energetic (shaman). They are the
characters of the author, LP. The change logs name a few files of the author's working repository that are not here. The gold plan (`/bhud plan`) is closed in this copy: it needs a price table, and that one is not here.

## Checks

`bash tests/run.sh` runs everything that needs no game (`python3 -m pip install lupa` first). It cannot show how anything looks in the game.

## Credits

- Letters made from [Manrope](https://github.com/googlefonts/manrope), SIL Open Font License 1.1 (`addons/BonhommeHUD/fonts/OFL.txt`).
- Everything else: MIT, see [LICENSE](LICENSE).
- World of Warcraft belongs to Blizzard Entertainment, which has not made or endorsed any of this.
