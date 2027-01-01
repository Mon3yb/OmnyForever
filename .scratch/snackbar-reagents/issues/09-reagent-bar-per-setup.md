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
