-- Core/Text.lua: what the Module Tab and /yoink debug say.
local H = require("harness")
local ns = H.loadCore()
local Text = ns.Text

print("Text")

H.test("the modifier's name as the player knows it", function()
  H.eq(Text.Modifier("SHIFT"), "Shift")
  H.eq(Text.Modifier("CTRL"), "Ctrl")
  H.eq(Text.Modifier("ALT"), "Alt")
  H.eq(Text.Modifier("NONE"), "no key")
  H.eq(Text.Modifier(nil), "Shift")
end)

H.test("auto-loot on: every window is Yoinked, the modifier opens it as usual", function()
  H.eq(Text.AutoLoot(true, "Shift"),
    "Auto-loot is on: every loot window is Yoinked. Hold Shift while looting to open it as usual.")
end)

H.test("auto-loot off: only with the modifier held", function()
  H.eq(Text.AutoLoot(false, "Shift"),
    "Auto-loot is off: hold Shift while looting to Yoink, else the loot window opens as usual.")
end)

H.test("auto-loot not readable", function()
  H.eq(Text.AutoLoot(nil, "Shift"), "Auto-loot setting not readable: InstaYoink follows Shift as if auto-loot were off.")
end)

H.test("own auto-loot: InstaYoink loots, the game's auto-loot on again is a warning", function()
  H.eq(Text.AutoLoot(false, "Shift", true), "Own auto-loot: the game's auto-loot is off, InstaYoink loots every "
    .. "window by its rules. Holding Shift lets the game loot everything instead.")
  H.eq(Text.AutoLoot(true, "Shift", true):match("^The game's auto%-loot is on again") ~= nil, true)
  H.eq({ Text.State(true, false, "Shift", true) }, { "Yoinking every loot window (own auto-loot)", true })
  H.eq({ Text.State(false, false, "Shift", true) }, { "Fast Loot is off", false })
end)

H.test("the state in the tab's header: what InstaYoink does right now", function()
  H.eq({ Text.State(true, true, "Shift") }, { "Yoinking every loot window", true })
  H.eq({ Text.State(true, false, "Shift") }, { "Yoinking while Shift is held", true })
  H.eq({ Text.State(true, nil, "Ctrl") }, { "Yoinking while Ctrl is held", true })
  H.eq({ Text.State(false, true, "Shift") }, { "Fast Loot is off", false })
end)

H.test("the sub-tab a name stands for: its key, Loot for anything else", function()
  H.eq({ Text.View("loot"), Text.View("feed"), Text.View("look"), Text.View("always"), Text.View("stats"), Text.View(nil) },
    { "loot", "feed", "look", "always", "loot", "loot" })
  H.eq(Text.VIEWS, { { key = "loot", label = "Loot" }, { key = "feed", label = "Feed" },
    { key = "look", label = "Feed look" }, { key = "always", label = "Item lists" }, { key = "mail", label = "Boss mail" } })
end)

H.test("another AddOn: detected or not", function()
  H.eq(Text.Detected("Auctionator", true), "Auctionator: detected")
  H.eq(Text.Detected("DustBuster", false), "DustBuster: not loaded")
end)

H.test("why a slot was Left Behind", function()
  H.eq(Text.Reason("bop"), "BoP")
  H.eq(Text.Reason("master"), "master loot")
  H.eq(Text.Reason("full"), "bags full")
  H.eq(Text.Reason("locked"), "locked (roll)")
  H.eq(Text.Reason("stuck"), "still there after 3 tries")
  H.eq(Text.Reason(nil), "taken")
  H.eq(Text.Reason("always"), "taken (always yoink)")
  H.eq(Text.Reason("never"), "never yoink")
end)
