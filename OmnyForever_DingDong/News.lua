-- DingDong's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function reminders(name)
  return function()
    ns.Tab.Show("reminders")
    return ns.Tab[name]
  end
end

OmnyForever.RegisterNews("DingDong", {
  { "0.2.4",
    "Reminders can follow your real profession cooldowns, such as Transmute, Mooncloth or Salt Shaker.",
    "They cover every character that has logged in once. Start with the template under [+ New Reminder](new).",
    "Right-click a Reminder in the [list](list) to duplicate, rename, switch off or delete it, or drag it to a new place.",
    "The To do here list always stays behind other windows. Layer on screen in the [Settings](settings) is for the others.",
  },
}, {
  new = reminders("new"),
  list = reminders("side"),
  settings = function() ns.Tab.Show("settings") end,
})
