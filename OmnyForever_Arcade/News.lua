-- Arcade's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
local _, ns = ...

if not OmnyForever.RegisterNews then return end -- a Core from before What's New

local function view(name)
  return function() return ns.Tab.Show(name) end
end

OmnyForever.RegisterNews("Arcade", "INV_Misc_Head_Murloc_01", {
  { "0.16.0",
    { "Follow the light", "The table of Crazy Murlocs lies in the dark now, and a lamp swings to whoever is on. "
      .. "On your turn it lights the stock, the pile and your hand." },
    { "Whose turn, how long", "YOUR TURN stands in the middle above your hand, with your mug behind it. Every mug has its seconds as a number." },
    { "Easier to read", "Large numbers beside the murlocs count their cards, red at one or two. "
      .. "The carpet has the colour that counts, and the ring on it turns the way play runs." },
    { "Take a hand", "Playing a 7 that swaps turns each number into a card to click. The smallest hand has a star." },
  },
  { "0.15.0",
    { "Crazy Murlocs for ten", "The whole Game Night plays one round, for two to ten, with a larger deck from six on. "
      .. "Every hand has new seats, and the winner of the last one begins." },
    { "A new table", "A tavern by the harbour. Whoever is on turn has a mug of beer, and it runs empty as their time does. "
      .. "NEXT shows who follows, and all murlocs look the way play runs." },
    { "Dress up your murloc", "Everybody has one now. Pick its colour, hat, eyes, mouth, clothes and extra in your [profile](profile): "
      .. "it sits at the table for you and is your icon, unless you chose another one." },
    { "The history has moved", "Click History at the upper left of the table for all moves. What somebody did last stands below their cards." },
    { "Everybody needs 0.15.0", "In a Game Night with an older Arcade, Crazy Murlocs cannot be picked. The other games still work." },
  },
  { "0.14.0", quiet = true },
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
  profile = view("profile"),
  side = view("side"),
  challenge = view("challenge"),
  solo = view("solo"),
})
