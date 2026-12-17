# 01 – Fast Loot (Yoink, Left Behind, tab)

Status: ready-for-human (in-game test)

Spec: `.scratch/yoink/spec.md`

## What

- New AddOn `OmnyForever_InstaYoink` (TOC group, accent `#7C8CFF`, `InstaYoinkDB`, version 0.1.0), registered with the Core, Hub tab.
- Yoink gate (auto-loot CVar XOR modifier), Yoink pass on `LOOT_READY` (debounced, last to first, re-check until `LOOT_CLOSED`).
- Left Behind rules: BoP `off/group/always` (unknown bind type = BoP), quest items always looted, master loot threshold untouched, full bags, leftovers.
- Loot window hidden while Yoinking, shown when anything is Left Behind.
- Tab: Fast Loot switch (with the Shift hint), BoP segment, status (auto-loot setting, Auctionator, DustBuster detected).
- `/yoink`, `/iy`, `/yoink debug`.
- InstaYoink GLOSSARY (Yoink, Left Behind, Feed, Toast, Merge), GLOSSARY-MAP entry, CHANGELOG.

## Done when

- Pure core (gate, slot decision) tested first with `/mattpocock-skills:tdd`; smoke test for the AddOn; `test.ps1` green.
- Code review, commit, installed with `install.ps1`. No release.
- Parent chat notified via `t3_thread_send` (commit, tests, docs, open points).

## Comments

- 2026-12-17 (agent): built on `claude/instayoink`, InstaYoink 0.1.0. Pure core test-first (`Core/Rules.lua` gate + Left Behind + full bags, `Core/Pass.lua` rounds, `Core/Settings.lua`, `Core/Text.lua`: 31 tests), smoke test against a stubbed loot API and LootFrame (solo, Shift, group BoP, quest, uncached bind type, master loot, full bags, lag, leftovers, locked, empty window, lost LOOT_CLOSED, missing or failing APIs); `test.ps1` green. Not installed (`install.ps1` not run on purpose), no release.
- Own decisions: the LootFrame is hidden by moving it under a hidden frame (not when it is already visible: its OnHide would close the loot); re-checks every 0.25 s, 5 reads, with an own OnUpdate timer (no C_Timer); 3 tries per slot, then a leftover; a locked slot (a roll) is neither looted nor shown at once, it shows when the reads end; the window always shows after the last read if still open, and at once on any error; LOOT_OPENED starts a Yoink when LOOT_READY did not; events within 1 s of a window's start are the same window. Full bags = `ERR_INV_FULL`, `ERR_BAG_FULL`, `ERR_ITEM_MAX_COUNT`. No Minimap tooltip section.
- In-game checks: the open questions of the spec, plus: with auto-loot on, does the client loot a BoP item itself (solo with BoP "Always")? Does pressing Escape during a Yoink leave an invisible open loot? Does the LootFrame keep its position/strata after being shown again?
