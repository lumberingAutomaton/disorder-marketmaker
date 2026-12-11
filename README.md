# Disorder - Market Maker

A World of Warcraft: Forever addon that shows the shape of the auction house market for the item you're looking at.
A price list hides that shape: a row of 3 potions takes up as much space as a row of 255. Market Maker draws it, and
remembers it, so you can tell whether today's price is a good one.

## Installing

Put this folder in the game's `Interface/AddOns` as `Disorder_MarketMaker`. It's listed under **Disorder** in the
addon list.

It works in the game's own auction window. [Auctionator](https://www.curseforge.com/wow/addons/auctionator) is optional,
but clicking to price and saving from full scans need it.

## The chart

Open an item at the auction house, in the game's window or Auctionator's Selling or Shopping tab, and the chart
appears to the right. There's nothing to set up and there are no commands.

- **Bars:** one for each price, cheapest on the left; the taller the bar, the more are listed. The last bar, "and up",
  holds everything far above the market and isn't to scale.
- **Hover a bar** for its price, how many are listed there, and how many are listed cheaper.
- **Click a bar** in Auctionator's Selling tab to price your auction there. Your undercut setting applies.
- **Blue line, the front:** the cheapest price once the cheapest 5% of units are skipped, so a few strays don't count.
- **Purple line, the center:** the price the middle unit is listed at.
- **Washed-out lines:** where the front and center usually are, from earlier days. Today's prices are above the
  bars, the usual ones below. Hover any of them for what it means.
- **The strip under the bars:** the range the front has been in lately.
- **Empty space at either side:** nothing is listed there today, but a past price was.
- **Top right:** how many are listed, and how many usually are.

Equipment is charted too, counting only the version that's yours: a Regal Sash of the Owl isn't mixed with other
Regal Sashes.

## Good time to buy, good time to sell

After two earlier days, a hint can appear under the item's name. It compares today's front with each of the last 14
days: well below them is a good time to buy, well above is a good time to sell. One to three dots show how sure it
is, and more days make it surer. Hover it for the reason.

It only knows asking prices, not what actually sold.

## What it remembers

- Opening an item follows it for 30 days. Looking again starts the 30 days over.
- With Auctionator's full scan in replicate mode, each scan also saves every item you follow. A scan that brings
  less than half of the last one's listings is ignored, with a line in chat.
- Prices are kept for a year, and the full list of listings for 30 days.

History is shared by all your characters, so characters on another realm or faction would mix markets.

## Working on it

`docs/NOTES.md` has the design and what the game does, `docs/TODO.md` what's next. There's no build step. After a
change:

```sh
sh dev/check_globals.sh
lua dev/chart_check.lua
```
