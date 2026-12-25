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
    "Cooldown now shows both kinds side by side: Profession cooldown, and Own timer for any number of hours.",
    "Own timer is also a template under [+ New Reminder](new).",
  },
  { "0.2.3",
    "The To do here list always stays behind other windows.",
    "Layer on screen in the [Settings](settings) is now only for Notes, Toasts and the Banner.",
  },
  { "0.2.1",
    "A profession cooldown gives its Reminder a name and an icon. Only using the cooldown ticks it off.",
  },
  { "0.2.0",
    "Reminders can follow your real profession cooldowns, such as Transmute, Mooncloth or Salt Shaker.",
    "They cover every character that has logged in once. Start with the template under [+ New Reminder](new).",
  },
  { "0.1.7", quiet = true }, -- the arrow cross while a Reminder is held
  { "0.1.6", quiet = true }, -- a frame around the held Reminder
  { "0.1.5",
    "Drag the Reminders in the [list](list) to put them in your own order.",
  },
  { "0.1.4",
    "Right-click a Reminder in the [list](list) to duplicate, rename, switch off or delete it.",
  },
}, {
  new = reminders("new"),
  list = reminders("side"),
  settings = function() ns.Tab.Show("settings") end,
})
