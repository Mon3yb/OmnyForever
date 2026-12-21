local H = require("harness")
local ns = H.loadCore()
local Rules = ns.Rules
print("Rules")

-- Forever 1.60.1's Enum.LootMethod (Ketho/BlizzardInterfaceResources, branch forever, LuaEnum.lua).
local ENUM = { Freeforall = 0, Roundrobin = 1, Masterlooter = 2, Group = 3, Needbeforegreed = 4, Personal = 5 }

H.test("the client's enum numbers become method keys", function()
  local keys = Rules.EnumKeys(ENUM)
  H.eq(Rules.MethodKey(3, keys), "group")
  H.eq(Rules.MethodKey(2, keys), "masterlooter")
  H.eq(Rules.MethodKey(4, keys), "needbeforegreed")
  H.eq(Rules.MethodKey(9, keys), "method9")
end)

H.test("older clients' strings are lowered, nil stays nil", function()
  H.eq(Rules.MethodKey("NeedBeforeGreed"), "needbeforegreed")
  H.eq(Rules.MethodKey(nil), nil)
  H.eq(Rules.MethodKey(3, nil), "method3")
end)

H.test("both master looter keys count as master loot", function()
  H.eq(Rules.IsMaster("master"), true)
  H.eq(Rules.IsMaster("masterlooter"), true)
  H.eq(Rules.IsMaster("group"), false)
end)

H.test("without the client's quality names a threshold is named by its number", function()
  Rules.SetQuality(nil)
  H.eq(Rules.ThresholdText(2), "quality 2")
  H.eq(Rules.ThresholdText(nil), nil)
end)

Rules.SetQuality(function(t)
  local names = { [2] = "Uncommon", [3] = "Rare", [4] = "Epic" }
  return names[t], names[t] and "|cffQQ" or nil
end)

H.test("the rules: method, master looter only with master loot, threshold in its colour", function()
  H.eq(Rules.Text({ method = "group", threshold = 2 }), "Loot: |cffffffffGroup Loot|r\nThreshold: |cffQQUncommon|r")
  H.eq(Rules.Text({ method = "masterlooter", master = "Omny", threshold = 3 }),
    "Loot: |cffffffffMaster Looter|r\nMaster looter: |cffffff00Omny|r\nThreshold: |cffQQRare|r")
  H.eq(Rules.Text({ method = "masterlooter" }), "Loot: |cffffffffMaster Looter|r\nMaster looter: |cffffff00?|r")
  H.eq(Rules.Text({ method = "weird" }), "Loot: |cffffffffweird|r")
end)

H.test("a change shows only what changed", function()
  local text = Rules.ChangeText({ method = "group", threshold = 2 }, { method = "needbeforegreed", threshold = 2 })
  H.eq(text, "Loot: |cffaaaaaaGroup Loot|r |cffffd100->|r |cffffffffNeed Before Greed|r")
  text = Rules.ChangeText({ method = "group", threshold = 2 }, { method = "group", threshold = 4 })
  H.eq(text, "Threshold: |cffQQUncommon|r |cffffd100->|r |cffQQEpic|r")
end)

H.test("a new master looter is named, also when only the looter changed", function()
  local text = Rules.ChangeText({ method = "group", threshold = 2 }, { method = "masterlooter", master = "Bonk", threshold = 2 })
  H.eq(text, "Loot: |cffaaaaaaGroup Loot|r |cffffd100->|r |cffffffffMaster Looter|r\nMaster looter: |cffffff00Bonk|r")
  text = Rules.ChangeText({ method = "masterlooter", master = "Omny", threshold = 2 },
    { method = "masterlooter", master = "Bonk", threshold = 2 })
  H.eq(text, "Master looter: |cffffff00Bonk|r")
end)

H.test("a threshold that was unknown reads ?", function()
  H.eq(Rules.ChangeText({ method = "group" }, { method = "group", threshold = 2 }),
    "Threshold: ? |cffffd100->|r |cffQQUncommon|r")
end)

H.test("nothing shown changed: the whole rules", function()
  H.eq(Rules.ChangeText({ method = "group", master = "Old", threshold = 2 }, { method = "group", master = "New", threshold = 2 }),
    "Loot: |cffffffffGroup Loot|r\nThreshold: |cffQQUncommon|r")
end)

H.test("one chat line", function()
  H.eq(Rules.Line("a\nb\nc"), "a, b, c")
end)

local REACT = ns.Settings.Open(nil).react

H.test("Reaction: the defaults are as before 0.2.3 for the method", function()
  local G, NBG = { method = "group", threshold = 2 }, { method = "needbeforegreed", threshold = 2 }
  H.eq(Rules.Reaction(G, NBG, REACT), "alarm")
  H.eq(Rules.Reaction(NBG, G, REACT), "popup")
  H.eq(Rules.Reaction(G, { method = "master", master = "Bonk", threshold = 2 }, REACT), "alarm")
end)

H.test("Reaction: each method follows its row, old spellings too", function()
  local react = ns.Settings.Open({ react = { method = { personal = "off", masterlooter = "popup" } } }).react
  local G = { method = "group", threshold = 2 }
  H.eq(Rules.Reaction(G, { method = "personalloot", threshold = 2 }, react), "off")
  H.eq(Rules.Reaction(G, { method = "master", master = "X", threshold = 2 }, react), "popup")
  H.eq(Rules.Reaction(G, { method = "method9", threshold = 2 }, react), "alarm")
end)

H.test("Reaction: a new master looter alone follows looter", function()
  local react = ns.Settings.Open({ react = { looter = "off" } }).react
  H.eq(Rules.Reaction({ method = "masterlooter", master = "A" }, { method = "masterlooter", master = "B" }, react), "off")
  react.looter = "popup"
  H.eq(Rules.Reaction({ method = "masterlooter", master = "A" }, { method = "masterlooter", master = "B" }, react), "popup")
end)

H.test("Reaction: the threshold rising or falling", function()
  local G2, G3 = { method = "group", threshold = 2 }, { method = "group", threshold = 3 }
  H.eq(Rules.Reaction(G2, G3, REACT), "alarm")
  H.eq(Rules.Reaction(G3, G2, REACT), "popup")
  H.eq(Rules.Reaction({ method = "group" }, G2, REACT), "alarm")
  local react = ns.Settings.Open({ react = { thresholdUp = "off", thresholdDown = "off" } }).react
  H.eq(Rules.Reaction(G2, G3, react), "off")
end)

H.test("Reaction: the loudest part wins", function()
  local react = ns.Settings.Open({ react = { method = { needbeforegreed = "popup" }, thresholdUp = "alarm" } }).react
  H.eq(Rules.Reaction({ method = "group", threshold = 2 }, { method = "needbeforegreed", threshold = 3 }, react), "alarm")
  react.thresholdUp = "off"
  H.eq(Rules.Reaction({ method = "group", threshold = 2 }, { method = "needbeforegreed", threshold = 3 }, react), "popup")
end)
