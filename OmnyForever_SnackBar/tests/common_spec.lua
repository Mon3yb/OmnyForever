-- The Common Snacks and reading an item ID from typed text.
local H = require("harness")
local ns = H.loadCore()
local Common = ns.Common

print("Common")

H.test("the offer puts the other characters' Snacks first and leaves out tracked ones", function()
  local offer = Common.Offer({ 999, 13510 }, { [13452] = true })
  H.eq({ offer[1], offer[2] }, { 999, 13510 })
  local seen = {}
  for _, id in ipairs(offer) do
    H.eq(seen[id], nil, "offered twice: " .. id)
    seen[id] = true
  end
  H.eq(seen[13452], nil)
  H.eq(seen[13444], true)
end)

H.test("every Common Snack is a positive item ID, listed once", function()
  local seen = {}
  for _, group in ipairs(Common.GROUPS) do
    for _, id in ipairs(group.ids) do
      H.eq(type(id) == "number" and id > 0 and not seen[id], true, "bad or repeated: " .. tostring(id))
      seen[id] = true
    end
  end
end)

H.test("an item ID from a link, item:123 or a number", function()
  H.eq(Common.ParseID("|cffffffff|Hitem:13510::::::::60:::::|h[Flask of the Titans]|h|r"), 13510)
  H.eq(Common.ParseID("item:13444"), 13444)
  H.eq(Common.ParseID(" 8932 "), 8932)
  H.eq(Common.ParseID("Roast Raptor"), nil)
  H.eq(Common.ParseID("0"), nil)
  H.eq(Common.ParseID(nil), nil)
end)
