-- LootBoss: the Boss Book, the dungeon Bosses learned from kills and Reals
-- (per account in LootBossDB.bosses) and each character's Paid Today (in
-- LootBossDB.paid). Pure: time comes in as `now` (seconds, as time() gives)
-- and `resetIn` (seconds until the daily reset).
local _, ns = ...

local BossBook = {}
ns.BossBook = BossBook

-- The Bosses known from the runs so far, per dungeon in route order:
-- { encounterID, name, status, npcID } (npcID = the corpse a Real came
-- from, so a Real looted after a later kill still finds its Boss; none for
-- a Boss without one). The dungeons in the order first run. Blackrock
-- Depths and Stratholme from the two Exports (## Findings in docs/SPEC.md),
-- extended, like the other dungeons, by the Boss Book of the runs up to
-- 2026-12-15: yes = a Real came from it, no = the player marked it (seen
-- killed without a Real; entries set right: docs/SPEC.md, ## Findings (Boss
-- Book, 2026-12-15)). Hearthsinger Forresten (no) holds NPC 11143, Postmaster
-- Malown's corpse (no encounter of its own): his Real goes to no Boss rather
-- than to the last kill. The Shaper's Terrace's Cinder, Snowtalon, Bolt and
-- Vitrix were no until 0.3.1: the player's Boss Book of 2026-12-19 has all
-- four yes (no NPC learned yet), so they are yes, and CORRECTIONS sets an
-- older book right.
BossBook.SEED = {
  { dungeon = "Blackrock Depths", bosses = {
    { 234, "Fineous Darkvire", "yes", 9056 }, { 232, "Lord Incendius", "yes", 9017 },
    { 235, "Bael'Gar", "yes", 9016 }, { 236, "General Angerforge", "yes", 9033 },
    { 237, "Golem Lord Argelmach", "yes", 8983 }, { 238, "Hurley Blackbreath", "yes", 9537 },
    { 239, "Phalanx", "yes", 9502 }, { 242, "Ambassador Flamelash", "yes", 9156 }, { 244, "Magmus", "yes", 9938 },
    { 2790, "Emperor Dagran Thaurissan", "yes", 9019 },
    { 227, "High Interrogator Gerstahn", "no" }, { 228, "Lord Roccor", "no" }, { 229, "Houndmaster Grebmar", "no" },
    { 230, "Ring of Law", "no" }, { 231, "Pyromancer Loregrain", "no" }, { 233, "Warder Stilgiss", "no" },
    { 240, "Ribbly Screwspigot", "no" }, { 241, "Plugger Spazzring", "no" }, { 243, "The Seven", "no" },
  } },
  { dungeon = "Stratholme", bosses = {
    { 2797, "Ezra Grimm", "yes", 11058 }, { 473, "Hearthsinger Forresten", "no", 11143 },
    { 474, "Timmy the Cruel", "yes", 10808 }, { 476, "Malor the Zealous", "yes", 11032 },
    { 2796, "Crimson Hammersmith", "no" }, { 475, "Cannon Master Willey", "yes", 10997 },
    { 477, "Archivist Galford", "yes", 10811 }, { 478, "Balnazzar", "yes", 10812 },
    { 472, "The Unforgiven", "yes", 10516 }, { 482, "Magistrate Barthilas", "yes", 10435 },
    { 480, "Nerub'enkan", "yes", 10437 }, { 2795, "Black Guard Swordsmith", "no", 11121 },
    { 479, "Baroness Anastari", "yes", 10436 }, { 481, "Maleki the Pallid", "yes", 10438 },
    { 483, "Ramstein the Gorger", "yes", 10439 }, { 484, "Baron Rivendare", "yes", 10440 },
    { 2799, "Skul", "no" },
  } },
  { dungeon = "Scholomance", bosses = {
    { 2805, "Kirtonos", "yes", 10506 }, { 2811, "Rattlegore", "yes", 11622 },
    { 2810, "Ras Frostwhisperer", "yes", 10508 }, { 2813, "Vectus", "yes", 10432 },
    { 2809, "Marduk Blackpool", "yes", 10433 }, { 2808, "Lorekeeper Polkelt", "yes", 10901 },
    { 2806, "Lady Illucia Barov", "yes", 10502 }, { 2807, "Lord Alexei Barov", "yes", 10504 },
    { 2812, "The Ravenian", "yes", 10507 }, { 2803, "Instructor Malicia", "yes", 10505 },
    { 2802, "Doctor Theolen Krastinov", "yes", 11261 }, { 2801, "Darkmaster Gandling", "yes", 1853 },
    { 2804, "Jandice Barov", "yes", 10503 },
  } },
  { dungeon = "The Shaper's Terrace", bosses = {
    { 3503, "Cinder", "yes" }, { 3498, "Titanosaur", "yes", 253201 }, { 3597, "Snowtalon", "yes" },
    { 3501, "Venomridge", "yes", 261813 }, { 3505, "Bolt", "yes" }, { 3500, "Thunderhoof", "yes", 261812 },
    { 3499, "Ravasaur Hunters", "yes", 261811 }, { 3600, "Vitrix", "yes" },
    { 3507, "Direhorn Matriarch", "yes", 262127 }, { 3502, "Nanaya", "yes", 261809 },
  } },
  { dungeon = "Blackrock Spire", bosses = {
    { 267, "Highlord Omokk", "yes", 9196 }, { 269, "War Master Voone", "yes", 9237 },
    { 268, "Shadow Hunter Vosh'gajin", "yes", 9236 }, { 270, "Mother Smolderweb", "yes", 10596 },
    { 271, "Urok Doomhowl", "yes", 10584 }, { 272, "Quartermaster Zigris", "no" },
    { 274, "Halycon", "yes", 10220 }, { 273, "Gizrul the Slavener", "yes", 10268 },
    { 275, "Overlord Wyrmthalak", "yes", 9568 },
    { 3062, "Pyroguard Emberseer", "yes", 9816 }, { 3063, "Warchief Rend Blackhand", "yes", 10429 },
    { 3068, "The Beast", "yes", 10430 }, { 3070, "Lord Valthalak", "no" },
    { 3069, "General Drakkisath", "yes", 10363 },
  } },
  { dungeon = "Krol'dok Stronghold", bosses = {
    { 3450, "Slavecrusher Grox", "no" }, { 3452, "Twilight Commander Zarmok", "no" },
    { 3453, "Handler Ashka", "no" }, { 3449, "Nar'gurk", "no" },
  } },
  { dungeon = "Dire Maul", bosses = {
    { 347, "Illyanna Ravenoak", "yes", 11488 }, { 348, "Magister Kalendris", "yes", 11487 },
    { 350, "Tendris Warpwood", "yes", 11489 }, { 349, "Immol'thar", "yes", 11496 },
    { 2793, "Lord Hel'nurath", "no" }, { 361, "Prince Tortheldrin", "yes", 11486 },
  } },
  { dungeon = "Stormwind Stockade", bosses = {
    { 2756, "Targorr the Dread", "no" }, { 2757, "Kam Deepfury", "no" }, { 2758, "Hamhock", "no" },
    { 2760, "Bazil Thredd", "no" }, { 2759, "Dextren Ward", "no" },
  } },
  { dungeon = "Blackfathom Deeps", bosses = {
    { 2916, "Ghamoo-ra", "no" }, { 2915, "Lady Sarevess", "no" }, { 2914, "Geilhast", "no" },
    { 2911, "Twilight Lord Kelris", "no" }, { 2910, "Aku'mai", "no" },
  } },
  { dungeon = "Excavation Site: Wetlands", bosses = {
    { 3480, "Saltspine", "no" }, { 3481, "Shadetooth", "no" }, { 3482, "Relic Guardian", "no" },
  } },
  { dungeon = "City of Dalaran", bosses = {
    { 3311, "Atrexis the Grave Knight", "no" }, { 3300, "Mana Devourer", "no" }, { 3302, "Unstable Sentinel", "no" },
    { 3299, "Fel Ancient", "no" }, { 3298, "Arcane Anomaly", "no" }, { 3301, "Mana Elemental", "no" },
    { 3303, "Shade of the Archmage", "no" },
  } },
  { dungeon = "Gnomeregan", bosses = {
    { 2768, "Grubbis", "no" }, { 2769, "Viscous Fallout", "no" }, { 2770, "Electrocutioner 6000", "no" },
    { 2771, "Crowd Pummeler 9-60", "no" }, { 2772, "Mekgineer Thermaplugg", "no" },
  } },
  { dungeon = "Zul'Farrak", bosses = {
    { 596, "Theka the Martyr", "no" }, { 597, "Witch Doctor Zum'rah", "no" }, { 600, "Chief Ukorz Sandscalp", "no" },
    { 593, "Hydromancer Velratha", "no" }, { 594, "Gahz'rilla", "no" },
  } },
}

