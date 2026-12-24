"""BonhommeHUD's state record (State.lua, /bhud state): mock game under Lua 5.1, no game needed. Exit 1 when a check fails.
Covers: that it is silent and draws nothing, that reads are spread out, held back in combat and one per burst of events,
every part of the record (level, bags and the bags themselves, bank, quests and finished quests, reputation, the guide
step, recipes, spells, gear), the auction house (only what your own browsing shows, never a query), the mailbox invoices,
the gold ledger, /played without its chat lines, secret values, the three characters side by side, the commands, the
switch, what a fault does, and the size and the cost of a full read on a full character."""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish
from state_mock import StateWorld, SRC, TOC, EPOCH, lua_literal

ME = 'BonhommeHUDState.characters["Bonhomme Enthalpic"]'
BAGS = r'''
bagItem[1], bagItem[2], bagItem[3] = { 4496, "Small Brown Pouch", 1 }, { 4496, "Small Brown Pouch", 1 }, { 5571, "Small Black Pouch", 1 }
bagItem[4] = { 4245, "Small Silk Pack", 1 }
fill(0, 16, 100, 10)            -- backpack: 10 of 16 slots used
fill(1, 6, 200, 6, 0)           -- a 6-slot pouch full of grey items
fill(2, 6, 300, 2)
fill(3, 6, 400, 0)
fill(4, 10, 500, 4, 2)
bags[0][11] = { 2447, 20, 1, "Peacebloom" }
bags[0][12] = { 2447, 7, 1, "Peacebloom" }      -- a second stack of the same herb
bags[6] = { size = 28, name = "Bank tab 1" }
bags[6][1] = { 2589, 20, 1, "Linen Cloth" }
bags[6][2] = { 2589, 12, 1, "Linen Cloth" }
bags[6][3] = { 4306, 5, 1, "Silk Cloth" }
'''


def code_only(src):
    """Lua source without comments and without the text of its strings."""
    src = re.sub(r'--\[\[.*?\]\]', '', src, flags=re.S)
    src = re.sub(r'--[^\n]*', '', src)
    return src


TOC_VERSION = re.search(r'^## Version: (\S+)$', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'addons', 'BonhommeHUD', 'BonhommeHUD.toc'), encoding='utf-8').read(), re.M).group(1)   # written once, in the .toc

# 1. it loads, adds one frame, draws nothing, and holds no call that changes anything --------------------------------------
w = StateWorld(setup=BAGS)
check('1 State.lua is in the .toc, after the files it reads from and before Polestar.lua, which hands it a part; the login pass and the self-check read them all and load last', TOC[-4:], ['State.lua', 'Polestar.lua', 'All.lua', 'Check.lua'])
check('1 it loads into the addon namespace', w.ev('type(NS.State)'), 'table')
frames_before, created_before = w.created_before['State.lua']
check('1 it creates one frame and nothing else (no texture, no text, no model)', (w.created_before['Polestar.lua'][0] - frames_before, w.created_before['Polestar.lua'][1] - created_before), (1, 1))
check('1 that frame has no OnUpdate: nothing runs every frame', w.ev('frames[%d].scripts.OnUpdate == nil' % (frames_before + 1)), True)
check('1 that frame is never placed on the screen', w.ev('#frames[%d].points' % (frames_before + 1)), 0)
bare = StateWorld(setup=BAGS, load=[n for n in TOC if n != 'State.lua'])
check('1 the one global it adds is its saved table', sorted(w.globals() - bare.globals()), ['BonhommeHUDState'])
code = code_only(SRC['State.lua'])
FORBIDDEN = ('OnUpdate', 'SendBrowseQuery', 'SendSearchQuery', 'SendSellSearchQuery', 'QueryOwnedAuctions', 'QueryBids', 'ReplicateItems', 'SearchForFavorites',
             'PostItem', 'PostCommodity', 'PlaceBid', 'CancelAuction', 'StartCommoditiesPurchase', 'ConfirmCommoditiesPurchase', 'SetCVar', 'hooksecurefunc',
             'COMBAT_LOG', 'UseContainerItem', 'PickupContainerItem', 'DeleteCursorItem', 'AbandonQuest', 'SendMail', 'TakeInboxMoney', 'TakeInboxItem',
             'DeleteInboxItem', 'BuyMerchantItem', 'RepairAllItems', 'SendChatMessage', 'SendAddonMessage', 'ExpandFactionHeader', 'CollapseFactionHeader',
             'ExpandAllFactionHeaders', 'SetWatchedFaction', 'ReloadUI', 'ElvDB', 'ElvUI', 'GetRealmName()', 'CreateTexture', 'CreateFontString', ':Show()')
check('1 the file names no call that searches, posts, bids, buys, mails, sells, uses, deletes, sets or draws', [f for f in FORBIDDEN if f in code], [])
check('1 the only request it sends is /played', sorted(set(re.findall(r'\b(Request\w+|Query\w+|Send\w+)\b', code))), ['RequestTimePlayed'])
check('1 no placeholder left in the file', re.findall(r'\b(TODO|TBD|FIXME|XXX|placeholder|lorem)\b', SRC['State.lua'], re.I), [])

# 2. silent: the chat is the same with and without it ---------------------------------------------------------------------
without = StateWorld(setup=BAGS, load=[n for n in TOC if n != 'State.lua'])
w.advance(60)
without.advance(60)
check('2 after login and a minute of play it has printed nothing', w.ev('table.concat(printed, "\\n")'), without.ev('table.concat(printed, "\\n")'))
check('2 no error was noted', w.ev('BonhommeHUDState.lastError == nil'), True)

# 3. the first login: every part read once, spread over two seconds ---------------------------------------------------------
check('3 filed under first name and surname', w.ev('(function() local t = {} for k in pairs(BonhommeHUDState.characters) do t[#t + 1] = k end return table.concat(t, ",") end)()'), 'Bonhomme Enthalpic')
check('3 level, fraction of the bar, gold, class, race, faction', (w.char('.level'), w.char('.levelFrac'), w.char('.money'), w.char('.classFile'), w.char('.race'), w.char('.faction')),
      (24, 24.25, 153075, 'PALADIN', 'Undead', 'Horde'))
