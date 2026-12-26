# 04: The bot and the balance

**What to build:** A Training Dummy that plays Hogger's Hooligans sensibly, and a balance test of Bot against Bot that keeps the numbers of ticket 01 in shape. The bot goes by rules of thumb: complete a pair, fill a Gang, melee in front and ranged behind, keep Gold at a multiple of 5 when nothing is worth buying. Its chance comes from the given random function, so tests can seed it.

**Blocked by:** 02

**Status:** needs-triage

- [x] The bot's Picks are always legal and within the 100 characters; it thinks in small steps like the other board games' bots, so the game does not stutter.
- [x] Balance test over a few hundred seeded Duels: every Gang wins 40 to 60 % against the others, no Hooligan is in far more winning armies than the rest, Duels last 7 to 11 Rounds on average, few draws.
- [x] The Hooligans' numbers, the Gang bonuses, Gold and Life are tuned until the test holds; what was changed and why goes into this ticket's comments.
- [x] If a rule of the spec has to change for the balance (not only a number), stop and ask.

## Comments

Built 2026-12-26; not committed. The bot is the prototype's. The first run of 400 Duels had Outlaws at 72 % and Alliance at 35 %, VanCleef and Cairne in 65 % of winning armies and every ranged Hooligan below 45 %. Changed, numbers only: VanCleef 700/95 -> 560/80 health/damage and hidden for 2 s, not 2.5; Cairne 1100/70 -> 960/62, stomp 50 -> 40; Hogger 800/60 -> 740/50; Jaina 500/55 -> 600/70, Rage 70 -> 50, blizzard 70 -> 110; Witch Doctor 480/45 -> 520/52, Rage 60 -> 50, frog 2.5 -> 3 s; Necromancer 480/50 -> 520/56, skeleton 150/25 -> 300/35; Rifleman damage 50 -> 56; Headhunter 380/50 -> 420/60; Murloc health 330 -> 360. After it (1000 Duels): Gangs 44 to 53 %, Hooligans 40 to 58 %, 10.1 Rounds, no draws, Seats 492 : 508. The test runs 400 Duels: Gangs 47 to 54 %, 10.0 Rounds. No rule had to change.
