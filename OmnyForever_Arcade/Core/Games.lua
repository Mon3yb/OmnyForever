-- Arcade: the games for two, each behind the same few functions, so the
-- Session can play any of them: hidden Picks each Round, resolved by both
-- clients alike. Pure.
--
-- A game: key (also on the wire), name, PICK_TIME (seconds), experimental, genre, blurb, RULES, and
--   Rules(set)                         optional: RULES for other options than the usual (Setup.lua)
--   Start(choice1, choice2, set) -> state   round 0: a class each (Class Duel), a
--                                      random number each (board games)
--   ValidStart(choice)                 whether that is one
--   board                              board games only: played in the game window (UI/GameWindow.lua)
--   StartChoice(random)                board games only: made and locked by itself
--   CanPlay(state, seat, choice)       true, or false and why
--   Resolve(state, picks) -> state, last   last: what the UI shows of the Round
--   RevealTime(last)                   seconds it takes to show (board games: of its frames, unless it has its own)
--   Serialize(state)                   for the checksum
--   Auto(state, seat)                  the Pick when the time runs out
--   Open(state, seat)                  whether that seat picks openly this Round
--   Concede(state, seat) -> state      seat gives up
--   Idle(state, seat)                  optional, games with alternating turns: the Pick of the seat whose
--                                      turn it is not (locked by itself), nil for the other
--   NewBot(state, seat, random)        board games: :Step(), :Done(), :Choice(). With BOT_KEEPS it gets a
--                                      fourth value: a table that is its own through a match (Practice.lua)
--   THINK_MAX                          optional: seconds its search may take, if not Practice.THINK_MAX
--   Keep(chosen)                       optional, with BOT_KEEPS: that table, from what is set for the Training Dummy
--                                      before a Practice (Setup.DUMMY; Games.DummyKeep)
--   BotNote(keep) -> text or nil       optional, with BOT_KEEPS: a line about the bot for the result of a Practice
--                                      (Games.DummyNote)
--   Detail(state, seat, how) -> table  what the scores keep of a finished one (Stats.FIELDS), seat's numbers.
--                                      how: { gaveUp (either did), usual (no other options than the usual), run (in real time) }
-- A game in real time (live = true, Race.lua) has only Round 0 (Start, ValidStart, StartChoice),
-- Serialize and Concede of these; the rest of it is NewRun(opts): my side of the running game.
-- With options that differ from the usual a game is called by its text ("hockey;g5", Setup.lua): Get
-- hands out the same game with them put in, so nobody else has to know; .key stays the plain key. An option
-- that changes what the game is called or says gives it Named(set) and Blurb(set) (Four or Five in a Row).
-- A side game (side = true; Core/Side.lua) is played beside something else over days. Tic-Tac-Toe is still a game for
-- a Duel too (Challenges from 0.6.0, a night with an older host), only not offered as one any more; Five in a Row has
-- nothing of the above but what the tab and the scores ask of a game (sideOnly).
-- Every state has round (always counting up) and, once decided, winner (1, 2 or "draw").
local _, ns = ...

local Rules, Setup, Sim = ns.Rules, ns.Setup, ns.Sim

local Games = {}
ns.Games = Games

Games.DEFAULT = "cards"
Games.ORDER = { "shove", "boom", "hockey", "hooligans", "gauntlet", "tictactoe", "cards" }
Games.SIDE = { "five", "zeppelins", "tictactoe" }

local list = {}
local made = {} -- games with options set, by their text

-- The game of a key or of a text with options (.set: their values); nil for anything else.
function Games.Get(text)
  if text == nil then return nil end
  if list[text] or made[text] then return list[text] or made[text] end
  local key, set = Setup.Read((text:gsub(";v%d+$", ""))) -- Zeppelin Hunt has the number of its rules there (Side.HUNT)
  local game = key and list[key]
  if not game then return nil end
  made[text] = setmetatable({
    text = text, set = set, PICK_TIME = set.time or game.PICK_TIME,
    name = game.Named and game.Named(set) or game.name,
    blurb = game.Blurb and game.Blurb(set) or game.blurb,
    RULES = game.Rules and game.Rules(set) or game.RULES,
    Start = function(choice1, choice2) return game.Start(choice1, choice2, set) end,
    NewRun = game.NewRun and function(opts)
      opts.set = set
      return game.NewRun(opts)
    end,
  }, { __index = game })
  return made[text]
