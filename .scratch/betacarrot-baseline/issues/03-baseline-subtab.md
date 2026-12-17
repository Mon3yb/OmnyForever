# 03: Baseline sub-tab

**What to build:** a read-only sub-tab "Baseline" in the BetaCarrot tab, one card per Equipment Slot (icon, name, state: worn now / comes back when <Situation> ends / missing / empty / unknown), refreshed with the Engine result. Cards like the other Omny tabs.

**Blocked by:** 02

**Status:** resolved

- [x] Card state as a pure function, test-first.
- [x] Sub-tab UI, smoke test.
- [ ] In-game check in `docs/PLAN.md`.

## Comments

- 2026-12-17: built in BetaCarrot 3.1.0 as a pinned "Baseline" row below the Situation list instead of a third sub-tab (the Baseline belongs to no Situation; next to Gear | Conditions the heading would name one). `Core/BaselineView.lua` decides the card state (tests/baseline_view_spec.lua). In-game check: PLAN "3.1.0" point 8.
