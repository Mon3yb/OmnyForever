# Hogger's Hooligans – an autobattler for Arcade

Status: ready-for-human

Built 2026-12-26 after the user tried the prototype and said "Build it" (tickets 01 to 05; nothing committed). What is left is ticket 06, the test in the game. The numbers of the Hooligans were tuned by the balance test and now stand in `Core/Battle.lua` and in Arcade's `docs/SPEC.md`; the roster is 16 Hooligans, four per Gang.

Designed in chat with the user 2026-12-26 (mode, board, roster, name); not grilled yet. The numbers and the abilities below are a first proposal. Terms: Arcade GLOSSARY (Game, Duel, Round, Pick, Lock / Show, Seat, Practice, Option, Setup, Poster, Game night, Look on, Replay) and the Omny Forever GLOSSARY (Module, Module Tab).

New terms this feature adds to the Arcade GLOSSARY (ticket 02):

- **Hooligan**: one unit of the game, a well-known Warcraft character or soldier. _Avoid_: unit, mini, champion, piece (Shove Off has pieces).
- **Gang**: the group a Hooligan belongs to (Alliance, Horde, Scourge, Outlaws). _Avoid_: family, trait, faction.
- **Battle**: what both armies do by themselves after the Picks of a Round. _Avoid_: fight (the GLOSSARY keeps that away from Duel), combat.
- **Reserve**: to keep one Shop offer through rerolls and into the next Round. _Avoid_: freeze, lock (a Lock is a hidden Pick made).
- **Shop**, **Bench**, **Star**, **Gold**, **Life**, **Rage**: as described below.

## Problem Statement

Arcade has quick games of skill and luck, but nothing where I build something up over a whole Duel. I want an autobattler: I buy and place a small army of Warcraft characters, it fights by itself, and I win by planning better than the other player, against a friend or against the bot when nobody is around.

## Solution

**Hogger's Hooligans** is a new Game for two in Arcade (game key `hooligans`), a board game like Shove Off. Each Round both players spend Gold in their Shop and place their Hooligans, hidden; then the two armies meet in a Battle that both clients compute alike and play back. Whoever loses a Battle loses Life; at no Life the Duel is lost. The ideas come from the genre (a shop with rerolls, three copies make a stronger one, groups that give a bonus); the roster, numbers and abilities are our own.

It uses what Arcade has: Challenge, Practice against the Training Dummy, the Options before a game, the scores, and through them the Game night for two to five (All at once, Winner stays, Look on). No new message types.

## User Stories

1. As a player, I want a poster "Hogger's Hooligans" in the Arcade tab, so that I can pick it like any other game.
2. As a player, I want to challenge another player to it or practise it against the Training Dummy, so that I can play with or without company.
3. As a player, I want each Round to start with Gold and a Shop of five Hooligans, so that I have something to decide.
4. As a player, I want to buy a Hooligan by dragging it from the Shop to my Bench or my half of the board, so that buying and placing is one move.
5. As a player, I want to reroll the Shop for 1 Gold, so that I can look for the Hooligan I need.
6. As a player, I want to reserve one Shop offer, so that it is still there after a reroll and in the next Round when I have the Gold, and I can plan a Round ahead.
6a. As a player, I want to sell a Hooligan for what it cost, so that a change of plan is not punished.
7. As a player, I want three copies of a Hooligan to become one with two Stars at once, so that collecting copies pays off.
8. As a player, I want to move my Hooligans freely between Bench and board during the buy phase, so that I can answer what the other army did last Round.
9. As a player, I want to see how many Hooligans I may field this Round, large at the top middle of the board, so that I know when the board is full.
10. As a player, I want Gold I do not spend to earn a little more next Round, so that saving is a real choice.
11. As a player, I want a Gang bonus at 2 and at 4 different Hooligans of a Gang on the board, shown beside the board, so that I can build towards it.
12. As a player, I want to hover a Hooligan (Shop, Bench or board) and read its Gang, cost, numbers and ability, with a heart for health, a sword for damage and a stopwatch for the time between attacks, so that I learn the game while playing.
13. As a player, I want my Pick to stay hidden until both are locked in, so that nobody can copy or counter the other in the same Round.
14. As a player, I want the timer to lock in what I had bought and placed so far, so that a slow Round is not a lost Round.
15. As a player, I want to watch the Battle play back with health bars, hits and abilities I can follow, so that I understand why I won or lost.
16. As a player, I want to replay the last Battle, so that I can look again at what went wrong.
17. As a player, I want to see the other army as it stood in the last Battle while I plan, so that I can place against it.
18. As a player, I want a lost Battle to cost Life by how many enemy Hooligans survived, so that a narrow loss hurts less than a rout.
19. As a player, I want the Duel to end when one player has no Life left, and after Round 15 at the latest, so that it lasts about ten minutes.
20. As a player, I want both Life totals on the battlefield, mine on my side and the other player's on theirs, with the army limit between them, and my Gold and the Round always in view, so that I know where the Duel stands.
21. As a player, I want the Battle to have no dice in it, so that the same two armies always give the same result and I lose to a better plan, not to luck.
22. As a player, I want the same army to do equally well from either Seat, so that who challenged whom does not matter.
23. As a player, I want the Training Dummy to buy and place sensibly, so that Practice is a real game.
24. As a challenger, I want Options for the time per Round and the starting Life, so that we can play a quick or a long one.
25. As a player in a Game night, I want to play it like the other games for two and look on at a match of others, so that it fits into the evening.
26. As a player, I want my results in Arcade's scores, so that it counts like the other games.
27. As a player, I want the rules on the card over the board before the Duel, so that I can start without reading anything else.

