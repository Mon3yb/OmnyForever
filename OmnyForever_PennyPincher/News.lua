-- PennyPincher's news for the What's New window, newest first (the format is
-- in the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...
if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("PennyPincher", "INV_Misc_Coin_06", {
  { "0.1.0",
    { "Is it worth posting?", "New Module: the auction house's Sell tab shows your margin over the vendor, after the 5% cut." },
    { "Bad prices are marked", "Red: the vendor pays more. Yellow: the margin is smaller than the deposit you risk." },
    { "Set it up", "Choose what shows in its [settings](settings)." },
  },
}, {
  settings = function() return ns.Tab.settings end,
})
