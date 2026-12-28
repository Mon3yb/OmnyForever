-- InstaYoink's news for the What's New window, newest first (the format is
-- in the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...
if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("InstaYoink", "INV_Misc_Bag_10", {
  { "0.9.0",
    { "Leave boss loot for the mail", "Farm alone with free bags: in the dungeons you choose, blue boss items stay in the corpse and the "
      .. "game mails them. Set it up under [Boss mail](mail)." },
    { "See what arrived", "InstaYoink checks your mailbox and shows each item as expected, arrived or missing." },
    { "Who dropped it", "With GoldDigger, the [Item lists](lists) name the mob an item came from." },
  },
}, {
  mail = function() ns.Tab.Show("mail") end,
  lists = function() ns.Tab.Show("always") end,
})
