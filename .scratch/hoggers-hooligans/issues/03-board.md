# 03: The board in the game window

**What to build:** Hogger's Hooligans playable in Arcade's game window (`ns.Boards.hooligans`, 640×470): the 8×7 fields with my half marked, the Bench and the Shop below, a Reroll button, the Gang bonuses and both Life totals, my Gold, the Round and how many Hooligans I may field. Drag from the Shop to buy, between Bench and fields to place, back onto the Shop to sell. After both have locked in, the Battle plays back with health bars, hits and abilities; Replay shows it again. While I plan, the other half shows the other army as it stood in the last Battle.

**Blocked by:** 01, 02

**Status:** needs-triage

- [x] The board with everything a board of the game window has (`Reset`, `Key`, `Back`, `Draw`, `Down` / `Move` / `Up`, `Tools`, `Choice`, `Hint`, `Tip`, `Score`, `Event`).
- [x] Buying, placing, selling and rerolling by mouse; what is not allowed (no Gold, board full, the other half, a Pick that would get too long) does nothing and the hint says why.
- [x] Hovering a Hooligan anywhere shows Gang, cost, Stars, numbers and ability.
- [x] The Battle's playback and Replay; the result of the Round (Life lost) is shown before the next buy phase.
- [ ] Icons from the Forever client, each checked against the client's icon list (wow-data) before use; an own small picture in `Media` where none fits.
- [x] Smoke test: a Practice Duel through the window: buy, place, reroll, sell, lock in, the playback, Replay, Life and the result.

## Comments

Built 2026-12-26 (`UI/BoardHooligans.lua`, `Canvas:Image`); not committed and **not seen in the client**. The smoke test plays a Practice Duel by mouse. Not done as written: wow-data has no list of the client's icons (only item and spell tables), so the icons are Classic-era names, most of them used elsewhere in the suite, and whether each one exists is left to ticket 06. The Battle's speed cannot be changed (the prototype had 1x / 2x / 4x): the Session waits for the reveal's length on both clients.
