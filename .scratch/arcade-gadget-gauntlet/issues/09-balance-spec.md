# 09: Balance test

**What to build:** A balance test for Gadget Gauntlet in the Arcade's test run, like `tests/bot_spec.lua` for the Class Duel: bot against bot over many seeded matches, with bands that fail the run when the numbers drift. It is the guard for every later change to the numbers in ticket 02's table.

**Blocked by:** 08

**Status:** ready-for-agent

- [ ] Seats: over at least 200 matches neither seat wins more than 56 %.
- [ ] Draws: at most 5 %.
- [ ] Length: the average is between 6.5 and 9 Rounds, and not more than 60 % of matches go the full 10.
- [ ] Ban test: with one Tower forbidden to one seat, that seat still wins at least 25 % and at most 55 %, for each of the four Towers. No Tower is required and none is better left out.
- [ ] Difficulty steps: Normal beats Easy and Hard beats Normal in at least 65 % each.
- [ ] The bands are numbers at the top of the test, with the prototype's results beside them (spec, "Testing Decisions").
- [ ] The test runs in a time that fits the normal test run; if it does not, it is a separate command that the docs name.
- [ ] Where the Lua port lands outside a band that the prototype met, the difference is written into this file before any number is changed.

**To look at in game:** nothing.

## Comments
