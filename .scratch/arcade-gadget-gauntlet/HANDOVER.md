# Gadget Gauntlet: hand-over (2026-12-28)

Where the work stands, for whoever picks it up next. The design is in `spec.md`, the reference behaviour in
`prototype.html`, the scope of each piece in `issues/`.

## Where the code is

- **This branch, `feature/arcade-gadget-gauntlet-tab`, holds everything built so far.** It is based on upstream
  Arcade 0.11.0 (v0.9.0-beta23, `9b4188f`), not on the fork's master.
- The older ticket branches (`-sim`, `-rules`, `-board`, `-wave`, `-bot`, `-poster`) are stepping stones. Their
  content is in this branch, partly as cherry-picks, so they can be deleted.
- `feature/arcade-gadget-gauntlet` on the fork is the old state from before the rebase onto beta23 (spec,
  prototype, tickets only). Its rebased local version was never force-pushed; this branch has the same spec
  and tickets, newer.
- `feature/arcade-gadget-gauntlet-sprites` is the debug check of ticket 01 and stands alone.

## Tickets

| Ticket | State |
|---|---|
| 01 sprite load check | done, checked in a city (not in a raid) |
| 02 Wave simulation | done |
| 03 match rules and Picks | done |
| 04 planning board | done, seen in game |
| 05 Wave playback | done, seen in game |
| 06 tab, options, Scores, XP | done, installed, **in-game result not reported yet** |
| 07 bot planner | done, seen in game on Normal |
| 08 difficulties and Tactics | the Difficulty half came with 06; left: name the bot's Tactic in the result |
| 09 balance spec | not started |
| 10 two players in game | not started; needs a second client with the same build |

## Open

1. **In-game check of 0.13.0** (the installed combined build): the poster under Challenge and Solo, the
   Difficulty row and whether Easy and Hard feel apart, XP on the result card, the line under Scores.
   Also never reported: how long the bot plans in a late Round, and the fast forward of a long Wave.
2. **Move the stack onto the fork's master.** Do it once, after the fork's master has taken upstream's next
   state: upstream `dev` is already at Arcade 0.12.1 with more Hooligans changes. A trial merge with fork
   master `20ab1ff` gave 19 conflicts, all of one kind: both branches add a game to the same line or list
   (`Games.ORDER`, `GENRE`, `Level.WORTH`, `Tables.PAIRS`, the poster lists in `UI/Challenge.lua` and
   `UI/Solo.lua`, `NightWindow.SHORT`, `UI/Art.lua`, the TOC, `News.lua`, `Duels.Score`, the test lists,
   and the docs). Keep both games everywhere. Pitfall: in `Core/Duels.lua` keeping both `elseif ... end`
   lines leaves a doubled `end`.
3. **Two layout problems once seven games for two exist**, both at the smallest window (838x489), both
   caught by `tests/smoke.lua` on the merged tree:
   - Solo: seven small Practice posters in one row are too narrow for four of the names.
   - Scores: the list on the left is one row longer, so the test's "Spider, 2 suits" is below the fold
     (the list scrolls; the test needs to scroll or the page needs room).
   - Challenge: with four posters in a row "Gadget Gauntlet" does not fit; the installed build puts
     Air Hockey, Hooligans and Gadget Gauntlet above and the four short names below. That order is on no
     branch.
   The smoke test's expected poster counts also change (Challenge 7, Solo 10).
4. **Version.** 0.13.0 was free upstream on 2026-12-28. Check again at the move.
5. **Ticket 09 hint.** A small sample of the six Tactics on Hard (8 matches a pair) had Rusher, Stampede and
   Flood clearly behind Air Raid, Balanced and Banker.
6. **Debug leftovers.** The sprite check (`UI/SpriteCheck.lua`, `/oa sprites`) is on its own branch and is
   still carried along in the installed test builds; ticket 05 says it goes.
7. **Not looked at:** a late watcher of a match sees no Waves (the game window's rule for watchers).

## Decisions made after the spec was written

All are in `spec.md` or the tickets; listed here so nobody reopens them by accident.

- XP 25 lost or drawn, 30 won. The game is not in the All-Rounder list.
- The map stays as it is: Flyers were measured to leak as much as or more than ground Creeps in every setup.
- A sword marks the Lives a Creep costs, a heart a player's own Lives, a breastplate armour.
- The tie-break counts a Creep that got through as the Lives it costs.
- A Wave shown for longer than 12 s plays the rest at four times the agreed speed (showing only).
- The simulation steps at 1/60 s. A 1.5 s pause follows every Wave.
- Plan time 45, 60 or 90 s; Wave speed x1, x2 or x4; fixed once agreed against a player.
- The bot's Difficulty is the player's choice, its Tactic is not. In a Game night the Dummy plays Normal.

## Working notes

- Run the tests from the whole repository tree; an export of the Module folder alone fails falsely.
- The bot's specs make `tests/run.lua` take over a minute.
- Installed test builds are combined builds (this branch merged with the fork's master, on no branch). Never
  copy this branch's Module folder over the game's: it has no Hogger's Hooligans.
