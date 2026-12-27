# NeedyGreedy raid rolls – remember /roll loot and compare the main raid

Status: ready-for-agent (design agreed with the user 2026-12-25; checked in a raid 2026-12-27: **it can be built as designed**, see "Result of the raid check"; what stayed open has a fallback there)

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

## Result of the raid check (2026-12-27)

Source **[raid log]**: Raid Loot Log 0.1.0, one evening in The Barrow Deeps (instance map 3052, 10 players, client 1.60.1.71619), 14 boss pulls, 1080 entries, no errors, nothing cut off. Counts corrected on 2026-12-28: the first version covered only the first part of the evening. One raid, one leader who was also the master looter. No player names, chat text or roll values are kept here.

**Verdict: build as designed.** Every linked item was rolled for and handed out while chat was readable. It was hidden in every boss fight, and twice for about a minute in combat without a boss pull.

| | Chat lockdown off | Chat lockdown on |
|---|---|---|
| Raid leader chat | 17 of 17 readable, each with exactly one item link | none sent |
| Raid chat | 37 of 37 readable, none had an item link | 1 of 1 hidden (text, sender and GUID) |
| Raid warnings | none sent | none sent |
| System lines | 108 of 108 readable, among them 20 `/roll` lines | 57 of 57 hidden (4 of them outside a boss fight), so what they said is unknown |
| Loot lines | 222 of 222 readable | none came |

What happened to the 17 linked items:

- 11 were rolled for, 6 of them by one player only. Of the 5 with a real contest, 3 went to the highest roll and **2 did not**: once a lower roll got the item, once the master looter with a lower roll of their own. Both would become Overruled by the agreed rules; why the raid leader decided so is not in the log. The loot line named the receiver every time.
- 6 got no roll and were handed out anyway. The recording would be dropped without a trace, as designed.
- First roll 1 to 32 seconds after the link, award 2 to 50 seconds after the last roll. The 60 seconds fit, but 50 is close.

What this adds to the design:

- **Compare item IDs, never the link's text.** The leader's links carried the item names in another language than the user's own client; the IDs matched every time.
- **Only a loot line with the recorded item's ID is an Award.** Loot lines for other items (trash, conjured items) come in while a recording runs.
- **The same item can drop twice in an evening** (one item came three times, 50 minutes or more apart). A new link starts a new Raid roll, and a later Award belongs to the newest one with that item.
- **Find the receiver by the loot line's GUID**, the 12th value as in raid chat. It matched a raid member on all 222 lines, also for "You receive loot", which has no name. The text is then only needed for the item and to leave out "creates".
- **Raid numbers move**: a member's `raidN` changed during the evening. Keep the GUID or the full name, not the number.
- **Ask `InChatMessagingLockdown()`, don't go by the boss events.** Twice the lockdown came without `ENCOUNTER_START` (see point 0).
- **The lockdown stops the reading.** Rolls made after a pull are lost, so a recording still open then can only be finished with what it has.
- Some boss items were handed out without a link. They are not recorded, which is what the design says.

Still open, none of it blocks building:

| Not covered by the log | Until it is seen |
|---|---|
| What passing an item on shows. No note was made and no linked item had a second receiver. There is one own "You receive item" line (the `LOOT_ITEM_PUSHED_SELF` text); what caused it is not known | A second Award can be set by hand |
| Raid warnings: none sent | The docs flag them like raid leader chat, so the same behaviour is likely |
| A link from an assistant, or from a master looter who is not the leader | Their GUID should do; plain raid chat matched its raid member on all 37 lines |
| Loot lines during the lockdown | Not needed: the award comes after the fight |
| An award to the master looter without a roll of their own on a linked item, a tie | The rules rest on the agreement with the user, not on the log |

## To verify in the game before building (log first, then build)

Looked up 2026-12-25 without the game; what is still open is in [probe-plan.md](probe-plan.md). Sources: **[docs]** Blizzard's API docs for Forever 1.60.1.71619 (`tools/api.py` in wow-data), **[db2]** client tables 1.60.1.71619 (`tools/db2.py`), **[log]** the user's saved LootBoss log, **[addon]** code of an installed addon, which shows how its author expects it to work and proves nothing, **[raid log]** see the section above, **[probe A]** WowDataProbe, alone in a dungeon (instance map 34, The Stockade), 2026-12-25, client 1.60.1.71619.

### 0. Can AddOns read raid chat in a raid at all? SETTLED: yes, except during the chat lockdown (boss fights, rarely other fights)

