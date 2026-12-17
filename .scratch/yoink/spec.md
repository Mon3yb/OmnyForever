# InstaYoink – loot fast, leave BoP behind, see what it is worth

Status: ready-for-human (in-game test)

Terms: InstaYoink GLOSSARY (Yoink, Left Behind, Feed, Toast, Merge; to be written in slice 1) and the Omny Forever GLOSSARY (Module, Core, Hub, Module Tab). Asked 2026-12-17; designs with Fable; decision page `.scratch/yoink/entscheidungen.html`. SpeedyAutoLoot / FasterLoot looked at for ideas only (no code taken).

## Problem Statement

Looting through the default loot window is slow, and when I farm I lose track of what dropped and whether it is worth vendoring, selling on the AH or disenchanting. In a group I do not want BoP items picked up by accident.

## Solution

A new Omny Forever Module, **InstaYoink**. A **Yoink** empties a loot window the moment it opens, hiding the window. Some slots are **Left Behind** on purpose (BoP by setting, master loot, full bags); then the window shows with just those. The **Feed** shows each looted item as a **Toast** in our style, with vendor price, AH price and DustBuster's Verdict; repeats **Merge** into one Toast.

## User Stories

1. As a player, I want every loot window (mobs, herbs, ore, skinning, fishing, chests) emptied instantly when the game would auto-loot it.
2. As a player, I want my auto-loot setting and its modifier (Shift) respected, so InstaYoink never fights me.
3. As a player, I want BoP items left behind: off, in a group, or always (default: in a group).
4. As a player, I want quest items always looted, even when BoP.
5. As a player, I want the loot window to appear when something is left behind, so nothing is silently swallowed.
6. As a player, I want a Feed of what I loot, with vendor and AH price of the stack and a Verdict chip.
7. As a player, I want repeats of an item and money merged into one Toast.
8. As a player, I want a hint Toast while a BoP item still lies in the loot window.
9. As a player, I want to move the Feed, test it, and set its minimum quality.
10. As a player testing the Module, I want `/yoink debug` to print what the client gives.

## Implementation Decisions

