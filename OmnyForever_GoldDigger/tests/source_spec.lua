-- The Source of looted items and money: read from the loot slots' GUIDs,
-- and which Source a later loot message belongs to.
local H = require("harness")
local ns = H.loadCore()
local Source = ns.Source

io.write("Source\n")

local SATYR = "Creature-0-3110-1-1234-7105-0000ABCDEF"
local VEIN = "GameObject-0-3110-1-1234-324-0000ABCDEF"

H.test("a GUID says the kind of Source and its NPC or object ID", function()
  H.eq(Source.FromGUID(SATYR), { kind = "mob", id = 7105, guid = SATYR })
  H.eq(Source.FromGUID(SATYR, false, true), { kind = "gather", id = 7105, guid = SATYR })
  H.eq(Source.FromGUID(VEIN), { kind = "object", id = 324, guid = VEIN })
  H.eq(Source.FromGUID("Item-3110-0-4000000ABCDEF").kind, "container")
  H.eq(Source.FromGUID(VEIN, true).kind, "fishing")
  H.eq(Source.FromGUID("Player-3110-0ABC").kind, "other")
  H.eq(Source.FromGUID(nil).kind, "other")
end)

local satyr, vein = { kind = "mob", id = 7105 }, { kind = "object", id = 324 }

H.test("a loot message takes its item from the window that held it", function()
  local pending = {}
  Source.Window(pending, {
    { item = 14047, from = { { source = satyr, quantity = 2 } } },
    { item = 10620, from = { { source = vein, quantity = 3 } } },
  }, 1000)
  H.eq(Source.TakeItem(pending, 10620, 3, 1001), { { source = vein, count = 3 } })
  H.eq(Source.TakeItem(pending, 14047, 2, 1001), { { source = satyr, count = 2 } })
  H.eq(Source.TakeItem(pending, 14047, 1, 1002), { { source = Source.OTHER, count = 1 } })
end)

H.test("an item no window holds that was rolled on (in the last 5 minutes) was won by a roll", function()
  local pending, rolls = {}, {}
  Source.Rolled(rolls, 7717, 1000)
  Source.Rolled(rolls, 7717, 1000) -- the same roll seen twice (START_LOOT_ROLL and "You won")
  Source.Rolled(rolls, 4500, 1000)
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 } } } }, 1000)
  H.eq(Source.TakeItem(pending, 14047, 1, 1001, rolls), { { source = satyr, count = 1 } })
  H.eq(Source.TakeItem(pending, 7717, 1, 1030, rolls), { { source = Source.ROLL, count = 1 } })
  H.eq(Source.TakeItem(pending, 7717, 1, 1031, rolls), { { source = Source.OTHER, count = 1 } })
  H.eq(Source.TakeItem(pending, 4500, 1, 1000 + Source.ROLL_AGE + 1, rolls), { { source = Source.OTHER, count = 1 } })
  H.eq(Source.TakeItem(pending, 14047, 1, 1002), { { source = Source.OTHER, count = 1 } }) -- without rolls as before
end)

H.test("an item from two corpses (area loot) is shared by their quantities", function()
  local pending, other = {}, { kind = "mob", id = 9 }
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 }, { source = other, quantity = 2 } } } }, 1000)
  H.eq(Source.TakeItem(pending, 14047, 3, 1000), { { source = satyr, count = 1 }, { source = other, count = 2 } })
end)

H.test("an item nothing is pending for, or whose window is too old, comes from OTHER", function()
  local pending = {}
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 } } } }, 1000)
  Source.Closed(pending, nil, 1000)
  H.eq(Source.TakeItem(pending, 14047, 1, 1000 + Source.MAX_AGE + 1), { { source = Source.OTHER, count = 1 } })
  H.eq(#pending, 0)
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 } } } }, 2000) -- never closed
  H.eq(Source.TakeItem(pending, 14047, 1, 2000 + Source.MAX_OPEN + 1), { { source = Source.OTHER, count = 1 } })
end)

H.test("looted money goes to the coin of the oldest window, shared by the amounts", function()
  local pending, other = {}, { kind = "mob", id = 9 }
  Source.Window(pending, { { money = true, from = { { source = satyr, quantity = 100 }, { source = other, quantity = 300 } } } }, 1000)
  H.eq(Source.TakeMoney(pending, 400, 1000), { { source = satyr, copper = 100 }, { source = other, copper = 300 } })
  H.eq(Source.TakeMoney(pending, 50, 1000), { { source = Source.OTHER, copper = 50 } })
end)

