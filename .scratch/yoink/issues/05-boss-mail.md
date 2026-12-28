# 05 – Boss mail

Status: ready-for-human (in-game test)

## What

Asked 2026-12-28, in place of the switch "Count loot left in a boss" of GoldDigger (PR #63): the player farms a dungeon alone, leaves the boss's items in the corpse on purpose and gets them by mail. An option of InstaYoink, ticked per dungeon; GoldDigger counts it without a switch. Look: the "receipts" prototype (a table of what was left and what arrived).

## In-game test (2026-12-28, Zul'Farrak, alone, level 60, a throwaway AddOn that only recorded)

- 8 of 8 blue items out of 7 bosses came, in one mail ("Lost Item" from "Steamwheedle Lost and Found"), sent on leaving the dungeon, before the reset.
- The loot window was closed by hand, so `CloseLoot()` is not tried yet.
- From PR #63: what stays in a rare mob is not mailed.

## Decisions

- Only blue, non-quest items out of one corpse of a boss in `Core/Bosses.lua`: nothing else was seen to be mailed.
- Order: Never Yoink, Always Yoink, Boss mail, then master loot, full bags, BoP.
- The window closes by itself only in a Confirmed dungeon (`Mail.PROVEN`, or a mail arrived). It is closed up to three times, 0.25 s apart; still open after that it is shown. A corpse opened again shows the window (user's decision); Shift takes everything.
- The list of dungeons: the group finder's own list (one entry per map), plus those of `Core/Bosses.lua` (Ragefire Chasm is not in the finder) and those entered. A dungeon without known bosses can't be ticked.
- A Receipt is matched by item ID and by when the mail was sent; mail from players and COD is ignored. Missing after two complete looks at the mailbox, each 10 minutes or more after leaving: the dungeon goes off, unless the rest of that run arrived. A right-click takes a Receipt off the list.
- GoldDigger counts the reason `mail` when the window closes and does not take it back if the mail never comes.

## To test in game

- Does the loot window close by itself in Zul'Farrak, without an error?
- Do the Receipts turn to Arrived at the mailbox, also after a `/reload`?
- Does GoldDigger's Session window count the items once?
- Another dungeon: does its mail come, and on leaving as well?

## Log

- 2026-12-28 (user, Stockade): 6 of 6 items arrived on leaving, a Sealed Journeyman's Writ among them. The window did not close by itself; the last 20 windows are now logged in `InstaYoinkDB.mail.log`.
- 2026-12-28 (agent): built, InstaYoink 0.9.0 and GoldDigger 0.25.0.
