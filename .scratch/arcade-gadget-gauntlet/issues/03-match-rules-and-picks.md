# 03: A match: Picks, gold, Lives, winner, behind the games interface

**What to build:** Gadget Gauntlet as a game the Session can play, without its board yet: a state, a **Pick** each Round, both Picks resolved into the next state, a winner at the end. It sits behind the functions of `Core/Games.lua` like the other board games, so Challenge, Practice, looking on and the checksum work without knowing the game. Port of `newPlayer`, `applyPlan` and `finishRound` of the prototype.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] A game key (suggested: `gauntlet`), name "Gadget Gauntlet", marked experimental, with blurb and Rules in words.
- [ ] Round 0 like the other board games (a random number each). Both players start with 20 Lives, 120 gold and an empty Lane.
- [ ] A **Pick** is text: the build, upgrade and sell actions in order, then the Creep queue. It stays well under 100 bytes with 9 Spots and 12 Creeps; a test checks the longest one.
- [ ] CanPlay refuses, with a reason: more gold spent than there is, a Spot used twice, an upgrade past level 3, a sell of nothing, more Creeps than the **Send limit** (6 in Round 1, one more each Round, at most 12).
- [ ] Selling gives half of what was spent in earlier Rounds and all of what was spent this Round.
- [ ] Resolve runs both Waves (ticket 02) and settles: Lives, **Income** (per Creep sent, for the rest of the match), gold (60 + 12 × Round + Income), unspent gold kept.
- [ ] End: a player at 0 Lives or below, or after Round 10. More Lives wins; equal Lives: whose Creeps got further in total (`reach` of ticket 02: one that got through counts its Lives); equal there: a Draw.
- [ ] When the Pick time runs out, the plan as it stands is the Pick; an empty one counts as missed (Auto).
- [ ] Concede, Serialize (for the checksum), Open (never), Detail for the Scores (suggested: Rounds a win took, Lives left).
- [ ] Registered as a game for a Duel, not a side game (no `side`): `Games.ForDuel` and `Games.Offered` return it (Arcade 0.11.0).
- [ ] **Options before a game** (`Core/Setup.lua`): Pick time (usual 60 s) and wave speed (usual ×2; ×1 and ×4). RevealTime is how long the longer of the two Waves is shown: its steps at that speed, and after 12 s shown the rest at four times that speed (spec, "Wave length in WoW"). A test checks the longest Wave (`Gauntlet.MAX_STEPS`) stays under 31 s at ×1.
- [ ] A client that does not know the game declines with "version", as for every newer game; the other games keep working with it.
- [ ] Tests: a whole match from Picks alone; every refusal of CanPlay; the tie-break; both falling in the same Round; the options on the wire; games and setup specs cover the new game.

**To look at in game:** nothing yet; the board comes with tickets 04 and 05.

## Comments
