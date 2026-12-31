# 07: Tooltip with bars, and the Deposit in the Verdict

**What to build:** The tooltip shows Disenchant, Vendor and Auction as bars instead of text lines. The Verdict is Auction only when the auction house earns enough more for the Deposit at stake (user feedback 2026-12-23: vendor 7g, auction house 8g is too uncertain).

**Blocked by:** None

**Status:** resolved

- [x] Pure, test-first: `Verdict.Deposit`, the Caution in `Verdict.Of`, `Settings.From`, `Money.Short`, `Lines.For` (rows, bars, details), `Lines.Segments`, `Appraise.Of` (settings, sellable, wouldGive).
- [x] Settings in the tab: Auction length, Auction caution, Disenchant (When possible / Always), Bars in the tooltip.
- [x] Badges and `VerdictFor` use the same Verdict.
- [x] Smoke: the bars, Shift, each setting.

**In-game checklist**
1. Hover a green in the bags: three bars of the same width under the Verdict line, no gaps inside a bar, coin icons at the right. If they look off: switch off "Bars in the tooltip".
2. Hold Shift and hover: the basis and the price age. Note whether pressing Shift while the tooltip is open updates it.
3. An item whose auction price is just above its vendor price: "AH too risky", "if unsold", Badge "V" or "DE".
4. Disenchant Always, a soulbound green on the character without enchanting: the Disenchant Value shows, the Verdict stays Vendor.
5. The tab: the settings fit under the Enchanters at the smallest Hub size.

## Comments

### 2026-12-23: decisions

- The user chose the bars (variant B) with the table (variant A) as the fallback if they are not clean in game. The bars are inline textures, as ForeverLevelingBiS draws them on this client, and start the line: after the label they would not line up in a proportional font, and frames on the game's tooltip would have to follow its lines. The fallback is the setting "Bars in the tooltip".
- "When possible" follows the Verdict's own rule: an unbound item, or a bound one on a character with enchanting, also when its skill is still too low (ticket 06).

2026-12-31, Marco ticked the check on the in-game list as working (DustBuster 0.9.0 installed): three bars of the same width without gaps, coins at the right, and Shift adds the basis and the price age (steps 1 and 2). Whether pressing Shift changes a tooltip that is already open was not noted.