check('3 rested XP and place', (w.char('.rested'), w.char('.location.zone'), w.char('.location.subzone'), w.char('.location.x'), w.char('.location.bind')),
      (1200, 'Hillsbrad Foothills', 'Tarren Mill', 60.1, 'Tarren Mill'))
check('3 no realm and no account name anywhere in the saved table', [s for s in ('Realm-1', 'Realm1', 'Account') if s in w.dump()], [])
check('3 seven skills under their headings, read with C_SkillInfo', (w.ev('#%s.skills' % ME), w.char('.skills[1].name'), w.char('.skills[1].rank'), w.char('.skills[1].max'), w.char('.skills[1].group'), w.char('.skillsFrom')),
      (7, 'Engineering', 132, 150, 'Professions', 'C_SkillInfo'))
check('3 spells with their rank', (w.ev('#%s.spells' % ME), w.char('.spells[1].name'), w.char('.spells[1].rank'), w.char('.spells[3].passive')), (3, 'Seal of Righteousness', 'Rank 3', True))
check('3 gear by slot', (w.ev('#%s.equipment' % ME), w.char('.equipment[1].slot'), w.char('.equipment[1].name'), w.char('.equipment[2].slot'), w.char('.equipment[2].quality')),
      (2, 'head', 'Barbaric Iron Helm', 'mainhand', 3))
check('3 the game version', (w.ev('BonhommeHUDState.client.version'), w.ev('BonhommeHUDState.client.build'), w.ev('BonhommeHUDState.schema'), w.ev('BonhommeHUDState.addon')), ('1.60.1', '71346', 1, TOC_VERSION))
check('3 a session was opened', (w.ev('#%s.sessions' % ME), w.char('.sessions[1].levelIn'), w.char('.sessions[1].moneyIn'), w.char('.sessions[1].zoneIn')), (1, 24.25, 153075, 'Hillsbrad Foothills'))
ran = [round(float(x), 2) for x in w.ev('table.concat(readsAt, " ")').split()]
spread = sorted(set(t for t in ran if 108 <= t <= 111))
check('3 the eleven parts of the first read ran on eleven different moments, 0.2 s apart', (len(spread) >= 11, round(min(b - a for a, b in zip(spread, spread[1:])), 2) >= 0.2), (True, True))
check('3 every part of the first read was timed', sorted(w.ev('(function() local t = {} for k in pairs(BonhommeHUDState.cost.parts) do t[#t + 1] = k end return table.concat(t, " ") end)()').split()),
      sorted('basic location stats skills equipment bags quests reputation guide polestar talents spells questsDone pvp'.split()))

# 4. the bags, and the bags themselves -------------------------------------------------------------------------------------
check('4 slots: 44 in all, 20 free', (w.char('.bags.slots.total'), w.char('.bags.slots.free')), (44, 20))
check('4 five containers of five bag slots plus the backpack', (w.ev('#%s.bags.containers' % ME), w.char('.bags.bagSlots')), (5, 5))
check('4 the backpack: 16 slots, 4 free', (w.char('.bags.containers[1].bag'), w.char('.bags.containers[1].name'), w.char('.bags.containers[1].slots'), w.char('.bags.containers[1].free')), (0, 'Backpack', 16, 4))
check('4 a 6-slot pouch: which bag it is, its size, its rarity, how full', (w.char('.bags.containers[2].name'), w.char('.bags.containers[2].id'), w.char('.bags.containers[2].slots'), w.char('.bags.containers[2].free'), w.char('.bags.containers[2].quality')),
      ('Small Brown Pouch', 4496, 6, 0, 1))
check('4 the 10-slot pack', (w.char('.bags.containers[5].name'), w.char('.bags.containers[5].slots'), w.char('.bags.containers[5].free')), ('Small Silk Pack', 10, 6))
check('4 an empty bag slot has no container line (Entropic and Enthalpic have one 6-slot left, Energetic 6-slot everywhere)', w.ev('(function() for _, c in ipairs(%s.bags.containers) do if c.bag == 5 then return true end end return false end)()' % ME), False)
herb = '(function() for _, it in ipairs(%s.bags.items) do if it.id == 2447 then return it end end end)()' % ME
check('4 two stacks of one herb are one line: 27 in 2 slots', (w.ev(herb + '.name'), w.ev(herb + '.count'), w.ev(herb + '.stacks'), w.ev(herb + '.quality')), ('Peacebloom', 27, 2, 1))
check('4 slots used by rarity: 6 grey, 14 white, 4 green', (w.char('.bags.quality.poor'), w.char('.bags.quality.common'), w.char('.bags.quality.uncommon')), (6, 14, 4))
check('4 23 kinds of item, sorted by name', (w.ev('#%s.bags.items' % ME), w.char('.bags.items[1].name')), (23, 'Item 100'))

# 5. one read for a burst of events; none in combat; the catch-up after the fight ---------------------------------------------
w.advance(30)
w.reset()
for _ in range(50):
    w.fire('BAG_UPDATE_DELAYED')
    w.advance(0.02)
check('5 fifty bag events in a second cost no read yet', w.calls('container.item'), 0)
w.advance(6)
check('5 then one read of the bags: 44 slots, 44 item reads', w.calls('container.item'), 44)
w.reset()
w.run('combat = true')
for e in ('BAG_UPDATE_DELAYED', 'QUEST_LOG_UPDATE', 'SKILL_LINES_CHANGED', 'UPDATE_FACTION', 'PLAYER_EQUIPMENT_CHANGED', 'SPELLS_CHANGED'):
    w.fire(e)
w.advance(40)
check('5 in combat: no bag, quest, skill, reputation, gear or spell read at all', (w.calls('container'), w.calls('quest'), w.calls('skill'), w.calls('reputation'), w.calls('inventory'), w.calls('spell')), (0, 0, 0, 0, 0, 0))
w.run('combat = false; bags[3][1] = { 765, 3, 1, "Silverleaf" }')
w.fire('PLAYER_REGEN_ENABLED')
w.advance(5)
check('5 after the fight each of them is read once', (w.calls('container.item'), w.calls('quest') > 0, w.calls('skill') > 0, w.calls('reputation') > 0, w.calls('spell') > 0), (44, True, True, True, True))
check('5 and what was looted during the fight is in the record', w.ev('(function() for _, it in ipairs(%s.bags.items) do if it.id == 765 then return it.count end end end)()' % ME), 3)
w.reset()
w.advance(300)
check('5 five idle minutes: not one game call', w.calls(), 0)

