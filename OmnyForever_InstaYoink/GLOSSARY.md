# InstaYoink

A **Module** of Omny Forever that empties a loot window the moment it opens, leaves on purpose what the player should decide on, and shows what was looted and what it is worth.

## Language

**Yoink**:
Emptying one loot window the moment it opens, with the game's loot window hidden: every slot that is not **Left Behind** is looted, last to first, and the window is read again for slots that lag until it closes. Only when the game would auto-loot the window (the auto-loot setting, flipped while its modifier, Shift, is held) and Fast Loot is on.
_Avoid_: Auto-loot (that is the game's setting), fast loot (the switch), sweep, grab

**Left Behind**:
A slot a **Yoink** does not loot on purpose: a BoP item by the BoP setting (Off / In a group / Always; an item whose bind type the game has not loaded yet counts as BoP; quest items never), an item master loot hands out (at or above the threshold), an item once the bags are full, or a slot still there after its tries (a leftover). As soon as anything is Left Behind the loot window shows with it, so nothing is swallowed.
_Avoid_: Skipped, ignored, filtered, kept

**Always Yoink**:
The account-wide list of items (by item ID) that are never **Left Behind** for being BoP, e.g. Forever's BoP crafting mats; empty at first. Only the BoP rule: master loot, full bags and locked slots still leave them, and an item on the list whose bind type is not known yet is looted. The tab offers the BoP items recently Left Behind (this session, newest first, at most 8) to add. `/yoink always`.
_Avoid_: Whitelist, exceptions, allow list, favourites

**Feed**:
The stack of **Toasts** at the bottom right (above the bags; Unlock to drag it elsewhere) that shows what the player looted, newest on top, at most 6. Only the player's own loot from the chat messages "You receive loot" (also roll wins) and their money (also their share); not items handed over (bought, quest rewards) or crafted. Items below the minimum quality get no Toast.
_Avoid_: Loot log, ticker, history (no session totals: those are GoldDigger's)

**Toast**:
One entry of the **Feed**: a looted item with its icon, name in its quality colour, count, the vendor and the auction price of the stack (Auctionator's, only for an item that can be sold there; which of them by the price setting) and on the right DustBuster's **Verdict** as a chip (`AH`, `VND`, `DE`; only with DustBuster and when it gives one), or looted money with coin icons; it shows 10 s, then fades for 0.5 s, and holds while the mouse is over it (which shows the item's tooltip).
_Avoid_: Popup, notification, alert (LootBoss's Alert is something else)

**BoP hint**:
The **Toast** with a dashed border that names a BoP item **Left Behind** in the open loot window ("BoP still here: [item]"), one per slot, whatever the minimum quality. It never fades and never **Merges**; it goes when the item is taken or the loot window closes.
_Avoid_: Reminder (LootBoss's), warning

**Merge**:
The same item (or money) looted again while its **Toast** is shown counts up on that Toast instead of a new one; its time starts over. The BoP hint never merges.
_Avoid_: Stack (the item stack in the bags), combine, group

**Verdict**:
DustBuster's word (see its GLOSSARY): which of the auction house, the vendor and disenchanting earns the most for an item. InstaYoink only shows it (the chip on a **Toast**, from `OmnyForever_DustBuster.VerdictFor`), it never works one out itself.
_Avoid_: Recommendation, rating
