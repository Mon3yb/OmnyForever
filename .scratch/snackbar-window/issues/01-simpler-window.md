# 01: A simpler SnackBar window

Status: ready-for-human

Marco, 2026-12-31: the window is "way too overcrowded and complicated". All functions stay, less shows at once.

## What

- Four pages: Setups, Reagents, Shopping, Settings.
- Setups: one choice "The Bar shows" in place of Automatic / Pin / the Everything in my bags switch; the Snacks as icons, one row for each Bar; a + square at the end of each Bar adds to it and shows where a dragged icon can go; Rename, Duplicate, Delete, sorting and adding or removing a Bar as buttons; Conditions and what the Setup is worth open in place.
- Reagents: what shows on the Strip (Show, Show at). Shopping: two parts, Snacks and Reagents (Auto-buy, Want, Always upgrade, Fill ammo bag).
- Settings: five groups, with an explanation of the setting pointed at.
- Wide windows show no panes side by side any more.

## Checked

Unit, smoke and resize tests. Pages drawn from the real code at the smallest page (838 x 489), with four Bars and 24 Snacks.

## To check in game (first build; for the current state see the end)

- Drag an icon to another place, to another Bar and onto a + square; + adds to its own Bar.
- Add and remove a Bar; the Snacks of a removed Bar go back to Bar 1.
- The Bar shows: Automatic, one Setup, Everything in my bags.
- Conditions and Rename keep what was typed; Auto-buy and Want on Shopping still buy.
- Entering combat with a menu open or while dragging; the smallest and a large window.

## Marco's report, 2026-12-31 22:56 (build 8795dc1)

"Looks good so far and works", with these to change:

- Clicking, dragging, right-clicking a Snack and its tooltip did nothing, and Remove this Bar failed on Bar 4. Cause (from the code, to be confirmed in game): the rows of the Bars take the mouse and lay at the same frame level as the icons and buttons on them. Now those lie above, and the smoke test checks the levels.
- Every Bar can be removed, the first too, and it asks first. The Bars after it move up one number and stay in their place on screen.
- A right-click removes the Snack. Its old menu is behind More... in the details.
- A popup beside the + square in place of the area below the Bars (mockup, Marco chose the icons, 2026-12-31); the details of a Snack are a card under its icon. To check in game: the popup follows the + once the mouse leaves it, a click beside it closes it, Bars of a full page stay reachable.
- The question before a Bar goes says that all characters share the Bars (Marco was unsure).

## Marco's wishes, 2026-12-31 23:21 to 23:25

- A box for each Bar with its name at the side and an x to remove it; below them an empty, dashed Bar that adds one (a click, or a Snack dropped on it). Marco chose "labels at the side with boxes" from the mockup.
- Move... lists all Bars first, then Reagents (while it has a place of its own) and the Replace popup.
- To check in game: the x, a Snack dropped on the empty Bar, the order in Move..., the look of the dashes at the UI scale used.

## Marco's wish, 2026-12-31 23:36

- Settings page: what a setting does is in its tooltip, no longer said at the bottom. The tooltip stands between the names and the buttons.
- To check in game: the tooltip stays put along a line and covers neither the names nor the buttons.
- "+ Add Bar n" stands at the left, under the names of the Bars, in place of the first square: it cut through the squares before (Marco, 23:37).

## Marco's wishes, 2026-12-31 23:38 to 23:39

- A Bar can have a name (a click on "Bar 1" at its side), up to 16 letters, used wherever the Bar is named. It takes up to three lines; a long word is written smaller.
- Each character has its own Bars (`ownBars` in its entry of SnackBarDB). The shared ones of older builds stay in the file as they were: a character starts from a copy of them, and an older SnackBar still reads them. Places keep the Scale they were saved in, as the settings stay the account's.
- To check in game: the Bars stand where they were after the update, on a second character too; a Bar removed or moved on one stays on the other; names, short and long.

## Marco's wish, 2026-12-31 23:45