# 6. the bank: only while its window is open ------------------------------------------------------------------------------------
check('6 before the bank was opened there is no bank part', w.char('.bank == nil'), True)
w.fire('BANKFRAME_OPENED')
w.advance(2)
check('6 opened: 28 slots, 25 free, 2 kinds of item', (w.char('.bank.slots.total'), w.char('.bank.slots.free'), w.ev('#%s.bank.items' % ME)), (28, 25, 2))
check('6 linen in two stacks is one line of 32', (w.char('.bank.items[1].name'), w.char('.bank.items[1].count'), w.char('.bank.items[1].stacks')), ('Linen Cloth', 32, 2))
check('6 the bank tab is listed as a container', (w.char('.bank.containers[1].bag'), w.char('.bank.containers[1].slots'), w.char('.bank.containers[1].name')), (6, 28, 'Bank tab 1'))
w.run('bags[6][4] = { 765, 9, 1, "Silverleaf" }')
w.fire('PLAYERBANKSLOTS_CHANGED')
w.advance(2)
check('6 a deposit while it is open is read', w.ev('#%s.bank.items' % ME), 3)
w.fire('BANKFRAME_CLOSED')
stamp = w.char('.bank.at')
w.run('bags[6] = nil')
w.fire('PLAYERBANKSLOTS_CHANGED')
w.fire('BAG_UPDATE_DELAYED')
w.advance(10)
check('6 closed: the bank is not read again and what was read stays', (w.ev('#%s.bank.items' % ME), w.char('.bank.at') == stamp), (3, True))

# 7. quests: the log with its objectives, every quest handed in, and a hand-in ---------------------------------------------------
check('7 three quests in the log, the hidden one left out, cap 25', (w.ev('#%s.quests' % ME), w.char('.questLog.held'), w.char('.questLog.cap')), (3, 3, 25))
check('7 a finished quest: its zone, its level, complete', (w.char('.quests[1].title'), w.char('.quests[1].id'), w.char('.quests[1].zone'), w.char('.quests[1].level'), w.char('.quests[1].complete')),
      ('Battle of Hillsbrad', 527, 'Hillsbrad Foothills', 22, True))
check('7 an open quest with its count', (w.char('.quests[2].complete'), w.char('.quests[2].objectives[1].text'), w.char('.quests[2].objectives[1].have'), w.char('.quests[2].objectives[1].need')),
      (None, 'Mudsnout Blossom: 3/8', 3, 8))
check('7 a group quest says for how many', (w.char('.quests[3].title'), w.char('.quests[3].group'), w.char('.quests[3].zone')), ('Arugal Must Die', 5, 'Silverpine Forest'))
check('7 ten quests handed in, as ranges', (w.char('.questsDone.n'), w.char('.questsDone.ids')), (10, '358,363-365,376,404,426-427,5481-5482'))
check('7 Ranges: runs, singles, a repeat', w.ev('NS.State.Ranges({ 1, 2, 3, 7, 9, 10, 10, 11, 40 })'), '1-3,7,9-11,40')
w.run('table.insert(questsDone, 527); table.remove(questLog, 2); xp = 4200')
w.fire('QUEST_TURNED_IN', 527, 1700, 1500)
w.money(1500)
w.fire('QUEST_LOG_UPDATE')
w.advance(25)
check('7 the hand-in is in the list of hand-ins, with its XP and coin and the level it was done at', (w.ev('#%s.turnins' % ME), w.char('.turnins[1].id'), w.char('.turnins[1].xp'), w.char('.turnins[1].money'), w.char('.turnins[1].level')),
      (1, 527, 1700, 1500, 24.42))
check('7 the log and the finished list follow', (w.ev('#%s.quests' % ME), w.char('.questsDone.n'), w.char('.questsDone.ids')), (2, 11, '358,363-365,376,404,426-427,527,5481-5482'))
w.run('doneFails = true')
w.fire('QUEST_TURNED_IN', 502, 100, 0)
w.advance(25)
check('7 a client that stops giving the finished list: the earlier one is kept and the gap is named', (w.char('.questsDone.n'), 'finished quests' in (w.char('.errors.questsDone') or '')), (11, True))
w.run('doneFails = false; questsDone = { 364 }')
w.fire('QUEST_TURNED_IN', 502, 100, 0)
w.advance(25)
check('7 a finished list that comes back shorter is a failed read: kept', (w.char('.questsDone.n'), 'shorter' in (w.char('.errors.questsDone') or '')), (11, True))
w.run('questsDone = { 364, 363, 365, 376, 404, 5481, 5482, 427, 426, 358, 527, 502 }')
w.fire('QUEST_TURNED_IN', 502, 100, 0)
w.advance(25)
check('7 a good read clears the note', (w.char('.questsDone.n'), w.char('.errors == nil') or w.char('.errors.questsDone == nil')), (12, True))

# 8. reputation: the list, and a heading you folded ------------------------------------------------------------------------------
check('8 four reputations with standing, value and the bar\'s two ends', (w.ev('#%s.reputation' % ME), w.char('.reputation[1].name'), w.char('.reputation[1].id'), w.char('.reputation[1].standing'), w.char('.reputation[1].value'),
      w.char('.reputation[1].floor'), w.char('.reputation[1].ceiling'), w.char('.reputation[1].group')), (4, 'Undercity', 68, 5, 4200, 3000, 9000, 'Horde'))
check('8 the watched one is marked', (w.char('.reputation[2].name'), w.char('.reputation[2].watched')), ('Orgrimmar', True))
w.run('factions[4].isCollapsed = true; factions[2].currentStanding = 4450')
w.fire('UPDATE_FACTION')
w.advance(10)
check('8 a folded heading: its two factions stay, marked kept; the others are fresh', (w.ev('#%s.reputation' % ME), w.char('.reputation[1].value'), w.char('.reputation[3].name'), w.char('.reputation[3].kept'), w.char('.reputationFolded[1]')),
      (4, 4450, 'Booty Bay', True, 'Steamwheedle Cartel'))
