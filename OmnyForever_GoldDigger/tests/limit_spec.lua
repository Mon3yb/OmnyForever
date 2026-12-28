-- LockedOut's count in the Session window (Adapter/LockedOut.lua): what its
-- public table is asked, guarded, and the row's texts.
local H = require("harness")
local ns = {}
assert(loadfile("Adapter/LockedOut.lua"))("OmnyForever_GoldDigger", ns)
local Slots = ns.Slots

io.write("LockedOut's count\n")

local function with(lockedOut, fn)
  _G.OmnyForever_LockedOut = lockedOut
  local ok, err = pcall(fn)
  _G.OmnyForever_LockedOut = nil
  if not ok then error(err, 0) end
end

H.test("without LockedOut there is no count, no Free Slots and no row", function()
  H.eq({ Slots.Status() }, {})
  H.eq({ Slots.Free() }, {})
  H.eq(Slots.Row(Slots.Status()), nil)
end)

H.test("a LockedOut from before Status gives the Free Slots but no row", function()
  with({ FreeSlots = function() return 3, 5 end }, function()
    H.eq({ Slots.Free() }, { 3, 5 })
    H.eq(Slots.Row(Slots.Status()), nil)
  end)
end)

H.test("the count, the Limit and the seconds until the next slot frees up", function()
  with({ Status = function() return 3, 5, 754 end }, function()
    H.eq({ Slots.Status() }, { 3, 5, 754 })
    H.eq(Slots.Row(Slots.Status()), { left = "Instances 3/5", short = "3/5", right = "next free in 12:34", full = false })
  end)
end)

H.test("no Entry counts down: the row has only the count", function()
  with({ Status = function() return 1, 5, nil end }, function()
    H.eq(Slots.Row(Slots.Status()), { left = "Instances 1/5", short = "1/5", right = "", full = false })
  end)
  with({ Status = function() return 0, 5 end }, function()
    H.eq(Slots.Row(Slots.Status()), { left = "Instances 0/5", short = "0/5", right = "", full = false })
  end)
end)

H.test("at the Limit the row is full", function()
  H.eq(Slots.Row(5, 5, 60).full, true)
  H.eq(Slots.Row(4, 5, 60).full, false)
end)

H.test("the time is rounded up, 0:00 only when it is over", function()
  H.eq(Slots.Row(5, 5, 0.2).right, "next free in 0:01")
  H.eq(Slots.Row(5, 5, 0).right, "next free in 0:00")
  H.eq(Slots.Row(5, 5, 3600).right, "next free in 60:00")
  H.eq(Slots.Row(5, 5, -3).right, "next free in 0:00")
end)

H.test("a LockedOut that errors or answers something else is no count", function()
  with({ Status = function() error("broken") end, FreeSlots = function() error("broken") end }, function()
    H.eq({ Slots.Status() }, {})
    H.eq({ Slots.Free() }, {})
  end)
  with({ Status = function() return "3", 5 end }, function() H.eq({ Slots.Status() }, {}) end)
  with({ Status = function() return 3, 5, "soon" end }, function() H.eq({ Slots.Status() }, { 3, 5 }) end)
  with({ Status = true }, function() H.eq({ Slots.Status() }, {}) end)
  with("LockedOut", function() H.eq({ Slots.Status() }, {}) end)
end)