- Each Bar has its own direction (`directions` in `ownBars`), at first that of the old setting; a small button under the x turns it. "Direction" is gone from Settings. A new Bar runs as the one before it. The Reagent Strip goes by the first Bar.
- "Side that stays put" and "After 12" stay one setting for all Bars; with Bars of both kinds they read "Left/Top", "Down/Right".
- To check in game: one Bar down and one across, turned and back at the same place, with a second line, Stacked, and the tooltips on Shape and size.

## Marco's wishes, 2026-12-31 23:49 to 23:56

- Each Setup has its own Bars, places too (`ownBars` in the Setup; Bag Mode's in the character's entry). A Setup without its own starts from a copy of the character's. Move... on the page of a Setup shows and moves the Bars of that Setup until the layout editor closes; combat brings the right ones back.
- "+ New Setup" opens a form: name, Snacks (copy, none, Preset), "Bars like" a Setup. Mockup A, https://claude.ai/artifact/WDDRKG1cocH3jeSDQPsw5N; built before Marco picked, to be changed if B is chosen.
- Direction, the side that stays put and After 12 are each Bar's own, in a popup of the small button under the x ("Bar settings" on the page of Everything in my bags). Settings keeps what is the same for all Bars.
- A right-click on a Snack asks with a red X over the grey icon; a click on it removes. Undo above the Bars brings back removed Snacks and Bars, up to 20 steps, until a reload; changes made since stay.
- "Change" is "Conditions" now; the dashed empty Bar has one grey + square.
- To check in game: Bars stand where they were after the update; two Setups with other Bars, changed by Conditions in and out of combat; Move... from the page of a Setup not on screen, also with a fight in between; the red X goes with a click anywhere, also outside the window; Undo of a Snack and of a Bar; the form and its lists at the smallest window; Bar settings of a Bar down the screen with two lines.

## Marco's wishes, 2027-01-01 00:00 to 00:22

- Marco picked A for a new Setup (as built).
- The Settings page holds common settings; each Bar can override Shape and size, What shows, Warnings, Show and Click to use in its popup (`looks` in `ownBars`). Its own has a dot; the x that brings the common value back stands beside the value, not beside the name. The Settings page says which Bars differ. Ask before replacing, Twins count as one and Reagents beside the Bar are common only. The Reagent Strip looks like the first Bar and hides with the common switch only.
- To check in game: another icon size, Scale and Low count for one Bar; its place stays when its Scale changes; a Bar not shown; Click to use off for one Bar; a change made in combat waits; the x.

