-- YardSale's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("YardSale", "INV_Misc_Bag_09", {
  { "0.1.0",
    { "Sell your farm loot", "New Module: mark items in /yard, and one button at the vendor sells them, ten at a time, "
      .. "so you can buy all of them back." },
    { "Without a mark", "Switch on a rarity and it goes too: everything grey, and the armor and weapons the vendor pays best for." },
    { "What stays", "Worn gear, quest items, equipment sets and BetaCarrot's gear stay. Each item says why." },
    { "By itself", "If you like, it sells as soon as a vendor opens. Everything is off until you switch it on." },
  },
}, {})
