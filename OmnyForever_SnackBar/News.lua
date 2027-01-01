-- SnackBar's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function shopping()
  ns.Tab.Show("shop")
  return ns.Shop.Picker()
end

OmnyForever.RegisterNews("SnackBar", "INV_Potion_76", {
  { "0.5.0",
    { "A simpler window", "Snacks are icons in one box per Bar: drag them, add with the + square, right-click for a menu. "
      .. "Undo brings back what you removed." },
    { "Several Bars per Setup", "Up to four, each with its own name, place and settings, and up to 24 Snacks. Copy one to "
      .. "another Setup with a right-click." },
    { "Reagents and ammunition", "They show on a Reagent Bar once they are low. Tick Auto-buy on the [Shopping](shopping) "
      .. "page and vendors refill them." },
    { "Twins count as one", "Foods with the very same Well Fed share one icon and one count. A click eats the smallest "
      .. "stack first." },
  },
  { "0.4.3",
    { "Healthstones and runes too", "Healthstones and the Demonic and Dark Rune count their cooldown down in numbers too, "
      .. "like healing and mana potions." },
  },
  { "0.4.2",
    { "Potion cooldown in numbers", "A healing or mana potion on the Bar counts its cooldown down in numbers, when the "
      .. "game's own option Show Numbers for Cooldowns (Options > Action Bars) is on." },
  },
  { "0.4.1",
    { "A cheaper food, same Buff", "On the [Shopping](shopping) page a food says when another one gives the same "
      .. "Well Fed for less. A click on that line swaps it in." },
  },
  { "0.4.0",
    { "Setups by talents", "New Condition Talents: a Setup for your Primary or your Secondary talents." },
    { "Mounted", "A Setup can also show while you are on a mount, or while you are not." },
    { "One editor", "SnackBar and BetaCarrot now share the same Conditions and the same editor. Point at a name to read "
      .. "what it means." },
  },
  { "0.3.10",
    { "Opened oils first", "A click on the Bar uses the oil with the fewest charges first, and of other Snacks the "
      .. "smallest stack. In combat the game picks." },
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