H.test("money without amounts is shared equally, the rest to the last", function()
  local pending, other = {}, { kind = "mob", id = 9 }
  Source.Window(pending, { { money = true, from = { { source = satyr }, { source = other } } } }, 1000)
  H.eq(Source.TakeMoney(pending, 5, 1000), { { source = satyr, copper = 2 }, { source = other, copper = 3 } })
end)

H.test("what is taken from a window carries the window's Place and group", function()
  local pending, place = {}, { mapID = 1448, subzone = "Irontree Woods" }
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 } } },
    { money = true, from = { { source = satyr, quantity = 10 } } } }, 1000, { place = place, group = true })
  H.eq(Source.TakeItem(pending, 14047, 1, 1001), { { source = satyr, count = 1, place = place, group = true } })
  H.eq(Source.TakeMoney(pending, 10, 1001), { { source = satyr, copper = 10, place = place, group = true } })
end)

H.test("money no window has coin for goes to the fallback (a share of the group's loot)", function()
  H.eq(Source.TakeMoney({}, 70, 1000, Source.SHARE), { { source = Source.SHARE, copper = 70 } })
  H.eq(Source.TakeMoney({}, 70, 1000), { { source = Source.OTHER, copper = 70 } })
end)

H.test("what was left in a closed window cannot take a later loot message (when the client said which slots were looted)", function()
  local pending = {}
  Source.Window(pending, {
    { item = 14047, index = 1, from = { { source = satyr, quantity = 2 } } },
    { money = true, index = 2, from = { { source = satyr, quantity = 50 } } },
  }, 1000)
  Source.Cleared(pending, 2) -- the coin taken, the cloth left
  Source.Closed(pending)
  H.eq(Source.TakeItem(pending, 14047, 2, 1002), { { source = Source.OTHER, count = 2 } })
  H.eq(Source.TakeMoney(pending, 50, 1002)[1].source, satyr)
end)

H.test("a client that says nothing of cleared slots keeps the window as it was", function()
  local pending = {}
  Source.Window(pending, { { item = 14047, index = 1, from = { { source = satyr, quantity = 2 } } } }, 1000)
  Source.Closed(pending)
  H.eq(Source.TakeItem(pending, 14047, 2, 1002), { { source = satyr, count = 2 } })
end)

-- The per-load memory of opened corpses and objects (Source.Memory, Open, Closed).
local function window(pending, memory, guid, slots, now, cleared)
  local list = {}
  for i = 1, slots do list[i] = { item = 14047, index = i, from = { { source = satyr, quantity = 1, guid = guid } } } end
  Source.Window(pending, list, now)
  for _, i in ipairs(cleared) do Source.Cleared(pending, i) end
  Source.Closed(pending, memory, now)
end

H.test("a corpse opened again with loot left in it stays a mob and counts as looted once", function()
  local memory, pending = Source.Memory(), {}
  local src, counts = Source.Open(memory, SATYR)
  H.eq({ src.kind, counts }, { "mob", true })
  window(pending, memory, SATYR, 2, 1000, { 1 }) -- one slot left (bags full)
  src, counts = Source.Open(memory, SATYR)
  H.eq({ src.kind, counts }, { "mob", false })
end)

H.test("a corpse emptied and opened again is gathered (skinned), counted once as that", function()
  local memory, pending = Source.Memory(), {}
  Source.Open(memory, SATYR)
  window(pending, memory, SATYR, 2, 1000, { 1, 2 })
  local src, counts = Source.Open(memory, SATYR)
  H.eq({ src.kind, src.id, counts }, { "gather", 7105, true })
  window(pending, memory, SATYR, 1, 1005, {})
  src, counts = Source.Open(memory, SATYR)
  H.eq({ src.kind, counts }, { "gather", false })
end)

H.test("an ore vein mined in several windows counts as one node", function()
  local memory, pending = Source.Memory(), {}
  local looted = 0
  for t = 1, 3 do
    local src, counts = Source.Open(memory, VEIN)
    H.eq(src.kind, "object")
    if counts then looted = looted + 1 end
    window(pending, memory, VEIN, 1, 1000 + t, { 1 })
  end
  H.eq(looted, 1)
end)

