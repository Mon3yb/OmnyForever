# GoldDigger

A **Module** of Omny Forever that shows what farming earns while it happens and how the account's gold changes over time.

## Language

**Session**:
A measurement the player starts, pauses and stops by hand while farming. It belongs to one character and runs as long as the player likes.
_Avoid_: Run, farm, timer, tracking

**Haul**:
What a **Session** earned: the money looted plus the **Item Value** of every item looted. Vendor sales, auctions, mail, trades, quest rewards and repairs are not part of it.
_Avoid_: Profit, income, earnings, loot

**Item Value**:
What one looted item is worth: its auction house price when it can be traded and a price is known, otherwise its vendor price; never less than its vendor price.
_Avoid_: Price, worth, market value

**Loot Burst**:
The Haul events of a **Session** that follow one another with no more than five seconds between them, such as looting a whole pull at once. The Session window shows the latest one, merged per item and sorted by value.
_Avoid_: Pull, batch, wave

**Rate**:
A **Session**'s **Haul** per hour of its running time. Paused time does not count.
_Avoid_: Gold per hour, GPH, speed

**Ledger**:
The gold each character of the account held on each day, and what follows from it: the account's total and its change over today, 7 days and 30 days. It records the real gold, whatever its source.
_Avoid_: History, log, statistics, long-term tracking

**Place**:
Where the character is during a **Session**: the map, the zone and the subzone. A Session keeps its running time per Place.
_Avoid_: Location, spot, area

**Away**:
The time a running **Session** stands still because the game flags the character as AFK. It is not part of the running time, and the **Rate** leaves it out.
_Avoid_: Idle, AFK time

**Source**:
What a **Session**'s loot came from: an NPC's corpse, an object in the world (an herb, a vein, a chest), a container opened from the bags, fishing, a corpse gathered again (skinned), a loot window whose origin the game hides (in instances), the player's share of money someone else in the group looted, or other. Kept per **Place**, solo or in a group, with how many were looted.
_Avoid_: Mob, node, origin
