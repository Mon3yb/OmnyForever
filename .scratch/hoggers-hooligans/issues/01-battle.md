# 01: The Battle

**What to build:** The pure heart of Hogger's Hooligans: the data of the 15 Hooligans (Gang, cost, health, damage, attack time, range, ability, the two-Star numbers) and the four Gang bonuses, and a Battle that takes two armies (Hooligan, Stars, field) and returns who won, who is still standing and a recording of it. No chance in it; whole numbers only; the rules are in the spec ("The game", "Battle").

**Blocked by:** None (can start immediately)

**Status:** needs-triage

- [x] Data of all 15 Hooligans and the Gang bonuses at 2 and 4, as the spec's table says. The numbers are a first guess; ticket 04 tunes them.
- [x] Battle, test-first: nearest enemy, one field per step, attack in range, all damage of a tick lands together, Rage sets off the abilities, ends when one side is gone or after 30 seconds as a draw.
- [x] Every ability has a test that shows it doing what the table says. Skeletons, raised Ghouls and the small golem are marked so they do not count as standing.
- [x] The same two armies give the same result every time; mirrored armies give the mirrored result.
- [x] The recording has what `Sim.Playback` needs (frames, events, lead, tail) and stays small enough to be made without a stutter.

## Comments

Built 2026-12-26 (`Core/Battle.lua`, tests in `tests/hooligans_spec.lua`); not committed. It is 16 Hooligans, not 15: the spec's table always had four per Gang. Mirror-fairness is by construction: every Hooligan decides on what the tick began with, and steps, damage, healing and marks land together at the tick's end; ties go by a Hooligan's place as its own side counts it. Tested over 150 random pairs of armies. Heals land before damage in a tick. A raised one that finds its field taken is not raised (a Necromancer keeps its skeleton for the next ally).
