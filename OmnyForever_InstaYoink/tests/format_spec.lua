local H = require("harness")
local ns = H.loadCore()
print("Format")
local Format = ns.Format

H.test("money as gold, silver and copper, empty coins left out", function()
  H.eq({ Format.Money(10203), Format.Money(45), Format.Money(70000), Format.Money(0), Format.Money(1200.4) },
    { "1g 2s 3c", "45c", "7g", "0c", "12s" })
end)

H.test("a Toast's vendor price is the price of the stack; not known or none is a dash", function()
  H.eq({ Format.Vendor(13, 4), Format.Vendor(nil, 2), Format.Vendor(0, 5), Format.Vendor(2500, 1) },
    { "V 52c", "V \226\128\147", "V \226\128\147", "V 25s" })
end)

H.test("the count after the name only for more than one", function()
  H.eq({ Format.Count(1), Format.Count(7), Format.Count(nil) }, { "", " x7", "" })
end)

H.test("an item's name out of its link", function()
  H.eq({ Format.LinkName("|cffffffff|Hitem:2589|h[Linen Cloth]|h|r"), Format.LinkName("[Plain]"), Format.LinkName(nil) },
    { "Linen Cloth", "Plain", "?" })
end)

H.test("the price line of an item Toast: its vendor price (the auction price joins it in slice 3)", function()
  H.eq(Format.Prices({ kind = "item", vendor = 13, count = 3 }), "V 39c")
  H.eq(Format.Prices({ kind = "item", count = 1 }), "V \226\128\147")
end)
