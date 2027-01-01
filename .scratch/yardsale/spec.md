# YardSale – sell the farm loot at the vendor

Status: ready-for-human (built 2026-12-31, reworked 2027-01-01, tests pass, tried in game on WoW Forever; not tried: 10 with Disenchant on the cursor, 11)

Terms: [YardSale GLOSSARY](../../OmnyForever_YardSale/GLOSSARY.md).

## Problem

After a dungeon farm the loot is sold by hand. EllesmereUI sells items marked as junk, but each new item has to be marked first, and nothing limits a sale to what Buyback can undo.

## Decisions

By the user (2026-12-31): sell what DustBuster rates best for the vendor, optionally by itself when a vendor opens, ten items at a time so they can be bought back; and mark items by hand.

Chosen while building:

- A Module of its own (ADR 0001): Marks work without DustBuster, DustBuster keeps only showing.
- Everything is off for a new account.
- One Batch per visit by itself. After it the button says Continue: a press sells the next ten without opening the vendor again (Marco, 2026-12-31). It never continues by itself, so there is time to look at Buyback; its tooltip warns that the next sales push the last ones out of it.
- The automatic Batch waits until the bags rest for a second: other AddOns sell grey items when a vendor opens, and those sales would push ours out of Buyback.
- An item bought back after YardSale sold it is marked Keep.
- Marks go by item ID: random suffixes ("of the Bear") share one.
- `OmnyForever_DustBuster.VendorIsBest(id, bound)` is new. `VerdictFor` says "vendor" for an unbound item whose auction price is unknown, too weak a reason to sell without asking.

Changed on 2027-01-01 (the user saw the first build and agreed to the mockup):

- **A switch for each rarity**, grey to legendary, in place of one switch and an "up to" limit, which hid what was sold and could not turn green off. Grey sells everything grey. White and legendary go by vendor against auction house (`Appraise.Plain` in DustBuster), armor and weapons only. 0.1.0's setting is carried over.
- **Marking in `/yard`**, a grid of the bags, one click: Sell, Keep, none. Alt-click in the bags is gone: with Baganator it never arrived, and Alt + left click is also Polestar's, Baganator's and Auctionator's.
- SELL and KEEP also show in Baganator (a corner widget the player can move).
- After the first look in game (the user, 2027-01-01): what YardSale keeps by itself has its own sign on the icon (WORN, SET, SAFE), also while its rarity is off; Sell and Keep have a tab each, with the number in it; the rarities' hint no longer runs under the switches in the compact Hub.
- **In your bags has two columns** (the user, 2027-01-01, layout C of three mockups): left what can go without a mark (armor, weapons, everything grey), whether its rarity is on or not; right everything else, tools and quest items too, and below it "No selling price (n)", when there is any; a click there marks nothing. Both columns scroll together.
- Pointing at an item shows the game's own tooltip, with YardSale's reason as its last line as well as at the bottom of the page (the user, 2027-01-01).
- The grid has an order of its own (at first best quality, then name): sorting the bags moves nothing in it (the user, 2027-01-01), and neither does a click on a mark.
- Equal copies are one entry with their sum (the user, 2027-01-01); copies that fare differently, one worn and one not, stay apart. A Batch still counts bag slots, since each takes a place in Buyback.
- **Quest items stay** unless they are marked Sell, with the sign QUEST (the user, 2027-01-01): item class 12, bound to a quest, or what the client says of the slot (`C_Container.GetContainerItemQuestInfo`), also of an item that starts a quest.
- **Sort by** rarity (at first), mark, worth or name, within each column and in the tabs of marked items; saved (the user asked for sorting on 2027-01-01, the four kinds are ours). By mark: Sell, without a mark, Keep, what stays by itself, the rest. An item does not move while it is clicked through the marks, or the next click would meet another one; it moves with the next click on the sorting, a rarity or a tab.
- **Show in your bags: Off, Marks, All signs** (the user asked for an option on 2027-01-01; Marks, as before, is the start). All signs also puts AUTO, WORN, QUEST, SET and SAFE on the items in the bags; in Baganator each takes its corner from other AddOns' signs there.
- **What stays is slightly greyed** in the grid (the user, 2027-01-01): Keep, what YardSale keeps by itself, and what has no mark and would not go. What goes has full colour.
- **Another AddOn that sells by itself** (the user, 2027-01-01): YardSale warns and asks which one shall, in a window like SnackBar's for the restock. Until then its automatic Batch waits; the button works. Read in EllesmereUI 10.2.7: "Auto Sell Junk" is on unless switched off, and sells every grey item (and, with its bags' junk marker on, what is marked junk there) through `C_MerchantFrame.SellAllJunkItems` or item by item. It does not know YardSale's Keep, has no limit, and repeats with pauses of up to 1.6 s, longer than the second YardSale waits, so its sales can land in the middle of a Batch and push it out of Buyback. Choosing YardSale sets `EllesmereUIDB.autoSellJunk = false`, what EllesmereUI's own switch does. Dejunk was not installed and its source not read: YardSale only sees that it is there (`DejunkApi`, as Baganator uses it), asks once, and says that Dejunk has to be switched off by hand.
- A grey item that stays says so when EllesmereUI may sell it all the same.
- Resizing the Hub stuttered on this page (the user, 2027-01-01): every frame of the drag read all bags and prices and repainted the grid. Now a resize and scrolling only lay out what was read last, and move only the items whose place changes.
- **Sell gear that isn't bound yet (BoE)**, a switch (the user, 2027-01-01: bought back from a vendor such gear is soulbound), for every rarity from white up. Off at first, as everything that sells (our choice). Off: what would go by the Verdict shows BOE and stays. The player's Sell and Keep always win over it (the user); what shows SET or SAFE still stays when it is marked Sell (the user, 2027-01-01: "leave them"). It stands beside the sum below the rarities, as a row of its own would cost the smallest window one of three lines of items.
- **Gear of a BetaCarrot Situation stays** (the user, 2027-01-01), Paused or not, with the sign SET and the Situations' names; its Baseline too, as it is what BetaCarrot puts back on. Like an equipment set it also stays when it is marked Sell. BetaCarrot saves per character, so this covers the character that is logged in. Asked through `OmnyForever_BetaCarrot.SituationsOf`.
- **Right-click on an item in `/yard`: a menu** with Sell, Keep and No mark, the current one ticked (the user, 2027-01-01). Where Sell would not count (SET, SAFE) it is greyed out and says why, and a left-click goes only between Keep and no mark (the user clicked twice for Keep). A mark Sell made earlier stays ticked there and goes with No mark. In the tabs of marked items this looks at the copies in the bags: Sell is greyed out when it would count for none of them.
- Tools, fishing poles, shirts and tabards are no gear: they never go by their rarity.
- The button carries the Omny logo and a coloured border, as SnackBar's at the auction house; its tooltip gives each line's vendor price, the whole stack's, in a column with a line and the total below the last item; the line is part of the game's tooltip, in an empty row, as a frame of our own stays under the tooltip's background (the user, 2027-01-01).
- The button stands in the vendor's window, in the strip left of the player's money (the user, 2027-01-01: below the window it floated when no Restock button was there, and was covered by one when it hung higher). Measured: the strip is 208 x 22, of which the window's metal border and shadow (level 500, above the button) cover the lowest 7, so the button is 15 high and stands 8 up; empty at ordinary vendors, also with repairs and the junk button, which are above it. Only when the vendor takes other currencies (`C_MerchantFrame.GetMerchantCurrencies`, asked each time; the frame that shows them was no use, in game it counted as shown at an ordinary vendor), it hangs 34 below the window, under the tabs and other AddOns' buttons.

