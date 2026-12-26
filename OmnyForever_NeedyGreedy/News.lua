-- NeedyGreedy's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("NeedyGreedy", "INV_Misc_Dice_02", {
  { "0.6.0",
    { "Your luck, compared", "The [Stats](stats) compare your luck with the people you play with, for every Drop in your "
      .. "History." },
    { "Fair share", "How many Wins luck alone would give. Difference is how far above or below that you are." },
    { "Regulars", "The players you were on Drops with on 3 or more days." },
    { "Side by side", "Click a player to see the two of you side by side." },
  },
}, {
  stats = function()
    ns.App.SetView("Stats")
    ns.Tab.ShowPage(nil)
  end,
})
