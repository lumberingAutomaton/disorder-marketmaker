-- Chart: the panel to the right of the auction window, shown while an item is open there: in Auctionator's Selling
-- or Shopping tab, or in the game's own buying and selling pages. It reads the results of the search that page made, and never
-- searches itself.

local _, ns = ...

local WIDTH, HEIGHT = 520, 284
local PLOT_X, PLOT_Y = 46, 52 -- the plot's bottom left corner in the panel
local PLOT_W, PLOT_H = WIDTH - PLOT_X - 16, HEIGHT - PLOT_Y - 64
local REST_W, REST_GAP = 26, 8 -- the "and up" bar at the right end, and the room before it
local REST_HEIGHT = 0.12 -- its height, against the plot's
local CHECK_EVERY = 0.1 -- seconds between looks at which item is open

local FRONT_COLOR, CENTER_COLOR = { 0.35, 0.8, 1 }, { 0.95, 0.5, 1 }
-- The same two, washed out, for where they've been on the days before.
local PAST_FRONT_COLOR, PAST_CENTER_COLOR = { 0.5, 0.62, 0.7 }, { 0.7, 0.58, 0.72 }
local GOLD, GREY, LIT = { 0.95, 0.75, 0.2 }, { 0.55, 0.55, 0.55 }, { 1, 1, 1 }
local BUY_COLOR, SELL_COLOR = { 0.3, 0.9, 0.3 }, { 1, 0.45, 0.3 }
local DOT_STEP = 9 -- from one of the hint's dots to the next
local TAG_GAP = 6
local PAST_CENTER_MARGIN = 0.05 -- how far over the highest center the chart's range runs -- least room between two prices on one row
local AXIS_ROW = 24 -- how far under the axis its end prices sit, below the past prices

local panel, current
local shown, axis, slot -- the bars drawn, where prices go along the plot, and how wide a bar's place is
local over, hovered -- whether the mouse is on the plot, and the bar (its number) whose tooltip is up
local fills = {}

local function sellingOpen()
	return AuctionatorSellingFrame and AuctionatorSellingFrame:IsVisible()
end

local function linkName(link)
	return link and link:match("%[(.-)%]")
end

local function keyText(itemKey)
	return table.concat({ itemKey.itemID, itemKey.itemLevel or 0, itemKey.itemSuffix or 0 }, ":")
end

-- What's open: id tells one from another. The game keeps commodities, which stack, apart from everything else: a commodity
-- has only an item ID; anything else has the key it was searched by. A search from a selling page brings every suffix of
-- the item, so name says which version is yours.
local function commodity(itemID)
	return itemID and { id = itemID, itemID = itemID }
end

local function other(itemKey, name)
	return { id = keyText(itemKey) .. (name or ""), itemID = itemKey.itemID, itemKey = itemKey, name = name }
end

-- The item open in one of the pages the chart covers. Auctionator's Cancelling tab also searches, one auction after
-- another; asking the pages rather than following the searches keeps those out.
local function openItem()
	local house = AuctionHouseFrame
	if not house or not house:IsShown() then
		return nil
	end
	if sellingOpen() then
		local sale = AuctionatorSellingFrame.SaleItemFrame
		local info, key = sale and sale.itemInfo, sale and sale.expectedItemKey
		-- Just after picking another item, the key is still the last one's.
		if not info or not key or info.itemID ~= key.itemID then
			return nil
		end
		return info.isCommodity and commodity(key.itemID) or other(key, linkName(info.itemLink))
	end
	-- Auctionator's Shopping tab, once a result is clicked: one page for commodities, one for the rest.
	if AuctionatorBuyCommodityFrame and AuctionatorBuyCommodityFrame:IsVisible() then
		return commodity(AuctionatorBuyCommodityFrame.expectedItemID)
	end
	if AuctionatorBuyItemFrame and AuctionatorBuyItemFrame:IsVisible() then
		local key = AuctionatorBuyItemFrame.expectedItemKey
		return key and other(key)
	end
	if house.CommoditiesBuyFrame:IsVisible() then
		return commodity(house.CommoditiesBuyFrame:GetItemID())
	end
	if house.CommoditiesSellList:IsVisible() then
		return commodity(house.CommoditiesSellList.itemID)
	end
	if house.ItemBuyFrame:IsVisible() and house.ItemBuyFrame.itemKey then
		return other(house.ItemBuyFrame.itemKey)
	end
	local sell = house.ItemSellFrame
	if sell:IsVisible() and sell.listDisplayedItemKey and sell.itemLocation and C_Item.DoesItemExist(sell.itemLocation) then
		return other(sell.listDisplayedItemKey, linkName(C_Item.GetItemLink(sell.itemLocation)))
	end
	return nil
