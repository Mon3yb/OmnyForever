# DingDong: Reminders on the real profession cooldown

Status: ready-for-human (in game 2026-12-25 and 2026-12-31: all but a transmute or Mooncloth, which was skipped)

Terms: DingDong GLOSSARY. New here: **Timer** (what the Cooldown Rhythm counts: hours after Done, or a profession cooldown of the game).

## Problem

"Cooldown" in the editor counts hours from the moment Done was clicked. The template says 48 h "Transmute, Mooncloth, Salt Shaker...", which fits none of them. DingDong should know when a cooldown is really ready, on every character, without a click.

## Findings

Sources: **[db2]** client tables of build 1.60.1.71619; **[docs]** Blizzard's API docs for Forever; **[ui]** Blizzard's own UI code, `forever` branch; **[saved]** the user's SavedVariables; **[addon]** Profession Cooldown Tracker Forever 1.36, installed by the user. An [addon] line is what its code does or says, not something checked here.

### Which cooldowns exist [db2]

| Cooldown | Recipe or item | Lasts | Shared |
|---|---|---|---|
| Transmute | Arcanite 17187, Legionite 1317279 | 47 h | category 310: any of these locks them all |
| | eight elemental ones, 17559 to 17566 | 23 h | same |
| | Refined Scale of Onyxia 22430 | 2 h | same |
| | Elemental Fire 25146 | 10 min | same |
| Transmute: Iron to Gold | 11479 | 1 h | no |
| Transmute: Mithril to Truesilver | 11480 | 1 h | no |
| Mooncloth | 18560 | 95 h | no |
| Salt Shaker | item 15846 (spell 19566) | 71 h | no; it sits on the item |
| Dedicated Study | spell 1225469, belongs to no profession; +1 in the lowest tradeskill | 23 h | no |

- Each is an hour short of the full day count. [saved] confirms one: a real Salt Shaker cooldown with a duration of 255600 s = 71 h.
- Left out on purpose: things you use rather than craft with (transporters 4 h, dragonlings 1 h, Snowmaster 9000 23 h, the camping items 1 h) and the mage's Study 1302508 (1 h).
- The server can change a duration without the tables showing it, so the table only says what to look at. The time always comes from the client.

### Reading the time left

| | Recipes | Salt Shaker |
|---|---|---|
| Call | `C_Spell.GetSpellCooldown(id)` gives `startTime`, `duration` [docs]. `C_TradeSkillUI.GetRecipeCooldown(id)` gives seconds left, day flag, charges, max charges, or nothing when ready [ui] | `C_Container.GetItemCooldown(15846)` gives start, duration, enable [docs] |
| Secret values | the first one yes, in combat, boss fights and PvP matches [docs]; the second one is undocumented | no such flag [docs] |
| Time base | the first counts in `GetTime()`, so ready = `GetServerTime() + start + duration - GetTime()`; the second is already "seconds left" [ui] | same as the first |
| Without the profession window | the tracker reads `GetSpellCooldown` this way [addon]; for a recipe **not confirmed** | yes [saved] |
| Right after login | **not confirmed** | reads 0 until the server has sent it, says the tracker's author [addon] |

- After a long time the start can lie in the future by 2^32 ms; the tracker corrects for it [addon].
- `C_SpellBook.IsSpellKnown(id)` tells whether a character knows a spell [docs]. For profession recipes **not confirmed**.
- `GetItemCooldown`, `GetSpellCooldown` and `IsPlayerSpell` as globals do not exist on Forever.

### Noticing that it was used

`SPELL_UPDATE_COOLDOWN` (payload: spellID, baseSpellID, category, startRecoveryCategory, itemID, all optional) and `BAG_UPDATE_COOLDOWN` [docs]. Neither has to name the right spell: they only say "read again", and **a ready time that jumps ahead means it was used**. `UNIT_SPELLCAST_SUCCEEDED` is no help by itself, as the new cooldown is not readable yet at that moment (warcraft.wiki.gg).

### Who has one

The tracker looked at eight characters and saved a Salt Shaker on one, Dedicated Study on another, and no transmute or Mooncloth. That is no proof that nobody knows one, because its way of asking is the unconfirmed one above.

### Overlap

The user already runs Profession Cooldown Tracker Forever: a window with every character's cooldowns. It shows them; it does not remind. DingDong would add the Announcement, the sound, Later and the Conditions, and would not copy the window.

## Design (recommended)

