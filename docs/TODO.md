# Disorder - Market Maker: TODO

## To see in game (v0.12.0)

- Seen 2026-12-10: Mageweave, Swiftness, Greater Mana, Superior Healing, Thick Armor Kit read right. Wall of the Dead's
  smaller gap is fine by the user: "not super optimal, but we don't want to waste too much space". Keep the 75% rule.
- Is the chart big enough now? The user offered to make it bigger.
- After a /reload, the 7 pm entries of 2026-12-09 gone from the save; then remove the one-off in Snapshots.lua.
- The next full scan saved, and Disorder_MarketMakerDB.lastScan set. A partial one gets a line in chat.
- The 2:47 pm scan of 2026-12-10 looks partial for some items (Superior Healing Potion 724 listed, center 15s 55c,
  against 1389 and 4s 30c in a look an hour later), though not under half overall. Watch for more.
- From the screenshots, still open: a bigger panel and text, the hint as a headline. (Edge arrows and few bars filling
  the width came with the price axis.) The user's answer to what they look at first is still to come.
- Troll-hide Bag, a Regal Sash, and an item in the game's own window.
- One bar per price works (screenshots 2026-12-08: Mageweave, Superior Healing and Greater Mana Potions).
- The front and center lines (screenshots 2026-12-08): they fit Mageweave, 5s 96c and 6s 10c. On Superior Healing Potion,
  spread from 4s 38c to 25s, the center is 9s 30c, far from the biggest bar at 4s 39c. Do they help? If not: the heaviest stretch of
  prices, rather than the median.
- A click fills in the price in the Selling tab.
- The chart in Auctionator's Shopping tab, for a commodity and for something else.
- Gear and bags in a full scan: commodities matched on 2026-12-08, nothing else was on the list yet.

## Next

1. Gear by suffix: all the suffixes side by side. Your own suffix is already charted.
2. Trends: past fronts are shown (v0.5.0). Still to come: the center and how many are listed over time; a trend view.
3. Merging old trend points into ranges (user's idea, 2026-12-09): today every look, then one per day to 30 days, one
   per week to a year, one per month after. Each keeps lowest, middle and highest front and how many days went in, not an
   average, so ranges survive. Agreed to do later, after past fronts.

## Ideas, not agreed

- Instruments that suit snapshots (talked through 2026-12-10; the user wants real economic tools, but there's no
  constant telemetry): every look is the whole order book, so depth (the chart), spread (front to center) and supply
  over time work; sell-through, from listings gone between snapshots before their time ran out, would estimate sales,
  the most valuable next step; seller concentration from the sellers in the results, for cartels. Candles and moving
  averages don't, on 1 to 4 snapshots a day. A daily front-to-center candle with listed count under it was sketched
  for the trend view; the user called it just a thought.
- Seller count per bar in the hover ("6 listed, 1 seller"): offered twice, no answer yet.
- From the Mageweave screenshot 2026-12-10, offered, no answer yet: drop the past-front strip (unexplained; the hint
  covers it); with an even number of days, average the two middle ones; past prices off today's bars get an edge arrow
  instead of piling up at the edge.

- The hint naming the market's state ("Cheap end bought out", "Market flooded") rather than only buy or sell; see
  NOTES. Agreed to try buy and sell first.

- A mark between bars where the price jumps, since empty prices take no room.
- Merging neighbouring prices if a real item has far more than 100.

## The buy or sell hint (talked through 2026-12-08, to build once there's a week or two of trend)

- The user wants "good time to buy" and "good time to sell", and both matter on their own: buying potions to use while
  they're cheap, not only to resell.
- Proposed: today's front in the lowest quarter of past looks, buy; in the highest, sell; otherwise nothing. At least 10
  looks over a week. It gives its reason: "higher than 9 of your last 10 looks". The center and how many are listed say
  what kind of low or high it is; an arrow for the direction.
- Try the rule on the saved history before showing it.
