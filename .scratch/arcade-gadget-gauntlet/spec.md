# Gadget Gauntlet – a tower defense duel for the Arcade

Status: ready-for-agent

Terms: Arcade GLOSSARY (Duel, Pick, Round, Session, Training Dummy, Options before a game) and the Omny Forever GLOSSARY (Module, Module Tab). New terms are listed under "New terms" and go into the Arcade GLOSSARY when the game is built. Grilled 2026-12-26 (16 questions), then shaped on a throwaway HTML prototype the same day. Nothing in the AddOn exists yet.

The user played the prototype and judged it fun, and the open questions were gone through with the user the same day (2026-12-26); see "Decided open questions". The one task left from them, a stronger Hard bot, was done in the prototype the same day.

## Problem Statement

The Arcade has card duels, physics games and Solitaire, but nothing where I build something up over a match. I want a tower defense I can play against another player who has Omny Forever, with the same mind game as the Class Duel: what will the other do this Round?

## Solution

A new game for two in the Arcade, **Gadget Gauntlet**, behind the same interface as the other games (`Core/Games.lua`).

Each player has a **Lane**. Every Round both secretly spend the same kind of gold on two things: **Towers** on their own Lane, and **Creeps** sent down the other's Lane. Then both **Waves** run at once, and a Creep that gets through costs **Lives**. Sending Creeps also raises my **Income** for the rest of the match, so every Round is a choice between defending, hurting the other and growing.

Nothing is rolled. The same two Picks always give the same Wave, so only the Picks go over the wire and both clients compute the result, as in the physics games.

Look: Goblins vs Gnomes workshop. Creeps come out of a portal and must not reach a workshop that sits behind wooden spikes.

## User Stories

