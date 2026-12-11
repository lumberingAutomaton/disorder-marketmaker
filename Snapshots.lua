-- Snapshots: what each item you open, or a full scan finds for the list, looked like, for seeing how its market moves. Two kinds, in
-- Disorder_MarketMakerDB, each keeping the last look of its hour or day:
--   trend[item]["2026-12-08 17"] = "1349 1362 924": front, center and how many were listed, by the hour, for a year.
--   days[item]["2026-12-08"] = "1349x51 1350x255": the whole list, price and how many, by the day, for 30 days, so front and
--   center can be worked out differently later.
-- Prices are in copper. item is the item ID for a commodity; for anything else the name, which tells suffixes apart.

local ADDON, ns = ...

local KEEP_TREND, KEEP_DAYS = 365, 30
-- Past fronts: the days looked back over, and from how many days on only their middle half counts, so one odd day no
-- longer stretches the range.
local PAST_DAYS, MIDDLE_FROM = 14, 5
-- The buy or sell hint: how far today's front must be from a day's to count as cheaper or pricier, and how sure it must be
-- to show: 2 / 3 is cheaper or pricier than both of 2 earlier days.
local HINT_MARGIN, HINT_SURE = 0.03, 2 / 3 - 1e-9

local function put(list, item, when, value)
	list[item] = list[item] or {}
	list[item][when] = value
end

function ns.SaveSnapshot(item, rows, front, center)
	local list, total = {}, 0
	for i, row in ipairs(rows) do
		list[i] = row.price .. "x" .. row.quantity
		total = total + row.quantity
	end
	local db, now = Disorder_MarketMakerDB, time()
	local summary = front .. " " .. center .. " " .. total
	put(db.trend, item, date("%Y-%m-%d %H", now), summary)
	put(db.days, item, date("%Y-%m-%d", now), table.concat(list, " "))
	return summary
end

-- The middle of some numbers; with an even count, the lower of the two middle ones: a value there really was.
local function middle(values)
	table.sort(values)
	return values[math.floor((#values + 1) / 2)]
end

-- Where a price has been, from one per day: lowest to highest, or the middle half once there are enough days, and the
-- middle day's. Keeps the days' own values too, for the hint.
local function spread(values)
	local past = { middle = middle(values), days = values }
	local n = #values
	if n < MIDDLE_FROM then
		past.low, past.high = values[1], values[n]
	else
		past.low, past.high = values[math.floor((n - 1) / 4) + 1], values[math.ceil((n - 1) * 3 / 4) + 1]
	end
	return past
end

-- Where the item's front, center and how many were listed have been on the days before today. Each day counts once, as
-- the middle of its looks, so one odd look can't stand for the whole day. Returns { front, center, listed, days }, the
-- first three each { low, high, middle, days = the day values, sorted }; nil with no days.
function ns.PastLevels(item)
	local looks = Disorder_MarketMakerDB.trend[item]
	if not looks then
		return nil
	end
	local now = time()
	local today, oldest = date("%Y-%m-%d", now), date("%Y-%m-%d", now - PAST_DAYS * 86400)
	local byDay = {} -- day: its looks' fronts, centers and totals
	for when, summary in pairs(looks) do
		local day = when:sub(1, 10)
		if day < today and day >= oldest then
			local front, center, total = summary:match("^(%d+) (%d+) (%d+)")
			local d = byDay[day] or { {}, {}, {} }
			byDay[day] = d
			table.insert(d[1], tonumber(front))
			table.insert(d[2], tonumber(center))
			table.insert(d[3], tonumber(total))
		end
	end
	local fronts, centers, listed = {}, {}, {}
	for _, d in pairs(byDay) do
		local n = #fronts + 1
		fronts[n], centers[n], listed[n] = middle(d[1]), middle(d[2]), middle(d[3])
	end
	if #fronts == 0 then
		return nil
	end
	return { front = spread(fronts), center = spread(centers), listed = spread(listed), days = #fronts }
end

-- Whether today's front makes it a good time to buy or to sell, and how sure that is. It counts the earlier days today's
-- front is cheaper than, or pricier than, each by more than the margin. Cheaper than k of n days by luck alone is about as
-- likely as 1 in n + 1 for each, so k / (n + 1) is how sure: all 2 days, 67%; all 6, 86%; 9 of 10, 82%. Returns "buy" or
-- "sell", that share, k and n; nil under HINT_SURE.
function ns.BuyOrSell(front, past)
	local days = past.front.days
	local n, cheaper, pricier = #days, 0, 0
	for _, dayFront in ipairs(days) do
		if front < dayFront * (1 - HINT_MARGIN) then
			cheaper = cheaper + 1
		elseif front > dayFront * (1 + HINT_MARGIN) then
			pricier = pricier + 1
		end
	end
	local k = math.max(cheaper, pricier)
	local sure = k / (n + 1)
	if sure < HINT_SURE then
		return nil
	end
	return cheaper > pricier and "buy" or "sell", sure, k, n
end

-- Dates are written so that earlier ones sort first as text.
local function prune(list, keepDays)
	local oldest = date("%Y-%m-%d", time() - keepDays * 86400)
	for item, looks in pairs(list) do
		for when in pairs(looks) do
			if when < oldest then
				looks[when] = nil
			end
		end
		if not next(looks) then
			list[item] = nil
		end
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
	if name == ADDON then
		self:UnregisterEvent("ADDON_LOADED")
		Disorder_MarketMakerDB = Disorder_MarketMakerDB or {}
		local db = Disorder_MarketMakerDB
		db.probe = nil -- left by version 0.1.0
		db.trend = db.trend or {}
		db.days = db.days or {}
		prune(db.trend, KEEP_TREND)
		prune(db.days, KEEP_DAYS)
		-- One-off: the partial full scan of 2026-12-09 at 7 pm, saved before Scan.lua checked. Remove once it has run.
		if not db.partialScanRemoved then
			for item, looks in pairs(db.trend) do
				if looks["2026-12-09 19"] then
					looks["2026-12-09 19"] = nil
					if db.days[item] then
						db.days[item]["2026-12-09"] = nil -- the day's last look was that scan
					end
				end
			end
			db.partialScanRemoved = true
		end
	end
end)