## The game (first version)

**Board**: 8 columns by 7 rows of square fields. Each player owns the 4 columns on their side (Seat 1 left) and places only there. One Hooligan per field. Bench: 6 places.

**A Round**: buy phase (the Pick, 30 seconds), then the Battle.

**Gold**: 5 at the start of every Round, plus 1 for every 5 Gold kept (at most 2). Unspent Gold stays.

**Shop**: five offers, new and free every Round; a reroll costs 1 Gold. The pool is unlimited. One offer can be held in **Reserve**, free of charge: it stays where it is through rerolls and into the next Round, until it is bought or the Reserve is taken off or put on another offer. Each player has 3 Reserves per Duel: one is used up each time the reserved offer is kept (at a reroll and at the start of a Round), so putting it on and taking it off again costs nothing. The Shop shows how many are left, and while an offer is reserved the Reroll button says that a reroll also costs a Reserve. Chances by cost (1 / 2 / 3 Gold): Rounds 1–2: 80 / 20 / 0 %, Rounds 3–4: 60 / 30 / 10 %, from Round 5: 40 / 40 / 20 %. The offers come from the Duel's seed, the Seat, the Round and the number of rerolls, so the other client can check every purchase.

**Army size**: Round + 1 Hooligans on the board, at most 7 (reached in Round 6).

**Stars**: the third copy of a one-Star Hooligan merges all three into one with two Stars (clearly stronger; numbers in the data). Three with two Stars merge into one with three; there is no fourth. Selling gives back what was paid (two Stars: three times the cost, three Stars: nine times).

**Gangs**: a bonus for the whole Gang at 2 and a stronger one at 4 different Hooligans of it on the board.

| Gang | Bonus | 1 Gold | 2 Gold | 3 Gold |
|---|---|---|---|---|
| **Alliance** | takes less damage | Footman (melee; shrugs off ranged hits), Rifleman (ranged; long range) | Uther (melee; heals the ally with the least health) | Jaina (ranged; a blizzard that hurts and slows around her target) |
| **Horde** | hits harder | Grunt (melee; hits harder the less health he has), Headhunter (ranged; the spear flies on along the row to the next enemy behind the target, however far, for half the damage) | Witch Doctor (ranged; turns the strongest enemy into a frog for a moment) | Cairne (melee; a stomp that stuns everyone next to him) |
| **Scourge** | heals on a kill | Ghoul (melee; heals when someone next to it dies) | Abomination (melee; hurts everyone next to it all the time), Necromancer (ranged; raises a skeleton where the first ally falls) | The Lich King (ranged; whoever he kills rises as a Ghoul on his side) |
| **Outlaws** | attacks faster | Murloc (melee; quick and frail), Harvest Golem (melee; falls apart into a small golem once) | Hogger (melee; goes wild below half health) | Edwin VanCleef (melee; leaps at the farthest enemy, cannot be attacked for the first moments, first strike hits twice as hard) |

Abilities that are not always on are set off by **Rage**: it fills with every attack made and every hit taken; when full, the ability replaces the next attack.

**Battle**: no chance. Every Hooligan goes for the nearest enemy, steps one field at a time along the shortest free way towards it (around others) and attacks when in range. All damage of a tick lands together. Skeletons, raised Ghouls and the small golem fight but are gone after the Battle. The Battle ends when one side is gone, or after 30 seconds as a draw.

**Life**: 20 each. The loser of a Battle loses 1 plus 1 for every two enemy Hooligans still standing, rounded up (raised ones do not count). The prototype's bots needed under 6 Rounds with "2 plus 1 for each"; with this they need about 9. A draw costs both 2.

**End**: no Life left loses. Both at once: more Life left wins, equal is a draw. After the last Round (15, an Option: 10, 15, 20) more Life wins, equal is a draw. As a Mok'gora (an Option) there is no last Round. Aim: 7 to 11 Rounds, about ten minutes.

## Implementation Decisions

