# N64HUD 0.8.0

The controller side of the HUD for WoW Forever. It puts a Nintendo Switch Online
N64 controller, or the Switch Online Super Nintendo controller, on the action
bars that are already on screen (ElvUI's or the default ones), next to the
keyboard keys, and shows which layer is held.

## Picks: your own spell, item or macro on a button, per character (0.8.0)

Point at a spell, press a button, and the button has it.

`/n64 pick` (out of a fight, with the pad on), then point the mouse at a spell in
the spellbook, an item in a bag or a button of your bars, and press the pad
button that should have it. Hold R (or ZR on the N64 pad) with it for that row.
The chat says what the button now does. The mode stays on for the next one;
`/n64 pick stop`, a second `/n64 pick`, sixty seconds without a press or the
start of a fight ends it. While it is on the pad's buttons fire nothing.

By name, one or several at once, with or without a pad connected:

    /n64 pick B=Smite; Y=Mind Blast; R+B=item:Minor Healing Potion; X=macro:Bless

A name alone is a spell; `item:` and `macro:` say otherwise. `B=` with no name
takes that pick off.

- A pick is kept for the character you are on, for this pad and this layout
  (`class` or `bars`). Another character on the same pad keeps its own.
- It is laid over the list every time the pad's bindings are written, so the
  rewrite at each connect and each login puts it on again.
- A spell has to be in the spellbook and a macro has to exist, or the pick is
  refused. A picked spell that leaves the spellbook later gives the button back
  to the list until it returns. A picked button does not follow training the
  way the list's own buttons do: it stays on what you picked.
- R and ZR (the buttons that hold a row) take no pick themselves.
- `/n64 pick list` names this character's picks and says whether each is on,
  `/n64 pick clear B` takes one off, `/n64 pick reset` all of this character's
  on this pad. `/n64 spells` and `/n64 bind` mark them "your pick".
- `/n64 bind` is unchanged: keys and commands, one list for every character.

What it reads when you point: the bar button under the mouse first (its slot
says spell, item or macro exactly; a macro is taken by its name), else the
tooltip on show (spell or item). A macro in the macro window shows no tooltip:
use `X=macro:Name`. Passive spells are refused.

## The class layout (0.7.0, the default)

The thumb buttons were copies of keys 1 to 4 of the first action bar. Now A
jumps, and the attacks that kill a mob are under the thumb: the built-in layout
is by class. `/n64 scheme bars`
brings back 0.6.2's layout whole (one layer per bar row, described further
down); `/n64 scheme class` returns. What `/n64 bind` and `/n64 mods` changed is
kept per layout.

A spell button is bound to the spell by name, and only when the spell is in the
character's spellbook. A button whose spell is not trained yet does what its
key of the bars does (the key in brackets), and takes the spell by itself the
day it is trained. `/n64 spells` lists the buttons of the character you are on.

### N64 pad

| Button | Does | With R held | With ZR held |
|---|---|---|---|
| A | jump | support 1 [Q] | key 1 |
| B | attack 1 [1] | support 2 [E] | key 2 |
| C down | attack 2 [2] | support 3 [R] | key 3 |
| C left | attack 3 [3] | support 4 [T] | key 4 |
| C up | attack 4 [4] | support 5 [Y] | key 5 |
| C right | attack 5 [5] | support 6 [H] | key 6 |
| Z | center the camera behind you | | |
| Start | nearest enemy | nearest enemy player | start the attack |
| L | interact with what you face | | |
| D-pad up, right, down, left | keys V, B, the backtick, u-grave | auto-run, character, map, bags | |
| R | holds Ctrl (the layer) | | |
| ZR | holds Alt (the layer), where the game can make a pad button hold Alt | | |

Z no longer holds a layer. Up to 0.6.2 it held Shift, and a button that holds a
layer loses its own binding at every login, which is what kept undoing the
Center Camera binding made in the game's options. With one stick the camera
follows by itself and Z puts it behind the character at once. In a fight the
stick steers as it does outside one (the game's in-combat face angle takes the
out-of-combat value while the pad is connected); `/n64 unset
GamePadFaceMovementMaxAngleCombat` gives the game's own value back.

