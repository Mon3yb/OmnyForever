# CurseForge project page

**Name:** Omny Forever
**Summary (one line):** A suite of small AddOns for WoW Forever in one Hub: gear per Situation, roll overview, daily Real reminder, crafting costs, an instance limit counter, a gold farming tracker, a disenchant advisor, a consumables bar, fast looting with a loot feed, a loot rules watcher, your own reminders and a card duel.
**Category:** Bags & Inventory / Miscellaneous. **License:** MIT. **Game version:** WoW Forever.
**Relations:** AtlasLootClassic and Auctionator as *optional dependency* (UwUnravelator needs both; GoldDigger, DustBuster and InstaYoink use Auctionator's prices when it is there, SnackBar its shopping lists; DingDong notices its scans); Questie as *optional dependency* (GoldDigger takes the name of a mob from its database where the game has not given one yet); Syndicator as *optional dependency* (GoldDigger's Hoard and SnackBar's shopping for other characters read bags, banks and mail from it).

## Description

**Omny Forever** is one Core and twelve Modules for WoW Forever. Everything lives in one window, the **Hub**: type `/omny` or click the Minimap Button. Each Module is its own AddOn folder, so you can switch off what you do not need.

### BetaCarrot (`/carrot`)
Equips the right gear for the Situation you are in. Carrot on a Stick while Mounted, fishing gear while a pole is in your hand, gathering gear when you mouse over ore, herbs or a skinnable corpse, and sets for Battlegrounds, Raids and Dungeons. Every Situation is built from Conditions you can edit, and you can add your own. Outside a Situation your gear is your own: BetaCarrot keeps a Baseline, what you wear in each slot when no Situation decides it, puts it back when a Situation ends and shows it in its tab. Sets you put on with the Blizzard Equipment Manager stay whole.

### NeedyGreedy (`/ng`)
Shows who picked Need, Greed or Pass for each Drop your group rolls on. The Board opens by itself during a roll; players who could not roll show as No Roll once a Drop is finished, and finished Drops go into a History with Stats per player: how many Wins would be their fair share, and how far above or below it they are. Its look (size, background, strata, compact cards) is yours to set. Optional Roll effects: a flying item and a candle when you hit the jackpot or lose 99 to 100.

### LootBoss (`/lootboss`)
Reminds you to loot the daily Tarnished Undermine Real after a dungeon boss kill, before you run on. It learns which bosses pay a Real and shows which of them paid you today. In dungeons too low for a Real, and for a boss you marked "No Real", it stays quiet.

### UwUnravelator (`/uwu`)
Unravels a Crafted Item into its Reagents and shows what they cost at the auction house. Needs AtlasLootClassic and Auctionator; without them this Module simply does not load.

### LockedOut (`/lo`)
Counts the new instances you entered this hour against the Limit of 5, so you know before the game refuses you at the portal. The Minimap Button tooltip shows "Instances 3/5, next free in 12:34", a chat line warns at 4/5 and 5/5, and its tab lists every Entry, your other characters and lets you correct the count by hand.

### GoldDigger (`/gd`)
Measures what farming earns. Start a Session and a small window shows its running time, its Haul (looted money plus looted items at their auction house price if Auctionator knows one, else at their vendor price) and its Rate per hour. Stopped Sessions are saved and read as farms, by the dungeon or zone their loot fell in, alone or in a group, so you see what each farm usually pays per hour (lucky finds left out). They can be repriced at today's prices, and each one shows where (Places) and from what (mobs, nodes, chests, fishing, won rolls) its Haul came; mobs looted in dungeons are named too, and a click on a mob shows its drop rates. Optional Auto-start begins a Session with your first loot or when you enter a dungeon; time flagged AFK does not count. Its Dashboard shows your Net Worth day by day: the gold of all your characters plus the Stock, what their bags, banks and mail are worth at today's prices, item by item (needs Syndicator).

### DustBuster (`/dust`)
Disenchant, vendor or auction house? Every green, blue and epic armor and weapon gets a Verdict in its tooltip and a small Badge on its icon in your bags ("DE", "V", "AH"), priced from Auctionator's last scan minus the auction house cut. The tooltip compares the three as bars, and the auction house wins only when it earns more than the deposit you lose if the item doesn't sell (how careful is a setting). On a character who cannot disenchant, an unbound item names the Enchanter of your account who can, and a bound one shows its vendor price; an Enchanter whose skill is still too low sees the Disenchant Value and the skill needed. Every Disenchant is logged with what it gained over the vendor price, and your own measured chances replace the default table once you have enough Disenchants.

### SnackBar (`/snack`)
Your consumables on one Bar: how many you carry and how long their buffs last. Pick them from your bags, from about 200 common consumables (no need to own one) or by item ID, name or link, or switch on Everything in my bags: the Bar then shows every consumable you carry, nothing to pick; click the ones you don't want to cross them out. One Bar or Stacked, horizontal or vertical; Setups with Conditions (instance type, group, resting, equipment set, place) switch the Bar by themselves, and optional Presets per class and spec start one for you. Food knows its buff ("Well Fed"), Forever's food out of the box, and counts down the seconds you still have to eat; scrolls and elixirs that don't stack with a class buff or another consumable on you are greyed out (Forever's stacking rules), and a click on an icon uses it; Hide used keeps a consumable off the Bar while its buff runs and brings it back when it runs out. Weapon Snacks (sharpening stones, oils, poisons) count down the enchant on your weapon, and a click puts them on the weapon that needs one, asking before it replaces an enchant of the same kind; an oil goes on next to a poison or Windfury. Wizard and mana oils count their charges. With Auctionator, Worth shows what full buffs or a wipe cost you, next to the stats a Setup gives. Set how many of each you want to carry and SnackBar puts what you are short of on a shopping list (`/snack shop`); with Syndicator, also for your other characters, one or all at once.

