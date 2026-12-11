-- Scan: when Auctionator finishes a full scan of every listing (its replicate mode), saves the front, center and number
-- listed of each item on the list. Auctionator hands the listings to anyone listening on its event bus, which is internal,
-- not its public API. Its summary scan has only the cheapest price, and is left alone.

local _, ns = ...

local PER_FRAME = 2000 -- listings read per frame, so a big scan doesn't freeze the game
-- A scan with under this share of the last one's listings came back partial, and isn't saved: one on 2026-12-09 had cut
-- every item, Superior Healing Potion from 1583 listed to 1. The last one counts for a few days; after that, any.
local PARTIAL, LAST_SCAN_DAYS = 0.5, 3

-- A listing is { replicateInfo, itemLink }; in replicateInfo, 3 is how many, 10 the buyout for all of them, 17 the item ID.
local COUNT, BUYOUT, ITEM_ID = 3, 10, 17

local worker = CreateFrame("Frame")
worker:Hide()

local listings, position, found, followed

local function read(listing)
	local info = listing.replicateInfo
	local itemID = info and info[ITEM_ID]
	local entry = itemID and followed[itemID]
	if not entry then
		return
	end
	local count, buyout = info[COUNT] or 0, info[BUYOUT] or 0
	if count <= 0 or buyout <= 0 then -- only a bid
		return
	end
	-- Commodities are on the list by ID, anything else by the name in its link.
	local list = Disorder_MarketMakerDB.list
	local item = list[itemID] and itemID or listing.itemLink and listing.itemLink:match("%[(.-)%]")
	if item and list[item] then
		local price = math.floor(buyout / count)
		found[item] = found[item] or {}
		found[item][price] = (found[item][price] or 0) + count
	end
end

local function finish()
	local list = Disorder_MarketMakerDB.list
	for item, prices in pairs(found) do
		local rows = {}
		for price, quantity in pairs(prices) do
			rows[#rows + 1] = { price = price, quantity = quantity }
		end
		table.sort(rows, function(a, b)
			return a.price < b.price
		end)
		local front, center = ns.Levels(rows)
		if list[item] then
			list[item].scan = ns.SaveSnapshot(item, rows, front, center)
			list[item].scanned = time()
		end
	end
	listings, found, followed = nil, nil, nil
end

worker:SetScript("OnUpdate", function(self)
	local last = math.min(position + PER_FRAME, #listings)
	for i = position + 1, last do
		read(listings[i])
	end
	position = last
	if position == #listings then
		self:Hide()
		finish()
	end
end)

local listener = {}

function listener:ReceiveEvent(_, scanData)
	if type(scanData) ~= "table" then
		return
	end
	local db, now = Disorder_MarketMakerDB, time()
	local last = db.lastScan
	if last and now - last.when < LAST_SCAN_DAYS * 86400 and #scanData < last.listings * PARTIAL then
		print("Disorder - Market Maker: the full scan brought " .. #scanData .. " listings, under half of the last one's "
			.. last.listings .. ", so it wasn't saved.")
		return
	end
	db.lastScan = { listings = #scanData, when = now }
	ns.DropOldItems()
	listings, position, found, followed = scanData, 0, {}, {}
	for _, entry in pairs(Disorder_MarketMakerDB.list) do
		followed[entry.itemID] = true
	end
	worker:Show()
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
	local scan = Auctionator and Auctionator.FullScan and Auctionator.FullScan.Events
	if scan and scan.ScanComplete and Auctionator.EventBus then
		Auctionator.EventBus:Register(listener, { scan.ScanComplete })
	end
end)