- **New Module** `OmnyForever_InstaYoink` (ADR 0001), depends on the Core; OptionalDeps Auctionator, OmnyForever_DustBuster. Account-wide `InstaYoinkDB`. Accent Periwinkle `#7C8CFF` (chrome only: header, 2px edges, switches; never item names, as it is close to rare blue). `/yoink`, alias `/iy`: opens the tab; `/yoink test` shows sample Toasts; `/yoink debug` prints auto-loot CVar, modifier, loot method and threshold, group state, Auctionator, DustBuster.
- **When to Yoink**: only when `GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE")`. Otherwise the default loot window behaves as usual.
- **Yoink pass** on `LOOT_READY` (debounced, it can fire twice): walk slots from last to first; `LootSlot` each slot unless it is Left Behind. Re-check until `LOOT_CLOSED` for slots lag left (respect Forever's C_Timer order, see platform facts).
- **Left Behind**:
  - BoP by setting: `off` / `group` (`IsInGroup()`, party or raid; solo in an instance is not a group) / `always`. Bind type from `GetItemInfo`; **unknown bind type counts as BoP**.
  - Quest items are never Left Behind for BoP (no switch).
  - Master loot: items at or above the loot threshold are never touched. Group loot / need before greed: `LootSlot` only starts the roll, fine.
  - Full bags (`UI_ERROR_MESSAGE` inventory full) and slots still there after the re-check.
- **Loot window**: hidden while Yoinking (fixed behaviour, no switch); shown as soon as anything is Left Behind. Only the default loot frame is supported (no XLoot/ElvUI handling).
- **Feed source**: `CHAT_MSG_LOOT` self loot (`LOOT_ITEM_SELF`, `_MULTIPLE`, includes roll wins) and `CHAT_MSG_MONEY` (own and split share). Not shown: pushed items (purchases, quest rewards), created items. Patterns built from GlobalStrings, after GoldDigger's `Adapter/Game.lua` (copied, Modules stay independent).
- **Toast** (variant A, "Toast-Stapel"): 1px border, 2px quality-colour edge, 20px icon, name in quality colour, count dim; second line: `V` vendor price × count, `AH` Auctionator price × count, missing price `–` (filled in on `GET_ITEM_INFO_RECEIVED`); Verdict chip right (`AH` / `VND` / `DE`; plain `AH`, as the game's default font has no `▲`), only when DustBuster is loaded and gives a Verdict. Tab: Prices Vendor / AH / Both (default Both), Verdict chip switch (default on). Money Toast: one line in coin colours.
- **Merge**: same item while its Toast is visible → count up, timer restarts, short accent flash. Money merges the same way. BoP hint Toast (`BoP still here: [item]`, dashed accent border) never merges, no fade, gone on `LOOT_CLOSED` or when the item is taken.
- **Feed defaults**: on; from grey quality; 10 s life (6 s until 0.3.1) + 0.5 s fade; hover pauses and shows the item tooltip; max 6 Toasts, newest on top; anchored bottom right above the bags; Unlock to drag, Reset position. No minimum value; life, scale and more in the Feed look (0.5.0).
- **Verdict**: DustBuster gets a small public function (e.g. `OmnyForever_DustBuster.VerdictFor(link, count)`), its own version bump and test. InstaYoink never computes a Verdict itself.
- **AH price**: InstaYoink's own Auctionator adapter after DustBuster's/GoldDigger's.
- **No session totals** (that is GoldDigger's).
- **Defaults on first start**: Fast Loot on, BoP `group`, Feed on.
- **Pure core** (tested with LuaJIT): slot decision (Left Behind rules), Yoink gate (CVar/modifier), chat parsing, Feed model (Merge, life, max), price formatting. `Adapter/Game.lua` guards every client call.
- **Always Yoink** (0.4.0, asked 2026-12-17): an account-wide list of item IDs (`InstaYoinkDB.always`) whose items are never Left Behind for being BoP, e.g. Forever's BoP crafting mats (Mote of Unstable Magic, Scourgestones). Only the BoP rule: master loot, full bags, locked slots and leftovers stay; quest items unchanged; an item on the list with an unknown bind type is looted. No seed entries. The BoP items recently Left Behind are kept for the session (8, newest first) and offered in the tab. Tab: an "Always yoink (n)" button in the BoP section opens a view over the page (the page had no room for a section): the list (icon, name in quality colour, Remove; 12 rows, mouse wheel, `Style.ScrollBar`), a box for an item link, ID or cached name (or a dragged item), the recently Left Behind with Add (hidden when on the list). No click on Toasts. No shift-click into the box: hooking `ChatEdit_InsertLink` tainted the chat edit box on Forever (SnackBar); `/yoink always <link|id|name>` + shift-click in chat instead, `/yoink always remove <...>`, `/yoink always` lists, `/yoink tab` opens the view. The BoP hint's second line: "Stays in the loot window. Always yoink: /yoink tab." `/yoink debug`: the list's size, "-> taken (always yoink)" per slot.
- **Feed look** (0.5.0, asked 2026-12-17): `InstaYoinkDB.look`, per account, through `Core/Settings.lua` (`Look`, `SetLook`, `StepLook`, `ResetLook`; a number out of range is fitted in, junk and unknown keys are dropped, a default is not stored). Scale 0.6-1.6 step 0.05 (1), background opacity 0.3-1 step 0.05 (0.97, today's `C.bg` alpha; a step from it goes to 0.95 / 1), width 240-380 px step 10 (290), Toast time 3-30 s (10; `Feed.New{ life, max }`, `SetLife` / `SetMax`, `Feed.LIFE` / `Feed.MAX` the defaults; a Toast already shown keeps its time until it Merges, a lower Max pushes out at once), Max Toasts 3-10 (6), grow `up` (the newest at the bottom of the Feed's place, today) / `down` (the frame's place stays, the newest at its top, older ones below), icons on / off, price line on / off (off: an item Toast is one 24 px line, name and best value, no chip; a BoP hint keeps its two lines). Live: `FeedUI.ApplyLook` resizes and rescales the frame (the mover follows, clamped to screen) and reshapes the rows. Tab: "Feed look" button in the Feed section opens a view over the page (as Always yoink), `-`/`+` steppers (a copy of SnackBar's), Up / Down, two switches, Reset look, Test, Unlock; while the view is open an empty Feed shows the samples (on opening and after each change). `/yoink look` opens it. The sample BoP hint lasts the Toast time.
- **Sub-tabs and the picker** (0.6.0, asked 2026-12-17: "no buttons that open a view with Back, rather tabs like NeedyGreedy's History and Stats"; "adding items is really bad, rather like BetaCarrot or SnackBar from the inventory"; "the tab is not very appealing"): the Module Tab has a header line (a dot and `Text.State`: "Yoinking every loot window" / "Yoinking while Shift is held" / "Fast Loot is off") and four sub-tabs (`Text.VIEWS`: Loot, Feed, Feed look, Always yoink (n); the chosen one in the accent with a line under it, kept for the session, `Tab.Show(key)`), each grouping its settings in cards (a panel a shade darker than the page, 1px edge, heading in the accent). Loot: Fast Loot, BoP items left behind (the chosen mode explained next to the buttons), Status (auto-loot line, Auctionator and DustBuster with a lamp). Feed: Toasts (Feed, Show money, Show items from), Prices (Vendor / AH / Both, Verdict chip), Place (Unlock, Reset position, Test). Feed look: Size and time (the steppers), Layout (Grow, icons, price line), Reset look / Test / Unlock; the samples show only while it is shown (a frame left shown would show them when the Hub opens: `Tab.Show` hides it also while the Hub is closed). Always yoink: the list on the left (13 rows, an x per row or a right-click removes, item tooltip), on the right the picker "Add from your bags" (a 11 x 4 grid of icons, `Game.BagItems` -> `Always.Candidates`: BoP items (bind type 1) or Everything with BoP first, each item once, none on the list; mouse wheel by rows, `Always.Scroll`) and "Recently left behind" (up to 8 icons, those not on the list, `Recent:Offered`); a click adds, the item's tooltip on hover; an item dragged onto the sub-tab (a catcher frame below the cards, not over the sub-tabs) is added. The edit box is gone: the grid, drag and `/yoink always <link|id|name>` cover it. The picker follows `BAG_UPDATE_DELAYED` and `GET_ITEM_INFO_RECEIVED` (not one that failed: it would ask again each frame) at the next frame. `/yoink` opens Loot, `/yoink feed`, `/yoink look`, `/yoink tab` the others.
- **Strata** (0.6.0, asked 2026-12-17: "the frame strata should be a setting", "quite high" by default): a key of the Feed look, `Settings.STRATA` = LOW, MEDIUM, HIGH, DIALOG, FULLSCREEN_DIALOG, TOOLTIP, default DIALOG (it was a fixed MEDIUM); a stepper in the Feed look sub-tab ("Dialog", "Fullscreen dialog"); anything else stored is the default; `FeedUI.ApplyLook` sets it live (the Toasts and the mover are children and follow). NeedyGreedy's Board got the same setting with HIGH as default: the Board is large, takes the mouse and opens during rolls, and the game's roll frames and popups stand in DIALOG.
- **Release**: each slice is committed and installed only. CurseForge only on the user's explicit go after the in-game test.

## Slices

1. `issues/01-fast-loot.md` – Yoink, Left Behind, loot window, tab, slash commands.
2. `issues/02-feed.md` – Feed with vendor price, money, Merge, BoP hint, Unlock, test.
3. `issues/03-ah-verdict.md` – Auctionator adapter, DustBuster `VerdictFor`, chip.

## Open questions for the in-game test

- Does `LOOT_READY` fire twice on Forever, and does looting from last to first leave nothing behind?
- Is the bind type cached for most drops, or are many unknown (and so Left Behind as BoP)?
- Does hiding the default loot frame and showing it again keep its slots clickable?
- Group loot: does `LootSlot` on a roll item behave (roll window, nothing lost)?
- Which inventory-full error text does Forever send?
- Always Yoink (0.4.0): is a BoP item on the list looted in a group without a confirm popup (the game's "will bind" dialog)? Does dragging an item onto the Always yoink view work, and does `/yoink always` + shift-click give the link?
- 0.6.0: do the sub-tabs and cards look right (no text running out of a card, the Always yoink label with its count fits)? Does the picker show the BoP items in the bags (soulbound gear, BoP mats), does a click add, does dragging an item onto the sub-tab still work, does a right-click on a row remove? Is Dialog a good strata for the Feed (Toasts over the Hub and other windows; do they get in the way of the game's popups)?
- Feed look (0.5.0): does the Feed stay on screen at 160% and 380 px after it was dragged near an edge (the scale also scales its offset from the anchor)? Is the compact line readable, and does Grow Down feel right where the Feed sits by default?