check('8 the reputation window is never unfolded or folded for you', w.calls('reputation.changed'), 0)
w.run('factions[4].isCollapsed = false')
w.fire('UPDATE_FACTION')
w.advance(10)
check('8 unfolded again: read fresh, the kept mark gone', (w.char('.reputation[3].name'), w.char('.reputation[3].kept'), w.char('.reputationFolded == nil')), ('Booty Bay', None, True))

# 9. the guide step, from BonhommeGuide's own saved table --------------------------------------------------------------------------
check('9 the step BonhommeGuide is on for this class', (w.char('.guide.character'), w.char('.guide.step'), w.char('.guide.of'), w.char('.guide.head'), w.char('.guide.marked'), w.char('.guide.guideVersion')),
      ('Enthalpic', 31, 96, 'Levels 24 to 26: Hillsbrad', 3, '11'))
g = StateWorld(setup='BonhommeGuideDB = nil')
check('9 without BonhommeGuide loaded there is no guide part, and no error', (g.char('.guide == nil'), g.char('.errors == nil')), (True, True))
check('9 the guide\'s table is only read', w.ev('BonhommeGuideDB.characters.Enthalpic.step'), 31)

# 10. recipes: your own profession window, never somebody else's ---------------------------------------------------------------------
w.reset()
w.fire('TRADE_SKILL_SHOW')
w.fire('TRADE_SKILL_LIST_UPDATE')
w.advance(2)
check('10 four learned recipes, each with how hard it is now; the one not learned left out', (w.char('.recipes.Engineering.n'), w.char('.recipes.Engineering.list[1].name'), w.char('.recipes.Engineering.list[1].difficulty'),
      w.char('.recipes.Engineering.list[4].name'), w.char('.recipes.Engineering.list[4].difficulty')), (4, 'Big Bronze Bomb', 'optimal', 'Small Bronze Bomb', 'medium'))
w.run('craftWindow = { name = "Mining", linked = true, recipes = { { 2657, "Smelt Copper", 3 } } }')
w.fire('TRADE_SKILL_LIST_UPDATE')
w.advance(2)
check('10 a window linked by somebody else is not recorded', w.char('.recipes.Mining == nil'), True)
w.run('craftWindow = { name = "Alchemy", linked = false, recipes = { { 2330, "Minor Healing Potion", 3 } } }')
w.fire('TRADE_SKILL_LIST_UPDATE')
w.advance(2)
check('10 a profession this character does not have is not recorded', w.char('.recipes.Alchemy == nil'), True)
w.run('craftWindow = { name = "Engineering", linked = false, recipes = {} }')
w.fire('TRADE_SKILL_LIST_UPDATE')
w.advance(2)
check('10 an empty list (a filter) never erases what was read', w.char('.recipes.Engineering.n'), 4)
w.fire('TRADE_SKILL_CLOSE')
w.run('craftWindow = { name = "Engineering", linked = false, recipes = { { 3918, "Rough Blasting Powder", 3 } } }')
stamp = w.char('.recipes.Engineering.at')
w.advance(30)
w.fire('TRADE_SKILL_LIST_UPDATE')
w.advance(2)
check('10 with the window closed the record does not read it', (w.char('.recipes.Engineering.n'), w.char('.recipes.Engineering.at') == stamp), (4, True))

# 11. the auction house: what your own browsing shows, and never a query ----------------------------------------------------------------
P = 'BonhommeHUDState.market.prices'
w.run('''
browse = { { itemKey = { itemID = 2447 }, minPrice = 45, totalQuantity = 1200 }, { itemKey = { itemID = 765 }, minPrice = 80, totalQuantity = 640 } }
commodity[2589] = { { unitPrice = 31, quantity = 200, owners = { "Sellername" } }, { unitPrice = 29, quantity = 40, owners = { "Othername" } }, { unitPrice = 35, quantity = 900 } }
itemRows[4245] = { { buyoutAmount = 9000, quantity = 1, itemLink = "|cffffffff|Hitem:4245|h[Small Silk Pack]|h|r", owners = { "Bagseller" } },
  { buyoutAmount = 8500, quantity = 1, itemLink = "|cffffffff|Hitem:4245|h[Small Silk Pack]|h|r", bidder = "Abidder" }, { buyoutAmount = 0, quantity = 1 } }
owned = { { auctionID = 77, itemKey = { itemID = 4306 }, itemLink = "|cffffffff|Hitem:4306|h[Silk Cloth]|h|r", status = 0, quantity = 20, timeLeftSeconds = 40000, buyoutAmount = 12000, bidAmount = 0, bidder = "Abidder" },
  { auctionID = 78, itemKey = { itemID = 2447 }, itemLink = "|cffffffff|Hitem:2447|h[Peacebloom]|h|r", status = 1, quantity = 20, timeLeftSeconds = 0, buyoutAmount = 900 } }
''')
w.reset()
w.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
w.advance(2)
check('11 with the auction window closed, results are not read', w.calls('ah'), 0)
w.fire('AUCTION_HOUSE_SHOW')
w.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
w.fire('AUCTION_HOUSE_BROWSE_RESULTS_ADDED', None)
w.fire('COMMODITY_SEARCH_RESULTS_UPDATED', 2589)
w.run('fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 4245 })')
w.fire('OWNED_AUCTIONS_UPDATED')
w.advance(3)
check('11 a browse row: lowest price and how many', (w.ev(P + '[2447].name'), w.ev(P + '[2447].obs[1].min'), w.ev(P + '[2447].obs[1].qty'), w.ev(P + '[2447].obs[1].src')), ('Peacebloom', 45, 1200, 'browse'))
check('11 a commodity: the cheapest row whatever the order, and all on sale', (w.ev(P + '[2589].obs[1].min'), w.ev(P + '[2589].obs[1].qty'), w.ev(P + '[2589].obs[1].src')), (29, 1140, 'commodity'))
check('11 an item: the lowest buyout, bid-only auctions left out', (w.ev(P + '[4245].name'), w.ev(P + '[4245].obs[1].min'), w.ev(P + '[4245].obs[1].qty'), w.ev(P + '[4245].obs[1].src')), ('Small Silk Pack', 8500, 2, 'item'))
check('11 your own auctions: what, how many, the buyout, time left, sold or not', (w.char('.auctions.n'), w.char('.auctions.owned[1].name'), w.char('.auctions.owned[1].count'), w.char('.auctions.owned[1].buyout'),
      w.char('.auctions.owned[1].left'), w.char('.auctions.owned[1].sold'), w.char('.auctions.owned[2].sold')), (2, 'Silk Cloth', 20, 12000, 40000, None, True))
