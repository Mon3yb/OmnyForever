local H = require("harness")
local ns = H.loadCore()
print("Format")
local Format = ns.Format

H.test("money as gold, silver and copper, empty coins left out", function()
  H.eq({ Format.Money(10203), Format.Money(45), Format.Money(70000), Format.Money(0), Format.Money(1200.4) },
    { "1g 2s 3c", "45c", "7g", "0c", "12s" })
end)

H.test("the count after the name only for more than one", function()
  H.eq({ Format.Count(1), Format.Count(7), Format.Count(nil) }, { "", " x7", "" })
end)

H.test("an item's name out of its link", function()
  H.eq({ Format.LinkName("|cffffffff|Hitem:2589|h[Linen Cloth]|h|r"), Format.LinkName("[Plain]"), Format.LinkName(nil) },
    { "Linen Cloth", "Plain", "?" })
end)

-- Coin icons as their letter, colour codes left out.
local function plain(text)
  return (text:gsub("|T[^|]-GoldIcon[^|]*|t", "g"):gsub("|T[^|]-SilverIcon[^|]*|t", "s")
    :gsub("|T[^|]-CopperIcon[^|]*|t", "c"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

H.test("money with coin icons: digits, then the game's coin icon", function()
  H.eq({ plain(Format.Coins(10203)), plain(Format.Coins(0)) }, { "1g 2s 3c", "0c" })
  H.eq(Format.Coins(45), "45|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:1:0|t")
end)

H.test("the price of a stack; not known or none is nil", function()
  H.eq({ Format.Stack(13, 4), Format.Stack(nil, 2), Format.Stack(0, 5), Format.Stack(2500) }, { 52, nil, nil, 2500 })
end)

H.test("an item Toast's known prices by the price setting, both by default", function()
  local t = { kind = "item", vendor = 13, ah = 1250, count = 3 }
  local function labels(list)
    local out = {}
    for _, p in ipairs(list) do out[#out + 1] = p.label .. " " .. p.copper end
    return table.concat(out, ", ")
  end
  H.eq({ labels(Format.Prices(t)), labels(Format.Prices(t, "vendor")), labels(Format.Prices(t, "ah")) },
    { "Vendor 39, AH 3750", "Vendor 39", "AH 3750" })
  H.eq(labels(Format.Prices({ kind = "item", count = 1, ah = 50 })), "AH 50", "a price not known is left out")
end)

H.test("what the stack is worth at best: the highest known price shown", function()
  local t = { kind = "item", vendor = 13, ah = 1250, count = 3 }
  H.eq({ Format.Best(t), Format.Best(t, "vendor"), Format.Best({ vendor = 500, ah = 100, count = 1 }),
    Format.Best({ count = 2 }) }, { 3750, 39, 500, nil })
end)

H.test("the price line: labels and coins, a dot between, 'no price' when none is known", function()
  local t = { kind = "item", vendor = 13, ah = 1250, count = 3 }
  H.eq(plain(Format.Detail(t)), "Vendor 39c  \194\183  AH 37s 50c")
  H.eq(plain(Format.Detail(t, "ah", "|cff5c6471")), "AH 37s 50c")
  H.eq(Format.Detail({ count = 1 }, "both", "|cff5c6471"), "|cff5c6471no price|r")
  H.eq(Format.Detail({ count = 1 }), "no price")
end)

H.test("the Verdict chip: AH, VND or DE for DustBuster's Verdict, nothing without one", function()
  H.eq({ Format.Chip("AH"), Format.Chip("vendor"), Format.Chip("DE"), Format.Chip(nil), Format.Chip("unknown") },
    { "AH", "VND", "DE" })
end)

H.test("who dropped an item, in its row: the mob most were found on, and how many more", function()
  local ukorz, sul = { name = "Chief Ukorz Sandscalp", zone = "Zul'Farrak", count = 3, rate = "12%" }, { name = "Ruuzlu", count = 1 }
  H.eq({ Format.DroppedBy({ ukorz }), Format.DroppedBy({ ukorz, sul, sul }), Format.DroppedBy({}), Format.DroppedBy(nil),
    Format.DroppedBy({ "odd" }), Format.DroppedBy({ {} }) }, { "Chief Ukorz Sandscalp", "Chief Ukorz Sandscalp +2" })
end)

H.test("who dropped an item, in its tooltip: a heading, each mob with its zone, count and rate", function()
  local ukorz, sul = { name = "Chief Ukorz Sandscalp", zone = "Zul'Farrak", count = 3, rate = "12%" }, { name = "Ruuzlu", count = 1 }
  H.eq(Format.DroppedLines({ ukorz, sul, { name = "Odd", rate = "~2%" }, { name = "Bare" } }), {
    { "Dropped by (GoldDigger's Sessions)" }, { "Chief Ukorz Sandscalp (Zul'Farrak)", "3 found, 12%" }, { "Ruuzlu", "1 found" },
    { "Odd", "~2%" }, { "Bare", "" } })
  H.eq({ Format.DroppedLines({}), Format.DroppedLines(nil) }, { {}, {} }, "nobody known: no lines at all")
  local many = {}
  for i = 1, 9 do many[i] = { name = "Mob " .. i, count = 10 - i } end
  local lines = Format.DroppedLines(many)
  H.eq({ #lines, lines[7][1], lines[8][1], lines[8][2] }, { 8, "Mob 6", "and 3 more" }, "at most 6 mobs, then how many more")
end)

H.test("a number of the Feed look as the tab shows it", function()
  H.eq({ Format.Look("scale", 1), Format.Look("scale", 0.85), Format.Look("opacity", 0.97), Format.Look("opacity", 0.3),
    Format.Look("width", 290), Format.Look("life", 10), Format.Look("maxToasts", 6) },
    { "100%", "85%", "97%", "30%", "290 px", "10 s", "6" })
end)

H.test("the Feed's strata as the tab shows it", function()
  H.eq({ Format.Look("strata", "LOW"), Format.Look("strata", "DIALOG"), Format.Look("strata", "FULLSCREEN_DIALOG"),
    Format.Look("strata", "TOOLTIP") }, { "Low", "Dialog", "Fullscreen dialog", "Tooltip" })
end)