local Book = {}
Book.__index = Book

-- The Boss Book kept in db (LootBossDB) for character ("First Surname"; nil
-- when unreadable: then no Paid Today is read or recorded, so characters
-- never mix under one key).
function BossBook.Open(db, character)
  if type(db.bosses) ~= "table" then db.bosses = {} end
  if type(db.paid) ~= "table" then db.paid = {} end
  if character and type(db.paid[character]) ~= "table" then db.paid[character] = {} end
  -- kills: this session's kills, oldest first ({ id, dungeon, at }).
  return setmetatable({ db = db, character = character, kills = {} }, Book)
end

local DAY = 86400

-- The NPC ID in a loot source GUID ("Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>"),
-- nil for any other GUID.
function BossBook.NpcID(guid)
  if type(guid) ~= "string" then return nil end
  local kind, npcID = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
  if kind == "Creature" or kind == "Vehicle" then return tonumber(npcID) end
end

-- When today began: the last daily reset (24 hours ago when the client
-- does not say when the next one is).
local function dayStart(now, resetIn)
  if type(resetIn) ~= "number" then return now - DAY end
  return now + resetIn - DAY
end

-- When Boss id paid the character today, nil when it has not.
function Book:PaidAt(id, now, resetIn)
  if not self.character then return nil end
  local paidAt = self.db.paid[self.character][id]
  if type(paidAt) == "number" and paidAt >= dayStart(now, resetIn) then return paidAt end
