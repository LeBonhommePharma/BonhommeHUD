# BonhommeHUD state record, format 1

What `State.lua` keeps, when each part is read, and how it gets from the game to a page a Claude session can read.
Other addons and scripts may read the record. Only `State.lua` writes it.

## The path

1. **In the game.** `State.lua` keeps one saved table, `BonhommeHUDState`. It reads a part of it a few seconds after the game says that part changed, never in combat, and draws and prints nothing.
2. **To disk.** The game writes the table to `WTF/Account/<account>/SavedVariables/BonhommeHUD.lua` when you log out or type `/reload`, and at no other time. Nothing else may write that file.
3. **To a page.** `tools/bhud_state.sh` (which runs `tools/bhud_state.py`) reads that file and writes two files in `~/WoW-backups/state/`:
   - `bonhomme-state.md`, the record laid out for reading: one table for all characters, then a section per character;
   - `bonhomme-state.json.txt`, the record whole, as JSON.
4. **To Claude.** A session reads either file with the Mac file tools, which list `.md` and `.txt` under the home folder.

So the page is as fresh as the last logout or `/reload`, and no fresher. Its first lines give three times: when the page was written, when the game wrote its file, and, per character, when the record was last read in game.

## What is read, and when

| Part | Holds | Read when |
| --- | --- | --- |
| `basic` | level, XP, rested XP, gold, class, race, faction | login; 2 to 5 s after XP, gold, resting or zone change; logout |
| `location` | zone, subzone, map and position, hearthstone inn | login; 2 s after a zone change; logout |
| `stats` | primary stats, armor, attack and spell power, health, mana | login |
| `skills` | every skill line with rank and cap, professions among them | login; 3 s after a skill changes; logout |
| `spells`, `talents` | spell book, talents and points spent | login; 10 s after spells change |
| `equipment` | each worn item: slot, id, name, rarity | login; 3 s after gear changes; logout |
| `bags` | each bag (slots, free, rarity, what it may hold), every item by id with count, stacks and rarity, slots used by rarity | login; 5 s after bags change; logout |
| `bank` | the same for each bank tab | only while the bank window is open: 1 s after it opens or changes, and once as it closes |
| `quests` | the quest log: id, title, level, zone, done or not, each objective with have and need | login; 15 s after the log changes; 3 s after a hand-in; logout |
| `questsDone` | every quest already handed in, as id ranges | login; 20 s after a hand-in |
| `reputation` | each faction: standing, value, floor, ceiling, heading | login; 8 s after a reputation change; logout |
| `guide` | the step BonhommeGuide is on for this character, and how many steps are marked | login; logout |
| `polestar` | Polestar's guide and step for this character, its version and the look it wears; absent without Polestar | login; 3 s after Polestar names a new guide or step; logout |
| `pvp` | honor and the Legacy track, where the client gives them | login |
| `recipes` | the recipes of a profession window, with difficulty | only while your own profession window is open |
| `ahBrowse`, `ahCommodity`, `ahItem` | the lowest price and quantity of what your own browsing and searches bring back | only at the auction house, 0.5 to 1 s after results arrive |
| `ahOwned` | your own auctions | only at the auction house, when the game loads them (it does when you open the Auctions tab) |
| `mail` | auction house invoices in the inbox: sold, bought, price, deposit, cut | only while the mailbox is open |

Kept as they happen, with no read: the gold ledger (`gold[day][context]` = got and spent, where context is quest, vendor, flight, loot, trainer, auction, mail, trade, bank or other), level-ups with /played at the ding, quest hand-ins with their XP and gold, sessions (login and logout time, level, gold, zone, /played), and a log of your auctions posted, cancelled, sold and expired.

What a character has to do once, since the game shows these only at their window: open the bank, open each profession window, and at the auction house browse or search what you care about and open the Auctions tab. Everything else is read by logging in.

## What it costs

- No `OnUpdate`. Every read is started by a game event and waits, so 50 bag events in a second are one read.
- Nothing is read in combat except level and place. What changed during a fight is read when it ends.
- The login read is spread: eleven parts, 0.2 s apart, starting 8 s after login.
- Each part's read time is measured with the game's own clock and kept in `cost.parts` (`n` reads, `ms` in total, `max` for the longest). `/bhud state cost` prints it, and it reaches the page.
- Lists are capped (40 quests, 400 spells, 250 priced items with 8 observations each, 45 days of gold), so the saved file stays small.

## What is never recorded

No account name, no realm name, and nothing about another player: no seller, buyer, bidder, or mail sender. At the auction house nothing is sent: no search is run, and nothing is posted, bid on, bought or cancelled. One `/played` request is sent per login, and its two chat lines are kept out of the chat.

## The table

