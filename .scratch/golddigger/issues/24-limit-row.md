# 24: LockedOut's count in the Session window (fork)

**What to build:** While farming a dungeon with a Session, the Session window shows LockedOut's count against the hourly Limit and when the next Free Slot comes.

**Blocked by:** the unmerged GoldDigger 0.24.0 (InstaYoink loot) and 0.24.1 (`DroppedBy`) branches touch `Main.lua`, the TOC and `News.lua` too: rebase after they are merged.

**Status:** ready-for-human (built in 0.24.2 with LockedOut 0.4.3, in-game check open)

## Decided with the user (2026-12-27)

- What: the count and the time, `Instances 3/5` and `next free in 12:34`; the compact bar `3/5` with the rest in its tooltip. Red at the Limit.
- When: from the Session's first dungeon on, outside too, until the Session ends.

## Built

- LockedOut: `OmnyForever_LockedOut.Status()` gives the Entries, the Limit and the seconds until the next slot frees up (nil when none counts down, as in the only instance the character stands in).
- GoldDigger: `Slots.Status` and `Slots.Row` (`Adapter/LockedOut.lua`), `App.LimitView` (marks the Session `dungeon`), the row and the compact count in `UI/SessionWindow.lua`.
- Tests: `tests/limit_spec.lua`, a block in each Module's `tests/smoke.lua`.

## To check in game

- [ ] The row appears on entering a dungeon and stays after leaving it.
- [ ] The time matches LockedOut's tab and tooltip.
- [ ] Compact bar: `3/5` does not overlap the buttons; its tooltip; dragging and right-click on it.
