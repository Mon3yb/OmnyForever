# Probe plan: raid chat, master looter and loot lines

For [spec.md](spec.md), points 0, 1, 2 and 4, plus the tooltip look of point 3. Written 2026-12-25 for WowDataProbe 0.4.2 (the version installed then). Nothing needs to be installed or changed. Setup and Part A were done on 2026-12-25, results in the spec; **Part B is open**.

Part A took one minute, alone: chat was not hidden in that dungeon. Part B is one raid evening.

## Once, anywhere (done 2026-12-25, don't type the switches again)

The switches stay on over a `/reload` and a restart. Each command is a toggle: typing it twice switches it back, so check the answer in chat.

Should answer "... off" (keeps the recording small):

```
/probe toggle auras
/probe toggle casts
/probe toggle money
```

Should answer "Also recording ...":

```
/probe event CHAT_MSG_RAID
/probe event CHAT_MSG_RAID_LEADER
/probe event CHAT_MSG_RAID_WARNING
/probe event ADDON_RESTRICTION_STATE_CHANGED
/probe event PARTY_LOOT_METHOD_CHANGED
/probe event ENCOUNTER_START
/probe event ENCOUNTER_END
```

Do **not** add `CHAT_MSG_LOOT` or `CHAT_MSG_SYSTEM`: the probe records both already, and switching them off again would stop that.

Make a macro named `ML` with this one line. It writes the chat lockdown (true/false), the loot method, the master looter's party and raid number and their name into the probe's saved file, and prints it:

```
/run local d,a,b,c=WowDataProbeDB,C_PartyInfo.GetLootMethod()d.ml=d.ml or{}local s=strjoin(" ",date(),tostringall(C_ChatInfo.InChatMessagingLockdown(),a,b,c,UnitName("raid"..(c or 0))))tinsert(d.ml,s)print(s)
```

The game may ask once whether to allow custom scripts. If the macro prints nothing or shows an error, write that down: it is an answer too.

Save four tooltips (Helm of Wrath, Benediction, Dreadnaught Breastplate, Spinal Reaper):

```
/probe item 16963
/probe item 18608
/probe item 22416
/probe item 17104
```

16963 and 17104 are not in the file, probably still loading at the time. Optional: type those two again, wait for the "saved" answer, then `/reload`.

## Part A: alone in any dungeon (done 2026-12-25)

1. Outside: press `ML`.
2. Go in, then:

```
/probe start dungeon check
/roll
```

3. Press `ML`, loot one mob, then:

```
/probe stop
/reload
```

The macro line starts with the date; the first true/false after it is the lockdown. **True inside** means chat is hidden there: tell Claude before the raid. False is good news, but the raid can still differ.

## Part B: the raid

**Before**, in the raid group and inside the raid, before the first pull:

```
/probe start raid loot
```

Then press `ML`.

**During:**

- Press `ML` once more after the first boss is dead, and whenever the master looter changes.
- When the first item is linked and rolled for: `/probe mark roll item`
- When an item went to the wrong player and is passed on, right after: `/probe mark passed on`
- Only if it happens, as the raid usually awards straight to the winner: when the master looter takes an item first and trades it on, `/probe mark traded by ML`
- After a `/reload`, a relog or a disconnect the recording is off. Start it again with `/probe start raid loot`.
- In a break, save what is there, so that a crash can't lose it: `/probe stop`, `/reload`, `/probe start raid loot`

A wrong award may not happen that evening. If the master looter is willing, one cheap item given to the wrong player and then traded on answers it.

**After:**

```
/probe stop
/reload
```

Then tell Claude. How items are handed out is already answered (user, 2026-12-25): usually with the game's master loot, straight into the winner's bags. Still to check is whether other players' "receives loot" lines can be read in a raid.

Afterwards the ten toggles above can be typed again to set everything back.

## Reading it (Claude)

```
python3 ~/git/wow-data/tools/probe_report.py ".../WTF/Account/<ACCOUNT>/SavedVariables/WowDataProbe.lua" --all --dumps
```

The report does not show the macro's lines; they are the `["ml"]` list in the same file. LootBoss logs loot lines and the loot method per boss too, as a second source.

| Question | Where | Answer |
|---|---|---|
| Is raid chat readable? | `CHAT_MSG_RAID*` args 1, 2 and 12 | text, name and GUID, or `<secret>`; compare with `ENCOUNTER_START` / `ENCOUNTER_END` |
| Are rolls readable? | `chat_msg_system` | "... rolls 57 (1-100)" or `<secret>` |
| When does the lockdown run? | `ADDON_RESTRICTION_STATE_CHANGED` (type, state), `ml` | type 1 Encounter, 4 Map, 5 Chat; state 0 off, 1 starting, 2 on |
| Has the sender a surname? | `CHAT_MSG_RAID*` arg 2 | "First" or "First Surname" |
| Who is the master looter? | `ml` | method 2, then party number, raid number, first name, surname |
| Can others' loot be read? | `chat_msg_loot` | "<name> receives loot: ..." or `<secret>`, with or without surname |
| What does passing on show? | the lines around the marks | a second "receives", something else, or nothing |
| Is the class limit a tooltip line? | item dumps | "Classes: Warrior" on 16963, "Classes: Priest" on 18608; whether 22416 has one (the client table says no limit); 17104 as the item expected without one |

The file holds raid members' names and what they wrote. Keep it out of the repository; put only the answers into the spec and, once the user agrees, into wow-data `forever/FACTS.md`. `/probe clear` empties it, except the macro's list: `/run WowDataProbeDB.ml=nil`

## What the probe can't record

None of this blocks the plan, so the probe stays as it is unless the user wants it changed:

- **Loot method and master looter:** no command for it. The macro fills in.
- **Chat lockdown state:** only as a by-product of `/probe sendtest`. The macro fills in.
- **Sender name and GUID of a loot line:** only its text is saved. Enough if the text has the full name; if it shows only a first name, the probe would have to save the event's other values too.
- **Trades between other players:** no event for that is known; only a chat line would show it.
