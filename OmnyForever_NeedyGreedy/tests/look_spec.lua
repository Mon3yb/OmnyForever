-- Core/Look.lua: the Board look in NeedyGreedyDB.look, per account.
local H = require("harness")
local ns = H.loadCore()
local Look = ns.Look

print("Look")

H.test("first start: the Board look is today's look", function()
  H.eq(Look.Open({}):Get(), { scale = 1, opacity = 0.97, width = 300, maxHeight = 0.6, compact = false })
end)

H.test("the Board look is kept per account; a number is fitted into its range", function()
  local db = {}
  local look = Look.Open(db)
  H.eq({ look:Set("scale", 1.3), look:Set("width", 9999), look:Set("maxHeight", 0.1), look:Set("compact", true) },
    { true, true, true, true })
  H.eq(Look.Open(db):Get(), { scale = 1.3, opacity = 0.97, width = 440, maxHeight = 0.3, compact = true })
end)

H.test("an unknown key or a wrong kind of value is refused", function()
  local look = Look.Open({})
  H.eq({ look:Set("colour", 1), look:Set("scale", "big"), look:Set("compact", "yes"), look:Set("width", 0 / 0) },
    { false, false, false, false })
  H.eq(look:Get(), Look.DEFAULTS)
end)

H.test("a step goes to the next value of the range, also from one between two steps", function()
  local look = Look.Open({})
  H.eq({ look:Step("opacity", 1), look:Get().opacity }, { true, 1 }, "0.97 up: 1")
  H.eq(look:Step("opacity", 1), false, "no further than the top")
  look:Set("opacity", 0.97)
  look:Step("opacity", -1)
  H.eq(look:Get().opacity, 0.95)
  for _ = 1, 30 do look:Step("scale", -1) end
  H.eq(look:Get().scale, 0.6)
  look:Step("width", 1)
  look:Step("maxHeight", 1)
  H.eq({ look:Get().width, look:Get().maxHeight }, { 310, 0.65 })
  H.eq(look:Step("compact", 1), false, "only numbers step")
end)

H.test("Reset: today's look again; junk in the saved look is dropped", function()
  local db = {}
  local look = Look.Open(db)
  look:Set("width", 400)
  look:Reset()
  H.eq(Look.Open(db):Get(), Look.DEFAULTS)
  H.eq(Look.Open({ look = { scale = "x", opacity = 3, width = 305.4, maxHeight = {}, compact = 1, junk = true } }):Get(),
    { scale = 1, opacity = 1, width = 305, maxHeight = 0.6, compact = false })
  H.eq(Look.Open({ look = "junk" }):Get(), Look.DEFAULTS)
end)

H.test("a number of the look as the tab shows it", function()
  H.eq({ Look.Text("scale", 1.05), Look.Text("opacity", 0.97), Look.Text("width", 300), Look.Text("maxHeight", 0.6) },
    { "105%", "97%", "300 px", "60%" })
end)