end

-- The open item's listings, its name, and whether the list is whole. Ones with only a bid have no price to chart.
local function readRows(item)
	local rows, name = {}, item.name
	if not item.itemKey then
		for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(item.itemID) do
			local r = C_AuctionHouse.GetCommoditySearchResultInfo(item.itemID, i)
			if r then
				rows[#rows + 1] = { price = r.unitPrice, quantity = r.quantity }
			end
		end
		return rows, C_Item.GetItemNameByID(item.itemID), C_AuctionHouse.HasFullCommoditySearchResults(item.itemID)
	end
	for i = 1, C_AuctionHouse.GetNumItemSearchResults(item.itemKey) do
		local r = C_AuctionHouse.GetItemSearchResultInfo(item.itemKey, i)
		local rowName = r and linkName(r.itemLink)
		if r and r.buyoutAmount and (not item.name or rowName == item.name) then
			name = name or rowName
			rows[#rows + 1] = { price = r.buyoutAmount, quantity = r.quantity }
		end
	end
	return rows, name or C_Item.GetItemNameByID(item.itemID), C_AuctionHouse.HasFullItemSearchResults(item.itemKey)
end

local function colorFill(i)
	local color = i == hovered and LIT or shown[i].rest and GREY or GOLD
	fills[i]:SetColorTexture(color[1], color[2], color[3], 1)
end

local function showTooltip(bar)
	GameTooltip:SetOwner(panel.plot, "ANCHOR_RIGHT")
	local range = ns.Money(bar.low)
	if bar.high > bar.low then
		range = range .. " to " .. ns.Money(bar.high)
	end
	GameTooltip:SetText(range)
	GameTooltip:AddLine(bar.count .. " listed", 1, 1, 1)
	GameTooltip:AddLine(bar.cheaper .. " listed cheaper", 1, 1, 1)
	GameTooltip:Show()
end

-- The bar nearest the mouse: the bars are too thin to have to hit.
local function nearestBar()
	local x = GetCursorPosition() / panel.plot:GetEffectiveScale() - panel.plot:GetLeft()
	local best, bestGap
	for i = 1, #shown do
		local gap = math.abs(x - (shown[i].x + shown[i].w / 2))
		if not best or gap < bestGap then
			best, bestGap = i, gap
		end
	end
	return best
end

local function hover(i)
	if i == hovered then
		return
	end
	local old = hovered
	hovered = i
	if old then
		colorFill(old)
	end
	if i then
		colorFill(i)
		showTooltip(shown[i])
	else
		GameTooltip:Hide()
	end
end

-- A click fills in that bar's price in Auctionator's Selling tab, with the message its own price rows send; true applies
-- the undercut set in Auctionator. Posting is still up to you. Elsewhere there's no price to fill in.
local function pickPrice()
	local selling = Auctionator and Auctionator.Selling and Auctionator.Selling.Events
	if hovered and sellingOpen() and selling and selling.PriceSelected then
		Auctionator.EventBus
			:RegisterSource(panel.plot, "Disorder - Market Maker")
			:Fire(panel.plot, selling.PriceSelected, { buyout = shown[hovered].low }, true)
			:UnregisterSource(panel.plot)
	end
end

local function leave()
	if over then
		over = false
		hover(nil)
	end
end

local function getFill(i)
	if not fills[i] then
		fills[i] = panel.plot:CreateTexture(nil, "ARTWORK")
	end
	return fills[i]
end

-- A price, or the hint, that says what it is when hovered: a frame the size of its text, which takes the mouse.
local function showExplain(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:SetText(self.heading or self.text:GetText())
	GameTooltip:AddLine(self.explain, 1, 1, 1, true)
	GameTooltip:Show()
end

local function hideExplain()
	GameTooltip:Hide()
end

local function setTag(self, text, heading, explain)
	self.text:SetText(text)
	self.heading, self.explain = heading, explain
end

-- Fits the frame to its text and returns its width.
local function setTagSize(tagged)
	local width = (tagged.text:GetStringWidth() or 0) + 4
	tagged:SetSize(width, 14)
	return width
end

local function tag(color)
	local f = CreateFrame("Frame", nil, panel)
	f:EnableMouse(true)
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.text:SetPoint("CENTER")
	f.text:SetTextColor(color[1], color[2], color[3])
	f.Set = setTag
	f:SetScript("OnEnter", showExplain)
	f:SetScript("OnLeave", hideExplain)
	f:Hide()
	return f
end

local function build()
	panel = CreateFrame("Frame", "DisorderMarketMakerPanel", AuctionHouseFrame, "BackdropTemplate")
	panel:SetSize(WIDTH, HEIGHT)
	panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 6, 0)
	panel:EnableMouse(true)
	-- The same look as the other Disorder windows.
	panel:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
	})
	panel:SetBackdropColor(0.05, 0.05, 0.05, 1)
	panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	-- How many are listed, and usually were, at the top right; the name takes the rest of the line.
	panel.listed = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	panel.listed:SetPoint("TOPRIGHT", -14, -16)
	panel.title:SetPoint("TOPLEFT", 14, -12)
	panel.title:SetPoint("RIGHT", panel.listed, "LEFT", -12, 0)
	panel.title:SetJustifyH("LEFT")
	panel.title:SetWordWrap(false)

	panel.plot = CreateFrame("Frame", nil, panel)
	panel.plot:SetSize(PLOT_W, PLOT_H)
	panel.plot:SetPoint("BOTTOMLEFT", PLOT_X, PLOT_Y)
	panel.plot:EnableMouse(true)
	panel.plot:SetScript("OnEnter", function()
		over = true
	end)
	panel.plot:SetScript("OnUpdate", function()
		if over then
			hover(nearestBar())
		end
	end)
	panel.plot:SetScript("OnLeave", leave)
	panel.plot:SetScript("OnHide", leave)
	panel.plot:SetScript("OnMouseUp", function(_, button)
		if button == "LeftButton" then
			pickPrice()
		end
	end)

	-- Lines over the bars: today's front and center, and under them, washed out, where they've been on the days before.
	-- A strip under the axis over the past front's range.
	local function line(color, sublevel)
		local t = panel.plot:CreateTexture(nil, "OVERLAY", nil, sublevel)
		t:SetSize(2, PLOT_H + 5)
		t:SetColorTexture(color[1], color[2], color[3], 1)
		return t
	end
	panel.frontLine, panel.centerLine = line(FRONT_COLOR, 0), line(CENTER_COLOR, 0)
	panel.pastFrontLine, panel.pastCenterLine = line(PAST_FRONT_COLOR, -1), line(PAST_CENTER_COLOR, -1)
	panel.band = panel.plot:CreateTexture(nil, "OVERLAY")
	panel.band:SetColorTexture(PAST_FRONT_COLOR[1], PAST_FRONT_COLOR[2], PAST_FRONT_COLOR[3], 1)
	-- Each line's price, today's above the plot and the past ones under it; hovering one says what it is.
	panel.frontTag, panel.centerTag = tag(FRONT_COLOR), tag(CENTER_COLOR)
	panel.pastFrontTag, panel.pastCenterTag = tag(PAST_FRONT_COLOR), tag(PAST_CENTER_COLOR)
	panel.hint = tag(LIT)
	panel.hint:SetPoint("TOPLEFT", 14, -34)
	panel.hint.text:ClearAllPoints()
	panel.hint.text:SetPoint("LEFT", 2, 0)
	panel.hint.dots = {}
	for i = 1, 3 do
		local dot = panel.hint:CreateTexture(nil, "OVERLAY")
		dot:SetSize(6, 6)
		dot:SetPoint("LEFT", panel.hint.text, "RIGHT", 6 + (i - 1) * DOT_STEP, 0)
		panel.hint.dots[i] = dot
	end

	local function rule(y, alpha)
		local t = panel:CreateTexture(nil, "BORDER")
		t:SetColorTexture(1, 0.82, 0, alpha)
		t:SetSize(PLOT_W, 1)
		t:SetPoint("BOTTOMLEFT", PLOT_X, y)
	end
	rule(PLOT_Y - 1, 0.5)
	rule(PLOT_Y + PLOT_H, 0.15)
	local function label(point, x, y)
		local s = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		s:SetPoint(point, panel, "BOTTOMLEFT", x, y)
		return s
	end
	panel.most = label("RIGHT", PLOT_X - 6, PLOT_Y + PLOT_H)
	label("RIGHT", PLOT_X - 6, PLOT_Y):SetText("0")
	panel.first = label("TOPLEFT", PLOT_X, PLOT_Y - AXIS_ROW)
	panel.last = label("TOPRIGHT", PLOT_X, PLOT_Y - AXIS_ROW)
