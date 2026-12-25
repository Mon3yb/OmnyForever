-- GoldDigger's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

-- Opens the page `key` and returns its part `name`, to be highlighted.
local function part(key, name)
  ns.Tab.Show(key)
  local page = ns.Tab.Page(key)
  local parts = page and (page.parts or page.options)
  return parts and parts[name]
end

-- The button that sorts a Session's items.
local function itemOrder()
  local detail = part("sessions", "detail")
  return detail and detail.order
end

OmnyForever.RegisterNews("GoldDigger", {
  { "0.23.0",
    "Mobs and bosses have their names without Questie, in old [Sessions](sessions) too. Look under Loot from.",
    "The game hides names inside a dungeon. Those still missing come once you are outside and out of combat.",
  },
  { "0.22.2",
    "Right-click a row in [Sessions](sessions) to change its farm, reprice it or delete it.",
  },
  { "0.22.1",
    "The [Stock](order) can be sorted by rarity: click By value beside the search.",
  },
  { "0.22.0",
    "[Search](search) in the Stock: type part of a name to see how many you have and what they are worth.",
  },
  { "0.21.0",
    "Items you ignore have their own view in the [Stock](order). Right-click one there to take it back.",
  },
  { "0.20.0",
    "The items of a [Session](items) can be sorted by rarity: click By value above them.",
  },
  { "0.19.1",
    "Drop rates are percentages. Over 100% means that a corpse often holds several, as with cloth.",
  },
  { "0.19.0",
    "Drop rates: in [Sessions](sessions), open Loot from and click a mob to see what it dropped in all your Sessions.",
    "Right-click an item to ignore it or to always use its vendor price. The [Settings](exceptions) list them all.",
  },
}, {
  sessions = function() ns.Tab.Show("sessions") end,
  items = itemOrder,
  search = function() return part("stock", "search") end,
  order = function() return part("stock", "order") end,
  exceptions = function() return part("settings", "exceptions") end,
})
