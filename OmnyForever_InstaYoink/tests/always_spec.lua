-- Core/Always.lua: what /yoink always takes, the BoP items recently Left
-- Behind and the bags' items the tab's picker offers, and how its grid scrolls.
local H = require("harness")
local ns = H.loadCore()
local Always = ns.Always

print("Always Yoink")

local MOTE = "|cff1eff00|Hitem:1000013::::::::60:::::|h[Mote of Unstable Magic]|h|r"

H.test("an item link, an item ID or a link-like text gives the item ID", function()
  H.eq({ Always.ParseID(MOTE), Always.ParseID("12345"), Always.ParseID("  12345 "), Always.ParseID("item:2589:0") },
    { 1000013, 12345, 12345, 2589 })
end)

H.test("a name, nothing, 0 or no text gives no item ID (a name is the client's to look up)", function()
  H.eq({ Always.ParseID("Scourgestone"), Always.ParseID(""), Always.ParseID("0"), Always.ParseID(nil),
    Always.ParseID(12) }, {})
end)

H.test("the BoP items recently Left Behind: newest first", function()
  local r = Always.Recent.New()
  r:Add({ id = 1, link = "a" })
  r:Add({ id = 2, link = "b" })
  H.eq(r:List(), { { id = 2, link = "b" }, { id = 1, link = "a" } })
end)

H.test("the same item again moves to the top once, with its newest link", function()
  local r = Always.Recent.New()
  r:Add({ id = 1, link = "a" })
  r:Add({ id = 2, link = "b" })
  r:Add({ id = 1, link = "a2" })
  H.eq(r:List(), { { id = 1, link = "a2" }, { id = 2, link = "b" } })
end)

H.test("at most 8 are remembered, the oldest goes; an entry without item ID is not", function()
  local r = Always.Recent.New()
  for i = 1, 10 do r:Add({ id = i }) end
  r:Add({ link = "no id" })
  local ids = {}
  for _, e in ipairs(r:List()) do ids[#ids + 1] = e.id end
  H.eq(ids, { 10, 9, 8, 7, 6, 5, 4, 3 })
  H.eq(Always.Recent.MAX, 8)
end)

-- The picker: what the tab's grid offers from the bags.
local function bag(...)
  local items = {}
  for _, pair in ipairs({ ... }) do items[#items + 1] = { id = pair[1], bind = pair[2] } end
  return items
end

H.test("the picker offers the bags' items, BoP first, each in bag order", function()
  H.eq(Always.Candidates(bag({ 10, 0 }, { 20, 1 }, { 30, 2 }, { 40, 1 }, { 50 }), {}), { 20, 40, 10, 30, 50 })
end)

H.test("an item shows once, however many stacks; one on the list is not offered", function()
  H.eq(Always.Candidates(bag({ 20, 1 }, { 10, 0 }, { 20, 1 }, { 10, 0 }, { 40, 1 }), { [40] = true }), { 20, 10 })
end)

H.test("BoP only: the other items are left out (a bind type not known yet is no BoP)", function()
  H.eq(Always.Candidates(bag({ 10, 0 }, { 20, 1 }, { 30, 2 }, { 50 }, { 40, 1 }), { [20] = true }, true), { 40 })
  H.eq(Always.Candidates(bag({ 10, 0 }), {}, true), {})
end)

H.test("empty bags, junk entries and no list: nothing breaks", function()
  H.eq(Always.Candidates({}, {}), {})
  H.eq(Always.Candidates(nil, nil), {})
  H.eq(Always.Candidates({ "x", { id = "y" }, {}, { id = 7, bind = 1 } }, nil), { 7 })
end)

H.test("the BoP items recently Left Behind that are not on the list yet", function()
  local r = Always.Recent.New()
  r:Add({ id = 1, link = "a" })
  r:Add({ id = 2, link = "b" })
  r:Add({ id = 3, link = "c" })
  H.eq(r:Offered({ [2] = true }), { { id = 3, link = "c" }, { id = 1, link = "a" } })
  H.eq(r:Offered(nil), r:List())
end)

H.test("the grid scrolls by whole rows and stops at the last one", function()
  -- 30 items in 12 columns, 2 rows on screen: rows 1-2, then rows 2-3.
  H.eq({ Always.Scroll(0, 1, 30, 12, 2), Always.Scroll(12, 1, 30, 12, 2), Always.Scroll(12, -1, 30, 12, 2),
    Always.Scroll(0, -1, 30, 12, 2) }, { 12, 12, 0, 0 })
  H.eq({ Always.Scroll(0, 1, 24, 12, 2), Always.Scroll(0, 1, 0, 12, 2), Always.Scroll(36, 0, 30, 12, 2) }, { 0, 0, 12 },
    "everything fits: no scrolling; an offset past the end comes back")
  H.eq(Always.Scroll(0, 3, 10, 1, 4), 3, "a list is a grid of one column")
end)
