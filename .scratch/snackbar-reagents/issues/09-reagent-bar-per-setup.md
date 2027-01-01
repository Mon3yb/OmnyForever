# 09: A Reagent Bar for each Setup

Status: ready-for-human
Blocked by: 08

Marco, 2027-01-01: reagents should move into the Setups, but not count against the limit of Bars; of two mockups (below or above the Bars) Marco picked below.

## What was built

- Setups page: a row "Reagents" below the Bars (`UI/ReagentBar.lua`), always there, with a + square (a list of the class's other Reagents), drop from the bags, right-click with the red X, Undo, and a small button for its place, direction, size and background. On a page too low for it the row is smaller. Everything in my bags has one too.
- The order is the list's own; icons are not dragged within the row.
- Saved in the Setup: `ownBars.reagents` = `{ on, docked, position }`, its look under `"reagents"` in `looks`, `directions`, `anchors`. What a Setup has not chosen is read from the older fields (`reagents[id].on`, `settings.reagentsDocked`, `reagentsPosition`), which stay unchanged.
- The Strip changes with the Setup together with the Bars: after combat.
- Always upgrade moves the place on the Reagent Bar in every Setup that shows the old kind.
- The sub-tab Reagents is gone. Shopping, part Reagents, has Low at (was Show at) beside Bags, Auto-buy and Want, and lists Soul Shards too. Settings lost its group Reagents.

## Still to see in game

- After the update each Setup's row has what was ticked under Show, and the icons on screen are where they were.
- A Reagent put on in one Setup and not in another: the icon comes and goes when the Setup changes; in a fight only once it is over.
- Use up a Reagent in a fight: its icon comes at once.
- Beside the first Bar off, then Move...: the place is that Setup's alone.
- Drop a Reagent from the bags onto the row; right-click and Undo.

## Shopping: both sides at once, and the bank

Marco, 2027-01-01 13:19: on a wide window Shopping should show Snacks and Reagents side by side. And Shiny Fish Scales with Want 5 and 0 in the bags were not on the list: 20 are in the bank, which counts, but the page did not say so.

- From a page of 1268 units on both tables stand next to each other, without the two buttons (`Shop.Fits`), unless the character has no Reagents.
- The row of a Reagent no vendor sells says "20 in the bank" when some are there. Those a vendor sells don't: Auto-buy counts the bags alone.
- To see in game: make the window wide and narrow again on Shopping; the scales' row names the bank.

## Seen in game

Marco, 2027-01-01 13:25, build 83a765a: everything asked about works (same start, per Setup, own place, Shopping wide and narrow), but the fight checks are still open: an icon that comes when a Reagent runs low in a fight, and a Setup's Reagents that change only after the fight.

## The same columns in both tables

Marco, 2027-01-01 13:25: unify the wording of Snacks and Reagents.

- Marco, 13:26 and 13:27: split Have into Bags and "Bank & alts"; Buy goes by bags and bank, what alts own is only shown.
- Both tables start with Bags, Bank & alts, Want; the row's tooltip lists the bank and each other character. Snacks then have Buy and About, Reagents Buy, Auto-buy and Low at. All characters keeps its own columns (its tooltip says who has what).
- Buy of a Reagent a vendor sells is what the bags lack, as Auto-buy fills the bags; of all others what bags and bank lack. Low at is orange when low.
- Other characters (`Adapter/Alts.lua`): each one's own counts are kept in `SnackBarDB.owned` while it is played, so it shows after its first login with this build; where Syndicator knows it, its record is used (mail too). Characters of the other faction are listed in the tooltip but not added up, as mail does not reach them.
- The headings of both tables have tooltips that say what they count. Side by side from a page of 1388 units on (1322 before About came).
- To see in game: Bags and Bank & alts against the real bank and alts, the tooltip's list, an alt that appears after its login, Buy unchanged by alts.
- Seen in game (Marco, 2027-01-01 14:05, build 4618a65): all four work: Bags and Bank & alts match, the tooltip lists the bank and each alt, an alt's items show after its login, Buy is not changed by alts.

## Two faults, 2027-01-01 14:09

- Marco: the shared columns stood in the middle on the Reagents side, at the right on the Snacks side. Now all in the middle on both, only the money of About at the right.
- Marco: in a Setup whose Bars are empty the Reagents beside the Bar stood to the right of its place, as the empty Bar still had the width of one icon. While the first Bar shows nothing (empty, switched off, or all hidden) they now stand in its place, in the middle or at the side that stays put (`Layout.Dock`, `empty`).
- To see in game: Default without Snacks, then one Snack added: the Reagents move beside it; a Setup change in a fight.

## Prices, 2027-01-01 14:10

Marco: Reagents show no prices; they should not count for a wipe, but have a price.

- Column About after Buy, as of the Snacks: what Buy costs, in white; with nothing to buy the price of one in grey ("20s each", ammunition "per 200"). The Snacks do that too now in place of "-".
- A vendor's goods: what a vendor last asked (`SnackBarDB.vendorPrices`, kept whenever a vendor opens), until then the price of the client's data (`Reagents.VENDOR_PRICE`). The others: Auctionator's last scan, else "no price". The row's tooltip says which.
- Full buffs and Per wipe go by the Snacks alone, unchanged.
- To see in game: an Ankh's price before and after a visit to its vendor, scales and oil after a scan.
