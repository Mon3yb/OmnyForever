# YardSale – sell the farm loot at the vendor

Status: ready-for-human (built 2026-12-31, reworked 2027-01-01, tests pass, the rework not seen in game)

Terms: [YardSale GLOSSARY](../../OmnyForever_YardSale/GLOSSARY.md).

## Problem

After a dungeon farm the loot is sold by hand. EllesmereUI sells items marked as junk, but each new item has to be marked first, and nothing limits a sale to what Buyback can undo.

## Decisions

By Mon3yb (2026-12-31): sell what DustBuster rates best for the vendor, optionally by itself when a vendor opens, ten items at a time so they can be bought back; and mark items by hand.

Chosen while building:

- A Module of its own (ADR 0001): Marks work without DustBuster, DustBuster keeps only showing.
- Everything is off for a new account.
- One Batch per visit by itself. After it the button says Continue: a press sells the next ten without opening the vendor again (Marco, 2026-12-31). It never continues by itself, so there is time to look at Buyback; its tooltip warns that the next sales push the last ones out of it.
- The automatic Batch waits until the bags rest for a second: other AddOns sell grey items when a vendor opens, and those sales would push ours out of Buyback.
- An item bought back after YardSale sold it is marked Keep.
- Marks go by item ID: random suffixes ("of the Bear") share one.
- `OmnyForever_DustBuster.VendorIsBest(id, bound)` is new. `VerdictFor` says "vendor" for an unbound item whose auction price is unknown, too weak a reason to sell without asking.

Changed on 2027-01-01 (Mon3yb saw the first build and agreed to the mockup):

- **A switch for each rarity**, grey to legendary, in place of one switch and an "up to" limit, which hid what was sold and could not turn green off. Grey sells everything grey. White and legendary go by vendor against auction house (`Appraise.Plain` in DustBuster), armor and weapons only. 0.1.0's setting is carried over.
- **Marking in `/yard`**, a grid of the bags, one click: Sell, Keep, none. Alt-click in the bags is gone: with Baganator it never arrived, and Alt + left click is also Polestar's, Baganator's and Auctionator's.
- SELL and KEEP also show in Baganator (a corner widget the player can move).
- After the first look in game (Mon3yb, 2027-01-01): what YardSale keeps by itself has its own sign on the icon (WORN, SET, SAFE), also while its rarity is off; Sell and Keep have a tab each, with the number in it; the rarities' hint no longer runs under the switches in the compact Hub.
- Items without a selling price are left out of the grid and have a tab of their own, "No selling price (n)", which says why (Mon3yb, 2027-01-01). It shows only when there are any; a click there marks nothing.
- Pointing at an item shows the game's own tooltip, with YardSale's reason as its last line as well as at the bottom of the page (Mon3yb, 2027-01-01).
- The grid has an order of its own, best quality first, then by name: sorting the bags moves nothing in it (Mon3yb, 2027-01-01), and neither does a click on a mark.
- Equal copies are one entry with their sum (Mon3yb, 2027-01-01); copies that fare differently, one worn and one not, stay apart. A Batch still counts bag slots, since each takes a place in Buyback.
- Tools, fishing poles, shirts and tabards are no gear: they never go by their rarity.
- Nothing depends on Polestar (Mon3yb, 2027-01-01): what it keeps, sells or shows does not change what YardSale does.
- The button hangs 34 below the vendor's window, always: the row above it is where the tabs and other AddOns' buttons are (a Restock button covered it there).

## What never sells

- By a Mark or the Verdict: no vendor price, refundable, in an equipment set, pinned or protected in EllesmereUI's bags, marked Keep, not loaded or hidden by the client.
- Without a Mark also: a rarity that is off; from white up Worn gear, gear that binds when equipped and is bound, no armor or weapon, tools.

## Known limits

- DustBuster's auction price is that of the item ID, so a rare suffix worth more is not seen.
- New bound loot the player wants to wear later is loot to YardSale. Mark it Keep, or wear it once.

## To check in game

1. `/yard` with items in the bags: the grid shows all of them; a click gives SELL, KEEP, nothing; the line at the bottom says why an item goes or stays.
2. SELL and KEEP show on the items in Baganator, and change at once.
3. The button hangs below the vendor's window, one row below the tabs, and nothing covers it; its tooltip lists the items.
4. Two cheap marked items: a press sells them, chat gives the right sum.
5. More than ten marked: ten are sold, all ten are in Buyback, the button says Continue and sells the next ones, also while the Buyback tab is open.
6. Buy one back: it is marked Keep.
7. Sell when a vendor opens, with grey items in the bags and EllesmereUI's Auto Sell Junk on: the grey ones go first, ours are all in Buyback.
8. Green on: a second set of gear in the bags stays. White on: mining pick, skinning knife and fishing pole stay. Grey on: AUTO on every grey item.
9. Close the vendor in the middle of a Batch: nothing is worn or used.
10. Start Disenchant (or click the repair hammer) while a Batch runs: YardSale stops, and no item is disenchanted or used.
11. Group loot that can still be traded: the game asks, YardSale stops.
