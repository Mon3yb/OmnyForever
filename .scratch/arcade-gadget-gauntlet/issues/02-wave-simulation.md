# 02: The Wave, as pure rules

**What to build:** The heart of the game as a pure module that runs under `luajit` without the game: a **Lane** with its **Towers** and a queue of **Creeps** goes in, the **Wave** runs step by step, and out come the **Lives** it cost and how far the Creeps got. The same input always gives the same result on every client. It is a port of `makeLane`, `stepLane` and `simulate` of the prototype (`.scratch/arcade-gadget-gauntlet/prototype.html`), with the numbers of the spec's "Rules".

**Blocked by:** None. (Ticket 01 may change the Send limit or the pack size; both are numbers in one table.)

**Status:** ready-for-agent

- [ ] One table of numbers (match, Towers, Creeps, path, Spots, Flyer line), the only place they stand; the spec's tables are its source.
- [ ] A Wave runs in fixed steps of 1/60 s: Creeps enter in queue order, walk the path (Flyers fly the straight line), Towers shoot the Creep furthest along within range.
- [ ] Armour is taken off every hit, at least 1 damage stays; health grows 30 % and armour 15 % of their base each Round; Arcane ignores armour.
- [ ] Cannon: splash, and every Creep it hits has no armour for 2 s. Frost: slows a group, Flyers too, and prefers a Creep that is not slowed yet. Cannon cannot hit Flyers.
- [ ] A Swarm pack is 4 Creeps at half a Life each; the Lives of a Wave are rounded down. **Enrage** from Round 8: 1 more Life per Creep that gets through, half a Life more for a Swarm creep.
- [ ] The result holds the Lives lost, which kinds got through, and the sum of how far every Creep got (for the tie-break).
- [ ] Exact like the other board games (`Core/Sim.lua`): only `+ - * /` and `sqrt`, no trigonometry, distances compared squared, positions rounded as there.
- [ ] Tests, one case each: same input, same result; armour; crack; slow; splash; Flyers and Cannon; Enrage; a single leftover Swarm creep costs nothing; an empty queue ends at once; the longest possible Wave ends within a known number of steps.

**To look at in game:** nothing; this ticket has no UI.

## Comments