1. As a player, I want to challenge another player with Omny Arcade to Gadget Gauntlet, like any other game for two.
2. As a player, I want to practise against a bot when nobody is around.
3. As a player, I want to choose the bot's difficulty before a practice match.
4. As a player, I want the bot to play a different tactic from match to match without my choosing it, so that practice does not repeat.
5. As a player, I want the rules of a match (Pick time, wave speed; against a bot the difficulty) set before it starts and fixed until it ends.
6. As a player, I want to build a Tower on one of the fixed Spots of my Lane.
7. As a player, I want to upgrade a Tower twice.
8. As a player, I want to sell a Tower for half of what I spent on it, and for all of it in the Round I built it, so that a misclick costs nothing.
9. As a player, I want to queue Creeps for the other's Lane and choose their kinds and their order.
10. As a player, I want to take a queued Creep back before I lock in.
11. As a player, I want to see cost, Income, Lives and armour of each Creep on its button without a tooltip, the Lives it costs the defender as a sword (it is the Creep's damage, not its health) and armour as a breastplate. A player's own Lives stay a heart.
12. As a player, I want to reset my whole plan for the Round.
13. As a player, I want to see both Lanes, both players' Towers and both players' gold while I plan; only this Round's Picks are hidden.
14. As a player, I want moving arrows on the path while I plan, so that I see which way Creeps walk and where Flyers cross.
15. As a player, I want those arrows and the Flyer line gone once the Wave starts, so that I see the Creeps.
16. As a player, I want my plan so far to count when the Pick time runs out, and unspent gold to stay mine.
17. As a player, I want to watch both Waves run after both Picks are in.
18. As a player against a bot, I want to speed the Wave up.
19. As a player, I want every Creep that gets through to cost more from Round 8 on, so that a match does not end in a stalemate.
20. As a player, I want a winner even when Lives are equal at the end.
21. As a player, I want to concede.
22. As a player, I want to learn after the match which tactic the bot played.
23. As a player, I want my results recorded with the other games' Scores.

## Rules

Numbers are the prototype's (`N`, `TOWERS`, `CREEPS` at the top of its script). They were tuned in bot matches and are a starting point, not final.

### Match

- **20 Lives** each. A player at 0 Lives or below loses at the end of that Round. The match goes on until that happens; **Round 15** is the last there can be (since 0.14.1; before, 10 Rounds).
- After Round 15, or when both fall in the same Round: more Lives wins. Equal Lives: the player whose Creeps **got further in total** over the match wins (each Creep counts how far along the path it came, as a part of the whole path; one that got through counts the Lives it costs instead: Runner 1, Brute and Flyer 2, a Swarm creep half. This is what the prototype does and what was balanced; `Core/Gauntlet.lua` follows it). Equal there too: a Draw.
- **Enrage** from Round 8: every Creep that gets through costs 1 more Life, and 1 more again with every Round after it: +2 in Round 9, +3 in Round 10, +8 in Round 15 (a Swarm creep half as much). Since 0.14.1; before, a flat +1.
- **No chance.** Towers shoot the Creep furthest along within range. Frost prefers one that is not slowed yet.

### Gold

- 120 gold at the start. After each Round: 60 + 12 × Round + my Income.
- **Income** rises by a fixed amount for every Creep I send, for the rest of the match. No gold for kills. It counts in halves; half a gold is not paid out.
- Unspent gold is kept. There is no other comeback help.

### A Round

1. **Plan** (Pick time 60 s): build, upgrade, sell; queue Creeps. Both Lanes, Towers and gold are open.
2. Both lock in. When the time runs out, the plan so far is the Pick; an empty plan counts as missed.
3. **Wave**: both Lanes run at once. Creeps enter in queue order, 0.5 s apart.
4. Lives, Income and gold are settled; next Round.

**Send limit**: 6 Creeps in Round 1, one more each Round, 20 in Round 15 (since 0.14.1; before, at most 12). A Swarm pack counts as one.

### Lane

One fixed path with five straight pieces and **9 Spots** beside it, the same for both players. Flyers ignore the path and fly straight from the portal to the workshop. Coordinates: `PATH`, `SPOTS`, `FLY` in the prototype.

### Towers

| Tower | Cost | Damage | Shots a second | Range | Hits Flyers | Special |
|---|---|---|---|---|---|---|
| Arrow | 40 | 7 | 2.5 | 100 | yes | – |
| Cannon | 60 | 18 | 1 | 80 | no | Splash (radius 32). **Cracks armour**: a Creep it hits has no armour for 2 s |
| Frost | 40 | 1 | 1.5 | 80 | yes | Slows a group (radius 28) for 1.5 s to 50 / 40 / 30 % speed by level |
| Arcane | 85 | 110 | 0.625 | 100 | yes | Ignores armour |

Level 2 costs the Tower's price again (damage ×1.8), level 3 costs ×1.5 of it (damage ×3). Selling gives back half of what was spent in earlier Rounds and all of what was spent this Round.

### Creeps

| Creep | Cost | Health | Armour | Speed | Lives | Income | Note |
|---|---|---|---|---|---|---|---|
| Runner | 8 | 30 | 3 | 110 | 1 | +1.5 | fast |
| Swarm | 12 | 14 each | 0 | 75 | ½ each | +1.5 | a pack of 4; Lives are counted in pairs per Round, a single leftover costs nothing |
| Brute | 25 | 90 | 7 | 50 | 2 | +4.5 | slow, heavy |
| Flyer | 20 | 32 | 0 | 70 | 2 | +3 | flies straight across; Cannon cannot hit it |

- Health grows 30 % of its base each Round, armour 15 %.
- **Armour** is taken off every hit; at least 1 damage stays. Many light shots do little to a Brute, a few heavy ones do a lot.

### Options before a game

Chosen before the match, fixed until it ends:

- **Pick time**: 60 s in every Round; the user found it enough in the late Rounds too. (The prototype also offers "no limit" for learning.)
- **Wave speed** against a player: ×2 by default, ×1 and ×4 can be chosen. The result does not depend on it, but a shared speed means neither waits for the other or gets extra time to think. Against a bot the speed stays free during the match (×1, ×2, ×4).
- **Bot difficulty** in Practice.

## Bot

One planner, used at three difficulties:

- **Defence**: it tests its Lane against a full Wave of each Creep, against what the other sent last Round, and against one mixed Wave. Then it adds the one Tower or upgrade that helps most per gold in the real simulation, and repeats.
- **Attack**: it tries a set of sends against the other's Lane as it stands and takes the one that pays best with the gold left.

| Difficulty | How it differs |
|---|---|
| Easy | At most one Tower step a Round and sometimes none; only expects last Round's send; picks loosely |
| Normal | Plans for the average Wave it tested |
| Hard | Also expects the sends that would hurt its Lane most right now; aims its own sends at the Lane the other will probably have after building (it plans the other's defence like a bot, with half its gold); tries shaped sends (one kind, or one kind in front and another behind, at three sizes); never accepts a Wave that could kill it |

**Tactic**: drawn at random per match, not chosen by the player, shown after the match. Balanced, Rusher, Banker, Turtle, Air Raid, Stampede, Flood. Hard never draws Turtle (its weakest there, and every Turtle match runs 10 Rounds).

## Implementation Decisions

- **A game behind `Core/Games.lua`**, key to be chosen (e.g. `gauntlet`): Start, CanPlay, Resolve, RevealTime, Serialize, Auto, Open, Concede, NewBot. The Session knows nothing else about it.
- **Same result on both clients**: fixed steps, only `+ - * /` and `sqrt` as in the physics games (distances are compared squared; the path has only horizontal and vertical pieces, so there is no trigonometry, and `sqrt` is needed once, for the length of the Flyer line), an own random sequence only for the bot. The checksum in every Lock notices a difference.
- **A Pick** is the list of build, upgrade and sell actions plus the Creep queue: at most 9 Spots and 12 Creeps, well under the 100 bytes of the other games.
- **Hidden simultaneous Picks** on the existing protocol, as in Shove Off.
- **Pure rules module** (the simulation, the settling of a Round, the bot) separate from the UI, so that it runs under `luajit tests/run.lua` without the game.
- **Arcade's hard constraints hold**: works with 2 players, nothing in the guild chat and no AddOn messages over GUILD either (0.11.0 would allow the invisible ones; this game needs none), no gold stakes.
- **Checked against Arcade 0.11.0 (2026-12-26)**, the base since the rebase onto upstream beta23. Unchanged, so everything above holds: the functions a game has behind `Core/Games.lua` and `onBoard`, `Core/Sim.lua`, `Core/Bot.lua`, `UI/Canvas.lua`, the Duel's messages (protocol version 2) and the options on the wire. New, and taken into the tickets:
  - **XP and levels** (`Core/Level.lua`): a game is only worth XP with a line in `Level.WORTH`, and `XP` stands last and hidden in its `Stats.FIELDS`. Decided (Marco, 2026-12-26): 25 lost or drawn, 30 won, as the other board games. Every client reckons a level from the scores with its own table, so a client without this game counts nothing for it and shows a lower level. Giving up before turn 3 gives nothing (`Level.Early`), which fits Rounds as they are.
  - **All-Rounder** (`Level.lua`, the list `TWO`): this game is left out, so the feat means the same on every client.
  - **Side games** (0.8.0): this is a game for a Duel, not a side game (no `side`), so `Games.ForDuel` and `Games.Offered` take it as they take Shove Off.
  - **Game night** (0.11.0): one window, up to ten players. A game for two runs there as a Duel in the night's window and place (`UI/NightBar.lua`); nothing of its own is needed. The result card shows both faces and the XP by itself.
  - **Options** (`Core/Setup.lua`): `label` and `words` now get the whole set, and an option may have a `tip`. Pick time and wave speed are plain options, not house rules.
  - **Messages are locked in a boss fight** (`Core/Line.lua`): a Pick made then goes out when the fight is over, as for every game. Nothing of its own is needed; not tried in game.
  - **News**: every new version of the Arcade needs an entry in `News.lua` (`tests/news.lua` checks it).
  - **Poster**: `Media/Poster_<key>.tga` with its line and four colours in `UI/Art.lua`; `docs/media.py` shows how such a file is drawn without a library.
- **Cut during design**: a one-time mine (it was no comeback tool and was open after the Round it was laid); packs of three Swarm creeps at one Life each (simpler rule, but three bodies are no threat); Arrow as the only answer to Flyers.

## Testing Decisions

- **Balance test** like `tests/bot_spec.lua` for the Class Duel: bot against bot, asserting seats near even, few Draws, and an average length inside a band.
- **Ban test**: one seat may not build one Tower. No Tower may be required (the banned side must still win a fair share) and none may be better left out.
- **Simulation spec**: the same Picks give the same Wave; armour, crack, slow, splash, Enrage, the Swarm's half Lives and the tie-break each have a case.

Prototype results on the current numbers (bot against bot):

| Test | Result |
|---|---|
| Seats, 100 matches | 46 : 53, 1 Draw |
| Seats, 200 matches on fresh seeds | 104 : 92, 4 Draws (no edge for a seat) |
| Average length | 7.7 Rounds; 49 of 100 go the full 10 |
| Ban test, 40 matches each (even would be about 18) | without Arrow 17, Cannon 14, Frost 16, Arcane 13 |
| Normal beats Easy | 53 of 60 |
| Hard beats Normal | 46 of 60 (the first Hard bot, which only planned for the worst Wave: 32 of 60) |
| Hard beats the first Hard bot | 20 of 30 |
| Hard beats Easy | 39 of 40 (measured with the first Hard bot) |
| Tactics on Normal, wins of 120 | Balanced 76, Banker 70, Rusher 62, Stampede 60, Air Raid 57, Turtle 48, Flood 47 |

**Re-run on 2026-12-26 at the game's step of 1/60 s** (the results above ran at 1/30 s; tactics drawn at random unless named):

| Check | Result |
|---|---|
| Normal against Normal, 100 matches, 1/60 s | 52 : 48, no draw, 7.3 Rounds on average, 43 over the full length |
| The same 100 at 1/30 s | 46 : 54, no draw, 7.2 Rounds on average, 43 over the full length |
| Hard against Normal, 40 (seats swapped) | Hard wins 32 |
| Hard against Easy, 40 | Hard wins 34; 4.8 Rounds on average |
| Normal against Easy, 40 | Normal wins 32; 4.4 Rounds on average |
| Six tactics on Hard, every pair 8 matches (wins of 40) | Air Raid 29, Balanced 26, Banker 26, Rusher 13, Stampede 13, Flood 13; no draw, 7.1 Rounds on average |

**The end of a match, 0.14.1 (2026-12-29).** In game the user lost three matches that all ran to Round 10 and were decided by 1 or 2 Lives ("feels a bit off for me to loose by round count"). Measured with the bot in the game's code, 40 matches each unless said, "capped" = both alive after the last Round:

| Rules | Defensive (Turtle on Normal) against Normal | Normal against Normal |
|---|---|---|
| 0.14.0 | 82 % capped, loser with 13.1 Lives, 9.4 Rounds | 43 % capped (60), 7.2 Rounds |
| Enrage from Round 6, or +2 | 78 %, 70 % capped | 42 % |
| 15 or 12 Lives | 62 %, 12 % capped; 12 Lives ends many matches in Rounds 1 to 3 | 5 % with 12 |
| Send limit growing past 12 | 62 % capped | 48 % |
| Income x1.5 / x2 / x3 | 50 %, 25 %, 20 % capped; x2 ends 13 of 40 by Round 3 | 22 %, 18 % |
| 15 Rounds, growing Enrage | 8 % capped, 11.1 Rounds, Turtle wins 15 : 25 | 8 %, 9.1 Rounds |
| **0.14.1: all three (Income x1.5, growing Enrage to Round 15, send limit to 20)** | **0 % capped of 60, 8.2 Rounds, longest 13, 34 : 26** | **2 % of 60, 6.7 Rounds, 33 : 26, 1 draw** |

More with 0.14.1: Hard against Hard 0 % capped of 30, 7.2 Rounds; Easy against Easy 3.0 Rounds (2.9 before); Normal beats Easy 32 of 40, Hard beats Normal 19 of 30; Banker on Hard against Turtle on Normal 22 : 8, 10.5 Rounds. The bot reckons Income to Round 10 until Round 10 (`Bot.PLAN_ROUNDS`): reckoning to Round 15 from the start made it send too much early (many matches over in Rounds 2 and 3). A Hard Pick in Rounds 10 to 12 took 143k to 943k steps of a Wave (Round 1: 521k).

- The step size does not move the balance: same share of full-length matches, same length, both seats near even.
- The difficulty steps hold at about 4 of 5.
- On Hard the tactics lie further apart than on Normal (there 76 to 47 of 120): Rusher, Stampede and Flood win a third. Eight matches a pair is a small sample (Balanced 8 : 0 Rusher, Air Raid 8 : 0 Flood, Rusher 0 : 8 Air Raid); ticket 09 repeats it with more.
- Matches against Easy are short, under 5 Rounds on average.
- **Flyers and the map** (2026-12-26): against four setups of about 300 gold, Flyers cost as many or more Lives per gold than any ground Creep, also with Arrows on the Spots that cover most of the Flyer line. The map stays as it is.

## Out of Scope (first version)

- Three to five players in a Game night. The design should not block it (each sends to the next seat is the working idea).
- A daily map with par, like the Solitaire daily.
- More than one map.
- Announced events each Round (fog, oil spill and the like).
- Final art and sounds.

## Decided open questions (2026-12-26)

1. **Early double knockout** (two Normal bots race each other and both fall in Round 4): accepted. It is a bot habit, not a dominant strategy; a careful bot wins 48 of 80 against it. No rule change.
2. **Second seat**: no edge. 200 matches on fresh seeds ended 104 : 92; the earlier 53 of 100 came from runs that shared their seeds.
3. **Difficulty steps**: the user wants them wider, the stronger bot winning about 3 of 4 at each step. Easy to Normal was already there (53 of 60). Hard over Normal was not (32 of 60), and making Normal play looser, build less or expect less did not change that. A better planner for Hard did: it now wins 46 of 60 against Normal (see "Bot"). Which of its three parts carries the gain was not measured.
4. **Wave length in WoW**: wave speed against a player is ×2 by default. Most Waves last about 12 s at that speed, but ticket 02 found the longest one (twelve Brutes against nine level-3 Frosts) at 4626 steps, about 38 s at ×2; the hard bound is 5082 steps. Decided 2026-12-26: **a stalled Wave is sped up.** Only the showing changes, never the simulation or its result. Once a Wave has been shown for 12 s, the rest plays at four times the agreed speed, with a fast-forward sign on the board (12 s and four times are a first proposal, to be tried in game). The longest Wave then shows for about 30 s at ×1, 20 s at ×2 and 14 s at ×4. RevealTime is the Wave's length under this rule, reckoned from its number of steps, so both clients get the same. Since ticket 05 RevealTime adds 1.5 s after every Wave, so that what the Round cost can be read (also when nobody sent a Creep): 31.7 s, 21.1 s and 15.8 s for the longest Wave. Against a bot the speed buttons stay free and the same rule applies on top.
5. **Steps of the simulation**: 1/60 s in the game (`Core/Gauntlet.lua`), as the prototype's visible Wave. The prototype's bot matches and the balance results above ran at 1/30 s; on twelve fixed Waves the Lives lost were the same at both and reach differed in the second or third decimal. The balance was not run again at 1/60 s.
6. **Sprite count**: checked first in the build. First ticket: draw about 100 moving sprites in the Arcade canvas in game and measure; if it stutters, lower the send limit or the pack size before anything else is built.
7. **Announced events**: not in the first version. To be looked at again if matches feel alike.
8. **Pick time**: 60 s is enough, also in the late Rounds.

## New terms

Lane, Spot, Tower, Creep, Wave, Send limit, Income, Lives, Enrage, Crack (armour), Pack (Swarm), Tactic, Difficulty.

## Prototype

`.scratch/arcade-gadget-gauntlet/prototype.html`, one file, opens in any browser. Seven earlier balance states (`prototype-v1-…` to `prototype-v7-…`) were removed; they are in commit `bcdb73e` if one is needed again. Bot tests from the browser console: `GG.series(n, { a, b, ban, ta, tb })`.
