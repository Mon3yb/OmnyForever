# 04: The board while planning

**What to build:** The game window's board for Gadget Gauntlet in the plan phase: both **Lanes** side by side, my Towers and the other's, and everything I need to make my **Pick**. After this ticket two players can play a whole match, with the Wave shown only as its result (the playback is ticket 05). The prototype is the model for layout and behaviour.

**Blocked by:** 03

**Status:** ready-for-agent

- [ ] Both Lanes drawn: path, 9 Spots, the portal at the entrance, the workshop behind wooden spikes at the exit. My Lane left, the other's right; both players' Lives, gold and next Income on top.
- [ ] Click a Spot of mine: build one of the four Towers (name, cost, one line of what it does), or upgrade or sell the one standing there. The selected Spot shows its range.
- [ ] Four send buttons, each showing cost, Income, the Lives it costs the defender as a sword and armour as a breastplate, without a tooltip (a player's own Lives stay a heart). A click queues a Creep; the queue shows the order; a click on a queued Creep takes it back.
- [ ] Buttons I cannot afford, or past the Send limit, are greyed.
- [ ] Reset plan puts the Round back to its start. Lock in sends the Pick; until then nothing of my plan leaves my client.
- [ ] While planning, arrowheads run along the path in the walking direction and the Flyer line is shown moving.
- [ ] The Pick timer as in the other board games; when it runs out the plan so far is locked.
- [ ] After both Picks, until ticket 05: the new Towers appear and a line says what each side lost.
- [ ] The window scales like the other board games (70 to 200 %).
- [ ] Smoke test: build, upgrade, sell, queue, take back, reset and lock in against the stubbed WoW API.

**To look at in game:** is everything readable at 100 % and at 70 %? Can a Round be planned in 60 s in the late Rounds? Do the Spot menu and the send buttons feel right with the mouse?

## Comments
