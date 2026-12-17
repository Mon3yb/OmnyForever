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
end)
