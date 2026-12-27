# GoldDigger

A **Module** of Omny Forever that shows what farming earns while it happens and how the account's gold changes over time.

## Language

**Session**:
A measurement the player starts, pauses and stops by hand while farming (or that **Auto-start** begins and ends). It belongs to one character and runs as long as the player likes.
_Avoid_: Run, farm, timer, tracking

**Haul**:
What a **Session** earned: the money looted plus the **Item Value** of every item looted. Vendor sales, auctions, mail, trades, quest rewards and repairs are not part of it. With the option on, an item **Left in the corpse** counts as looted.
_Avoid_: Profit, income, earnings, loot

**Left in the corpse**:
An item InstaYoink left behind on purpose (its Never Yoink list, its BoP rule) that is still in its slot in a dungeon boss's corpse when the loot window closes. The game mails what stays in a boss's corpse (what stays in a rare or another mob is not mailed, so it never counts), and taking it from the mail is no loot, so with the option "Count loot left in a boss" (off at first) it counts as looted at that moment: in the **Haul**, for its **Source**, **Place** and **Drop Rate**. Only alone, in a running **Session**, for a corpse the game names, and once per corpse: opened again or taken by hand later, it is not counted twice. Not an item left for the Master Looter, for full bags or by a slot that lags.
_Avoid_: Mailed loot (counted before any mail), skipped, Left Behind (InstaYoink's word for every slot it does not loot)

**Used up**:
A looted item the player turned into other loot: disenchanted, or a clam, lockbox or satchel opened from the bags. What came out of it is looted and counted, so the item itself counts 0 in the **Haul** (one per loot window), as long as the **Session** runs and holds it. It stays among the Session's items, marked DE or Opened, with what it was worth.
_Avoid_: Destroyed, spent, converted

**Item Value**:
What one looted item is worth: its auction house price when it can be traded and a price is known, otherwise its vendor price; never less than its vendor price. Fixed when looted, until the Session is **Repriced**. An **Item Exception** goes first.
_Avoid_: Price, worth, market value

**Item Exception**:
What the player decided for one item, per account: **ignored** (still looted, worth nothing) or always its vendor price. It holds for loot from then on, at once for running and paused **Sessions** and for the **Hoard** and **Net Worth** (from that day on, past days stay), and for saved Sessions when they are **Repriced**. It changes no item count and no **Drop Rate**.
_Avoid_: Blacklist, filter, junk list

**Lone Listing**:
An auction house price that is not the market: Auctionator's last price more than five times the lowest price of every earlier day it remembers, with at most five items listed that day (a single Scroll of Spirit III at 39g after days at 2s). The **Item Value** then uses the item's usual price instead.
_Avoid_: Outlier, spike, troll price

**Reprice**:
To value a saved **Session**'s items again at today's auction house and vendor prices, one Session or all of them. Its Haul and Rate follow; its looted money stays.
_Avoid_: Revalue, refresh, update prices

**Loot Burst**:
The Haul events of a **Session** that follow one another with no more than five seconds between them, such as looting a whole pull at once. The Session window shows the latest one, merged per item and sorted by value.
_Avoid_: Pull, batch, wave

**Rate**:
A **Session**'s **Haul** per hour of its running time. Paused time does not count.
_Avoid_: Gold per hour, GPH, speed

**Farm**:
What a **Session** farmed: the zone or dungeon its loot fell in, alone or in a group. Where the Session was started does not matter. A Session of several dungeons belongs to each of them with its part. When it kept no **Places** the Farm is guessed from its loot, and the player can always put it right. Its **usual Rate** is that of all its Sessions together, without **Luck**.
_Avoid_: Spot, route, zone (when the Farm is meant)

**Luck**:
Single items worth a set amount and more (10g at first) in a **Haul**. They count in the Haul and the **Rate** of their Session, but not in a **Farm**'s usual Rate.
_Avoid_: Jackpot, outlier

**Run**:
One time through a dungeon, counted by how often its bosses were looted during a **Session**. Only known for dungeons whose bosses GoldDigger knows.
_Avoid_: Clear, lap (and never for a Session or a **Visit**)

**Ledger**:
The gold each character of the account held on each day, and what follows from it: the account's total on each day and how it changed. It records the real gold, whatever its source. The Dashboard shows it day by day, with the worth of the **Hoard** on top.
_Avoid_: History, log, statistics, long-term tracking

**Hoard**:
What the account's characters hold in their bags, their banks and their mail right now, the three kept apart, each item at its **Item Value** of today (a soulbound item at its vendor price). Bank and mail count as of the character's last visit; auctions and worn equipment are not part of it. Its worth is kept per character and day, as the **Ledger** keeps the gold. The tab calls it **Stock**.
_Avoid_: Inventory, investment, assets

**Net Worth**:
The **Ledger**'s total gold plus the **Hoard**.
_Avoid_: Wealth, balance

**Place**:
Where the character is during a **Session**: the map, the zone and the subzone (an instance is one Place). A Session keeps its running time per Place, and the tab shows the **Haul** and **Rate** each Place made.
_Avoid_: Location, spot, area

**Away**:
The time a running **Session** stands still because the game flags the character as AFK. It is not part of the running time, and the **Rate** leaves it out.
_Avoid_: Idle, AFK time

**Auto-start**:
Two options, both off unless turned on: with no **Session**, the first loot, or entering a dungeon, starts one by itself. It stops and is saved after some minutes without loot (Auto-stop), its time ending at the last loot. With the option for dungeons on it never stops during a **Visit**, and ends when the character left at the earliest.
_Avoid_: Auto session, auto-track

**Visit**:
A character's time in one dungeon for **Auto-start**: from entering it, through death and the ghost run, until the character is alive outside. A Session the player stops during a visit is followed by no other until the next one. Raids and battlegrounds are none.
_Avoid_: Run, instance, stay

**Source**:
What a **Session**'s loot came from: an NPC's corpse, an object in the world (an herb, a vein, a chest), a container opened from the bags, fishing, a corpse gathered again (skinned), a loot window whose origin the game hides (in instances), the player's share of money someone else in the group looted, an item won by a roll in a group (rolled on, then received without a loot window of the player's own), or other. Kept per **Place**, solo or in a group, with how many were looted. The tab calls it "Loot from" ("source" there already means the price source, AH or Vendor).
_Avoid_: Mob, node, origin

