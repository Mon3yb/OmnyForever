# 06: Auto-buy at a vendor and Fill ammo bag

Status: ready-for-agent
Blocked by: 02, 03, 05

Spec: `../spec.md` (Want and Auto-buy, Fill ammo bag)

## What

- `Reagents.BuyPlan(vendorRows, reagents, counts, money, space)` (pure): for each vendor row that is a Reagent switched on with a Want above its count, how many to buy: whole vendor stacks, never above the Want, within money, bag space and limited stock; rows with a price other than money skipped. Returns also what could not be bought and why.
- `Reagents.AmmoBagRoom(bagSlots, ammoID, stackSize)` (pure): free slots × a full stack + the room in started stacks of that ammunition; other ammunition counts as taken.
- The Want of ammunition: a number or "Fill ammo bag" (only with an ammo bag).
- Setting `autoBuy` (off by default) with a switch in the Reagents sub-tab. On `MERCHANT_SHOW`, once per opening: run the plan with `BuyMerchantItem`, then one chat line with what was bought, the cost and what was left out.
- If ticket 02 found that buying needs a click: a "Restock" button at the vendor window in place of buying on the event.
- GLOSSARY: Auto-buy, Fill ammo bag. CHANGELOG, `News.lua`.

## Done when

- Specs cover the plan (rounding, money, space, stock, non-money price, nothing to buy) and the ammo bag room.
- Smoke test: a vendor visit buys with the switch on and nothing with it off; a second `MERCHANT_UPDATE` in the same visit buys nothing more.

## Comments
