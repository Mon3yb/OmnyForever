# 06: Try it in the game

**What to build:** Nothing new: the test build is installed in Forever and played, first in Practice, then in a real Duel with a second player, then once in a Game night. What the spec lists under "To verify in game" is checked on the way.

**Blocked by:** 05

**Status:** ready-for-human

- [ ] Test build installed (backup of the installed Arcade first), `/reload`.
- [ ] Practice: a whole Duel against the Training Dummy; every icon shows; the Battle can be followed; a Round fits into its time.
- [ ] A real Duel: Picks arrive, both see the same Battles, no desync to the end; a long Pick (many rerolls and sales) arrives.
- [ ] Game night: a pair plays it, a third player looks on.
- [ ] An older Arcade declines the Challenge cleanly.
- [ ] What felt wrong (too fast, too slow, a Hooligan nobody buys, one everybody buys) is written into the comments.

## Comments

2026-12-26: built, tests green, nothing seen in the client yet. Look first at: every Hooligan's icon (ticket 03 could not check them against a list), the small texts beside the fields and on the offers, dragging, and the frame rate while a Battle plays.

2026-12-26, after the port to Arcade 0.12.0: all 23 icon names of the board are in the client's icon list (build 1.60.1.71542, `OmnyForever_DingDong/Core/IconData.lua`), so only how they look as round faces is left to see. "An older Arcade" is 0.11.1 or older now.

2026-12-26, played in the client: several Practice Duels against the Training Dummy, with the icons, dragging, the Reserve by right-click, Lock in asking first, walking around and the Headhunter's spear seen to work. Still open: a real Duel between two clients, a Game night pair with somebody looking on, and an older Arcade declining the Challenge.