check('11 not one query, post, bid, purchase or cancel was sent', w.calls('ah.sent'), 0)
saved = w.dump()
check('11 no seller, buyer or bidder name is in the saved table', [n for n in ('Sellername', 'Othername', 'Bagseller', 'Abidder') if n in saved], [])
w.run('browse[1].minPrice = 41')
w.advance(120)
w.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
w.advance(2)
check('11 a second look within ten minutes replaces the first', (w.ev('#' + P + '[2447].obs'), w.ev(P + '[2447].obs[1].min')), (1, 41))
for i in range(10):
    w.advance(900)
    w.run('browse[1].minPrice = %d' % (50 + i))
    w.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
    w.advance(2)
check('11 later looks add up to a series; the eight newest are kept', (w.ev('#' + P + '[2447].obs'), w.ev(P + '[2447].obs[1].min'), w.ev(P + '[2447].obs[8].min')), (8, 52, 59))
check('11 each look has its time', w.ev(P + '[2447].obs[8].t') - w.ev(P + '[2447].obs[7].t'), 902)
w.run('browse = {} for i = 1, 300 do browse[i] = { itemKey = { itemID = 10000 + i }, minPrice = 100 + i, totalQuantity = i } end')
w.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
w.advance(2)
check('11 prices are kept for 250 items at most, the ones seen longest ago dropped first', (w.ev('(function() local n = 0 for _ in pairs(%s) do n = n + 1 end return n end)()' % P), w.ev(P + '[10300].obs[1].min')), (250, 400))
w.fire('AUCTION_HOUSE_AUCTION_CREATED', 91)
w.fire('AUCTION_CANCELED', 91)
w.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 4, 'A buyer has been found for your auction of Silk Cloth.', 77)
w.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 3, 'You have been outbid on Thing.', 12)
check('11 posted, cancelled and sold are logged; an outbid notice is not yours to keep', (w.ev('#%s.auctionLog' % ME), w.char('.auctionLog[1].kind'), w.char('.auctionLog[2].kind'), w.char('.auctionLog[3].kind'), w.char('.auctionLog[3].auction')),
      (3, 'posted', 'cancelled', 'sold', 77))
w.fire('AUCTION_HOUSE_CLOSED')

# 12. the mailbox: the auction house's own invoices, once each, and nothing else ------------------------------------------------------------
w.run('''
inbox = { { sender = "Auction House", subject = "Auction successful: Silk Cloth", money = 11400, daysLeft = 29.9, invoice = { "seller", "Silk Cloth", "Buyername", 0, 12000, 150, 750, 20 } },
  { sender = "Afriend", subject = "private words", money = 0, daysLeft = 20 },
  { sender = "Auction House", subject = "Auction won: Small Silk Pack", money = 0, daysLeft = 29.5, invoice = { "buyer", "Small Silk Pack", "Bagseller", 8500, 8500, 0, 0, 1 } } }
''')
w.reset()
w.fire('MAIL_SHOW')
w.fire('MAIL_INBOX_UPDATE')
w.advance(3)
check('12 a sale: what, how many, the price, the deposit, the house cut', (w.ev('#%s.sales' % ME), w.char('.sales[1].kind'), w.char('.sales[1].item'), w.char('.sales[1].count'), w.char('.sales[1].price'), w.char('.sales[1].deposit'), w.char('.sales[1].cut')),
      (2, 'sold', 'Silk Cloth', 20, 12000, 150, 750))
check('12 a purchase', (w.char('.sales[2].kind'), w.char('.sales[2].item'), w.char('.sales[2].price')), ('bought', 'Small Silk Pack', 8500))
w.advance(600)
w.fire('MAIL_INBOX_UPDATE')
w.advance(3)
w.run('inbox[1].daysLeft = 29.9 - 603 / 86400; inbox[3].daysLeft = 29.5 - 603 / 86400')
w.fire('MAIL_INBOX_UPDATE')
w.advance(3)
check('12 the same letters seen again later are not counted twice', w.ev('#%s.sales' % ME), 2)
saved = w.dump()
check('12 no sender, no buyer, no seller and no subject of a letter is saved', [n for n in ('Buyername', 'Bagseller', 'Afriend', 'private words', 'Auction successful') if n in saved], [])
check('12 the mailbox is only read: nothing taken, deleted, returned or sent', w.calls('mail.changed'), 0)
w.fire('MAIL_CLOSED')
w.reset()
w.fire('MAIL_INBOX_UPDATE')
w.advance(3)
check('12 with the mailbox closed nothing is read', w.calls('mail'), 0)

