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

H.test("a Toast's auction price is the price of the stack; none known (or no Auctionator) is a dash", function()
  H.eq({ Format.AH(1250, 4), Format.AH(nil, 2), Format.AH(0, 1) }, { "AH 50s", "AH \226\128\147", "AH \226\128\147" })
end)

H.test("the price line of an item Toast: vendor and auction price by the price setting, both by default", function()
  local t = { kind = "item", vendor = 13, ah = 1250, count = 3 }
  H.eq({ Format.Prices(t), Format.Prices(t, "both"), Format.Prices(t, "vendor"), Format.Prices(t, "ah") },
    { "V 39c  AH 37s 50c", "V 39c  AH 37s 50c", "V 39c", "AH 37s 50c" })
  H.eq(Format.Prices({ kind = "item", count = 1 }), "V \226\128\147  AH \226\128\147")
end)

H.test("the Verdict chip: AH, VND or DE for DustBuster's Verdict, nothing without one", function()
  H.eq({ Format.Chip("AH"), Format.Chip("vendor"), Format.Chip("DE"), Format.Chip(nil), Format.Chip("unknown") },
    { "AH", "VND", "DE" })
end)
