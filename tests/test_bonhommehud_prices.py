"""BonhommeHUD 1.37.0: what an item usually asks at the auction house beside what it asks now (Prices.lua, /bhud prices).

What is cheaper than usual, as herbs are after a drop, and at what price an item is worth buying. A part of this add-on, not one more to install.
  1. it only listens: not one search, post, bid or purchase is sent; nothing is read while the window is closed
  2. one entry per item and day, whatever you look at and however often; a row the list repeats is not a new look
  3. the tooltip: now, usually, dearer on how many of how many days, the time before, what yours are worth; with no other day, one, many
  4. no line is drawn anywhere: 400 made-up histories against figures worked out here, and the list holds every item in one order
  5. gear by level and suffix; the same item in a bag, a link and the auction house's own row
  6. another realm, the other side and a neutral house each have their own prices
  7. the looks the record kept before this file existed are taken over once, and only when all characters stand on one side
  8. off and on, a value the game hides, a client without the pieces, a damaged saved file, a fault
  9. the list beside the window: opens, follows its height, scrolls, closes, stays closed
 10. /bhud prices and its words; one line at the first login; no word that judges a price
The stand-in follows the client's own files (1.60.1.71619: AuctionHouseDocumentation.lua, TooltipDataHandler.lua, Blizzard_AuctionHouseUtil.lua).
Nothing here has been seen in the running game. Exit 1 when a check fails."""
import os
import random
import re
import statistics
import sys
import time

os.environ['TZ'] = 'America/Toronto'
time.tzset()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bhud_mock import check, finish  # noqa: E402
from state_mock import StateWorld  # noqa: E402

HERB, HERB2, VIAL, SWORD = 785, 2447, 3371, 15210
GAME = r'''
at = 1797181200                                  -- 13 Dec 2026, noon in Toronto
function time(t) if t then return os.time(t) end return at end
function date(f, t) return os.date(f, t or at) end
function noon(day) at = 1797181200 + day * 86400 end
side, npc, zone, realm = "Horde", "Horde", "friendly", 41
function UnitFactionGroup(u) if u == "npc" then return npc end return side end
function GetRealmID() return realm end
C_PvP = C_PvP or {} C_PvP.GetZonePVPInfo = function() return zone end
NAMES = { [785] = "Mageroyal", [2447] = "Peacebloom", [3371] = "Empty Vial", [15210] = "Raider Shortsword", [15211] = "Raider's Shield" }
WORN = { [15210] = "INVTYPE_WEAPON", [15211] = "INVTYPE_SHIELD" }
bags, levels = {}, {}
C_Item.GetItemNameByID = function(id) return NAMES[id] end
C_Item.GetItemInfoInstant = function(id) return id, "", "", WORN[id] or "INVTYPE_NON_EQUIP_IGNORE" end
C_Item.GetItemCount = function(id) return bags[id] or 0 end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetDetailedItemLevelInfo = function(link) return levels[tonumber(link:match("item:(%d+)"))] end
full = true
C_AuctionHouse.HasFullItemSearchResults = function() return full end
Enum = { TooltipDataType = { Item = 0 } }
posts = {}
if not noTooltips then TooltipDataProcessor = { AddTooltipPostCall = function(kind, f) posts[#posts + 1] = { kind, f } end } end
-- a tooltip that keeps its lines; show(tip, data, getter, ...) is what the client does for an item
local function Tip(name)
  local t = CreateFrame("GameTooltip", name)
  t.lines = {}
  function t:AddLine(a) self.lines[#self.lines + 1] = a end
  function t:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " | " .. b end
  function t:GetPrimaryTooltipInfo() return self.info end
  function t:SetItemByID(id) show(self, { type = 0, id = id }, "GetItemByID", id) end
  function t:SetItemKey(id, level, suffix) show(self, { type = 0, id = id }, "GetItemKey", id, level, suffix) end
  return t
end
function show(tip, data, getter, ...)
  tip.lines, tip.info = {}, { getterName = getter, getterArgs = { n = select("#", ...), ... }, tooltipData = data }
  for _, p in ipairs(posts) do if p[1] == 0 then p[2](tip, data) end end
  return table.concat(tip.lines, "\n")
end
Tip("GameTooltip") Tip("ItemRefTooltip") Tip("ShoppingTooltip1")
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame")
AuctionHouseFrame.h, AuctionHouseFrame.shown = 538, false
-- texts keep what is written on them
do local make = NewObject NewObject = function(kind, ...) local o = make(kind, ...) if kind == "FontString" then o.SetText = function(s, t) s.text = t end end return o end end
function row(id, price, n, level, suffix) return { itemKey = { itemID = id, itemLevel = level or 0, itemSuffix = suffix or 0, battlePetSpeciesID = 0 }, minPrice = price, totalQuantity = n or 100, containsOwnerItem = false } end
function open() AuctionHouseFrame.shown = true fire("AUCTION_HOUSE_SHOW") end
function close() AuctionHouseFrame.shown = false fire("AUCTION_HOUSE_CLOSED") end
-- one visit: the window opens, the list comes, the window closes
function visit(day, ...) noon(day) open() browse = { ... } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close() end
function days(key, where) return BonhommeHUDPrices.markets[where or "41 Horde"].items[tostring(key)] end
function hover(id) return show(GameTooltip, { type = 0, id = id }, "GetBagItem", 0, 1) end
'''