In game (Marco, 07d28c2, 2027-01-01 00:30): own icon size and Scale leave its place and the other Bars alone; Click to use off for one Bar; a size changed right before combat; the x brings the common value back. Fault: the x next to a switch often flipped the switch (Marco's recording, 00:44). `Style.Switch` takes clicks up to 180 to its right, over the x; which of the two got the click hung on the order they were shown in. Fixed: in the popup a switch takes clicks on its name at the left only, and the x lies above it. The rows with - and + or two choices had no overlap. Confirmed in game (Marco, a394bbf, 00:54).

## In-game checks: state on 2027-01-01 00:55 (build a394bbf)

This list replaces the "To check in game" lines above.

Confirmed by Marco:

- A right-click on a Snack removes it (build before the red X).
- A Bar's own icon size and Scale: it stays in its place, the other Bars do not change.
- Click to use off for one Bar.
- A Bar's icon size changed right before combat: nothing jumps, no error.
- The x beside a changed setting brings the common value back, at once and without changing the page; its empty place does nothing.

Marco on 2027-01-01 01:17, asked about the open checks below, those four first: "everything works". Counted as passed:

- Two Setups with different Bars, switched by Conditions in and out of combat: the right Bars stand in the right places after the fight.
- Move... from the page of a Setup that is not on screen: it moves that Setup's Bars only; also with a fight in between.
- Undo brings back a removed Snack and a removed Bar, with its name, place and settings.
- The red X: a right-click greys the icon, a click on the X removes, a click anywhere else keeps the Snack.
- Bars stand where they were, on a second character too; a Bar moved or removed on one character stays on the other.
- Any Bar can be removed (the first and the fourth too): it asks first, and its Snacks go to Bar 1, or to the next Bar when the first is removed.
- Drag a Snack to another place, another Bar, a + square and the empty dashed Bar; the popup of the + adds to its own Bar.
- A Bar down the screen and one across, turned and back at the same place, one with more than 12 Snacks.
- "+ New Setup": copy, no Snacks and a Preset, with the Bars of another Setup.
- One Bar not shown, one with its own Low count; the Settings page names the Bars that differ.
- Everything in my bags with its Bar settings.
- Names of Bars, short and long. Move... lists all Bars, then Reagents.
- Conditions and Rename keep what was typed; Auto-buy and Want on Shopping still buy.
- Entering combat with a menu open or while dragging; the smallest and a large window.

## Brought together with master (SnackBar 0.4.3), 2027-01-01

- Conditions uses the Core's shared editor: new rows Talents and Mounted; a misclick on Ignore keeps the values.
- The oil with the fewest charges goes first; for Twins it goes by the one the click uses.
- To check in game: the Conditions page (Talents, Mounted, Place); a click on a food, an oil with two stacks of different charges; Bars and Setups as before.

## Stutter while resizing, 2027-01-01

Marco: resizing on SnackBar's page makes the whole game stutter, other Modules' pages don't. Cause by reading the code (cost in the client not measured): with each frame of the drag the page read bags and prices and drew its view anew. Now it waits until the mouse rests for 0.15 s or lets go; until then the content keeps its old layout, cut off at the edge.

- To check in game: drag the corner on all four pages, slowly, fast, resting in between, and on the Conditions: no stutter, the content follows on a rest and on letting go, nothing sticks out of the window.

Marco, 11:34 (recording): no stutter with the above, but the content lags behind the edge, other Modules' does not. So the page now follows with each frame, and only what is on screen: widths are set, rows are filled in anew only when another number fits, from what was read once at the start of the drag (`Tab.Follow`, `App.Still`). Everything is laid out once the button is let go. Two costs of a redraw are gone too: the dashes of "+ Add Bar" were all placed anew for each width, also while hidden, and the names of the Bars were fitted anew each time. In the test client a step on Setups makes 107 widget calls in place of 2070.

- To check in game: the same drags; the content keeps up with the edge and nothing jumps when letting go; "+ Add Bar" with fewer than four Bars keeps its dashes.

## Wide windows, 2027-01-01

Marco, 11:37: the boxes of the Bars need not stretch much beyond their 12 icons; with enough room the Conditions could show there instead, "not sure if that is better". Built to try: the boxes keep the width of the smallest page, and from a page of 1322 units (the whole window about 1500) the Conditions stand beside them, without the button "Conditions". The Default Setup has none, so its right side stays empty. "Zones..." opens over the Bars then.

- To check in game: widen and narrow the window past that width, also on the Conditions; edit Conditions beside the Bars, with a Place; switch Setups, Default too; a drag or the picker of the + near the Conditions.

## Left for the merge

Version, CHANGELOG.md and News.lua.

## Up to 24 Snacks on each Bar, a menu on right-click, 2027-01-01

- Marco, 14:13: no limit of 24 per Setup with several Bars. Now up to 24 on each Bar (two lines of 12), 96 in a Setup; the counter is gone. A full Bar has no + square; adding, moving onto it or removing a Bar whose Snacks fit nowhere else says so. The icons on the page get smaller until all Bars fit into the smallest window.
- An older build keeps only the first 24 Snacks of a Setup: put its settings back with it.
- Marco, 14:14: a right-click opens a menu in place of the red X, as in the other Modules: Details, Move to another Bar, to the top or bottom, Copy to, Forget, Remove (at once; Undo brings it back). A Reagent's has Numbers on Shopping and Remove.
- To see in game: more than 24 Snacks on two Bars, a full Bar refusing one, each entry of both menus, a menu left open into a fight, a click on a Snack of the second Bar.

## Everything in my bags, 2027-01-01 14:17

- Marco: the settings of its Bar show on the page, below or beside the items, not behind a button; the Reagents were lost at the bottom of the page.
- The Reagents follow right below the items. The settings stand beside them from a page of 1246 units on, below the Reagents in a narrower one. When the kinds need more lines than fit there, those with few icons stand two to a line; beyond that the items scroll and the settings stay in view.
- To see in game: both window widths, each page of the settings, many items in the smallest window.
- Seen by Marco, 14:32: looks good, but it should behave like the rest of the page.

## Everything in my bags like the other Setups, 2027-01-01 14:32

- The items stand in the box of a Bar, 12 to a line, in the order of their kinds (a thin line where the next kind starts, its name in the tooltip). No + and no dragging, as the bags fill it. Smaller icons until all fit, then it scrolls.
- A click hides an item or a Reagent, another shows it again. Hidden ones stay in place, grey with a cross. A Reagent hidden here stays in the Setups. In a Setup a click on a Reagent still opens Shopping.
- A right-click opens the menu: Hide or Show, and Copy to a Setup (items) or Numbers on Shopping (Reagents).
- The settings stay on the page; the small button of each row says whose show.
- To see in game: hide and show an item and a Reagent, also in a fight (the Bar changes after it), both menus, both small buttons, the page with many items.

## Copy a single Bar to another Setup, 2027-01-01 14:43

- Marco: copy a single Bar to another Setup. A right-click on a Bar's name or the empty part of its row opens a menu: Rename, Settings, Copy Bar to, Remove.
- The copy takes the Snacks, the name and the Bar's own settings. It fills the first Bar there without Snacks (and stays at that Bar's place), else it is a new Bar at the place of the original, moved just far enough not to cover another Bar of that Setup. With four Bars that have Snacks the menu asks which one to replace.
- A Snack is in a Setup once: those the other Setup has on another Bar stay there, and the chat says how many.
- Undo takes the copy back on both pages. What was added to the other Setup since stays.
- The Reagents row has the same (Copy Reagents to): which ones show, and their look; their place stays.
- To see in game: a copy into a Setup with room, its place on screen once that Setup shows, one in place of a Bar, Undo on both pages, the Reagents.

