# Disorder - Market Maker: notes

## The idea (user, 2026-12-08)

- Commodities: a histogram, price buckets across, how many are listed up. The price table hides walls and gaps: a row of
  3 looks like a row of 255.
- Click to set the auction's price, if you have the item.
- Gear too: of 50 of one sword, how many are of the Falcon, and where is the market price for those?
- Separate from IOU, which looks back at spending. Auctionator keeps searching, posting, undercutting and history.

Proposed, not yet settled: gear as a row per suffix with a dot per listing; saved snapshots later, for hints of demand.
Listings are supply and asking prices, not sales.

## How it works

- `Bars.lua`: listings to bars, no game calls. One bar for each price that has listings, up to the cheapest 100; only past
  that do the priciest share a grey "and up" bar, which doesn't set the scale. Empty prices take no room, so distance along
  the chart isn't distance in price. Before (2026-12-08) it had equal price buckets, empty ones included: one far-off
  wall made all of them coarser (user: count filled ones, fill the 100, cut the top end).
- `Chart.lua`: the panel, right of `AuctionHouseFrame`. Ten times a second while the auction house is open it asks the
  pages which commodity is open: Auctionator's Selling tab (`AuctionatorSellingFrame.SaleItemFrame.expectedItemKey`,
  internal), or the game's `CommoditiesBuyFrame` and `CommoditiesSellList`. It redraws when that changes or its results
  arrive. It doesn't follow searches themselves: Auctionator's Cancelling tab searches one auction after another.
- Not only commodities (v0.3.1): a Troll-hide Bag isn't one, so its listings come from the item search
  (`GetItemSearchResultInfo`, buyoutAmount). Gear too, only the version that's yours, matched by name: a selling page's
  search brings every suffix. The game's pages: `ItemBuyFrame.itemKey`, `ItemSellFrame.listDisplayedItemKey`.
- Auctionator's Shopping tab (v0.4.1; left out at first, then the user asked: they build lists there of what to check): the
  pages a clicked result opens, `AuctionatorBuyCommodityFrame.expectedItemID` and `AuctionatorBuyItemFrame.expectedItemKey`.
- Hovering snaps to the nearest bar, and lights it. The tooltip: its price, how many, and how many are listed cheaper.
- Front and center (v0.3.0): a line on the chart and a price under the name for each. The front is the cheapest price once
  5% of all units are skipped, so a few strays aren't the market: where to price. The center is the median unit's price:
  what the market is. Why: Mageweave, 36 at 2s 52c and 15 at 5s 12c, then thousands from 5s 96c with 6,752 at 6s 10c;
  Auctionator filled in 2s 52c. The user pictured it more as the areas where the mass of the market lives, and said to
  go with this first and change it if it doesn't work (2026-12-08).
- Clicking the chart in Auctionator's Selling tab fills in the lit bar's price, as clicking Auctionator's own row does, its
  undercut setting included. Anywhere else a click does nothing.
- `List.lua`: the Market Maker list (user, 2026-12-08). Opening an item puts it on for 30 days, and each look starts the 30
  days again, not adding up; without a look it drops off. What was saved about it stays. No window for it yet.
- `Scan.lua`: after Auctionator's full scan in replicate mode, the front, center and number listed of everything on the list,
  2,000 listings a frame. A scan isn't a look: it doesn't extend the 30 days. From `Auctionator.EventBus`, event
  `Auctionator.FullScan.Events.ScanComplete`, with every listing: `replicateInfo` (3 count, 10 buyout for all, 17 item ID) and
  `itemLink`. The user has replicate mode on (`replicate_scan_3`), and its last scan ran 2026-12-07 16:52. Auctionator allows
  one every 15 minutes. Seen working 2026-12-08: commodities are in it, and five items looked at about two minutes before
  matched: front within 4%, center within 6%. Its own history keeps only the cheapest price and the total per day, so past scans can't give a front
  or center.
- `Snapshots.lua`: every item opened or scanned. `trend`: front, center and how many listed, the last look of each hour, for a year
  (user, 2026-12-08: store only those and build trends). `days`: the whole list, the last look of each day, for 30 days, in
  case front and center are worked out differently. All characters share them; a character on another
  faction or realm would mix markets.
