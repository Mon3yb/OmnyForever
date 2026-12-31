local H = require("harness")
local Text = H.loadCore().Text

H.test("the button says what a press does", function()
  H.eq({ Text.Button(0), Text.Button(1), Text.Button(10), Text.Button(11), Text.Button(3, true) },
    { "Nothing to sell", "Sell 1 item", "Sell 10 items", "Sell 10 of 11", "Selling..." })
end)

H.test("after the first Batch of a visit the button continues", function()
  H.eq({ Text.Button(4, false, true), Text.Button(18, false, true), Text.Button(0, false, true), Text.Button(4, true, true) },
    { "Continue: 4 items", "Continue: 10 of 18", "Nothing to sell", "Selling..." })
end)

H.test("the line in chat", function()
  H.eq(tostring(Text.Result(0, 0, 0, 0)), "nil")
  H.eq(Text.Result(2, 10250, 0, 0), "sold 2 items for 1g 2s 50c.")
  H.eq(Text.Result(9, 100, 1, 6), "sold 9 items for 1s. 1 item could not be sold. 5 more to sell: check Buyback, then press Continue.")
  H.eq(Text.Result(0, 0, 3, 3, "combat"), "Stopped: you are in combat.")
end)
