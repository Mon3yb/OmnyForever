# InstaYoink

A **Module** of Omny Forever that empties a loot window the moment it opens, leaves on purpose what the player should decide on, and (from slice 2) shows what was looted and what it is worth.

## Language

**Yoink**:
Emptying one loot window the moment it opens, with the game's loot window hidden: every slot that is not **Left Behind** is looted, last to first, and the window is read again for slots that lag until it closes. Only when the game would auto-loot the window (the auto-loot setting, flipped while its modifier, Shift, is held) and Fast Loot is on.
_Avoid_: Auto-loot (that is the game's setting), fast loot (the switch), sweep, grab

**Left Behind**:
A slot a **Yoink** does not loot on purpose: a BoP item by the BoP setting (Off / In a group / Always; an item whose bind type the game has not loaded yet counts as BoP; quest items never), an item master loot hands out (at or above the threshold), an item once the bags are full, or a slot still there after its tries (a leftover). As soon as anything is Left Behind the loot window shows with it, so nothing is swallowed.
_Avoid_: Skipped, ignored, filtered, kept

**Feed** (slice 2):
The stack of **Toasts** at the bottom right that shows what the player looted, newest on top, at most 6.
_Avoid_: Loot log, ticker, history (no session totals: those are GoldDigger's)

**Toast** (slice 2):
One line of the **Feed**: a looted item with its icon, name in its quality colour, count, vendor and auction price of the stack and DustBuster's Verdict, or looted money; it fades after a few seconds. The BoP hint Toast names a BoP item still lying in the loot window; it stays until the window closes or the item is taken.
_Avoid_: Popup, notification, alert (LootBoss's Alert is something else)

**Merge** (slice 2):
The same item (or money) looted again while its **Toast** is shown counts up on that Toast instead of a new one; its time starts over. The BoP hint never merges.
_Avoid_: Stack (the item stack in the bags), combine, group
