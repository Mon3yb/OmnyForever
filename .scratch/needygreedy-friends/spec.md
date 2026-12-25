# NeedyGreedy friend comparison – how my rolls compare with the people I play with

Status: ready-for-human (agreed with the user, built as 0.6.0 and tried in the game by the user on 2026-12-25)

Terms: NeedyGreedy GLOSSARY. New terms are defined below and go into the GLOSSARY when this is built. Discussed 2026-12-25. First of two steps; the second is [needygreedy-raid-rolls](../needygreedy-raid-rolls/spec.md). Builds on [needygreedy-stats](../needygreedy-stats/spec.md).

## Problem Statement

The History only holds Drops my own characters saw, so I was at every one of them and lead the Stats table by Wins. I want to know how my rolls compare with a friend's, and to find the people I often play with without pinning them one by one.

## Solution

The table ranks by luck instead of attendance, a filter shows only the people I play with often, and a click on a player opens a side-by-side view over the Drops we were both on.

## New terms

- **Fair share**: the Wins a player would have on average if only luck decided. Each Drop adds 1 / (number of players who rolled for it with the winning kind of Pick).
- **Difference**: Wins minus Fair share, among the Drops that count for the Fair share.
- **Regular**: a player who was on Drops with one of the account's characters on 3 or more days.
- **Shared Drop**: a Drop on which the logged-in character and the other player both picked Need, Greed or Pass.

## User Stories

1. As a player, I want the table sorted by the Difference by default, so that being at every Drop does not put me on top.
2. As a player, I want Wins and Fair share next to the Difference, so that I see where it comes from.
3. As a player, I want to sort by any other column as before.
4. As a player, I want the Difference in grey below 20 Drops rolled for, so that I don't read luck into a few rolls.
5. As a player, I want to choose All, Regulars or Pinned, and have that remembered, so that strangers don't fill the table.
6. As a player, I want pinning to stay by hand; Regulars are never pinned for me.
7. As a player, I want to click a player and see us side by side over our Shared Drops.
8. As a player, I want to see who had the higher Roll when we made the same Pick, because we almost never both need.
9. As a player, I want to see how often we both rolled Need and who won, with a note when that is too rare to compare.
10. As a player, I want to go back to the table where I left it.

## Mockups

    History | Stats | Board look | Roll effects           All  [Regulars]  Pinned
    Player               Drops  Wins  Fair share  Difference  Need %  Need Win %  Ø Roll
    Omny Bonk              ...    60        52.5        +7.5     ...         ...     ...
    Mira Vale              ...    20        16.0        +4.0     ...         ...     ...
    Borin Flint            ...    25        28.0        -3.0     ...         ...     ...

    < Back     You and Borin Flint            5 days · 40 kills · 120 Shared Drops
                                    You     Borin
    Higher Roll (same Pick)          50        48     2 ties
    Got the Drop                     20        18
    Ø Roll in those                51.0      50.0
    Both rolled Need: 2 times (too few to compare)

## Implementation Decisions

- **Derived, never stored**, like the other Stats. Works on every Drop already in the History.
- **Fair share**: a Drop counts when it has a Winner. Its rollers are the players with a known Roll and a Need Pick, or, when nobody rolled Need, a Greed Pick. A Greed Pick on a Drop somebody needed does not count: it had no chance. A Drop whose Winner is not among those rollers is left out for everybody.
- **Difference** uses only Wins on the Drops that count, so both sides cover the same Drops. The Wins column stays every Win.
- **Regular**: counted by days, not Boss Kills (one evening already gives many). Together means both are listed on a Drop, whatever the Pick, No Roll included. A day starts at 06:00 local time, so that an evening past midnight is one day.
- **All | Regulars | Pinned** replaces the "Pinned only" switch; a stored "Pinned only" becomes Pinned. Own characters are always shown under Regulars. Pinned Players stay on top in All and Regulars.
- **Side by side**: You is the logged-in character, as on the You card; characters are not added up. The other player's numbers and mine both cover Shared Drops only. Higher Roll, Got the Drop and Ø Roll cover Shared Drops where both have the same Pick and a Roll.
- **Too few**: below 20 same-Pick Rolls the side-by-side numbers are grey; below 20 Drops where both rolled Need, that line says "too few to compare".

## Testing Decisions

- **Pure Stats**: Fair share with Need over Greed, no Winner, hidden Rolls and a Winner missing among the rollers; Difference; days across midnight and 06:00; Regulars; Shared Drops; ties; one player on several Drops of a kill.
- **Smoke test**: default order, the three-way filter and its memory, the old "Pinned only" taken over, grey values, opening the side-by-side view and Back.

## Out of Scope

- `/roll` results and the Main raid (second step).
- Recognising one person on several characters: they stay separate; linking by hand may come later.
- Filters by instance or time.

## Why these rules

Most other players show up on one day only and just a few on three or more, so days separate Regulars from strangers clearly. Need is a small share of all Picks: even with a Regular, both rolling Need is rare, so the side-by-side view compares Rolls for the same Pick.
