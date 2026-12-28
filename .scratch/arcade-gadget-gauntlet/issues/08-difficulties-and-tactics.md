# 08: Bot difficulties and tactics

**What to build:** Three difficulties the player chooses before a practice match, and seven tactics the bot draws by itself. Port of `DIFFS`, `TACTICS`, `drawTactic`, `structuredSends`, `topSends` and `predictDefence` of the prototype.

**Blocked by:** 07

**Status:** ready-for-human

- [x] **Difficulty** is an option before a practice match (usual: Normal) and cannot be changed during it.
- [x] Easy: at most one Tower step a Round and sometimes none, only expects last Round's send and one mixed Wave, picks loosely.
- [x] Normal: the bot of ticket 07.
- [x] Hard: also expects the sends that would hurt its Lane most right now; aims its own sends at the Lane the other will probably have after building; tries shaped sends (one kind, or one kind in front and another behind, at three sizes); never accepts a Wave that could kill it.
- [x] **Tactic**: drawn per match from Balanced, Rusher, Banker, Turtle, Air Raid, Stampede, Flood; not chosen by the player; named in the result once the match is over. Hard never draws Turtle.
- [x] Hard's extra planning stays inside the frame budget of ticket 07.
- [x] Tests: each difficulty and each tactic plays a whole match; Hard never draws Turtle; the tactic is not readable from anything shown before the match ends.

**To look at in game:** play each difficulty a few times. Is Easy beatable for a new player, Hard a real opponent?

## Comments

- 2026-12-28: the Difficulty and the Tactics came with tickets 06 and 07 (`Setup.DUMMY`, `Bot.DIFFS`, `Bot.TACTICS`, `Bot.DrawTactic`). Added now, the last open point: **the result names the Tactic.** On the result card of a Practice a line "The Training Dummy's Tactic: Air Raid." stands under the Rounds. `Gauntlet.BotNote(keep)` (in `Core/Games.lua`) gives the line, `Games.DummyNote(text, keep)` asks any game for one, `App.DummyNote()` (`Main.lua`) hands it out only while the match of this Dummy is over, `UI/GameWindow.lua` adds it to the card.
- No line when the Dummy never planned a Round (called off at once), and none in a Game night, whose card is another one.
- The Difficulty is not on the card: the player chose it.
- Tests: `tests/gauntlet_tab_spec.lua` (the line for each Tactic, none without one or for another game), `tests/smoke.lua` (nothing of it while the match runs, the line on the card after). `tests/run.lua` 577 passed, `tests/smoke.lua` passes.

Not seen in the client: the line on the card, and whether it fits beside the XP at the card's width of 340.
