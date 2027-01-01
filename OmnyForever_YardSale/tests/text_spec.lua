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
  H.eq(Text.Result(2, 548, 6, 6, "closed"), "sold 2 items for 5s 48c. Stopped: the vendor was closed. 6 items still to sell.")
  H.eq(Text.Result(2, 548, 0, 0, "closed"), "sold 2 items for 5s 48c.")
  H.eq(Text.Result(0, 0, 3, 3, "combat"), "Stopped: you are in combat.")
end)

H.test("the rule in words", function()
  H.eq(Text.Rule({}, true), "Nothing is sold without a mark.")
  H.eq(Text.Rule({ [0] = true }, true), "Without a mark: grey items.")
  H.eq(Text.Rule({ [0] = true, [2] = true, [3] = true, [5] = true }, true, true),
    "Without a mark: grey items, and green, blue and legendary armor and weapons the vendor pays best for.")
  H.eq(Text.Rule({ [2] = true }, true), "Without a mark: bound green armor and weapons the vendor pays best for.")
  H.eq(Text.Rule({ [2] = true }, false), "Nothing is sold without a mark.")
end)

H.test("what would go now, and why", function()
  H.eq(Text.Now(0, 0, true), "Nothing in your bags would go now.")
  H.eq(Text.Now(1, 250, true, true), "1 item in your bags would go now, for 2s 50c. Ten at a time when a vendor opens, worn gear only by the button.")
  H.eq(Text.Now(1, 250, false), "1 item in your bags would go now, for 2s 50c. They go when you press the button at the vendor.")
  H.eq(Text.Fate("Belt", 2, "verdict"), "Belt: goes to the vendor. DustBuster rates the vendor best for it.")
  H.eq(Text.Fate("Rock", 1, nil, "no price", true), "Rock: stays. It has no selling price.")
  H.eq(Text.Fate("Belt", 2, nil, "rarity off"), "Belt: stays. Green is off.")
  H.eq(Text.Fate("Carrot", 1, nil, "setup", false, { "Mounted", "Desert" }), "Carrot: stays. BetaCarrot puts it on for Mounted and Desert.")
  H.eq(Text.Fate("Ring", 1, nil, "setup", false, { baseline = true }), "Ring: stays. BetaCarrot puts it back on when no Situation needs the slot.")
  for _, why in ipairs({ "setup", "keep", "no price", "refundable", "set", "protected", "quest", "no gear", "worn", "boe", "worth more", "unknown" }) do
    assert(#Text.Fate("x", 1, nil, why) > #"x: stays. ", why)
  end
end)

H.test("a grey item that stays is named when EllesmereUI sells grey ones", function()
  H.eq({ Text.Ellesmere(0, "keep") ~= "", Text.Ellesmere(0, "protected"), Text.Ellesmere(2, "keep") }, { true, "", "" })
end)

H.test("the warning says what choosing YardSale does not do", function()
  local off = function() end
  H.eq(Text.ClashNote({ { name = "A", off = off } }, true), "The other one is switched off. You can change that in its settings.")
  H.eq(Text.ClashNote({ { name = "A", off = off }, { name = "B" } }, false),
    "YardSale cannot switch off B: do that in its own settings. Grey is off in YardSale: switch it on in /yard, or grey items stay.")
end)

H.test("prices in a column keep their smaller units", function()
  H.eq({ Text.Column(57582), Text.Column(10900), Text.Column(205), Text.Column(7) }, { "5g 75s 82c", "1g 09s 00c", "2s 05c", "7c" })
end)
