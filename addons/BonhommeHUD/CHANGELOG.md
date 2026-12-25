# BonhommeHUD changelog

## 1.41.0 (25 Dec 2026), white swings, yellow abilities, and a thicker edge

The numbers on yourself (`/bhud text`). Against a warrior the swings and the strikes are both physical, and both were the same orange.

- **A plain swing is a white number, an ability of a weapon a yellow one**, as the game writes the hits you deal. The edge has the school in its full colour: orange for physical, and red round a swing that burns. Hits a shield or a block took part of follow the same rule, and critical ones are larger, as before.
- **Magic hits and heals keep their colours.** A magic hit is its school's colour in a darker edge; a heal is mint in the edge of its school.
- A swing of two schools has the first on the edge and the second on its minus sign. Thorns, and what you take for somebody else, name no school until the game sends one; they were orange until then.
- **The edge is twice as thick, on every number.** The digits stay as large and as far apart as they were; where two digits stand close, their edges lie over each other and never over a digit.
- The edge can no longer stand off its number. The game makes a text as wide as the shape of its last letter, and the number, its black line and its edge each ended a little differently, so a number that hangs by its right side or its middle could stand a few pixels beside its own edge. All three now end at the same place. (Worked out from how the game sets letters on screenshots, not from a number seen to be off.)
- Two lines of numbers keep apart by their height with the edge.
- `/bhud text test` shows a swing beside an ability, large and small. With `/bhud text outline off` white and yellow stand on the game's own black outline, and a swing of another school has that school on its minus sign.
- The new letters are there once the game has been closed and opened, not after a `/reload`.
- Not seen in the running game yet. Not known: whether the game calls a hunter's Auto Shot and a wand's shots swings or abilities.

## 1.40.0 (24 Dec 2026), nine repairs of its look

What screenshots of 1.36.0 still showed square, touching or out of line. All of it is on the screen only: no saved setting is written, and class colours stay as they are.

- Two cooldown icons stand four of the screen's pixels apart, whatever space the game leaves between them. It laid them over each other.
- A row of cooldown icons that you hung beside your own bar in Edit Mode comes level with it, at every zoom. Its side and its distance are yours, and Edit Mode still finds and saves the place you gave it.
- The number on a buff by the minimap goes to the corner above when its time stands under it: the one ran into the other.
- The button that takes you off a flight, the head of ElvUI's damage meter, and Polestar's own buttons, list rows and flight timer have the corners and the edge of the rest. On Polestar's, the edge still takes the colour that says the mouse is there or the creature is near.
- Polestar's pale box on the experience bar is as high as the bar and ends round with it, and the lines that part the experience and reputation bars run from edge to edge.
- The magnifier on a round map stands beside Polestar's star, no longer over it.
- `/bhud corners off` takes all of it back but the level row, which goes with `/bhud near off`.
- Repaired: Edit Mode, opened in the same fight as a `/bhud around off`, found the bars in this addon's places. It finds them in yours.
- Not seen in the running game yet.

## 1.39.0 (24 Dec 2026), your bars under your character from the first login

- Somebody new, whose computer has no settings of this addon, has their health, mana, cast and swing bars under their character from the first login, with what is on them and their cooldown icons beside them. One chat line says what moved and that `/bhud around off` puts everything back.
- Who had the addon before keeps what they have. `/bhud around on` puts the bars there.
- Repaired: with the bars on, a login or a `/reload` in the middle of a fight moved the cast bar and the cooldown icons at once. Now nothing moves before the fight ends, at a `/bhud around off` too.
- Before you take the addon out for good, type `/bhud revert`: the game remembers its own switches, your own health and mana bar among them, also without the addon.
- Not seen in the running game yet.

## 1.38.0 (24 Dec 2026), your bars under your character, for everybody

- `/bhud around on` (new, `Around.lua`): your own health and mana bar, your cast bar and your swing or wand bars stand under your character and follow the zoom, with your short buffs and every debuff on you beside them, on any screen and without ElvUI. Through 1.37 that needed one 4K screen and the HUD's own ElvUI profile.
- Nothing moves before you type it. The first login says once that it exists. `/bhud around off` puts every frame, size and setting back as it was; so does `/bhud revert`.
- The places are worked out from your screen at a login, and again when the screen, the interface scale or the Edit Mode layout changes. One rule for every screen: the distance to the feet goes with the picture's height and the camera's angle, the sizes with your interface scale, and the room ends at the highest frame that stands there.
- Without ElvUI it is the game's own cast bar, in its own look. Locked to your unit frame in Edit Mode, it is left there.
- The game's cooldown icons, which its own layout stacks in the middle over the action bars, stand right of your own bar meanwhile, no wider than the room there. A row you placed in Edit Mode stays.
- The game's switch for your own bar (`nameplateShowSelf`) is turned on with it, per character, and its value from before is kept and put back.
- On the 4K layout nothing changes.
- Not seen in the running game yet.

## 1.37.2 (24 Dec 2026), three small repairs

Played on ElvUI's own code and defaults (`tests/test_bonhommehud_elvui_code.py`) as well as on the stand-ins. Not seen in the running game yet.

- **A level the game holds back is red on ElvUI's target frame and tooltip too.** ElvUI gives a player far above you a grey "??", its colour for easy prey, in three places. 1.36.0 put the nameplate right; now the other two read "??" in the game's hardest colour as well. Only for players, and only where the game tells no level: every level that is told, every monster and every name stays as ElvUI has it, the names in their class colour. It holds for any text of ElvUI's with its `[difficultycolor]` tag, a format of your own too. Somebody of your own group whose level is not known yet is nobody to run from and keeps ElvUI's colour. `/bhud levels off` gives ElvUI's own back at once, here too.
- **The faded icon for a buff a friend is missing now shows on a fresh ElvUI.** On party frames it hung from the friend's row of buffs. A new ElvUI profile on Forever has that row off: it is never filled and never given a size, so the icon may not have shown at all, and the test's stand-in for the row hid it. It hangs from the end of a row that is on: the buffs, else the debuffs, for which it makes room; without either from the frame itself, right of it, or above it in a party that stands side by side. When you switch a row on or off, the icon follows. Where `/bhud party` is on nothing changes. On a friend's nameplate without a row of buffs it stands above the plate.
- **Nameplates show as far away as the game's own setting.** This add-on wrote 41, the furthest there is in another version of the game; Forever starts at 45, so it took some of it away. The game is now asked for its own distance, and no number of ours is written: whoever has less gets it, whoever has more keeps that, and where the game does not say, nothing is touched. Our 41 gives way to it on each character at the next login. `/bhud revert` gives back what you had before the add-on came, never our 41.

## 1.37.1 (24 Dec 2026), on somebody else's computer

For a copy of the add-on that others may use. On LP's own screens nothing changes but one line of the gold plan.

