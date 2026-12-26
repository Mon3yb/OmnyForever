# NeedyGreedy raid rolls – remember /roll loot and compare the main raid

Status: needs-info (design agreed with the user 2026-12-25; the checks under "To verify in the game" come before building)

Terms: NeedyGreedy GLOSSARY (Chat Roll, Roll Session, Loot list, Main, Off, Issue, Tie-break). Discussed 2026-12-25. Second step, after [needygreedy-friends](../needygreedy-friends/spec.md), whose Fair share and side-by-side view it uses.

## Problem Statement

My raid leader hands out most loot by linking the item in chat and letting people `/roll`. NeedyGreedy records that only while I have a Roll Session open, the next one replaces it, and nothing reaches the Stats. So I can't compare myself with my main raid.

## Solution

NeedyGreedy starts recording by itself when the raid leader links an item, shows the window once somebody really rolls, and keeps the result. Results that did not go to the highest roll can be marked. A Main raid group, built from the current raid and by hand, filters the numbers.

## New terms

- **Raid roll**: a finished Roll Session that is kept, with its item, rolls and winner. Not a Drop.
- **Overruled**: a Raid roll whose item did not go to the highest roll (a reserve, a loot council, a mistake).
- **Main raid**: the players the user has put into their raid group, for the account.

## User Stories

### Recording
1. As a raider, I want recording to start when the raid leader, an assistant or the master looter links one item in raid chat or a raid warning.
2. As a raider, I want the window to open only when the first valid roll comes in, so that a link in passing shows nothing.
3. As a raider, I want a switch for this, so that I can keep opening sessions by hand.
4. As a raider, I want every finished Roll Session kept, whether it started by itself or by hand.

### Can't use
5. As a raider, I want a mark next to a player whose class can't use the item, so that a wrong roll stands out.
6. As a raider, I want that roll to still count, because the raid leader decides.

### Overruled
7. As a raider, I want to mark a result as Overruled in the roll window and later in the tab, and undo it.
8. As a raider, I want to pick who got the item instead, or leave it unknown.
9. As a raider, I want an Overruled result to count as nobody's luck, but my roll still to count for the Average Roll.

### Main raid
10. As a raider, I want "Add current raid" to add everybody in the raid who is missing. I can press it again on another evening; it never removes anyone.
11. As a raider, I want to add a player by typing the name, for somebody who is not there.
12. As a raider, I want to add or remove a player with a right-click on their row in the Stats.
13. As a raider, I want players from several of my raid days suggested, each added with one click.
14. As a raider, I want a Main raid choice next to All, Regulars and Pinned.

## Mockups

    [Helm of Wrath]                         recording · linked by the raid leader
    1  Borin Flint        Main   87
    2  Kael Dusk          Main   58   (!) class can't use this
    3  Mira Frost         Off    88
    [ Overruled... ]   got it:  [ Tor Stone v ]

    Main raid (38)     [ Add current raid ]   [ Add name: ______ ]
    Suggested:  + Mira Vale   + Omny Snack

## Implementation Decisions

- **Start**: a chat line with exactly one item link, from the leader, an assistant or the master looter. A line with several links only fills the Loot list, as today, because nobody can tell which item is rolled for. The recording waits up to 60 seconds for a first roll and is then dropped without a trace.
- **End**: 60 seconds without a new roll, the item being awarded, the next item linked that way, or by hand. A session started by hand is never replaced by a link. The user's raid leader usually links one item at a time, so the one-item rule fits.
- **Award**: when the game shows who received the item (see check 4), that ends the recording and names the receiver; somebody other than the highest roll makes it Overruled. Items sometimes get awarded twice because the wrong person was selected, so an award is never final: a later one for the same Raid roll replaces the receiver, also after the recording ended, and Overruled is worked out again. It stays one Raid roll and one Win. What the user set by hand is not changed by a later award.
- **Tie**: rolls by the tied players after a tie are taken as the Tie-break.
- **Kept apart from the History**: Raid rolls have Main and Off instead of Need and Greed, and nobody visibly passes, so they get their own list in NeedyGreedyDB. History and Stats each get a Need/Greed | Raid rolls choice. Clear History asks for each separately.
- **Winner**: the highest counting roll, any Main before any Off, unless Overruled. Fair share counts the players in the winning range only.
- **Can't use**: a mark, never an Issue. It covers the item's own class limit ("Classes: ..."), armour types and weapon types a class can never learn. Level limits (mail and plate at 40) are ignored. When NeedyGreedy can't tell, it shows no mark.
- **Main raid**: one group, saved for the account by full name. It does not pin anybody.

## To verify in the game before building (log first, then build)

1. The sender's name on raid chat and raid warning events: full name with surname, and never hidden outside boss fights.
2. That `C_PartyInfo.GetLootMethod()` names the master looter in a raid.
3. Which source gives an item's class limit reliably (tooltip line or extracted item data), and the weapon types each class can learn on Forever.
4. Whether the loot line in chat ("... receives loot") is readable in a raid, and what the game shows when a wrongly awarded item is passed on to the right player. Without a readable line there is no automatic Award: the recording ends the other ways and Overruled is set by hand.

## Testing Decisions

- **Pure**: starting, waiting, dropping and ending a recording; several links; a session by hand not replaced; ties; an award, a second award to somebody else, an award after a mark by hand; storing; Overruled in Wins, Fair share and Average Roll; can't-use rules; adding a raid twice.
- **Smoke test**: a link without rolls shows nothing, the first roll opens the window, marking and undoing Overruled in both places, the Main raid filter.

## Out of Scope

- Rolls made before this is installed: they were never saved.
- Reading reserve lists or loot council addons.
- More than one raid group.
- Overruling Need/Greed Drops: the game itself hands those out.
