# 12: The Hoard

**What to build:** GoldDigger shows what the account's characters hold right now in their bags, in the bank and in the mail, each apart, and how its worth changes over time, at the auction house or vendor price as for a Session's Haul (asked by the user, 2026-12-21; the data from Syndicator, the page designed by Fable).

**Blocked by:** 03, 05

**Status:** resolved

- [x] `Core/Hoard.lua` (pure, test-first), `Adapter/Syndicator.lua`, sub-tabs `Farming | Hoard`, `UI/HoardView.lua`, `/gd hoard`, `/gd debug` line.
- [x] GLOSSARY (Hoard, Net Worth), SPEC, CHANGELOG, TOC 0.15.0.
- [ ] In-game check.

## Comments

**Left out on purpose:** auctions (Syndicator has them only as of the last auction house visit: sold ones would count twice, as item and as gold). Mail and the worth per day were added on the user's answer the same day.

**In-game check**

1. `/gd hoard`: the sums per character, bags and bank apart; the bank as of the last visit.
2. `LOADING PRICES` goes away within seconds.
3. Click a cell, click it again; the tooltip of an item row.
4. With the Hub open move an item from bag to bank: both sums follow within about a second.
5. The Ledger's switch Gold | Hoard | Net worth; the next day the Hoard's change of today and its bar. `/gd debug`: `Syndicator settled = true`.
6. Farming looks as before, 26 px lower; the Hub made larger.
