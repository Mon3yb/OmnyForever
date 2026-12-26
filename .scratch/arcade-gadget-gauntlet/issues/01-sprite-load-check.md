# 01: How many moving sprites the Arcade canvas can draw

**What to build:** A throwaway check, before anything else, of whether WoW draws a full late **Wave** smoothly. A full Wave is up to 48 Swarm creeps per **Lane** (12 packs of 4), on two Lanes, plus health bars, shots and rings. A debug command draws that many moving shapes in the game window's canvas and reports how long a frame takes. The answer decides whether the **Send limit** (12) and the pack size (4) stand, before the rules are built on them.

**Blocked by:** None (can start immediately)

**Status:** ready-for-human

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

**Frame times in game** (fill in; average / worst ms, and the empty canvas for comparison):

| Where | Run | Average | Worst | Empty canvas | Smooth? |
|---|---|---|---|---|---|
| City | `/oa sprites 50` | | | | |
| City | `/oa sprites 100` | | | | |
| City | `/oa sprites 100 30` | | | | |
| City | `/oa sprites 150` | | | | |
| City | `/oa sprites 150 30` | | | | |
| City | `/oa sprites 100 30 icons` | | | | |
| Raid | `/oa sprites 50` | | | | |
| Raid | `/oa sprites 100` | | | | |
| Raid | `/oa sprites 100 30` | | | | |
| Raid | `/oa sprites 150` | | | | |
| Raid | `/oa sprites 150 30` | | | | |
| Raid | `/oa sprites 100 30 icons` | | | | |
