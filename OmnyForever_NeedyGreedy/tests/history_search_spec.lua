-- History search in the Module Tab: which stored Drops a search finds, by
-- item name, item ID (or a pasted item link) and, when asked, by player.
local H = require("harness")
local ns = H.loadCore()
local History = ns.History

local function link(itemID, name) return "|cffa335ee|Hitem:" .. itemID .. "::::::::60:::::|h[" .. name .. "]|h|r" end

local DROPS = {
  { key = "a", itemID = 16922, itemLink = link(16922, "Leggings of Transcendence"),
    players = { { name = "Bonk-DieAldor", pick = "Need", roll = 87, isWinner = true }, { name = "Ann", pick = "Greed" } },
    winner = { name = "Bonk-DieAldor" } },
  { key = "b", itemID = 18563, itemLink = link(18563, "Bindings of the Windseeker"),
    players = { { name = "Ann", pick = "Need", roll = 93, isWinner = true } }, winner = { name = "Ann" } },
  { key = "c", itemID = 169, players = { { name = "Cid", pick = "Pass" } }, allPassed = true }, -- link hidden by the game
  { key = "d", itemID = 16801, itemLink = link(16801, "Arcanist Belt"), players = {} },
}

local function keys(drops)
  local list = {}
  for _, d in ipairs(drops) do list[#list + 1] = d.key end
  return list
end
local function search(text, players) return keys(History.Search(DROPS, text, players)) end

io.write("History search\n")

H.test("no search, or only spaces, finds every Drop in their order", function()
  H.eq(search(nil), { "a", "b", "c", "d" })
  H.eq(search(""), { "a", "b", "c", "d" })
  H.eq(search("   "), { "a", "b", "c", "d" })
end)

H.test("a word finds the Drops whose item name holds it, any case, spaces around ignored", function()
  H.eq(search("of"), { "a", "b" })
  H.eq(search("  WINDSEEKER "), { "b" })
  H.eq(search("arcanist belt"), { "d" })
  H.eq(search("Thunderfury"), {})
end)

H.test("search text is plain: pattern characters match themselves", function()
  H.eq(search("%a"), {})
  H.eq(search("[Arcanist"), {})
  H.eq(search("."), {})
end)

H.test("a number finds the Drop of that item ID exactly, not the IDs it is part of", function()
  H.eq(search("16922"), { "a" })
  H.eq(search("169"), { "c" })
  H.eq(search("1692"), {})
end)

H.test("a pasted item link finds the Drops of its item ID", function()
  H.eq(search(link(18563, "Bindings of the Windseeker")), { "b" })
  H.eq(search("|Hitem:169:"), { "c" })
end)

H.test("player names count only when asked: any player of the Drop, by part of the name", function()
  H.eq(search("ann"), {})
  H.eq(search("ann", true), { "a", "b" })
  H.eq(search("bonk", true), { "a" })
  H.eq(search("dieald", true), { "a" })
  H.eq(search("belt", true), { "d" }) -- item names still count
  H.eq(search("169", true), { "c" })
end)

H.test("a Drop without players or names is found by its item only", function()
  local drops = { { key = "x", itemID = 5, players = { { pick = "Need" } } }, { key = "y", itemID = 6 } }
  H.eq(keys(History.Search(drops, "5", true)), { "x" })
  H.eq(keys(History.Search(drops, "ann", true)), {})
end)

H.test("the searched History keeps each kill as the whole History groups it, with only its Drops found", function()
  local drops = {
    { key = "old", itemID = 1, itemLink = link(1, "Belt"), encounterID = 9, encounterStart = 100, boss = "Garr",
      time = 1000, character = "Omny" },
    { key = "new", itemID = 2, itemLink = link(2, "Helm"), encounterID = 9, encounterStart = 100, boss = "Garr",
      time = 1010, character = "Omny" },
    { key = "other", itemID = 3, itemLink = link(3, "Ring"), encounterID = 8, encounterStart = 900, boss = "Lucifron",
      time = 2000, character = "Omny" },
  }
  local kills, found = History.SearchKills(drops, "helm")
  H.eq({ #kills, kills[1].boss, kills[1].time, keys(kills[1].drops), found }, { 1, "Garr", 1000, { "new" }, 1 })
  kills, found = History.SearchKills(drops, "")
  H.eq({ #kills, keys(kills[1].drops), keys(kills[2].drops), found }, { 2, { "other" }, { "new", "old" }, 3 })
  kills, found = History.SearchKills(drops, "nothing")
  H.eq({ #kills, found }, { 0, 0 })
end)
