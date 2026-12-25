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

OmnyForever.RegisterNews("GoldDigger", {
  { "0.19.1",
    "Drop rates are percentages. Over 100% means that a corpse often holds several, as with cloth.",
  },
  { "0.19.0",
    "Drop rates: in [Sessions](sessions), open Loot from and click a mob to see what it dropped in all your Sessions.",
    "Right-click an item to ignore it or to always use its vendor price. The [Settings](exceptions) list them all.",
  },
}, {
  sessions = function() ns.Tab.Show("sessions") end,
  exceptions = function() return part("settings", "exceptions") end,
})
