# 04 – Dropped by in the Item lists

Status: ready-for-human (in-game test)

## What

Asked 2026-12-27: "can we also build in that in the Yoink lists, it shows how dropped that item?" (read as: who dropped it). The user keeps dungeon boss loot on Never Yoink on purpose (the game mails what stays in a boss corpse), so the list should say where each item drops.

- Each row of the List editor names the mob that dropped the item (`Chief Ukorz Sandscalp +2`); the tooltip lists every mob with zone, count and Drop Rate.
- Data: GoldDigger's Sessions, through the new public `OmnyForever_GoldDigger.DroppedBy(itemID)`. InstaYoink keeps no record.

## Decisions

- Ask GoldDigger, do not record in InstaYoink: GoldDigger already reads the loot window's GUIDs, tells mobs from chests and skinning, knows the names the game hides in a dungeon (Name Book) and has the saved history. A second record in InstaYoink would start empty and repeat all of that.
- No `OptionalDeps` entry: read at the time of asking, and GoldDigger is getting InstaYoink as an OptionalDep (Left Behind loot), which would make a cycle.
- An item that is never looted (Never Yoink) has a mob only for a dungeon boss, with GoldDigger's switch "Count loot left in a boss" on (its 0.24.0, alone only).

## Log

- 2026-12-27 (agent): built, InstaYoink 0.8.5 and GoldDigger 0.24.1. Tests: `Drops.By` (drops_spec), the public function (GoldDigger smoke), `Format.DroppedBy` / `DroppedLines`, `Adapter/GoldDigger.lua` (missing, later, odd, erroring, secret, kept 5 s), the rows and tooltip (InstaYoink smoke). Not installed, not tried in game.
