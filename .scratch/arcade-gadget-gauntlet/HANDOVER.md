# Gadget Gauntlet: hand-over (2026-12-30)

Where the work stands, for whoever picks it up next. The design is in `spec.md`, the reference behaviour in
`prototype.html`, the scope of each piece in `issues/`.

## Where the code is

- **The branch this file is on holds everything, as one commit on the fork's master `af21a11`** (upstream
  v0.9.0-beta26-forever). Gadget Gauntlet is **Arcade 0.17.0** there: upstream used 0.14.0 to 0.16.0 itself.
- `feature/arcade-gadget-gauntlet-beta24` (0.14.0 `f184fd2`, 0.14.1 `1ef6528`) is the same game on beta24. Arcade
  0.14.1 is what is installed in the game on 2026-12-30. It has none of upstream's Arcade 0.14.0 to 0.16.0.
- `feature/arcade-gadget-gauntlet-tab` (22 commits on beta23, last `68745d1`; the fork has it up to `639dcc5`)
  is the same work before the move, kept for its history. It has no Hooligans and is not to be built from.
- The older ticket branches (`-sim`, `-rules`, `-board`, `-wave`, `-bot`, `-poster`) are stepping stones and
  can be deleted, as can `feature/arcade-gadget-gauntlet` on the fork (spec, prototype, tickets only, older).
- `feature/arcade-gadget-gauntlet-sprites` is the debug check of ticket 01 and stands alone.

## Tickets

| Ticket | State |
|---|---|
| 01 sprite load check | done, checked in a city (not in a raid) |
| 02 Wave simulation | done |
| 03 match rules and Picks | done |
| 04 planning board | done, seen in game |
| 05 Wave playback | done, seen in game |
| 06 tab, options, Scores, XP | done, **in-game result not reported yet** |
| 07 bot planner | done, seen in game on Normal |
| 08 difficulties and Tactics | done (the result card of a Practice names the Tactic); **not seen in game** |
| 09 balance spec | not started |
| 10 two players in game | not started; needs a second client with the same build |

## Open

1. **0.17.0 is not in the game yet.** It brings new files (also upstream's), so a client restart. Core 0.5.2 of the
   same master belongs to it.
2. **In-game check, never reported:** the poster under Challenge and Solo, the Difficulty row and whether Easy
   and Hard feel apart, XP on the result card, the line under Scores, the Tactic on the result card (ticket
   08), how long the bot plans in a late Round, the fast forward of a long Wave.
3. **Made at the first move (to beta24), for the user to look at:**
   - A Game night picks it only when everybody has level 17 (`Tables.LEVEL = 17`, `Tables.NEEDS.gauntlet`),
     as upstream does for Hooligans. Against upstream clients this only raises the level this client says.
   - Challenge: seven posters, three above four; the order is Air Hockey, Hooligans, Gadget Gauntlet above and
     Boomtown, Shove Off, Class Duel, Race below, so the long names have the wide posters.
   - Solo: the seven Practice posters stay in one row, each as wide as its name asks, with a gap of 6 px
     instead of 8 (`UI/Shelf.lua`). Two lines were tried and dropped: the pictures got half as big.
   - The result card says "3 rounds" in small letters, as upstream's card does for Hooligans.
   - `tests/smoke.lua` scrolls the Scores list to find a row; the list is longer than the smallest page.
   At the second move (to beta26): the version and the level 17; the night says the game with its level
   (`gauntlet;v17`, upstream's `Tables.MARKED`); What's New keeps eight versions, so 0.11.0 left it. If upstream
   ships an Arcade 0.17.0 of its own, both numbers move up together.
4. **Ticket 09 hint.** A small sample of the six Tactics on Hard (8 matches a pair) had Rusher, Stampede and
   Flood clearly behind Air Raid, Balanced and Banker.
5. **Debug leftovers.** The sprite check (`UI/SpriteCheck.lua`, `/oa sprites`) is on its own branch only.
6. **Not looked at:** a late watcher of a match sees no Waves (the game window's rule for watchers).

## Decisions made after the spec was written

- **0.14.1, the end of a match** (user, 2026-12-29: "Build all three", after three matches that ran to Round 10
  and were lost by 1 or 2 Lives): Income x1.5 (in halves), Enrage one more every Round from Round 8, the match
  runs to Round 15 at most, the send limit grows to 20. Numbers in `spec.md`, "The end of a match". Built on
  feature/arcade-gadget-gauntlet-beta24; not seen in game when this was written.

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
- Never copy the Module folder of an older gauntlet branch over the game's: it lacks what upstream added since.
