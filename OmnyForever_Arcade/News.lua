-- Arcade's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function view(name)
  return function() return ns.Tab.Show(name) end
end

OmnyForever.RegisterNews("Arcade", "INV_Misc_Head_Murloc_01", {
  { "0.11.1",
    { "Crazy Murlocs fixed", "The table no longer breaks when a new round has fewer players than the one before." },
  },
  { "0.11.0",
    { "One window for the night", "[Game Night](night) stays open for the whole evening: Play, Players and Tonight. "
      .. "Up to ten players; a game takes five and the others look on." },
    { "Crazy Murlocs, your pace", "Nothing is drawn for you: click the stock to draw or to take a +2, play any card that fits, "
      .. "then END TURN. The dummies play at once." },
    { "Who played what", "All moves stand on the left of the table, and the pile counts the cards played." },
    { "Place your own fleet", "In [Zeppelin Hunt](side), drag your zeppelins and click one to turn it. They may lie side by side." },
    { "Everybody needs 0.11.0", "Game nights and Zeppelin Hunt do not work with an older version." },
  },
}, {
  night = view("night"),
  side = view("side"),
})
