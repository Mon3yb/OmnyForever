# 04: The board while planning

**What to build:** The game window's board for Gadget Gauntlet in the plan phase: both **Lanes** side by side, my Towers and the other's, and everything I need to make my **Pick**. After this ticket two players can play a whole match, with the Wave shown only as its result (the playback is ticket 05). The prototype is the model for layout and behaviour.

**Blocked by:** 03

**Status:** resolved (2026-12-26)

- [x] Both Lanes drawn: path, 9 Spots, the portal at the entrance, the workshop behind wooden spikes at the exit. My Lane left, the other's right; both players' Lives, gold and next Income on top.
- [x] Click a Spot of mine: build one of the four Towers (name, cost, one line of what it does), or upgrade or sell the one standing there. The selected Spot shows its range.
- [x] Four send buttons, each showing cost, Income, the Lives it costs the defender as a sword and armour as a breastplate, without a tooltip (a player's own Lives stay a heart). A click queues a Creep; the queue shows the order; a click on a queued Creep takes it back.
- [x] Buttons I cannot afford, or past the Send limit, are greyed.
- [x] Reset plan puts the Round back to its start. Lock in sends the Pick; until then nothing of my plan leaves my client.
- [x] While planning, arrowheads run along the path in the walking direction and the Flyer line is shown moving.
- [x] The Pick timer as in the other board games; when it runs out the plan so far is locked.
- [x] After both Picks, until ticket 05: the new Towers appear and a line says what each side lost.
- [x] The window scales like the other board games (70 to 200 %).
- [x] Smoke test: build, upgrade, sell, queue, take back, reset and lock in against the stubbed WoW API.

**To look at in game:** is everything readable at 100 % and at 70 %? Can a Round be planned in 60 s in the late Rounds? Do the Spot menu and the send buttons feel right with the mouse?

## Comments

**2026-12-26, built.** The board is `OmnyForever_Arcade/UI/BoardGauntlet.lua` (new, in the TOC after `BoardTicTacToe.lua`), `ns.Boards.gauntlet`. `tests/run.lua` 555 passed (unchanged, the board has no pure part of its own), `tests/smoke.lua` passes with a new section (28 checks: opens, build, upgrade, a greyed upgrade, sell of a Tower of this Round and of an earlier one, queue, take back, Send limit, not enough gold, Reset plan, Lock in, a locked plan, the Round resolved and its line, the Pick time running out with a plan and without, an empty plan locked by hand, Surrender; drawing for a watcher, during the reveal and after the end), `tests/tocs.lua` and `tests/news.lua` pass. No Wave playback, poster, tab, Scores, XP, News, version or CHANGELOG, no bot. Not installed in the game, not pushed.

**To open it in game: `/oa gauntlet`.** A debug command (marked so in `Main.lua`, not in the `/oa` help): Practice against a Training Dummy with a stand-in instead of a bot, which builds nothing and sends three Runners every Round (`/rrr`). The command and the stand-in go when the game has its bot (07) and its place in the lists (06). Two clients with this build can also challenge each other with `/oa duel gauntlet <name>`.

What was built:

- **Layout** in the board's 640x470: a line over each Lane (whose Lane, whose Creeps walk here; heart and Lives, coin and gold, "+N next Round"), both Lanes at 72 % of the rules' size (310x238 px each, mine left), under them a panel for the chosen Spot (240 px wide) and one for the Creeps (382 px wide). Everything is drawn on the canvas and clicked there; only **Reset plan** (the tools row) and **Lock in** are the window's buttons. The Round ("Round 3 of 10", with "ENRAGE" from Round 8) is the middle text over the board.
- **Spot panel**: an empty Spot offers the four Towers (icon, name, cost, one line), a Tower shows name, level, its line, damage, shots a second and range, and offers upgrade (with cost) and sell (with the gold back). The chosen Spot shows its range (an empty one 90, as in the prototype). A click on the Lane beside the Spots lets go of it.
- **Send buttons**: name (Swarm x4), cost, Income, a sword with the Lives it costs the defender ("1/2 each" for the Swarm) and a breastplate with the armour. The queue as round icons in order; a click takes one back. "n of limit" in the corner. Under it what the other one sent last Round.
- **Greyed**: what I cannot afford, the send buttons at the Send limit, everything once I am locked in.
- **The plan** is `v.plan = { acts, queue, after, sel }`. Every change goes through `Gauntlet.Apply`, so the board can never hold a plan `CanPlay` would refuse. Selling a Tower built this Round removes its build and upgrades from the plan; selling an older one removes this Round's upgrades of it and appends the sale (same gold, shorter Pick; at most four actions a Spot, so never more than 36).
- **Arrows and the Flyer line** run while a Round is planned (also while I wait locked in), and are gone while both Picks are shown and after the end.
- **After both Picks**: for as long as the Wave would run (`RevealTime`), the board shows both Lanes with the Picks applied (Towers built or upgraded this Round have a gold ring), "-N Lives" over a Lane that lost some, what each side sent, and the line "Round 2: You lost 2 Lives, Bob lost none." It stays as the second text line through the next Round's planning.
- **Icons**: Towers Arrow `INV_Weapon_Bow_07`, Cannon `INV_Misc_Bomb_05`, Frost `Spell_Frost_FrostNova`, Arcane `Spell_Arcane_StarFire`; Creeps Runner `INV_Gizmo_RocketBoot_01`, Swarm `INV_Misc_Gear_01`, Brute `Ability_Mount_Kodo_01`, Flyer `Ability_Hunter_Pet_Owl`; sword `INV_Sword_04`, breastplate `INV_Chest_Plate01`, coin `INV_Misc_Coin_01`, portal `Spell_Arcane_PortalStormWind`. The heart is the Module's own `Media/Suit_heart.tga`, the gear on the workshop `Media/Gear.tga`. All but `INV_Chest_Plate01` are already used elsewhere in the Module; that one is a vanilla icon but was not seen in Forever yet. They are placeholders ("final art" is out of scope).

Changed outside the board, each small:

1. `UI/GameWindow.lua`: three optional things a board may have. `Draft(v)`: what the Session keeps for when the time runs out, if that is not `Choice(v)`. Here `Choice` is always the Pick (so an empty plan can be locked in by hand, to save the gold) and `Draft` is `Gauntlet.Draft` (nil for an empty plan, so it counts as missed). `Playback(v, last)`: a board's own playback for a game whose turn has no frames; the window used `Sim.Playback`, which needs `last.frames`, `lead` and `tail` and would have thrown on the first resolved Round. `NO_REPLAY`: hides Replay. The other boards have none of the three and behave as before.
2. `UI/Canvas.lua`: `Group:Image(name, x, y, size, color, alpha, z)`, one of the Module's own white pictures, tinted.
3. `Main.lua`: the debug command. `Core/Games.lua`: a comment.

Differs from the prototype:

1. **Lanes at 72 %**, because the board is 640 px wide and the prototype's canvas 920. A Spot is 22 px across (a click within 16 px of its middle counts).
2. **Controls on the canvas** instead of HTML buttons; the hover highlight is drawn by the board.
3. **Sell is part of the plan**, not done at once (ticket 03). There is no single undo of a sale of an older Tower; Reset plan brings it back.
4. **"+N next Round" already counts the Creeps in my queue**; the prototype only adds them after the Round. For the other player it shows what is known.
5. **Portal and workshop are simpler**: the canvas has rectangles, discs, rings, lines, arrowheads and icons, no ellipses, polygons or turning. The portal is a round icon in a stone frame with a pulsing ring and four sparks; the roof is five steps; the stakes are rectangles with an arrowhead on top; the gear does not turn; the smoke rises as in the prototype.
6. **The chosen Spot's range can reach over the edge of the Lane** into the other Lane (as in the prototype); the panels below lie over it.
7. **No "Bot picks for me", no speed buttons, no log**: the first is the prototype's test help, the second belongs to the playback (05), and instead of the log there is the line of the last Round and the Creeps sent.
8. **Tower lines are shorter** than the prototype's, to fit 10 px text in a 232 px row.
9. **"1/2 each"** instead of the half sign, to keep to plain characters in the Lua files (as "x2" in ticket 03).
10. **No Replay** until ticket 05 (it would show a still board for the length of the Wave).

Could not be checked without the game:

- How it looks. The layout was only checked by drawing the board's calls into an SVG (positions, overlaps, greying); fonts, the icons and the Module's textures (`RingDash` at 11 px radius, `Arrow` as a stake's tip and as flow arrows at 8 px, `Suit_heart` tinted red) were not seen.
- Readability at 100 % and 70 %: the smallest text is 10 px (the Tower lines, the hints), most is 11 to 14 px. At 70 % the 10 px lines will be about 7 px; if that is too small, the Tower lines are the first to go (the build rows would then be name and cost only).
- Whether `INV_Chest_Plate01` exists in Forever (a missing icon shows as a green square or nothing).
- The frame cost of the plan phase: about 160 textures and 100 short lines are told their place every frame (the Flyer dashes and arrows of both Lanes). Ticket 01 measured a full Wave under 1 ms, so this should be far below it, but it was not measured.
- The mouse feel of the Spot menu and send buttons, and whether a Round can be planned in 60 s.
- The Pick timer bar and the "has locked in" text are the window's own and unchanged; they ran in the smoke test, not in game.

Unclear or wrong in the ticket, the spec or the base:

1. **`/oa practice gauntlet` throws** (read from the code, not run) on this base and after this ticket (unless `/oa gauntlet` was used first in the session): `Games.ForDuel` knows the game, so the command starts a Practice, and `Core/Practice.lua` then calls `NewBot`, which is nil until ticket 07. Not fixed here; one line in `Practice:Think` or in the command would do.
2. **A Round in which nobody sends a Creep is shown for 0 s** (ticket 03, note 8), so "-N Lives" and the sent Creeps flash by; the line of the last Round stays readable in the next plan phase. Ticket 05 should give the reveal a short tail.
3. **The title bar says "Turn 3"** (the window's own text for every board game) next to the board's "Round 3 of 10". Left as it is; ticket 06 could let a game name its turns.
4. **The ticket asks for "both players' Lives, gold and next Income on top"**: read as a line over each Lane, inside the board, since the window's own score line is plain text and cannot show a heart.
5. **The new terms are not in the Arcade GLOSSARY yet** (the spec says "when the game is built"); no ticket names it. Suggested for 06.

**2026-12-26, seen in game by Marco, fixed on `feature/arcade-gadget-gauntlet-wave`.** Window at about 880 x 795. Build, upgrade, sell, queue, take back, Lock in, the result line and all icons (also `INV_Chest_Plate01`) worked and drew. Six things overlapped or read wrong; the fixes were not seen in game yet.

1. **Send buttons, "1/2 each" ran into the breastplate.** Sword and breastplate now stand on lines of their own (sword with the Lives, under it the breastplate with the armour), so they cannot meet whatever the text. The gold and Income lines moved up 3 and 4 px to make room.
2. **Spot panel, the fourth Tower row ran over the panel's lower edge.** A row is 35 px high every 37 px (was 38 every 40): the fourth row ends 21 px above the edge, its description 31 px above.
3. **A dim text behind "<Training Dummy>" at the top right.** Read as the line over the right Lane: "<Training Dummy>'s Lane" and the dim "Your Creeps walk here" stand on one line of 310 px and met in the middle. The dim text is now "Your Creeps" (over my Lane "<Training Dummy>'s Creeps"). This reading comes from the code, not from the screenshot: the window's own score row has nothing under the name for this game. If the screenshot shows the text in the row above the board, it is something else.
4. **A clipped "<Tr..." after the hint.** The window adds "<name> has locked in." to the hint on the same line, and the hint filled the line alone. The hint is now "Build on your Spots, send Creeps down the other Lane."; what it lost (Creeps raise the Income) went into the second line.
5. **"Turn 4" in the title bar.** A board can now name its turns (`TURN`, here "Round"): the title bar says "Round 4" and the result card "3 Rounds". Three lines in `UI/GameWindow.lua`; the other games have no `TURN` and read as before. Not changed: after the last Round the title bar counts one further ("Round 11"), as it does for every game ("Turn N+1").
6. **Rules card with the board showing at its sides and through it.** Not changed: it is the window's card for every board game, 500 px wide on a 640 px board and 95 % opaque, so each game shows 70 px of its board left and right and a faint rest through it. Hiding the board under it would be a change for all games.

`tests/run.lua` 559 passed, `tests/smoke.lua` passes (two checks more: the title bar and the card count Rounds, the line over a Lane is short).

**2026-12-26, later.**

- **Point 3 above is settled without a change: it was show-through.** The last still of Marco's recording, taken after the window closed, shows another player's nameplate ("Tomasz Goldnadel") in the game world at exactly that spot. The dark "Tom..." was that nameplate behind the window, whose background is 97 % opaque (`bg` of the Core's Style); nothing in the window draws there. The background stays as it is. The line over a Lane stays short ("Your Creeps"), which does no harm.
- **`Group:Image` of note 2 under "Changed outside the board" is now `Group:File`**, with a texture pool of its own ("file"). Branch `feature/arcade-hooligans` has its own `Group:Image` that draws by art name; in a build with both games the later definition won without a word, and both would have shared one pool of textures.