end

-- Prices on the axis, a row below the past prices: the cheapest listed, under its bar, and the priciest or "and up"
-- under the last.
local function drawLabels(bars)
	local n = #bars
	local rest = bars[n].rest and bars[n]
	panel.first:SetText(ns.Money(bars[1].low))
	panel.first:ClearAllPoints()
	panel.first:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", PLOT_X + bars[1].x, PLOT_Y - AXIS_ROW)
	local last = ""
	if rest then
		last = ns.Money(rest.low) .. " and up"
	elseif n > 1 then
		last = ns.Money(bars[n].high)
	end
	panel.last:SetText(last)
	panel.last:ClearAllPoints()
	-- Right edge at the end of the bars, unless that would run into the first.
	local right = math.max(bars[n].x + bars[n].w, bars[1].x + 150)
	panel.last:SetPoint("TOPRIGHT", panel, "BOTTOMLEFT", PLOT_X + math.min(PLOT_W, right), PLOT_Y - AXIS_ROW)
end

-- Where a price sits on the plot: on its bar, between two, or in the empty room where the market used to be.
local function priceX(price)
	return axis.x(price)
end

local function placeLine(line, price, nudge)
	line:ClearAllPoints()
	line:SetPoint("BOTTOM", panel.plot, "BOTTOMLEFT", priceX(price) + nudge, 0)
	line:Show()