## Cooldown numbers stay when the game's option goes off, 2027-01-01 14:46

- Marco (check snack-rune): with the numbers switched off in the settings they stayed on the SnackBar. SnackBar took it that the client follows its option Show Numbers for Cooldowns on every Cooldown frame. It does not: Blizzard's own buttons and other addons (EllesmereUI, LibActionButton) read the option and set each frame. SnackBar does that now, five times a second.
- A rune put the healthstone on cooldown, not the healing potion: that is how Forever shares them (spell category 1153 against 4, wow-data), so SnackBar showed it right.
- To see in game: the option off and on while a potion and a rune run; no reload.

## Scrolls under an elixir of their stat, 2027-01-01 14:48

- Marco (check snack-scroll): with Elixir of Greater Intellect on, the game refused Scroll of Intellect IV ("a more powerful spell is active"). SnackBar compared the Intellect, Spirit and Stamina scrolls with class Buffs only. Now every scroll counts with its amount, as the Strength and Agility III and IV ones did. Only the Intellect pair is seen in game.

## Which Twin a click eats first, 2027-01-01 14:50

- Marco (check twins-eat): with 12 Prehistoric Pulled Raptor and 20 Bat Hachee a click ate the hachee. That was the rule as built: the food on the Bar was saved for last, however few of it there were.
- Now the smallest stack goes first, be it the food on the Bar or a Twin; of two alike the food on the Bar. Asked Marco whether it should be this, the cheaper one, or the old rule.
- To see in game: with both in the bags the icon and the tooltip show the smaller stack, and a click eats it.

- Marco 14:52 chose the smallest stack first; seen in game 15:10 (twins-eat).

## Want of a row with Twins jumps back, 2027-01-01 15:14

- Marco: on Shopping with All Setups, Want can't be emptied or set to 0 when different foods stand behind the row. Cause: the row shows the highest Want of the Twins on the Setups, but the number typed went to the first of them only. A lower number jumped back too.
- Now it goes to each of them (in the Setup picked, or in all). The tooltip with the number of each Setup knows the Twins too.
- To see in game: such a row emptied, set to 0 and to a lower number, under All Setups and for one Setup.
