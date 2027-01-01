-- Bag Mode: which items in the bags are Snacks, and their order on the Bar.
-- Classes and subclasses as in Forever's client data (build 1.60.1.71427).
local H = require("harness")
local ns = H.loadCore()
local Bags = ns.Bags

print("Bags")

local function item(id, classID, subclassID, usable)
  return { itemID = id, classID = classID, subclassID = subclassID, usable = usable ~= false }
end

H.test("the kinds come in a fixed order, whatever the order in the bags", function()
  H.eq(Bags.List({
    item(1251, 0, 7), -- Linen Bandage
    item(4358, 0, 0), -- Rough Dynamite
    item(2862, 0, 8), -- Rough Sharpening Stone (a weapon Snack)
    item(954, 0, 4), -- Scroll of Strength
    item(13444, 0, 1), -- Major Mana Potion
    item(4540, 0, 5), -- Tough Hunk of Bread
    item(9179, 0, 2), -- Elixir of Greater Intellect
    item(8410, 0, 8), -- R.O.I.D.S.
    item(13510, 0, 3), -- Flask of the Titans
  }), { 13510, 9179, 4540, 13444, 954, 2862, 1251, 4358, 8410 })
end)

H.test("what is filed under Consumable but not used up is left out", function()
  H.eq(Bags.List({
    item(264019, 0, 8, false), -- Craftsman's Writ: no use
    item(20233, 0, 8, false), -- Arathor Basic Care Package: opened, not used
    item(281018, 0, 4, false), -- Scroll: RARE SERVICHI RADAR: no use
    item(273530, 0, 6), -- Enchant Boots - Minor Speed: a permanent enchant
    item(15564, 0, 6), -- Rugged Armor Kit: the same
    item(10548, 0, 14), -- Sniper Scope: the same
    item(15846, 0, 14), -- Salt Shaker: a tool that stays
    item(18606, 0, 8), -- Alliance Battle Standard: stays
    item(11825, 0, 14), -- Pet Bombling: teaches a pet
    item(5512, 0, 8), -- Minor Healthstone
  }), { 5512 })
end)

H.test("consumables the client files elsewhere are in, other items are not", function()
  H.eq(Bags.List({
    item(6948, 15, 0), -- Hearthstone
    item(13754, 7, 8), -- Raw Glossy Mightfish: a trade good, edible or not
    item(5514, 4, 0), -- Mana Agate (Miscellaneous armor)
    item(20520, 7, 11), -- Dark Rune (Trade Goods)
    item(22682, 7, 11), -- Frozen Rune (Trade Goods)
    item(20746, 7, 12), -- Lesser Wizard Oil (Trade Goods)
    item(12451, 12, 0), -- Juju Power (Quest)
    item(12459, 12, 0), -- Juju Escape (Quest)
    item(11564, 12, 0), -- Crystal Ward (Quest)
  }), { 12451, 22682, 20746, 5514, 11564, 12459, 20520 })
end)

H.test("a weapon Snack counts also when the client has not said it can be used", function()
  H.eq(Bags.List({ item(20749, 0, 8, false), item(20749, 0, 8) }), { 20749 })
end)

H.test("the charges in a tooltip line, in the client's language", function()
  local EN, DE = "%d |4Charge:Charges;", "%d |4Aufladung:Aufladungen;"
  H.eq({ Bags.Charges("3 Charges", EN), Bags.Charges("1 Charge", EN), Bags.Charges("5 |4Charge:Charges;", EN),
    Bags.Charges("|cffffffff4 Charges|r", EN), Bags.Charges("2 Aufladungen", DE) }, { 3, 1, 5, 4, 2 })
  H.eq({ Bags.Charges("Use: 3 Charges of it", EN) or "none", Bags.Charges("No charges", EN) or "none",
    Bags.Charges(nil, EN) or "none", Bags.Charges("3 Charges", nil) or "none" }, { "none", "none", "none", "none" })
end)

H.test("the fewest charges go first, else the smallest stack; nil when all are alike", function()
  local function slot(...) local p = Bags.Fewest({ ... }); return p and p.slot or "none" end
  H.eq(slot({ slot = 1, count = 1, charges = 5 }, { slot = 2, count = 1, charges = 2 }, { slot = 3, count = 1, charges = 2 }), 2)
  H.eq(slot({ slot = 1, count = 1 }, { slot = 2, count = 1, charges = 4 }), 2) -- no line: taken for full
  H.eq(slot({ slot = 1, count = 20 }, { slot = 2, count = 3 }), 2)
  H.eq({ slot({ slot = 1, count = 1, charges = 5 }, { slot = 2, count = 1, charges = 5 }), slot({ slot = 1, count = 3 }), slot() },
    { "none", "none", "none" })
end)

H.test("there is no most: 40 consumables are 40 Snacks", function()
  local items = {}
  for i = 1, 40 do items[i] = item(300000 + i, 0, 5) end
  H.eq(#Bags.List(items), 40)
end)

H.test("any picked Snack has a kind, Other when it is none in the bags", function()
  H.eq({ Bags.KindOf(13510).key, Bags.KindOf(999999, 0, 5).key, Bags.KindOf(999999, 15, 0).key, Bags.KindOf(999999).key },
    { "Flasks", "Food", "Other", "Other" })
  local _, flask = Bags.KindOf(13510)
  local _, other = Bags.KindOf(999999)
  H.eq(flask < other, true)
end)
