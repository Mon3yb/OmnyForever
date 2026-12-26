# 06: In the tab: poster, options, Scores, docs

**What to build:** Gadget Gauntlet takes its place among the Arcade's games for two: a poster under Challenge and under Practice, its options before a game, its numbers in the Scores, and its lines in the docs.

**Blocked by:** 03 (the poster and options can be built before the board; the in-game look needs 04 and 05)

**Status:** ready-for-agent

- [ ] A poster in the style of the others (two-colour sky, skyline, a pixel sprite, the name), shown under **Challenge** and under **Practice**: `Media/Poster_<key>.tga`, its line and its four colours in `UI/Art.lua` (`docs/media.py` shows how to draw such a file).
- [ ] The panel shows blurb and Rules, and the options before a game: Pick time, wave speed. They are fixed once the match starts; the game window shows them as text.
- [ ] Scores: won, lost, drawn and runs like every game, plus the game's own numbers from Detail (a line in `Stats.FIELDS`; new numbers at the end of it, `XP` last and hidden as for the other games).
- [ ] XP: a line in `Level.WORTH`: 25 lost or drawn, 30 won, as the other board games (decided 2026-12-26). The game is not added to the All-Rounder feat's list. The result card then shows the XP by itself.
- [ ] The game is offered in a Game night as a game for two, and opens in the night's window like the others (0.11.0).
- [ ] Arcade GLOSSARY: the spec's new terms (Lane, Spot, Tower, Creep, Wave, Send limit, Income, Lives, Enrage, Crack, Pack, Tactic, Difficulty). Arcade SPEC: a section for the game. TOC Notes and file list, root README and CHANGELOG under "Unreleased".
- [ ] Version: the next number above upstream's current one for the Arcade, marked "(fork)" (see `docs/agents/fork-workflow.md`); an entry in `News.lua` for it (`tests/news.lua` checks that every version has one).
- [ ] `tests/tocs.lua`, `tests/news.lua` and the Arcade's specs pass.

**To look at in game:** the poster next to the others; challenge another player with other options than the usual and check both see them before accepting.

## Comments
