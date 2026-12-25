# WoW Forever: every in-game command

Checked 14 December 2026. Every in-game command below was read from the addon code in `addons/`, not from memory, and
`python3 tools/check_commands.py` (part of `bash tests/run.sh`) fails when a command the code answers to is missing
here. This is the one page for commands: each addon's own `help` in game is the short form of its table.

The headings name no version: each addon's version is the `## Version:` line of its `.toc` in `addons/`, and
`bash tests/run.sh` lists them all first.

## In game

### `/bhud`: BonhommeHUD

`/bhud help` prints the short list. Any unknown word prints it and changes nothing; a word one or two letters off a
command is answered with "Did you mean /bhud that?" first. `/bhud check` is the addon checking itself.

**The login pass, `/bhud all`.** One name for the whole setup. At every login, on every character, about ten seconds
in, one chat line says where the character stands: all set, or what is left and the line that does it. `/bhud all` does
what is left and lists every part; `/bhud all check` lists only. The one thing the pass puts on by itself at a login is
the shared Edit Mode layout.

| Command | Does |
|---|---|
| `/bhud all` | does what is left on this character, each through its own part, then lists every part on its own line: the shared profile, class colours and chat names (`/bhud sync`) when the character has not had them; the trim on a Mac profile when it was never run; Polestar's look once you have picked the Bonhomme skin, and its small window; the controller put on again when one is set up and connected. In a fight it waits for the end. It does not write over colours you changed since, and brings nothing back that you undid (`sync undo`, `polestar slim undo`, `polestar look undo`, `revert`) |
| `/bhud all check` | the same list, nothing done: HUD, shared look, trim, Polestar's look and window, self-check, controller, Edit Mode layout, record. Each line is ok, todo (`/bhud all` does it), you (yours: the line to type is given) or off |
| `/bhud all auto off` · `/bhud all auto on` | stop or bring back the one line at login |
| `/bhud all layout` · `/bhud all layout NAME` · `/bhud all layout off` | the Edit Mode layout every character gets: "dG" unless you name another. At each login the pass puts it on when it is on that character's list and another is in use (never in a fight, never while the game's Gamepad interface is on). A layout saved as character specific is on its own character's list only: the pass says so and what to pick. `off`: each character keeps its own |

Still yours, and named by the pass when they apply: picking the Bonhomme skin in Polestar's settings, `/n64 setup` for a
controller whose buttons were never learnt, and `/bhud sync all` to move characters you are not logged into.

Screens and settings:

