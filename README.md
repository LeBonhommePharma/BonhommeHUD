# BonhommeHUD

An add-on for World of Warcraft: Forever (interface 16001), by Le Bonhomme Pharma. Free, MIT licence.

It adds swing timers, combat text on yourself, the auction prices you have seen and a few class macros to the game's own interface, and more on top of
ElvUI if you have it.

## Install or update

Close the game, then paste one line. The same line updates it later.

On a Mac, in Terminal:

```
curl -fsSL https://thebonhomme.com/bhud/mac | bash
```

On Windows 10 or 11, in PowerShell:

```
irm https://thebonhomme.com/bhud/win | iex
```

Its last lines say DONE when it worked. If they say STOP, they say why, and the add-on you had is untouched. The page behind it,
[thebonhomme.com/bhud](https://thebonhomme.com/bhud), has a Copy button for both and the lines that undo them; [share/README.md](share/README.md)
says what they do on your computer.

BonhommeHUD is made and played on a Mac. It has not been tried in the game on Windows.

### By hand

1. Close the game.
2. Download this repository (Code, Download ZIP) and unzip it.
3. Put its folder `addons/BonhommeHUD` into `World of Warcraft/_forever_/Interface/AddOns`. To update, delete the BonhommeHUD folder that is there
   first. Your settings are kept elsewhere.
4. Start the game. BonhommeHUD is in the AddOns list on the character screen.

### Remove it

First type `/bhud revert` twice in the game, or your own health and mana bar stays on the screen: the game keeps that switch itself. Then close the
game and delete the BonhommeHUD folder.

## What it does

Part of it works on the game's own interface, and part of it needs ElvUI. ElvUI comes from its own authors, and none of its code is in here.

### On the game's own interface

These are on from the first login, with ElvUI or without.

- **Your bars around your character,** following your zoom: health and mana, cast bar and swing or wand timer below you, what is on you to their
  left, the cooldown icons to their right. With the camera close, or with tall action bars, they stand right on top of the action bars instead.
  A row that you placed in Edit Mode stays where it is. `/bhud around off` puts everything back where it was. If you had BonhommeHUD before it
  could do this, nothing moves until you type `/bhud around on`. Not yet seen in the game, only in the checks below.
- **Swing timers** for warriors, rogues, paladins, shamans, druids and hunters, and a **shot or wand timer** for hunters, priests, mages and warlocks.
  They take the place of the game's own. The swing timers stay off in a healing or casting spec, and all of them start off when another add-on
  draws its own.
- **Combat text on yourself:** a plain swing in white, an ability of a weapon in yellow, any other hit in the colour of its school, a heal in mint,
  and the buffs and debuffs that land on you and fade. White, yellow and mint numbers have their school's colour around them.
- **Auction prices you have seen before,** on an item's tooltip and in a list beside the auction house. It starts empty and fills as you browse.
- **Macros that aim at who is under your cursor,** for a priest, a paladin or a shaman, and one press for a paladin's blessings. You drag them onto
  your bars yourself.
- **Shortcuts** with Ctrl+Shift for the potion, bandage, food and the like that you carry, for your class's buffs and for the emotes. `/bhud keys` lists them.

The macros and the shortcuts for items and buffs go by English names, so they need the game in English.

### With ElvUI

| What | When |
| --- | --- |
| A player's level, large, at the left end of the nameplate, in the difficulty colours that the game's own nameplates use. Class colours stay as they are | by itself |
| For a priest or a paladin, a faded icon for the buff that a friend is missing: on the nameplates of your party and of the friend you target. Not yet seen in the game, only in the checks below | by itself, and on party frames after `/bhud party on` |
| Softened corners on bars, buttons, unit frames, nameplates, tooltips and bags. Without ElvUI, only on the swing timers and the game's cooldown icons | by itself |
| On a friendly player's nameplate what you cast or could cast and what you can take off; on an enemy's your own debuffs, crowd control and big saves | after `/bhud plates on` |
| On party frames what you can take off, the buffs you cast and crowd control; on raid frames what you can take off | after `/bhud party on` |

The last two change the ElvUI profile you use, and `off` in place of `on` puts back what was there. The other three have an off switch too:
`/bhud levels off`, `/bhud missing off`, `/bhud corners off`.

### Only on the author's own screen

The commands that switch between screens (`/bhud mac`, `s8`, `desk` and `tv`) need the author's ElvUI profiles, which are not in here.

`/bhud help` lists every command in the game, `/bhud check` says what loaded, and [docs/WOW_UI_COMMANDS.md](docs/WOW_UI_COMMANDS.md) is the full page.
With [Polestar](https://github.com/fitzforge/polestar), the levelling guide by its own authors, `/bhud polestar` says what the two do together.

## What it changes by itself

From the first login it sets some of the game's own settings: nameplates, targeting, mouseover casting, combat text, the damage meter and the cooldown
icons. It sets them again at every login and change of zone, so changing one of them in the game's options does not last. For somebody new it also
moves the bars and icons around the character. `/bhud revert`, typed twice within 15 seconds, puts back what was there, and nothing is set again
until `/bhud apply`.

A shortcut that is already yours is left alone, and `/bhud keys off` gives all of them back. It keeps a record of your characters in the game's own
saved settings on your computer and sends it nowhere.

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