**1. No new Rhythm: "Cooldown" gets a Timer to choose.** Its second row becomes a dropdown: *Any profession cooldown*, one of those found, or *Hours after Done*.
Automatic Reminders for every cooldown were rejected: a new account starts without Reminders on purpose, and one per cooldown and character is the noise the user does not want. *Any* covers all of them in one Reminder.
*Any* means Transmute, Mooncloth and Salt Shaker. The two 1 h transmutes and Dedicated Study can be chosen by name only.

**2. The template "Cooldown ready" becomes "Profession cooldown ready"**: Any, all characters, Toast, in the open world.

**3. Other characters.** The ready time is saved per character and shown everywhere: "Salt Shaker: Tobin". The switch "Counts for" keeps its place: *Account* = the cooldowns of all my characters, *Character* = only those of the one I am on. A character has to log in once with DingDong before it is known.

**4. Using the cooldown is Done.** (The part on clicking Done was dropped in 0.2.1, see Comments.) The new ready time ends the Announcement by itself, without a chat line. Clicking Done also works and means "not this time": quiet until that cooldown has been used and is ready again. Another character's cooldown that gets ready later still shows.

**5. When something cannot be read, the saved time stands.**
- Nothing readable (combat, secret, no answer): keep counting to the saved time, read again later. A failed read never means "ready".
- A read that is earlier than the saved time is not believed: a cooldown does not get shorter. This covers the 0 after login.
- Without a saved time, "ready" is believed from 15 s after login on.
- A cooldown under 1 h (Elemental Fire) is ignored, or it would announce "Transmute ready" ten minutes later.
- Recipe unlearned, or Salt Shaker in neither bags nor bank: that entry is not Due any more. It comes back if the character has it again.
- Nothing found yet: the Reminder says so instead of staying silent.

**6. Existing Reminders stay as they are.** A Reminder without a Timer is "Hours after Done"; nothing is converted. The two 72 h Salt Shaker Reminders can be switched by hand in the dropdown.
Saved as an extra field `timer` on the existing `every = "after"`. If an upstream update replaces the fork's build, the Reminder falls back to its hours. A new `every` value would turn into "every day" there.

## Mockup

```
When                                                     Done
+---------------------------------------------------+    +------------------------------------+
| Every day | Weekdays |[Cooldown]| Every visit | Once|    | Using it, or a click               |
|                                                   |    | Counts for   [Account] Character   |
| Timer  [ Any profession cooldown            v ]   |    | Salt Shaker on Tobin: Mon 10:02    |
| Next: Salt Shaker on Tobin, in 2 d 19 h           |    |                        [Mark done] |
+---------------------------------------------------+    +------------------------------------+
           | Any profession cooldown         |
           | Transmute                       |   only what your characters have
           | Salt Shaker                     |
           | Dedicated Study                 |
           | Hours after Done                |   the row is then "Due again [72] hours after it was done"
           +---------------------------------+

The sentence:   When a profession cooldown is ready on any character, in: Open world.

The list:       (icon) Profession cooldown ready        The Toast:  +------------------------------------+
                       in 2 d 19 h                                  | (icon) Profession cooldown ready   |
                                                                    |        Salt Shaker: Tobin          |
To do here:     Profession cooldown ready                           |        Transmute: Maren            |
                Salt Shaker: Tobin, Transmute: Maren                | Click: done    Right-click: later  |
                                                                    +------------------------------------+
Nothing found:  Next: none found yet. Log in on the character that has one.
```

No new tooltip lines and no chat messages. The Reminder's own text, if there is one, stands above the names. More than two ready: "and 2 more".

## Probe plan

WowDataProbe 0.4.2 is installed. The macros write into its recording. Do not open the profession window before the reads.

Macro **Salt**:

    /run local s,d,e=C_Container.GetItemCooldown(15846) SlashCmdList.FOREVERPROBE(("mark salt start=%s dur=%s on=%s t=%s srv=%s"):format(tostring(s),tostring(d),tostring(e),GetTime(),GetServerTime()))

Macro **Spell** (sets N, run it before Recipe):

    /run N=1225469 local i=C_Spell.GetSpellCooldown(N) or {} SlashCmdList.FOREVERPROBE(("mark spell %s start=%s dur=%s t=%s srv=%s"):format(N,tostring(i.startTime),tostring(i.duration),GetTime(),GetServerTime()))

Macro **Recipe**:

    /run SlashCmdList.FOREVERPROBE(("mark recipe %s cd=%s known=%s"):format(N,tostring((C_TradeSkillUI.GetRecipeCooldown(N))),tostring((C_SpellBook.IsSpellKnown(N)))))

