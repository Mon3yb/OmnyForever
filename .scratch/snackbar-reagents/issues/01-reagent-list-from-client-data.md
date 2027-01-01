# 01: The Reagents of each class, from Forever's client data

Status: ready-for-human (done 2026-12-27: `tools/snackbar_reagents.py` in wow-data, 33 reagents in `Core/Reagents.lua`, FACTS.md updated; wow-data not committed)

Spec: `../spec.md`

## What

A generated list `class -> { itemID, spells that use it, amount per cast, full stack }` for `Core/Reagents.lua`, with a default Show at per item.

## How

- In the wow-data repo, a tool next to `tools/snackbar_gains.py` (`tools/snackbar_reagents.py`): `SpellReagents` (`Reagent_n`, `ReagentCount_n`) joined with the class spells (`SkillLineAbility` of the class skill lines) and `ItemSparse` (name, stack size). Fetch missing tables with `tools/db2.py fetch`.
- Leave out profession recipes and spells no player class has.
- Seen in build 1.60.1.71619 on 2026-12-27: Ankh 17030, Symbol of Kings 21177, Arcane Powder 17020, Infernal Stone 5565, Soul Shard 6265, Rough Arrow 2512 and Light Quiver 2101 all exist; `SpellReagents` has about 3300 rows.
- Soul Shards and ammunition may not come out of `SpellReagents` like the others: if so, list them by hand outside the generated block (as `Gains.POTIONS`).
- Write the output as a generated block in `Core/Reagents.lua` and add the facts (with source and date) to `forever/FACTS.md`.

## Done when

- The list is in the module with a spec that checks a few known pairs (shaman: Ankh; paladin: Symbol of Kings; mage: Arcane Powder and the two runes).
- FACTS.md names the tables and the build.

## Comments
