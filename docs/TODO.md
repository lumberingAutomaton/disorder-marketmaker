# Disorder - Market Maker: TODO

As of v0.12.0, 2026-12-10. Build something under "Waiting on the user" or "Ideas" only on a clear yes to it.

## To do

1. Remove the one-off partial-scan cleanup from `Snapshots.lua`. It has run: `partialScanRemoved` is in the save and no
   2026-12-09 7 pm entries are left.
2. Gear by suffix: all the suffixes side by side. Your own suffix is already charted.
3. Trends: the center and how many are listed over time; a trend view. Past fronts and centers are already on the chart.
4. Merge old trend points into ranges (user's idea, 2026-12-09; agreed for later): every look today, then one per day
   to 30 days, one per week to a year, one per month after. Each keeps the lowest, middle and highest front and how
   many days went in, not an average, so ranges survive.

## To see in game

- The partial-scan guard: the next full scan should set `Disorder_MarketMakerDB.lastScan`, which isn't in the save yet.
- Scans partial for only some items, which the guard lets through. Suspected: 2:47 pm on 2026-12-10, Superior Healing
  Potion 724 listed and center 15s 55c, against 1389 and 4s 30c in a look an hour later.
- Gear and bags: the chart for a Troll-hide Bag and a Regal Sash, an item in the game's own window, and either in a
  full scan. Only commodities are confirmed in scans.
- A click fills in the price in the Selling tab; the chart in the Shopping tab.
- Whether the front and center help on a spread-out market (Superior Healing Potion). If not: the heaviest stretch of
  prices, rather than the median.

## Waiting on the user

- A bigger panel and text, with the hint as a headline. The user has said bigger is fine; no yes to a design yet.
- Seller count per bar in the hover, "6 listed, 1 seller". Offered twice. Would show cartels.
- A mark where an empty stretch was cut short (`ns.Axis`'s `broken`).
- Dropping the past-front strip, as the hint covers it.
- With an even number of looks or days, average the two middle ones; today it's the lower.
- What the user looks at first on the chart.

## Ideas, not agreed

- Sell-through: estimating sales from listings that vanish between snapshots before their time ran out. The most
  valuable next step towards real economic tools, which the user wants from occasional snapshots.
- Others that suit snapshots: spread (front to center), supply over time, seller concentration. Candles and moving
  averages don't, on 1 to 4 snapshots a day. A daily front-to-center candle was sketched for the trend view; the
  user called it just a thought.
- The hint naming the market's state ("Cheap end bought out", "Market flooded") rather than only buy or sell. The
  eight states are in NOTES. Agreed to try buy and sell first.
- A mark between bars where the price jumps, since empty prices take no room.
- Merging neighbouring prices if a real item has far more than 100.

## Settled, don't reopen

- The 75% rule stays. Wall of the Dead's small gap is fine by the user: "we don't want to waste too much space".
- The hint is the only advice, and the user asked for it. Say "pricier", not "dearer".