# 13. the gold ledger: where gold came from and went ----------------------------------------------------------------------------------------
day = 'BonhommeHUDState.characters["Bonhomme Enthalpic"].gold[date("!%Y-%m-%d")]'
check('13 the quest reward of test 7 is under quest', w.ev(day + '.quest.got'), 1500)
w.advance(5)
w.fire('MERCHANT_SHOW')
w.money(2300)
w.money(-800)
w.fire('MERCHANT_CLOSED')
w.advance(5)
w.fire('TAXIMAP_OPENED')
w.fire('TAXIMAP_CLOSED')
w.money(-450)
w.advance(5)
w.fire('CHAT_MSG_MONEY', 'You loot 12 Silver')
w.money(1200)
w.advance(5)
w.fire('TRAINER_SHOW')
w.money(-9000)
w.fire('TRAINER_CLOSED')
w.advance(5)
w.fire('AUCTION_HOUSE_SHOW')
w.money(-150)
w.fire('AUCTION_HOUSE_CLOSED')
w.advance(5)
w.fire('MAIL_SHOW')
w.money(11400)
w.fire('MAIL_CLOSED')
w.advance(5)
w.money(77)
check('13 sold to and bought from a vendor', (w.ev(day + '.vendor.got'), w.ev(day + '.vendor.spent')), (2300, 800))
check('13 a flight paid as the map closes', w.ev(day + '.flight.spent'), 450)
check('13 looted coin', w.ev(day + '.loot.got'), 1200)
check('13 training', w.ev(day + '.trainer.spent'), 9000)
check('13 an auction deposit', w.ev(day + '.auction.spent'), 150)
check('13 coin taken from the mailbox', w.ev(day + '.mail.got'), 11400)
check('13 anything else', w.ev(day + '.other.got'), 77)
check('13 the record\'s gold follows', w.advance(3) or w.char('.money'), w.ev('money'))
# a quest reward and the gold event that carries it can come in either order, and the second may never come
q0, o0, v0 = w.ev(day + '.quest.got'), w.ev(day + '.other.got'), w.ev(day + '.vendor.got')
w.advance(5)
w.money(700)
w.fire('QUEST_TURNED_IN', 503, 900, 700)
check('13 gold first, hand-in a moment later: the 7 silver is the quest\'s, not "other"', (w.ev(day + '.quest.got') - q0, w.ev(day + '.other.got') - o0), (700, 0))
w.advance(30)
w.fire('QUEST_TURNED_IN', 504, 900, 400)
w.advance(60)
w.fire('MERCHANT_SHOW')
w.money(2000)
w.fire('MERCHANT_CLOSED')
check('13 a hand-in whose gold event never comes does not claim the next sale a minute later', (w.ev(day + '.quest.got') - q0, w.ev(day + '.vendor.got') - v0), (700, 2000))
w.advance(5)
w.fire('QUEST_TURNED_IN', 505, 900, 300)
w.money(300)
check('13 hand-in first, gold right after: still the quest\'s', w.ev(day + '.quest.got') - q0, 1000)
w.advance(30)
q1, o1, l1 = w.ev(day + '.quest.got'), w.ev(day + '.other.got'), w.ev(day + '.loot.got')
w.fire('CHAT_MSG_MONEY', 'You loot 10 Silver')  # coin looted 1.6 s before a hand-in that pays 5 silver
w.money(1000)
w.advance(1.6)
w.fire('QUEST_TURNED_IN', 506, 900, 500)
w.money(500)
check('13 looted coin of another size just before a hand-in is not its reward: it stays loot, and the reward is booked as the quest\'s when it comes',
      (w.ev(day + '.loot.got') - l1, w.ev(day + '.quest.got') - q1, w.ev(day + '.other.got') - o1), (1000, 500, 0))
w.run('local g = %s.gold for i = 1, 60 do g[string.format("2026-10-%%02d", i)] = { other = { got = 1, spent = 0 } } end' % ME)
w.advance(86400)
w.money(5)
check('13 the ledger keeps 45 days', w.ev('(function() local n = 0 for _ in pairs(%s.gold) do n = n + 1 end return n end)()' % ME), 45)

# 14. /played without its two chat lines ------------------------------------------------------------------------------------------------------
p = StateWorld(wait=9)
check('14 asked once at login', p.ev('playedAsked'), 1)
check('14 while the answer is awaited the chat frame does not listen', p.ev('ChatFrame1.ev.TIME_PLAYED_MSG == true'), False)
p.fire('TIME_PLAYED_MSG', 246600, 5400)
check('14 the answer came and the chat printed nothing', p.ev('chatLines'), 0)
p.advance(0.1)
check('14 right after, the chat frame listens again', p.ev('ChatFrame1.ev.TIME_PLAYED_MSG'), True)
check('14 68.5 hours played, 1.5 at this level, and the session knows where it started', (p.char('.played.total'), p.char('.played.level'), p.char('.sessions[1].playedIn')), (246600, 5400, 246600))
p.fire('TIME_PLAYED_MSG', 246700, 5500)
check('14 /played typed by hand prints as always', p.ev('chatLines'), 2)
p.advance(100)
p.fire('PLAYER_XP_UPDATE')
p.advance(6)
check('14 played time is carried forward between answers', abs(p.char('.played.total') - (246700 + 106)) <= 1, True)
q = StateWorld(wait=9)
q.advance(16)
check('14 no answer in 15 s: the chat frame gets its event back anyway', q.ev('ChatFrame1.ev.TIME_PLAYED_MSG'), True)
r = StateWorld(setup='ChatFrame1 = { }', wait=12)
check('14 a chat frame that cannot be asked whether it listens: nothing is requested, so nothing prints', r.ev('playedAsked'), 0)

# 15. a level-up -------------------------------------------------------------------------------------------------------------------------------
p.run('level, xp, xpMax = 25, 100, 11000')
p.reset()
p.fire('PLAYER_LEVEL_UP', 25)
p.advance(8)
check('15 one line per level-up with the played time at that moment', (p.ev('#%s.levels' % ME), p.char('.levels[1].level'), abs(p.char('.levels[1].played') - (246700 + 106)) <= 1), (1, 25, True))
check('15 and a full read three seconds later', (p.char('.level'), p.char('.reason'), p.calls('skill') > 0), (25, 'levelup', True))
check('15 time at this level starts again', p.char('.played.level') < 20, True)

# 16. logout: what still waited is read at once, and the session is closed ------------------------------------------------------------------------
p.run('bagItem[1] = { 4496, "Small Brown Pouch", 1 } fill(1, 6, 900, 2)')
p.fire('BAG_UPDATE_DELAYED')
p.fire('PLAYER_LOGOUT')
check('16 the bag change of the last second is in the record', (p.char('.bags.slots.total'), p.char('.reason')), (6, 'logout'))
check('16 the session has its end', (p.char('.sessions[1].levelOut'), p.char('.sessions[1].logout') is not None, p.char('.sessions[1].playedOut') > 246700), (25.0, True, True))