Changed in the review (2027-01-01):

- **By itself no Worn gear goes**, also marked Sell or grey: a Mark is for all characters (the user). The button sells it.
- By itself nothing goes that would push what was sold in the last ten minutes out of Buyback. Chat says so and the button says Continue.
- With the Buyback page open at the start, nothing goes by itself for the whole visit.
- An item bought back while the Batch still runs is marked Keep too.
- In the tabs of marked items a click leaves the item in the list until the tab is chosen anew, so a double click meets one item only.

## What never sells

- By a Mark or the Verdict: no vendor price, refundable, in an equipment set, part of a BetaCarrot Situation or its Baseline, pinned or protected in EllesmereUI's bags, marked Keep, not loaded or hidden by the client.
- Without a Mark also: a quest item; a rarity that is off; from white up Worn gear, gear that binds when equipped and is bound, such gear while it is not bound and its switch is off, no armor or weapon, tools.

## Known limits

- DustBuster's auction price is that of the item ID, so a rare suffix worth more is not seen.
- New bound loot the player wants to wear later is loot to YardSale. Mark it Keep, or wear it once.

## To check in game

1. `/yard` with items in the bags: the grid shows all of them; a click gives SELL, KEEP, nothing; the line at the bottom says why an item goes or stays.
2. SELL and KEEP show on the items in Baganator, and change at once.
3. The button stands at the bottom left inside the vendor's window, left of the money, and nothing covers it, also at a vendor who repairs and on the Buyback tab; its tooltip lists the items.
4. Two cheap marked items: a press sells them, chat gives the right sum.
5. More than ten marked: ten are sold, all ten are in Buyback, the button says Continue and sells the next ones, also while the Buyback tab is open.
6. Buy one back: it is marked Keep.
7. Sell when a vendor opens, with EllesmereUI's Auto Sell Junk on: the window asks who sells, and YardSale sells nothing by itself. "YardSale sells": it starts, and the switch in EllesmereUI is off, also after a `/reload`.
8. Green on: a second set of gear in the bags stays. White on: mining pick, skinning knife and fishing pole stay. Grey on: AUTO on every grey item.
9. Close the vendor in the middle of a Batch: nothing is worn or used. The line in chat counts the sales the server still took afterwards (two in the user's first try, 2027-01-01; the report waits up to 2 seconds for them) and calls the others "still to sell".
10. Start Disenchant (or click the repair hammer) while a Batch runs: YardSale stops, and no item is disenchanted or used.
11. Group loot that can still be traded: the game asks, YardSale stops.
12. A quest item with a selling price shows QUEST and stays; marked Sell it shows SELL. What stays is greyed a little and still easy to recognise.
13. A rarity on, "Sell gear that isn't bound yet (BoE)" off: green loot that binds when equipped shows BOE and is not in the button's tooltip; on, it shows AUTO. Marked Sell it goes either way.
14. An item assigned in BetaCarrot and lying in the bags shows SET, names the Situation, and stays also when it is marked Sell. Taken out of the Situation it is free again.
15. Right-click an item in `/yard`: the menu ticks its mark and closes after a choice. On a SET item Sell is grey, cannot be chosen and says why; left-clicks there give Keep, nothing, Keep.
