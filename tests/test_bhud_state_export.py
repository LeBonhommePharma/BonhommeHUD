"""From the game to the page: the mock game plays three characters, writes its saved file the way the game does, and
tools/bhud_state.py turns that file into bonhomme-state.md and bonhomme-state.json.txt. Exit 1 when a check fails.
Checks that what the page says is what the game held, that it says how old it is, that no account folder name, realm
or other player's name reaches it, and that the tool refuses to write in the game folder. Pass --keep <folder> to keep
the two pages for a look."""
import json
import os
import subprocess
import sys
import tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish
from state_mock import StateWorld, ROOT

TOOL = os.path.join(ROOT, 'tools', 'bhud_state.py')
PALADIN = r'''
bagItem[1], bagItem[2], bagItem[3] = { 4498, "Brown Leather Satchel", 1 }, { 4498, "Brown Leather Satchel", 1 }, { 4498, "Brown Leather Satchel", 1 }
bagItem[4] = { 4496, "Small Brown Pouch", 1 }
fill(0, 16, 100, 12) fill(1, 8, 200, 8) fill(2, 8, 300, 5) fill(3, 8, 400, 8, 0) fill(4, 6, 500, 1)
bags[0][13] = { 2840, 20, 1, "Copper Bar" } bags[0][14] = { 2840, 14, 1, "Copper Bar" }
bags[6] = { size = 28, name = "Bank tab 1" } bags[6][1] = { 2589, 20, 1, "Linen Cloth" } bags[6][2] = { 4306, 5, 1, "Silk Cloth" }
'''
PRIEST = r'''
epochBase = epochBase + 86400                 -- the next day
surname = "Entropic" units.player.class = "PRIEST" level, xp, xpMax, money = 15, 900, 6000, 120000
zone, subzone = "The Barrens", "The Crossroads"
skills = { { "Professions", true }, { "Alchemy", false, 78, 150, 171 }, { "Herbalism", false, 50, 150, 182 } }
bagItem[1], bagItem[2], bagItem[3] = { 4498, "Brown Leather Satchel", 1 }, { 4498, "Brown Leather Satchel", 1 }, { 4498, "Brown Leather Satchel", 1 }
bagItem[4] = { 4496, "Small Brown Pouch", 1 }
fill(0, 16, 100, 4) fill(1, 8, 200, 2) fill(2, 8, 300, 0) fill(3, 8, 400, 0) fill(4, 6, 500, 0)
bags[0][5] = { 2447, 20, 1, "Peacebloom" }
questLog = { { title = "The Barrens", isHeader = true }, { title = "Plainstrider Menace", questID = 844, level = 12, isHeader = false, isHidden = false } }
questsDone = { 364, 363 }
BonhommeGuideDB.characters.Entropic = { class = "PRIEST", step = 14, of = 120, head = "Levels 14 to 16: Reach level 16 in the north Barrens", zone = "The Barrens", done = { [1] = true }, guideVersion = "11", addon = "0.15.0" }
'''
SHAMAN = r'''
epochBase = epochBase + 2 * 86400             -- the day after
surname = "Energetic" units.player.class = "SHAMAN" level, xp, xpMax, money = 10, 0, 4000, 31000
skills = { { "Professions", true }, { "Tailoring", false, 80, 150, 197 }, { "Enchanting", false, 35, 75, 333 } }
for b = 1, 4 do bagItem[b] = { 4496, "Small Brown Pouch", 1 } fill(b, 6, 100 * b, 3) end
fill(0, 16, 900, 9)
questLog = {} questsDone = {}
'''

keep = sys.argv[sys.argv.index('--keep') + 1] if '--keep' in sys.argv else None

# three sessions, one saved table carried from one to the next -----------------------------------------------------------
a = StateWorld(setup=PALADIN)
a.fire('TIME_PLAYED_MSG', 246600, 5400)
a.fire('BANKFRAME_OPENED')
a.advance(2)
a.fire('BANKFRAME_CLOSED')
a.run('''
browse = { { itemKey = { itemID = 2447 }, minPrice = 45, totalQuantity = 1200 } }
commodity[2589] = { { unitPrice = 29, quantity = 40, owners = { "Sellername" } } }
owned = { { auctionID = 77, itemKey = { itemID = 4306 }, itemLink = "|cffffffff|Hitem:4306|h[Silk Cloth]|h|r", status = 0, quantity = 20, timeLeftSeconds = 40000, buyoutAmount = 12000, bidder = "Abidder" } }
inbox = { { sender = "Auction House", subject = "Auction successful", money = 11400, daysLeft = 29.9, invoice = { "seller", "Silk Cloth", "Buyername", 0, 12000, 150, 750, 20 } }, { sender = "Afriend", subject = "private words" } }
''')
for e in ('AUCTION_HOUSE_SHOW', 'AUCTION_HOUSE_BROWSE_RESULTS_UPDATED', 'OWNED_AUCTIONS_UPDATED'):
    a.fire(e)
