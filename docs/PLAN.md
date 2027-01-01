# Omny Forever – Plan

One slice per chat (see [SPEC.md](SPEC.md)). Each slice: read GLOSSARY-MAP/GLOSSARY/SPEC/PLAN first, Core logic test-first (`/mattpocock-skills:tdd`), finish with `/mattpocock-skills:code-review`, commit, verify in game, update this file.

## Slice 1 – Move in, nothing visible changes ✅ (2026-12-05, verified in game)
- Done: repo with BetaCarrot/UwUnravelator history (`git subtree`); Core `OmnyForever` (`Core.lua`: global table + `Printer`; `UI/Style.lua`: `Style`/`NewStyle`, winter base); Modules use the Core's Style and Printer (chat prefixes byte-identical); root `install.ps1` and `test.ps1` (both find the AddOns as folders holding `<folder>.toc`), `tests/tocs.lua` checks the TOCs against the spec.
- Deliberate visible change: the winter base (bluish dark, snow-white text) also tints BetaCarrot's empty slot squares and the Pending Swap notice background; accents, prefixes and the notice's orange border are unchanged.
- Old repos `../BetaCarrot`, `../UwUnravelator` are frozen.

## Slice 2 – Hub, Minimap Button, Overview ✅ (2026-12-05, verified in game after Fix 2)
- Done: `OmnyForever.RegisterModule` / `Modules()` (tab builder and tooltip section optional; both Modules register key, name and accent, no Tab yet); Hub `/omny` (opens on the Overview; 600×404, snowman + "Omny Forever" in ice blue, tab row, position in `OmnyForeverDB.hub`, Escape closes) with `OpenHub(key)` / `ToggleHub()`; Overview (`Logic/Status.lua`, pure and test-first: Loaded / Disabled / Unavailable with "missing: X" / "unticked: X" / "cannot load: X (reason)" / client reason, each as it is since the last reload); Omny Minimap Button (snowman, click toggles the Hub on the last tab, drag, angle in `OmnyForeverDB.minimap`, tooltip with per-Module sections); `/omny debug`; new `Style.Check` (flat tick box).
- UwUnravelator's TOC now loads `UI\Style.lua` before `Main.lua` (Main registers with the Style's accent).
- In-game check 1 (2026-12-05): Hub, Minimap Button and `/omny debug` fine (all in `C_AddOns`, order (name, character) detected, Group readable, both Modules enable state 2). Bug: a click on a tick did nothing visible. On Forever `GetAddOnEnableState` shows no change before the reload (not even after unticking in Blizzard's AddOn list), and `DisableAddOn(name, character)` + reload left BetaCarrot loaded (per-character state does not stick).
- Fix (user decisions Q25, Q26): like EllesmereUI, a click on a tick opens a confirm popup ("Disable BetaCarrot and reload?" – "Disable & Reload" / "Cancel", or "Enable … and reload?" – "Enable & Reload"); on confirm `DisableAddOn(name)` / `EnableAddOn(name)` without a character (= all characters), `SaveAddOns()`, reload at once. "Reload needed", the "Reload UI" button and its hint are gone; the Overview shows each Module as it is since the last reload. GLOSSARY, SPEC and ADR 0001 (note) updated.
- Fix 2 (in-game check 2, 2026-12-05): "Disable & Reload" raised ADDON_ACTION_BLOCKED for `C_UI.Reload()`. Now `ReloadUI()` is asked for first in the click, then the switch and `SaveAddOns()` (as EllesmereUI's `RequestReload`).
- Open: ~~BetaCarrot's own minimap button and window stay until Slice 3~~ (gone in Slice 3). The Overview has no scrolling (room for five Modules).
- In-game check 2: in the Overview click BetaCarrot's tick → popup "Disable BetaCarrot and reload?"; Cancel → tick back on, nothing happens; again → "Disable & Reload" → after the reload BetaCarrot is Disabled (tick off), its minimap button is gone and the AddOn list shows it unticked (also on another character); click its tick → "Enable & Reload" → Loaded again. Auctionator unticked in the AddOn list + reload → UwUnravelator "Unavailable – unticked: Auctionator". Hub position and button angle survive `/reload`.
- Done when: switching a Module in the Overview (confirm, reload) has the same effect as unticking or ticking it in the AddOn list for all characters and reloading.

## Slice 3 – BetaCarrot moves into the Hub ✅ (2026-12-05, verified in game)
- Done: BetaCarrot's settings window is its **Module Tab** (`UI/Tab.lua`, registered as `tab`; layout A kept: Situation sidebar with active dots and counts, two slot columns, item picker, footer with the active Situations and the Plaguelands switch). No own frame, title, close button or Escape entry any more; the Hub stays 600×404 (the tab's page is 598×333 = the old window's body plus its footer). The picker hides when the tab or the Hub hides; the tab refreshes on show.
- BetaCarrot's own minimap button (`UI/Minimap.lua`) is gone; its status lines are its section in the Omny Minimap Button tooltip (`tooltip` → `UI/Tooltip.lua`, lines from the pure, test-first `Core/TooltipSection.lua`: Running / "Paused - nothing is swapped (/carrot on resumes)", Active Situations, resolved Equipment Slots only while running, Pending Swap). The Core writes the heading.
- On/off is now **Paused** (GLOSSARY, SPEC, README): switch "Paused" at the top right of the tab, `/carrot off|on` = pause/resume, at once, no reload. While Paused the tab's footer turns dark red and starts with a red "Paused". Saved as `BetaCarrotDB.paused` (settings version 3; version 2's `enabled = false` is migrated), the Engine snapshot has `paused`. The old `minimap` angle in `BetaCarrotDB` is dropped at load.
- `/carrot` opens the Hub on the BetaCarrot tab (`OmnyForever.OpenHub("BetaCarrot")`); `/carrot on|off|debug` stay. BetaCarrot 1.3.0.
- Tests: pure (Paused in the Engine, the migration, the tooltip lines) and BetaCarrot's smoke test now loads the Core too and drives the tab (open via `/carrot`, picker, tab switch), the tooltip section and Paused (switch, `/carrot on|off`, swap at once on resume).
- Open: ~~the Hub's page size is a constant in BetaCarrot's tab (`PAGE_W = 598`); if the Hub is resized, the tab has to follow. The item picker of the right slot column still reaches past the Hub's right edge (as it did past the old window).~~ (resolved 2026-12-06 by the 840×560 Hub: the tab reads `OmnyForever.PAGE_W`; the picker of the right column now ends inside the Hub.) The smoke stubs know no parent visibility (closing the Hub → picker hides is only checked for a tab switch).
- In-game check (needs a **client restart**: TOC changed, files added/removed): after `install.ps1`, start the client and log in. (1) Only the snowman button at the minimap, no carrot button. (2) Hover it: section "BetaCarrot" (orange) with "Running", "Active Situations: …", the resolved slots. (3) `/carrot` opens the Hub on the BetaCarrot tab; sidebar, slots, picker (click a slot, pick an item, right-click → Unchanged) and the Plaguelands switch work as before; the layout is not cramped. (4) Click "Paused": chat "BetaCarrot: Paused - …", the footer turns dark red with "Paused"; mount → no Carrot; tooltip says Paused without slots. (5) Click "Paused" again (or `/carrot on`) while mounted → Carrot goes on at once. (6) `/carrot off`, `/reload` → still Paused (saved); `/carrot on`. (7) Open the picker, press Escape → Hub and picker close; reopen via the snowman → BetaCarrot tab again, no stray picker. (8) `/omny` → Overview; switching tabs back and forth keeps the BetaCarrot tab's state. (9) `/carrot debug` prints "debug - running"/"Paused".

## Slice 4 – UwUnravelator Module Tab ✅ (2026-12-05, verified in game)
- Done: UwUnravelator registers its **Module Tab** (`UI/Tab.lua`, `tab = ns.Tab.Build`; pink accent, BetaCarrot's flat look and page size 598×333). Left column: what it does (Recipes from AtlasLoot, prices from Auctionator) and where: Item Tooltip (Summary, Shift = Breakdown), Breakdown Panel (next to the auction house, Search all reagents, Craft toggle), `/uwu`, `/uwu <itemlink>`, `/uwu debug`. Right: "Craft Choices" with count, one row per Craft Choice (icon, name in quality colour, sorted by name; uncached names show as `item:<id>`, are requested, one more render a second later) and a "Remove" button (= buy it again). Empty state explains the Craft toggle. 7 rows; the mouse wheel scrolls, "1-7 of 12 - scroll for more" at the bottom.
- The list model is pure and test-first: `Core/CraftChoices.lua` (`List(craft, info)` → sorted entries + whether a name is missing).
- `App.SetCraftChoice` now re-renders whichever of Breakdown Panel (`Panel.Refresh`) and Module Tab (`Tab.Refresh`) is shown: a Remove shows in an open panel at once, a Craft toggle in the open tab at once. `App.CraftChoices()` reads the saved choices. Tooltip, panel and `/uwu` behave as before.
- No section in the Minimap Button tooltip (decided: nothing worth a glance; the Overview already shows missing requirements). UwUnravelator 0.2.0.
- Tests: `tests/craft_choices_spec.lua` (empty, sorted with quality, uncached last by itemID); the smoke test now opens the Hub on the tab (info texts, list, Craft toggle ↔ list, uncached name → loaded / never loads, sort, Remove → DB + open panel, empty state, scrolling and its limits). Its widget stub now registers named frames (`OmnyForeverHub`).
- Open: ~~the page size is a constant in both Module Tabs (`PAGE_W/PAGE_H`); the left column's text is estimated to end ~30 px above the page bottom (a larger UI font could clip it);~~ (resolved 2026-12-06: both read `OmnyForever.PAGE_W/PAGE_H`; the page is 489 high now, 12 rows); still open: the row's item tooltip uses `SetHyperlink` as the panel does.
- In-game check (needs a **client restart**: TOC changed, two files added): after `install.ps1`, start the client and log in. (1) `/omny` → tabs "Overview", "BetaCarrot", "UwUnravelator" (pink underline). (2) UwUnravelator tab: left column readable, nothing clipped at the bottom; right "Craft Choices" lists your saved choices (e.g. Thorium Bar) with icon and quality colour, or the empty text. (3) Hover a row → item tooltip; hover "Remove" → "Buy it again instead of crafting". (4) At the auction house select a Crafted Item with an Intermediate (e.g. Imperial Plate Bracers), open `/omny` next to it: click "Craft" in the panel → the row appears in the tab at once; "Remove" in the tab → the panel's toggle goes dark and the price switches to buying at once. (5) After `/reload` the list is unchanged (saved per account). (6) With more than 7 choices: mouse wheel scrolls, the hint shows "x-y of n". (7) Item Tooltip (Shift), panel buttons and `/uwu`, `/uwu <itemlink>`, `/uwu debug` work as before. (8) Minimap Button tooltip shows only BetaCarrot's section.

## Hub 840×560 ✅ built 2026-12-06 (BetaCarrot Conditions ticket 02, not yet verified in game)
- The Hub grows to 840×560; the Core publishes the page size (`OmnyForever.PAGE_W/PAGE_H` = 838×489) and `OmnyForever.PageArea(page, w, h)`; a saved Hub position is clamped on screen (`Logic/Position.lua`, test-first). BetaCarrot and UwUnravelator stretch over the page; NeedyGreedy, LootBoss and Arcade keep their 598×333 layout, centred. Core 0.3.0. Ticket: [.scratch/betacarrot-conditions/issues/02-hub-size.md](../.scratch/betacarrot-conditions/issues/02-hub-size.md).
- ✅ built 2026-12-06 (ticket 08, not yet verified in game): LootBoss (0.2.4), NeedyGreedy (0.1.2) and Arcade (0.1.2) fill the page too (more rows, columns spread, LootBoss's "scroll for more" below its list); `OmnyForever.PageArea` is unused now (kept). The Hub's background is opaque (Core 0.3.1). Ticket: [.scratch/betacarrot-conditions/issues/08-fill-page-other-modules.md](../.scratch/betacarrot-conditions/issues/08-fill-page-other-modules.md).

# NeedyGreedy (grilled 2026-12-05)

New Module `OmnyForever_NeedyGreedy`. From here on specs and tickets live in the local tracker (`docs/agents/issue-tracker.md`): spec [.scratch/needygreedy/spec.md](../.scratch/needygreedy/spec.md), tickets in [.scratch/needygreedy/issues/](../.scratch/needygreedy/issues/) (01 Module and Drop reading → 02 Board and 03 History → 04 Module Tab). Module details: [NeedyGreedy SPEC](../OmnyForever_NeedyGreedy/docs/SPEC.md), terms: [GLOSSARY](../OmnyForever_NeedyGreedy/GLOSSARY.md).

# Arcade (grilled 2026-12-06)

New Module `OmnyForever_Arcade`. Spec: [Arcade SPEC](../OmnyForever_Arcade/docs/SPEC.md), terms: [GLOSSARY](../OmnyForever_Arcade/GLOSSARY.md). The user chose to have all stages built in one go and to test in game only at the end (no slice per chat this time).

## Stages 1–5 – built 2026-12-06 (tests green, not yet verified in game)

- Rules + Bot + balance check (`Core/Rules.lua`, `Core/Bot.lua`), protocol and Session with commit-reveal, timer, Surrender, call-off, rematch (`Core/Protocol.lua`, `Core/Hash.lua`, `Core/Session.lua`), Practice on a local line (`Core/Practice.lua`), Stats and lobby (`Core/Stats.lua`, `Core/Lobby.lua`), AddOn messages (`Adapter/Comm.lua`), Duel window, popup, Module Tab (`UI/`), `/oa`.
- Tests: `tests/run.lua` (Rules, Bot balance, Protocol, two Sessions on a fake line, Practice, Stats, Lobby), `tests/smoke.lua` (Practice through the window, a whole Duel against a second client over fake whispers, popup, decline, Do not disturb, lobby, ping, debug, logout).

## Stage 6 – verify in game (open)

1. `/reload` is not enough for a new AddOn folder: restart the client, tick "Omny Forever [Arcade]".
2. `/oa` opens the tab; `/oa practice` plays a whole Duel (icons, texts fit, sounds, log, Surrender, Play again).
3. `/oa ping` (yourself) → "Pong from <you>"; `/oa debug` (prefix registered, missing sounds).
4. With a friend (same Omny Forever version, folders zipped by hand): `/oa ping <friend>`, the lobby in a party, a Challenge both ways, a whole Duel, Rematch, Decline, Do not disturb; across factions if possible.

# LootBoss (started 2026-12-06)

New Module `OmnyForever_LootBoss`: a reminder to loot killed bosses, above all for the daily Tarnished Undermine Real (dungeon bosses first, raid bosses later). Spec: [LootBoss SPEC](../OmnyForever_LootBoss/docs/SPEC.md), terms: [GLOSSARY](../OmnyForever_LootBoss/GLOSSARY.md).

1. **v0.1 collecting (done 2026-12-06)**: the Log and its Export in the Module Tab. The user runs dungeons and pastes the Export.
2. **First Export read (2026-12-06)**: findings in the Module SPEC.
3. **Real Reminder grilled (2026-12-06)**: spec [.scratch/lootboss/spec.md](../.scratch/lootboss/spec.md), tickets in [.scratch/lootboss/issues/](../.scratch/lootboss/issues/): 01 Boss Book and the boss list, then 02 "Collect data" switch and 03 the Reminder (both after 01). Design page: `D:\T3Code\WoWForever\lootboss-design.html`.
4. **v0.2.0 built (2026-12-06)**: tickets 01-03 done (d6bb879, 58119f2, 19ff09d), installed; waits for the user's in-game test.
5. **v0.3.0 built (2026-12-16, tests green, not yet verified in game)**: ticket [06](../.scratch/lootboss/issues/06-low-dungeons-and-no-real.md): no Reminder where a Boss cannot pay a Real (May Pay), ✗ final, the seed from the Boss Book (113 Bosses, 13 dungeons). In-game check (after `install.ps1` and `/reload`):
   1. **Low dungeon, low character** (works, 2026-12-31; which of the three reasons it named was not noted) (the level 30 mage, e.g. Scarlet Monastery or The Deadmines): a boss kill gives no chat line "not looted yet", no banner, no Alert; the boss appears as ? in the tab. `/lootboss debug` right after: line 1 shows "level 30 in <dungeon> (party), dungeon level <N-M or ?>"; the kill's line says "no Reminder - boss level <N> < 52" (or "dungeon level …" / "player level 30 < 52"). Please note which of the three it names and whether the boss level matches the boss (that tells whether Forever gives the target's level and an LFG dungeon ID).
   2. **Real dungeon** (the level 60 paladin, e.g. Stratholme or Blackrock Depths): a ✓ boss not yet looted today still reminds as before (Hint, then Alert 30 s later); `/lootboss debug` says "Reminder - Real Status yes".
   3. **✗ stays ✗**: in Stratholme, click Hearthsinger Forresten ✗ in the tab (your book still has it ✓ from Postmaster Malown's corpse). Kill it and the Postmaster on the next run: no Reminder for Hearthsinger, and it stays ✗ after Malown's Real (`/lootboss debug`: "no Reminder - marked No Real"). Same for any boss you mark "No Real" in the banner or the Alert.
   4. **Seed**: on another account or a fresh `LootBossDB` the tab lists 13 dungeons, all collapsed; Stratholme starts with Ezra Grimm, Hearthsinger Forresten ✗, Timmy the Cruel. Your own book is unchanged (the seed never overwrites).
   5. **A new ? boss in a Real dungeon** (one not in the seed, at level 60): it reminds (`/lootboss debug`: "<dungeon> has a Real boss" or "boss level 60").

# BetaCarrot: Battleground and Situations from Conditions (grilled 2026-12-06)

A Battleground Situation, a bigger Hub (840×560) for every Module, and Situations built from Conditions with editable Presets and a zone picker. Spec: [.scratch/betacarrot-conditions/spec.md](../.scratch/betacarrot-conditions/spec.md), tickets in [.scratch/betacarrot-conditions/issues/](../.scratch/betacarrot-conditions/issues/): 01 Battleground → 02 Hub 840×560 → 03 HTML prototype (user review) → 04 Condition model, Presets, migration → 05 Zone List → 06 Conditions UI → 07 New/Preset/rename/delete. One chat per ticket, orchestrated from the grilling chat.

## All tickets built ✅ (2026-12-07, tests green, **not yet verified in game**)
- 01 Battleground (BetaCarrot 1.4.0) · 02 Hub 840×560 (Core 0.3.0) · 03 prototype approved (variant C) · 04 Situations from Conditions, Presets, v4 migration (2.0.0) · 05 Zone List (2.1.0) · 06 Gear / Conditions sub-views, Conditions editor, zone picker (2.2.0) · 07 + New, + Preset, Rename, Delete (2.3.0) · 08 the other Modules fill the 840×560 page (Core 0.3.1). Details and per-ticket checks in each ticket's Comments; BetaCarrot's docs: `OmnyForever_BetaCarrot/docs/SPEC.md` (extensions 2026-12-06 / 2026-12-07), `GLOSSARY.md`, `README.md`.
- Open: the in-game check of the whole series (client restart: TOCs and files changed since 1.3.0), collected below. Unverified on Forever: instance type `pvp` in battlegrounds, every Zone List ID (Classic Era numbering assumed) and the UNSURE deDE names (SPEC, "the Zone List").
- In-game check (after `install.ps1` and a client restart; `/carrot` opens the tab):
  1. **Hub**: 840×560, opaque (the world's names do not show through); dragged to a corner or partly off screen, `/reload` → same place, fully on screen. Every tab fills the page, nothing cut off: Overview; UwUnravelator (up to 12 rows, wheel scrolls); LootBoss (20 lines, "scroll for more", Log's note box and Export); NeedyGreedy (History cards, Stats columns, Clear History dims the whole page); Arcade (two halves, Group up to 14 rows, Cancel of a waiting Challenge).
  2. **Migration**: the old Situations, gear and your order are still there; no Plaguelands switch (if it was on, Undead Area has both Plaguelands as Places); if you had moved Mounted above Desert, Battleground stands directly above Mounted.
  3. **Swaps as before**: Carrot when mounting (not on a flight path), Desert Rose next to it when riding in Tanaris, fishing gear with a pole in hand, gathering gloves on an ore vein, Undead Area in Stratholme, Battleground in WSG (Carrot only in a Trinket Slot Battleground leaves Unchanged), Raid / Dungeon; Paused (footer switch, `/carrot off|on`) still swaps nothing / at once.
  4. **`/carrot debug`** in Tanaris, another desert zone, a capital, Stratholme (or another dungeon) and a battleground: note "Place: map ID …, instance ID …" and "Zone List: … matches / by name only / not listed" (type=pvp in the battleground); if you pass them, The Hinterlands, Ragefire Chasm, Scarlet Monastery, Sunken Temple (unsure deDE names).
  5. **List and heading**: 200 px list, scrolls with the wheel; Up / Down / Reset (Reset only when the order differs; own Situations stay on top); generated hint under the heading.
  6. **Conditions editor**: sub-tabs Gear / Conditions with counts (the choice stays); the five rows with Ignore / Is / Is not; Instance Type options in one line; an emptied value block turns red and the hint says never active; PRESET, CHANGED and Reset to Preset; an edit takes effect at once (Mounted → Is not while riding takes the Carrot off).
  7. **Zone picker** (Undead Area → Zones...): search "pest" (deDE names), tick / untick, Add current zone (message line), "Booty Bay" + Enter, "1446" + Add, chip x, Your entries; Esc in the search box closes only the picker, x and another Situation close it; the wheel scrolls it.
  8. **+ New**: "New Situation" on top, Conditions open, the name selected in the box: type a name + Enter; give it a Condition and gear, check it swaps; Up / Down.
  9. **Rename**: click the name or "Rename"; Esc cancels; a taken name (e.g. "mounted"), an empty one and a click elsewhere behave as described (old name kept / saved); the box takes at most 28 characters; a long name does not push Up / Down under Rename / Delete.
  10. **Delete**: the popup over the tab names the gear; Cancel keeps it; Delete removes it from the list, the footer and the tooltip, the next one is selected. Esc with the popup open closes the Hub.
  11. **+ Preset**: after deleting a Preset "+ Preset (1)"; the menu lists it; a click outside closes the menu; choosing it brings it back with its Conditions, empty gear, at its default place, selected; greyed out again with none deleted. (Since 3.0.0 there is no Open World row with FIXED any more.)
  12. **Reload**: `/reload` keeps own Situations (names, Conditions, gear, order), deletions and re-added Presets.

## 3.0.0 – no Open World, Remembered Items ✅ built 2026-12-15 (tests green, **not yet verified in game**)
- Problem (user): while farming gold the second trinket could not be changed; BetaCarrot swapped it back every time. Cause, confirmed with a test against 2.4.0: in a slot Open World decided, a hand change was only kept by Adopting, and Adopting refuses every item another Situation assigns; the Hand Override skipped Open World's slots. Decision (user): Open World goes; BetaCarrot works with what the player wears. Details and every own decision: `OmnyForever_BetaCarrot/docs/SPEC.md` ("Extension 2026-12-15"), GLOSSARY (Free Slot, Remembered Item).
- Settings version 5: `assignments.OpenWorld` and the order's `OpenWorld` are dropped (other Situations, their order and Battleground above Mounted stay); Open World items a Situation had replaced at login become Remembered Items once.
- In-game check (after `install.ps1`; a `/reload` is enough, no files added or removed):
  1. **Migration**: `/carrot` → no Open World row, no FIXED tag; the other Situations, their gear and your order (e.g. Dungeon above Mounted, Battleground above Desert) are unchanged. `/carrot debug` → "Active Situations: none" when nothing is active.
  2. **The trinket case**: on foot outside any instance, put another trinket into Trinket 2 by hand (also one another Situation uses, e.g. the Desert Rose or the Rune of the Dawn): it stays. Same with Trinket 1, a helmet, a weapon.
  3. **Mounting**: mount → Carrot into Trinket 1; `/carrot debug` lists "Remembered: Trinket 1 = <your trinket>"; while riding, change Trinket 2 by hand → it stays; dismount → your Trinket 1 comes back, Trinket 2 keeps the new one.
  4. **Overlap**: ride in Tanaris → Carrot and Desert Rose; dismount → both trinkets from before come back. With Undead Area / Dungeon gear: enter Stratholme mounted, dismount, leave → the trinkets from before Mounted come back.
  5. **Hand Override still works**: in a dungeon swap the Dungeon trinket by hand → kept (chat line, "By hand" in the footer); leave → the trinket from before the dungeon comes back. `/carrot reset` inside → the Dungeon trinket again.
  6. **Reload while mounted**: mount, `/reload`, dismount → your Trinket 1 comes back (Remembered Items are saved).
  7. **Gone item**: mount, put your normal Trinket 1 into the bank or sell it, dismount → chat "… is not in your bags any more - Trinket 1 keeps what it has.", the Carrot stays, no repeat.
  8. **Fishing**: pole into the Main Hand by hand → fishing gear on; drag the pole into the bags → helmet, weapon and shield come back; again, but swap the pole for another weapon by hand → that weapon stays, the rest comes back.
  9. **Combat**: dismount and get into combat → Pending Swap notice; after combat your trinket comes back.
  10. **Paused**: mount, `/carrot off`, change Trinket 1 by hand, dismount, `/carrot on` → the hand trinket stays (a change while Paused counts as by hand).
  11. **Tooltip**: the Omny Minimap Button tooltip says "Active Situations: none" on foot and marks a trinket on its way back with "(back)".

## 3.0.1 – Blizzard Equipment Sets ✅ built 2026-12-16 (pull request #1 by Mon3yb, ported to 3.0.0; tests green, **not yet verified in game on 3.0.x**)
- Problem: sets put on with the Blizzard Equipment Manager were half swapped back. The pull request (2.4.1) was tested in game by its author; its fix is ported to Free Slots and Remembered Items. Details and own decisions: `OmnyForever_BetaCarrot/docs/SPEC.md` ("Fix 2026-12-16"), GLOSSARY (Blizzard Equipment Set).
- In-game check (after `install.ps1`; a `/reload` is enough, no files added or removed). Make two Blizzard sets A and B that differ in Head, Hands and Trinket 1:
  1. **On foot**: swap A → B → A with the Equipment Manager buttons → each set stays whole, no swap back; `/carrot debug` → "Last equipment set: …s ago, noticed by …, ended by EQUIPMENT_SWAP_FINISHED" (if it says "the timeout", Forever does not fire the event: tell us).
  2. **Mount, dismount, then sets**: mount (Carrot comes), dismount (your trinket comes back), then A → B → A → each set stays whole (the old bug).
  3. **Mounted**: mount (Carrot in Trinket 1), put set B on → B's trinket stays (chat "put on by hand" once), Head and Hands stay; dismount → set B stays whole, the trinket from before mounting does **not** come back.
  4. **Dismount and set at once**: dismount and click set A right away → set A stays whole, nothing is swapped afterwards.
  5. **Fishing set** (if you have one with a pole): put it on → fishing gear stays; drag the pole into the bags → your weapon and shield from before come back.
  6. **Manual drags still work**: mounted, put set B on by hand item by item; ride into a dungeon whose gear uses B's helmet; put set A's items back by hand → nothing of A is swapped back.
  7. **Paused**: mount, `/carrot off`, put set B on, `/carrot on`, dismount → set B stays whole.
  8. **Set while mounting**: mount and click a set without a trinket right away → the Carrot still comes; dismount → your trinket from before comes back.

## 3.0.2 – Loading ✅ built 2026-12-17 (tests green, **not yet verified in game**)
- Problem: after Scholomance -> Stratholme the Undead Area trinket stayed on outside. Cause and fix: `OmnyForever_BetaCarrot/docs/SPEC.md` ("Fix 2026-12-17"). Ticket: `.scratch/betacarrot-baseline/issues/01-loading-guard.md`.
- In-game check (after `install.ps1`, `/reload`):
  1. **The bug**: Scholomance, then Stratholme (several loading screens, a hearth in between is fine), then Ironforge → your trinket from before comes back, no "not in your bags any more" line.
  2. **Swap after a loading screen**: mounted with the Carrot, ride through a portal / into a dungeon → the dungeon's trinkets come within about 2 s after the loading screen.
  3. `/carrot debug` right after a loading screen says "Loading = settling", a moment later "Loading = no". If it says "no map" for longer than a few seconds somewhere normal, tell us where (BetaCarrot decides there without the map after 5 s).

## 3.1.0 – Baseline ✅ built 2026-12-17 (tests green, **not yet verified in game**)
- What and why: `OmnyForever_BetaCarrot/docs/SPEC.md` ("Extension 2026-12-17"), GLOSSARY (Baseline). Tickets: `.scratch/betacarrot-baseline/`.
- In-game check (after `install.ps1`, `/reload`; `/carrot debug` lists the Baseline):
  1. **Learned**: after login `/carrot debug` lists a Baseline for every slot with what you wear.
  2. **By hand**: on foot swap Trinket 2 by hand → its Baseline is the new one; mount and dismount → the new one comes back.
  3. **Stays**: mount, dismount (trinket back), mount, dismount again → it comes back every time (3.0.x forgot it once back).
  4. **Taken off**: on foot take Trinket 1 off → Baseline "empty"; mount and dismount → the Carrot stays.
  5. **Missing**: mount, put your Trinket 1 into the bank, dismount → one chat line "(Baseline of Trinket 1) is not in your bags", the Carrot stays; take it out of the bank → it comes back by itself.
  6. **Two-handed**: on foot put a two-handed weapon on by hand, later a one-handed one → your Off Hand comes back.
  7. **Fishing**: pole into the Main Hand → fishing gear; pole into the bags → weapon and shield come back.
  8. **The view**: `/carrot`, click "Baseline" below the list → one card per slot, the count ("5/7") on the row; mount with the tab open → Trinket 1 says "Comes back when Mounted ends"; text fits in the cards (caption, name, state), the list still scrolls; a Situation row brings the Situation back.

# DustBuster (grilled 2026-12-10)

New Module `OmnyForever_DustBuster`: for every green, blue and epic armor and weapon the Verdict Disenchant / Vendor / Auction (priced from Auctionator, minus the 5 % cut) in its tooltip and as a Badge in the bags; the account's Enchanters; every Disenchant logged with its Gain; Own Rates per Bucket. Spec: [.scratch/dustbuster/spec.md](../.scratch/dustbuster/spec.md), tickets in [.scratch/dustbuster/issues/](../.scratch/dustbuster/issues/), terms: [GLOSSARY](../OmnyForever_DustBuster/GLOSSARY.md).

## All tickets built ✅ (2026-12-10, tests green, **not yet verified in game**)
- 01 Verdict in the tooltip (0.1.0, 570e2e2) · 02 Enchanters (0.2.0, bf989f5) · 03 Badge (0.3.0, d77dd29) · 04 Disenchants and Gain (0.4.0, 374279c) · 05 Own Rates (0.5.0) · 06 Bound items always get a Verdict (0.6.0, 2026-12-15, bug fix) · 07 Tooltip with bars, the Deposit in the Verdict (0.8.0, 2026-12-23; its in-game checklist is in the ticket). Details and decisions in each ticket's Comments.
- Default Table: Classic's table by item level, **not** shifted (Wowhead Forever matches it: green 36-65, blue 41-65, epic 56-90 verified; the rest assumed). Required Skill per item level unverified on Forever.
- In-game check (after `install.ps1` and a client restart; `/dust` opens the tab, `/dust debug` prints what the client gives, `/dust <item link>` one item's Verdict):
  1. **Overview / tab**: DustBuster listed (violet), its tab shows the skill line, Gain cards, Enchanters, Own Rates settings.
  2. **Tooltip**: a green armor ilvl 36-50 in the bags: Verdict line, values, "default table, verified", price age; compare once with Auctionator's prices by hand (e.g. Sorcerer Mantle). A ring/cloak counts (armor); grey, white, bags, recipes get nothing.
  3. **Without enchanting** (an alt): a soulbound green shows "DustBuster: Vendor", its vendor price and "bound: only the vendor ..." (Badge "V", 0.6.0); a BoE green its Verdict and "<Enchanter> can disenchant it" (after the Enchanter logged in once) or "no enchanter has skill N yet".
  4. **Badges** (EllesmereUIBags): DE / V / AH / ? bottom right (0.5.1; top right overlapped the item level), item level, count, bind text and protect lock still readable; moving an item moves the Badge; List view; no Badges in the bank; after an AH scan "?" turns into a Verdict.
  5. **Disenchant** a green (auto loot on and off): `/dust debug` shows "last cast on item N, logged, Gain …" and the loot window; the tab lists it with Materials and Gain; the Minimap Button tooltip shows "Today …". A cancelled cast logs nothing. Report the event order if a Disenchant is not logged (the debug line says why).
  6. **Session / day**: `/reload` keeps the Session; a relog starts it at 0, Today stays.
  7. **Own Rates**: Sample Size to 5, disenchant 5 items of one Bucket: the tooltip of the next says "own rates, n=5"; switch off → "default table"; the Own Rates view lists the Bucket; a surprising Material is said in chat.
  8. **`/dust` free**: no other AddOn answers it (checked against the installed AddOns 2026-12-10).
  9. **Unverified facts** to note in the spec: `C_SkillInfo.GetSkillLineInfoByID(333).rank` gives the skill (and whether it is readable at login: `/dust debug` "skill reads"); the Required Skill (a "skill too low" error on an item the tooltip offers); `isLocked` names the disenchanted item; `GetLootSlotInfo`'s third result is the count; where "bound" comes from in a bag tooltip and in an equipped item's tooltip (`/dust debug` "last tooltip = ..., bound = ... (item GUID / bag slot / Soulbound line / bind type)").
  10. **Bound items** (0.6.0, ticket 06): on the Enchanter (skill 63) a soulbound green from ilvl 31 up shows the Disenchant Value, the vendor price and "bound: needs skill 75 (you have 63)"; on the character without enchanting a soulbound green shows "DustBuster: Vendor" with its price and the Badge "V". After each hover `/dust debug` "last tooltip" names the bound source and the Verdict; "item info not loaded" there means the client had not loaded the item yet (hover again).

# GoldDigger (grilled 2026-12-09)

Module `OmnyForever_GoldDigger`: a farming Session's Haul and Rate, and the Ledger of the account's gold. Spec: [.scratch/golddigger/spec.md](../.scratch/golddigger/spec.md), tickets in [.scratch/golddigger/issues/](../.scratch/golddigger/issues/), Module details: [GoldDigger SPEC](../OmnyForever_GoldDigger/docs/SPEC.md), terms: [GLOSSARY](../OmnyForever_GoldDigger/GLOSSARY.md).

## 11 Lone Listings and Reprice – built 2026-12-15 (0.11.0, tests green, **not yet verified in game**)
- Cause of a Scroll of Spirit III worth ~30g: Auctionator's last price was one scroll listed at 39g (days before: 1s 34c, 2s 19c). Such a Lone Listing is no longer taken as the auction price; saved Sessions can be repriced at today's prices (all, or one). Details: [ticket 11](../.scratch/golddigger/issues/11-reprice.md).
- In-game check (after `install.ps1`; `/reload` is enough, no file added):
  1. `/gd debug` after looting an item with a Lone Listing names it in the prices line; `/dump Auctionator.Database:GetPriceHistory("4424")` gives days with `minSeen` and `available` on Forever.
  2. `Reprice all` at the right of the Saved Sessions heading (hidden without saved Sessions), nothing overlapping; it asks first; Cancel changes nothing; Reprice drops the Spirit scroll's Session by about 30g, chat says before -> after, rows / Best / total / order follow.
  3. An opened Session's own `Reprice` (legend line, right) reprices only that one, without asking; the row tooltip ends with `Repriced <date>`; `/reload` keeps the values; `/gd reprice` works too.

# PennyPincher (prototypes 2026-12-27)

Module `OmnyForever_PennyPincher` 0.1.0: the Margin over the vendor in the auction house's Sell tab, and Marks in its price list. Built 2026-12-27, tests green, a single item checked in game 2026-12-31, with and without Buyout Mode; the rest is open. Spec with the in-game checklist: [.scratch/pennypincher/spec.md](../.scratch/pennypincher/spec.md).

# Shared Conditions (2026-12-30)

Core 0.6.0, BetaCarrot 3.2.0, SnackBar 0.4.0: one model, one world, one editor for the Conditions of both, and the new Condition Talents (Primary / Secondary). Built 2026-12-30, tests green. In game 2026-12-30: the first half of check 1 (`/carrot debug`) and a Situation becoming active with the Secondary talents; the other checks are not confirmed one by one. Details: [BetaCarrot SPEC](../OmnyForever_BetaCarrot/docs/SPEC.md), "Extension 2026-12-30".

- In-game check (after `install.ps1` and a client restart, files were added):
  1. `/carrot debug` says "Talents: Primary", after switching in the Talents window "Talents: Secondary"; `/snack debug` the same in its "world:" line.
  2. BetaCarrot: a New Situation with Talents Is Secondary and a trinket: switching the talents puts it on, switching back brings the old one back.
  3. SnackBar: a Setup with Talents Is Secondary goes on the Bar when switching, and off again.
  4. Both editors: your Situations and Setups still have their Conditions; the eight / seven rows fit, nothing overlaps; many places scroll with the wheel and the bar; a name's tooltip.
