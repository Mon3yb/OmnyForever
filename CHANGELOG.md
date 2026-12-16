# Omny Forever

## Unreleased

- **SnackBar 0.1.0** (new, `/snack`): your consumables on one Bar. Pick them in its tab from your bags, from a list of about 200 common consumables (flasks, elixirs, potions, food, weapon oils, stones and poisons, scrolls, the items Forever added, and your other characters' Snacks: no need to own one, it shows 0), or by item ID, name or link (`/snack add` and shift-click); the Bar shows how many of each you carry and how long its buff has left. Two Layouts: **One Bar** (count and time on each icon) or **Stacked** (the counts at the bottom, a bar of timers on top), horizontal or vertical, with an Anchor (the side that stays put when Snacks come and go: left, center or right; top or bottom), with icon size, spacing, scale, low-count and running-out warnings, a background, Hide empty, Highlight missing Buffs (a Snack known to give a buff that is not running is marked red), a click on an icon to use it, and the item tooltip when you hover a Snack in the list. Scrolls and elixirs that don't stack with a class Buff of their stat (Stamina with Fortitude, Intellect with Arcane Intellect, Spirit with Divine Spirit) are marked "class" when that Buff is on you and "ask" when a class that casts it is in your group; those that don't stack with each other (one 2% crit elixir, Juju Power over Grizzly, Strength/Agility scrolls with elixirs, one attack power drink) are marked "other" (Show what doesn't stack). Optional **Presets**: a menu of class > spec > Raid / Dungeon that starts a new Setup with the consumables Icy Veins' WoW Forever guides recommend (`/snack preset <class> <spec> [dungeon]`). Food is learned: the first new buff after eating ("Well Fed") is remembered as its buff, and from then on eating it counts down the 10 seconds you have to keep eating for the buff ("eat 7"). **Setups**: several sets of Snacks per character, each with its own Layout, shown by Conditions as in BetaCarrot (Ignore / Is / Is not: instance type, group, resting, equipment set, place), in an order of priority, with a Default Setup and Pin (`/snack use <Setup>|auto`). In combat the game may hide your buffs: running timers keep counting and a potion used meanwhile shows an estimate ("~"). New and untested in game.

- **BetaCarrot 2.4.1**: putting on a set with the Blizzard Equipment Manager no longer leaves half a set. BetaCarrot waits until the set has finished and then adopts all of it into Open World (or keeps it by hand where another Situation decides the slot); before, items it had once swapped itself were not recognised as the player's and got swapped back to the previous set.

- **GoldDigger 0.11.1**: Sources in instances and groups: loot from a loot window whose origin the game hides (in instances the client keeps it secret) is "hidden" instead of "other", and the share of money someone else in the group looted is "share". A continent map (which the client gives in some instances) is no longer taken as a Place's map, and a Place without a map ID is the same as one with it when zone and subzone match, so a raid no longer splits into several Places of the same name.

- **GoldDigger 0.11.0**: a Session now also keeps where and from what its Haul came, for comparing farm spots: its running time per Place (map, zone, subzone), its loot and money per Source (an NPC's corpse, an object such as a vein or herb, a container, fishing, a skinned corpse) per Place, solo or in a group, and how many of each were looted. Time flagged AFK no longer counts: the clock stands while Away and the Away time is kept on its own. Nothing new in the tab yet; `/gd debug` shows the Place, the Places, the Away time and the Sources. Little tested in game: please report what looks wrong.

## v0.9.0-beta3

A new Module, DustBuster, and a reworked GoldDigger. Both are little tested in game: please report what looks wrong.

- **GoldDigger 0.10.0**: a new look. The tab shows the running Session as a card (Rate, time, Haul, items, a bar of money / vendor / auction value) and the saved Sessions as a table that opens to each Session's items. The Ledger shows its last 30 days. The Session window has a loot ticker and a one-line compact mode (right-click its title bar or `/gd compact`). The ticker shows your last loot burst (everything looted within a few seconds, such as a whole pull) merged per item and sorted by value, the 3 most valuable on top and "+N more" for the rest, so a good drop no longer scrolls away behind the trash.
- **DustBuster 0.5.1** (new, `/dust`): disenchant, vendor or auction house? Every green, blue and epic armor and weapon gets a Verdict in its tooltip and a Badge on its icon in the bags ("DE", "V", "AH", "?"), priced from Auctionator's last scan minus the 5 % cut. A character who cannot disenchant an item sees Verdicts only on items that are not bound, naming the Enchanter of the account who can. Every Disenchant is logged with its Gain over the vendor price (Session, today, total), and your own measured rates replace the default table per item level band once you have enough Disenchants.
- **LockedOut 0.4.0**: an Entry frees its slot 60 minutes after you last **left** it, not after you entered it (the game refused a sixth run although the first had been entered 61 minutes before). The instance you stand in shows "free 60:00 after leaving". An instance a crashed session ended in counts as left when you are next seen outside. The game's refusals are kept with the count at that moment and when it let you in again (`/lo debug`); a refusal below 5/5 is said in chat once.

## v0.9.0-beta2

Two new Modules. Both are new and little tested in game: please report what counts wrong.

- **LockedOut 0.3.0** (new, `/lo`): counts the new instances a character entered this hour against the Limit of 5. The Minimap Button tooltip shows the count and when the next Free Slot comes, a chat line warns at 4/5 and 5/5, and its tab lists the Entries and your other characters, with Remove and Add Entry to correct the count. The game hides which copy of an instance you are in, so LockedOut goes by the dungeon, the reset message and the time away; where in doubt it counts.
- **GoldDigger 0.5.1** (new, `/gd`): a Session you start, pause and stop by hand, with a small window for its running time, Haul and Rate per hour. The Haul is the looted money plus every looted item at its auction house price (with Auctionator, for items that can be traded) or its vendor price. Stopped Sessions are saved and listed in its tab. The Ledger records each character's gold per day and shows the account's total and its change over today, 7 and 30 days.

## v0.9.0-beta1

First public release, as a beta.

- **Core 0.3.1**: the Hub (`/omny`), the Minimap Button, the Overview.
- **BetaCarrot 2.4.0**: gear per Situation, Situations built from Conditions, Presets, the Zone List, Hand Override.
- **NeedyGreedy 0.1.2**: the Board during a roll, History and Stats.
- **LootBoss 0.2.6**: the Reminder for the daily Real, the Boss Book (Blackrock Depths and Stratholme known from the start), "Collect data" (off by default).
- **UwUnravelator 0.2.1**: Reagents and their auction house cost for a Crafted Item (needs AtlasLootClassic and Auctionator).
- **Arcade 0.1.2** (experimental): the Class Duel against other players or the Bot.
