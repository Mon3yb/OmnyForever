# 05: Watching the Wave

**What to build:** After both Picks are in, both **Waves** play on the board at the agreed speed: Creeps come out of the portal, Towers shoot, Creeps that get through walk into the workshop and Lives go down. When the playback ends the next Round's planning starts for both.

**Blocked by:** 04, and the result of 01

**Status:** resolved (2026-12-26)

- [x] Both Lanes play at once. Each kind of Creep has its own shape; a hurt Creep shows a health bar; a slowed one a blue ring, a cracked one an orange dashed ring.
- [x] Shots show as short lines, splash as a ring.
- [x] The direction arrows and the Flyer line are hidden from the first step of the Wave until planning starts again.
- [x] Lives lost so far are shown per Lane while the Wave runs.
- [x] The playback is computed step by step while it is shown (the simulation of ticket 02), not stored as frames: a long Wave is about 1500 steps on each Lane.
- [x] A stalled Wave is sped up: after 12 s shown, the rest plays at four times the speed, with a fast-forward sign; the showing ends exactly at RevealTime of ticket 03. The result is not touched.
- [x] Speed: against a player the speed agreed before the match; against the Training Dummy ×1, ×2 and ×4 buttons that can be used during the Wave.
- [x] Looking on at a match shows the same playback.
- [x] Textures are pooled; the count stays inside what ticket 01 found smooth.
- [x] The debug command of ticket 01 is removed. (Nothing to remove here: `/oa sprites` and `UI/SpriteCheck.lua` live on `feature/arcade-gadget-gauntlet-sprites`, which is not merged into this line. It simply stays unmerged.)
- [x] Smoke test: a Round with every kind of Creep and Tower plays to its end and leaves the same state as Resolve.

**To look at in game:** a late Wave with 12 Swarm packs on both Lanes: smooth? Is it clear what kills what? Does planning start at the same moment for both players?

## Comments

**2026-12-26, built.** Branch `feature/arcade-gadget-gauntlet-wave` on the board branch (`58a5bf7`). `tests/run.lua` 559 passed (555 before; four new cases in `tests/gauntlet_match_spec.lua`), `tests/smoke.lua` passes (the Gauntlet section grew from 28 to 49 checks), `tests/tocs.lua` and `tests/news.lua` pass. No poster, tab, Scores, XP, News, version or CHANGELOG, no bot; `UI/Art.lua`, `docs/media.py` and `Media/` untouched. Not installed in the game, not pushed.

What was built:

- **The showing is a pure part of the rules**: `Gauntlet.Show(last)` makes both Lanes again from the two Picks (`last.planned`), `Gauntlet.Advance(show, dt, speed)` plays `dt` seconds more of them, every step one `Gauntlet.Step`. Nothing is stored as frames. A Lane stops at the step count `Resolve` had for it, so the end is the same also for a Wave cut at `MAX_STEPS`. `show`: `lanes[seat]`, `speed`, `shown`, `steps`, `ends`, `fast`, `over`, `done`. `Resolve` now also puts `round` into `last` (the Session set the same value before).
- **The board** (`UI/BoardGauntlet.lua`, `Board.Playback`): wraps the show, hooks `lane.onShot` for what flashes, and draws `lane.creeps` every frame over the Towers.
  - **Creeps are shapes, not icons**, in the colours of the send buttons with a dark edge: Runner a disc, Swarm creep a small disc, Brute a square, Flyer an arrowhead. At 72 % a Creep is 4 to 12 px across; an icon is not readable at that size, a shape and a colour are.
  - Hurt: a health bar (black track, green fill). Slowed: a thin blue ring. Cracked: an orange dashed ring.
  - Shots: a line from Tower to Creep in the Tower's colour; splash: a thin ring of the splash radius. A Life lost: a red ring that grows at the workshop's door (not in the prototype).
  - **Lives lost so far**: "-N Lives" over the Lane as in the prototype, and the Lives number beside the heart counts down in red with it.
  - Arrows and the Flyer line are off from the first frame of the Wave until the next plan phase (also during a Replay).
  - **What the Round cost is said only when both Waves are over** (the line under the board and the panel). Ticket 04 said it at the start, which would give the Wave away.
  - **Fast-forward sign**: two pulsing arrowheads and "Fast forward x4" in the left panel under "Speed x2, as agreed", from 12 s shown until the Waves end.
