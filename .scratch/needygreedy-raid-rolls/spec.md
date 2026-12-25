# NeedyGreedy raid rolls – remember /roll loot and compare the main raid

Status: needs-info (design agreed with the user 2026-12-25; looked-up answers under "To verify in the game"; the rest needs the [probe](probe-plan.md) before building)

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
- **Award**: when the game shows who received the item (see point 4 below), that ends the recording and names the receiver; somebody other than the highest roll makes it Overruled. Items sometimes get awarded twice because the wrong person was selected, so an award is never final: a later one for the same Raid roll replaces the receiver, also after the recording ended, and Overruled is worked out again. It stays one Raid roll and one Win. What the user set by hand is not changed by a later award.
- **Award to the master looter** (agreed with the user 2026-12-25): when the receiver is the master looter and made no counting roll, the item may be traded on later. The Award then ends the recording but does not make it Overruled; the highest roll stays the Winner until the user marks it by hand.
- **Tie**: rolls by the tied players after a tie are taken as the Tie-break.
- **Kept apart from the History**: Raid rolls have Main and Off instead of Need and Greed, and nobody visibly passes, so they get their own list in NeedyGreedyDB. History and Stats each get a Need/Greed | Raid rolls choice. Clear History asks for each separately.
- **Winner**: the highest counting roll, any Main before any Off, unless Overruled. Fair share counts the players in the winning range only.
- **Can't use**: a mark, never an Issue. It covers the item's own class limit ("Classes: ..."), armour types and weapon types a class can never learn. Level limits (mail and plate at 40) are ignored. When NeedyGreedy can't tell, it shows no mark.
- **Main raid**: one group, saved for the account by full name. It does not pin anybody.

## To verify in the game before building (log first, then build)

Looked up 2026-12-25 without the game; what is still open is in [probe-plan.md](probe-plan.md). Sources: **[docs]** Blizzard's API docs for Forever 1.60.1.71619 (`tools/api.py` in wow-data), **[db2]** client tables 1.60.1.71619 (`tools/db2.py`), **[log]** the user's saved LootBoss log, **[addon]** code of an installed addon, which shows how its author expects it to work and proves nothing, **[probe A]** WowDataProbe, alone in a dungeon (instance map 34, The Stockade), 2026-12-25, client 1.60.1.71619.

### 0. Can AddOns read raid chat in a raid at all? OPEN for raids, readable in a dungeon; decides the design

- The text and sender of raid chat, raid leader chat, raid warnings and `CHAT_MSG_SYSTEM` (the `/roll` results) are secret during the chat lockdown. Blizzard describes that lockdown as boss fights, and also "when the player is on a communication-restricted map such as a dungeon or raid". [docs: `SecretInChatMessagingLockdown`]
- **That dungeon did not switch the lockdown on**: `InChatMessagingLockdown()` was false inside, and the own `/roll` line in `CHAT_MSG_SYSTEM` was readable out of combat. Normal combat only switched restriction type 0 (Combat) on and off; types 4 (Map) and 5 (Chat) never fired while recording, but the recording started after entering. [probe A]
- Not tested: a raid map, a boss fight, chat lines during combat, other players' lines.
- So "never hidden outside boss fights" holds for that dungeon, not yet for a raid. If Forever restricts raid maps, neither the item link nor the rolls can be read there, and neither this feature nor today's Roll Session can work inside a raid.
- `C_ChatInfo.InChatMessagingLockdown()` tells whether it is on; `ADDON_RESTRICTION_STATE_CHANGED` fires when it changes. [docs]

### 1. Sender: OPEN (name format), smaller than thought

- `CHAT_MSG_RAID_LEADER` only comes from the leader and `CHAT_MSG_RAID_WARNING` only from the leader or an assistant, so the event alone is enough for those two. Only `CHAT_MSG_RAID` needs its sender matched, for an assistant or the master looter. [how WoW raids work; not checked on Forever]
- These events also carry the sender's GUID (12th value). Matching it with `UnitGUID("raidN")` needs no name. It is secret in the lockdown like the name; unit identity of raid members is not restricted. [docs]
- Open: whether the name has the surname.

### 2. Master looter: OPEN (values in a raid)

- `C_PartyInfo.GetLootMethod()` returns the method (`Enum.LootMethod.Masterlooter` = 2), the master looter's party ID and raid ID, both of which can be nil; none is flagged secret. `PARTY_LOOT_METHOD_CHANGED` fires on a change. [docs]
- It answered in Zul'Farrak: 3 (Group) on the boss kills logged there. [log, 2026-12-24] Alone it is 3 too, with both IDs nil. [probe A] No raid is in the log.
- LootSnitch and SimpleLootCouncil both take `"raid"..raidID` as the master looter's unit. [addon]

### 3. Class limit and weapon types: SETTLED

