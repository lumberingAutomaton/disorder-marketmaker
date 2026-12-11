-- The list: the items Market Maker follows. Opening an item puts it on for 30 days, and each look starts the 30 days again.
-- A full scan updates everything on it (Scan.lua). What was saved about an item stays after it drops off.
-- Disorder_MarketMakerDB.list[item] = { name, itemID, seen = when you last looked, look = what you saw then,
-- scanned = when it was last in a scan, scan = what that found }. look and scan are written as in the trend, side by side
-- so they can be compared. item is as in Snapshots.lua.

local ADDON, ns = ...

local KEEP = 30 * 86400

function ns.Look(item, itemID, name)
	local list = Disorder_MarketMakerDB.list
	list[item] = list[item] or {}
	list[item].itemID = itemID
	list[item].name = name
	list[item].seen = time()
end

function ns.DropOldItems()
	local list = Disorder_MarketMakerDB.list
	for item, entry in pairs(list) do
		if time() - entry.seen > KEEP then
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
		Disorder_MarketMakerDB.list = Disorder_MarketMakerDB.list or {}
		ns.DropOldItems()
	end
end)
