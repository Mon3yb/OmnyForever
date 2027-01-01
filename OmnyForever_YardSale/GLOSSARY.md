# YardSale

A **Module** of Omny Forever that sells at a vendor what the player marked, and, for each rarity switched on, what needs no mark.

## Language

**Mark**:
What the player decided for an item: **Sell** or **Keep**. It counts for every copy of the item, on all characters. Keep wins over everything, also over the **Verdict**.
_Avoid_: Junk (EllesmereUI's word, a list of its own), PennyPincher's Mark (a price in a list)

**Rarity switch**:
One for each quality from grey to legendary, all off at first. On, items of it go without a **Mark**: grey ones all, the others only by the **Verdict**. In the tab such an item shows AUTO. Gear that binds when equipped and is not bound yet has a switch of its own on top, off at first: it would go, and shows BOE, because a vendor gives it back soulbound.

**Verdict**:
What the vendor pays best for: armor and weapons, no tools, and only when DustBuster says so for the very item (bound or not, an unbound one with a known auction price). Green to epic is DustBuster's own Verdict, see its GLOSSARY, so it is also the vendor where the auction house pays a little more, but not enough for the deposit at stake; white and legendary cannot be disenchanted, so DustBuster only compares vendor and auction house.

**Worn**:
Gear a character has worn, or that was bound and in its bags the first time YardSale ran there, or came out of its bank. Per character. Shown as WORN in the tab, next to QUEST (quest item), SET (equipment set, or gear of a BetaCarrot Situation or its Baseline) and SAFE (pinned, protected or refundable): what YardSale keeps without a **Mark**. Never sold by the **Verdict**; a **Mark** still sells it, as it does a quest item, but only with a press of the button: a Mark is for all characters, and here it may be the second set. Grey worn gear goes with its switch, also only with a press.

**Batch**:
At most ten items (bag slots) sold in a row, two fewer than the vendor's Buyback keeps, so all of it can be bought back. One press of the button, or one by itself per vendor visit, unless it would push what YardSale sold in the last ten minutes out of Buyback (a vendor closed and opened again). After the first of a visit the button says Continue and sells the next one.
_Avoid_: Sweep, round

**Clash**:
Another AddOn is set to sell by itself when a vendor opens, and so is YardSale. It does not know the **Marks** and can push a **Batch** out of Buyback, so YardSale's own sale waits until the player chose which of them does it. The button is not held back.
