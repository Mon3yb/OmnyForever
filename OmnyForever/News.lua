-- The Core's news for the What's New window, newest first (Logic/News.lua has
-- the format). Every new version gets an entry here: tests/news.lua checks it.
local _, ns = ...

OmnyForever.RegisterNews("OmnyForever", OmnyForever.ICON, {
  { "0.6.3", -- a new Module's own news is not shown in the update that brings it
    { "New: YardSale", "Mark items in /yard, and one button at the vendor sells them, ten at a time, so you can buy them all back.",
      when = function() return not OmnyForever.Flavor.realms end }, -- not on Retail
  },
  { "0.6.2", quiet = true }, -- News with a notice, and only for whom it concerns
  { "0.6.0",
    { "The same Conditions", "BetaCarrot and SnackBar now use the same Conditions and editor, with a new one: Primary or "
      .. "Secondary talents." },
    { "Now on Retail too", "The Hub and Arcade are released for Retail as well, from this version on." },
  },
  { "0.5.2",
    { "Omny Forever on Retail", "Arcade can run on Retail too: the same games, with friends of your realm or anybody in your group." },
  },
  { "0.5.1",
    { "News for your Modules", "New: this window. It shows what changed after an update, only for the Modules you use." },
    { "Open it or switch it off", "Open it any time with /omny news. The switch is below and in the [Overview](news)." },
  },
  { "0.4.4",
    { "Scroll bars can be dragged", "Grab the thumb or click the bar." },
  },
}, {
  news = function() return ns.Overview.NewsControls() end,
})
