# 03: Reagents in the store and a Reagents sub-tab

Status: ready-for-human (built 2026-12-27 on `feature/snackbar-reagents`, not committed; specs and smoke test pass; not seen in game)
Blocked by: 01

Spec: `../spec.md` (What a Reagent is)

## What

- `Core/Reagents.lua`: the store per character (`reagents[itemID] = { on, showAt, want }`), ranges, defaults (on for a Reagent of a known spell), and `Reagents.Shown(counts, dismissed)`: the Reagents at or below Show at that are on and not Dismissed.
- A Reagents sub-tab in `UI/Tab.lua`: one row per Reagent of the class with its icon, name, count in the bags, the switch, Show at and Want.
- GLOSSARY: Reagent, Show at; change "_Avoid_: reagent" under Snack to point to Reagent.

## Done when

- Specs cover Show at (above, at, below, 0), the switch, defaults and bad saved values.
- The sub-tab shows in the smoke test for a class with Reagents and says so for a class without.

## Comments
