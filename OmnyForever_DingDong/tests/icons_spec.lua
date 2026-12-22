local H = require("harness")
local ns = H.loadCore()
local Icons, Book = ns.Icons, ns.Book

local function first(query) local f = Icons.Search(query)[1]; return f and f.name end
local function holds(query, name)
  for _, icon in ipairs(Icons.Search(query)) do if icon.name:lower() == name:lower() then return true end end
  return false
end

print("Icons")
H.test("without a search all of them, the suggested ones first, each once", function()
  local all, seen = Icons.Search(""), {}
  H.eq(#all > 4000, true)
  for i, name in ipairs(Book.ICONS) do H.eq(all[i].name, name) end
  for _, icon in ipairs(all) do
    H.eq(seen[icon.name:lower()], nil, icon.name)
    seen[icon.name:lower()] = true
  end
  H.eq(#Icons.Search("  "), #all)
end)
H.test("every suggested icon is one of the client's", function()
  for _, name in ipairs(Book.ICONS) do H.eq(Icons.Get(name).uses ~= "", true, name) end
end)
H.test("found by item, by spell, by what it is for and by file name", function()
  H.eq(holds("tarnished undermine real", "INV_Misc_Coin_16"), true)
  H.eq(first("hearthstone") ~= nil and holds("Hearthstone", "INV_Misc_Rune_01"), true)
  H.eq(first("auction"), "INV_Misc_Coin_02")
  H.eq(first("mailbox"), "INV_Letter_15")
  H.eq(holds("mooncloth", "INV_Fabric_MoonRag_01"), true)
  H.eq(first("INV_Misc_Bell_01"), "INV_Misc_Bell_01")
  H.eq(first("ability_mount_ridinghorse"), "Ability_Mount_RidingHorse")
  H.eq(holds("riding horse", "Ability_Mount_RidingHorse"), true)
end)
H.test("every word must be there; whole words come first", function()
  H.eq(#Icons.Search("bell qqqq"), 0)
  H.eq(#Icons.Search("dragon head") < #Icons.Search("dragon"), true)
  local bell = Icons.Search("bell")
  H.eq(bell[1].name, "INV_Misc_Bell_01")
  H.eq(#bell > 1, true)
end)
H.test("an icon named after it comes before one that is only used by it", function()
  for i = 1, 20 do H.eq(Icons.Search("potion")[i].name:lower():find("potion") ~= nil, true, "result " .. i) end
end)
H.test("signs with a meaning in Lua patterns are plain text", function()
  H.eq(#Icons.Search("%d+"), 0)
  H.eq(#Icons.Search("(") >= 0, true)
end)
H.test("a readable label", function()
  H.eq(Icons.Get("INV_Misc_Bell_01").label, "Misc Bell 01")
  H.eq(Icons.Get("Ability_Mount_RidingHorse").label, "Ability Mount Riding Horse")
  H.eq(Icons.Get("no such icon"), nil)
end)
