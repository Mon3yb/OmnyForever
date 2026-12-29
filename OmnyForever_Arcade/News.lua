-- Arcade's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function view(name)
  return function() return ns.Tab.Show(name) end
end

OmnyForever.RegisterNews("Arcade", "INV_Misc_Head_Murloc_01", {
  { "0.14.1",
    { "Gauntlet: fought to the end", "A match no longer stops after Round 10. Enrage grows instead: from Round 8 a Creep "
      .. "that gets through costs 1 more Life with every Round. Round 15 is the last there can be." },
    { "Sending pays more", "A Creep you send raises your Income by half as much again. Who only defends falls behind in gold." },
    { "Bigger Waves late", "One more Creep each Round all the way: 13 in Round 8, 20 in Round 15." },
    { "Both need 0.14.1", "With 0.14.0 on the other side the Duel is called off after the first Round, as the gold differs." },
  },
  { "0.14.0",
    { "Gadget Gauntlet", "A new game for two, a tower defence: build Towers on your Lane, send Creeps down the other one's. "
      .. "Both plan in secret, then both Waves run. In [Challenge](challenge), [Solo](solo) and the Game Night." },
    { "Send to earn", "Every Creep you send raises your Income for the rest of the match. Defend, hurt or grow: each Round anew." },
    { "No dice", "A Tower shoots the Creep furthest along. The same plans always give the same Waves." },
    { "Easy, Normal, Hard", "Against the Training Dummy you set its Difficulty with the options. Its Tactic it draws by itself; the result names it." },
    { "Both need 0.14.0", "Somebody with an older Arcade cannot be challenged to it. The other games still work with them." },
  },
  { "0.13.0",
    { "Place every card yourself", "Set Moving cards to Drag only before a game of Solitaire: a click on a card then does nothing. Finish still works." },
    { "Each game on its own", "Klondike, Spider and the daily in [Solo](solo), and the Solitaire Race, where it counts for everybody. "
      .. "The others then need 0.13.0." },
  },
  { "0.12.1",
    { "No more errors at the table", "A Game Night no longer fails with a Lua error while the game hides whether you are away." },
  },
  { "0.12.0",
    { "Hogger's Hooligans", "A new game for two, an autobattler: buy a small army of Warcraft characters and place it, hidden. "
      .. "Then it fights by itself. In [Challenge](challenge), [Solo](solo) and the Game Night." },
    { "Stars and Gangs", "Three copies of a Hooligan become one with two Stars, three of those one with three. "
      .. "Two and four different ones of a Gang give the whole Gang a bonus." },
    { "Mok'gora", "Set the last Round before the game: 10, 15, 20, or Mok'gora, until one of you has no Life left." },
    { "Read the rules in peace", "In every game with a board your time stands still while the rules are open." },
    { "Both need 0.12.0", "Somebody with an older Arcade cannot be challenged to it, and a Game Night with them cannot pick it. The other games still work." },
  },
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
  challenge = view("challenge"),
  solo = view("solo"),
})
