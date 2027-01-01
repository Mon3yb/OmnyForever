# 07: Warn when EllesmereUI buys the same Reagents

Status: ready-for-human
Blocked by: 06

Asked for by Marco, 2027-01-01: with Auto-buy on, warn that it clashes with EllesmereUI's own restock and let the player decide which one buys.

## Why

EllesmereUI 10.2.9 (`EllesmereUIForeverEssentials_Restock.lua`, "Restock at Vendors") buys class reagents, water and ammunition on `MERCHANT_SHOW`, as Auto-buy does. Both count the bags before either purchase is in them: 2 Ankhs, EllesmereUI up to 5 and SnackBar up to 6, gives 9. Read from the code, not seen in game.

## What was built

- `Reagents.Clashes` / `HoldClashes` (pure), `Adapter/Ellesmere.lua` (reads and switches its goods through `EllesmereUI._Restock`, no public interface: a changed one counts as no clash), `UI/Clash.lua` (the window), `App.ResolveClash`.
- Until the player chooses, Auto-buy leaves out what clashes. The window opens when Auto-buy is ticked for such a Reagent, at a vendor who sells it, and from "Choose who buys" on the Shopping page; the row says so too.
- "SnackBar buys them" switches those goods off in EllesmereUI (for the class: it keeps one list for each class) and buys what is missing if the vendor is still open. "EllesmereUI buys them" takes the tick from Auto-buy.
- Not covered: Polestar's Restock button, as it buys only on a click.

## Still to see in game

- At a vendor with Ankhs on the shaman: the window comes, and SnackBar buys none before the choice.
- After "SnackBar buys them": EllesmereUI's Ankh is off in its settings, also after a `/reload`, and the next visit ends at the Want.
- After "EllesmereUI buys them": the tick under Auto-buy is gone.
- How the window and the line on the Shopping page look.