# 17. the next session and the two other characters, one saved table --------------------------------------------------------------------------------
saved = p.dump()
s2 = StateWorld(saved=saved, setup='surname = "Entropic"; units.player.class = "PRIEST"; level, xp, money = 15, 0, 120000')
check('17 a second character is filed beside the first', sorted(s2.ev('(function() local t = {} for k in pairs(BonhommeHUDState.characters) do t[#t + 1] = k end return table.concat(t, ",") end)()').split(',')),
      ['Bonhomme Enthalpic', 'Bonhomme Entropic'])
check('17 each with its own level and gold', (s2.char('.level', 'Bonhomme Entropic'), s2.char('.money', 'Bonhomme Entropic'), s2.char('.level'), s2.char('.classFile', 'Bonhomme Entropic')), (15, 120000, 25, 'PRIEST'))
check('17 the first character\'s record is untouched by the second\'s session', (s2.ev('#%s.levels' % ME), s2.char('.reason')), (1, 'logout'))
check('17 the guide step is only taken for the class it is written for', s2.char('.guide == nil', 'Bonhomme Entropic'), True)
s3 = StateWorld(saved=s2.dump())
check('17 back on the first: its history continues', (s3.ev('#%s.sessions' % ME), s3.ev('#%s.levels' % ME)), (2, 1))
n = StateWorld(setup='surname = nil')
check('17 no surname: filed under the first name and the end of the GUID, never under the first name alone', n.ev('(function() for k in pairs(BonhommeHUDState.characters) do return k end end)()'), 'Bonhomme #00ABCD')

# 18. what BonhommeSync kept comes along, once ----------------------------------------------------------------------------------------------------
OLD = '''BonhommeSyncDB = { schema = 1, characters = { ["Bonhomme Enthalpic"] = { levels = { { level = 23, at = "2026-12-10T02:00:00Z", epoch = 1796868000, played = 230000 } },
  sessions = { { login = "2026-12-10T01:00:00Z", levelIn = 22.5 } }, bank = { items = { { id = 2589, name = "Linen Cloth", count = 40 } }, slots = { total = 24, free = 20 }, at = "2026-12-01T00:00:00Z" } } } }'''
i = StateWorld(setup=OLD)
check('18 its level history, sessions and last bank scan are taken over', (i.char('.levels[1].level'), i.char('.levels[1].played'), i.ev('#%s.sessions' % ME), i.char('.bank.items[1].count'), i.char('.imported.from')),
      (23, 230000, 2, 40, 'BonhommeSync'))
check('18 BonhommeSync\'s table is only read', i.ev('#BonhommeSyncDB.characters["Bonhomme Enthalpic"].levels'), 1)
i2 = StateWorld(saved=i.dump(), setup=OLD.replace('level = 23', 'level = 99'))
check('18 only once', (i2.ev('#%s.levels' % ME), i2.char('.levels[1].level')), (1, 23))

# 19. secret values: stored never, compared never ----------------------------------------------------------------------------------------------------
s = StateWorld(setup=BAGS)
s.run('function UnitLevel() return SECRET end function GetMoney() return SECRET end function UnitXP() return SECRET end bags[0][1] = { SECRET, SECRET, SECRET, SECRET }')
s.fire('PLAYER_XP_UPDATE')
s.fire('BAG_UPDATE_DELAYED')
s.fire('PLAYER_MONEY')
s.advance(8)
check('19 a level and gold the client holds back: the values read before stay', (s.char('.level'), s.char('.money'), s.char('.levelFrac')), (24, 153075, 24.25))
check('19 a bag slot it holds back is left out, the rest is read', (s.ev('#%s.bags.items' % ME), s.ev('BonhommeHUDState.lastError == nil')), (22, True))
check('19 no secret reached the saved table', '<secret>' in s.dump(), False)
x = StateWorld(setup='function UnitName() return SECRET, SECRET end')
check('19 a name it holds back: nothing is filed and nothing breaks', (x.ev('next(BonhommeHUDState.characters) == nil'), x.ev('BonhommeHUDState.lastError == nil')), (True, True))

# 20. the commands and the switch ------------------------------------------------------------------------------------------------------------------------
c = StateWorld(setup=BAGS)
c.clear()
c.slash('state')
check('20 /bhud state says what the record holds', (c.said('state record: on. Enthalpic, level 24.25, 7 skills, 3 quests in the log, 10 handed in, 4 reputations'), c.said('bags: 20 of 44 slots free in 5 bags'),
      c.said('bank: not read yet (open the bank once on this character)'), c.said('auctions: yours not read yet (open the Auctions tab once)'), c.said('guide: step 31 of 96'), c.said('log out or type /reload')), (True,) * 6)
c.clear()
c.slash('state cost')
check('20 /bhud state cost lists the read times of this session', (c.said('ms of reads in all, none in combat, none on a frame timer'), c.said('bags: 1 reads')), (True, True))
c.clear()
c.slash('status')
check('20 /bhud status carries one line of it', c.said('state record: on. Enthalpic, level 24.25'), True)
c.clear()
c.slash('help')
check('20 /bhud help lists it', c.said('/bhud state  what the silent record of this character holds'), True)
c.clear()
c.slash('state bogus')
check('20 a wrong word gets the usage line', c.said('usage: /bhud state  |  /bhud state now  |  /bhud state cost  |  /bhud state on|off'), True)
c.slash('state off')
c.reset()
for e in ('BAG_UPDATE_DELAYED', 'QUEST_LOG_UPDATE', 'PLAYER_MONEY', 'PLAYER_XP_UPDATE', 'UPDATE_FACTION', 'PLAYER_LOGOUT'):
    c.fire(e)
c.advance(60)
check('20 off: no event is listened to and nothing is read', (c.calls(), c.ev('BonhommeHUDState.enabled'), c.said('state record off')), (0, False, True))
off = StateWorld(saved=c.dump(), setup=BAGS)
off.advance(60)
check('20 off stays off at the next login: no read, no /played request', (off.calls('container'), off.ev('playedAsked')), (0, 0))
off.slash('state on')
off.advance(5)
check('20 on: read again', (off.calls('container.item'), off.ev('BonhommeHUDState.enabled')), (44, True))
c.slash('state now')
check('20 /bhud state now while off says so', c.said('state record: off (/bhud state on)'), True)
off.reset()
off.slash('state now')
off.advance(5)
check('20 /bhud state now reads every part', (off.calls('container.item'), off.calls('skill') > 0, off.char('.reason')), (44, True, 'manual'))

