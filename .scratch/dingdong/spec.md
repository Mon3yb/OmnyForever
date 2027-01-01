# DingDong – Reminders the player puts together

Status: ready-for-human (0.1.0 built 2026-12-22; in game the first Reminder, the scan and the reset time work; 0.1.1 and 0.1.2 same day)

Terms: DingDong GLOSSARY (Reminder, Rhythm, Condition, Due, Done, Later, Put away, Announcement, Note, Toast, Banner, List) and the Omny Forever GLOSSARY (Module, Core, Hub, Module Tab).

## Problem Statement

I want to scan the auction house once a day when I am in Stormwind, and I forget. The same goes for other things: every Wednesday, when a cooldown is ready, on entering a dungeon. I want to put such Reminders together myself and be told at the right moment, with a popup like LootSnitch's.

## Prototype and verdict (2026-12-22)

An HTML walkthrough and an in-game prototype (branch `prototype/dingdong`) showed three Announcement styles and three editors. Chosen: the style **per Reminder**, and the editor as **cards** (When, Done, Conditions, Show). Kept from the proposal without a word against it: the name DingDong, a Day that starts at the daily reset (setting: midnight).

## User Stories

1. As a player, I want a Reminder "every day, in Stormwind, until the auction house is scanned", ready as a template.
2. As a player, I want to choose how often: every day, on weekdays (and whether a missed day stays due), some hours after I did it, on every visit, once.
3. As a player, I want to choose where and when: Place (searchable zone picker), Instance, Group, Character, Time of day, each Ignore / Is / Is not.
4. As a player, I want a Reminder to tick itself off when I scan or open the auction house, open a mailbox or open the bank, wherever I do it; a click always does as well.
5. As a player, I want to choose per Reminder whether it counts for the account or for each character.
6. As a player, I want to choose per Reminder how it shows (Note, Toast, Banner, List only) and its sound (none, soft, alarm), and to preview it.
7. As a player, I want to answer Done or Later, or close it and find it on the "To do here" List while I am still there.
8. As a player, I want nothing to pop up in combat (setting).
9. As a player, I want to read a Reminder as one sentence, and why it shows or not right now.
10. As a player, I want to start from templates.
11. As a player, I want to move Notes, Toasts, Banner and List like every other frame, and choose the layer of all but the List (0.2.3: that one always stays behind windows, on Low; Blizzard's AddOns window is on High, bags and most windows on Medium).
12. As a player, I want to duplicate a Reminder from a right-click menu, and rename, switch or delete it there.
13. As a player, I want to drag Reminders in the list into my own order.

## Implementation Decisions

- `Core/` is pure: `Due.lua` (when Due, the states off / done / wait / later / list / combat / announce, the answers), `Book.lua` (`DingDongDB`, templates, editing), `Text.lua` (the sentence and the why). `Adapter/Game.lua` guards every client call. `UI/` holds Style, Announce, Widgets, Editor, Tab.
- The world is read once a second (zone, instance, group, combat, clock); events only for what ticks a Reminder off (`AUCTION_HOUSE_SHOW`, `MAIL_SHOW`, `BANKFRAME_OPENED`). No zone text (loading screen): the last look stays.
- A full scan: Auctionator's public `RegisterForDBUpdate` also fires after a plain search, so DingDong listens on its internal EventBus for `FullScan.Events.ScanComplete` and `IncrementalScan.Events.ScanComplete`. If a later Auctionator renames them, a scan ticks nothing off and `/ding debug` says "scan events = 0". A scan also ticks off "Auction house opened".
- A new account starts without Reminders (0.1.2, the user's wish after the first round in game); + New Reminder offers the templates, the auction house one first.
- The Day starts at `C_DateAndTime.GetSecondsUntilDailyReset` (else `GetQuestResetTime`), its weekday is the local date of that moment.
- The Character Condition is an addition to the approved design: Reminders are per account, so a cooldown on one character would otherwise come up on every other one.
- Progress per owner (account or character), keyed by the Reminder's ID. A changed Rhythm starts anew: a weekday already over is not missed.
- Put away ends with the Visit; a login is a new Visit, a `/reload` is not.
- A Condition set to Ignore keeps its values until the next reload, so a misclick loses nothing. A Condition without a value never holds: its name turns red and the card says so.
- Icon picker (0.1.1): a search box over a grid of the 4143 icons the client's items and spells use, 36 suggested ones first. `Core/IconData.lua` (file name, some item and spell names, further words) is written by `docs/icon-data.py` from the client's tables (wago.tools, build 1.60.1.71542) and read when the picker first opens. All words of the search must match; the icon's own name and hand-written tags ("auction", "mailbox") rank before the names of what uses it. English only.
- Preview (0.1.1): on a Reminder that shows anyway it only plays the sound, and answers count. Else the Note says "Preview", and what ticks the Reminder off also ends the Preview. In 0.1.0 a Preview of a Due Reminder kept its Note on screen after the scan had ticked it off (found in game).
- Deleting asks once (the button says "Sure?"; in the right-click menu a submenu says "Yes, delete").
- Right-click menu (0.1.4): in the tab's list only, the game's own menu (`MenuUtil`). On screen a right-click stays Later. It chooses no Reminder by itself; Duplicate and Rename open theirs in the editor, and deleting another one than the chosen leaves the editor alone.
- A Copy (0.1.4; `Book.Duplicate`) takes every field but the ID, the name and On: the next free number in the name ("Mail (2)" gives "Mail (3)"), switched off, no Progress. Off, because a Copy that is Due here would show while it is still being edited.
- Dragging (0.1.5; `Book.Move`): the order is that of `reminders`, so it also decides which Announcement comes first. Moving keeps the ID and the Progress and leaves the editor alone; letting go outside the list (more than two rows above or below it, too), or closing the Hub, cancels.
- Held still (0.1.6): the client reports a drag only once the mouse moves, so after 0.2 s with the button down the Reminder gets a frame. Letting go then is still a click.
- Arrow cross (0.1.7): the cursor `UI_MOVE_CURSOR` from the moment the frame shows until the button is let go. Not when the mouse is only over a Reminder, the user's choice.
- Profession cooldowns (0.2.0): a Timer for the cooldown Rhythm. Saved as `timer` beside `every = "after"`, so a version without it falls back to the hours. The client is asked soon after `SPELL_UPDATE_COOLDOWN` / `BAG_UPDATE_COOLDOWN`, else once a minute, never in combat; a ready time never moves back. A time of 15 minutes or less without its whole duration is not believed (it may be the global cooldown or Elemental Fire). Settings has Forget cooldowns, as only its own login could tell that a character lost them. Choosing a Timer sets name and icon (0.2.1, the user's wish): at once over a default one, after a question with a look at both over the player's own. The editor has a switch Profession cooldown / Own timer (0.2.4): the hours were hidden at the end of the menu.
- `DingDongDB` (per account): `reminders`, `progress`, `characters`, `settings` and the frames' places. The prototype's `DingDongPrototypeDB` is not read.
- Accent `#4FA3FF`, sidebar group Character. `/ding` (`/dingdong`), `/ding settings|list|place|debug`.

## Testing

`luajit tests/run.lua` (Due, Book, Text) and `luajit tests/smoke.lua` (days with the example Reminder, every style and answer, the editor, the settings, without Auctionator) against a stubbed client.

Seen in game 2026-12-22: Auctionator's scan event (`full_incremental_scan_complete`), the daily reset at 05:00 local time. Seen in game 2026-12-31: the texts fit in the editor, every sound plays, every icon of the picker has its picture.

## Out of Scope

OR between Conditions, more than one auto-tick per Reminder, sharing Reminders, reminders about buffs, items or quests.
