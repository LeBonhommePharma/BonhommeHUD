-- BonhommeHUD 1.41.0 (25 Dec 2026): on yourself a swing is a white number and an ability of a weapon a yellow one, each in its school's colour, and every
-- number has an outline twice as thick (Text.lua, fonts/).
-- 1.40.0: nine repairs of its look (cooldown rows, the quest guide's buttons, the experience bar). 1.39.0: your health, mana, cast and swing bars under your character on any screen, with or without ElvUI
-- (Around.lua, /bhud around on); on by itself for somebody new, never for who had this addon before.
-- 1.37.2: a level the game holds back is red on ElvUI's target frame and tooltip too (Levels.lua); the icon for a missing
-- buff shows on a fresh ElvUI (Missing.lua); nameplates show as far away as the game's own setting (Util.Own).
-- 1.37.1: on a computer without the HUD's own ElvUI profiles the 4K layout leaves ElvUI alone (S8.Ours).
-- 1.37.0: Prices.lua (/bhud prices), what an item usually asks at the auction house beside what it asks now: on its
-- tooltip, and for all you browsed in a list beside the window. It hears what you look at; it searches, posts and bids nothing.
-- BonhommeHUD 1.36.1 (23 Dec 2026): a player's level on the nameplate, large at the left end of the bar and in the game's own difficulty
-- colours (Levels.lua, /bhud levels). Class colours stay as they are.
-- BonhommeHUD 1.35.0 (23 Dec 2026): your own bar whole again (Soft.lua, Whole), nameplates, experience bar and cooldown rows softened all the
-- way, tooltips, bags and the character sheet too (Windows.lua); on the ViewFinity S8 the two side action bars stand level with the middle one
-- (S8.SideHeight), and /bhud s8 level off puts them back where they were.
-- BonhommeHUD 1.34.0 (23 Dec 2026): the whole screen in one shape (Soft.lua, /bhud corners): action buttons, cooldown icons, bars, unit
-- frames and nameplates, ElvUI's too, have softened corners and one edge.
-- /bhud speed takes a number you type upward as well.
-- BonhommeHUD 1.33.1 (23 Dec 2026): a number of the combat text gets its school also when the game sends the two a frame or more apart
-- (Text.lua, Join), and /bhud text says what the game sent; every number has one smooth outline (fonts/); the letters on the cast bar and
-- swing bars are as high as those on your own bar (Near.lua); buff and debuff icons have softened corners (Round.lua, /bhud corners).
-- BonhommeHUD 1.33.0 (23 Dec 2026): the combat text (Text.lua) by school: a hit in its school's colour, a heal a mint number with its
-- school around it; a hit flies toward whoever most likely dealt it.
-- BonhommeHUD 1.32.0 (23 Dec 2026): Text.lua (/bhud text), combat text on yourself; Effects.lua (/bhud effects), what is on you beside your
-- own bar; Near.lua (/bhud near), your cast bar and swing bars under it; Missing.lua (/bhud missing), a faded icon for the buff a friend is
-- missing; the time on the small icons no longer covers them.
-- BonhommeHUD 1.31.0 (23 Dec 2026): Party.lua (/bhud party), a debuff you can take off covers the portrait on party frames, the buffs you
-- cast stand beside the frame, in dungeons, raids and battlegrounds too; on raid frames the debuff alone.
-- BonhommeHUD 1.30.0 (23 Dec 2026): Under.lua (/bhud under), your own health and mana bar follows your zoom and stays under your feet;
-- the game's own plates, which are all a dungeon shows of your group, show the buffs you cast.
-- BonhommeHUD 1.29.0 (23 Dec 2026): friendly nameplates on everywhere, with what you can cast and dispel; your own debuffs first on
-- enemies; your own bar under your character and the camera at its furthest on the ViewFinity S8.
-- BonhommeHUD 1.28.0 (22 Dec 2026): Plates.lua (/bhud plates), the buffs and debuffs on friendly and enemy players' nameplates;
-- /bhud friendly city, friendly nameplates off where you rest and on everywhere else.
-- BonhommeHUD 1.27.0 (22 Dec 2026): Keys.lua (/bhud keys), the console keys: the best item of each kind, class buffs, emotes.
-- BonhommeHUD 1.26.0 (22 Dec 2026), after LP's first login on the 4K screen: the login itself puts the 4K layout on, whatever
-- profile the character was on, and off again on another screen (S8.Login); the places follow the real size of the action bars
-- (S8.Places); the speed setting for 4K, /bhud speed, and a short /bhud fps; the game's own swing bars off, ours in their look
-- (Swing.lua); each character's own class colour on the cast bar at login; the gold plan larger and on the prices of 22 Dec.
-- BonhommeHUD 1.25.0 (21 Dec 2026): the screen commands made safe for a key hit by accident: /bhud s8 and /bhud auto change
-- nothing when there is nothing to do or the moment is wrong, every press ends in one line with the way back, /bhud back
-- returns to the profile before, and the first copy of Bonhomme-S8 is never written over (see S8 below).
-- 1.24.0 (21 Dec 2026): the ViewFinity S8 layout again, with the real sizes of LP's bars and frames. Nothing sits on anything else, a copy of the profile is kept before the layout is written (/bhud s8 undo), what
-- you move by hand stays, and the Mac gets every frame back as it was. CHANGELOG.md has each fault and its check.
-- BonhommeHUD 1.22.0, 1.23.0 and 1.23.1 (21 Dec 2026): the first 4K layouts for Bonhomme-S8, and ElvUI's Multi-Monitor and
-- Ultrawide switches turned off there, because on a screen 3840 wide they squeeze the interface into an 816 px strip.
-- BonhommeHUD 1.21.0 (19 Dec 2026): Samsung ViewFinity S8 (LS32H80xU, 32" 3840x2160 @ 60Hz HDMI) screen profile.
-- Adds /bhud s8 (/bhud viewfinity) for Bonhomme-S8 at UI scale 0.5333 (exact 1.5 px/unit on 2160p -> 2560x1440 UI
-- canvas), auto-cloning from Bonhomme-Mac on first use, plus 60Hz HDMI & FoV CVars (maxFPS 60, gxVSync 1,
-- gxTripleBuffer 1, cameraDistanceMaxZoomFactor 4) restored when switching back to the Mac or on /bhud revert.
-- Adds /bhud auto to pick the matching screen profile from GetPhysicalScreenSize(), updates ScreenHint(), and keeps
-- automatic /bhud sync on Bonhomme-S8 while on a 4K display (still applying class colours and mint #45E0A8).
-- BonhommeHUD 1.20.0 (19 Dec 2026): the client settings and the class macros no longer wait for an ElvUI HUD profile. They
-- apply on any ElvUI profile and with ElvUI not loaded, so dropping ElvUI leaves them working (see Active()). On a HUD
-- profile nothing changes. /bhud revert still turns them off and puts every setting back.
-- BonhommeHUD 1.16.0 (16 Dec 2026), the last pass: every file read line by line, each fault below reproduced in the mock game
-- before it was fixed (CHANGELOG.md has the list). In this file: /bhud revert puts the UI scale back even when the old
-- ElvUI profile is gone; a number typed as "nan" is refused instead of saved; /bhud fps no longer stops on a client
-- without the old addon CPU and memory calls; with the portrait off (the default) a target change costs nothing; the
-- low-health edge hears your own health only; "/bhud help swing" lists the lines that name a word, a mistyped command
-- is answered with the nearest one, and "/bhud check" (Check.lua) says what loaded, what this client has and lacks, and
-- what failed this session.
-- BonhommeHUD 1.15.0 (15 Dec 2026): /bhud sync, one ElvUI profile and one colour scheme for Entropic, Enthalpic and
-- Energetic (Uniform.lua): every character on the same canonical profile (old ones kept, /bhud sync undo goes back), class
-- colours on health, names, player plates, your cast bar and the swing bars, mint #45E0A8 on what has no class, run by
-- itself once per character per version. Changed here: the version, chat names in class colour (chatClassColorOverride),
-- moDispel drops Shadowform for the shift (disease) half, the low-health edge in firetruck #F5232B, the helpers handed to
-- Uniform.lua (NS.Core), the /bhud sync branch, help and status lines.
-- BonhommeHUD 1.14.0 (14 Dec 2026): the highlight is your class colour (the chat prefix, a held panel's outline, ...).
-- BonhommeHUD 1.13.0 (14 Dec 2026): the gold plan follows each character's professions: ore, smelting and Engineering lines (Plan.lua).
-- BonhommeHUD 1.18.0 (16 Dec 2026; written 14 Dec as a draft): Haptics.lua (/bhud haptics), a signal square a Mac helper reads to buzz a haptic
-- mouse; off by default, sends no input. Changed here: the version, the help line and the command.
-- BonhommeHUD 1.12.1 (14 Dec 2026): RestedXP dropped altogether; Polestar is the one levelling guide this addon knows.
-- 1.12.0 (14 Dec 2026): Polestar, the free and open source levelling guide, is met in Polestar.lua
-- (/bhud polestar): its guide and step go into the silent record and it can wear the HUD's look.
-- 1.11.0 (14 Dec 2026): Bless.lua, the paladin's blessings on one press (the Bless macro, one macro per
-- blessing, a panel and a /bhud bless that say in plain words what a press does). The 1.3.0 blessing tracker that stood in
-- this file is gone: Bless.lua replaces it. Changed here: the version, the tracker block removed and the helpers handed to
-- Bless.lua in its place (NS.Core), the /bhud bless branch of the slash command, one help line, and SoftTargetEnemy 2 -> 3
-- so the game's own "Enable Action Targeting" option reads as on. See Bless.lua and CHANGELOG.md.
-- BonhommeHUD 1.10.2 (14 Dec 2026): no panel draws a background any more (see NO SOLID PANELS; /bhud panels 0 to 100
-- gives the plates back by degree).
-- BonhommeHUD 1.10.1 (14 Dec 2026): Plan.lua (one gold plan per character, the panel off the quest list, the Alchemy
-- window read on the live client) and State.lua (a quest reward's gold is booked under quests whichever comes first).
-- Changed here: the version.
-- BonhommeHUD 1.10.0 (14 Dec 2026): State.lua, the silent record of each character (level, quests, reputation, skills,
-- professions, bags, bank, auctions, gold), kept in its own saved table BonhommeHUDState for a Claude session to read
-- through tools/bhud_state.py. Changed here: the version, one line in the slash command, one help line and one status line.
-- BonhommeHUD 1.9.6 (13 Dec 2026): Swing.lua (the bars take his ElvUI cast bar's texture, font, border and pixel size;
-- /bhud swing height, title and time). Changed here: the version and the help lines.
-- BonhommeHUD 1.9.5 (13 Dec 2026): Swing.lua only (after a /reload mid-fight with every speed hidden, the swing bars
-- time the second swing from the first). Changed here: the version.
-- BonhommeHUD 1.9.4 (13 Dec 2026): Swing.lua only (one error no longer hides every bar; zoning and dying clear the
-- attack state; the spec read from C_SpecializationInfo first). Changed here: the version.
-- BonhommeHUD 1.9.3 (13 Dec 2026): the main hand, off hand and wand bars are back, timed by the game's own swing event
-- (PLAYER_SWING), on by class and spec, per class switches. Changed here: the version, the help lines and one slash
-- comment. See Swing.lua and CHANGELOG.md.
-- BonhommeHUD 1.9.2 (13 Dec 2026): no more "blocked from an action only available to the Blizzard UI" popup on load.
-- Swing.lua (1.9.0) registered the combat log, which this client forbids to addons; the melee swing bar that needed it
-- is removed (ElvUI draws it) and the wand bar stays. Changed here: the version, the help lines and one slash comment.
-- BonhommeHUD 1.9.1 (13 Dec 2026): the melee swing bar and the wand bar get a switch each (/bhud swing on|off is the
-- melee bar, off by default since ElvUI draws it; /bhud wand on|off is the wand bar, on). Changed here: the version, one
-- slash line and two help lines. See Swing.lua and CHANGELOG.md.
-- BonhommeHUD 1.9.0 (13 Dec 2026): a swing timer and a wand timer under ElvUI's player cast bar, and your own cast bar in
-- your character's colour (/bhud swing, /bhud cast), in their own file Swing.lua. In this file: the version, the ElvUI
-- helpers handed to Swing.lua (NS.Elv), two slash commands and two help lines. See CHANGELOG.md.
-- BonhommeHUD 1.8.1 (13 Dec 2026): four fixes to the 1.7.4 portrait code and lint cleanups. The ElvUI portrait's turn
-- follows a frame moved after /bhud portrait elvui; /bhud portrait status says "full colour" for the square; a
-- color = false that main's 1.7.2 saved as a default no longer keeps the square grey (one migration, v 5); undo after a
-- /bhud portrait elvui that changed nothing says so instead of "never run". See CHANGELOG.md.
-- BonhommeHUD 1.8.0 (13 Dec 2026): adds /bhud plan, the gold plan for Entropic from 15 to 60, in its own two files
-- (Plan.lua, PlanData.lua). In this file only three things changed: NS above, one line in the slash command, one help
-- line. Nothing else in 1.7.4 changed. See CHANGELOG.md.
-- BonhommeHUD 1.7.3 (12 Dec 2026): combines the two different "1.7.2" builds. From the installed 1.7.2 (square beside
-- the frame, off by default, /bhud bars) and from main's 1.7.2 (PR 6: see-through greyscale head across the bar,
-- ElvUI's face camera, color and offset). Off by default; when on, the square is the default style and
-- "/bhud portrait style bar" picks the in-bar look. One migration. See CHANGELOG.md.
-- BonhommeHUD 1.7.2 (12 Dec 2026): a new look for the 3D portrait overlay, after the first screenshot from the
-- game (a dark half-width box, an opaque model, the camera on the chest). Behaviour and commands kept; two
-- commands added (/bhud portrait color, /bhud portrait offset). See CHANGELOG.md.
-- BonhommeHUD 1.7.1 (12 Dec 2026): three fixes to the 1.7.0 portrait overlay, found by the mock-game test in the
-- repo (tests/test_bonhommehud_portrait.py). Nothing else changed. See CHANGELOG.md.
-- BonhommeHUD 1.7.0 (12 Dec 2026): 3D portrait overlay (/bhud portrait) plus four changes taken from Claude's
-- polish branch (P-B1..P-B4: combat-queued screen switch, confirmed revert, mint chat prefix, /bhud friendly).
-- BonhommeHUD 1.6.0 (12 Dec 2026, polish + PvP colors). What changed since 1.5.0 is listed in CHANGELOG.md;
-- in short: /bhud help and an "unknown command" answer instead of a silent status dump, /bhud colors (preview,
-- apply, undo) for one colorblind-safe PvP palette, /bhud lowhp (a red screen edge at 35% / 40% health, because
-- ElvUI's own thresholds are off on Forever), /bhud pvp, enemy player plates kept thicker than friendly ones,
-- a draggable and readable blessing tracker, and the fixes the audit found (see CHANGELOG.md).
-- (history) BonhommeHUD 1.4.0: companion for the ElvUI profiles "Bonhomme-HUD" and "Bonhomme-HUD2" on WoW Forever (interface 16001).
-- Out of combat only, and only while one of those two ElvUI profiles is the active one, it:
-- (1.20.0: points 1 to 3 no longer wait for a HUD profile: they apply on any ElvUI profile and without ElvUI; see Active())
--   1. sets the client CVars listed below and remembers the previous value of each,
--   2. keeps every nameplate on, friendly players included, everywhere (decided 20 Nov); a nameplate key you toggle
--      by hand is put back at the next zone or rest change,
--   3. creates this character's macros and keeps the ones it created up to date; a macro of the same name that it
--      did not create, general or per character, is never changed,
--   4. on "/bhud revert" restores every CVar AND the ElvUI UI scale, points every character that
--      uses either HUD profile back to "Bonhomme-Merged", and reloads the interface.
--      (1.2.1) the scale used to be the one thing Switch() changed and Revert() did not put
--      back, so "undoes everything" was untrue; and the bitfield restore now reads the bit back
--      instead of trusting that SetCVarBitfield did not error, the same rule TrySet applies to
--      a plain CVar. A refused bit now stays queued for the next revert instead of vanishing.
--   5. "/bhud 2" switches this character to "Bonhomme-HUD2" and "/bhud 1" back to "Bonhomme-HUD"; "/bhud tv" and
--      "/bhud desk" to the television profiles "Bonhomme-TV-Couch" and "Bonhomme-TV-Desk" (both made from HUD2).
--      HUD2 and the television profiles turn the game's own Cooldown Manager on; the first HUD keeps it off.
--   6. (1.2.0) one command per screen: "/bhud mac" (laptop screen, Bonhomme-HUD2), "/bhud desk" (the TV at the desk,
--      Bonhomme-TV-Desk), "/bhud tv" (the TV from the couch, Bonhomme-TV-Couch). ElvUI's UI scale is one value for
--      all profiles (ElvDB.global.general.UIScale), so each switch also puts back the scale last used on that screen,
--      remembered when you leave it and at logout, and reloads the interface when the scale changes. First values:
--      0.64 on the Mac screen, 0.68 on the TV (the scale LP set on the TV on 23 Nov).
--   8. (1.4.0) "/bhud trim" shrinks the things the Bonhomme-Mac profile inherited from the TELEVISION layout
--      it was cloned from -- enemy nameplate footprint and bars, aura icon sizes, player and target cast bars --
--      and turns on ElvUI's own health-driven fader on the player and target frames, so full health is the dim
--      state and any damage snaps the frame to full opacity. Shrink-only, every previous value recorded,
--      "/bhud trim undo" puts it all back. Runs itself once per character at login, then never again, so a
--      later tweak in ElvUI's GUI is yours and survives.
--   7. (1.3.0) "/bhud bless" shows the blessing tracker: who in your group carries which blessing, which of them
--      came from another paladin, and who has none at all. Paladins only, inert on every other class.
--      "/bhud bless unlock" to drag it, "/bhud bless lock" to pin it. On by default on a paladin.
--      (1.11.0) Replaced by Bless.lua: the blessings are now cast from macros this addon makes, and the panel and
--      /bhud bless say in plain words what a press does.
-- (1.3.0) CORRECTION to the line that stood here through 1.2.2, which read "it never reads health, auras,
-- casts or cooldowns". The auras half is no longer true: the blessing tracker reads buff names on party and
-- raid units. Health, casts and cooldowns are still never read, and a group member's buff names are not
-- secret values, so the client's restrictions are still not in play -- but the blanket claim was wrong and
-- the next reader would have trusted it.
-- (1.9.0) CORRECTION again: casts are now read too. Swing.lua reads your OWN melee swings and parries from the combat
-- log and your OWN Shoot and Auto Shot casts, to time the swing and wand bars. Nobody else's casts, and still no health
-- or cooldowns outside the low-health edge (1.6.0) and the gold plan's Transmute clock (1.8.0).
-- Characters are filed by first name and surname (see CharacterKey). The realm name is not stored: 1.1.0 and earlier
-- stored "<first name> @ <realm>", which LP's three characters shared (see Migrate).

local ADDON_NAME, NS = ...   -- 1.8.0: NS carries the gold plan (Plan.lua, PlanData.lua)
local NEW_PROFILE, OLD_PROFILE = "Bonhomme-HUD", "Bonhomme-Merged"
local HUD2_PROFILE = "Bonhomme-HUD2"
-- the television profiles of 23 Nov. CORRECTION (29 Nov, measured): "Desk an exact copy of HUD2"
-- is no longer true. Desk now runs larger everywhere -- action button 44 vs 36, player frame
-- 292x84 vs 220x44, unitframe font 18 vs 14, chat font 24 vs 12, datatext 18 vs 11. Couch is HUD2
-- plus the larger nameplates. So Desk is the big layout and HUD2/Couch are the compact one.
local TV_COUCH, TV_DESK = "Bonhomme-TV-Couch", "Bonhomme-TV-Desk"
-- 1.2.2: the Mac panel gets its own profile, cloned from Desk so it can be tuned without moving
-- the TV. Until that profile exists /bhud mac falls back to HUD2 exactly as before, so this
-- change cannot break anything that already works.
local MAC_PROFILE = "Bonhomme-Mac"
-- 1.6.0: the PvP copy of the Mac profile that the color proposal is applied on. Recognised as a HUD
-- profile, so switching to it keeps the CVars and macros instead of silently turning the addon off.
local MAC_PVP_PROFILE = "Bonhomme-Mac-PvP"
-- 1.21.0: Samsung ViewFinity S8 (LS32H80xU, 32" 3840x2160 @ 60Hz HDMI). Cloned from Bonhomme-Mac on first /bhud s8.
local S8_PROFILE = "Bonhomme-S8"
local VERSION = "1.41.0"

-- 1.6.0: falls back to the global functions instead of erroring at load if C_CVar is ever missing
local CV = type(C_CVar) == "table" and C_CVar or {}
local GetCVar, SetCVar = CV.GetCVar or _G.GetCVar, CV.SetCVar or _G.SetCVar
local GetBit, SetBit = CV.GetCVarBitfield, CV.SetCVarBitfield

-- 1.7.4 (12 Dec 2026): the 3D head comes from ElvUI's OWN portrait. /bhud portrait elvui sets ElvUI's unit-frame portrait
-- (3D, overlay over the whole health bar, alpha 0.35, camera on the face) on player, target and focus through ElvUI's live
-- profile, with every old value kept for /bhud portrait elvui undo. /bhud bars no longer touches any portrait key. This
-- addon's own portrait stays off by default and holds itself off on a frame where ElvUI's portrait is on.
-- { name, value, scope }: scope "A" = account or machine wide, "C" = per character
-- (flags read from the 1.60.1.70938 CVar dump)
local CVARS = {
	{ "nameplateShowEnemies", "1", "A" },
	{ "nameplateShowFriendlyNpcs", "1", "A" },
	{ "nameplateShowEnemyTotems", "1", "A" },
	{ "nameplateShowClassColor", "1", "A" },
	{ "nameplateShowFriendlyClassColor", "1", "A" },
	{ "nameplateShowOnlyNameForFriendlyPlayerUnits", "0", "A" },
	{ "nameplateUseClassColorForFriendlyPlayerUnitNames", "1", "A" },
	{ "nameplateShowOffscreen", "0", "A" },
	{ "nameplateTargetRadialPosition", "1", "A" },
	{ "nameplateTopInset", "0.08", "A" },
	{ "nameplateBottomInset", "0.22", "A" },
	-- 1.37.2: how far away nameplates show. false is the game's own value, asked from the game (Util.Own). From 1.2.2 to 1.37.1
	-- this said 41, the furthest there is in another version of the game: Forever starts further out than that, so 41 took some
	-- of it away. The old number stands here only so that it is known for ours where it is still found.
	{ "nameplateMaxDistance", false, "C", "41" },
	{ "nameplateSelectedScale", "1.15", "C" },
	-- 1.2.2 INPUT. A press in the middle of a strafe that does nothing is almost always
	-- the action firing on key RELEASE: while you are steering, the release lands in a different
	-- game state than the press did. Firing on press removes the window entirely. Click-to-move
	-- actively fights WASD steering, so it goes off.
	{ "ActionButtonUseKeyDown", "1", "A" },
	{ "autointeract", "0", "A" },
	-- 1.2.2 TARGETING tied to where the camera is looking. Arc 1 is the front yaw arc, i.e.
	-- what you are facing, which is what is wanted here; 2 would be the whole tab-target area
	-- and is not view-dependent. Friend soft-targeting is forced OFF: left on it grabs passing
	-- allies and is the single most reported annoyance with this feature.
	-- 1.11.0: 3, not 2. The game's own option "Enable Action Targeting" reads as ON only when this CVar is
	-- Enum.SoftTargetEnableFlags.Any (3: gamepad and keyboard); 2 is keyboard and mouse only, which that checkbox shows
	-- as off and which left the controller without it (Blizzard_SettingsDefinitions_Frame/Combat.lua in the client's
	-- interface code). It is meant to be on, in the game's own option too.
	-- Through 1.10.0 this table put 2 back at every zone change, so ticking the option by hand did not last.
	{ "SoftTargetEnemy", "3", "A" },
	{ "SoftTargetEnemyArc", "1", "A" },
	{ "SoftTargetEnemyRange", "45", "A" },
	{ "SoftTargetForce", "1", "A" },
	{ "SoftTargetIconEnemy", "1", "A" },
	{ "SoftTargetFriend", "0", "A" },
	{ "enableMouseoverCast", "1", "C" },
	{ "autoSelfCast", "1", "C" },
	-- 1.19.0: both ON. Through 1.18.0 this list held them at 0 on the first HUD and the Mac profile, and the list is
	-- written again at every login and every change of zone, so the game's Damage Meter and Cooldown Manager (its
	-- tracked bars with it) went off again each time LP ticked them in the game's options.
	-- They are meant to show at all times.
	{ "damageMeterEnabled", "1", "C" },
	{ "cooldownViewerEnabled", "1", "C" },
	-- 19 Nov: numbers over other units, at their nameplate (damage on enemies, healing on friends)
	{ "floatingCombatTextCombatDamage_v2", "1", "A" },
	{ "floatingCombatTextCombatHealing_v2", "1", "A" },
	-- 20 Nov: friendly player nameplates stay on everywhere
	{ "nameplateShowFriendlyPlayers", "1", "A" },
	-- 30 Nov: the self-highlight has TWO halves and they render through different paths.
	-- The circle is a ground decal and always draws; the HIGHLIGHT is a character outline
	-- drawn by the outline engine. Both outline CVars were sitting at 0, so "circle +
	-- highlight" silently delivered only the circle. 2 = High. This costs GPU, not main
	-- thread, and on a 14-core M3 Pro driving a CPU-bound 2004 renderer that is free.
	-- raidGraphicsOutlineMode is the one that covers BATTLEGROUNDS, which is where
	-- picking yourself out of a pile actually matters.
	{ "graphicsOutlineMode", "2", "A" },
	{ "raidGraphicsOutlineMode", "2", "A" },
	-- 1.15.0: names in chat in their class colour (0 = always class colour). A client without the CVar notes it as missing.
	{ "chatClassColorOverride", "0", "A" },
}

-- the index of one bit of a bitfield CVar: the client's own Enum value when it has it, else the number from the 70938 dump
local function Bit(enum, key, fallback)
	local t = type(Enum) == "table" and Enum[enum]
	local v = type(t) == "table" and t[key]
	return type(v) == "number" and v or fallback
end

-- bitfield CVars: index -> wanted state
local BITS = {
	{ "nameplateSimplifiedTypes", {
		[Bit("NamePlateSimplifiedType", "Minion", 1)] = false, [Bit("NamePlateSimplifiedType", "MinusMob", 2)] = false,
		[Bit("NamePlateSimplifiedType", "FriendlyPlayer", 3)] = false, [Bit("NamePlateSimplifiedType", "FriendlyNpc", 4)] = false } },
	{ "nameplateStackingTypes", { [Bit("NamePlateStackType", "Enemy", 1)] = true, [Bit("NamePlateStackType", "Friendly", 2)] = true } },
	-- Blizzard-drawn plates only. 1.30.0: in a dungeon the game draws your group's plates itself and lets no addon near them, so
	-- this is what they show there: the buffs you cast on them, their debuffs and what holds them
	{ "nameplateFriendlyPlayerAuraDisplay", {
		[Bit("NamePlateFriendlyPlayerAuraDisplay", "Buffs", 1)] = true, [Bit("NamePlateFriendlyPlayerAuraDisplay", "Debuffs", 2)] = true,
		[Bit("NamePlateFriendlyPlayerAuraDisplay", "LossOfControl", 3)] = true } },
}

local function Known(spell)
	local get = type(C_Spell) == "table" and C_Spell.GetSpellInfo
	if type(get) ~= "function" then return false end
	local ok, info = pcall(get, spell)
	return ok and info ~= nil
end

local HELP = "[@mouseover,help,nodead][help,nodead][@player] "
local HARM = "[@mouseover,harm,nodead][harm,nodead] "
local SHIFT_HELP = "[mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] "

-- name -> function returning the macro body (255 characters at most; the test measures every one)
local MACROS = {
	PRIEST = {
		{ "moDispel", function()
			local disease = Known("Abolish Disease") and "Abolish Disease" or "Cure Disease"
			-- 1.15.0: Cure and Abolish Disease are Holy, refused in Shadowform; the shift press drops the form first.
			-- Dispel Magic, Power Word: Shield, Psychic Scream and Silence are castable in Shadowform and keep it.
			local drop = Known("Shadowform") and "/cancelaura [mod:shift] Shadowform\n" or ""
			return "#showtooltip\n/stopcasting\n" .. drop .. "/cast " .. SHIFT_HELP .. disease .. "; [@mouseover,exists,nodead][] Dispel Magic"
		end },
		{ "moShield", function() return "#showtooltip Power Word: Shield\n/stopcasting\n/cast " .. HELP .. "Power Word: Shield" end },
		{ "Scream", function() return "#showtooltip Psychic Scream\n/stopcasting\n/cast Psychic Scream" end },
		{ "moSilence", function() return "#showtooltip Silence\n/stopcasting\n/cast " .. HARM .. "Silence" end },
	},
	PALADIN = {
		{ "moPurify", function()
			local spell = Known("Cleanse") and "Cleanse" or "Purify"
			return "#showtooltip\n/stopcasting\n/cast " .. HELP .. spell
		end },
		{ "moHoJ", function() return "#showtooltip Hammer of Justice\n/stopcasting\n/cast " .. HARM .. "Hammer of Justice" end },
		{ "moRepent", function() return "#showtooltip Repentance\n/stopcasting\n/cast " .. HARM .. "Repentance" end },
		{ "Bubble", function() return "#showtooltip Divine Shield\n/cancelaura Divine Shield\n/cast Divine Shield" end },
	},
	SHAMAN = {
		{ "moShock", function() return "#showtooltip Earth Shock\n/stopcasting\n/cast " .. HARM .. "Earth Shock" end },
		{ "moPurge", function() return "#showtooltip Purge\n/stopcasting\n/cast " .. HARM .. "Purge" end },
		{ "moCure", function() return "#showtooltip\n/stopcasting\n/cast " .. SHIFT_HELP .. "Cure Disease; " .. HELP .. "Cure Poison" end },
	},
}

-- file id of the red question mark: with it a macro shows the icon of what it casts.
-- A number, because an icon given as text has been refused by modern clients (warcraft.wiki.gg, API CreateMacro, note on 11.0.2).
local QUESTION_MARK = 134400

local frame = CreateFrame("Frame")
local db, charKey
local needApply, macroTimer, needRestore = false, false, false
local trimTimer = false   -- 1.4.0, the one-shot Mac trim; see Trim()
local warnedUnkeyed = false
local pendingSwitch = nil      -- 1.7.0 (P-B1): a screen switch asked for in combat, run when the fight ends
local revertArmedAt = nil      -- 1.7.0 (P-B2): time of the first /bhud revert; a second one within REVERT_WINDOW runs it
local REVERT_WINDOW = 15

-- 1.14.0  THE HIGHLIGHT IS YOUR CLASS COLOUR --------------------------------------------------------------------------
-- Every highlight takes the class colour, and mint stays everywhere else. The highlight is
-- what marks this addon or the thing you are acting on: the "BonhommeHUD:" chat prefix, the outline of a panel you are
-- dragging, the edge of the portrait square at /bhud panels 100, the blessing panel's header and its key line, and the
-- accent of the Bonhomme skin for Polestar. Mint keeps its other job, "good, on track, done" (gold plan, blessings,
-- Polestar's success colour), and the swing bars keep their one colour per character.
-- The colour is the game's own for your class (RAID_CLASS_COLORS, else C_ClassColor), read when it is used, so a
-- frame drawn before the class can be read picks it up on its next draw. Two guards:
--   readable  the shaman's blue on the HUD's ink #08091A measures about 4.1:1, under the 4.5:1 a small text needs,
--             so a colour under 4.5:1 is lifted toward white in steps of 5% until it reads. Priest white, paladin
--             pink and the rest pass as the game gives them.
--   fallback  while the class cannot be read (a loading screen, a client without the table): magnesium #DCDCE4, the
--             HUD's own text ink. Never mint: mint is no longer a highlight.
local Highlight = { FALLBACK = "dcdce4", MIN_CONTRAST = 4.5, INK = { 0.031, 0.035, 0.102 } }
if NS then NS.Highlight = Highlight end
local function HLLin(c) if c <= 0.03928 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
local function HLLum(r, g, b) return 0.2126 * HLLin(r) + 0.7152 * HLLin(g) + 0.0722 * HLLin(b) end
local function HLNum(v) return type(v) == "number" and v == v and v >= 0 and v <= 1 and v or nil end
-- contrast of a colour against the HUD's ink, 1 to 21 (WCAG 2 relative luminance)
function Highlight.Contrast(r, g, b)
	local k = Highlight.INK
	return (HLLum(r, g, b) + 0.05) / (HLLum(k[1], k[2], k[3]) + 0.05)
end
-- the player's class file name ("PRIEST"), or nil
function Highlight.Class()
	if type(UnitClass) ~= "function" then return nil end
	local ok, _, class = pcall(UnitClass, "player")
	if ok and type(class) == "string" and class:match("^%u+$") then return class end
end
-- the game's colour for a class: r, g, b in 0..1, or nil
function Highlight.ClassRGB(class)
	if type(class) ~= "string" then return nil end
	local t = rawget(_G, "RAID_CLASS_COLORS")
	local c = type(t) == "table" and t[class] or nil
	if type(c) ~= "table" then
		local cc = rawget(_G, "C_ClassColor")
		if type(cc) == "table" and type(cc.GetClassColor) == "function" then
			local ok, got = pcall(cc.GetClassColor, class)
			if ok and type(got) == "table" then c = got end
		end
	end
	if type(c) ~= "table" then return nil end
	local r, g, b = HLNum(c.r), HLNum(c.g), HLNum(c.b)
	if r and g and b then return r, g, b end
end
-- the highlight: r, g, b in 0..1 and true, or the fallback and false. class: the player's when not given.
function Highlight.RGB(class)
	local r, g, b = Highlight.ClassRGB(class or Highlight.Class())
	if not r then
		local h = Highlight.FALLBACK
		return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, false
	end
	local t = 0
	while t < 1 and Highlight.Contrast(r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t) < Highlight.MIN_CONTRAST do t = t + 0.05 end
	if t > 1 then t = 1 end
	return r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t, true
end
-- "rrggbb", lower case, for |cff colour codes
function Highlight.Hex(class)
	local r, g, b = Highlight.RGB(class)
	return string.format("%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
-- { r, g, b, alpha } for SetBackdropBorderColor and the like
function Highlight.Color(alpha)
	local r, g, b = Highlight.RGB()
	return { r, g, b, alpha or 1 }
end

local function Out(msg)
	print("|cff" .. Highlight.Hex() .. "BonhommeHUD|r: " .. msg)   -- 1.14.0: your class colour (1.7.0 to 1.13.1: mint)
end

-- 1.16.0  SMALL HELPERS, in one table (a Lua 5.1 chunk holds at most 200 locals, and this file is near that)
local Util = {}
-- 1.28.0: do you want friendly player nameplates where you stand? false = nowhere, "city" = not where you rest (a city or an
-- inn; never inside a battleground or a dungeon), anything else = everywhere. A rest state the game hides is not a city.
Util.FriendlyWanted = function()
	if db.friendlyPlates ~= "city" then return db.friendlyPlates ~= false end
	local ok, resting = pcall(IsResting)
	if not ok or type(resting) ~= "boolean" or (type(issecretvalue) == "function" and issecretvalue(resting)) then return true end
	local ok2, inside = pcall(IsInInstance)
	return not resting or (ok2 and inside == true)
end
-- a number you typed: finite, or nil. tonumber("nan") is a number in this Lua, one that fails every range test
-- (nan < 0 and nan > 100 are both false), so through 1.14.0 "/bhud lowhp nan" or "/bhud portrait alpha nan" was
-- accepted and saved; the game cannot read such a value back from a saved file.
function Util.Num(s)
	local n = tonumber(s)
	if n and n == n and n ~= math.huge and n ~= -math.huge then return n end
	return nil
end
-- an event that names a unit is asked for your own unit only, where the client can filter it; else for every unit
function Util.OwnUnitEvent(f, e)
	if type(f.RegisterUnitEvent) == "function" and pcall(f.RegisterUnitEvent, f, e, "player") then return true end
	return (pcall(f.RegisterEvent, f, e))
end
-- how many single-letter edits turn a into b (Levenshtein), for "did you mean"
function Util.Distance(a, b)
	local la, lb = #a, #b
	if la == 0 then return lb elseif lb == 0 then return la end
	local prev, cur = {}, {}
	for j = 0, lb do prev[j] = j end
	for i = 1, la do
		cur[0] = i
		local ca = string.byte(a, i)
		for j = 1, lb do
			local cost = (ca == string.byte(b, j)) and 0 or 1
			cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
		end
		prev, cur = cur, prev
	end
	return prev[lb]
end
-- the first words /bhud answers to, for "did you mean" (the old spellings are left out: nobody is sent to one)
Util.WORDS = { "status", "help", "all", "check", "mac", "s8", "auto", "back", "desk", "tv", "pvp", "apply", "revert", "friendly", "colors", "plates", "party", "around", "under", "near", "effects", "text", "missing", "levels", "prices", "corners", "bars", "cast", "lowhp", "trim",
	"portrait", "panels", "swing", "wand", "fps", "speed", "quiet", "loud", "bless", "plan", "state", "polestar" }
-- the known word nearest to a mistyped one, when it is near enough to be meant (one edit in a short word, two in a longer)
function Util.Nearest(word)
	if type(word) ~= "string" or #word < 2 then return nil end
	local best, bestD
	for _, w in ipairs(Util.WORDS) do
		local d = Util.Distance(word, w)
		if not bestD or d < bestD then best, bestD = w, d end
	end
	if bestD and bestD > 0 and bestD <= ((#word <= 4) and 1 or 2) then return best end
	return nil
end

-- 1.10.2  NO SOLID PANELS -----------------------------------------------------------------------------------------
-- A solid plate hides the game behind it. No panel of this addon draws a
-- background any more: the gold plan, the blessing panel and the portrait square put their text and their head
-- straight on the game, the text outlined so it reads with nothing behind it. "/bhud panels 0 to 100" gives the plates
-- back by degree (100 = as they were up to 1.10.1); BonhommeHUDDB.panels keeps the number. A panel you unlock to drag
-- shows a thin outline until you pin it, so you can see what you hold; one that was merely left unlocked (the tracker
-- has been since 1.3.0) shows nothing. The swing and wand bars are bars, skinned like your cast bar: they keep their track.
local Panels = { frames = {}, texts = {}, hooks = {} }
if NS then NS.Panels = Panels end
local PANEL_WHITE = "Interface\\Buttons\\WHITE8X8"
local PANEL_HELD_ALPHA = 0.6     -- 1.14.0: the outline of a panel you are dragging, in your class colour (was mint)

function Panels.Level()
	local v = db and tonumber(db.panels) or 0
	if v ~= v or v < 0 then v = 0 elseif v > 100 then v = 100 end
	return v / 100
end

-- paints one frame and remembers nothing. fill, edge = { r, g, b, a } as designed, which is what 100 draws.
function Panels.Draw(f, fill, edge, held)
	if not (f and f.SetBackdrop and fill and edge) then return end
	local k = Panels.Level()
	if k > 0 then
		pcall(f.SetBackdrop, f, { bgFile = PANEL_WHITE, edgeFile = PANEL_WHITE, edgeSize = 1 })
		pcall(f.SetBackdropColor, f, fill[1], fill[2], fill[3], fill[4] * k)
		pcall(f.SetBackdropBorderColor, f, edge[1], edge[2], edge[3], edge[4] * k)
	elseif held then
		pcall(f.SetBackdrop, f, { edgeFile = PANEL_WHITE, edgeSize = 1 })
		local hr, hg, hb = Highlight.RGB()
		pcall(f.SetBackdropBorderColor, f, hr, hg, hb, PANEL_HELD_ALPHA)
	else
		pcall(f.SetBackdrop, f, nil)
	end
end

-- a panel that stays: painted now and again whenever /bhud panels changes
function Panels.Add(f, fill, edge)
	if not f then return end
	Panels.frames[f] = Panels.frames[f] or {}
	local rec = Panels.frames[f]
	rec.fill, rec.edge = fill or rec.fill, edge or rec.edge
	Panels.Draw(f, rec.fill, rec.edge, rec.held)
end

-- the outline to drag by: on from "unlock", off at "lock", never kept across a login
function Panels.Hold(f, on)
	local rec = f and Panels.frames[f]
	if not rec then return end
	rec.held = on and true or false
	Panels.Draw(f, rec.fill, rec.edge, rec.held)
end

-- Text that has to read with no plate behind it: a thin outline and a hard shadow while the plates are under half,
-- the font's own flags from there up. The font is read from the font object the text was made from (object, a global
-- name) each time, so a font ElvUI swaps in after login is followed; a text with no such object keeps its first reading.
function Panels.Text(fs, object)
	if not (fs and type(fs.SetFont) == "function") then return fs end
	Panels.texts[fs] = Panels.texts[fs] or { object = object }
	local rec = Panels.texts[fs]
	local path, size, flags
	local src = rec.object and _G[rec.object]
	if type(src) == "table" and type(src.GetFont) == "function" then
		local ok, p, sz, fl = pcall(src.GetFont, src)
		if ok and type(p) == "string" and tonumber(sz) then path, size, flags = p, sz, fl end
	end
	if not path then
		if not rec.own and type(fs.GetFont) == "function" then
			local ok, p, sz, fl = pcall(fs.GetFont, fs)
			if ok and type(p) == "string" and tonumber(sz) then rec.own = { p, sz, fl } end
		end
		if rec.own then path, size, flags = rec.own[1], rec.own[2], rec.own[3] end
	end
	if not path then return fs end
	flags = type(flags) == "string" and flags or ""
	local bare = Panels.Level() < 0.5
	if bare and not string.find(flags, "OUTLINE", 1, true) then flags = (flags == "") and "OUTLINE" or (flags .. ", OUTLINE") end
	pcall(fs.SetFont, fs, path, size, flags)
	if bare then
		if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
		if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
	end
	return fs
end

function Panels.Apply()
	for f, rec in pairs(Panels.frames) do Panels.Draw(f, rec.fill, rec.edge, rec.held) end
	for fs in pairs(Panels.texts) do Panels.Text(fs) end
	for _, h in ipairs(Panels.hooks) do pcall(h) end
end

function Panels.Where()
	local v = math.floor(Panels.Level() * 100 + 0.5)
	return (v == 0 and "no backgrounds") or (v == 100 and "backgrounds as they were (100)") or ("backgrounds at " .. v .. " of 100")
end

local function PanelsCommand(arg)
	if arg == "" then
		Out("panels: " .. Panels.Where() .. ". /bhud panels 0 to 100 sets how solid the gold plan, the blessing panel and the portrait square are drawn: 0 is none, 100 is how they were.")
		return
	end
	local n = Util.Num(arg)
	if not n or n < 0 or n > 100 then
		Out("panels takes a number, /bhud panels 0 to 100 (0 none, 100 as they were). Nothing changed.")
		return
	end
	db.panels = math.floor(n + 0.5)
	Panels.Apply()
	Out("panels: " .. Panels.Where() .. ".")
end

local function ElvProfile()
	local E = type(ElvUI) == "table" and ElvUI[1]
	if E and E.data and E.data.GetCurrentProfile then
		local ok, name = pcall(E.data.GetCurrentProfile, E.data)
		if ok then return name, E end
	end
	return nil, E
end

local function HasProfile(name)
	return type(ElvDB) == "table" and type(ElvDB.profiles) == "table" and ElvDB.profiles[name] ~= nil
end

local function IsHud(name)
	return name == NEW_PROFILE or name == HUD2_PROFILE or name == TV_COUCH or name == TV_DESK
		or name == MAC_PROFILE or name == MAC_PVP_PROFILE or name == S8_PROFILE
end

-- 1.20.0: the client settings (CVARS, BITS) and the class macros (MACROS) need no ElvUI, so they no longer wait for an
-- ElvUI HUD profile. Through 1.19.0 this read `db.enabled and IsHud(profile)`: with ElvUI dropped, or on any other ElvUI
-- profile, none of the 31 settings or 11 macros were applied or kept current.
-- What needs nothing from ElvUI goes on working should ElvUI be dropped one day.
-- The switch is the addon's own: /bhud revert turns it off (and still puts every setting back), /bhud apply on.
--   ElvUI on, a HUD profile     applied, with that profile's own values (PROFILE_CVARS), exactly as through 1.19.0
--   ElvUI on, any other profile applied, with the common values
--   ElvUI not loaded, or loaded with a profile that cannot be read (a half-working ElvUI): applied, common values
-- A HUD profile whose name cannot be read for a moment gets the common values until the next pass reads it. Today
-- that writes nothing different: PROFILE_CVARS only repeats cooldownViewerEnabled = "1", the common value since 1.19.0.
-- Waiting instead would leave all of it off for good on an ElvUI whose profile never reads (code review, 19 Dec).
-- Everything that is ElvUI's own (the screens, the scale, the trim, /bhud bars, the portrait) still asks for ElvUI.
local function Active()
	return (db and db.enabled) and true or false
end

-- 1.2.0: the UI scale each screen starts with; afterwards the scale you leave a screen with is the one it gets back
-- 1.2.2: 0.64 was wrong for the Mac and wrong in a specific way -- it is the FLOOR of WoW's
-- allowed range, i.e. the smallest UI the client can draw, and it was in use on the densest
-- screen LP owns. On the 3024x1964 panel one UI unit is 1964*scale/768 physical pixels, so at
-- 0.64 a 44-unit action button is 72 px, which at 254 PPI is 7.2 mm. 0.72 makes it 8.1 mm, 0.80
-- makes it 9.0 mm. 0.72 is a STARTING POINT derived from that arithmetic, not a measurement of
-- what looks right -- trim it by eye and the addon remembers whatever you leave the screen on.
-- 1.4.0, Mac screen = 0.78208. NOT a taste pick: on a 1964-px-tall panel
-- `px per UI unit = 1964 * scale / 768`, and 0.78208 is the ONLY value in WoW's
-- usable 0.64-1.00 range where that comes out an exact integer (2.0000). 1 px/unit
-- needs 0.391 and 1.5 needs 0.587, both under the floor.
-- It is NOT chosen for crispness -- ElvUI's own mult (E.perfect / UIScale) already
-- puts its borders at exactly 1 physical px at ANY scale, so "pixel-perfect
-- UIScale" is folklore for an ElvUI setup. It is chosen for SIZE: at 254 PPI one
-- physical px is 0.1 mm, an 18-unit font has a ~2.52 mm cap height here, and below
-- about 2.3 mm sustained reading starts to cost you. 0.6 gave 1.93 mm.
-- The integer ratio is a free bonus for Blizzard's own un-multed textures.
-- 1.5.0: LP saw the full arithmetic (px/unit, mm cap height, the fact that
-- 0.78208 is the only integer-pixel scale here) and chose 0.6 anyway, which is
-- his call -- it is the smallest of the four he was weighing and he wants the
-- density. `db.scales` already records 0.6 and takes precedence over this table,
-- so this value only matters if that record is ever lost; set to 0.6 so a reset
-- cannot quietly reimpose a number he rejected.
-- 1.21.0, Samsung ViewFinity S8 (LS32H80xU, 32" 3840x2160 @ 60Hz HDMI, ~138 PPI):
-- px per UI unit = 2160 * scale / 768. 0.5333 gives exact 1.5000 px/unit (2560 x 1440 effective UI canvas):
-- ~12.2 mm / 10.0 mm action buttons and ~2.7 mm font cap height at desk distance, with 30% wider horizontal room for
-- Damage Meter, Cooldown Manager, Polestar, BonhommeGuide, chat and unit frames. Hand-tweaks are kept in db.scales.
local SCREEN_SCALE = { [HUD2_PROFILE] = 0.72, [MAC_PROFILE] = 0.6, [MAC_PVP_PROFILE] = 0.6, [S8_PROFILE] = 0.5333, [TV_DESK] = 0.68, [TV_COUCH] = 0.68 }
local SCREEN_NAME = { [HUD2_PROFILE] = "Mac screen", [MAC_PROFILE] = "Mac screen", [MAC_PVP_PROFILE] = "Mac screen, PvP", [S8_PROFILE] = "ViewFinity S8", [TV_DESK] = "TV at the desk", [TV_COUCH] = "TV from the couch" }

local function GlobalScale()
	local g = type(ElvDB) == "table" and type(ElvDB.global) == "table" and ElvDB.global.general
	return type(g) == "table" and tonumber(g.UIScale) or nil
end

local function SetGlobalScale(s)
	if type(ElvDB) ~= "table" then return false end
	if type(ElvDB.global) ~= "table" then ElvDB.global = {} end
	if type(ElvDB.global.general) ~= "table" then ElvDB.global.general = {} end
	-- 1.2.1: remember the scale from before this addon ever touched it, ONCE, the same way
	-- Remember() does for a CVar, so /bhud revert can put it back. Until 1.2.0 the scale was
	-- the one thing Switch() changed that Revert() never restored, which made "undoes
	-- everything" untrue: a reverted character was left on Bonhomme-Merged at 0.64 or 0.68.
	-- false means "there was no value to record", which is not the same as "not yet asked".
	if db and db.prevScale == nil then
		db.prevScale = tonumber(ElvDB.global.general.UIScale) or false
	end
	ElvDB.global.general.UIScale = s
	return true
end

local S8   -- the ViewFinity S8 layout and the guards of the screen commands, filled in below

-- the scale in use is filed under the screen profile in use (Mac screen, desk TV, couch TV); the first HUD is not a screen
-- 1.25.0: ElvUI keeps ONE scale for the whole account. When another character left it at the scale of another screen, that
-- number is not this screen's: it is filed only when this profile set it, or when you changed it since you logged in.
local function RememberScale(name)
	if not (db and SCREEN_SCALE[name]) then return end
	local s = GlobalScale()
	if type(db.scaleOwner) ~= "string" and s then
		-- saved data from before 1.25.0 names no owner: the 4K screen's scale on another screen's profile (or the other way round) is not its own
		local function of(n) return type(db.scales) == "table" and tonumber(db.scales[n]) or SCREEN_SCALE[n] end
		local function is(n) return math.abs(s - of(n)) < 0.0005 or math.abs(s - SCREEN_SCALE[n]) < 0.0005 end
		if not is(name) then
			local other = name ~= S8_PROFILE and S8_PROFILE or MAC_PROFILE
			if is(other) then db.scaleOwner = other return end
		end
	end
	if type(db.scaleOwner) == "string" and db.scaleOwner ~= name and (S8.loginScale == nil or s == S8.loginScale) then return end
	if s and s >= 0.3 and s <= 1.5 then
		db.scaleOwner = name
		db.scales = type(db.scales) == "table" and db.scales or {}
		db.scales[name] = s
	end
end

-- CVar values that differ on HUD2: the Cooldown Manager is part of its centre group
local PROFILE_CVARS = { [HUD2_PROFILE] = { cooldownViewerEnabled = "1" }, [S8_PROFILE] = { cooldownViewerEnabled = "1" }, [TV_COUCH] = { cooldownViewerEnabled = "1" }, [TV_DESK] = { cooldownViewerEnabled = "1" } }

-- 1.21.0: ViewFinity S8 (LS32H80xU, 32" 3840x2160 @ 60Hz over HDMI) display CVars.
-- Kept separate from the 31 common CVARS so non-S8 profiles and ElvUI-less installs are untouched. Applied only while
-- Bonhomme-S8 is active, remembered in db.s8Prev, and restored when switching off S8 or on /bhud revert.
local S8_CVARS = {
	{ "maxFPS", "60" },                       -- match 60Hz HDMI refresh (avoids wasted 4K GPU heat/fan spin)
	{ "gxVSync", "1" },                       -- tear-free 60Hz HDMI output
	{ "gxTripleBuffer", "1" },                -- smooth frame pacing under 60Hz VSync
	-- 1.29.0: the camera is held too, at the furthest there is. Through 1.28.0 this said 2.6, so a 4 that LP set by
	-- hand went back to 2.6 at the next zone change. What this client takes is not known: the third value is the least that will do
	{ "cameraDistanceMaxZoomFactor", "4", "2.6" },
}

local function Remember(scope, key, value)
	db.prev[scope] = db.prev[scope] or {}
	if db.prev[scope][key] == nil then db.prev[scope][key] = value end
end

local function Same(a, b)
	return a == b or (tonumber(a) ~= nil and tonumber(a) == tonumber(b))
end

-- one CVar the client refuses must not stop the others: the refusal is noted and shown by /bhud.
-- The value is read back, because the call's own answer differs between kinds of CVar (warcraft.wiki.gg, API C_CVar.SetCVar).
local function TrySet(name, value)
	local ok = pcall(SetCVar, name, value)
	if not ok or not Same(GetCVar(name), value) then
		db.failed[name] = true
		return false
	end
	db.failed[name] = nil
	return true
end

local function SetOne(name, value, scope)
	local cur = GetCVar(name)
	if cur == nil then db.missing[name] = true return end
	if not Same(cur, value) then
		Remember(scope == "C" and charKey or "A", name, cur)
		TrySet(name, value)
	end
end

-- 1.37.2: a setting that gets the game's own value. What is higher already stays, and where the game does not say, nothing is written.
-- `before` is what the list said until now. Found on a character, it is this addon's and not yours, so what /bhud revert has to
-- give back there is the value from before the addon came (it was kept for the whole account then), or else the game's own
function Util.Own(name, scope, before)
	local ok, own = pcall(CV.GetCVarDefault or _G.GetCVarDefault, name)
	local cur, full = tonumber(GetCVar(name)), ok and tonumber(own) or nil
	if not (cur and full) or cur >= full then return end
	if Same(cur, before) then Remember(scope == "C" and charKey or "A", name, db.prev.A and db.prev.A[name] or own) end
	SetOne(name, own, scope)
end

local function SetBits(name, bits)
	if GetCVar(name) == nil or not GetBit or not SetBit then db.missing[name] = true return end
	for index, want in pairs(bits) do
		local ok, cur = pcall(GetBit, name, index)
		if ok and type(cur) == "boolean" and cur ~= want then
			Remember("A", name .. "#" .. index, cur)
			pcall(SetBit, name, index, want)
		end
	end
end

local function Apply()
	if not Active() then return end
	if InCombatLockdown() then needApply = true return end
	needApply = false
	local over = PROFILE_CVARS[(ElvProfile())]
	for i = 1, #CVARS do
		local name = CVARS[i][1]
		local want = over and over[name] or CVARS[i][2]
		if not want then Util.Own(name, CVARS[i][3], CVARS[i][4]) end
		-- 1.7.0 (P-B4): /bhud friendly off keeps friendly player plates off; default stays on (20 Nov). 1.28.0: or off in cities
		if name == "nameplateShowFriendlyPlayers" and not Util.FriendlyWanted() then want = "0" end
		if want then SetOne(name, want, CVARS[i][3]) end
	end
	for i = 1, #BITS do
		SetBits(BITS[i][1], BITS[i][2])
	end
	if (ElvProfile()) == S8_PROFILE then
		db.s8Prev = type(db.s8Prev) == "table" and db.s8Prev or {}
		for i = 1, #S8_CVARS do
			local name, want = S8_CVARS[i][1], S8_CVARS[i][2]
			local cur = GetCVar(name)
			if cur ~= nil and not Same(cur, want) then
				if db.s8Prev[name] == nil then db.s8Prev[name] = cur end
				local least = S8_CVARS[i][3]
				-- the game may refuse the value, or keep as much of it as it takes: what counts is what it says afterwards
				if not TrySet(name, want) and least then
					if (tonumber(GetCVar(name)) or 0) >= tonumber(least) then db.failed[name] = nil else TrySet(name, least) end
				end
			end
		end
	end
end

local function RestoreS8CVars()
	if not (db and type(db.s8Prev) == "table" and next(db.s8Prev)) then return false end
	local left
	for name, value in pairs(db.s8Prev) do
		if not TrySet(name, value) then left = left or {} left[name] = value end
	end
	db.s8Prev = left
	return true
end

-- 1.24.0: the 4K layout of the Samsung ViewFinity S8 (3840x2160 at scale 0.5333 -> a 2560x1440 UI canvas).
-- One local table (S8) keeps this chunk under Lua 5.1's 200 locals. What changed from 1.23.1, and why:
--   * the sizes are the ones LP's own bars and frames have (12 buttons in two rows of 6 in the middle, 6 on each side),
--     so bar 2 no longer sits on bar 1, and every ElvUI mover that is live on WoW Forever has its own free place
--     (a mover left out falls back to ElvUI's "anniversary" default, which put seven of them on top of something);
--   * a copy of Bonhomme-S8 is kept as the ElvUI profile "Bonhomme-S8-Before" before the layout is written, and
--     /bhud s8 undo copies it back;
--   * the layout is written once. /bhud s8, /bhud auto and a login never move what you moved by hand; /bhud reset-s8 does;
--   * 1.25.0: made for a key you can hit by accident. A press that has nothing to do changes nothing; in a fight, on a
--     loading screen, during a cast, on another screen or without ElvUI it says so and changes nothing; the first copy is
--     never written over; a write that fails is taken back whole; and every press ends in one line with the way back;
--   * the game's own frames are moved through the calls Edit Mode itself keeps for that, with all their anchors
--     remembered, so the damage meter keeps the size Edit Mode gave it, here and back on the Mac;
--   * a step that fails is named in chat and in /bhud check instead of being swallowed.
S8 = {
	LAYOUT = "1.26.0",                     -- the layout's own version: raise it only when the places or sizes change
	BEFORE = S8_PROFILE .. "-Before",      -- the profile as it was before the layout: made once, never written over
	LAST = S8_PROFILE .. "-Last",          -- the profile as it was before the last /bhud reset-s8
	PLAN_POINT = { "BOTTOMLEFT", "BOTTOMLEFT", 16, 250 },
	MARGIN = 16,
	POLESTAR_TOP = 300,                    -- below the minimap, its text line and the Battle.net pop-up
	TRACKER_TOP = 744,                     -- below Polestar at its tallest (30% of the screen)
	VALUES = {
		{ "general.minimap.size", 200 }, { "general.minimap.scale", 1 }, { "general.minimap.clusterDisable", true },
		{ "general.valuecolor.r", 69 / 255 }, { "general.valuecolor.g", 224 / 255 }, { "general.valuecolor.b", 168 / 255 },
		{ "chat.separateSizes", true }, { "chat.panelWidth", 430 }, { "chat.panelHeight", 210 },
		{ "chat.panelWidthRight", 430 }, { "chat.panelHeightRight", 210 }, { "chat.classColorMentionsChat", true },
		{ "databars.experience.enable", true }, { "databars.experience.width", 640 }, { "databars.experience.height", 14 },
		{ "databars.experience.hideInCombat", false },
		{ "databars.experience.fontSize", 11 }, { "databars.experience.fontOutline", "OUTLINE" },
		{ "databars.reputation.width", 640 }, { "databars.reputation.height", 10 }, { "databars.reputation.orientation", "HORIZONTAL" },
		{ "databars.reputation.fontSize", 10 }, { "databars.reputation.fontOutline", "OUTLINE" },
		{ "databars.threat.width", 308 }, { "databars.threat.height", 10 }, { "databars.threat.orientation", "HORIZONTAL" },
		{ "databars.honor.width", 308 }, { "databars.honor.height", 12 }, { "databars.honor.orientation", "HORIZONTAL" },
		{ "auras.buffs.size", 34 }, { "auras.buffs.height", 34 }, { "auras.buffs.horizontalSpacing", 4 }, { "auras.buffs.verticalSpacing", 12 },
		{ "auras.buffs.wrapAfter", 10 }, { "auras.buffs.maxWraps", 2 }, { "auras.buffs.growthDirection", "LEFT_DOWN" },
		{ "auras.debuffs.size", 34 }, { "auras.debuffs.height", 34 }, { "auras.debuffs.horizontalSpacing", 4 }, { "auras.debuffs.verticalSpacing", 12 },
		{ "auras.debuffs.wrapAfter", 10 }, { "auras.debuffs.maxWraps", 1 }, { "auras.debuffs.growthDirection", "LEFT_DOWN" },
		{ "unitframe.colors.healthclass", true }, { "unitframe.colors.forcehealthreaction", false }, { "unitframe.colors.healthselection", false },
		{ "unitframe.colors.frameGlow.mouseoverGlow.class", false },
		{ "unitframe.colors.frameGlow.mouseoverGlow.color.r", 69 / 255 }, { "unitframe.colors.frameGlow.mouseoverGlow.color.g", 224 / 255 },
		{ "unitframe.colors.frameGlow.mouseoverGlow.color.b", 168 / 255 },
		{ "unitframe.units.player.width", 240 }, { "unitframe.units.player.height", 54 },
		{ "unitframe.units.player.castbar.width", 240 }, { "unitframe.units.player.castbar.height", 20 },
		{ "unitframe.units.player.castbar.customColor.enable", true }, { "unitframe.units.player.castbar.customColor.useClassColor", true },
		{ "unitframe.units.player.castbar.customColor.useReactionColor", false },
		{ "unitframe.units.target.width", 240 }, { "unitframe.units.target.height", 54 },
		{ "unitframe.units.target.castbar.width", 240 }, { "unitframe.units.target.castbar.height", 20 },
		{ "unitframe.units.targettarget.width", 190 }, { "unitframe.units.targettarget.height", 36 },
		{ "unitframe.units.pet.width", 130 }, { "unitframe.units.pet.height", 36 },
		{ "unitframe.units.focus.width", 190 }, { "unitframe.units.focus.height", 40 },
		{ "unitframe.units.focus.castbar.width", 190 }, { "unitframe.units.focus.castbar.height", 18 },
		-- the text of an 8 px bar hangs 10 below it; an 18 px bar holds its own
		{ "unitframe.units.focus.castbar.yOffsetText", 0 }, { "unitframe.units.focus.castbar.yOffsetTime", 0 },
		{ "nameplates.units.PLAYER.health.useClassColor", true }, { "nameplates.units.FRIENDLY_PLAYER.health.useClassColor", true },
		{ "nameplates.units.ENEMY_PLAYER.health.useClassColor", true },
		-- 1.26.0: out of a fight the bars were 37% solid (0.63 faded): unreadable on dark ground at 4K. They still step back a little
		{ "actionbar.globalFadeAlpha", 0.15 },
		{ "unitframe.units.player.classbar.detachedWidth", 280 },       -- on the middle bar, not across all three
	},
	-- the places. The ones round the action bars are worked out from the bars' real size (S8.Places); these are for bars of LP's
	-- exported size and are what a client that cannot be read gets
	MOVERS = {
		-- top left: the game's damage meter (16,-100), placed by S8.ApplyNative; your own bar is under your character (Under.lua)
		GMMover = "TOPLEFT,ElvUIParent,TOPLEFT,440,-16",
		SocialMenuMover = "TOPLEFT,ElvUIParent,TOPLEFT,600,-16",
		-- left: group frames. Party (2 to 5 players) and raid (6 or more) are never up together, so they share a place
		ElvUF_TankMover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-314",
		ElvUF_AssistMover = "TOPLEFT,ElvUIParent,TOPLEFT,276,-314",
		LootFrameMover = "TOPLEFT,ElvUIParent,TOPLEFT,520,-314",
		VOICECHAT = "TOPLEFT,ElvUIParent,TOPLEFT,760,-314",
		ElvUF_PartyMover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-392",
		ElvUF_Raid1Mover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-392",
		ElvUF_Raid2Mover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-392",
		ElvUF_Raid3Mover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-392",
		ElvUF_RaidpetMover = "TOPLEFT,ElvUIParent,TOPLEFT,16,-612",
		ElvUIBankMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,520",
		-- bottom left
		LeftChatMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,16,16",
		DTPanelQuickJoinMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,462,16",
		ElvAB_5 = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,462,50",
		ElvAB_6 = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,672,50",
		-- top centre, below BonhommeGuide's strip (0,-16, up to 56 tall)
		TopCenterContainerMover = "TOP,ElvUIParent,TOP,0,-80",
		PowerBarContainerMover = "TOP,ElvUIParent,TOP,0,-130",
		AltPowerBarMover = "TOP,ElvUIParent,TOP,0,-176",
		MirrorTimer1Mover = "TOP,ElvUIParent,TOP,0,-206",
		MirrorTimer2Mover = "TOP,ElvUIParent,TOP,0,-232",
		MirrorTimer3Mover = "TOP,ElvUIParent,TOP,0,-258",
		PrivateRaidWarningMover = "TOP,ElvUIParent,TOP,0,-286",
		AlertFrameMover = "TOP,ElvUIParent,TOP,0,-326",
		BossBannerMover = "TOP,ElvUIParent,TOP,0,-392",
		EventToastMover = "TOP,ElvUIParent,TOP,0,-458",
		-- top right: minimap, buffs and debuffs beside it, Battle.net pop-up under it, then Polestar and the quest list
		MinimapMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16",
		MinimapClusterMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-16",
		BuffsMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-232,-16",
		DebuffsMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-232,-118",
		BelowMinimapContainerMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-232,-180",
		QueueStatusMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-430,-180",
		BNETMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-16,-246",
		-- boss and arena frames are never up together either
		BossHeaderMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-324,-320",
		ArenaHeaderMover = "TOPRIGHT,ElvUIParent,TOPRIGHT,-324,-320",
		-- bottom right
		RightChatMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-16,16",
		BagsMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-16,232",
		MicrobarMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-190,232",
		TooltipMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-16,272",
		ElvUIBagMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-272,272",
		DTPanelCoordsMover = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-462,16",
		ElvAB_4 = "BOTTOMRIGHT,ElvUIParent,BOTTOMRIGHT,-462,50",
		-- bottom centre, the same on both sides of the middle
		ExperienceBarMover = "BOTTOM,ElvUIParent,BOTTOM,0,8",
		HonorBarMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-336,9",
		PetExperienceBarMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,336,10",
		ReputationBarMover = "BOTTOM,ElvUIParent,BOTTOM,0,26",
		ThreatBarMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,336,28",
		ElvAB_1 = "BOTTOM,ElvUIParent,BOTTOM,0,46",
		ElvAB_3 = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-122,46",
		ElvAB_2 = "BOTTOMLEFT,ElvUIParent,BOTTOM,122,46",
		ShiftAB = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-122,90",
		PetAB = "BOTTOMLEFT,ElvUIParent,BOTTOM,122,90",
		ClassBarMover = "BOTTOM,ElvUIParent,BOTTOM,0,130",
		ElvUF_PlayerCastbarMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-180,182",
		ElvUF_TargetCastbarMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,180,182",
		AdditionalPowerMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-180,204",
		ElvUF_PlayerMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-180,210",
		ElvUF_TargetMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,180,210",
		ElvUF_PetCastbarMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-436,196",
		ElvUF_PetMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-436,210",
		ElvUF_TargetTargetMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,436,210",
		ElvUF_FocusCastbarMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,436,252",
		ElvUF_FocusMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,436,274",
		ElvUF_FocusTargetMover = "BOTTOMLEFT,ElvUIParent,BOTTOM,436,322",
		TotemTrackerMover = "BOTTOMRIGHT,ElvUIParent,BOTTOM,-436,264",
		BossButton = "BOTTOM,ElvUIParent,BOTTOM,-80,344",
		ZoneAbility = "BOTTOM,ElvUIParent,BOTTOM,80,344",
		VehicleLeaveButton = "BOTTOM,ElvUIParent,BOTTOM,0,344",
		ElvNP_PlayerMover = "TOP,ElvUIParent,CENTER,0,-276",
		LossControlMover = "CENTER,ElvUIParent,CENTER,0,-90",
	},
	-- what 1.23.0 and 1.23.1 wrote, so that what you had moved on them is told from what they put there
	OLD = "AlertFrameMover=T,T,0,-144;AltPowerBarMover=T,T,0,-72;ArenaHeaderMover=TR,TR,-300,-560;BNETMover=TR,TR,-16,-232;" ..
		"BelowMinimapContainerMover=TR,TR,-232,-172;BossBannerMover=T,T,0,-212;BossButton=B,B,-80,290;BossHeaderMover=TR,TR,-300,-320;BuffsMover=TR,TR,-232,-16;" ..
		"DebuffsMover=TR,TR,-232,-112;DurabilityFrameMover=TL,TL,312,-16;ElvAB_1=B,B,0,46;ElvAB_2=B,B,0,92;ElvAB_3=BR,B,-258,46;ElvAB_4=BR,BR,-462,16;" ..
		"ElvAB_5=BL,BL,462,16;ElvAB_6=BL,B,258,46;ElvUF_AssistMover=TL,TL,152,-310;ElvUF_FocusCastbarMover=BL,B,436,250;ElvUF_FocusMover=BL,B,436,274;" ..
		"ElvUF_PartyMover=TL,TL,16,-390;ElvUF_PetMover=BR,B,-436,210;ElvUF_PlayerCastbarMover=BR,B,-180,182;ElvUF_PlayerMover=BR,B,-180,210;" ..
		"ElvUF_Raid1Mover=TL,TL,232,-390;ElvUF_Raid2Mover=TL,TL,232,-586;ElvUF_Raid3Mover=TL,TL,232,-782;ElvUF_TankMover=TL,TL,16,-310;" ..
		"ElvUF_TargetCastbarMover=BL,B,180,182;ElvUF_TargetMover=BL,B,180,210;ElvUF_TargetTargetMover=BL,B,436,210;ElvUIBagMover=BR,BR,-272,244;" ..
		"ElvUIBankMover=BL,BL,16,404;EventToastMover=T,T,0,-280;ExperienceBarMover=B,B,0,8;GMMover=TL,TL,494,-16;LeftChatMover=BL,BL,16,16;" ..
		"LootFrameMover=TL,TL,520,-310;LossControlMover=C,C,0,-90;MicrobarMover=BR,BR,-16,340;MinimapClusterMover=TR,TR,-16,-16;MinimapMover=TR,TR,-16,-16;" ..
		"MirrorTimer1Mover=T,T,0,-108;ObjectiveFrameMover=TR,TR,-16,-576;PetAB=BL,B,258,144;ReputationBarMover=B,B,-166,28;RightChatMover=BR,BR,-16,16;" ..
		"ShiftAB=BR,B,-258,144;ThreatBarMover=B,B,166,28;TooltipMover=BR,BR,-16,244;TopCenterContainerMover=T,T,0,-16;TotemBarMover=BR,B,-436,264;" ..
		"TotemTrackerMover=BR,B,-436,264;VOICECHAT=TL,TL,520,-366;VehicleLeaveButton=B,B,0,290;VehicleSeatMover=TL,TL,388,-16;ZoneAbility=B,B,80,290;",
	OLD_PLAN = { "BOTTOMLEFT", "BOTTOMLEFT", 16, 244 },
	SHORT = { TL = "TOPLEFT", TR = "TOPRIGHT", BL = "BOTTOMLEFT", BR = "BOTTOMRIGHT", T = "TOP", B = "BOTTOM", C = "CENTER", L = "LEFT", R = "RIGHT" },
	-- 1.26.0: what 1.24.0 wrote where this version writes something else, for data that lost its record
	WAS = {
		movers = { ReputationBarMover = "BOTTOM,ElvUIParent,BOTTOM,-166,28", ThreatBarMover = "BOTTOM,ElvUIParent,BOTTOM,166,28", BossButton = "BOTTOM,ElvUIParent,BOTTOM,-80,290",
			ZoneAbility = "BOTTOM,ElvUIParent,BOTTOM,80,290", VehicleLeaveButton = "BOTTOM,ElvUIParent,BOTTOM,0,290", ElvUIBankMover = "BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,426,320" },
		values = { ["databars.reputation.width"] = 308, ["unitframe.units.targettarget.width"] = 130 },
		none = "databars.experience.hideInCombat actionbar.globalFadeAlpha unitframe.units.player.classbar.detachedWidth ",
	},
	-- the values of the list above that 1.23.x did not write
	NEW = "auras.buffs.height auras.debuffs.height databars.reputation.orientation databars.threat.orientation databars.honor.width databars.honor.height "
		.. "databars.honor.orientation unitframe.units.focus.castbar.yOffsetText unitframe.units.focus.castbar.yOffsetTime ",
	touched = {},          -- frames you are moving in Edit Mode right now, not saved yet
	orig = {},             -- slot -> the anchors the game had given that frame, this session
	faults = {},           -- "step: error text" for every step that failed this session
	hooked = false,
	needLayout = nil,      -- "layout" or "force": the layout waits for the fight to end
	needNative = nil,      -- the game moved a frame back during a fight
}

function S8.On() return (ElvProfile()) == S8_PROFILE end

-- 1.26.0: how wide and tall one of ElvUI's bars is, from the profile in use, the way ElvUI sizes it (rows of buttons, their
-- gaps, and the backdrop's margin). LP's real bars are 45 a button; through 1.25.0 the places were for the 36 of an old export,
-- so each side bar lay 27 units over the middle one
function S8.BarSize(E, key, buttons, perRow)
	local b = type(E) == "table" and S8.Read(E.db, "actionbar." .. key)
	b = type(b) == "table" and b or {}
	local function num(v, d) v = tonumber(v) return v and v > 0 and v <= 400 and v or d end
	local n = num(b.buttons, buttons)
	local per = math.min(num(b.buttonsPerRow, perRow), n)
	local w = num(b.buttonSize, 32)
	local h = b.keepSizeRatio == false and num(b.buttonHeight, w) or w
	local gap = tonumber(b.buttonSpacing) or 2
	local pad = b.backdrop == true and 2 * (tonumber(b.backdropSpacing) or 2) or 0
	local rows = math.ceil(n / per)
	return per * w + (per - 1) * gap + pad, rows * h + (rows - 1) * gap + pad
end

-- 1.35.0: how far above the lower edge of its place a bar's lowest buttons stand, the way ElvUI sets them (ActionBars.lua: MoverMagic,
-- HandleButton and HandleBackdropMover, each distance cut to whole pixels by E:Scale). The middle bar has a panel, whose margin lifts its
-- buttons; the side bars have none, so with the three places on one line LP's side buttons stood 5 pixels lower than the middle ones
function S8.Foot(E, key)
	local b = type(E) == "table" and S8.Read(E.db, "actionbar." .. key)
	if type(b) ~= "table" then return 0 end
	local function cut(v)
		if type(E.Scale) ~= "function" then return v end
		local ok, r = pcall(E.Scale, E, v)
		return ok and type(r) == "number" and r == r and r or v
	end
	local margin, line = tonumber(b.backdropSpacing) or 2, tonumber(E.Border) or 1
	local down = b.point == "TOPLEFT" or b.point == "TOPRIGHT"
	if b.backdrop == true then return down and 2 * cut(margin) + line - cut(line + margin) or cut(line + margin) - line end
	local gap = cut(tonumber(E.Spacing) or 0)
	return down and 2 * (cut(margin) - margin) - gap or gap
end

-- the height of a side bar's place. The buttons, not the places, are on one line; a side bar never goes lower than it stood
S8.SIDES = { ElvAB_3 = "bar3", ElvAB_2 = "bar2" }
function S8.SideHeight(E, key, floorY)
	if db and db.s8LevelOff then return tostring(floorY) end
	local up = math.min(math.max(0, S8.Foot(E, "bar1") - S8.Foot(E, key)), 30)
	return (("%.4f"):format(floorY + up):gsub("%.?0+$", ""))
end

-- every place of the layout for this profile's own bar sizes: the middle bar in the middle, a side bar 8 beside it on each side,
-- the stance and pet bars above those, and the frames over all of it moved up when the bars are taller than two rows of 45
S8.STACK = { ElvUF_PlayerCastbarMover = 182, ElvUF_TargetCastbarMover = 182, AdditionalPowerMover = 204, ElvUF_PlayerMover = 210, ElvUF_TargetMover = 210, ElvUF_PetCastbarMover = 196,
	ElvUF_PetMover = 210, ElvUF_TargetTargetMover = 210, ElvUF_FocusCastbarMover = 252, ElvUF_FocusMover = 274, ElvUF_FocusTargetMover = 322, TotemTrackerMover = 264 }
function S8.Places(E)
	if E == nil then E = select(2, ElvProfile()) end
	local out = {}
	for name, place in pairs(S8.MOVERS) do out[name] = place end
	local w1, h1 = S8.BarSize(E, "bar1", 12, 12)
	local _, h2 = S8.BarSize(E, "bar2", 12, 12)
	local _, h3 = S8.BarSize(E, "bar3", 6, 6)
	local side, floorY = math.ceil(w1 / 2) + 8, 46
	local above = floorY + math.ceil(math.max(h2, h3)) + 6          -- 1.35.0: not with the side bars' new height. LP's yes was for those two places
	out.ElvAB_3 = ("BOTTOMRIGHT,ElvUIParent,BOTTOM,%d,%s"):format(-side, S8.SideHeight(E, "bar3", floorY))
	out.ElvAB_2 = ("BOTTOMLEFT,ElvUIParent,BOTTOM,%d,%s"):format(side, S8.SideHeight(E, "bar2", floorY))
	-- the class bar can be wider than the middle bar it stands on, so these two keep clear of its ends
	local classHalf = math.min(tonumber(type(E) == "table" and S8.Read(E.db, "unitframe.units.player.classbar.detachedWidth")) or 250, 400) / 2
	local outer = math.max(side, math.ceil(classHalf) + 8)
	out.ShiftAB = ("BOTTOMRIGHT,ElvUIParent,BOTTOM,%d,%d"):format(-outer, above)
	out.PetAB = ("BOTTOMLEFT,ElvUIParent,BOTTOM,%d,%d"):format(outer, above)
	local class = floorY + math.ceil(h1) + 6
	out.ClassBarMover = ("BOTTOM,ElvUIParent,BOTTOM,0,%d"):format(class)
	-- the swing bars hang under the cast bar, so the frames keep at least 12 above what stands below them
	local _, hs = S8.BarSize(E, "stanceBar", 10, 10)
	local _, hp = S8.BarSize(E, "barPet", 10, 1)
	local up = math.max(182, above + math.min(math.max(hs, hp, 26), 60) + 12, class + 22) - 182
	if up > 0 then
		for name, y in pairs(S8.STACK) do out[name] = out[name]:gsub(",%-?%d+$", "," .. (y + up)) end
	end
	-- bars 5 and 6 stand over each other beside the left chat, whatever their size
	local _, h5 = S8.BarSize(E, "bar5", 6, 6)
	out.ElvAB_6 = ("BOTTOMLEFT,ElvUIParent,BOTTOMLEFT,462,%d"):format(50 + math.ceil(h5) + 8)
	return out
end

-- pcall that remembers: a failed step is named once in chat by S8.Announce and kept for /bhud check
function S8.Try(step, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		S8.faults[#S8.faults + 1] = step .. ": " .. tostring(err):sub(1, 160)
		S8.unsaid = true
	end
	return ok, err
end

-- one value by its dotted path; Write makes the tables on the way
function S8.Read(root, path)
	for key in path:gmatch("[^.]+") do
		if type(root) ~= "table" then return nil end
		root = root[key]
	end
	return root
end

function S8.Write(root, path, value)
	local last
	for key in path:gmatch("[^.]+") do
		if last then
			if type(root[last]) ~= "table" then root[last] = {} end
			root = root[last]
		end
		last = key
	end
	root[last] = value
end

-- a deep copy of t without what equals the defaults d, the way ElvUI's own database is saved
function S8.Copy(t, d)
	local out = {}
	for k, v in pairs(t) do
		local def
		if type(d) == "table" then def = rawget(d, k) end      -- not "and ... or nil": many of ElvUI's defaults are false
		if type(v) == "table" then
			local c = S8.Copy(v, def)
			if next(c) ~= nil or def == nil then out[k] = c end
		elseif v ~= def then
			out[k] = v
		end
	end
	return out
end

function S8.Same(a, b)
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.0005 end
	return a == b
end

-- the two ElvUI screen flags that shrink the whole interface to a middle strip on a screen 3840 wide. What they were
-- is kept in db.s8Monitor and put back when you leave this screen.
-- 1.26.0: this SCREEN, not this profile. With the flags on, every profile is squeezed here (LP's first login on 1.25.0), so
-- S8.Monitor turns them off at each login on the 4K screen whatever the profile, and back on when the screen is another one.
function S8.HealMonitorFlags(E)
	local healed = false
	local function heal(root)
		local g = type(root) == "table" and root.general
		if type(g) ~= "table" then return end
		for _, flag in ipairs({ "eyefinity", "ultrawide" }) do
			if g[flag] then
				if db then
					db.s8Monitor = type(db.s8Monitor) == "table" and db.s8Monitor or {}
					db.s8Monitor[flag] = g[flag]
				end
				g[flag] = false
				healed = true
			end
		end
	end
	heal(type(ElvDB) == "table" and ElvDB.global)
	heal(E and E.global)
	if healed and E and type(E.UIScale) == "function" then S8.Try("ElvUI scale", E.UIScale, E) end
	return healed
end

function S8.RestoreMonitorFlags(E)
	if not (db and type(db.s8Monitor) == "table") then return false end
	for flag, value in pairs(db.s8Monitor) do
		for _, root in ipairs({ type(ElvDB) == "table" and ElvDB.global or false, E and E.global or false }) do
			if type(root) == "table" and type(root.general) == "table" then root.general[flag] = value end
		end
	end
	db.s8Monitor = nil
	return true
end

-- one of the HUD's own ElvUI profiles is on this computer
function S8.Ours()
	local all = type(ElvDB) == "table" and type(ElvDB.profiles) == "table" and ElvDB.profiles or {}
	for name in pairs(all) do if IsHud(name) or name == OLD_PROFILE then return true end end
	return false
end

-- true on the 4K screen itself, whatever the profile. Only where one of the HUD's own ElvUI profiles is on the computer: they do
-- not come with the add-on, so on anybody else's 4K screen this one leaves ElvUI's settings and profiles alone
function S8.Here()
	if type(GetPhysicalScreenSize) ~= "function" or not S8.Detect or not S8.Ours() then return false end
	local ok, w, h = pcall(GetPhysicalScreenSize)
	return ok and S8.Detect(w, h) == "s8"
end

function S8.Monitor(E)
	if type(E) ~= "table" or InCombatLockdown() then return false end
	if S8.Here() then return db ~= nil and db.enabled ~= false and S8.HealMonitorFlags(E) end
	if not (S8.On() and db and db.s8Any) and S8.RestoreMonitorFlags(E) then
		if type(E.UIScale) == "function" then S8.Try("ElvUI scale", E.UIScale, E) end
	end
	return false
end

function S8.Defaults(E) return type(E) == "table" and E.data and type(E.data.defaults) == "table" and E.data.defaults.profile or nil end

-- two settings tables hold the same; an empty table and a missing one are the same to ElvUI
function S8.Equal(a, b)
	if type(a) ~= "table" and type(b) ~= "table" then return S8.Same(a, b) end
	a, b = a == nil and {} or a, b == nil and {} or b
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in pairs(a) do if not S8.Equal(v, b[k]) then return false end end
	for k, v in pairs(b) do if a[k] == nil and not S8.Equal(nil, v) then return false end end
	return true
end

-- Bonhomme-S8 as it stands, kept as another ElvUI profile (it shows in /ec, Profiles too). A copy that exists is never
-- written over, and a copy that does not read back the same does not count as one. True, or false and why
function S8.KeepCopy(E, slot)
	local profiles = type(ElvDB) == "table" and type(ElvDB.profiles) == "table" and ElvDB.profiles
	local prof = profiles and profiles[S8_PROFILE]
	if type(prof) ~= "table" then return false, "the profile " .. S8_PROFILE .. " cannot be read" end
	if profiles[slot] ~= nil then return false, "a copy named " .. slot .. " exists already" end
	local ok, copy = S8.Try("copy of the profile", S8.Copy, prof, S8.Defaults(E))
	if not ok or type(copy) ~= "table" then return false, "the copy failed" end
	profiles[slot] = copy
	if not S8.Equal(S8.Copy(prof, S8.Defaults(E)), profiles[slot]) then profiles[slot] = nil return false, "the copy did not read back the same" end
	return true
end

-- the frames and sizes of one stripped profile against another. ElvUI converts a profile the moment it is copied back (its
-- version stamp, a setting that was renamed), so a few differences are ElvUI's own; more than that is a copy that failed
function S8.Arrived(want, now, exact)
	local off = 0
	local a, b = type(want.movers) == "table" and want.movers or {}, type(now.movers) == "table" and now.movers or {}
	for name, place in pairs(a) do if b[name] ~= place then off = off + 1 end end
	for name in pairs(b) do if a[name] == nil then off = off + 1 end end
	if exact then return off == 0 end        -- the places alone, to the last one
	for _, kv in ipairs(S8.VALUES) do if not S8.Same(S8.Read(want, kv[1]), S8.Read(now, kv[1])) then off = off + 1 end end
	return off <= 3
end

-- makes this screen's profile the one kept as slot. held: a kept copy of what is on the screen now, put back when it fails.
-- True; or false and whether the screen is as it was
function S8.PutProfile(E, slot, held)
	local defaults = S8.Defaults(E)
	local function put(name)
		local want = S8.Copy(ElvDB.profiles[name], defaults)
		return S8.Try("copy the profile " .. name, E.data.CopyProfile, E.data, name) and S8.Arrived(want, S8.Copy(ElvDB.profiles[S8_PROFILE], defaults))
	end
	if put(slot) then return true end
	local as = S8.Arrived(S8.Copy(ElvDB.profiles[held], defaults), S8.Copy(ElvDB.profiles[S8_PROFILE], defaults))
	return false, as or put(held) or false
end

-- what 1.23.x wrote, in the shape of db.s8Wrote
function S8.OldRecord()
	local w = { movers = {}, values = {} }
	for name, a, b, x, y in S8.OLD:gmatch("([%w_]+)=(%u+),(%u+),(%-?%d+),(%-?%d+);") do
		w.movers[name] = S8.SHORT[a] .. ",ElvUIParent," .. S8.SHORT[b] .. "," .. x .. "," .. y
	end
	for _, kv in ipairs(S8.VALUES) do
		if not S8.NEW:find(kv[1] .. " ", 1, true) and not S8.WAS.none:find(kv[1] .. " ", 1, true) then
			local was = S8.WAS.values[kv[1]]
			if was == nil then was = kv[2] end
			w.values[kv[1]] = was
		end
	end
	return w
end

function S8.NewRecord(E)
	local w = { movers = S8.Places(E), values = {} }
	for _, kv in ipairs(S8.VALUES) do w.values[kv[1]] = kv[2] end
	return w
end

-- what 1.24.0 and 1.25.0 wrote (one layout), in the same shape
function S8.WasRecord()
	local w = { movers = {}, values = {} }
	for name, place in pairs(S8.MOVERS) do w.movers[name] = S8.WAS.movers[name] or place end
	for _, kv in ipairs(S8.VALUES) do
		local was = S8.WAS.values[kv[1]]
		if was == nil then was = kv[2] end
		if not S8.WAS.none:find(kv[1] .. " ", 1, true) then w.values[kv[1]] = was end
	end
	return w
end

-- how many frames of the profile stand where that record put them
function S8.Matches(pdb, record)
	local movers, n = type(pdb) == "table" and type(pdb.movers) == "table" and pdb.movers or {}, 0
	for name, place in pairs(record.movers) do if movers[name] == place then n = n + 1 end end
	return n
end

-- what a layout of this addon last wrote into this profile, or nil when none did. The saved record first; when that is
-- gone or damaged the profile itself tells, because half its frames still stand where this layout or 1.23's put them
function S8.Record(pdb)
	local w = db and db.s8Wrote
	if type(w) == "table" and type(w.movers) == "table" and type(w.values) == "table" then return w end
	local old = S8.OldRecord()
	if db and (db.s8LayoutVer == "1.23.0" or db.s8LayoutVer == "1.23.1") then return old end
	local was = S8.WasRecord()
	if db and (db.s8LayoutVer == "1.24.0") then return was end
	-- no record and no version: the one of the three that most of the profile stands on
	local best, most = nil, 19
	for _, r in ipairs({ S8.NewRecord(), was, old }) do
		local n = S8.Matches(pdb, r)
		if n > most then best, most = r, n end
	end
	return best
end

-- Writes places and sizes. Without a record (or with force) the profile's movers are replaced. With one, whatever no
-- longer holds what the last layout wrote was changed by hand, and is left alone.
function S8.WriteLayout(pdb, last)
	local kept, count = 0, 0
	local places = S8.Places()
	if not last or type(pdb.movers) ~= "table" then pdb.movers = {} end
	for name, place in pairs(places) do
		local cur = pdb.movers[name]
		if last and cur ~= nil and cur ~= last.movers[name] and cur ~= place then kept = kept + 1
		else pdb.movers[name] = place count = count + 1 end
	end
	if last then
		for name, place in pairs(last.movers) do
			if not places[name] and pdb.movers[name] == place then pdb.movers[name] = nil end
		end
	end
	for _, kv in ipairs(S8.VALUES) do
		local path, want = kv[1], kv[2]
		local cur = S8.Read(pdb, path)
		if last and last.values[path] ~= nil and not S8.Same(cur, last.values[path]) and not S8.Same(cur, want) then kept = kept + 1
		else S8.Write(pdb, path, want) end
	end
	return count, kept
end

-- WriteLayout, whole or not at all: when it stops on an error, every place and size it may have touched is put back
function S8.WriteWhole(tables, last)
	local before = {}
	for i, pdb in ipairs(tables) do
		local b = { movers = rawget(pdb, "movers"), values = {} }
		if type(b.movers) == "table" then b.movers = S8.Copy(b.movers) end
		for j, kv in ipairs(S8.VALUES) do b.values[j] = S8.Read(pdb, kv[1]) end
		before[i] = b
	end
	local count, kept = 0, 0
	local ok, err = pcall(function()
		for i, pdb in ipairs(tables) do
			local c, k = S8.WriteLayout(pdb, last)
			if i == 1 then count, kept = c, k end
		end
	end)
	if ok then return count, kept end
	S8.Try("write the layout", error, err, 0)
	for i, pdb in ipairs(tables) do
		pcall(rawset, pdb, "movers", before[i].movers)
		for j, kv in ipairs(S8.VALUES) do pcall(S8.Write, pdb, kv[1], before[i].values[j]) end
	end
	return nil
end

function S8.Remember(record)
	if db then db.s8Wrote, db.s8LayoutVer = record or S8.NewRecord(), S8.LAYOUT end
end

---- the game's own frames (Personal Resource Display, damage meter, quest list) ----

-- every anchor a frame has now, with the other frame by name where it has one (so it can be saved)
function S8.Points(f)
	local out = {}
	local n = type(f.GetNumPoints) == "function" and tonumber(f:GetNumPoints()) or 1
	for i = 1, n do
		local point, rel, relPoint, x, y = f:GetPoint(i)
		if not point then break end
		local name = type(rel) == "table" and type(rel.GetName) == "function" and rel:GetName() or nil
		out[i] = { point, name or "UIParent", relPoint or point, x or 0, y or 0 }
	end
	return out
end

-- Edit Mode wraps SetPoint and ClearAllPoints on its frames (they also change its snapping); the calls it wraps are kept as ...Base
function S8.SetPoints(f, points)
	(f.ClearAllPointsBase or f.ClearAllPoints)(f)
	local set = f.SetPointBase or f.SetPoint
	for i = 1, #points do
		local p = points[i]
		set(f, p[1], rawget(_G, p[2]) or UIParent, p[3], p[4], p[5])
	end
end

function S8.CanPlace(f)
	return type(f) == "table" and type(f.GetPoint) == "function" and type(f.SetPoint) == "function" and type(f.ClearAllPoints) == "function"
end

-- relPoint: the point of the screen it is measured from, the same as the frame's own when left out
function S8.Place(slot, f, point, x, y, relPoint)
	relPoint = relPoint or point
	if not S8.CanPlace(f) or S8.touched[f] or S8.Yours(slot) then return false end
	return (S8.Try("place " .. slot, function()
		local scale = type(f.GetScale) == "function" and tonumber(f:GetScale()) or 1
		if scale <= 0 then scale = 1 end
		x, y = x / scale, y / scale
		local now = S8.Points(f)
		local p = now[1]
		if #now == 1 and p[1] == point and p[3] == relPoint and S8.Same(p[4], x) and S8.Same(p[5], y) then return end
		S8.orig[slot] = { frame = f, points = now }        -- not where this file puts it, so it is where the game put it
		S8.SetPoints(f, { { point, "UIParent", relPoint, x, y } })
	end))
end

function S8.PolestarLoaded()
	local ps = rawget(_G, "Polestar")
	return type(ps) == "table" and type(ps.Get) == "function" and type(ps.Set) == "function" and ps or nil
end

-- 1.25.0: a frame of the game that you placed yourself in Edit Mode, while on this screen, is yours: this file leaves it alone
S8.FRAMES = { ["Personal Resource Display"] = "PersonalResourceDisplayFrame", ["damage meter"] = "DamageMeter", ["quest list"] = "ObjectiveTrackerFrame" }

function S8.Yours(slot)
	return db and type(db.s8Free) == "table" and db.s8Free[slot == "quest column" and "quest list" or slot] and true or false
end

-- Edit Mode saved its layout: the frames you moved in it are yours from now on
function S8.EditSaved()
	local names = {}
	for slot, global in pairs(S8.FRAMES) do
		local f = rawget(_G, global)
		if f and S8.touched[f] and (S8.On() or slot == "Personal Resource Display") then          -- 1.38.0: under your character on any screen it is that one alone
			db.s8Free = type(db.s8Free) == "table" and db.s8Free or {}
			db.s8Free[slot] = true
			S8.orig[slot] = nil
			if slot == "quest list" then S8.orig["quest column"] = nil end
			if slot == "Personal Resource Display" and NS and NS.Under then NS.Under.Stop(true) end
			names[#names + 1] = slot
		end
	end
	S8.touched = {}
	if #names == 0 then return end
	if not S8.On() then Out("yours now: your own health and mana bar stays where you put it, and what hangs from it stays with it. /bhud around on brings it back under your character.") return end
	table.sort(names)
	Out("yours now, the 4K layout leaves it where you put it: " .. table.concat(names, ", ") .. ". Edit Mode keeps one place for every screen, so the Mac shows it there too. /bhud reset-s8 starts over."
		.. (S8.Yours("Personal Resource Display") and " /bhud under on brings your own bar back under your feet." or ""))
end

-- the quest list. In its default Edit Mode place it hangs in the game's right-hand column, and that column is moved
function S8.PlaceTracker()
	local f = rawget(_G, "ObjectiveTrackerFrame")
	if not S8.CanPlace(f) then return end
	local y = -(S8.PolestarLoaded() and S8.TRACKER_TOP or S8.POLESTAR_TOP)
	local managed = type(f.IsInDefaultPosition) == "function" and f:IsInDefaultPosition()
	local column = managed and type(f.GetParent) == "function" and f:GetParent() or nil
	if managed and column ~= UIParent and S8.CanPlace(column) then S8.Place("quest column", column, "TOPRIGHT", -S8.MARGIN, y)
	elseif not managed then S8.Place("quest list", f, "TOPRIGHT", -S8.MARGIN, y) end
end

-- extra damage meter windows are yours to drag, and the game saves where they are. So: the place each had before this
-- screen is saved (db.s8DM, per character), it is put beside the first one once, and from then on it is yours
-- 1.25.0: and when you leave this screen, where you had it here is kept for the next time (db.s8DMHere)
function S8.MeterBeside(i) return i == 2 and "DamageMeter" or ("DamageMeterSessionWindow" .. (i - 1)) end

-- where you have the extra windows on this screen now, for the next time (nil: where this file put it)
function S8.KeepWindows()
	local mine = db and charKey and type(db.s8DM) == "table" and db.s8DM[charKey]
	if type(mine) ~= "table" then return end
	db.s8DMHere = type(db.s8DMHere) == "table" and db.s8DMHere or {}
	db.s8DMHere[charKey] = type(db.s8DMHere[charKey]) == "table" and db.s8DMHere[charKey] or {}
	for i in pairs(mine) do
		local w = rawget(_G, "DamageMeterSessionWindow" .. i)
		if S8.CanPlace(w) then
			local now = S8.Points(w)
			local p = now[1]
			db.s8DMHere[charKey][i] = p and not (p[1] == "TOPLEFT" and p[2] == S8.MeterBeside(i) and p[3] == "TOPRIGHT") and now or nil
		end
	end
end

function S8.PlaceMeterWindows(force)
	if not (db and charKey) then return end
	for i = 2, 5 do
		local w = rawget(_G, "DamageMeterSessionWindow" .. i)
		if S8.CanPlace(w) then
			db.s8DM = type(db.s8DM) == "table" and db.s8DM or {}
			db.s8DM[charKey] = type(db.s8DM[charKey]) == "table" and db.s8DM[charKey] or {}
			local mine = db.s8DM[charKey]
			local dragged = type(w.IsUserPlaced) == "function" and w:IsUserPlaced()
			if mine[i] == nil or not dragged or force then
				S8.Try("place damage meter window " .. i, function()
					local here = type(db.s8DMHere) == "table" and type(db.s8DMHere[charKey]) == "table" and db.s8DMHere[charKey][i]
					local coming = mine[i] == nil
					if coming then mine[i] = S8.Points(w) end
					S8.SetPoints(w, (coming or force) and here or { { "TOPLEFT", S8.MeterBeside(i), "TOPRIGHT", 12, 0 } })
				end)
			end
		end
	end
end

function S8.ApplyNative(force)
	if not S8.On() or S8.leaving or (db and db.s8Hold) or S8.WrongScreen() then return false end
	if InCombatLockdown() then S8.needNative = true return false end
	S8.needNative = nil
	if NS and NS.Under then NS.Under.Start() end          -- 1.30.0: your own bar, under your feet and following your zoom
	S8.Place("damage meter", rawget(_G, "DamageMeter"), "TOPLEFT", S8.MARGIN, -100)
	S8.PlaceTracker()
	S8.PlaceMeterWindows(force)
	if NS and NS.Near then NS.Near.Sync() end          -- 1.32.0: your cast bar and the swing bars, under your own bar
	S8.Hook()
	return true
end

-- the game puts its frames back when Edit Mode loads or closes and when it lays out the right-hand column
function S8.Hook()
	if S8.hooked or type(hooksecurefunc) ~= "function" then return end
	S8.hooked = true
	local function again() S8.ApplyNative() if NS and NS.Around then NS.Around.Again() end end
	-- 1.38.0: the 4K layout holds the frames, or your own bar stands under you on another screen (Around.lua), also when you have
	-- switched that off in a fight that is not over: the frames are there until it ends
	local function held() return S8.On() and not (db and db.s8Hold) or NS ~= nil and NS.Around ~= nil and (NS.Around.On() or NS.Around.running == true) end
	local em = rawget(_G, "EditModeManagerFrame")
	for _, name in ipairs({ "UpdateLayoutInfo", "ExitEditMode" }) do
		if type(em) == "table" and type(em[name]) == "function" then S8.Try("watch Edit Mode", hooksecurefunc, em, name, again) end
	end
	if type(em) == "table" and type(em.EnterEditMode) == "function" then
		S8.Try("watch Edit Mode", hooksecurefunc, em, "EnterEditMode", function() if NS and NS.Under and held() then NS.Under.Start() if NS.Near then NS.Near.Sync() end end end)
	end
	if type(em) == "table" and type(em.OnSystemPositionChange) == "function" and type(em.SaveLayouts) == "function" and type(em.RevertAllChanges) == "function" then
		S8.Try("watch Edit Mode", hooksecurefunc, em, "OnSystemPositionChange", function(_, f)
			if type(f) == "table" and held() then S8.touched[f] = true end
		end)
		S8.Try("watch Edit Mode", hooksecurefunc, em, "SaveLayouts", function() S8.Try("your Edit Mode places", S8.EditSaved) end)
		S8.Try("watch Edit Mode", hooksecurefunc, em, "RevertAllChanges", function() S8.touched = {} again() end)      -- leaving without saving too
	end
	local dm = rawget(_G, "DamageMeter")
	if type(dm) == "table" and type(dm.SetupSessionWindow) == "function" then S8.Try("watch the damage meter", hooksecurefunc, dm, "SetupSessionWindow", again) end
	if type(rawget(_G, "ManageFramePositions")) == "function" then
		S8.Try("watch the right-hand column", hooksecurefunc, "ManageFramePositions", function()
			if not S8.On() or S8.leaving or (db and db.s8Hold) or S8.WrongScreen() then return end
			if InCombatLockdown() then S8.needNative = true return end
			S8.PlaceTracker()
		end)
	end
end

function S8.RestoreNative()
	local done = false
	S8.leaving = true        -- the profile is still this screen's while its frames go back: the watchers below stay out of it
	for slot, o in pairs(S8.orig) do
		if S8.Try("put back " .. slot, S8.SetPoints, o.frame, o.points) then done = true end
	end
	if NS and NS.Under and NS.Under.Stop() then done = true end
	if S8.orig["quest column"] and type(rawget(_G, "ManageFramePositions")) == "function" then S8.Try("right-hand column", ManageFramePositions) end
	S8.orig = {}
	local mine = db and charKey and type(db.s8DM) == "table" and db.s8DM[charKey]
	if type(mine) == "table" then
		S8.KeepWindows()
		for i, points in pairs(mine) do
			local w = rawget(_G, "DamageMeterSessionWindow" .. i)
			if S8.CanPlace(w) and #points > 0 and S8.Try("put back damage meter window " .. i, S8.SetPoints, w, points) then done = true end
		end
		db.s8DM[charKey] = nil
	end
	S8.leaving = nil
	return done
end

---- Polestar and the gold plan: the place each had before this screen, and the place you gave it on this screen, are both kept ----

-- Polestar pins its window from its own setting ui.pos (left edge and top, in the window's scale, from the screen's
-- bottom left) at every zone and setting change, so the place is given there and not to the frame
function S8.PolestarSpot(ps)
	local scale, width = tonumber(ps.Get("ui.scale")) or 1, tonumber(ps.Get("ui.width")) or 300
	local w, h = tonumber(UIParent:GetWidth()) or 0, tonumber(UIParent:GetHeight()) or 0
	if w < 1000 or h < 600 then w, h = 2560, 1440 end
	local top = h - S8.POLESTAR_TOP
	if ps.Get("ui.growUp") then top = top - (S8.TRACKER_TOP - S8.POLESTAR_TOP - 12) end      -- then ui.pos is its bottom
	return { math.floor((w - S8.MARGIN) / scale - width + 0.5), math.floor(top / scale + 0.5) }
end

function S8.Pair(p) return type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" and { p[1], p[2] } or nil end

-- the place you gave Polestar, or the gold plan, on this screen; nil when it stands where the layout put it. Data from 1.23.x
-- holds no record of what was written: it left Polestar's place empty, and put the plan at S8.OLD_PLAN
function S8.HandPolestar(ps)
	local cur, wrote = S8.Pair(ps.Get("ui.pos")), S8.Pair(db.s8PolestarWrote)
	return cur and not (wrote and S8.Same(cur[1], wrote[1]) and S8.Same(cur[2], wrote[2])) and cur or nil
end

function S8.HandPlan()
	local p = type(db.plan) == "table" and type(db.plan.point) == "table" and db.plan.point[1] and db.plan.point or nil
	if not p or table.concat(p, ",") == table.concat(type(db.s8PlanWrote) == "table" and db.s8PlanWrote or S8.OLD_PLAN, ",") then return nil end
	return { p[1], p[2], p[3], p[4] }
end

function S8.PlacePolestar(force)
	local ps = S8.PolestarLoaded()
	if not (ps and db) then return end
	S8.Try("place Polestar", function()
		local cur, wrote = S8.Pair(ps.Get("ui.pos")), S8.Pair(db.s8PolestarWrote)
		local entering = db.s8PrevPolestarPos == nil
		-- 1.23.x left ui.pos empty, so without a record of ours a place in it is one you gave it
		local byHand = not entering and cur and not (wrote and S8.Same(cur[1], wrote[1]) and S8.Same(cur[2], wrote[2]))
		if entering then db.s8PrevPolestarPos = cur or false end
		if entering and S8.Pair(db.s8PolestarPos) and not force then ps.Set("ui.pos", S8.Pair(db.s8PolestarPos)) return end
		if byHand and not force then return end
		-- worked out again at every login: /bhud s8 runs before the reload that gives this screen its 2560 x 1440 canvas
		local spot = S8.PolestarSpot(ps)
		if cur and S8.Same(cur[1], spot[1]) and S8.Same(cur[2], spot[2]) then db.s8PolestarWrote = spot return end
		db.s8PolestarWrote = { spot[1], spot[2] }
		ps.Set("ui.pos", spot)
	end)
end

function S8.PlacePlan(relayout, force)
	if not (db and NS and NS.Plan and type(NS.Plan.Reposition) == "function") then return end
	S8.Try("place the gold plan", function()
		local p = type(db.plan) == "table" and type(db.plan.point) == "table" and db.plan.point[1] and db.plan.point or nil
		local cur = p and { p[1], p[2], p[3], p[4] } or nil
		local entering = db.s8PrevPlanPos == nil
		if entering then db.s8PrevPlanPos = cur or false end
		if entering and type(db.s8PlanPos) == "table" and not force then NS.Plan.Reposition(db.s8PlanPos) return end
		if not entering and not relayout then return end
		if not entering and not force and cur and table.concat(cur, ",") ~= table.concat(type(db.s8PlanWrote) == "table" and db.s8PlanWrote or S8.OLD_PLAN, ",") then return end
		db.s8PlanWrote = { S8.PLAN_POINT[1], S8.PLAN_POINT[2], S8.PLAN_POINT[3], S8.PLAN_POINT[4] }
		NS.Plan.Reposition(S8.PLAN_POINT)
	end)
end

-- 1.23.1: seat the chat windows and their edit boxes in ElvUI's two panels after the panels moved
function S8.SnapChats(E)
	if not (E and type(E.GetModule) == "function") then return end
	local okL, LO = pcall(E.GetModule, E, "Layout", true)
	if okL and type(LO) == "table" and type(LO.RepositionChatDataPanels) == "function" then S8.Try("chat text panels", LO.RepositionChatDataPanels, LO) end
	local okC, CH = pcall(E.GetModule, E, "Chat", true)
	if okC and type(CH) == "table" then
		if type(CH.PositionChats) == "function" then S8.Try("chat windows", CH.PositionChats, CH) end
		if type(CH.UpdateEditboxAnchors) == "function" then S8.Try("chat edit boxes", CH.UpdateEditboxAnchors, CH) end
	end
end

-- the scale in ElvUI's settings, on the screen now, without a reload: ElvUI's own call for a changed scale (its pixel size, then
-- the interface's scale and size), or the older one where that is missing
function S8.ScaleNow(E)
	if type(E.PixelScaleChanged) == "function" then return (S8.Try("ElvUI scale", E.PixelScaleChanged, E)) end
	if type(E.UIScale) == "function" then return (S8.Try("ElvUI scale", E.UIScale, E)) end
	return false
end

function S8.Refresh(E)
	if type(E.UIScale) == "function" then S8.Try("ElvUI scale", E.UIScale, E) end
	if type(E.SetMoversClampedToScreen) == "function" then S8.Try("ElvUI mover clamp", E.SetMoversClampedToScreen, E, false) end
	if type(E.SetMoversPositions) == "function" then S8.Try("ElvUI movers", E.SetMoversPositions, E) end
	if type(E.StaggeredUpdateAll) == "function" then S8.Try("ElvUI update", E.StaggeredUpdateAll, E)
	elseif type(E.UpdateAll) == "function" then S8.Try("ElvUI update", E.UpdateAll, E, true) end
	S8.SnapChats(E)
	if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
		C_Timer.After(0.4, function()
			if not S8.On() then return end
			if InCombatLockdown() then S8.needSnap = true else S8.SnapChats(E) end
		end)
	end
end

---- 1.25.0: the guards of the commands that sit on one key (/bhud s8, /bhud auto, and the two ways back) ----

-- a cast or a channel of yours is running; its values may be secret, so only whether there is one is asked
function S8.Casting()
	for _, name in ipairs({ "UnitCastingInfo", "UnitChannelInfo" }) do
		local fn = rawget(_G, name)
		if type(fn) == "function" then
			local ok, v = pcall(fn, "player")
			if ok and type(v) ~= "nil" then return true end
		end
	end
	return false
end

-- why a screen command cannot run right now, in words; nil when it can
function S8.Blocked()
	local name, E = ElvProfile()
	if S8.loading then return "the game is still loading" end
	if InCombatLockdown() then return "you are in a fight" end
	if S8.Casting() then return "you are casting" end
	if type(E) ~= "table" then return "ElvUI is not loaded (tick it in the AddOns list)" end
	if type(E.data) ~= "table" or type(E.data.SetProfile) ~= "function" or (type(E.Initialize) == "function" and not E.Initialized) then return "ElvUI has not finished loading" end
	if type(ElvDB) ~= "table" or type(ElvDB.profiles) ~= "table" or type(name) ~= "string" then return "ElvUI's saved profiles cannot be read" end
	return nil
end

-- ElvUI, or nothing after one line that says why nothing changed
function S8.Ready(command)
	local why = S8.Blocked()
	if why then
		S8.press = nil                       -- a refused press is no press: the next one counts at once
		local text, now, last = command .. ": nothing changed, " .. why .. ". Do it again when that is over.", type(GetTime) == "function" and GetTime() or 0, S8.refused
		if not (last and last[1] == text and now - last[2] < 1) then S8.refused = { text, now } Out(text) end      -- a held key says it once a second
		return nil
	end
	S8.refused = nil
	return (select(2, ElvProfile()))
end

-- width and height when the screen is known and is not this one, unless you asked for the layout on it (/bhud s8 force)
function S8.WrongScreen()
	if (db and db.s8Any) or type(GetPhysicalScreenSize) ~= "function" or not S8.Detect then return nil end
	local ok, w, h = pcall(GetPhysicalScreenSize)
	local kind = ok and S8.Detect(w, h)
	if kind and kind ~= "s8" then return w, h end
	return nil
end

-- where /bhud back goes: the profile this character was on before the last switch, with its scale
function S8.BackTo()
	local b = db and charKey and type(db.back) == "table" and db.back[charKey]
	if type(b) == "table" and type(b.profile) == "string" and HasProfile(b.profile) and b.profile ~= (ElvProfile()) then return b.profile, tonumber(b.scale) end
	return nil
end

-- the way back, for the end of a line
function S8.WayBack()
	local out = {}
	if S8.On() and not (db and db.s8Hold) then
		if HasProfile(S8.LAST) then out[1] = "/bhud s8 undo puts back how this screen was before the rebuild"
		elseif HasProfile(S8.BEFORE) then out[1] = "/bhud s8 undo puts back how this screen was before" end
	end
	if S8.On() and db and db.s8Hold then out[1] = "/bhud s8 redo puts the 4K layout on again" end
	local back = S8.BackTo()
	if back then out[#out + 1] = "/bhud back returns to " .. back end
	return #out > 0 and (table.concat(out, ", ") .. ".") or S8.On() and "/bhud mac goes to the Mac's layout." or "/bhud revert undoes everything."
end

-- chat is wiped by a reload: a line that comes just before one is said after it
function S8.Say(text, reloading)
	if reloading and db then db.note = (type(db.note) == "string" and db.note .. " Then: " or "") .. text else Out(text) end
end

function S8.Reload() if ReloadUI then ReloadUI() elseif C_UI and C_UI.Reload then C_UI.Reload() end end

---- 1.35.0: the two side action bars, level with the middle one: two places of ElvUI's saved layout ----

-- the last number of a place ("BOTTOMLEFT,ElvUIParent,BOTTOM,154,46")
function S8.HeightOf(place) return type(place) == "string" and tonumber(place:match(",(%-?[%d%.]+)$")) or nil end

-- S8.Follow moved a side bar. The first rise is the levelling: where the bar stood is kept as it was written, for /bhud s8 level off.
-- A later change (another button size) keeps that and only notes where the bar stands now
function S8.Keep(name, was, now)
	if not db or db.s8LevelOff then return end
	local rec = type(db.s8Level) == "table" and db.s8Level or { was = {}, now = {} }
	if rec.was[name] and rec.now[name] == was then rec.now[name] = now return end
	local a, b = S8.HeightOf(was), S8.HeightOf(now)
	if not (a and b and b > a) then return end
	rec.was[name], rec.now[name] = was, now
	db.s8Level = rec
	if not db.s8LevelTold then S8.raised = true end
end

-- once, after the login that did it
function S8.TellLevel()
	if not S8.raised then return end
	S8.raised = nil
	if not db then return end
	db.s8LevelTold = true
	local rec = type(db.s8Level) == "table" and db.s8Level.now or {}
	local left, right = rec.ElvAB_3 ~= nil, rec.ElvAB_2 ~= nil
	Out((left and right and "the two side action bars stand" or (left and "the left" or "the right") .. " side action bar stands")
		.. " level with the middle one now. /bhud s8 level off puts " .. (left and right and "them" or "it") .. " back where " .. (left and right and "they were." or "it was."))
end

-- the lowest edge of a bar's buttons on the screen now, in ElvUI's units
function S8.Lowest(bar)
	local low
	for i = 1, 12 do
		local b = _G["ElvUI_Bar" .. bar .. "Button" .. i]
		if type(b) == "table" and type(b.GetBottom) == "function" and (type(b.IsShown) ~= "function" or b:IsShown()) then
			local y = b:GetBottom()
			if type(y) == "number" and (not low or y < low) then low = y end
		end
	end
	return low
end

-- what is so now: read off the screen where the game lets it be read, so the line is no promise
function S8.LevelLine()
	local text = "side action bars: " .. (db and db.s8LevelOff and "where they were before 1.35.0 (/bhud s8 level on puts them level with the middle one)" or "level with the middle one (/bhud s8 level off puts them back)")
	local ok, mid, left, right = pcall(function() return S8.Lowest(1), S8.Lowest(3), S8.Lowest(2) end)
	if ok and mid then
		local _, E = ElvProfile()
		local px = type(E) == "table" and tonumber(E.mult) or 1
		local function off(y) return y and ("%+.1f"):format((y - mid) / (px > 0 and px or 1)):gsub("^[%+%-]0%.0$", "0") or "not shown" end
		text = text .. "; on the screen, in pixels from it: left " .. off(left) .. ", right " .. off(right)
	end
	return text .. "."
end

-- /bhud s8 level, level on, level off
function S8.LevelCommand(arg)
	if arg ~= "on" and arg ~= "off" then
		if arg ~= "" then Out("usage: /bhud s8 level  |  /bhud s8 level off  |  /bhud s8 level on") return end
		Out(S8.On() and S8.LevelLine() or "side action bars: this is for " .. S8_PROFILE .. " only, this character is on " .. tostring((ElvProfile())) .. ".")
		return
	end
	local command, off = "/bhud s8 level " .. arg, arg == "off"
	local E = S8.Ready(command)
	if not (E and db) then return end
	if not S8.On() then Out(command .. ": nothing changed, this character is on " .. tostring((ElvProfile())) .. ", not on " .. S8_PROFILE .. ". " .. S8.WayBack()) return end
	if db.s8Hold then Out(command .. ": nothing changed, the 4K layout is undone on this screen. /bhud s8 redo puts it on again.") return end
	if S8.WrongScreen() then Out(command .. ": nothing changed, this is another screen.") return end
	local movers = type(E.db) == "table" and type(E.db.movers) == "table" and E.db.movers or nil
	if not (movers and type(db.s8Wrote) == "table" and type(db.s8Wrote.movers) == "table") then Out(command .. ": nothing changed, the 4K layout is not written here yet. /bhud s8 writes it.") return end
	local before = { ElvAB_3 = movers.ElvAB_3, ElvAB_2 = movers.ElvAB_2 }
	db.s8LevelOff = off or nil
	local rec = type(db.s8Level) == "table" and db.s8Level or nil
	if off and rec then          -- the very places that were kept, for a bar you haven't moved since
		for name in pairs(S8.SIDES) do
			if rec.was[name] and movers[name] == rec.now[name] then movers[name] = rec.was[name] db.s8Wrote.movers[name] = rec.was[name] end
		end
	end
	S8.Follow(E)
	S8.raised = nil
	db.s8LevelTold = true
	local n = 0
	for name, was in pairs(before) do if movers[name] ~= was then n = n + 1 end end
	if n > 0 and type(E.SetMoversPositions) == "function" then S8.Try("ElvUI movers", E.SetMoversPositions, E) end
	if n == 0 then Out(command .. ": nothing to move" .. (off and ", they stand where they were" or "") .. " (a bar you moved yourself stays where you put it).")
	elseif off then Out((n == 2 and "the two side action bars are" or "one side action bar is") .. " back where " .. (n == 2 and "they were" or "it was") .. ". /bhud s8 level on puts " .. (n == 2 and "them" or "it") .. " level with the middle one again.")
	else Out((n == 2 and "the two side action bars stand" or "one side action bar stands") .. " level with the middle one. /bhud s8 level off puts " .. (n == 2 and "them" or "it") .. " back.") end
	S8.TellFaults()
end

-- 1.26.0: the bars' size was changed since the layout was written: what stands round them follows, except what you moved
function S8.Follow(E)
	local w = db and db.s8Wrote
	if type(w) ~= "table" or type(w.movers) ~= "table" or type(E.db) ~= "table" or type(E.db.movers) ~= "table" then return 0 end
	local n = 0
	for name, place in pairs(S8.Places(E)) do
		local was = w.movers[name]
		if was ~= nil and was ~= place then
			if E.db.movers[name] == was then
				E.db.movers[name] = place
				n = n + 1
				if S8.SIDES[name] then S8.Keep(name, was, place) end
			end
			w.movers[name] = place
		end
	end
	if n > 0 and type(E.SetMoversPositions) == "function" then S8.Try("ElvUI movers", E.SetMoversPositions, E) end
	return n
end

---- 1.26.0: three things of this screen that are no place and no size of an ElvUI profile ----

-- the coordinates panel (yours, "Coords") is 88 wide and shows "45.43 | 3..." at this text size. Its width is one setting for every
-- screen, so it is made wide enough on the screen only, and not in ElvUI's settings
S8.COORDS = 132
function S8.WidenCoords(E)
	local ok, DT = false, nil
	if type(E.GetModule) == "function" then ok, DT = pcall(E.GetModule, E, "DataTexts", true) end
	if not ok or type(DT) ~= "table" or type(DT.PanelPool) ~= "table" or type(DT.PanelPool.InUse) ~= "table" then return false end
	local p = DT.PanelPool.InUse.Coords
	if type(p) ~= "table" or type(p.GetWidth) ~= "function" or type(p.SetSize) ~= "function" then return false end
	local on = S8.On() and not (db and db.s8Hold) and not S8.WrongScreen()
	local own = type(p.db) == "table" and tonumber(p.db.width) or nil
	if own and InCombatLockdown() ~= true then
		local want, now = on and math.max(own, S8.COORDS) or own, tonumber(p:GetWidth()) or own
		if math.abs(now - want) > 0.5 then
			S8.Try("coordinates panel", function()
				p:SetSize(want, tonumber(p.db.height) or p:GetHeight())
				if type(DT.PanelSizeChanged) == "function" then DT.PanelSizeChanged(p) end      -- the text's own box follows
			end)
		end
	end
	if on and not S8.coordsHook and type(DT.UpdatePanelAttributes) == "function" and type(hooksecurefunc) == "function" then
		S8.coordsHook = true
		hooksecurefunc(DT, "UpdatePanelAttributes", function(_, name) if name == "Coords" then S8.WidenCoords(E) end end)
	end
	return true
end

-- Polestar: with /bhud polestar slim its list is 60% solid while the mouse is elsewhere, grey on dark grass at 4K, and its target
-- button (the rare "Barak Kodobane" box) floats alone. Here the list is 95% solid and the button docks in the guide window's bottom
-- row, both through Polestar's own settings; what they were comes back when you leave, unless you changed them since
S8.DRESS = { { "guideWindow.idleAlpha", 0.95, only = 0.6 }, { "qol.buttonDock", true } }
function S8.DressPolestar()
	local ps = S8.PolestarLoaded()
	if not (ps and db) or InCombatLockdown() then return end
	S8.Try("Polestar's look", function()
		db.s8Dress = type(db.s8Dress) == "table" and db.s8Dress or {}
		for _, row in ipairs(S8.DRESS) do
			local key, want, mine = row[1], row[2], db.s8Dress[row[1]]
			local cur = ps.Get(key)
			if cur ~= nil and cur ~= want and (row.only ~= nil and S8.Same(cur, row.only) or row.only == nil and mine == nil) then
				db.s8Dress[key] = { was = cur }
				ps.Set(key, want)
			end
		end
	end)
end

function S8.UndressPolestar()
	local ps = S8.PolestarLoaded()
	if not (ps and db and type(db.s8Dress) == "table") then return false end
	S8.Try("put back Polestar's look", function()
		for _, row in ipairs(S8.DRESS) do
			local mine = db.s8Dress[row[1]]
			if type(mine) == "table" and mine.was ~= nil and S8.Same(ps.Get(row[1]), row[2]) then ps.Set(row[1], mine.was) end
		end
		db.s8Dress = nil
	end)
	return true
end

function S8.Extras(E)
	S8.WidenCoords(E)
	S8.DressPolestar()
	S8.Sized()
end

-- the gold plan's text and the swing bars have a size and a place of their own on this screen
function S8.Sized()
	if NS and NS.Plan and type(NS.Plan.Resize) == "function" then S8.Try("gold plan's text size", NS.Plan.Resize) end
	if NS and NS.Near then S8.Try("the place of your cast bar and swing bars", NS.Near.Sync)
	elseif NS and NS.Swing and type(NS.Swing.Place) == "function" then S8.Try("swing bars' place", NS.Swing.Place) end
end

-- Returns applied (the layout was written now), places written, healed (the two screen flags were on), changes of yours
-- kept, and why nothing was written when something stood in the way ("combat", "screen", "hold", "copy: ...", "write")
function S8.Apply(force)
	local prof, E = ElvProfile()
	if prof ~= S8_PROFILE then return false, 0, false, 0, "profile" end
	if InCombatLockdown() then S8.needLayout = (force or S8.needLayout == "force") and "force" or "layout" return false, 0, false, 0, "combat" end
	S8.needLayout = nil
	if type(E.Initialize) == "function" and not E.Initialized then return false, 0, false, 0, "ElvUI" end
	if S8.WrongScreen() then return false, 0, false, 0, "screen" end
	if force and db then db.s8Hold = nil end
	if db and db.s8Hold then return false, 0, S8.HealMonitorFlags(E), 0, "hold" end
	local relayout, count, kept, why = force or not db or db.s8LayoutVer ~= S8.LAYOUT, 0, 0, nil
	if relayout then
		local svp = type(ElvDB) == "table" and type(ElvDB.profiles) == "table" and type(ElvDB.profiles[S8_PROFILE]) == "table" and ElvDB.profiles[S8_PROFILE] or nil
		local edb = type(E.db) == "table" and E.db or nil
		if not (svp or edb) then return false, 0, false, 0, "profile" end
		local record = not force and S8.Record(svp or edb) or nil
		-- the copy comes first, before anything at all changes. A copy from before an earlier layout stays the copy
		if not S8.fresh and not (record and HasProfile(S8.BEFORE)) then
			local slot = HasProfile(S8.BEFORE) and S8.LAST or S8.BEFORE
			local ok, err = S8.KeepCopy(E, slot)
			if not ok then return false, 0, false, 0, "copy: " .. tostring(err) end
			if slot == S8.LAST and db then db.s8Last = { hold = true } end
		end
		local okR, will = S8.Try("work out the places", S8.NewRecord, E)      -- before anything is written
		if not okR then S8.fresh = nil return false, 0, false, 0, "write" end
		count, kept = S8.WriteWhole((edb and svp and svp ~= edb) and { edb, svp } or { edb or svp }, record)
		if not count then S8.fresh = nil return false, 0, false, 0, "write" end
		S8.Remember(will)
		S8.Try("the places round your bars", S8.Follow, E)      -- the class bar has this layout's width only now
	else
		local movers = E.db and S8.Matches(E.db, S8.NewRecord(E)) or 1
		if movers == 0 then why = "gone" else S8.Try("the places round your bars", S8.Follow, E) end
	end
	S8.fresh = nil
	local healed = S8.HealMonitorFlags(E)
	if relayout then S8.Refresh(E) end
	S8.Extras(E)
	S8.PlacePolestar(force)
	S8.PlacePlan(relayout, force)
	S8.ApplyNative(force)
	return relayout, count, healed, kept, why
end

-- what S8.Apply did, in one line, without the way back; nil when there was nothing to do
function S8.Told(applied, count, healed, kept, why)
	if applied then
		return ("ViewFinity S8 4K layout applied (%d places on a 2560x1440 canvas%s%s). Move anything you like, it stays."):format(
			count, kept > 0 and (", " .. kept .. " changed by you and kept") or "", healed and ", ElvUI Multi-Monitor/Ultrawide disabled" or "")
	end
	local flags = healed and " ElvUI Multi-Monitor/Ultrawide disabled: on a screen 3840 wide it squeezes the interface into the middle." or ""
	if why == "hold" then return "the 4K layout is undone on this screen and stays so." .. flags
	elseif why == "gone" then return "nothing changed, Bonhomme-S8 no longer holds the 4K layout (reset or replaced in ElvUI)." .. flags .. " /bhud reset-s8 writes it again."
	elseif why == "write" then return "the 4K layout could not be written and was taken back whole: nothing changed."
	elseif why and why:sub(1, 5) == "copy:" then return "the 4K layout was not written, because " .. why:sub(7) .. ": nothing changed."
	elseif healed then return "ViewFinity S8:" .. flags end
	return nil
end

function S8.TellFaults()
	S8.TellLevel()
	if not S8.unsaid then return end
	S8.unsaid = nil
	Out("ViewFinity S8 layout: " .. #S8.faults .. " step" .. (#S8.faults == 1 and "" or "s") .. " failed, last one " .. S8.faults[#S8.faults] .. ". /bhud check lists them.")
end

-- a login, or the end of a fight: one line when something was done or stands in the way, nothing otherwise
function S8.Announce(applied, count, healed, kept, why)
	local text = why ~= "hold" and S8.Told(applied, count, healed, kept, why) or nil
	if text then Out(text .. " " .. S8.WayBack()) end
	S8.TellFaults()
end

-- leaving this screen: every frame, Polestar, the gold plan and ElvUI's two screen flags go back to what they were
function S8.Restore(all)
	if InCombatLockdown() then return false end
	local restored = false
	local ps = S8.PolestarLoaded()
	if db and db.s8PrevPolestarPos ~= nil and ps then
		S8.Try("put back Polestar", function()
			db.s8PolestarPos = S8.HandPolestar(ps)
			ps.Set("ui.pos", S8.Pair(db.s8PrevPolestarPos))
			db.s8PrevPolestarPos = nil
		end)
		restored = true
	end
	if db and db.s8PrevPlanPos ~= nil and NS and NS.Plan and type(NS.Plan.Reposition) == "function" then
		S8.Try("put back the gold plan", function()
			db.s8PlanPos = S8.HandPlan()
			NS.Plan.Reposition(type(db.s8PrevPlanPos) == "table" and db.s8PrevPlanPos or nil)
			db.s8PrevPlanPos = nil
		end)
		restored = true
	end
	if S8.RestoreNative() then restored = true end
	S8.UndressPolestar()
	local _, E = ElvProfile()
	if type(E) == "table" then S8.WidenCoords(E) end
	S8.leaving = true          -- 1.32.0: still this screen's profile on /bhud revert, and nothing is to be placed for it any more
	S8.Sized()
	S8.leaving = nil
	-- 1.26.0: ElvUI's two flags go back when the SCREEN is another one (or for /bhud revert): on this one they squeeze any profile
	if (all or not S8.Here()) and S8.RestoreMonitorFlags(E) then restored = true end
	return restored
end

-- everything beside the ElvUI profile that makes up this screen: what the layout wrote, what is yours, and where you have
-- Polestar, the gold plan and the extra damage meter windows (nil: where the layout puts them)
function S8.State()
	local ps = S8.PolestarLoaded()
	S8.KeepWindows()
	local st = { ver = db.s8LayoutVer, wrote = db.s8Wrote, hold = db.s8Hold, free = db.s8Free, pos = S8.Pair(db.s8PolestarPos), plan = db.s8PlanPos,
		posWrote = db.s8PolestarWrote, planWrote = db.s8PlanWrote, who = charKey, windows = charKey and type(db.s8DMHere) == "table" and db.s8DMHere[charKey] or nil,
		scale = type(db.scales) == "table" and tonumber(db.scales[S8_PROFILE]) or SCREEN_SCALE[S8_PROFILE] }
	if db.s8PrevPolestarPos ~= nil then
		st.pos = ps and S8.HandPolestar(ps) or nil
		st.posUnknown = not ps or nil        -- Polestar is not loaded: its place cannot be read, so it is not touched later either
	end
	if db.s8PrevPlanPos ~= nil then st.plan = S8.HandPlan() end
	if S8.On() and db.scaleOwner == S8_PROFILE then st.scale = GlobalScale() or st.scale end
	return S8.Copy(st)
end

-- the opposite, after the profile itself was put back. Ends in the layout's own look at the screen (S8.Apply)
function S8.SetState(st)
	st = S8.Copy(S8.Fit(st, S8.STATE))
	if st.scale then
		db.scales = type(db.scales) == "table" and db.scales or {}
		db.scales[S8_PROFILE] = st.scale
	end
	db.s8LayoutVer, db.s8Wrote, db.s8Hold, db.s8Free = st.ver, st.wrote, st.hold, st.free
	if db.s8Hold then                        -- the frames of before the layout
		local flags = db.s8Monitor
		db.s8Monitor = nil
		S8.Restore()
		db.s8Monitor, db.s8PolestarPos, db.s8PlanPos = flags, st.pos, st.plan
		return S8.Apply()
	end
	db.s8PolestarWrote, db.s8PlanWrote = st.posWrote, st.planWrote
	local ps = S8.PolestarLoaded()
	if st.posUnknown then S8.PlacePolestar()
	elseif db.s8PrevPolestarPos == nil then db.s8PolestarPos = st.pos
	elseif st.pos and ps then S8.Try("put back Polestar", ps.Set, "ui.pos", st.pos)
	else S8.PlacePolestar(true) end
	if db.s8PrevPlanPos == nil then db.s8PlanPos = st.plan
	elseif st.plan and NS and NS.Plan and type(NS.Plan.Reposition) == "function" then S8.Try("put back the gold plan", NS.Plan.Reposition, st.plan)
	else S8.PlacePlan(true, true) end
	for slot, o in pairs(S8.orig) do         -- a frame of the game that is yours again stands where Edit Mode has it
		if S8.Yours(slot) then S8.Try("put back " .. slot, S8.SetPoints, o.frame, o.points) S8.orig[slot] = nil end
	end
	if S8.Yours("Personal Resource Display") and NS and NS.Under then NS.Under.Stop() end
	if charKey and st.who == charKey then    -- the extra meter windows are each character's own: another one's stay
		db.s8DMHere = type(db.s8DMHere) == "table" and db.s8DMHere or {}
		db.s8DMHere[charKey] = st.windows
		if type(db.s8DM) == "table" and db.s8DM[charKey] and not S8.WrongScreen() then S8.PlaceMeterWindows(true) end
	end
	return S8.Apply()
end

-- what an undo took off is kept too, as an ElvUI profile, so that an undo by accident loses nothing: /bhud s8 redo
S8.UNDONE = S8_PROFILE .. "-Undone"
function S8.FreeName()
	local name, n = S8.UNDONE, 1
	while HasProfile(name) do n = n + 1 name = S8.UNDONE .. "-" .. n end
	return name
end

-- the list without the ones that were deleted in ElvUI. Nothing you moved is ever dropped here: past five, only bare layouts are
function S8.Undone()
	local list = type(db.s8Undone) == "table" and db.s8Undone or {}
	for i = #list, 1, -1 do if type(ElvDB.profiles[list[i].name]) ~= "table" then table.remove(list, i) end end
	local i = 1
	while #list > 5 and i < #list do
		local u, prof = list[i], ElvDB.profiles[list[i].name]
		local st, bare = u.state, S8.Arrived({ movers = type(u.state.wrote) == "table" and u.state.wrote.movers or S8.MOVERS }, { movers = type(prof.movers) == "table" and prof.movers or {} }, true)
		for _, kv in ipairs(S8.VALUES) do if S8.Read(prof, kv[1]) ~= nil and not S8.Same(S8.Read(prof, kv[1]), kv[2]) then bare = false end end
		if bare and not (st.pos or st.posUnknown or st.plan or st.hold) and not (type(st.free) == "table" and next(st.free)) and not (type(st.windows) == "table" and next(st.windows)) then
			ElvDB.profiles[u.name] = nil
			table.remove(list, i)
		else i = i + 1 end
	end
	db.s8Undone = list
	return list
end

-- the newest one, its number, and where this screen as it is now can be kept meanwhile: as the original when it is that, else as
-- the state before the last rebuild. No third answer: that place is taken, and an undo frees it
function S8.TopUndone()
	local list = S8.Undone()
	if #list == 0 then return nil end
	return list[#list], #list, db.s8Hold and not HasProfile(S8.BEFORE) and S8.BEFORE or not HasProfile(S8.LAST) and S8.LAST or nil
end

-- /bhud s8 undo: Bonhomme-S8 as it was before the last rebuild when there was one, else as it was before the layout. The
-- two ElvUI screen flags stay off while you are on this screen, because with them on nothing on it is usable.
function S8.Undo()
	local command = "/bhud s8 undo"
	local E = S8.Ready(command)
	if not E then return end
	if not S8.On() then Out(command .. ": nothing changed, this character is on " .. tostring((ElvProfile())) .. ", not on " .. S8_PROFILE .. ". " .. S8.WayBack()) return end
	local slot = HasProfile(S8.LAST) and S8.LAST or HasProfile(S8.BEFORE) and S8.BEFORE or nil
	if not slot then
		Out(command .. (db.s8Hold and ": the layout is undone already, nothing changed. " or ": nothing to undo, the 4K layout has not replaced anything. ") .. S8.WayBack())
		return
	end
	if type(ElvDB.profiles[slot]) ~= "table" or type(E.data.CopyProfile) ~= "function" then Out(command .. ": nothing changed, the kept copy " .. slot .. " cannot be read.") return end
	-- what is on the screen now is kept first, with all you moved
	local list, name, state = S8.Undone(), S8.FreeName(), S8.State()
	local kept, err = S8.KeepCopy(E, name)
	if not kept then Out(command .. ": nothing changed, because " .. tostring(err) .. ".") return end
	local ok, asItWas = S8.PutProfile(E, slot, name)
	if not ok then
		if asItWas then ElvDB.profiles[name] = nil end
		Out(command .. " did not work" .. (asItWas and ": nothing changed, and the kept copy is still there (" .. slot .. ")." or ". What was on this screen is in the ElvUI profile " .. name .. ", the kept copy in " .. slot .. "."))
		S8.TellFaults()
		return
	end
	ElvDB.profiles[slot] = nil               -- its content is this screen's profile again
	list[#list + 1] = { name = name, from = slot, state = state }
	local was = slot == S8.LAST and type(db.s8Last) == "table" and db.s8Last or { hold = true }
	if slot == S8.LAST then db.s8Last = nil end
	S8.SetState(was)
	S8.SnapChats(E)
	local text = db.s8Hold and "this screen is back to how it was before the 4K layout, and stays so. /bhud s8 redo puts the layout on again, with all you had moved on it."
		or "this screen is back to how it was before the rebuild, your own moves included. /bhud s8 redo takes that back. " .. S8.WayBack()
	S8.TellFaults()
	-- a scale of your own came back with it
	local want, have = tonumber(db.scales and db.scales[S8_PROFILE]), GlobalScale()
	if want and have and was.scale and db.scaleOwner == S8_PROFILE and math.abs(have - want) > 0.0005 and not S8.WrongScreen() and SetGlobalScale(want) then
		Out("reloading the interface for the new scale (type /reload if it does not by itself)")
		S8.Say(text, true)
		S8.Reload()
		return
	end
	Out(text)
end

-- /bhud s8 redo, once this screen's profile is the one in use: what the last undo took off, or the bare layout. One line
function S8.Redo(E)
	local u, at, slot = S8.TopUndone()
	if u and slot then
		local state = S8.State()
		local kept, err = S8.KeepCopy(E, slot)
		if not kept then return "it was not put back, because " .. tostring(err) .. ": nothing changed." end
		local ok, asItWas = S8.PutProfile(E, u.name, slot)
		if not ok then
			if asItWas then ElvDB.profiles[slot] = nil return "it could not be put back: nothing changed, and it is still kept (" .. u.name .. ")." end
			return "it could not be put back. What was on this screen is in the ElvUI profile " .. slot .. "."
		end
		ElvDB.profiles[u.name] = nil
		table.remove(db.s8Undone, at)
		if slot == S8.LAST then db.s8Last = state end
		local text = S8.Told(S8.SetState(u.state))
		S8.SnapChats(E)
		text = text and not db.s8Hold and " " .. text or ""
		if u.from == S8.LAST then return "the rebuild that you had undone is on again; how it was a moment ago is kept." .. text end
		return "the 4K layout is on again, with all you had moved on it." .. text
	end
	if db.s8Hold and not u then
		db.s8Hold = nil
		local r = { S8.Apply() }
		if not r[1] and r[5] then db.s8Hold = true end      -- nothing was written, so it is still undone
		return S8.Told(unpack(r, 1, 5))
	end
	local text = S8.Told(S8.Apply()) or "the 4K layout is on."
	return text .. (u and " What you undid last is kept as the ElvUI profile " .. u.name .. ": /bhud s8 undo first, then redo." or " Nothing was undone, so there is nothing to put back.")
end

-- t without the entries that are not in their shape
function S8.Fit(t, shapes)
	local out = {}
	for key, fits in pairs(shapes) do if type(t) == "table" and t[key] ~= nil and fits(t[key]) then out[key] = t[key] end end
	return out
end

-- what is saved for this screen, checked when it is read: an entry that is not in its shape is dropped, never used
function S8.CheckSaved()
	local function pair(v) return S8.Pair(v) ~= nil end
	local function place(v) return type(v) == "table" and type(v[1]) == "string" and type(v[2]) == "string" and type(v[3]) == "number" and type(v[4]) == "number" end
	local function isTable(v) return type(v) == "table" end
	local function windowPlaces(v)
		if type(v) ~= "table" then return false end
		for _, windows in pairs(v) do
			if type(windows) ~= "table" then return false end
			for i, points in pairs(windows) do
				if type(i) ~= "number" or type(points) ~= "table" then return false end
				for _, p in ipairs(points) do if not (type(p) == "table" and type(p[1]) == "string" and type(p[2]) == "string" and type(p[3]) == "string" and type(p[4]) == "number" and type(p[5]) == "number") then return false end end
			end
		end
		return true
	end
	local function str(v) return type(v) == "string" end
	local function wroteShape(v) return type(v) == "table" and type(v.movers) == "table" and type(v.values) == "table" end
	S8.STATE = { ver = str, wrote = wroteShape, hold = function(v) return v == true end, free = isTable, pos = pair, plan = place, posWrote = pair, planWrote = place, who = str,
		posUnknown = function(v) return v == true end, scale = function(v) return type(v) == "number" and v >= 0.3 and v <= 1.5 end, windows = function(v) return windowPlaces({ v }) end }
	local shapes = {
		s8Undone = function(v)
			if type(v) ~= "table" then return false end
			for i, u in pairs(v) do if type(i) ~= "number" or i > #v or type(u) ~= "table" or not str(u.name) or (u.from ~= S8.LAST and u.from ~= S8.BEFORE) or type(u.state) ~= "table" then return false end end
			return true
		end,
		s8Wrote = function(v) return type(v) == "table" and type(v.movers) == "table" and type(v.values) == "table" end,
		s8LayoutVer = function(v) return type(v) == "string" end, note = function(v) return type(v) == "string" end, scaleOwner = function(v) return type(v) == "string" end, s8From = function(v) return type(v) == "number" end,
		s8Monitor = isTable, s8Stay = isTable, s8Came = isTable, s8Dress = isTable, speedPrev = function(v)
			if type(v) ~= "table" then return false end
			for name, r in pairs(v) do if type(name) ~= "string" or type(r) ~= "table" or r[1] == nil then return false end end
			return true
		end, s8Free = isTable, s8Prev = isTable, s8Last = isTable, back = isTable, scales = isTable,
		s8PolestarPos = pair, s8PolestarWrote = pair, s8PlanPos = place, s8PlanWrote = place,
		s8PrevPolestarPos = function(v) return v == false or pair(v) end, s8PrevPlanPos = function(v) return v == false or place(v) end,
		s8DM = windowPlaces, s8DMHere = windowPlaces,
		s8LevelOff = function(v) return v == true end, s8LevelTold = function(v) return v == true end, s8Level = function(v)          -- 1.35.0
			if type(v) ~= "table" or type(v.was) ~= "table" or type(v.now) ~= "table" then return false end
			for _, side in pairs({ v.was, v.now }) do for name, place in pairs(side) do if not S8.SIDES[name] or not S8.HeightOf(place) then return false end end end
			return true
		end,
	}
	S8.dropped = {}
	for key, fits in pairs(shapes) do
		if db[key] ~= nil and not fits(db[key]) then db[key] = nil S8.dropped[#S8.dropped + 1] = key end
	end
	table.sort(S8.dropped)
end

-- this character is not on this screen's profile, but what the screen changed for the whole account is still in place
-- (another character left the game there, or the profile was changed in ElvUI): it goes back
function S8.Settle()
	local prof = ElvProfile()
	if type(prof) ~= "string" or prof == S8_PROFILE or not db or InCombatLockdown() then return end
	S8.Monitor(select(2, ElvProfile()))
	if db.s8PrevPolestarPos ~= nil or db.s8PrevPlanPos ~= nil or type(db.s8Dress) == "table" or (type(db.s8Prev) == "table" and next(db.s8Prev)) then
		RestoreS8CVars()
		S8.Restore()
	end
end

-- the index of this character's own macro of that name: character macros come after the general ones
local function OwnMacroIndex(name)
	local first = (tonumber(MAX_ACCOUNT_MACROS) or 120) + 1
	for i = first, first + (tonumber(MAX_CHARACTER_MACROS) or 30) - 1 do
		local ok, found = pcall(GetMacroInfo, i)
		if ok and found == name then return i end
	end
	return nil
end

local function MakeMacro(name, body)
	local ok, made = pcall(CreateMacro, name, QUESTION_MARK, body, true)
	if not (ok and made) then
		local why = tostring(made)
		ok, made = pcall(CreateMacro, name, "INV_MISC_QUESTIONMARK", body, true)
		if not (ok and made) then return false, (not ok) and tostring(made) or why end
	end
	return true
end

local function EnsureMacros()
	macroTimer = false
	if not Active() then return end
	if InCombatLockdown() then needApply = true return end
	local _, class = UnitClass("player")
	local list = class and MACROS[class]
	if not list then return end
	db.macros[charKey] = db.macros[charKey] or {}
	local mine = db.macros[charKey]
	for i = 1, #list do
		local name, body = list[i][1], list[i][2]()
		local own = OwnMacroIndex(name)
		if own then
			-- only a macro this addon created is kept current; one the player made under the same name is left alone
			if mine[name] then
				local _, _, oldBody = GetMacroInfo(own)
				if oldBody ~= body then pcall(EditMacro, own, name, nil, body) end
			end
			db.taken[name] = (not mine[name]) or nil
		elseif GetMacroIndexByName(name) ~= 0 then
			-- a general macro has the name. Looking a macro up by name is undefined when two share it, so none is added
			db.taken[name] = true
		else
			local made, why = MakeMacro(name, body)
			if made then
				mine[name] = true
				db.taken[name] = nil
			else
				Out("could not create macro " .. name .. " (" .. tostring(why) .. "). No free character macro slot?")
			end
		end
	end
end

local function RestoreScope(scope)
	local saved = db.prev[scope]
	if not saved then return end
	local left
	for key, value in pairs(saved) do
		local name, index = string.match(key, "^(.-)#(%d+)$")
		local ok
		if name then
			-- 1.2.1: read the bit back. pcall only reports that the call did not ERROR, which is
			-- not the same as the bit having taken -- exactly the reason TrySet() re-reads a CVar
			-- rather than trusting SetCVar's own answer (see the note above TrySet). Until now a
			-- bit the client silently refused was reported restored AND dropped from db.prev, so
			-- the next revert would not retry it. Now a refused bit stays in `left`.
			local idx = tonumber(index)
			ok = pcall(SetBit, name, idx, value)
			if ok then
				local okr, cur = pcall(GetBit, name, idx)
				ok = okr and cur == value
			end
		else
			ok = TrySet(key, value)
		end
		if not ok then
			left = left or {}
			left[key] = value          -- kept, so the next revert tries again
		end
	end
	db.prev[scope] = left
end

-- applies CVars and macros; safe to call often
local function Tick()
	if needRestore and not InCombatLockdown() then
		needRestore = false
		if not db.enabled then RestoreScope(charKey) end
	end
	if not Active() then return end
	Apply()
	EnsureMacros()
	if not needApply and not db.noted[charKey] then
		db.noted[charKey] = true
		Out("settings applied. Drag this character's new macros (Esc > Macros > character tab) onto the keys you want. /bhud revert undoes everything.")
	end
end

local function Revert()
	if InCombatLockdown() then Out("leave combat first, then run /bhud revert again") return end
	-- 1.7.0 (P-B2): revert repoints every character and reloads the UI, so it asks once first
	local now = type(GetTime) == "function" and GetTime() or nil
	if not (revertArmedAt and (not now or now - revertArmedAt <= REVERT_WINDOW)) then
		revertArmedAt = now or 0       -- without a clock, the second /bhud revert in a row runs it
		-- 1.20.0: without ElvUI there is no profile to point and nothing to reload
		Out("/bhud revert puts every client setting back" .. (type(ElvDB) == "table" and (", points every character on a HUD profile to \"" .. OLD_PROFILE .. "\" and reloads the interface") or " (ElvUI is not loaded: no ElvUI profile is changed)")
			.. ". Type /bhud revert again within " .. REVERT_WINDOW .. " seconds to do it.")
		return
	end
	revertArmedAt = nil
	pendingSwitch = nil
	db.enabled = false
	RestoreScope("A")
	RestoreScope(charKey)
	-- 1.6.0: "undo everything" includes /bhud quiet, which until now survived a revert
	if type(db.perfPrev) == "table" and next(db.perfPrev) then
		local left
		for name, value in pairs(db.perfPrev) do
			if not TrySet(name, value) then left = left or {} left[name] = value end
		end
		db.perfPrev = left
		Out("draw-distance settings from /bhud quiet restored")
	end
	if NS and NS.Keys and type(NS.Keys.Stop) == "function" then pcall(NS.Keys.Stop) end      -- 1.27.0: the console keys
	if NS and NS.Around and type(NS.Around.Sync) == "function" then db.around = nil pcall(NS.Around.Sync) end      -- 1.38.0: your bars under your character
	S8.SpeedUndo(true)                                   -- 1.26.0: /bhud speed, and the game's own swing bars
	if NS and NS.Swing and type(NS.Swing.GameBars) == "function" then pcall(NS.Swing.GameBars, true) end
	if NS and NS.Text and type(NS.Text.Sync) == "function" then pcall(NS.Text.Sync, true) end
	if NS and NS.Missing and type(NS.Missing.Sync) == "function" then pcall(NS.Missing.Sync, true) end      -- 1.32.0: the game's own combat text is back
	-- 1.21.0 / 1.22.0: restore ViewFinity S8 HDMI/FoV display CVars and frame placements on revert
	local s8Restored = RestoreS8CVars()
	if S8.Restore(true) then s8Restored = true end
	if s8Restored then
		Out("ViewFinity S8 display settings restored")
	end
	-- 1.2.1: the scale is part of "everything". SetGlobalScale's own "remember once" branch is
	-- skipped here because db.prevScale is still set at this point, so this cannot overwrite the
	-- original with the value it is restoring. Cleared afterwards so a later Switch() records
	-- afresh. false means nothing was ever recorded, so there is nothing to put back.
	-- 1.16.0: done BEFORE the look for the old profile. Through 1.14.0 a revert that found no "Bonhomme-Merged"
	-- returned first, so the scale stayed where the HUD had put it and "undoes everything" was untrue again (1.2.1).
	local scaleBack
	if db.prevScale ~= nil then
		if db.prevScale and SetGlobalScale(db.prevScale) then scaleBack = db.prevScale db.prevScale = nil
		-- 1.20.0: a scale that could not be put back (ElvUI not loaded) is kept for a revert made with ElvUI back
		elseif not db.prevScale then db.prevScale = nil end
	end
	if type(ElvDB) ~= "table" then
		-- 1.20.0: without ElvUI the client settings (and this addon's own switch) were all there was to put back
		Out("client settings restored. ElvUI is not loaded, so no ElvUI profile was changed"
			.. (db.prevScale and "; /bhud revert again with ElvUI back points the characters to \"" .. OLD_PROFILE .. "\" and puts its UI scale back" or "") .. ".")
		return
	end
	if not HasProfile(OLD_PROFILE) then
		-- pointing a character at a profile that does not exist would make ElvUI start an empty one under that name
		Out("client settings restored" .. (scaleBack and (", ElvUI UI scale back to " .. tostring(scaleBack) .. " (it shows after /reload)") or "")
			.. ". The ElvUI profile \"" .. OLD_PROFILE .. "\" does not exist, so the ElvUI profiles were left as they are: pick one under /ec, Profiles.")
		return
	end
	for key, value in pairs(ElvDB.profileKeys or {}) do
		if IsHud(value) then ElvDB.profileKeys[key] = OLD_PROFILE end
	end
	local _, E = ElvProfile()
	if E and E.data and E.data.SetProfile then pcall(E.data.SetProfile, E.data, OLD_PROFILE) end
	if scaleBack then Out("ElvUI UI scale restored to " .. tostring(scaleBack)) end
	if ReloadUI then ReloadUI() elseif C_UI and C_UI.Reload then C_UI.Reload() end
end

local function Enable()
	if InCombatLockdown() then Out("leave combat first") return end
	db.enabled = true
	if NS and NS.Swing and type(NS.Swing.GameBars) == "function" then pcall(NS.Swing.GameBars) end
	local name, E = ElvProfile()
	if not IsHud(name) and E and E.data and E.data.SetProfile and HasProfile(NEW_PROFILE) then
		S8.switching = true          -- not a choice about the screen
		pcall(E.data.SetProfile, E.data, NEW_PROFILE)
		S8.switching = nil
	end
	Apply()
	EnsureMacros()
	-- 1.20.0: applied on any ElvUI profile and without ElvUI; through 1.19.0 a profile that was not a HUD one applied nothing
	local prof = ElvProfile()
	if prof == nil then
		Out("applied: client settings and macros. ElvUI is not loaded, so the screens, the scale and the look wait for it.")
	elseif not IsHud(prof) then
		Out("applied: client settings and macros. ElvUI profile: " .. tostring(prof) .. ", not a HUD profile, so the HUD's look is not in use (/bhud mac, /bhud desk, /bhud tv).")
	else
		Out("applied. ElvUI profile: " .. tostring(prof))
	end
end

-- 1.7.0: the 3D portrait overlay, defined further down. 1.7.1: declared HERE, above Switch(). In 1.7.0 it was
-- declared below Switch(), so the call inside Switch() read a global of the same name, which is nil, and never ran.
local PortraitRefresh

-- switches this character between the HUD profiles; the other characters keep theirs. scale: the one to go back to
-- (/bhud back), for a profile that is not a screen's. lead: how the line it ends in begins
local function Switch(target, scale, lead)
	S8.switching = true        -- 1.26.0: ElvUI says "the profile changed" for these too; only a change of yours is a choice
	local ok, err = pcall(S8.SwitchNow, target, scale, lead)
	S8.switching = nil
	if not ok then error(err, 0) end
end

function S8.SwitchNow(target, scale, lead)
	if InCombatLockdown() then
		pendingSwitch = target     -- 1.7.0 (P-B1): remembered, run at PLAYER_REGEN_ENABLED
		local instead = S8.needReset and ", in place of the rebuild" or ""
		S8.needReset = nil         -- 1.25.0: one command waits, the last one
		Out("in combat: switching to " .. target .. (SCREEN_NAME[target] and (" (" .. SCREEN_NAME[target] .. ")") or "") .. " as soon as the fight ends" .. instead)
		return
	end
	pendingSwitch = nil
	local name, E = ElvProfile()
	local nameScale = GlobalScale()
	if not (E and E.data and E.data.SetProfile) then
		Out("ElvUI profile not found: " .. target .. ". ElvUI is not loaded, nothing changed.")
		return
	end
	-- 1.21.0: first /bhud s8 auto-clones Bonhomme-S8 from the shared Mac/HUD profile when CopyProfile is available,
	-- keeping all synced class colours, mint #45E0A8 accents, Damage Meter, Cooldown Manager and layout intact.
	local createdS8
	if target == S8_PROFILE and not HasProfile(S8_PROFILE) and type(E.data.CopyProfile) == "function" then
		local src = HasProfile(MAC_PROFILE) and MAC_PROFILE or (HasProfile(HUD2_PROFILE) and HUD2_PROFILE or (HasProfile(NEW_PROFILE) and NEW_PROFILE or nil))
		if src then
			pcall(E.data.SetProfile, E.data, S8_PROFILE)
			local okCopy = S8.On() and pcall(E.data.CopyProfile, E.data, src)
			if okCopy and HasProfile(S8_PROFILE) then
				createdS8 = src
			else
				-- 1.25.0: a half-made profile is not left behind, or the next /bhud s8 would take it for the real one
				if name and HasProfile(name) then pcall(E.data.SetProfile, E.data, name) end
				if not S8.On() and type(ElvDB.profiles) == "table" then ElvDB.profiles[S8_PROFILE] = nil end
				Out("the profile " .. S8_PROFILE .. " could not be made from " .. src .. ": nothing changed.")
				return
			end
		end
	end
	if not HasProfile(target) then
		Out("ElvUI profile not found: " .. target .. ". Nothing changed.")
		return
	end
	if name ~= target and not createdS8 then
		pcall(E.data.SetProfile, E.data, target)
		if (ElvProfile()) ~= target then      -- 1.25.0: ElvUI refused: no scale, no setting and no frame follows it
			Out("ElvUI did not change to " .. target .. ": nothing changed.")
			return
		end
	end
	if not S8.force then RememberScale(name) end      -- a rebuild has set this screen's scale already
	db.enabled = true
	S8.done = true
	if target == S8_PROFILE and db.scaleOwner ~= S8_PROFILE then db.s8From = nameScale end      -- 1.26.0: the account's scale before this screen's
	if target ~= S8_PROFILE then RestoreS8CVars() S8.Restore() db.s8Any = nil end
	if name and name ~= target and charKey then
		db.back = type(db.back) == "table" and db.back or {}
		db.back[charKey] = { profile = name, scale = S8.ScaleOf(name, nameScale) }
	end
	Apply()
	if NS and NS.Swing and type(NS.Swing.GameBars) == "function" then pcall(NS.Swing.GameBars) end      -- after /bhud revert, too
	EnsureMacros()
	if createdS8 then S8.fresh, S8.force = true, true end      -- a new copy: lay it out, and it needs no copy of itself
	local did
	if target == S8_PROFILE then
		-- 1.24.0: once per layout version. Through 1.23.1 every /bhud s8 wrote it again over what you had moved
		local force, redo = S8.force, S8.redoing
		S8.force, S8.redoing = nil, nil
		if redo and not createdS8 then did = S8.Redo(E) else did = S8.Told(S8.Apply(force)) end
	end
	local want = scale or (SCREEN_SCALE[target] and (type(db.scales) == "table" and tonumber(db.scales[target]) or SCREEN_SCALE[target]))
	local have = GlobalScale()
	local reload = want and (not have or math.abs(have - want) > 0.0005) and SetGlobalScale(want) and true or false
	if SCREEN_SCALE[target] then db.scaleOwner = target end
	if did and (reload or name ~= target) then did = did:gsub(": nothing changed%.$", ", so no frame was moved."):gsub("^nothing changed, ", "no frame was moved, ") end
	local text = (lead or "") .. "ElvUI profile: " .. target .. (SCREEN_NAME[target] and (" (" .. SCREEN_NAME[target] .. ")") or "")
	if createdS8 then text = text .. ", made from " .. createdS8 .. ", which stays as it is" elseif name == target and not reload and not did then text = text .. ", already set, nothing changed" end
	if reload then text = text .. ", UI scale " .. tostring(have) .. " -> " .. want end
	text = text .. ". " .. (did and (did .. " ") or "")
	if target == S8_PROFILE then text = text .. ((did or reload or name ~= target) and "" or "What you moved stays. ") .. S8.WayBack()
	else text = text .. (S8.BackTo() and ("/bhud back returns to " .. S8.BackTo() .. ". ") or "") .. "/bhud auto picks the screen by its resolution; /bhud revert undoes everything." end
	S8.TellFaults()
	if reload and S8.live then           -- 1.26.0: at a login the new scale goes on as it is, no reload
		S8.ScaleNow(E)
		if target == S8_PROFILE then S8.Refresh(E) S8.PlacePolestar() end
	elseif reload then
		Out("reloading the interface for the new scale (type /reload if it does not by itself)")
		S8.Say(text, true)
		S8.Reload()
		return
	end
	if PortraitRefresh then PortraitRefresh() end   -- 1.7.0: the models turn to match the new layout
	Out(text)
end

-- 1.26.0  THE LAYOUT AT LOGIN -------------------------------------------------------------------------------------
-- LP's first login on 1.25.0, 22 Dec 2026: Entropic was on another ElvUI profile on the 4K screen, and the login only printed a
-- hint (ScreenHint) and turned nothing on, because it asked "is the profile Bonhomme-S8?" and not "is this the 4K screen?".
-- ElvUI's Multi-Monitor switch was still on too, which squeezed that profile into the middle third.
-- Now, 2 seconds after a login: on the 4K screen this character goes on Bonhomme-S8 by itself, with the scale, and without a
-- reload; on another screen a character that came here by itself goes back to the profile it had. It is left alone when
--   /bhud revert turned the HUD off, or
--   you left this layout yourself while on this screen (/bhud mac, back, desk, tv, pvp, 1, 2, or ElvUI's own profile list). That is
--   kept per character (db.s8Stay) until /bhud s8, /bhud auto or /bhud reset-s8.
-- In a fight it waits for the end of it; while ElvUI or the game is still loading it tries again for a minute.
function S8.Stays() return db and charKey and type(db.s8Stay) == "table" and db.s8Stay[charKey] and true or false end

function S8.Stay(on)
	if not (db and charKey) then return end
	db.s8Stay = type(db.s8Stay) == "table" and db.s8Stay or {}
	db.s8Stay[charKey] = on and true or nil
end

-- this screen's profile is the one the login puts on here: /bhud sync's automatic run keeps off it (Uniform.lua)
function S8.Owns() return db ~= nil and db.enabled ~= false and S8.Here() and not S8.Stays() end

-- after one of your commands: what it says about this screen
function S8.Chose()
	if not S8.Here() then return end
	local name = ElvProfile()
	if name == S8_PROFILE then S8.Stay(false) elseif name and not pendingSwitch then S8.Stay(true) end
end

-- ElvUI keeps one scale for the account. A profile left while the number on is this screen's (another character set it) had
-- another one: the last before this screen's, else the Mac's
function S8.ScaleOf(name, now)
	if name == S8_PROFILE or db.scaleOwner ~= S8_PROFILE then return now end
	return tonumber(db.s8From) or type(db.scales) == "table" and tonumber(db.scales[MAC_PROFILE]) or now
end

-- the right profile at another screen's scale (another character left it so): this profile's own scale goes on, without a reload.
-- A scale you set yourself on this profile is this profile's (db.scaleOwner) and stays
function S8.RightScale()
	local name, E = ElvProfile()
	local own = db.scaleOwner
	if type(E) ~= "table" or not SCREEN_SCALE[name] or type(own) ~= "string" or own == name or InCombatLockdown() then return end
	if name == S8_PROFILE and (db.s8Hold or S8.WrongScreen()) or name ~= S8_PROFILE and own ~= S8_PROFILE then return end
	local want, have = type(db.scales) == "table" and tonumber(db.scales[name]) or SCREEN_SCALE[name], GlobalScale()
	if have and math.abs(have - want) > 0.0005 then
		if name == S8_PROFILE then db.s8From = have end
		if not SetGlobalScale(want) then return end
		S8.ScaleNow(E)
		S8.Refresh(E)
		if name == S8_PROFILE then S8.PlacePolestar() end
		Out(("UI scale %s -> %s, this screen's: another character had left it at the other one"):format(tostring(have), tostring(want)))
	end
	db.scaleOwner = name
	S8.loginScale = want
end

-- puts the profile of this screen on, or takes it off, as the login asks. True when it did, or when it waits; false when there is
-- nothing to do; nil when it waited a minute and gave up
function S8.Arrive(tries)
	if not (db and charKey and db.enabled ~= false) then return false end
	local name, E = ElvProfile()
	if type(E) ~= "table" then return false end
	local here = S8.Here()
	local home = not here and name == S8_PROFILE and S8.WrongScreen() and type(db.s8Came) == "table" and db.s8Came[charKey] or nil
	if home and not (type(home.profile) == "string" and HasProfile(home.profile)) then home = nil end
	if not home and not (here and name ~= S8_PROFILE and not S8.Stays()) then return false end
	if InCombatLockdown() then S8.needArrive = true return true end
	if S8.Blocked() then
		tries = (tries or 0) + 1
		if tries <= 20 then C_Timer.After(3, function() if S8.Arrive(tries) == false then S8.Login() end end) return true end
		return nil                 -- given up until the next loading screen
	end
	S8.live = true
	db.s8Came = type(db.s8Came) == "table" and db.s8Came or {}
	if here and db.s8Hold then return false end          -- the layout is undone on this screen: nobody is moved to it
	local came = here and { profile = name, scale = S8.ScaleOf(name, GlobalScale()) } or nil
	local ok, err = S8.Try("the layout at login", Switch, home and home.profile or S8_PROFILE, home and not SCREEN_SCALE[home.profile] and tonumber(home.scale) or nil,
		here and "this is the 4K ViewFinity S8. " or "this is not the 4K ViewFinity S8. ")
	S8.live = nil
	if ok and S8.On() == here then db.s8Came[charKey] = came end
	S8.TellFaults()
	if here and S8.On() then Out("this character gets the 4K layout at every login on this screen. /bhud back leaves it, and it then stays off.") end
	return true
end

function S8.Login()
	if not db or db.enabled == false then if db and not S8.On() then S8.Settle() end return end      -- /bhud revert: nothing here is ours
	if InCombatLockdown() and S8.Here() then S8.needArrive = true end      -- what this fight holds up runs after it
	if S8.Monitor(select(2, ElvProfile())) then Out("ElvUI Multi-Monitor/Ultrawide disabled: on a screen 3840 wide it squeezes the interface into the middle. It comes back on another screen.") end
	S8.Watch()
	if S8.Arrive() then return end
	S8.RightScale()
	if S8.On() then S8.Announce(S8.Apply()) else S8.Settle() end
end

-- a profile you pick in ElvUI's own list, on this screen, is a choice too: Bonhomme-S8 gets the layout there and then, another
-- one is kept at the next login. Not with ElvUI's profile per specialization on: then the game changes it, not you
function S8.Watch()
	local _, E = ElvProfile()
	if S8.watching or type(E) ~= "table" or type(E.data) ~= "table" or type(E.data.RegisterCallback) ~= "function" then return end
	S8.watching = true
	S8.Try("watch ElvUI's profiles", E.data.RegisterCallback, S8, "OnProfileChanged", function()
		if S8.switching or not db then return end
		local okD, dual = pcall(function() return E.data.IsDualSpecEnabled and E.data:IsDualSpecEnabled() end)
		C_Timer.After(0.5, function()
			if S8.switching or not db or db.enabled == false then return end
			if not (okD and dual) then S8.Chose() end
			if S8.On() then S8.Announce(S8.Apply()) else S8.Settle() end
			if NS and NS.Swing and type(NS.Swing.FollowCharacter) == "function" then pcall(NS.Swing.FollowCharacter, NS.Elv) end
		end)
	end)
end

S8.CHOICES = { mac = "stay", laptop = "stay", ["2"] = "stay", hud2 = "stay", ["1"] = "stay", hud = "stay", pvp = "stay", tv = "stay", couch = "stay", desk = "stay", external = "stay", back = "stay",
	s8 = "s8", viewfinity = "s8", auto = "s8", ["s8 redo"] = "s8", ["s8 on"] = "s8", ["viewfinity redo"] = "s8", ["s8 force"] = "s8", ["viewfinity force"] = "s8", ["reset-s8"] = "s8", ["s8 reset"] = "s8" }
S8.KEYS = { s8 = "same", auto = "same", viewfinity = "same", back = "once", ["s8 undo"] = "once", ["viewfinity undo"] = "once", ["s8 redo"] = "once", ["s8 on"] = "once",
	["viewfinity redo"] = "once", ["s8 force"] = "once", ["viewfinity force"] = "once", ["reset-s8"] = "once", ["s8 reset"] = "once" }

-- /bhud s8 (and its key), /bhud s8 force, /bhud s8 redo
function S8.Press(command, mode)
	if not S8.Ready(command) then return end
	local w, h = S8.WrongScreen()
	if w and mode ~= "force" then
		Out(("%s: nothing changed, this screen is %d x %d, not the 4K ViewFinity S8. /bhud auto picks the layout of the screen you are on; /bhud s8 force puts this one on all the same."):format(command, w, h))
		return
	end
	if mode == "force" then db.s8Any = w and true or nil end
	S8.redoing = mode == "redo" or nil
	Switch(S8_PROFILE, nil, w and ("on a screen of %d x %d: "):format(w, h) or nil)
	S8.redoing = nil
end

-- /bhud back: the profile and scale this character had before the last switch
function S8.Back()
	if not S8.Ready("/bhud back") then return end
	local profile, scale = S8.BackTo()
	if not profile then Out("/bhud back: nothing changed, there is no earlier profile to go back to. /bhud mac, /bhud s8, /bhud desk and /bhud tv pick one.") return end
	if profile == S8_PROFILE then S8.Press("/bhud back") return end
	Switch(profile, not SCREEN_SCALE[profile] and scale or nil)
end

-- 1.23.0: /bhud reset-s8 (or /bhud s8 reset) — cleanly rebuild Bonhomme-S8 from Bonhomme-Mac (if present),
-- reset UI scale to 0.5333, disable ElvUI Multi-Monitor/Ultrawide, wipe stale movers, and apply the 2560x1440 S8 layout.
function S8.Reset()
	local command = "/bhud reset-s8"
	if InCombatLockdown() then
		S8.needReset = true         -- 1.24.0: the rebuild itself waits; through 1.23.1 only the switch did
		Out("in combat: rebuilding " .. S8_PROFILE .. " as soon as the fight ends" .. (pendingSwitch and ", in place of the switch to " .. pendingSwitch or ""))
		pendingSwitch = nil
		return
	end
	S8.needReset = nil
	local E = S8.Ready(command)
	if not E then return end
	local w, h = S8.WrongScreen()
	if w then Out(("%s: nothing changed, this screen is %d x %d, not the 4K ViewFinity S8."):format(command, w, h)) return end
	-- what is on this screen now is kept: beside the original, or as the original when it is that
	-- (after an undo, or because the layout was never on it)
	local prof = type(ElvDB.profiles[S8_PROFILE]) == "table" and ElvDB.profiles[S8_PROFILE] or nil
	local bare = db.s8Hold or prof and not S8.Record(prof)
	local slot = (bare or db.s8LayoutVer ~= S8.LAYOUT) and not HasProfile(S8.BEFORE) and S8.BEFORE or S8.LAST      -- 1.23.1's layout is what you had, too
	-- the copy of the last rebuild is the only one of what you had then: a second rebuild asks before it replaces it
	if HasProfile(slot) then
		local now = type(GetTime) == "function" and GetTime() or 0
		local waited = S8.resetArmed and now - S8.resetArmed
		if not waited or waited > 15 or waited < 1.5 then      -- quicker than that is a key that bounced or was hit twice
			S8.resetArmed = now
			Out(command .. ": nothing changed yet. How this screen was before the last rebuild is still kept (/bhud s8 undo); a new rebuild replaces that copy. Wait two seconds, then type " .. command .. " again to do it.")
			return
		end
	end
	S8.resetArmed = nil
	local src = HasProfile(MAC_PROFILE) and MAC_PROFILE or (HasProfile(HUD2_PROFILE) and HUD2_PROFILE or (HasProfile(NEW_PROFILE) and NEW_PROFILE or nil))
	local from, fromScale = ElvProfile(), GlobalScale()
	if from ~= S8_PROFILE then RememberScale(from) end
	if HasProfile(S8_PROFILE) then      -- 1.24.0: what is about to be replaced is kept (/bhud s8 undo)
		local older, olderState, state = ElvDB.profiles[slot], db.s8Last, S8.State()
		state.hold = bare and true or nil       -- so that its undo does not write the layout on it
		ElvDB.profiles[slot] = nil
		local ok, err = S8.KeepCopy(E, slot)
		if not ok then
			ElvDB.profiles[slot] = older
			Out(command .. ": nothing changed, because " .. tostring(err) .. ".")
			return
		end
		if slot == S8.LAST then db.s8Last = state end
		if src and src ~= S8_PROFILE and type(E.data.CopyProfile) == "function" then
			S8.switching = true
			S8.Try("switch to " .. S8_PROFILE, E.data.SetProfile, E.data, S8_PROFILE)
			S8.switching = nil
			local done, asItWas = false, true
			if S8.On() then done, asItWas = S8.PutProfile(E, src, slot) end
			if not done then
				if from ~= S8_PROFILE then S8.Try("switch back", E.data.SetProfile, E.data, from) end
				if asItWas then ElvDB.profiles[slot], db.s8Last = older, olderState end
				Out(command .. " did not work: " .. (asItWas and "nothing changed." or "how this screen was is in the ElvUI profile " .. slot .. "."))
				S8.TellFaults()
				return
			end
		end
		S8.fresh = true
		if from ~= S8_PROFILE and charKey then
			db.back = type(db.back) == "table" and db.back or {}
			db.back[charKey] = { profile = from, scale = fromScale }
		end
	end
	db.scales = type(db.scales) == "table" and db.scales or {}
	db.scales[S8_PROFILE] = SCREEN_SCALE[S8_PROFILE]
	db.s8LayoutVer, db.s8Hold, db.s8Wrote, db.s8Free, db.s8PolestarPos, db.s8PlanPos, db.scaleOwner = nil, nil, nil, nil, nil, nil, S8_PROFILE
	if charKey and type(db.s8DMHere) == "table" then db.s8DMHere[charKey] = nil end
	S8.force = true
	Switch(S8_PROFILE, SCREEN_SCALE[S8_PROFILE], "rebuilt profile \"" .. S8_PROFILE .. "\"" .. (src and (" cleanly from \"" .. src .. "\"") or "") .. ". ")
end

-- 1.21.0: classify the connected display by physical pixel dimensions.
-- Samsung ViewFinity S8 (LS32H80xU) is 3840 x 2160; 1080p TV is 1920 x 1080; MacBook Pro 14" is 3024 x 1964 (or 1512 x 982).
local function DetectScreen(w, h)
	if type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then return nil end
	if w >= 3200 and h >= 1800 then return "s8" end
	if h == 1080 then return "tv" end
	return "mac"
end

S8.Detect = DetectScreen

-- /bhud auto: pick the screen profile that matches the current display resolution
local function AutoScreen()
	if not S8.Ready("/bhud auto") then return end
	if type(GetPhysicalScreenSize) ~= "function" then
		Out("cannot read screen size on this client: use /bhud mac, /bhud s8, /bhud desk or /bhud tv")
		return
	end
	local ok, w, h = pcall(GetPhysicalScreenSize)
	local kind = ok and DetectScreen(w, h) or nil
	if not kind then
		Out("could not read a valid screen size: use /bhud mac, /bhud s8, /bhud desk or /bhud tv")
		return
	end
	local target
	if kind == "s8" then
		target = S8_PROFILE
	elseif kind == "tv" then
		local cur = ElvProfile()
		target = (cur == TV_COUCH) and TV_COUCH or TV_DESK
	else
		target = HasProfile(MAC_PROFILE) and MAC_PROFILE or HUD2_PROFILE
	end
	local cur = ElvProfile()
	RememberScale(cur)
	local want = SCREEN_SCALE[target] and (type(db.scales) == "table" and tonumber(db.scales[target]) or SCREEN_SCALE[target])
	local have = GlobalScale()
	if cur == target and want and have and math.abs(have - want) <= 0.0005 then
		db.enabled = true
		Apply()
		EnsureMacros()
		local did = target == S8_PROFILE and S8.Told(S8.Apply()) or nil
		Out(("auto: %d x %d matches %s (%s, UI scale %s) -- already set%s"):format(w, h, target, SCREEN_NAME[target] or kind, tostring(have),
			did and (". " .. did) or ", nothing changed.") .. " " .. S8.WayBack())
		S8.TellFaults()
		return
	end
	Switch(target, nil, ("auto: detected %d x %d -> "):format(w, h))
end

-- once per login: say which command fits when the screen does not match the profile (S8 is 3840 x 2160, TV is 1920 x 1080)
local hinted = false
local function ScreenHint()
	if hinted or type(GetPhysicalScreenSize) ~= "function" then return end
	hinted = true
	local ok, w, h = pcall(GetPhysicalScreenSize)
	if not ok or type(w) ~= "number" or type(h) ~= "number" or h <= 0 then return end
	local name = ElvProfile()
	local kind = DetectScreen(w, h)
	if kind == "s8" and name and name ~= S8_PROFILE then
		if db and db.enabled ~= false and not S8.Stays() then return end      -- 1.26.0: the layout comes by itself, see S8.Arrive
		Out(("this screen is %d x %d (4K ViewFinity S8) and this character stays on %s, as you chose: /bhud s8 puts the 4K layout on"):format(w, h, name))
	elseif name == S8_PROFILE and kind ~= "s8" and type(db.s8Came) == "table" and charKey and db.s8Came[charKey] then return      -- it goes back by itself
	elseif name == S8_PROFILE and kind == "mac" then
		Out(("this screen is %d x %d, not the 4K ViewFinity S8: type /bhud mac for the Mac screen"):format(w, h))
	elseif name == S8_PROFILE and kind == "tv" then
		Out("this screen is 1080p: type /bhud desk at the desk or /bhud tv from the couch")
	elseif (name == TV_DESK or name == TV_COUCH) and h ~= 1080 then
		Out(("this screen is %d x %d, not the 1080p TV: type /bhud mac for the Mac screen"):format(w, h))
	elseif (name == HUD2_PROFILE or name == MAC_PROFILE or name == MAC_PVP_PROFILE) and h == 1080 then
		Out("this screen is 1080p: type /bhud desk at the desk or /bhud tv from the couch")
	elseif SCREEN_SCALE[name] and type(db.scaleOwner) == "string" and db.scaleOwner ~= name and (db.enabled == false or db.s8Hold and name == S8_PROFILE or name ~= S8_PROFILE and db.scaleOwner ~= S8_PROFILE) then
		-- 1.25.0: ElvUI has one scale for the account, and another character left it at another screen's
		local want, have = type(db.scales) == "table" and tonumber(db.scales[name]) or SCREEN_SCALE[name], GlobalScale()
		if have and math.abs(have - want) > 0.0005 then
			Out(("the interface is still at the scale of %s (%s, this screen's is %s): type /bhud auto"):format(tostring(SCREEN_NAME[db.scaleOwner] or db.scaleOwner), tostring(have), tostring(want)))
		end
	end
end

local function Names(t)
	local list = {}
	for name in pairs(t) do list[#list + 1] = name end
	table.sort(list)
	return table.concat(list, ", ")
end

local StatusExtra   -- 1.6.0: filled in below, once the low-health edge exists
local function Status()
	Out("version " .. VERSION .. ", enabled: " .. tostring(db.enabled) .. ", ElvUI profile: " .. tostring((ElvProfile()))
		-- 1.20.0: whether the client settings and macros are in play, which no longer depends on the profile
		.. ", client settings and macros: " .. (Active() and "on" or "off")
		.. (needApply and ", waiting for the fight to end" or ""))
	Out("friendly player nameplates: wanted " .. (Util.FriendlyWanted() and "1" or "0") .. " here, now " .. tostring(GetCVar("nameplateShowFriendlyPlayers")) .. (pendingSwitch and (", switching to " .. pendingSwitch .. " after the fight") or ""))
	if next(db.missing) then Out("CVar not found on this client, skipped: " .. Names(db.missing)) end
	if next(db.failed) then Out("CVar the client refused to change: " .. Names(db.failed)) end
	if next(db.taken) then Out("macro name already used by a macro of yours, left alone: " .. Names(db.taken)) end
	-- 1.2.1: observable, so "revert restores the scale" is something you can check before trusting it
	Out("scale to restore on revert: " .. (db.prevScale == nil and "none recorded yet (no switch since install)" or (db.prevScale == false and "none existed before the addon" or tostring(db.prevScale))))
	-- 1.6.0: the Mac figure is read from the profile /bhud mac actually uses (Bonhomme-Mac once it
	-- exists); through 1.5.0 it always showed HUD2's 0.72 even while the Mac ran at 0.6.
	local macP = HasProfile(MAC_PROFILE) and MAC_PROFILE or HUD2_PROFILE
	local function sc(p) return tostring(type(db.scales) == "table" and db.scales[p] or SCREEN_SCALE[p]) end
	Out("UI scale now " .. tostring(GlobalScale()) .. "; remembered: Mac " .. sc(macP) .. ", ViewFinity S8 " .. sc(S8_PROFILE) .. ", desk TV " .. sc(TV_DESK) .. ", couch TV " .. sc(TV_COUCH))
	if S8.On() then
		Out("ViewFinity S8 layout: " .. (db.s8Hold and "undone (/bhud s8 redo puts it on again)" or (db.s8LayoutVer and "on, version " .. db.s8LayoutVer or "not written yet"))
			.. ". " .. S8.WayBack())
		if not db.s8Hold then Out(S8.LevelLine()) end
		local far = GetCVar("cameraDistanceMaxZoomFactor")
		if far ~= nil then
			local held = Active() and not db.failed.cameraDistanceMaxZoomFactor
			Out("camera: the furthest zoom is " .. (held and "held at " .. far .. " here" or far)
				.. (Active() and not Same(far, "4") and ", the game takes no more" or "") .. (held and ". Scroll out to use it" or ""))
		end
	end
	if NS and NS.Around then Out(NS.Around.Line()) end
	if NS and NS.Under then Out(NS.Under.Line()) end
	if NS and NS.Near then Out(NS.Near.Line()) end
	if NS and NS.Effects then Out(NS.Effects.Line()) end
	if NS and NS.Text then Out(NS.Text.Line()) end
	if NS and NS.Missing then Out(NS.Missing.Line()) end
	if NS and NS.Levels then Out(NS.Levels.Line()) end
	if NS and NS.Prices then Out(NS.Prices.Line()) end
	if StatusExtra then StatusExtra() end
	Out("/bhud help lists every command")
end

-- 1.7.0 (P-B4, from Claude's polish branch): /bhud friendly on|off. 1.28.0: city = on, but off where you rest (cities, inns)
local FRIENDLY = { on = "kept on everywhere", off = "kept off everywhere", city = "off in cities and inns, on everywhere else" }
local function Friendly(arg)
	local rule = arg == "city" or arg == "cities" or arg == "auto"
	if arg ~= "on" and arg ~= "off" and not rule then
		Out("friendly player nameplates are " .. FRIENDLY[db.friendlyPlates == false and "off" or db.friendlyPlates == "city" and "city" or "on"] .. ". /bhud friendly on|off|city")
		return
	end
	db.friendlyPlates = rule and "city" or arg == "on"
	if InCombatLockdown() or not Active() then
		needApply = InCombatLockdown() or needApply
		Out("friendly player nameplates " .. arg .. ": applied " .. (InCombatLockdown() and "after the fight" or "once /bhud apply turns the HUD on"))
		return
	end
	Apply()
	Out("friendly player nameplates " .. FRIENDLY[rule and "city" or arg] .. " (now " .. (GetCVar("nameplateShowFriendlyPlayers") == "1" and "on" or "off") .. "), kept at every login")
end

-- a plain, non-empty text, or nil; a secret value is never compared
local function Plain(v)
	if type(issecretvalue) == "function" then
		local ok, secret = pcall(issecretvalue, v)
		if not ok or secret then return nil end
	end
	if type(v) == "string" and v ~= "" then return v end
	return nil
end

-- the key this character is filed under: first name and surname.
-- Forever gives every character a first name and a surname, and only the two together are unique: "two characters
-- could share the same first name as long as their full names are different" (worldofwarcraft.blizzard.com/news/24304161).
-- LP's three characters share their first name. The game gives the two names as the two returns of
-- UnitName("player"). Without a surname the end of the GUID tells the characters apart (its realm part is not used).
-- Returns the key (nil when the characters cannot be told apart) and the first name.
local function CharacterKey()
	local ok, first, second = pcall(UnitName, "player")
	if not ok then return nil end
	first, second = Plain(first), Plain(second)
	if not first then return nil end
	local okr, realm = pcall(GetRealmName)
	if second and second ~= (okr and Plain(realm) or nil) then return first .. " " .. second, first end
	local okg, guid = pcall(UnitGUID, "player")
	local tail = okg and Plain(guid) and guid:match("%-(%x+)$")
	if tail then return first .. " #" .. tail:sub(-6), first end
	return nil, first
end

-- 1.1.0 and earlier filed a character under "<first name> @ <realm>". LP's three characters share their first name, so
-- they shared that entry: it holds the settings remembered for the character that applied the HUD first, and the
-- macros each class had made. The entry moves to db.legacy under the first name, without the realm text. Then, once per
-- character, this character takes a copy of what is its own: the remembered settings (for the two whose own values were
-- never recorded, the best guess there is) and the macro names of its own class (no two classes use the same name).
local function Migrate(first, key, class)
	local prefix = first .. " @ "
	if type(db.legacy) ~= "table" then db.legacy = {} end
	local L = db.legacy
	for _, field in ipairs({ "prev", "macros", "noted" }) do
		local t, old = db[field], {}
		for k in pairs(t) do
			if type(k) == "string" and k:sub(1, #prefix) == prefix then old[#old + 1] = k end
		end
		table.sort(old)
		for _, k in ipairs(old) do
			local v = t[k]
			L[field] = type(L[field]) == "table" and L[field] or {}
			if type(v) == "table" then
				L[field][first] = type(L[field][first]) == "table" and L[field][first] or {}
				for kk, vv in pairs(v) do
					if L[field][first][kk] == nil then L[field][first][kk] = vv end
				end
			elseif v ~= nil and L[field][first] == nil then
				L[field][first] = v
			end
			t[k] = nil
		end
	end
	L.copied = type(L.copied) == "table" and L.copied or {}
	if L.copied[key] then return end
	local prev = type(L.prev) == "table" and L.prev[first]
	local made = type(L.macros) == "table" and L.macros[first]
	if not (type(prev) == "table" or type(made) == "table") then return end
	L.copied[key] = true
	if type(prev) == "table" and db.prev[key] == nil then
		db.prev[key] = {}
		for k, v in pairs(prev) do db.prev[key][k] = v end
	end
	local list = class and MACROS[class]
	if type(made) == "table" and list then
		db.macros[key] = type(db.macros[key]) == "table" and db.macros[key] or {}
		for i = 1, #list do
			local name = list[i][1]
			if made[name] and db.macros[key][name] == nil then db.macros[key][name] = true end
		end
	end
end

local function Login()
	local key, first = CharacterKey()
	if not key then
		if first and not warnedUnkeyed then
			warnedUnkeyed = true
			Out("this character's surname could not be read, so its settings cannot be kept apart from the others': nothing applied.")
		end
		return
	end
	charKey = key
	local _, class = UnitClass("player")
	Migrate(first, key, class)
	if db.enabled then
		Tick()
	elseif db.prev[charKey] then
		needRestore = true      -- finishes a revert that was started on another character
		Tick()
	end
end

-- 1.11.0  BLESSINGS live in Bless.lua. The 1.3.0 tracker that stood here (a grid of three-letter codes, no casting) is
-- replaced by it. These are the helpers it shares with the macro code above, so both keep one rule: a macro this addon
-- made is kept current, a macro of the same name that you made is never touched.
if type(NS) == "table" then
	NS.Core = { DB = function() return db end, Key = function() return charKey end, Known = Known, Own = OwnMacroIndex, Make = MakeMacro }
	-- 1.28.0: for the nameplate icons (Plates.lua): which rule there is for friendly nameplates, and changing it
	NS.Core.FriendlyRule = function(rule) db.friendlyPlates = rule Apply() end
	-- 1.15.0: what Uniform.lua (/bhud sync) needs: the profile switch with its combat and scale handling, and the names
	NS.Core.S8Polestar = function() if S8.On() then S8.PlacePolestar() if not db.s8Hold and not S8.WrongScreen() then S8.DressPolestar() end end end      -- 1.24.0: its width changed, so its left edge does
	-- 1.26.0: the 4K layout is what is on the screen; and the login puts it on here by itself
	NS.Core.S8Active = function() return S8.On() and not S8.leaving and db ~= nil and not db.s8Hold and not S8.WrongScreen() and S8.Here() end
	-- 1.30.0: for your own bar (Under.lua): the frames of Edit Mode, and which of them you are moving or have placed yourself
	NS.Core.S8Frames = { Points = S8.Points, SetPoints = S8.SetPoints, CanPlace = S8.CanPlace, Yours = S8.Yours, Touched = function(f) return S8.touched[f] == true end,
		Free = function(slot) if type(db.s8Free) == "table" then db.s8Free[slot] = nil end end, Hook = S8.Hook }
	-- 1.38.0: your own bars stand under your character: the 4K layout, or Around.lua has put them there, on any screen. That is asked, not the
	-- setting: a login or an off in a fight waits for its end, and what hangs from your own bar waits with it
	NS.Core.Around = function() return NS.Core.S8Active() or NS.Around ~= nil and NS.Around.running == true end
	NS.Core.S8Owns = function() return S8.Owns() and not S8.On() end
	NS.Core.Version, NS.Core.Out, NS.Core.Switch, NS.Core.HasProfile, NS.Core.IsHud = VERSION, Out, Switch, HasProfile, IsHud
	NS.Core.Profiles = { HUD = NEW_PROFILE, OLD = OLD_PROFILE, HUD2 = HUD2_PROFILE, MAC = MAC_PROFILE, PVP = MAC_PVP_PROFILE, S8 = S8_PROFILE, DESK = TV_DESK, COUCH = TV_COUCH }
end

-- 1.4.0  MAC TRIM and HP CUES -------------------------------------------------
--
-- WHY THIS EXISTS. "Bonhomme-Mac" was cloned from "Bonhomme-TV-Desk", which is
-- the television layout: action button 44, player frame 292x84, chat font 24.
-- The frame sizes got fixed at clone time but everything NOT in that diff --
-- nameplates, cast bars, aura icons -- is still sized for a TV across the room
-- and is enormous on a 14-inch panel at UIScale 0.72 (1 UI unit = 1.84 physical
-- px there). Shrinking it is not taste, it is undoing a wrong inheritance.
--
-- These are ElvUI SETTINGS, not CVars, so they cannot be edited in the
-- SavedVariables file while the client is running -- WoW rewrites that file at
-- logout and would clobber the edit. They CAN be written into ElvUI's live db
-- from here, which is the same route /bhud already uses for UIScale.
--
-- Key paths below are taken from ElvUI's OWN installer and defaults
-- (Game/Shared/General/Install.lua, Game/Shared/Defaults/Profile.lua), not
-- guessed. ElvUI's own preset values are in the comments as a sanity anchor.

-- Shrink-only. A target is applied as min(current, target), so this can never
-- make "too huge" worse, and a value already smaller than the target was
-- deliberate and is left alone.
local TRIM = {
	-- the plate footprint itself (ElvUI default 150 x 30)
	{ "nameplates.clickSize.enemyWidth",              112 },
	{ "nameplates.clickSize.enemyHeight",              20 },
	-- bars on an enemy NPC plate (ElvUI's installer: health 6, castbar 6)
	{ "nameplates.units.ENEMY_NPC.health.height",       8 },
	{ "nameplates.units.ENEMY_NPC.castbar.height",      7 },
	{ "nameplates.units.ENEMY_NPC.buffs.size",         18 },
	{ "nameplates.units.ENEMY_NPC.buffs.height",       18 },
	-- debuffs stay a shade larger than buffs on purpose: a paladin is looking
	-- for what to dispel, and that is the one icon worth reading at a glance.
	{ "nameplates.units.ENEMY_NPC.debuffs.size",       22 },
	{ "nameplates.units.ENEMY_NPC.debuffs.height",     22 },
	-- enemy PLAYERS get the same treatment or a 15v15 is still a wall of plates
	-- 1.6.0: was 8, the same as a friendly plate, which erased the one
	-- colorblind-proof friend/foe cue (size). Shrink-only still applies.
	{ "nameplates.units.ENEMY_PLAYER.health.height",   16 },
	{ "nameplates.units.ENEMY_PLAYER.castbar.height",   7 },
	{ "nameplates.units.ENEMY_PLAYER.buffs.size",      18 },
	{ "nameplates.units.ENEMY_PLAYER.buffs.height",    18 },
	{ "nameplates.units.ENEMY_PLAYER.debuffs.size",    22 },
	{ "nameplates.units.ENEMY_PLAYER.debuffs.height",  22 },
	-- cast bars (ElvUI's installer: height 8, width 231)
	{ "unitframe.units.player.castbar.height",         18 },
	{ "unitframe.units.player.castbar.width",         220 },
	{ "unitframe.units.target.castbar.height",         16 },
	{ "unitframe.units.target.castbar.width",         200 },
}

-- Alpha that reads as current health, using ElvUI's OWN fader rather than
-- fighting it. oUF_Fader's condition is a plain OR chain and the health arm is
--     (element.Health and currentHealth < maxHealth)  ->  MaxAlpha
-- with the else branch going to MinAlpha. So: FULL health is the faded state
-- and ANY damage snaps the frame to full opacity. That direction is the right
-- way round -- losing health must pull the eye, not fade away from it.
--
-- `range` is forced OFF. It is the one other thing that writes this frame's
-- alpha, it is meaningless on your own frame, and leaving it on means two
-- owners of one property. Every other trigger is off too, so health is the
-- ONLY reason this frame changes brightness and the signal stays unambiguous.
local HP_CUES = {
	-- VERIFIED against ElvUI's own Profile.lua defaults, 2026-11-30: the player
	-- fader ships with enable=false but casting, combat, health, hover and power
	-- all TRUE. So switching enable on without switching those off gives a frame
	-- that is opaque almost permanently in a battleground and the health signal
	-- is invisible. Every one of these falses is load-bearing, not tidiness.
	--
	-- There is deliberately no `fader.range` line for the player: that key does
	-- NOT exist on the player unit (range to yourself is meaningless and ElvUI
	-- omits it). The target has it, defaulting true, and it is turned off below.
	{ "unitframe.units.player.fader.enable",   true },
	{ "unitframe.units.player.fader.health",   true },
	{ "unitframe.units.player.fader.combat",   false },
	{ "unitframe.units.player.fader.casting",  false },
	{ "unitframe.units.player.fader.hover",    false },
	{ "unitframe.units.player.fader.power",    false },
	{ "unitframe.units.player.fader.minAlpha", 0.55 },
	{ "unitframe.units.player.fader.maxAlpha", 1 },
	{ "unitframe.units.player.fader.smooth",   0.15 },   -- snappy; 0.33 eases too long for PvP
	{ "unitframe.units.target.fader.enable",   true },
	{ "unitframe.units.target.fader.health",   true },
	{ "unitframe.units.target.fader.range",    false },
	{ "unitframe.units.target.fader.combat",   false },
	{ "unitframe.units.target.fader.casting",  false },
	{ "unitframe.units.target.fader.hover",    false },
	{ "unitframe.units.target.fader.power",    false },
	{ "unitframe.units.target.fader.minAlpha", 0.55 },
	{ "unitframe.units.target.fader.maxAlpha", 1 },
	{ "unitframe.units.target.fader.smooth",   0.15 },
	-- 1.6.0 CORRECTION: the "second, independent cue" that stood here was
	-- colorhealthbyvalue = true. ElvUI skips by-value coloring on Forever
	-- (Elements/Health.lua: "not E.Modern"), so it never drew anything; the
	-- line is gone and the real second cue is the /bhud lowhp screen edge.
	{ "unitframe.colors.healthMultiplier",     0.35 },
}

local function Split(path)
	local parts = {}
	for part in string.gmatch(path, "[^.]+") do parts[#parts + 1] = part end
	return parts
end

-- 1.6.0: a numeric path part ("selection.3") also finds a numeric key
local function Key(t, part)
	if t[part] == nil and tonumber(part) and t[tonumber(part)] ~= nil then return tonumber(part) end
	return part
end

local function DbGet(root, path)
	local t = root
	for _, part in ipairs(Split(path)) do
		if type(t) ~= "table" then return nil end
		t = t[Key(t, part)]
	end
	return t
end

-- Refuses to CREATE anything. A key this addon invents is a key ElvUI never
-- reads: the write succeeds, /bhud reports success, and nothing moves on
-- screen. Requiring the leaf to exist already makes a typo in a path above
-- fail loudly instead of silently. Same rule as TrySet's CVar readback.
local function DbSet(root, path, value)
	local parts = Split(path)
	local t = root
	for i = 1, #parts - 1 do
		if type(t) ~= "table" or type(t[Key(t, parts[i])]) ~= "table" then
			return false, "no table at '" .. parts[i] .. "'"
		end
		t = t[Key(t, parts[i])]
	end
	if type(t) ~= "table" then return false, "parent is not a table" end
	local leaf = Key(t, parts[#parts])
	if t[leaf] == nil then return false, "no such key '" .. leaf .. "'" end
	local before = t[leaf]
	t[leaf] = value
	return true, nil, before
end

local function ElvApply()
	local _, E = ElvProfile()
	if not E then return false end
	local ok = pcall(E.UpdateAll, E)
	if not ok then
		-- fall back to the two modules this actually touches
		if type(E.NamePlates) == "table" then pcall(E.NamePlates.ConfigureAll, E.NamePlates) end
		if type(E.UnitFrames) == "table" then pcall(E.UnitFrames.Update_AllFrames, E.UnitFrames) end
	end
	return true
end
-- 1.9.0: Swing.lua moves the cast bar colour to the character who logs in, through these same refusing helpers
if type(NS) == "table" then NS.Elv = { Profile = ElvProfile, Get = DbGet, Set = DbSet, Apply = ElvApply } end

-- Applies TRIM + HP_CUES and records every previous value, so "/bhud trim undo"
-- is a real undo rather than a second guess. 1.2.1 shipped a Revert() that put
-- back every CVar and silently not the UI scale; not repeating that.
local function Trim(undo, force)
	local prof, E = ElvProfile()
	if not E or type(E.db) ~= "table" then
		Out("ElvUI is not loaded (or has no db yet): nothing to change")
		return false
	end
	if InCombatLockdown() then
		Out("in combat -- try again when the fight ends")
		return false
	end

	if undo then
		local prev = db.trimPrev
		if type(prev) ~= "table" or next(prev) == nil then
			Out("nothing to undo: no trim has been applied")
			return false
		end
		-- 1.6.0: the record belongs to the profile it was taken on; putting Mac values into a TV profile is not an undo
		if db.trimProfile and db.trimProfile ~= prof then
			Out("the trim was applied on profile " .. tostring(db.trimProfile) .. ", not " .. tostring(prof) .. ": switch to it, then /bhud trim undo")
			return false
		end
		local back, failed = 0, 0
		for path, before in pairs(prev) do
			local ok = DbSet(E.db, path, before)
			if ok then back = back + 1 else failed = failed + 1 end
		end
		db.trimPrev, db.trimmed, db.trimProfile = nil, nil, nil
		ElvApply()
		Out(string.format("undone: %d value(s) put back%s", back,
			failed > 0 and (", " .. failed .. " could not be") or ""))
		return true
	end

	-- 1.6.0: the TV layouts are big on purpose; trimming one takes "/bhud trim force"
	if (prof == TV_COUCH or prof == TV_DESK) and not force then
		Out("profile " .. prof .. " is a TV layout and is big on purpose. /bhud trim force if you really mean it.")
		return false
	end
	if db.trimProfile and db.trimProfile ~= prof and type(db.trimPrev) == "table" and next(db.trimPrev) then
		Out("a trim is already recorded on profile " .. tostring(db.trimProfile) .. ": /bhud trim undo there first")
		return false
	end
	local prev = type(db.trimPrev) == "table" and db.trimPrev or {}
	local lines, changed, refused = {}, 0, 0

	for _, row in ipairs(TRIM) do
		local path, target = row[1], row[2]
		local cur = DbGet(E.db, path)
		-- 1.24.0: on the ViewFinity S8 the cast bars are as wide as their frames (240), a size this Mac trim would undo
		if prof == S8_PROFILE and path:find("^unitframe%.") then cur = nil end
		if prof == S8_PROFILE and cur == nil then
			lines[#lines + 1] = "  == " .. path .. " left to the ViewFinity S8 layout"
		elseif type(cur) ~= "number" then
			refused = refused + 1
			lines[#lines + 1] = "  ?? " .. path .. " (not a number on this ElvUI)"
		elseif cur <= target then
			lines[#lines + 1] = string.format("  == %s %s (already at or under %s)", path, tostring(cur), tostring(target))
		else
			local ok, err, before = DbSet(E.db, path, target)
			if ok then
				if prev[path] == nil then prev[path] = before end
				changed = changed + 1
				lines[#lines + 1] = string.format("  -> %s %s to %s", path, tostring(before), tostring(target))
			else
				refused = refused + 1
				lines[#lines + 1] = "  ?? " .. path .. " (" .. tostring(err) .. ")"
			end
		end
	end

	for _, row in ipairs(HP_CUES) do
		local path, want = row[1], row[2]
		local cur = DbGet(E.db, path)
		if cur == want then
			lines[#lines + 1] = string.format("  == %s already %s", path, tostring(want))
		else
			local ok, err, before = DbSet(E.db, path, want)
			if ok then
				if prev[path] == nil then prev[path] = before end
				changed = changed + 1
				lines[#lines + 1] = string.format("  -> %s %s to %s", path, tostring(before), tostring(want))
			else
				refused = refused + 1
				lines[#lines + 1] = "  ?? " .. path .. " (" .. tostring(err) .. ")"
			end
		end
	end

	db.trimPrev = prev
	db.trimmed = true
	db.trimProfile = prof
	ElvApply()

	Out(string.format("trim on profile %s: %d changed, %d refused", tostring(prof), changed, refused))
	for _, l in ipairs(lines) do print(l) end
	if refused > 0 then
		Out("a '??' line means the key is not where this addon expected -- tell me and I will fix the path, do not ignore it")
	end
	Out("full health is now the DIM state on player and target; any damage goes fully opaque. /bhud trim undo puts everything back.")
	return true
end
-- 1.17.0, for /bhud all (All.lua): the trim and whether it was ever run
if type(NS) == "table" and type(NS.Core) == "table" then
	NS.Core.Trim = Trim
	NS.Core.Trimmed = function() return db ~= nil and db.trimmed == true end
end

-- 1.5.0  FPS DIAGNOSIS ---------------------------------------------------------
--
-- WHY. Measured on the live client 2026-11-30 while LP was questing at 20 FPS:
-- the WoW process held a sustained 155% of ONE core over 91 minutes on an
-- 11-core M3 Pro, with no thermal warning, 47% memory free and Spotlight
-- indexing off. So the machine is idle and WoW's own main thread is the ceiling.
-- 20 FPS is ~50 ms a frame of mostly single-threaded work.
--
-- That 50 ms has exactly two plausible owners and nobody had separated them:
--   1. DRAW CALLS -- ground clutter, doodads, view distance, terrain/WMO LOD.
--      All of these were at maximum, and a dense foliage zone is their worst case.
--   2. ADDON LUA -- and the guide addon then in use was ~1,400 files that ran continuously while
--      questing. Never once measured on this machine.
-- Guessing between those two is what this command exists to stop.
--
-- A note on the numbers below: GetAddOnCPUUsage returns CUMULATIVE milliseconds
-- since the profiler started, which is almost useless on its own -- an addon
-- loaded an hour ago looks enormous next to one loaded a minute ago. So this
-- keeps the previous reading and reports the DELTA as ms per second of wall
-- time, which is the only form that compares fairly and the only form that can
-- be put next to a frame budget.

local PERF_CPU = {   -- the draw-call knobs: these cost MAIN-THREAD time
	{ "groundEffectDensity",      32,  "lower" },
	{ "groundEffectDist",         70,  "lower" },
	{ "groundEffectFade",         60,  "lower" },
	{ "graphicsGroundClutter",     2,  "lower" },
	{ "doodadLodScale",           50,  "lower" },
	{ "lodObjectFadeScale",       50,  "lower" },
	-- NOTE THE DIRECTION: cullSize is the size BELOW which an object is culled,
	-- so RAISING it culls more and costs less. It is the one knob here that does
	-- not go the same way as the others, which is exactly how it gets "optimised"
	-- backwards.
	{ "lodObjectCullSize",        40,  "raise" },
	{ "farclip",                1500,  "lower" },
	{ "horizonClip",            2500,  "lower" },
	{ "terrainLodDist",          200,  "lower" },
	{ "wmoLodDist",              150,  "lower" },
	{ "graphicsViewDistance",      4,  "lower" },
	{ "graphicsEnvironmentDetail", 4,  "lower" },
}

-- What the graphics card pays for, never touched by /bhud quiet; /bhud speed lowers them.
-- 1.26.0 CORRECTION: through 1.25.0 this said they are "effectively free" on this chip. That was reasoned on the 14-inch
-- panel (5.9 megapixels) and is wrong on the ViewFinity S8 (8.3). LP's readings there, 22 Dec 2026, Forgotten Pools:
--   16 fps (62.5 ms)   everything as it was
--   23 fps (43.5 ms)   render scale 0.67
--   24-26 (~40 ms)     and /bhud quiet
--   26-28 (~37 ms)     and shadows Low
--   27 (~37 ms)        and SSAO off, another spot: no gain seen
-- 0.67 draws 45% of the pixels, so of the 62.5 ms about 34 went with the pixels and about 28 did not (draw calls, geometry,
-- the interface). The first is the graphics card's; what makes up the second has not been measured apart yet.
local PERF_GPU = { "RenderScale", "graphicsShadowQuality", "shadowMode", "SSAO", "graphicsLiquidDetail", "sunShafts", "graphicsDepthEffects", "graphicsComputeEffects",
                   "MSAAQuality", "graphicsTextureResolution" }

-- 1.26.0  /bhud speed: the 4K speed setting -------------------------------------------------------------------------
-- Lowers what the graphics card pays for at 3840 x 2160 and nothing else, each only when yours is higher (a render scale you
-- type yourself is the exception: that is taken as typed), and puts every one
-- back with /bhud speed undo. Setting one of the game's graphics options moves others with it (shadow quality moves
-- shadowMode and six more), so those are read before and after and kept too, and the undo sets the options first and what they
-- moved last. A setting you change yourself after /bhud speed is yours: the undo leaves it. SSAO is not on the list: off gave
-- LP no gain. Texture resolution is not either: it costs memory, not time.
local Speed = { MIN = 50, MAX = 100, DEFAULT = 67 }
Speed.SET = {
	{ "RenderScale",            0.67, "lower", "render scale" },          -- measured: 16 -> 23
	{ "graphicsShadowQuality",  0,    "lower", "shadows Low" },           -- measured, after quiet: 24-26 -> 26-28
	{ "graphicsLiquidDetail",   1,    "lower", "water Fair" },            -- not measured: reflections draw the scene again, near water
	{ "sunShafts",              0,    "lower", "sun shafts off" },        -- not measured
	{ "graphicsDepthEffects",   0,    "lower", "depth effects off" },     -- not measured
	{ "graphicsComputeEffects", 0,    "lower", "compute effects off" },   -- not measured (volumetric fog)
	{ "MSAAQuality",            0,    "lower", "multisampling off" },     -- not measured; costly by nature when on
	{ "ResampleQuality",        3,    "raise", "FidelityFX upscaling" },  -- costs next to nothing and hides most of the lower render scale
}
Speed.MOVED = { "shadowMode", "shadowTextureSize", "shadowNumCascades", "shadowBlendCascades", "shadowSoft", "shadowCull", "shadowInstancing", "shadowrt", "waterDetail",
	"reflectionMode", "reflectionDownscale", "rippleDetail", "refraction", "DepthBasedOpacity", "OutlineEngineMode", "volumeFogLevel", "volumeFog", "sunShafts" }

function Speed.On() return db ~= nil and type(db.speedPrev) == "table" and next(db.speedPrev) ~= nil end

-- typed: the number is LP's own, so it is obeyed upward as well (a render scale already at 67% could not be raised from
-- here before 1.34.0). "on" passes none and never goes over what you came from.
function Speed.Apply(percent, typed)
	if InCombatLockdown() then Out("speed: nothing changed, you are in a fight. Do it again when that is over.") return false end
	local rec, before, changed, refused = type(db.speedPrev) == "table" and db.speedPrev or {}, {}, {}, {}
	local fresh = next(rec) == nil
	for _, row in ipairs(Speed.SET) do before[row[1]] = GetCVar(row[1]) end
	for _, name in ipairs(Speed.MOVED) do before[name] = GetCVar(name) end
	for _, row in ipairs(Speed.SET) do
		local name, target = row[1], row[2]
		if name == "RenderScale" then target = percent / 100 end
		local cur = tonumber(GetCVar(name))
		if cur ~= nil then
			local top = name == "RenderScale" and rec[name] and tonumber(rec[name][1]) or cur
			local want = row[3] == "raise" and math.max(cur, target) or math.min(top, target)
			if typed and name == "RenderScale" then want = target end
			if math.abs(want - cur) > 0.0051 then
				if TrySet(name, want) then changed[#changed + 1] = name == "RenderScale" and ("render scale " .. math.floor(want * 100 + 0.5) .. "%") or row[4]
				else refused[#refused + 1] = name end
			end
		end
	end
	for name, was in pairs(before) do
		local now = GetCVar(name)
		if rec[name] then rec[name][2] = now
		elseif now ~= nil and not Same(now, was) then rec[name] = { was, now } end
	end
	db.speedPrev = next(rec) ~= nil and rec or nil
	Out("speed: " .. (#changed > 0 and table.concat(changed, ", ") or "every setting on its list is already at or under its speed value, nothing changed")
		.. (#refused > 0 and (". Refused by this client: " .. table.concat(refused, ", ")) or "") .. "."
		.. (Speed.On() and " /bhud speed undo puts back exactly what you had" .. (fresh and "." or " before the first one.") or ""))
	if #changed > 0 then
		-- the readings of before say nothing about this
		Speed.Reset()
		Out("Stand still ten seconds, then /bhud fps." .. (type(db.perfPrev) == "table" and next(db.perfPrev) and "" or " /bhud quiet lowers the draw distance on top of it."))
	end
	return true
end


function Speed.Undo(quiet)
	if not Speed.On() then if not quiet then Out("speed: nothing to put back, /bhud speed on has not changed anything.") end return false end
	if InCombatLockdown() then Out("speed: nothing changed, you are in a fight. Do it again when that is over.") return false end
	local rec, isSet, yours, left, back = db.speedPrev, {}, {}, nil, 0
	for name, r in pairs(rec) do if not Same(GetCVar(name), r[2]) then yours[name] = true end end
	local function put(name)
		local r = rec[name]
		if not r or yours[name] then return end
		if Same(GetCVar(name), r[1]) or TrySet(name, r[1]) then back = back + 1 else left = left or {} left[name] = r end
	end
	for _, row in ipairs(Speed.SET) do isSet[row[1]] = true put(row[1]) end
	for name in pairs(rec) do if not isSet[name] then put(name) end end
	-- the last one put back may have moved one put back before it
	for name, r in pairs(rec) do if not yours[name] and not (left and left[name]) and not Same(GetCVar(name), r[1]) then TrySet(name, r[1]) end end
	db.speedPrev = left
	local kept = {}
	for name in pairs(yours) do kept[#kept + 1] = name end
	table.sort(kept)
	Out("speed: " .. back .. " graphics setting(s) back as they were" .. (#kept > 0 and (". Changed by you since and left: " .. table.concat(kept, ", ")) or "")
		.. (left and ". Some were refused and are still kept: /bhud speed undo again." or "."))
	return true
end

S8.SpeedUndo = Speed.Undo

function Speed.Line()
	local parts = {}
	for _, row in ipairs(Speed.SET) do
		local v = GetCVar(row[1])
		if v ~= nil and row[1] ~= "ResampleQuality" then parts[#parts + 1] = row[1]:gsub("^graphics", "") .. " " .. (tonumber(v) and ("%.4g"):format(tonumber(v)) or v) end
	end
	return table.concat(parts, ", ")
end

function Speed.Command(arg)
	if not (GetCVar and SetCVar) then Out("speed: this client gives no access to its settings") return end
	if arg == "on" then Speed.Apply(Speed.DEFAULT) return end
	if arg == "undo" or arg == "off" then Speed.Undo() return end
	local n = Util.Num((arg:gsub("%%$", "")))
	if n and n >= Speed.MIN and n <= Speed.MAX then Speed.Apply(n, true) return end
	if arg ~= "" and arg ~= "status" then Out("usage: /bhud speed  |  /bhud speed on  |  /bhud speed 50 to 100 (the render scale in percent, 67 by default)  |  /bhud speed undo") return end
	Out("speed: " .. (Speed.On() and "on. /bhud speed undo puts back what you had." or "off. /bhud speed on lowers what the graphics card pays for at 4K, /bhud speed undo puts it back.") .. " Now: " .. Speed.Line() .. ".")
end

local fpsPrev   -- { t = GetTime(), cpu = { [addon] = ms } }

-- FRAME-TIME DISTRIBUTION ------------------------------------------------------
-- "Fluidity" and "average FPS" are different quantities and optimising the
-- second can make the first worse. A steady 25 fps is 40 ms every frame and
-- feels smooth; a 40 fps average that spends one frame in twenty at 200 ms
-- feels broken, and reports a HIGHER number. GetFramerate() is a smoothed
-- average and cannot see that at all.
--
-- So this records the actual per-frame delta into a ring buffer and reports
-- percentiles. p99 and the stutter count are the numbers that correspond to
-- what the eye calls smooth; the average is the one that lies.
--
-- Cost of collecting it: one table store per frame. That is far below the
-- throttled aura refresh this addon already does, and it is the only way to
-- answer the question that was asked.
local FT_N = 1024
local ftBuf, ftIdx, ftCount = {}, 0, 0
local ftFrame = CreateFrame("Frame")
ftFrame:SetScript("OnUpdate", function(_, elapsed)
	ftIdx = (ftIdx % FT_N) + 1
	ftBuf[ftIdx] = elapsed * 1000
	if ftCount < FT_N then ftCount = ftCount + 1 end
end)

local function FrameTimes()
	if ftCount < 30 then return nil end
	local t = {}
	for i = 1, ftCount do t[i] = ftBuf[i] end
	table.sort(t)
	local function pct(p)
		local i = math.max(1, math.min(#t, math.floor(#t * p + 0.5)))
		return t[i]
	end
	local sum = 0
	for i = 1, #t do sum = sum + t[i] end
	local med = pct(0.50)
	-- a "stutter" is a frame that took more than twice the median: that is the
	-- hitch you actually notice, and it is invisible in an average
	local stut = 0
	for i = 1, #t do if t[i] > med * 2 then stut = stut + 1 end end
	return { n = #t, avg = sum / #t, p50 = med, p95 = pct(0.95),
	         p99 = pct(0.99), max = t[#t], min = t[1], stutters = stut }
end


local function AddonCount()
	if C_AddOns and C_AddOns.GetNumAddOns then return C_AddOns.GetNumAddOns() end
	if GetNumAddOns then return GetNumAddOns() end
	return 0
end

local function AddonName(i)
	if C_AddOns and C_AddOns.GetAddOnInfo then
		local n = C_AddOns.GetAddOnInfo(i)
		return n
	end
	if GetAddOnInfo then return (GetAddOnInfo(i)) end
end

local function AddonLoaded(i)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(i) end
	if IsAddOnLoaded then return IsAddOnLoaded(i) end
	return true
end

local function LuaMemory()
	if not UpdateAddOnMemoryUsage or not pcall(UpdateAddOnMemoryUsage) then return nil end
	local rows, total = {}, 0
	for i = 1, AddonCount() do
		local name = AddonName(i)
		if name and AddonLoaded(i) then
			local okK, got = pcall(GetAddOnMemoryUsage, i)      -- 1.16.0: a client without the call reads as 0, not an error
			local kb = okK and tonumber(got) or 0
			total = total + kb
			if kb > 64 then rows[#rows + 1] = { name, kb } end
		end
	end
	table.sort(rows, function(a, b) return a[2] > b[2] end)
	-- pcall, not just an existence check: the symbol can be present and still
	-- refuse the call on a non-standard interpreter, and one diagnostic line is
	-- never worth taking the whole report down with it.
	local okHeap, heap = pcall(collectgarbage, "count")
	return rows, total, (okHeap and type(heap) == "number") and heap or 0
end

function Speed.Reset() ftBuf, ftIdx, ftCount, fpsPrev = {}, 0, 0, nil end

-- 1.26.0: /bhud fps in five short lines that fit the chat. The long report stood in 25 and its top scrolled away before LP
-- could read which addons hold the memory; it is /bhud fps all now. With the script profiler on, both give the addons' share.
function Speed.Short()
	local fps = GetFramerate and GetFramerate() or 0
	local ft = FrameTimes()
	local ms = fps > 0 and 1000 / fps or 0
	local pace = not ft and "sample still filling, ask again in a few seconds"
		or (ft.stutters / ft.n >= 0.01 or ft.max >= 4 * ft.p50) and ("%d of %d frames hitched, worst %.0f ms: stutter, no graphics setting mends it"):format(ft.stutters, ft.n, ft.max)
		or ("even, 99 in 100 frames under %.0f ms"):format(ft.p99)
	Out(("%.0f fps, %.0f ms a frame; %s"):format(fps, ms, pace))
	Out("graphics card: " .. Speed.Line() .. (Speed.On() and " (/bhud speed is on, speed undo puts it back)" or " (/bhud speed on lowers these)"))
	Out("draw distance: " .. (type(db.perfPrev) == "table" and next(db.perfPrev) and "lowered by /bhud quiet (/bhud loud puts it back)" or "as you set it (/bhud quiet lowers it)"))
	local rows, total = LuaMemory()
	if rows then
		local top = {}
		for i = 1, math.min(#rows, 6) do top[i] = ("%s %.0f"):format(rows[i][1], rows[i][2] / 1024) end
		Out(("addon memory %.0f MB: %s"):format(total / 1024, table.concat(top, ", ")))
	end
	if GetCVar("scriptProfile") == "1" and UpdateAddOnCPUUsage then
		pcall(UpdateAddOnCPUUsage)
		local now, cpu, sum, list = GetTime(), {}, 0, {}
		for i = 1, AddonCount() do
			local name = AddonName(i)
			if name and AddonLoaded(i) then local ok, v = pcall(GetAddOnCPUUsage, i) cpu[name] = ok and tonumber(v) or 0 end
		end
		local dt = fpsPrev and now - fpsPrev.t
		if not dt then Out("addon time: first reading taken, /bhud fps again in 15 seconds gives each addon's share")
		elseif dt < 2 then Out("addon time: too soon, wait a few seconds") return
		else
			for name, v in pairs(cpu) do local r = (v - (fpsPrev.cpu[name] or 0)) / dt if r > 0.01 then list[#list + 1] = { name, r } sum = sum + r end end
			table.sort(list, function(a, b) return a[2] > b[2] end)
			local top = {}
			for i = 1, math.min(#list, 6) do top[i] = ("%s %.1f"):format(list[i][1], fps > 0 and list[i][2] / fps or 0) end
			Out(("addon time %.1f ms of each %.0f ms frame: %s"):format(fps > 0 and sum / fps or 0, ms, table.concat(top, ", ")))
		end
		fpsPrev = { t = now, cpu = cpu }
	else
		Out("addon time is not measured (the script profiler is off). /bhud fps all is the long report")
	end
end

local function FpsReport()
	local fps = GetFramerate and GetFramerate() or 0
	local budget = fps > 0 and (1000 / fps) or 0
	Out(string.format("%.1f fps  =  %.1f ms per frame  (GetFramerate is a SMOOTHED average)", fps, budget))

	-- The distribution is the answer to "is it smooth", and it disagrees with the
	-- average often enough to be worth printing first.
	local ft = FrameTimes()
	if not ft then
		Out("frame-time sample still filling -- play for a few seconds and ask again")
	else
		Out(string.format("frame times over the last %d frames, ms:", ft.n))
		print(string.format("   best %.1f   median %.1f   p95 %.1f   p99 %.1f   WORST %.1f",
			ft.min, ft.p50, ft.p95, ft.p99, ft.max))
		local ratio    = ft.p50 > 0 and (ft.p99 / ft.p50) or 0
		local maxRatio = ft.p50 > 0 and (ft.max / ft.p50) or 0
		local stutPct  = ft.n > 0 and (ft.stutters / ft.n * 100) or 0
		print(string.format("   %d of %d frames took over twice the median (%.2f%%);  worst was %.1fx the median",
			ft.stutters, ft.n, stutPct, maxRatio))

		-- The verdict deliberately does NOT rest on p99/median alone. With, say,
		-- two 400 ms hitches in 200 frames, the 99th percentile sits just BELOW
		-- both of them, the ratio reads 1.0, and a p99-only rule calls that
		-- "evenly paced" while the eye plainly sees two lurches. So the trigger
		-- is whichever of three signals fires first: the tail ratio, the share
		-- of frames past 2x median, or how bad the single worst frame was.
		if stutPct >= 1.0 or maxRatio >= 4 or ratio >= 3 then
			Out(string.format("VERDICT: badly uneven (%.2f%% of frames hitch, worst %.1fx median).", stutPct, maxRatio))
			Out("  This is STUTTER, not low framerate -- turning settings DOWN will not fix it.")
			Out("  Suspects, in order: Lua garbage collection (see the heap below), asset")
			Out("  streaming off disk, or another process. None of them is a graphics setting.")
		elseif stutPct >= 0.3 or ratio >= 1.8 then
			Out(string.format("VERDICT: some unevenness (%.2f%% hitching, p99 %.1fx median) on top of the average.",
				stutPct, ratio))
		else
			Out(string.format("VERDICT: evenly paced (p99 %.1fx median, worst %.1fx, no hitching).", ratio, maxRatio))
			Out("  So this is a low but STEADY framerate: the cost is in EVERY frame, which")
			Out("  means per-frame work -- draw calls or addon Lua -- not stutter.")
		end
	end

	-- The profiler is off by default and needs a reload to START collecting, so
	-- say that plainly instead of reporting zeros that look like good news.
	local sp = GetCVar and GetCVar("scriptProfile")
	if sp ~= "1" then
		Out("addon CPU is NOT being collected (scriptProfile is off).")
		Out("  turn it on once:  /console scriptProfile 1   then  /reload")
		Out("  it costs a little performance itself, so turn it back off after.")
	else
		if not UpdateAddOnCPUUsage then
			Out("this client has no UpdateAddOnCPUUsage; cannot measure addons")
		else
			pcall(UpdateAddOnCPUUsage)
			local now, cpu = GetTime(), {}
			local n = AddonCount()
			for i = 1, n do
				local name = AddonName(i)
				if name and AddonLoaded(i) then
					local okC, ms = pcall(GetAddOnCPUUsage, i)   -- 1.16.0: as above
					cpu[name] = okC and tonumber(ms) or 0
				end
			end
			if not fpsPrev then
				Out(string.format("baseline taken over %d addons -- run /bhud fps again in "
					.. "10-20 s while standing still, and again while running, to get a rate", n))
			else
				local dt = now - fpsPrev.t
				if dt < 2 then
					Out("too soon -- wait a few seconds so the delta means something")
				else
					local rows = {}
					for name, ms in pairs(cpu) do
						local was = fpsPrev.cpu[name] or 0
						local rate = (ms - was) / dt            -- ms of CPU per second of wall time
						if rate > 0.01 then rows[#rows + 1] = { name, rate } end
					end
					table.sort(rows, function(a, b) return a[2] > b[2] end)
					Out(string.format("addon CPU over the last %.0f s, ms per second "
						.. "(and share of a %.1f ms frame):", dt, budget))
					local total = 0
					for i = 1, math.min(#rows, 8) do
						local name, rate = rows[i][1], rows[i][2]
						total = total + rate
						-- ms/s divided by fps = ms spent in this addon per frame
						local perFrame = fps > 0 and (rate / fps) or 0
						print(string.format("   %-26s %6.2f ms/s   %5.2f ms/frame  %4.1f%% of the frame",
							name, rate, perFrame, budget > 0 and (perFrame / budget * 100) or 0))
					end
					for i = 9, #rows do total = total + rows[i][2] end
					local allPerFrame = fps > 0 and (total / fps) or 0
					Out(string.format("ALL addons: %.2f ms/s = %.2f ms of every %.1f ms frame (%.0f%%)",
						total, allPerFrame, budget, budget > 0 and (allPerFrame / budget * 100) or 0))
					Out("if that share is small, the 50 ms is draw calls, not Lua -- /bhud quiet tests that")
				end
			end
			fpsPrev = { t = now, cpu = cpu }
		end
	end

	-- Lua heap and per-addon memory. This is here because GC pauses are a
	-- leading cause of stutter and fixing them costs NO graphics quality at all,
	-- which makes it the first place to look for a smoother game with
	-- nothing turned down.
	local rows, total, heap = LuaMemory()
	if rows then
		Out(string.format("Lua heap %.1f MB total; addon memory (GC pauses scale with this):",
			heap / 1024))
		for i = 1, math.min(#rows, 6) do
			print(string.format("   %-26s %8.0f KB", rows[i][1], rows[i][2]))
		end
		Out(string.format("addons account for %.1f MB of it", total / 1024))
		if heap > 120 * 1024 then
			Out("that heap is large enough for collection pauses to be visible as hitching")
		end
	end

	Out("draw-call knobs (MAIN-THREAD cost -- this is what /bhud quiet changes):")
	local line = "  "
	for _, row in ipairs(PERF_CPU) do
		line = line .. row[1] .. "=" .. tostring(GetCVar and GetCVar(row[1]) or "?") .. "  "
		if #line > 100 then print(line) line = "  " end
	end
	if line ~= "  " then print(line) end
	line = "  "
	for _, name in ipairs(PERF_GPU) do
		line = line .. name .. "=" .. tostring(GetCVar and GetCVar(name) or "?") .. "  "
	end
	Out("graphics card knobs (what 4K costs most; /bhud speed lowers these, /bhud quiet leaves them alone):")
	print(line)
end

-- Live A/B. Records every previous value so "loud" is a real restore, same rule
-- as Trim: a change you cannot reverse is not an experiment.
local function Quiet(restore)
	if not (GetCVar and SetCVar) then Out("no CVar access") return end
	if restore then
		local prev = db.perfPrev
		if type(prev) ~= "table" or next(prev) == nil then
			Out("nothing to restore -- /bhud quiet was never run on this character")
			return
		end
		local back = 0
		for name, value in pairs(prev) do
			if TrySet(name, value) then back = back + 1 end
		end
		db.perfPrev = nil
		Out(string.format("restored %d draw-call setting(s). /bhud fps to see the framerate", back))
		return
	end
	local prev = type(db.perfPrev) == "table" and db.perfPrev or {}
	local changed = 0
	for _, row in ipairs(PERF_CPU) do
		local name, target, dir = row[1], row[2], row[3]
		local cur = tonumber(GetCVar(name))
		if cur == nil then
			Out("  ?? " .. name .. " not present on this client")
		else
			-- respect each knob's own direction; cullSize is the inverted one
			local want = (dir == "raise") and math.max(cur, target) or math.min(cur, target)
			if want ~= cur then
				if prev[name] == nil then prev[name] = cur end
				if TrySet(name, want) then changed = changed + 1 end
			end
		end
	end
	db.perfPrev = prev
	Out(string.format("quiet: %d draw-call setting(s) reduced. Graphics card settings untouched (/bhud speed).", changed))
	Out("check the framerate now, then /bhud loud to put it all back exactly.")
end


-- 1.6.0  COLORS and LOW-HEALTH EDGE ------------------------------------------
--
-- PALETTE. One PvP palette across ElvUI, this addon and N64HUD, chosen so that
-- no two things you must tell apart in a fight differ ONLY by red vs green:
--   * gold = "kick it", grey = "shielded, save the kick", white flash = kicked
--   * red is reserved for ONE meaning: you are about to die (the edge below)
--   * debuff types follow the Okabe-Ito colorblind set, so Disease (orange)
--     and Poison (blue-green) no longer collapse into the same olive
--   * friendly NPC "selection" goes blue, so hostile red vs friendly is not a
--     red/green call
-- "/bhud colors" only READS and prints. "/bhud colors apply" writes the values
-- into ElvUI's live db for the profile in use (never the SavedVariables file),
-- records every previous value, and "/bhud colors undo" puts them back.
-- DbSet refuses to create keys, so a path this ElvUI does not have is reported
-- as "??" instead of silently doing nothing.

local function Hex(h)
	return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end

-- { label, hex or value, path, path, ... }. A hex entry writes .r .g .b of each
-- path (alpha untouched); any other value is written as is.
local PALETTE = {
	{ "Cast bar, interruptible (gold = kick it)",      "FFD700", "unitframe.colors.castColor", "nameplates.colors.castColor" },
	{ "Cast bar, not interruptible (grey = save kick)", "8E8E9E", "unitframe.colors.castNoInterrupt", "nameplates.colors.castNoInterruptColor" },
	{ "Cast bar, interrupted (white flash)",           "E6E6E6", "unitframe.colors.castInterruptedColor", "nameplates.colors.castInterruptedColor" },
	{ "Mana",                                           "3380FF", "unitframe.colors.power.MANA", "nameplates.colors.power.MANA" },
	{ "Target glow (frames and plates)",                "FFFFFF", "unitframe.colors.frameGlow.targetGlow.color", "nameplates.colors.glowColor" },
	{ "Focus glow",                                     "FFE14D", "unitframe.colors.frameGlow.focusGlow.color" },
	{ "Debuff: Magic",                                  "3399FF", "unitframe.colors.debuffHighlight.Magic", "general.debuffColors.Magic" },
	{ "Debuff: Curse",                                  "CC79A7", "unitframe.colors.debuffHighlight.Curse", "general.debuffColors.Curse" },
	{ "Debuff: Disease",                                "E69F00", "unitframe.colors.debuffHighlight.Disease", "general.debuffColors.Disease" },
	{ "Debuff: Poison",                                 "00C08B", "unitframe.colors.debuffHighlight.Poison", "general.debuffColors.Poison" },
	{ "Friendly NPC (selection)",                       "4DA6FF", "unitframe.colors.selection.3", "nameplates.colors.selection.3" },
	{ "Empty part of health bars (black)",              "000000", "unitframe.colors.health_backdrop" },
	{ "Use the black empty part",                       true,     "unitframe.colors.customhealthbackdrop" },
	{ "Own and target health in class color",           true,     "unitframe.colors.healthclass" },
	{ "Target glow: fixed white, not class",            false,    "unitframe.colors.frameGlow.targetGlow.class" },
	{ "Focus glow on",                                  true,     "unitframe.colors.frameGlow.focusGlow.enable" },
	{ "Focus glow: fixed yellow, not class",            false,    "unitframe.colors.frameGlow.focusGlow.class" },
	{ "Enemy player plates in class color",             true,     "nameplates.units.ENEMY_PLAYER.health.useClassColor" },
	{ "Friendly player plates in class color",          true,     "nameplates.units.FRIENDLY_PLAYER.health.useClassColor" },
	-- the trim conflict: /bhud trim (1.4.0) took enemy PLAYER plates down to 8,
	-- the same as friendlies, so plate size no longer said friend or foe.
	-- Size is the colorblind-proof cue, so it is put back: enemy players 16,
	-- enemy NPCs stay at the trimmed 8, friendly players 7.
	{ "Enemy player plate height",                      16,       "nameplates.units.ENEMY_PLAYER.health.height" },
	{ "Friendly player plate height",                   7,        "nameplates.units.FRIENDLY_PLAYER.health.height" },
}


-- 1.6.0 to 1.27.0 kept the nameplate auras here (/bhud plates); 1.28.0 moved them to Plates.lua, which still undoes what they wrote.

-- 1.7.2  BARS: explicit coloring for the unit frames, same machinery as PALETTE (/bhud bars, /bhud bars apply,
-- /bhud bars undo). Every key was read from ElvUI's own defaults (Defaults/Profile.lua); DbSet refuses to create keys,
-- so a path this ElvUI does not have shows as "??" instead of doing nothing.
--   health: class color for players, reaction color for NPCs (never the selection palette, never see-through)
--   power: by power type, never by class
--   text: smooth OUTLINE (ElvUI's default for unit frames is MONOCHROMEOUTLINE, which is jagged)
--   1.7.4: no portrait key here any more. 1.7.3 switched ElvUI's portrait overlay off in this list; the portrait is now
--   set up by /bhud portrait elvui, and /bhud bars undo still puts back what a 1.7.3 /bhud bars apply changed.
local BARS = {
	{ "Player health in class color",                    true,     "unitframe.colors.healthclass" },
	{ "NPC health by reaction (players stay class)",      false,    "unitframe.colors.forcehealthreaction" },
	{ "Class and reaction, not the selection palette",    false,    "unitframe.colors.healthselection" },
	{ "Health bars solid, not see-through",               false,    "unitframe.colors.transparentHealth" },
	{ "Power bars solid, not see-through",                false,    "unitframe.colors.transparentPower" },
	{ "Power by power type, not by class",                false,    "unitframe.colors.powerclass", "unitframe.colors.powerselection" },
	{ "Mana (blue)",                                      "3380FF", "unitframe.colors.power.MANA" },
	{ "Rage (vermillion, not the dying red)",             "D55E00", "unitframe.colors.power.RAGE" },
	{ "Energy (yellow)",                                  "F0E442", "unitframe.colors.power.ENERGY" },
	{ "Friendly NPC health (blue, not green)",            "4DA6FF", "unitframe.colors.reaction.5", "unitframe.colors.reaction.6", "unitframe.colors.reaction.7" },
	{ "Unit-frame text: smooth outline",                  "=OUTLINE", "unitframe.fontOutline" },
}

local function Swatch(hex)
	local r, g, b = Hex(hex)
	return ("|TInterface\\Buttons\\WHITE8X8:12:24:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
end

local function ToHex(t)
	if type(t) ~= "table" or type(t.r) ~= "number" then return nil end
	local function c(v) return math.max(0, math.min(255, math.floor(v * 255 + 0.5))) end
	return ("%02X%02X%02X"):format(c(t.r), c(t.g), c(t.b))
end

-- every leaf a palette entry writes: { path, wanted value }
local function Leaves(row)
	local out, want = {}, row[2]
	for i = 3, #row do
		if type(want) == "string" and want:sub(1, 1) == "=" then
			out[#out + 1] = { row[i], want:sub(2) }
		elseif type(want) == "string" then
			local r, g, b = Hex(want)
			out[#out + 1] = { row[i] .. ".r", r }
			out[#out + 1] = { row[i] .. ".g", g }
			out[#out + 1] = { row[i] .. ".b", b }
		else
			out[#out + 1] = { row[i], want }
		end
	end
	return out
end

local function Near(a, b)
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.003 end
	return a == b
end

local function ColorsPreview(set, title, cmd)
	set, title, cmd = set or PALETTE, title or "PvP palette 1.6.0", cmd or "colors"
	local prof, E = ElvProfile()
	Out(title .. (prof and (" vs profile " .. prof) or " (ElvUI not loaded: proposal only)"))
	local diff = 0
	for _, row in ipairs(set) do
		local want, state = row[2], "ok"
		local isColor = type(want) == "string" and want:sub(1, 1) ~= "="
		if E and type(E.db) == "table" then
			local missing, differs = false, false
			for _, leaf in ipairs(Leaves(row)) do
				local cur = DbGet(E.db, leaf[1])
				if cur == nil then missing = true elseif not Near(cur, leaf[2]) then differs = true end
			end
			if missing then state = "|cff8e8e9e?? not on this ElvUI|r"
			elseif differs then
				diff = diff + 1
				local cur = DbGet(E.db, row[3])
				state = "|cffffd700differs|r" .. (isColor and ToHex(cur) and (" (now " .. Swatch(ToHex(cur)) .. " " .. ToHex(cur) .. ")") or (" (now " .. tostring(cur) .. ")"))
			end
		else
			state = ""
		end
		local shown = isColor and (Swatch(want) .. " #" .. want) or (type(want) == "string" and want:sub(2) or tostring(want))
		print(("   %s  %s  %s"):format(shown, row[1], state))
	end
	if set == PALETTE then
		print(("   %s #F5232B  Low-health screen edge (BonhommeHUD), %s"):format(Swatch("F5232B"), "see /bhud lowhp"))
	end
	if E then
		Out(diff == 0 and "every value already matches." or (diff .. " row(s) differ. /bhud " .. cmd .. " apply writes them (undo: /bhud " .. cmd .. " undo)."))
	end
end

local EP = {}                  -- 1.7.4: ElvUI portrait helpers (one local: a Lua 5.1 chunk holds at most 200); filled in below

local function ColorsApply(undo, set, store, cmd)
	set, store, cmd = set or PALETTE, store or "colorPrev", cmd or "colors"
	local prof, E = ElvProfile()
	if not E or type(E.db) ~= "table" then Out("ElvUI is not loaded: nothing to change") return false end
	if InCombatLockdown() then Out("in combat -- try again when the fight ends") return false end
	if not prof then Out("cannot read the ElvUI profile in use: nothing changed") return false end
	db[store] = type(db[store]) == "table" and db[store] or {}
	if undo then
		local prev = db[store][prof]
		if type(prev) ~= "table" or next(prev) == nil then
			Out("nothing to undo on profile " .. prof .. " (/bhud " .. cmd .. " apply was never run there)")
			return false
		end
		local back, failed, kept = 0, 0, 0
		for path, before in pairs(prev) do
			-- 1.7.4: a 1.7.3 /bhud bars apply also switched ElvUI's portrait overlay off. That value is put back, unless
			-- /bhud portrait elvui is active on this profile: then the overlay is ElvUI's portrait's and the old value
			-- goes into its undo record instead.
			if cmd == "bars" and EP.keep and EP.keep(prof, path, before) then kept = kept + 1
			elseif DbSet(E.db, path, before) then back = back + 1 else failed = failed + 1 end
		end
		db[store][prof] = nil
		if cmd == "cast" then db.castOff = type(db.castOff) == "table" and db.castOff or {} db.castOff[prof] = true end      -- 1.26.0: the login leaves it so
		if type(E.UpdateDispelColors) == "function" then pcall(E.UpdateDispelColors, E) end
		ElvApply()
		Out((cmd .. " undone on %s: %d value(s) put back%s%s"):format(prof, back, failed > 0 and (", " .. failed .. " could not be") or "",
			kept > 0 and (", " .. kept .. " portrait value(s) left for /bhud portrait elvui undo") or ""))
		return true
	end
	if prof == OLD_PROFILE then
		Out("\"" .. OLD_PROFILE .. "\" is your untouched fallback: switch to a HUD profile first (/bhud mac, /bhud desk, /bhud tv)")
		return false
	end
	local prev = type(db[store][prof]) == "table" and db[store][prof] or {}
	local changed, refused = 0, 0
	for _, row in ipairs(set) do
		for _, leaf in ipairs(Leaves(row)) do
			local cur = DbGet(E.db, leaf[1])
			if cur == nil then
				refused = refused + 1
				print("  ?? " .. leaf[1] .. " (not on this ElvUI)")
			elseif not Near(cur, leaf[2]) then
				local ok, err, before = DbSet(E.db, leaf[1], leaf[2])
				if ok then
					if prev[leaf[1]] == nil then prev[leaf[1]] = before end
					changed = changed + 1
				else
					refused = refused + 1
					print("  ?? " .. leaf[1] .. " (" .. tostring(err) .. ")")
				end
			end
		end
	end
	db[store][prof] = prev
	if cmd == "cast" and type(db.castOff) == "table" then db.castOff[prof] = nil end
	if type(E.UpdateDispelColors) == "function" then pcall(E.UpdateDispelColors, E) end
	ElvApply()
	Out((cmd .. " on %s: %d value(s) changed, %d refused. /bhud " .. cmd .. " undo puts them back."):format(prof, changed, refused))
	return true
end

-- LOW-HEALTH EDGE. ElvUI's own threshold coloring (Health Breakpoint, by-value
-- gradient, nameplate low-health glow) is switched off on Forever's client
-- (E.Modern), so this draws it: a red frame around the screen edge when YOUR
-- health is at or under the line, pulsing under half of it. Pulsing is the
-- non-color half of the cue. It reads only the player's own health, sits in
-- the BACKGROUND strata (under every bar and frame), takes no mouse input and
-- is not a secure frame, so it can show and hide in combat.
local LOWHP_DEFAULT = { PRIEST = 35, PALADIN = 40, SHAMAN = 40 }
local DANGER = { 0.961, 0.137, 0.169 }   -- 1.15.0: palette v2 firetruck #F5232B (was #FF2A2A)
local lFrame, lPulse, lTestUntil, lAccum, lClock = nil, false, 0, 0, 0
local lSecret = false

local function LowPct()
	local _, class = UnitClass("player")
	local t = db and type(db.lowhp) == "table" and type(db.lowhp.pct) == "table" and db.lowhp.pct
	return (t and tonumber(t[class or ""])) or LOWHP_DEFAULT[class or ""] or 35, class
end

local function LowTex(f, layer)
	local t = f:CreateTexture(nil, layer or "BACKGROUND")
	if t.SetColorTexture then t:SetColorTexture(DANGER[1], DANGER[2], DANGER[3], 1)
	else t:SetTexture("Interface\\Buttons\\WHITE8X8") t:SetVertexColor(DANGER[1], DANGER[2], DANGER[3], 1) end
	return t
end

local function BuildLowFrame()
	if lFrame then return lFrame end
	lFrame = CreateFrame("Frame", "BonhommeHUDLowHP", UIParent)
	lFrame:SetAllPoints(UIParent)
	lFrame:SetFrameStrata("BACKGROUND")
	if lFrame.EnableMouse then lFrame:EnableMouse(false) end
	local function edge(th, a)
		local top, bot, lef, rig = LowTex(lFrame), LowTex(lFrame), LowTex(lFrame), LowTex(lFrame)
		top:SetPoint("TOPLEFT") top:SetPoint("TOPRIGHT") top:SetHeight(th)
		bot:SetPoint("BOTTOMLEFT") bot:SetPoint("BOTTOMRIGHT") bot:SetHeight(th)
		lef:SetPoint("TOPLEFT") lef:SetPoint("BOTTOMLEFT") lef:SetWidth(th)
		rig:SetPoint("TOPRIGHT") rig:SetPoint("BOTTOMRIGHT") rig:SetWidth(th)
		for _, t in ipairs({ top, bot, lef, rig }) do t:SetAlpha(a) end
	end
	edge(6, 1)       -- hard line
	edge(18, 0.25)   -- soft glow behind it
	lFrame:Hide()
	lFrame:SetScript("OnUpdate", function(self, elapsed)
		lClock = lClock + elapsed
		lAccum = lAccum + elapsed
		if lAccum < 0.03 then return end
		lAccum = 0
		if lPulse then
			self:SetAlpha(0.35 + 0.65 * math.abs(math.sin(lClock * math.pi * 1.5)))
		else
			self:SetAlpha(0.8)
		end
	end)
	return lFrame
end

-- returns "shown", "pulse", "hidden" or a reason; never errors
local function LowEvaluate()
	if not db or type(db.lowhp) ~= "table" then return "no db" end
	local now = GetTime and GetTime() or 0
	if lTestUntil > now then
		BuildLowFrame() lPulse = true lFrame:Show() return "pulse"
	end
	if not db.lowhp.on then if lFrame then lFrame:Hide() end return "off" end
	local okH, hp = pcall(UnitHealth, "player")
	local okM, max = pcall(UnitHealthMax, "player")
	if type(issecretvalue) == "function" then
		local s1, a = pcall(issecretvalue, hp)
		local s2, b = pcall(issecretvalue, max)
		if not s1 or not s2 or a or b then
			lSecret = true
			if lFrame then lFrame:Hide() end
			return "secret"
		end
	end
	if not okH or not okM or type(hp) ~= "number" or type(max) ~= "number" or max <= 0 then
		if lFrame then lFrame:Hide() end return "no health"
	end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then
		if lFrame then lFrame:Hide() end return "dead"
	end
	local pct, line = hp / max * 100, LowPct()
	if pct <= line then
		BuildLowFrame()
		lPulse = pct <= line / 2
		lFrame:Show()
		return lPulse and "pulse" or "shown"
	end
	if lFrame then lFrame:Hide() end
	return "hidden"
end

local lEvents = CreateFrame("Frame")
-- 1.16.0: UNIT_HEALTH and UNIT_MAXHEALTH for your own unit only where the client can filter them: in a battleground
-- they fire for every unit in sight, and each one used to reach this handler to be turned away
lEvents.list = { "PLAYER_ENTERING_WORLD", "UNIT_HEALTH", "UNIT_MAXHEALTH", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }
for _, ev in ipairs(lEvents.list) do
	if ev == "UNIT_HEALTH" or ev == "UNIT_MAXHEALTH" then Util.OwnUnitEvent(lEvents, ev) else pcall(lEvents.RegisterEvent, lEvents, ev) end
end
lEvents:SetScript("OnEvent", function(_, event, unit)
	if (event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH") and unit ~= "player" then return end
	local ok, err = pcall(LowEvaluate)
	if not ok then
		if lFrame then lFrame:Hide() end
		lEvents:UnregisterAllEvents()
		lEvents.fault = tostring(err)
		Out("low-health edge hit an error and switched itself off until /reload: " .. tostring(err))
	end
end)

local function LowCommand(arg)
	db.lowhp = type(db.lowhp) == "table" and db.lowhp or { on = true }
	db.lowhp.pct = type(db.lowhp.pct) == "table" and db.lowhp.pct or {}
	local pct, class = LowPct()
	if arg == "" then
		db.lowhp.on = not db.lowhp.on
		Out(("low-health edge %s (line %d%% on this %s)"):format(db.lowhp.on and "on" or "off", pct, tostring(class)))
	elseif arg == "on" or arg == "off" then
		db.lowhp.on = arg == "on"
		Out("low-health edge " .. arg)
	elseif arg == "test" then
		lTestUntil = (GetTime and GetTime() or 0) + 4
		Out("low-health edge: 4-second test (pulsing)")
		if C_Timer and C_Timer.After then C_Timer.After(4.1, function() pcall(LowEvaluate) end) end
	elseif tonumber(arg) then
		local n = Util.Num(arg)
		n = n and math.floor(n + 0.5)
		if not n or n < 10 or n > 80 then Out("pick a line between 10 and 80 (percent of your health)") return end
		db.lowhp.pct[class or "?"] = n
		Out(("low-health line on this %s: %d%% (pulses under %d%%)"):format(tostring(class), n, math.floor(n / 2)))
	else
		Out("usage: /bhud lowhp  (on/off)  |  /bhud lowhp 35  (line in %)  |  /bhud lowhp test")
		return
	end
	pcall(LowEvaluate)
end

local function LowStatus()
	local pct, class = LowPct()
	local on = db and type(db.lowhp) == "table" and db.lowhp.on
	return ("low-health edge %s, line %d%% (%s)%s"):format(on and "on" or "off", pct, tostring(class), lSecret and ", health is a secret value here: edge cannot work" or "")
end


---------------------------------------------------------------------------
-- 1.7.0  3D PORTRAIT OVERLAY, ORIENTATION AWARE
--
-- WHAT IT IS. A see-through animated 3D head of the unit across the health bar
-- of the player, target, focus (and, if asked, target-of-target) frame, turned
-- toward the middle of the screen: the player frame sits left of centre, so its
-- model looks right; the target frame sits right of centre, so its model looks
-- left. The turn is computed from the frame's real screen position, so it
-- follows /moveui, /bhud mac|desk|tv and UI scale changes.
--
-- 1.7.2 THE LOOK. The first screenshot from the game showed what 1.7.0 drew: a
-- dark box with a black edge over the outer half of the bar (a flat pink bar
-- turned muddy purple under it), a fully opaque model, and a camera aimed at
-- the chest, so the head was cut off. Now: no box and no edge, only the model;
-- it spans the whole health bar, so nothing is cut by a box edge; the camera is
-- ElvUI's own portrait recipe (aim at the face, then pull back); the model is
-- greyscale unless asked (/bhud portrait color on), so it takes the bar's own
-- colour instead of adding colours of its own to a colour-coded bar; and its
-- alpha is set by two routes and again when the model has loaded, because the
-- screenshot showed the one route 1.7.0 used had not taken.
--
-- WHY OWN FRAMES, AND WHEN ELVUI'S PORTRAIT IS USED INSTEAD. ElvUI 16.0x has
-- its own Portrait (UnitFrames > Individual Units > <unit> > Portrait: Enable,
-- Style 3D, Overlay, Overlay Alpha, Rotation). Two models on one frame would
-- double up, so per frame: if ElvUI's 3D portrait is showing there, this code
-- adds ONLY the facing to it (re-applied after every ElvUI portrait update);
-- if not, it draws its own overlay. Nothing is ever written to ElvUI's db, so
-- there is nothing to undo and nothing can reach a SavedVariables file.
-- (To hand a frame to ElvUI: /ec > UnitFrames > Individual Units > Player >
-- Portrait > Enable, Style = 3D, Overlay on; alpha is ElvUI's Overlay Alpha.)
--
-- HEALTH TEXT. The model sits in a holder that is a child of the unit frame at
-- the level just above the health bar texture and far below ElvUI's text
-- layer, takes no mouse input and is about half see-through, so health text
-- stays on top and clear.
--
-- COMBAT. Everything here is a plain, non-protected frame. Creating it,
-- re-anchoring it and resizing it wait for PLAYER_REGEN_ENABLED; changing the
-- unit, the turn and the alpha of one that already exists is safe in combat.
--
-- COST. No per-frame work. Events mark a unit dirty and one 0.08 s timer
-- redraws all dirty units together. The optional idle sway is the only
-- OnUpdate, runs only while it is on, and is throttled to 20 Hz.
--
-- The sign of SetFacing (which way a positive angle turns the head) could not
-- be tested outside the game: /bhud portrait flip swaps it.
---------------------------------------------------------------------------

local P_UNITS = {
	{ key = "player", frame = "ElvUF_Player",       unit = "player" },
	{ key = "target", frame = "ElvUF_Target",       unit = "target" },
	{ key = "focus",  frame = "ElvUF_Focus",        unit = "focus" },
	{ key = "tot",    frame = "ElvUF_TargetTarget", unit = "targettarget", optional = true },
}
local P_DEFAULT = { on = false, style = "square", zoom = 0.8, x = 0, y = 0, facing = "auto", turn = 35, flip = false, idle = false, tot = false, size = 1, gap = 4, swap = false, v = 5 }
local P_STYLE_ALPHA = { square = 1, bar = 0.5 }      -- 1.7.3: each style keeps its own alpha (square opaque, bar see-through)
local P_QUESTION_MODEL = "Interface\\Buttons\\talktomequestionmark"
local P_QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local P_CLASS_ICONS = "Interface\\WorldStateFrame\\Icons-Classes"
local pOver = {}                       -- key -> overlay record
local pDirty, pLayoutDirty, pTimer = {}, false, false
local pHooked = {}
local pInited = false
local pIdle, pIdleT, pIdleAcc = nil, 0, 0

local function PCfg()
	if not db then return nil end
	if type(db.portrait) ~= "table" then db.portrait = {} end
	local p = db.portrait
	for k, v in pairs(P_DEFAULT) do if p[k] == nil then p[k] = v end end
	if p.style ~= "bar" then p.style = "square" end
	-- 1.7.3: alpha is kept per style
	p.alphaSquare = tonumber(p.alphaSquare) or P_STYLE_ALPHA.square
	p.alphaBar = tonumber(p.alphaBar) or P_STYLE_ALPHA.bar
	p.alpha = (p.style == "bar") and p.alphaBar or p.alphaSquare
	return p
end

-- 1.7.4: ElvUI's own portrait on this frame (read from ElvUI's live profile). Where it is on, this addon's own portrait
-- is held off, so two models never sit on one frame.
EP.unit = { player = "player", target = "target", focus = "focus", tot = "targettarget" }
EP.enabled = function(key)
	local _, E = ElvProfile()
	local u = EP.unit[key]
	if not (u and E and type(E.db) == "table") then return false end
	local ok, v = pcall(DbGet, E.db, "unitframe.units." .. u .. ".portrait.enable")
	return ok and v == true
end

-- 1.7.3: off unless switched on by hand (installed 1.7.2 rule; main's 1.7.2 was on by default on the Mac layouts)
local function PWanted(key)
	local c = PCfg()
	if not c or db.enabled == false then return false end
	if key == "tot" and not c.tot then return false end
	if EP.enabled(key) then return false end
	return c.on == true
end
local function PBar(c) return c and c.style == "bar" end

local function PNum(v) return type(v) == "number" and v or nil end
local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- how far left (-1) or right (+1) of the screen centre this frame's middle is; nil when unknown
local function PSide(frame)
	if not (frame and frame.GetCenter and UIParent and UIParent.GetWidth) then return nil end
	local ok, x = pcall(frame.GetCenter, frame)
	if not ok then return nil end
	local okS, sc = pcall(frame.GetEffectiveScale, frame)
	local okU, usc = pcall(UIParent.GetEffectiveScale, UIParent)
	local okW, uw = pcall(UIParent.GetWidth, UIParent)
	x, sc, usc, uw = PNum(x), okS and PNum(sc) or 1, okU and PNum(usc) or 1, okW and PNum(uw)
	if not (x and uw and uw > 0) then return nil end
	local half = uw * usc / 2
	return Clamp((x * sc - half) / half, -1, 1)
end

-- the turn in radians for a frame at screen side dx; positive = toward screen right (unless flipped)
local function PAngle(dx)
	local c = PCfg()
	if not c or not dx then return 0 end
	local turn = math.rad(c.turn or 35)
	local toward = dx < 0 and 1 or (dx > 0 and -1 or 0)      -- a left frame looks right
	local a
	if c.facing == "in" then a = toward * turn
	elseif c.facing == "out" then a = -toward * turn
	else a = toward * Clamp(math.abs(dx) / 0.35, 0, 1) * turn end   -- auto: eases to nothing at dead centre
	if c.flip then a = -a end
	return a
end

local function PSetFacing(model, angle, preferRotation)
	if not model then return false end
	local f1, f2 = model.SetFacing, model.SetRotation
	if preferRotation then f1, f2 = f2, f1 end
	if type(f1) == "function" then return (pcall(f1, model, angle)) end
	if type(f2) == "function" then return (pcall(f2, model, angle)) end
	return false
end

-- call a method only where this client has it; true when it ran without an error
local PGrey
local function PCall(obj, name, ...)
	local f = obj and obj[name]
	if type(f) ~= "function" then return false end
	return (pcall(f, obj, ...))
end

-- 1.7.2 THE CAMERA. ElvUI's own recipe for a unit's 3D portrait: the portrait camera aims at the face, and the
-- distance pulls it back to head and shoulders. /bhud portrait zoom 1 = the face fills the bar (distance 1),
-- zoom 0 = from further back (distance 3); 0.8 at first (distance 1.4). 1.7.0 used SetPortraitZoom(0.8) alone,
-- which aims between the face and the whole body: the chest. Greyscale unless /bhud portrait color on.
local function PDistance(c) return 3 - 2 * Clamp(tonumber(c and c.zoom) or P_DEFAULT.zoom, 0, 1) end
local function PCamera(model, c, angle)
	if not (model and c) then return end
	PCall(model, "SetPortraitZoom", 1)
	PCall(model, "SetCamDistanceScale", PDistance(c))
	PCall(model, "SetViewTranslation", (tonumber(c.x) or 0) * 100, (tonumber(c.y) or 0) * 100)
	PCall(model, "SetDesaturation", PGrey(c) and 1 or 0)
	PSetFacing(model, angle)
end
-- the "?" model has no face to aim at: ElvUI's numbers for it
local function PCameraQuestion(model, c, angle)
	if not (model and c) then return end
	PCall(model, "SetPortraitZoom", 0)
	PCall(model, "SetCamDistanceScale", 0.25)
	PCall(model, "SetPosition", 0, 0, 0.25)
	PCall(model, "SetDesaturation", PGrey(c) and 1 or 0)
	PSetFacing(model, angle)
end

-- 1.7.3: greyscale by default only for the in-bar style (there the model takes the bar's colour); the square is in colour
PGrey = function(c)
	if not c then return false end
	if c.color ~= nil then return not c.color end
	return PBar(c)
end

-- the unit frame's own alpha (ElvUI's fader, range fade); 1 when it cannot be read or is a secret value
local function PFrameAlpha(frame)
	if not (frame and type(frame.GetAlpha) == "function") then return 1 end
	local ok, a = pcall(frame.GetAlpha, frame)
	if not ok or type(a) ~= "number" then return 1 end
	if type(issecretvalue) == "function" then
		local ok2, secret = pcall(issecretvalue, a)
		if not ok2 or secret then return 1 end
	end
	return a
end

-- 1.7.2 HOW SEE-THROUGH. The model is told twice: SetModelAlpha (what ElvUI uses, for a client whose models
-- ignore frame alpha) and its own SetAlpha (for a client whose models follow it). In the first screenshot the
-- model was fully opaque although 1.7.0 had asked for 0.35 by the first route alone. Which route this client
-- honours could not be tested outside the game; if both count, the model is fainter than the number says and
-- /bhud portrait alpha makes up for it. A model that is too faint can be fixed with a word; an opaque one cannot.
local function PApplyAlpha(o, frame)
	local c = PCfg()
	if not (c and o and o.model) then return end
	local a = Clamp(tonumber(c.alpha) or 1, 0, 1) * PFrameAlpha(frame)
	PCall(o.model, "SetAlpha", a)
	PCall(o.model, "SetModelAlpha", a)
end

local function PSafeClass(unit)
	local ok, _, class = pcall(UnitClass, unit)
	if not ok then return nil end
	if type(issecretvalue) == "function" then
		local ok2, secret = pcall(issecretvalue, class)
		if not ok2 or secret then return nil end
	end
	if type(class) == "string" and class ~= "" then return class end
	return nil
end

-- ElvUI's own 3D portrait on this frame, when it is switched on and showing
local function PElvPortrait(frame)
	local p = frame and frame.Portrait
	if type(p) ~= "table" then return nil end
	if type(p.SetCamDistanceScale) ~= "function" then return nil end      -- the 2D and Class styles are textures
	if type(p.IsShown) == "function" and not p:IsShown() then return nil end
	return p
end

local function PBuild(def, parent)
	local o = { def = def, key = def.key, state = "none", mode = "own" }
	-- 1.7.2: a bare holder. No backdrop and no edge: the dark box was most of what looked wrong.
	local box = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	if box.EnableMouse then box:EnableMouse(false) end
	local health = parent.Health
	local lvl = (health and health.GetFrameLevel and PNum(health:GetFrameLevel())) or (parent.GetFrameLevel and PNum(parent:GetFrameLevel())) or 1
	if box.SetFrameLevel then pcall(box.SetFrameLevel, box, lvl + 1) end
	o.panel = box.SetBackdrop ~= nil
	local okM, model = pcall(CreateFrame, "PlayerModel", nil, box)
	if okM and model then
		model:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
		model:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
		if model.EnableMouse then model:EnableMouse(false) end
		-- a model frame ignores its parent's alpha, so the frame's fader is followed by hand
		if model.SetIgnoreParentAlpha then pcall(model.SetIgnoreParentAlpha, model, true) end
		-- 1.7.2: a model that finishes loading later starts from the client's own camera and alpha again
		pcall(model.SetScript, model, "OnModelLoaded", function()
			local c = PCfg()
			if not c then return end
			if o.state == "unknown" then PCameraQuestion(model, c, o.angle or 0) else PCamera(model, c, o.angle or 0) end
			PApplyAlpha(o, parent)
		end)
		o.model = model
	end
	local icon = box:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("CENTER", box, "CENTER", 0, 0)      -- 1.7.2: a square in the middle (sized in PLayout), not stretched over a box
	icon:Hide()
	o.box, o.icon = box, icon
	o.style = nil
	if parent.SetAlpha and type(hooksecurefunc) == "function" then
		pcall(hooksecurefunc, parent, "SetAlpha", function() if o.model and (o.state == "model" or o.state == "unknown") then PApplyAlpha(o, parent) end end)
	end
	box:Hide()
	return o
end

-- where the holder sits. 1.7.2: over the whole health bar, the way ElvUI's own overlay portrait does. 1.7.0 used
-- the outer half, and the box edge cut the model and the name in two.
-- is there room for a panel of this width on that side of the frame, on the screen? (unknown counts as yes)
local function PFits(frame, toRight, need)
	if not (frame.GetLeft and frame.GetRight and UIParent and UIParent.GetWidth) then return true end
	local okL, l = pcall(frame.GetLeft, frame)
	local okR, r = pcall(frame.GetRight, frame)
	local okS, sc = pcall(frame.GetEffectiveScale, frame)
	local okU, usc = pcall(UIParent.GetEffectiveScale, UIParent)
	local okW, uw = pcall(UIParent.GetWidth, UIParent)
	l, r, uw = okL and PNum(l), okR and PNum(r), okW and PNum(uw)
	sc, usc = okS and PNum(sc) or 1, okU and PNum(usc) or 1
	if not (l and r and uw) then return true end
	if toRight then return (uw * usc - r * sc) >= need * sc end
	return l * sc >= need * sc
end

-- 1.7.3 style "square" (installed 1.7.2): a SQUARE as tall as the unit frame, beside it, solid ink #08091a with a
-- 1-pixel edge (mint until 1.13.1, your class colour since 1.14.0), nothing drawn over the bars. Style "bar" (main's 1.7.2): the see-through model over the whole
-- health bar, no box.
local function PLayout(o, frame, dx)
	if InCombatLockdown() then pLayoutDirty = true return false end
	local c = PCfg()
	local style = PBar(c) and "bar" or "square"
	o.box:ClearAllPoints()
	o.icon:ClearAllPoints()
	if style == "bar" then
		local anchor = frame.Health or frame
		if o.panel then pcall(o.box.SetBackdrop, o.box, nil) end
		o.box:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, 0)
		o.box:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
		if o.model then o.model:ClearAllPoints() o.model:SetPoint("TOPLEFT", o.box, "TOPLEFT", 0, 0) o.model:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", 0, 0) end
		o.icon:SetPoint("CENTER", o.box, "CENTER", 0, 0)
		local h = anchor.GetHeight and PNum(anchor:GetHeight())
		o.icon:SetSize(math.max(8, (h or 24) - 2), math.max(8, (h or 24) - 2))
		o.side = (dx and dx > 0) and "right" or "left"
	else
		local fh = frame.GetHeight and PNum(frame:GetHeight())
		local size = Clamp((fh or 40) * ((c and c.size) or 1), 32, 110)
		local gap = (c and c.gap) or 4
		local toRight = dx and dx > 0 or false
		if c and c.swap then toRight = not toRight end
		if not PFits(frame, toRight, size + gap) and PFits(frame, not toRight, size + gap) then toRight = not toRight end
		-- 1.10.2: a bare head by default; the ink square and its edge (1.14.0: class colour, was mint) are what /bhud panels 100 draws
		if o.panel then Panels.Draw(o.box, { 0.031, 0.035, 0.102, 1 }, Highlight.Color(0.75)) end
		if toRight then o.box:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", gap, 0)
		else o.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -gap, 0) end
		o.box:SetSize(size, size)
		if o.model then o.model:ClearAllPoints() o.model:SetPoint("TOPLEFT", o.box, "TOPLEFT", 1, -1) o.model:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", -1, 1) end
		o.icon:SetPoint("TOPLEFT", o.box, "TOPLEFT", 1, -1)
		o.icon:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", -1, 1)
		o.side, o.dxSign = toRight and "right" or "left", (dx and dx > 0) or false
	end
	o.style, o.laidOut = style, true
	return true
end

local function PShowIcon(o, class)
	if o.model then o.model:Hide() end
	o.icon:Show()
	if class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then
		local t = CLASS_ICON_TCOORDS[class]
		o.icon:SetTexture(P_CLASS_ICONS)
		o.icon:SetTexCoord(t[1], t[2], t[3], t[4])
		o.state = "class"
	else
		o.icon:SetTexture(P_QUESTION_ICON)
		o.icon:SetTexCoord(0, 1, 0, 1)
		o.state = "unknown"
	end
	local c = PCfg()
	if PBar(c) then o.icon:SetAlpha(Clamp(tonumber(c and c.alpha) or 0.5, 0, 1))
	else o.icon:SetAlpha(math.min(1, (tonumber(c and c.alpha) or 1) + 0.15)) end
	PCall(o.icon, "SetDesaturated", PGrey(c))
end

-- one unit: choose model, class icon or the ? model, and turn it
local function PUpdate(key)
	local def
	for _, d in ipairs(P_UNITS) do if d.key == key then def = d end end
	if not def then return end
	local c = PCfg()
	local frame = _G[def.frame]
	local o = pOver[key]
	if not (c and frame) then if o and o.box then o.box:Hide() end return end
	local dx = PSide(frame)
	local angle = PAngle(dx)
	local ep = PElvPortrait(frame)
	if ep and PWanted(key) then
		-- ElvUI's portrait is up on this frame: only the turn is added to it
		-- 1.7.1: "o and o.box". A record made in this mode has no box, so from the second pass on 1.7.0 stopped here
		-- with "attempt to index field 'box'", said so once in chat, and never updated the turn again.
		if o and o.box then o.box:Hide() end
		pOver[key] = o or { def = def, key = key, state = "none" }
		o = pOver[key]
		o.mode, o.state, o.angle, o.dx = "elvui", "model", angle, dx
		if not pHooked[ep] and type(ep.PostUpdate) == "function" and type(hooksecurefunc) == "function" then
			pHooked[ep] = true
			pcall(hooksecurefunc, ep, "PostUpdate", function() local oo = pOver[key] if oo and oo.mode == "elvui" then PSetFacing(ep, oo.angle or 0, true) end end)
		end
		PSetFacing(ep, angle, true)
		return
	end
	-- 1.7.1: no longer wanted on a frame whose ElvUI portrait this code was turning: let go of it. The hook above
	-- stops putting our turn back, and ElvUI's own Rotation setting is applied again (what ElvUI does itself after
	-- a portrait update). In 1.7.0 /bhud portrait off left the head turned until the next reload.
	if o and o.mode == "elvui" then
		o.mode, o.state = "own", "none"
		if ep then
			local edb = type(ep.db) == "table" and ep.db or nil
			PSetFacing(ep, math.rad(tonumber(edb and edb.rotation) or 0), true)
		end
	end
	if not o or not o.box then
		if InCombatLockdown() then pLayoutDirty = true return end      -- nothing is created in combat
		if not PWanted(key) then return end
		local okB, built = pcall(PBuild, def, frame)
		if not okB or not built then return end
		o = built
		pOver[key] = o
	end
	o.mode, o.dx, o.angle = "own", dx, angle
	o.side = (dx and dx > 0) and "right" or "left"      -- which side of the screen centre the frame sits on
	if not PWanted(key) then o.box:Hide() o.state = "none" return end
	local okE, exists = pcall(UnitExists, def.unit)
	if not (okE and exists) then o.box:Hide() o.state = "none" return end
	if (not o.laidOut) or o.style ~= (PBar(c) and "bar" or "square") or (not PBar(c) and o.dxSign ~= ((dx and dx > 0) or false)) then PLayout(o, frame, dx) end
	o.box:Show()
	local visible = true
	if type(UnitIsVisible) == "function" then local okV, v = pcall(UnitIsVisible, def.unit) visible = okV and v and true or false end
	if not visible then
		local class = PSafeClass(def.unit)
		if class then PShowIcon(o, class)
		else
			-- unloaded: the ? model, or a ? icon when the client has no such model
			o.icon:Hide()
			local ok = o.model and type(o.model.SetModel) == "function" and pcall(o.model.SetModel, o.model, P_QUESTION_MODEL)
			if ok then o.model:Show() o.state = "unknown" PCameraQuestion(o.model, c, angle) PApplyAlpha(o, frame)
			else PShowIcon(o, nil) end
		end
		return
	end
	if o.model then PCall(o.model, "SetPosition", 0, 0, 0) end      -- the "?" model moves it
	if not (o.model and type(o.model.SetUnit) == "function" and pcall(o.model.SetUnit, o.model, def.unit)) then
		PShowIcon(o, PSafeClass(def.unit))          -- no model frame, or the client refused it
		return
	end
	o.icon:Hide()
	o.model:Show()
	o.state = "model"
	PCamera(o.model, c, angle)
	PApplyAlpha(o, frame)
end

local function PFlush()
	pTimer = false
	local all = pDirty.all
	for _, d in ipairs(P_UNITS) do
		if all or pDirty[d.key] then
			local ok, err = pcall(PUpdate, d.key)
			if not ok and not pOver.errored then
				pOver.errored = true
				Out("portrait overlay hit an error and will keep trying quietly: " .. tostring(err))
			end
		end
	end
	if all and EP.follow then
		local ok, err = pcall(EP.follow)
		if not ok and not pOver.errored then pOver.errored = true Out("ElvUI portrait turn hit an error: " .. tostring(err)) end
	end
	pDirty = {}
	if pLayoutDirty and not InCombatLockdown() then pLayoutDirty = false end
end

local function PSchedule(key)
	if key then pDirty[key] = true else pDirty.all = true end
	if pTimer then return end
	pTimer = true
	if C_Timer and C_Timer.After then C_Timer.After(0.08, PFlush) else PFlush() end
end

local function PIdle()
	local c = PCfg()
	if not pIdle then
		pIdle = CreateFrame("Frame")
	end
	if c and c.idle then
		pIdle:SetScript("OnUpdate", function(_, elapsed)
			pIdleAcc = pIdleAcc + elapsed
			if pIdleAcc < 0.05 then return end
			pIdleT = pIdleT + pIdleAcc
			pIdleAcc = 0
			local sway = 0.12 * math.sin(pIdleT * 2 * math.pi / 7)
			for _, d in ipairs(P_UNITS) do
				local o = pOver[d.key]
				if o and o.state == "model" and o.angle then
					if o.mode == "elvui" then
						local ep = PElvPortrait(_G[d.frame]) if ep then PSetFacing(ep, o.angle + sway, true) end
					elseif o.model and o.box:IsShown() then PSetFacing(o.model, o.angle + sway) end
				end
			end
		end)
	else
		pIdle:SetScript("OnUpdate", nil)
	end
end

-- everything: after /bhud mac|desk|tv, a profile change, a scale change, a mover drag
PortraitRefresh = function()
	if not db then return end
	for _, o in pairs(pOver) do if type(o) == "table" then o.laidOut = false end end
	PSchedule(nil)
end
Panels.hooks[#Panels.hooks + 1] = function() PortraitRefresh() end   -- the square is laid out again when /bhud panels changes

local function PInit()
	if pInited then return end
	pInited = true
	local _, E = ElvProfile()
	if type(hooksecurefunc) == "function" then
		if E and type(E.UpdateAll) == "function" then pcall(hooksecurefunc, E, "UpdateAll", function() PortraitRefresh() end) end
		if E and type(E.ToggleMoveMode) == "function" then pcall(hooksecurefunc, E, "ToggleMoveMode", function() PortraitRefresh() end) end
		local UF = E and E.UnitFrames
		if type(UF) == "table" and type(UF.Update_AllFrames) == "function" then pcall(hooksecurefunc, UF, "Update_AllFrames", function() PortraitRefresh() end) end
	end
end

-- 1.16.0: is anything of this addon's portrait wanted or on screen? While it is off (the default) a target change, a
-- focus change or another unit's model loading has nothing to redraw. Through 1.14.0 each of them started a timer and
-- measured where the unit frames stand, to end at "off".
function Util.PortraitActive()
	local c = PCfg()
	if c and c.on == true then return true end
	for _, d in ipairs(P_UNITS) do
		local o = pOver[d.key]
		if type(o) == "table" and (o.mode == "elvui" or (o.box and o.box:IsShown())) then return true end
	end
	return false
end

local pEvents = CreateFrame("Frame")
pEvents.list = { "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_MODEL_CHANGED",
		"UNIT_PORTRAIT_UPDATE", "UNIT_TARGET", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_REGEN_ENABLED" }
for _, ev in ipairs(pEvents.list) do
	pcall(pEvents.RegisterEvent, pEvents, ev)
end
pEvents:SetScript("OnEvent", function(_, event, unit)
	if not db then return end
	if (event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" or event == "UNIT_TARGET" or event == "UNIT_MODEL_CHANGED"
		or event == "UNIT_PORTRAIT_UPDATE") and not Util.PortraitActive() then return end
	if event == "PLAYER_ENTERING_WORLD" then
		PInit()
		PIdle()
		if pOver.colorBack then
			pOver.colorBack = nil
			Out("1.8.1: the square portrait is in colour again (a saved setting from 1.7.2 had kept it grey). /bhud portrait color off makes it grey.")
		end
		if pOver.migrated then
			-- 1.7.4: one line, once
			local m = pOver.migrated
			pOver.migrated = nil
			if m == "old" then
				Out("1.7.4: the 3D portrait now starts OFF. For a head across the health bars use ElvUI's own: /bhud portrait elvui, then /reload. /bhud portrait on is this addon's own square.")
			else
				Out("1.7.4: new: /bhud portrait elvui sets up ElvUI's own full-bar 3D portrait (then /reload). /bhud bars no longer touches the portrait.")
			end
		end
		PortraitRefresh()
		if C_Timer and C_Timer.After then C_Timer.After(3, PortraitRefresh) end   -- ElvUI builds its frames a little after login
	elseif event == "PLAYER_TARGET_CHANGED" then PSchedule("target") PSchedule("tot")
	elseif event == "PLAYER_FOCUS_CHANGED" then PSchedule("focus")
	elseif event == "UNIT_TARGET" then if unit == "target" then PSchedule("tot") end
	elseif event == "UNIT_MODEL_CHANGED" or event == "UNIT_PORTRAIT_UPDATE" then
		for _, d in ipairs(P_UNITS) do if unit == d.unit then PSchedule(d.key) end end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pLayoutDirty then PortraitRefresh() end
	else PortraitRefresh() end        -- scale or display size changed
end)

local function PStatus()
	local c = PCfg()
	if not c then return end
	local why = c.on == true and "on" or "off (default; /bhud portrait on to try it)"
	Out(("portrait %s, style %s. alpha %.2f, zoom %.2f, %s, offset %.2f %.2f, facing %s (%d deg%s), idle sway %s, target-of-target %s"):format(
		why, PBar(c) and "bar (see-through head across the health bar)" or "square (beside the frame)", c.alpha, c.zoom, PGrey(c) and "greyscale" or "full colour", tonumber(c.x) or 0, tonumber(c.y) or 0,
		c.facing, c.turn, c.flip and ", flipped" or "", c.idle and "on" or "off", c.tot and "on" or "off"))
	for _, d in ipairs(P_UNITS) do
		local o, frame = pOver[d.key], _G[d.frame]
		local line
		if not frame then line = "frame not found (ElvUI " .. d.frame .. ")"
		elseif EP.enabled(d.key) then line = "ElvUI's own portrait is on here; this addon's stays off on this frame (/bhud portrait elvui status)"
		elseif not o then line = PWanted(d.key) and "not drawn yet" or "off"
		elseif o.mode == "elvui" then line = ("ElvUI's own portrait, turned %d deg (alpha: /ec Portrait > Overlay Alpha)"):format(math.floor(math.deg(o.angle or 0) + 0.5))
		elseif not o.box then line = PWanted(d.key) and "not drawn yet" or "off"      -- 1.7.1: let go of ElvUI's portrait, nothing of our own built
		else line = ("%s, %s side, %s, turned %d deg"):format(o.box:IsShown() and "shown" or "hidden", tostring(o.side or "?"), tostring(o.state), math.floor(math.deg(o.angle or 0) + 0.5)) end
		print("   " .. d.key .. ": " .. line)
	end
	if pLayoutDirty then Out("waiting for the fight to end to place the frames") end
end


-- 1.7.4  ELVUI'S OWN PORTRAIT ---------------------------------------------------------------------------------------------
-- /bhud portrait elvui sets ElvUI's unit-frame portrait on player, target and focus, through ElvUI's live profile
-- (E.db.unitframe.units.<unit>.portrait), the same machinery as /bhud colors: DbSet refuses to create a key, so a key this
-- ElvUI lacks is skipped and named; every old value is recorded per profile; nothing is written to a file. Key names are
-- those of ElvUI v16.04 (Game/Shared/Defaults/Profile.lua, UF_Portrait): enable, style, overlay, fullOverlay (ElvUI's
-- own name for "Fullbar Overlay"), overlayAlpha, camDistanceScale, rotation (0 to 360), desaturation.
--   enable, style 3D, overlay, fullOverlay: a 3D model across the whole health bar, behind the text
--   overlayAlpha 0.35: the bar's class, reaction and power colour stays the main thing; the bar itself is made solid and
--                      colour-coded by /bhud bars
--   desaturation 1: a greyscale model only lightens and darkens the bar, it adds no colour of its own
--   camDistanceScale: from this addon's portrait zoom (0.8 = 1.4); ElvUI's portrait already aims at the face
--   rotation: this addon's turn toward the middle of the screen, as ElvUI's 0 to 360 degrees
do
local EP_FRAMES = { player = "ElvUF_Player", target = "ElvUF_Target", focus = "ElvUF_Focus" }
EP.order = { "player", "target", "focus" }
local EP_ORDER = EP.order
local EP_ALPHA, EP_DESAT = 0.35, 1

local function EPRows(unit)
	local c = PCfg()
	local deg = math.floor(math.deg(PAngle(PSide(_G[EP_FRAMES[unit]]))) + 0.5) % 360
	return {
		{ "enable", true }, { "style", "3D" }, { "overlay", true }, { "fullOverlay", true },
		{ "overlayAlpha", EP_ALPHA }, { "camDistanceScale", PDistance(c) },
		{ "rotation", deg }, { "desaturation", EP_DESAT },
	}
end

local function EPStore(prof, make)
	if type(db.elvPortrait) ~= "table" then
		if not make then return nil end
		db.elvPortrait = {}
	end
	local s = db.elvPortrait[prof]
	if type(s) ~= "table" and make then s = { prev = {}, on = false } db.elvPortrait[prof] = s end
	if type(s) == "table" and type(s.prev) ~= "table" then s.prev = {} end
	return type(s) == "table" and s or nil
end

EP.keep = function(prof, path, before)
	if type(path) ~= "string" or not path:find("%.portrait%.") then return false end
	local s = EPStore(prof, false)
	if not (s and s.on) then return false end
	s.prev[path] = before      -- older than the snapshot taken by /bhud portrait elvui, so it is the one to go back to
	return true
end

EP.command = function(mode)
	local prof, E = ElvProfile()
	if not E or type(E.db) ~= "table" then Out("ElvUI is not loaded: nothing to change") return false end
	if not prof then Out("cannot read the ElvUI profile in use: nothing changed") return false end
	if mode == "status" then
		local diff = 0
		Out("ElvUI's own portrait on profile " .. prof .. " (what /bhud portrait elvui would set):")
		for _, unit in ipairs(EP_ORDER) do
			local parts = {}
			for _, row in ipairs(EPRows(unit)) do
				local cur = DbGet(E.db, "unitframe.units." .. unit .. ".portrait." .. row[1])
				if cur == nil then parts[#parts + 1] = row[1] .. " ??"
				elseif Near(cur, row[2]) then parts[#parts + 1] = row[1] .. " ok"
				else diff = diff + 1 parts[#parts + 1] = row[1] .. " " .. tostring(cur) .. " (wanted " .. tostring(row[2]) .. ")" end
			end
			print("   " .. unit .. ": " .. table.concat(parts, ", "))
		end
		local s = EPStore(prof, false)
		Out((diff == 0 and "every value already matches. " or (diff .. " value(s) differ: /bhud portrait elvui sets them. ")) .. (s and s.on and "Set by this addon on this profile (undo: /bhud portrait elvui undo)." or "Not set by this addon on this profile."))
		return true
	end
	if InCombatLockdown() then Out("in combat -- try again when the fight ends") return false end
	local s = EPStore(prof, mode == "on")
	if mode == "undo" then
		if not s then Out("nothing to undo on profile " .. prof .. " (/bhud portrait elvui was never run there)") return false end
		-- 1.8.1: a run where every value already matched records nothing; that is not "never run"
		if next(s.prev) == nil then
			db.elvPortrait[prof] = nil
			Out("nothing to undo on profile " .. prof .. ": /bhud portrait elvui ran there but every value already matched, so it changed nothing")
			return true
		end
		local back, failed = 0, 0
		for path, before in pairs(s.prev) do
			if DbSet(E.db, path, before) then back = back + 1 else failed = failed + 1 end
		end
		db.elvPortrait[prof] = nil
		ElvApply()
		PortraitRefresh()
		Out(("ElvUI's portrait put back as it was on %s: %d value(s)%s. /reload to be sure it is saved."):format(prof, back, failed > 0 and (", " .. failed .. " could not be") or ""))
		return true
	end
	if mode == "off" then
		local n = 0
		s = EPStore(prof, true)
		for _, unit in ipairs(EP_ORDER) do
			local path = "unitframe.units." .. unit .. ".portrait.enable"
			local cur = DbGet(E.db, path)
			if cur == true then
				local ok, _, before = DbSet(E.db, path, false)
				if ok then if s.prev[path] == nil then s.prev[path] = before end n = n + 1 end
			end
		end
		s.on = false
		ElvApply()
		PortraitRefresh()
		Out(("ElvUI's portrait turned off on %d frame(s). /bhud portrait elvui turns it back on, /bhud portrait elvui undo restores what it was before. /reload to be sure it is saved."):format(n))
		return true
	end
	if prof == OLD_PROFILE then
		Out("\"" .. OLD_PROFILE .. "\" is your untouched fallback: switch to a HUD profile first (/bhud mac, /bhud desk, /bhud tv)")
		return false
	end
	local changed, skipped = 0, 0
	for _, unit in ipairs(EP_ORDER) do
		for _, row in ipairs(EPRows(unit)) do
			local path = "unitframe.units." .. unit .. ".portrait." .. row[1]
			local cur = DbGet(E.db, path)
			if cur == nil then
				skipped = skipped + 1
				print("  ?? " .. path .. " (not on this ElvUI, skipped)")
			elseif not Near(cur, row[2]) then
				local ok, err, before = DbSet(E.db, path, row[2])
				if ok then
					if s.prev[path] == nil then s.prev[path] = before end
					changed = changed + 1
				else
					skipped = skipped + 1
					print("  ?? " .. path .. " (" .. tostring(err) .. ", skipped)")
				end
			end
		end
	end
	s.on = true
	ElvApply()
	PortraitRefresh()
	Out(("ElvUI's own 3D portrait set on player, target and focus (profile %s): %d value(s) changed, %d skipped. Now type /reload so ElvUI builds the models fresh and the setting is saved."):format(prof, changed, skipped))
	Out("Undo: /bhud portrait elvui undo (everything back as it was) or /bhud portrait elvui off (just switch the portrait off). Status: /bhud portrait elvui status.")
	local c = PCfg()
	if c and c.on then Out("This addon's own portrait is on too; it stays off on frames where ElvUI's portrait is on, so they never double up.") end
	return true
end

-- 1.8.1: /bhud portrait elvui wrote each frame's turn once, from where the frame stood then. When it is on for this
-- profile, a later layout pass (a mover drag, /bhud mac|desk|tv, a scale change) writes the turn again for a frame that
-- moved to the other side, through the same DbSet, keeping the first old value for undo. ElvApply runs only when a
-- value changed, and the pass it starts finds every turn in place, so it stops there.
EP.follow = function()
	if InCombatLockdown() then return 0 end
	local prof, E = ElvProfile()
	if not (prof and E and type(E.db) == "table") then return 0 end
	local s = EPStore(prof, false)
	if not (s and s.on) then return 0 end
	local n = 0
	for _, unit in ipairs(EP_ORDER) do
		local f = _G[EP_FRAMES[unit]]
		local base = "unitframe.units." .. unit .. ".portrait."
		if f and DbGet(E.db, base .. "enable") == true then
			local cur = DbGet(E.db, base .. "rotation")
			local want = math.floor(math.deg(PAngle(PSide(f))) + 0.5) % 360
			if cur ~= nil and not Near(cur, want) then
				local ok, _, before = DbSet(E.db, base .. "rotation", want)
				if ok then
					if s.prev[base .. "rotation"] == nil then s.prev[base .. "rotation"] = before end
					n = n + 1
				end
			end
		end
	end
	if n > 0 then ElvApply() end
	return n
end
end   -- do (1.7.4 ElvUI portrait helpers)

local function PCommand(arg)
	local c = PCfg()
	if not c then return end
	local sub, val = string.match(arg, "^(%S*)%s*(.-)$")
	local function done() PortraitRefresh() end
	if sub == "" or sub == "status" then PStatus() return
	elseif sub == "elvui" then
		if val == "" or val == "on" or val == "apply" then EP.command("on")
		elseif val == "off" then EP.command("off")
		elseif val == "undo" or val == "revert" then EP.command("undo")
		elseif val == "status" or val == "preview" then EP.command("status")
		else Out("usage: /bhud portrait elvui  |  elvui off  |  elvui undo  |  elvui status") end
		return
	elseif sub == "on" then
		c.on = true
		local held = {}
		for _, d in ipairs(P_UNITS) do if EP.enabled(d.key) and (d.key ~= "tot" or c.tot) then held[#held + 1] = d.key end end
		Out("portrait on, style " .. c.style .. " (/bhud portrait off turns it off)")
		if #held > 0 then Out("ElvUI's own portrait is on for " .. table.concat(held, ", ") .. ": this addon's stays off there so they do not double up. /bhud portrait elvui off first if you want this addon's instead.") end
		done()
	elseif sub == "off" then c.on = false Out("portrait off") done()
	elseif sub == "auto" then c.on = false Out("portrait back to the default: off") done()
	elseif sub == "style" then
		if val ~= "square" and val ~= "bar" then Out("usage: /bhud portrait style square|bar  (now " .. c.style .. ")") return end
		c.style = val Out("portrait style " .. val .. (val == "bar" and " (see-through head across the health bar)" or " (square beside the frame)")) done()
	elseif sub == "size" then
		local n = Util.Num(val)
		if not n or n < 0.5 or n > 2 then Out("usage: /bhud portrait size 0.5-2  (square style; 1 = as tall as the unit frame; now " .. c.size .. ")") return end
		c.size = n Out("portrait size x" .. n) done()
	elseif sub == "swap" then c.swap = not c.swap Out("portrait sides " .. (c.swap and "swapped (inner side first)" or "normal (outer side first)")) done()
	elseif sub == "alpha" then
		local n = Util.Num(val)
		if not n or n < 0 or n > 1 then Out("usage: /bhud portrait alpha 0-1  (for the current style; now " .. c.alpha .. ")") return end
		if PBar(c) then c.alphaBar = n else c.alphaSquare = n end
		Out("portrait alpha " .. n .. " (" .. c.style .. " style)") done()
	elseif sub == "zoom" then
		local n = Util.Num(val)
		if not n or n < 0 or n > 1 then Out("usage: /bhud portrait zoom 0-1  (1 = the face fills the bar, 0 = from further back; now " .. c.zoom .. ")") return end
		c.zoom = n Out("portrait zoom " .. n) done()
	elseif sub == "color" or sub == "colour" then
		if val ~= "on" and val ~= "off" then Out("usage: /bhud portrait color on|off  (off = greyscale, the model takes the bar's colour; now " .. (PGrey(c) and "off" or "on") .. ")") return end
		c.color, c.colorChosen = val == "on", true Out("portrait colour " .. val) done()
	elseif sub == "offset" then
		local xs, ys = string.match(val, "^(%S+)%s+(%S+)$")
		local x, y = Util.Num(xs), Util.Num(ys)
		if not x or not y or x < -1 or x > 1 or y < -1 or y > 1 then Out("usage: /bhud portrait offset X Y  (each -1 to 1, sideways then up; now " .. (tonumber(c.x) or 0) .. " " .. (tonumber(c.y) or 0) .. ")") return end
		c.x, c.y = x, y Out("portrait offset " .. x .. " " .. y) done()
	elseif sub == "facing" then
		if val ~= "auto" and val ~= "in" and val ~= "out" then Out("usage: /bhud portrait facing auto|in|out  (now " .. c.facing .. ")") return end
		c.facing = val Out("portrait facing " .. val) done()
	elseif sub == "turn" then
		local n = Util.Num(val)
		if not n or n < 0 or n > 80 then Out("usage: /bhud portrait turn 0-80  (degrees; now " .. c.turn .. ")") return end
		c.turn = n Out("portrait turn " .. n .. " degrees") done()
	elseif sub == "flip" then c.flip = not c.flip Out("portrait turn direction " .. (c.flip and "flipped" or "normal")) done()
	elseif sub == "idle" then
		if val ~= "on" and val ~= "off" then Out("usage: /bhud portrait idle on|off") return end
		c.idle = val == "on" PIdle() Out("portrait idle sway " .. val)
	elseif sub == "tot" then
		if val ~= "on" and val ~= "off" then Out("usage: /bhud portrait tot on|off") return end
		c.tot = val == "on" Out("target-of-target portrait " .. val) done()
	else
		Out("usage: /bhud portrait elvui|elvui off|elvui undo|elvui status|on|off|status|style square|bar|size 0.5-2|swap|alpha 0-1|zoom 0-1|color on|off|offset X Y|facing auto|in|out|turn deg|flip|idle on|off|tot on|off")
	end
end

-- HELP ------------------------------------------------------------------------
local HELP_LINES = {
	"|cffffd700Screens|r   /bhud mac  (laptop)   /bhud s8  (ViewFinity S8 4K)   /bhud s8 undo   /bhud reset-s8  (rebuild S8)   /bhud auto",
	"          /bhud back  (the profile before the last switch)   /bhud s8 redo  (the layout again after an undo)   /bhud s8 force  (on any screen)",
	"          /bhud s8 level off  (the side action bars back where they were before 1.35.0)   /bhud s8 level on  (level with the middle one)",
	"          /bhud desk  (TV at the desk)   /bhud tv  (TV from the couch)   /bhud pvp  (Bonhomme-Mac-PvP)   /bhud 1  /bhud 2",
	"|cffffd700Settings|r  /bhud apply  re-apply CVars and macros   /bhud revert  (asks once, type it twice)  undo everything and reload   /bhud status",
	"          /bhud check  what loaded, what this client has and lacks, what failed this session   /bhud check all   /bhud help WORD  only the lines that name it",
	"|cffffd700All|r       /bhud all  the login pass: does what is left on this character (shared look, trim, Polestar, controller), then lists every part",
	"          /bhud all check  the list only   /bhud all auto on|off  the one line at every login",
	"          /bhud friendly on|off|city  friendly player nameplates: on everywhere (default), off, or city: off in cities and inns, where they cost FPS",
	"|cffffd700Look|r      /bhud colors  preview the PvP palette   /bhud colors apply   /bhud colors undo",
	"          /bhud plates  buffs and debuffs on players' nameplates: what shows   /bhud plates on   /bhud plates off   /bhud plates check",
	"          /bhud party  what you can take off and the buffs you cast, on party and raid frames: what shows   /bhud party on   /bhud party off",
	"          /bhud around on  your own bars under your character, on any screen   /bhud around off  everything back where it was",
	"          /bhud under  your own health and mana bar: where it is   /bhud under on  under your feet, following your zoom   /bhud under off",
	"          /bhud near  your cast bar and swing bars: where they are   /bhud near on  right under your own bar   /bhud near off",
	"          /bhud effects  what is on you, beside your own bar: short buffs, every debuff, what is left of a shield   /bhud effects on   /bhud effects off",
	"          /bhud missing  a faded icon on a friend for the buff they lack and you can cast   /bhud missing on   /bhud missing off",
	"          /bhud levels  a player's level on the nameplate, in the game's own difficulty colours: which colour is which level for you, and what the game tells of your target   /bhud levels on   /bhud levels off",
	"          /bhud prices  the auction prices you browsed, remembered: on an item's tooltip, and in a list beside the auction house   /bhud prices list   /bhud prices NAME  day by day   /bhud prices list on|off   /bhud prices on|off",
	"          /bhud text  combat text on yourself: what shows   /bhud text on|off   /bhud text test   /bhud text damage|heals|avoid|auras|power|rep|fight on|off",
	"          /bhud text outline on|off  our outline on every number, or the game's own thin black one",
	"          /bhud corners  softened corners: icons, buttons, bars and frames, ElvUI's too   /bhud corners on|off   (buff icons after /reload)   /bhud corners test  what it costs a frame",
	"          /bhud lowhp  edge on/off   /bhud lowhp 35  set the line   /bhud lowhp test",
	"          /bhud bars  preview class, reaction and power colors and outlined text   /bhud bars apply   /bhud bars undo",
	"          /bhud portrait elvui  ElvUI's own 3D portrait across the health bars, then /reload   elvui off|undo|status",
	"          /bhud portrait  on|off|status  style square|bar  alpha 0-1  zoom 0-1  color on|off  (this addon's own head, off by default)",
	"          /bhud trim  shrink TV-sized plates and cast bars   /bhud trim undo",
	"|cffffd700Combat|r    /bhud swing on|off|auto  main and off hand bars under your cast bar   /bhud wand on|off|auto  wand bar",
	"          /bhud swing  status   /bhud swing test  show the bars that are on for 8 s   (per class; auto = class and spec)",
	"          /bhud swing look big|slim   /bhud swing height 6-30   /bhud swing title on|off   /bhud swing time on|off   (all three bars, every character)",
	"          /bhud swing game on|off  the game's own swing bars, off while these are on",
	"          /bhud cast  preview your cast bar in your own colour   /bhud cast apply   /bhud cast undo",
	"|cffffd700Paladin|r   /bhud bless  what each blessing key does right now   /bhud bless help   (macros Bless, bMight, bWisdom, bKings, bFree, bProt)",
	"|cffffd700Speed|r     /bhud speed on  what 4K costs most, lowered   /bhud speed undo   /bhud speed 50-100  the render scale   /bhud quiet  lower draw distance   /bhud loud",
	"          /bhud fps  frame rate, settings, addon memory   /bhud fps all  the long report   /bhud fps reset",
	"|cffffd700Gold|r      /bhud plan  the gold plan panel   /bhud plan report  the whole plan   /bhud plan help",
	"|cffffd700Record|r    /bhud state  what the silent record of this character holds   /bhud state now   /bhud state cost   /bhud state on|off",
	"|cffffd700Look|r      /bhud panels  panel backgrounds: none unless you ask   /bhud panels 0-100  how solid (100 = as they were)",
	"|cffffd700Sync|r      /bhud sync  this character on the shared profile, class colours, mint for the rest   /bhud sync check  what would change",
	"          /bhud sync all  every character on the shared profile   /bhud sync use  this profile is the shared one   /bhud sync undo   /bhud sync auto on|off",
	"|cffffd700Guide|r     /bhud polestar  what was found of Polestar, your guide and step   /bhud polestar slim  its window small and see-through   slim undo   /bhud polestar look  no background   look undo",
	"|cffffd700Keys|r      /bhud keys  what each console key uses right now: potions, food, buffs, emotes   /bhud keys list  every shortcut   /bhud keys on|off",
	"|cffffd700Haptics|r   /bhud haptics on|off  signal squares a Mac helper reads to buzz the mouse (off by default)   /bhud haptics test   /bhud haptics enemy|friend|ui|ally|proc on|off",
}
-- 1.16.0: "/bhud help swing" prints only the lines that name the word, each under the heading it belongs to
local function Help(word)
	if type(word) == "string" and word ~= "" then
		local hits, heading = {}, nil
		for _, l in ipairs(HELP_LINES) do
			local h = string.match(l, "^|cffffd700(%a+)|r")
			if h then heading = h end
			if string.find(string.lower(l), word, 1, true) then
				hits[#hits + 1] = h and l or ("|cffffd700" .. tostring(heading) .. "|r" .. string.sub(l, #tostring(heading) + 1))
			end
		end
		if #hits > 0 then
			Out("commands that name \"" .. word .. "\" (/bhud help lists them all):")
			for _, l in ipairs(hits) do print("  " .. l) end
			return
		end
		local near = Util.Nearest(word)
		Out("no command names \"" .. word .. "\"." .. (near and (" Did you mean /bhud help " .. near .. "?") or "") .. " /bhud help lists every command.")
		return
	end
	Out("version " .. VERSION .. " -- commands (old spellings laptop, external, couch, hud, hud2, small, untrim, perf, smooth still work):")
	for _, l in ipairs(HELP_LINES) do print("  " .. l) end
end

StatusExtra = function()
	Out(LowStatus())
	Out("panels: " .. Panels.Where() .. " (/bhud panels)")
	if NS and NS.State then local ok, lines = pcall(NS.State.Lines) if ok and type(lines) == "table" and lines[1] then Out(lines[1] .. " (/bhud state)") end end
	if NS and NS.Uniform then local ok, line = pcall(NS.Uniform.Line) if ok and type(line) == "string" then Out(line .. " (/bhud sync)") end end
	if NS and NS.Polestar then local ok, lines = pcall(NS.Polestar.Lines) if ok and type(lines) == "table" and lines[1] and NS.Polestar.Present() then Out(lines[1] .. " (/bhud polestar)") end end
	local c = PCfg()
	if c then
		local el = {}
		for _, u in ipairs(EP.order) do if EP.enabled(u) then el[#el + 1] = u end end
		Out("3D portrait: " .. (PWanted("player") and "on" or "off") .. ", style " .. c.style .. " (/bhud portrait status)")
		Out("ElvUI's own portrait: " .. (#el > 0 and ("on for " .. table.concat(el, ", ")) or "off") .. " (/bhud portrait elvui to set it up)")
	end
end

-- 1.16.0, for /bhud check (Check.lua): what this file knows about its own health, read only
if type(NS) == "table" and type(NS.Core) == "table" then
	NS.Core.EVENTS = { core = { "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED",
		"SPELLS_CHANGED", "PLAYER_LOGOUT", "LOADING_SCREEN_ENABLED", "LOADING_SCREEN_DISABLED" }, lowhp = lEvents.list, portrait = pEvents.list }
	NS.Core.Health = function()
		local function names(t) local out = {} for k in pairs(type(t) == "table" and t or {}) do out[#out + 1] = tostring(k) end table.sort(out) return out end
		-- 1.20.0: applies = the client settings and macros are in play (any ElvUI profile, or no ElvUI); hud = the ElvUI
		-- profile in use is a HUD one, which now says only whether the HUD's look is in use; elvui = ElvUI is loaded
		local prof, E = ElvProfile()
		return { version = VERSION, loaded = db ~= nil, enabled = db ~= nil and db.enabled ~= false, keyed = charKey ~= nil, profile = prof,
			hud = IsHud(prof), elvui = E and true or false, applies = Active() and true or false, missing = names(db and db.missing), failed = names(db and db.failed), taken = names(db and db.taken),
			portraitFault = pOver.errored and true or false, lowhpFault = lEvents.fault, waiting = needApply and true or false,
			s8Faults = S8.faults }
	end
end

SLASH_BONHOMMEHUD1 = "/bhud"
-- 1.26.0: on the 4K screen, the layout you ask for by name is remembered for the next login (S8.Arrive)
SlashCmdList["BONHOMMEHUD"] = function(msg)
	S8.done = nil
	S8.Slash(msg)
	local kind = db and charKey and S8.CHOICES[string.lower((string.gsub(string.gsub(msg or "", "^%s*(.-)%s*$", "%1"), "%s+", " ")))]
	-- only one that was carried out: "/bhud back: nothing changed, you are casting" chooses nothing
	if kind == "stay" and S8.done or kind == "s8" and S8.On() then S8.needArrive = nil S8.Chose() end
end
S8.Slash = function(msg)
	if not db then Out("still loading -- try again in a second") return end
	msg = string.lower((string.gsub(msg or "", "^%s*(.-)%s*$", "%1")))
	msg = string.gsub(msg, "%s+", " ")
	local cmd, arg = string.match(msg, "^(%S*)%s*(.-)$")
	-- 1.25.0: a screen command on a key: a held or bouncing key counts as one press. For the two that change nothing the second
	-- time the count starts at the press that was carried out; for the others at the last one seen, so holding the key never goes on
	do
		local kind = S8.KEYS[msg]
		local now, last = type(GetTime) == "function" and GetTime() or nil, S8.press
		S8.press = nil
		if kind and now then
			local again = last and last[1] == msg and now - last[2] < 0.7
			S8.press = again and kind == "same" and last or { msg, now }
			if again then return end
		end
	end
	if msg ~= "reset-s8" and msg ~= "s8 reset" then S8.resetArmed = nil end
	-- 1.6.0: these work before the character is keyed; nothing in them is per character
	if msg ~= "revert" then revertArmedAt = nil end     -- 1.7.0 (P-B2): any other command cancels a pending revert
	if cmd == "help" or msg == "?" or msg == "h" then Help(arg) return end      -- 1.16.0: /bhud help WORD filters
	-- 1.16.0: the self-check reads only, so it answers before the character is keyed and in a fight (Check.lua)
	if cmd == "check" or cmd == "doctor" then if NS and NS.Check then NS.Check.Command(arg, Out) else Out("the self-check did not load") end return end
	if cmd == "colors" or cmd == "colours" or cmd == "color" then
		if arg == "" or arg == "preview" then ColorsPreview()
		elseif arg == "apply" then ColorsApply(false)
		elseif arg == "undo" or arg == "revert" then ColorsApply(true)
		else Out("usage: /bhud colors  |  /bhud colors apply  |  /bhud colors undo") end
		return
	end
	if cmd == "plates" then
		-- 1.28.0: buffs and debuffs on players' nameplates (Plates.lua); a fault there cannot reach the rest
		if NS and NS.Plates then NS.Plates.Command(arg, Out) else Out("the nameplate icons did not load") end
		return
	end
	if cmd == "party" then
		if NS and NS.Party then NS.Party.Command(arg, Out) else Out("the party frames' part did not load") end
		return
	end
	if cmd == "around" then
		if NS and NS.Around then NS.Around.Command(arg, Out) else Out("the part that puts your bars under your character did not load") end
		return
	end
	if cmd == "under" then
		if NS and NS.Under then NS.Under.Command(arg, Out) else Out("your own bar's part did not load") end
		return
	end
	if cmd == "effects" then
		if NS and NS.Effects then NS.Effects.Command(arg, Out) else Out("the part that shows your own effects did not load") end
		return
	end
	if cmd == "text" then
		if NS and NS.Text then NS.Text.Command(arg, Out) else Out("the combat text did not load") end
		return
	end
	if cmd == "corners" then
		if NS and NS.Round then NS.Round.Command(arg, Out) else Out("the part that softens the icons' corners did not load") end
		return
	end
	if cmd == "missing" then
		if NS and NS.Missing then NS.Missing.Command(arg, Out) else Out("the part that marks missing buffs did not load") end
		return
	end
	if cmd == "levels" then
		if NS and NS.Levels then NS.Levels.Command(arg, Out) else Out("the part that writes players' levels did not load") end
		return
	end
	if cmd == "prices" then
		if NS and NS.Prices then NS.Prices.Command(arg, Out) else Out("the part that remembers auction prices did not load") end
		return
	end
	if cmd == "near" then
		if NS and NS.Near then NS.Near.Command(arg, Out) else Out("the part that places your cast bar did not load") end
		return
	end
	if cmd == "bars" or cmd == "bar" then
		if arg == "" or arg == "preview" then ColorsPreview(BARS, "Unit-frame bars 1.7.4 (class, reaction and power colors, outlined text)", "bars")
		elseif arg == "apply" then ColorsApply(false, BARS, "barsPrev", "bars")
		elseif arg == "undo" or arg == "revert" then ColorsApply(true, BARS, "barsPrev", "bars")
		else Out("usage: /bhud bars  |  /bhud bars apply  |  /bhud bars undo") end
		return
	end
	-- 1.9.0: your cast bar in your colour, and the swing and wand timers (Swing.lua; a fault there cannot reach the rest)
	if cmd == "cast" or cmd == "castbar" then
		local SW = NS and NS.Swing
		if not SW then Out("the cast bar and swing timers did not load") return end
		local set = SW.CastSet()
		if arg == "" or arg == "preview" then ColorsPreview(set, "Your cast bar 1.9.0 (your own colour, latency, ticks, kicked flash)", "cast")
		elseif arg == "apply" then ColorsApply(false, set, "castPrev", "cast")
		elseif arg == "undo" or arg == "revert" then ColorsApply(true, set, "castPrev", "cast")
		else Out("usage: /bhud cast  |  /bhud cast apply  |  /bhud cast undo") end
		return
	end
	if cmd == "swing" or cmd == "wand" or cmd == "swings" then   -- 1.9.3: /bhud swing is the main and off hand bars, /bhud wand the wand (or ranged) bar, per class
		if NS and NS.Swing then NS.Swing.Command(arg, Out, cmd == "wand" and "wand" or "melee") else Out("the swing and wand timers did not load") end
		return
	end
	if cmd == "portrait" or cmd == "portraits" then PCommand(arg) return end
	if cmd == "panels" then PanelsCommand(arg) return end
	if cmd == "lowhp" or cmd == "low" then LowCommand(arg) return end
	if msg == "fps" or msg == "perf" then Speed.Short() return end
	if msg == "fps all" or msg == "perf all" then FpsReport() return end
	if cmd == "speed" then Speed.Command(arg) return end      -- 1.26.0
	if msg == "fps reset" or msg == "smooth" then
		-- so a measurement can cover one deliberate window (one zone, one fight)
		-- instead of averaging in whatever happened at the login screen
		Speed.Reset()
		Out("frame-time sample cleared -- play the thing you care about, then /bhud fps")
		return
	end
	-- 1.8.0: the gold plan keeps its own saved table and frame (Plan.lua); a fault there cannot reach the rest
	if cmd == "plan" or cmd == "gold" then if NS and NS.Plan then NS.Plan.Command(arg, Out) else Out("the gold plan did not load") end return end
	-- 1.10.0: the silent record of this character keeps its own saved table and frame (State.lua); a fault there cannot reach the rest
	if cmd == "state" or cmd == "record" then if NS and NS.State then NS.State.Command(arg, Out) else Out("the state record did not load") end return end
	-- 1.11.0: the blessing keys and their panel keep their own frames (Bless.lua); a fault there cannot reach the rest
	if cmd == "bless" or cmd == "blessings" or cmd == "blessing" then if NS and NS.Bless then NS.Bless.Command(arg, Out) else Out("the blessing keys did not load") end return end
	-- 1.12.0: Polestar, the open source levelling guide, is met in its own file (Polestar.lua); a fault there cannot reach the rest
	if cmd == "polestar" then if NS and NS.Polestar then NS.Polestar.Command(arg, Out) else Out("the Polestar part did not load") end return end
	-- 1.17.0: the login pass asks every part where it stands and does what is left (All.lua); a fault there cannot reach the rest
	if cmd == "all" or cmd == "everything" then if NS and NS.All then NS.All.Command(arg, Out) else Out("the login pass did not load") end return end
	-- 1.18.0: the haptics signal square keeps its own frame and settings (Haptics.lua); a fault there cannot reach the rest
	if cmd == "haptics" or cmd == "haptic" then if NS and NS.Haptics then NS.Haptics.Command(arg, Out) else Out("the haptics part did not load") end return end
	-- 1.27.0: the console keys keep their own buttons and settings (Keys.lua); a fault there cannot reach the rest
	if cmd == "keys" or cmd == "key" then if NS and NS.Keys then NS.Keys.Command(arg, Out) else Out("the console keys did not load") end return end
	if not charKey then Out("this character's surname could not be read yet, so only help, colors, lowhp and fps work") return end
	-- 1.15.0: one profile and one colour scheme for every character (Uniform.lua); a fault there cannot reach the rest
	if cmd == "sync" or cmd == "uniform" then if NS and NS.Uniform then NS.Uniform.Command(arg, Out) else Out("the sync part did not load") end return end
	if cmd == "friendly" or cmd == "friends" then
		Friendly(arg)
	elseif msg == "" or msg == "status" then
		Status()
	elseif msg == "revert" then
		Revert()
	elseif msg == "apply" then
		Enable()
	elseif msg == "2" or msg == "hud2" then
		Switch(HUD2_PROFILE)
	elseif msg == "mac" or msg == "laptop" then
		-- resolved at call time: the Mac's own profile once it exists, HUD2 until then
		Switch(HasProfile(MAC_PROFILE) and MAC_PROFILE or HUD2_PROFILE)
	elseif msg == "s8" or msg == "viewfinity" then
		S8.Press("/bhud s8")
	elseif msg == "s8 redo" or msg == "s8 on" or msg == "viewfinity redo" then
		S8.Press("/bhud s8 redo", "redo")
	elseif msg == "s8 force" or msg == "viewfinity force" then
		S8.Press("/bhud s8 force", "force")
	elseif msg == "s8 level" or msg:sub(1, 9) == "s8 level " then          -- 1.35.0
		S8.LevelCommand(msg:sub(10))
	elseif msg == "back" then
		S8.Back()
	elseif msg == "s8 undo" or msg == "viewfinity undo" then
		S8.Undo()
	elseif msg == "reset-s8" or msg == "s8 reset" then
		S8.Reset()
	elseif msg == "auto" then
		AutoScreen()
	elseif msg == "pvp" then
		if not HasProfile(MAC_PVP_PROFILE) then
			Out("no profile \"" .. MAC_PVP_PROFILE .. "\" yet. Make it in /ec > Profiles (copy of Bonhomme-Mac), or use /bhud colors apply on the profile you are on.")
		else
			Switch(MAC_PVP_PROFILE)
		end
	elseif msg == "1" or msg == "hud" then
		Switch(NEW_PROFILE)
	elseif msg == "tv" or msg == "couch" then
		Switch(TV_COUCH)
	elseif msg == "desk" or msg == "external" then
		Switch(TV_DESK)
	elseif msg == "trim" or msg == "small" then
		Trim(false)
	elseif msg == "trim force" then
		Trim(false, true)
	elseif msg == "trim undo" or msg == "untrim" then
		Trim(true)
	elseif msg == "quiet" then
		Quiet(false)
	elseif msg == "loud" then
		Quiet(true)
	else
		-- 1.6.0: a typo used to print the whole status block, which looked like the command had worked
		-- 1.16.0: the nearest command is named when the word is one or two letters from it
		local near = Util.Nearest(cmd)
		Out("unknown command \"" .. msg .. "\"" .. (near and (". Did you mean /bhud " .. near .. "?") or ""))
		Help()
	end
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("PLAYER_UPDATE_RESTING")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("LOADING_SCREEN_ENABLED")
frame:RegisterEvent("LOADING_SCREEN_DISABLED")
frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= ADDON_NAME then return end
		local new = BonhommeHUDDB == nil          -- no settings of this addon on this computer: somebody who just put it in
		if type(BonhommeHUDDB) ~= "table" then S8.lostSaved = BonhommeHUDDB ~= nil BonhommeHUDDB = {} end
		if new then BonhommeHUDDB.around = true end          -- their own bars stand under their character from the first login (Around.lua)
		db = BonhommeHUDDB
		S8.CheckSaved()
		if db.enabled == nil then db.enabled = true end
		for _, field in ipairs({ "prev", "macros", "noted" }) do
			if type(db[field]) ~= "table" then db[field] = {} end
		end
		db.missing, db.failed, db.taken = {}, {}, {}
		-- 1.3.0: first run only. A paladin should see the tracker without having to be told it exists;
		-- after that db.bless.on is whatever you last left it, so this never overrides a deliberate "off".
		if db.bless == nil then db.bless = { on = true } end   -- 1.11.0: starts pinned (see Bless.lua, Settings)
		-- 1.6.0: the low-health edge starts on; /bhud lowhp turns it off and that choice is kept
		if type(db.lowhp) ~= "table" then db.lowhp = { on = true, pct = {} } end
		-- 1.7.0: portrait settings
		if type(db.portrait) ~= "table" then db.portrait = {} end
		-- 1.7.3, ONE migration (db.portrait.v < 3), whatever 1.7.x saved these settings: the installed 1.7.2 (flag v),
		-- main's 1.7.2 (flag look), 1.7.0 or 1.7.1 (no flag). The portrait starts OFF. Style: square, unless the saved
		-- settings came from main's 1.7.2 (look set, no v), which only knew the in-bar look. Alpha and zoom tuned for the
		-- old looks go back to defaults; facing, turn, flip, idle and tot are kept. Only this addon's own table is touched.
		do
			local pt = db.portrait
			local had = next(pt) ~= nil
			if (tonumber(pt.v) or 0) < 3 then
				pOver.migrated = had and "old" or nil
				local fromMain = pt.look ~= nil and pt.v == nil
				pt.on = false
				if pt.style ~= "bar" and pt.style ~= "square" then pt.style = fromMain and "bar" or "square" end
				pt.alphaSquare, pt.alphaBar = P_STYLE_ALPHA.square, P_STYLE_ALPHA.bar
				if pt.zoom == nil or pt.zoom == 0.8 or pt.zoom == 1 then pt.zoom = 0.8 end
				pt.alpha = nil
				pt.look = nil
				pt.v = 3
			end
			-- 1.7.4 (v 4): nothing changes in the saved settings; the one notice above is the whole migration
			if (tonumber(pt.v) or 0) < 4 then
				if had and not pOver.migrated then pOver.migrated = "new" end
				pt.v = 4
			end
			-- 1.8.1 (v 5): main's 1.7.2 saved color = false as a default, not a choice, and since 1.7.3 a saved false keeps
			-- the square grey. Until now a choice was not marked, so a false left from before is dropped: the square is in
			-- colour again and the bar stays grey (its default). /bhud portrait color off makes the square grey and is kept.
			if (tonumber(pt.v) or 0) < 5 then
				if pt.color == false and not pt.colorChosen then
					pt.color = nil
					if had and pt.style ~= "bar" then pOver.colorBack = true end
				end
				pt.v = 5
			end
		end
		db.version = VERSION
		return
	end
	if not db then return end
	if event == "LOADING_SCREEN_ENABLED" then S8.loading = true return end
	if event == "LOADING_SCREEN_DISABLED" then S8.loading = nil return end
	if event == "PLAYER_LOGIN" then S8.loginScale = GlobalScale() end
	if event == "PLAYER_LOGOUT" then
		RememberScale((ElvProfile()))   -- the scale you leave this screen with is the one it gets back
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		S8.loading = nil
		ScreenHint()
		if S8.lostSaved or (S8.dropped and #S8.dropped > 0) then
			Out("saved settings that could not be read were left out" .. (S8.lostSaved and " (all of them)" or (": " .. table.concat(S8.dropped, ", "))) .. ". Your ElvUI profiles were not touched.")
			S8.lostSaved, S8.dropped = nil, nil
		end
		-- 1.22.0: auto-apply the 4K ViewFinity S8 layout once on existing Bonhomme-S8 profiles, and re-pin native
		-- Edit Mode frames (your own bar, the damage meter, the quest list) on every S8 login without touching "dG".
		C_Timer.After(2, function()
			if not db then return end
			local note = db.note
			db.note = nil
			if type(note) == "string" then Out(note) end      -- what the command before a reload did
			S8.Login()
		end)
		-- 1.4.0: first time on this character only, and deferred so ElvUI's db
		-- is actually up. Never repeated: db.trimmed means a later hand-tweak in
		-- ElvUI's own GUI is yours and does not get stomped at next login.
		if not db.trimmed and not trimTimer then
			trimTimer = true
			C_Timer.After(6, function()
				-- 1.6.0: only ever on the Mac profiles (it was written for them; through 1.5.0 it trimmed
				-- whatever profile happened to be active), and a login in combat retries at the next zone
				-- instead of never.
				local p = ElvProfile()
				if not db or db.trimmed or not (p == MAC_PROFILE or p == MAC_PVP_PROFILE or p == S8_PROFILE) then trimTimer = false return end
				if InCombatLockdown() then trimTimer = false return end
				if p == S8_PROFILE and not db.s8LayoutVer then trimTimer = false return end      -- 1.25.0: not before the copy and the layout
				Trim(false)
			end)
		end
	end
	if event == "PLAYER_LOGIN" then
		Login()
	elseif not charKey then
		if event == "PLAYER_ENTERING_WORLD" then Login() end    -- the name was not there yet at PLAYER_LOGIN
	elseif event == "PLAYER_REGEN_ENABLED" then
		if needApply or needRestore then Tick() end
		if S8.needReset then S8.Reset() end
		if pendingSwitch then Switch(pendingSwitch) S8.Chose()
		elseif S8.needArrive then S8.needArrive = nil S8.Login() end
		if S8.needLayout then S8.Announce(S8.Apply(S8.needLayout == "force")) end
		if S8.needNative then S8.ApplyNative() end
		if S8.needSnap then S8.needSnap = nil if S8.On() then S8.SnapChats((select(2, ElvProfile()))) end end
	elseif event == "SPELLS_CHANGED" then
		if not macroTimer and Active() then
			macroTimer = true
			C_Timer.After(2, EnsureMacros)
		end
	else
		C_Timer.After(1, Tick) -- zone, instance or rest state changed
	end
end)
