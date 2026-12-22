# 13: Dungeon Reset

**What to build:** Leaving a dungeon during a Session, the Session window asks whether to reset it, or resets it by itself after a countdown (asked by the user, 2026-12-23; design shown as a picture and approved the same day).

**Blocked by:** 06, 09

**Status:** resolved

- [x] `Core/DungeonReset.lua` (pure, test-first): when to ask, the countdown, the game's answers, what the strip says.
- [x] Strip in the Session window, normal and compact; the setting `Off | Ask | Auto` on the Session card, `/gd reset off|ask|auto`, a `/gd debug` line.
- [x] LockedOut 0.4.2: public `OmnyForever_LockedOut.FreeSlots()`; GoldDigger shows `3/5 free` when it runs.
- [x] GLOSSARY, SPEC, CHANGELOG, TOC 0.16.0.
- [ ] In-game check.

## Comments

### 2026-12-23: what is known about the reset on Forever

- **No click needed.** In game: `/run C_Timer.After(5,function() print("Test",type(ResetInstances)) ResetInstances() end)` outside gave "Stormwind Stockade has been reset." (`C_Timer.After` takes no client function as its callback, only a Lua one.) Blizzard's API documentation for Forever has no restriction on `ResetInstances`, but none on `Reload` either, which is blocked, so only the test settled it.
- **Everything at once.** The game's own question is "Do you really want to reset all of your instances?" (`CONFIRM_RESET_INSTANCES`). Whether an unsaved raid is reset too is not checked; the Module only reacts to dungeons.
- **Who.** The game's menu offers it outside instances, alone or to the group's leader (`UnitPopupResetInstancesButtonMixin`, Blizzard's UI code for Forever); the Module goes by the same.
- **Answers.** `INSTANCE_RESET_SUCCESS` "%s has been reset.", `INSTANCE_RESET_FAILED` "Cannot reset %s.  There are players still inside the instance.", `..._OFFLINE` "... There are players offline in your party.", `..._ZONING` "... There are players in your party attempting to zone into an instance.".
- **"Someone inside" is mostly wrong** (the user's experience): the reset usually goes through all the same. So the strip says `Someone inside, likely reset` and Auto does not try again. Offline and zoning are taken as refusals.
- **No time until the next Free Slot** at 0/5: LockedOut's timer is not exact enough (the user).

**Left out:** the number of runs per Session (offered, not asked for).

**In-game check**

1. Ask, solo: run into a dungeon and out: the strip, `Reset`, "... has been reset", gone after 5 s. The same with `Keep`.
2. Auto, solo: the countdown; once walk back in during it; once let it run out.
3. Die inside, run back as a ghost: no strip.
4. With a friend, as leader: leave first. What does the game say, and is the dungeon new afterwards? As a member: no strip.
5. The compact bar: the strip below it, nothing overlapping. Long names (Stormwind Stockade, The Temple of Atal'Hakkar) in both windows.
6. The setting on the Session card, with and without a Session.
7. `/gd debug`: the line `Dungeon Reset = ...` with the last answer.
