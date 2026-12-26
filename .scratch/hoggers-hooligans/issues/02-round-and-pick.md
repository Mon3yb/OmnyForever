# 02: The Round, the Shop and the Pick

**What to build:** The Game itself behind Arcade's Games interface (game key `hooligans`, a board game, experimental): the state of a Duel (Round, seed, and per Seat Gold, Life, Bench and board), the Shop whose offers come from the seed, the Pick as text of at most 100 characters, and `Resolve`, which applies both Picks, runs the Battle of ticket 01 and takes the Life. With the Options time per Round and Life. Rules in the spec ("The game", "Implementation Decisions").

**Blocked by:** 01

**Status:** needs-triage

- [x] Test-first: Gold per Round and the interest, Shop offers from seed, Seat, Round and rerolls with the chances by Round, buying, rerolling, selling, the merge to two Stars, the army size by Round, the Bench's six places.
- [x] The Pick's text there and back; `CanPlay` replays it and refuses everything that is not allowed, with the reason; never longer than 100 characters.
- [x] `Auto`: without a draft the army stays and nothing is bought.
- [x] `Resolve`: Life after a win, a loss and a draw; every way the Duel ends (no Life, both at once, after Round 15); `Serialize`; `Concede`.
- [x] Registered in `Core/Games.lua` and `Core/Setup.lua` (time 30 / 45 / 60, Life 12 / 20 / 30), in the `.toc` and the test runner; `tests/games_spec.lua` and `tests/setup_spec.lua` cover it like the other board games.
- [x] A first `NewBot` that makes a legal Pick (buys what it can, fills the board), so Practice runs. Ticket 04 makes it play well.
- [x] The new terms (Hooligan, Gang, Battle, Shop, Bench, Star, Gold, Life, Rage) are in Arcade's GLOSSARY.

## Comments

Built 2026-12-26 (`Core/Hooligans.lua`, registered in `Core/Games.lua`, `Setup.lua`, `Stats.lua`, the `.toc`; tests in `tests/hooligans_spec.lua`, `games_spec.lua`); not committed. The Pick: `1`-`5` buy, `r` reroll, `A`-`E` Reserve on or off, `a`-`m` sell, then `/` and one character per Hooligan (field or `-`). The Reserve (3 per Duel) came after this ticket was written and is in. The Bench has no places of its own: the Hooligans on it sit in the order they were bought.
