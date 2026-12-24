-- Drop model: a game drop from the loot history (C_LootHistory) read into a
-- Drop with its Picks, Rolls, Winner or All Passed.
local H = require("harness")
local ns = H.loadCore()
local Drop = ns.Drop

-- Enum.EncounterLootDropRollState as the client reports it (retail values).
local S = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, NoRoll = 4, Pass = 5 }
local THUNDERFURY = "|cffff8000|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"

local function context(extra)
  local ctx = { states = S, isSecret = function() return false end }
  for k, v in pairs(extra or {}) do ctx[k] = v end
  return ctx
end

local function roller(name, class, state, roll)
  return { playerName = name, playerClass = class, state = state, roll = roll }
end

-- "pick: name roll*, name ..." per group, for compact expectations.
local function picks(drop)
  local lines = {}
  for _, group in ipairs(drop.groups) do
    local names = {}
    for _, p in ipairs(group.players) do
      names[#names + 1] = p.name .. (p.roll and (" " .. p.roll) or "") .. (p.isWinner and "*" or "")
    end
    lines[#lines + 1] = group.pick .. ": " .. table.concat(names, ", ")
  end
  return lines
end

io.write("Drop\n")

H.test("each player lands in the group of their Pick", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {
    roller("Ann", "MAGE", S.Pass), roller("Bob", "WARRIOR", S.NeedMainSpec, 50),
    roller("Cid", "ROGUE", S.NoRoll), roller("Dee", "PRIEST", S.Greed, 20),
  } }, context())
  H.eq(picks(d), { "Need: Bob 50", "Greed: Dee 20", "Pass: Ann", "Waiting: Cid" })
end)

H.test("both Need states count as Need, Transmog as Greed", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {
    roller("Ann", "MAGE", S.NeedOffSpec, 10), roller("Bob", "WARRIOR", S.NeedMainSpec, 50),
    roller("Cid", "ROGUE", S.Transmog, 30), roller("Dee", "PRIEST", S.Greed, 20),
  } }, context())
  H.eq(picks(d), { "Need: Bob 50, Ann 10", "Greed: Cid 30, Dee 20" })
end)

H.test("within a Pick the highest Roll comes first, players without a Roll last, then by name", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {
    roller("Zed", "MAGE", S.Greed), roller("Bob", "WARRIOR", S.Greed, 12), roller("Ann", "ROGUE", S.Greed),
    roller("Cid", "PRIEST", S.Greed, 99), roller("Eve", "DRUID", S.NoRoll), roller("Dan", "DRUID", S.NoRoll),
  } }, context())
  H.eq(picks(d), { "Greed: Cid 99, Bob 12, Ann, Zed", "Waiting: Dan, Eve" })
end)

H.test("a Drop with Picks still Waiting is running: no Winner, not All Passed, not finished", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {
    roller("Bob", "WARRIOR", S.NeedMainSpec, 50), roller("Cid", "ROGUE", S.NoRoll),
  } }, context())
  H.eq({ d.winner, d.allPassed, d.finished }, { nil, false, false })
end)

H.test("a player still without a Pick once the Drop is finished could not roll: No Roll, not Waiting", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY,
    winner = { playerName = "Bob", playerClass = "WARRIOR", roll = 50, state = S.NeedMainSpec, isWinner = true },
    rollInfos = {
      roller("Bob", "WARRIOR", S.NeedMainSpec, 50), roller("Cid", "ROGUE", S.NoRoll), roller("Ann", "MAGE", S.Pass),
    } }, context())
  H.eq(picks(d), { "Need: Bob 50*", "Pass: Ann", "No Roll: Cid" })
end)

H.test("an All Passed Drop also shows the players who could not roll as No Roll", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, allPassed = true, rollInfos = {
    roller("Ann", "MAGE", S.Pass), roller("Cid", "ROGUE", S.NoRoll),
  } }, context())
  H.eq(picks(d), { "Pass: Ann", "No Roll: Cid" })
end)

H.test("a Drop with a Winner is finished and marks the Winner among the Picks", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY,
    winner = { playerName = "Bob", playerClass = "WARRIOR", roll = 50, state = S.NeedMainSpec, isWinner = true },
    rollInfos = {
      roller("Ann", "MAGE", S.NeedOffSpec, 80), roller("Bob", "WARRIOR", S.NeedMainSpec, 50),
      roller("Dee", "PRIEST", S.Greed, 99),
    } }, context())
  H.eq({ d.winner, d.allPassed, d.finished }, { { name = "Bob", class = "WARRIOR" }, false, true })
  H.eq(picks(d), { "Need: Bob 50*, Ann 80", "Greed: Dee 99" })
end)

