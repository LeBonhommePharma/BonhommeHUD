# The line you can give to somebody else

This folder makes the short line that installs or updates BonhommeHUD on anybody's computer. It is online since Dec 24, 2026.

What to give is one link, `thebonhomme.com/bhud`. Its page shows the line for the computer it is opened on, with a Copy button. The game has to
be closed.

On a Mac, in Terminal:

```
curl -fsSL https://thebonhomme.com/bhud/mac | bash
```

On Windows 10 or 11, in PowerShell:

```
irm https://thebonhomme.com/bhud/win | iex
```

## What it does

The same line installs BonhommeHUD the first time and updates it after. It finds the game by itself, checks the download against its SHA-256,
moves the copy that was there into `_forever_/BonhommeHUD-backups`, and touches nothing else: no saved setting, no other add-on. Its last lines say
DONE, or STOP and why: the game is open, the download is not whole, the game is not found. After a STOP every file is as it was.

| | Mac | Windows |
| --- | --- | --- |
| Undo | `\| bash -s -- --undo` at the end | `$env:BHUD_UNDO = 1;` before the line |
| A game in an unusual folder | `\| bash -s -- --game "FOLDER"` at the end | `$env:BHUD_GAME = 'FOLDER';` before the line |

## Files

- `mac.sh` and `win.ps1`: what the two lines run.
- `page.html`: the page behind the link, written by `page/make.py` out of the parts in `page/`, which says what each part is. The line comes first:
  the one for the visitor's computer, both when the page does not know it or scripts are off, and a link to the zip for anybody who would rather
  unpack it by hand. Under it the interface to play with, with and without the add-on. It counts nobody and loads nothing from another site: its
  own policy forbids it. Its colours, letters, logo and day and night switch are the site's own. Where each bar stands comes from
  `page/places.json`, and how far eyes travel from `page/eyes.json`: copy new ones in when a version moves something, and run `page/make.py`.
- `build.py OUT`: writes what goes online (`index.html` and its `art/`, `mac`, `win`, `latest.txt`, the zip under two names) into a folder. It
  publishes nothing. It leaves out `PlanData.lua` (made-up prices, for the tests) and stops while the add-on cannot run without it.
- `READ-ME.txt`: goes in the zip.
- `test_online.py`: types the page's own lines, from the address it is online at, on a made-up game. Only for a computer without the game:
  `machines.yml` runs it at GitHub.
- `test_share.py`: builds, serves the folder on this computer and runs the real lines on made-up games. `--bash PATH` and `--pwsh COMMAND`
  for another bash or PowerShell. Part of `tests/run.sh`.
- `machines.yml`: the same test on a real Mac and a real Windows PC at GitHub, started by hand. It is
  `.github/workflows/machines.yml`.
