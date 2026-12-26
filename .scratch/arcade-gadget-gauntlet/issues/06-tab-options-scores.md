# 06: In the tab: poster, options, Scores, docs

**What to build:** Gadget Gauntlet takes its place among the Arcade's games for two: a poster under Challenge and under Practice, its options before a game, its numbers in the Scores, and its lines in the docs.

**Blocked by:** 03 (the poster and options can be built before the board; the in-game look needs 04 and 05)

**Status:** ready-for-human

- [x] A poster in the style of the others (two-colour sky, skyline, a pixel sprite, the name), shown under **Challenge** and under **Practice**: `Media/Poster_<key>.tga`, its line and its four colours in `UI/Art.lua` (`docs/media.py` shows how to draw such a file).
- [x] The panel shows blurb and Rules, and the options before a game: Pick time, wave speed. They are fixed once the match starts; the game window shows them as text.
- [x] Scores: won, lost, drawn and runs like every game, plus the game's own numbers from Detail (a line in `Stats.FIELDS`; new numbers at the end of it, `XP` last and hidden as for the other games).
- [x] XP: a line in `Level.WORTH`: 25 lost or drawn, 30 won, as the other board games (decided 2026-12-26). The game is not added to the All-Rounder feat's list. The result card then shows the XP by itself.
- [x] The game is offered in a Game night as a game for two, and opens in the night's window like the others (0.11.0).
- [x] Arcade GLOSSARY: the spec's new terms (Lane, Spot, Tower, Creep, Wave, Send limit, Income, Lives, Enrage, Crack, Pack, Tactic, Difficulty). Arcade SPEC: a section for the game. TOC Notes and file list, root README and CHANGELOG under "Unreleased".
- [x] Version: the next number above upstream's current one for the Arcade, marked "(fork)" (see `docs/agents/fork-workflow.md`); an entry in `News.lua` for it (`tests/news.lua` checks that every version has one).
- [x] `tests/tocs.lua`, `tests/news.lua` and the Arcade's specs pass.

**To look at in game:** the poster next to the others; challenge another player with other options than the usual and check both see them before accepting.

## Comments

Built on `feature/arcade-gadget-gauntlet-tab` (on `54c28ba`, ticket 07, plus cherry-picks of `bc9adc0` and the poster `7f5ab13`). Not pushed, not installed. Arcade 0.13.0 (fork): 0.12.0 is Hogger's Hooligans on the fork's master, which this stack is not based on yet.

- **Lists**: `gauntlet` is in `Games.ORDER`, in the posters of Challenge and Solo (`UI/Challenge.lua`, `UI/Solo.lua`), in `Tables.PAIRS` (a Game night's games for two) and has its short name for the small posters ("Gauntlet", `UI/NightWindow.lua`). Everywhere it stands after `shove`, where Hooligans stands on master; after a rebase it goes behind `hooligans`.
- **Challenge shows six posters three above three**, with the same code as master has for Hooligans (`Challenge.Resize`), so the rebase takes either side.
- **Difficulty** is no option of the game but something set for the Training Dummy: `Setup.DUMMY.gauntlet` (1, 2, 3 = Easy, Normal, Hard; usual 2), kept in `OmnyArcadeDB.setups.gauntlet.difficulty`, read by `Setup.Dummy(key)`. It is no part of the game's text, so it never travels and a player's Challenge has nothing of it. `SetupStep.Rows(key, changed, set, dummy)` adds its row only under Solo. `App.Practice` sets `dummy.keep = Games.DummyKeep(game)` (the game's `Keep`, here `{ difficulty = "hard" }`) when the match starts; `/oa practice gauntlet` and a rematch take what is set then. A Game night's Dummy plays Normal.
- **Scores**: `Stats.FIELDS.gauntlet` = fewest Rounds of a win, most Lives left in a win (both from `Gauntlet.Detail`, which was there), `XP` last and hidden. **XP**: `Level.WORTH.gauntlet = { 25, 30 }`; not in the All-Rounder's list. A Game night's score of a pair: both players' Lives (`Duels.Score`).
- **Options** needed nothing new: Wave speed and the time to plan were in `Setup.OPTIONS` since ticket 03 and show and travel as every game's.
- **`/oa gauntlet` is gone** (`Main.lua`); `/oa practice gauntlet` and `/oa duel gauntlet [name]` are the commands, and the help line names the game.
- **Docs**: Arcade GLOSSARY (the game and its terms; the Gauntlet's Lane is told apart from the Line's Lane, which the GLOSSARY had already), `docs/SPEC.md` (a section, XP, Scores, the tab), TOC Notes and version, root README, GLOSSARY-MAP, CHANGELOG under "Unreleased", `News.lua` (0.13.0, with links to Challenge and Solo).
- **Tests**: `tests/gauntlet_tab_spec.lua` (new, 7 tests); `tests/smoke.lua` has the poster under Challenge, the options there without the Difficulty, the Difficulty under Solo and that the Dummy gets it. `tests/run.lua` 576 passed; `tests/smoke.lua`, `tests/tocs.lua`, `tests/news.lua` pass.

Left as it was, on purpose:

1. The All-Rounder's text still says "Win each of the games for two, Five in a Row included, Zeppelin Hunt not", though this game does not count for it (decided). Hooligans on master left it so, too.
2. No gold icon of the game's poster among the Profile's icons (`Core/Profile.lua`): they travel by key, and the ticket does not ask for one.
3. The Difficulty is not named in the game window or on the result card; the Tactic neither (ticket 08).

Not seen in the client: everything of this ticket (see the last line of `docs/SPEC.md`).
