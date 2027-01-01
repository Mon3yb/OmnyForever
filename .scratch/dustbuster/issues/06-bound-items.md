# 06: Bound items always get a Verdict

**What to build:** A bound Disenchantable Item no longer stays blank. On an Enchanter whose skill is too low, its tooltip shows the Disenchant Value and the vendor price, with "bound: needs skill N (you have M)". On a character without enchanting it gets the Verdict Vendor (Badge "V") with its vendor price and "bound: only the vendor (no enchanting on this character)". Whether an item is bound is read in one adapter, and `/dust debug` names where that came from.

**Blocked by:** None

**Status:** resolved

- [x] Pure, test-first: `Who.Can` for bound items (Enchanter with too low a skill, character without enchanting, another Enchanter cannot take a bound item), `Lines.For` for both, `Appraise.Of` end to end.
- [x] `Game.TooltipBound(data, slotID, slotBound)`: item GUID, then the bag slot (only when it holds the hovered item), then a "Soulbound" line, then the bind type; returns the source too.
- [x] Skills the client cannot read: the character's remembered skill counts. At login "no enchanting" for a remembered Enchanter is not believed; the next skill change decides.
- [x] `/dust debug`: the skill reads (event and result), the skill and how it was read, the last tooltip (item, bound, source, Verdict or why none).
- [x] Smoke: all of the above, the "V" Badge on a soulbound item without enchanting.

**In-game checklist** (`/dust debug` after each hover)
1. On the Enchanter (skill 63), hover a soulbound green ilvl 31 or more: "DustBuster: Disenchant" or "Vendor", Disenchant and Vendor values, "bound: needs skill 75 (you have 63)" (the skill by ilvl). An ilvl 30 or less one: "Disenchant" without the skill line.
2. On the character without enchanting, hover a soulbound green: "DustBuster: Vendor", "Vendor 12s 34c", "bound: only the vendor ...", no Disenchant line; the Badge in the bags is "V".
3. A BoE green on the character without enchanting still says "Omny Snack can disenchant it" (or the skill no Enchanter has yet) and shows its Auction Value.
4. `/dust debug`: "last tooltip = item N, bound = true (...)". Note which source shows for a bag item (item GUID, bag slot or Soulbound line) and for an equipped item (character pane). A "bag slot" source on a BoE green that is really soulbound is a bug.
5. `/dust debug`: "skill reads: PLAYER_LOGIN 63, ..." on the Enchanter. A "PLAYER_LOGIN none" followed by "SKILL_LINES_CHANGED 63" means the skills are not loaded at login yet. Note it in the spec.

## Comments

### 2026-12-15: found and fixed (DustBuster 0.6.0), not yet checked in game

**Cause**

- The visibility rule (`Core/Who.lua`) gave a bound item nothing as soon as the player's own skill was not enough. The Enchanter of the account has skill 63 (SavedVariables), and the Required Skill is 75 from ilvl 31 on, so every soulbound green from ilvl 31 up was blank there. On the character without enchanting every soulbound item was blank. That was the spec's "A bound item no one can disenchant gets nothing", and in game it looked like a missing price.
- Two weaker spots on the way to "bound":
  - A tooltip's bag slot was read from the owner's ID and its parent's ID without checking that the slot holds the hovered item. A button whose parent's ID is not its bag (EllesmereUIBags is not verified) could read another slot's `isBound`.
  - A skill the client could not read left the character without a skill, though it was remembered.

**Decisions**

- A bound item on an Enchanter with too low a skill keeps disenchanting as an option, so it can win the Verdict and show "DE". The item is the Enchanter's own and it can skill up, as with "no enchanter has skill N yet" for unbound items. The tooltip says which skill is needed.
- A bound item on a character without enchanting is Verdict Vendor with Badge "V". The basis and price age line is left out there, as no table or price went into it.
- The item's GUID (`C_Item.IsBound`) now comes before the bag slot: it is the client's own state of that very item.
- The remembered skill counts only when the client cannot read the skills, or when it says "no enchanting" at login for a character remembered as an Enchanter (the skills may not be loaded at `PLAYER_LOGIN`). A "no enchanting" on a skill change still forgets the character, as before.
- Code review (Standards + Spec) fixed: "no prices (Auctionator missing)" on a vendor-only Verdict, where no price goes into it; the login read that could forget the Enchanter; `/dust <item link>` says "try again" for an item not loaded yet. Kept: `show` in `Who.Can` (now always true; Appraise keeps the check, so Who can again hide an item without touching Appraise). Kept: the Badge path reads the slot's `isBound` (from the client or EllesmereUIBags) without the item GUID, because the bag slot is the client's own state. Kept: a tooltip that opened before the item's data arrived is not refreshed. `/dust debug` "last tooltip" shows both if they happen in game.

2026-12-31, Marco ticked the check on the in-game list as working (DustBuster 0.9.0 installed): a soulbound green on a character without Enchanting says Vendor with its price, in the bags and in the character window, with the Badge V (step 2).