end

-- Two prices, each centred on its line, above the plot or under it. The cheaper is always on the left; if they'd
-- touch, they're pushed apart around their middle; and kept inside the panel. The same price twice is shown once: a, as
-- both, which the caller has said in its hover.
local function placeTags(a, xa, b, xb, above)
	local same = a.text:GetText() == b.text:GetText()
	if same then
		b:Hide()
	end
	local wa, wb = setTagSize(a), same and 0 or setTagSize(b)
	local ca, cb = xa, same and xa or xb
	if not same and cb - wb / 2 < ca + wa / 2 + TAG_GAP then
		local middle = (xa + xb) / 2
		ca = middle - (wa + TAG_GAP + wb) / 2 + wa / 2
		cb = ca + wa / 2 + TAG_GAP + wb / 2
	end
	local minLeft, maxRight = 14 - PLOT_X, PLOT_W + 2
	local shift = math.max(0, minLeft - (ca - wa / 2)) + math.min(0, maxRight - (cb + wb / 2))
	for tagged, c in pairs(same and { [a] = ca + shift } or { [a] = ca + shift, [b] = cb + shift }) do
		tagged:ClearAllPoints()
		if above then
			tagged:SetPoint("BOTTOM", panel.plot, "TOPLEFT", c, 3)
		else
			tagged:SetPoint("TOP", panel.plot, "BOTTOMLEFT", c, -8)
		end
		tagged:Show()
	end
end

local function range(low, high)
	return low == high and ns.Money(low) or ns.Money(low) .. " to " .. ns.Money(high)
end

local function overDays(days)
	return days == 1 and "from 1 earlier day" or "over " .. days .. " earlier days"
end

-- The strip runs from the first bar at or above the front's low to the last at or below its high. A range that falls
-- between two listed prices is a short mark where it would be.
-- How sure the hint is, in dots: one is a hunch from a few days, three about two weeks of days agreeing.
local function dotsFor(sure)
	return sure >= 0.92 and 3 or sure >= 0.85 and 2 or 1
