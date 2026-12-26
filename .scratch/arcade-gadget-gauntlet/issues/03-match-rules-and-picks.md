# 03: A match: Picks, gold, Lives, winner, behind the games interface

**What to build:** Gadget Gauntlet as a game the Session can play, without its board yet: a state, a **Pick** each Round, both Picks resolved into the next state, a winner at the end. It sits behind the functions of `Core/Games.lua` like the other board games, so Challenge, Practice, looking on and the checksum work without knowing the game. Port of `newPlayer`, `applyPlan` and `finishRound` of the prototype.

**Blocked by:** 02

**Status:** resolved (2026-12-26)

- [x] A game key (suggested: `gauntlet`), name "Gadget Gauntlet", marked experimental, with blurb and Rules in words.
- [x] Round 0 like the other board games (a random number each). Both players start with 20 Lives, 120 gold and an empty Lane.
- [x] A **Pick** is text: the build, upgrade and sell actions in order, then the Creep queue. It stays well under 100 bytes with 9 Spots and 12 Creeps; a test checks the longest one.
- [x] CanPlay refuses, with a reason: more gold spent than there is, a Spot used twice, an upgrade past level 3, a sell of nothing, more Creeps than the **Send limit** (6 in Round 1, one more each Round, at most 12).
- [x] Selling gives half of what was spent in earlier Rounds and all of what was spent this Round.
- [x] Resolve runs both Waves (ticket 02) and settles: Lives, **Income** (per Creep sent, for the rest of the match), gold (60 + 12 × Round + Income), unspent gold kept.
- [x] End: a player at 0 Lives or below, or after Round 10. More Lives wins; equal Lives: whose Creeps got further in total (`reach` of ticket 02: one that got through counts its Lives); equal there: a Draw.
- [x] When the Pick time runs out, the plan as it stands is the Pick; an empty one counts as missed (Auto).
- [x] Concede, Serialize (for the checksum), Open (never), Detail for the Scores (suggested: Rounds a win took, Lives left).
- [x] Registered as a game for a Duel, not a side game (no `side`): `Games.ForDuel` and `Games.Offered` return it (Arcade 0.11.0).
- [x] **Options before a game** (`Core/Setup.lua`): Pick time (usual 60 s) and wave speed (usual ×2; ×1 and ×4). RevealTime is how long the longer of the two Waves is shown: its steps at that speed, and after 12 s shown the rest at four times that speed (spec, "Wave length in WoW"). A test checks the longest Wave (`Gauntlet.MAX_STEPS`) stays under 31 s at ×1.
- [x] A client that does not know the game declines with "version", as for every newer game; the other games keep working with it.
- [x] Tests: a whole match from Picks alone; every refusal of CanPlay; the tie-break; both falling in the same Round; the options on the wire; games and setup specs cover the new game.

**To look at in game:** nothing yet; the board comes with tickets 04 and 05.

## Comments

**2026-12-26, built.** The match is the second part of `OmnyForever_Arcade/Core/Gauntlet.lua` (no new file, no TOC line); the game is registered in `Core/Games.lua` as `gauntlet`, its two options are in `Core/Setup.lua`. `tests/gauntlet_match_spec.lua` (17 cases) is in `tests/run.lua`; one case each was added to `tests/games_spec.lua` and `tests/setup_spec.lua`. `tests/run.lua` 555 passed (535 before), `tests/smoke.lua`, `tests/tocs.lua` and `tests/news.lua` pass. No board, bot, poster, Stats fields, XP, News, version bump or CHANGELOG. Not installed in the game.

