# 01: The Bars in the store (fork)

**What to build:** `SnackBarDB` can hold several Bars: how many there are, the place of each, and for each Snack of a Setup the Bar it sits on. An existing `SnackBarDB` reads as one Bar with every Snack on it and is written back unchanged.

**Blocked by:** None

**Status:** ready-for-human (built in 0.3.12; proposals P1, P2 and P6 of the spec wait for the user)

- [x] Pure, test-first (`Core/Snacks.lua`): `Store:Bars`, `AddBar` (4 at most), `RemoveBar` (the last; its Snacks back on Bar 1 for every character, its place forgotten), `BarOf`, `SetBarOf`, `Position(n)` / `SetPosition(..., n)`.
- [x] A Setup's `bars` is repaired on read: only its own Snacks, only Bars 2 to 4; nothing is kept while all are on Bar 1.
- [x] `Remove` drops the entry, `NewSetup` copies it, `Swap` hands it to the Snack swapped in.
- [x] `View.Split` and `Layout.DefaultPlace`, with tests.

## Comments

### 2026-12-27: choices made without the user

- The number of Bars and their places are the account's, as the settings and the first Bar's place already are; the assignment is the Setup's, so per character.
- Bar 1's place stays in `position`, so nothing has to be migrated.
