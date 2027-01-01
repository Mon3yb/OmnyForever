# 04: Several Bars in game

**What to build:** Nothing; try 0.3.12 in game and decide the seven proposals of the spec.

**Blocked by:** 01, 02, 03

**Status:** ready-for-human

**Results, 31 December 2026** (reported by Marco, on the installed SnackBar 0.3.15 build that also has 24 Snacks and reagents, d649d11)
- Work: 2, 3, 4, 5, 6, 8 and 10.
- Not reported: 1 (the Bar unchanged right after the update), 7 (Hide used empties Bar 2) and 9 (another Setup's own split).
- The seven proposals below are not decided. Marco finds SnackBar's interface too crowded and complicated now; that is worked on separately and may change how Bars are added and assigned.
- Repeat the list once this is combined with SnackBar 0.4.

**In-game checklist**
1. After the update, before touching anything: the Bar is where it was, with the same Snacks. `/snack debug` names no Bars.
2. Bar appearance > Bars `+`: chat says Bar 2 is added, nothing new is on screen. The Hub's Move... now offers Bar 1 and Bar 2.
3. Setups: every Snack's row shows "1". Click it on a potion: "2", and the potion is on a second Bar a row above the first.
4. Move... > Bar 2: drag it somewhere, save. Bar 1 stays. `/reload`: both are where they were.
5. Click the potion on Bar 2: it is used.
6. In combat: click the number of another Snack. Nothing moves; it does when combat ends. No "action blocked" in chat or BugSack.
7. Hide used on, a flask on Bar 2 running: it leaves Bar 2; with nothing left to show, Bar 2 is not on screen.
8. Everything in my bags on: one Bar with everything. Off: both Bars as before.
9. Another Setup (a Condition changes, or Pin): its own split shows.
10. Bars `-`: chat says how many Snacks went back; they are on Bar 1; Move... offers only Bar.

**To decide** (spec, Proposals): the highest number of Bars; what removing does; settings per Bar or for all; Bag Mode; how a Snack is assigned; Bars for the account; where a new Bar first stands.
