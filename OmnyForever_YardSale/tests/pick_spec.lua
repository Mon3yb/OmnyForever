local H = require("harness")
local Pick = H.loadCore().Pick

local function item(more)
  local i = { id = 1, quality = 2, bound = true, gear = true, vendor = 100 }
  for k, v in pairs(more or {}) do i[k] = v end
  return i
end
local function ctx(more)
  local c = { marks = {}, worn = {}, verdict = true, quality = 2, best = function() return true end }
  for k, v in pairs(more or {}) do c[k] = v end
  return c
end
local function of(i, c) return { tostring((Pick.Of(item(i), ctx(c)))), (select(2, Pick.Of(item(i), ctx(c)))) } end

H.test("a Mark sells whatever the item is, also worn and of any quality", function()
  local c = { marks = { [1] = "sell" }, worn = { [1] = true }, verdict = false }
  H.eq(of({ quality = 4, gear = false, bound = false }, c), { "mark" })
end)

H.test("a Mark does not sell what has no price, can be refunded, is in a set or protected", function()
  local c = { marks = { [1] = "sell" } }
  H.eq(of({ vendor = 0 }, c), { "nil", "no price" })
  H.eq(of({ refundable = true }, c), { "nil", "refundable" })
  H.eq(of({ inSet = true }, c), { "nil", "set" })
  H.eq(of({ protected = true }, c), { "nil", "protected" })
end)

H.test("Keep wins over the Verdict", function() H.eq(of({}, { marks = { [1] = "keep" } }), { "nil", "keep" }) end)

H.test("the Verdict sells gear up to the quality chosen", function()
  H.eq(of(), { "verdict" })
  H.eq(of({ quality = 3 }), { "nil", "quality" })
  H.eq(of({ quality = 3 }, { quality = 3 }), { "verdict" })
  H.eq(of({ quality = 1 }), { "nil", "quality" })
  H.eq(of({ gear = false }), { "nil", "not marked" })
  H.eq(of({}, { verdict = false }), { "nil", "not marked" })
  H.eq(of({}, { best = function() return false end }), { "nil", "worth more" })
end)

H.test("the Verdict never sells gear that was worn", function()
  H.eq(of({}, { worn = { [1] = true } }), { "nil", "worn" })
  H.eq(of({ equipBind = true }), { "nil", "worn" })
  H.eq(of({ equipBind = true, bound = false }), { "verdict" })
end)

H.test("what the client does not say stays", function()
  local unknown = item()
  unknown.bound = nil
  H.eq({ tostring((Pick.Of(unknown, ctx()))), (select(2, Pick.Of(unknown, ctx()))) }, { "nil", "unknown" })
  unknown = item()
  unknown.vendor = nil
  H.eq({ tostring((Pick.Of(unknown, ctx()))), (select(2, Pick.Of(unknown, ctx()))) }, { "nil", "no price" })
end)
