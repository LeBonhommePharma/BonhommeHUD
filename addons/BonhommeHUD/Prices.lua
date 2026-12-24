-- BonhommeHUD 1.37.0 (24 Dec 2026): Prices.lua, what an item usually asks at the auction house beside what it asks now. /bhud prices.
-- For finding what is cheaper than usual, as herbs are after a drop. A part of this addon, not one more to install.
--
-- WHAT IS KEPT. Only what the auction house shows while you browse it: this file sends no search, posts nothing, bids on nothing. Per item and per
-- day one entry: when you last looked, the lowest price for one unit then, how many were for sale, and the lowest and highest seen that day. All days
-- are kept. The auction house shows what is asked, not what was paid, and the words on the tooltip say no more than that.
--
-- WHAT IS SHOWN. On an item's tooltip, wherever it is: the last price seen, the middle and the ends of what the other days asked, on how many of them
-- it was dearer, and the look before this one, which tells a drop of today from one that has become the rule. No price is called good or bad here and
-- none is hidden: the item is measured against its own days, their number is written beside them, and the rest is yours to judge. What you carry of it
-- is counted at both prices, for "gather it or buy it". Beside the auction house a list holds all you browsed on that visit, in the same figures.
--
-- A day counts once, however often you look on it: its price is the one of the last look.
--
-- WHICH AUCTION HOUSE. Prices are kept per realm and per side; the realm by its number, not its name. An auctioneer of no side, or of the other one,
-- has its own prices, so a neutral house does not mix with yours.

local _, ns = ...
local P = { EVENTS = { "PLAYER_ENTERING_WORLD", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
	"AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED" } }
ns.Prices = P
local floor, min, max = math.floor, math.min, math.max
local MUTED, INK = { 0x8d / 255, 0x8c / 255, 0xb0 / 255 }, { 0xdc / 255, 0xdc / 255, 0xe4 / 255 }          -- the HUD's label and text colours
local MINUTE, HOUR, DAY = 60, 3600, 86400

local function call(f, ...)
	if type(f) ~= "function" then return end
	local ok, a, b, c, d = pcall(f, ...)
	if ok then return a, b, c, d end