H.test("containers (one GUID per stack) and fishing count every window", function()
  local memory, clam = Source.Memory(), "Item-3110-0-4000000ABCDEF"
  H.eq({ select(2, Source.Open(memory, clam)), select(2, Source.Open(memory, clam)) }, { true, true })
  H.eq({ select(2, Source.Open(memory, VEIN, true)), select(2, Source.Open(memory, VEIN, true)) }, { true, true })
end)

H.test("a window closed with no slot cleared is not emptied once the client has reported cleared slots", function()
  local memory, pending = Source.Memory(), {}
  local OTHER_SATYR = "Creature-0-3110-1-1234-7105-0000FFFFFF"
  window(pending, memory, OTHER_SATYR, 1, 990, { 1 }) -- the client reports cleared slots
  Source.Open(memory, SATYR)
  window(pending, memory, SATYR, 1, 1000, {})
  H.eq(Source.Open(memory, SATYR).kind, "mob")
end)

H.test("a client that never reports cleared slots: a closed window counts as emptied", function()
  local memory, pending = Source.Memory(), {}
  Source.Open(memory, SATYR)
  window(pending, memory, SATYR, 1, 1000, {})
  H.eq(Source.Open(memory, SATYR).kind, "gather")
end)

H.test("a window's slots wait from its closing, however long it was open", function()
  local pending = {}
  Source.Window(pending, { { item = 14047, index = 1, from = { { source = satyr, quantity = 1 } } } }, 1000)
  Source.Cleared(pending, 1)
  H.eq(Source.TakeItem(pending, 14047, 0, 1030), {}) -- open for 30 s: not dropped
  Source.Closed(pending, nil, 1030)
  H.eq(Source.TakeItem(pending, 14047, 1, 1031), { { source = satyr, count = 1 } })
end)

H.test("what a loot message would be credited to can be looked at without taking it (Auto-start asks)", function()
  local pending, pouch = {}, { kind = "container" }
  Source.Window(pending, { { money = true, from = { { source = pouch, quantity = 1333 } } },
    { item = 14047, from = { { source = satyr, quantity = 1 } } } }, 1000)
  H.eq({ Source.PeekMoney(pending, 1001), Source.PeekItem(pending, 14047, 1001), Source.PeekItem(pending, 2589, 1001) },
    { pouch, satyr, nil })
  H.eq(Source.TakeMoney(pending, 1333, 1001), { { source = pouch, copper = 1333 } }) -- nothing was taken by looking
  H.eq(Source.PeekMoney(pending, 1001), nil)
end)

-- Used up (0.15.2): which item a window from an item (disenchanting,
-- a clam, a lockbox) used up.
H.test("an item closed with loot left in it counts once, the next of its stack again", function()
  local memory, clam = Source.Memory(), "Item-3110-0-4000000ABCDEF"
  memory.clears = true
  local function window(slots, cleared)
    local _, counts = Source.Open(memory, clam)
    local pending, list = {}, {}
    for i = 1, slots do list[i] = { index = i, item = 5503, from = { { source = { kind = "container" }, quantity = 1, guid = clam } } } end
    Source.Window(pending, list, 1000)
    for i = 1, cleared do Source.Cleared(pending, i) end
    Source.Closed(pending, memory, 1000)
    return counts
  end
  H.eq({ window(2, 0), window(2, 1), window(1, 1), window(1, 1) }, { true, false, false, true })
end)

H.test("the consumed item is the one the window's item GUID names", function()
  H.eq(Source.ConsumedItem(9999, { id = 5523, at = 1000 }, 1002), 9999)
end)

H.test("without an item ID from the GUID, it is the bag item used last, if just now", function()
  H.eq(Source.ConsumedItem(nil, { id = 5523, at = 1000 }, 1002), 5523)
  H.eq(Source.ConsumedItem(nil, { id = 5523, at = 1000 }, 1000 + Source.USED_AGE + 1), nil)
  H.eq(Source.ConsumedItem(nil, nil, 1000), nil)
end)

