# Probe plan: raid chat, master looter and loot lines

For [spec.md](spec.md), points 0, 1, 2 and 4, plus the tooltip look of point 3. Written 2026-12-25 for WowDataProbe 0.4.2 (the version installed then). Part B uses its own small addon instead. Setup and Part A were done on 2026-12-25, results in the spec. **Part B was done on 2026-12-27**, one raid evening; the answers are in the spec under "Result of the raid check".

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

## Part B: the raid (records by itself; done 2026-12-27)

It loaded and recorded by itself: 1080 entries, no errors. Leaving the raid and coming back continued the same log. **Not caught:** passing an item on, raid warnings, a link from anybody but the leader, loot lines during the chat lockdown. None of them blocks building, so another evening is optional.

The small addon [RaidLootLog](RaidLootLog/RaidLootLog.lua) does this part, so nobody has to remember it. It is a test tool, not part of OmnyForever. It needs neither the probe nor the switches above.

- **Starts** by itself on entering a raid instance and says so in chat. It goes on after a `/reload`, a relog or a disconnect.
- **Records** raid chat, raid leader chat, raid warnings, system lines (rolls) and loot lines: readable or secret, with the sender, whether a GUID came along, and which raid member it matches. Also the chat lockdown, the restriction types, the loot method and the master looter, whenever they change, and the bosses.
- **Privacy:** the text of raid chat is only kept for lines with an item link. It sends nothing.
- **Afterwards:** it says so on leaving the raid and reminds at the next login until `/rll done`. The file is written on logout or `/reload`; a crash loses what came after the last one.
- **Optional:** `/rll note passed on`, right after an item that went to the wrong player is passed on. Without the note, a second loot line for the same item still shows it, if the game sends one.
- `/rll` shows the state, `/rll clear` deletes the logs.

Tests: `luajit test.lua` in its folder. Tried in the game on 2026-12-27.

Then tell Claude. How items are handed out is already answered (user, 2026-12-25): usually with the game's master loot, straight into the winner's bags. Other players' "receives loot" lines can be read in a raid (2026-12-27).

## Reading it (Claude)

```
python3 ~/git/wow-data/tools/probe_report.py ".../WTF/Account/<ACCOUNT>/SavedVariables/WowDataProbe.lua" --all --dumps
```

Part B is in `RaidLootLog.lua` in the same folder (`RaidLootLogDB.logs`): load it with `luajit` and `dofile`. Fields: `lock` lockdown, `fight` boss fight, `raid`/`rank`/`unitName` the raid member found by GUID, `mlRaid`/`mlName` the master looter. The table below names the probe's fields; the events are the same.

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

RaidLootLog covers the first three in a raid, so the probe stays as it is:

- **Loot method and master looter:** no command for it. The macro fills in.
- **Chat lockdown state:** only as a by-product of `/probe sendtest`. The macro fills in.
- **Sender name and GUID of a loot line:** only its text is saved. RaidLootLog saves the name and the matching raid member too.
- **Trades between other players:** no event for that is known; only a chat line would show it.