### Super Nintendo pad

| Button | Does | With R held |
|---|---|---|
| D-pad up / down | walk forward / back | the same |
| D-pad left / right | turn left / right | the same |
| ZL / ZR | sidestep left / right | the same |
| A | jump | support 2 [T] |
| B | attack 1 [1] | attack 4 [Q] |
| Y | attack 2 [2] | attack 5 [E] |
| X | attack 3 [3] | support 1 [R] |
| Select | run by itself, until pressed again | the map |
| Start | nearest enemy | nearest enemy player |
| L | interact with what you face | start the attack |
| R | holds Ctrl (the layer) | |

The D-pad moves the character and carries no ability. Up to 0.6.2 left and
right sidestepped and only ZL and ZR turned; on LP's pad ZR arrived as A's
signal (14 Dec), which left no way to turn right. With the turn on the D-pad the
D-pad alone goes anywhere. To have the old arrangement: `/snes bind DL
STRAFELEFT`, `/snes bind DR STRAFERIGHT`, `/snes bind ZL TURNLEFT`, `/snes bind
ZR TURNRIGHT`, then `/snes setup`. A D-pad direction the learn left without a
name takes the game's own name for that direction (PADDUP, PADDRIGHT, PADDDOWN,
PADDLEFT), in this session's table only; `/snes pad` says which were taken that
way and `/snes learn DU DR DD DL` asks for them again.

### The spells

Attacks 1 to 5 and support 1 to 6. In each cell the first spell the character
has is the one bound. A spell sits on one button only.

| | Priest (Shadow) | Paladin (Retribution) | Shaman (Enhancement) |
|---|---|---|---|
| attack 1 | Mind Flay, else Smite | Judgement | Earth Shock |
| attack 2 | Mind Blast | Holy Strike, else Crusader Strike | Stormstrike, else Lightning Bolt |
| attack 3 | Shadow Word: Pain | Seal of Command, else Seal of Righteousness | Flame Shock |
| attack 4 | Shoot (the wand) | Hammer of Justice | Lightning Shield |
| attack 5 | Power Word: Shield | Consecration, else Exorcism | Searing Totem, else Lightning Bolt |
| support 1 | Flash Heal, else Heal, else Lesser Heal | Holy Light | Lesser Healing Wave, else Healing Wave |
| support 2 | Renew | Flash of Light | Windfury, else Flametongue, else Rockbiter Weapon |
| support 3 | Psychic Scream | Divine Shield, else Divine Protection | Earthbind Totem |
| support 4 | Devouring Plague | Lay on Hands | Stoneskin Totem |
| support 5 | Inner Fire | Seal of the Crusader | Purge |
| support 6 | Power Word: Fortitude | the Bless macro, else Blessing of Kings, else Might | Ghost Wolf |

Since 0.8.0 the priest's attacks are in the order of presses in one kill, so
that the three pressed most (the filler, Mind Blast, Shadow Word: Pain) are
attacks 1 to 3: the three plain buttons of the Super Nintendo pad, and B, C
down and C left on the N64 pad. In 0.7.0 the filler was attack 5, under R on
the Super Nintendo pad. The paladin's order already was that and is unchanged.

The priest's and the paladin's lists follow the Icy Veins Forever levelling
guides as read on 16 Dec 2026. The shaman's is the same reasoning from the
era's spell names, which no Forever source was read for: a name the game does
not have is simply never bound. Any other class: A jumps and the spell buttons
copy their keys.

To change a button: `/n64 bind B SHIFT-1` makes it copy a key, `/n64 bind L
JUMP` makes it run a command, then `/n64 setup` applies it; `/n64 bind reset`
goes back to the list above.

### The game's Gamepad option, and Edit Mode