end

-- "Cheaper than all 6 earlier days. 86% sure it's not just luck."
local function hintReason(hint, sure, k, n)
	local than = (hint == "buy" and "Cheaper" or "Pricier") .. " than "
	if k == n then
		than = than .. (n == 2 and "both earlier days" or "all " .. n .. " earlier days")
	else
		than = than .. k .. " of " .. n .. " earlier days"
	end
	return than .. ". " .. math.floor(sure * 100 + 0.5) .. "% sure it's not just luck."
end

local function drawHint(front, past)
	local hint, sure, k, n
	if past then
		hint, sure, k, n = ns.BuyOrSell(front, past)
	end
	if not hint then
		panel.hint:Hide()
		return
	end
	local text = hint == "buy" and "Good time to buy" or "Good time to sell"
	panel.hint:Set(text, text, hintReason(hint, sure, k, n))
	local color = hint == "buy" and BUY_COLOR or SELL_COLOR
	panel.hint.text:SetTextColor(color[1], color[2], color[3])
	local lit = dotsFor(sure)
	for i, dot in ipairs(panel.hint.dots) do
		if i <= lit then
			dot:SetColorTexture(color[1], color[2], color[3], 1)
		else
			dot:SetColorTexture(GREY[1], GREY[2], GREY[3], 0.4)
		end
	end
	panel.hint.lit = lit
	panel.hint:SetSize(setTagSize(panel.hint) + 4 + #panel.hint.dots * DOT_STEP, 14) -- the dots take the mouse too
	panel.hint:Show()
end

local FRONT_EXPLAIN = "The cheapest price once the cheapest 5% of listings are skipped, so a few stray cheap ones don't count."
local CENTER_EXPLAIN = "Half of all listed are cheaper than this."

local function drawPast(past, front, center, listed)
	if front == center then
		panel.frontTag:Set(ns.Money(front), "Front and center", "Both are this price. Front: " .. FRONT_EXPLAIN:lower()
			.. " Center: " .. CENTER_EXPLAIN:lower())
	else
		panel.frontTag:Set(ns.Money(front), "Front", FRONT_EXPLAIN)
	end
	panel.centerTag:Set(ns.Money(center), "Center", CENTER_EXPLAIN)
	placeTags(panel.frontTag, priceX(front), panel.centerTag, priceX(center), true)
	-- The axis's first price is often today's front, already written above.
	if panel.first:GetText() == ns.Money(front) then
		panel.first:SetText("")
	end
	panel.listed:SetText(listed .. " listed" .. (past and ", usually " .. past.listed.middle or ""))
	drawHint(front, past)
	if not past then
		for _, hidden in ipairs({ panel.pastFrontLine, panel.pastCenterLine, panel.band, panel.pastFrontTag, panel.pastCenterTag }) do
			hidden:Hide()
		end
		return
	end
	placeLine(panel.pastFrontLine, past.front.middle, -1)
	placeLine(panel.pastCenterLine, past.center.middle, 1)
	local function explain(name, levels)
		local text = "The usual " .. name .. " " .. overDays(past.days) .. "."
		if levels.high > levels.low then
			text = text .. (past.days >= 5 and " Mostly " or " Ranged ") .. range(levels.low, levels.high) .. "."
		end
		return text
	end
	if past.front.middle == past.center.middle then
		panel.pastFrontTag:Set(ns.Money(past.front.middle), "Past front and center",
			explain("front", past.front) .. " " .. explain("center", past.center))
	else
		panel.pastFrontTag:Set(ns.Money(past.front.middle), "Past front", explain("front", past.front))
	end
	panel.pastCenterTag:Set(ns.Money(past.center.middle), "Past center", explain("center", past.center))
	placeTags(panel.pastFrontTag, priceX(past.front.middle), panel.pastCenterTag, priceX(past.center.middle), false)
	local left = math.max(0, priceX(past.front.low) - slot / 2)
	local right = priceX(past.front.high) + slot / 2
	panel.band:ClearAllPoints()
	panel.band:SetPoint("TOPLEFT", panel.plot, "BOTTOMLEFT", left, -3)
	panel.band:SetSize(math.max(2, right - left), 3)
	panel.band:Show()
end

-- fresh: the results have just come in. That's a look, and puts the item on the list; only a whole list of prices is saved.
local function draw(fresh)
	local rows, name, full = {}, nil, nil
	if current then
		rows, name, full = readRows(current)
	end
	local key = current and (current.itemKey and name or current.itemID)
	if fresh and key then
		ns.Look(key, current.itemID, name)
	end
	-- The chart covers the market's range: today's listings up to the highest center, today's or the earlier days', and a
	-- little over, one packed bar per price; pricier ones share the last bar. Past prices outside today's get empty room
	-- in proportion: it's where the market used to be.
	table.sort(rows, function(a, b)
		return a.price < b.price
	end)
	local front, center, bulk = ns.Levels(rows)
	local past = key and ns.PastLevels(key)
	-- To the highest center and a little over, or to where three quarters of the units are, if that's further: a market
	-- priced within pennies, like Mageweave, would otherwise lose half its stock to the last bar.
	local edge = center and math.max(math.max(center, past and past.center.high or 0) * (1 + PAST_CENTER_MARGIN), bulk)
	local bars = ns.Bars(rows, edge)
	if not bars then
		if panel then
			panel:Hide()
		end
		return
	end
	if not panel then
		build()
	end
	panel.title:SetText(name or "")
	local most = 0
	for _, bar in ipairs(bars) do
		if not bar.rest then -- many prices in one: it could dwarf the others, so it's cut off at the top instead
			most = math.max(most, bar.count)
		end
	end
	panel.most:SetText(most)
	hover(nil)
	shown = bars
	axis = ns.Axis(bars, past and past.front.low, past and math.max(past.front.high, past.center.middle), PLOT_W, REST_W)
	slot = axis.slot
	for i, bar in ipairs(bars) do
		if bar.rest then
			bar.x, bar.w = PLOT_W - REST_W + REST_GAP, REST_W - REST_GAP
		else
			bar.x, bar.w = axis.barX(i), math.max(1, slot - 1)
		end
		local fill = getFill(i)
		fill:ClearAllPoints()
		fill:SetPoint("BOTTOMLEFT", bar.x, 0)
		-- Even one listing shows. The "and up" bar isn't on the scale, so it's always short; its hover has the count.
		local height = bar.rest and PLOT_H * REST_HEIGHT or math.max(2, PLOT_H * math.min(1, bar.count / most))
		fill:SetSize(bar.w, height)
		fill:Show()
		colorFill(i)
	end
	for i = #bars + 1, #fills do
		fills[i]:Hide()
	end
	drawLabels(bars)
	placeLine(panel.frontLine, front, -1)
	placeLine(panel.centerLine, center, 1)
	local listed = 0
	for _, row in ipairs(rows) do
		listed = listed + row.quantity
	end
	drawPast(past, front, center, listed)
	if fresh and full and key then
		Disorder_MarketMakerDB.list[key].look = ns.SaveSnapshot(key, rows, front, center)
	end
	panel:Show() -- with the mouse on the plot, its OnUpdate brings the tooltip back
end

local function look()
	local item = openItem()
	if (item and item.id) ~= (current and current.id) then
		current = item
		draw()
	end
end

-- Runs only while the auction house is open.
local watcher = CreateFrame("Frame")
watcher:Hide()
local since = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
	since = since + elapsed
	if since >= CHECK_EVERY then
		since = 0
		look()
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("COMMODITY_SEARCH_RESULTS_ADDED")
events:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("ITEM_SEARCH_RESULTS_ADDED")
events:SetScript("OnEvent", function(_, event, searched)
	if event == "AUCTION_HOUSE_SHOW" then
		watcher:Show()
	elseif event == "AUCTION_HOUSE_CLOSED" then
		watcher:Hide()
		current = nil
		draw()
	else
		look()
		-- A commodity's results come with its item ID, anything else's with the key searched by.
		local mine
		if current and type(searched) == "table" then
			mine = current.itemKey and keyText(current.itemKey) == keyText(searched)
		elseif current then
			mine = not current.itemKey and current.itemID == searched
		end
		if mine then
			draw(true)
		end
	end
end)
