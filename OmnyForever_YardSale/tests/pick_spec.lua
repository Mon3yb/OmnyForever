local H = require("harness")
local Pick = H.loadCore().Pick

local function item(more)
  local i = { id = 1, quality = 2, bound = true, gear = true, vendor = 100 }
  for k, v in pairs(more or {}) do i[k] = v end
  return i
end
local function ctx(more)
  local c = { marks = {}, worn = {}, rarity = { [2] = true }, best = function() return true end }
  for k, v in pairs(more or {}) do c[k] = v end
  return c
end
local function of(i, c) return { tostring((Pick.Of(item(i), ctx(c)))), (select(2, Pick.Of(item(i), ctx(c)))) } end

H.test("a Mark sells whatever the item is, also worn and of any quality", function()
  local c = { marks = { [1] = "sell" }, worn = { [1] = true }, rarity = {} }
  H.eq(of({ quality = 4, gear = false, bound = false }, c), { "mark" })
end)

H.test("a Mark does not sell what has no price, can be refunded, is in a set or protected", function()
  local c = { marks = { [1] = "sell" } }
  H.eq(of({ vendor = 0 }, c), { "nil", "no price" })
  H.eq(of({ refundable = true }, c), { "nil", "refundable" })
  H.eq(of({ inSet = true }, c), { "nil", "set" })
  H.eq(of({ setup = { "Mounted" } }, c), { "nil", "setup" })
  H.eq(of({ protected = true }, c), { "nil", "protected" })
end)

H.test("by itself no gear goes that this character has worn, also marked Sell or grey", function()
  local c = { alone = true, marks = { [1] = "sell" }, worn = { [1] = true } }
  H.eq(of({}, c), { "nil", "worn" })
  H.eq(of({ gear = false }, c), { "mark" })
  H.eq(of({}, { alone = true, marks = { [1] = "sell" } }), { "mark" })
  H.eq(of({ equipBind = true }, { alone = true, marks = { [1] = "sell" } }), { "nil", "worn" })
  H.eq(of({ quality = 0 }, { alone = true, worn = { [1] = true }, rarity = { [0] = true } }), { "nil", "worn" })
end)

H.test("Keep wins over the Verdict", function() H.eq(of({}, { marks = { [1] = "keep" } }), { "nil", "keep" }) end)

H.test("each rarity has its own switch", function()
  H.eq(of(), { "verdict" })
  for q = 0, 5 do
    H.eq(of({ quality = q }, { rarity = {} }), { "nil", "rarity off" })
    H.eq(of({ quality = q }, { rarity = { [q] = true } }), { q == 0 and "grey" or "verdict" })
  end
  H.eq(of({ quality = 2 }, { rarity = { [3] = true } }), { "nil", "rarity off" })
  H.eq(of({ quality = 1, gear = false }, { rarity = { true } }), { "nil", "no gear" })
  H.eq(of({ quality = 0, gear = false, worn = true }, { rarity = { [0] = true }, best = function() return false end }), { "grey" })
  H.eq(of({}, { best = function() return false end }), { "nil", "worth more" })
end)

H.test("worn gear says so also while its rarity is off", function()
  H.eq(of({}, { rarity = {}, worn = { [1] = true } }), { "nil", "worn" })
  H.eq(of({ gear = false }, { rarity = {}, worn = { [1] = true } }), { "nil", "rarity off" })
end)

H.test("while it is not known what was worn, no gear goes by its rarity", function()
  local c = ctx()
  c.worn = nil
  H.eq(select(2, Pick.Of(item(), c)), "unknown")
  H.eq(Pick.Of(item({ quality = 0 }), { marks = {}, rarity = { [0] = true } }), "grey")
end)

H.test("the Verdict never sells gear that was worn", function()
  H.eq(of({}, { worn = { [1] = true } }), { "nil", "worn" })
  H.eq(of({ equipBind = true }), { "nil", "worn" })
end)

H.test("gear that is not bound yet goes by its rarity only with its own switch", function()
  local boe = { equipBind = true, bound = false }
  H.eq(of(boe), { "nil", "boe" })
  H.eq(of(boe, { boe = true }), { "verdict" })
  H.eq(of(boe, { marks = { [1] = "sell" } }), { "mark" })
  H.eq(of(boe, { boe = true, marks = { [1] = "keep" } }), { "nil", "keep" })
  H.eq(of(boe, { rarity = {} }), { "nil", "rarity off" })
  H.eq(of(boe, { best = function() return false end }), { "nil", "worth more" })
  H.eq(of({ bound = false }), { "verdict" }) -- it never binds
  H.eq(of({ equipBind = true, bound = false, quality = 0 }, { rarity = { [0] = true } }), { "grey" })
end)

