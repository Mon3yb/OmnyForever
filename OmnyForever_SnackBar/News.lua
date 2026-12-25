-- SnackBar's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function shopping()
  ns.Tab.Show("shop")
  return ns.Shop.Picker()
end

OmnyForever.RegisterNews("SnackBar", {
  { "0.3.9",
    "The new Worth button says what full buffs or a wipe cost. Each Snack's row shows its price and its stats.",
    "Drag a Snack or a Setup in its list to move it; a right-click opens a menu.",
    "Under [Add a Snack](search), Snacks already on the Setup show greyed out with a check mark.",
    "The Presets follow Icy Veins' guides as of 25 December: 22 of the 27 Raid lists are new.",
  },
  { "0.3.5",
    "[Search](search) under Add a Snack by name, kind or what an item does: try \"flask\", \"agility\" or \"mp5\".",
    "By kind and By name put the Snacks of a Setup in order.",
    "A Setup can have its own number to buy: pick the Setup on the [Shopping](shopping) page and type it there.",
    "At the mailbox you can choose which Setup of a character to fill the mail for.",
    "A SnackBar button at the auction house puts what a Setup misses on the Auctionator shopping list.",
  },
}, {
  search = function() return ns.Tab.ShowSearch() end,
  shopping = shopping,
})