H.test("two players with the same Roll: the Winner comes first, whatever the names", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY,
    winner = { playerName = "Zed", playerClass = "MAGE", roll = 92, state = S.NeedMainSpec, isWinner = true },
    rollInfos = {
      roller("Ann", "MAGE", S.NeedMainSpec, 92), roller("Zed", "MAGE", S.NeedMainSpec, 92),
      roller("Bob", "WARRIOR", S.NeedMainSpec, 92),
    } }, context())
  H.eq(picks(d), { "Need: Zed 92*, Ann 92, Bob 92" })
end)

H.test("a Winner without a Roll still comes first in their Pick", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY,
    winner = { playerName = "Zed", playerClass = "MAGE" },
    rollInfos = { roller("Ann", "MAGE", S.Greed, 40), roller("Zed", "MAGE", S.Greed) } }, context())
  H.eq(picks(d), { "Greed: Zed*, Ann 40" })
end)

H.test("a Drop everyone passed on is All Passed and finished, with no Winner", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, allPassed = true, rollInfos = {
    roller("Ann", "MAGE", S.Pass), roller("Bob", "WARRIOR", S.Pass),
  } }, context())
  H.eq({ d.winner, d.allPassed, d.finished }, { nil, true, true })
  H.eq(picks(d), { "Pass: Ann, Bob" })
end)

H.test("a Drop carries its item link and itemID", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {} }, context())
  H.eq({ d.itemLink, d.itemID }, { THUNDERFURY, 19019 })
end)

-- Secret values: the client hides some values from AddOns (issecretvalue).
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
local function secretContext() return context({ isSecret = function(v) return v == SECRET end }) end

H.test("secret names, Picks and Rolls read as \"?\", a secret class as none", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = {
    roller(SECRET, "MAGE", S.Greed, 40), roller("Bob", SECRET, S.Greed, SECRET), roller("Cid", "ROGUE", SECRET),
  } }, secretContext())
  H.eq(picks(d), { "Greed: ? 40, Bob ?", "?: Cid" })
  H.eq(d.groups[1].players[2].class, nil)
end)

H.test("a secret item link reads as \"?\" without an itemID", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = SECRET, rollInfos = {} }, secretContext())
  H.eq({ d.itemLink, d.itemID }, { "?", nil })
end)

H.test("a secret Winner name still marks the Winner the game flags; a secret allPassed is not All Passed", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, allPassed = SECRET,
    winner = { playerName = SECRET, playerClass = "WARRIOR" },
    rollInfos = { { playerName = "Bob", playerClass = "WARRIOR", state = S.NeedMainSpec, roll = 50, isWinner = true } },
  }, secretContext())
  H.eq({ d.winner, d.allPassed, d.finished }, { { name = "?", class = "WARRIOR" }, false, true })
  H.eq(picks(d), { "Need: Bob 50*" })
end)

H.test("a Pick state the Module does not know reads as \"?\", the player is kept", function()
  local d = Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, rollInfos = { roller("Ann", "MAGE", 42) } },
    context())
  H.eq(picks(d), { "?: Ann" })
end)

-- A Drop won by `winner`, with these rollInfos: whether its Picks name the Winner.
local function named(winner, ...)
  return Drop.WinnerNamed(Drop.Read({ lootListID = 1, itemHyperlink = THUNDERFURY, winner = winner, rollInfos = { ... } },
    secretContext()))
end
local function flagged(name)
  return { playerName = name, playerClass = "WARRIOR", state = S.NeedMainSpec, roll = 50, isWinner = true }
end

H.test("the Picks name the Winner when a player among them is marked", function()
  H.eq(named({ playerName = "Bob" }, roller("Ann", "MAGE", S.Pass), roller("Bob", "WARRIOR", S.NeedMainSpec, 50)), true)
  H.eq(named({ playerName = SECRET }, flagged("Bob")), true) -- only the Winner's own field is hidden
end)

H.test("the Picks do not name the Winner: missing among the players, or their name hidden there; no Winner yet", function()
  H.eq(named({ playerName = "Bob" }, roller("Ann", "MAGE", S.Pass)), false)
  H.eq(named({ playerName = "Bob" }), false)
  H.eq(named({ playerName = "Bob" }, flagged(SECRET)), false)
  H.eq(named(nil, roller("Ann", "MAGE", S.NeedMainSpec, 50)), false)
end)

H.test("a Winner whose name is hidden everywhere is named by their marked \"?\"; without one they are not", function()
  H.eq(named({ playerName = SECRET }, flagged(SECRET)), true)
  H.eq(named({ playerName = SECRET }, roller(SECRET, "MAGE", S.Greed, 5)), false)
end)

-- An encounter of the loot history and its drops.
local BINDINGS = "|cffff8000|Hitem:18563::::::::60:::::|h[Bindings of the Windseeker]|h|r"
local function gameDrop(listID, link, extra)
  local d = { lootListID = listID, itemHyperlink = link, rollInfos = {} }
  for k, v in pairs(extra or {}) do d[k] = v end
  return d
end
local function keys(drops)
  local out = {}
  for i, d in ipairs(drops) do out[i] = d.key end
  return out
