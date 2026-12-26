# 08: Bot difficulties and tactics

**What to build:** Three difficulties the player chooses before a practice match, and seven tactics the bot draws by itself. Port of `DIFFS`, `TACTICS`, `drawTactic`, `structuredSends`, `topSends` and `predictDefence` of the prototype.

**Blocked by:** 07

**Status:** ready-for-agent

- [ ] **Difficulty** is an option before a practice match (usual: Normal) and cannot be changed during it.
- [ ] Easy: at most one Tower step a Round and sometimes none, only expects last Round's send and one mixed Wave, picks loosely.
- [ ] Normal: the bot of ticket 07.
- [ ] Hard: also expects the sends that would hurt its Lane most right now; aims its own sends at the Lane the other will probably have after building; tries shaped sends (one kind, or one kind in front and another behind, at three sizes); never accepts a Wave that could kill it.
- [ ] **Tactic**: drawn per match from Balanced, Rusher, Banker, Turtle, Air Raid, Stampede, Flood; not chosen by the player; named in the result once the match is over. Hard never draws Turtle.
- [ ] Hard's extra planning stays inside the frame budget of ticket 07.
- [ ] Tests: each difficulty and each tactic plays a whole match; Hard never draws Turtle; the tactic is not readable from anything shown before the match ends.

**To look at in game:** play each difficulty a few times. Is Easy beatable for a new player, Hard a real opponent?

## Comments