- **A board game behind the Games interface** (`Core/Games.lua`: `Start`, `CanPlay`, `Resolve`, `Serialize`, `Auto`, `NewBot`, `Detail`; registered like Shove Off, experimental). Round 0 is the usual random number each; together they are the seed. Session, Protocol, Practice, Duels and Watch stay as they are.
- **The Pick is the whole buy phase as text**: what was bought (by Shop offer), rerolled, reserved and sold, in order, and where every Hooligan stands at the end. `CanPlay` replays it against the state (Gold, offers, army size, own fields) and refuses anything else, as for any other game.
- **A Pick is at most 100 characters.** Looking on sends both Picks of a Round in one AddOn message (`WAT`), and a message holds 255 bytes. The board refuses an action that would make the Pick longer (far beyond what 5 to 15 Gold can buy).
- **The timer's Pick** is the draft so far; with none, the army stays as it was and nothing is bought.
- **Pure modules, exact in Lua 5.1 doubles** like the Physics Games: whole numbers for health, damage and times; `Sim.Next` for the Shop only. Suggested split: the Hooligans' data, the Battle (two armies in, result and a recording out), the game (state, Shop, Pick, Round).
- **The Battle is mirror-fair by construction**: damage lands at the end of a tick, and when two Hooligans of different Seats want the same field neither rule may prefer a Seat. Mirroring both armies must mirror the result (a test).
- **The recording feeds the game window's playback** (`Sim.Playback`: frames and events with lead and tail), so Replay and Look on work without changes to the window.
- **The other player's Shop can be worked out** from the shared seed by a changed client. Accepted: Arcade guards against honest clients only (see `Core/Hash.lua`).
- **Board UI** as a board of the game window (`ns.Boards.hooligans`, 640×470): the 8×7 fields, Bench and Shop below them, Reroll as a button, Gang bonuses and both Life totals beside the board. Drag to buy, move and sell. Life and army limit map onto the game window's score line (my text, the middle one, theirs).
- **Pictures**: icons the Forever client already has, checked against the client's icon list before use (wow-data); where none fits, an own small picture in `Media`. The poster gets an own pixel sprite like the others. Nothing is taken from another game's art.
- **Options**: time per Round (30 usual; 30, 45, 60), Life (20 usual; 12, 20, 30) and Rounds at most (15 usual; 10, 15, 20, Mok'gora).
- **Bot**: rules of thumb (complete a pair, fill a Gang, melee in front, ranged behind, keep Gold at a multiple of 5 when nothing is worth buying), with chance from the given random function so tests can seed it.
- **Scores**: the usual numbers of a game for two (won, lost, quickest win in Rounds).
- **Version**: Arcade 0.12.0 (built as 0.7.0 on Arcade 0.6.1, then ported onto upstream's 0.11.0). Fork branch `feature/arcade-hooligans`.

## Testing Decisions

- Good tests check outside behaviour: what a Battle of two given armies ends as, what a Pick does to Gold, army and Life, and what the board shows; not internals.
- **Seam 1 – pure Battle (test-first)**: the same armies give the same result every time; mirrored armies give the mirrored result; every ability does what the table says; raised ones do not count for Life; the 30-second draw. Prior art: `tests/games_spec.lua` for the Physics Games.
- **Seam 2 – pure game (test-first)**: Gold and interest, Shop offers from the seed and their chances by Round, buying, selling, rerolling, the merge to two Stars, army size, the Pick's text there and back, `CanPlay` refusing every illegal Pick, the 100-character limit, the timer's Pick, Life after a Battle, every way the Duel ends, `Serialize`.
- **Seam 3 – balance (Bot against Bot)**: every Gang wins 40 to 60 % of its Duels against the others, no single Hooligan is in far more winning armies than the rest, Duels last 7 to 11 Rounds, few draws. Prior art: the balance test in `tests/bot_spec.lua`. The numbers in the data are tuned until it holds.
- **Seam 4 – the Module's smoke test**: a Practice Duel through the game window against the stubbed WoW API: buy, place, reroll, sell, lock in, Battle playback, Replay, Life and the result. Prior art: Arcade's `tests/smoke.lua`.

## Out of Scope

- Items, leaders, a fourth Star, buying levels, a shared pool of Hooligans.
- A lobby where more than two play one game (everybody against everybody in turn). The Game night plays it in pairs.
- Chance in the Battle (critical hits, dodging).
- Own artwork for every Hooligan, sounds, animations beyond what the canvas has.
- Anything with gold, items or the guild channel (Arcade's hard constraints).

## Further Notes

- Arcade's other games were tried as throwaway HTML prototypes before they were built. That would fit here too: whether the buy phase is fun in 30 seconds and whether a Battle can be followed is cheaper to find out there than in Lua.
- The roster uses Warcraft's characters inside a WoW AddOn. It does not follow the roster, groups, costs or abilities of any other game, and that should stay so when Hooligans are added.
- To verify in game (Forever 16001): that the chosen icons exist, that a Pick of 100 characters arrives in one whisper and in one `WAT`, and that an older Arcade declines the Challenge cleanly.
- 2026-12-26, after the first Practice Duel in the client, the user asked for four changes, all built: the timer waits while the rules are open (every board game; against a player 45 s a turn at most), the end of a Battle plays three times as fast once two Hooligans are left, a third Star, and the last Round as an Option with a Mok'gora.
