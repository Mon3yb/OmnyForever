# 14: Auto-start on dungeon entry

**What to build:** An option that starts a Session when the character enters a dungeon, beside the one at the first loot (asked by the user, 2026-12-24).

**Blocked by:** 13

**Status:** ready-for-human

- [x] `Core/Visit.lua` (pure, test-first), `Session.Hold`, the switches and Auto-stop's minutes on the card, `/gd auto dungeon`.
- [x] GLOSSARY, SPEC, CHANGELOG, TOC 0.17.0.
- [ ] In-game check.

## Comments

### 2026-12-24: the design

Two independent proposals (Fable, Astra) agreed on the core: two switches, one Session over resets and ghost runs, the end at the exit. From Fable: the visit, the row on the card, going on after a disconnect. From Astra: Stop also keeps loot from starting one, no Session without loot, a mistyped `/gd auto` switches nothing. Left out: a line on the running card that says when Auto-stop comes, an own time for dungeons, "only alone".

**In-game check**

1. Switch on, into a dungeon: the Session starts, once, with the right zone; the switch `Auto reset instance` is there.
2. Out, reset, in again: the same Session.
3. Die, release, run back: the same Session. Spirit healer: it stops after the minutes.
4. Stop inside, loot: nothing starts. Out and in: it does.
5. Out for good: saved after the minutes, the time ending at the exit.
6. `/gd debug`: the line `Auto-start = ...` with the visit.
