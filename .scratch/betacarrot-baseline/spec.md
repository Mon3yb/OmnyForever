# BetaCarrot – Baseline

Status: ready-for-agent

## Problem Statement

After Scholomance -> Stratholme the Undead Area trinket stays on outside the Plaguelands: the Remembered Item got lost on the way.

Cause (reproduced against 3.0.1 with the Engine, 2026-12-17): right after a zone change / loading screen the game state is not readable yet. One evaluation sees no map ID (Undead Area not active, so Trinket 2 is a Free Slot) and either
- empty bags: the Remembered Item counts as gone, is forgotten, chat line "... is not in your bags any more", or
- empty slots: `lastEquipped` becomes nil, the Situation's item showing up again counts as "put on by hand", the Remembered Item is forgotten silently.

Besides: the Remembered Items are invisible. The player cannot see what BetaCarrot falls back to.

## Solution (user's decisions, 2026-12-17)

1. **Loading guard.** The adapter marks a snapshot `loading` while the game state is not reliable; the Engine then decides nothing.
2. **Baseline instead of Remembered Items.** Per Equipment Slot a lasting entry: what the player wears when no Situation decides the slot. It is not forgotten when it comes back. It is never forced (no Open World): it only comes back when a slot becomes free again.
3. **Missing item: keep it, mark it.** A Baseline item that is in neither bags nor equipment stays in the Baseline, shown as missing, one chat line; it comes back once it is there again.
4. **Read-only view.** A sub-tab "Baseline" in the BetaCarrot tab, one card per Equipment Slot. Changing the Baseline only by wearing something else in a Free Slot.

## Rules (implementer's defaults, from the grilling)

Baseline entry per slot: `itemID`, `false` (empty: nothing comes back, the Situation's item stays) or `nil` (unknown).

The Baseline **learns** from:
- a Free Slot without an entry: what is worn there (first evaluation after login / loading too);
- a change by hand in a Free Slot: the new item (taking an item off by hand: empty); moving an item to the partner slot updates both;
- a Blizzard Equipment Set: every slot it put an item into (as 3.0.1, decided slots too);
- BetaCarrot about to change a slot that has no entry: what was there (today's remembering).

It does **not** change by: a Situation's swap, a Hand Override, the Baseline item coming back, the item missing, Paused, `/carrot reset`.

**Coming back**: when a slot is free and does not hold its Baseline item, the item comes back (out of combat; in combat as a Pending Swap; partner and two-handed rules as today). Only on the change decided -> free and while the item has not arrived yet, never against a change by hand (that updates the Baseline instead).

**Loading** (`snapshot.loading`): between `PLAYER_LEAVING_WORLD` and `PLAYER_ENTERING_WORLD` plus a settle time (~2 s), while the backpack reports 0 slots, or outside an instance with no map ID. The Engine handles it like a running Blizzard Equipment Set: no comparing, no learning, no forgetting, `lastEquipped` untouched, no actions; a re-evaluation follows.

**Card states** in the sub-tab: worn now / comes back when <Situation> ends / missing (not in bags) / empty / unknown.

Settings version 6: `remembered` becomes `baseline` (entries kept). GLOSSARY: Remembered Item becomes **Baseline** (drop "Baseline" from _Avoid_). `/carrot debug` lists the Baseline. TOC 3.1.0.

## Tickets

- `issues/01-loading-guard.md`
- `issues/02-baseline-engine.md` (blocked by 01)
- `issues/03-baseline-subtab.md` (blocked by 02)
