# 02 – Feed (Toasts, vendor price, money, Merge)

Status: ready-for-agent
Blocked by: 01

Spec: `.scratch/yoink/spec.md` (Toast, Merge, Feed defaults, Feed source). Visual reference: `.scratch/yoink/entscheidungen.html`, variant A.

## What

- Chat parsing of self loot and money (GlobalStrings patterns after GoldDigger, copied).
- Feed model: Toasts newest on top, max 6, 6 s + 0.5 s fade, hover pauses + item tooltip, Merge of items and money with flash.
- Toast: quality edge, icon, name, count, `V` vendor price × count (missing `–`, filled in on `GET_ITEM_INFO_RECEIVED`).
- BoP hint Toast while a Left Behind BoP item is in the loot window (no fade, gone on take / `LOOT_CLOSED`).
- Tab: Feed switch, minimum quality, show money, Unlock / Reset position, Test button; `/yoink test`.
- Version 0.2.0, CHANGELOG.

## Done when

- Pure Feed model and parsing tested first (tdd); smoke test; `test.ps1` green; code review; commit; installed. No release.
- Parent chat notified via `t3_thread_send`.
