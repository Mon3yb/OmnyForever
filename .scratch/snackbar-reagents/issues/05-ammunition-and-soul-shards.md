# 05: Ammunition and Soul Shards as Reagents

Status: ready-for-human (built 2026-12-31, tests pass; not seen in game)
Blocked by: 02, 03

Spec: `../spec.md` (Ammunition, Soul Shards)

## What

- Ammunition: the item in the ammo slot is a Reagent of every character with a bow, gun or crossbow equipped; counted with `GetInventoryItemCount("player", 0)` (ticket 02). An empty ammo slot with such a weapon shows with 0. It follows a change of the ammunition in the slot.
- Soul Shards (6265) for warlocks: count and Show at; the Want box is not shown.
- Both listed in the Reagents sub-tab with the others.

## Done when

- Specs: the ammunition Reagent changes with the slot, 0 with an empty slot, none without a ranged weapon; Soul Shards take no Want.

## Comments

2026-12-31: ticket 02 is answered for ammunition. How Soul Shards count was not tested (no warlock at hand); check it in game once built.

2026-12-31: built. Chosen without asking, to be confirmed: Show at 200 for ammunition (a fifth of a stack, 40, is gone in one fight), and only hunters follow it from the start. Soul Shards needed nothing more: they are in the shipped list, count by `GetItemCount`, take no Want.
