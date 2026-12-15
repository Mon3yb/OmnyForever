# LootBoss

A **Module** of Omny Forever that reminds the player to loot a boss they killed, above all for the **Real** (the **Reminder**: a **Hint**, then an **Alert**, only where a boss **May Pay** one). It learns the dungeon **Bosses** from kills and Reals and shows, per **Boss**, its **Real Status** and whether it has **Paid Today**. While **Collecting** (opt-in) it also logs what the client reports about boss kills and loot into the **Log**, for an **Export** (v0.1).

## Language

**Real**:
A Tarnished Undermine Real: the coin each dungeon boss of level 52 and up drops once per day per character, looted by every player from the corpse for themselves.
The client treats it as currency 3469.
_Avoid_: Coin, token

**Boss**:
One dungeon encounter (5-player instances only), known by its encounter ID: its name, its dungeon, its place in the list (the order first seen), its **Real Status** and the NPC IDs of the corpses its **Reals** came from. Added by the first kill; the Bosses of the runs so far are known from the start (the seed: Blackrock Depths and Stratholme from the two **Exports**, these and eleven more dungeons from the Boss Book of 2026-12-15). Per account.
_Avoid_: Encounter (the client's word for the fight), mob, NPC

**Boss Book**:
What LootBoss knows about the **Bosses**: the per-account list of Bosses with their **Real Status**, and **Paid Today** per character.
_Avoid_: Database, boss list (the list is how the Module Tab shows it)

**Real Status**:
Whether a **Boss** pays a **Real**: yes (✓, a Real came from it, or it was seeded), unknown (?, killed but no Real seen yet) or no (✗, marked by the player, or seeded because it was seen killed without a Real). No is final until a click undoes it: no Real makes it yes again (a Real from its corpse goes to no Boss), and it never reminds.
_Avoid_: Drops, flag

**May Pay**:
Whether a **Boss** can pay a **Real** at all, so that its kill reminds: yes for ✓, no for ✗; for ? yes in a dungeon where some Boss is ✓, else by the first level known (the **Boss Level**, the dungeon's lowest level as the dungeon finder gives it, the player's level) against the **Real Level**; with no level known, yes. Decided at each kill; `/lootboss debug` shows why.
_Avoid_: Eligible, can drop

**Real Level**:
52, the lowest level of a boss that pays a **Real**; a boss of level "??" (at least 10 levels above the player) counts as above it for a player of level 42 and up. Not every boss of this level pays one (the ✗ Bosses of Blackrock Depths).
_Avoid_: Min level

**Boss Level**:
The level of a **Boss** as LootBoss sees it: the highest level of an elite the player, the focus or the group's members target during the fight (the client names no boss units in Forever dungeons and gives no level at the kill). Unknown when none of them was targeted.
_Avoid_: Encounter level

**Paid Today**:
A **Boss** has paid the logged-in character its **Real** since the last daily reset. LootBoss's own record (the time the Real arrived, per character), not the game's hidden **Quest Flags**; a Real looted while LootBoss is off is not recorded. The Module Tab writes it as "looted HH:MM"; the term stays Paid Today.
_Avoid_: Done, lockout

**Reminder**:
What LootBoss does after a kill of a **Boss** that **May Pay** a Real (so not ✗) and has not **Paid Today**, in a 5-player dungeon: a **Hint**, then an **Alert**, until the Boss's **Real** arrives. Such a kill is pending until then, until "No Real from this boss", until Close of its Alert, or until 90 s after its Alert showed (pending kills do not survive a reload). The "Reminder" switch in the Module Tab turns it off and on (per account, on on a fresh install).
_Avoid_: Notification, warning, nag

**Hint**:
The quiet first step of the **Reminder**, as soon as the player is out of combat after the kill: a chat line "<Boss> killed - [Tarnished Undermine Real] not looted yet." and a banner at the top centre of the screen that stays until the **Alert** takes over; per Boss a line with "No Real" (marks it ✗) and "x" (dismisses it: no Alert for that kill); no sound.
_Avoid_: Toast, popup

**Alert**:
The loud second step of the **Reminder**, 30 s after the **Hint** when the **Real** still has not come (an Alert due in combat waits until the player is out of combat): one movable window (position kept per account) with a row per pending **Boss** ("<Boss>: Real not looted!", its dungeon, a "No Real from this boss" button that marks it **Real Status** no) and a Close button, and a sound when it appears or a Boss joins it. A Boss leaves it when its Real arrives, on "No Real from this boss", on Close (which silences only the Bosses shown, not kills still waiting for their Hint or Alert), or by itself 90 s after it showed; the window hides when empty.
_Avoid_: Popup, dialog, warning window

**Fold**:
Which dungeons the Module Tab's boss list shows expanded (the header and its **Bosses**) and which collapsed (only the header with "N / M Reals today"); a click on a header switches it. The player's choice is kept per account; a dungeon shown for the first time starts collapsed unless it is the only one; the dungeon the player is in shows expanded by itself when the tab opens or the player enters it, without changing the player's choice.
_Avoid_: Accordion, tree, group (a dungeon is not a group of players)

**Collecting**:
Whether LootBoss adds **Log Lines** to the **Log**: the "Collect data" switch in the Module Tab, per account, off on a fresh install. Switched off, no Log Lines are added (the events still feed the **Boss Book**) and the Log stays until "Clear log". Only while collecting does the Module Tab offer the Log view and `/lootboss note` log a note.
_Avoid_: Logging, recording, debug mode

**Log**:
The **Log Lines** collected so far, per account, the newest 1500 kept; it grows only while **Collecting**.
_Avoid_: History, trace

**Log Line**:
One thing the client reported, as plain text: time, a tag (`ENCOUNTER_END`, `LOOT_SLOT`, …) and `key=value` fields; secret values written as `<secret>`.
_Avoid_: Entry, event (an event may give several Log Lines)

**Export**:
The **Log** with a header line as one text in the Module Tab, to copy out of the game.
_Avoid_: Dump, report

**Quest Flags**:
The quest IDs the game counts as completed for a character. Hidden ones may be how the game remembers that a boss paid its **Real** today; the **Log** names the ones a kill set and the ones the daily reset cleared.
_Avoid_: Completed quests, lockouts
