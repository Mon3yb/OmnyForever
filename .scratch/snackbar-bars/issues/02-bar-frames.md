# 02: A frame per Bar (fork)

**What to build:** The Setup that shows is split over the Bars on screen. Each Bar has its own frame, secure buttons, place and anchor in the Core's layout editor. Bar 1 is the frame and anchor it always was.

**Blocked by:** 01

**Status:** ready-for-human (built in 0.3.12; proposals P3, P4 and P7 of the spec wait for the user)

- [x] `UI/Bar.lua`: one table per Bar in place of the file's variables; `Bar.Rebuild` lays every Bar out, makes the frame of an added Bar and empties that of a removed one.
- [x] Every change of Bars in combat waits for `PLAYER_REGEN_ENABLED`, a new frame included.
- [x] Anchors: `SnackBar.Bar` as before, `SnackBar.Bar<n>` when Bar n first exists; a removed Bar's anchor is left out of the editor and of Move...; "Bar" becomes "Bar 1" with several.
- [x] Bag Mode: everything on Bar 1.
- [x] `Bar.Frame(n)` for what docks to a Bar (the Reagent Strip).
- [x] Smoke: adding, splitting, moving one Bar, combat, Bag Mode, removing.

## Comments

### 2026-12-27: the anchor of a removed Bar

The Core cannot unregister an anchor. The descriptor of a removed Bar loses `size` and `module` and gets them back when the Bar returns. It relies on two things in the Core: the editor's `collect` skips a descriptor without a size function, and the Hub lists a Module's anchors by `module`. A `Core.UnregisterAnchor` would not depend on either; left out because the Core is upstream's.
