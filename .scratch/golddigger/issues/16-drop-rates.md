# 16: Drop rates per mob (fork)

**What to build:** For a mob, what its corpses held: per item how many were looted, and how many that is per 100 corpses **looted** (not killed: an empty corpse opens no loot window, so nobody counts it).

**Blocked by:** 15

**Status:** done (0.19.0, confirmed in game 2026-12-25 and 2026-12-31)

## Design

**Where:** page Sessions, `Loot from`. A click on a mob's row shows its drops in place of the list, with a way back on top:

```
< Loot from
Sandfury Shadowhunter             118 corpses   (names and numbers are examples)
looted alone, in all Sessions (22 in this one)
Mageweave Cloth            49     42 per 100
Runecloth                  42     36 per 100
Flask of Mojo              13     11 per 100
Mooncloth Bag               1     ~1 per 100     (dim)
```

**What it covers:** all saved Sessions and the current ones together; the chosen Session only as the count in brackets. One Session is too small: in the user's 40 saved Sessions 178 of 211 mobs have fewer than 10 corpses even when added up. A deleted Session takes its corpses with it.

**Small samples:** under 10 corpses no rate, only the count, and the line `Too few corpses for a rate`. Under 30 corpses, or an item found fewer than 5 times: `~` before the rate, and dim.

**Average, not chance:** Sessions hold how many of an item came from a mob, not from how many corpses, and cloth drops several at once, so it can be more than 100 per 100. From this version on the number of corpses an item was on is kept too (`drops` in a Source entry); the tooltip then says `On 31 of 75 corpses`.

**What would distort a rate** (checked in the code and in the user's saved Sessions):

| Loot | Recorded as | In the rate |
| --- | --- | --- |
| Origin hidden by the game | Source `hidden`, no NPC (none in the 40 Sessions) | no |
| Won by a roll | `roll`; in the mob's Source when it comes within 10 s of the window | no, see group |
| Group loot | the mob's Source, `group = true`: only what the player got, of corpses others may have looted first | only counts, no rate, in a part of its own: `In a group: 82 corpses` |
| Shares of money | `share`, or the player's part in the mob's Source | coins per corpse only for corpses looted alone |
| Skinning a corpse the player did not empty first | **wrongly the mob's**: leather, and one corpse too many (187 of 232 Rugged Leather in groups) | fixed: a window with nothing but leather (item class 7/6) is `gather`. In old Sessions leather is left out of the drops; their corpse counts can be a little high |
| Used up (disenchanted, opened) | taken out of the mob's Source | fixed: counted as dropped (`used` in the entry) |
| Left in the corpse | not at all | no: it is what was looted |

**Code:** `Core/Drops.lua` (pure: collects one mob over Sessions), `Core/Source.lua` and `Core/Session.lua` (`drops`, `used`, leather), `UI/SessionsView.lua`.

## Comments

**In-game check**

1. `/gd sessions`, a Zul'Farrak Session farmed alone, `Loot from`: a mob's row lights up under the mouse. Click it: corpses, items, `per 100`. `< Loot from` leads back.
2. A mob from a group Session (Blackrock Spire): `what you got`, counts without a rate, no leather.
3. Start a Session, loot a few mobs, click one: the tooltip of an item says `On 2 of 3 corpses`.
4. Skin a corpse someone else looted: it is listed as `(skinned)`, the mob's corpse count does not go up.

2026-12-25, user: the drop rates work in game. Since 0.19.1 they are written `42%` in place of `42 per 100`, at the user's wish.

2026-12-31, Marco ticked the check on the in-game list as working (GoldDigger 0.25.0 installed): a corpse someone else looted, then skinned, is listed as skinned and does not raise the mob's corpse count (step 4).