-- Loot left in a corpse on purpose (InstaYoink's Boss mail): the game mails it.
local BOSS = "Creature-0-33127-209-13801923-8127-21A3C8DEE5"
local boss = { kind = "mob", id = 8127 }
local function bossWindow(pending, memory, now, group)
  Source.Window(pending, {
    { index = 1, item = 1520, from = { { source = boss, quantity = 1, guid = BOSS } } },
    { index = 2, item = 9639, link = "[Hand]", from = { { source = boss, quantity = 1, guid = BOSS } } },
  }, now, { place = "ZF", group = group }, memory)
end

H.test("an item left in a boss's corpse on purpose counts when the window closes, once", function()
  local pending, memory = {}, Source.Memory()
  bossWindow(pending, memory, 1000)
  Source.Cleared(pending, 1)
  H.eq(Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000),
    { { id = 9639, link = "[Hand]", count = 1, source = boss, drops = 1, place = "ZF" } })
  H.eq(Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000), {}, "asked twice")
  Source.Closed(pending, memory, 1001)
  -- The same corpse opened again with the item still in it, closed again.
  Source.Window(pending, { { index = 1, item = 9639, from = { { source = boss, quantity = 1, guid = BOSS } } } }, 1020, {}, memory)
  H.eq(Source.Left(pending, memory, { { slot = 1, id = 9639 } }, 1000), {}, "the corpse opened again")
end)

H.test("an item counted in its corpse and taken by hand later is not counted again", function()
  local pending, memory = {}, Source.Memory()
  bossWindow(pending, memory, 1000)
  Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000)
  Source.Closed(pending, memory, 1001)
  Source.Window(pending, { { index = 1, item = 9639, from = { { source = boss, quantity = 1, guid = BOSS } } } }, 1020, {}, memory)
  H.eq(Source.PeekCounted(pending, 9639, 1, 1021), 1)
  Source.Cleared(pending, 1)
  H.eq(Source.TakeItem(pending, 9639, 1, 1021, nil, memory), { { source = boss, count = 1, counted = true } })
  H.eq(Source.PeekCounted(pending, 9639, 1, 1022), 0, "taken")
end)

H.test("not counted: a slot looted after all, another item in the slot, a group, a hidden corpse, a chest", function()
  local pending, memory = {}, Source.Memory()
  bossWindow(pending, memory, 1000)
  Source.Cleared(pending, 2)
  H.eq(Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000), {}, "taken by hand before the window closed")
  H.eq(Source.Left(pending, memory, { { slot = 1, id = 9639 } }, 1000), {}, "the slot holds another item")
  pending = {}
  bossWindow(pending, memory, 1500)
  H.eq(Source.PeekCounted(pending, 9639, 1, 1000), 0)
  pending = {}
  bossWindow(pending, memory, 2000, true)
  H.eq(Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000), {}, "in a group")
  pending = {}
  Source.Window(pending, { { index = 1, item = 9639, from = { { source = { kind = "hidden" } } } } }, 3000, {}, memory)
  H.eq(Source.Left(pending, memory, { { slot = 1, id = 9639 } }, 1000), {}, "the client hides the corpse")
  pending = {}
  Source.Window(pending, { { index = 1, item = 9639, from = { { source = vein, guid = VEIN } } } }, 4000, {}, memory)
  H.eq(Source.Left(pending, memory, { { slot = 1, id = 9639 } }, 1000), {}, "no mob")
  H.eq(Source.Left(pending, memory, nil, 1000), {})
  H.eq(Source.Left({}, memory, { { slot = 1, id = 9639 } }, 1000), {})
end)

H.test("a corpse counted before a /reload is not counted again; one of the day before is forgotten", function()
  local pending, memory = {}, Source.Memory()
  bossWindow(pending, memory, 1000)
  Source.Left(pending, memory, { { slot = 2, id = 9639 } }, 1000)
  local again = Source.Memory()
  again.left = Source.KeptLeft(memory.left, 1100)
  pending = {}
  bossWindow(pending, again, 1100)
  H.eq(Source.Left(pending, again, { { slot = 2, id = 9639 } }, 1100), {})
  H.eq(Source.PeekCounted(pending, 9639, 1, 1100), 1, "taken by hand after the /reload")
  H.eq(Source.KeptLeft(memory.left, 1000 + Source.LEFT_AGE), {})
  H.eq(Source.KeptLeft("odd", 1000), {})
  H.eq(Source.KeptLeft({ [1] = {}, a = 2, b = {} }, 1000), {})
end)
