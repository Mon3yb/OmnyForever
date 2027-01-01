# PennyPincher – is it worth posting at this price?

Status: ready-for-human (built 2026-12-27; in game 2026-12-31: a single item with and without Buyout Mode, check 2; the rest is open)

Terms: [PennyPincher GLOSSARY](../../OmnyForever_PennyPincher/GLOSSARY.md).

## Problem

For many items the lowest auction price is what a vendor pays, or barely more. After the 5 % cut that is a loss, and a deposit is at stake on top. The Sell tab says nothing about it.

## Decisions (from two rounds of HTML prototypes)

- In the game's own Sell tab. Since 2027-01-01 also on Auctionator's Selling tab, see below.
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

## On Auctionator's Selling tab (2027-01-01)

Mon3yb picked it from mockups A to F: F, the Margin in the place of Bid Price.

- Two switches: **Margin column in Auctionator** (on by default) and **Side panel for Auctionator** (off by default). Both can show at once (Mon3yb, 2027-01-01, after one choice of three in the first build).
- **The player is told before their interface changes.** Until they have seen the notice in What's New (only shown with Auctionator, with a switch) or the setting in the Module Tab (`PennyPincherDB.told`), nothing changes; one chat line per session on that tab says what there is. Once told, it comes with the next visit to the auction house; picking it in the setting works at once.
- Column: the Margin of one at each listed price, for the amount and duration chosen, right-aligned in the colour of its Rating, the icon at its left. Stripe and wash on the row as in the Sell tab. Sorted by the price, which orders it the same way.
- A right click on any of Auctionator's column headers chooses the columns (Auctionator's own menu). The news, the setting's page and the header's tooltip say so. What the player picks there stays. Margin is always in that menu, also while its switch is off (Mon3yb, 2027-01-01); the two are one setting, so ticking it there puts it in the place of Bid Price and unticking brings Bid Price back. Only with PennyPincher off is it not there.
- Side panel: the rows, the line with the lowest good price (a click takes it) and the Usual Price; right of the window, or of UwUnravelator's panel.

How it hangs in there (read in Auctionator 361, `Adapter/Selling.lua`, every access guarded):

- `AuctionatorSearchDataProviderMixin.GetTableLayout` is wrapped at login, before Auctionator builds the tab at the first visit: our column is always among them, hidden. Shown and hidden by Auctionator's own table of hidden columns. The menu tells nobody what was picked, so the list's `UpdateDimensionsForHiding` is hooked and the table compared.
- Bid Price is hidden in that table too. At logout it is put back, so nothing stays hidden if PennyPincher is removed, and hidden again at the next visit.
- Amount, price and duration have no event: looked at ten times a second while the tab shows.

Seen in game by Mon3yb, 2027-01-01: the column and where its numbers stand (measured with a probe), the menu and the switch in step. Not reported yet: the rest of this list.

To check there:

1. After the update, before reading the news: the tab is as ever. The news has the section with its switch; without Auctionator it has not.
2. Next visit: Margin where Bid Price was, widths and order of the rest unchanged; text and icon sit well, for cloth and for gear; the column follows amount and duration.
3. A right click on a header lists Margin and Bid Price; hiding, showing, `/reload` and a new visit keep the choice.
4. A click on the Margin header sorts; a click on a row, also on its Margin, takes the price as before; shift-click etc. unchanged.
5. Side panel, alone and together with the column: beside the window, beside UwUnravelator's panel, a click on "Fine from" writes the price.
6. Off, and `/penny toggle`: Auctionator's tab as it was.
7. Posting and buying from that tab: no "blocked action" message.

## To check in game

1. Goods that stack (Major Healing Potion): three rows and the line fit below the button; amount, price and duration change them at once; after posting they go away.
2. A single item (armor), with and without Buyout Mode: nothing overlaps the check box.
3. The list: the icon covers neither the amount nor the seller, for goods and for gear; scrolling and Refresh keep the Marks right.
4. A click on "Fine from" writes the price, and the line turns off.
5. Switching between Buy, Sell and Auctions, and to Auctionator's tabs and back; UwUnravelator's panel is untouched.
6. No "blocked action" message when posting after using it.
7. `/penny debug` with an item up for sale.
