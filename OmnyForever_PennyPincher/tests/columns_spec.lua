local H = require("harness")
local Columns = H.loadCore().Columns
print("Columns")

local function col(text, key) return { headerTemplate = "Header", headerText = text, headerParameters = { key } } end
local THEIRS = { col("Buyout", "price"), col("Bid", "bidPrice"), col("Available", "quantity"), col("Time", "timeLeft") }
local OURS = { headerText = Columns.MARGIN, headerParameters = { "price" } }
local LAYOUT = Columns.Layout(THEIRS, OURS)
local function names(layout)
  local out = {}
  for _, c in ipairs(layout) do out[#out + 1] = c.headerText end
  return table.concat(out, " ")
end
local function shown(hide)
  local out = {}
  for _, c in ipairs(LAYOUT) do if not hide[c.headerText] then out[#out + 1] = c.headerText end end
  return table.concat(out, " ")
end
local function fresh() return { Margin = true, Time = true } end

H.test("the Margin stands right after Bid Price, and Auctionator's own list is left alone", function()
  H.eq(names(LAYOUT), "Buyout Bid Margin Available Time")
  H.eq(names(THEIRS), "Buyout Bid Available Time")
  H.eq(names(Columns.Without(LAYOUT)), "Buyout Bid Available Time")
  H.eq(Columns.Bid(LAYOUT), "Bid")
end)

H.test("the Margin has the header of Bid Price, whatever Auctionator calls it", function()
  H.eq(LAYOUT[3].headerTemplate, "Header")
  H.eq(OURS.headerTemplate, nil)
  H.eq(Columns.Layout({ col("Buyout", "price"), { headerText = "Bid", headerParameters = { "bidPrice" } } }, OURS), nil)
end)

H.test("columns we do not know stay as they are", function()
  H.eq(Columns.Layout({ col("Buyout", "price") }, OURS), nil)
  H.eq(Columns.Layout({ { headerText = "x" } }, OURS), nil)
  local hide = {}
  H.eq(Columns.Apply(hide, THEIRS, true), false)
  H.eq(hide, {})
end)

H.test("on: in the place of Bid Price; off: Bid Price is back, nothing of ours is left", function()
  local hide = fresh()
  H.eq(Columns.Apply(hide, LAYOUT, true), true)
  H.eq(shown(hide), "Buyout Margin Available")
  H.eq(Columns.Apply(hide, LAYOUT, true), false)
  H.eq(Columns.Apply(hide, LAYOUT, false), true)
  H.eq(hide, { Margin = true, Time = true, Bid = false })
  H.eq(Columns.Apply(hide, LAYOUT, false), false)
end)

H.test("a Bid Price the player had hidden stays hidden", function()
  local hide = fresh()
  hide.Bid = true
  Columns.Apply(hide, LAYOUT, true)
  Columns.Apply(hide, LAYOUT, false)
  H.eq(shown(hide), "Buyout Available")
end)

H.test("a Bid Price brought back by a right click stays, also over the next visit and the next login", function()
  local hide = fresh()
  Columns.Apply(hide, LAYOUT, true)
  hide.Bid = false
  Columns.Apply(hide, LAYOUT, true)
  H.eq(shown(hide), "Buyout Bid Margin Available")
  Columns.Lend(hide, LAYOUT)
  Columns.Apply(hide, LAYOUT, true)
  H.eq(shown(hide), "Buyout Bid Margin Available")
  hide.Margin = true -- left hidden by an earlier build: the setting counts
  H.eq(Columns.Apply(hide, LAYOUT, true), true)
  H.eq(Columns.Shown(hide), true)
end)

H.test("logged out, Bid Price is back; at the next visit it makes place again", function()
  local hide = fresh()
  Columns.Apply(hide, LAYOUT, true)
  Columns.Lend(hide, LAYOUT)
  H.eq(hide.Bid, false)
  Columns.Apply(hide, LAYOUT, true)
  H.eq(shown(hide), "Buyout Margin Available")
  Columns.Lend(hide, LAYOUT)
  Columns.Apply(hide, LAYOUT, false)
  H.eq(shown(hide), "Buyout Bid Available")
end)

H.test("Auctionator is never left with every column hidden", function()
  local hide = { Margin = true, Bid = true, Time = true }
  Columns.Apply(hide, LAYOUT, true)
  hide.Buyout, hide.Available = true, true
  Columns.Apply(hide, LAYOUT, false)
  H.eq(shown(hide), "Buyout")
end)