# 21. a fault stays inside ---------------------------------------------------------------------------------------------------------------------------------
f = StateWorld(setup=BAGS)
f.run('failBags = true')
f.fire('BAG_UPDATE_DELAYED')
f.advance(6)
check('21 a part the game refuses is named and the earlier scan kept', (f.ev('#%s.bags.items' % ME), 'kept the earlier scan' in (f.char('.errors.bags') or '')), (23, True))
f.run('failBags = false')
f.fire('BAG_UPDATE_DELAYED')
f.advance(6)
check('21 the next good read clears the note', (f.ev('#%s.bags.items' % ME), f.char('.errors == nil')), (23, True))
f.run('local d = date; function date(...) if breakDate then breakDate = false error("clock broke") end return d(...) end; breakDate = true')
f.fire('PLAYER_LEVEL_UP', 25)
check('21 an error inside a handler is noted in the saved table and goes no further', (f.ev('BonhommeHUDState.lastError.event'), 'clock broke' in f.ev('BonhommeHUDState.lastError.text')), ('PLAYER_LEVEL_UP', True))
f.run('breakDate = "always"; local d = date; function date(...) if breakDate == "always" then error("clock broke for good") end return d(...) end')
f.fire('PLAYER_MONEY')
f.fire('PLAYER_LEVEL_UP', 26)
f.run('breakDate = false')
check('21 even with the note itself failing, no error leaves the handler', True, True)
f.clear()
f.slash('plan help')
f.slash('swing')
check('21 and the rest of BonhommeHUD goes on', (f.said('plan'), len(f.ev('table.concat(printed, "\\n")')) > 40), (True, True))
h = StateWorld(load=[n for n in TOC if n != 'State.lua'])
h.clear()
h.slash('state')
check('21 without State.lua, /bhud state says it did not load', h.said('the state record did not load'), True)

# 22. size and cost on a full character -----------------------------------------------------------------------------------------------------------------------
FULLCHAR = r'''
for b = 1, 4 do bagItem[b] = { 14046, "Runecloth Bag", 2 } fill(b, 14, 1000 * b, 14) end
bagItem[5] = { 22250, "Herb Pouch", 2 } fill(5, 12, 9000, 12)
fill(0, 16, 100, 16)
for tab = 6, 8 do bags[tab] = { size = 28, name = "Bank tab" } for s = 1, 28 do bags[tab][s] = { 20000 + tab * 100 + s, 5, 1, "Banked item " .. tab .. "-" .. s } end end
questLog = {} for z = 1, 5 do questLog[#questLog + 1] = { title = "Zone " .. z, isHeader = true } for i = 1, 5 do local id = z * 100 + i
  questLog[#questLog + 1] = { title = "Quest " .. id, questID = id, level = 40 + z, isHeader = false, isHidden = false }
  questObjectives[id] = { { text = "Thing slain: 3/10", finished = false, numFulfilled = 3, numRequired = 10 }, { text = "Other thing: 1/1", finished = true, numFulfilled = 1, numRequired = 1 } } end end
questsDone = {} for i = 1, 1500 do questsDone[i] = i * 3 + (i %% 7) end
factions = {} for g = 1, 6 do factions[#factions + 1] = { name = "Group " .. g, isHeader = true } for i = 1, 10 do
  factions[#factions + 1] = { name = "Faction " .. g .. "-" .. i, factionID = g * 100 + i, reaction = 5, currentStanding = 3500, currentReactionThreshold = 3000, nextReactionThreshold = 9000, isHeader = false, under = "Group " .. g } end end
spells = {} for i = 1, 150 do spells[i] = { "Spell " .. i, "Rank " .. (i %% 9 + 1), 20000 + i } end
for i = 1, 19 do gear[i] = { 30000 + i, "Gear " .. i, 3 } end
'''.replace('%%', '%')
big = StateWorld(setup=FULLCHAR)
big.fire('BANKFRAME_OPENED')
big.advance(2)
big.fire('BANKFRAME_CLOSED')
# the memory the record takes: what a second copy of the whole saved table adds
kb = big.ev('''(function()
  local function copy(v) if type(v) ~= "table" then return v end local t = {} for k, x in pairs(v) do t[k] = copy(x) end return t end
  collectgarbage("collect") local before = collectgarbage("count")
  KEEP = copy(BonhommeHUDState)
  collectgarbage("collect") return collectgarbage("count") - before end)()''')
size = len(big.dump().encode('utf-8'))
check('22 a level 60 with full bags, 84 bank slots, 25 quests, 1,500 finished, 60 reputations, 150 spells: the record is read whole',
      (big.char('.bags.slots.total'), big.ev('#%s.bags.items' % ME), big.char('.bank.slots.total'), big.ev('#%s.quests' % ME), big.char('.questsDone.n'), big.ev('#%s.reputation' % ME), big.ev('#%s.spells' % ME)),
      (84, 84, 84, 25, 1500, 60, 150))
check('22 that record takes under 200 KB of Lua memory (measured: %.0f KB)' % kb, kb < 200, True)
check('22 and under 80 KB of the saved file (measured: %.1f KB)' % (size / 1024), size < 80 * 1024, True)
big.reset()
big.fire('BAG_UPDATE_DELAYED')
big.advance(6)
check('22 one read of full bags is 84 item reads and 6 of each bag call', (big.calls('container.item'), big.calls('container.slots'), big.calls('container.free')), (84, 6, 6))
parts = {k: (big.ev('BonhommeHUDState.cost.parts.%s.n' % k), big.ev('BonhommeHUDState.cost.parts.%s.max' % k)) for k in
         'basic location stats skills equipment bags bank quests reputation guide talents spells questsDone pvp'.split()}
longest = max(v[1] for v in parts.values())
check('22 here, in this Lua and not in the game, the longest single read took under 20 ms (measured: %.2f ms, %s)' % (longest, max(parts, key=lambda k: parts[k][1])), longest < 20, True)
print('     read times in this mock, longest per part, ms: ' + ', '.join('%s %.2f' % (k, v[1]) for k, v in sorted(parts.items(), key=lambda kv: -kv[1][1])))

finish()
