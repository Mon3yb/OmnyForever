# Glossary Map

## Contexts

- [Omny Forever](./GLOSSARY.md): the Core, the Hub and what a Module is
- [BetaCarrot](./OmnyForever_BetaCarrot/GLOSSARY.md): equips the right gear for the Situation the player is in
- [UwUnravelator](./OmnyForever_UwUnravelator/GLOSSARY.md): unravels a Crafted Item into its Reagents and their auction house prices
- [NeedyGreedy](./OmnyForever_NeedyGreedy/GLOSSARY.md): shows who picked what for each Drop the group rolls on
- [Arcade](./OmnyForever_Arcade/GLOSSARY.md): games against other players who have Omny Forever (Class Duel, Shove Off, Boomtown Brawl, Tauren Air Hockey, Hogger's Hooligans, Tic-Tac-Toe, Solitaire Race; game nights for two to five with Crazy Murlocs, a race and Racing Demon) and Darkmoon Solitaire
- [LootBoss](./OmnyForever_LootBoss/GLOSSARY.md): reminds the player to loot a killed boss, above all for the daily Real (the Reminder: Hint, then Alert, where a Boss May Pay one): the Bosses, their Real Status and Paid Today (collects the Log of v0.1 only while Collecting)
- [DustBuster](./OmnyForever_DustBuster/GLOSSARY.md): tells for each Disenchantable Item whether disenchanting, the vendor or the auction house earns most (the Verdict), and keeps the Gain of every Disenchant
- [LockedOut](./OmnyForever_LockedOut/GLOSSARY.md): counts a character's Entries against the hourly Limit of 5 new instances
- [SnackBar](./OmnyForever_SnackBar/GLOSSARY.md): shows the player's chosen consumables (Snacks) on the Bar with their counts in the bags and the time left of their Buffs, in the One Bar or the Stacked Layout
- [InstaYoink](./OmnyForever_InstaYoink/GLOSSARY.md): empties a loot window the moment it opens (a Yoink), leaving some slots Left Behind (a boss's blue items for the Boss mail, with a Receipt each); the Feed of Toasts shows what was looted, with a BoP hint for what stayed
- [LootSnitch](./OmnyForever_LootSnitch/GLOSSARY.md): shows the group's Loot Rules on joining and snitches when they change (Join Popup, Change Popup, Reaction, Alarm)
- [DingDong](./OmnyForever_DingDong/GLOSSARY.md): Reminders the player puts together (Rhythm, Conditions, what makes them Done), announced as a Note, Toast, Banner or on the List. Not LootBoss's Reminder
- [PennyPincher](./OmnyForever_PennyPincher/GLOSSARY.md): shows in the auction house's Sell tab what a price leaves over the vendor (the Margin and its Rating) and Marks the prices not worth posting at
- [YardSale](./OmnyForever_YardSale/GLOSSARY.md): sells at the vendor what the player Marked and, on request, what DustBuster's Verdict sends there, in Batches that fit into Buyback
- [GoldDigger](./OmnyForever_GoldDigger/GLOSSARY.md): measures the Haul and Rate of a farming Session, keeps the Ledger of the account's gold and values its Hoard (bags, banks and mail)

## Relationships

- **Core → Modules**: every Module depends on the Core; the Core knows Modules only through what they register (name, Module Tab, Minimap Button tooltip section).
- **BetaCarrot ↔ UwUnravelator ↔ NeedyGreedy ↔ Arcade ↔ LootBoss ↔ LockedOut ↔ GoldDigger ↔ DustBuster ↔ SnackBar ↔ InstaYoink ↔ LootSnitch ↔ DingDong ↔ PennyPincher ↔ YardSale**: independent; they share only the Core's look. Arcade keeps its AddOn messages to itself (no Core service until a second Module needs one). A few read one another's public function when the other is there: GoldDigger LockedOut's Free Slots, InstaYoink and YardSale DustBuster's Verdict, YardSale BetaCarrot's Situations, InstaYoink GoldDigger's Dropped by, GoldDigger what InstaYoink left for the mail.
