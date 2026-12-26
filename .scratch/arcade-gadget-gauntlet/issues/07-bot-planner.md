# 07: A bot to practise against

**What to build:** The Training Dummy can play Gadget Gauntlet at one level (the later "Normal"). It plans like the prototype's bot: it tests its **Lane** against a few concrete Waves and adds the Tower or upgrade that helps most per gold; then it picks the send that pays best with what is left. Port of `threatWaves`, `defenceCost`, `greedyDefence` and `smartPick` (without the Hard parts) of the prototype. Pure, with a seeded random sequence.

**Blocked by:** 03

**Status:** ready-for-agent

- [ ] NewBot(state, seat, random) with :Step(), :Done() and :Choice(), like the other board games' bots: the planning is spread over frames, at most about 3 ms a frame.
- [ ] Defence: against a full Wave of each Creep, what the other sent last Round, and one mixed Wave; one step at a time, each the one that lowers the expected loss most per gold.
- [ ] Attack: a set of sends tried against the other's Lane as it stands; the one that pays best in Lives, Income and gold kept.
- [ ] It never sees the other's Pick of the Round.
- [ ] Practice against the Training Dummy works for the game; such matches are not recorded, as for the other games.
- [ ] Tests: the bot's Pick always passes CanPlay; bot against bot ends every match; a fixed seed gives the same match.
- [ ] A count in the test output of how many simulation steps a Pick needs in Round 1, 5 and 10, as the measure for the frame budget.

**To look at in game:** does the client stay smooth while the bot plans, also in the late Rounds? How long does it take to lock in?

## Comments
