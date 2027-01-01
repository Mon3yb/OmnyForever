# 18: Mob names without QuestieDB (fork)

**What to build:** Loot from (and the drop rates of ticket 16) shows a mob's real name in the client's language when QuestieDB is not installed. QuestieDB stays an optional source.

**Blocked by:** 16, 17 and 19 to 23 (same files; built on 0.22.2).

**Status:** ready-for-human (in game 2026-12-31: all but check 3, an unknown mob in a dungeon)

## Built (0.23.0), and where it differs from the design below

- Order of names: Session, **shipped list, book**, QuestieDB, label. The list goes before the book, as the book can hold a pet's name.
- The list has **883** names: the client's cache (710) and `/probe npc` (173 more). Names that only the book had are left out, because some may be pets'. The tool takes them from a book of 0.23.0 on, which has asked the client for each.
- The old book is asked for again once, also in the same language: this puts the pets' names right.
- An answer is awaited by asking again after 5 and 20 s, not by `TOOLTIP_DATA_UPDATE`.
- The list's tool is `tools/npc_names.py` in wow-data (`update`, `lua`, `ask`).

In-game check: 1. After the update, Loot from of an old dungeon Session shows names, also with QuestieDB turned off. 2. `/gd debug` in a city: `Name Book`, `waiting` goes down to 0 within some minutes, `hidden = 0`. 3. Loot a mob in a dungeon that is not on the list: `Unknown mob`, named soon after leaving. 4. Target a pet: its name does not get into the book.

## The problem, measured

The user's saved data of 2026-12-25 (English client, build 71619): 212 different mobs in the Sessions' Sources, **192 without a name** in the Session or in GoldDigger's name book. All 192 are from instances (Blackrock Spire 76, Scholomance 32, Dire Maul 23, The Barrow Deeps 22, Zul'Farrak 19, Blackrock Depths 9, Hyjal Summit 8, The Undergrove 3). Outside instances every looted mob has one. About 36 of the 192 are bosses GoldDigger knows (`Core/Bosses.lua`); the rest is mostly trash.

## Recommendation

**Ask the client by NPC ID, outside the instance, and keep the answer in the name book.**

`C_TooltipInfo.GetHyperlink("unit:Creature-0-0-0-0-<npcID>-0000000000")`: the first line of the tooltip is the creature's name. When the client does not know it yet the call gives nothing, and it can be asked again a moment later.

- *It gives names on this client.* AllTheThings asks this way (its only source for these saved names) and holds 588 names in its SavedVariables, 48 of them for our 192. None contradicts a name in GoldDigger's book.
- *It names all of ours.* The in-game check (below) got a name for **192 of the 192**, trash and Forever's own dungeons included.
- *Inside an instance* the answer is always secret (checked in game, below). The loot window's NPC ID is readable there, so the ID is kept and asked for once outside.

How it would work:

1. `Adapter/Game.lua`: `Game.AskNPCName(id)` returns a readable name or nil; secret, empty and "retrieving" texts are nil; everything in a `pcall`.
2. A queue in `Main.lua` with the looted NPCs that have no name: from all saved Sessions after login, and from each loot window. It asks only outside instances and out of combat, a few per second, each ID up to three times per load. At 2 per second the 192 take about 100 seconds, once.
3. A name goes into the book (`GoldDiggerDB.names`), so it stays, also inside instances. The tab refreshes when names arrive.
4. Order in `App.NameOf`: Session, book, pre-built list, QuestieDB, label. So QuestieDB still fills in at once what the client has not answered.
5. **Language:** the tooltip is the client's own text. New `GoldDiggerDB.namesLocale`: when `GetLocale()` changes, the queue asks for the book's names again and overwrites each one as its answer comes; none is thrown away before. A name kept in an old Session stays as it was recorded.
6. A better label (below) for what is still unnamed.
7. `/gd debug`: how many NPCs wait, were named, gave nothing, were secret.

## The pre-built list (the user's wish, 2026-12-25)

GoldDigger ships a list of the known mobs' names, so they show from the first login on, also inside an instance. Asking the client stays for every mob the list does not have.

- **Source:** only answers of the user's own game client: its creature cache (`Cache/WDB/<locale>/creaturecache.wdb`), GoldDigger's name book, and `/probe npc`. No names or ID lists from other addons.
- **Known today:** 1210 NPC IDs (looted, in the book, in the client's cache, bosses in `Core/Bosses.lua` and the Boss Book). 930 of them have a name already; 280 are for the probe (`/probe npc` without IDs asks for the 192 looted ones among them; the rest as IDs). The check of 2026-12-25 named those 192, so about 88 are left to ask.
- **Size:** about 26 bytes a mob: 24 KB for the 930, about 260 KB for 10,000.
- **Where it lives:** wow-data `forever/data/npc_names.enUS.csv` (ID, name, source, build) is the original; a script there merges new answers into it and writes `Core/NPCNames.lua`, which nobody edits by hand.
- **Updating:** play, `/probe npc`, `/reload`, run the script, look at the diff, ship it with the next version. A changed name is reported, not replaced silently. A game update adds new mobs only once somebody meets them or the probe asks for their IDs.
- **Language:** one list per language, used only when `GetLocale()` matches. Only English at first; other clients ask for each name as designed above.
- **Pets:** the book holds names of player pets (7 of its names differ from the cache: 6 are pets, 1 is only an escaped quote). For the list the cache's name wins, and the book should stop learning from units a player controls (`UnitPlayerControlled`, on the client, no secret return in the docs).

**Every mob in the game?** No list of all NPC IDs was found in the client's API or tables. Asking for whole ID ranges (about 1 to 20,000, and Forever's own, seen so far up to 281,400) would mean tens of thousands of questions to the game server. Not planned: the list starts with the known mobs and grows.