**Name Book**:
What NPCs are called, by their ID, for **Sources** the client hid the name of (inside an instance it hides every name). It is what the account keeps: names of NPCs targeted, moused over or looted, and the client's answers when GoldDigger asks for the looted ones outside. Never a name a player gave a pet.
_Avoid_: Mob database, NPC cache

**Drop Rate**:
How many of an item a mob's corpses held, in percent of the corpses the player looted while alone, over all **Sessions** of the account. Per corpse looted, not per kill (an empty corpse cannot be looted), and an average, not a chance (one corpse can hold several, so it can be over 100%). Corpses looted in a group have counts but no rate: others loot too, and items are rolled for. Asked the other way round, an item has the mobs that dropped it, each with its count and Drop Rate; InstaYoink's lists show them as Dropped by (the public `OmnyForever_GoldDigger.DroppedBy`).
_Avoid_: Drop chance, kills

**Limit row**:
What the Session window shows of LockedOut's hourly **Limit** from a **Session**'s first dungeon on, inside and outside, until the Session ends: how many new instances the character entered this hour ("Instances 3/5") and when the next **Free Slot** comes ("next free in 12:34"). Limit and Free Slot are LockedOut's words (its GLOSSARY); without LockedOut there is no row.
_Avoid_: Lockout, instance counter, ID display

**Dungeon Reset**:
Resetting the dungeon the character just left, so that the next visit is a new one: after a countdown in the Session window, or on a click. It happens only while a **Session** runs, for a living character that is alone or leads its group, and with the switch "Auto reset instance" on. The switch has one choice for playing alone, which stays, and one for the current group, off at first and forgotten when the group is left. After a death the player is asked instead. The game resets all of the player's instances at once.
_Avoid_: Auto reset (could mean the Session's numbers), lockout reset
