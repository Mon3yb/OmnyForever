# LootWatch – the group's loot rules, and a warning when they change

Status: ready-for-human (fork only; built 2026-12-17, untested in game)

Terms: LootWatch GLOSSARY (Loot Rules, Join Popup, Change Popup, Alarm, Popup) and the Omny Forever GLOSSARY (Module, Core, Hub, Module Tab, Minimap Button).

## Problem Statement

In a pickup group the leader can switch the loot to Master Looter or Need Before Greed at any time, and the game only says so in one chat line that is easy to miss. I want to see the rules when I join and be warned loudly when they change.

## Origin

Mon3yb's stand-alone AddOn LootWatch 0.1.1 (repo Mon3yb/LootRuleWatch). This Module keeps all of its features and its settings; it lives in the fork only, until Omny is asked whether he wants it upstream.

## User Stories

1. As a player, I want a Popup with the group's Loot Rules when I join a group (also when I log in or reload while in one), and the same in chat.
2. As a player, I want a red Popup with the raid warning sound when the Loot Rules change, listing only what changed as "old -> new".
3. As a player, I want a change back to Group Loot shown without the sound, since that is the harmless default.
4. As a player, I want the master looter named with master loot, also when only the looter changes.
5. As a player, I want to drag the Popup and have its place kept; `/lw reset` puts it back.
6. As a player, I want to switch LootWatch off and on (`/lw toggle`, the switch in the tab).
7. As a player, I want previews of both Popups (`/lw test`, `/lw testwarn`, the tab's buttons).
8. As a player, I want `/lw status` to print the rules and `/lw debug` to show what the client gives.
9. As a player, I want the Loot Rules in the Minimap Button tooltip and in the tab.
10. As a player, I want to choose what shows (Join Popup, sound, chat lines) and, per kind of change (each loot method, a new master looter, the threshold rising or falling), whether it comes with the Alarm, as a quiet Popup or not at all (0.2.3).
11. As a player who used the stand-alone LootWatch, I want my settings kept and no double Popups while both are installed.

## Implementation Decisions

- Read: `C_PartyInfo.GetLootMethod()` (Forever 1.60.1 has it; returns `Enum.LootMethod`, the master looter's party and raid index), else the old global `GetLootMethod()`; `GetLootThreshold()`. Method keys are the enum's names lowered. A secret method, index or name counts as not read (no Popup, no error).
- Events: `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `GROUP_ROSTER_UPDATE`, `PARTY_LOOT_METHOD_CHANGED`, `GROUP_JOINED`, `GROUP_LEFT`, each registered only when `C_EventUtils.IsEventValid` knows it (all are in Forever's Events.lua, branch `forever` of Ketho/BlizzardInterfaceResources). Events within 0.3 s are one check.
- A master looter not known yet: read again once a second, at most 5 times, then "?" (the stand-alone waited forever).
- `LootWatchDB` (per account) keeps the stand-alone's name and fields. Its own SavedVariables file is `OmnyForever_LootWatch.lua`; the stand-alone's `LootWatch.lua` is read only while that AddOn is enabled too, so the settings come over if both are enabled for one login (then the Module stays quiet), else the defaults apply (off, top of the screen; off by default since 0.2.3, a saved on or off is kept).
- Settings (0.2.3): `joinPopup`, `sound`, `chat` (booleans, default on) and `react` (`method[key]`, `looter`, `thresholdUp`, `thresholdDown`, each "alarm", "popup" or "off"). `Settings.Open` fills only missing or broken fields, so a saved value survives updates. `Rules.Reaction(old, new, react)` takes the loudest of the parts that changed; an unknown method key counts as "alarm", an unknown threshold as rising.
- The Popup in the Core's flat dark Style: accent border for the Join Popup, red with a dark red fill for the Alarm. No chat hooks.
- `/lw` alone opens the tab (the stand-alone printed the help; unknown commands still do).

## Testing

`luajit tests/run.lua` (Rules, Watch, Settings) and `luajit tests/smoke.lua` (a group evening against a stubbed client, secret values, a missing event, every command, the tab, the tooltip, the stand-alone loaded too).

## Out of Scope

Anything upstream: Omny is asked first.
