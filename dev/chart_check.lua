-- Checks the bars on real listings (seen in game 2026-12-08) and made-up ones, then runs the panel against mocked
-- game APIs. Usage: lua dev/chart_check.lua (from the addon folder); with -v it also prints each chart.
local verbose = arg[1] == "-v"
local fails = 0
local function check(cond, msg)
	if not cond then
		fails = fails + 1
		print("FAIL: " .. msg)
	end
end

local LISTS = {
	[2459] = { "Swiftness Potion", "1349x51 1350x255 1361x147 1362x29 1390x29 1395x35 1399x1 1400x128 1620x147 1800x94 3095x8" },
	[16766] = { "Undermine Clam Chowder", "115x74 118x503 119x180 122x64 124x370 125x484 130x75 131x5" },
	[252452] = { "Mystic Heavy Armor Kit", "1559x11 1561x2 1562x54 1563x68 1564x3 1565x53 1899x34 1900x25 2000x39" },
	[1] = { "One price", "500x3" },
	[2] = { "Lowball and a silly price", "1x1 90000x40 91000x10 5000000x1" },
	[3] = { "Unsorted, one price twice", "30x1 10x2 20x3 10x4" },
}
LISTS[5] = { "Two high prices side by side", "100000x9 100001x11" }
local many = {}
for i = 1, 130 do many[i] = (1000 + i * 3) .. "x" .. (i > 100 and 50 or 7) end
LISTS[4] = { "130 prices", table.concat(many, " ") }
local function rowsOf(id)
	local rows = {}
	for price, quantity in LISTS[id][2]:gmatch("(%d+)x(%d+)") do
		rows[#rows + 1] = { price = math.tointeger(tonumber(price)), quantity = math.tointeger(tonumber(quantity)) }
	end
	return rows
end

-- Mocks: a widget remembers its text, scripts and whether it's shown; every other method does nothing.
local frames, tip = {}, {}
local Widget = {}
Widget.__index = function(_, k) return Widget[k] or (k:match("^[A-Z]") and function() end) or nil end
local function widget(parent) return setmetatable({ shown = true, scripts = {}, parent = parent }, Widget) end
function Widget:SetText(t) self.value = t end
function Widget:GetText() return self.value end
function Widget:GetStringWidth() return #(self.value or "") * 6 end
function Widget:SetScript(name, f) self.scripts[name] = f end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown end
function Widget:SetShown(on) self.shown = on and true or false end
function Widget:Show() self.shown = true end
function Widget:Hide()
	local was = self.shown
	self.shown = false
	if was and self.plot then self.plot.scripts.OnHide(self.plot) end
end
function Widget:GetLeft() return 1000 end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:GetEffectiveScale() return 0.5 end
local fills = {}
function Widget:SetSize(w, h) self.w, self.h = w, h end
function Widget:CreateTexture(_, layer)
	local t = widget(self)
	if layer == "ARTWORK" then fills[#fills + 1] = t end
	return t
end
local cursor = 0
GetCursorPosition = function() return (1000 + cursor) * 0.5, 0 end
function Widget:CreateFontString() return widget(self) end
CreateFrame = function(_, name, parent)
	local f = widget(parent)
	frames[#frames + 1] = f
	if name then _G[name] = f end
	return f
end
GameTooltip = { SetOwner = function() tip = {} end, SetText = function(_, t) tip[1] = t end,
	AddLine = function(_, t) tip[#tip + 1] = t end, Show = function() end, Hide = function() tip = {} end }
C_Item = { GetItemNameByID = function(id) return LISTS[id] and LISTS[id][1] end, DoesItemExist = function() return true end,
	GetItemLink = function(location) return location.link end }
-- Not commodities: a bag, as seen 2026-12-08, and two suffixes of a sash in one search, one listing with only a bid.
local function listing(name, price, quantity) return { itemLink = "|Hitem|h[" .. name .. "]|h", buyoutAmount = price, quantity = quantity } end
local GEAR = {
	["14156:45:0"] = { listing("Troll-hide Bag", 40000, 3), listing("Troll-hide Bag", 50000, 8), listing("Troll-hide Bag", 54000, 13) },
	["7476:0:0"] = { listing("Regal Sash of the Owl", 2487, 1), listing("Regal Sash of the Whale", 2475, 1),
		listing("Regal Sash of the Owl", 2520, 1), listing("Regal Sash of the Owl", 2520, 1), listing("Regal Sash of the Owl", nil, 1) },
}
local function gear(key) return GEAR[key.itemID .. ":" .. (key.itemLevel or 0) .. ":" .. (key.itemSuffix or 0)] or {} end
C_AuctionHouse = {
	GetNumCommoditySearchResults = function(id) return LISTS[id] and #rowsOf(id) or 0 end,
	GetNumItemSearchResults = function(key) return #gear(key) end,
	GetItemSearchResultInfo = function(key, i) return gear(key)[i] end,
	HasFullItemSearchResults = function() return true end,
	HasFullCommoditySearchResults = function(id) return id ~= 16766 end,
	GetCommoditySearchResultInfo = function(id, i)
		local r = rowsOf(id)[i]
		return { unitPrice = r.price, quantity = r.quantity }
	end,
}

local ns = {}
assert(loadfile("Bars.lua"))("Disorder_MarketMaker", ns)
local now = os.time({ year = 2026, month = 12, day = 8, hour = 17, min = 15 })
time, date = function() return now end, os.date
local today = "2026-12-08"
Disorder_MarketMakerDB = { probe = {}, days = { [7] = { ["2020-01-01"] = "1x1" }, [8] = { ["2020-01-01"] = "1x1", [today] = "2x2" } },
	trend = { [8] = { ["2025-12-01 10"] = "1 1 1", ["2026-10-01 10"] = "2 2 2", ["2026-12-09 19"] = "3 3 1" } } }
Disorder_MarketMakerDB.days[8]["2026-12-09"] = "3x1"
assert(loadfile("Snapshots.lua"))("Disorder_MarketMaker", ns)
frames[1].scripts.OnEvent(frames[1], "ADDON_LOADED", "Disorder_MarketMaker")
local days, trend = Disorder_MarketMakerDB.days, Disorder_MarketMakerDB.trend
check(trend[8]["2026-10-01 10"] and not trend[8]["2025-12-01 10"], "the trend is kept for a year")
check(not trend[8]["2026-12-09 19"] and not days[8]["2026-12-09"] and Disorder_MarketMakerDB.partialScanRemoved, "the partial scan of 2026-12-09 is removed")
check(not Disorder_MarketMakerDB.probe and not days[7] and days[8][today] and not days[8]["2020-01-01"], "old days are dropped")
Disorder_MarketMakerDB.list = { [9] = { itemID = 9, seen = now - 31 * 86400 }, [10] = { itemID = 10, seen = now - 29 * 86400 } }
frames = {}
assert(loadfile("List.lua"))("Disorder_MarketMaker", ns)
frames[1].scripts.OnEvent(frames[1], "ADDON_LOADED", "Disorder_MarketMaker")
local list = Disorder_MarketMakerDB.list
check(not list[9] and list[10], "an item drops off 30 days after the last look")
frames = {}
assert(loadfile("Chart.lua"))("Disorder_MarketMaker", ns)

-- Bars: nothing lost, in order, one exact price each.
for id, list in pairs(LISTS) do
	local total, sum, last = 0, 0, -1
	for _, r in ipairs(rowsOf(id)) do total = total + r.quantity end
	local bars = ns.Bars(rowsOf(id))
	if verbose then print(list[1]) end
	for _, b in ipairs(bars) do
		check(b.cheaper == sum, list[1] .. ": cheaper")
		check(b.low > last and b.count > 0, list[1] .. ": order, and none empty")
		check(b.low == b.high or b.rest, list[1] .. ": one price a bar")
		last = b.high
		sum = sum + b.count
		if verbose then
			print(("  %9s %s %5d %s"):format(ns.Money(b.low), b.rest and "+" or " ", b.count, ("#"):rep(math.ceil(b.count / 12))))
		end
	end
	check(sum == total, list[1] .. ": every listing counted")
end
check(#ns.Bars(rowsOf(2459)) == 11 and not ns.Bars(rowsOf(2459))[11].rest, "under 100 prices: all of them, nothing cut off")
local cut = ns.Bars(rowsOf(4))
check(#cut == 101 and cut[101].rest and cut[101].count == 1500 and cut[101].cheaper == 700, "the cheapest 100, then the rest")
check(#ns.Bars(rowsOf(3)) == 3 and ns.Bars(rowsOf(3))[1].count == 6, "one price listed twice is one bar")
check(ns.Bars({}) == nil, "no listings, no chart")
local ranged = ns.Bars(rowsOf(2459), 1800)
check(#ranged == 11 and ranged[11].rest and ranged[11].low == 3095 and not ranged[10].rest, "over the edge, one last bar")
check(not ns.Bars(rowsOf(2459), 5000)[11].rest, "nothing over the edge, no last bar")
-- The axis. Wall of the Dead as listed 2026-12-10, packed, after a day at 40g to 44g 44s 44c.
local function near(a, b) return math.abs(a - b) < 0.01 end
LISTS[98] = { "", "676969x6 680000x1 696969x4 800000x1 1400000x1" }
local wall = ns.Bars(rowsOf(98), 840000)
LISTS[98] = nil
local axis = ns.Axis(wall, 400000, 444444, 458, 26)
-- 4 bars from 67g 69s 69c to 80g: about 4g 10s a bar. 40g is 27g 69s 69c under: about 6.7 bars, capped at 4.
check(axis.broken and near(axis.slot, (458 - 26) / 8) and near(axis.barX(1), 4 * axis.slot), "a big jump: room capped at the bars' width")
check(axis.x(400000) == 0 and axis.x(676969) == axis.barX(1) + axis.slot / 2, "the past low at the left edge, the cheapest on its bar")
check(axis.x(444444) > axis.x(400000) and axis.x(444444) < axis.barX(1), "44g in between")
check(near(axis.x(690000), axis.barX(2) + (0.5 + (690000 - 680000) / (696969 - 680000)) * axis.slot), "a price between two bars, in proportion")
check(axis.x(5000000) == 458 - 9, "over the edge, on the and up bar")
axis = ns.Axis(wall, 660000, nil, 458, 26)
-- 67g 69s 69c is 1g 69s 69c over 66g: 0.41 of a bar's step.
check(not axis.broken and near(axis.barX(1), (676969 - 660000) / ((800000 - 676969) / 3) * axis.slot), "a small jump: room in proportion")
axis = ns.Axis(ns.Bars(rowsOf(2459), 1430), nil, 1600, 458, 26)
-- 8 bars from 13s 49c to 14s: 51c over 7 steps. 16s is 2s on: capped at 8 places, on the right.
check(axis.barX(1) == 0 and axis.broken and near(axis.slot, 432 / 16), "past prices over today's: room on the right")
check(near(axis.x(1600), 432), "the past price at the end of its room")
check(near(ns.Axis(ns.Bars(rowsOf(1)), nil, nil, 458, 26).slot, 458), "one price, one bar, the whole width")
local function levels(text)
	LISTS[99] = { "", text }
	local rows = rowsOf(99)
	LISTS[99] = nil
	ns.Bars(rows)
	return ns.Levels(rows)
end
local front, center = levels(LISTS[2459][2])
check(front == 1349 and center == 1362, "Swiftness Potion's front and center")
-- Mageweave as seen 2026-12-08, the cheap end and the wall, and one at 39g: the strays aren't the front, 39g pulls nothing.
front, center = levels("252x36 512x15 596x774 597x23 599x331 600x864 603x204 604x275 605x2675 610x6752 640x3000 390000x1")
check(front == 596 and center == 610, "Mageweave's front and center")
front, center = levels("500x1")
check(front == 500 and center == 500, "one unit is both")

-- The hint: how many earlier days today's front beats, by more than 3% each, out of how many.
local function pastOf(...) return { front = { days = { ... } } } end
local hint, sure, k, n = ns.BuyOrSell(90, pastOf(100, 110))
check(hint == "buy" and math.abs(sure - 2 / 3) < 1e-9 and k == 2 and n == 2, "cheaper than both of 2 days: buy, 67%")
check(ns.BuyOrSell(98, pastOf(100, 110)) == nil, "not past the margin")
check(ns.BuyOrSell(90, pastOf(100)) == nil, "1 day isn't enough")
check(ns.BuyOrSell(114, pastOf(100, 105, 110)) == "sell" and ns.BuyOrSell(112, pastOf(100, 105, 110)) == nil, "sell, past the margin")
hint, sure, k, n = ns.BuyOrSell(90, pastOf(80, 100, 101, 102, 103, 104, 105, 106, 107, 108))
check(hint == "buy" and k == 9 and n == 10 and math.abs(sure - 9 / 11) < 1e-9, "9 of 10 days still counts")
check(ns.BuyOrSell(105, pastOf(100, 110, 100, 110)) == nil, "inside the range, nothing")

-- The panel. Frame 1 watches, frame 2 has the events.
local watcher, events = frames[1], frames[2]
local function event(...) events.scripts.OnEvent(events, ...) end
local function tick() watcher.scripts.OnUpdate(watcher, 1) end
local buying
AuctionHouseFrame = widget()
AuctionHouseFrame.CommoditiesBuyFrame = widget()
AuctionHouseFrame.CommoditiesBuyFrame.shown = false
AuctionHouseFrame.CommoditiesBuyFrame.GetItemID = function() return buying end
AuctionHouseFrame.CommoditiesSellList = widget()
AuctionHouseFrame.CommoditiesSellList.shown = false
AuctionHouseFrame.ItemBuyFrame, AuctionHouseFrame.ItemSellFrame = widget(), widget()
AuctionHouseFrame.ItemBuyFrame.shown, AuctionHouseFrame.ItemSellFrame.shown = false, false
check(not watcher.shown, "idle until the auction house opens")
event("AUCTION_HOUSE_SHOW") tick()
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(not DisorderMarketMakerPanel, "a search with no item open shows nothing")

AuctionHouseFrame.CommoditiesBuyFrame.shown, buying = true, 2459
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
local panel = DisorderMarketMakerPanel
check(panel and panel.shown and panel.title.value == "Swiftness Potion", "the game's own window")
check(panel.first.value == "" and panel.last.value == "18s and up", "price labels; the first is today's front, written above")
local function shownBars()
	local n = 0
	for _, f in ipairs(fills) do if f.shown then n = n + 1 end end
	return n
end
check(shownBars() == 10, "a bar for each price up to where 75% of units are, 16s 20c; the rest in one")
check(fills[10].h == panel.plot.h * 0.12, "the and up bar is short, whatever it holds")
check(panel.frontTag.text.value == "13s 49c" and panel.centerTag.text.value == "13s 62c", "front and center prices")
panel.frontTag.scripts.OnEnter(panel.frontTag)
check(tip[1] == "Front" and tip[2]:find("^The cheapest price"), "hovering a price says what it is")
panel.frontTag.scripts.OnLeave(panel.frontTag)
check(#tip == 0 and not panel.hint.shown, "and leaving clears it; no hint without past days")
check(days[2459][today] == LISTS[2459][2], "the day's snapshot is the whole list")
check(trend[2459]["2026-12-08 17"] == "1349 1362 924", "the hour's front, center and total")
check(list[2459].seen == now and list[2459].look == "1349 1362 924", "looking puts it on the list")
-- Later looks: the same hour is replaced, another hour is added, and the day keeps its last.
local early = LISTS[2459][2]
LISTS[2459][2] = "1200x924" now = now + 1800 event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(trend[2459]["2026-12-08 17"] == "1200 1200 924", "the last look of an hour counts")
LISTS[2459][2] = early now = now + 3600 event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(trend[2459]["2026-12-08 18"] == "1349 1362 924" and trend[2459]["2026-12-08 17"] == "1200 1200 924", "each hour is kept")
check(days[2459][today] == early, "the day keeps its last look")
check(list[2459].seen == now, "another look starts the 30 days again")
-- Past fronts: each day before today by its last look, over the last 14 days.
check(not panel.pastFrontLine.shown and not panel.band.shown and not panel.pastFrontTag.shown, "no days before today, no past fronts")
check(panel.listed.value == "924 listed", "how many are listed")
-- The axis the panel should be on: Swiftness's bars up to edge, past prices from and to.
local function axisOf(edge, from, to) return ns.Axis(ns.Bars(rowsOf(2459), edge), from, to, panel.plot.w, 26) end
trend[2459]["2026-12-07 20"], trend[2459]["2026-12-07 09"] = "1300 1350 900", "1700 1700 1"
trend[2459]["2026-12-06 12"], trend[2459]["2026-11-20 12"] = "1400 1400 1", "1 1 1"
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
-- Bars up to the past center's high, 14s, and 5%; empty room on the left down to the past front, 13s.
local ax = axisOf(1620, 1300, 1400)
check(panel.pastFrontLine.shown and near(panel.pastFrontLine.point[4], -1), "the past front, 13s, cheaper than every bar: at the left end")
check(near(panel.frontLine.point[4], ax.x(1349) - 1) and near(ax.barX(1), 49 / ((1620 - 1349) / 8) * ax.slot), "today's bars after room for the 49c the front moved")
local past = ns.PastLevels(2459)
check(past.days == 2 and past.front.low == 1300 and past.front.high == 1400 and past.front.middle == 1300, "two days")
check(past.center.middle == 1350 and panel.pastCenterLine.shown and near(panel.pastCenterLine.point[4], ax.x(1350) + 1), "the past center")
check(panel.pastFrontTag.text.value == "13s" and panel.pastCenterTag.text.value == "13s 50c", "past prices under the plot")
check(panel.pastFrontTag.point[1] == "TOP" and panel.frontTag.point[1] == "BOTTOM", "past under, today's above")
panel.pastFrontTag.scripts.OnEnter(panel.pastFrontTag)
check(tip[1] == "Past front" and tip[2] == "The usual front over 2 earlier days. Ranged 13s to 14s.", tip[2])
panel.pastCenterTag.scripts.OnEnter(panel.pastCenterTag)
check(tip[2] == "The usual center over 2 earlier days. Ranged 13s 50c to 14s.", tip[2])
check(not panel.hint.shown, "no hint when the days disagree: pricier than one, cheaper than the other")
check(panel.listed.value == "924 listed, usually 1", panel.listed.value)
check(panel.band.shown and panel.band.point[4] == 0 and near(panel.band.w, ax.x(1400) + ax.slot / 2), "the band covers 13s to 14s")
trend[2459]["2026-12-06 12"] = nil
trend[2459]["2026-12-07 20"] = "1355 1355 1" -- between the 13s 50c and 13s 61c bars
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
ax = axisOf(1620, 1355, 1355)
check(near(panel.pastFrontLine.point[4], ax.x(1355) - 1) and ax.x(1355) > ax.barX(2) + ax.slot / 2 and ax.x(1355) < ax.barX(3), "a past front between two bars, in proportion")
trend[2459]["2026-12-07 20"] = "1350 1355 1" event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
panel.pastFrontTag.scripts.OnEnter(panel.pastFrontTag)
check(tip[2] == "The usual front from 1 earlier day.", tip[2])
check(near(panel.pastFrontLine.point[4], axisOf(1620, 1350, 1355).x(1350) - 1), "a past front listed today sits on its bar")
trend[2459]["2026-12-07 20"] = "1355 1355 1" event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(near(panel.band.point[4], ax.x(1355) - ax.slot / 2) and near(panel.band.w, ax.slot), "one price: the band is a bar wide")
for d = 1, 7 do trend[2459][("2026-12-%02d 10"):format(d)] = (d * 100) .. " 1 1" end
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
-- The 7th's looks, 7s, 13s 55c and 17s, make it 13s 55c, which today's 13s 49c isn't pricier than.
check(panel.hint.shown and panel.hint.text.value == "Good time to sell" and panel.hint.lit == 1, "the hint, 1 dot from 7 days")
panel.hint.scripts.OnEnter(panel.hint)
check(tip[1] == "Good time to sell" and tip[2] == "Pricier than 6 of 7 earlier days. 75% sure it's not just luck.", tip[2])
panel.hint.scripts.OnLeave(panel.hint)
for d = 25, 30 do trend[2459][("2026-11-%02d 10"):format(d)] = "50 1 1" end
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(panel.hint.lit == 2, "2 dots from 12 of 13 days")
panel.hint.scripts.OnEnter(panel.hint)
check(tip[2] == "Pricier than 12 of 13 earlier days. 86% sure it's not just luck.", tip[2])
panel.hint.scripts.OnLeave(panel.hint)
for d = 25, 30 do trend[2459][("2026-11-%02d 10"):format(d)] = nil end
past = ns.PastLevels(2459)
check(past.front.low == 200 and past.front.high == 600 and past.front.middle == 400 and past.days == 7, "from 5 days, the middle half, and the middle day")
for d = 1, 7 do trend[2459][("2026-12-%02d 10"):format(d)] = nil end
trend[2459]["2026-12-07 09"], trend[2459]["2026-12-07 20"], trend[2459]["2026-11-20 12"] = nil, nil, nil
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459) -- drawn again without the past days
local plot = panel.plot
local function point(x) cursor = x plot.scripts.OnUpdate(plot) return table.concat(tip, "|") end
check(point(5) == "", "nothing until the mouse is on the plot")
plot.scripts.OnEnter(plot)
check(point(0) == "13s 49c|51 listed|0 listed cheaper", "tooltip")
check(point(plot.w) == "18s to 30s 95c|102 listed|822 listed cheaper", "past the last bar, the last bar")
local x = axisOf(1620).x(1350)
check(point(x):find("^13s 50c|255"), "each price is its own bar")
event("COMMODITY_SEARCH_RESULTS_UPDATED", 2459)
check(point(x):find("^13s 50c|255"), "a refresh under the mouse keeps the tooltip")
plot.scripts.OnLeave(plot)
check(#tip == 0 and point(0) == "", "leaving the plot clears it")
plot.scripts.OnEnter(plot) point(0)
-- Auctionator's event bus, recording what's sent.
local sent = {}
Auctionator = { Selling = { Events = { PriceSelected = "price_selected" } }, EventBus = {
	RegisterSource = function(bus) return bus end, UnregisterSource = function(bus) return bus end,
	Fire = function(bus, _, name, prices, undercut) sent[#sent + 1] = { name, prices.buyout, undercut } return bus end,
} }
plot.scripts.OnMouseUp(plot, "LeftButton")
check(#sent == 0, "no price to fill in outside the Selling tab")
event("COMMODITY_SEARCH_RESULTS_UPDATED", 16766)
check(panel.title.value == "Swiftness Potion", "another item's search changes nothing")

AuctionHouseFrame.CommoditiesBuyFrame.shown = false tick()
check(not panel.shown and #tip == 0, "leaving the item hides it and the tooltip")
AuctionatorSellingFrame = widget()
local sale = {}
AuctionatorSellingFrame.SaleItemFrame = sale
local function sell(key, name)
	sale.itemInfo = { itemID = key.itemID, isCommodity = not name, itemLink = name and "|Hitem|h[" .. name .. "]|h" }
	sale.expectedItemKey = key
end
sell({ itemID = 16766 })
tick()
check(panel.shown and panel.title.value == "Undermine Clam Chowder" and shownBars() == 8, "Auctionator's Selling tab")
event("COMMODITY_SEARCH_RESULTS_UPDATED", 16766)
check(not days[16766] and not trend[16766], "an incomplete list isn't saved")
plot.scripts.OnMouseUp(plot, "LeftButton")
check(#sent == 0, "a click off the plot does nothing")
plot.scripts.OnEnter(plot) point(ns.Axis(ns.Bars(rowsOf(16766), 124 * 1.05), nil, nil, plot.w, 26).x(118))
plot.scripts.OnMouseUp(plot, "RightButton")
plot.scripts.OnMouseUp(plot, "LeftButton")
check(#sent == 1 and sent[1][1] == "price_selected" and sent[1][2] == 118 and sent[1][3] == true, "a click sends the bar's price")

-- Not commodities, in the Selling tab.
local bag, sash = { itemID = 14156, itemLevel = 45 }, { itemID = 7476, itemLevel = 0, itemSuffix = 0 }
sale.itemInfo = { itemID = 14156, itemLink = "|Hitem|h[Troll-hide Bag]|h" } tick()
check(not panel.shown, "nothing while the key is still the last item's")
sell(bag, "Troll-hide Bag") event("ITEM_SEARCH_RESULTS_UPDATED", bag)
check(panel.shown and panel.title.value == "Troll-hide Bag" and shownBars() == 3, "a bag is charted")
check(days["Troll-hide Bag"][today] == "40000x3 50000x8 54000x13", "and saved")
sell(sash, "Regal Sash of the Owl") event("ITEM_SEARCH_RESULTS_UPDATED", sash)
check(panel.title.value == "Regal Sash of the Owl" and shownBars() == 2, "gear: only your suffix, bid-only ones left out")
sell(sash, "Regal Sash of the Whale") tick()
check(panel.title.value == "Regal Sash of the Whale" and shownBars() == 1, "another suffix of the same item")
sell({ itemID = 5 }, "Nobody sells this") tick()
check(not panel.shown, "no listings, no panel")
-- And in the game's own pages.
AuctionatorSellingFrame.shown = false
AuctionHouseFrame.ItemBuyFrame.shown, AuctionHouseFrame.ItemBuyFrame.itemKey = true, bag tick()
check(panel.shown and panel.title.value == "Troll-hide Bag", "the game's buying page")
AuctionHouseFrame.ItemBuyFrame.shown = false
local sellPage = AuctionHouseFrame.ItemSellFrame
sellPage.shown, sellPage.listDisplayedItemKey, sellPage.itemLocation = true, sash, { link = "|Hitem|h[Regal Sash of the Owl]|h" } tick()
check(panel.title.value == "Regal Sash of the Owl" and shownBars() == 2, "the game's selling page")
sellPage.shown = false
-- Auctionator's Shopping tab.
AuctionatorBuyCommodityFrame, AuctionatorBuyItemFrame = widget(), widget()
AuctionatorBuyItemFrame.shown = false tick()
check(not panel.shown, "nothing before an item is picked")
AuctionatorBuyCommodityFrame.expectedItemID = 252452 event("COMMODITY_SEARCH_RESULTS_UPDATED", 252452)
check(panel.shown and panel.title.value == "Mystic Heavy Armor Kit" and list[252452], "shopping for a commodity, and onto the list")
local before = #sent
plot.scripts.OnEnter(plot) point(0) plot.scripts.OnMouseUp(plot, "LeftButton") plot.scripts.OnLeave(plot)
check(#sent == before, "no price to fill in when shopping")
AuctionatorBuyCommodityFrame.shown = false tick()
check(not panel.shown, "back to the results hides it")
AuctionatorBuyItemFrame.shown, AuctionatorBuyItemFrame.expectedItemKey = true, bag tick()
check(panel.shown and panel.title.value == "Troll-hide Bag", "shopping for anything else")
AuctionatorBuyItemFrame.shown, AuctionatorSellingFrame.shown = false, true
sell({ itemID = 1 }) tick()
check(panel.shown and shownBars() == 1, "fewer bars hide the rest")
check(panel.frontTag.shown and not panel.centerTag.shown and panel.first.value == "", "one price: shown once, and not again on the axis")
panel.frontTag.scripts.OnEnter(panel.frontTag)
check(tip[1] == "Front and center", "its hover says both")
panel.frontTag.scripts.OnLeave(panel.frontTag)
sell({ itemID = 5 }) tick()
local fx, cx = panel.frontTag.point[4], panel.centerTag.point[4]
check(panel.centerTag.shown and cx - fx >= panel.frontTag.w / 2 + panel.centerTag.w / 2 + 6, "prices on next bars: pushed apart")
check(fx - panel.frontTag.w / 2 >= 14 - 46, "and kept inside the panel")
sell({ itemID = 4 }) tick()
check(shownBars() == 101 and panel.last.value == "13s 3c and up", "the rest bar is labelled")
for _, f in ipairs(fills) do check(not f.shown or f.h <= plot.h, "no bar taller than the plot") end
event("AUCTION_HOUSE_CLOSED")
check(not panel.shown and not watcher.shown, "closes with the auction house")

-- A full scan: the same listings as the looks, plus what must be left out. Auctionator's bus hands it over.
frames = {}
local heard
Auctionator.FullScan = { Events = { ScanComplete = "replicate_scan_complete" } }
Auctionator.EventBus.Register = function(_, listener, names) heard = { listener, names[1] } end
assert(loadfile("Scan.lua"))("Disorder_MarketMaker", ns)
local scanner, login = frames[1], frames[2]
login.scripts.OnEvent(login, "PLAYER_LOGIN")
check(heard and heard[2] == "replicate_scan_complete", "listens for the full scan")
local scan = {}
local function add(itemID, name, price, count)
	scan[#scan + 1] = { itemLink = "|Hitem|h[" .. name .. "]|h", replicateInfo = { [3] = count, [10] = price * count, [17] = itemID } }
end
for _, row in ipairs(rowsOf(2459)) do -- in two listings each, as different sellers' would be
	add(2459, "Swiftness Potion", row.price, 1)
	if row.quantity > 1 then add(2459, "Swiftness Potion", row.price, row.quantity - 1) end
end
add(7476, "Regal Sash of the Owl", 2487, 1) add(7476, "Regal Sash of the Owl", 2520, 1) add(7476, "Regal Sash of the Owl", 2520, 1)
add(7476, "Regal Sash of the Eagle", 100, 1) -- a suffix never opened
add(2459, "Swiftness Potion", 0, 5) -- only a bid
for _ = 1, 5000 do add(777, "Something else", 5, 1) end
now = now + 7200
list[10].seen = now - 31 * 86400
local looked = list[2459].seen
heard[1]:ReceiveEvent(heard[2], scan)
local turns = 0
while scanner.shown and turns < 50 do scanner.scripts.OnUpdate(scanner) turns = turns + 1 end
check(turns == 3, "a big scan is spread over frames")
check(list[2459].scan == list[2459].look and list[2459].scanned == now, "the scan finds what the chart did")
check(trend[2459][os.date("%Y-%m-%d %H", now)] == "1349 1362 924", "and adds it to the trend")
check(days[2459][os.date("%Y-%m-%d", now)] == early, "and to the day, sellers at one price together")
check(list[2459].seen == looked, "a scan isn't a look")
check(list["Regal Sash of the Owl"].scan == "2487 2520 3", "gear by its own suffix")
check(not trend["Regal Sash of the Eagle"] and not trend[777], "nothing that isn't on the list")
check(not list[10], "expired items drop off before a scan")
-- A partial scan, under half the last one's listings, isn't saved.
local said
local realPrint = print
print = function(text) said = text end
now = now + 3600
heard[1]:ReceiveEvent(heard[2], { scan[1], scan[2], scan[3] })
print = realPrint
check(not scanner.shown and said and said:find("brought 3 listings, under half of the last one's " .. #scan), "a partial scan is refused")
check(not trend[2459][os.date("%Y-%m-%d %H", now)], "and nothing of it saved")
heard[1]:ReceiveEvent(heard[2], scan)
while scanner.shown do scanner.scripts.OnUpdate(scanner) end
check(trend[2459][os.date("%Y-%m-%d %H", now)], "a whole one after it is")
Auctionator = nil
login.scripts.OnEvent(login, "PLAYER_LOGIN") -- without Auctionator: no error

print(fails == 0 and "chart checks OK" or (fails .. " failed"))
os.exit(fails == 0 and 0 or 1)
