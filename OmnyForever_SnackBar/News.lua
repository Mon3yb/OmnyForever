-- SnackBar's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function shopping()
  ns.Tab.Show("shop")
  return ns.Shop.Picker()
end

OmnyForever.RegisterNews("SnackBar", "INV_Potion_76", {
  { "0.3.15",
    { "What is missing to send", "When Fill mail finds items that are not in your bags, a window lists them for each "
      .. "character: still in your bank, or to buy. Also: /snack missing." },
  },
  { "0.3.14",
    { "Same Buff, one Snack", "A food on the Bar now stands for every food with the very same Well Fed: it counts all of "
      .. "them in your bags and eats what is there, leftovers first." },
    { "Shopping counts them too", "The [Shopping](shopping) page counts those foods together and buys the cheapest. "
      .. "Switch: Twins count as one, under Bar appearance." },
  },
  { "0.3.13",
    { "Healthstones and runes too", "Healthstones and the Demonic and Dark Rune count their cooldown down in numbers too, "
      .. "like healing and mana potions." },
  },
  { "0.3.12",
    { "Several Bars", "Under Bar appearance, + beside Bars adds a second Bar (up to four). A right-click on a Snack of a "
      .. "Setup (Show on) puts it there, and Move... places each Bar on its own." },
  },
  { "0.3.11",
    { "Potion cooldown in numbers", "A healing or mana potion on the Bar counts its cooldown down in numbers, when the "
      .. "game's own option Show Numbers for Cooldowns (Options > Action Bars) is on." },
  },
  { "0.3.10",
    { "A cheaper food, same Buff", "On the [Shopping](shopping) page a food says when another one gives the same "
      .. "Well Fed for less. A click on that line swaps it in." },
  },
  { "0.3.9",
    { "What full buffs cost", "The new Worth button says what full buffs or a wipe cost. Each Snack's row shows its price "
      .. "and its stats." },
    { "Drag and right-click", "Drag a Snack or a Setup in its list to move it; a right-click opens a menu." },
    { "Already on the Setup", "Under [Add a Snack](search), Snacks already on the Setup show greyed out with a check mark." },
    { "Fresh Presets", "They follow Icy Veins' guides as of 25 December: 22 of the 27 Raid lists are new." },
  },
  { "0.3.5",
    { "Search for Snacks", "[Search](search) under Add a Snack by name, kind or what an item does: try \"flask\", \"agility\" "
      .. "or \"mp5\"." },
    { "Sort a Setup", "By kind and By name put the Snacks of a Setup in order." },
    { "A number to buy per Setup", "Pick the Setup on the [Shopping](shopping) page and type its number there." },
    { "Mail for one Setup", "At the mailbox you can choose which Setup of a character to fill the mail for." },
    { "Auction house list", "A SnackBar button there puts what a Setup misses on the Auctionator shopping list." },
  },
}, {
  search = function() return ns.Tab.ShowSearch() end,
  shopping = shopping,
})
