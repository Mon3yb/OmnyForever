# 06: In the tab: poster, options, Scores, docs

**What to build:** Gadget Gauntlet takes its place among the Arcade's games for two: a poster under Challenge and under Practice, its options before a game, its numbers in the Scores, and its lines in the docs.

**Blocked by:** 03 (the poster and options can be built before the board; the in-game look needs 04 and 05)

**Status:** ready-for-agent

- [ ] A poster in the style of the others (two-colour sky, skyline, a pixel sprite, the name), shown under **Challenge** and under **Practice**.
- [ ] The panel shows blurb and Rules, and the options before a game: Pick time, wave speed. They are fixed once the match starts; the game window shows them as text.
- [ ] Scores: won, lost, drawn and runs like every game, plus the game's own numbers from Detail (a line in `Stats.FIELDS`; new numbers at the end of it).
- [ ] The game is offered in a Game night as a game for two.
- [ ] Arcade GLOSSARY: the spec's new terms (Lane, Spot, Tower, Creep, Wave, Send limit, Income, Lives, Enrage, Crack, Pack, Tactic, Difficulty). Arcade SPEC: a section for the game. TOC Notes and file list, root README and CHANGELOG under "Unreleased".
- [ ] Version: the next number above upstream's current one for the Arcade, marked "(fork)" (see `docs/agents/fork-workflow.md`); a News entry if the Arcade has one.
- [ ] `tests/tocs.lua` and the Arcade's specs pass.

**To look at in game:** the poster next to the others; challenge another player with other options than the usual and check both see them before accepting.

## Comments
