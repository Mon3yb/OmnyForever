# SnackBar – several Bars, placed freely (fork)

Status: ready-for-human (in-game test mostly passed on 31 December 2026, see issue 04; seven proposals below wait for the user's decision)

Terms: SnackBar GLOSSARY (Snack, Setup, Condition, Bar, Layout, Anchor, Bag Mode, Hide used, Want) and the Omny Forever GLOSSARY (Module, Core, Hub, Module Tab). Asked for 2026-12-27. Built as SnackBar 0.3.12 on fork master 72ee070 (upstream v0.9.0-beta24 with SnackBar 0.3.11, the potion cooldown numbers).

## Problem Statement

All my Snacks sit on one Bar. I want some of them elsewhere on screen, for example the potions I press in a fight beside my action bars and the flasks, food and elixirs I renew before a pull out of the way, without giving up the one Setup the Conditions choose for where I am.

## Solution

SnackBar can have several **Bars**. The Conditions still choose one **Setup**; each Snack of that Setup sits on one of the Bars, and each Bar is moved on its own in the Core's layout editor. A fresh install, and every existing `SnackBarDB`, has exactly one Bar with every Snack on it, and looks and behaves as before until the player adds a Bar by hand.

## User Stories

1. As a player, I want to add a second Bar by hand, so that nothing changes for me until I ask for it.
2. As a player, I want to put each Snack of a Setup on the Bar I choose, so that one Setup is split over the Bars.
3. As a player, I want to move each Bar on its own in the layout editor (Move...).
4. As a player with an existing SnackBar, I want everything to look and work as before after the update.
5. As a player, I want to remove a Bar again without losing its Snacks.
6. As a player, I want my Setups, Conditions, Shopping, Presets and Wants to stay as they are: only the display splits.

## Decided by the user (2026-12-27)

- One Setup is split over the Bars. The Conditions choose one Setup as today; each Snack in a Setup is assigned to a Bar. Setups, Shopping, Presets and Wants stay as they are.
- Further Bars are added by hand. A fresh install has exactly one Bar; no empty Bars are made for anyone. An existing `SnackBarDB` looks and behaves as before (all Snacks on Bar 1).
- Each Bar is moved on its own in the Core's layout editor.

## Proposals (built this way, not decided: each can still change)

- **P1: at most 4 Bars** (`Snacks.MAX_BARS`). A Setup holds at most 12 Snacks, so four Bars already allow three per Bar; one number to change.
- **P2: only the last Bar is removed, and its Snacks go back to Bar 1**, in every Setup of every character, without a question (a chat line says how many went back). Its place is forgotten; added again it is empty at its default place. Removing a Bar in the middle would renumber the Bars after it, with their places and anchors; with four Bars at most, moving the Snacks over and removing the last is as quick. Alternative: remove any Bar and close the gap; or ask first when the Bar holds Snacks.
- **P3: every setting stays for the account and is the same for every Bar**: Layout, direction, Anchor, icon size, spacing, Scale, Background, Show the Bar, Hide empty, Hide used, Click to use. Only the place is the Bar's own. This keeps the Bar page as it is and the change to the store small. The likeliest wish is a direction per Bar (one across, one down) and after that a size per Bar; both fit later as `barSettings[n]` that override the account's, without touching what is stored now.
- **P4: in Bag Mode everything is on Bar 1** and the other Bars are not shown; they rest with the Setups and come back with them. Bag Mode has nothing to assign (its Snacks are whatever is in the bags). Alternative: a Bar per kind (flasks and elixirs, food, potions ...), which would be a second way of assigning.
- **P5: a Snack is assigned in two ways**, both only with more than one Bar: the number of its Bar stands in its row on the Setups page and a click on it goes to the next Bar; the right-click menu has Show on > Bar 1, Bar 2 ... (a radio list). A Snack added to a Setup starts on Bar 1; Duplicate keeps the Bars; Copy to starts on Bar 1 there. Not built: dragging a Snack onto a Bar on screen (the Bars hold secure buttons, and a drop target on them is one more thing that must not happen in combat).
- **P6: the Bars are the account's, who sits where is the Setup's.** The number of Bars and their places are kept like the settings and the first Bar's place, for the account; the assignment is part of the Setup, so per character and per Setup. A character whose Setups never use Bar 2 simply does not show it.
- **P7: a new Bar stands a row above the one before** (52 px, in the Bar's scale) until it is moved, so it is never under Bar 1. With one Bar the editor and Move... call it "Bar" as today; with several, "Bar 1", "Bar 2" ...

## Implementation Decisions

- **Store** (`Core/Snacks.lua`, pure): `bars` (number of Bars, missing = 1), `positions[n]` for Bar 2 and up; Bar 1 keeps `position`. Per Setup `bars = { [itemID] = n }` with n from 2; no entry = Bar 1, and no table at all while every Snack is on Bar 1. So a `SnackBarDB` that never had a second Bar is byte for byte what 0.3.10 writes, and an older SnackBar reading a newer DB ignores the three fields. `Store:Bars`, `AddBar`, `RemoveBar`, `BarOf(name, id, i)`, `SetBarOf(name, id, n, i)`, `Position(n)`, `SetPosition(point, relPoint, x, y, n)`. A Snack removed from its Setup loses its entry; a swapped one (food Twins) takes the Bar of the one it replaces; an entry for a Bar that is not there reads as Bar 1.
- **Split** (`Core/View.lua`, pure): `View.Split(cells, barOf, count)` after `View.Shown`, so Hide empty and Hide used go by Snack as before and each Bar keeps the Setup's order. **Default place** (`Core/Layout.lua`): `Layout.DefaultPlace(n)`.
- **Frames** (`UI/Bar.lua`): what were file-level variables (frame, buttons, mover, scale, shown cells, reset pending) are one table per Bar. `Bar.Rebuild` splits the shown cells and lays each Bar out with the code that laid out the one Bar. Bar 1 is still the frame `OmnyForeverSnackBar` with buttons `OmnyForeverSnackBarButton<i>`; Bar n is `OmnyForeverSnackBar<n>` with `OmnyForeverSnackBar<n>Button<i>`. A removed Bar keeps its hidden frame (frames cannot be destroyed). No new client function is used: `CreateFrame`, `SecureActionButtonTemplate` and the attribute calls are those the one Bar used.
- **Combat**: as today, one `pending` flag. Adding or removing a Bar, or putting a Snack on another Bar, changes the store at once and the frames in `Bar.Rebuild`, which waits for `PLAYER_REGEN_ENABLED`; a frame for a new Bar is only made there. A Bar moved in the editor in combat keeps its place on screen until combat ends (`reset` per Bar).
- **Layout editor**: Bar 1's anchor `SnackBar.Bar` is registered at file load as before. Bar n's (`SnackBar.Bar<n>`) is registered when the Bar first exists, at login or when it is added. The Core has no way to take an anchor back, so the anchor of a removed Bar loses its `size` and `module`: the editor skips a descriptor without a size, and the Hub's Move... lists a Module's anchors by `module`. It gets both back when the Bar is added again. **Open:** a `Core.UnregisterAnchor` would be cleaner; it was not added because the Core is upstream's and this is a fork feature.
- **Tab** (`UI/Tab.lua`): Bar appearance > Shape and size has a row Bars with `-`, "2 of 4" and `+`. The Snack rows and the menu as in P5. **Chat**: `/snack bars` (how many), `/snack bars add`, `/snack bars remove`; `/snack reset` puts every Bar back; `/snack debug` names the Bars and each Snack's Bar.
- **No new file**, so the update needs only a `/reload`.

## Where this meets the Reagent Strip (`.scratch/snackbar-reagents/spec.md`, another branch, not built)

- `UI/Bar.lua`: everything about a Bar is now inside one table per Bar; the public names are the same (`Bar.Create`, `Rebuild`, `Update`, `UpdateCooldowns`, `CombatEnded`, `ResetPosition`, `IsShown`, `Pending`, `Editor`, `ANCHOR`, `AnchorSize/Read/Default/Save` for Bar 1). New: `Bar.Frame(n)` (the frame of Bar n, default the first) and `Bar.AnchorID(n)`. A Strip that docks to "the Bar" should dock to `Bar.Frame(1)`, which is still `OmnyForeverSnackBar`; **proposal:** it docks to Bar 1 only, and choosing a Bar to dock to is a later step. Its dock must follow `Bar.Rebuild` (the Bar's size changes there) and wait for the end of combat as the Bars do.
- `Core/Snacks.lua`: additions only: `MAX_BARS`, `cleanBars` in the Setup repair, one line each in `Remove`, `NewSetup` and `Swap`, an `n` on `Position` / `SetPosition`, and a block "Bars" at the end. No setting was added to `DEFAULTS`, so Reagent settings do not collide there.
- Whichever lands second rebases onto the other.

## Testing

- `tests/snacks_spec.lua` (six tests: an old DB, adding, assigning per Setup, leaving and swapping, removing, broken values), `tests/view_spec.lua` (Split), `tests/layout_spec.lua` (default place).
- `tests/smoke.lua`: one Bar as ever; adding a Bar; a Snack on Bar 2 with its secure action; the editor moving Bar 2 alone; a change in combat waiting (the smoke test's frames refuse any secure change in combat); Hide empty; Bag Mode; the row's number and the menu; removing; four at most.

## Open questions for the in-game test

- Does Move... list Bar 1 and Bar 2 right after `+`, without a reload, and does the editor show Bar 2's stand-in at the right size?
- Does a click on a Snack on Bar 2 use it (a second parent frame for secure buttons should make no difference)?
- After removing a Bar, is its anchor really gone from the editor and from Move...?
- Is 52 px above Bar 1 a good first place at the user's UI scale?