| Command | Does |
|---|---|
| `/bhud` · `/bhud status` | status: version, active ElvUI profile, nameplate and scale settings, and one line from each part that has something to say |
| `/bhud mac` · `/bhud laptop` | Mac screen: profile Bonhomme-Mac, or Bonhomme-HUD2 until that profile exists |
| `/bhud s8` · `/bhud viewfinity` | Samsung ViewFinity S8 (31.5" 4K): profile Bonhomme-S8 (copied from Bonhomme-Mac on first use), UI scale 0.5333 (1.5 px per unit), 60 Hz, the camera held at the furthest zoom the game takes (`/bhud status` says which), and the 4K layout, with your own health and mana bar under your character. Since 1.26.0 a login on this screen does this by itself, without a reload; `/bhud back` or `/bhud mac` leaves it, and that character is then left alone here until `/bhud s8`. The layout is written once; what you move after that stays, however often you press it. On another screen, in a fight, during a cast or on a loading screen it says why and changes nothing |
| `/bhud s8 undo` | Bonhomme-S8 as it was before the last `/bhud reset-s8`, or else as it was before the layout (kept as the ElvUI profiles Bonhomme-S8-Last and Bonhomme-S8-Before). An undone layout stays undone until `/bhud s8 redo` |
| `/bhud s8 redo` | takes the last undo back: the 4K layout again, with all you had moved on it (kept as the ElvUI profile Bonhomme-S8-Undone) |
| `/bhud s8 level` · `level off` · `level on` | the two side action bars on the ViewFinity S8, level with the middle one since 1.35.0: `off` puts them back where they were and keeps them there, `on` levels them again, without a word it says how many pixels each is off. A bar you moved stays where you put it |
| `/bhud s8 force` | the 4K layout on a screen that is not the ViewFinity S8 |
| `/bhud back` | the profile and UI scale this character had before the last switch |
| `/bhud reset-s8` | start this screen over: Bonhomme-S8 copied again from Bonhomme-Mac and the 4K layout written, your own moves on it included (alias `/bhud s8 reset`). `/bhud s8 undo` puts the one before back; a second rebuild asks first, and wants two seconds between |
| `/bhud auto` | pick the screen profile that matches the current display resolution (4K ViewFinity S8, 1080p TV, or 14" MacBook Pro) |
| `/bhud desk` | TV at the desk: Bonhomme-TV-Desk |
| `/bhud tv` · `/bhud couch` | TV from the couch: Bonhomme-TV-Couch |
| `/bhud pvp` | Mac screen, PvP: Bonhomme-Mac-PvP, if you made it |
| `/bhud 1` · `/bhud hud` · `/bhud 2` · `/bhud hud2` | the first HUD (Bonhomme-HUD) and the laptop layout (Bonhomme-HUD2) |
| `/bhud apply` | turn the HUD on for this character: its CVars and macros. They apply on any ElvUI profile and without ElvUI (a HUD profile is needed only for the HUD's look) |
| `/bhud revert` | back to the profile used before the HUD. Asks once: type it twice within 15 s |
| `/bhud friendly on` · `off` · `city` | friendly player nameplates on everywhere (default, cities too), off everywhere, or off in cities and inns, where they cost FPS, and on elsewhere. Shift+V still shows or hides them on the spot, until you change zone |
| `/bhud help` | the command list |
| `/bhud help WORD` | only the lines of that list that name WORD, each under its heading (`/bhud help swing`, `/bhud help bless`) |
| `/bhud check` | the addon checks itself and changes nothing: the files that loaded and whether they are one version, each game call a part uses and what is lost without it, each event it waits for where the game can be asked, every fault a part caught this session, and any saved number the game could not write back (taken out). Problems first, then up to eight notes. The result is kept in the record for the page |
| `/bhud check all` | the same with every note, the calls found part by part, and the game's version and build |

A screen switch typed in combat runs by itself when the fight ends. The UI scale is shared by all profiles: after
switching screens, set it in `/ec` → General: **Auto Scale** (0.7111) on the TV, 0.64 on the laptop.

Look:

| Command | Does |
|---|---|
| `/bhud colors` · `colors apply` · `colors undo` | preview, write or undo the PvP palette |
| `/bhud plates` | says what the icons on players' nameplates are and whether they are on; changes nothing |
| `/bhud plates on` · `plates off` | useful buffs and debuffs on friendly and enemy players' nameplates, for the ElvUI profile in use: on friends what you cast or can cast and what you can take off, on enemies your own debuffs, then what you can dispel or purge once you know the spell. It follows the character's class at each login. `off` puts every old setting back. Out of a fight and out of a battleground; `/reload` once after it. The old words `apply` and `undo` still work |
| `/bhud party` | says what the icons on your party and raid frames are and whether they are on; changes nothing |
| `/bhud party on` · `party off` | on ElvUI's party frames: a debuff you can take off, as large as the portrait and on it; beside the frame, crowd control and other debuffs, then the buffs you cast and could cast. On raid frames: only the debuff you can take off. In dungeons, raids and battlegrounds too. On by itself since 1.31.0 on the HUD profiles; `off` puts every old setting back and it stays off. Out of a fight and out of a battleground |
| `/bhud around` | says whether your bars stand under your character; changes nothing |
| `/bhud around on` · `around off` | on any screen, with or without ElvUI: your health and mana, your cast bar and your swing or wand bars under your character, following your zoom, what is on you left of them and the cooldown icons right of them (a row you placed in Edit Mode stays); or everything back exactly where it was. The places are worked out from your screen, your interface scale and what stands there, at a login and when one of those changes. On by itself for somebody new, who has no settings of this addon yet; who had it before types it. A place you save for your own bar in Edit Mode wins until `around on`. On the 4K layout they are there already |
| `/bhud under` | where your own health and mana bar is and the zoom it goes by; changes nothing |
| `/bhud under on` · `under off` | on the ViewFinity S8 layout or with `/bhud around on`: under your feet, following your zoom (on by itself since 1.30.0), or back where Edit Mode has it. A place you save in Edit Mode wins until `under on` |
| `/bhud near` · `near on` · `near off` | on the ViewFinity S8 layout or with `/bhud around on`: your cast bar (without ElvUI the game's own) and your swing and wand bars right under your own bar, at every zoom, with letters as high as its own (on by itself since 1.32.0); `off` puts them back in their own places. Your ElvUI profile is not touched |
| `/bhud effects` · `effects on` · `effects off` | on the ViewFinity S8 layout or with `/bhud around on`: what is on you, left of your own bar. Buffs of two minutes or less, the long ones that wait for your next spell or wear off by charges, every debuff (Weakened Soul too), and what is left of your shield on the health bar. On by itself since 1.32.0 |
| `/bhud text` · `text on` · `text off` | combat text on yourself: on the left what is done to you, on the right what you gain. A plain swing is white and an ability of a weapon yellow, with the colour of the school around it; any other hit has the colour of its school. Hits fly toward whoever most likely dealt them. A heal is a mint number with the colour of its school around it. `/bhud text` also says how many hits and heals got their school since the login, what the game sent about them, and the same of the login before. The game's own steps aside while it is on. On by itself since 1.32.0 |
| `/bhud text test` | eight seconds of it: a swing in white beside an ability of a weapon in yellow, every school as a hit, heals of three schools, and some of the rest |
| `/bhud text damage off` · `heals` · `avoid` · `auras` · `power` · `rep` · `fight` | one kind of line off, or on again with `on` |
| `/bhud text outline off` · `outline on` | the game's own thin black outline on every number instead of ours, from the next number on; a heal then does not show its school |
| `/bhud corners` · `corners on` · `corners off` · `corners test` | softened corners and one edge on the whole screen: buffs and debuffs (since 1.33.1), and since 1.34.0 action buttons, the game's cooldown icons, cast, swing, experience and your own bars, unit frames and nameplates, ElvUI's too, and since 1.35.0 tooltips, bags, bank and the character sheet. `off` gives the square borders back at once (buffs after a `/reload`); `test` measures for 24 seconds what a frame takes with and without |
| `/bhud levels` · `levels on` · `levels off` | a player's level on the nameplate, enemy or friend: large, left of the bar, in the game's own difficulty colours (on by itself since 1.36.0). Class colours stay as they are. `/bhud levels` says which level has which colour for you, and what the game tells of your target; since 1.36.1 the guild leaves a long name free and the icon of a cast stands left of the level, off the portrait; since 1.37.2 a level the game holds back is red on ElvUI's target frame and tooltip too. `off` gives ElvUI's own back for all of it |
| `/bhud prices` · `prices on` · `prices off` | the auction prices you browse, remembered per item and day (on by itself since 1.37.0). An item's tooltip shows what it asks now beside what it asked on its other days, and what yours come to. It only listens: it searches, posts and bids nothing. `off` stops recording and showing, and keeps what was remembered |
| `/bhud prices mageroyal` | one item's figures and every day kept of it; a shift-clicked item works too, and part of a name lists the items that have it |
| `/bhud prices list` · `prices list on` · `prices list off` | the list of all you browsed on that visit, lowest against its own days first: opens and closes it. At the auction house it opens by itself unless `list off` |
| `/bhud missing` · `missing on` · `missing off` | a faded icon beside a friend's frame, after their buffs, for the one they lack and you can cast: a priest's Fortitude and Divine Spirit, one blessing of a paladin's own. On your party frames, in dungeons too, and on the nameplates of your group and of the friendly player you target. Never on strangers you walk past. On by itself since 1.32.0 |
| `/bhud plates check` | asks the game which of these spells it tags as crowd control or as a big save, and names the ones it does not |
| `/bhud bars` · `bars apply` · `bars undo` | preview, write or undo the unit-frame colours: class colour for players, reaction for NPCs, solid bars, power by type, smooth outlined text. Writes no portrait setting |
| `/bhud cast` · `cast apply` · `cast undo` | preview, write or undo your cast bar in your class colour (1.15.0; before, one colour per character), the kicked flash tangerine |
| `/bhud sync` | this character onto the shared ElvUI profile (chosen with `sync use`, else Bonhomme-Mac, else -HUD2, else -HUD), class colours on health, names, player plates and your cast bar, mint #45E0A8 on what has no class, chat names in class colour. Runs by itself once per character per version, a few seconds after login; in a fight it waits for the end. The old profile is kept, never deleted |
| `/bhud sync check` | what `/bhud sync` would change on this character, changing nothing |
| `/bhud sync all` | every character ElvUI knows onto the shared profile (their old profiles kept); `sync undo all` points them back |
| `/bhud sync use` · `sync use default` | the profile you are on becomes the shared one; `default` goes back to the Mac's |
| `/bhud sync undo` · `sync auto on` · `sync auto off` | put back the colours written, this character's old profile and chat; switch the automatic run on or off |
| `/bhud lowhp` · `lowhp 35` · `lowhp test` | the low-health screen edge on or off; set the line (percent); show it once |
| `/bhud trim` · `trim undo` | shrink TV-sized nameplates and cast bars; put them back |
| `/bhud portrait elvui` | set up ElvUI's own 3D portrait on player, target and focus: 3D, full-bar overlay, alpha 0.35, greyscale, each head turned toward the middle of the screen from where its frame sits now. Out of combat; type `/reload` after it. Run it again after moving a frame |
| `/bhud portrait elvui status` · `off` · `undo` | compare ElvUI's values with what it would set; switch ElvUI's portrait off; put every value back as it was before the first run |
| `/bhud portrait` · `/bhud portrait status` | what this addon's own portrait is doing (off by default), and per frame whether ElvUI's portrait holds it off. Changes nothing |
| `/bhud portrait on` · `off` | switch this addon's own portrait. It stays off on any frame where ElvUI's portrait is on |
| `/bhud portrait style square` · `bar` | a square beside the frame (default), or a see-through greyscale head across the health bar |
| `/bhud portrait size N` · `swap` | square style: size 0.5 to 2 times the frame's height; `swap` puts it on the other side |
| `/bhud portrait alpha N` · `zoom N` | how solid the model is, and how close the camera stands (0 to 1; also used by `/bhud portrait elvui`) |
| `/bhud portrait color on` · `off` · `offset X Y` | the model's own colours or greyscale; shift the model sideways and up, each -1 to 1 |
| `/bhud portrait facing auto` · `in` · `out` · `turn N` · `flip` | which way and how far the heads turn toward the middle (35 degrees at first); `flip` swaps the direction |
| `/bhud portrait tot on` · `off` · `idle on` · `off` | also on the target-of-target frame; a slow sway. Both off at first |

Combat:

| Command | Does |
|---|---|
| `/bhud swing` · `/bhud wand` | which bars are on and why, the weapon speeds, the swings seen, the look. Changes nothing |
| `/bhud swing on` · `off` · `auto` | the main hand and off hand bars, for this class (auto: on for melee classes and specs) |
| `/bhud wand on` · `off` · `auto` | the wand bar (Ranged on a hunter), for this class (auto: on for priest, mage, warlock and hunter) |
| `/bhud swing test` | shows the bars that are on for 8 s |
| `/bhud swing height N` · `title on` · `off` · `time on` · `off` | all three bars, every character: 6 to 30 pixels high (20 at first, 10 with the slim look), the name, the seconds |
| `/bhud swing look big` · `slim` | the look of the game's own bar, wide and in the middle (the default since 1.26.0); or the thin bar under your cast bar |
| `/bhud swing game` · `game on` · `game off` | the game's own Main Hand, Off Hand and Ranged bars: switched off while one of ours is on for the class, in Edit Mode too (the game's option Swing Timer; the Edit Mode layout is not touched). `game on` brings them back, `/bhud revert` too |
| `/bhud speed` · `speed on` · `speed N` · `speed undo` | the 4K speed setting: render scale 67% (or N, 50 to 100), shadows Low, water Fair, sun shafts, depth and compute effects and multisampling off, upscaling on. `on` only ever lowers; a render scale you type is taken up as well as down (since 1.34.0). `undo` puts back exactly what you had. Alone it only says where things stand |
| `/bhud fps` · `fps all` · `fps reset` | frame rate, pace, graphics settings and the six addons that hold most memory, in five lines; the long report; clear the sample so the next one covers one fight or one zone |
| `/bhud quiet` · `/bhud loud` | lower the draw distance; put it back |
| `/bhud panels` · `/bhud panels N` | panel backgrounds. There are none at first: the gold plan, the blessing panel and the portrait square draw straight on the game, their text outlined. N from 0 to 100 gives the plates back by degree (100 is how they were); alone, it says where it stands |

Blessings (paladin; the macros `Bless`, `bMight`, `bWisdom`, `bKings`, `bFree`, `bProt` are made a few seconds after login and bind like any macro):

| Command | Does |
|---|---|
| `/bhud bless` | the blessings you have, what the `Bless` key casts next, on whom and why, who gets what, which macros exist, whether friendly nameplates take the mouse, and who in the group has no blessing from you. Changes nothing |
| `/bhud bless me X` · `class C X` · `set X` | what you give yourself, a class, or the player under your cursor or your target: `might`, `wisdom`, `kings`, or `auto` for the default |
| `/bhud bless round on` · `off` | with nobody pointed at, the `Bless` key goes to the next one in your group without a blessing from you (you first), or always to you |
| `/bhud bless plates on` · `off` | friendly nameplates take the mouse, so a hovered nameplate counts as your mouseover (they then take clicks too); `off` puts ElvUI's old value back |
| `/bhud bless on` · `off` · `show always` · `needed` | the blessing panel: on or off; always up, or only while someone lacks a blessing or one of yours is about to run out (the default) |
| `/bhud bless unlock` · `lock` | drag the panel (a thin outline shows while you hold it); pin it. Its background is `/bhud panels`, like every panel's: none at first |
| `/bhud bless keys on` · `off` | make and keep the blessing macros. A macro of yours with the same name, or one of these that you rewrote, is never touched |
| `/bhud bless help` | this list in game |

Gold plan (closed in this copy, because it needs a price table that is not here):

| Command | Does |
|---|---|
| `/bhud plan` · `/bhud gold` | show or hide the panel on the character you are on. On at first for the priest it was written for, off elsewhere |
| `/bhud plan on` · `off` | the same, said outright |
| `/bhud plan report` | the whole plan in chat: milestones, the Arcanite transmute, Engineering both ways, the brews that lose gold |
| `/bhud plan herbs` · `pace` | what the herbs in your bags are worth; gold per level and herbs per hour |
| `/bhud plan unlock` · `lock` | drag the panel; pin it. With no place saved it opens at the left edge |
| `/bhud plan size N` · `size auto` | how large the panel is drawn, 0.7 to 2 (auto: 1.3 on the 4K layout, else 1). Its corner stays where it is |
| `/bhud plan reset` | start the pace and herb counts again (your on or off choice stays) |
| `/bhud plan help` | this list in game |

Console keys (MX Creative Keypad, or any keyboard that sends the same shortcut; on by themselves since 1.27.0, no line to type and no key binding of yours written):

| Command | Does |
|---|---|
| `/bhud keys` · `/bhud key` | what each key uses right now: the best healing and mana potion, healthstone, bandage, bomb, food, drink, elixir, scroll, weapon stone and the rest that you carry and can use; your class's nine buffs; and any shortcut that was already yours, which is left alone |
| `/bhud keys list` | all 64 keys with their shortcuts. Items are Ctrl+Shift and a letter, buffs Ctrl+Shift and 1 to 9, the Hearthstone Ctrl+Shift+H, emotes Ctrl+Option+Shift and a letter for the most part |
| `/bhud keys on` · `off` | switch them. Off, or in a fight you logged in to, the game may take such a shortcut for the plain letter or digit |

Silent record (it draws nothing and never reads in combat; `addons/BonhommeHUD/STATE.md` is its format):

| Command | Does |
|---|---|
| `/bhud state` · `/bhud record` | what the record of this character holds |
| `/bhud state now` | read every part at once |
| `/bhud state cost` | how long each read took on your machine |
| `/bhud state on` · `off` | switch the record |
| `/bhud polestar` | what BonhommeHUD found of Polestar, the free and open source levelling guide: its version, the guide and step you are on (both also go into the record), and whether it wears the Bonhomme skin. Without Polestar it says so and nothing else changes |
| `/bhud polestar slim` · `slim undo` | Polestar's guide window small and see-through: its own Compact and Transparent looks, 85% size, a third of the screen at most, faded while the mouse is elsewhere, hidden in a fight. Out of a fight only. `slim undo` puts back exactly what each setting held. Move the window with `/polestar unlock` |
| `/bhud polestar look` · `look undo` | once you picked the Bonhomme skin in Polestar's settings (Look, Theme): take Polestar's window background away and outline its text, through Polestar's own preset; `look undo` puts both back |
| `/bhud haptics` · `/bhud haptic` · `haptics on` · `off` | off by default. On: two squares of a few physical pixels in the top-left corner, cyan beside black, that flash a colour for a tenth of a second on an event: red when you point at something you can attack, green at a friendly player, magenta when a tooltip opens for an interface element, yellow when a party or raid member falls under the line, blue when a spell of yours lights up. A helper on the Mac reads them and buzzes a haptic mouse (`helpers/haptics/README.md`). Sends no key or click; a value the client hides in a fight is skipped |
| `/bhud haptics test` · `enemy` · `friend` · `ui` · `ally` · `proc` with `on` or `off` · `size 2-16` · `low 10-90` | show every colour once, 0.4 s apart; switch one signal; the squares' size in physical pixels; the ally line in percent (default 35) |

Three things the game only shows at their window, so each character does them once: open the bank, open each
profession window, and at the auction house open the Auctions tab.

Other spellings the code also answers to: `/bhud ?` and `/bhud h` (help), `/bhud everything` (all), `/bhud doctor` (check), `/bhud check full` (check all), `/bhud colours` and `/bhud color`,
`/bhud bar`, `/bhud castbar`, `/bhud swings`, `/bhud portraits`, `/bhud low` (lowhp), `/bhud perf` (fps),
`/bhud smooth` (fps reset), `/bhud friends`, `/bhud external` (desk), `/bhud blessings` and `/bhud blessing` (bless),
`/bhud small` (trim), `/bhud uniform` (sync) and
`/bhud untrim` (trim undo).

### `/n64`: N64HUD

`/n64 help` prints the short list. Any unknown word prints it and changes nothing. Nothing in the game changes until
`/n64 setup`, and `/n64 undo` puts all of it back.

| Command | Does |
|---|---|
| `/n64 setup` | pad connected, out of combat: asks for each button once (fifteen on the N64 pad, C buttons first; fourteen on the Super Nintendo pad, D-pad first), then puts the pad's settings and bindings on, now and every time a pad connects |
| `/n64 undo` | every setting and every pad binding back as it was; automatic switching off. With character-specific key bindings, each other character's pad bindings come off at its next login |
| `/n64 auto on` · `/n64 auto off` | switch by itself when a pad connects or leaves |
| `/n64 pad` | what the game sees of the pad: its listings, the one in use, settings, button names, raw readings, bindings |
| `/n64 pad use N` · `/n64 pad use auto` | keep listing N (remembered by name), or let the addon choose again |
| `/n64 learn` · `/n64 learn skip` · `/n64 learn stop` · `/n64 learn clear` | ask for the buttons again; pass one; end early (stopped before the six thumb buttons, Z and R are done, nothing is kept); forget what was learnt |
| `/n64 scheme class` · `/n64 scheme bars` | the built-in layout. `class` (the default since 0.7.0): A jumps, the thumb buttons cast this character's own attacks, with R held its heals, Z centers the camera; on the Super Nintendo pad the D-pad moves you. `bars`: 0.6.2's layout, one layer per row of your bars. Applied at once when a pad is on; what `/n64 bind` and `/n64 mods` changed is kept per layout |
| `/n64 spells` | which spell each spell button casts on this character, and for a button that copies a key instead, why (the spell is not in the spellbook yet, or the game did not take the binding by name). Picks are marked "your pick" |
| `/n64 pick` | 0.8.0. Point the mouse at a spell in the spellbook, an item in a bag or a button of your bars, then press the pad button that should have it (hold R, or ZR on the N64 pad, with it for that row). Kept for this character only, for this pad and layout, and put on again at every connect. Out of a fight only; while it runs the pad's buttons fire nothing. A second `/n64 pick`, `/n64 pick stop`, sixty seconds without a press or a fight starting ends it |
| `/n64 pick B=Smite; R+B=item:Name; X=macro:Name` | the same by name, one or several at once, with or without a pad connected. A name alone is a spell, `item:` and `macro:` say otherwise, `B=` with no name takes that pick off. A spell not in this character's spellbook, or a macro that does not exist, is refused and said |
| `/n64 pick list` · `/n64 pick clear B` · `/n64 pick reset` | this character's picks on this pad and whether each is on; take one off; take all of this character's on this pad off. The buttons then follow the list again |
| `/n64 bind` · `/n64 bind R+A SHIFT-1` · `/n64 bind L JUMP` · `/n64 bind reset` | list the pad's bindings; make a chord copy a key, or run a command (then `/n64 setup` applies it); back to the built-in list |
| `/n64 mods Z R ZR` | the buttons that hold Shift, Ctrl and Alt for the layers; name two and there is no third. The built-in rows follow the buttons named |
| `/n64 ui own` · `/n64 ui game` | the pad on your own bars (default), or the game's Gamepad interface while a pad is connected. With `own`, the game's "Gamepad" option can be on or off: ticked while a pad is in use, the pad is put back on your bars within a second, and the Edit Mode layout you use is put back when the game replaces it |
| `/n64 set NAME VALUE` · `/n64 unset NAME` | one more game setting kept while a pad is connected |
| `/n64 labels auto` · `/n64 labels pad` · `/n64 labels keys` · `/n64 labels off` | what the hotkey text on the bars follows |
| `/n64 spot on` · `/n64 spot off` | dim the bar buttons that are not on the held layer (default on) |
| `/n64` | toggle the layer label: what is held, named for who holds it (the pad's R or ZR, or the keyboard's SHIFT, CTRL, ALT, CMD), in ElvUI's font and your class colour; nothing is drawn behind it, and nothing at all while nothing is held |
| `/n64 show` · `/n64 hide` | show or hide it explicitly |
| `/n64 unlock` · `/n64 lock` | let it be dragged; lock makes it click-through again (the default) |
| `/n64 reset` | put it back above the action bars |
| `/n64 quiet on` · `/n64 quiet off` | on (default): the label is drawn only while something is held. off: it reads BASE in between |
| `/n64 layout pve` · `/n64 layout pvp` | glyph set of the keyboard-helper mode (`/n64 labels keys`); relabels at once |
| `/n64 relabel` | refresh now; prints scanned / labelled / changed |
| `/n64 status` | version, mode, plate state, pad, last counts |
| `/n64 kind` · `/n64 kind snes` · `/n64 kind n64` · `/n64 kind auto` | which pad the connected listing is: the Super Nintendo or the N64 pad (read from its name by default); setting it by hand is kept for that listing |
| `/n64 setup new` | ask for every button of the pad again, then put them on. Plain `/n64 setup` on a known pad asks only for the buttons with no name yet |
| `/n64 learn ZR` · `/n64 learn DR DL` | ask for those buttons only, the rest of the table kept, and put them on at once |
| `/n64 test` · `/n64 test stop` | what the game reads for each press: its name, the button it is learnt as, what it is bound to, and any axis that moves with no name. Nothing is learnt or fired while it runs |
| `/n64 pad use all` | the game reads every listing of the pad, for a pad whose listings each see part of it; `/n64 pad use auto` goes back to one. While the N64 and the Super Nintendo pad are both connected, only the pad in use is read |
| `/snes` | the same command as `/n64`: `/snes setup`, `/snes pad` and every word above |
| `/n64 help` | the list. Any unknown word prints it and changes nothing |

The pad's built-in layout since 0.7.0 is by class (`/n64 scheme class`). N64 pad: A jumps; B, C down, C left, C up and
C right cast the character's attacks 1 to 5; with R held, A, B and the four C buttons cast support spells 1 to 6 (heals
first); with ZR held the six are keys 1 to 6; Z centers the camera; Start takes the nearest enemy (with R the nearest
enemy player, with ZR it starts the attack); L interacts; the D-pad copies V, B, the backtick and the u-grave key, and
with R it is auto-run, character, map and bags. Super Nintendo pad: the D-pad moves you (up and down walk, left and
right turn) and carries no ability, ZL and ZR sidestep, A jumps, B Y X are attacks 1 to 3, with R held B and Y are
attacks 4 and 5 and X and A the first two support spells, Select runs by itself (with R the map), Start takes the
nearest enemy (with R the nearest enemy player), L interacts (with R it starts the attack). A spell is bound by name
only when it is in the spellbook; until then the button copies its key of the bars. The spells per class are in
`addons/N64HUD/README.md`.

Under `/n64 scheme bars` the layout is 0.6.2's, one layer per bar row. The six buttons under the right thumb (A, B, C down, C left, C up, C right)
copy keys 1 to 6. Held Z makes them Shift-1 to Shift-6, held R makes them Q E R T Y H, Z with R G F S X Z C, held ZR
7 8 9 0 - =, and Z with ZR Shift-Y G T R E F (Z is always the button right above): all 36 buttons of the three bar blocks, and no keyboard key is rebound.
A held layer button is Shift (Z), Ctrl (R) or Alt (ZR) to the game, so macros that read modifiers see it, and Alt is
the game's default self-cast key. Where ZR is no button of its own the right block stays on the keyboard. Start targets
(nearest enemy player; with Z nearest enemy, with R nearest friend, with both yourself), ZR with Start jumps, L
interacts, the D-pad copies V, B, the backtick and the u-grave key, and with Z it is auto-run, character, map and bags.
The Switch Online Super Nintendo pad (N64HUD since 0.6.0) has its own layout: the D-pad walks and sidesteps, ZL and ZR
turn, R holds Ctrl, L interacts, Select toggles walk and run (with R auto-run), Start targets the nearest enemy player
(with R it jumps), and B Y A X copy 1 2 3 4 (with R Q E R T). Its learn is 14 presses, D-pad first.
`addons/N64HUD/README.md` has the table.

`/n64 relabel` reports two different zeros:
- **"ZERO buttons found":** no known bar exists on this client. Report it.
- **"ZERO labelled":** it says why: no pad connected, the pad's buttons not learnt yet (`/n64 setup`), or no pad
  button bound to a bar button.

### `/bsync`: BonhommeSync

| Command | Does |
|---|---|
| `/bsync` | full snapshot now and status (any words after it are ignored); in combat it runs when the fight ends |

## On the Mac, outside the game

| Command (from the repository folder) | Does |
|---|---|
| `bash tools/bhud_state.sh` | turn the game's saved record into the pages a Claude session reads: `~/WoW-backups/state/bonhomme-state.md` and `bonhomme-state.json.txt`. The game may be running; it writes its saved file when you log out or type `/reload` |
| `bash tools/bhud_state.sh status` | when the game wrote its file, how old the pages are, whether the watcher is on |
| `bash tools/bhud_state.sh watch --apply` · `unwatch --apply` | turn the watcher on (it writes the pages by itself each time the game saves) or off. Without `--apply`: a dry run |
| `bash tools/bonhomme_ui.sh save [label]` · `list` · `status` | snapshot the whole interface state (game closed) to `~/WoW-backups/UI/`; list snapshots; what changed since the last one |
| `bash tools/bonhomme_ui.sh restore [STAMP]` · `restore [STAMP] --apply` | dry run of putting a snapshot back; put it back (what is on disk is snapshotted first) |
| `bash tests/run.sh` | every check that needs no game; it lists each addon's version first |

## Settings outside these addons

| Where | What |
|---|---|
| `/ec` → General → Auto Scale | pixel-perfect on the 1080p TV (0.7111) |
| `/ec` → NamePlates → Player | your own plate: In Combat, With Target, Hide Delay |
| `/polestar` (or `/pole`, `/ps`) | Polestar's guide window, shown or hidden. `/polestar guides` picks a guide, `/polestar options` opens its settings (Look → Theme has the **Bonhomme** skin BonhommeHUD offers), `/polestar hide` hides everything Polestar shows, `/polestar questlog` lists quests the route never hands in. Polestar's own list: `/polestar help` |
| `/console Contrast 50` · `/console Brightness 50` | neutral picture levels (you had 45/45) |
| `/console nameplateShowSelf 1` | game's own player plate (needed by ElvUI's) |
