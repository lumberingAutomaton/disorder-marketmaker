# Disorder - Market Maker

A WoW: Forever addon (Classic-era client): shows the shape of the auction house market for the item you're looking at.
Today: a chart of an item's prices, click to price, the range its front has been in lately, and a list of followed items whose trends are saved. Lua, no build step: the game loads this
folder as `Interface/AddOns/Disorder_MarketMaker`. One of the Disorder family; its sibling `../disorder-itemmanager` has the fuller docs on how we work (`docs/WORKING.md`), which
apply here too. `../disorder-iou` tracks what auctions have cost; this one helps before posting.

## Read first

- `README.md`: what it does, for players. Keep it current when the chart changes.
- `docs/NOTES.md`: the idea, what the game and Auctionator do.
- `docs/TODO.md`: what's next and still open.

## Checks

Run from this folder after every change: `sh dev/check_globals.sh`, `lua dev/chart_check.lua` (`-v` prints the charts).
