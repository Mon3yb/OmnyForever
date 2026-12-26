# 01: How many moving sprites the Arcade canvas can draw

**What to build:** A throwaway check, before anything else, of whether WoW draws a full late **Wave** smoothly. A full Wave is up to 48 Swarm creeps per **Lane** (12 packs of 4), on two Lanes, plus health bars, shots and rings. A debug command draws that many moving shapes in the game window's canvas and reports how long a frame takes. The answer decides whether the **Send limit** (12) and the pack size (4) stand, before the rules are built on them.

**Blocked by:** None (can start immediately)

**Status:** resolved (checked in a city 2026-12-26, raid not checked)

- [x] A debug command of the Arcade (for example `/oa sprites 100`) opens a game window and moves that many discs along a path for 20 seconds, each with a health bar; a second number adds that many short lines (shots) per second.
- [x] It prints the average and the worst frame time of the run to chat, and the number drawn.
- [x] It uses `UI/Canvas.lua` as the board games do (pooled textures, Begin/Finish of a group), so the result holds for the real game.
- [x] Nothing else of the Arcade changes; the command is marked as debug and can be removed when ticket 05 is done.
- [x] Smoke test: the command runs against the stubbed WoW API without an error.

**To look at in game:** run it with 50, 100 and 150 discs, with and without shots, in a city and in a raid. Is it smooth? Note the frame times in this file.

**Decision this ticket feeds:** if 100 discs with shots stutter, lower the Send limit or the pack size in the spec before ticket 02 is built on them.

## Comments

**2026-12-26, built (not yet tried in game).** `OmnyForever_Arcade/UI/SpriteCheck.lua`, one TOC line, `command.sprites` in `Main.lua` and a block in `tests/smoke.lua`; all four go again with ticket 05. No version bump, no CHANGELOG line.

- `/oa sprites [discs] [shots per second] [icons]`: 100 discs and no shots when left out, at most 400 discs and 200 shots per second. `/oa sprites 100 30` is the full late Wave of the spec with shots.
- Its own window with a canvas of the board's size (640x470, `Canvas.New`): the two Lanes and twelve Spots once on `.back`, the discs, health bars and shots every frame between `Begin` and `Finish` of `.main`, as `GameWindow.Tick` does. A disc is 3 textures (disc, bar track, bar fill); a shot is a line that stays 0.15 s.
- `icons` draws each disc as a round icon in a ring (4 textures, one of them masked): the dearest way a Creep could be drawn. If plain discs are smooth and icons are not, the Creeps stay plain shapes.
- The run: 2 s of empty canvas (what a frame takes in this place anyway), then 20.5 s of drawing, of which the first half second is not counted (the textures are made then). Chat line: discs, shots fired, the most shapes at once, average and worst frame time, the same two for the empty canvas, and the time the drawing itself took per frame (`debugprofilestop`).
- Closing the window stops the check without a result.
- Tests: `tests/run.lua` 343 passed, `tests/smoke.lua` passed (new: the command, 100 discs with 30 shots, 150 as icons, closing), `tests/tocs.lua` passed.

**Frame times in game, 2026-12-26** (Arcade 0.11.0 with the three debug changes; a city, by the chat around the runs; ms):

| Where | Run | Shapes | Average | Worst | Empty canvas (average / worst) | Drawing a frame (average / worst) |
|---|---|---|---|---|---|---|
| City | `/oa sprites 50` | 150 | 7.4 | 17.0 | 7.5 / 16.0 | 0.25 / 0.72 |
| City | `/oa sprites 100` | 300 | 7.3 | 21.0 | 7.4 / 10.0 | 0.47 / 0.90 |
| City | `/oa sprites 100` (second run) | 300 | 7.7 | 43.0 | 7.3 / 9.0 | 0.49 / 1.82 |
| City | `/oa sprites 100 30` | 308 | 8.3 | 119.0 | 7.5 / 17.0 | 0.67 / 1.17 |
| City | `/oa sprites 150` | 450 | 7.7 | 18.0 | 7.4 / 10.0 | 0.70 / 1.41 |
| City | `/oa sprites 150 30` | 455 | 7.8 | 11.0 | 7.5 / 10.0 | 0.88 / 1.33 |
| City | `/oa sprites 100 30 icons` | 405 | 7.6 | 11.0 | 7.3 / 8.0 | 0.80 / 1.27 |
| City | `/oa sprites 400 50 icons` | 1609 | 10.3 | 15.0 | 7.4 / 10.0 | 2.61 / 4.03 |

**2026-12-26, result.** The canvas draws a full late Wave with ease.

- A full late Wave with shots (100 discs, 30 shots per second) costs under 1 ms of drawing a frame; the average frame stays within 1 ms of the empty canvas.
- Icons cost about 0.13 ms a frame more than plain discs at the same load.
- Four times the late Wave as icons (1609 shapes) still runs at 98 fps.
- Two single slow frames (43 ms and 119 ms) in the 100-disc runs. The drawing took at most 1.82 ms in those runs and the heavier runs after them had none, so they did not come from the drawing; their cause is not known.
- Not checked in a raid (Marco's decision). A raid slows the rest of the game, not this drawing; whether a slow frame like the 119 ms one comes back there is open.

**Decision:** the Send limit (12) and the pack size (4) stand. Creeps can be drawn as icons (for ticket 05).
