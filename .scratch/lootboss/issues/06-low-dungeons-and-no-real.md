# 06: No Reminder in low dungeons, "No Real" final, the seed from the Boss Book

**What to build:** Three problems from play (2026-12-15). (1) A level 30 character running low dungeons gets the **Hint**, banner and **Alert** after every boss, although the **Real** comes only from bosses of level 52 and up: the **Reminder** may only come where a **Boss** can pay a Real at all (Boss, dungeon or player level, and what is unclear behind an adapter function, shown in `/lootboss debug`). (2) A Boss marked "No Real" (✗) still reminds again and again: find out why; a ✗ Boss gives no Hint, no banner, no Alert any more. (3) The **Seed** grows by the player's Boss Book (Real Status, NPC IDs, dungeon; no character names), deciding contradictory entries.

**Blocked by:** None

**Status:** resolved

- [x] **May Pay** (`BossBook:MayPay`, pure, test-first) and the Reminder skipping a Boss that may not pay; the levels from `Adapter/Game.lua` (`EliteLevel`, `DungeonLevels`, `PlayerLevel`); `/lootboss debug` and a `REMINDER` Log Line say why.
- [x] ✗ final: a ✗ Boss takes no Real, neither as the last kill nor from an NPC it learned (test-first).
- [x] The seed: 113 Bosses of 13 dungeons, contradictory entries decided (module SPEC, ## Findings (Boss Book, 2026-12-15)); a seeded Boss new to a book goes into its dungeon's route.
- [x] Docs (module SPEC, GLOSSARY, DEVELOPMENT, CURSEFORGE, CHANGELOG, PLAN in-game checks), minor version, tests green, `install.ps1`.

## Comments

Resolved 2026-12-16, v0.3.0.

- **Cause of (2):** the code never reminded for a ✗ Boss (`Reminder:Kill` checks the status, per account by encounter ID). What undid the ✗ was the crediting of a Real: a Real from an NPC no Boss knew fell back to the last unpaid kill, ✗ or not, and made it ✓; once a Boss had learned a wrong NPC that way, every Real from that corpse made it ✓ again. Seen in the Boss Book: Hearthsinger Forresten (marked ✗ on an earlier screenshot) was ✓ with NPC 11143, the corpse of Postmaster Malown. From then on it reminded every run. The other reminders in low dungeons were first kills of ? Bosses (each until marked), now (1).
- **Cause of (1):** the Reminder knew no levels: every ? Boss reminded. Now **May Pay**: ✓ yes, ✗ no, ? yes in a dungeon with a ✓ Boss, else the first level known (Boss Level, the dungeon's lowest level, the player's level) against 52; none known: yes.
- **Decisions:**
  - ✗ is final: a Real from the NPC of a ✗ Boss goes to no Boss (not to the last kill: the corpse is that Boss's, or a wrong one, as Hearthsinger's). The fallback to the last kill passes ✗ Bosses over. A wrong ✗ needs a click (the pill) to be undone; GLOSSARY and SPEC changed (before: "a Real from it makes it yes again").
  - The Boss Level is the highest elite level among the player's, the focus's and the group's targets during the fight (no boss units in Forever dungeons). An add can be lower than the boss, so a dungeon with a ✓ Boss decides before any level.
  - The dungeon's level is the dungeon finder's lowest level (Zul'Farrak 44, so no Real; the highest, 54, would let it remind). Whether Forever gives an LFG dungeon ID in `GetInstanceInfo` is open: `/lootboss debug` shows "dungeon level ?" then.
  - "??" (`-1`) is at least 10 levels above the player: above 52 only for a player of 42 and up (or of unknown level); for a lower one it says nothing and the next level decides (review).
  - The player's level only decides when nothing else is known. Whether a low character carried through a Real dungeon gets a Real is open; there its ✓ Bosses remind.
  - Seed: the player's ✗ for the nine Blackrock Depths Bosses the first Export left open are seeded ✗; dungeons with only ✗ Bosses are seeded too. Vectus / Marduk Blackpool seeded with the Classic NPC IDs (swapped in the book), Hearthsinger Forresten seeded ✗ with NPC 11143 (✓ in the book from Postmaster Malown's corpse), so Malown's Real goes to no Boss rather than to the last unpaid kill (review). Ezra Grimm (NPC 11058, Fras Siabi in Classic) kept as it is. Blackrock Spire in route order Lower, then Upper.
  - The player's own book is not changed by the seed (never overwriting): Hearthsinger stays ✓ there until clicked ✗; the swapped Scholomance NPCs stay (both pay, they are killed together).
  - The smoke test runs on the seed of v0.2.6 (a subset of the full one), so its boss list stays two dungeons long; the seed itself is tested in `boss_book_spec.lua`.
  - Review: the reason a kill does not remind is decided in one place, `Reminder:Silence` (Kill and `/lootboss debug`); the debug line shows all three levels read, also the ones that did not decide.
- **Open points:** the Minimap tooltip still lists ? Bosses of a low dungeon as open; the Real fallback still ignores the NPCs a Boss knows (ticket 05); other corpses without an encounter (like Postmaster Malown's) still give their Real to the last unpaid kill.
