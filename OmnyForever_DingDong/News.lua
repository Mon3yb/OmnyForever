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
  { "0.1.7", quiet = true }, -- the arrow cross while a Reminder is held
  { "0.1.6", quiet = true }, -- a frame around the held Reminder
  { "0.1.5",
    "Drag the Reminders in the [list](list) to put them in your own order.",
  },
  { "0.1.4",
    "Right-click a Reminder in the [list](list) to duplicate, rename, switch off or delete it.",
  },
}, {
  list = reminders("side"),
})