end
local function Secret(v) return type(issecretvalue) == "function" and call(issecretvalue, v) ~= false end
local function Num(v) if not Secret(v) and type(v) == "number" then return v end end
local function Str(v) if not Secret(v) and type(v) == "string" and v ~= "" then return v end end
local function Tab(v) if not Secret(v) and type(v) == "table" then return v end end
local function Game(space, name) local t = rawget(_G, space) return type(t) == "table" and t[name] or nil end
local function DB() local c = ns.Core local db = type(c) == "table" and call(c.DB) return type(db) == "table" and db or nil end
function P.On() local db = DB() return not (db and (db.pricesOff or db.enabled == false)) end
local function Guard(where, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then P.lastError = { where = where, text = tostring(err) } end
	return ok
end
local function Now() return Num((call(time))) or 0 end
local function Midnight(t) local d = call(date, "*t", t) return d and call(time, { year = d.year, month = d.month, day = d.day, hour = 0 }) or t end
local function Money(c) return ns.Plan and call(ns.Plan.Money, c) or floor(c + 0.5) .. "c" end
local function Date(t) return ((call(date, "%b %d", t) or "?"):gsub(" 0", " ")) end

---- what is kept: BonhommeHUDPrices, one line of text per item ----

local function Store()
	local s = rawget(_G, "BonhommeHUDPrices")
	if type(s) ~= "table" then s = {} _G.BonhommeHUDPrices = s end
	if type(s.names) ~= "table" then s.names = {} end
	if type(s.markets) ~= "table" then s.markets = {} end
	return s
end
-- an item's name, kept once the game has it; nil until then
local function NameOf(id)
	local names = Store().names
	if type(names[id]) ~= "string" then names[id] = Str((call(Game("C_Item", "GetItemNameByID"), id))) end
	return names[id]
end
local function Mine() return Str((call(UnitFactionGroup, "player"))) or "?" end
-- whose auction house the open window is: the auctioneer's side; one without a side is yours in a town of yours, and nobody's elsewhere
local function Side()
	local side = Str((call(UnitFactionGroup, "npc")))
	if side == "Alliance" or side == "Horde" then return side end
	local zone = Str((call(Game("C_PvP", "GetZonePVPInfo"))))
	return (zone == nil or zone == "friendly") and Mine() or "Neutral"
end
local function MarketOf(side) return tostring(Num((call(GetRealmID))) or 0) .. " " .. side end
-- the prices of one auction house; made only when there is something to keep
local function Market(name, make)
	local all = Store().markets
	if type(all[name]) ~= "table" and make then all[name] = {} end
	local m = all[name]
	if type(m) ~= "table" then return end
	if type(m.items) ~= "table" then m.items = {} end
	return m
end
function P.Here() return MarketOf(P.side or Mine()) end

-- one entry of a day: time:price:number for sale[:lowest:highest that day]
local ENTRY = "^(%d+):(%d+):(%d*):?(%d*):?(%d*)$"
local function Entry(t, price, qty, lo, hi)
	local s = string.format("%.0f:%.0f:%s", t, price, qty and string.format("%.0f", qty) or "")
	return lo and lo ~= hi and s .. string.format(":%.0f:%.0f", lo, hi) or s
end
local function Keep(m, key, price, qty, t, today)
	local old = type(m.items[key]) == "string" and m.items[key] or ""
	local head, tail = old:match("^(.*);([^;]*)$")
	if not head then head, tail = "", old end
	local seen, last, _, lo, hi = tail:match(ENTRY)
	if seen and tonumber(seen) >= today then          -- looked at before today: one entry a day
		lo, hi = tonumber(lo) or tonumber(last), tonumber(hi) or tonumber(last)
		tail = Entry(t, price, qty, min(lo, price), max(hi, price))
	else
		head, tail = old, Entry(t, price, qty)
	end
	m.items[key] = head == "" and tail or head .. ";" .. tail
end
-- one price seen: the lowest for one unit, in copper
local function Seen(m, key, id, price, qty, t, today)
	price = Num(price)
	price = price and floor(price + 0.5)
	if not key or not price or price <= 0 then return end
	Keep(m, key, price, Num(qty), t, today)
	m.visit = P.since or t
	if m.today ~= today then m.today, m.days = today, (Num(m.days) or 0) + 1 end
	NameOf(id)
end

---- which item: gear differs by level and by suffix, everything else is its number ----

local LOOSE = { [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true }
function P.Key(id, level, suffix)
	level, suffix = level or 0, suffix or 0
	if level == 0 and suffix == 0 then return tostring(id) end
	local _, _, _, worn = call(Game("C_Item", "GetItemInfoInstant"), id)
	if LOOSE[Str(worn) or ""] and not Secret(worn) then return tostring(id) end
	return id .. ":" .. level .. ":" .. suffix
end
local function KeyOf(k)
	k = Tab(k)
	local id = k and Num(k.itemID)
	if id and (Num(k.battlePetSpeciesID) or 0) == 0 then return P.Key(id, Num(k.itemLevel), Num(k.itemSuffix)), id end
end

---- at the auction house: reading what it shows ----

local told, waiting = {}, nil          -- the list's rows already read this visit; the read that waits for a burst to end
local function Rows(rows, name)
	local m, t = Market(name, true), Now()
	local today = Midnight(t)
	for _, r in ipairs(Tab(rows) or {}) do
		r = Tab(r)
		local key, id = KeyOf(r and r.itemKey)
		local price, qty = r and Num(r.minPrice), r and Num(r.totalQuantity)
		local what = key and price and price .. ":" .. (qty or "")
		-- a row the list repeats unchanged is an old look, not a new one; an item with none for sale has no price
		if what and qty ~= 0 and told[key] ~= what then
			told[key] = what
			Seen(m, key, id, price, qty, t, today)
		end
	end
end
local function Commodity(id, name)
	id = Num(id)
	local low
	for i = 1, id and Num((call(Game("C_AuctionHouse", "GetNumCommoditySearchResults"), id))) or 0 do
		local r = Tab((call(Game("C_AuctionHouse", "GetCommoditySearchResultInfo"), id, i)))
		local unit = r and Num(r.unitPrice)
		if unit and unit > 0 and (not low or unit < low) then low = unit end
	end
	if low then local t = Now() Seen(Market(name, true), tostring(id), id, low, (call(Game("C_AuctionHouse", "GetCommoditySearchResultsQuantity"), id)), t, Midnight(t)) end
end
-- gear, one row an auction: only once the whole list is there, because its order is yours and the cheapest may be on the last page
local function Gear(k, name)
	local key, id = KeyOf(k)
	if not key or call(Game("C_AuctionHouse", "HasFullItemSearchResults"), k) ~= true then return end
	local low, n = nil, 0
	for i = 1, Num((call(Game("C_AuctionHouse", "GetNumItemSearchResults"), k))) or 0 do
		local r = Tab((call(Game("C_AuctionHouse", "GetItemSearchResultInfo"), k, i)))
		local buyout, qty = r and Num(r.buyoutAmount), max(r and Num(r.quantity) or 1, 1)
		if buyout and buyout > 0 then
			n = n + qty
			if not low or buyout / qty < low then low = buyout / qty end
		end
	end
	if low then local t = Now() Seen(Market(name, true), key, id, low, n, t, Midnight(t)) end
end

---- an item's days, read back ----

local function Middle(t) local n = #t return n > 0 and (t[floor((n + 1) / 2)] + t[floor(n / 2) + 1]) / 2 or nil end          -- of a sorted list
-- the latest price against those of the other days (all, sorted here): their middle, on how many it was dearer and cheaper, and the level: the latest
-- against the middle of all days, its own among them. With few days beside it that middle stays near today's price, so an item seen on one other
-- day cannot stand as far from 1 as one seen on many with the same drop; one seen for the first time is exactly 1
local function Figures(all, latest)
	table.sort(all)
	local n, cheaper, upto = #all, 0, 0
	for i = 1, n do
		if all[i] < latest then cheaper = i end
		if all[i] <= latest then upto = i else break end
	end
	local middle = Middle(all)
	table.insert(all, upto + 1, latest)
	return middle, n - upto, cheaper, latest / Middle(all)
end
local memo = {}
-- { latest = {t, price, qty, lo, hi}, n = other days, days = {...}, middle, lo, hi, dearer, cheaper, level }, or nil
function P.Read(key, name)
	local m = key and Market(name or P.Here())
	local s = m and m.items[key]
	if type(s) ~= "string" then return end
	if memo.s == s then return memo.r end
	local days, all = {}, {}
	for part in s:gmatch("[^;]+") do
		local t, price, qty, lo, hi = part:match(ENTRY)
		if t then
			price = tonumber(price)
			days[#days + 1] = { t = tonumber(t), price = price, qty = tonumber(qty), lo = tonumber(lo) or price, hi = tonumber(hi) or price }
		end
	end
	local latest = table.remove(days)
	if not latest then return end
	local r = { latest = latest, n = #days, days = days }
	for i, d in ipairs(days) do
		all[i] = d.price
		r.lo, r.hi = min(r.lo or d.lo, d.lo), max(r.hi or d.hi, d.hi)
	end
	r.middle, r.dearer, r.cheaper, r.level = Figures(all, latest.price)
	memo.s, memo.r = s, r
	return r
end
-- the same figures without the days themselves, for a list of many items
local function Brief(s)
	local all, n = {}, 0
	for price in s:gmatch("%d+:(%d+):[%d:]*") do n = n + 1 all[n] = tonumber(price) end
	if n == 0 then return end
	local latest = table.remove(all)
	local middle, dearer, _, level = Figures(all, latest)
	return latest, middle, n - 1, dearer, level
end
local function Ago(t)
	local s = max(Now() - t, 0)
	local function of(unit, word) local n = floor(s / unit) return n .. " " .. word .. (n == 1 and "" or "s") .. " ago" end
	return s >= DAY and of(DAY, "day") or s >= HOUR and of(HOUR, "hour") or s >= MINUTE and of(MINUTE, "minute") or "just now"
end
-- the lines of the tooltip: { left, right }
function P.Lines(r, count)
	local now, out = r.latest, {}
	local function add(a, b) out[#out + 1] = { a, b } end
	add(P.side and now.t >= P.since and "Auction house now" or "Auction house, " .. Ago(now.t), Money(now.price) .. (now.qty and " (" .. now.qty .. " for sale)" or ""))
	local before = r.days[r.n]
	if r.n == 0 then
		add("Other days", "none seen yet")
	elseif r.n == 1 then
		add("The one other day, " .. Date(before.t), Money(before.price))
	else
		add("Usually, over " .. r.n .. " other days", Money(r.middle) .. " (" .. Money(r.lo) .. " to " .. Money(r.hi) .. ")")
		local same = r.n - r.dearer - r.cheaper
		add("Dearer on", r.dearer .. " of those " .. r.n .. " days" .. (same > 0 and ", the same on " .. same or ""))
		add("Last time, " .. Date(before.t), Money(before.price))
	end
	if count and count > 0 then
		add("Your " .. count, Money(count * now.price) .. (r.middle and " at that price, " .. Money(count * r.middle) .. (r.n > 1 and " usually" or " that day") or ""))
	end
	return out
end

---- on the tooltip ----

-- the item a tooltip shows, as the auction house names it. A row of the auction house says so itself; elsewhere the link does.
local function Shown(tip, data)
	local info = Tab((call(tip.GetPrimaryTooltipInfo, tip)))
	local a = info and Str(info.getterName) == "GetItemKey" and Tab(info.getterArgs)
	if a and Num(a[1]) then return a[1], Num(a[2]), Num(a[3]) end
	local id, link = Num(data.id), Str(data.hyperlink)
	if not id then return end
	local suffix = link and tonumber(link:match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%-?%d+)"))
	return id, link and Num((call(Game("C_Item", "GetDetailedItemLevelInfo"), link))), suffix
end
local function OnItem(tip, data)
	if not P.On() or tip ~= GameTooltip and tip ~= ItemRefTooltip or not Tab(data) then return end
	if type(tip.IsForbidden) == "function" and tip:IsForbidden() then return end
	local id, level, suffix = Shown(tip, data)
	if not id then return end
	local r = P.Read(P.Key(id, level, suffix)) or (suffix or 0) == 0 and P.Read(tostring(id))
	if not r then return end
	tip:AddLine(" ")
	for _, l in ipairs(P.Lines(r, Num((call(Game("C_Item", "GetItemCount"), id))))) do
		tip:AddDoubleLine(l[1], l[2], MUTED[1], MUTED[2], MUTED[3], INK[1], INK[2], INK[3])
	end
end
do
	local add, kind = Game("TooltipDataProcessor", "AddTooltipPostCall"), type(Enum) == "table" and Enum.TooltipDataType
	kind = type(kind) == "table" and kind.Item
	if type(add) == "function" and kind then
		P.ready = Guard("getting ready", add, kind, function(tip, data) Guard("an item's tooltip", OnItem, tip, data) end)
	end
end

---- the looks kept before this file existed (State.lua keeps the last few of each item): taken over once ----

local function TakeOver()
	local s, st = Store(), rawget(_G, "BonhommeHUDState")
	if s.tookOver then return end
	s.tookOver = true
	local prices = type(st) == "table" and type(st.market) == "table" and st.market.prices
	if type(prices) ~= "table" then return end
	-- those looks do not say whose auction house they came from: they are yours only if all your characters stand on one side
	for _, c in pairs(type(st.characters) == "table" and st.characters or {}) do
		if type(c) == "table" and c.faction and c.faction ~= Mine() then return end
	end
	local m, days = Market(MarketOf(Mine()), true), {}
	for id, p in pairs(prices) do
		local obs = {}
		for _, o in ipairs(type(p) == "table" and type(p.obs) == "table" and p.obs or {}) do
			local t, price = type(o) == "table" and tonumber(o.t), type(o) == "table" and tonumber(o.min)
			if t and price and price > 0 then obs[#obs + 1] = { t, floor(price + 0.5), tonumber(o.qty) } end
		end
		table.sort(obs, function(a, b) return a[1] < b[1] end)
		if type(id) == "number" and #obs > 0 and not m.items[tostring(id)] then
			for _, o in ipairs(obs) do
				local today = Midnight(o[1])
				days[today] = true
				Keep(m, tostring(id), o[2], o[3], o[1], today)
			end
			if type(p.name) == "string" then s.names[id] = s.names[id] or p.name end
		end
	end
	for _ in pairs(days) do m.days = (Num(m.days) or 0) + 1 end
end

---- the list: all that the auction house showed on your last visit, lowest against its own days first ----
-- What to buy, and at what price. A tooltip answers for the item you already point at; this orders them all. It holds every item seen on that visit, none left out: it is as long as the window beside it is
-- high, and the wheel shows the rest. The order is r.level, today's price against the middle of the item's own days; each row says how many those are.

local ROW, WIDE, TOP, FOOT = 18, 476, 46, 22
local COLUMNS = { { "ITEM", 10, 214, "LEFT" }, { "NOW", 214, 76, "RIGHT" }, { "USUALLY", 292, 76, "RIGHT" }, { "DEARER ON", 372, 94, "RIGHT" } }
local VIOLET = { 0x8b / 255, 0x5c / 255, 0xf6 / 255 }
local frame, rows, list, offset, kept, late = nil, {}, {}, 0, {}, nil

-- every item seen since that visit began, in the order of the list
function P.List()
	local m, out = Market(P.Here()), {}
	local since = m and Num(m.visit)
	if not since then return out end
	for key, s in pairs(m.items) do
		local t = type(s) == "string" and tonumber(s:match("^(%d+):[^;]*$") or s:match("^.*;(%d+):[^;]*$"))
		if t and t >= since then
			local c = kept[key]
			if not c or c.s ~= s then
				local id, price, middle, n, dearer, level = tonumber(key:match("^%d+")), Brief(s)
				c = price and { s = s, key = key, id = id, price = price, middle = middle, n = n, dearer = dearer, level = level }
				kept[key] = c
			end
			if c then c.name = NameOf(c.id) or "item " .. c.id out[#out + 1] = c end
		end
	end
	table.sort(out, function(a, b)
		if a.level ~= b.level then return a.level < b.level end
		if a.dearer * b.n ~= b.dearer * a.n then return a.dearer * b.n > b.dearer * a.n end
		if a.name ~= b.name then return a.name < b.name end
		return a.key < b.key
	end)
	return out
end
function P.Words(c)
	return NameOf(c.id) or c.name, Money(c.price), c.middle and Money(c.middle) or "", c.n == 0 and "first day" or c.dearer .. " of " .. c.n .. (c.n == 1 and " day" or " days")
end

local function Text(parent, font, colour, x, width, side, y)
	local t = parent:CreateFontString(nil, "OVERLAY", font)
	t:SetPoint("LEFT", parent, y and "TOPLEFT" or "LEFT", x, y or 0)
	t:SetWidth(width)
	t:SetJustifyH(side)
	t:SetWordWrap(false)
	t:SetTextColor(colour[1], colour[2], colour[3])
	return t
end
local function Point(self)
	local c = self.item
	if not c then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local level, suffix = c.key:match("^%d+:(%d+):(%-?%d+)$")
	if level and type(GameTooltip.SetItemKey) == "function" then GameTooltip:SetItemKey(c.id, tonumber(level), tonumber(suffix)) else GameTooltip:SetItemByID(c.id) end
	GameTooltip:Show()
end
local function RowAt(i)
	if rows[i] then return rows[i] end
	local b = CreateFrame("Frame", nil, frame)
	b:SetSize(WIDE - 8, ROW)
	b:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -TOP - (i - 1) * ROW)
	b:EnableMouse(true)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(ROW - 4, ROW - 4)
	b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.light = b:CreateTexture(nil, "BACKGROUND")
	b.light:SetAllPoints(b)
	b.light:SetColorTexture(1, 1, 1, 0.08)
	b.light:Hide()
	for k, c in ipairs(COLUMNS) do
		b[k] = Text(b, "GameFontHighlight", (k == 1 or k == 2) and INK or MUTED, k == 1 and 26 or c[2] - 4, k == 1 and c[3] - 24 or c[3], c[4])
	end
	b:SetScript("OnEnter", function(self) self.light:Show() Guard("a row's tooltip", Point, self) end)
	b:SetScript("OnLeave", function(self) self.light:Hide() GameTooltip:Hide() end)
	rows[i] = b
	return b
end
local function Room() return max(floor(((Num((call(frame.GetHeight, frame))) or 0) - TOP - FOOT) / ROW), 1) end
-- the auction house sends numbers; the game looks a name up when something shows it. It is asked for the rows
-- on the screen, and once each: an answer without a name is not asked for again
local asked, open, Draw = {}, 0, nil
local names = CreateFrame("Frame")
names:SetScript("OnEvent", function(self, _, id)
	if Secret(id) or not asked[id] then return end
	asked[id], open = false, open - 1
	if open == 0 then self:UnregisterAllEvents() end
	if frame and frame:IsShown() then Guard("a name in the list", Draw) end
end)
local function Ask(id)
	local request = Game("C_Item", "RequestLoadItemDataByID")
	if asked[id] ~= nil or type(request) ~= "function" then return end
	asked[id], open = true, open + 1
	pcall(names.RegisterEvent, names, "ITEM_DATA_LOAD_RESULT")
	call(request, id)
end
function Draw()
	local room = Room()
	offset = max(min(offset, #list - room), 0)
	for i = 1, max(room, #rows) do
		local c = i <= room and list[offset + i] or nil
		if c or rows[i] then
			local b = RowAt(i)
			b.item = c
			if c then
				if not NameOf(c.id) then Ask(c.id) end
				for k, word in ipairs({ P.Words(c) }) do b[k]:SetText(word) end
				b.icon:SetTexture(call(Game("C_Item", "GetItemIconByID"), c.id) or 134400)          -- the game's own question mark
				b:Show()
			else b:Hide() end
		end
	end
	frame.foot:SetText(#list <= room and #list .. (#list == 1 and " item" or " items") or offset + 1 .. " to " .. offset + room .. " of " .. #list .. ", the wheel shows the rest")
end
local function Build()
	if frame then return end
	frame = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	frame:SetWidth(WIDE)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3 Guard("the list", Draw) end)
	frame:Hide()
	-- the look of the windows beside it: ElvUI's own, with the softened corners; without ElvUI the HUD's ink
	local dressed = type(frame.SetTemplate) == "function" and pcall(frame.SetTemplate, frame, "Transparent")
	if dressed and ns.Windows then call(ns.Windows.Panel, frame) end
	if not dressed and frame.SetBackdrop then
		pcall(frame.SetBackdrop, frame, { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		pcall(frame.SetBackdropColor, frame, 0.031, 0.035, 0.102, 0.92)
		pcall(frame.SetBackdropBorderColor, frame, 0, 0, 0, 1)
	end
	Text(frame, "GameFontNormal", INK, 10, WIDE - 60, "LEFT", -14):SetText("Auction prices, lowest against their own days first")
	for _, c in ipairs(COLUMNS) do Text(frame, "GameFontNormalSmall", VIOLET, c[2], c[3], c[4], -34):SetText(c[1]) end
	frame.foot = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.foot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 7)
	frame.foot:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	local close = CreateFrame("Button", nil, frame)
	close:SetSize(48, 18)
	close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -5)
	close.text = Text(close, "GameFontNormalSmall", MUTED, 0, 44, "RIGHT")
	close.text:SetText("close")
	close:SetScript("OnClick", function() P.closed = true frame:Hide() end)
	P.board = frame
end
-- beside the auction house, as high as it is; without that window in the middle of the screen
local function Place()
	local ah = rawget(_G, "AuctionHouseFrame")
	frame:ClearAllPoints()
	if type(ah) == "table" and call(ah.IsShown, ah) == true then
		frame:SetPoint("TOPLEFT", ah, "TOPRIGHT", 6, 0)
		frame:SetHeight(Num((call(ah.GetHeight, ah))) or 538)
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		frame:SetHeight(538)          -- the auction window's own
	end
end
function P.Show()
	Build()
	list = P.List()
	if #list == 0 then frame:Hide() return false end
	Place()
	frame:Show()
	Draw()
	return true
end
-- new prices came: the list opens by itself at the auction house, unless you closed it or switched it off
local function Fresh()
	if late then return end
	late = true
	C_Timer.After(0.3, function()
		late = nil
		local db = DB()
		if P.side and P.On() and not P.closed and not (db and db.pricesListOff) then Guard("the list", P.Show) end
	end)
end

---- /bhud prices ----

local function Count(m) local n = 0 for _ in pairs(m and m.items or {}) do n = n + 1 end return n end
function P.Line()
	local db = DB()
	if not db then return "auction prices: the settings are not loaded yet" end
	if db.pricesOff then return "auction prices: off, nothing is recorded or shown; what was kept stays (/bhud prices on)" end
	if P.lastError then return "auction prices: a fault while " .. P.lastError.where .. " (" .. P.lastError.text .. ")" end
	if not P.ready then return "auction prices: this client has no tooltip call for it, so prices are recorded and only /bhud prices NAME shows them" end
	local m = Market(P.Here())
	local n = Count(m)
	if n == 0 then return "auction prices: none kept yet. Browse the auction house: what it lists is remembered, and each item's tooltip tells it (/bhud prices)" end
	return "auction prices: " .. n .. " items over " .. (m.days or 1) .. (m.days == 1 and " day" or " days") .. " of looking, on each item's tooltip (/bhud prices NAME; /bhud prices off)"
end
-- the items a word or a link names: { { key, name }, ... }, those with exactly that name first
function P.Find(word)
	local m, out, exact = Market(P.Here()), {}, {}
	local link = tonumber(word:match("item:(%d+)")) or tonumber(word)
	for key in pairs(m and m.items or {}) do
		local id = tonumber(key:match("^%d+"))
		local name = NameOf(id) or "item " .. id
		local low = name:lower()
		if link and id == link or not link and low == word then exact[#exact + 1] = { key, name }
		elseif not link and low:find(word, 1, true) then out[#out + 1] = { key, name } end
	end
	out = #exact > 0 and exact or out
	table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
	return out
end
local function Print(list, sep, Out, first)          -- a long list over several lines of chat
	local line = first
	for i, s in ipairs(list) do
		line = line .. s .. (i < #list and sep or "")
		if #line > 200 or i == #list then Out(line) line = "    " end
	end
end
local function History(key, name, Out)
	local r = P.Read(key)
	if not r then return end
	local level, suffix = key:match("^%d+:(%d+):(%-?%d+)$")
	Out(name .. (level and " (item level " .. level .. (suffix ~= "0" and ", its own suffix" or "") .. ")" or "") .. ":")
	for _, l in ipairs(P.Lines(r, nil)) do Out("    " .. l[1] .. ": " .. l[2]) end
	local list = {}
	for i, d in ipairs(r.days) do list[i] = Date(d.t) .. " " .. Money(d.price) end
	if #list > 1 then Print(list, ", ", Out, "    each day: ") end
end
function P.Command(arg, Out)
	local db = DB()
	if not db then Out("the settings are not loaded yet") return end
	if arg == "on" then db.pricesOff, P.lastError = nil, nil Out(P.Line()) return end
	if arg == "off" then db.pricesOff = true if frame then frame:Hide() end Out(P.Line()) return end
	if arg == "list off" then db.pricesListOff = true if frame then frame:Hide() end Out("the list no longer opens by itself at the auction house. /bhud prices list opens it when you want it, /bhud prices list on brings it back.") return end
	if arg == "list on" then db.pricesListOff, P.closed = nil, nil Out("the list opens by itself at the auction house, beside its window, once something is listed.") if P.side then P.Show() end return end
	if arg == "list" then
		if frame and frame:IsShown() then P.closed = true frame:Hide() return end
		P.closed = nil
		if not P.Show() then Out("nothing to list yet: browse the auction house and what it shows is in it.") end
		return
	end
	if arg == "" or arg == "status" then
		Out(P.Line())
		if db.pricesOff then return end
		Out("it hears what you browse and asks the auction house nothing itself. Prices are what sellers ask for one, not what buyers paid. /bhud prices NAME (or a shift-clicked item) lists an item day by day.")
		Out("/bhud prices list opens and closes the list of what you saw, lowest against its own days first. At the auction house it opens " .. (db.pricesListOff and "only when you ask (/bhud prices list on)." or "by itself (/bhud prices list off)."))
		Out("a star on an item in the auction house makes the game look it up every time you open it, so its days add up without a search.")
		return
	end
	local found = P.Find(arg)
	if #found == 0 then Out("no price kept for \"" .. arg .. "\" at this auction house. Browse it once and it is.") return end
	local same = true
	for _, f in ipairs(found) do same = same and f[2] == found[1][2] end
	if same then for _, f in ipairs(found) do History(f[1], f[2], Out) end return end
	local names, had = {}, {}
	for _, f in ipairs(found) do if not had[f[2]] then had[f[2]] = true names[#names + 1] = f[2] end end
	Print(names, ", ", Out, #names .. " items have that in their name: ")
end

---- events ----

local function OnEvent(self, event, a)
	if event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent(event)
		Guard("taking over the earlier looks", TakeOver)
		local db, C = DB(), ns.Core
		if not P.ready or not db or db.pricesTold or not P.On() then return end
		C_Timer.After(8, function()
			if db.pricesTold or not P.On() then return end
			db.pricesTold = true
			local say = type(C) == "table" and type(C.Out) == "function" and C.Out or print
			say("the auction prices you browse are now remembered. An item's tooltip shows what it asks now beside what it asked on other days, and what yours are worth; a list beside the auction house orders all you browsed by it. /bhud prices says more.")
		end)
		return
	end
	if event == "AUCTION_HOUSE_SHOW" then P.side, P.since, P.closed, told, offset = Side(), Now(), nil, {}, 0 return end
	if event == "AUCTION_HOUSE_CLOSED" then P.side = nil if frame then frame:Hide() end return end
	if not P.On() or not P.side then return end          -- only while its window is open
	local name = P.Here()
	if event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then Guard("reading the list", Rows, a, name) Fresh()
	elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
		if waiting then return end
		waiting = true
		C_Timer.After(1, function()
			waiting = nil
			Guard("reading the list", Rows, (call(Game("C_AuctionHouse", "GetBrowseResults"))), name)
			Fresh()
		end)
	elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then Guard("reading an item's list", Commodity, a, name) Fresh()
	elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then Guard("reading a piece of gear's list", Gear, a, name) Fresh() end
end
P.frame = CreateFrame("Frame")
for _, e in ipairs(P.EVENTS) do pcall(P.frame.RegisterEvent, P.frame, e) end
P.frame:SetScript("OnEvent", OnEvent)