- **In the raid the lockdown came with every boss fight**: in all 14 pulls it came on 0 to 2 seconds after `ENCOUNTER_START` and was off again in the same second as `ENCOUNTER_END`, after a kill and after a wipe. It is restriction type 5 (Chat), which went on and off together with type 1 (Encounter). [raid log, 2026-12-27]
- **Twice it came without a boss pull**, for 62 and 50 seconds in trash combat after a boss kill: types 1 and 5 went on, but no `ENCOUNTER_START` or `ENCOUNTER_END` fired. Which fight it was is not in the log. [raid log, 2026-12-27]
- Type 4 (Map) was on the whole time inside, and chat was readable all the same. Normal combat (type 0) alone hid nothing either: 75 chat, system and loot lines during trash fights were readable. So check `InChatMessagingLockdown()`, not the map or combat. At `ENCOUNTER_END` itself it still says true. [raid log, 2026-12-27]
- The text and sender of raid chat, raid leader chat, raid warnings and `CHAT_MSG_SYSTEM` (the `/roll` results) are secret during the chat lockdown. Blizzard describes that lockdown as boss fights, and also "when the player is on a communication-restricted map such as a dungeon or raid". [docs: `SecretInChatMessagingLockdown`]
- **That dungeon did not switch the lockdown on**: `InChatMessagingLockdown()` was false inside, and the own `/roll` line in `CHAT_MSG_SYSTEM` was readable out of combat. Normal combat only switched restriction type 0 (Combat) on and off; types 4 (Map) and 5 (Chat) never fired while recording, but the recording started after entering. [probe A]
- `C_ChatInfo.InChatMessagingLockdown()` tells whether it is on; `ADDON_RESTRICTION_STATE_CHANGED` fires when it changes. [docs]

### 1. Sender: SETTLED

- `CHAT_MSG_RAID_LEADER` only comes from the leader and `CHAT_MSG_RAID_WARNING` only from the leader or an assistant, so the event alone is enough for those two. Only `CHAT_MSG_RAID` needs its sender matched, for an assistant or the master looter. [how WoW raids work; not checked on Forever]
- These events also carry the sender's GUID (12th value). Matching it with `UnitGUID("raidN")` needs no name. It is secret in the lockdown like the name; unit identity of raid members is not restricted. [docs]
- **The name has the surname**, "First Surname" with a space, on every readable raid chat and loot line, and equals `UnitName`'s two results joined. `/roll` lines name the player the same way, the user included. [raid log, 2026-12-27]
- **The GUID found the raid member** on all 54 readable raid chat lines. System lines carry no GUID, so rolls are matched by name. [raid log, 2026-12-27]

### 2. Master looter: SETTLED

- `C_PartyInfo.GetLootMethod()` returns the method (`Enum.LootMethod.Masterlooter` = 2), the master looter's party ID and raid ID, both of which can be nil; none is flagged secret. `PARTY_LOOT_METHOD_CHANGED` fires on a change. [docs]
- It answered in Zul'Farrak: 3 (Group) on the boss kills logged there. [log, 2026-12-24] Alone it is 3 too, with both IDs nil. [probe A] No raid is in that log.
- **In the raid it was right**: method 2, party ID nil, raid ID 1 from the moment the leader switched to master loot until the end; `"raid"..1` was the player the game's own line named as loot master. `PARTY_LOOT_METHOD_CHANGED` fired on the switch, without values. Before the switch it was 3 with both IDs nil. [raid log, 2026-12-27]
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

### 4. The loot line: SETTLED, except passing on

- `CHAT_MSG_LOOT` has **no** secret flag, unlike the raid chat events, so it should stay readable even in the lockdown. [docs] The user's own lines were readable in Zul'Farrak [log, 2026-12-24] and in The Stockade [probe A]. **Other players' lines were readable too**: 162 "receives loot" lines, each with the receiver's full name. [raid log, 2026-12-27] During the lockdown none came, so that part rests on the docs.
- Patterns: `LOOT_ITEM` "%s receives loot: %s.", `LOOT_ITEM_MULTIPLE`, and for oneself `LOOT_ITEM_SELF` "You receive loot: %s" / `_SELF_MULTIPLE`. "receives item" is a separate set, `LOOT_ITEM_PUSHED*`. Build them from the globals. [GlobalStrings]
- Open: what is shown when an item is passed on. The client has the text for trading a bound item with players who were eligible for it (`BIND_TRADE_TIME_REMAINING`), so passing on is probably a trade. Whether anybody but the two traders sees anything of it is not known.
- **How the raid hands items out: ANSWERED** by the user, 2026-12-25: "usually they use the masterloot function of wow. meaning it gets awarded and then lands in the persons bags". So the loot line should name the real receiver, and the Award rule stays as agreed. For the exceptions behind "usually", where the master looter takes an item first and trades it on, see "Award to the master looter" under Implementation Decisions (agreed 2026-12-25).

### What the probe result decides

The first row is what the raid showed (2026-12-27).

| Result in the raid | Then |
|---|---|
| Raid chat and rolls readable outside boss fights (with the rare exception above) | Build as designed |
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
