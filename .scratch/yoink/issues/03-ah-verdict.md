# 03 – AH price and Verdict chip

Status: ready-for-agent
Blocked by: 02

Spec: `.scratch/yoink/spec.md` (AH price, Verdict).

## What

- InstaYoink Auctionator adapter (after DustBuster's / GoldDigger's); Toast shows `AH` price × count, `–` without Auctionator or price.
- DustBuster: public `OmnyForever_DustBuster.VerdictFor(link, count)` returning AH / vendor / DE (or nil), own version bump, test, CHANGELOG.
- Toast Verdict chip `▲AH` / `VND` / `DE`, only when DustBuster is loaded; tab switches for prices (Vendor / AH / both) and the chip.
- InstaYoink version 0.3.0, CHANGELOG.

## Done when

- Tests first (tdd) for the adapter seam and `VerdictFor`; `test.ps1` green; code review; commit; installed. No release (only on the user's explicit go after the in-game test).
- Parent chat notified via `t3_thread_send`.
