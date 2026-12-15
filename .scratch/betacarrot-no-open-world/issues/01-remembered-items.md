# 01: Free Slots and Remembered Items instead of Open World

**What to build:** remove Open World from the Engine, the Situations, the Settings and the tab; Free Slots and Remembered Items in the Engine (test-first); settings version 5 (drop `assignments.OpenWorld` and the order's entry without breaking the other Situations, the Priority or Battleground above Mounted, Q21; Open World items a Situation had replaced become Remembered Items once). Rules: `../spec.md`, BetaCarrot SPEC "Extension 2026-12-15".

**Blocked by:** none

**Status:** resolved

- [x] Engine and Settings test-first (`tests/engine_spec.lua`, `tests/settings_spec.lua`), smoke test updated; the trinket case is a regression test.
- [x] GLOSSARY, SPEC, README, TOC 3.0.0, in-game checks in `docs/PLAN.md`.
- [ ] In-game check (PLAN, "3.0.0 – no Open World, Remembered Items").

## Comments

- 2026-12-15: built as BetaCarrot 3.0.0. Review found a race (a Situation ending while its own swap was still in flight forgot the Remembered Item, so the Carrot stayed on); fixed with the in-flight arrivals check and a test.
