# 05: Poster, rules, scores and docs

**What to build:** Everything around the game so it is a full member of Arcade: its poster in the Module Tab with an own pixel sprite and sky (Hogger on it), the rules on the card over the board (written from the Options, like the other board games), its place in the scores, and the docs. Arcade becomes 0.7.0.

**Blocked by:** 03, 04

**Status:** needs-triage

- [x] Poster (`Poster_hooligans`, genre, blurb) in the views Challenge, Solo (Practice) and Game night.
- [x] Rules text in five short lines, with the chosen Options in it.
- [x] Scores: the usual numbers of a game for two; shown in the score views like Shove Off.
- [x] In a Game night it plays in pairs (All at once, Winner stays) and can be looked on at; checked in the tests that cover the other games for two.
- [x] Docs: a section in Arcade's `docs/SPEC.md`, the `.toc` notes, the root README's Arcade row, GLOSSARY-MAP, CHANGELOG; version 0.12.0 (first 0.7.0).
- [x] `luajit tests/run.lua` and `tests/smoke.lua` of Arcade pass.

## Comments

Built 2026-12-26; not committed. Poster `Media/Poster_hooligans.tga` (Hogger with a spiked collar, drawn by script). With a seventh game the Challenge view has three rows of three posters, and the Solo view's Practice posters stand in two lines (`Shelf` got `lines`). Arcade 0.7.0 in the `.toc`, CHANGELOG, README, GLOSSARY-MAP, Arcade's GLOSSARY and `docs/SPEC.md`. `tests/run.lua`: 389 passed; `tests/smoke.lua` passed.

Ported 2026-12-26 onto upstream v0.9.0-beta23 (Arcade 0.11.0), branch `feature/arcade-hooligans`, as Arcade 0.12.0; not committed. The game files came over unchanged. Tic-Tac-Toe is a side game there, so the Challenge view has six posters (three above three, `Challenge.Resize` counts them) and the Solo view six Practice posters in one row: the three rows and `Shelf`'s `lines` were not brought along. New on this base: `Level.WORTH.hooligans` (25, won 30), `Duels.Score` gives both Life totals, the short name is in `UI/NightWindow.lua`, an entry in `News.lua`. `tests/run.lua`: 564 passed; `tests/smoke.lua` passed.