end

-- The Boss that has learned NPC npcID (its id), nil when none has.
local function npcOwner(bosses, npcID)
  for id, boss in pairs(bosses) do
    if type(boss.npcs) == "table" and boss.npcs[npcID] then return id end
  end
end

local function nextOrder(bosses)
  local max = 0
  for _, boss in pairs(bosses) do
    if type(boss.order) == "number" and boss.order > max then max = boss.order end
  end
  return max + 1
end

-- A kill of encounter id in dungeon at time now: adds the Boss when it is
-- new. A known Boss keeps its name and dungeon as first known; only a name
-- that was unreadable (nil) so far is filled in.
function Book:Kill(id, name, dungeon, now)
  local bosses = self.db.bosses
  local boss = bosses[id]
  if boss then
    boss.name, boss.dungeon = boss.name or name, boss.dungeon or dungeon
  else
    bosses[id] = { name = name, dungeon = dungeon, order = nextOrder(bosses), status = "unknown", npcs = {} }
  end
  self.kills[#self.kills + 1] = { id = id, dungeon = dungeon, at = now }
end

local function isNo(bosses, id) return bosses[id] ~= nil and bosses[id].status == "no" end

-- The Boss a Real from NPC npcID arriving at time now in dungeon goes to:
-- the Boss that has paid from that NPC before, else the last kill in dungeon
-- that has not Paid Today (a kill from before the daily reset does not count).
-- A Boss marked no takes none: from its NPC the Real goes to no Boss, as the
-- last kill it is passed over (no stays no until the player clicks it back).
local function creditedBoss(self, npcID, dungeon, now, resetIn)
  local bosses = self.db.bosses
  local owner = npcID and npcOwner(bosses, npcID)
  if owner then
    if isNo(bosses, owner) then return nil end
    return owner
  end
  for i = #self.kills, 1, -1 do
    local kill = self.kills[i]
    if kill.at < dayStart(now, resetIn) then return nil end -- older kills are from before the daily reset
    if kill.dungeon == dungeon and not isNo(bosses, kill.id) and not self:PaidAt(kill.id, now, resetIn) then
      return kill.id
    end
  end
end

-- A Real arrived at time now (one arrival, whatever its quantity), from
-- the corpse of NPC npcID (nil when unknown) while the player is in dungeon
-- (nil outside one). Credits one Boss (never one marked no): it becomes yes, learns npcID and
-- has Paid Today. Returns its id, nil when no Boss fits.
function Book:Real(npcID, dungeon, now, resetIn)
  local id = creditedBoss(self, npcID, dungeon, now, resetIn)
  if not id then return nil end
  local boss = self.db.bosses[id]
  boss.status, boss.before = "yes", nil
  if type(boss.npcs) ~= "table" then boss.npcs = {} end
  if npcID then boss.npcs[npcID] = true end
  if self.character then self.db.paid[self.character][id] = now end
  return id
end

-- The order for the missing seed entry i of entries: just before the next
-- entry already in the book (after the one before it, of order before),
-- so a seeded dungeon keeps its route; at the end when none follows.
local function seedOrder(bosses, entries, i, before)
  for j = i + 1, #entries do
    local later = bosses[entries[j][1]]
    if later and type(later.order) == "number" then
      local lower = before and before < later.order and before or later.order - 1
      return (lower + later.order) / 2
    end
  end
  return nextOrder(bosses)
end

-- Seeded statuses found wrong later: each sets the status of its Bosses
-- once per book (LootBossDB.corrections[key]), for a Boss in the book that
-- has another status; a Boss already so keeps everything it learned. After
-- that the player's own marks stand (Toggle), also on later logins.
BossBook.CORRECTIONS = {
  -- The four were seeded no; Reals came from all of them (Boss Book of 2026-12-19).
  { key = "shapers-terrace-reals-2026-12-19", status = "yes", ids = { 3503, 3597, 3505, 3600 } },
}

local function correct(db)
  if type(db.corrections) ~= "table" then db.corrections = {} end
  for _, c in ipairs(BossBook.CORRECTIONS) do
    if not db.corrections[c.key] then
      for _, id in ipairs(c.ids) do
        local boss = db.bosses[id]
        if boss and boss.status ~= c.status then boss.status, boss.before = c.status, nil end
      end
      db.corrections[c.key] = true
    end
  end
end

-- Adds the SEED Bosses that are missing, with their seeded status and NPC,
-- each in its dungeon's route (before the next seeded Boss the book has).
-- A Boss already in the book keeps its name, status and order; it only
-- learns its seeded NPC, unless some Boss has learned that NPC already
-- (an NPC belongs to one Boss). Then applies the CORRECTIONS not applied yet.
function Book:Seed()
  local bosses = self.db.bosses
  for _, seed in ipairs(BossBook.SEED) do
    local before -- the order of the entry before
    for i, entry in ipairs(seed.bosses) do
      local id, name, status, npcID = entry[1], entry[2], entry[3], entry[4]
      local boss = bosses[id]
      if not boss then
        boss = { name = name, dungeon = seed.dungeon, order = seedOrder(bosses, seed.bosses, i, before),
          status = status, npcs = npcID and { [npcID] = true } or {} }
        bosses[id] = boss
      elseif npcID and not npcOwner(bosses, npcID) then
        if type(boss.npcs) ~= "table" then boss.npcs = {} end
        boss.npcs[npcID] = true
      end
      before = type(boss.order) == "number" and boss.order or before
    end
  end
  correct(self.db)
end

-- Marks Boss id "no", or puts a "no" Boss back to the status it had before.
-- Returns the new status (nil for an unknown Boss).
function Book:Toggle(id)
  local boss = self.db.bosses[id]
  if not boss then return nil end
  if boss.status == "no" then
    boss.status, boss.before = boss.before or "unknown", nil
  else
    boss.status, boss.before = "no", boss.status
  end
  return boss.status
end

-- The Bosses per dungeon, each list in order:
-- { { name, paid, reals, bosses = { { id, name, status, paidAt }, … } }, … }
-- (reals = the Bosses with status yes, paid = those of them that paid today;
-- paidAt only when today; a Boss whose name was never readable is
-- "Encounter <id>"). Dungeons in the order their first Boss was seen.
function Book:Dungeons(now, resetIn)
  local list = {}
  for id, boss in pairs(self.db.bosses) do list[#list + 1] = { id = id, boss = boss } end
  table.sort(list, function(a, b) return a.boss.order < b.boss.order end)
  local dungeons, byName = {}, {}
  for _, entry in ipairs(list) do
    local boss = entry.boss
    local group = byName[boss.dungeon]
    if not group then
      group = { name = boss.dungeon, paid = 0, reals = 0, bosses = {} }
      byName[boss.dungeon] = group
      dungeons[#dungeons + 1] = group
    end
    local paidAt = self:PaidAt(entry.id, now, resetIn)
    local name = boss.name or ("Encounter " .. entry.id)
    group.bosses[#group.bosses + 1] = { id = entry.id, name = name, status = boss.status, paidAt = paidAt }
    if boss.status == "yes" then
      group.reals = group.reals + 1
      if paidAt then group.paid = group.paid + 1 end
    end
  end
  return dungeons
end

-- Boss id as the Reminder takes it: { id, name, dungeon, status, paid (Paid
-- Today) }; nil for a Boss not in the book.
function Book:Boss(id, now, resetIn)
  local boss = self.db.bosses[id]
  if not boss then return nil end
  return { id = id, name = boss.name or ("Encounter " .. id), dungeon = boss.dungeon, status = boss.status,
    paid = self:PaidAt(id, now, resetIn) ~= nil }
end

-- The lowest level of a boss that pays a Real.
BossBook.REAL_LEVEL = 52

-- How far above the player the client shows a level as "??" (-1).
local SKULL = 10

-- level >= REAL_LEVEL: may, why. "??" (-1) is a boss at least SKULL levels
-- above the player: above REAL_LEVEL when the player is high enough (or
-- unknown), else it says nothing (nil).
local function byLevel(what, level, player)
  if level == -1 then
    if type(player) == "number" and player + SKULL < BossBook.REAL_LEVEL then return nil end
    return true, what .. " level ??"
  end
  if level >= BossBook.REAL_LEVEL then return true, what .. " level " .. level end
  return false, what .. " level " .. level .. " < " .. BossBook.REAL_LEVEL
end

-- Whether Boss id may pay a Real, and why (words for /lootboss debug).
-- Real Status yes or no decides; for unknown: yes in a dungeon where some
-- Boss pays a Real, else the first level that says something of levels =
-- { boss (the Boss Level), dungeon (its lowest level), player } against
-- REAL_LEVEL; with none, it may.
function Book:MayPay(id, levels)
  local bosses = self.db.bosses
  local boss = bosses[id]
  if not boss then return false, "not in the book" end
  if boss.status == "yes" then return true, "Real Status yes" end
  if boss.status == "no" then return false, "Real Status no" end
  for _, other in pairs(bosses) do
    if other.dungeon == boss.dungeon and other.status == "yes" then return true, boss.dungeon .. " has a Real boss" end
  end
  levels = levels or {}
  for _, what in ipairs({ "boss", "dungeon", "player" }) do
    if type(levels[what]) == "number" then
      local may, why = byLevel(what, levels[what], levels.player)
      if may ~= nil then return may, why end
    end
  end
  return true, "no level known"
end

-- How many Bosses paid the character a Real today (one per Boss, the
-- Emperor's two count once).
function Book:RealsToday(now, resetIn)
  local count = 0
  if not self.character then return count end
  for id in pairs(self.db.paid[self.character]) do
    if self.db.bosses[id] and self:PaidAt(id, now, resetIn) then count = count + 1 end
  end
  return count
end

-- The open Bosses of dungeon: status yes or unknown and not Paid Today, in
-- order ({ { id, name, status }, … }).
function Book:OpenIn(dungeon, now, resetIn)
  local open = {}
  for _, group in ipairs(self:Dungeons(now, resetIn)) do
    if group.name == dungeon then
      for _, boss in ipairs(group.bosses) do
        if boss.status ~= "no" and not boss.paidAt then open[#open + 1] = boss end
      end
    end
  end
  return open
end