end

H.test("each Drop of an encounter gets a key of encounter, loot list entry and item", function()
  local drops = Drop.ReadEncounter({ encounterID = 672, encounterName = "Garr" },
    { gameDrop(1, THUNDERFURY), gameDrop(2, BINDINGS) }, context())
  H.eq(keys(drops), { "672:1:19019", "672:2:18563" })
end)

-- BINDINGS under loot list entry 3, Ann's Greed `roll` winning it over Bob's 5.
local function wonBy(roll)
  return gameDrop(3, BINDINGS, { winner = roller("Ann", "MAGE", S.Greed, roll),
    rollInfos = { roller("Ann", "MAGE", S.Greed, roll), roller("Bob", "WARRIOR", S.Greed, 5) } })
end

H.test("two copies of one item under one loot list entry stay two Drops with their own keys", function()
  local drops = Drop.ReadEncounter({ encounterID = 672 },
    { wonBy(93), gameDrop(3, THUNDERFURY), wonBy(40) }, context())
  H.eq(keys(drops), { "672:3:18563", "672:3:19019", "672:3:18563#2" })
end)

H.test("a Drop the game reports twice (same entry, item and Rolls) is one Drop", function()
  local drops = Drop.ReadEncounter({ encounterID = 0 },
    { wonBy(93), gameDrop(3, THUNDERFURY), wonBy(93), wonBy(40), wonBy(40) }, context())
  H.eq(keys(drops), { "0:3:18563", "0:3:19019", "0:3:18563#2" })
end)

H.test("a running Drop the game reports twice is one Drop, as long as its Picks are the same", function()
  local function running(state) return gameDrop(3, BINDINGS, { rollInfos = { roller("Ann", "MAGE", state) } }) end
  H.eq(keys(Drop.ReadEncounter({ encounterID = 0 }, { running(S.NoRoll), running(S.NoRoll) }, context())), { "0:3:18563" })
  H.eq(keys(Drop.ReadEncounter({ encounterID = 0 }, { running(S.Greed), running(S.NoRoll) }, context())),
    { "0:3:18563", "0:3:18563#2" })
end)

H.test("the same item with the same Rolls under another loot list entry, or a hidden one, is a Drop of its own", function()
  H.eq(#Drop.ReadEncounter({ encounterID = 0 }, { gameDrop(3, BINDINGS), gameDrop(4, BINDINGS) }, context()), 2)
  H.eq(#Drop.ReadEncounter({ encounterID = 0 }, { gameDrop(SECRET, BINDINGS), gameDrop(SECRET, BINDINGS) },
    secretContext()), 2)
  H.eq(#Drop.ReadEncounter({ encounterID = 0 }, { gameDrop(3, SECRET), gameDrop(3, SECRET) }, secretContext()), 2)
end)

H.test("WoW Forever's lootListKey counts as the loot list entry", function()
  local drops = Drop.ReadEncounter({ encounterID = 672 }, { { lootListKey = 4, itemHyperlink = BINDINGS } }, context())
  H.eq(keys(drops), { "672:4:18563" })
end)

H.test("a Drop knows its boss (the encounter's name) and zone when the game names them", function()
  local drops = Drop.ReadEncounter({ encounterID = 672, encounterName = "Garr" }, { gameDrop(1, BINDINGS) },
    context({ zone = "Molten Core" }))
  H.eq({ drops[1].boss, drops[1].zone }, { "Garr", "Molten Core" })
  drops = Drop.ReadEncounter({ encounterID = 9, encounterName = "" }, { gameDrop(1, BINDINGS) }, context())
  H.eq({ drops[1].boss, drops[1].zone }, { nil, nil })
end)

H.test("a Drop knows its boss kill: the encounter's ID and start time when the game gives them", function()
  local drops = Drop.ReadEncounter({ encounterID = 672, startTime = 1764964380 }, { gameDrop(1, BINDINGS) }, context())
  H.eq({ drops[1].encounterID, drops[1].encounterStart }, { 672, 1764964380 })
  drops = Drop.ReadEncounter({ encounterID = SECRET, startTime = SECRET }, { gameDrop(1, BINDINGS) }, secretContext())
  H.eq({ drops[1].encounterID, drops[1].encounterStart }, { nil, nil })
end)

H.test("secret or missing encounter and loot list values read as \"?\" in the key, a secret boss as none", function()
  local drops = Drop.ReadEncounter({ encounterID = SECRET, encounterName = SECRET },
    { gameDrop(SECRET, BINDINGS), { rollInfos = {} } }, secretContext())
  H.eq(keys(drops), { "?:?:18563", "?:?:?" })
  H.eq(drops[1].boss, nil)
end)

H.test("an encounter without a drop list has no Drops", function()
  H.eq(Drop.ReadEncounter({ encounterID = 672 }, nil, context()), {})
end)
