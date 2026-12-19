-- The Boss Book: the dungeon Bosses learned from kills and Reals, their Real
-- Status and each character's Paid Today. Time is passed in.
local H = require("harness")
local ns = H.loadCore()
local BossBook = ns.BossBook

print("BossBook")

local CHAR = "Omny Bonk"
local DAY = 86400
-- A day: the daily reset is at 100000; "now" is some seconds before it.
local RESET = 100000
local function at(now) return now, RESET - now end

H.test("a kill adds the Boss with its name and dungeon, status unknown, in the order first seen", function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(90000))
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90100))
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(90200))
  H.eq(book:Dungeons(at(90300)), {
    { name = "Blackrock Depths", paid = 0, reals = 0, bosses = {
      { id = 227, name = "High Interrogator Gerstahn", status = "unknown" },
      { id = 228, name = "Lord Roccor", status = "unknown" },
    } },
  })
end)

-- The names of a dungeon's Bosses with their status, as "Name:status".
local function names(dungeon)
  local list = {}
  for _, boss in ipairs(dungeon.bosses) do list[#list + 1] = boss.name .. ":" .. boss.status end
  return list
end

H.test("the seed adds the Blackrock Depths Bosses: the ten Real bosses as yes, then the nine without one as no", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(9999, "A New Boss", "Blackrock Depths", at(90000))
  local dungeons = book:Dungeons(at(90000))
  H.eq(dungeons[1].name, "Blackrock Depths")
  H.eq(names(dungeons[1]), { "Fineous Darkvire:yes", "Lord Incendius:yes", "Bael'Gar:yes", "General Angerforge:yes",
    "Golem Lord Argelmach:yes", "Hurley Blackbreath:yes", "Phalanx:yes", "Ambassador Flamelash:yes", "Magmus:yes",
    "Emperor Dagran Thaurissan:yes", "High Interrogator Gerstahn:no", "Lord Roccor:no", "Houndmaster Grebmar:no",
    "Ring of Law:no", "Pyromancer Loregrain:no", "Warder Stilgiss:no", "Ribbly Screwspigot:no",
    "Plugger Spazzring:no", "The Seven:no", "A New Boss:unknown" })
  H.eq(dungeons[1].bosses[10].id, 2790)
  H.eq(dungeons[1].reals, 10)
  -- The Emperor's corpse is known now: his Real finds him after a later kill.
  book:Kill(2790, "Emperor Dagran Thaurissan", "Blackrock Depths", at(90100))
  book:Kill(244, "Magmus", "Blackrock Depths", at(90200))
  H.eq(book:Real(9019, "Blackrock Depths", at(90230)), 2790)
end)

H.test("the seed adds Stratholme after Blackrock Depths: thirteen Real bosses as yes, four without one as no",
  function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  local dungeons = book:Dungeons(at(90000))
  H.eq(dungeons[2].name, "Stratholme")
  H.eq(names(dungeons[2]), { "Ezra Grimm:yes", "Hearthsinger Forresten:no", "Timmy the Cruel:yes",
    "Malor the Zealous:yes", "Crimson Hammersmith:no", "Cannon Master Willey:yes", "Archivist Galford:yes",
    "Balnazzar:yes", "The Unforgiven:yes", "Magistrate Barthilas:yes", "Nerub'enkan:yes", "Black Guard Swordsmith:no",
    "Baroness Anastari:yes", "Maleki the Pallid:yes", "Ramstein the Gorger:yes", "Baron Rivendare:yes", "Skul:no" })
  local ids = {}
  for _, boss in ipairs(dungeons[2].bosses) do ids[#ids + 1] = boss.id end
  H.eq(ids, { 2797, 473, 474, 476, 2796, 475, 477, 478, 472, 482, 480, 2795, 479, 481, 483, 484, 2799 })
  H.eq({ dungeons[2].paid, dungeons[2].reals }, { 0, 13 })
end)

H.test("the seed holds the dungeons of the runs so far, in the order first run, with their Real and other Bosses",
  function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  local list = {}
  for _, dungeon in ipairs(book:Dungeons(at(90000))) do
    list[#list + 1] = dungeon.name .. " " .. dungeon.reals .. "/" .. #dungeon.bosses
  end
  H.eq(list, { "Blackrock Depths 10/19", "Stratholme 13/17", "Scholomance 13/13", "The Shaper's Terrace 10/10",
    "Blackrock Spire 12/14", "Krol'dok Stronghold 0/4", "Dire Maul 5/6", "Stormwind Stockade 0/5",
    "Blackfathom Deeps 0/5", "Excavation Site: Wetlands 0/3", "City of Dalaran 0/7", "Gnomeregan 0/5",
    "Zul'Farrak 0/5" })
end)

H.test("the Real of Postmaster Malown's corpse (no encounter) goes to no Boss, not to the last kill in Stratholme",
  function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(473, "Hearthsinger Forresten", "Stratholme", at(90000))
  book:Kill(2797, "Ezra Grimm", "Stratholme", at(90100))
  H.eq(book:Real(11143, "Stratholme", at(90200)), nil)
  H.eq(book:PaidAt(2797, at(90300)), nil)
end)

H.test("a seeded Scholomance Boss knows its own corpse: Vectus and Marduk Blackpool, killed together", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(2809, "Marduk Blackpool", "Scholomance", at(90000))
  book:Kill(2813, "Vectus", "Scholomance", at(90010))
  H.eq({ book:Real(10433, "Scholomance", at(90020)), book:Real(10432, "Scholomance", at(90021)) }, { 2809, 2813 })
end)

H.test("the seed puts a Boss new to it before the next seeded Boss of its dungeon already in the book", function()
  -- An install from v0.2.6: Stratholme from Archivist Galford on; Ezra Grimm .. Cannon Master Willey are new.
  local db = { bosses = {
    [244] = { name = "Magmus", dungeon = "Blackrock Depths", order = 1, status = "yes", npcs = {} },
    [477] = { name = "Archivist Galford", dungeon = "Stratholme", order = 2, status = "yes", npcs = {} },
    [484] = { name = "Baron Rivendare", dungeon = "Stratholme", order = 3, status = "yes", npcs = {} },
  } }
  local book = BossBook.Open(db, CHAR)
  book:Seed()
  local strat = names(book:Dungeons(at(90000))[2])
  H.eq({ strat[1], strat[6], strat[7], strat[8] },
    { "Ezra Grimm:yes", "Cannon Master Willey:yes", "Archivist Galford:yes", "Balnazzar:yes" })
  H.eq({ strat[#strat - 1], strat[#strat] }, { "Baron Rivendare:yes", "Skul:no" })
  -- Blackrock Depths too: the eight seeded before Magmus come before him.
  local brd = names(book:Dungeons(at(90000))[1])
  H.eq({ brd[1], brd[8], brd[9], brd[10] },
    { "Fineous Darkvire:yes", "Ambassador Flamelash:yes", "Magmus:yes", "Emperor Dagran Thaurissan:yes" })
end)

H.test("the seed never overwrites a Boss already in the book", function()
  local db = {}
  local book = BossBook.Open(db, CHAR)
  book:Kill(244, "Magmus", "Blackrock Depths", at(90000))
  book:Toggle(244)
  book:Seed()
  book:Seed()
  local list = names(book:Dungeons(at(90000))[1])
  H.eq({ list[9], #list }, { "Magmus:no", 19 })
end)

H.test("clicking toggles a Boss to no and back to the status it had before", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(9999, "A New Boss", "Blackrock Depths", at(90000))
  H.eq({ book:Toggle(234), book:Toggle(234) }, { "no", "yes" })
  H.eq({ book:Toggle(9999), book:Toggle(9999) }, { "no", "unknown" })
  H.eq(book:Toggle(999), nil)
end)

-- The Boss entry with id in the book's list.
local function entry(book, id, now, resetIn)
  for _, dungeon in ipairs(book:Dungeons(now, resetIn)) do
    for _, boss in ipairs(dungeon.bosses) do if boss.id == id then return boss, dungeon end end
  end
end

H.test("a Real from an unknown NPC goes to the last kill in the dungeon: it becomes yes and Paid Today", function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(90000))
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90100))
  H.eq(book:Real(9019, "Blackrock Depths", at(90130)), 228)
  local roccor, dungeon = entry(book, 228, at(90200))
  H.eq({ roccor.status, roccor.paidAt }, { "yes", 90130 })
  H.eq({ dungeon.paid, dungeon.reals }, { 1, 1 })
  H.eq(entry(book, 227, at(90200)).paidAt, nil)
end)

H.test("a Real from an NPC a Boss has paid from before goes to that Boss, not to the last kill", function()
  local db = {}
  local book = BossBook.Open(db, CHAR)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90000))
  book:Real(9019, "Blackrock Depths", at(90030))
  -- The next day (after a reload): Roccor, then Gerstahn; Roccor's corpse looted last.
  local nextDay = RESET + 3600
  local function tomorrow(now) return now, RESET + DAY - now end
  book = BossBook.Open(db, CHAR)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", tomorrow(nextDay))
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", tomorrow(nextDay + 100))
  H.eq(book:Real(9019, "Blackrock Depths", tomorrow(nextDay + 130)), 228)
  H.eq(book:PaidAt(227, tomorrow(nextDay + 200)), nil)
  H.eq(book:PaidAt(228, tomorrow(nextDay + 200)), nextDay + 130)
end)

H.test("a seeded Stratholme Boss knows its NPC: its Real is not taken by a later kill without one", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(480, "Nerub'enkan", "Stratholme", at(90000))
  book:Kill(2795, "Black Guard Swordsmith", "Stratholme", at(90060))
  -- Nerub'enkan's corpse (NPC 10437) looted only now.
  H.eq(book:Real(10437, "Stratholme", at(90090)), 480)
  H.eq({ entry(book, 2795, at(90100)).status, entry(book, 2795, at(90100)).paidAt }, { "no", nil })
end)

H.test("the seed teaches a Boss already in the book its NPC, keeping its status and the NPCs it learned", function()
  local db = { bosses = {
    -- From v0.2.5: Nerub'enkan killed, never credited; Baroness Anastari paid from a second NPC.
    [480] = { name = "Nerub'enkan", dungeon = "Stratholme", order = 1, status = "unknown", npcs = {} },
    [479] = { name = "Baroness Anastari", dungeon = "Stratholme", order = 2, status = "no", before = "yes",
      npcs = { [99999] = true } },
  } }
  local book = BossBook.Open(db, CHAR)
  book:Seed()
  H.eq({ db.bosses[480].status, db.bosses[480].npcs }, { "unknown", { [10437] = true } })
  H.eq({ db.bosses[479].status, db.bosses[479].before, db.bosses[479].npcs },
    { "no", "yes", { [99999] = true, [10436] = true } })
  book:Kill(480, "Nerub'enkan", "Stratholme", at(90000))
  book:Kill(2795, "Black Guard Swordsmith", "Stratholme", at(90060))
  H.eq(book:Real(10437, "Stratholme", at(90090)), 480)
end)

H.test("the seed gives no Boss an NPC another Boss has already learned", function()
  local db = { bosses = {
    -- A Real from Nerub'enkan's corpse once went to the Swordsmith.
    [2795] = { name = "Black Guard Swordsmith", dungeon = "Stratholme", order = 1, status = "yes", npcs = { [10437] = true } },
    [480] = { name = "Nerub'enkan", dungeon = "Stratholme", order = 2, status = "unknown", npcs = {} },
  } }
  BossBook.Open(db, CHAR):Seed()
  H.eq({ db.bosses[480].npcs, db.bosses[2795].npcs, db.bosses[2795].status },
    { {}, { [10437] = true, [11121] = true }, "yes" })
end)

H.test("a Real outside a dungeon from an unknown NPC, or with no kill to take it, goes to no Boss", function()
  local book = BossBook.Open({}, CHAR)
  H.eq(book:Real(9019, "Blackrock Depths", at(90000)), nil)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90000))
  H.eq(book:Real(1234, nil, at(90010)), nil)
  H.eq(book:Real(1234, "Lower Blackrock Spire", at(90010)), nil)
end)

H.test("a Boss marked no takes no Real as the last kill: the Real goes to the kill before it", function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(90000))
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90100))
  book:Toggle(228)
  H.eq(book:Real(9019, "Blackrock Depths", at(90130)), 227)
  H.eq({ entry(book, 228, at(90200)).status, entry(book, 228, at(90200)).paidAt }, { "no", nil })
