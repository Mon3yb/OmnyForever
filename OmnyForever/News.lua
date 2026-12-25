-- The Core's news for the What's New window, newest first (Logic/News.lua has
-- the format). Every new version gets an entry here: tests/news.lua checks it.
local _, ns = ...

OmnyForever.RegisterNews("OmnyForever", {
  { "0.5.1", quiet = true }, -- scroll bars no longer lie over popups
  { "0.5.0",
    "New: this window. It shows what changed after an update, only for the Modules you use.",
    "You can switch it off below or in the [Overview](news), and open it any time with /omny news.",
  },
  { "0.4.4",
    "Scroll bars can be dragged: grab the thumb or click the bar.",
  },
}, {
  news = function() return ns.Overview.NewsControls() end,
})
