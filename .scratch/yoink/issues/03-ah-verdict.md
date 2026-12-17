# 03 – AH price and Verdict chip

Status: ready-for-human (in-game test)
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

## Comments

- 2026-12-17 (agent): built on `claude/instayoink`, InstaYoink 0.3.0 and DustBuster 0.7.0. Test-first: DustBuster `Verdict.Public` (verdict_spec) and `OmnyForever_DustBuster.VerdictFor` in its smoke (DE / AH / vendor for a bound BoP without enchanting, nil for Linen Cloth, an item not loaded, no link, secret values, without Auctionator); InstaYoink `Format.AH` / `Format.Prices(toast, mode)` / `Format.Chip`, `Rules.CanSell`, the price and chip settings, `Feed:Appraised`, and the adapter seam (`tests/adapter_spec.lua`: Auctionator missing / erroring / secret / registering for scans, DustBuster missing / later / erroring / odd values). Smoke: without Auctionator and DustBuster (dashes, no chip), Auctionator after login (prices, BoP item a dash, an unpriced item filled in by a scan), DustBuster loaded after the Toasts (chip on the next item info or scan), a Merge asks for the whole stack, a Verdict that goes, an erroring DustBuster, the price setting and the chip off, the tab's Prices buttons and Verdict chip switch, `/yoink debug` with and without both APIs. `test.ps1` green. Not installed (`install.ps1` not run on purpose), no release.
- Own decisions: the chip says plain `AH` (WoW's default font Friz Quadrata has no `▲`); Unknown ("?") is no Verdict for other Modules, so no chip; the AH price only for items that can be sold there (not BoP 1, not quest 4; an unknown bind type can, as in GoldDigger), Auctionator's last price as it is (no Lone Listing check like GoldDigger's); `VerdictFor` goes by the item ID and its bind type (a looted BoP is bound), `count` does not change it; InstaYoink asks Auctionator and DustBuster at the time of a Toast (also a Merge), again on GET_ITEM_INFO_RECEIVED for the item and on every Auctionator scan (RegisterForDBUpdate, hooked at login or at the first Toast once Auctionator is there); DustBuster loaded later shows its chip from the next ask on; the prices line keeps room for the chip too; the Tab's Prices and Verdict chip sit in the Feed section's right column; the "Coming next" line is gone.
- In-game checks: does the chip (1px accent border, small accent text) look right and fit next to long prices? Do `V ... AH ...` fit in one line for gold prices? Does Auctionator's price come for looted items (and the scan callback fill in dashes)? Does DustBuster's Verdict match its tooltip for looted greens/blues (BoE: AH or DE; BoP without enchanting: VND)? Is the chip there right after loot, or only after the item loads?
