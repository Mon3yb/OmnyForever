# 06: Auto-buy at a vendor and Fill ammo bag

Status: ready-for-human
Blocked by: 02, 03, 05

Spec: `../spec.md` (Want and Auto-buy, Fill ammo bag)

## What

- `Reagents.BuyPlan(vendorRows, reagents, counts, money, space)` (pure): for each vendor row that is a Reagent switched on with a Want above its count, how many to buy: whole vendor stacks, never above the Want, within money, bag space and limited stock; rows with a price other than money skipped. Returns also what could not be bought and why.
- `Reagents.AmmoBagRoom(bagSlots, ammoID, stackSize)` (pure): free slots × a full stack + the room in started stacks of that ammunition; other ammunition counts as taken.
- The Want of ammunition: a number or "Fill ammo bag" (only with an ammo bag).
- Setting `autoBuy` (off by default) with a switch in the Reagents sub-tab. On `MERCHANT_SHOW`, once per opening: run the plan with `BuyMerchantItem`, then one chat line with what was bought, the cost and what was left out.
- Buying needs no click (ticket 02), so no "Restock" button. At most one full stack (`GetMerchantItemMaxStack`) per `BuyMerchantItem` call: the plan is a list of calls.
- A failed buy raises no Lua error: the chat line reports what the bag counts say was bought, not what was asked for.
- GLOSSARY: Auto-buy, Fill ammo bag. CHANGELOG, `News.lua`.

## Done when

- Specs cover the plan (rounding, money, space, stock, non-money price, nothing to buy) and the ammo bag room.
- Smoke test: a vendor visit buys with the switch on and nothing with it off; a second `MERCHANT_UPDATE` in the same visit buys nothing more.

## Comments

2026-12-31: ticket 02 is answered. Not tested: whether several calls in a row from one `MERCHANT_SHOW` all go through. Settle that first (a small addition to WowDataProbe); if they don't, make the next call after the bags have updated. With a full quiver, bought arrows go to the normal bags, so Fill ammo bag must not buy more than `Reagents.AmmoBagRoom`.

2026-12-31: built (`Adapter/Vendor.lua`, `Reagents.BuyPlan`, `AmmoBagRoom`, `BuyText`). Each call waits until the bags hold what the one before bought (at most 3 s), so it does not depend on several calls at once going through. The Want number and Fill ammo bag are two things: the switch stands at the foot of the page and the number comes back when it is off. No CHANGELOG or `News.lua` on a feature branch (`docs/agents/fork-workflow.md`). Open, in game: `/probe buy 3 200 2` (WowDataProbe 0.5.3), then a vendor visit with Auto-buy on; an amount between the vendor's bundle and a full stack (Symbol of Kings); the family of an ammo pouch.

2026-12-31, in game: several calls in a row buy, both at once and in turn. Auto-buy with a Want bought 600 of the 719 missing arrows, and Fill ammo bag left a started stack of 86, both because only whole bundles were bought. `/probe buy 3 114` bought 114 (bundle 200), so the plan now buys the exact number. A first visit bought 400 where 600 were due; not reproduced. Likely an older Want, as the box was still being typed in: Auto-buy now takes that number too.

2026-12-31, in game: the exact amounts work, by Want (952) and with Fill ammo bag (952 to 2000). Each 200 landed split over two stacks (48 and 152), so started stacks are now topped up first; not in game yet.

2026-12-31, asked by the user: at level 10 it should buy Sharp Arrows. Built: the best ammunition the vendor sells that the character can use (`isUsable`, item level from the client data), counted by itself; the player puts it in the slot. A decision card offers two other ways (count the old ones too, or only the slot). Not in game yet.

2026-12-31, in game: with the Rough Arrows used up but still in the slot and 200 Sharp Arrows in the bags, the row and the strip showed 0 until the Sharp Arrows were put in the slot. Built: the best carried ammunition stands in then, marked "Not in your ammo slot yet". Not in game yet.

2026-12-31, asked by the user: a row for each kind of ammunition the character can use. Built in place of the one row that followed the slot: own Follow, Show at and Want each, Auto-buy buys the followed ones, no automatic upgrade (a decision card asks whether that is wanted). The old row's numbers move to the kind in the slot. Not in game yet.

2026-12-31, asked by the user: "a setting to always upgrade would be nice too". Built as the switch Always upgrade (setting `ammoUpgrade`, off by default) beside Auto-buy: `Reagents.Upgrade`. It buys and follows the stronger kind; putting it in the slot stays a click. Not in game yet.

2026-12-31, told by the user: vendors don't sell Feathered Arrows, the auction house does; asked for (yes to the question): missing ones like these go on the Auctionator list. Built: such a row says "from the auction house" (bound kinds "not sold"), and followed with a Want it is on the Shopping page and list. What a vendor sells stays off it. Not in game yet.

2026-12-31, asked by the user: "Follow" is called "Show", with centred headings, and each row has its own Auto-buy box in place of the one switch; order Bags, Show, Show at, Auto-buy, Want. Built: saved `buy` for each Reagent; the old setting `autoBuy` is moved once for each character (`Reagents.MoveAutoBuy`). Always upgrade and Fill ammo bag go by Auto-buy; ammunition no vendor sells has no box and goes on the Shopping page by its Want alone. The new window comes from another thread (Simplify SnackBar's settings window). Not in game yet.

2026-12-31, asked by the user: a class reagent stays off the Strip until a spell that uses it is learned, with a marker on the page. A Reagent of an unknown spell was off from the start already, but a tick by hand showed it. Built: `Reagents.MarkUnlearned` (`C_SpellBook.IsSpellKnown`, level from `C_Spell.GetSpellLevelLearned`, updated on `SPELLS_CHANGED`). Auto-buy still buys a ticked one. Not in game yet; to check: that a known passive (Reincarnation 20608) counts as known, and that learning at a trainer shows it at once.

2027-01-01, in game: unlearned Reagents stay off the Strip with the note, and a known passive (Reincarnation) has none. Open: learning a spell without a `/reload` (check snack-reag-learn).