- **State**: `{ round, speed, p[1..2], winner }`, a player `{ lives, gold, income, reach, towers[spot] = { type, level, old, fresh }, sent }` (`income` is the prototype's `bonus`, `sent` its `lastSent`).
- **Pick**: two characters an action (Spot, then `a c f x` to build Arrow, Cannon, Frost, Arcane, `u` to upgrade, `s` to sell), then `/`, then a letter a Creep (`r s b y`): `1a1u4s/rrsb`; `/` is the empty plan. `Gauntlet.Encode`, `Decode`, `Apply(player, plan, round)` (the player with the plan applied, or nil and why), `UpCost`, `SellValue`, `Gold(player, round)` are there for the board and the bot.
- **Resolve** gives `last = { planned[seat] (towers, queue and gold after the Pick), waves[seat] (the Result of the Wave on seat's Lane), steps (of the longer Wave), speed, after }`. Ticket 05 makes its Lanes from `planned`.
- **RevealTime** is `Gauntlet.ShowTime(steps, speed)`: 30.2 s at x1, 19.6 s at x2, 14.3 s at x4 for `MAX_STEPS`.
- **Options**: `w` wave speed (1, 2, 4; usual 2) and `t` time to plan (45, 60, 90; usual 60): `gauntlet;w4;t90`.

Differs from the prototype or the spec, or worth knowing:

1. **A Pick can sell.** The prototype's plan has only builds and upgrades (a sale changes its player at once). Here a sale is an action of the Pick, in order with the others, so "sell the Arrow, build an Arcane on its Spot with the gold" is one Pick.
2. **"A Spot used twice"** is read as: building on a Spot that has a Tower ("Spot taken"). A Spot sold earlier in the same Pick is free again, and one Spot may be upgraded twice.
3. **At most 36 actions a Pick** (`N.MAX_ACTS`, four a Spot: sell, build, upgrade twice), else "too many actions". Without it, building and selling the same Tower over and over would make a Pick as long as one likes. The longest Pick is then 85 bytes (72 + 1 + 12). For ticket 04: the board should take a build of this Round back out of the plan instead of adding a sale to it; both cost nothing, but only the first keeps the plan short.
4. **Gold is checked action by action**, in the Pick's order, as the prototype's buttons do: a sale must come before what its gold pays for.
5. **An empty plan counts as missed only if the board does not hand it to the Session as a draft.** The Session picks any draft it has when the time runs out and counts that as not missed. `Gauntlet.Draft(plan)` gives the text, or nil for an empty plan; ticket 04 should pass exactly that to `Session:SetDraft`. The Session itself is unchanged.
6. **Tie-break without a tolerance.** The prototype calls reach within 0.001 a Draw. Here every Wave's reach is rounded to 1/1024 (ticket 02), the sums are exact, and they are compared as they are: a lead of 1/1024 wins.
7. **Lives go below 0** in the state (as in the prototype) and are compared so when both fall in one Round. The board should show 0.
8. **RevealTime has no lead or tail**: a Round in which nobody sends a Creep is shown for 0 s. If the board wants a moment to show what a Round cost, ticket 05 adds it here (the limit of 31 s at x1 leaves 0.8 s).
9. **Detail** is `{ rounds, lives }` of a win the other did not give away. Unlike "turns" of the other games it also counts with other options, since they only set times. The Stats fields for it come with ticket 06.
10. **Not in `Games.ORDER`**, so the Scores, the tab and the lists of Challenge and Practice do not show it yet; `Games.Get`, `ForDuel` and `Offered` know it. Ticket 06 adds it there with its Stats fields and poster. `tests/stats_lobby_spec.lua` pins the list as it is.
11. **No bot and no board, and nothing stands in for them.** `NewBot` is nil, so a Training Dummy cannot play it (ticket 07), and `ns.Boards.gauntlet` is nil. No list offers the game, so neither is reached in the game, with one exception: two clients that both have this build can challenge each other to it by hand, and the game window then has no board to draw. Not tried in game.
12. `onBoard` in `Core/Games.lua` now keeps a board game's own `RevealTime` (the others still get `Sim.Duration`), and `tests/harness.lua`'s `loadCore` loads `Gauntlet` and takes an optional function called after each file (used to make a client that does not know the game).
13. Wave speed is written "x2" in the game's texts, not "×2", to stay with plain characters in the Lua files.
14. The values offered for the time to plan (45, 60, 90 s) are my choice; the spec only fixes the usual 60 s.
