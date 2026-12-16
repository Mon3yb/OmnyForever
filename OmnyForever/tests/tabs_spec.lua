local H = require("harness")

print("Hub tabs")

local function tabs() local _, ns = H.loadCore(); return ns.Tabs end
local function sum(widths, gap)
  local total = 0
  for _, w in ipairs(widths) do total = total + w end
  return total + gap * (#widths - 1)
end

H.test("few tabs keep their roomy size: label + 28, at least 84", function()
  H.eq(tabs().Widths({ 48, 70 }, 818, 2), { 84, 98 })
end)

H.test("ten tabs (Overview and nine Modules) shrink to fit the row, all the same margin", function()
  local labels = { 48, 40, 55, 55, 58, 53, 47, 65, 48, 79 }
  local widths = tabs().Widths(labels, 818, 2)
  H.eq(sum(widths, 2) <= 818, true)
  local pad = widths[1] - labels[1]
  for i, w in ipairs(widths) do H.eq(w - labels[i], pad, "same margin for tab " .. i) end
  H.eq(pad >= tabs().MIN_PAD, true)
end)

H.test("too many tabs: the margin stops at MIN_PAD (the row overflows rather than cut a label)", function()
  local labels = {}
  for i = 1, 20 do labels[i] = 60 end
  local widths = tabs().Widths(labels, 818, 2)
  H.eq(widths[1], 60 + tabs().MIN_PAD)
end)
