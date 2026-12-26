# 02: The Wave, as pure rules

**What to build:** The heart of the game as a pure module that runs under `luajit` without the game: a **Lane** with its **Towers** and a queue of **Creeps** goes in, the **Wave** runs step by step, and out come the **Lives** it cost and how far the Creeps got. The same input always gives the same result on every client. It is a port of `makeLane`, `stepLane` and `simulate` of the prototype (`.scratch/arcade-gadget-gauntlet/prototype.html`), with the numbers of the spec's "Rules".

**Blocked by:** None. (Ticket 01 may change the Send limit or the pack size; both are numbers in one table.)

**Status:** resolved (2026-12-26; one question on the tie-break count is open, see Comments)

- [x] One table of numbers (match, Towers, Creeps, path, Spots, Flyer line), the only place they stand; the spec's tables are its source.
- [x] A Wave runs in fixed steps of 1/60 s: Creeps enter in queue order, walk the path (Flyers fly the straight line), Towers shoot the Creep furthest along within range.
- [x] Armour is taken off every hit, at least 1 damage stays; health grows 30 % and armour 15 % of their base each Round; Arcane ignores armour.
- [x] Cannon: splash, and every Creep it hits has no armour for 2 s. Frost: slows a group, Flyers too, and prefers a Creep that is not slowed yet. Cannon cannot hit Flyers.
- [x] A Swarm pack is 4 Creeps at half a Life each; the Lives of a Wave are rounded down. **Enrage** from Round 8: 1 more Life per Creep that gets through, half a Life more for a Swarm creep.
- [x] The result holds the Lives lost, which kinds got through, and the sum of how far every Creep got (for the tie-break).
- [x] Exact like the other board games (`Core/Sim.lua`): only `+ - * /` and `sqrt`, no trigonometry, distances compared squared, positions rounded as there.
- [x] Tests, one case each: same input, same result; armour; crack; slow; splash; Flyers and Cannon; Enrage; a single leftover Swarm creep costs nothing; an empty queue ends at once; the longest possible Wave ends within a known number of steps.

**To look at in game:** nothing; this ticket has no UI.

## Comments

**2026-12-26, built.** `OmnyForever_Arcade/Core/Gauntlet.lua` (`ns.Gauntlet`), one TOC line after `Core\Hockey.lua`, `tests/gauntlet_spec.lua` (17 cases) in `tests/run.lua`. No game registration, no UI, no bot, no version bump, no CHANGELOG or News line. `tests/run.lua` 535 passed (518 before), `tests/smoke.lua`, `tests/tocs.lua` and `tests/news.lua` pass.

- `Gauntlet.N` is the one table of numbers: match, gold, `TOWERS`, `CREEPS`, `PATH`, `SPOTS`, `FLY`, and the times of a Wave (`STEP`, `FIRST_SPAWN`, `SPAWN_GAP`, `SWARM_GAP`). The gold numbers are not used yet; they stand there for ticket 03.
- `Gauntlet.Lane(towers, queue, round)` makes a Lane, `Gauntlet.Step(lane)` runs one step of 1/60 s, `Gauntlet.Result(lane)` gives `{ lives, leak, through = { kind = count }, reach, steps }`, `Gauntlet.Run(towers, queue, round)` does all three. `towers[spot] = { type, level }`, Spots 1 to 9; a queue is a list of kinds. Also `Gauntlet.SendLimit(round)`, `Gauntlet.At(d)`, `Gauntlet.FlyAt(d)`, `PATH_LENGTH`, `FLY_LENGTH`, `MAX_STEPS`.
- For ticket 05: `lane.onShot(tower, creep, def)`, if set, is called for every shot, and `lane.creeps` holds what the board draws (x, y, hp, max, slowUntil, crackUntil against `lane.t`). The rules do not use the hook.
- **Same as the prototype.** Twelve fixed Waves (Rounds 1 to 10, every Tower and Creep, with and without Lives lost) were run through `makeLane` and `stepLane` of the prototype at 1/60 s in a browser and through the port: leak, kinds through, steps and reach are the same doubles, to the last digit. Eight of them stand in the spec as "fixed Waves end as in the prototype".

Differs from the prototype, or worth knowing:

1. **Steps of 1/60 s only.** The prototype's `simulate` (what its bots and the balance results in the spec used) steps 1/30 s; only its visible Wave steps 1/60 s. On the twelve Waves the Lives lost were the same at both, the reach differed in the second or third decimal. The balance numbers of the spec were therefore measured on a slightly different Wave than the game will run; ticket 09 measures again anyway.
2. **`reach` is rounded to 1/1024 in the result** (`Sim.Round`), the one number that outlives a Wave, so that the sum over a match is exact and short on the wire. Positions inside a Wave are not rounded: nothing of them is kept, both clients compute the same doubles, and rounding them would move shots at the edge of a range away from the prototype. That is how I read "positions rounded as there"; say so if every position should be rounded each step.
3. **Time is a sum of 1/60, as in the prototype,** not a count of steps. So a gap of 0.5 s is 30 or 31 steps and a Cannon shoots every 59 to 61. It is the same on every client. Counting whole steps would be tidier (every time in the tables is a whole number of steps) but would no longer match the prototype step for step; not done.
4. **`MAX_STEPS` = 5082** (84.7 s) replaces the prototype's guard of 6000 steps: the last of 12 Brutes enters after 6 s and crosses at 30 % speed all the way. The longest Wave found (12 Brutes against nine Frost level 3) takes 4626 steps, since the Frosts do not reach all of the path. At wave speed x2 that is 38 s, not the "about 12 s at most" of the spec's decided question 4; that holds for Waves without much Frost (12 Swarm packs, no Towers: under 1700 steps).
5. No `fx` list for drawing; `onShot` stands in for it.

**Open question (spec against prototype): what a Creep that got through counts for the tie-break.** The spec says "1 if it got through; a Swarm creep counts half". The prototype adds the Creep's Lives: Runner 1, Swarm creep 0.5, Brute 2, Flyer 2, while a Brute shot at 99 % of the way counts 0.99. The port follows the prototype (the bot's defence also weighs this number), in one line of `Gauntlet.Step` marked with a comment, and the spec "the result says how far the Creeps got" pins it. If the spec is meant, that line becomes `weight(def)` and two expected numbers in the spec change.