### InstaYoink (`/yoink`)
Loots fast: every loot window is emptied the moment it opens, whenever the game would auto-loot it (Shift flips it as usual). BoP items stay in the loot window in a group (or always, or never), except those on your Always yoink list, which you pick from your bags; quest items are always looted. Items on your Never yoink list are never looted automatically. Turn on Own auto-loot so the lists also hold where the game's own auto-loot would take everything: InstaYoink switches the game's auto-loot off and loots every window itself. The Feed shows each item you loot as a small Toast with what the stack is worth at the vendor and the auction house (Auctionator) and DustBuster's Verdict; size, time, strata and more are yours to set.

### LootSnitch (`/snitch`)
Watches your group's loot rules. When you join a group a small popup shows the loot method, the master looter and the threshold; when they change, a popup shows only what changed. You choose per kind of change whether it comes as a red Alarm with the raid warning sound, as a quiet popup or not at all. Off until you switch it on in its tab.

### DingDong (`/ding`)
Reminders you put together yourself: "every day, in Stormwind City, until the auction house is scanned", "every Wednesday, raid reset", "when my Mooncloth is ready again", on the real profession cooldowns of all your characters. Choose how often, under which Conditions (place, instance type, group, character, time of day) and what ticks it off: a click, or by itself when you scan (Auctionator) or open the auction house, open a mailbox or the bank. Each Reminder has its own look: a Note that waits for your answer, a short Toast, a big Banner or just a line on the To do here list. Later keeps it quiet for a while, and nothing pops up in combat unless you want it to.

### Arcade (`/oa`), experimental
Small games against another player who has Arcade, or against a bot. Shove Off: both flick all their pieces at once, last team on the arena wins. Boomtown Brawl: two cannons on a crumbling island, with chickens and sheep for ammunition. Tauren Air Hockey: the puck is a chicken, and it runs away. Class Duel: a card duel of hidden picks. And Darkmoon Solitaire: Klondike and Spider, a deal of the day, and a race where you and another player play the same deal. With two to five players: start a game night, invite your group, friends or anybody online on your side, get together first, then pick one game after the other. Crazy Murlocs, a card game where you get rid of your cards; a Solitaire Race on one deal; Racing Demon, where everybody plays onto the same middle at once; and all the games for two, in pairs, while the others watch. Beside whatever else you do: Four or Five in a Row, Zeppelin Hunt (find the hidden fleet) and Tic-Tac-Toe in a small window, a move now and then, also over days. Every game keeps scores, you can look at those of your group, and your profile has an icon, a title and a level. You choose the options before a game. Windows can be resized. Early version, expect rough edges.

### Good to know
- English only (runs on any client language).
- LootBoss "Collect data" is off by default and only writes a log into your own SavedVariables. Nothing is sent anywhere.
- Arcade talks to other players' Arcade with invisible AddOn messages (whispers to your opponent, to players you invite and to friends who are online; to your party or raid, who else has it, game nights and, unless you switch it off, your scores for players who look at them). It never uses guild chat and never touches gold or items. No other Module sends anything.
- Beta: please report bugs on GitHub (https://github.com/Omnyseus/OmnyForever/issues).
