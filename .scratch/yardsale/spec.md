# YardSale – sell the farm loot at the vendor

Status: ready-for-human (built 2026-12-31, tests pass, not seen in game)

Terms: [YardSale GLOSSARY](../../OmnyForever_YardSale/GLOSSARY.md).

## Problem

After a dungeon farm the loot is sold by hand. EllesmereUI sells items marked as junk, but each new item has to be marked first, and nothing limits a sale to what Buyback can undo.

## Decisions

By Mon3yb (2026-12-31): sell what DustBuster rates best for the vendor, optionally by itself when a vendor opens, ten items at a time so they can be bought back; and mark items by hand.

Chosen while building:

- A Module of its own (ADR 0001): Marks work without DustBuster, DustBuster keeps only showing.
- Both switches are off for a new account. The Verdict sells green items until told otherwise.
- One Batch per visit by itself. After it the button says Continue: a press sells the next ten without opening the vendor again (Marco, 2026-12-31). It never continues by itself, so there is time to look at Buyback; its tooltip warns that the next sales push the last ones out of it.
- The automatic Batch waits until the bags rest for a second: other AddOns sell grey items when a vendor opens, and those sales would push ours out of Buyback.
- An item bought back after YardSale sold it is marked Keep.
- Marks go by item ID: random suffixes ("of the Bear") share one.
- `OmnyForever_DustBuster.VendorIsBest(id, bound)` is new. `VerdictFor` says "vendor" for an unbound item whose auction price is unknown, too weak a reason to sell without asking.

## What never sells

- By a Mark or the Verdict: no vendor price, refundable, in an equipment set, pinned or protected in EllesmereUI's bags, marked Keep, not loaded or hidden by the client.
- By the Verdict also: Worn gear, gear that binds when equipped and is bound, anything above the quality chosen, no armor or weapon.

## Known limits

- DustBuster's auction price is that of the item ID, so a rare suffix worth more is not seen.
- New bound loot the player wants to wear later is loot to YardSale. Mark it Keep, or wear it once.

## To check in game

1. `/yard debug` in a city: both bag hooks as expected, each item with a sensible reason.
2. Alt + left click in the bags: SELL, KEEP, nothing; no "blocked action" message, and the item is not picked up. Using and selling by right-click still works afterwards.
3. The button below the vendor's window covers nothing, with EllesmereUI's skin too; its tooltip lists the items.
4. Two cheap marked items: a press sells them, chat gives the right sum.
5. More than ten marked: ten are sold, all ten are in Buyback, the button says Continue and sells the next ones, also while the Buyback tab is open.
6. Buy one back: it is marked Keep.
7. Sell when a vendor opens, with grey items in the bags and EllesmereUI's Auto Sell Junk on: the grey ones go first, ours are all in Buyback.
8. The Verdict on: a second set of gear in the bags stays.
9. Close the vendor in the middle of a Batch: nothing is worn or used.
10. Start Disenchant (or click the repair hammer) while a Batch runs: YardSale stops, and no item is disenchanted or used.
11. Group loot that can still be traded: the game asks, YardSale stops.
