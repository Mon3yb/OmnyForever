-- SnackBar's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function shopping()
  ns.Tab.Show("shop")
  return ns.Shop.Picker()
end

OmnyForever.RegisterNews("SnackBar", {
  { "0.3.8",
    "Each Setup says what a wipe costs and which stats its Snacks give: see the new Worth button and the Snacks' rows.",
  },
  { "0.3.7",
    "Under [Add a Snack](search), Snacks already on the Setup show greyed out with a check mark.",
  },
  { "0.3.6",
    "The Presets follow Icy Veins' guides as of 25 December: 22 of the 27 Raid lists are new.",
  },
  { "0.3.5",
    "The [search](search) knows what an item does: try \"agility\", \"mp5\" or \"fire res\".",
  },
  { "0.3.4",
    "Search and sort: type part of a name or a kind under [Add a Snack](search).",
    "By kind and By name put the Snacks of a Setup in order.",
  },
  { "0.3.3",
    "A Setup can have its own number to buy: pick the Setup on the [Shopping](shopping) page and type it there.",
  },
  { "0.3.2",
    "A SnackBar button at the auction house puts what a Setup misses on the Auctionator shopping list.",
  },
  { "0.3.1",
    "At the mailbox you can choose which Setup of a character to fill the mail for.",
  },
}, {
  search = function() return ns.Tab.ShowSearch() end,
  shopping = shopping,
})
