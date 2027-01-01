# 17: Item exceptions (fork)

**What to build:** Per account and item: **Ignore** (still counted as looted, worth nothing) or **Vendor price** (never the auction price).

**Blocked by:** 12, 15

**Status:** ready-for-human (in game 2026-12-31: all but step 2, a running Session)

## Design

**Setting one:** right-click an item's icon on the page Sessions or Stock: `Best price` (as now), `Always vendor price`, `Ignore this item`. The choice it has is marked. An item always at its vendor price says `vendor price (always)` in its tooltip, no other line is added.

**Seeing them all:** Settings, card Prices: `Item exceptions`, `3 items`, button `Show`: a popup with icon, name, exception and `Remove` per item. An ignored item is gone from the Stock's icons, so this is where it is taken back.

**What it acts on:**

| | |
| --- | --- |
| Loot from now on | valued by the exception |
| Current Sessions (running or paused) | that one item is valued again at once |
| Saved Sessions | stay as they are until a Reprice (an Item Value is fixed when looted) |
| Hoard and Net Worth | at once, from today on: they are always at today's prices. Past days stay, so the chart shows a step that is no loss |
| Usual Rate, luck | follow the Sessions' values |
| Item count, Loot from, drop rates | unchanged: an ignored item was looted |

After a change one short chat line (user, 2026-12-25): `GoldDigger: Scroll of Spirit III: Ignored` (or `Always vendor price`, `Best price`). The list of exceptions says on top: `Saved Sessions keep their values until you reprice them.`

**In a Session** an ignored item stays among the items dim and at the end (user, 2026-12-25), with `ignored` in place of its worth. In the Stock they join the last line, only when there are any (user, 2026-12-25): `102 items without a price and 2 ignored are not counted.`

**Storage:** `GoldDiggerDB.exceptions = { [itemID] = { rule = "ignore" | "vendor", link } }`. A Session's entry gets the price source `ignored` with value 0; an older GoldDigger reads that as an item worth 0.

**Code:** `Core/ItemValue.lua` (the rule, `prices.exception`), `Core/Exceptions.lua` (pure: set, remove, list, mend what is stored), `Core/Hoard.lua`, `Core/Session.lua`, `Main.lua` (`itemPrices`), `UI/ItemGrid.lua`, `UI/ExceptionList.lua`, `UI/SettingsView.lua`.

**Glossary:** Item Exception, Drop Rate.

## Comments

**In-game check** (`/reload`, or a full restart if the new files do not load)

1. `/gd sessions`, a Session's Items: right-click an icon. The menu opens, `Best price` is marked. Choose `Ignore this item`: one chat line. In a saved Session nothing moves until `Reprice`; then the item is dim, last, `ignored`.
2. The same with a running Session: Haul and Rate drop at once.
3. `/gd stock`: right-click an item, ignore it. It is gone, the total drops, the last line says `1 ignored`; a click on that line opens the list.
4. Settings: `Item exceptions  1 item`, `Show`, `Remove`. The item is back in the Stock.
5. `Always vendor price` on an item with an auction price: the tooltip says `vendor price (always)`.

2026-12-31, Marco ticked the check on the in-game list as working (GoldDigger 0.25.0 installed): steps 1, 3, 4 and 5. Not part of the check: step 2, Haul and Rate of a running Session drop at once.
