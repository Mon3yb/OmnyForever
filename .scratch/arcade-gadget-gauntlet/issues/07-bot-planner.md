# 07: A bot to practise against

**What to build:** The Training Dummy can play Gadget Gauntlet at one level (the later "Normal"). It plans like the prototype's bot: it tests its **Lane** against a few concrete Waves and adds the Tower or upgrade that helps most per gold; then it picks the send that pays best with what is left. Port of `threatWaves`, `defenceCost`, `greedyDefence` and `smartPick` (without the Hard parts) of the prototype. Pure, with a seeded random sequence.

**Blocked by:** 03

**Status:** ready-for-agent

- [x] NewBot(state, seat, random) with :Step(), :Done() and :Choice(), like the other board games' bots: the planning is spread over frames, at most about 3 ms a frame.
- [x] Defence: against a full Wave of each Creep, what the other sent last Round, and one mixed Wave; one step at a time, each the one that lowers the expected loss most per gold.
- [x] Attack: a set of sends tried against the other's Lane as it stands; the one that pays best in Lives, Income and gold kept.
- [x] It never sees the other's Pick of the Round.
- [x] Practice against the Training Dummy works for the game; such matches are not recorded, as for the other games.
- [x] Tests: the bot's Pick always passes CanPlay; bot against bot ends every match; a fixed seed gives the same match.
- [x] A count in the test output of how many simulation steps a Pick needs in Round 1, 5 and 10, as the measure for the frame budget.

**To look at in game:** does the client stay smooth while the bot plans, also in the late Rounds? How long does it take to lock in?

## Comments

Built on `feature/arcade-gadget-gauntlet-bot` (on `cff4518`, ticket 05). Not pushed, not installed.

- **`Core/GauntletBot.lua`** (new, in the TOC after `Core\Gauntlet.lua`: a full client restart when installed). `ns.Gauntlet.Bot`: `DIFFS`, `TACTICS`, `DrawTactic(diff, rnd)`, `Pick(st, seat, random, keep)` (the Pick at once, with `{ steps, runs }`), and `Gauntlet.NewBot(st, seat, random, keep)` with `:Step()`, `:Done()`, `:Choice()`.
- **A port of the prototype's planner**, part by part: `threatWaves`, `defenceCost`, `greedyDefence`, `structuredSends`, `topSends`, `predictDefence`, `smartPick`, `DIFFS`, `TACTICS`, `drawTactic`, with the same numbers and the same order of Creeps and Towers. On the order of the task this is wider than the ticket: all three difficulties and the seven Tactics are in the planner, which is the planner half of ticket 08. What is left of 08: the difficulty as an option before a practice match, the Tactic named in the result, its tests of what is shown.
- **Difficulty and Tactic** live in a table the bot keeps through a match (`keep.difficulty`, `keep.tactic`; `Gauntlet.BOT_KEEPS` makes `Core/Practice.lua` hand `NewBot` one, `Practice.keep`). Nothing sets the difficulty yet, so the Dummy plays Normal; the Tactic is drawn in the first Round it plans and shown nowhere.
- **Chance** is only the bot's and only from the random function it is given; a seeded one gives the same match (tested).
- **Planning in pieces**: the planner runs as a coroutine that rests every `Bot.CHUNK` (24) steps of a Wave; `:Step()` is one such piece. Every Wave is run once and kept for the Pick (the same Lane and send are asked for again and again).
- **Asked too early** (the Dummy's time to think ran out), `:Choice()` picks from the Tower steps and sends found so far; with nothing found that is the empty Pick.
- **`Gauntlet.THINK_MAX = 40`**: the seconds the Dummy may plan after its pause, in place of the 10 of the other games (`Core/Practice.lua` reads a game's own value). Not in the ticket; see below.
- `/oa gauntlet` (debug) has lost its stand-in bot and is now the same as `/oa practice gauntlet`; the smoke test brings its own stand-in for the board checks. At `cff4518` the Dummy's first thought threw `Core/Practice.lua: attempt to call field 'NewBot' (a nil value)` (run, with the bot taken out).

Differs from the prototype:

1. **The bot's Waves run at 1/60 s**, the game's step; the prototype's bot planned at 1/30 s. The simulation was not touched.
2. **Another random sequence**, and the two shuffles (the empty Spots tried, the order of kinds in a mixed send) are a plain shuffle; the prototype sorted with a random comparison, which no two engines do alike. So no match is the same as one of the prototype's; only the numbers over many can be compared.
3. **Each bot has its own random function**; in the prototype's test both seats drew from one.
4. The `careful` switch and the first, random-plan bot (`botPick`) are not ported; no difficulty uses them.

Steps of a Wave for one Pick (the test prints them; one match of two Turtles, each difficulty planning seat 1):

| | Round 1 | Round 5 | Round 10 |
|---|---|---|---|
| Easy | 36 282 in 45 Waves | 11 326 in 14 | 58 988 in 36 |
| Normal | 169 047 in 166 | 152 025 in 139 | 137 246 in 79 |
| Hard | 521 000 in 494 | 289 078 in 316 | 208 701 in 129 |

Over eight Normal matches the averages were Easy 40 000 to 50 000, Normal 150 000 to 200 000, Hard 515 000 to 555 000 (most 680 000). With LuaJIT's interpreter (no JIT) that was 0.04 to 0.09 s for Easy, 0.2 to 0.4 s for Normal and 0.5 to 1.2 s for Hard. The client's Lua is slower again, by a factor that was not measured; at 3 ms a frame the Dummy gets about 0.18 s of work a second. A guess from that: Normal about 5 to 10 s, Hard 15 to 30 s. Hence `THINK_MAX = 40`.

Strength, bot against bot in Lua (1/60 s, Tactics drawn, seeds 1000 + 7919 i as in the prototype's `series`), next to the prototype's re-run of 2026-12-26:

| Check | Prototype | Lua |
|---|---|---|
| Normal against Normal, 100 | 52 : 48, no draw, 7.3 Rounds, 43 full length | 45 : 54, 1 draw, 6.7 Rounds, 40 full length |
| Hard against Normal, 40 (seats swapped) | Hard wins 32 | Hard wins 30; 6.3 Rounds |
| Hard against Easy, 40 | Hard wins 34; 4.8 Rounds | Hard wins 36; 4.9 Rounds |
| Normal against Easy, 40 | Normal wins 32; 4.4 Rounds | Normal wins 31, 1 draw; 4.2 Rounds |

The difficulty steps are the prototype's. Normal against Normal runs about half a Round shorter and the second seat is ahead, 54 of 100; the prototype's own two runs gave 52 : 48 and 46 : 54, so the seats are inside what 100 matches show. The shorter matches may come from the points under "Differs" (other dice, the bot's Waves at 1/60 s) or be chance; which, was not looked for. Ticket 09 has the numbers to hold it to.

Tests: `tests/gauntlet_bot_spec.lua`, 10 tests; `tests/run.lua` 569 passed, `tests/smoke.lua`, `tests/tocs.lua` and `tests/news.lua` pass. The new spec takes about 23 s of the suite's 55 s.

Could not be checked without the game:

- How long the Dummy really plans, and whether the client stays smooth meanwhile (the ticket's own questions). The times above are a guess.
- `THINK_MAX = 40`: if Hard needs longer in the late Rounds it picks from what it has, which is weaker than what was measured here. If Normal is through in a few seconds, 40 only matters for Hard.
- A player who locks in at once waits for the Dummy for as long as it plans.

