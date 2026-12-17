# 02: Baseline in the Engine and Settings v6

**What to build:** Remembered Items become the lasting Baseline (Rules: `../spec.md`): learning, coming back, missing items kept and reported once; settings version 6 (`remembered` -> `baseline`); `/carrot debug`; GLOSSARY, SPEC, README.

**Blocked by:** 01

**Status:** resolved

- [x] Engine and Settings test-first; the existing Remembered-Item tests adapted (an item that is back stays in the Baseline).
- [x] Missing item: stays, one chat line, comes back once it is in the bags again.
- [x] GLOSSARY / SPEC / README, TOC 3.1.0, CHANGELOG, in-game checks in `docs/PLAN.md`.

## Comments

- 2026-12-17: built as BetaCarrot 3.1.0. Two rules sharpened while building: taking an item off by hand empties the Baseline only when it was the slot's own Baseline item (taking off a fishing pole or a Situation's leftover brings the Baseline back), never for an Off Hand next to a two-handed Main Hand; a set's fishing pole kept by an active Situation is not learned for the Main Hand. Moving the Baseline trinket into the partner slot by hand gives the old slot the pushed-out item. In-game check: PLAN "3.1.0".