H.test("what the client does not say stays", function()
  local unknown = item()
  unknown.bound = nil
  H.eq({ tostring((Pick.Of(unknown, ctx()))), (select(2, Pick.Of(unknown, ctx()))) }, { "nil", "unknown" })
  unknown = item()
  unknown.vendor = nil
  H.eq({ tostring((Pick.Of(unknown, ctx()))), (select(2, Pick.Of(unknown, ctx()))) }, { "nil", "no price" })
end)

H.test("equal copies are one entry, copies that fare differently are not", function()
  local a, b = { id = 1, name = "Potion", quality = 1, count = 3, bare = "no gear" }, { id = 1, name = "Potion", quality = 1, count = 2, bare = "no gear" }
  local belt, worn = { id = 2, name = "Belt", quality = 2, count = 1, bare = "verdict" }, { id = 2, name = "Belt", quality = 2, count = 1, bare = "worn" }
  local bear = { id = 2, name = "Belt of the Bear", quality = 2, count = 1, bare = "verdict" }
  local list = Pick.Merge({ a, worn, bear, b, belt })
  H.eq({ #list, list[4].count, list[4].slots, list[1].bare, list[2].bare, list[3].name }, { 4, 5, 2, "verdict", "worn", "Belt of the Bear" })
  H.eq({ a.count, tostring(a.slots) }, { 3, "nil" })
  local sorted = Pick.Merge({ belt, b, bear, a, worn })
  for i, one in ipairs(list) do H.eq({ sorted[i].id, sorted[i].name, sorted[i].bare, sorted[i].count }, { one.id, one.name, one.bare, one.count }) end
end)

H.test("a quest item stays, whatever its rarity, unless it is marked Sell", function()
  for q = 0, 5 do H.eq(of({ quality = q, quest = true }, { rarity = { [q] = true } }), { "nil", "quest" }) end
  H.eq(of({ quest = true }, { marks = { [1] = "sell" } }), { "mark" })
  H.eq(of({ quest = true }, { marks = { [1] = "keep" } }), { "nil", "keep" })
end)

H.test("what can go without a mark stands apart from the rest", function()
  local g = function(i) return Pick.Group(item(i)) end
  H.eq({ g(), g({ quality = 0, gear = false }), g({ gear = false }), g({ quest = true }), g({ quality = 0, quest = true }), g({ worthless = true }) },
    { "free", "free", "mark", "mark", "mark", "none" })
end)

H.test("the grid can be sorted", function()
  local function order(how)
    local list = { { id = 1, name = "B", quality = 1, vendor = 5, count = 10, stays = "no gear" }, { id = 2, name = "C", quality = 3, vendor = 40, count = 1, stays = "worn" },
      { id = 3, name = "A", quality = 2, vendor = 1, count = 1, why = "verdict" }, { id = 4, name = "D", quality = 0, count = 1, why = "mark" }, { id = 5, quality = 1, count = 1, stays = "keep" } }
    local ids = {}
    for i, e in ipairs(Pick.Sort(list, how)) do ids[i] = e.id end
    return table.concat(ids)
  end
  H.eq({ order("rarity"), order("mark"), order("worth"), order("name") }, { "23514", "43521", "12354", "53124" })
end)

H.test("where a Mark Sell would not count, it says why; by ID only when that is so for every copy", function()
  local items = { { id = 1, bare = "set" }, { id = 1, bare = "rarity off" }, { id = 2, bare = "setup" }, { id = 2, bare = "protected" }, { id = 3, bare = "worn" } }
  H.eq({ Pick.Blocked(items[1]), tostring(Pick.Blocked(items[2])), tostring(Pick.Blocked(items[5])) }, { "set", "nil", "nil" })
  local ids = Pick.BlockedIDs(items)
  H.eq({ ids[1], ids[2], ids[3] }, { false, "setup", false })
  local Text = H.loadCore().Text
  for _, why in ipairs({ "refundable", "set", "setup", "protected" }) do
    assert(Text.SellEntry(Pick.Blocked({ bare = why })):find("^Sell %("), why)
  end
end)
