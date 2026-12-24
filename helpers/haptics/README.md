# Haptics: the MX Master 4 buzzes on WoW events

A test version, built 14 Dec 2026 before the mouse arrived. **Nothing here has run on a Mac or on an MX Master 4 yet.**
The game half is tested in the mock game (`tests/test_bonhommehud_haptics.py`); the other two halves are written from
Logitech's documentation and checked only as far as this repository's tests can reach. See "What is untested".

The idea: the mouse answers to what the pointer is over and to what happens in the game.

## How it works

A WoW addon cannot talk to a mouse, and a mouse cannot see the game. So there are three small parts, each doing one thing:

```
 BonhommeHUD (in the game)          bonhomme_haptics.py (on the Mac)        BonhommeHaptics (Logi Options+ plugin)
 /bhud haptics on                   reads a 96 x 96 point corner            listens on 127.0.0.1:47474
 paints two squares, top-left:  ->  of the game's window, 60 times   ->    raises "bhud_enemy" etc.       ->  MX Master 4
 cyan marker + a colour code        a second, names the event,              Options+ plays the waveform        haptic panel
 for a tenth of a second            sends "bhud:enemy" over UDP             mapped in eventMapping.yaml
```

| Colour | Event | Waveform (change it in `logi-plugin/src/package/events/extra/eventMapping.yaml`) |
|---|---|---|
| red | you point at something you can attack | `sharp_collision` |
| green | you point at a friendly player | `damp_collision` |
| magenta | a tooltip opens for an interface element (buttons, bags, spellbook) | `subtle_collision` |
| yellow | a party or raid member falls under the line (35% by default) | `angry_alert` |
| blue | a spell of yours lights up (a proc) | `happy_alert` |
| white | `/bhud haptics test` | `completed` |

Expected delay, not measured: up to 17 ms for the capture at 60 frames a second, under 1 ms for the message, then
however long Logi Options+ takes to play a waveform (Logitech publishes no figure).

## Setup, once the mouse is here

1. **In the game:** `/bhud haptics on`, then `/bhud haptics test`. Two tiny squares appear in the top-left corner and the
   right one flashes six colours. `/bhud haptics` says what is on; `/bhud haptics ui off` (or `enemy`, `friend`, `ally`,
   `proc`) switches one signal; `/bhud haptics size 8` makes the squares bigger if the helper cannot find them.
2. **The helper, log only (no mouse needed):** in Terminal, from this folder:
   ```
   python3 -m pip install pyobjc-framework-ScreenCaptureKit pyobjc-framework-Quartz pyobjc-framework-CoreMedia pyobjc-framework-libdispatch
   python3 bonhomme_haptics.py --selftest
   python3 bonhomme_haptics.py
   ```
   The first real run makes macOS ask for **Screen Recording** for Terminal (System Settings, Privacy & Security,
   Screen & System Audio Recording). Allow it, quit Terminal, open it again, run it again. With the game open and
   `/bhud haptics test`, it prints the six events.
3. **The Logi plugin:** needs Logi Options+ 1.95 or later (haptics came with Plugin API 6.2.1), the .NET SDK Logitech
   names (.NET 10; .NET 8 for Logi Plugin Service before 6.4), and Logitech's LogiPluginTool from its developer page.
   No account or sign-up is mentioned in Logitech's documentation.
   - `LogiPluginTool generate -name=BonhommeHaptics` makes the project.
   - Replace its plugin class with `logi-plugin/src/BonhommeHapticsPlugin.cs`, copy `logi-plugin/src/package/events/`
     into its `package/events/`, and add the lines of `LoupedeckPackage-additions.yaml` to its `LoupedeckPackage.yaml`.
   - Build it. The build links the plugin into `~/Library/Application Support/Logi/LogiPluginService/Plugins/`. In
     Options+, unhide BonhommeHaptics in the action panel's "Hide and show plugins" tab.
4. **Together:** `python3 bonhomme_haptics.py --sink udp`. Point at a mob: the mouse knocks.

A shortcut for step 3, not checked: "HapticWeb", a free MIT plugin by an independent developer on Logitech's
marketplace, already exposes the MX Master 4's waveforms to local programs. Its server answers at a domain of its
author's (`local.jmw.nz`) and its message format is not documented on its marketplace page, so this helper does not
talk to it yet. The plugin here talks to 127.0.0.1 only.

## Turning it off

- In the game: `/bhud haptics off`. The squares go and no event is read. It is off by default and stays off on every
  character until you turn it on there (the setting is per account, in `BonhommeHUDDB.haptics`).
- The helper: Ctrl-C in its Terminal window. Nothing of it keeps running.
- The plugin: hide it in Options+, or delete its link from the Plugins folder above.
- Screen Recording: untick Terminal in the same Privacy & Security pane.

## Blizzard's rules, plainly

- The addon part is an ordinary addon: it reads events every addon can read, draws two textures, sends no input and
  makes no protected call. Every value the client marks secret in a fight is skipped, never guessed.
- The helper is a separate program that reads the screen. Blizzard's posted rule (Kaivax, World of Warcraft forums,
  5 Aug 2025) targets software that "modifies the World of Warcraft game client" or "bypasses the security of the game
  client", and quotes the EULA clause against "any code and/or software, not expressly authorized by Blizzard, that
  can be used in connection with the Platform". Nothing Blizzard has published names screen readers, and this helper
  neither modifies the client nor reads its memory. But that EULA clause is broad, and the same pattern (an addon
  paints pixels, an outside program reads them) is what rotation bots use, with a keypress at the end. This one ends
  at a mouse buzz and sends nothing back to the game, which is the line that matters. The risk is not zero; it is
  yours to take or leave.

## What is untested

- `capture_mac.py`: written for pyobjc's ScreenCaptureKit binding and not run. If a call name is off, the first run
  says which.
- `logi-plugin/`: written from Logitech's Actions SDK pages and not built. The plugin class follows the generated
  template's shape (`Plugin`, `UsesApplicationApiOnly`, `HasNoApplication`, `PluginLog`, `PluginResources`); the event
  and mapping files follow Logitech's haptics tutorial.
- How each waveform feels, how fast Options+ plays one, and whether the magenta tooltip buzz is too much in a city.
- On Windows nothing here runs; the Mac is the target.

## Files

- `decoder.py`: pixels to events, no Mac needed. `python3 decoder.py` runs its self-test.
- `bonhomme_haptics.py`: the helper: rate limits (8 a second at most, 80 ms between two of one kind), log and UDP sinks.
- `capture_mac.py`: the ScreenCaptureKit capture of the game window's corner.
- `logi-plugin/`: the Options+ plugin's own files.
- The game half: `addons/BonhommeHUD/Haptics.lua`, tested by `tests/test_bonhommehud_haptics.py`.

Sources: Logitech Actions SDK, [Haptics Overview](https://logitech.github.io/actions-sdk-docs/Haptics-Overview),
[Haptics Getting Started](https://logitech.github.io/actions-sdk-docs/Haptics-Getting-Started),
[Create a plugin project (Mac)](https://logitech.github.io/actions-sdk-docs/Create-a-plugin-project-(Mac));
[HapticWeb on Logitech's marketplace](https://marketplace.logi.com/plugin/HapticWeb/en);
Blizzard, [Prohibitions on Third-party Software](https://us.forums.blizzard.com/en/wow/t/prohibitions-on-third-party-software/2142972).
