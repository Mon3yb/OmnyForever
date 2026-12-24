-- GoldDigger: the NPC IDs of dungeon bosses (pure data). A boss dies once
-- per run, so how often one was looted in a Session says how many runs it
-- held (Core/Farm.lua). A dungeon without a boss here shows no runs. The
-- level 45+ dungeons as in LootBoss' Boss Book, the lower ones from the
-- original game's data.
local _, ns = ...

local IDS = {
  -- Zul'Farrak
  7267, 7271, 7272, 7273, 7275, 7604, 7795, 7797, 8127,
  -- Stratholme
  10435, 10436, 10437, 10438, 10439, 10440, 10516, 10558, 10393, 10808, 10811, 10812, 10813, 10997, 11032, 11058,
  -- Blackrock Spire
  9196, 9236, 9237, 9568, 9736, 9816, 10220, 10264, 10268, 10339, 10363, 10429, 10430, 10584, 10596, 10899,
  -- Blackrock Depths
  8929, 8983, 9016, 9017, 9018, 9019, 9025, 9033, 9034, 9035, 9036, 9037, 9038, 9039, 9040, 9056, 9156, 9319, 9499, 9502,
  9537, 9938,
  -- Scholomance
  1853, 10432, 10433, 10502, 10503, 10504, 10505, 10506, 10507, 10508, 10901, 11261, 11622,
  -- Dire Maul
  11486, 11487, 11488, 11489, 11496,
  -- The Shaper's Terrace
  253201, 261809, 261811, 261812, 261813, 262127,
  -- Maraudon
  12201, 12203, 12225, 12236, 12258, 13282, 13596, 13601,
  -- Uldaman, Razorfen Downs, Scarlet Monastery
  2748, 4854, 6906, 6910, 7023, 7206, 7228, 7291, 7354, 7355, 7356, 7357, 7358, 8567,
  3974, 3975, 3976, 3977, 3983, 4543, 6487,
  -- Gnomeregan, Shadowfang Keep, The Deadmines, Ragefire Chasm
  6229, 6235, 7079, 7361, 7800, 3886, 3887, 3914, 4274, 4275, 4278, 4279, 639, 643, 644, 645, 646, 647, 1763,
  11517, 11518, 11519, 11520,
}

ns.Bosses = {}
for _, id in ipairs(IDS) do ns.Bosses[id] = true end
