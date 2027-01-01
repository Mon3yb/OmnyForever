# 02 – Feed (Toasts, vendor price, money, Merge)

Status: ready-for-human (in-game test)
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

## Comments

- 2026-12-17 (agent): built on `claude/instayoink`, InstaYoink 0.2.0. Pure core test-first: `Core/Feed.lua` (Toasts newest on top, max 6, 6 s + 0.5 s fade, hover holds, Merge with flash, money Merge, BoP hints, a price filled in later, minimum quality, quality from the link colour), `Core/Format.lua` (money, `V` price of the stack, `–` for none), Feed settings in `Core/Settings.lua`; chat parsing `Core/ClientText.lua` / `LootText.lua` / `MoneyText.lua` copied from GoldDigger with its specs (71 tests). Smoke test: chat messages in -> Toasts, Merge, money and share, other players' and pushed items ignored, hover tooltip, price filled in on GET_ITEM_INFO_RECEIVED, minimum quality, money off, Feed off, BoP hint lifecycle (taken via LOOT_SLOT_CLEARED, two BoPs, LOOT_CLOSED, lost LOOT_CLOSED), Unlock/drag/Reset, `/yoink test`, the tab's switches and buttons, no item/tooltip API and no GlobalStrings. `test.ps1` green. Not installed (`install.ps1` not run on purpose), no release.
- Own decisions: a Merge keeps the Toast where it is in the stack (no reshuffle); past 6 the Toast closest to its end goes, a BoP hint only when there is nothing else; hovering a fading Toast brings it back to full strength; a hint fades out in 0.5 s (no hard cut) when taken or on LOOT_CLOSED, also when the same item shows up as own loot in chat, and all hints end when a new loot window opens (in case LOOT_CLOSED was lost); a BoP hint shows whatever the minimum quality; vendor price 0 shows `–` like unknown; Unlock is not saved (locked after a reload), the position is; `/yoink test` and the Test button show samples whatever the Feed settings say, their hint goes by itself after 10 s; Feed errors never touch the loot window (own guard, said once in chat, `/yoink debug`); the name keeps room on the right for the Verdict chip and `Format.Prices` is where slice 3 adds `AH`; default place BOTTOMRIGHT -24, 96.
- In-game checks: does CHAT_MSG_LOOT carry every Yoinked item (also roll wins) and nothing of other players? Is the default place above the bags right, and does the stack stay clear of open bags? Do the en dash `–` and the coin colours render in the Toast font? Does the name stay on one line (SetWordWrap) and fit with long names? Is GET_ITEM_INFO_RECEIVED enough to fill in the `–` prices? Does the hint go when the BoP is taken (LOOT_SLOT_CLEARED on Forever)? Does hovering a Toast show the tooltip and keep it without blocking clicks in the world? Drag with Unlock and Reset position.

2026-12-31, Marco ticked the check on the in-game list as working (InstaYoink 0.9.0 installed): at Scale 160% and 380 px in a corner the Feed stays on screen, long names stay on one line, prices and the Verdict field do not overlap; Grow Down and the price line off were tried. The other in-game checks above stay open.
