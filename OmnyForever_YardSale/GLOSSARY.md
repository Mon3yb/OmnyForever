# YardSale

A **Module** of Omny Forever that sells at a vendor what the player marked, and on request the gear DustBuster rates best for the vendor.

## Language

**Mark**:
What the player decided for an item: **Sell** or **Keep**. It counts for every copy of the item, on all characters. Keep wins over everything, also over the **Verdict**.
_Avoid_: Junk (EllesmereUI's word, a list of its own), PennyPincher's Mark (a price in a list)

**Verdict**:
DustBuster's, see its GLOSSARY. YardSale sells by it only when switched on, only up to the quality chosen, and only when DustBuster says so for the very item (bound or not, an unbound one with a known auction price).

**Worn**:
Gear a character has worn, or that was bound and in its bags the first time YardSale ran there, or came out of its bank. Per character. Never sold by the **Verdict**; a **Mark** still sells it.

**Batch**:
At most ten items (bag slots) sold in a row, two fewer than the vendor's Buyback keeps, so all of it can be bought back. One press of the button, or one by itself per vendor visit. After the first of a visit the button says Continue and sells the next one.
_Avoid_: Sweep, round
