-- InstaYoink: the dungeon bosses (pure data): instance map ID -> its English
-- name and { [npcID] = the boss' English name }. Boss mail leaves only what
-- lies in one of these: a mob that is not here is looted as usual, so a boss
-- missing here loses nothing. Listed are the NPCs the game runs an encounter
-- for (and the ones that share one); rares, summoned quest bosses and
-- Sergeant Bly are left out: nothing shows that their loot is mailed.
-- Map IDs of the new dungeons from the group finder (2026-12-28).
local _, ns = ...

ns.Bosses = {
  [2994] = { name = "Alcaz Prison", npcs = {
    [255391] = "Overseer Wrex", [255702] = "Blazeroar", [255997] = "Tidemistress Ca'zass",
    [256236] = "The Questioner", [257016] = "Katerina the Cleaner",
  } },
  [48] = { name = "Blackfathom Deeps", npcs = {
    [4829] = "Aku'mai", [4830] = "Old Serra'kis", [4831] = "Lady Sarevess", [4832] = "Twilight Lord Kelris",
    [4887] = "Ghamoo-ra", [6243] = "Gelihast", [12902] = "Lorgus Jett",
  } },
  [2974] = { name = "Blackmaw Hold", npcs = {
    [247195] = "Withermaw", [247198] = "Bonesnout the Unbroken", [247206] = "Impaan the Imprisoner",
    [247207] = "Blackmaw Behemoth", [247209] = "Elder Shaman Bloodmane", [247231] = "Unbound Spirit",
    [247234] = "Varrox Bleakhoof",
  } },
  [230] = { name = "Blackrock Depths", npcs = {
    [8983] = "Golem Lord Argelmach", [9016] = "Bael'Gar", [9017] = "Lord Incendius",
    [9018] = "High Interrogator Gerstahn", [9019] = "Emperor Dagran Thaurissan", [9024] = "Pyromancer Loregrain",
    [9025] = "Lord Roccor", [9027] = "Gorosh the Dervish", [9028] = "Grizzle", [9029] = "Eviscerator",
    [9030] = "Ok'thor the Breaker", [9031] = "Anub'shiah", [9032] = "Hedrum the Creeper",
    [9033] = "General Angerforge", [9039] = "Doom'rel", [9041] = "Warder Stilgiss", [9056] = "Fineous Darkvire",
    [9156] = "Ambassador Flamelash", [9319] = "Houndmaster Grebmar", [9499] = "Plugger Spazzring",
    [9502] = "Phalanx", [9537] = "Hurley Blackbreath", [9543] = "Ribbly Screwspigot", [9938] = "Magmus",
  } },
  [229] = { name = "Blackrock Spire", npcs = {
    [9196] = "Highlord Omokk", [9236] = "Shadow Hunter Vosh'gajin", [9237] = "War Master Voone",
    [9568] = "Overlord Wyrmthalak", [9736] = "Quartermaster Zigris", [9816] = "Pyroguard Emberseer",
    [10220] = "Halycon", [10264] = "Solakar Flamewreath", [10268] = "Gizrul the Slavener",
    [10363] = "General Drakkisath", [10429] = "Warchief Rend Blackhand", [10430] = "The Beast",
    [10584] = "Urok Doomhowl", [10596] = "Mother Smolderweb",
  } },
  [2959] = { name = "City of Dalaran", npcs = {
    [245999] = "Arcane Anomaly", [246003] = "Fel Ancient", [246008] = "Mana Devourer",
    [246017] = "Unstable Sentinel", [246020] = "Shade of the Archmage", [247126] = "Atrexis the Grave Knight",
  } },
  [429] = { name = "Dire Maul", npcs = {
    [11486] = "Prince Tortheldrin", [11487] = "Magister Kalendris", [11488] = "Illyanna Ravenoak",
    [11489] = "Tendris Warpwood", [11490] = "Zevrim Thornhoof", [11492] = "Alzzin the Wildshaper",
    [11496] = "Immol'thar", [11501] = "King Gordok", [13280] = "Hydrospawn", [14321] = "Guard Fengus",
    [14322] = "Stomper Kreeg", [14323] = "Guard Slip'kik", [14324] = "Cho'Rush the Observer",
    [14325] = "Captain Kromcrush", [14326] = "Guard Mol'dar", [14327] = "Lethtendris",
  } },
  [2998] = { name = "Excavation Site: Wetlands", npcs = {
    [260322] = "Saltspine", [260325] = "Shadetooth", [260326] = "Relic Guardian",
  } },
  [90] = { name = "Gnomeregan", npcs = {
    [6229] = "Crowd Pummeler 9-60", [6235] = "Electrocutioner 6000", [7079] = "Viscous Fallout", [7361] = "Grubbis",
    [7800] = "Mekgineer Thermaplugg",
  } },
  [3065] = { name = "Hall of Thanes", npcs = {
    [261306] = "Faldrim Anvilmar", [261311] = "Plunder", [261319] = "Durgen Dirgehammer",
  } },
  [3039] = { name = "Krol'dok Stronghold", npcs = {
    [258964] = "Nar'gurk", [258966] = "Slavecrusher Grox", [258968] = "Overlord Mugg",
    [258972] = "Twilight Commander Zarmok", [259281] = "War Handler Ashka",
  } },
  [349] = { name = "Maraudon", npcs = {
    [12201] = "Princess Theradras", [12203] = "Landslide", [12225] = "Celebras the Cursed",
    [12236] = "Lord Vyletongue", [12258] = "Razorlash", [13282] = "Noxxion", [13596] = "Rotgrip",
    [13601] = "Tinkerer Gizlock",
  } },
  [389] = { name = "Ragefire Chasm", npcs = {
    [11517] = "Oggleflint", [11518] = "Jergosh the Invoker", [11519] = "Bazzalan",
    [11520] = "Taragaman the Hungerer",
  } },
  [129] = { name = "Razorfen Downs", npcs = {
    [7355] = "Tuten'kash", [7356] = "Plaguemaw the Rotting", [7357] = "Mordresh Fire Eye",
    [7358] = "Amnennar the Coldbringer", [8567] = "Glutton",
  } },
  [47] = { name = "Razorfen Kraul", npcs = {
    [4420] = "Overlord Ramtusk", [4421] = "Charlga Razorflank", [4422] = "Agathelos the Raging",
    [4424] = "Aggem Thorncurse", [4428] = "Death Speaker Jargba", [6168] = "Roogug",
  } },
  [2999] = { name = "Ruins of Lordaeron", npcs = {
    [250483] = "Witherfang", [250631] = "The Abandoned", [250657] = "Rath'mael", [256035] = "Viktor the Vile",
    [256097] = "Bjork",
  } },
  [189] = { name = "Scarlet Monastery", npcs = {
    [3974] = "Houndmaster Loksey", [3975] = "Herod", [3976] = "Scarlet Commander Mograine",
    [3977] = "High Inquisitor Whitemane", [3983] = "Interrogator Vishas", [4542] = "High Inquisitor Fairbanks",
    [4543] = "Bloodmage Thalnos", [6487] = "Arcanist Doan",
  } },
  [289] = { name = "Scholomance", npcs = {
    [1853] = "Darkmaster Gandling", [10432] = "Vectus", [10433] = "Marduk Blackpool",
    [10502] = "Lady Illucia Barov", [10503] = "Jandice Barov", [10504] = "Lord Alexei Barov",
    [10505] = "Instructor Malicia", [10506] = "Kirtonos the Herald", [10507] = "The Ravenian",
    [10508] = "Ras Frostwhisper", [10901] = "Lorekeeper Polkelt", [11261] = "Doctor Theolen Krastinov",
    [11622] = "Rattlegore",
  } },
  [33] = { name = "Shadowfang Keep", npcs = {
    [3886] = "Razorclaw the Butcher", [3887] = "Baron Silverlaine", [3914] = "Rethilgore",
    [3927] = "Wolf Master Nandos", [4274] = "Fenrus the Devourer", [4275] = "Archmage Arugal",
    [4278] = "Commander Springvale", [4279] = "Odo the Blindwatcher",
  } },
  [34] = { name = "Stormwind Stockade", npcs = {
    [1663] = "Dextren Ward", [1666] = "Kam Deepfury", [1696] = "Targorr the Dread", [1716] = "Bazil Thredd",
    [1717] = "Hamhock",
  } },
  [329] = { name = "Stratholme", npcs = {
    [10435] = "Magistrate Barthilas", [10436] = "Baroness Anastari", [10437] = "Nerub'enkan",
    [10438] = "Maleki the Pallid", [10439] = "Ramstein the Gorger", [10440] = "Baron Rivendare",
    [10516] = "The Unforgiven", [10808] = "Timmy the Cruel", [10811] = "Archivist Galford",
    [10812] = "Grand Crusader Dathrohan", [10813] = "Balnazzar", [10997] = "Cannon Master Willey",
    [11032] = "Malor the Zealous", [11058] = "Ezra Grimm", [11143] = "Postmaster Malown",
  } },
  [109] = { name = "Sunken Temple", npcs = {
    [5709] = "Shade of Eranikus", [5710] = "Jammal'an the Prophet", [5719] = "Morphaz", [5720] = "Weaver",
    [5721] = "Dreamscythe", [5722] = "Hazzas", [8443] = "Avatar of Hakkar", [8580] = "Atal'alarion",
  } },
  [36] = { name = "The Deadmines", npcs = {
    [639] = "Edwin VanCleef", [643] = "Sneed", [644] = "Rhahk'Zor", [645] = "Cookie", [646] = "Mr. Smite",
    [647] = "Captain Greenskin", [1763] = "Gilnid",
  } },
  [2970] = { name = "The Drowned City", npcs = {
    [258905] = "Zul'Alai", [258924] = "Var'Taka", [260042] = "Captain Dreadrise", [260274] = "Min'loth the Serpent",
  } },
  [3001] = { name = "The Shaper's Terrace", npcs = {
    [253201] = "Titanosaur", [253218] = "Izha'Rel and Tor'Rel", [261809] = "Nanaya",
    [261811] = "Izha'Rel and Tor'Rel", [261812] = "Thunderhoof", [261813] = "Venomridge", [261974] = "Cinder",
    [262081] = "Bolt", [262127] = "Direhorn Matriarch", [262297] = "Snowtalon", [272561] = "Vitrix",
  } },
  [70] = { name = "Uldaman", npcs = {
    [2748] = "Archaedas", [4854] = "Grimlok", [6906] = "Baelog", [6907] = "Eric \"The Swift\"", [6908] = "Olaf",
    [6910] = "Revelosh", [7206] = "Ancient Stone Keeper", [7228] = "Ironaya", [7291] = "Galgann Firehammer",
  } },
  [43] = { name = "Wailing Caverns", npcs = {
    [3653] = "Kresh", [3654] = "Mutanus the Devourer", [3669] = "Lord Cobrahn", [3670] = "Lord Pythas",
    [3671] = "Lady Anacondra", [3673] = "Lord Serpentis", [3674] = "Skum", [5775] = "Verdan the Everliving",
  } },
  [209] = { name = "Zul'Farrak", npcs = {
    [7267] = "Chief Ukorz Sandscalp", [7271] = "Witch Doctor Zum'rah", [7272] = "Theka the Martyr",
    [7273] = "Gahz'rilla", [7275] = "Shadowpriest Sezz'ziz", [7795] = "Hydromancer Velratha",
    [7796] = "Nekrum Gutchewer", [7797] = "Ruuzlu", [8127] = "Antu'sul",
  } },
}