end)

H.test("a Boss marked no stays no when a Real comes from an NPC it learned; a click puts it back", function()
  -- Hearthsinger Forresten once learned the NPC of a corpse without an encounter (a mis-credit).
  local book = BossBook.Open({}, CHAR)
  book:Kill(473, "Hearthsinger Forresten", "Stratholme", at(90000))
  book:Real(11143, "Stratholme", at(90030))
  book:Toggle(473)
  book:Kill(473, "Hearthsinger Forresten", "Stratholme", at(90100))
  H.eq(book:Real(11143, "Stratholme", at(90130)), nil)
  H.eq(entry(book, 473, at(90200)).status, "no")
  H.eq(book:Toggle(473), "yes")
end)

H.test("Paid Today ends at the daily reset; a kill from before the reset takes no Real after it", function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(RESET - 60))
  book:Real(9019, "Blackrock Depths", at(RESET - 30))
  H.eq(book:PaidAt(228, at(RESET - 1)), RESET - 30)
  local function tomorrow(now) return now, RESET + DAY - now end
  H.eq(book:PaidAt(228, tomorrow(RESET)), nil)
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(RESET - 20))
  H.eq(book:Real(1234, "Blackrock Depths", tomorrow(RESET + 10)), nil)
end)

H.test("per dungeon: Bosses that paid today of the yes Bosses; dungeons in the order first seen", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(234, "Fineous Darkvire", "Blackrock Depths", at(90000))
  book:Real(9056, "Blackrock Depths", at(90010))
  book:Kill(239, "Phalanx", "Blackrock Depths", at(90100))
  book:Real(9502, "Blackrock Depths", at(90110))
  book:Toggle(239) -- paid, then marked no: not a Real Boss any more
  book:Kill(9196, "Highlord Omokk", "Lower Blackrock Spire", at(90200))
  local list = {}
  for _, d in ipairs(book:Dungeons(at(90300))) do list[#list + 1] = d.name .. " " .. d.paid .. "/" .. d.reals end
  H.eq({ list[1], list[2], list[3], list[#list] },
    { "Blackrock Depths 1/9", "Stratholme 0/13", "Scholomance 0/13", "Lower Blackrock Spire 0/0" })
  H.eq(book:RealsToday(at(90300)), 2)
  H.eq(book:RealsToday(RESET + 10, DAY - 10), 0)
end)

H.test("the open Bosses of a dungeon: yes and unknown ones that have not paid today, in order", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  for _, id in ipairs({ 234, 232, 235, 236, 237, 238, 239 }) do book:Toggle(id) end
  book:Kill(244, "Magmus", "Blackrock Depths", at(90000))
  book:Real(9938, "Blackrock Depths", at(90010))
  book:Kill(9999, "A New Boss", "Blackrock Depths", at(90100))
  local open = {}
  for _, boss in ipairs(book:OpenIn("Blackrock Depths", at(90200))) do open[#open + 1] = boss.name end
  H.eq(open, { "Ambassador Flamelash", "Emperor Dagran Thaurissan", "A New Boss" })
  H.eq(book:OpenIn("Lower Blackrock Spire", at(90200)), {})
  H.eq(#book:OpenIn("Stratholme", at(90200)), 13) -- the seeded thirteen, not the four marked no
end)

H.test("the NPC ID of a loot source is the 6th field of a Creature or Vehicle GUID", function()
  H.eq(BossBook.NpcID("Creature-0-5250-230-12345-9019-00004F1A2B"), 9019)
  H.eq(BossBook.NpcID("Vehicle-0-5250-230-12345-9938-00004F1A2B"), 9938)
  H.eq(BossBook.NpcID("Player-5250-0A1B2C3D"), nil)
  H.eq(BossBook.NpcID("Item-0-0-0-0-0-0"), nil)
  H.eq(BossBook.NpcID("Creature-0-1-2"), nil)
  H.eq(BossBook.NpcID(nil), nil)
end)

H.test("a later kill keeps a Boss's name and dungeon as first known", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(244, "Magmus der Feuerfürst", "Schwarzfelstiefen", at(90000))
  local dungeons = book:Dungeons(at(90000))
  H.eq({ #dungeons, dungeons[1].name, dungeons[1].bosses[9].name }, { 13, "Blackrock Depths", "Magmus" })
end)

H.test("without a daily reset time from the client, today is the last 24 hours", function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", 1000)
  book:Real(9019, "Blackrock Depths", 1030)
  H.eq(book:PaidAt(228, 1030 + DAY - 1, nil), 1030)
  H.eq(book:PaidAt(228, 1030 + DAY + 1, nil), nil)
end)

H.test("a kill without a readable name keeps the Boss's name; a new one is named by its encounter", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(244, nil, "Blackrock Depths", at(90000))
  book:Kill(9999, nil, "Blackrock Depths", at(90100))
  local list = names(book:Dungeons(at(90100))[1])
  H.eq({ list[9], list[20] }, { "Magmus:yes", "Encounter 9999:unknown" })
  book:Kill(9999, "A New Boss", "Blackrock Depths", at(90200))
  H.eq(names(book:Dungeons(at(90200))[1])[20], "A New Boss:unknown")
end)

H.test("without a readable character a Real still teaches the Boss, but no Paid Today is recorded", function()
  local db = {}
  local book = BossBook.Open(db, nil)
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90000))
  H.eq(book:Real(9019, "Blackrock Depths", at(90030)), 228)
  local roccor, dungeon = entry(book, 228, at(90100))
  H.eq({ roccor.status, roccor.paidAt, dungeon.paid }, { "yes", nil, 0 })
  H.eq(book:RealsToday(at(90100)), 0)
  H.eq(db.paid, {})
  H.eq(BossBook.Open(db, CHAR):PaidAt(228, at(90100)), nil)
end)

H.test("a Boss as the Reminder needs it: name, dungeon, status and whether it Paid Today", function()
  local book = BossBook.Open({}, CHAR)
  book:Seed()
  book:Kill(9999, "A New Boss", "Blackrock Depths", at(90000))
  H.eq(book:Boss(9999, at(90000)), { id = 9999, name = "A New Boss", dungeon = "Blackrock Depths", status = "unknown",
    paid = false })
  book:Real(nil, "Blackrock Depths", at(90030))
  book:Toggle(234)
  H.eq({ book:Boss(9999, at(90100)).paid, book:Boss(9999, at(90100)).status }, { true, "yes" })
  H.eq(book:Boss(234, at(90100)).status, "no")
  H.eq(book:Boss(999, at(90100)), nil)
end)

H.test("whether a Boss may pay a Real: by its status, a dungeon with a Real Boss, else the boss, dungeon or player level",
  function()
  local book = BossBook.Open({}, CHAR)
  book:Kill(234, "Fineous Darkvire", "Blackrock Depths", at(90000))
  book:Real(9056, "Blackrock Depths", at(90010))
  book:Kill(227, "High Interrogator Gerstahn", "Blackrock Depths", at(90100))
  book:Kill(228, "Lord Roccor", "Blackrock Depths", at(90200))
  book:Toggle(228)
  book:Kill(2756, "Targorr the Dread", "Stormwind Stockade", at(90300))
  local function may(id, levels) return { book:MayPay(id, levels or {}) } end
  H.eq(may(234, { player = 30 }), { true, "Real Status yes" })
  H.eq(may(228, { boss = 60 }), { false, "Real Status no" })
  H.eq(may(227, { boss = 40, player = 30 }), { true, "Blackrock Depths has a Real boss" })
  H.eq(may(2756, { boss = 24, dungeon = 60, player = 60 }), { false, "boss level 24 < 52" })
  H.eq(may(2756, { boss = 52 }), { true, "boss level 52" })
  H.eq(may(2756, { boss = -1, player = 45 }), { true, "boss level ??" })
  H.eq(may(2756, { boss = -1 }), { true, "boss level ??" })
  -- "??" is only 10 levels above the player: for a level 30 it says nothing, the next level known decides.
  H.eq(may(2756, { boss = -1, dungeon = 35, player = 30 }), { false, "dungeon level 35 < 52" })
  H.eq(may(2756, { boss = -1, player = 30 }), { false, "player level 30 < 52" })
  H.eq(may(2756, { dungeon = 15, player = 60 }), { false, "dungeon level 15 < 52" })
  H.eq(may(2756, { player = 30 }), { false, "player level 30 < 52" })
  H.eq(may(2756, { player = 60 }), { true, "player level 60" })
  H.eq(may(2756), { true, "no level known" })
  H.eq(may(999), { false, "not in the book" })
end)

-- The Shaper's Terrace: Snowtalon, Cinder, Vitrix and Bolt were seeded as no and do pay Reals
-- (the player's Boss Book of 2026-12-19: all four yes, no NPC learned yet).
local SHAPERS_NO = { 3597, 3503, 3600, 3505 }

H.test("the seed has Snowtalon, Cinder, Vitrix and Bolt as yes, with no NPC", function()
  local db = {}
  BossBook.Open(db, CHAR):Seed()
  for _, id in ipairs(SHAPERS_NO) do
    H.eq({ db.bosses[id].status, next(db.bosses[id].npcs) }, { "yes", nil }, "boss " .. id)
  end
end)

H.test("an old book's no for the four Shaper's Terrace Bosses becomes yes once; their yes, NPCs and others stay", function()
  local db = { bosses = {
    [3503] = { name = "Cinder", dungeon = "The Shaper's Terrace", order = 1, status = "no", before = "unknown", npcs = {} },
    [3597] = { name = "Snowtalon", dungeon = "The Shaper's Terrace", order = 2, status = "yes", npcs = { [999001] = true } },
    [3505] = { name = "Bolt", dungeon = "The Shaper's Terrace", order = 3, status = "unknown", npcs = {} },
    [3600] = { name = "Vitrix", dungeon = "The Shaper's Terrace", order = 4, status = "no", npcs = {} },
    [228] = { name = "Lord Roccor", dungeon = "Blackrock Depths", order = 5, status = "no", npcs = {} },
  } }
  BossBook.Open(db, CHAR):Seed()
  local b = db.bosses
  H.eq({ b[3503].status, b[3503].before, b[3505].status, b[3600].status }, { "yes", nil, "yes", "yes" })
  H.eq({ b[3597].status, b[3597].npcs }, { "yes", { [999001] = true } }) -- a known yes keeps what it learned
  H.eq(b[228].status, "no") -- not one of the four
end)

H.test("after the correction the player may mark a Shaper's Terrace Boss no again: later logins keep it", function()
  local db = {}
  local book = BossBook.Open(db, CHAR)
  book:Seed()
  H.eq(book:Toggle(3503), "no")
  book:Seed()
  BossBook.Open(db, CHAR):Seed()
  H.eq(db.bosses[3503].status, "no")
  H.eq(book:Toggle(3503), "yes")
end)

H.test("a corrected Shaper's Terrace Boss learns its corpse from the first Real after its kill", function()
  local book = BossBook.Open({ bosses = {
    [3600] = { name = "Vitrix", dungeon = "The Shaper's Terrace", order = 1, status = "no", npcs = {} },
  } }, CHAR)
  book:Seed()
  book:Kill(3600, "Vitrix", "The Shaper's Terrace", at(90000))
  H.eq(book:Real(262000, "The Shaper's Terrace", at(90010)), 3600)
  book:Kill(3502, "Nanaya", "The Shaper's Terrace", at(91000))
  H.eq(book:Real(262000, "The Shaper's Terrace", at(91010)), 3600) -- by its NPC, not the last kill
end)