a.fire('COMMODITY_SEARCH_RESULTS_UPDATED', 2589)
a.advance(3)
a.fire('AUCTION_HOUSE_CLOSED')
a.fire('MAIL_SHOW')
a.fire('MAIL_INBOX_UPDATE')
a.advance(3)
a.money(11400)
a.fire('MAIL_CLOSED')
a.fire('TRADE_SKILL_SHOW')
a.advance(2)
a.fire('TRADE_SKILL_CLOSE')
a.fire('QUEST_TURNED_IN', 527, 1700, 1500)
a.money(1500)
a.fire('PLAYER_LEVEL_UP', 25)
a.advance(30)
a.fire('PLAYER_LOGOUT')
b = StateWorld(saved=a.dump(), setup=PRIEST)
b.advance(600)
b.fire('PLAYER_LOGOUT')
c = StateWorld(saved=b.dump(), setup=SHAMAN)
c.advance(60)
c.fire('PLAYER_LOGOUT')
saved_text = 'BonhommeHUDDB = {\n\t["enabled"] = true,\n\t["version"] = "1.10.0",\n}\n' + c.dump()

with tempfile.TemporaryDirectory() as tmp:
    game = os.path.join(tmp, 'World of Warcraft', '_forever_')
    sv = os.path.join(game, 'WTF', 'Account', 'ACCOUNTNAME123', 'SavedVariables')
    os.makedirs(sv)
    with open(os.path.join(sv, 'BonhommeHUD.lua'), 'w', encoding='utf-8') as f:
        f.write(saved_text)
    out = keep or os.path.join(tmp, 'state')
    run = subprocess.run([sys.executable, '-I', '-B', TOOL, '--find', game, out], capture_output=True, text=True)
    check('the tool finds the saved file by itself and writes the two pages and its run note', (run.returncode, sorted(os.listdir(out))), (0, ['bonhomme-state.json.txt', 'bonhomme-state.md', 'last-run.txt']))
    check('what it prints names no folder of the account', ('ACCOUNTNAME123' in run.stdout + run.stderr, 'written: bonhomme-state.md' in run.stdout), (False, True))
    md = open(os.path.join(out, 'bonhomme-state.md'), encoding='utf-8').read()
    js = json.load(open(os.path.join(out, 'bonhomme-state.json.txt'), encoding='utf-8'))
    both = md + json.dumps(js)
    check('no account folder, realm, seller, buyer, bidder, mail sender or mail subject reaches either page',
          [n for n in ('ACCOUNTNAME123', 'Realm-1', 'Realm1', 'Sellername', 'Buyername', 'Abidder', 'Afriend', 'private words', 'Auction successful') if n in both], [])
    chars = js['state']['characters']
    check('three characters, each under first name and surname', sorted(chars), ['Bonhomme Energetic', 'Bonhomme Enthalpic', 'Bonhomme Entropic'])
    check('the page opens with all three at a glance, the latest played first', [l.split('|')[1].strip() for l in md.split('## At a glance')[1].split('\n## ')[0].splitlines() if l.startswith('| ') and 'Character' not in l and '---' not in l],
          ['Energetic', 'Entropic', 'Enthalpic'])
    check('levels', (chars['Bonhomme Enthalpic']['level'], chars['Bonhomme Entropic']['levelFrac'], chars['Bonhomme Energetic']['level']), (24, 15.15, 10))
    check('the page says when the game wrote its file and how old each read is', ("From the game's saved file of" in md, 'before this page was written' in md, 'play since then is not in it' in md), (True, True, True))

    # as they were on 14 Dec 2026: Entropic and Enthalpic carry 8-slot bags with one 6-slot left, Energetic 6-slot bags everywhere
    def bag_sizes(name):
        return [x['slots'] for x in chars[name]['bags']['containers'] if x['bag'] > 0]
    check('the bags themselves: 8, 8, 8 and one 6 on the paladin and the priest, 6 everywhere on the shaman',
          (bag_sizes('Bonhomme Enthalpic'), bag_sizes('Bonhomme Entropic'), bag_sizes('Bonhomme Energetic')), ([8, 8, 8, 6], [8, 8, 8, 6], [6, 6, 6, 6]))
    pal = md.split('## Enthalpic')[1].split('\n## ')[0]
    check('the page lists each bag with its size, free slots and rarity', ('| 1 | Brown Leather Satchel | 8 | 0 | common | anything |' in pal, '| 4 | Small Brown Pouch | 6 | 5 | common | anything |' in pal,
          '| 0 | Backpack | 16 | 2 |  | anything |' in pal, '4 of 5 bag slots hold a bag.' in pal), (True, True, True, True))
    check('free slots add up', ('10 of 46 slots free' in pal, chars['Bonhomme Enthalpic']['bags']['slots']), (True, {'total': 46, 'free': 10}))
    check('two stacks of bars are one line', '| Copper Bar | 34 | 2 | common | 2840 |' in pal, True)
    check('slots used by rarity', 'Slots used, by rarity of what is in them: poor 8, common 28.' in pal, True)
    check('the bank, read while it was open', ('### Bank' in pal, '26 of 28 slots free' in pal, '| Linen Cloth | 20 | 1 | common | 2589 |' in pal), (True, True, True))
    check('a bank never opened says what to do', 'Open the bank once on this character.' in md.split('## Entropic')[1].split('\n## ')[0], True)
    check('skills and professions', ('| Engineering | 132 | 150 | Professions |' in pal, '| Alchemy | 78 | 150 | Professions |' in md, '| Enchanting | 35 | 75 | Professions |' in md), (True, True, True))
    check('recipes by how hard they are now', ('### Recipes: Engineering (4 known' in pal, '- **optimal** (orange, always a skill point): Big Bronze Bomb' in pal, 'Gold Power Core' not in pal), (True, True, True))
    check('the quest log with objectives', ('### Quest log (3 of 25)' in pal, '| Elixir of Pain | 24 | Hillsbrad Foothills | open | Mudsnout Blossom: 3/8 | 502 |' in pal,
          '| Battle of Hillsbrad | 22 | Hillsbrad Foothills | ready to hand in | done: Hillsbrad Farmer slain: 10/10 | 527 |' in pal), (True, True, True))
    check('quests handed in, as ranges, and the hand-in seen', ('### Quests handed in (10' in pal, '`358,363-365,376,404,426-427,5481-5482`' in pal, '| 527 | 24.25 | 1700 | 15s |' in pal), (True, True, True))
    check('reputation with the standing by name', ('| Undercity | Friendly | 1200 of 6000 | Horde |' in pal, '| Orgrimmar | Friendly | 100 of 6000 | Horde | watched |' in pal), (True, True))
    check('the guide step, per character', ('step 31 of 96, "Levels 24 to 26: Hillsbrad" in Hillsbrad Foothills' in pal, 'step 14 of 120' in md.split('## Entropic')[1], 'no step read' in md.split('## Energetic')[1]), (True, True, True))
    check('played time and the level history', ('68.5 h in all' in pal, '### Level history' in pal, '| 25 |' in pal), (True, True, True))
    check('your auctions, the invoice, the ledger', ('| Silk Cloth | 20 | 1g 20s |' in pal, '| sold | Silk Cloth | 20 | 1g 20s | 1s 50c | 7s 50c |' in pal, '### Gold ledger' in pal, '+1g 14s' in pal), (True, True, True, True))
    check('the prices seen, shared by the three', ('## Prices seen at the auction house (2 items)' in md, '| Peacebloom |' in md, '| 45c | 1200 | browse |' in md, '| 29c | 40 | commodity |' in md), (True, True, True, True))
    check('what the record cost, from the game\'s own timer', ('## What the record cost in the game, last session' in md, '| bags |' in md.split('## What the record cost')[1]), (True, True))
    check('the page is one a text reader can take in parts: under 40 KB for these three', len(md.encode('utf-8')) < 40 * 1024, True)
    print('     page %.1f KB, JSON %.1f KB, saved file %.1f KB' % (len(md.encode('utf-8')) / 1024, os.path.getsize(os.path.join(out, 'bonhomme-state.json.txt')) / 1024, len(saved_text.encode('utf-8')) / 1024))

    inside = subprocess.run([sys.executable, '-I', '-B', TOOL, '--find', game, os.path.join(game, 'Interface', 'AddOns', 'out')], capture_output=True, text=True)
    check('an output folder in the game folder is refused, and nothing is made there', (inside.returncode, os.path.exists(os.path.join(game, 'Interface'))), (2, False))
    check('the saved file is byte for byte what the game wrote', open(os.path.join(sv, 'BonhommeHUD.lua'), encoding='utf-8').read() == saved_text, True)
    none = subprocess.run([sys.executable, '-I', '-B', TOOL, '--find', os.path.join(tmp, 'nowhere'), os.path.join(tmp, 'x')], capture_output=True, text=True)
    check('no game folder: exit 1, one plain line, nothing written', (none.returncode, 'log in once' in none.stdout, os.path.exists(os.path.join(tmp, 'x'))), (1, True, False))

self = subprocess.run([sys.executable, '-I', '-B', TOOL, '--selftest'], capture_output=True, text=True)
check('the tool\'s own self-test passes', (self.returncode, 'selftest: 0 failed' in self.stdout), (0, True))
finish()
