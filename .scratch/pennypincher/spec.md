# PennyPincher – is it worth posting at this price?

Status: ready-for-human (built 2026-12-27; in game 2026-12-31: a single item with and without Buyout Mode, check 2; the rest is open)

Terms: [PennyPincher GLOSSARY](../../OmnyForever_PennyPincher/GLOSSARY.md).

## Problem

For many items the lowest auction price is what a vendor pays, or barely more. After the 5 % cut that is a loss, and a deposit is at stake on top. The Sell tab says nothing about it.

## Decisions (from two rounds of HTML prototypes)

- In the game's own Sell tab, not in Auctionator's.
- Rows under Create Auction, a line with the lowest good price, and Marks in the price list. **No brake**: no second click, no dialog. Showing is enough.
- Its own Module. No marks in the bags.

## Rules

- net = 95 % of price x amount, rounded down; Margin = net - vendor price x amount.
- loss: Margin <= 0. thin: Margin < Caution x Deposit (Off 0, Normal 1, High 2). Else good.
- The Deposit comes from the game (`GetDepositAmount` of the sell frame), for the current amount and duration, also for the prices in the list. Measured in game 2026-12-27: goods that stack 25 / 100 / 300 % of the vendor price for 2 / 8 / 24 h, linear in the amount.
- Usual Price: median of Auctionator's daily lowest prices on the days before today (up to 7 days, at most 14 days old, at least 3). Said below 75 % and above 170 % of it.
- A bid without a buyout is rated by the bid; a row of the list with only a bid has no Mark.

## How it hangs in the game's window

- `hooksecurefunc(sellFrame, "UpdateTotalPrice")` on `CommoditiesSellFrame` and `ItemSellFrame`: the game calls it after every change of item, amount, price and duration.
- Our rows are on a frame of ours below `PostButton`; with little room (Buyout Mode, a bid price) only the Margin and the line show.
- Marks: painted a frame after the list's `RefreshScrollFrame`, its scroll event or a change of ours. Textures of ours, kept by row; no field on the game's rows.

## To check in game

1. Goods that stack (Major Healing Potion): three rows and the line fit below the button; amount, price and duration change them at once; after posting they go away.
2. A single item (armor), with and without Buyout Mode: nothing overlaps the check box.
3. The list: the icon covers neither the amount nor the seller, for goods and for gear; scrolling and Refresh keep the Marks right.
4. A click on "Fine from" writes the price, and the line turns off.
5. Switching between Buy, Sell and Auctions, and to Auctionator's tabs and back; UwUnravelator's panel is untouched.
6. No "blocked action" message when posting after using it.
7. `/penny debug` with an item up for sale.
