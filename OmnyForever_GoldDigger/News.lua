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

OmnyForever.RegisterNews("GoldDigger", "INV_Misc_Coin_01", {
  { "0.24.2",
    { "Instances in the window", "Farming a dungeon, the Session window shows LockedOut's count: Instances 3/5 and when "
      .. "the next slot is free. It turns red at 5/5; the compact bar shows 3/5." },
  },
  { "0.24.1", quiet = true }, -- OmnyForever_GoldDigger.DroppedBy for InstaYoink's lists
  { "0.24.0",
    { "Loot left in a boss", "What InstaYoink leaves in a dungeon boss can count as looted, as the game mails it. "
      .. "Switch it on in the [Settings](left). It counts only when you are alone." },
  },
  { "0.23.0",
    { "Mob names and drop rates", "Mobs and bosses have their names without Questie, in old [Sessions](sessions) too. "
      .. "Click a mob under Loot from to see its drop rates over all your Sessions." },
    { "Rules for single items", "Right-click an item to ignore it or to always use its vendor price. The "
      .. "[Settings](exceptions) list them all." },
    { "Find and sort", "[Search](search) the Stock by name. The [Stock](order) and a [Session](items) can be sorted by "
      .. "rarity, too." },
    { "Change an old Session", "Right-click a row in [Sessions](sessions) to change its farm, reprice it or delete it." },
  },
}, {
  sessions = function() ns.Tab.Show("sessions") end,
  items = itemOrder,
  search = function() return part("stock", "search") end,
  order = function() return part("stock", "order") end,
  exceptions = function() return part("settings", "exceptions") end,
  left = function() return part("settings", "left") end,
})
