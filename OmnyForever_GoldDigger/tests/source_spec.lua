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

H.test("an item from two corpses (area loot) is shared by their quantities", function()
  local pending, other = {}, { kind = "mob", id = 9 }
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 }, { source = other, quantity = 2 } } } }, 1000)
  H.eq(Source.TakeItem(pending, 14047, 3, 1000), { { source = satyr, count = 1 }, { source = other, count = 2 } })
end)

H.test("an item nothing is pending for, or whose window is too old, comes from OTHER", function()
  local pending = {}
  Source.Window(pending, { { item = 14047, from = { { source = satyr, quantity = 1 } } } }, 1000)
  H.eq(Source.TakeItem(pending, 14047, 1, 1000 + Source.MAX_AGE + 1), { { source = Source.OTHER, count = 1 } })
  H.eq(#pending, 0)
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