- **A 4K screen that isn't LP's.** With ElvUI on a screen 3840 wide or more, every login said "ElvUI profile not found: Bonhomme-S8" and switched ElvUI's Multi-Monitor and Ultrawide settings off. The 4K layout now acts by itself only where one of the HUD's own ElvUI profiles is on the computer (`S8.Ours`); they do not come with the add-on. ElvUI's saved profiles are read before this add-on loads, so LP's 4K screen is known from the first question on.
- **Without its price table** (`PlanData.lua`, AHledger's prices, which a shared copy leaves out) the gold plan stays off quietly: no error, no panel, and `/bhud plan` says that its data did not load.
- **The gold plan's DATA line** carries AHledger's credit in full, "Prices from AHledger (ahledger.com)". In most fonts it now takes two lines, and the panel is one line higher.

## 1.37.0 (24 Dec 2026), what an item usually asks at the auction house, beside what it asks now

For finding what is cheaper than usual at the auction house, as herbs are after a drop, and at what price an item is worth buying. It is part of this add-on, not one more to install. Not seen in the running game yet.

- **It listens** (`Prices.lua`, new). While you browse the auction house, the lowest price for one unit of every item it lists is remembered: one entry per item and day, all days kept, in the addon's own saved settings (`BonhommeHUDPrices`). It sends no search, posts nothing and bids on nothing. These are prices asked, not prices paid: the game shows no addon the latter.
- **On an item's tooltip**, in your bags, in a link, on a reagent, at the auction house: the last price seen; the middle and the ends of what the other days asked; on how many of those days it was dearer; the time before, which tells a drop of today from one that has become the rule; and what the number you carry comes to at both prices, for deciding whether to gather it or buy it.
- **A list beside the auction house** holds everything you browsed on that visit, lowest against its own days first. It ends where the window ends and the wheel brings the rest. Each row says how many days stand behind it, and an item seen for the first time says "first day". Point at a row for the item's tooltip.
- **No line is drawn.** No price is called good or bad, no item is left out, and there is no number here from which on something counts. An item is measured against its own days. The order is today's price against the middle of all its days, today's among them, so an item with one other day behind it cannot climb as far as one with many.
- **Its first days are not empty:** the last looks the silent record kept of each item (eight at most) are taken over once.
- **Which auction house:** prices are kept per realm (by its number) and per side; a neutral auctioneer has his own.
- Gear is told apart by item level and suffix. Its own list is read only when all of it has come, since the cheapest may be on the last page.
- `/bhud prices` says how much is kept, `/bhud prices mageroyal` lists an item day by day, `/bhud prices list` opens and closes the list (`list off`: no longer by itself), `/bhud prices off` stops all of it and keeps what was remembered.
- Cost, in the test's Lua: a page of 500 items takes 4 to 9 ms to remember, and its list 3 to 5 ms at first and 40 to 65 ms once each item has 120 days behind it, only when new prices came. 500 items over 120 days are 1 MB in the saved file. Away from the auction house it reads nothing.

## 1.36.1 (23 Dec 2026), what LP's first two screenshots of 1.36.0 showed

Right on them: the levels (19 yellow, 23 and 24 red, seen from 18), class colours, your own bar filled from end to end, the side action bars level with the middle one. Wrong, and repaired here:

- **The guild lay on the end of a long name**: ElvUI writes both on one line, from its two ends. The guild now has what the name leaves of that line: whole, else cut short with dots, and none where less is left than a letter is high. The name is never touched.
- **The icon of a cast lay on the portrait.** ElvUI puts both at the right end of the bar. On a player's nameplate the icon stands left of the level now, on both sides. A profile that has them on two sides, or no portrait, stays as it is.
- **One portrait was a circle.** A portrait's two sides are equal, but the game measures them with a rounding error; one that came out a hair higher than wide was taken for an upright bar and got half circles. A portrait is an icon now whatever it measures.
- `/bhud levels off` gives ElvUI's own back for the first two, together with its level; `/bhud corners off` for the third.
- Not changed: where players stand side by side their nameplates lie on each other, levels with them. How far apart they stand is the game's setting for nameplates, kept in ElvUI's profile.

## 1.36.0 (23 Dec 2026), a player's level on the nameplate, readable in a fight

Players' levels were hard to read on nameplates, enemies' above all. The level now has the game's difficulty colours; the class colours come first, since they say how to react to a player, and stay as they are on friend and enemy alike. Not seen in the running game yet.

- **What was wrong.** ElvUI wrote a player's level 12 high beside a name of 18, in the same corner as the guild, so on anybody with a guild the two lay on each other. And where the game holds a level back (its skull), ElvUI's colour rule counts from the -1 it is given and ends at the easiest colour: a grey "??", on exactly the player to run from.
- **Now** (`Levels.lua`, new): the level stands at the left end of the bar, an enemy's a third higher than the name, a friend's as high as the name. A raid mark on that side moves it over, a class picture or PvP sign that a profile has there too.
- **The colour is the game's own**, asked for each level from the rule behind the levels on the game's nameplates. On this client: grey for who gives you nothing, green from 3 below, yellow within 2 either way, orange from 3 above, red from 5 above. None of these numbers is written in the addon, so it follows the game should it change them.
- **The skull stands beside the number, never in its place.** The game holds the level of an enemy far above you back from every addon (UnitEffectiveLevel gives -1; its own note says "Target is too high level to tell"). When its other call (UnitLevel) gives the number, that is shown beside the skull. When neither does, there is no number to show, and "??" stands there in the hardest colour. `/bhud levels` says what the game gave for your target, by both calls.
- **Class colours are not touched**: the bar, the name, the class picture and every border stay as ElvUI makes them, on both sides. Monsters keep ElvUI's level.
- `/bhud levels off` gives ElvUI's own level back at once, `on` ours. Nothing is written to ElvUI's settings and nothing runs on every frame. One line in the chat at the first login.

## 1.35.0 (23 Dec 2026), your own bar whole again, and the rest of the screen in the same shape

Two screenshots of 1.34.0 showed your own nameplate broken, not as it was designed. The cause was read from those screenshots, pixel by pixel, and the outlines and fillings of all the rest were gone over with it; the repair itself has not been seen in the running game.

- **Your own bar.** 1.34.0 cut the fill of your health and mana to a thin line. The game draws that picture in slices, and goes on doing so when it is given another file; the masks for the round ends then cut each slice. The slices are ended first now (`Soft.lua`, Whole). Should a client keep them, that bar stays square and whole and `/bhud corners` says "left square". That slices are the cause is worked out from the pixels (the model fits to 1 part in 255), not seen. What lies in the bar ends with it: a heal on its way, a shield, what a cast will take.
- **Nameplates.** The power bar and the portrait are cut like the health bar. Only the health bar was.
- **Experience bar.** The rested and quest parts stuck out of its round ends. Polestar's "+1 level" lay across the reputation bar, green on gold: it stands in the end of the experience bar now, in white. Polestar's pale box, your quests ready to hand in, stays as it was.
- **Cooldown rows.** On a character without ElvUI's skin for them (Entropic) the game's dark shadow filled the gaps between the icons.
- **Edges.** ElvUI's buff and debuff icons get the two pixels all else has, the middle bar's panel gets an edge, and a bright icon no longer shines past its corners.
- **Debuffs, ElvUI's too:** the edge is light where ElvUI has red, which is kept for low health, and has our colours for magic, curse, disease and poison. A colour you chose in ElvUI yourself stays, and nothing of ElvUI's settings is written. Seen from the next login on.
- **Tooltips, bags, bank, character sheet, gear flyout** (`Windows.lua`, new): corners of 8 units and the same edge; an item's slot keeps the colour of its quality. The notice in the quest guide ("Your bags are full.") has soft corners. As they are: the health bar under a tooltip, the character's model, the vendor list, Overlord.
- `/bhud corners off` gives all of it back at once. If the corners are off when you log in, one line in the chat says once that the fault is repaired.
- New pictures: start the game again after the install.

The two side action bars, level with the middle one. This one changes ElvUI's saved layout, in two places and nowhere else.

- **What was wrong.** On the ViewFinity the buttons left and right stood 5 pixels lower than those in the middle (rows 2090 and 2085 of LP's screenshot of 02:15). The three bars were placed on one line, but the middle one has a panel whose margin lifts its buttons, and the side ones have none.
- **What changes.** At the first login on Bonhomme-S8 the height of two places in that ElvUI profile, `ElvAB_2` and `ElvAB_3`, from 46 to 49.667 with LP's bars. It is worked out the way ElvUI places a button, cut to its whole pixels, so it follows another margin or button size. Nothing else in ElvUI's profile changes, the stance and pet bars above them included, and no other profile. ElvUI is told to move the bars while you play; no file is written by hand.
- **The way back.** Where the two bars stood is kept as it was written. `/bhud s8 level off` puts that back and it stays so, `/bhud s8 level on` levels them again, `/bhud s8 level` and `/bhud status` say how many pixels each side bar is off on the screen. One line in the chat tells you at the login that does it. Going back to 1.34.0 puts the two places back by itself.
- A side bar you moved yourself stays where you put it.

## 1.34.0 (23 Dec 2026), the whole screen in one shape

The softened corners of 1.33.1, carried to the whole screen, ElvUI's own pieces too. None of it has been seen in the running game.

- **One rule for every piece** (`Soft.lua`). An icon has a corner of a fifth of its side: action, pet and stance buttons, the game's cooldown rows, the icon beside a cast bar. A bar up to 24 high ends in half circles: your own bar, swing, wand and cast bars, experience, reputation and threat, nameplates. A taller piece has corners of a fifth of its height, and a unit frame made of several parts is one piece: only its outer corners are cut, 8 units at the most.
- **One edge**: two pixels of the design system's ink. Where ElvUI gives a border a colour that says something (worn gear), the edge has it.
- The icons of the game's cooldown rows stand a little apart; they touched.
- **`/bhud corners off`** gives the square borders back at once, `on` the soft ones; the buffs' own corners still need a `/reload`. **`/bhud corners test`** switches the new part on and off in turns for 24 seconds and says what a frame took both ways: what it costs in a crowd only your screen can say.
- **What it touches.** Pictures on the screen while you play: nothing is written to ElvUI's files or saved settings. Overlord, bags, the character sheet, tooltips and the quest guide's window stay as they are.
- **How.** Masks at the ends or corners of each piece, made once and set again when its size changes; nothing runs on every frame. The game takes three on a picture (its own encounter timeline says so); none has more than two of ours. A client that lacks one of the pictures keeps everything square.
- **`/bhud speed 80`** and any other number you type is taken upward too. The ceiling was the render scale you came from, so at 67% nothing could raise it from here. `/bhud speed on` still only lowers, `/bhud speed undo` goes back to what you had, and the version changes neither your render scale nor your shadows by itself.

## 1.33.1 (23 Dec 2026), after the first fight with 1.33.0: schools, one smooth outline, letters that match, softer icons

Seen in the game with 1.33.0: Fire damage came up in white.

- **A fault of 1.33.0.** The game sends a hit in two messages, its number and its school. Once two had come in one instant, 1.33.0 turned away every pair that came even a frame apart, and a spell then stayed white. Now nothing is turned away: of all who could belong together those are joined whose time apart is nearest to the usual one, learnt from the last nine, and a better match that comes later takes a number from a worse one. They may be half a second apart (was a quarter).
- `/bhud text` also says what the game sent: how many messages, with which school masks, how long after the number, and how many came without their other half. Both counts stay when you log out and are told once more at the next login.

Heals had a ragged outline that jumped at times while they moved, and damage spells had none.

- **One outline on every number**: a thin black line, then a smooth band. On a hit the number is the school and the band a darker shade of it; on a heal the number stays mint and the band is the school. Small words (a buff by name, a dodge, mana) keep the game's thin black outline.
- **What was wrong with the old one.** It was six more copies of the number on a frame of their own, each at its own fraction of a pixel. On a heal whose school came after its number it appeared while the number was already moving, and with another font setting, which shifted the number; a critical heal shrank in whole font sizes, seven texts at a time; and it was gone before its number had faded.
- **What it is now.** A letter shape of its own: three small fonts (`fonts/`, made from Manrope, the design system's body face, by `tools/text_fonts.py`; SIL Open Font License) in which every letter has the same width and place, so the number, its line and its outline are one text at one spot. It is there from the first moment, a school only changes its colour, and all of it fades as one. Three texts a line where a heal had seven.
- `/bhud text outline off` gives every number the game's own thin black outline again.

The letters of the cast bar were not the size of those on your own nameplate.

- The letters on the cast bar and on the swing and wand bars are as high as those on your own bar, at every zoom. That size is the game's own (10), and your own bar shrinks with the zoom; the cast bar had the size ElvUI gives your unit frames and the swing bars one that went with their height, both the same at every zoom. It is read from the bar, so it follows a change there. ElvUI's own setting is not touched, and `/bhud near off` brings it back.

Buff and debuff icons and their borders get rounded corners.

- **Softened corners** on buff and debuff icons and their borders (`Round.lua`, `/bhud corners`): on nameplates, unit, party and raid frames, by the minimap, beside your own bar, and on the faded icon of a missing buff. A mask cuts a fifth of the side off each corner; the border keeps its width around the curve, and the shade that runs over an icon with its time has the same corners. Two masks an icon, set once when it is made, nothing on every frame. `/bhud corners off` and a `/reload` give square ones, to compare the frame rate in a crowded fight.

- **An even edge** on the icons beside your own bar and on the faded ones: two pixels on all four sides. It was one unit, which is 1.5 pixels on the ViewFinity, so your screenshot of 02:15 shows it 1 pixel wide on one side and 2 on the others.
- The time on the icons beside your own bar reads 55m and 4, as on every other icon, not "55 m" and "4 s". The shield number on your health bar is as high as the bar's own letters.

And of the earlier notes:

- 1.33.0's note says that each of the nine faults of its second read has a check of its own: it is eight, the ninth is a limit of the game (an attacker whose nameplate does not show).

## 1.33.0 (23 Dec 2026), the combat text by school

The combat text takes the colour of each spell's school, for all the schools there are. Heals have it too, without ever looking like damage, and a hit flies from you toward whoever dealt it, as far as the game lets an addon know. None of it has been seen in the running game.

| School | Colour | Where it is from |
|---|---|---|
| physical | tangerine #FF9300 | the design system, as before |
| holy | pale gold #FFE680 | the game's own; the design system has no yellow |
| fire | firetruck red #F5232B | the design system, where it is heat |
| nature | lime #8FD400 | near the game's green; the design system's green is the heals' |
| frost | aqua #00A2FF | the design system |
| shadow | violet #8B5CF6 | the design system |
| arcane | strawberry #FF2F92 | the design system |

- **A hit** is one colour with a thin black outline. **A heal** is always the same mint number, with a thick edge in the colour of its school. Both ways round were drawn on LP's own screenshots, in colour and in grey: with the school inside and a mint edge a shadow heal still read as a shadow hit.
- **Several schools at once**, all 127 mixes: on a hit the number has one and its minus sign the next, on a heal each half of the edge has one; magic goes before physical.
- **How.** The number comes with its amount hidden and without its school. A second message about the same hit or heal, `UNIT_COMBAT`, has the school in the open. Nothing says which comes first, so the one that comes first waits a quarter of a second for the other. No school: hits in off-white (a swing in tangerine), heals in plain mint.
- **Toward whoever most likely dealt it.** The game never says who dealt a hit, and the combat log is closed to addons in Forever too: its events and what they hold are for the game's own code alone, and the lines of its chat tab reach an addon locked. The direction is a help and nothing depends on it, so it is a guess, among the enemies whose nameplate shows. Most weight has being at you (you lead their threat, in dungeons too; outside dungeons and battlegrounds, an enemy player who has you as target); then, for a spell, a cast that ended in the last second and a half; then being your target, in a fight. Of two alike the nearer one. When nothing points to anybody, hits rise on the left as before. Heals always rise on the right.
- Where the guess is wrong: a hit from behind the camera, or a fall in the middle of a fight, flies to an enemy you do see.
- The two columns stand a little further out (160 from the middle, was 125), so that what flies has room and never crosses them; the second column of a side, for many lines at once, stands at 410, so that no long name reaches into it.
- The game's outline is black only, so the edge of a heal is the number itself, drawn behind it to every side. All of its pieces are made once at the login.
- `/bhud text` says how many hits and heals got their school since the login and how many flew; `/bhud text test` shows every school.
- **A second read of the code** found nine faults of this version before it went out, each with a check of its own now: one message without its other half gave every later number in a fast fight the colour of the one before; somebody else's vehicle could count as yours; a loading screen in a vehicle went back to your own numbers; a font whose file is gone meant no text at all; long names ran into the next column; the edge showed through a number while it faded; and three smaller ones.
- Also: a line that fails half way is no longer lost for later ones; a heal of nothing shows nothing; an amount the game leaves out writes no line.

## 1.32.0 (23 Dec 2026), combat text on yourself, your own effects, your bars together, and the buff a friend is missing

After the first look at 1.31.0: the buffs a friend lacks, a combat text on yourself, the short effects on you (Weakened Soul, a shield), and the cast bar and swing timers beside your own nameplate and no longer at your unit frame. All of it comes on by itself at the first login, with one message in the chat that names each `off`. None of it has been seen in the running game.

| What | Where | Off |
|---|---|---|
| The time left on small icons | friends' and enemies' nameplates and party frames, icons of 22 or less: 10 high at the bottom edge, was 16 high in the middle and hid the icon | goes with `/bhud plates off` and `/bhud party off` |
| A buff a friend is missing and you can cast (`Missing.lua`) | a faded icon at the end of their row of buffs: party frames, in dungeons and fights too; nameplates of your group and of the friendly player you target | `/bhud missing off` |
| Combat text on yourself (`Text.lua`) | left of your character what is done to you, right what you gain | `/bhud text off`, or one kind: `/bhud text rep off` |
| Your own effects (`Effects.lua`) | left of your own bar; what is left of the shield on the health bar. ViewFinity S8 layout | `/bhud effects off` |
| Cast bar, swing and wand bars (`Near.lua`) | right under your own bar at every zoom; the swing bars slide down while you cast. ViewFinity S8 layout | `/bhud near off` |

- **Missing buffs, the choices made.** A priest's Fortitude, and Divine Spirit on who has mana; one blessing of your own from a paladin, Wisdom for who has mana and Might for the others; whatever rank, group prayers count. Not Shadow Protection, which is for some fights only. **Never on strangers you walk past**: in a capital that would be an icon over nearly every head. Not on who is dead, away or out of sight.
- **How, when the game hides from addons who has what.** Nothing asks. An empty row of the game's own takes that one buff: it is one unit wide while it is empty and an icon wide when the buff is there, and it pushes the faded icon out of a window of its own size. The game moves it.
- **Combat text.** Damage in tangerine (a blow) or violet (a spell), heals in mint, mana in blue, buffs and debuffs by name as they land and fade, dodges, blocks and what a shield took, reputation and honor, the start and end of a fight; a critical one is larger. The numbers are hidden from addons: they are shown and never added up, so a run of small hits is a run of lines. Past about eight lines a second on one side the rest is left out. The game's own combat text on you is hidden while this is on and comes back with it off; its setting is not touched.
- **Your own effects.** Buffs of two minutes or less from anybody, the long ones that wait for the next spell or wear off by charges (Inner Fire, Lightning Shield and the like, by class), every debuff in a frame of its kind's colour. What ends soonest stands nearest to the bar.
- **The bars.** ElvUI's cast bar is only told where to stand: your profile and its Edit Mode place stay, so off is exact. Swing and wand bars are 16 high there, 20 elsewhere. Your own bar leaves room for them above the cooldown icons.
- Costs: no new script on every frame. A line of combat text is written once and moved by the game's own animation (0.03 ms a line in the test bench, 16 lines a second at most). In a group, or with a friendly player targeted, one look a second at who is dead or away.
- Tests: the four new parts have 228 checks of their own; one more file models the client's rows, with the sizes it gives them.

## 1.31.0 (23 Dec 2026), what you can take off and the buffs you cast, on your party frames

In a dungeon the game draws friendly nameplates itself and lets no addon near them, so what they show elsewhere goes on the party frames. It comes on by itself, once, at the first login on a HUD profile, with one line in the chat. None of it has been seen in the running game.

**The frames are ElvUI's**, which hides the game's own. They stay open to addons in dungeons, raids and battlegrounds, in a fight too: the client's code (1.60.1.71619) always allows picking buffs by spell on your group and debuffs by kind. Only changing the rows is refused in a fight or a battleground; the addon then waits.

| Where | Before | Now |
|---|---|---|
| Party, the portrait | the portrait | while there is a debuff you can take off (your class, your level), its icon as large as the portrait, with the time left. One icon, never two. Clicks and the cursor go through it |
| Party, right of the frame, first line | three debuffs of any kind, 30 wide | crowd control first, then the debuffs you cannot take off; 18 wide |
| Party, right of the frame, second line | nothing | the buffs you cast, what ends soonest first; then, grey, from others: big saves, the flag, what your class could cast, shields, heals, Freedom |
| Party, ElvUI's small coloured squares | one for each of your class's buffs | off: the icons say the same |
| Raid frames | those squares, and the health bar tinted by a debuff you can take off | the same, and that debuff's icon at the left end of the frame, over the squares there while it lasts |

- The same groups, spell lists and order as on a friend's nameplate (`Plates.lua`), so both read the same way. They follow the character's class at each login and the level by the game's own rule.
- Your own frame shows the buffs a friend's would, not your form, your armour or your food: those are beside the minimap.
- Five icons a line. A sixth goes to a second line that stays beside its own friend, over the other line.
- `/bhud party` says what they show, `/bhud party off` puts back every setting it changed and it stays off. Another profile that has the icons gets its own settings back at its next login. A size or a filter you change in ElvUI yourself stays.
- ElvUI's files are untouched: these are settings of the profile in use, kept with their old values.

**Not in it:** a mark for a buff a friend is missing (Fortitude, a blessing).

- Costs nothing between logins: the game itself keeps the icons up to date. No script on every frame.
- Tests: 69 checks of its own, by a model of the client's filter rules and ElvUI's placing rules. Outside the repo it was also run with ElvUI's own code and defaults on the five exported profiles: the same icons, and off is exact on each (87 or 88 settings).

## 1.30.0 (23 Dec 2026), your own bar follows your character

At the first look at 1.29.0, in an inn, the camera was close and the bar cut across the waist. It now moves with the camera, stays under your feet, takes a size that blocks nothing, and has the look of the rest of the HUD. It comes on by itself at the first login on the ViewFinity S8 layout. None of it has been seen in the running game.

**Why 1.29.0 was wrong.** Its place (126 under the middle of the screen) was measured on six pictures, all with the camera far out. In the inn the feet are 282 under the middle.

**What it does now** (`Under.lua`, new). The bar glides with your zoom and stays just under your feet, 81 under the middle at the usual furthest zoom, 305 in the inn.

| | |
|---|---|
| Size | three quarters of its size when your character is small, whole from the middle distance on, down to six tenths where there is less room under the feet. The row of cooldown icons that hangs on it goes along, in place and size |
| What it avoids | it ends above the cooldown icons at every zoom; above the extra action button, a zone's button or the one to leave a vehicle while one shows; and it steps under the "you are stunned" icon while that shows |
| Look | the bar texture, font, border and backdrop of your cast bar, health in your class colour, mana in the blue of your other frames. It is still the game's own bar, so absorbs and the mana a cast will take stay |
| Edit Mode | it holds still while Edit Mode is open. A place you save there wins from then on. A place saved before this version is taken over once, at the first login, and the chat says so |
| `/bhud under` | where it is and the zoom it reads; `under on`, `under off` (back where Edit Mode has it, with the game's look). `/bhud mac` and `/bhud revert` give it back too |

**What the game does not give**, checked in the client's own files (1.60.1.71619) and the documentation of its functions:

- No nameplate for yourself that follows your character, and no call for where you are on the screen. So the place is worked out from the zoom.
- The zoom is the one you set. How close a ceiling or a wall pushes the camera is not told. So indoors the bar takes one low place, right for a low ceiling: in a high hall it stands lower than your feet. Outdoors, a wall or a slope behind you can push the camera in, and the bar is then too high until you move.
- The tilt of the camera. It is placed for a rather flat camera: looking down steeply leaves a gap under the feet.
- A Tauren's feet are lower than an Undead's. The bar is set 1.3 times lower for one, an estimate until there is a picture.
- Closer than about 6 yards the feet come lower than there is room. The bar then stops just above the cooldown icons, at six tenths of its size.

**Your group in a dungeon.** In dungeons, raids and battlegrounds the game draws friendly players' nameplates itself and closes them to every addon, ElvUI included. So the rows of 1.28.0 and 1.29.0 cannot show there. What the game lets one choose is what its own plates show: names and health in class colour, debuffs and what holds them were on already; the buffs you cast on them are now on too (Fortitude, a shield, Renew, a blessing).

**Frames.** Ten times a second it reads the zoom and four yes-or-no answers: 6 microseconds each time, measured outside the game. While it glides, about half a second after you zoom, a script of 7 microseconds runs on each frame. Otherwise nothing is written.

- Tests: 69 checks of its own; the layout check now tries it at ten zooms, indoors and out, stunned or not, with a button up or not, against all the other pieces.

## 1.29.0 (23 Dec 2026), friendly nameplates on, what you can dispel, your own bar under you, the camera held

After the first login with 1.28.0: friendly players' nameplates show by default, with the buffs you cast or could cast and the debuffs you can take off; on enemies your own debuffs and the buffs you can take off come first; your own nameplate stands under you, clear of the other nameplates and of the rest of the screen; and the camera keeps the zoom you set. All of it comes on by itself at the first login. None of it has been seen in the running game.

**Why friendly nameplates were gone.** 1.28.0 hid them in cities and inns, a rule of its own that LP had not asked for. It is dropped at the first login, once: they show everywhere. In a crowded capital they cost frames, how many is not measured: Shift+V hides them on the spot until you change zone, `/bhud friendly city` in every city and inn, `/bhud friendly off` everywhere.

**What the plates show now.** It follows who is playing, on a profile that three characters share.

| | Enemy players | Friendly players |
|---|---|---|
| First row | your own debuffs and nothing else, as large as the crowd control (30, was 22), up to 5 | debuffs you can take off: disease for the priest, disease and poison for the paladin, poison (16) then disease (22) for the shaman; magic from Dispel Magic (18) or Cleanse (42) on |
| Second row | once you know Dispel Magic (level 18) or Purge (level 12): the buffs it takes off, first. Then big saves, others' slows and healing cuts, and what they just pressed | first everything you cast; then big saves, the flag, the buffs of your class from anybody (Fortitude, Shadow Protection and Spirit for the priest; blessings and auras for the paladin; totems, Water Breathing and Water Walking for the shaman), then shields, heals and Freedom. Up to 5, was 4 |
| Right of the plate | crowd control, as before | crowd control, as before |

- Learning the spell is enough: the row changes a moment later and one line says so, after the fight if you are in one. The paladin has no such spell, so nothing is said there.
- The shortest time comes first in each row, so when a row is full it is the hour-long buff that falls off, not the shield.
- What you changed yourself in ElvUI stays: only numbers that 1.28.0 had written are brought up to date. `/bhud plates off` still puts back everything from before 1.28.0.

**Your own nameplate.** In this game it is the Personal Resource Display, a bar at a fixed place. On the ViewFinity S8 our layout had it in the top left corner since 1.22.0. Its top is now 126 under the middle of the screen, centred. The camera keeps your character in the middle, so that is under your feet at any angle: they are 54 to 70 under it in LP's six pictures. It ends well above the cooldown icons and the action bars, sits just under the "you are stunned" icon, and takes no clicks. The row of utility cooldowns that hangs on it in Edit Mode comes along, to its right. Moved in Edit Mode and saved, it is yours and stays where you put it. The other screens keep Edit Mode's place.

**The camera.** Our own settings for this screen wrote the furthest zoom back to 2.6 at every login, zone change and inn, over the 4 that LP had set. They now hold 4. If the game refuses 4 or takes less, what it takes is kept, never under 2.6; `/bhud status` says which one is in force. `/bhud mac` and `/bhud revert` give back the value from before, as they did.

**Frames.** Two events, a login (0.4 ms) and a change in the spellbook, and nothing per frame. Picking what to show costs about 1.5 microseconds for each buff or debuff that changes, on an enemy or a friend, measured outside the game. Drawing is the game's own work and can only be measured there.

- Tests: 128 checks on the nameplates (81 before), 38 more on the camera and your own bar. The step from 1.28.0 was run with 1.28.0's own file on LP's four exported profiles: the undo gives back each of them exactly.

## 1.28.0 (22 Dec 2026), buffs and debuffs on players' nameplates

The buffs and debuffs that matter, on friends and on enemies. New part, `Plates.lua`; nothing changes until you type `/bhud plates on`, and `/bhud plates off` puts every old setting back. Tested in a mock game, and against ElvUI 16.04's own filter code, the client's own aura code (1.60.1.71619) and LP's exported desk profile. None of it has been seen in the running game.

**Why friendly players showed nothing.** The profile has them as "name only", and ElvUI gives such a plate no icons at all. The look stays: the name alone, in the middle, with bar, level, portrait and cast bar switched off one by one, which leaves room for icons.

| | Enemy players | Friendly players |
|---|---|---|
| Right of the plate, largest, time left | crowd control: stuns, fears, Polymorph, Sap, Gouge, roots, silences, bombs | crowd control |
| First row | what you put on them; then others' slows, disarms, healing cuts (Mortal Strike, Wound Poison), Curse of Tongues, Faerie Fire, Hunter's Mark | debuffs you can take off |
| Second row | big saves (Divine Shield, Blessing of Protection, Ice Block); buffs your group can dispel or purge that end within 2 minutes; anything of 30 seconds or less, which is what they just pressed (Sprint, Evasion, a potion) | saves, shields and heals over time from anybody; Freedom, Fear Ward, Free Action, Innervate; the flag in Warsong Gulch; your own Fortitude or blessing (no icon of yours: not buffed by you) |

Every rank is in, so it holds from level 10 to 60. An enemy's hour-long buffs, your side's Fortitudes from others, auras and stances stay off.

**What the game does not allow.** In a fight or a battleground an addon cannot read what is on another player. It may only tell the game's own icon rows what to show:

- an enemy's buffs by kind and length, never by name;
- a debuff on an ally by kind alone. So crowd control on an ally shows only where the game itself tags the spell; `/bhud plates check` asks it and names the ones it does not. On enemies those show anyway, by name;
- no change in a fight or in a battleground: the command says so and changes nothing.

**Frames.** Friendly nameplates now go off in cities and inns and on everywhere else, battlegrounds included: `/bhud friendly city`, set together with the icons. `/bhud friendly on` keeps them on in cities too; Shift+V still works on the spot, until you change zone. This addon runs nothing per frame and hears no aura: one event, a login, 0.3 ms. Picking what to show costs about 2 microseconds for each buff or debuff that changes, on an enemy (8 filters, 7 before) or a friend (7, none before), measured outside the game. Drawing the icons is the game's own work and can only be measured there.

- `/bhud plates` says what shows and whether it is on. The old words `apply` and `undo` still work, and the older set of 1.6.0 is undone by `off` as before. The 1.6.0 text said "at most 3 buffs"; ElvUI's number is a limit for each filter, not for the row.
- The spells are five filter lists of ElvUI's own, "Bonhomme CC", "Slows", "Saves", "Mine" and "Flag" (`/ec`, Filters). ElvUI shows everything when a list is missing, so a login puts a missing one back.
- Tests: `tests/test_bonhommehud_plates.py`, 81 checks, and `tests/plates_model.py`, the client's rules for what an addon may pick.

## 1.27.0 (22 Dec 2026), console keys: items, buffs and emotes on one press

Keys of their own for the emotes and consumables that matter, and a page of buffs for each class, for yourself or for a friend. New part, `Keys.lua`; nothing else changes. Tested in the mock game only, which answers a press the way the client's own button code does. None of it has been seen in the running game.

- **64 shortcuts, on by themselves on every character.** Each is one button: one press uses one item, casts one spell or plays one emote. No line to type, no key binding of yours written, and a shortcut that already does something of yours keeps doing it. The Hearthstone is one of them (Ctrl+Shift+H), so its own setup line is not needed any more.
- **18 kinds of item, always the best you carry and can use:** healing, mana, swiftness, free action, invisibility and other potions, healthstone, bandage, bomb (at your cursor), poison cure, food, drink, food that buffs, elixir, scroll, flask, weapon stone or oil (a lure on a fishing pole), water breathing. Checked by name against the 1,001 consumables Wowhead lists for WoW Forever.
  - Forever's numbers are not Classic's: its Minor Healing Potion asks for level 10 and the Lesser one for 3, and nearly every bandage is item level 1. The order goes by what is stronger, not by what is asked for.
  - The elixir and scroll keys give the next one that is not on you yet, and never one your class gets nothing from: an alchemist's strength elixirs stay in the priest's bag. A discolored healing potion, which takes most of it back, comes after the plain ones. A sapper charge is on no key.
- **Nine buffs a class.** The ones for others go to the ally under your cursor, else your friendly target, else you, like the `Bless` macro, which is the paladin's first key. A spell not learned yet is named when you press its key.
- **36 emotes,** the ones with a voice first.
- **In a fight** the game locks what a button does. The choice is made before it and again when it ends; the healing and mana keys carry the next two potions as well.
- `/bhud keys` says what each key uses, `/bhud keys list` every shortcut, `/bhud keys off` gives them back. `/bhud check` covers the part.


## 1.26.1 (22 Dec 2026), the gold plan on this afternoon's prices

Fresh prices for a test play. Data only. The layout, the commands and every other line of code are 1.26.0's.

- **Prices of 22 Dec 2026, 20:14 UTC** (AHledger, PvP Horde US, one scan) in place of 09:15 UTC the same day. The same scan as BonhommeGuide 0.19.1, so the two never give two prices for one herb.
- **What it changes in the advice for levels 15 to 30:** the trainer brew that pays most is Lesser Invisibility Potion (145), 2s 6c over its herbs. It was Elixir of Lesser Defense (115), 2s 71c. Swiftthistle and Stranglekelp are still the two to sell raw (6s 56c and 3s 30c after the cut). Minor Rejuvenation Potion pays no more. Arcanite is about 13g a transmute, from 15g.
- Ore: tin sells better raw than smelted now (28c); copper gains 57c a bar.

## 1.26.0 (22 Dec 2026), after the first login on the 4K screen

LP's first login on 1.25.0 and the screenshots of it showed faults in the action bars, Polestar's panel, the gold plan, the swing timer, the cast bar and the experience bar. Each fault was made to happen in the mock game first. None of the fixes has been seen in the running game.

**The 4K layout did not come up at login.** Cause: the login asked whether the profile was `Bonhomme-S8`, not whether the screen was the 4K one (1.25.0, `BonhommeHUD.lua`, the `PLAYER_ENTERING_WORLD` handler), so a character on another profile got one line of advice and nothing else, with ElvUI's Multi-Monitor switch still squeezing the interface into the middle. Now, on this screen, a login puts the character on the layout with its scale, without a reload, and takes the squeeze off whatever the profile. On another screen it goes back by itself. In a fight, a cast or a loading screen it waits, up to a minute. A character on which you left the layout (`/bhud back`, `/bhud mac`, ElvUI's own list) is left alone until `/bhud s8`. The other profile is not written to.

**Action bars.** The places were worked out for buttons of 36, from an old export; his are 45, so each side bar lay 27 units over the middle one. They are worked out from the bars' real size now, at the login and when it changes. Out of a fight the bars were 37% solid; 85% now.

**Swing bars.** One bar for each weapon, in Edit Mode too, and a wand timer closer to the game's own. The two bars on top of each other in the middle were the game's own Main Hand and Ranged bars. The game's option Swing Timer is switched off while one of ours is on for the class, which takes them out of Edit Mode too; the Edit Mode layout is not touched, and `/bhud swing game on` or `/bhud revert` brings them back. Ours have their look: 340 wide and 20 high, dark behind, the name left and the seconds right in larger type, in the middle under the aura icons, clear of the scrolling combat text. `/bhud swing look slim` is the thin bar as before.

**Cast bar.** The priest had the paladin's pink. Cause: a fixed colour sat in the shared profile, and `Swing.FollowCharacter` returned at once unless `/bhud cast apply` had been typed on that very profile. Every character gets its own class colour at login now, on every HUD profile. A colour of your own stays, and so does an undo.

**Experience bar.** It was hidden in fights by the profile he had (`hideInCombat`); on this layout it stays. The reputation bar has its own row above it, as wide.

**Target of target.** Its name ran out of its box over the target's: 190 wide now, from 130.

**Polestar.** On this screen the list is 95% solid (60% with `/bhud polestar slim`, grey on grass) and its target button docks in the guide window. Both go back on another screen, and a value of your own is not touched. **Coordinates** (`Coords`): wide enough for both numbers here.

**Gold plan.** Drawn at 1.3 here (`/bhud plan size`), and on prices of 22 Dec 2026 (AHledger, PvP Horde US, 09:15 UTC). The lines of advice were typed by hand and had gone wrong: Lesser Troll's Blood, the brew they named, loses 1s 12c now. They are worked out from the prices.

**Frame rate.** `/bhud speed on` is a 4K speed setting; it only ever lowers, and `/bhud speed undo` puts back exactly what was there, with everything the game moved along. In order of gain, from LP's own readings in one place:

| Change | Frame | Known from | Undo |
|---|---|---|---|
| render scale 67% | 62.5 to 43.5 ms (16 to 23 fps) | measured | `/bhud speed undo` |
| `/bhud quiet`, draw distance | to about 40 ms (24 to 26 fps) | measured | `/bhud loud` |
| shadows Low | to about 37 ms (26 to 28 fps) | measured | `/bhud speed undo` |
| water Fair, sun shafts, depth and compute effects, multisampling off | ? | not measured | `/bhud speed undo` |

SSAO off gave no gain and is not on the list. The old text in `/bhud fps`, that these settings are "effectively free" on this chip, was wrong at 4K and is gone. `/bhud fps` is five lines now, with the six addons that hold most memory; the long report is `/bhud fps all`. BonhommeHUD's own share, measured in the mock: 1.4 MB, and 0.004 ms a frame when nothing happens.

**Several characters and two screens.** ElvUI keeps one scale for the whole account, so a character that went home on the Mac left the next one on the 4K screen at the Mac's scale, and the other way round; the login puts this screen's scale back. A command that was refused (in a fight, in a cast) no longer counts as you leaving the layout, and `/bhud revert` keeps every later login off.

**The installers.** A run of the N64HUD installer that was killed left its lock behind, and the next run stopped there until the folder was removed by hand. It takes a dead run's lock over now, like the others.

**Tests.** `tests/test_bonhommehud_s8_login.py`, new: that login rebuilt, the three characters in turn, one account going between the two screens, the speed setting. The layout is measured with buttons of 45 and of five other sizes. The gold plan's checks run on frozen prices, so a refresh breaks none.

## 1.25.0 (21 Dec 2026), the screen commands made safe for a key

`/bhud s8` and `/bhud auto` are going on single keys, so a stray, double or badly timed press has to be harmless. The layout itself is the one of 1.24.0. Each fault below was made to happen in the mock game before it was fixed. None of it has been seen in the running game.

**What you moved stays yours.**

- What you place in Edit Mode and save (the quest list, the damage meter, the class resource) stays. 1.24.0 pulled the game's own frames back to the layout every time. While you drag one, nothing moves it.
- A second damage meter window you had dragged lost its place on a trip to the Mac layout and back. Each screen remembers its own now.

**The copy.** The first copy (`Bonhomme-S8-Before`) is written once and never replaced; it is read back before anything is changed, and without a good copy nothing is written. `/bhud reset-s8` keeps its own (`Bonhomme-S8-Last`), and asks a second time before it replaces that one. `/bhud s8 undo` goes back first to before the rebuild, then to the original, Polestar, the gold plan, the damage meter and the UI scale included. If ElvUI refuses, the screen and the copy both stay as they are.

- **An undo by accident loses nothing.** What it takes off is kept too (`Bonhomme-S8-Undone`; past five, only layouts with nothing of yours on them are dropped), and **`/bhud s8 redo`** puts it back with all you had moved.

- After an undo, `/bhud s8`, `/bhud auto` and a new login leave the layout off until that redo. In 1.24.0 one press of `/bhud s8` ended the undo.
- Undo still works after an ElvUI update, which changes a profile the moment it is copied back.
- **`/bhud back`** returns to the profile and scale of before the last switch.

**The wrong moment.** In a fight, during a cast, on a loading screen or while ElvUI is still starting, these commands say why in one line and change nothing; nothing follows later either. The layout is written whole or not at all: broken off at each of its 149 steps in the mock, it was taken back every time. A held or bouncing key counts as one press, and a held undo goes back one step, not two.

**The wrong screen.** `/bhud s8` on a screen that is not 3840 x 2160 names the screen and changes nothing; `/bhud s8 force` does it all the same. A login on the Mac with this profile still chosen writes no layout there. `/bhud s8 undo` works on any screen. ElvUI keeps one scale for the whole account, so another character could file this screen's scale as the Mac's; a scale is only filed by the screen it belongs to.

**Missing or damaged data.** No ElvUI, a renamed or missing profile, a refused switch, saved settings that are gone or of the wrong shape: one line, and your ElvUI profiles are not touched. `/bhud s8` no longer leaves a half-made profile behind.

**Coming from 1.23.1.** The first login takes the copy before it writes anything, and knows 1.23.1's own numbers from places you chose yourself.

**One line a press:** what it did, and how to go back. When a press reloads the interface, the line comes after the reload.

**The updater** (`installers/wow-update.sh`): an older copy never goes over a newer addon, and the one line stops when GitHub cannot be reached (`&&` between its halves). A run killed at its very last step, while it wrote down what it had changed, could not be undone; it can now.

**Tests.** `tests/test_bonhommehud_s8_failsafe.py`, new, 140 checks, among them every order of up to three presses and 2200 random steps. Two readings of the change by a second reader found nineteen faults more; each is fixed and has its check (sections 8 and 9). `tests/test_wow_update_cuts.py`, new: the real installers killed, interrupted and run on a disk that fills up.

## 1.24.0 (21 Dec 2026), the ViewFinity S8 layout, checked with real sizes and made safe to try

A second check of the whole ViewFinity layout. The arrangement of 1.22.0 to 1.23.1 is kept. Every fault below was reproduced in the mock game, or read in the public source of ElvUI, of the game's own interface (1.60.1) and of Polestar, before it was fixed. None of it has been seen in the running game.

**Places.** The overlap check of 1.23.x used sizes typed by hand. With the sizes of LP's exported profile it finds 29 overlaps in 1.23.1; now there is none among 80 pieces.

- Bar 2 sat on the upper row of bar 1: bar 1 is 12 buttons in two rows of six (227 x 79), not one row (492 x 40). Bar 3 is now left and bar 2 right of bar 1, as on the Mac, 8 units from it. The stance and pet bars stand on the row above them, off the swing bars.
- `movers` was emptied, and a mover left out of the new list goes where ElvUI's "anniversary" default has it. That put the class bar on the action bars, the druid and priest mana bar on the player frame, the bag bar, coordinates and queue eye on the right chat, the honor bar on the left chat, and two breath timers on the quest list. All of them have a place now.
- Four listed movers do not exist on WoW Forever (`ObjectiveFrameMover`, `DurabilityFrameMover`, `VehicleSeatMover`, `TotemBarMover`), so the quest list was never moved. It is the game's own frame, and is now placed below Polestar, or under the minimap without Polestar.
- The gold plan is 394 wide, not 210. The Battle.net pop-up touched the minimap's text line. The top centre leaves room for BonhommeGuide's strip.
- The focus cast bar's text hung 10 below a bar that had become 18 tall.

**What was there before.**

- The first login emptied Bonhomme-S8's places with no copy. The profile is now copied first, to the ElvUI profile `Bonhomme-S8-Before`, and **`/bhud s8 undo`** puts it back. It stays undone until `/bhud s8`.
- Every `/bhud s8` and `/bhud auto` wrote the layout again over anything moved by hand. It is written once. What you move or resize stays, also when a later version brings a newer layout. `/bhud reset-s8` is the one command that starts over, and it keeps a copy too.
- ElvUI's Multi-Monitor and Ultrawide switches are still turned off here, and are put back as they were on `/bhud mac` and `/bhud revert`.
- `/bhud trim`, made for the Mac, no longer narrows this screen's cast bars.

**The game's own frames and Polestar.**

- The damage meter's window hangs by two corners from the frame Edit Mode sizes. 1.22.0 kept one, so the window lost its size here, and on the way back to the Mac until a reload. The frame itself is moved now, through the calls Edit Mode keeps for that, with every anchor remembered. A second meter window is put beside it once, and is yours after that.
- Polestar pins its window from its own setting at every zone change, so the place set on the frame did not last. The setting is written now, and each screen remembers its own place.
- A frame the game moves back during a fight is put in place right after it. `/bhud reset-s8` asked for in a fight now rebuilds after it, not only switches.

**Failures.** A step ElvUI or the game refuses was swallowed. It is now named in chat, and in `/bhud check all`. `/bhud status` says whether the layout is on or undone.

**Tests.** `tests/test_bonhommehud_s8_layout.py`, new, 61 checks, measured from `elvui/Bonhomme-HUD2.lua`, the exported profile closest to `Bonhomme-Mac`. Two faults of the checks themselves, both older than 1.21.0: the sweep failed on macOS, whose text rules break accented letters in `string.lower` (the tests now set the plain C rules), and two of the guide's checks said "disagree" when Node was simply not found (they now say so).

## 1.23.1 (21 Dec 2026), ViewFinity S8 first-login chat docking & minimap polish

- **Instant first-login chat docking:** Calls `E:SetMoversClampedToScreen(false)` before `E:SetMoversPositions()` (matching ElvUI `Core.lua`) and runs `Layout:RepositionChatDataPanels()`, `Chat:PositionChats()`, and `Chat:UpdateEditboxAnchors()` both immediately and 0.4s after ElvUI's staggered `E:UpdateAll()` finishes so General and Loot/Trade snap into Left/Right Chat panels on first login without needing `/reload`.
- **Minimap polish:** Normalizes `general.minimap.scale = 1` and `general.minimap.clusterDisable = true` alongside `size = 200` so Blizzard's separate Minimap Cluster never floats detached at top-right.

## 1.23.0 (21 Dec 2026), Samsung ViewFinity S8 4K layout healing & zero-overlap 2560x1440 movers

- **Root-cause fix for 4K frame pile-up:** ElvUI v16.04 `PixelPerfect.lua` treats `E.global.general.eyefinity` (Multi-Monitor Support) on any `>= 3840px` display as a triple-monitor span and clamps `ElvUIParent` to an `816px` center box, piling Minimap, Buffs, Debuffs, Chat, and UnitFrames on top of each other. `Bonhomme-S8` now automatically disables `eyefinity` and `ultrawide` on `ElvDB.global.general` / `E.global.general` and calls `E:UIScale()` before positioning movers.
- **ElvUI profile healing & `/bhud reset-s8`:** Wipes stale/corrupt movers on `Bonhomme-S8` instead of merging onto dirty state, normalizes panel/minimap/aura/unitframe/databar sizes (`200x200` minimap, `430x210` chat panels, `640px` XP bar, `240x54` Player/Target frames), enforces class colours + mint `#45E0A8` accents, and adds `/bhud reset-s8` (`/bhud s8 reset`) to cleanly rebuild `Bonhomme-S8` from `Bonhomme-Mac`.
- **Collision-free 58-frame `2560x1440` layout:** Places every ElvUI mover (Minimap, Buffs, Debuffs, Left/Right Chat, Tooltip, Bags, Microbar, ActionBars 1-6 + ShiftAB + PetAB, Player/Target/Pet/ToT/Focus + Castbars, Party/Raid1-3/Tank/Assist, TopCenter/AltPower/MirrorTimer/Alert/BossBanner/EventToast, Boss/Arena headers, ObjectiveFrame, LossControl, BNET, Durability, Vehicle, GM, Loot, Voice) plus native PRD, Damage Meter, Polestar, and Gold Plan with verified zero overlaps and clean outer margins.

## 1.22.0 (21 Dec 2026), Samsung ViewFinity S8 4K full HUD layout & placements

- **Complete 4K ViewFinity S8 (`2560 x 1440` UI canvas at `0.5333` scale) layout pass on `Bonhomme-S8`:** fixes every displacement inherited from cloning the 14-inch Mac layout while leaving `Bonhomme-Mac`, `Bonhomme-HUD2`, and `Bonhomme-TV-Desk` completely untouched.
- **Top-right corner (Minimap, Buffs/Debuffs, Polestar):** moves `MinimapMover` and `MinimapClusterMover` cleanly to `TOPRIGHT (-16, -16)`, docks `BuffsMover (-212, -16)` and `DebuffsMover (-212, -96)` neatly beside the minimap, anchors **Polestar** on the right edge directly below the minimap (`TOPRIGHT -24, -240`, clearing stale Mac `ui.pos` while saving it for switch-back), and places `ObjectiveFrameMover` below Polestar (`-16, -580`).
- **Top-left stack (Personal Resource Manager + DPS Meter):** unclips `PersonalResourceDisplayFrame` at `TOPLEFT (16, -16)` and stacks WoW Forever's native `DamageMeter` (`DamageMeterSessionWindow1`) cleanly below it at `TOPLEFT (16, -84)` (with any second meter window side-by-side). Hooks `EditModeManagerFrame.UpdateLayoutInfo` and `DamageMeter.SetupSessionWindow` only while on `Bonhomme-S8`, so your `"dG"` Edit Mode layout stays untouched on the MacBook Pro.
- **Bottom-center combat cluster & XP bar:** widens `databars.experience` to `640px` (`14px` tall, `11pt OUTLINE`) at `BOTTOM (0, 10)` so level/current/rested text never overlaps; centers Action Bar 1 (`0, 34`), symmetric side bars (`-220 / +220`), Castbar (`0, 150`, with Swing/Ranged bar docked directly underneath), and symmetric Player/Target frames (`-180 / +180, 190`).
- **Left corridor (Chat + Gold Plan):** docks `LeftChatMover` at `BOTTOMLEFT (16, 16)` and aligns Gold Plan at `LEFT (16, 40)` cleanly in the open corridor between top-left DPS meter and bottom-left chat.
- **Automatic one-time upgrade for existing `Bonhomme-S8` profiles:** runs ~2 seconds after login (deferred if in combat) when upgrading from `1.21.0`, re-applies on every `/bhud s8` or `/bhud auto` on 4K, and restores Polestar, Gold Plan, and native frame anchors when switching back via `/bhud mac` or `/bhud revert`.

## 1.21.0 (19 Dec 2026), Samsung ViewFinity S8 (4K 60Hz HDMI) screen profile

- **`/bhud s8`** (alias `/bhud viewfinity`): switches to `Bonhomme-S8` tailored for the 32-inch Samsung ViewFinity S8 (`LS32H80xU`, `3840 x 2160 @ 60Hz` over HDMI). Default UI scale is `0.5333` (exact `1.5000 px/UI unit` on 2160p, giving a `2560 x 1440` UI canvas with ~12.2 mm / 10.0 mm buttons and ~2.7 mm font cap height at desk distance, and 30% wider horizontal breathing room for Damage Meter, Cooldown Manager, Polestar, BonhommeGuide, chat and unit frames). Hand-tweaks are remembered in `db.scales["Bonhomme-S8"]`.
- **Zero-setup first switch:** if `Bonhomme-S8` does not exist yet in ElvUI, `/bhud s8` automatically clones it from `Bonhomme-Mac` (else `Bonhomme-HUD2`, else `Bonhomme-HUD`) via `E.data:CopyProfile`, carrying over your synced class colours, mint `#45E0A8` accents, firetruck `#F5232B` alerts, tangerine `#FF9300` kicked casts, and panel layout.
- **60Hz HDMI & FoV display CVars (`S8_CVARS`):** while `Bonhomme-S8` is active, sets `maxFPS = 60`, `gxVSync = 1`, `gxTripleBuffer = 1`, and `cameraDistanceMaxZoomFactor = 2.6`. Prior values are saved in `db.s8Prev` and automatically restored when switching back to `/bhud mac` (keeping the 14-inch MacBook Pro's 120Hz ProMotion uncapped) or on `/bhud revert`. Kept separate from the 31 common CVars so other profiles and ElvUI-less installs are untouched.
- **`/bhud auto` & updated login hint:** detects the connected display from `GetPhysicalScreenSize()` (`3840 x 2160` -> ViewFinity S8, `1920 x 1080` -> TV, `3024 x 1964` -> MacBook Pro 14") and switches automatically (or confirms without reloading if already set).
- **Automatic `/bhud sync` & `/bhud all` protection:** on a 4K display while using `Bonhomme-S8`, automatic sync keeps `Bonhomme-S8` (never yanking back to `Bonhomme-Mac`) while still applying class colours, mint `#45E0A8` classless accents, and class-coloured chat names.
- **Tests:** `tests/test_bonhommehud_s8.py` added to `tests/run.sh`.

## 1.20.0 (19 Dec 2026), the client settings and the class macros without ElvUI

What needs nothing from ElvUI should go on working should ElvUI be dropped one day. Found by the TomoMod Forever audit of 19 Dec: the 31 client settings, the 3 bit settings and the 11 class macros (4 priest, 4 paladin, 3 shaman) were applied only while an ElvUI HUD profile was in use (`Active()` in `BonhommeHUD.lua`), though nothing in them needs ElvUI.

- **Where they apply (`Active()`).** On any ElvUI profile, and with ElvUI not loaded. On a HUD profile nothing changes: the same values, that profile's own ones included, the same values kept for `/bhud revert`, the same macros. An ElvUI whose profile cannot be read (a half-working one) gets the common values too, rather than nothing for good; a HUD profile's own values (today only `cooldownViewerEnabled`, which equals the common one) follow at the next pass that reads it. Still out of combat only, a fight queues them for its end, as before.
- **The switch is the addon's own.** `/bhud revert` turns them off and puts every setting back (without ElvUI it now says so before and after, changes no ElvUI profile, reloads nothing, and keeps the ElvUI UI scale it could not put back for a revert made once ElvUI is back, where through 1.19.0 that scale was forgotten); `/bhud apply` turns them on. Through 1.19.0, picking a profile that was not a HUD one in ElvUI also stopped them being applied; now that takes `/bhud revert`.
- **What it says.** `/bhud status` adds "client settings and macros: on" or "off". `/bhud apply`, `/bhud all` and `/bhud check` name the three cases: a HUD profile, another ElvUI profile (the settings on, the HUD's look not in use), no ElvUI. The "left alone" line is gone.
- Everything that is ElvUI's own (the screens and their scale, the trim, `/bhud bars`, `/bhud colors`, the portrait) still asks for ElvUI, unchanged.
- Tests: `tests/test_bonhommehud_noelvui.py`, new, 75 checks. On all six HUD profiles and all three classes, everything the addon writes (settings, bits, macros, kept values, lists, chat) is the same as with the 1.19.0 rule; on another profile and without ElvUI all of it applies, where the 1.19.0 rule applied none; ElvUI loaded with its profile not readable gets the common values, and a HUD profile's own value once it reads; revert without ElvUI keeps the UI scale for later; a login in a fight makes and edits no macro until the fight ends; a value kept from before is kept; revert, apply and friendly without ElvUI; the status, all and check lines. Not seen in game.

## 1.19.0 (17 Dec 2026), the same Edit Mode layout on every character, and a false alarm out of the self-check

After `/bhud all` on the paladin and the shaman, both said "1 left", the paladin read 'Edit Mode: layout "dG"' and the shaman 'layout Modern (the game's own)'. The shared look now carries "dG" to every character.

- **The shared Edit Mode layout (`All.lua`).** At each login, about ten seconds in and never in a fight, the login pass puts the layout named "dG" on when it is on that character's list and another is in use, by the game's own call (`C_EditMode.SetActiveLayout`, the call N64HUD has used since its 0.7.0), and says so in one line with what it was. It is the one thing the pass writes by itself. It creates, changes and deletes no layout, and leaves the layout alone while the game's own Gamepad interface is on.
- **A layout saved as character specific cannot be carried.** The game lists it on its own character only, and no addon can put it on another's list. On such a character the pass sets nothing and says: no layout named "dG" is on this character's list, with what to pick (in Edit Mode on the character that has it, save it as a new layout with Character Specific Layout unticked). Whether "dG" is account wide on LP's client is not known from here: the first login on the priest or the shaman tells.
- **`/bhud all layout`** says the layout and where this character stands; `/bhud all layout NAME` carries another (capitals do not matter); `/bhud all layout off` carries none. Kept in `BonhommeHUDDB.all.layout`. `/bhud all auto off` stops the login line, not the layout.
- **The self-check's "gold plan: this client has no TRADE_SKILL_UPDATE event" was a false alarm (`Check.lua`, `Plan.lua`).** The gold plan registers two names for the same news, a profession window that changed: `TRADE_SKILL_UPDATE` (the Classic name) and `TRADE_SKILL_LIST_UPDATE` (the newer one), and both call the same reader. Forever has the second, so the plan hears the window and nothing was lost; the check counted each name on its own and called the missing one a problem, which is what "1 left" was on every character. A part can now say which of its events bring the same news (`Plan.EVENT_ANY`), and one of them is enough, as it already was for the game calls. `/bhud check all` lists it as found, with the name that answered. With neither name on a client, both are problems as before.
- **The Damage Meter and the Cooldown Manager stay on (`BonhommeHUD.lua`).** Ticked in the game's settings, they switched themselves off again every time. The cause was this addon, not ElvUI: its list of client settings held `damageMeterEnabled` and `cooldownViewerEnabled` at 0 on the first HUD and the Mac profile, and the list is written again at every login and every change of zone, so a tick in the game's options lasted until the next loading screen. Both are now held at 1 on every HUD profile, so while a HUD profile is in use they cannot be switched off in the game's options either: they are meant to show at all times, and taking the two lines out of the list would hand them back to the game. The Cooldown Manager's tracked bars go with its setting; another panel of that kind is not one this addon switches. The camera and combat options that did the same (the head bob in first-person view) are not on this addon's list and were not looked into further.
- Tests: `tests/test_bonhommehud.py`, 2 checks that failed on 1.18.0 (a login and a change of zone put both on). `tests/test_bonhommehud_all.py`, section 9, 25 new checks (the layout put on once, already on, absent, off, in a fight, the Gamepad interface, a refusal, a client that answers late, presets that cannot be counted, nonsense from the client); `tests/test_bonhommehud_check.py`, 4 new checks. Not seen in game.

## 1.18.0 (16 Dec 2026), haptics: a signal square for the MX Master 4 (off by default, a test version)

Lets a mouse with haptics answer to what the pointer is over and to what happens on the screen.

- **`/bhud haptics on`** paints two squares of 4 physical pixels in the top-left corner, above everything: a cyan marker, and beside it a code that is black and flashes a colour for a tenth of a second on an event. Red: you point at something you can attack. Green: a friendly player. Magenta: a tooltip opens for an interface element. Yellow: a party or raid member falls under 35% (once per fall; again after climbing back over 45%). Blue: a spell of yours lights up. Each colour is all-or-nothing per channel, so a reader survives colour management. A higher priority replaces a lower one at once; a lower one waits for a black gap, so two pulses of one colour always read as two.
- **Off by default.** Off, it makes no frame and listens to nothing. `/bhud haptics off` hides the squares and stops every event; a pulse still waiting does nothing. `/bhud haptics test` shows each colour once; `enemy`, `friend`, `ui`, `ally`, `proc` with `on` or `off` switch one signal; `size 2-16` and `low 10-90`. Saved in `BonhommeHUDDB.haptics`.
- **What it never does:** no input, no protected call, no OnUpdate, no mouse on the squares. A reaction, health or name the client marks secret in a fight is skipped, never guessed.
- **The other two halves** are outside the addon, in `helpers/haptics/` with their own README: a Mac helper that reads the squares with ScreenCaptureKit and sends the event over 127.0.0.1, and a Logi Options+ plugin that plays a waveform on the MX Master 4. Neither has run on a Mac or the mouse yet; the README says what is untested and what Blizzard's rules say.
- Tests: `tests/test_bonhommehud_haptics.py`, new, 84 checks (each signal and what is not one, secret values, order, off, the commands, the source sends nothing; the helper's decoder reads the Lua's own pulses at 60 frames a second as the events that made them). Not seen in game.
- **`/bhud check`** counts the squares as a thirteenth part. An event of theirs this client lacks is a note there and not a problem (off by default, each event registered on its own), and a fault they kept shows as a note.
- `/bhud haptics size nan` and `low nan` are refused like the other numbers since 1.16.0 (the draft saved them), and a nan already saved goes back to the default.
- The Mac helper, from the review of 16 Dec: a run of cyan pixels at the edge of the captured picture is no longer taken for the marker (the code square beside it would be outside the picture and the read failed for good), and the remembered place of the squares is dropped when they grow (`/bhud haptics size 8` left the helper reading cyan where the code was, so every event was lost until it was restarted). The per-frame reading is now `decoder.Tracker`, pure Python, tested without a Mac.
- Written 14 Dec as a draft numbered 1.15.0 and kept out of main until LP has the mouse. Brought onto 1.17.1 and merged 16 Dec. **Still not seen in game; the Mac helper has never run on a Mac and the mouse plugin was never built.**

## 1.17.1 (16 Dec 2026), `/bhud all` at the TV

**Fixed**

- At the 1080p TV on a TV profile, `/bhud all` listed the shared look as nothing to do even when the class colours and the chat names had never been run on that character (the automatic run switched off, or not yet due). It could then say "all set" with them missing. Only the move to the shared profile is left out at the TV, as the automatic run already does: the colours and chat names are now listed as left to do and `/bhud all` puts them on, the profile staying where it is. Found by the automated review of pull request 50 after its merge. Covered in `tests/test_bonhommehud_all.py`.

## 1.17.0 (16 Dec 2026), the login pass: `/bhud all`

One command for everything, and a look at every login that says whether this character has all of it.

Through 1.16.0 the look took eight lines typed in order on the first character, and nothing at a login said whether a character had all of it. Each part already knew how to do its own job once and how to say where it stands; nothing asked them all at once.

**New**

- **The login pass** (`All.lua`). At every login, on every character, about ten seconds in (after the shared profile's own run at 5 s and the trim's at 6 s; after the fight if you log in inside one), one chat line says where the character stands: "all set, N parts in place", or what is left and the line that does it. That line reads and writes nothing.
- **`/bhud all`** does what is left, each through the part's own command, then lists every part on its own line: the shared profile, class colours and chat names (on the automatic run's own rules, so colours you changed since are kept and said, not rewritten); the trim on a Mac profile when it was never run; Polestar's preset once you have picked the Bonhomme skin, and its small window; the controller put on again when one is set up and connected (N64HUD's own pass, the one a login runs). A second `/bhud all` changes nothing.
- **`/bhud all check`** prints the same list and does nothing. **`/bhud all auto off`** stops the line at login.
- What you undid stays undone and is listed as your choice: `/bhud sync undo`, `/bhud polestar slim undo`, `/bhud polestar look undo`, `/bhud revert`. Still yours, and named when they apply: picking the Bonhomme skin in Polestar's settings, `/n64 setup` for a controller never learnt, `/bhud sync all`.
- The list also shows the controller's one line (from N64HUD 0.7.0: which pad, which layout, how many buttons bound) and the Edit Mode layout in use.
- `/bhud check` counts the login pass as a twelfth part and asks the client for its two events.

**Changed inside**: `NS.Core.Trim` and `NS.Core.Trimmed`, `NS.Uniform.Pending()` (where the character stands, nothing printed), `NS.Polestar.Look`; `/bhud polestar slim undo` and `look undo` now note that the undo was your choice.

**Tests**: `tests/test_bonhommehud_all.py`, 48 checks in the mock game (the login line once and read-only; the list; each step done once and never twice; what was undone stays undone; a colour changed since is kept; the trim; a login and a `/bhud all` in a fight; no ElvUI profile, no Polestar, no controller addon; a controller addon that throws; the switch and the usage). The command sweep throws `/bhud all` and its words at three classes in and out of combat with junk behind them.

**Not seen in game.** Everything above ran in the mock game only. Unchecked on the real client: that Polestar keeps its settings for the whole account (if it keeps them per character, `/bhud all` is typed once on each); that ten seconds is late enough on a slow login for the shared profile's run to be over (if it is not, the line says the shared look is left and `/bhud all` does it).

## 1.16.0 (16 Dec 2026), the last pass: six fixes, quieter in a crowd, and the addon checks itself

Built on 1.15.0 (`/bhud sync`, installed 15 Dec), which landed on main while this pass was under way; every change below sits on top of it. How it was done: all 7,858 lines of 1.14.0 read, and 1.15.0's changes after it; every command with good and junk arguments on three classes, in and out of combat and without ElvUI; every event the addon waits for fired with odd arguments on the usual client, on one without the optional calls and on one answering secret values. That found no Lua error. Reading found the bugs below; each was reproduced in the mock game before it was fixed.

**Fixes**

- **Gold plan, reagent bag.** Herbs, ore, bars and stone in the reagent bag were not counted: the plan read bags 0 to 4 and the reagent bag is bag 5. 30 herbs there read as 0. The last bag is now the game's own count (`Plan.LastBag`).
- **`/bhud revert` with the old ElvUI profile gone.** When "Bonhomme-Merged" no longer existed, the revert stopped before putting the ElvUI UI scale back, and kept the stale saved scale for a later run. The scale is restored first now, and the message says so.
- **Record, `/bhud state on`.** Gold that moved while the record was off was booked under "other" at the first change after it came back on (5g moved while off, 1s after: 5g 1s booked). The ledger starts from the gold you hold when it is turned on.
- **Gold plan redrawn by strangers.** `UNIT_SPELLCAST_SUCCEEDED` was heard for every unit and each one marked the panel to redraw: in a city or a battleground, a full read of the bags and the skills every second (1,700 bag reads and 400 skill reads in 10 s in the mock). It is asked for your own unit only, and only a cast or a loot that counted marks the panel.
- **Gold plan, first login.** If the game had not given the character's name yet at `PLAYER_LOGIN`, the first-login default was skipped and the panel never came on by itself. It is tried again at `PLAYER_ENTERING_WORLD`.
- **"nan" typed as a number.** `/bhud lowhp nan` and `/bhud portrait alpha|size|zoom|turn|offset nan` were taken and saved (Lua reads "nan" and "inf" as numbers). Each now answers with its usage line, and nothing is saved.
- **`/bhud sync` re-ran with every new version.** 1.15.0's automatic run is keyed to the addon's version, so any later release (this one included) would have moved each character back onto the shared profile and rewritten colours you changed since, once, at the next login. It is keyed to the colour scheme now (`NS.Uniform.SCHEME`, still "1.15.0"): it runs again only when what `/bhud sync` writes changes. Typing `/bhud sync` works as before.
- Smaller: `/bhud swing heightx` no longer reads as `height`; `/bhud fps` survives a client without the addon memory and CPU calls; the record's BonhommeGuide link picks the same character every login when two share a class; a gold plan or blessing error is kept for `/bhud check` and said once, not every second.

**New**

- **`/bhud check`** (also `/bhud doctor`): the addon checks itself and changes nothing. The eleven files that loaded and whether they are one version (a half-finished install shows here); 45 game calls, each with the part that uses it and what is lost without it, a problem when the part cannot work and a note when it can; every event the addon waits for, where the game can be asked (`C_EventUtils.IsEventValid`); every fault a part caught and kept this session; saved numbers the game could not write back, named and taken out. `/bhud check all` adds the calls found and the game's build. The result is kept in the record (`BonhommeHUDState.check`), so the page a Claude session reads shows it after the next `/reload`: the first check of this addon made by the game itself and not by a mock.
- **`/bhud help WORD`**: only the lines of the list that name the word, under their headings.
- **"Did you mean"**: a command one or two letters off is answered with the nearest one before the list (`/bhud swnig`: "Did you mean /bhud swing?").
- **Quieter in a crowd.** `UNIT_HEALTH`, `UNIT_MAXHEALTH`, `UNIT_ATTACK_SPEED` and the gold plan's `UNIT_SPELLCAST_SUCCEEDED` are registered for your own unit where the client can filter (`RegisterUnitEvent`), so other units' events no longer wake the addon to be turned away. The swing bars' frame update returns before reading anything while no bar is up. With the portrait off, target, focus and model events do nothing (each used to start a timer and measure the unit frames).

**Tests**: `tests/test_bonhommehud_check.py`, 43 checks (the six fixes with their numbers, the quieter handlers, `/bhud check` on a clean client and with each fault put in, the event list against what is really registered, help and did-you-mean); `tests/test_bonhommehud_sweep.py`, 47 checks (1,932 commands in nine worlds, every event the addon waits for (71 to 75 by class) with 11 argument lists in nine worlds, and two planted faults to prove the test sees one); one more in the page writer's self-test. The mock's frames now know `RegisterUnitEvent`.

**Not seen in game.** Everything above ran in the mock game only. Unchecked on the real client: that `RegisterUnitEvent` filters as on retail (if it is missing the addon registers the plain event as before), that `C_EventUtils.IsEventValid` exists (without it the check says the events are unchecked), that the reagent bag is bag 5 there, and how the lines of `/bhud check` read in the chat window. `/bhud check` on each character is the way to find out.

## 1.15.0 (15 Dec 2026), /bhud sync: one profile and one colour scheme for Entropic, Enthalpic and Energetic

One command brings every character to the same profile and colours: the class colour wherever something belongs to a class, mint everywhere else.

- **Why Entropic showed no class colours.** 1.14.0 coloured only this addon's own marks (chat prefix, held-panel outline, bless header, Polestar accent). ElvUI's class colours sat in `/bhud colors` and `/bhud bars`, which write only when typed, only into the profile in use at that moment. The characters were on different profiles (docs/STATUS.md: Entropic on Bonhomme-HUD, the others on Bonhomme-TV-Desk). `/bhud cast` gave the cast bar violet / mint / tangerine with class colour off.
- **`/bhud sync`** (new file `Uniform.lua`): puts this character on the shared profile through the same switch as `/bhud mac` (chosen with `/bhud sync use`, else Bonhomme-Mac, else -HUD2, else -HUD), keeps the old profile, then writes class colours (unit-frame health, party and raid included; player plates; names get [classcolor] when they carry no colour tag; your cast bar) and mint #45E0A8 on what has no class (ElvUI's value colour, the mouseover glow). Chat names in class colour. Reaction, power and debuff colours untouched. Every replaced value is kept for `/bhud sync undo`. A key this ElvUI does not have is skipped, never created.
- **By itself**, 5 s after login, once per character per version (`/bhud sync auto off` stops it); in a fight it waits for the end; after `/bhud revert` it does nothing by itself; at the 1080p TV on a TV profile it colours but leaves the profile. `/bhud sync check` shows what would change, `/bhud sync all` points every character at the shared profile, `/bhud sync undo [all]` goes back.
- **Swing and cast bars in the class colour**: priest white, paladin pink, shaman blue, read from the game; the kicked flash is tangerine #FF9300.
- **Palette v2 reds**: the low-health edge, the blessing panel's "needs" and Polestar's fail colour are firetruck #F5232B.
- **moDispel** drops Shadowform on the shift (disease) press; the other priest macros keep it.
- **Bless.lua**: the macro written at the start of a fight is written only while the game still allows it.
- **Chat**: the chatClassColorOverride CVar is 0 (class colours in chat).
- Tests: `tests/test_bonhommehud_uniform.py` (new); the swing, highlight and bless checks ask for class colours. Not seen in game.

## 1.14.0 (14 Dec 2026), the highlight is your class colour

A highlight takes the class colour wherever it stands for your character; mint stays everywhere else.

- **In your class colour now (it was mint):** the "BonhommeHUD:" prefix of every chat line, the outline of a panel you drag (`/bhud plan unlock`, `/bhud bless unlock`), the edge of the portrait square at `/bhud panels 100`, the blessing panel's header ("Bless: Might on ...") and the key lines of `/bhud bless`, and the accent of the Bonhomme skin for Polestar. Entropic gets priest white, Enthalpic paladin pink, Energetic shaman blue.
- **Mint stays where it means something else:** the gold plan's "good, on track" lines, "your blessing, on" and "nobody lacks a blessing", Polestar's success colour, and the paladin's swing bars (the swing and wand bars keep one colour per character: violet, mint, tangerine).
- **The colour** is the game's own for your class (`RAID_CLASS_COLORS`, else `C_ClassColor`), read each time it is used, so anything drawn before the class can be read takes it on the next draw. A colour under 4.5:1 against the HUD's ink #08091A is lifted toward white in 5% steps until it reads: the shaman's blue (about 4.1:1) is the one that moves, a little. While the class cannot be read the fallback is magnesium #DCDCE4, the HUD's text ink, never mint. One function, `Highlight` in `BonhommeHUD.lua`, shared by the other files through the addon's namespace.
- Tests: `tests/test_bonhommehud_highlight.py`, 23 new checks (the three classes, the C_ClassColor path, the lift, the fallback and the read on use, each place it is used, each place mint stays); the portrait edge check in `tests/test_bonhommehud_panels.py` and the accent checks in `tests/test_bonhommehud_polestar.py` now ask for the class colour. Not seen in game.

## 1.13.1 (14 Dec 2026), Polestar's window made small: /bhud polestar slim

Polestar's window took up much of the left side of the screen.

- **`/bhud polestar slim`** sets ten of Polestar's own window settings at once: its Compact look (only the header and the step's goals, 260 wide, rows closer), its Transparent look (no background or border, outlined text with a soft shade), 85% size, a third of the screen at most, 60% opacity while the mouse is elsewhere, and hidden in a fight (back after it). Every value is one Polestar's own settings window offers. Out of a fight only.
- **`/bhud polestar slim undo`** puts back exactly what each setting held before, LP's own changes included (kept in `BonhommeHUDDB.polestarSlim`). `/bhud polestar` says whether the window is slim.
- **Past the promise, said plainly.** Polestar's settings calls (`Polestar.Get`, `Set`, `GetStored`, `Batch`) are not in its `docs/API.md`. So every one of the ten settings is checked to exist in the Polestar that is loaded before anything is written, a setting it refuses puts all ten back, and each call is behind pcall. This is the one place BonhommeHUD writes a Polestar setting, and only when the command is typed.
- **Where the window sits** is still Polestar's: `/polestar unlock` lets it be dragged anywhere.
- Tests: `tests/test_bonhommehud_polestar.py`, 15 new checks; three of them on Polestar's real code (its 0.4.5.2 release): the ten settings read the slim window, each inside the range its settings window offers, and the undo gives back a width set before. Not seen in game: how it looks on the TV is for LP to say.


## 1.13.0 (14 Dec 2026), the gold plan follows each character's professions

Enthalpic's panel said only that the character neither gathers herbs nor brews, and left out Mining and Engineering. The plan was written for Entropic's Alchemy and Herbalism, and a character with neither got the gold goal and a note, nothing more.

- **ORE** (Mining): the ores your skill mines, most valuable first, at their lowest listing less the 5% cut, and the next ore your skill opens. At Mining 119: Silver Ore 7s 12c, Copper Ore 2s 53c, Tin Ore 2s 37c; Iron Ore at 125, 3s 72c.
- **SMELT** (Mining): smelt or sell raw, from what the bars bring after the cut (AHledger's Mining table) against the ore sold raw after the cut. At the snapshot: Copper and Tin into Bronze, 2 bars 6s 14c against 4s 90c raw; Copper Bar +31c; Silver Ore is worth more raw (its bar brings 2s 47c less).
- **BAGS** (Mining, without the herb plan; **METAL** beside it): ore, bars and stone in your bags, valued the same way. Herbs on such a character show under **HERBS**.
- **ENG** (Engineering): the crafts you know that pay at the snapshot, the ones still giving skill first, read from your own Engineering window (open it once), and the trainer recipe that pays most within your cap and no more than 25 under your skill. At Engineering 132/150: Green Tinted Goggles at 150, +29s 37c. Only crafts that pay were read from AHledger, so the line never names a loss; skill-ups that cost gold are not priced.
- Entropic's lines are unchanged. His Engineering comparison ("Plan: Enthalpic keeps it") shows only on a character without Engineering. A character with none of the four professions gets the gold goal and a note naming them. `/bhud plan report` gives the same lines and, on a character without the herb plan, only the riding milestones.
- **The data line** says which scans the lines shown rest on: 13 Dec for the herb plan, 13 to 14 Dec for ore and Engineering, aged from the oldest.
- **Data** (`plan/raw/`, built by `plan/build_plan.py` into `PlanData.lua` and `plan.json`): AHledger item pages for five ores and three stones (each with its own scan, 13 to 14 Dec), AHledger's Mining table (all 16 recipes) and Engineering table (the 91 best by margin), both scanned 14 Dec 2026 06:44 UTC. Mining and smelting skills, bar item ids and the Engineering skills of twelve trainer recipes are Classic values, unchecked in Forever: AHledger's skill column reads 15 to 45 under them, and your own Engineering window decides what still gives skill.
- Tests: `tests/test_bonhommehud_plan.py`, 83 checks (17 new). Not seen in game.

## 1.12.1 (14 Dec 2026), RestedXP dropped altogether

From here on the add-on builds on Polestar and its open data alone.

- `/bhud polestar` no longer looks for RestedXP and no longer has a line about it (`Polestar.lua`). Polestar is the one levelling guide this addon knows.
- Two comments in `BonhommeHUD.lua` no longer name RestedXP. Nothing else changes.
- Tests: `tests/test_bonhommehud_polestar.py` now checks that RestedXP's globals change nothing. Not seen in game.

## 1.12.0 (14 Dec 2026), Polestar in RestedXP's place

RestedXP has to be paid for and Polestar is open source, so Polestar takes its place, joined to `/bhud` without changing what the HUD is built on. The audit is `docs/POLESTAR.md`. Checks first: `tests/test_bonhommehud_polestar.py`, 81 checks, 21 of them against Polestar's own code (its main branch and its 0.4.5.2 release).

- **What Polestar is.** A free levelling guide addon for World of Warcraft: Forever under the GNU GPL version 3 (github.com/fitzforge/polestar), with one Horde route from 12 to 60, an arrow that walks real paths, and two documented interfaces for other addons: `docs/API.md` (version 1) and the Skin API (version 2). BonhommeHUD uses only those two, plus two guarded reads for the guide's title and step count.
- **`Polestar.lua`, a new file.** It draws nothing, has no frame, no OnUpdate and no timer, and does nothing without Polestar. With Polestar loaded it does three things.
- **The record.** Polestar's own messages (`GUIDE_CHANGED`, `STEP_CHANGED`, `TABS_CHANGED`) tell it the guide and step; three seconds later the silent record files them as a new part, `polestar` (guide id, title, step, count, Polestar's version, the skin it wears). Twenty steps in a row cost one read; a step that changes in a fight is read when the fight ends. `/bhud state` has a "Polestar:" line and the page a Claude session reads has a "Polestar route" line (`tools/bhud_state.py`). `STATE.md` has the format.
- **The look.** It offers Polestar a skin called Bonhomme: the HUD's ink (#08091A), text (#E4E3F5, #8D8CB0) and mint (#45E0A8), in the interface's typeface when the client can load it. The scheme asks for Polestar's strict legibility check, and Polestar's real code accepts it unchanged. You pick it once under `/polestar options`, Look, Theme: BonhommeHUD never writes that choice. `/bhud polestar look` then applies the skin's preset through Polestar's own call (no window background, outlined text) and `/bhud polestar look undo` takes it back.
- **`/bhud polestar`** says what was found: Polestar's version, whether its two interfaces answer at the versions this was written for, your guide and step, the skin in use, and whether RestedXP is still loaded beside it. `/bhud status` and `/bhud help` each gained one line.
- **When something is off:** an interface of another version, a refused palette, a call that throws, a value of the wrong kind. Each is said in `/bhud polestar`, none reaches the rest of the addon, and the record keeps what the promise covers (the guide's id and the step number).
- **RestedXP.** Nothing in BonhommeHUD ever called RestedXP. Its companion addon `RXPGuides_Bonhomme` (your guide registered inside RestedXP, and a skin for its window) is removed from the repository. `installers/install_polestar.sh` installs Polestar from its release zip and, with `--retire-restedxp`, moves `RXPGuides` and `RXPGuides_Bonhomme` to a backup.
- **Licence.** No line of Polestar's code, data or guide text is in this repository. BonhommeHUD stays MIT.
- **Tests no longer name the version.** Four tests named the version in their own text; they now read the `.toc`, so a release changes one line.
- **Not seen in game.** All of it. In game: `/bhud polestar`, the skin under Polestar's Look, Theme, `/bhud polestar look`, then one quest step and `/bhud state`.

## 1.11.0 (14 Dec 2026), every blessing on one press

A way to use every blessing without checking who has which: on the ally under the mouse, in the world or on a party or raid frame, and on yourself when there is none. `/bhud bless` says plainly what it does and why.

- **The Bless key.** One character macro named `Bless`, made by the addon on a paladin a few seconds after login. One press casts the blessing that player should get from you on: the ally under your cursor (the body in the world, a party frame, a raid frame), else your friendly target, else the next one in your group who has no blessing from you (yourself first), else you. Alone with nothing pointed at, it blesses you.
- **It picks the blessing so you do not have to.** You get Might; warriors, rogues, hunters and anyone on rage, energy or focus get Might; everyone else gets Wisdom; a blessing you have not trained falls back to Kings, then to the other. Change any of it: `/bhud bless me kings`, `/bhud bless class druid might`, `/bhud bless set kings` (the player under your cursor or your target, kept by name), and `auto` puts a default back.
- **How one macro does that.** A macro cannot ask a player's class, so out of a fight the addon rewrites the `Bless` macro whenever the answer changes: each place in it names the blessing for whoever is in that place right now. The macro's own conditions still choose the target at the press. In a fight the client forbids rewriting a macro, so at the moment a fight starts `Bless` goes back to one blessing for every place, the one you wear, and it picks per player again when the fight ends. That last write is read back: if the game locked macros before it got through, the panel and `/bhud bless` say so and print the text the macro really holds.
- **A blessing of yours already on someone is renewed as it is, never swapped.** Give a mage Kings by hand with `bKings` and the Bless key renews Kings on her when it runs out; the same for the one you wear. Pointing at a player (cursor or target, yourself included) is how you swap it for the set one. Whose a blessing is comes from its caster: another paladin's Kings is never taken for yours.
- **One macro per blessing too,** each with the same order of targets: `bMight`, `bWisdom`, `bKings` for the long ones, `bFree`, `bProt` and later `bSac` for the ones you cast on demand. Which blessings you have is asked of the game at login and whenever your spells change, never hard-coded, and a "Blessing of ..." in your spellbook that the addon does not know gets a macro as well. A macro of the same name that you made yourself is never touched, and one of these that you rewrite by hand is yours from then on. Nothing is rewritten while the game's macro window is open, because the client reloads what you are typing there.
- **Friendly nameplates.** ElvUI's "click through, friendly" setting makes a friendly nameplate invisible to the mouse, and the profiles in this repo have it on. With it on, a hovered friendly nameplate is not your mouseover; the body under it and the party or raid frame still are. `/bhud bless` says which it is, `/bhud bless plates on` makes friendly nameplates take the mouse (they then take clicks too) and `/bhud bless plates off` puts ElvUI's old value back. The addon never switches it by itself.
- **`/bhud bless` in plain words,** in place of the grid of three-letter codes of 1.3.0: the blessings you have, what the next press casts and on whom and why, the order of targets, who gets what, which macros exist, whether friendly nameplates take the mouse, who in the group has no blessing from you or is about to lose one, and the panel's settings. `/bhud bless help` lists the words.
- **The panel** says the same on screen, one line a player. It has no background and no border: it is drawn through 1.10.2's one panel code, so its text is outlined on the game itself like the gold plan's, and `/bhud panels 0` to `100` gives it the old tracker's plate back by degree with every other panel. By default it shows only while someone lacks a blessing or one of yours is about to run out, so it is not there when there is nothing to do (`/bhud bless show always` keeps it up), and in a fight it steps aside. It is pinned and takes no clicks until `/bhud bless unlock`, which shows a thin outline to drag by. The old panel's saved switches are read once: it stays where you put it and starts pinned.
- **On a controller** the D-pad's group targeting targets the ally, which is why a friendly target is the second place: pick the ally on the pad, press Bless. Every macro binds to a pad button or sits on a bar like any other macro.
- **Enable Action Targeting reads ON now.** The addon set `SoftTargetEnemy` to 2 at every login and zone change. The game's own option reads on only at 3 (`Blizzard_SettingsDefinitions_Frame/Combat.lua`), so the tick LP set was taken off each time. It is 3 now.
- **When the game hides things.** A hidden class falls back to the power type, a hidden buff list reads "hidden" and never "missing", and nothing hidden is ever compared. Any fault in this file says so once, stops only this file and leaves the `Bless` macro on the plain order; the CVars, the other macros, the swing bars, the plan and the record carry on.
- Tests: `tests/test_bonhommehud_bless.py`, 207 checks in a mock game that presses each macro the way the client's conditions read: alone, cursor ally, friendly target, party of five, raid, a fight starting and ending, logout, full macro slots, a macro of yours with the same name, hidden values, nameplates, and a fault. A second, independent review of the code found eight defects (another paladin's blessing counted as yours, a hand-given blessing swapped near its end, a spell not yet trained taken for a trained one, two short windows where the macro was a step behind, a frozen panel in a fight, an unchecked write before a fight, a rewritten macro overwritten, typing lost in the game's macro window); each is fixed and has a check that fails without the fix.
- Not seen in the game yet. Which blessings Enthalpic has at 24 is whatever the game answers; nobody has pressed one of these macros in Forever.

## 1.10.2 (14 Dec 2026), no solid panels

Nothing this add-on draws has a solid background behind it any more. Checks first: `tests/test_bonhommehud_panels.py`, 29 checks, 19 of them failing before the change.

- **No panel draws a background any more.** The gold plan, the blessing tracker and the portrait square (`/bhud portrait on`, style square) drew a dark plate with a 1-unit edge at 80, 78 and 100 percent. All three now put their text and their head straight on the game. Their text takes a thin outline and a hard shadow so it reads with nothing behind it, in the font the game or ElvUI gives it.
- **`/bhud panels 0` to `100`** gives the plates back by degree: 0 is none and is where it starts, 100 is each panel exactly as it was in 1.10.1, text included. The number is kept in `BonhommeHUDDB.panels`, one choice for every character. `/bhud panels` alone says where it stands, and `/bhud status` has a line for it.
- **Dragging.** With no plate there is nothing to see while you drag, so `/bhud plan unlock` and `/bhud bless unlock` show a thin mint outline until you lock the panel again. A panel that was only left unlocked shows nothing: the blessing tracker has started unlocked since 1.3.0 and would otherwise have kept an outline on every paladin.
- **Left as they are:** the swing and wand bars. They are bars skinned like your ElvUI cast bar, track and border included, and they show only while you swing. The red low-health edge is a warning, not a panel.
- **Not seen in game.** Everything here is checked against a mock game only. What to look at: the gold plan on Entropic over a bright zone, and the blessing tracker on Enthalpic in a group.

## 1.10.1 (14 Dec 2026), the second pass

A second look at all of the work, brought together into one version. Every fix below began as a check that failed.

- **One gold plan per character.** The plan panel filed its record under the first name alone, and LP's three characters share theirs, so all three wrote to one record: one pace, one herb count, one played time, and one on/off switch for the account. His screenshots of 13 Dec show it: the header read "Bonhomme 24" on Enthalpic and "Bonhomme 15" on Entropic, and Enthalpic was shown the priest's brewing and Engineering lines. Each character is now filed under first name and surname, like the rest of the addon, and the header shows the surname. The shared record is set aside under `legacy` in the saved table and no longer read, so pace and herbs an hour start again from this login.
- **On or off is each character's own choice.** It starts on for the priest the plan was written for and off elsewhere; `/bhud plan` switches it for the character you are on, and `/bhud plan reset` no longer forgets that choice.
- **A character with neither Alchemy nor Herbalism** who turns the panel on gets the gold goal and a line saying why the rest is left out, not another character's brews.
- **The panel no longer covers the quest list.** Its first place was the right edge under the minimap, which is where the game hangs the quest list on LP's screen. With no place saved it now opens at the left edge, a little above the middle: clear of the gamepad hints (top left), the chat (bottom left), the guide (top centre), the bars (bottom centre) and the quest list (right). A place you dragged it to is kept.
- **The Alchemy window on the live client.** The panel asked Entropic to "open your Alchemy window once" and may never have been able to read it: the Classic calls it tried first are not in this client, and its second try asked only for `C_TradeSkillUI.GetAllRecipeIDs`. It now also asks `GetFilteredRecipeIDs`, the call the client's own profession window uses, and reads the Arcanite cooldown with `GetRecipeCooldown`, as that window does.
- **The silent record's gold ledger.** A quest's gold reward was booked under "quest" only when the hand-in event came before the gold. When the gold came first it went under "other", and a reward whose gold never came (a full purse, or a quest that pays no coin after all) was claimed from the next gold of any kind, such as a sale to a vendor a minute later. Now gold of exactly the reward's size that arrived up to 2 seconds before the hand-in is moved to "quest", and an unclaimed reward lapses after 5 seconds.
- Not seen in the game. The 1.10.0 record itself was read line by line against the client's interface code (build 1.60.1.71346): every `C_` call, event, field and enum it uses is there.

## 1.10.0 (14 Dec 2026), a silent record of each character

So that a helper outside the game can know where a character stands: level, reputation, quests, guide step, skills, professions, bags, bank and auctions, without anything showing on the screen.

- **What is new.** `State.lua` keeps one saved table, `BonhommeHUDState`, with a record per character: level, XP and rested XP, gold and where it came from and went, place, stats, skills and professions, recipes, spells, talents, gear, every bag (slots, free, rarity, what it may hold) and what is in them, the bank, the quest log with its objectives, every quest already handed in, reputation, the BonhommeGuide step, your own auctions, the auction house invoices in your mailbox, and the prices your own browsing of the auction house brings back. `STATE.md` is the format.
- **Invisible.** It draws nothing and prints nothing. It has no `OnUpdate`: each read is started by a game event and waits a few seconds, so a burst of events is one read. Nothing is read in combat except level and place; the rest catches up when the fight ends. The login read is spread over eleven short reads, 0.2 s apart.
- **Three things the game only shows at their window,** so each character does them once: open the bank, open each profession window, and at the auction house browse or search what you care about and open the Auctions tab. Everything else is read by logging in.
- **At the auction house it only looks.** It reads what your own searches and tabs bring back. It runs no search and posts, bids, buys and cancels nothing. It records no realm, no account and nothing about another player.
- **`/bhud state`** says what the record holds, `/bhud state now` reads every part at once, `/bhud state cost` prints how long each read took on your machine, `/bhud state off` and `on` switch it. `/bhud status` gains one line.
- **Out of the game.** The game writes the table when you log out or type `/reload`. `tools/bhud_state.sh` turns that file into `~/WoW-backups/state/bonhomme-state.md` and `bonhomme-state.json.txt`, which a Claude session can read. `tools/bhud_state.sh watch --apply` makes that happen by itself; it is off until you turn it on.
- **BonhommeSync** recorded part of this (no reputation, finished quests, bags themselves, guide step or auctions) and printed two "Time played" lines at each login. Its levels, sessions and bank are taken over once; with it unticked in the addon list nothing is read twice. It is not removed.
- In the mock game a full level 60 character (84 bag slots, 84 bank slots, 25 quests, 1,500 finished quests, 60 reputations, 150 spells) is 78 KB in the saved file and about 173 KB of memory. Five idle minutes make no game call at all.
- Not seen in the game yet. `/bhud state cost` gives the real read times once it is.

## 1.9.6 (13 Dec 2026), the swing bars look like part of your cast bar

What the bars measure and when they show is unchanged from 1.9.5; this is how they look, and three settings.

- **Your cast bar's look.** The fill uses the bar texture of ElvUI's player cast bar, the labels its font and outline, the backdrop and border ElvUI's own colours, and each edge ElvUI's pixel size, so the border is one real screen pixel. All of it is read, never written. Without ElvUI or its cast bar, the 1.9.5 look stays.
- **Smoother.** A textured fill is revealed as the bar grows instead of being squeezed, so the texture does not slide. The spark is a 1-pixel core with a faint halo. The seconds are redrawn only when the tenth they show changes.
- **Settings like the game's own swing bar panel**, for all three bars and every character: `/bhud swing height 6-20` (10 by default), `/bhud swing title on|off`, `/bhud swing time on|off`. `/bhud wand` takes the same words. `/bhud swing` (status) adds a line with the look and where it came from. Width, place and scale follow the cast bar on purpose, so they are not settings.
- Not seen in the game yet.

## 1.9.5 (13 Dec 2026), the swing bars count after a /reload mid-fight

- **After a `/reload` in the middle of a fight**, with the game hiding both the swing duration and every weapon speed, the swing bars counted nothing until the fight ended. The last-resort timing (the time since that hand's last swing) measured from the last swing that had a known duration, and right after a reload there was none. Every swing's time is now kept, known duration or not, so the second swing after the reload is timed from the first.
- Found by the Codex review of pull request 19 and reproduced by the audit. It needs `PLAYER_SWING` to carry a hidden duration, which the client's own docs say it never does, so it is unlikely in play.

## 1.9.4 (13 Dec 2026), three fixes from the review of 1.9.3

- **One error no longer hides every bar.** In 1.9.3 a single error in an event or a frame hid all three bars until `/reload`. Now that event or frame is skipped, one chat line says so, and the bars carry on. Only 5 errors within 10 seconds stop them, and `/bhud swing on` or `/bhud wand on` (or `auto`) starts them again without a `/reload`.
- **Zoning and dying stop the bars.** Auto-attack and Shoot end without a stop event when you zone or die, so a full bar could sit on screen until your next attack. Entering the world and `PLAYER_DEAD` now clear both, and the bars fade out as usual.
- **The spec is read from `C_SpecializationInfo` first**, with the global `GetSpecialization` only where that is missing, so the class-and-spec default still works on a client without the old globals.
- **The wand bar stays on one trigger,** the game's ranged swing. LP saw the game's own ranged swing bar fill on every wand shot on Entropic, and that bar starts a swing only on `PLAYER_SWING` (`Blizzard_SwingTimer.lua`, `SwingTimerMixin:OnEvent`), so the event fires on every wand shot. A second trigger from spell casts would only risk starting the bar twice.

## 1.9.3 (13 Dec 2026), main hand, off hand and wand bars on the game's own swing event

Bars drawn for this purpose, as smooth as the frame rate and in the look of the HUD.

- **What times them.** This client sends every auto-attack to UI code as `PLAYER_SWING(swingDuration, swingType)`, with swing types MainHand 0, OffHand 1, Ranged 2 (the client's own `Blizzard_APIDocumentationGenerated/SwingTimerDocumentation.lua`, which lists no restriction on it; the client's own Edit Mode swing bars, `Blizzard_SwingTimer`, run on it, and LP saw them move in combat). Each bar starts on that event, with the duration the game gives. No combat log (forbidden here, see 1.9.2) and no spell cast is read: the wand bar no longer compares Shoot's spell ID.
- **Three bars under ElvUI's player cast bar, as wide as it:** SWING (main hand), OFF HAND (only once an off-hand swing happens, so a two-hander never sees it) and WAND (RANGED on a hunter). Your character's colour, magnesium labels on black, grey HELD for a ready shot while you move, as before.
- **Who gets which, by class and spec:** the swing bars are on for warrior, rogue, paladin, shaman, druid and hunter, unless the spec's main stat is intellect or its role is healer, and off for priest, mage and warlock. The wand bar is on for priest, mage, warlock and hunter. So Enthalpic and Energetic get the swing bar, Entropic the wand bar.
- **Smooth:** the fill is drawn from the clock on every frame, so it moves with your frame rate and has no smoothing lag; a new swing starts the bar empty in the same frame the game sends it; a speed change mid-swing keeps the part already done; a weapon swap restarts a running swing at the new speed; bars fade in over 0.12 s and out over 0.35 s, 0.6 s after the swing ends or you stop, whichever is later; when a bar comes or goes the others slide to their new slot instead of jumping.
- **When the game hides your attack speed in combat** (this client may give addons a secret value there): a hidden speed is never taken for "no weapon", so the OFF HAND bar stays through haste procs and weapon events; it goes only when the game plainly says there is no off-hand weapon. A swing whose duration is hidden takes the equipped speed, else the last swing's duration, else the speed read before the fight, else the time since that hand's last swing. A speed change in combat that the game hides is picked up at the next swing. HELD on the wand bar also follows the game's own start and stop moving events, so it works when your speed is hidden too.
- **Range:** while your target is out of a bar's reach (the client's own `C_SwingTimer.IsTargetWithinSwingRange`, read five times a second) the bar dims to 45%. No answer (no target, or no such function) never dims it.
- **Commands, kept per class:** `/bhud swing on|off|auto` (main and off hand), `/bhud wand on|off|auto` (wand or ranged); auto follows the class and spec. `/bhud swing` says which bars are on and why, the speeds, how many swings it has seen, and whether one of the game's own swing bars is showing too, so you can hide it in Edit Mode. `/bhud swing test` shows the bars that are on for 8 s.
- **Saved switches, once:** `BonhommeHUDDB.swing` becomes `v = 4` with a per-class table; the 1.9.0 to 1.9.2 switches are dropped (they were about the bars this replaces) and one chat line at login says which bars are on.
- **Untouched:** the game's own swing bars, their Edit Mode settings and the `showSwingTimer` CVar (read only, to tell you they show), every ElvUI setting, `/bhud cast`, the gold plan, the portrait, the CVars and macros.
- Not seen in the game yet. Anything unexpected hides the bars with one chat line, never a popup; after that, `/bhud swing` and `/bhud wand` say the bars stay hidden until `/reload` instead of drawing them.
- **Correction to the 1.9.1 and 1.9.2 entries below:** the melee swing bars LP saw were the game's own Edit Mode swing bars (Blizzard_SwingTimer), not ElvUI's. 1.9.2's chat line "melee swing bar gone (ElvUI draws yours)" is gone; nothing the addon prints says ElvUI draws a swing bar.
- Tests: `tests/test_bonhommehud_swing.py`, 149 checks: real `PLAYER_SWING` events in the mock game start the main hand, off hand and wand bars, and each counts down frame by frame; the same with the attack speed hidden; nothing forbidden is called or registered; the `showSwingTimer` CVar is never written by either route.

## 1.9.2 (13 Dec 2026), no more "blocked from an action" popup on load

LP's screenshot, 13 Dec 05:30: on load the game showed "BonhommeHUD has been blocked from an action only available to the Blizzard UI. You can disable this addon and reload the UI.", with Disable and Ignore.

- **The cause was ours, in `Swing.lua` since 1.9.0.** It registered `COMBAT_LOG_EVENT_UNFILTERED` at load, for the melee swing bar. This client, like retail since 12.0.0, no longer gives the combat log to addons, and the attempt to register it fires `ADDON_ACTION_FORBIDDEN` (warcraft.wiki.gg, `COMBAT_LOG_EVENT`: "Fires ADDON_ACTION_FORBIDDEN when attempting to register this event"). It happened on every load, on every character, whatever `/bhud swing` was set to, because the registration ran before the switch was read.
- **Fixed by not asking for it.** Nothing in BonhommeHUD registers or reads the combat log now. The popup is not hidden or wrapped: the forbidden call is gone.
- **The melee swing bar is removed.** It timed your swings from the combat log and had no other source, so it could not work in this client. ElvUI draws your melee swing timer. `/bhud swing on` now says so and stays off; `/bhud swing` and `/bhud swing test` show the wand bar's state.
- **The wand bar is unchanged and stays on.** It reads your own Shoot and Auto Shot casts (`UNIT_SPELLCAST_SUCCEEDED`), not the combat log. `/bhud wand on|off|test` as before.
- **Saved switches, once:** `BonhommeHUDDB.swing` becomes `v = 3` with `melee = false`; the wand switch is kept (a 1.9.0 table gets the 1.9.1 rule: wand on unless another swing timer addon is loaded). One chat line at login only if the melee bar had been on.
- Not changed: `/bhud cast`, the colours, the gold plan, the portrait, the CVars and macros, and every ElvUI setting.
- Tests: the mock game now refuses the combat log events the way the client does and records the attempt; `tests/test_bonhommehud_swing.py` (94 checks) fails if any BonhommeHUD file registers or names them, and was checked to fail on 1.9.1's `Swing.lua`.

## 1.9.1 (13 Dec 2026), the melee swing bar and the wand bar switch apart

ElvUI already draws a melee swing timer, so 1.9.0's melee bar was a second one. In 1.9.0 one switch held both bars, so `/bhud swing off` hid the wand bar too.

- **`/bhud swing on|off` is the melee bar only** (main hand and off hand). **Off by default**: ElvUI draws yours. While it is off the combat log is not read at all.
- **`/bhud wand on|off` is the wand bar only** (Shoot and Auto Shot). **On by default.** Alone, it sits in the first slot, right under ElvUI's player cast bar.
- `/bhud swing` or `/bhud wand` says which bar is on, with the colour, the weapon speeds and the anchor. `/bhud swing test` (or `/bhud wand test`) shows, for 8 s, only the bars that are switched on, and no longer switches anything on.
- **Migration, once:** a 1.9.0 saved table (`BonhommeHUDDB.swing.on`, either value) becomes `melee = false`, `wand = true`, `v = 2`, with one chat line at login. If another swing timer addon is loaded (the same list as 1.9.0), the wand bar starts off too and the line names it.
- Not changed: the timing rules, the colours, `/bhud cast`, and every ElvUI setting. The timers never write to ElvUI's profile; only `/bhud cast apply` does, as in 1.9.0.
- Open: whether ElvUI's bar also runs while you wand. If it does, the wand bar is a second one too, and `/bhud wand off` hides it.
- Tests: `tests/test_bonhommehud_swing.py` now 107 checks (section 14 for the split and the migration).

## 1.9.0 (13 Dec 2026), a swing timer, a wand timer and your cast bar in your colour

A timer for melee swings, one for the wand, and the cast bar, each in the character's colour. 1.8.1 had no swing or wand timer (nothing in this repo drew one), so both are new; the cast bar is ElvUI's.

- **New: swing timer.** A 10-pixel bar right under ElvUI's player cast bar, as wide as it, filling from your last melee swing to the next, with the seconds left. A second bar for the off hand when you hold one. It shows while auto-attack is on and fades 0.6 s after it stops. Every swing of yours, hit or miss (Windfury's extra swings too), restarts its hand; a speed change keeps the part already done; a weapon swap restarts it; your parry takes 40% of the swing off the time left, never under 20% (Classic's rules, not checked in Forever).
- **New: wand timer.** The same bar for Shoot and Auto Shot, from your last shot to the next. Moving holds a ready shot, so a ready bar turns grey and reads HELD until you stand still. Shoot is matched by spell ID 5019 and by name.
- **Colours, one per character, from the design system:** Entropic (priest) violet #8B5CF6, Enthalpic (paladin) mint #45E0A8, Energetic (shaman) tangerine #FF9300, keyed by class. Grey #8E8E9E means held, white #E6E6E6 means kicked, red stays the low-health edge only. Labels and numbers in magnesium #DCDCE4 on black.
- **New: `/bhud cast`** (preview, apply, undo, the same machinery as `/bhud colors`): ElvUI's player cast bar in your own colour instead of class colour. On the priest class colour is white, the same white as the kicked flash. Also: latency shown at the end, channel ticks 2 wide, the spark, no smoothing (the bar is where the cast is), a kicked cast kept 0.5 s so the white shows, black empty part, magnesium text. Every key is one ElvUI ships for the player cast bar (`UF_Castbar`); a key this ElvUI lacks is named with ?? and never created. One profile serves all three characters, so after an apply the colour follows whoever logs in; undo puts back what was there before the first apply.
- `/bhud swing` (status), `/bhud swing test` (both bars for 8 s), `/bhud swing on|off`; `/bhud wand` is the same command. If another swing timer addon is loaded the first time (WeaponSwingTimer, SwingTimer, ElvUI_SwingBar, Quartz and two others), these start off and say so once, so no second timer is drawn over it.
- **What it reads:** your own swings and parries from the combat log (only events whose source or target is you), your own Shoot and Auto Shot casts, your weapon speeds and whether you are moving. It writes `BonhommeHUDDB.swing`, and the player cast bar keys of ElvUI's live profile only on `/bhud cast apply`. The header's 1.3.0 line "casts are never read" is corrected.
- **Isolated** like the gold plan: its own file (`Swing.lua`), frames and events, every handler behind `pcall`. In `BonhommeHUD.lua`: the version, the ElvUI helpers handed to Swing.lua (`NS.Elv`), two slash commands and two help lines.
- **Found, not changed:** the ElvUI profiles have `castClassColor` and `castReactionColor` on, and ElvUI checks those before `castColor`, so the 1.6.0 palette's gold "kick it" never shows on target and focus cast bars: player casts are class coloured and NPC casts reaction coloured.
- Tests: `tests/test_bonhommehud_swing.py` (82 checks, mock game, Lua 5.1).

## 1.8.1 (13 Dec 2026), the 1.7.4 review's four findings and lint fixes

What the review and the linter found, cleared in one go.

- **The ElvUI portrait's turn follows the frame.** `/bhud portrait elvui` wrote each frame's turn once, from where it stood then. While it is on for the profile, a later layout pass (mover drag, `/bhud mac|desk|tv`, a scale change) writes the turn again for a frame that moved, through the same DbSet, and keeps the first old value for undo. ElvUI is updated only when a value changed, so it settles after one pass.
- **`/bhud portrait status` says "full colour" for the square** (its default since 1.7.3); it said "greyscale". The `color` usage line shows the real state too.
- **A `color = false` left by main's 1.7.2 no longer keeps the square grey.** That 1.7.2 saved its default `color = false` into the table, and since 1.7.3 a saved false wins. One migration (portrait v 5) drops a false that was never chosen; one chat line says so when the square was affected. `/bhud portrait color off` now marks the choice (`colorChosen`) and is kept.
- **Undo after a `/bhud portrait elvui` that changed nothing** (every value already matched) says so and clears the record, instead of "was never run there".
- Lint (luacheck, Lua 5.1): the unused `BlessShown()` removed; unused locals in Plan.lua renamed. The rest of luacheck's flags are WoW globals (the API, `SlashCmdList`, the saved variables, `ElvDB`) or an intended one-pass emptiness loop.
- Tests: 18 new checks in `tests/test_bonhommehud_174.py` (section 16).

## 1.8.0 (13 Dec 2026), the gold plan for Entropic, 15 to 60

What to do for gold at each level on the way to 60, so that riding and training cost as little of it as they can. Built on Grok's profession plan, LP's pick on 13 Dec: Entropic keeps Herbalism and Alchemy, Enthalpic keeps Mining and Engineering and mails SAF-T bombs, and a re-check at level 40.

- **New: `/bhud plan`** (also `/bhud gold`). A small panel, on by default on the priest and off elsewhere, draggable after `/bhud plan unlock`. Lines: GOAL (riding 100g at 40, then epic riding 1,200g at 60, against the gold you made a level since the plan started), NOW (the guide's zones for your band and what to do with herbs there), BREW (the Alchemy brews you know that pay at the snapshot, the ones still giving skill first, and the next trainer brew that pays from herbs only), BAGS (what the herbs in your bags fetch after the 5% cut), XMUTE (Transmute: Arcanite at Alchemy 275 from Pestlezugg in Gadgetzan, then its 47-hour clock), HERBS (herbs and gold an hour from your own loot; from level 38 it shows Grok's 2g-an-hour line for the level 40 re-check), ENG (until 40: Engineering moved to Entropic now against at the re-check, from the economy task) and DATA (the snapshot and how old it is).
- `/bhud plan report` prints the whole plan, the trainer brews that pay and the ones that lose gold. `/bhud plan herbs`, `/bhud plan pace`, `/bhud plan reset`, `/bhud plan help`.
- **What it reads:** your level and XP, gold, Alchemy, Herbalism and Riding skill, your bags, your own Alchemy window when you open it, your own loot lines and your own Transmute: Arcanite casts. It writes only `BonhommeHUDDB.plan`. It never buys, sells, posts, crafts or casts.
- **Isolated** like the blessing tracker: its own two files (`Plan.lua`, `PlanData.lua`), its own frame and events, every handler behind `pcall`. A fault hides the panel and says so once. In `BonhommeHUD.lua` only three lines changed: the namespace at the top, one line in the slash command, one help line.
- **Prices:** `PlanData.lua` is generated by `plan/build_plan.py` from the pages kept in `plan/raw/` (AHledger PvP Horde US: the crafting table scanned 13 Dec 03:09 UTC, 23 herb pages read 13 Dec, and the economy task's rows for the level 50 to 60 herbs and Arcanite). The addon cannot read the web, so the numbers stay as of that date until the data is built again; `tests/run.sh` fails when `PlanData.lua` and `plan/raw/` differ.
- **Corrections taken from Grok's handoff and checked:** Transmute: Arcanite needs Alchemy 275 (AHledger lists 235), cooldown 47 h, from Pestlezugg in Tanaris; Free Action Potion 150 (AHledger 135). See `plan/plan.json`, key `grok_checks`, for each claim, its verdict and its source.
- Tests: `tests/test_bonhommehud_plan.py` (52 checks, mock game, Lua 5.1).


## 1.7.4 (12 Dec 2026), ElvUI's own 3D portrait instead of this addon's head

ElvUI's own 3D portrait with the full-bar overlay (ElvUI options, Unit Frames, Portrait) in place of BonhommeHUD's. ElvUI already does the overlay natively, so 1.7.4 sets it up and gets out of its way.

- **New: `/bhud portrait elvui`.** Sets ElvUI's unit-frame portrait on player, target and focus through ElvUI's live profile (`E.db.unitframe.units.<unit>.portrait`), never a file: `enable` on, `style` 3D, `overlay` on, `fullOverlay` on (ElvUI 16.04's name for Fullbar Overlay), `overlayAlpha` 0.35, `desaturation` 1 (a greyscale head only lightens and darkens the bar, it adds no colour), `camDistanceScale` from the portrait zoom (1.4 at 0.8) and `rotation` turning each head toward the middle of the screen (0 to 360, as ElvUI wants). Every key name was read from ElvUI v16.04's defaults (`UF_Portrait`); a key this ElvUI lacks is skipped and named, never created. Out of combat only; it asks ElvUI to update, and you type `/reload` so the models are built fresh and the setting is saved.
- `/bhud portrait elvui status` shows each value against what would be set. `/bhud portrait elvui off` only switches ElvUI's portrait off (enable false). `/bhud portrait elvui undo` puts every value back as it was before the first run (the first snapshot is kept, a second run does not overwrite it).
- **`/bhud bars` no longer touches any portrait key** (1.7.3 switched ElvUI's portrait overlay off in its apply). `/bhud bars undo` still puts back what a 1.7.3 apply changed; if `/bhud portrait elvui` is active on the profile, the old value goes into its undo record instead of switching the overlay off under it.
- **No double heads.** This addon's own portrait stays off by default, and on a frame where ElvUI's portrait is on it is held off (nothing is built or drawn there); `/bhud portrait on` says so, `/bhud portrait status` and `/bhud status` show it per frame. A frame where ElvUI's is off still gets this addon's.
- **One migration notice**, once, one line: from 1.7.3 or later "new: /bhud portrait elvui ..."; from 1.7.2 or earlier "the 3D portrait now starts OFF ...". Settings are not changed (`db.portrait.v` = 4).
- **Colors under the 0.35 overlay:** `/bhud bars apply` keeps health solid (not see-through) and colour-coded, class color for players, reaction for NPCs, power by type, outlined text; the overlay is greyscale and faint, so those colors stay the main thing. Tested together.
- Companions unchanged (N64HUD 0.4.4, BonhommeGuide 0.12.0, BonhommeSync 1.1.0, RXPGuides_Bonhomme 0.10); ElvUI, Overlord and RXPGuides go through `bhud-update` in the same round (`update_everything.sh`).

## 1.7.3 (12 Dec 2026), one build from the two different 1.7.2 builds

Two different builds were both called 1.7.2: the one installed on the Mac (square portrait beside the frame, off by default, `/bhud bars`) and the one merged to main in pull request 6 (a new look for the in-bar overlay: no box, see-through greyscale head across the whole bar, face camera, `color` and `offset`). 1.7.3 is built on main and takes both.

- **Off by default.** One migration (`db.portrait.v` = 3) covers settings saved by 1.7.0, 1.7.1, the installed 1.7.2 (flag `v`) and main's 1.7.2 (flag `look`), and turns the portrait off once. Main's `look` reset is folded into it.
- **Two styles when on.** `/bhud portrait style square` (default, unless the saved settings came from main's 1.7.2, which only knew the bar): a square beside each frame, ink #08091a, 1-pixel mint edge, opaque, in colour. `/bhud portrait style bar`: main's see-through greyscale head across the whole health bar. Each style keeps its own alpha (1 and 0.5).
- Main's face camera (ElvUI's recipe), `color`, `offset`, the secret-alpha guard and the two alpha routes are kept and used by both styles. `size` and `swap` work in the square style.
- `/bhud bars` from the installed 1.7.2 is kept.
- Claude's three 1.7.1 fixes are kept.

## 1.7.2 (12 Dec 2026), a new look for the 3D portrait overlay

Nothing here runs until you install it. This follows the first screenshot of the overlay in the game (12 Dec, 19:45, version 1.7.1). Only the look changed. Where the models are, when they show and which way they turn are as before. The mock-game test covers every call (`tests/test_bonhommehud_portrait.py`, 132 checks under Lua 5.1). The new look has not been seen in game yet.

### What the screenshot showed
- A dark box with a black edge over the outer half of the health bar. On a flat pink bar it read as a muddy purple slab, and its edge cut the model and the name in two.
- A fully opaque model on the player frame, although 1.7.0 asks for 0.35. Either the saved alpha was 1, or the Forever client does not honour the one call 1.7.0 used. A picture cannot tell which.
- The camera on the chest. On the target frame the head was not in the picture at all.

### Changed
- No box and no edge. Only the model is drawn.
- The model spans the whole health bar, the way ElvUI's own overlay portrait does, so no box edge cuts it.
- The camera uses ElvUI's own recipe: aim at the face, then stand back to head and shoulders. `/bhud portrait zoom` still runs from 0 to 1 and now means how close the camera stands (1 = the face fills the bar, 0 = from further back, 0.8 at first).
- The model is greyscale, so it takes the bar's own colour instead of adding colours of its own to a colour-coded bar. `/bhud portrait color on` gives its colours back.
- It is see-through at 0.5, set by two routes (the model's alpha and the frame's alpha) and set again when a model finishes loading. If your client counts both routes, the model is fainter than the number says, and `/bhud portrait alpha 0.8` makes up for it.
- The class icon shown for a unit out of sight is a square in the middle of the bar, greyscale and as see-through as the model. Before, it was stretched over the box.
- A frame alpha that the client marks as secret is taken as 1 instead of being used in arithmetic.

### New
- `/bhud portrait color on|off`: the model's own colours, or greyscale (off at first).
- `/bhud portrait offset X Y`: shifts the model sideways and up, each from -1 to 1 (0 0 at first).

### Once, at the first login after the update
- A saved alpha and zoom were tuned for the old box, and zoom has a new meaning, so both go back to the defaults (0.5 and 0.8). If you had changed either, one chat line says so. On, off, facing, turn, flip, idle and target-of-target are kept.

### Not changed
- Where ElvUI draws its own 3D portrait on a frame, the addon still only turns that one. That portrait keeps ElvUI's own look.
- Everything outside the portrait overlay.

## 1.7.1 (12 Dec 2026), three fixes to the 3D portrait overlay

Nothing here runs until you install it. Only the portrait overlay changed, and only where 1.7.0 went wrong. The mock-game test in the repo (`tests/test_bonhommehud_portrait.py`, 99 checks under Lua 5.1) found all three. None of it has been seen in game yet.

### Fixed
- On a frame where ElvUI already draws its own 3D portrait, 1.7.0 turned the head once and then stopped with an error on every later pass. It said so once per session in chat ("portrait overlay hit an error and will keep trying quietly") and the turn no longer followed a moved frame, `/bhud portrait flip`, `turn` or `facing`. It now keeps following.
- `/bhud portrait off` (and a layout where the overlay is off) left ElvUI's own portrait turned until the next reload, and the status line still said "turned". The addon now lets go of it at once and ElvUI's own Rotation setting applies again.
- After `/bhud mac`, `/bhud desk` or `/bhud tv` the overlay was meant to refresh itself, but that call never ran: the name was declared further down the file than the code that used it. In practice ElvUI's own redraw covered for it. Now the call runs.

### Not changed
- Everything else in 1.7.0, including the look of the overlay, its defaults and every command.

## 1.7.0 (12 Dec 2026), 3D portrait overlay that faces the screen centre

Nothing here runs until you install it. After install, the portrait is on by default on the Mac layouts (Bonhomme-Mac, Bonhomme-Mac-PvP, desk) and off on the TV layouts. `/bhud portrait off` turns it off at once.

### New
- 3D portraits on the player, target and focus frames (target-of-target is off until you ask: `/bhud portrait tot on`). Each model looks toward the middle of the screen, judged from where its frame actually sits. The player on the left looks right, the target on the right looks left, a frame near the middle looks almost straight ahead. It is worked out again when you move a frame, switch layout (/bhud mac|desk|tv) or change the UI scale.
- The model is a quiet backdrop inside the frame, drawn at 0.35 alpha, clipped to the frame, with a 1-pixel dark border. It sits below the health text and name, so numbers stay readable. Camera zoom 0.8 keeps the head and face in view.
- Fallbacks: no unit, an unloaded unit or a model that won't load shows a question-mark model or the 2D class icon, and never an error.
- Updates are throttled (one pass every 0.08 s) on UNIT_MODEL_CHANGED, UNIT_PORTRAIT_UPDATE, PLAYER_TARGET_CHANGED, PLAYER_FOCUS_CHANGED and layout changes. There is no per-frame code unless you turn on the optional idle sway.
- In combat the addon only re-points existing models at units and changes facing and alpha. Creating, anchoring and resizing wait until combat ends.
- If your ElvUI profile already draws a 3D portrait on a frame (/ec > UnitFrames > Individual Units > Player, Target, Focus or TargetTarget > Portrait, style 3D), the addon reuses that model and only turns it. It writes nothing into ElvUI settings or SavedVariables, so there is nothing to undo there.
- Commands: `/bhud portrait` (status), `on`, `off`, `alpha 0-1`, `zoom`, `facing auto|in|out`, and the extras `turn`, `flip` (if a model turns the wrong way on your client), `tot on|off`, `idle on|off`. They are listed in `/bhud help`.

### Taken from Claude Duet's polish branch (P-B1 to P-B4), ported by hand because that copy is 1.2.0-based
- `/bhud revert` asks you to type it twice within 15 seconds before it undoes everything.
- A screen switch typed in combat (/bhud mac|desk|tv) is queued and applied when combat ends, instead of being refused.
- `/bhud friendly` toggles friendly-player nameplates and remembers the choice.
- Chat messages from the addon use a mint prefix (#45E0A8).

### Not changed
- The palette, layouts, plate filtering and low-health edge from 1.6.0 are as they were.

## 1.6.0 (12 Dec 2026), polish and PvP colors

Nothing here runs until you install it and type a command. The only new thing that is on by default is the low-health screen edge (`/bhud lowhp` turns it off).

### New
- `/bhud help`: every command on 8 lines, grouped as Screens, Settings, Look, Paladin and Speed.
- `/bhud colors` shows the PvP palette with color swatches, next to what your ElvUI profile has now. It changes nothing.
- `/bhud colors apply` writes the palette into the ElvUI profile you're on, while the game runs, and records every old value. `/bhud colors undo` puts them all back. It won't run in combat or on Bonhomme-Merged.
- `/bhud lowhp`: a red frame around the screen edge when your health is at or under the line, and it pulses under half the line. The line is 35% on the Priest and 40% on the Paladin and Shaman. `/bhud lowhp 30` changes it for this class, `/bhud lowhp test` shows it for 4 seconds, and `/bhud lowhp off` turns it off. It's needed because ElvUI's own low-health coloring is switched off on the Forever client.
- `/bhud plates` shows (and `/bhud plates apply` and `/bhud plates undo` change) which auras appear on PvP nameplates. Only the important ones stay. On enemy players: crowd control as one large icon, immunities and big defensives, buffs you can Dispel or Purge, and your own DoTs. On friendly players: crowd control, and only the debuffs you can dispel. Everything else is hidden.
- `/bhud pvp` switches to the profile Bonhomme-Mac-PvP if you've made it. That profile now counts as a HUD profile, so your CVars and macros stay on there.
- `/bhud trim force` trims a TV profile on purpose. Plain `/bhud trim` now refuses a TV profile.

### Fixed
- A typo after /bhud used to print the whole status block, so it looked as if the command had worked. Now it says "unknown command" and shows the help.
- /bhud status showed the HUD2 scale (0.72) as the Mac scale, even though the Mac runs Bonhomme-Mac at 0.6.
- /bhud trim had shrunk enemy player nameplates to 8, the same height as friendly plates, so size no longer told friend from foe. Enemy players now stay at 16, enemy NPCs stay at 8, and `/bhud colors apply` sets friendly players to 7.
- /bhud trim wrote ElvUI's "color health by value" setting as a second health cue, but ElvUI never draws it on Forever. That line is gone, and the screen edge does the job instead.
- The automatic one-time trim at login ran on whatever profile was active. Now it runs only on Bonhomme-Mac or Bonhomme-Mac-PvP. A login during combat now retries later instead of never.
- /bhud trim undo would write Mac values into whichever profile was active. Now it refuses unless you're on the profile the trim was made on.
- /bhud revert now also undoes /bhud quiet, so "undo everything" is true.
- Blessing tracker:
  - It couldn't be dragged, because the frame never accepted mouse input. Now it takes the mouse only while unlocked.
  - Timers went stale, and the under-60-seconds warning never appeared. It now redraws every 5 seconds and shows seconds under a minute.
  - A missing blessing shows as "!MGT" in bright red instead of dark red, and another paladin's blessing is in lower case, so the tracker no longer depends on color alone.
  - In a raid it shows at most 10 rows, with people who have no blessing listed first, then "+N more".
  - The panel now has a 1-pixel border.
- If C_CVar is ever missing, the addon falls back to the global CVar functions instead of erroring at load.
- The "nothing applied" message used to name only two of the six HUD profiles.

### Left alone on purpose
- The CVar list, the macros and how they're kept, character keys and migration, how screens and scales switch, the UI scale numbers, the FPS report and quiet/loud.
- How the health fader works (full health is the dim state).
- Combat text, chat, Overlord and BonhommeGuide.