- Past front and center (v0.5.0, user 2026-12-09: a range is more honest than one number, even with daily scans):
  `ns.PastLevels` takes each day before today by its last look, over 14 days. Up to 4 days, lowest to highest; from 5,
  the middle half, as lowest to highest only widens with more days. Today is left out so the front isn't compared with
  itself. Drawn as a line each at the middle day's front and center, in washed-out versions of today's blue and purple
  (the user's choice), under today's lines, and a faint band behind the bars over the front's range; a range between
  two listed prices is a thin line. The first try was text, "Past fronts 75g to 82g, 3 days", then one grey line; the
  user asked for lines instead of text, so the number of days (the confidence figure) isn't shown anywhere now.
  v0.6.0, from the user's screenshots 2026-12-09: the bars aren't spaced by price, so a line far off can be a small
  change. A second row in the faded colours gives the past prices and how far today's is from them ("Past front 2s 79c,
  12% lower now"); front and center sit in fixed columns as that row is wider. The band behind the bars was hidden by
  them, so the front's range is a 3-pixel strip under the axis instead. Top right: "220 listed, usually 730", the middle
  day's total, as a bought-out market (Swiftness, 957 to 211 in a day) doesn't show in prices alone.
  v0.7.0, the user's layout 2026-12-09: today's prices above the plot, each centred on its line; the bars; the past
  prices under the plot on theirs; the axis keeps only its two ends, a row lower. No "Front"/"Center" words, and no
  percentages: hovering a price explains it, and the past ones' hover gives the number of days and the range. Two prices
  that would touch are pushed apart around their middle. The hint, "Good time to buy" (green) or "Good time to sell"
  (orange-red), under the name, from 3 earlier days, when today's front is outside the past front's range by more than
  3%; hovering it gives the reason. Buy and sell first, to see how it goes (user).
  v0.8.0, the user 2026-12-10: confidence that grows with more days and better math. Each earlier day counts once, as
  the middle of its looks (one 7 pm look with 33 Swiftness listed had stood for a whole day). The hint counts the
  earlier days today's front is cheaper or pricier than, by over 3% each: k of n, sure = k / (n + 1), the chance of
  that by luck alone being about 1 in n + 1. Shown from 67% (both of 2 days), with dots: 1 under 85%, 2 to 92%, 3 from
  92% (all of 11 days). Its hover: "Cheaper than all 6 earlier days. 86% sure it's not just luck." More scans in one
  day make that day's value better but not the confidence: they're the same day's market. A price written twice
  (front and center the same, or today's front and the axis's first) is shown once. "Pricier", not "dearer" (user).
- v0.9.0, the user 2026-12-10, "cramped" screenshots: most of the width went to a long tail nobody buys (Superior
  Healing Potion's market in the left 15%). The chart now runs from the cheapest listing to the highest center, today's
  or the earlier days' (their range's high), plus 5%; the rest share the last bar. A "back" mirroring the front (95% of
  units) was tried on the day's listings and barely cut anything.
- Partial full scans: one at 7 pm on 2026-12-09 cut every item (Superior Healing Potion 1583 listed to 1, Swiftness 178
  to 33). Scan.lua now refuses a scan with under half the last one's listings (the last counts for 3 days) and says so
  in chat. A one-off in Snapshots.lua removed that hour, and those items' day lists for the 9th, from the save
  (`partialScanRemoved`). A scan that's partial for only some items would still get through.
- v0.10.0, a price axis (user 2026-12-10, on Wall of the Dead: "you don't get a sense of scale"). With equal-width bars
  the 44g to 60g jump looked like a few copper. Now position is price, from the cheapest listing or the past front's
  low, whichever is lower, to the highest center and 5%. The range is cut into places, twice the prices in it, 20 to
  100; prices in one place share a bar. The "and up" bar keeps 26 pixels at the right. Empty room is allowed now, unlike
  the first bucket try the user turned down, because it's only inside the market's range: in the user's words, it's
  blank only where there used to be information ("look at all the nothing here, it used to be stuff"). Past lines sit at
  their real price, so no edge arrows are needed.
- v0.11.0, the same day, the user's hybrid instead: today's listings packed again, one bar per price, and only the
  empty room outside them in proportion, at the rate the bars climb ("if previous cheapest was 40, it should be as
  distant as 80 would be at the rate the bars are climbing, even if 80 doesn't show"). `ns.Axis` in Bars.lua: the rate
  is (priciest - cheapest) / (bars - 1); each empty stretch, left down to the past front's low or right up to the past
  center, is capped at the bars' own width (`broken` then). Inside today's market, distances are by rank again.
- v0.12.0, from Mageweave's screenshot: center + 5% kept only 11 bars of a market priced within pennies, half its units
  in the last bar. The range now ends at the higher of that and the price 75% of units are under (`ns.Levels`' third
  value). The "and up" bar is drawn at 12% of the plot's height, off the scale. A price between two bars sits in
  proportion between their middles, not on the boundary: Mageweave's past 5s 83c and 5s 90c had landed on one spot.
  Wide ranges climb faster per bar, so the empty room for a past price shrinks: Wall of the Dead's 40g gap went from
  half the chart to about two bars.
- The eight ways front and center can move against their past, talked through 2026-12-09, for naming the state in the
  hint later. The user's aim: knowing whether it's a buyer's or a seller's market, to buy or wait, sell or wait.
  Both down: more supply than buyers, buy. Both up: bought up, sell. Front down only: one seller dumping, grab them.
  Front up only: cheap end bought out, wait to buy, post higher. Center down only: sellers closing in on the front.
  Center up only: hopeful listings or the middle bought. Front down, center up: sellers disagree. Front up, center
  down: sellers settling on one price. The listed count tells causes apart: up with fewer listed is real demand; down
  with more listed is a flood.

## The game (forever branch API docs)

- Commodities: `C_AuctionHouse.GetNumCommoditySearchResults(itemID)`, `GetCommoditySearchResultInfo(itemID, i)` →
  unitPrice, quantity, owners, totalNumberOfOwners, containsOwnerItem, timeLeftSeconds. `HasFullCommoditySearchResults`,
  `RequestMoreCommoditySearchResults`. Event COMMODITY_SEARCH_RESULTS_UPDATED with the item ID.
- Gear: the same with an itemKey (itemID, itemLevel, itemSuffix): `GetItemSearchResultInfo` → itemKey, itemLink,
  buyoutAmount, bidAmount. Event ITEM_SEARCH_RESULTS_UPDATED with the key searched.
- Searches are limited to 100 a minute.

## Probe findings (2026-12-08)

- Auctionator's own search is enough: results came 0.2 to 0.4 s after picking an item, `full` true every time, and the
  rows' quantities add up to the total. The event often fires twice. Nothing needed a search of ours.
- Commodities: rows come cheapest first, one per price, and few: 8 to 11 prices for 289 to 1,755 units. Prices bunch
  by the copper, with gaps and outliers: Swiftness Potion 1349-1400, then 1620, 1800 and 8 at 3095; Mystic Heavy Armor
  Kit 1559-1565, then 1899-2000.
- Gear: picking one Regal Sash brought all 74 listings of all 20 suffixes in one search (key 7476:0:0). Each row's
  itemKey has its own itemSuffix (of the Owl 14299), and the link has the full name. Asking prices differ widely by
  suffix: from 24s 75c for the Whale to 5g for Shadow Wrath.
- The game's own auction window works too: opening Wall of the Dead from its search results sent `SendSearchQuery` (key
  1979:50:0) and brought all 11 listings, from 45g, through the same event. No suffix: one key.
- A list of search results isn't enough, only an opened item has its listings.
- Auctionator's `EventBus` and `PriceSelected` event are there.

## Auctionator (version 358, from its code)

- Picking an item in the Selling tab searches it: commodities with `SendSearchQuery`; equipment with
  `SendSellSearchQuery` and a key whose level and suffix are 0, then it filters the results to the matching version. So
  the unfiltered results may hold every suffix.
- Clicking a price row fills in the price by firing its own event:
  `Auctionator.EventBus:RegisterSource(self, name):Fire(self, Auctionator.Selling.Events.PriceSelected, { buyout = price }, true):UnregisterSource(self)`.
  The last argument true applies the user's undercut setting. Internal, not its public API.
