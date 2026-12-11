-- Bars: turns a commodity's listings, a price and how many at it, into the chart's bars. No game calls.

local _, ns = ...

local MAX_BARS = 100
local MAX_EMPTY = 1 -- the widest an empty stretch gets, against the bars' width
local REST_GAP = 8 -- room before the "and up" bar
-- The front of the market is the cheapest price once this share of all units is skipped: a few stray cheap ones aren't
-- the market.
local FRONT = 0.05
local BULK = 0.75

function ns.Money(copper)
	local gold = math.floor(copper / 10000)
	local silver = math.floor(copper / 100) % 100
	local rest = copper % 100
	local parts = {}
	if gold > 0 then
		parts[#parts + 1] = gold .. "g"
	end
	if silver > 0 then
		parts[#parts + 1] = silver .. "s"
	end
	if rest > 0 or #parts == 0 then
		parts[#parts + 1] = rest .. "c"
	end
	return table.concat(parts, " ")
end

-- rows: { price, quantity } in any order. Returns the bars, cheapest first, or nil with no rows: one for each price that
-- has listings, so every bar is an exact price and today's market is packed tight. Prices over edge, the end of the
-- market's range, and any past MAX_BARS share one last bar, with rest = true. Each has low and high (the same but for the
-- last one), count, and cheaper, how many are listed below it.
function ns.Bars(rows, edge)
	if #rows == 0 then
		return nil
	end
	table.sort(rows, function(a, b)
		return a.price < b.price
	end)
	local bars = {}
	local total = 0
	for _, row in ipairs(rows) do
		local bar = bars[#bars]
		if not bar or (row.price > bar.high and not bar.rest) then
			bar = { low = row.price, count = 0, cheaper = total, rest = #bars == MAX_BARS or (edge and row.price > edge) or false }
			bars[#bars + 1] = bar
		end
		bar.high = row.price
		bar.count = bar.count + row.quantity
		total = total + row.quantity
	end
	return bars
end

-- Where things go along the plot, width wide, the "and up" bar taking restWidth at the right. Today's bars are packed,
-- one place each. Past prices outside them, down to from or up to to, get empty room at the rate the bars climb: if they
-- go up 1g a bar, a past price 20g under the cheapest is 20 places to its left. Each empty stretch is at most as wide as
-- the bars, so a huge jump can't squeeze them; broken says one was cut. Returns { slot, x(price), barX(i), broken }.
function ns.Axis(bars, from, to, width, restWidth)
	local n = #bars
	local rest = bars[n].rest
	if rest then
		n = n - 1
	end
	local cheapest, priciest = bars[1].low, bars[math.max(1, n)].high
	local rate = n > 1 and (priciest - cheapest) / (n - 1) or 0
	if rate <= 0 then
		rate = math.max(1, cheapest * 0.01) -- one price: a step of 1%
	end
	local function room(gap)
		return math.min(gap / rate, math.max(n, 1) * MAX_EMPTY)
	end
	local left = from and from < cheapest and room(cheapest - from) or 0
	local right = to and to > priciest and room(to - priciest) or 0
	local slot = (width - (rest and restWidth or 0)) / (left + math.max(n, 1) + right)
	local axis = { slot = slot, broken = (left > 0 and left < (cheapest - from) / rate - 1e-9)
		or (right > 0 and right < (to - priciest) / rate - 1e-9) }
	local start = left * slot -- where the first bar's place begins
	function axis.barX(i)
		return start + (i - 1) * slot
	end
	function axis.x(price)
		if price < cheapest then -- in the empty room on the left: from at 0, the cheapest at its bar's middle
			local share = (cheapest - price) / (cheapest - from)
			return math.max(0, (start + slot / 2) * (1 - math.min(1, share)))
		end
		for i = 1, n do
			local bar = bars[i]
			if price <= bar.high then
				if price >= bar.low then
					return start + (i - 0.5) * slot
				end
				-- Between this bar and the one before: in proportion, from that one's middle to this one's.
				local before = bars[i - 1].high
				return start + (i - 1.5 + (price - before) / (bar.low - before)) * slot
			end
		end
		local barsEnd = start + n * slot
		if rest and price >= bars[#bars].low then
			return width - (restWidth - REST_GAP) / 2
		end
		if right > 0 then -- in the empty room on the right, to at its end
			local share = (price - priciest) / (to - priciest)
			return barsEnd - slot / 2 + (right * slot + slot / 2) * math.min(1, share)
		end
		return barsEnd
	end
	return axis
end

-- The price of the unit that far along, cheapest first. rows as Bars leaves them: sorted.
local function priceAt(rows, units)
	local seen = 0
	for _, row in ipairs(rows) do
		seen = seen + row.quantity
		if seen >= units then
			return row.price
		end
	end
end

-- The front of the market, and its center: the price of the middle unit (the median), which far-off prices can't drag.
-- Third, the price BULK of all units are at or under, where the chart can end and still show most of the stock.
function ns.Levels(rows)
	local total = 0
	for _, row in ipairs(rows) do
		total = total + row.quantity
	end
	return priceAt(rows, math.floor(total * FRONT) + 1), priceAt(rows, total / 2), priceAt(rows, total * BULK)
end
