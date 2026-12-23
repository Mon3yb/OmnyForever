# 13: Dungeon Reset

**What to build:** Leaving a dungeon during a Session resets it after a countdown, when the switch "Auto reset instance" in the Session window is on (asked by the user, 2026-12-23; reworked the same day, see Comments).

**Blocked by:** 06, 09

**Status:** resolved

- [x] `Core/DungeonReset.lua` (pure, test-first): when to ask, the countdown, the game's answers, what the strip says.
- [x] Strip and switch in the Session window, normal and compact; the countdown's setting on the Session card, `/gd reset on|off|<seconds>`, a `/gd debug` line.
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

### 2026-12-23: from a setting to a switch

The first build had a setting `Off | Ask | Auto` in the tab. The user: farming alone it should simply be on, but in a group, on a normal run with a Session still running, it should not happen; so it belongs to the Session. Now one switch in the Session window, with a choice for playing alone (kept) and one per group (off at first). Ask is gone as a mode: the countdown has Keep. Also from the user: the name `Auto reset instance` ("Auto reset" could mean GoldDigger's own numbers), a countdown that can be set, and no reset after a death unless the player wants it (so it asks).

**In-game check**

1. Alone: into a dungeon, the switch appears; on; out: the countdown, "... has been reset". Once `Keep`, once walk back in.
2. The countdown at 0, 3 and 15 s (Session card, `/gd reset 3`).
3. Die inside, run back: nothing. Die inside, spirit healer: the question, no countdown.
4. In a group as leader: the switch is off, leaving does nothing. On: it counts down. Leave the group and join again: off. As a member: no switch.
5. Leave the group inside the dungeon after a normal run: nothing is reset on the way out.
6. Farming together, leave first: what does the game say, and is the dungeon new afterwards?
7. The compact bar: `R` and the strip, nothing overlapping. Long names (Stormwind Stockade) in both windows.
8. `/gd debug`: the line `Auto reset instance = ...` with the last answer.
