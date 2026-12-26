# 05: Watching the Wave

**What to build:** After both Picks are in, both **Waves** play on the board at the agreed speed: Creeps come out of the portal, Towers shoot, Creeps that get through walk into the workshop and Lives go down. When the playback ends the next Round's planning starts for both.

**Blocked by:** 04, and the result of 01

**Status:** ready-for-agent

- [ ] Both Lanes play at once. Each kind of Creep has its own shape; a hurt Creep shows a health bar; a slowed one a blue ring, a cracked one an orange dashed ring.
- [ ] Shots show as short lines, splash as a ring.
- [ ] The direction arrows and the Flyer line are hidden from the first step of the Wave until planning starts again.
- [ ] Lives lost so far are shown per Lane while the Wave runs.
- [ ] The playback is computed step by step while it is shown (the simulation of ticket 02), not stored as frames: a long Wave is about 1500 steps on each Lane.
- [ ] A stalled Wave is sped up: after 12 s shown, the rest plays at four times the speed, with a fast-forward sign; the showing ends exactly at RevealTime of ticket 03. The result is not touched.
- [ ] Speed: against a player the speed agreed before the match; against the Training Dummy ×1, ×2 and ×4 buttons that can be used during the Wave.
- [ ] Looking on at a match shows the same playback.
- [ ] Textures are pooled; the count stays inside what ticket 01 found smooth.
- [ ] The debug command of ticket 01 is removed.
- [ ] Smoke test: a Round with every kind of Creep and Tower plays to its end and leaves the same state as Resolve.

**To look at in game:** a late Wave with 12 Swarm packs on both Lanes: smooth? Is it clear what kills what? Does planning start at the same moment for both players?

## Comments