- **Class limit: read the tooltip, don't ship extracted data.** `ItemSparse.AllowableClass` is missing for 11,157 of 19,083 weapons and armour pieces, among them Helm of Wrath (16963) and most of the Molten Core and Blackwing Lair items looked up. [db2]
- Read it with `C_TooltipInfo.GetItemByID` / `GetHyperlink` and match the line against the global `ITEM_CLASSES_ALLOWED` ("Classes: %s", "Klassen: %s", ...), never against English text. Class names from `C_CreatureInfo.GetClassInfo(classID)`. An item that is not loaded gives no line: no mark until it is loaded. [docs, GlobalStrings] Confirmed: Benediction (18608) has its own line "Classes: Priest". Dreadnaught Breastplate (22416) has none on Forever, so only its type (plate) limits it. Helm of Wrath (16963) and Spinal Reaper (17104) are not in the file, probably because the client had not loaded them yet. [probe A]
- **Item type:** `C_Item.GetItemInfoInstant` gives classID and subClassID. The `Item` table behind it does hold the raid items missing above. [docs, db2]
- **Who can learn what** (level ignored; a class not listed gets the mark). From the proficiency spells in `SkillLineAbility`, checked against `SkillRaceClassInfo`: [db2]

  | classID/subClassID | Type | Classes that can learn it |
  |---|---|---|
  | 2/0 | One-handed axe | Warrior, Paladin, Hunter, Rogue, Shaman |
  | 2/1 | Two-handed axe | Warrior, Paladin, Hunter, Shaman |
  | 2/2, 2/3, 2/16, 2/18 | Bow, gun, thrown, crossbow | Warrior, Hunter, Rogue |
  | 2/4 | One-handed mace | Warrior, Paladin, Rogue, Priest, Shaman, Druid |
  | 2/5 | Two-handed mace | Warrior, Paladin, Shaman, Druid |
  | 2/6 | Polearm | Warrior, Paladin, Hunter, Druid |
  | 2/7 | One-handed sword | Warrior, Paladin, Hunter, Rogue, Mage, Warlock |
  | 2/8 | Two-handed sword | Warrior, Paladin, Hunter |
  | 2/10 | Staff | Warrior, Hunter, Priest, Shaman, Mage, Warlock, Druid |
  | 2/13 | Fist weapon | Warrior, Hunter, Rogue, Shaman, Druid |
  | 2/15 | Dagger | all but Paladin |
  | 2/19 | Wand | Priest, Mage, Warlock |
  | 4/1 | Cloth | all |
  | 4/2 | Leather | all but Priest, Mage, Warlock |
  | 4/3 | Mail | Warrior, Paladin, Hunter, Shaman |
  | 4/4 | Plate | Warrior, Paladin |
  | 4/6 | Shield | Warrior, Paladin, Shaman |
  | 4/7, 4/8, 4/9 | Libram, idol, totem | Paladin / Druid / Shaman |

  Every other type (rings, trinkets, off-hands, fishing poles, ...) gets no mark by type; cloaks are cloth, so everybody can use them. Rogues can learn one-handed axes and Druids polearms here, so don't take over a Classic Era list. Shamans have two-handed axes and maces with a special flag (a talent in Classic); they count as able. The idol row rests on the idols' own class limits, as the tables have no skill entry for it.
- `C_PlayerInfo.CanUseItem` and `C_Item.IsUsableItem` take no player or unit, so they can't answer it for others. [docs]

### 4. The loot line: PARTLY SETTLED

- `CHAT_MSG_LOOT` has **no** secret flag, unlike the raid chat events, so it should stay readable even in the lockdown. [docs] The user's own lines were readable in Zul'Farrak [log, 2026-12-24] and in The Stockade [probe A]. Nobody else's line is in the log yet.
- Patterns: `LOOT_ITEM` "%s receives loot: %s.", `LOOT_ITEM_MULTIPLE`, and for oneself `LOOT_ITEM_SELF` "You receive loot: %s" / `_SELF_MULTIPLE`. "receives item" is a separate set, `LOOT_ITEM_PUSHED*`. Build them from the globals. [GlobalStrings]
- Open: other players' lines in a raid, whether the name in them has the surname, and what is shown when an item is passed on. The client has the text for trading a bound item with players who were eligible for it (`BIND_TRADE_TIME_REMAINING`), so passing on is probably a trade. Whether anybody but the two traders sees anything of it is not known.
- **How the raid hands items out: ANSWERED** by the user, 2026-12-25: "usually they use the masterloot function of wow. meaning it gets awarded and then lands in the persons bags". So the loot line should name the real receiver, and the Award rule stays as agreed. For the exceptions behind "usually", where the master looter takes an item first and trades it on, see "Award to the master looter" under Implementation Decisions (agreed 2026-12-25).

### What the probe result decides

| Result in the raid | Then |
|---|---|
| Raid chat and rolls readable outside boss fights | Build as designed |
| Rolls readable, links hidden | No automatic start from a link; open by hand or from the loot window |
| Rolls hidden in the whole raid | Recording rolls in a raid is impossible; stop and talk to the user before building anything |
| Others' loot lines hidden or absent | No automatic Award (as already agreed above) |
| Passing on shows no line | A second award can only be set by hand |

## Testing Decisions

- **Pure**: starting, waiting, dropping and ending a recording; several links; a session by hand not replaced; ties; an award, a second award to somebody else, an award after a mark by hand; an award to the master looter without a counting roll (ends the recording, not Overruled, the highest roll stays the Winner); storing; Overruled in Wins, Fair share and Average Roll; can't-use rules; adding a raid twice.
- **Smoke test**: a link without rolls shows nothing, the first roll opens the window, marking and undoing Overruled in both places, the Main raid filter.

## Out of Scope

- Rolls made before this is installed: they were never saved.
- Reading reserve lists or loot council addons.
- More than one raid group.
- Overruling Need/Greed Drops: the game itself hands those out.
