# 11: Lone Listings and repricing saved Sessions

**What to build:** A saved Session valued a Scroll of Spirit III at about 30g, which is nonsense (asked by the user, 2026-12-15). Find why, fix the cause, and let the player reprice saved Sessions at today's prices: all of them, or one.

**Blocked by:** 10

**Status:** resolved

- [x] Cause found in the real data (see Comments): a Lone Listing in Auctionator (39g; the ~30g Session itself was not on disk yet, so its exact entry is checked in game).
- [x] Lone Listing: Auctionator's last price is not taken when it is more than 5 times every earlier day's lowest price with at most 5 listed (pure, test-first: `ItemValue.Plausible`); checked against the account's whole Auctionator database.
- [x] Reprice one or all saved Sessions (pure, test-first: `Session.Reprice`, `Sessions:Reprice`); items the client does not know keep their value and are tried again 2 s later; `repricedAt`.
- [x] UI: `Reprice all` in the Saved Sessions heading (asks first), `Reprice` in an opened Session, `/gd reprice`, the row tooltip's `Repriced ...` line.
- [x] GLOSSARY (Lone Listing, Reprice), SPEC, TOC 0.11.0. CHANGELOG left to the orchestrator.
- [ ] In-game check.

## Comments

### 2026-12-15: cause and build (GoldDigger 0.11.0)

**Why 30g.** Read only, from the account's SavedVariables (written 07:07; the game was still running, so the Session in question, saved after that, was not on disk yet): every stored Scroll of Spirit III (item 4424) was worth 1s to 2s 68c. Auctionator's price database (CBOR, decoded with its LibCBOR) has for item 4424 `m = 390000` (39g) as its last price; its daily lows were 2s 19c and 1s 34c on the two days before, and on the last day exactly 1 scroll was listed, at 39g. Auctionator's price is the lowest listing of its last scan, so one scroll listed for 39g became "the" price, and GoldDigger used it as it was (above the vendor price, so the price source "auction"). Not the wrong rank (the link names Scroll of Spirit III), not vendor and auction mixed up. The ~30g seen in game is presumably the same kind of listing in a later scan.

**The rule** was chosen on the real data (47 830 prices, 2026-12-15). A cap against the lower quartile or median of the days caught 120-730 prices, many of them real rises (this server's prices jumped 5-12 times within two days for items with hundreds listed). Comparing against every earlier day and asking for at most 5 listed catches 17, all single listings far above their market (5 to 2900 times). Not caught: a Lone Listing still there on a second scan day.

**Repricing** needs the items: saved Sessions keep every item with its count since 0.3.0 (all nine of the account's do), so every saved Session can be repriced. A Session saved before 0.3.0 has only its money left; nothing to reprice there. The Ledger is not touched by any of this: it records the real gold.

**In-game check**

0. Before repricing: after a `/reload` (writes the SavedVariables) the Session with the ~30g scroll can be read in `GoldDiggerDB.saved` (its entry for item 4424: value, source); expected source "auction" with a value near Auctionator's last price at the time.
1. `/gd debug` after looting an item with a Lone Listing (or `/dump Auctionator.Database:GetPriceHistory("4424")` for the history GoldDigger reads): the prices line names the lone listing; `GetPriceHistory` exists on Forever's Auctionator and gives `minSeen` and `available`.
2. The Saved Sessions heading shows `Reprice all` at the right, the count and total left of it, nothing overlapping; hidden with no saved Session.
3. `Reprice all` → the question with the count and Haul → `Cancel` changes nothing → again → `Reprice`: the Spirit scroll's Session drops by about 30g, chat says before -> after; rows, Best, total and the Haul/Rate order follow.
4. Open a Session: `Reprice` sits on the legend line at the right without covering the legend; its tooltip; a click reprices only that Session.
5. The row tooltip ends with `Repriced <date>`; `/reload` keeps the new values.
6. If chat says items "the client does not know yet": a second line about 2 s later reprices them.
