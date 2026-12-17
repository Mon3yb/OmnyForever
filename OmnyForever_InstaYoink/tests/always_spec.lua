-- Core/Always.lua: what the Always Yoink input and /yoink always take, and
-- the BoP items recently Left Behind (the tab offers them).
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
