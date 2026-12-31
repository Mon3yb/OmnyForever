# 15: A new tab: Dashboard, Sessions as Farms, Stock, Settings

**What to build:** The tab redesigned from the HTML prototype (`golddigger-redesign/`, three rounds; the user chose the mix: Fable's Wealth dashboard, Opus' Sessions in a tab of its own). First what the account owns, then the Sessions, and those as what was really farmed ("Tanaris" was Zul'Farrak).

**Blocked by:** 12, 14

**Status:** ready-for-human (in game 2026-12-31: steps 1, 2 and 8 work; 3 to 7 open)

- [x] `Core/Farm.lua`, `Core/Bosses.lua`, `Core/Wealth.lua` (pure, test-first).
- [x] The pages `Dashboard`, `Sessions` (with Change farm), `Stock`, `Settings`; the old tab, the Ledger column and the Hoard card are gone.
- [x] GLOSSARY, SPEC, CHANGELOG, TOC 0.18.0.
- [ ] In-game check.

## Comments

**In-game check** (after a full restart of the client: new files)

1. `/gd`: the Dashboard; Gold + Stock add up to the Net Worth; the chart's lines and hatching show (they are Lines, `CreateLine`).
2. Click a day in the chart, `<` and `>`, `7 days`.
3. Sessions: the tiles; "4 dungeons" with one line per dungeon; the old Tanaris one reads Zul'Farrak, `guessed`. `That is right`, `Change farm`, `As recorded`.
4. The items' icons, borders in the quality's colour, tooltips; the wheel over the table and over the items.
5. Start a Session outside, enter a dungeon: "On the way", then its name, runs after the first boss.
6. Stock: a click on a bank, a second click on it.
7. Settings: every switch does what it says; Compact while a Session runs.
8. Resize the Hub.

**Not built:** the Session window keeps its layout (only the split bar's colours changed); Runs only for the dungeons in `Core/Bosses.lua`.

**First look in the game (2026-12-24): resizing the Hub lagged.** Every step laid out all four pages, read all data again and drew the chart from nothing. Now a step (`Reflow`) lays out only the page shown, reads nothing and tells the client only what changed; the chart's areas are drawn in fewer strips meanwhile and in full once the size stands (`SETTLE` in `UI/Tab.lua`). The hatching is worked out per day instead of per pixel.

2026-12-31, Marco ticked the check on the in-game list as working (GoldDigger 0.25.0 installed): Gold plus Stock is the Net Worth, the chart's lines and hatching show, a click on a day, `<`, `>` and `7 days` work, and resizing the Hub no longer lags (steps 1, 2, 8).