```
-- the saved table BonhommeHUDState
{
  schema = 1, addon = "<version>", enabled = nil | false,
  updated = "<UTC time>", updatedEpoch = <seconds>,
  client = { version, build, toc },
  cost = { since, parts = { <part> = { n, ms, max } } },
  market = { at, prices = { [itemID] = { id, name, seen, obs = { { t, min, qty, src } } } } },
  lastError = { at, event, text },
  characters = { ["<first name> <surname>"] = <character> },
}
```

A character, with every list oldest first:

```
name, firstName, surname, class, classFile, race, faction
level, levelFrac, xp, xpMax, rested, resting, money (copper)
updated, updatedEpoch, reason, fullAt
played    = { total, level, at }                      seconds
location  = { zone, subzone, map, mapID, x, y, bind }
stats     = { strength, agility, stamina, intellect, spirit, armor, attackPower, healthMax, manaMax, spellPower, healing, crit, manaRegen, ... }
pvp       = { rankID, rank, rankName, lifetimeKills, honor, honorLevel }, legacy = { level, at }
skills    = { { id, name, rank, max, group } }        skillsFrom says which game call gave them
spells    = { { id, name, rank, tab, passive } }
talents   = { { name, rank, max, tab, tier, column } }, talentPoints = { spent = { <per tab> } }
equipment = { { slot, id, name, quality } }
bags      = { at, bagSlots, slots = { total, free },
              containers = { { bag, slots, free, name, id, quality, family } },
              items = { { id, name, count, stacks, quality } },
              quality = { poor, common, uncommon, rare, epic, ... } }   slots used, by rarity of what is in them
bank      = the same shape, or absent until the bank was opened
quests    = { { id, title, level, zone, complete, group, objectives = { { text, have, need, done } } } }
questLog  = { held, cap }
questsDone = { at, n, ids = "358,363-365,376" }
reputation = { { id, name, standing, value, floor, ceiling, group, atWar, watched, kept } }   kept: under a folded heading, from an earlier read
guide     = { at, addon, guideVersion, character, step, of, marked, head, zone, saved }
polestar  = { at, addon, api, skinApi, guide, title, step, of, skin, seen }   -- title and of are left out when Polestar does not give them
recipes   = { ["<profession>"] = { at, n, list = { { id, name, difficulty } } } }
auctions  = { at, epoch, n, owned = { { auction, id, name, count, buyout, bid, left, sold } } }   left: seconds
auctionLog = { { t, kind, auction, text } }           kind: posted, cancelled, sold, expired
sales     = { { t, kind, item, count, price, deposit, cut } }           kind: sold, bought
gold      = { ["YYYY-MM-DD"] = { <context> = { got, spent } } }
levels    = { { level, at, epoch, played } }
turnins   = { { t, id, title, level, xp, money } }
sessions  = { { login, logout, loginEpoch, logoutEpoch, levelIn, levelOut, moneyIn, moneyOut, zoneIn, zoneOut, playedIn, playedOut } }
errors    = { <part> = "<why its last read failed>" }
imported  = { from, at, took }                        once, from BonhommeSync's saved table
```

Beside `characters`, at the top of the record: `check`, what `/bhud check` found the last time it was typed (kept only while the record is on).

```
check     = { at, version, toc, ok, summary, problems = { "<line>" }, notes = { "<line>" }, parts, partsLoaded, calls, callsFound,
              missingCalls = { "<name>" }, events, eventsAsked, missingEvents = { "<name>" }, client = { version, build, toc }, companions = { "<addon and version>" } }
```

Rules a reader can rely on:

- A part that could not be read keeps its earlier value: the bank when its window is shut, bags when no item is readable, level and gold when the client hides them. `at` on a part is when it was last really read.
- Rarity is the game's number on items and bags (0 poor, 1 common, 2 uncommon, 3 rare, 4 epic) and a name in the `quality` counts.
- Money is copper everywhere. Times ending in `Z` are UTC; `epoch` and `t` are seconds.
- A field the client marks secret is left out, never guessed.
- A later format adds fields. If a field ever changes meaning, `schema` goes up.

## Commands

`/bhud state` says what the record holds for this character. `/bhud state now` reads every part at once. `/bhud state cost` prints the read times. `/bhud state off` stops recording and `/bhud state on` starts it again; the record already kept stays, and gold that moved while it was off is not booked when it comes back on. `/bhud check` keeps its result in the record; the page shows it under "The addon's own check".

## On the Mac

`bash tools/bhud_state.sh` writes the pages now. `status` says how old everything is. `watch` describes, and `watch --apply` installs, one launchd agent that writes the pages each time the game writes its saved files; `unwatch --apply` removes it. `selftest` runs all of it on a made-up game folder. None of them writes in the game folder.
