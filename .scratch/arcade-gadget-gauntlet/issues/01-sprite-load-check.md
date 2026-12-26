# 01: How many moving sprites the Arcade canvas can draw

**What to build:** A throwaway check, before anything else, of whether WoW draws a full late **Wave** smoothly. A full Wave is up to 48 Swarm creeps per **Lane** (12 packs of 4), on two Lanes, plus health bars, shots and rings. A debug command draws that many moving shapes in the game window's canvas and reports how long a frame takes. The answer decides whether the **Send limit** (12) and the pack size (4) stand, before the rules are built on them.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] A debug command of the Arcade (for example `/oa sprites 100`) opens a game window and moves that many discs along a path for 20 seconds, each with a health bar; a second number adds that many short lines (shots) per second.
- [ ] It prints the average and the worst frame time of the run to chat, and the number drawn.
- [ ] It uses `UI/Canvas.lua` as the board games do (pooled textures, Begin/Finish of a group), so the result holds for the real game.
- [ ] Nothing else of the Arcade changes; the command is marked as debug and can be removed when ticket 05 is done.
- [ ] Smoke test: the command runs against the stubbed WoW API without an error.

**To look at in game:** run it with 50, 100 and 150 discs, with and without shots, in a city and in a raid. Is it smooth? Note the frame times in this file.

**Decision this ticket feeds:** if 100 discs with shots stutter, lower the Send limit or the pack size in the spec before ticket 02 is built on them.

## Comments
