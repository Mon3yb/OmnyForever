local H = require("harness")
local Batch = H.loadCore().Batch

local function picks(n)
  local out = {}
  for i = 1, n do out[i] = { n = i, vendor = 10, count = 2 } end
  return out
end
-- Runs a Batch; `sells(item, try)` says whether the server takes the sale.
local function run(batch, sells)
  local gone, tries, asked = {}, {}, 0
  for _ = 1, 500 do
    local action, item = batch:Next(function(i) return gone[i.n] and "gone" or "there" end)
    if action == "done" then return asked end
    if action == "sell" then
      asked = asked + 1
      tries[item.n] = (tries[item.n] or 0) + 1
      gone[item.n] = sells(item, tries[item.n])
    end
  end
  error("the Batch does not end")
end

H.test("at most ten, fewer than the vendor's Buyback keeps (12)", function()
  local b = Batch.New(picks(25))
  H.eq(run(b, function() return true end), 10)
  H.eq({ b:Result() }, { 10, 200, 0 })
end)

H.test("a dropped sale is asked again", function()
  local b = Batch.New(picks(3))
  H.eq(run(b, function(i, try) return i.n ~= 2 or try == 2 end), 4)
  H.eq({ b:Result() }, { 3, 60, 0 })
end)

H.test("what is never taken is given up after three tries", function()
  local b = Batch.New(picks(2))
  H.eq(run(b, function(i) return i.n == 1 end), 1 + Batch.ROUNDS)
  H.eq({ b:Result() }, { 1, 20, 1 })
end)

H.test("moved away or marked Keep meanwhile: neither sold nor unsold", function()
  local b = Batch.New(picks(2))
  H.eq(b:Next(function(i) return i.n == 1 and "gone" or "kept" end), "done")
  H.eq({ b:Result() }, { 0, 0, 0 })
end)