end

-- The same, but nil for one that cannot be played as a Duel.
function Games.ForDuel(text)
  local game = Games.Get(text)
  return game and not game.sideOnly and game or nil
end

-- Those of keys that Challenge, Practice and the Game night offer: not the side games.
function Games.Offered(keys)
  local out = {}
  for _, key in ipairs(keys) do if not (list[key] and list[key].side) then out[#out + 1] = key end end
  return out
end

-- Adds a game that has everything itself (Race.lua).
function Games.Add(game)
  list[game.key] = game
  Games.ORDER[#Games.ORDER + 1] = game.key
end

-- How many turns a win took. One the other gave away was no quick win, and other options make it another game.
local function turns(state, seat, how)
  return { turns = state.winner == seat and how.usual and not how.gaveUp and state.round - 1 or nil }
end

list.cards = {
  key = "cards", name = "Class Duel", genre = "Tactics", PICK_TIME = 30, REVEAL_TIME = 5,
  blurb = "Pick a class, then a card each Round. What beats what is printed on the cards.",
  Start = Rules.NewDuel,
  ValidStart = Rules.IsClass,
  CanPlay = Rules.CanPlay,
  Serialize = Rules.Serialize,
  Concede = Rules.Concede,
  Resolve = function(duel, picks)
    local after, events = Rules.Resolve(duel, picks)
    return after, { events = events, keyword = Rules.Keyword(Rules.Card(duel.players[1].class, picks[1]),
      Rules.Card(duel.players[2].class, picks[2])) }
  end,
  RevealTime = function() return list.cards.REVEAL_TIME end,
  Auto = function(duel, seat) return Rules.AutoCard(duel.players[seat].class) end,
  Open = function(duel, seat) return duel.players[seat].openPick and true or false end,
  Detail = turns,
}

local function concede(state, seat)
  local after = {}
  for k, v in pairs(state) do after[k] = v end
  after.winner = 3 - seat
  return after
end
local function never() return false end

-- What kind of game a board game is, for its poster in the tab.
local GENRE = { shove = "Survival", boom = "Artillery", hockey = "Sports", tictactoe = "Classic", hooligans = "Autobattler", gauntlet = "Tower Defence" }

local COUNT = { "one", "two", "three", "four", "five" }
local function upper(text) return text:sub(1, 1):upper() .. text:sub(2) end

-- game's own functions plus what all board games share. rules(set): in words.
local function onBoard(key, name, pickTime, game, blurb, rules)
  game.key, game.name, game.PICK_TIME, game.blurb = key, name, pickTime, blurb
  game.Rules, game.RULES = rules, rules(Setup.Usual(key))
  game.board, game.experimental, game.genre = true, true, GENRE[key]
  game.StartChoice, game.ValidStart = Sim.StartChoice, Sim.ValidStart
  game.RevealTime, game.Concede, game.Open = game.RevealTime or Sim.Duration, concede, never
  game.Detail = game.Detail or turns
  list[key] = game
end

onBoard("shove", "Shove Off", 60, ns.Shove, "Shove the enemy team into the lava. All pieces move at once.", function(set) return {
  "Drag each of your pieces to where it should slide. Both plans stay hidden until both are locked in, then everything moves at once.",
  "Off the edge is out. The last team standing wins the arena; " .. COUNT[set.wins] .. (set.wins == 1 and " arena wins" or " arenas win") .. " the match.",
  "From the second turn on the arena shrinks to the red line after every turn.",
  "Every third turn a kodo runs along the marked lane. You see the lane a turn ahead.",
  "One tool per turn. Both start with the same two, both hands are open, and losing a piece gives you a new one.",
} end)
onBoard("boom", "Boomtown Brawl", 60, ns.Boom, "Two cannons, one crumbling island, live ammunition.", function(set) return {
  "Drag from your cannon to aim: the direction is the barrel, the length is the power. Roll a little to dodge.",
  "Both shots fly at the same time and can hit each other in mid-air.",
  "Explosions push cannons around. No health or no ground under the wheels means you lose.",
  "The wind changes every turn. The dots show your last shot.",
  "Whoever is behind gets a fourth kind of ammo. After " .. set.rounds .. " turns more health wins.",
} end)
onBoard("hockey", "Tauren Air Hockey", 45, ns.Hockey, "Six Tauren, two goals, one very unwilling chicken.", function(set) return {
  "Each turn both pick one of their three Tauren and flick it, hidden, at the same time.",
  "Tauren stay where they stop. Soon the rink is full of cows.",
  "When everything rests, the chicken runs a little away from the nearest Tauren. It will happily run into your goal.",
  "Nobody may park in front of a goal: Tauren in the half circle are moved out.",
  upper(COUNT[set.goals]) .. (set.goals == 1 and " goal wins" or " goals win") .. ". After " .. set.rounds .. " turns the lead wins; if it is a tie, the next goal decides.",
} end)
onBoard("hooligans", "Hogger's Hooligans", 30, ns.Hooligans, "Buy a small army of Warcraft's finest and worst. It fights by itself.", function(set) return {
  "Each Round you get Gold. Click an offer to buy it, or drag it to your half or your Bench. Click a Hooligan to read what it does, or to sell it for what it cost.",
  "Three copies of a Hooligan become one with two Stars, three of those one with three. Two and four different ones of a Gang give the whole Gang a bonus.",
  "Both plans stay hidden until both are locked in. Then the armies fight by themselves, with no dice: go for the nearest enemy, hit, repeat.",
  "Losing a Battle costs 1 Life and 1 more for every two enemies still standing. You start with " .. set.life .. "; at none you are out. "
    .. (set.rounds == 0 and "Mok'gora: there is no last Round." or "After " .. set.rounds .. " Rounds more Life wins."),
  "Gold you keep earns 1 more for every 5, up to 2. Each Round you may field one Hooligan more, up to seven. You have " .. set.time .. " seconds.",
} end)
onBoard("tictactoe", "Tic-Tac-Toe", 30, ns.TicTacToe, "Three in a row win. You take turns; chance decides who starts.", function(set) return {
  "Three of your marks in a row win: across, down or diagonally.",
  "You take turns, one mark each. Chance decides who starts; the first player is X.",
  "Click a free field: your mark is placed at once. Changed your mind? Let go of the mouse button somewhere else.",
  set.wins == 1 and "All nine fields full and no row: a draw."
    or upper(COUNT[set.wins]) .. " boards win. The other one starts the next; a full board without a row counts for nobody. After " .. set.wins * 2 + 1 .. " boards more won ones decide.",
  "If your " .. set.time .. " seconds run out, the timer places a mark for you.",
} end)
list.tictactoe.side = true

-- Gadget Gauntlet: its board is UI/BoardGauntlet.lua, its bot Core/GauntletBot.lua.
do
  local N = ns.Gauntlet.N
  onBoard("gauntlet", "Gadget Gauntlet", N.PICK_TIME, ns.Gauntlet, "Build Towers on your Lane, send Creeps down the other one's. Both plan in secret, then both Waves run.", function(set) return {
    "Each Round both spend their gold in secret: on Towers for the nine Spots of their own Lane, and on Creeps for the other one's Lane.",
    "Then both Waves run at once. Nothing is rolled: a Tower shoots the Creep furthest along within its range.",
    "A Creep that gets through costs Lives. Every Creep you send raises your Income for the rest of the match.",
    "Enrage: from Round " .. N.ENRAGE_ROUND .. " a Creep that gets through costs 1 more Life, and 1 more again with every Round after it.",
    "Gold: " .. N.START_GOLD .. " at the start, then " .. N.BASE_INCOME .. " + " .. N.INCOME_STEP .. " x Round + your Income after every Round. Unspent gold is kept.",
    "A Tower sold gives half of its gold back, and all of what you spent on it this Round.",
    "You may send " .. N.SEND_START + 1 .. " Creeps in Round 1 and one more each Round. A Swarm pack counts as one.",
    N.LIVES .. " Lives. Who has none left loses. If both still stand after Round " .. N.ROUNDS .. ", or both fall in one Round: more Lives win; with equal Lives, whose Creeps got further; else it is a draw.",
    "You have " .. set.time .. " seconds to plan. When they run out, your plan as it stands counts. Waves are shown at x" .. set.speed .. " speed.",
  } end)
  -- What the Training Dummy keeps through a match, from what is set for it (Setup.DUMMY): its difficulty.
  ns.Gauntlet.Keep = function(chosen) return { difficulty = ns.Gauntlet.Bot.DIFF_ORDER[chosen.difficulty] } end
  -- Its Tactic, said once the match is over; nil when it never planned a Round and so drew none.
  ns.Gauntlet.BotNote = function(keep)
    local tactic = ns.Gauntlet.Bot.TACTICS[keep.tactic]
    return tactic and "The Training Dummy's Tactic: " .. tactic.name .. "." or nil
  end
end

-- What the Training Dummy of a Practice gets to keep through the match (Practice.keep), from what is set for it
-- before the game; nil for a game whose bot has nothing to set. text: the game as it is sent.
function Games.DummyKeep(text)
  local game = Games.Get(text)
  return game and game.Keep and game.Keep(Setup.Dummy(game.key)) or nil
end

-- What a finished Practice says about its Training Dummy, from what it kept through the match (Gadget Gauntlet:
-- the Tactic it drew); nil for a game with nothing to say. Only to be shown once the match is over.
function Games.DummyNote(text, keep)
  local game = Games.Get(text)
  return game and game.BotNote and type(keep) == "table" and game.BotNote(keep) or nil
end

-- Tic-Tac-Toe as a side game has other words than as a Duel.
Games.SIDE_WORDS = {
  tictactoe = {
    blurb = "Three in a row win. A series without an end: the next board comes by itself.",
    RULES = {
      "Three of your marks in a row win: across, down or diagonally. You take turns.",
      "Three seconds after a board the empty one is there, and the other one begins.",
      "The series goes on until one of you closes it, or nobody moves for seven days.",
    },
  },
}

-- Four or Five in a Row: how many win and how large the board is are set before the invitation
-- (sideOptions; UI/Side.lua), so the game has a name and rules of its own for every choice.
local function rowRules(set)
  local w, h = ns.Five.Size(set.need, set.board)
  return {
    w .. " columns, " .. h .. " high. Click a column: your stone falls to the lowest free place.",
    set.need .. " or more of your own in a row win: across, down or diagonally. A full board is a draw.",
    "Whoever was invited begins, then you begin in turns.",
    "A click is your move. It cannot be taken back.",
  }
end

list.five = {
  key = "five", name = "Five in a Row", genre = "Classic", side = true, sideOnly = true, sideOptions = true,
  board = true, experimental = true,
  blurb = "Five or more stones in a row win. A move now and then, over days.",
  Named = function(set) return (set.need == 4 and "Four" or "Five") .. " in a Row" end,
  Blurb = function(set) return (set.need == 4 and "Four" or "Five") .. " or more stones in a row win. A move now and then, over days." end,
  Rules = rowRules,
  RULES = rowRules(Setup.Usual("five")),
}

list.zeppelins = {
  key = "zeppelins", name = "Zeppelin Hunt", genre = "Classic", side = true, sideOnly = true,
  board = true, experimental = true,
  blurb = "Three shots a turn into the clouds. Find the other one's fleet first.",
  RULES = {
    "Four zeppelins hide in an 8 x 8 sky: one of four parts, two of three, one of two.",
    "They lie across or down, never side by side. Shuffle yours until you like it, then click Ready.",
    "Three shots a turn. A cross is a hit, a grey dot a miss; a zeppelin whose every part is hit goes dark.",
    "The salvo goes out with the third shot. Until then a click on a shot takes it back.",
    "Whoever was invited shoots first. All twelve parts hit wins, but the other one still gets one last salvo: both done is a draw.",
    "The maps are locked in before the first shot and opened at the end: then every answer is checked.",
  },
}