**A. The character with the Salt Shaker, now, 2 minutes.** Settles the read after login, and whether a recipe counts as "known" without the window.
1. Log in (a real login, no reload). At once: `/probe start salt`, then macro Salt.
2. About 20 s later: macro Salt again.
3. `/run N=2152` (Light Armor Kit, a recipe it knows), macro Recipe.
4. `/probe stop`, `/reload`.

**B. A character with a transmute or Mooncloth, if there is one.** The only way to confirm recipes.
1. In macro Spell change N to the recipe: 17187 Arcanite, 18560 Mooncloth.
2. Log in, `/probe start recipe`, `/probe event SPELL_UPDATE_COOLDOWN`, macros Spell and Recipe.
3. Craft it, then both macros again at once and 5 s later.
4. Log out and in, `/probe start recipe2`, both macros. `/probe event SPELL_UPDATE_COOLDOWN` (switches it off again), `/probe stop`, `/reload`.

**B2. Instead of B, if nobody has one:** the same steps with Dedicated Study (N=1225469), next time it is used anyway. It shows how a spell reads, not a recipe.

**C. The Salt Shaker's use**, once it is ready: part of the in-game check of the finished build.

## Build notes (after the OK)

- `Core/Cooldowns.lua` (new, pure, tested): the table above, merging a read into the saved time, who is ready. `Due.lua`, `Book.lua` and `Text.lua` take the Timer; `Adapter/Game.lua` reads the client; the Editor gets the dropdown.
- Saved in `DingDongDB.cooldowns[character][key] = { readyAt, gone }`, server time.
- Due when `readyAt <= now` and `readyAt > doneAt`. A ready time that moves by less than 60 s is the same one.
- Duplicate (feature/dingdong-duplicate) has to copy `timer`.
- Branch `feature/dingdong-cooldowns` on fork `master`, separate from `feature/dingdong-duplicate` (the user's choice).
- Tests, GLOSSARY, spec, docs/SPEC.md, README, CHANGELOG, version.

## Comments

2026-12-25: the user approved the design ("Design is OK") and wants the branch separate from the Duplicate one ("No, separate"). Built and tested against a simulated client. The probe was not recorded by then, so the code allows for either answer:

- A 0 or "not there" in the first 15 s after a login or loading screen is not believed.
- A recipe counts as known through the spellbook, or else through `C_TradeSkillUI.GetRecipeInfo(id).learned`. In the second case a closed window does not mean "unlearned".
- The time comes from `C_Spell.GetSpellCooldown`, or else from `GetRecipeCooldown`.
- `/ding debug` prints what the client answers for each cooldown next to the saved time, which also answers the probe's part A.

Merging with `feature/dingdong-duplicate`: its `Book.Duplicate` copies a Reminder through `reminder()`, which keeps `timer`, so nothing to add there. Both change the TOC version, CHANGELOG, GLOSSARY, spec and tests.

### In-game check

1. The character with the Salt Shaker, a real login. `/ding debug` at once and again after 20 s: "cooldown Salt Shaker" shows the time left, and the saved day and hour are right.
2. `/ding`, + New Reminder, "Profession cooldown ready": the card says "Next: Salt Shaker on ..., in ...". Look whether the texts fit. Preview shows the Toast with the name.
3. Another character: the Reminder counts down there as well.
4. In one of the old 72 h Reminders choose Timer: Salt Shaker.
5. Once it is ready: the Toast comes; use the Salt Shaker, and it goes away by itself within a few seconds.
6. Open: a transmute or Mooncloth, on a character that knows one.

2026-12-25, after the first round in game: the user wants a chosen cooldown to bring its name and the icon of what it makes, with a question and a preview when the name is not a default one. Built in 0.2.1; an own icon is asked about as well. Dedicated Study makes no item and has its spell's icon.

2026-12-25: Done by hand is gone for profession cooldowns (0.2.1). The user: "removing it is better. The player can turn it off if he does not want the reminder anymore"; "Skip" could be read as "until the cooldown would be up again" or "until the next login". So a click on a Toast or a Note's button puts it away, there is no Mark done in the editor, and an older `doneAt` is ignored.

2026-12-25: the user: "There is no "general cooldown" option which might confuse a player". After a mockup and their yes, 0.2.4 has a switch below Cooldown: Profession cooldown (with the menu of cooldowns) or Own timer (the hours). Cooldown starts on Own timer, 24 h. To and fro keeps the hours (saved) and the cooldown (until a reload), and leaves name and icon alone. "+ New Reminder" offers Own timer as well.

2026-12-31, Marco ticked the check on the in-game list as working (DingDong 0.2.5 installed): the ready Salt Shaker has a row of its own in To do here, and row and Toast go away within a few seconds after its use (step 5).
