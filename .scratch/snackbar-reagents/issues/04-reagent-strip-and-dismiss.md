# 04: The Reagent Strip and Dismissed

Status: ready-for-human (built 2026-12-31, tests pass; not seen in game)
Blocked by: 02, 03

Spec: `../spec.md` (Reagent Strip, Dismissed)

## What

- `UI/Strip.lua`: a frame with plain icons for `Reagents.Shown`, count red at 0 and orange else, tooltip, hidden while empty. Follows the Bar's icon size, spacing and scale.
- Docked at the growing end of the Bar, or Free with its own entry in the Core's layout editor (setting `reagentsDocked`).
- Right-click on an icon: Dismissed (in memory). Cleared on `PLAYER_ENTERING_WORLD`.
- In combat: shown, hidden and placed at once (ticket 02), no wait for `PLAYER_REGEN_ENABLED`.
- GLOSSARY: Reagent Strip, Dismissed. CHANGELOG, `News.lua`, TOC.

## Done when

- Smoke test: the Strip appears when a count falls to Show at, goes when it rises, goes on a right-click and is back after a loading screen; docked and free.
- The Bar's own tests still pass unchanged.

## Comments

2026-12-31: ticket 02 is answered. The tested frame was parented to `UIParent` and only anchored to the secure one; build the Strip the same way, not as a child of the Bar.

2026-12-31: built in `UI/Strip.lua`. The switch Beside the Bar sits on the Reagents page (Bar appearance is full). A Reagent ticked anew on the page is no longer Dismissed. A count the client hides keeps its last value. No version, CHANGELOG or News yet (fork-workflow rule 3).
