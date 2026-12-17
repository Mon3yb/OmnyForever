# 01: Loading guard

**What to build:** `snapshot.loading` in the adapter (Rules: `../spec.md`, "Loading"), the Engine skips every decision while it is set, a re-evaluation after the settle time. Fixes the reported bug on its own (both cases), so it can ship as 3.0.2 before the Baseline.

**Blocked by:** none

**Status:** resolved

- [x] Test-first: the two cases of the problem statement as regression tests in `tests/engine_spec.lua` (red against 3.0.1, green after).
- [x] Adapter + Main (events `PLAYER_LEAVING_WORLD`, settle timer), smoke test.
- [x] CHANGELOG, TOC, in-game check in `docs/PLAN.md` (Scholo -> Strat -> Ironforge).

## Comments

- 2026-12-17: built as BetaCarrot 3.0.2. `snapshot.loading` from PLAYER_LEAVING_WORLD until 1.5 s after PLAYER_ENTERING_WORLD, no backpack, or no map outside an instance; the Engine returns early (`result.loading`). No retry loop while "no map" persists (zone and bag events trigger again). In-game check: PLAN "3.0.2".