def world(extra='', saved='', **k):
    return StateWorld(setup=GAME + extra, saved=saved, **k)


def said(w, text):
    return any(text in str(x) for x in w.ev('printed').values())


def shown(w):
    """The list as it stands: its rows' four texts."""
    rows = [f for f in w.ev('frames').values() if f['item'] is not None and f['shown']]
    return [tuple(r[k]['text'] for k in range(1, 5)) for r in rows]


# 1. it only listens ---------------------------------------------------------------------------------------------------------------------------
w = world()
w.reset()
w.run('noon(0) browse = { row(785, 224) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('1 with the window closed nothing is read or kept', (w.calls('ah'), w.ev('next(BonhommeHUDPrices.markets)')), (0, None))
w.run('visit(0, row(785, 224, 412), row(2447, 45, 1200))')
w.run('commodity[3371] = { { unitPrice = 31, quantity = 200 }, { unitPrice = 29, quantity = 40 } } open() fire("COMMODITY_SEARCH_RESULTS_UPDATED", 3371) advance(1) close()')
w.run('noon(1) open() fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { row(785, 230, 300) }) advance(1) close()')
check('1 a list, a page more of it, and an item\'s own list are kept', (w.ev('days(785)'), w.ev('days(2447)'), w.ev('days(3371)')),
      ('1797181200:224:412;1797267600:230:300', '1797181200:45:1200', '1797181200:29:240'))
check('1 not one search, post, bid, purchase or cancel was sent', w.calls('ah.sent'), 0)
check('1 the names are kept beside the prices, so the file can be read outside the game', (w.ev('BonhommeHUDPrices.names[785]'), w.ev('BonhommeHUDPrices.names[3371]')), ('Mageroyal', 'Empty Vial'))
check('1 no fault', w.ev('NS.Prices.lastError'), None)

# 2. one entry a day ---------------------------------------------------------------------------------------------------------------------------
w = world()
w.run('visit(0, row(785, 224, 400)) at = at + 3600 open() browse = { row(785, 180, 350) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
check('2 a second visit the same day: the newest price, with the day\'s lowest and highest', w.ev('days(785)'), '1797184800:180:350:180:224')
w.run('at = at + 3600 open() browse = { row(785, 240, 90) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('2 a third', w.ev('days(785)'), '1797188400:240:90:180:240')
w.run('at = at + 60 fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('2 a row the list repeats unchanged is not a new look', w.ev('days(785)'), '1797188400:240:90:180:240')
w.run('at = at + 60 browse[1].minPrice = 239 fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
check('2 a changed one is', w.ev('days(785)'), '1797188520:239:90:180:240')
w.run('at = os.time({ year = 2026, month = 12, day = 13, hour = 23, min = 59 }) open() browse = { row(785, 200, 80) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
w.run('at = at + 120 open() fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
check('2 the day changes at your midnight', w.ev('days(785)'), '1797224340:200:80:180:240;1797224460:200:80')
w.run('noon(2) open() browse = { row(785, 0, 5), row(2447, 45, 0) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
check('2 none for sale, or no price: nothing is kept', (w.ev('days(785)').count(';'), w.ev('days(2447)')), (1, None))
w.run('reads = 0 local f = C_AuctionHouse.GetBrowseResults C_AuctionHouse.GetBrowseResults = function() reads = reads + 1 return f() end open() for _ = 1, 40 do fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end advance(3) close()')
check('2 forty calls in a burst: the list is read once by this part, once by the record', w.ev('reads'), 2)
w.run('''noon(3) open() browse = {} for i = 1, 5000 do browse[i] = row(20000 + i, i, 1) end
  local t = os.clock() fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browse) took = os.clock() - t advance(1) close()''')
check('2 a list of 5000 items: every one is kept', w.ev('(function() local n = 0 for k in pairs(BonhommeHUDPrices.markets["41 Horde"].items) do if tonumber(k) > 20000 then n = n + 1 end end return n end)()'), 5000)

# 3. the tooltip -------------------------------------------------------------------------------------------------------------------------------
w = world()
check('3 an item never seen: not one line', w.ev('hover(785)'), '')
w.run('bags[785] = 34 visit(0, row(785, 224, 412)) at = at + 7200')
check('3 the first day', w.ev('hover(785)').split('\n'), [' ', 'Auction house, 2 hours ago | 2s 24c (412 for sale)', 'Other days | none seen yet', 'Your 34 | 76s 16c'])
w.run('visit(1, row(785, 60, 500)) at = at + 60')
check('3 one other day: no "usually" yet', w.ev('hover(785)').split('\n'),
      [' ', 'Auction house, 1 minute ago | 60c (500 for sale)', 'The one other day, Dec 13 | 2s 24c', 'Your 34 | 20s 40c at that price, 76s 16c that day'])
w.run('for i, p in ipairs({ 210, 224, 290, 224, 48, 215 }) do visit(1 + i, row(785, p)) end visit(8, row(785, 57, 412)) at = at + 3 * 86400 bags[785] = 0')
want = [' ', 'Auction house, 3 days ago | 57c (412 for sale)', 'Usually, over 8 other days | 2s 20c (48c to 2s 90c)', 'Dearer on | 7 of those 8 days', 'Last time, Dec 20 | 2s 15c']
check('3 many days: the middle of the others, their ends, on how many it was dearer, the look before', w.ev('hover(785)').split('\n'), want)
w.run('noon(20) open() browse = { row(785, 224, 9) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) bags[785] = 10')
check('3 at the auction house it says now, and days at the same price are told apart', w.ev('hover(785)').split('\n'),
      [' ', 'Auction house now | 2s 24c (9 for sale)', 'Usually, over 9 other days | 2s 15c (48c to 2s 90c)', 'Dearer on | 1 of those 9 days, the same on 3', 'Last time, Dec 21 | 57c', 'Your 10 | 22s 40c at that price, 21s 50c usually'])
w.run('close()')
check('3 a link in the chat has the same lines', w.ev('show(ItemRefTooltip, { type = 0, id = 785, hyperlink = "|cffffffff|Hitem:785::::::::18:::::|h[Mageroyal]|h|r" }, "GetHyperlink")').count('\n'), 5)
check('3 the tooltip of what you wear, beside it, does not', w.ev('show(ShoppingTooltip1, { type = 0, id = 785 }, "GetInventoryItem")'), '')

# 4. no line is drawn anywhere -----------------------------------------------------------------------------------------------------------------
rnd = random.Random(24)
w = world()
items = {}
script = []
for i in range(400):
    n = rnd.choice([1, 1, 2, 2, 3, 4, 5, 8, 13, 21, 34])
    base = rnd.choice([3, 57, 224, 4080, 91000])
    items[5000 + i] = [max(1, int(base * rnd.lognormvariate(0, rnd.choice([0, 0.05, 0.4, 1])))) for _ in range(n)]
last = 40
for d in range(last + 1):
    rows = ['row(%d, %d, 7)' % (k, p[d - (last + 1 - len(p))]) for k, p in items.items() if d >= last + 1 - len(p)]
    script.append('do local b = { %s } noon(%d) open() fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", b) advance(1) close() end' % (', '.join(rows), d))
for s in script:
    w.run(s)
wrong = []
for k, p in items.items():
    r, now, other = w.ev('NS.Prices.Read("%d")' % k), p[-1], p[:-1]
    want = (now, len(other), statistics.median(other) if other else None, min(other) if other else None, max(other) if other else None, sum(x > now for x in other), sum(x < now for x in other), now / statistics.median(p))
    got = (r.latest.price, r.n, r.middle, r.lo, r.hi, r.dearer, r.cheaper, r.level)
    if any((a is None) != (b is None) or a is not None and abs(a - b) > 1e-9 for a, b in zip(got, want)):
        wrong.append((k, got, want))
check('4 400 made-up histories of 1 to 34 days: every figure is the one worked out here', wrong[:2], [])
rows = {r.id: (r.price, r.middle, r.n, r.dearer, r.level) for r in w.ev('NS.Prices.List()').values()}
check('4 the list\'s figures are the tooltip\'s', [k for k in items for r in [w.ev('NS.Prices.Read("%d")' % k)] if rows[k] != (r.latest.price, r.middle, r.n, r.dearer, r.level)], [])
order = [r.id for r in w.ev('NS.Prices.List()').values()]
check('4 the list holds every item seen on the visit, none left out', sorted(order), sorted(items))
level = {k: p[-1] / statistics.median(p) for k, p in items.items()}
check('4 and stands in one order, the price against the middle of the item\'s own days', all(level[a] <= level[b] + 1e-12 for a, b in zip(order, order[1:])), True)
check('4 a first day is neither low nor high', {level[k] for k, p in items.items() if len(p) == 1}, {1.0})
few, many = 57 / statistics.median([224, 57]), 57 / statistics.median([224] * 9 + [57])
check('4 the same drop stands lower with nine days behind it than with one', few > many, True)
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'addons', 'BonhommeHUD', 'Prices.lua'), encoding='utf-8').read()
code = '\n'.join(re.sub(r'--.*', '', line) for line in src.split('\n'))
check('4 no code compares a day count, a share or a price with a number of ours', re.findall(r'\b(?:level|middle|dearer|cheaper|price|share)\s*[<>]=?\s*[0-9.]*[1-9]', code), [])

# 5. gear --------------------------------------------------------------------------------------------------------------------------------------
w = world()
w.run('visit(0, row(15210, 9000, 1, 20, 1180), row(15210, 4000, 2, 20, 1181), row(15211, 7000, 1, 25), row(785, 224, 9, 15))')
check('5 one item, two suffixes: two histories; an herb with a level is still the herb', (w.ev('days("15210:20:1180")'), w.ev('days("15210:20:1181")'), w.ev('days("15211:25:0")'), w.ev('days(785)')),
      ('1797181200:9000:1', '1797181200:4000:2', '1797181200:7000:1', '1797181200:224:9'))
check('5 the auction house\'s own row', w.ev('show(GameTooltip, { type = 0, id = 15210 }, "GetItemKey", 15210, 20, 1181, 15)').split('\n')[1], 'Auction house, just now | 40s (2 for sale)')
w.run('levels[15210], levels[15211] = 20, 25')
link = 'show(GameTooltip, { type = 0, id = 15210, hyperlink = "|cff1eff00|Hitem:15210:0:0:0:0:0:%d:0:18|h[Raider Shortsword]|h|r" }, "GetBagItem")'
check('5 the same in your bags, by its link', w.ev(link % 1180).split('\n')[1], 'Auction house, just now | 90s (1 for sale)')
check('5 a suffix never seen for sale has no price, not another suffix\'s', w.ev(link % 1200), '')
w.run('itemRows[15211] = { { buyoutAmount = 9000, quantity = 1 }, { buyoutAmount = 6500, quantity = 1 }, { buyoutAmount = 0, quantity = 1 } } full = false open() at = at + 60 fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 15211, itemLevel = 25, itemSuffix = 0 }) advance(1)')
check('5 its own list, not all of it here yet: the cheapest may be on the next page, so it waits', w.ev('days("15211:25:0")'), '1797181200:7000:1')
w.run('full = true fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 15211, itemLevel = 25, itemSuffix = 0 }) advance(1) close()')
check('5 all of it: the lowest buyout, a bid without one left out', w.ev('days("15211:25:0")'), '1797181260:6500:2:6500:7000')

# 6. whose auction house -----------------------------------------------------------------------------------------------------------------------
w = world()
w.run('visit(0, row(785, 224)) npc, zone = "Alliance", "hostile" visit(0, row(785, 500)) npc, zone = nil, "contested" visit(0, row(785, 900)) npc, zone = nil, "friendly" visit(1, row(785, 200)) realm = 42 npc = "Horde" visit(1, row(785, 77)) realm = 41')
check('6 five visits, four houses', (w.ev('days(785)'), w.ev('days(785, "41 Alliance")'), w.ev('days(785, "41 Neutral")'), w.ev('days(785, "42 Horde")')),
      ('1797181200:224:100;1797267600:200:100', '1797181200:500:100', '1797181200:900:100', '1797267600:77:100'))
check('6 away from any, the tooltip speaks of yours', w.ev('hover(785)').split('\n')[1], 'Auction house, just now | 2s (100 for sale)')
w.run('npc, zone = nil, "contested" noon(2) open() browse = { row(785, 880) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('6 at a neutral one, of that one', w.ev('hover(785)').split('\n')[1:3], ['Auction house now | 8s 80c (100 for sale)', 'The one other day, Dec 13 | 9s'])
check('6 no realm name is written', 'Realm' in w.ev('dump("BonhommeHUDPrices")'), False)

# 7. the looks kept before ---------------------------------------------------------------------------------------------------------------------
KEPT = '''BonhommeHUDState = { characters = { A = { faction = "Horde" }, B = { faction = "%s" } }, market = { prices = {
  [785] = { id = 785, name = "Mageroyal", seen = 1796750000, obs = { { t = 1796749200, min = 224, qty = 90, src = "browse" }, { t = 1796752800, min = 230, qty = 80, src = "commodity" }, { t = 1796922000, min = 219, src = "browse" } } },
  [3371] = { id = 3371, obs = { { t = 1796749200, min = 61.4, qty = 9 }, { t = "x", min = 3 }, { min = 4 }, 7 } }, [9] = 7, x = { obs = {} } } } }'''
w = world(saved=KEPT % 'Horde')
check('7 taken over: a day once, its lowest and highest, the name', (w.ev('days(785)'), w.ev('days(3371)'), w.ev('BonhommeHUDPrices.names[785]')), ('1796752800:230:80:224:230;1796922000:219:', '1796749200:61:9', 'Mageroyal'))
w.run('visit(0, row(785, 57, 10))')
check('7 and what you browse goes on from there', w.ev('hover(785)').split('\n')[2], 'Usually, over 2 other days | 2s 25c (2s 19c to 2s 30c)')
before = w.ev('dump("BonhommeHUDPrices")')
w2 = world(saved=(KEPT % 'Horde') + '\n' + before)
check('7 once only', w2.ev('dump("BonhommeHUDPrices")'), before)
check('7 characters on two sides: nobody can say whose those prices were, so they stay out', world(saved=KEPT % 'Alliance').ev('next(BonhommeHUDPrices.markets)'), None)
check('7 the record itself is not touched', w.ev('#BonhommeHUDState.market.prices[785].obs') >= 3, True)

# 8. off and on, and what can go wrong ---------------------------------------------------------------------------------------------------------
w = world()
w.run('visit(0, row(785, 224))')
w.slash('prices off')
w.run('visit(1, row(785, 100))')
check('8 off: nothing recorded, nothing shown, what was kept stays', (w.ev('days(785)'), w.ev('hover(785)'), said(w, 'auction prices: off')), ('1797181200:224:100', '', True))
w.slash('prices on')
w.run('visit(2, row(785, 100))')
check('8 on: both again', (w.ev('days(785)'), w.ev('hover(785)').count('\n')), ('1797181200:224:100;1797354000:100:100', 2))
w.run('noon(3) open() browse = { row(785, SECRET), row(SECRET, 5), SECRET, { }, row(2447, 45, SECRET) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2) close()')
check('8 a value the game hides is left out, the rest is read', (w.ev('days(785)').count(';'), w.ev('days(2447)'), w.ev('NS.Prices.lastError')), (1, '1797440400:45:', None))
check('8 a tooltip whose item is hidden', (w.ev('show(GameTooltip, { type = 0, id = SECRET }, "GetBagItem")'), w.ev('NS.Prices.lastError')), ('', None))
w.run('local was = C_Item.GetItemCount C_Item.GetItemCount = function() error("no") end line = hover(785) C_Item.GetItemCount = was')
check('8 the bags cannot be counted: the prices still show', w.ev('line').count('\n'), 2)
w.run('GameTooltip.AddDoubleLine = function() error("broke") end hover(785)')
check('8 a fault stops nothing and is told', (w.ev('NS.Prices.lastError.where'), 'broke' in w.ev('NS.Prices.Line()')), ("an item's tooltip", True))
w = StateWorld(setup='noTooltips = true ' + GAME)
w.run('visit(0, row(785, 224))')
w.slash('prices mageroyal')
check('8 a client without the tooltip call: kept, and told in the chat', (w.ev('days(785)'), said(w, 'no tooltip call'), said(w, '2s 24c')), ('1797181200:224:100', False, True))
check('8 ...and the status says so', 'no tooltip call' in w.ev('NS.Prices.Line()'), True)
for name, bad in (('not a table', 'BonhommeHUDPrices = 7'), ('parts of it wrong', 'BonhommeHUDPrices = { names = 3, markets = { ["41 Horde"] = { items = { ["785"] = 5, ["2447"] = "x;;1:2;1797000000:44:3;abc", ["3371"] = "" }, days = "x" }, y = 2 } }')):
    w = world(saved=bad)
    w.run('visit(0, row(785, 224), row(2447, 45), row(3371, 61))')
    check('8 a damaged saved file (%s): nothing breaks, and what is whole in it is used' % name, (w.ev('NS.Prices.lastError'), w.ev('hover(2447)').split('\n')[1]), (None, 'Auction house, just now | 45c (100 for sale)'))
check('8 ...the one good day of it', w.ev('hover(2447)').split('\n')[2], 'The one other day, Dec 11 | 44c')

# 9. the list beside the window ----------------------------------------------------------------------------------------------------------------
w = world()
w.run('for d = 0, 8 do visit(d, row(785, 224), row(2447, 45), row(3371, 61)) end')
w.run('noon(9) open() browse = { row(3371, 90, 5), row(785, 57, 412), row(2447, 45), row(15210, 9000, 1, 20) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('9 it opens by itself: lowest against its own days first, each with its days', shown(w),
      [('Mageroyal', '57c', '2s 24c', '9 of 9 days'), ('Peacebloom', '45c', '45c', '0 of 9 days'), ('Raider Shortsword', '90s', '', 'first day'), ('Empty Vial', '90c', '61c', '0 of 9 days')])
check('9 beside the auction house, as high as it is', (w.ev('NS.Prices.board.points[1][1]'), w.ev('NS.Prices.board.points[1][2] == AuctionHouseFrame'), w.ev('NS.Prices.board.h')), ('TOPLEFT', True, 538))
check('9 its foot counts them', w.ev('NS.Prices.board.foot.text'), '4 items')
w.run('for _, f in ipairs(frames) do if f.item and f.item.id == 785 then f.scripts.OnEnter(f) end end')
check('9 a row you point at shows the item, days and all', w.ev('GameTooltip.lines[2]'), 'Auction house now | 57c (412 for sale)')
w.run('browse = {} for i = 1, 60 do browse[i] = row(6000 + i, i) end fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browse) advance(1)')
room = len(shown(w))
check('9 it ends where the window ends, and says how many there are', (room, w.ev('NS.Prices.board.foot.text')), ((538 - 46 - 22) // 18, '1 to %d of 64, the wheel shows the rest' % room))
seen = {r[0] for r in shown(w)}
for _ in range(30):
    w.run('NS.Prices.board.scripts.OnMouseWheel(NS.Prices.board, -1)')
    seen |= {r[0] for r in shown(w)}
check('9 the wheel brings every one of them, down to the last', (len(seen), shown(w)[-1][0], w.ev('NS.Prices.board.foot.text')), (64, 'Empty Vial', '%d to 64 of 64, the wheel shows the rest' % (64 - room + 1)))
w.run('for _ = 1, 40 do NS.Prices.board.scripts.OnMouseWheel(NS.Prices.board, 1) end AuctionHouseFrame.h = 300 browse[1].minPrice = 2 fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { browse[1] }) advance(1)')
check('9 a lower window: fewer rows, none left over', len(shown(w)), (300 - 46 - 22) // 18)
w.run('for _, f in ipairs(frames) do if f.kind == "Button" and f.text and f.text.text == "close" then f.scripts.OnClick(f) end end browse[2].minPrice = 1 fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { browse[2] }) advance(1)')
check('9 closed by hand it stays closed for this visit', w.ev('NS.Prices.board.shown'), False)
w.run('close() noon(10) open() browse = { row(785, 60) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('9 and opens on the next, with that visit alone', (w.ev('NS.Prices.board.shown'), [r[0] for r in shown(w)]), (True, ['Mageroyal']))
w.run('close()')
check('9 it goes with the window', w.ev('NS.Prices.board.shown'), False)
w.slash('prices list')
check('9 away from it the command opens the last visit, in the middle of the screen', (w.ev('NS.Prices.board.shown'), w.ev('NS.Prices.board.points[1][1]')), (True, 'CENTER'))
w.slash('prices list')
check('9 and closes it', w.ev('NS.Prices.board.shown'), False)
w.slash('prices list off')
w.run('visit(11, row(785, 61)) noon(12) open() browse = { row(785, 62) } fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") advance(2)')
check('9 list off: it no longer opens by itself; prices go on', (w.ev('NS.Prices.board.shown'), w.ev('days(785)').count(';')), (False, 12))
w.slash('prices list on')
check('9 list on brings it back at once', w.ev('NS.Prices.board.shown'), True)
check('9 no fault', w.ev('NS.Prices.lastError'), None)
w = world()
w.run("""wanted = {} C_Item.RequestLoadItemDataByID = function(id) wanted[#wanted + 1] = id end
  noon(0) open() browse = {} for i = 1, 60 do browse[i] = row(7000 + i, i) end fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", browse) advance(1)""")
check('9 items the window has not scrolled to have no name yet: it is asked for, for the rows on the screen alone', (w.ev('#wanted'), shown(w)[0][0]), (26, 'item 7001'))
w.run('NAMES[7001] = "Swiftthistle" fire("ITEM_DATA_LOAD_RESULT", 7001, true) fire("ITEM_DATA_LOAD_RESULT", 7002, false) fire("ITEM_DATA_LOAD_RESULT", 9999, true)')
check('9 and written when it comes; one that never comes is not asked for again', ([r[0] for r in shown(w)][:2], w.ev('#wanted')), (['Swiftthistle', 'item 7002'], 26))
w.run('function ears() local n = 0 for _, f in ipairs(frames) do if f.ev.ITEM_DATA_LOAD_RESULT then n = n + 1 end end return n end was = ears() for i = 7003, 7026 do fire("ITEM_DATA_LOAD_RESULT", i, false) end')
check('9 all answered: it stops listening', w.ev('was - ears()'), 1)
w = world()
w.slash('prices list')
check('9 nothing browsed yet: it says so', said(w, 'nothing to list yet'), True)

# 10. the words --------------------------------------------------------------------------------------------------------------------------------
w = world()
check('10 the first login has one line', (said(w, 'auction prices you browse are now remembered'), w.ev('BonhommeHUDDB.pricesTold')), (True, True))
w.run('for d = 0, 30 do visit(d, row(785, 200 + d), row(2447, 45), row(15210, 9000, 1, 20, 1180), row(15210, 8000, 1, 20, 1181), row(15211, 7000, 1, 25)) end')
w.clear()
w.slash('prices')
check('10 /bhud prices', (said(w, '5 items over 31 days of looking'), said(w, 'asks the auction house nothing itself'), said(w, 'not what buyers paid')), (True, True, True))
w.clear()
w.slash('prices Mageroyal')
lines = [str(x) for x in w.ev('printed').values()]
check('10 an item by name: its figures, then every day', (any('Usually, over 30 other days: 2s 14c 50' in x or 'Usually, over 30 other days: 2s 15c' in x for x in lines), sum(x.count('Dec ') + x.count('Jan ') for x in lines if 'each day' in x or x.strip().startswith(('Dec', 'Jan')) or '    Dec' in x or '    Jan' in x)), (True, 30))
w.clear()
w.slash('prices |cffffffff|Hitem:2447::::::::18:::::|h[Peacebloom]|h|r')
check('10 a shift-clicked item', said(w, 'Peacebloom:'), True)
w.clear()
w.slash('prices raider')
check('10 part of a name: which items have it', said(w, "2 items have that in their name: Raider Shortsword, Raider's Shield"), True)
w.clear()
w.slash('prices raider shortsword')
check('10 two suffixes of one name: both', sum('its own suffix' in str(x) for x in w.ev('printed').values()), 2)
w.clear()
w.slash('prices thorium')
check('10 a name never seen', said(w, 'no price kept for "thorium"'), True)
w.clear()
w.slash('status')
check('10 /bhud status has its line', said(w, 'auction prices: 5 items over 31 days'), True)
words = ' '.join(re.findall(r'"([^"]*)"', code)).lower()
check('10 no word on the screen judges a price', [x for x in ('deal', 'bargain', 'good', 'best', 'cheap', 'steal', 'worth buying', 'overpriced') if re.search(r'\b%s\b' % x, words)], [])
finish()