The pad plays on your own bars with the game's "Gamepad" option off: the addon
switches pad input on itself (the setting GamePadEnable) and writes ordinary
key bindings for the pad's buttons. With the option ticked the game runs its own
controller interface, whose cross bars take the pad's buttons ahead of any key
binding, and Edit Mode goes to a gamepad layout with no bottom action bars
(read in the client's interface code, build 71427). The two cannot share the
buttons. So when the option is ticked while a pad is in use, the addon puts the
pad back on your bars within a second and says so; `/n64 ui game` keeps the
game's interface instead, and then this layout does not apply. On the way out
the game always puts Edit Mode on its Modern layout: the layout you were using
is remembered per character and put back.

### The held-layer label

Above the action bars (drag it after `/n64 unlock`). In ElvUI's font, outlined,
in your class colour (lifted toward white where it would read under 4.5:1 on
the HUD's ink). With nothing held it is not drawn (`/n64 quiet off` shows BASE).
It names who holds the modifier: the pad's button (R, ZR, or Z under `/n64
scheme bars`) when the pad holds it; SHIFT, CTRL, ALT or CMD when the keyboard
does. Warnings (PAD LOST, PAD LOW, PRESS ...) are white.

Not seen in the game: any of 0.7.0 or 0.8.0. `tests/test_n64hud.lua` runs it against a
stand-in for the client.

## 0.6.2's layout: `/n64 scheme bars`

Everything from here down describes the layout of 0.6.2 and the parts that did
not change (setup, learn, the pad's settings, the hotkey labels).

## The Super Nintendo pad (0.6.0)

The pad connects over Bluetooth like the N64 pad and goes through the same
`/n64 setup` (or `/snes setup`, the same command). The addon reads which pad it
is from the listing's name (one with "SNES" or "Super Nintendo" in it), else
from Nintendo's USB ids, and picks that pad's own buttons, learn and bindings.
`/n64 kind snes` says it by hand if the name tells nothing; `/n64 pad` shows
which kind was read. The N64 pad's layout does not change.

The layout: ZL and ZR turn the camera, L and R stay as on the
N64 pad, Select toggles walk and run, the D-pad is the stick.

| Button | Does | With R held |
|---|---|---|
| D-pad up / down | walk forward / back | the same |
| D-pad left / right | sidestep left / right | the same |
| ZL / ZR | turn left / right | the same |
| B | copies 1 | copies Q |
| Y | copies 2 | copies E |
| A | copies 3 | copies R |
| X | copies 4 | copies T |
| L | interact with what you face | nearest friend |
| R | holds Ctrl (the layer) | |
| Select | walk or run | auto-run |
| Start | nearest enemy player | jump |

- The keyboard has no key that swings the camera alone, so ZL and ZR turn the
  character and the camera together, as A and D do on a keyboard.
- A, B, X and Y were not in his list. They copy keys by where they sit under
  the thumb: B is where the N64 pad's A is, Y where its B is, then A and X.
  `/n64 bind` changes any of them (`/n64 bind A 5`).
- With no stick, no Z and no Alt layer, the pad reaches 1 to 4 and Q E R T.
  5, 6, Y, H, the Shift rows and the right block stay on the keyboard.
- Each move and turn is bound again under R, so holding R does not stop you.
- The learn asks for 14 presses, the D-pad first: D-pad up, right, down, left,
  B, Y, A, X, L, R, ZL, ZR, Select, Start. Stopped before B, Y, A, X and R are
  done, nothing is kept.
- `/n64 bind` and `/n64 mods` keep a list for each pad, so changing one leaves
  the other as it is. With both pads connected, the one kept is the one named
  before (`/n64 pad use N`).

## What it does

- **Learns the pad.** `/n64 setup` asks for each of the fifteen buttons once and
  records what the client calls it. Nothing about the button names is assumed.
- **One listing.** macOS shows this pad to the game twice ("Nintendo N64
  Controller" and "N64 Controller"). The addon keeps one and tells the game to
  read only that one. The learn asks for the four C buttons first: if the
  listing it started on does not read C up as a button and the other one does,
  it changes listing by itself and asks again from the start.
- **Binds next to your keys.** A pad button is bound as a copy of a keyboard
  key: it does whatever that key does. The keyboard key keeps its binding.
- **Six layers on six buttons.** The right thumb has A, B and the four C
  buttons. Six holds make 36 slots, one for each of the 36 buttons of your
  three bar blocks, Shift rows included.
- **Keyboard, mouse and pad together.** The game's own Gamepad interface stays
  off, so the keyboard keeps every key and the mouse keeps unit frames,
  nameplates, mouseover and ground targeting. A pad button does exactly what
  the key it copies does, so a key that holds a mouseover macro casts on the
  unit under the mouse when it is pressed from the pad too.
- **Switches by itself.** When a pad connects, its settings go on. When it
  leaves, every one is put back to the value it had. In a fight nothing is
  changed: the change waits for the fight to end.
- **Shows the layer.** The label above the bars names the held layer (Z, R,
  Z+R, ZR, Z+ZR), the hotkeys of the bound buttons show the pad button, and
  while a layer is held the bar buttons that are not on it dim. Nothing is
  drawn behind the label; a faint plate shows only while it is unlocked.
- **Says when the pad drops.** PAD LOST and PAD LOW show there in white.

## The layout it binds

LP's bars, read from his own screenshots of 13 Dec 2026 (Enthalpic and Entropic,
the same keys on both), are 36 buttons: three blocks of six columns and two rows.
The pad has six buttons under the right thumb and two index fingers, so each bar
row is one layer:

- **The right index picks the block.** Nothing held is the left block, R is the
  middle block, ZR is the right block. R and ZR are under the same finger, so
  they are never held together.
- **The left index picks the row.** Z held is the button right above, in every
  block: Shift-1 above 1, G above Q, Shift-Y above 7.

| Held | A | B | C down | C left | C up | C right | On your bars |
|---|---|---|---|---|---|---|---|
| nothing | 1 | 2 | 3 | 4 | 5 | 6 | left block, bottom row |
| Z | Shift-1 | Shift-2 | Shift-3 | Shift-4 | Shift-5 | Shift-6 | left block, top row |
| R | Q | E | R | T | Y | H | middle block, bottom row |
| Z and R | G | F | S | X | Z | C | middle block, top row |
| ZR | 7 | 8 | 9 | 0 | - | = | right block, bottom row |
| Z and ZR | Shift-Y | Shift-G | Shift-T | Shift-R | Shift-E | Shift-F | right block, top row |

Each cell is a keyboard key the pad button copies. Nothing on the keyboard is
rebound: the keyboard's layout is the one thing the pad never changes.
Z is Shift itself, so Z with A is Shift-1 exactly as on the keyboard. The order
follows the thumb: A and B are home, C down and C left are the nearest C
buttons, C up and C right the farthest.

Outside the rows: Start targets the nearest enemy player, Z+Start the nearest
enemy, R+Start the nearest friend, Z+R+Start yourself. ZR+Start jumps. L
interacts with what you face. The D-pad is for standing still, since the stick
hand has to let go: up, right, down and left copy V, B, the backtick key and
the u-grave key, the four keys of his list that are on none of the blocks. With
Z held the D-pad is auto-run, character pane, map and bags.

Two things follow from how the game makes a layer. A held layer button is a
modifier key to the game: Z is Shift, R is Ctrl, ZR is Alt.

- A macro that reads modifiers sees them. A key on an R row is pressed with
  Ctrl down, a key on a ZR row with Alt down, and a key on the Z and R row with
  Shift and Ctrl down.
- Alt is the game's default self-cast key. With that default, a plain helpful
  spell on a ZR row lands on yourself.

If ZR is no button of its own on this pad (the learn leaves it out when it
sends another button's signal, or when it is never pressed), or the game cannot
make a pad button hold Alt, the right block stays on the keyboard and the other
four rows are unchanged. Jump then sits on ZR itself where ZR is a plain button,
and on Z and R with Start, in place of targeting yourself, where there is no ZR.

The u-grave key is tried under two spellings, small and capital, since the
client's name for it has not been seen. A key that does nothing is skipped and
named by `/n64 bind`.

Change any of it with `/n64 bind`, and the three layer buttons with `/n64 mods`:
the built-in rows follow the buttons named there.

## First run

1. Pad connected, out of combat, type `/n64 setup`.
2. The plate asks for each button in turn, C buttons first (PRESS C UP, PRESS
   C RIGHT ...). Press it once and keep off the stick. `/n64 learn skip` passes
   a button that does nothing. If the chat says it is keeping the other
   listing, the asking starts again from C up: that happens once at most. If
   the asking stops before the six thumb buttons, Z and R are done (no press
   for a while, or `/n64 learn stop`), nothing is kept: `/n64 setup` again.
3. After the fifteenth press the bindings and settings go on. `/n64 pad` shows
   what was read.

`/n64 undo` puts every setting and every pad binding back and switches the
automatic part off.

## Settings it changes

While a pad is connected (put back when it leaves): `GamePadEnable` 1,
`GamePadSingleActiveID` (the listing kept), `GamePadEmulateShift`,
`GamePadEmulateCtrl` and `GamePadEmulateAlt` (the three layer buttons: Z, R, ZR),
`GamepadCameraFollowOnStick` 1 with the `CameraFollow*` speeds the game's own
Gamepad interface uses, and `SoftTargetInteract` 3.

Kept on, pad or no pad (put back only by `/n64 undo`): action targeting
(`softTargetEnemy` 3), and the game's Gamepad interface off
(`InputDeviceInterfaceStyle` 0) so your own bars stay. `/n64 ui game` uses the
game's Gamepad interface instead while a pad is connected.

A setting this client does not have is skipped and named by `/n64 pad`. It is
never created. Bindings are saved with the game's own `SaveBindings`.

## Commands

    /n64 setup            learn the pad if needed, then settings and bindings on, now and on every connect
    /n64 undo             everything back as it was, automatic switching off
    /n64 auto on|off      switch by itself when a pad connects or leaves
    /n64 pad              listings, the one in use, settings, buttons, raw readings, bindings
    /n64 pad use N|auto   keep listing N (remembered by name), or let the addon choose
    /n64 learn            ask for the buttons again; skip | stop | clear
    /n64 bind             list the bindings; /n64 bind Z+A SHIFT-1 copies a key; /n64 bind L JUMP names a command; reset
    /n64 mods Z R         the buttons that hold Shift and Ctrl (a third is Alt)
    /n64 ui own|game      your own bars (default) or the game's Gamepad interface
    /n64 set NAME VALUE   one more client setting while a pad is connected; /n64 unset NAME
    /n64 labels auto|pad|keys|off   what the hotkey text follows
    /n64 spot on|off      dim the bar buttons that are not on the held layer (default on)
    /n64                  toggle the layer plate; show | hide | unlock | lock | reset | quiet on|off
    /n64 relabel          refresh now; prints scanned / labelled / changed counts
    /n64 status           version, mode, plate state, pad, last counts
    /n64 help             the list; any unknown word prints it and changes nothing

`/n64 labels keys` and `/n64 layout pve|pvp` are the 0.4 mode, for a helper app
that turns the pad into keyboard keys (1 to 9, Tab, Space, Escape, Shift = L,
Ctrl = R). On a client without the pad interface that mode is the default.

## Why this is not an ElvUI edit

ElvUI overwrites its own directory on every update, so source edits would be
erased on the next upgrade. This addon sits beside ElvUI and feature-detects
it. It has no hard dependency and also works on the default bars.

## Install

`installers/install_n64hud.sh` in this repository: a dry run first, then
`--apply`, with the game closed. It keeps a backup and `--revert` undoes it. The
.toc declares `## Interface: 16001`, the value every working addon on this
client declares.

## Changes in 0.6.2 (14 Dec 2026)

- `/n64 pad use all` reads every listing only while one pad is connected. With the N64
  and the Super Nintendo pad both connected it reads the pad in use alone: both pads'
  buttons carry the same names (PAD1 ...), so each would fire the other's bindings.
  `/n64 pad` and the setup line say so, and every listing is read again once the other
  pad leaves. With both connected, the pad in use is the one set up last; `/n64 pad use
  N` picks another.

## Changes in 0.6.1 (14 Dec 2026)

After the first `/snes setup` on the real pad left ZL, ZR and D-pad left without an
action, the setup on both pads was made so that it cannot leave one behind.

- `/n64 setup` can always be run again. On a known pad it asks for every button with
  no name yet and keeps the rest; `/n64 setup new` asks for all of them; `/n64 learn ZR`
  (or `/n64 learn DR DL`) asks for those only; `/n64 learn` asks for all and puts them
  on at once. A learn that is stopped keeps the table it started from.
- A D-pad press the game names as another direction (a slip onto a diagonal) is
  refused once and said; pressing the same again keeps it, for a pad wired that way.
  A direction kept under another direction's name is asked for again at the next setup.
- A press that moves only an axis (a trigger the game reads as a trigger axis) is said
  in the chat with its listing, instead of a silent wait.
- `/n64 pad use all` lets the game read every listing of the pad. On 14 Dec the Super
  Nintendo pad's ZL came only on listing 1 while the game read listing 4. `/n64 pad`
  and the setup line say which listing the game reads. Two listings with one name are
  told apart by id.
- Every setup and learn ends with a summary: chords bound, buttons known, and for each
  button missing, why and the command that fixes it.
- `/n64 test` prints what the game reads for each press, with nothing learnt or fired.

## Changes in 0.6.0 (14 Dec 2026)

- The Switch Online Super Nintendo pad, with its own buttons, learn, layer
  button and bindings (the section above). `/n64 kind snes|n64|auto` and the
  `/snes` alias. `/n64 pad` and `/n64 status` name the kind of pad.
- The label names a layer the pad cannot hold by the key's own name (SHIFT),
  since L is a pad button on the Super Nintendo pad.
- When a pad whose buttons are not known yet connects with automatic switching
  on, the chat says that `/n64 setup` asks for them.

## Changes in 0.5.2 (14 Dec 2026)

- With character-specific key bindings, the record of what each pad key did
  before is kept per character by both parts of its name, or by its name and
  the tail of its id where the name has one part. 0.5.1 used the first part of
  the name and the realm: on this client the three characters share that first
  part, so they shared one record, and the realm name was written to the saved
  variables. A record 0.5.1 wrote moves to the character that meets it first.
  Nothing changes with account-wide key bindings.

## Changes in 0.5.1 (14 Dec 2026)

- The built-in layout is one layer per bar row, all 36 buttons: Z is Shift and
  carries the upper rows, R the middle block, ZR the right block. 0.5.0 had
  four rows (1 to 6, Q to H, G to C, 7 to =) and left the Shift rows out.
- A learn that stops before the six thumb buttons, Z and R were all asked for
  keeps nothing, and the next `/n64 setup` asks again. 0.5.0 kept the few
  buttons it had, switched the pad on with them and never asked again.
- What each pad key did before is recorded per set of key bindings: one record
  for account-wide bindings, one per character for character-specific ones.
  After `/n64 undo` on one character, each other character's pad bindings come
  off at its next login. 0.5.0 kept one list for the whole account.
- A pad key that an earlier list bound and the current one does not goes back
  to what it did.
- `/n64 mods` with other buttons: the built-in rows follow them, and the old
  layer button takes over what the new one did.
- `/n64 unset NAME`, then `/n64 setup`: that setting goes back at once.
- No plate behind the layer label.

## Changes in 0.5.0 (14 Dec 2026)

- The addon talks to the pad through the client (`C_GamePad`), where 0.4 only
  relabelled keyboard keys for a helper app.
- `/n64 setup`, `/n64 undo`, `/n64 auto`, `/n64 pad`, `/n64 learn`, `/n64 bind`,
  `/n64 mods`, `/n64 ui`, `/n64 set`, `/n64 labels`, `/n64 spot`.
- Labels come from each bar button's real bindings. ElvUI bars 13 to 15 and the
  default bars 5 to 7 are scanned too.
- With a pad in use the layers are named after the buttons held (Z, R, Z+R).
- The built-in layout copies LP's own key rows (1 to 6, Q to H, G to C, 7 to =)
  and puts V, B, the backtick and the u-grave key on the D-pad. An earlier
  draft of 0.5.0 had Shift-1 to 6 on the Z layer and left 7 to = out.
- Seen in game on 14 Dec (screenshots of a chat reading): the client has
  `GamePadEnable`, `GamePadSingleActiveID`, `GamePadEmulateShift` and
  `GamePadEmulateCtrl`; it lists the pad as 1 "Nintendo N64 Controller" and
  2 "N64 Controller" and reads both; a third id in its list has no raw state
  and is not a pad.
- Seen in game on 14 Dec, both listings read at once, C up, right, down, left
  pressed in that order: PAD4, PADBACK, PADRTRIGGER, PAD3, each once. The four
  D-pad presses that followed gave PADDUP, PADDRIGHT, PADDDOWN and PADDLEFT,
  eight events for four presses. So the C buttons are buttons of their own,
  apart from the D-pad, on one listing at least. Which listing gave which name
  the capture cannot say.
- Inferred from that, not seen: the C names are what a plain in-order numbering
  of the pad's buttons gives, so the learn starts on the listing the client
  labels "Generic" ("N64 Controller") and checks it on the first press.
- Read from the client's interface code, not yet seen in game: the pad events,
  the camera and interact settings, the binding calls. Not known until the
  first `/n64 setup`: what each listing calls the other eleven buttons, and
  whether ZR is a button of its own. `/n64 pad` prints what was read.

## Changes in 0.4.4 (12 Dec 2026)

0.4.3 as it ran on the Mac, plus the three polish items that were merged into the
repo on 12 Dec against 0.4 and were not yet in the Mac's copy. Not seen in game yet.

- The indicator is click-through until `/n64 unlock`. `/n64 lock` makes it
  click-through again and `/n64 reset` puts it back above the action bars.
- The layer follows the modifier-key event instead of checking 12 times a second.
- On BASE the indicator dims to 30% and lights up while L or R is held.
  `/n64 quiet off` keeps it fully lit.
- Kept from 0.4.3: ASCII direction labels, the brighter R and L+R colours, the
  22-unit outlined label and the 34-high plate.

## Changes in 0.4.3 (12 Dec 2026)

- Layer colours made brighter so they read on the TV: R is now #FFA64D and L+R is
  #E38CFF (L stays #59CCFF-ish blue, BASE grey). Nothing else changed from 0.4.2:
  the ASCII direction labels and the guarded GetFont call are kept.
- Version string bumped to 0.4.3.

## Changes in 0.4.2 (11 Dec 2026)

- Direction labels are plain ASCII: C^ C> Cv C< and D^ D> Dv D<. The ElvUI
  hotkey font has no U+25B2/25B6/25BC/25C0, so on 11 Dec the four C labels
  drew one identical fallback glyph, and so did the D labels.
- Version string bumped to 0.4.2. 0.4.1, built into `install_n64hud_v3.sh`,
  was never installed.
- Tests: every label must be 7-bit ASCII, and each direction is checked by name.

## Changes in 0.4.1 (6 Dec 2026)

- Keeps the 28 Nov fixes that were made by hand on the installed copy:
  C-left and D-left are now U+25C0 (left triangle), not U+25B4 (small up
  triangle, which looked like C-up); the indicator text is 22 units with an
  outline and shadow so it reads over bright terrain; the plate is 34 high.
- `GetFont` is called through pcall like every other frame call.
- Version string bumped, so `/n64 status` tells 0.4.1 from 0.4.
- Tests: font stubs added (the 28 Nov edit crashed the old harness), plus
  glyph-uniqueness and font checks.

## Changes from 0.2/0.3

- Interface 11404 (a guess) → 16001 (measured on this client).
- One timer frame for the whole session. Before, every UPDATE_BINDINGS and
  ACTIONBAR_SLOT_CHANGED event created a new frame that the client never frees.
- Scans ElvUI bars 1-10 and every Blizzard bar, not ElvUI bars 1-3 only.
- A second `relabel` no longer raises a false ZERO alarm.
- Switching layout re-derives each label from the key it replaced, and a key
  the new layout cannot send gets its own text back instead of a stale glyph.
- Unknown `/n64` words print help instead of toggling the indicator.

## Verification

Assertions in `tests/test_n64hud.lua`, every check paired with a negative
case. The 0.5 checks run against a stand-in for the client's pad, settings and
binding calls, so they prove the logic and not the client: the first
`/n64 setup` in game is the real test.

Run the tests from the repository root (Python with lupa):

    python3 -B tests/run_lua_tests.py --lua51 addons/N64HUD/N64HUD.lua addons/N64HUD/tests/test_n64hud.lua
