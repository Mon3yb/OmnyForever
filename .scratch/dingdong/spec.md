# DingDong – Reminders the player puts together

Status: ready-for-human (0.1.0 built 2026-12-22, untested in game)

Terms: DingDong GLOSSARY (Reminder, Rhythm, Condition, Due, Done, Later, Put away, Announcement, Note, Toast, Banner, List) and the Omny Forever GLOSSARY (Module, Core, Hub, Module Tab).

## Problem Statement

I want to scan the auction house once a day when I am in Stormwind, and I forget. The same goes for other things: every Wednesday, when a cooldown is ready, on entering a dungeon. I want to put such Reminders together myself and be told at the right moment, with a popup like LootSnitch's.

## Prototype and verdict (2026-12-22)

An HTML walkthrough and an in-game prototype (branch `prototype/dingdong`) showed three Announcement styles and three editors. Chosen: the style **per Reminder**, and the editor as **cards** (When, Done, Conditions, Show). Kept from the proposal without a word against it: the name DingDong, a Day that starts at the daily reset (setting: midnight).

## User Stories

1. As a player, I want a Reminder "every day, in Stormwind, until the auction house is scanned", there from the start.
2. As a player, I want to choose how often: every day, on weekdays (and whether a missed day stays due), some hours after I did it, on every visit, once.
3. As a player, I want to choose where and when: Place (searchable zone picker), Instance, Group, Character, Time of day, each Ignore / Is / Is not.
4. As a player, I want a Reminder to tick itself off when I scan or open the auction house, open a mailbox or open the bank, wherever I do it; a click always does as well.
5. As a player, I want to choose per Reminder whether it counts for the account or for each character.
6. As a player, I want to choose per Reminder how it shows (Note, Toast, Banner, List only) and its sound (none, soft, alarm), and to preview it.
7. As a player, I want to answer Done or Later, or close it and find it on the "To do here" List while I am still there.
8. As a player, I want nothing to pop up in combat (setting).
9. As a player, I want to read a Reminder as one sentence, and why it shows or not right now.
10. As a player, I want to start from templates.
11. As a player, I want to move Notes, Toasts, Banner and List like every other frame, and choose their layer.

## Implementation Decisions

- `Core/` is pure: `Due.lua` (when Due, the states off / done / wait / later / list / combat / announce, the answers), `Book.lua` (`DingDongDB`, templates, editing), `Text.lua` (the sentence and the why). `Adapter/Game.lua` guards every client call. `UI/` holds Style, Announce, Widgets, Editor, Tab.
- The world is read once a second (zone, instance, group, combat, clock); events only for what ticks a Reminder off (`AUCTION_HOUSE_SHOW`, `MAIL_SHOW`, `BANKFRAME_OPENED`). No zone text (loading screen): the last look stays.
- A full scan: Auctionator's public `RegisterForDBUpdate` also fires after a plain search, so DingDong listens on its internal EventBus for `FullScan.Events.ScanComplete` and `IncrementalScan.Events.ScanComplete`. If a later Auctionator renames them, a scan ticks nothing off and `/ding debug` says "scan events = 0". A scan also ticks off "Auction house opened".
- Without Auctionator the first Reminder starts switched off (nothing could tick it off).
- The Day starts at `C_DateAndTime.GetSecondsUntilDailyReset` (else `GetQuestResetTime`), its weekday is the local date of that moment.
- The Character Condition is an addition to the approved design: Reminders are per account, so a cooldown on one character would otherwise come up on every other one.
- Progress per owner (account or character), keyed by the Reminder's ID. A changed Rhythm starts anew: a weekday already over is not missed.
- Put away ends with the Visit; a login is a new Visit, a `/reload` is not.
- A Condition set to Ignore keeps its values until the next reload, so a misclick loses nothing. A Condition without a value never holds: its name turns red and the card says so.
- Deleting asks once (the button says "Sure?").
- `DingDongDB` (per account): `reminders`, `progress`, `characters`, `settings` and the frames' places. The prototype's `DingDongPrototypeDB` is not read.
- Accent `#4FA3FF`, sidebar group Character. `/ding` (`/dingdong`), `/ding settings|list|place|debug`.

## Testing

`luajit tests/run.lua` (Due, Book, Text) and `luajit tests/smoke.lua` (days with the example Reminder, every style and answer, the editor, the settings, without Auctionator) against a stubbed client.

Open, only the game can tell: the scan events of the installed Auctionator, the hour of the daily reset, the icons, fonts and text widths, the sounds.

## Out of Scope

OR between Conditions, more than one auto-tick per Reminder, sharing Reminders, reminders about buffs, items or quests.