## The options compared

"Covers" = of the 192 unnamed mobs.

| Option | Covers | Size | Upkeep | Licence | Language | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| **Client tooltip by NPC ID** | **all 192** (checked in game) | a queue, no data | none | the game's own answer | the client's | **yes** |
| Shipped ID-to-name table | bosses at best (36) | 139 bosses, a line each per language | every new dungeon | no clean source for trash, see below | each to be shipped | not this way: see "The pre-built list" |
| LootBoss's Boss Book | 25 | a small function | LootBoss's | our own suite | English seed, then the client's after a kill | no |
| Encounter events | bosses killed from now on | small | none | the game's own | the client's | no |
| Names seen outside the instance | 0 (what the book does today) | there | none | the game's own | the client's | keep |
| Keep QuestieDB's names in the book | what QuestieDB knows (not measured) | one line | none | stays in the user's own file | QuestieDB's | only if the check shows gaps |
| Better label | all, but no name | small | none | own | English, as the Module | **yes** |

**Shipped table, where from?**
- The game's client tables (wago.tools, product `wowf`, 2026-12-25): `Creature` has only 190 rows and covers **0** of the 192. `DungeonEncounter` has 403 encounter names, translated, but no NPC IDs: each would have to be matched by hand, and only bosses are in it. The journal tables (`JournalEncounter`, `JournalEncounterCreature`) do not exist for this product.
- The user's wow-data repo has no creature data.
- QuestieDB, AtlasLoot and others: not to be copied. QuestieDB's own licence file says its content is, when in doubt, "all rights reserved". Its team is fine with copying under the GPLv3 but cannot promise that for all its contributors, and OmnyForever is MIT. Reading it live through its API, as now, copies nothing into the Module.
- Names collected with the user's own client are a clean source, and the user wants a list made of them (2026-12-25): see "The pre-built list".

**LootBoss:** it would need a public `OmnyForever_LootBoss.BossName(npcID)` (like LockedOut's `FreeSlots`; Modules must not read each other's saved data). It adds nothing if the tooltip names bosses (among the 48 are many bosses, such as Overlord Wyrmthalak and General Drakkisath), and it can never name trash.

**Encounter events:** `ENCOUNTER_START` / `ENCOUNTER_END` carry the encounter's name without a secret flag, but no NPC ID. Matching to a corpse is a guess, and an encounter's name is not always the mob's ("Ring of Law", "The Seven").

**Keeping QuestieDB's names:** kept for good they would also hide a later name from the client, unless marked as second-hand. Not worth it if the client answers for all.

## The label when no name is known

Today `NPC 9097 · Runecloth`. Proposed: `Unknown mob 9097 · Runecloth`, for a boss GoldDigger knows `Unknown boss 9019 · <item>`. The ID stays, or two mobs with the same best item would look the same in the drop rates. The tooltip says why: `The game hides names in instances. GoldDigger asks again outside.`

## Result of the in-game check (2026-12-25, enUS, build 71619)

Two runs in Stormwind (13:19 and 14:48) and one in the Stormwind Stockade (14:58), out of combat.

- **All 192 unnamed mobs have a name**, and so have the two raid bosses. The ID that does not exist gave nothing. No secret text, no placeholder, no error.
- First run: 21 answered at once, exactly as many as the client's creature cache held, and none of those contradicts the cache. The other 173 gave nothing on the first ask and had their name on the second, about 21 seconds later. `TOOLTIP_DATA_UPDATE` came 173 times, so the answers arrive by themselves after one ask.
- Second run: all at once, with the same names.
- **Dungeon run: all 194 secret**, although the client had every one of these names. Only the ID that does not exist gave its plain nothing.

**So:** build as recommended. QuestieDB's names need not be kept in the book. "Nothing" on the first ask is the normal case, not a failure: the queue asks again seconds later, or on `TOOLTIP_DATA_UPDATE`. It never asks inside an instance: every answer there is secret. A mob first looted in a dungeon shows its name there only from the pre-built list, the book or QuestieDB; otherwise it has the label until the player is outside.

## In-game check (about 3 minutes)

With WowDataProbe 0.4.2 (wow-data repo): `/probe npc` asks the client for all 192 unnamed mobs, two raid bosses the user has no record of (11502, 12118) and an ID that does not exist (99999999), up to four times each. It saves each answer, how long it took and whether the character was in an instance.

1. `/reload`, then **in a city** `/probe npc`; wait for `NPC names done` (one to two minutes).
2. **Inside a dungeon**, `/probe npc` again.
3. `/reload`. The result is in the SavedVariables (`tools/probe_report.py --dumps`).

| Result of step 1 | Then |
| --- | --- |
| all or nearly all have names | build as recommended |
| only some | the same, plus QuestieDB's names kept in the book, marked as second-hand (a client's name replaces them) |
| none | the client only answers for mobs it has met: ask right after leaving the instance instead, checked with a mob looted minutes before |

If step 2 shows names, the queue may also ask inside instances.

Not covered by the check: another client language.

## When building

- Test-first: the queue as a pure `Core/Names.lua` (what to ask next, retries, the change of language), the smoke test with a fake tooltip (nil, then a name; secret; error).
- GLOSSARY: a term for the name book. SPEC line "Places and Loot from", CHANGELOG, TOC (one new file).
- Drop rates (16) get their names from the same `App.NameOf`, so neither ticket needs the other's code; both change `Main.lua` and `UI/SessionsView.lua`. Suggested order: 16 and 17 first, then this on top of that branch.

2026-12-31, Marco ticked the check on the in-game list as working (GoldDigger 0.25.0 installed): checks 1, 2 and 4: names without QuestieDB, `waiting` 0 and `hidden = 0` in a city, a pet's name stays out of the book.