- **The moment after a Wave: 1.5 s after every Round** (`N.SHOW_AFTER`), not only after an empty one: `RevealTime = ShowTime(steps, speed) + 1.5`. The Waves end, the board says what they cost, and 1.5 s later planning starts. A Round without Creeps is shown for exactly 1.5 s. `ShowTime` is unchanged. The longest Round is now 31.7 s at x1, 21.1 s at x2, 15.8 s at x4; the test bound at x1 is 32 s. Ten Rounds are 15 s longer in all.
- **Speed**: against a player `last.speed`, nothing to click. Against the Training Dummy three buttons x1, x2, x4 in the tools row (left under the board; the chosen one is lit), there while planning, while locked in and during the Wave. They start at the option's speed and are kept for the match. Changing it mid-Wave moves the end: the board tells the window each frame how long the showing still takes (`v.RevealIn`), and `App.RevealIn` sets `revealUntil` of my Session and the Dummy's. That function does nothing unless the other one is the Training Dummy. The fast-forward rule applies on top (12 s of real showing, then four times the chosen speed).
- **Looking on** uses the same `Board.Playback` (the window makes no difference); the smoke test draws it for a watcher.
- **Replay is back** (`NO_REPLAY` is gone from the board and the window): the show is made anew from `last`, so it costs nothing. While it runs the plan waits untouched and the Pick time keeps running.
- **Textures**: all through the canvas pools (`Rect`, `Disc`, `ThinRing`, `DashRing`, `Arrow`, `Line`); nothing new in `UI/Canvas.lua`. At most 80 flashes a Lane at once. Counted in the smoke test: the fullest Wave (12 Swarm packs on both Lanes, nine Towers each, x4) takes 455 shapes and texts a frame at most, a mixed Round 191. Ticket 01 measured 455 shapes at 0.9 ms a frame and 1609 at 2.6 ms.
- `UI/GameWindow.lua`: `TOOLS_ALWAYS` (a board's tools also while I cannot plan), `v.practice`, `v.RevealIn(seconds)`; `NO_REPLAY` removed. `Main.lua`: `App.RevealIn`.

Differs from the prototype:

1. **Flashes last in real time** (shot 0.09 s, splash 0.18 s), not in Wave time: at x4 with fast-forward a shot would otherwise be gone before its frame is drawn.
2. **The Flyer is an arrowhead pointing right**, not a triangle turned along its line (the canvas has four directions).
3. **A dark edge around every Creep**, for contrast on the path.
4. **Lives count down beside the heart** during the Wave; the prototype only changes them after it.
5. **The speed buttons are window buttons** in the tools row, not on the canvas, and written "x2".
6. **No log**; the line of the Round appears when the Waves end.
7. **1.5 s after the Wave**; the prototype starts the next Round at once.

Could not be checked without the game:

- How it looks and reads: Creep sizes (a Swarm creep is 4 px across), the dashed crack ring at 6 to 10 px radius, the health bar of 2 px, the arrowhead as a Flyer, shot lines at x4.
- "Is it clear what kills what" and "smooth with 12 Swarm packs" (the ticket's own questions). The shape count is inside ticket 01's range; the stepping itself (up to 16 steps a frame per Lane at x4 with fast-forward) was not measured in game.
- **Whether planning starts at the same moment for both players**: both Sessions use the same `RevealTime` from the same step count, and the unit tests pin it, but two clients were not tried.
- After a long frame the showing catches up in one go (all missed steps at once), so it stays in time with the Session; how that feels in a raid is open.
- The speed buttons were only run with the stand-in of `/oa gauntlet`.

Unclear or wrong in the ticket or the spec:

1. **Spec, decided question 4**: "the longest Wave then shows for about 30 s at x1, 20 s at x2 and 14 s at x4" is now 1.5 s more each; a sentence was added there.
2. **"Against a bot the speed buttons stay free and the same rule applies on top"** leaves open what happens when the speed is lowered after the fast-forward has begun: here it stays on (it depends only on the seconds shown).
3. **A watcher who comes late** is brought up to the last turn at once (`Core/Watch.lua` gives such Rounds 0 s), so those Waves are not shown; that is the window's rule for every game.
4. Still open from ticket 04: `/oa practice gauntlet` throws until ticket 07, the title bar says "Turn 3", the terms are not in the GLOSSARY.
