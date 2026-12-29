-- Arcade: Crazy Murlocs, the cards and the rules: get rid of your cards by playing the colour, the
-- number or the sign of the one on top. Pure, plain data: the same seed and the same moves give the
-- same round on every client (Murlocs.lua carries the moves between them).
--
-- A card is its number, 1 to 156; Cards.ALL[id] = { s (colour 1 to 4, 0: a wild one), k (kind), r (number) }. Two of each number and
-- sign are in the deck, and four of each wild one: 104. From Cards.MANY players on there is half as much again, so three of each and six.
-- The seats of a round are the players and stay as they are; who sits beside whom is another matter, shuffled anew for every hand.
-- A round (st) is one hand, or with points hand after hand until somebody has them:
--   n, order (the seats as they sit in this hand, one after the other), place (by seat, where that is), size (cards dealt), goal (points, 0: a single hand), the house rules (see below), human = { [seat] = true or false },
--   no (which hand), points, forgot, hit (the most taken at once), quit (a player who has left: a dummy holds the seat), kept
--   (see Murlocs.lua), turns, played (cards put down in this hand, by seat) and total (in all hands before it), done (all is over),
--   stock, pile, hands (lists of cards, the top one last), turn, dir (1 or -1, along order), color, pending (cards to be taken), from (who has
--   put down the last draw card), drew (the cards drawn in this turn), called, owes (who has one card left and has to call or take
--   two, 0: nobody), over (this hand), winner, won (points of this hand), events (the last ones: { seat, what, n, card, color,
--   turn }) and said (how many there were in all)
-- Nothing moves by itself: whoever has to take cards does so with Draw, cards are drawn one at a time, and a turn without a card
-- put down ends with Pass. The stock is never empty while there are played cards to make a new one of.
-- House rules, 0 is the usual:
--   stack   answering a draw card: 0 no, 2 with its like (a Pair on a Pair, a Swarm on a Swarm), 3 with any draw card, whatever its colour
--   jump    1: who holds the very same card as the one on top (colour and number or sign) may play it out of turn; play goes on from
--           there. In the larger deck there may be two who can: of two at once the one whose move has the greater number (Murlocs.lua)
--   draws   how many cards one may draw in a turn: 0 as many as one likes, 1, 3, 9: until one fits, and no more. Afterwards any
--           card that fits may be played
--   swap    1: a 7 swaps hands with a player of one's choice; 2: a 1 also passes all hands on, the way play runs
--   last    1: the last card has to be a number
local _, ns = ...

local Int = ns.Sim.Int

local Cards = { COLORS = { "Fire", "Frost", "Nature", "Arcane" }, WORDS = { skip = "Sap", back = "Fear", two = "Murloc Pair", wild = "Polymorph", four = "Murloc Swarm" }, ALL = {},
  MANY = 6 }
ns.MurlocCards = Cards

local ALL = Cards.ALL
local function add(copies)
  for s = 1, 4 do
    for _ = 1, copies do
      for r = 1, 9 do ALL[#ALL + 1] = { s = s, k = "n", r = r } end
      for _, k in ipairs({ "skip", "back", "two" }) do ALL[#ALL + 1] = { s = s, k = k } end
    end
  end
  for _ = 1, 2 * copies do
    ALL[#ALL + 1] = { s = 0, k = "wild" }
    ALL[#ALL + 1] = { s = 0, k = "four" }
  end
end
add(2)
local FEW = #ALL
add(1)

-- How many cards there are for so many players.
function Cards.Deck(n) return n >= Cards.MANY and #ALL or FEW end

local EVENTS = 400 -- so many are remembered
local DRAWS = { two = 2, four = 4 }

function Cards.IsWild(id) return ALL[id].s == 0 end
function Cards.Worth(id) return ALL[id].s == 0 and 40 or ALL[id].r or 20 end
function Cards.Name(id)
  local card = ALL[id]
  return card.s == 0 and Cards.WORDS[card.k] or Cards.COLORS[card.s] .. " " .. (card.r or Cards.WORDS[card.k])
end

-- What the cards a seat still holds are worth.
function Cards.Left(st, seat)
  local sum = 0
  for _, id in ipairs(st.hands[seat]) do sum = sum + Cards.Worth(id) end
  return sum
end

local function say(st, seat, what, n, card)
  if #st.events == EVENTS then table.remove(st.events, 1) end
  st.events[#st.events + 1] = { seat = seat, what = what, n = n or 0, card = card, color = st.color, turn = st.turns }
  st.said = st.said + 1
end

local function shuffle(st, list)
  for i = #list, 2, -1 do
    local j = Int(st.rng, i) + 1
    list[i], list[j] = list[j], list[i]
  end
end

-- The played cards become the stock as soon as it is empty.
local function refill(st)
  if #st.stock > 0 or #st.pile < 2 then return end
  local top = table.remove(st.pile)
  st.stock, st.pile = st.pile, { top }
  shuffle(st, st.stock)
  say(st, 0, "shuffle", #st.stock)
end

-- Deals the next hand; everybody sits somewhere else, and the winner of the last one begins it.
function Cards.Deal(st)
  st.no, st.stock, st.pile, st.hands, st.called = st.no + 1, {}, {}, {}, {}
  for id = 1, Cards.Deck(st.n) do st.stock[id] = id end
  shuffle(st, st.stock)
  for seat = 1, st.n do st.order[seat] = seat end
  shuffle(st, st.order)
  for at, seat in ipairs(st.order) do st.place[seat] = at end
  for seat = 1, st.n do
    st.total[seat], st.played[seat] = st.total[seat] + st.played[seat], 0
    st.hands[seat], st.called[seat] = {}, false
    for i = 1, st.size do st.hands[seat][i] = table.remove(st.stock) end
  end
  local at = #st.stock -- a number begins the pile
  while not ALL[st.stock[at]].r do at = at - 1 end
  st.pile[1] = table.remove(st.stock, at)
  st.color, st.turn, st.dir = ALL[st.pile[1]].s, st.winner, 1
  st.pending, st.from, st.drew, st.owes, st.over, st.winner, st.won = 0, 0, {}, 0, false, 0, 0
  if st.no > 1 then say(st, 0, "deal", st.no) end
end

-- opts: seed, human (true or false by seat), size, goal, and the house rules.
function Cards.New(opts)
  local n = #opts.human
  local st = { n = n, order = {}, place = {}, size = opts.size, goal = opts.goal, stack = opts.stack or 0, jump = opts.jump or 0, draws = opts.draws or 0,
    swap = opts.swap or 0, last = opts.last or 0, human = {}, rng = { s = opts.seed % 2147483646 + 1 },
    no = 0, points = {}, forgot = {}, hit = {}, quit = {}, kept = {}, played = {}, total = {}, turns = 0, done = false, events = {}, said = 0 }
  for seat = 1, n do
    st.human[seat] = opts.human[seat]
    st.points[seat], st.forgot[seat], st.hit[seat], st.quit[seat], st.kept[seat] = 0, 0, 0, false, false
    st.played[seat], st.total[seat] = 0, 0
  end
  for _ = 1, 5 do Int(st.rng, 2) end -- close seeds begin alike
  st.winner = Int(st.rng, n) + 1 -- who begins
  Cards.Deal(st)
  return st
end

-- Whose move is awaited: whoever has to call, else whose turn it is; nil between two hands and at the end.
function Cards.Due(st)
  if st.over or st.done then return nil end
  return st.owes > 0 and st.owes or st.turn
end

-- Whose turn it is after this one, or after seat.
function Cards.Next(st, seat) return st.order[(st.place[seat or st.turn] + st.dir - 1) % st.n + 1] end

-- The cards put down so far: in this hand, and in all hands.
function Cards.Played(st)
  local hand, all = 0, 0
  for seat = 1, st.n do hand, all = hand + st.played[seat], all + st.played[seat] + st.total[seat] end
  return hand, all
end

-- Whether seat may put this card down as the last one.
local function mayEnd(st, seat, id) return st.last == 0 or #st.hands[seat] > 1 or ALL[id].r ~= nil end

local function fits(st, id)
  local card, top = ALL[id], ALL[st.pile[#st.pile]]
  if not mayEnd(st, st.turn, id) then return false end
  if st.pending > 0 then return DRAWS[card.k] ~= nil and (st.stack == 3 or st.stack == 2 and card.k == top.k) end
  return card.s == 0 or card.s == st.color or (top.s > 0 and card.k == top.k and card.r == top.r)
end

-- The cards whoever's turn it is may play.
function Cards.Playable(st)
  local list = {}
  if st.over or st.done or st.owes > 0 then return list end
  for _, id in ipairs(st.hands[st.turn]) do if fits(st, id) then list[#list + 1] = id end end
  return list
end

-- Whether whoever's turn it is may draw now (or has to take what is pending), and whether the turn may end.
function Cards.CanDraw(st)
  if st.over or st.done or st.owes > 0 then return false end
  if st.pending > 0 then return true end
  if #st.stock == 0 then return false end
  if st.draws == 9 then return #Cards.Playable(st) == 0 end
  return st.draws == 0 or #st.drew < st.draws
end
function Cards.CanEnd(st)
  if st.over or st.done or st.owes > 0 or st.pending > 0 then return false end
  return #st.stock == 0 or (#st.drew > 0 and not (st.draws == 9 and Cards.CanDraw(st)))
end

-- The card seat may play out of turn now: the same as the one on top. nil: none.
function Cards.Twin(st, seat)
  if st.jump == 0 or not Cards.Due(st) or st.owes > 0 or seat == st.turn then return nil end
  local top = ALL[st.pile[#st.pile]]
  if top.s == 0 or (st.pending > 0 and st.stack == 0) then return nil end
  for _, id in ipairs(st.hands[seat]) do
    local card = ALL[id]
    if card.s == top.s and card.k == top.k and card.r == top.r and mayEnd(st, seat, id) then return id end
  end
end

-- The first seat that may play out of turn, and its card; nil when nobody may.
function Cards.Jumper(st)
  for seat = 1, st.n do
    local id = Cards.Twin(st, seat)
    if id then return seat, id end
  end
end

-- What seat has to choose with this card: "color", "player" (whose hand it takes: so many places further on), or nil.
function Cards.Choice(st, seat, id)
  if ALL[id].s == 0 then return "color" end
  return st.swap > 0 and ALL[id].r == 7 and #st.hands[seat] > 1 and "player" or nil
end

-- The seat so many places further on, nil when there is nobody to swap with; and how many places from seat to other.
function Cards.Other(st, seat, by)
  return by and by >= 1 and by < st.n and st.order[(st.place[seat] + by - 1) % st.n + 1] or nil
end
function Cards.Between(st, seat, other) return (st.place[other] - st.place[seat]) % st.n end

local function take(st, seat, n)
  local hand, got = st.hands[seat], 0
  while got < n and #st.stock > 0 do
    hand[#hand + 1] = table.remove(st.stock)
    got = got + 1
    refill(st)
  end
  if #hand > 1 then st.called[seat] = false end
  return got
end

local function step(st, by)
  for _ = 1, by do st.turn = Cards.Next(st) end
  st.drew, st.turns = {}, st.turns + 1
end

local function win(st, seat)
  st.over, st.winner = true, seat
  for other = 1, st.n do st.won = st.won + Cards.Left(st, other) end
  if st.goal > 0 then st.points[seat] = st.points[seat] + st.won end
  st.done = st.goal == 0 or st.points[seat] >= st.goal
end

-- The moves of whoever is due. Each says whether it was allowed, and changes nothing when not --------

-- Other hands for some: whoever has a single card now has not chosen that, and need not call.
local function swapped(st)
  for seat, hand in ipairs(st.hands) do st.called[seat] = #hand == 1 end
end

-- Hands go round: everybody gets the one of the player before.
local function passOn(st)
  local hands = {}
  for seat = 1, st.n do hands[Cards.Next(st, seat)] = st.hands[seat] end
  st.hands = hands
end

-- Whether pick is what the choice asks for.
local function chosen(st, seat, id, pick)
  local choice = Cards.Choice(st, seat, id)
  if choice == "color" then return Cards.COLORS[pick] ~= nil end
  if choice == "player" then return Cards.Other(st, seat, pick) ~= nil end
  return pick == nil
end

-- Whoever's turn it is puts a card down, and what comes of it.
local function put(st, id, pick, call, what)
  local seat, card, hand = st.turn, ALL[id], st.hands[st.turn]
  local choice = Cards.Choice(st, seat, id)
  for i, held in ipairs(hand) do if held == id then table.remove(hand, i) break end end
  st.pile[#st.pile + 1] = id
  st.color, st.played[seat] = choice == "color" and pick or card.s, st.played[seat] + 1
  if DRAWS[card.k] then st.from = seat end
  say(st, seat, what, DRAWS[card.k] and st.pending + DRAWS[card.k] or 0, id)
  refill(st)
  if #hand == 0 then
    win(st, seat)
    return true
  end
  if #hand == 1 then
    if call then
      st.called[seat] = true
      say(st, seat, "call")
    else st.owes = seat end
  end
  local other = choice == "player" and Cards.Other(st, seat, pick)
  if other then
    st.hands[seat], st.hands[other] = st.hands[other], st.hands[seat]
    say(st, seat, "swap", other)
  elseif st.swap == 2 and card.r == 1 then
    passOn(st)
    say(st, seat, "round")
  end
  if other or (st.swap == 2 and card.r == 1) then
    st.owes = 0
    swapped(st)
  end
  if card.k == "back" then st.dir = -st.dir end
  st.pending = st.pending + (DRAWS[card.k] or 0)
  local skip = card.k == "skip" or (card.k == "back" and st.n == 2)
  if skip then say(st, Cards.Next(st), "skipped") end
  step(st, skip and 2 or 1)
  return true
end

-- pick: the colour for a wild card, whose hand for a 7 that swaps (Cards.Choice; nil for any other); call: "Mrgl!" with
-- the last but one.
function Cards.Play(st, id, pick, call)
  if Cards.Due(st) ~= st.turn or st.owes > 0 or not ALL[id] then return false end
  local held = false
  for _, mine in ipairs(st.hands[st.turn]) do held = held or mine == id end
  if not held or not fits(st, id) or not chosen(st, st.turn, id, pick) or (call and #st.hands[st.turn] ~= 2) then return false end
  put(st, id, pick, call, "play")
  return true
end

-- Who holds this card.
function Cards.Holder(st, id)
  for seat, hand in ipairs(st.hands) do
    for _, held in ipairs(hand) do if held == id then return seat end end
  end
end

-- Whoever holds this twin of the top card plays it, out of turn. Whoever's turn it was keeps a card just drawn.
function Cards.Jump(st, id, pick)
  local seat = Cards.Holder(st, id)
  if not seat or Cards.Twin(st, seat) ~= id or not chosen(st, seat, id, pick) then return false end
  st.turn, st.drew = seat, {}
  put(st, id, pick, false, "jump")
  return true
end

-- Draws one card; or takes all that are pending, and the turn is over.
function Cards.Draw(st)
  if not Cards.CanDraw(st) then return false end
  local seat = st.turn
  if st.pending > 0 then
    local got = take(st, seat, st.pending)
    say(st, seat, "hit", got)
    st.hit[seat], st.pending = math.max(st.hit[seat], got), 0
    step(st, 1)
    return true
  end
  local new = st.stock[#st.stock]
  st.drew[#st.drew + 1] = new
  take(st, seat, 1)
  local last = st.events[#st.events]
  if last and last.what == "draw" and last.seat == seat and last.turn == st.turns then last.n = last.n + 1
  else say(st, seat, "draw", 1) end
  return true
end

function Cards.Pass(st) -- ends the turn, without a card put down
  if not Cards.CanEnd(st) then return false end
  say(st, st.turn, "pass")
  step(st, 1)
  return true
end

function Cards.Call(st)
  if st.done or st.owes == 0 then return false end
  st.called[st.owes] = true
  say(st, st.owes, "call")
  st.owes = 0
  return true
end

function Cards.Forgot(st)
  if st.done or st.owes == 0 then return false end
  local seat = st.owes
  st.owes, st.forgot[seat] = 0, st.forgot[seat] + 1
  say(st, seat, "forgot", take(st, seat, 2))
  return true
end

-- A player leaves the round: a dummy plays on with the cards. With only dummies left all is over.
function Cards.Quit(st, seat)
  if not Cards.Due(st) or not st.human[seat] then return false end
  st.quit[seat], st.human[seat] = true, false
  say(st, seat, "quit")
  for other = 1, st.n do if st.human[other] then return true end end
  st.over, st.done, st.winner = true, true, 0
  return true
end

-- What a Training Dummy does on the turn: gets rid of the colour it holds most of, keeps the wild cards,
-- hits whoever is nearly out, swaps when others hold less. "draw", "pass" or "play", card, pick.
local function fewest(st, seat) -- whose hand to take with a 7, and how many cards that is
  local by, least
  for i = 1, st.n - 1 do
    local other = Cards.Other(st, seat, i)
    if other and (not least or #st.hands[other] < least) then by, least = i, #st.hands[other] end
  end
  return by, least
end

-- What a dummy picks with a card it plays (color: the one it would like).
function Cards.Pick(st, seat, id, color)
  local choice = Cards.Choice(st, seat, id)
  return choice == "color" and color or choice == "player" and fewest(st, seat) or nil
end

function Cards.Think(st, random)
  local can, count = Cards.Playable(st), { 0, 0, 0, 0 }
  if #can == 0 then return Cards.CanDraw(st) and (st.pending > 0 or #st.drew == 0 or st.draws == 9) and "draw" or "pass" end
  for _, id in ipairs(st.hands[st.turn]) do
    local s = ALL[id].s
    if s > 0 then count[s] = count[s] + 1 end
  end
  local color, danger, best, top = 1, #st.hands[Cards.Next(st)] <= 2, nil, nil
  for s = 2, 4 do if count[s] > count[color] then color = s end end
  for _, id in ipairs(can) do
    local card = ALL[id]
    local value = (card.s == 0 and -6 or count[card.s] * 1.5) + (danger and card.k ~= "n" and card.k ~= "wild" and 9 or 0)
      + (card.r and card.r / 10 or 0.5) + random() * 2
    if Cards.Choice(st, st.turn, id) == "player" then
      local _, least = fewest(st, st.turn)
      value = value + 2 * (#st.hands[st.turn] - 1 - least)
    end
    if not top or value > top then best, top = id, value end
  end
  return "play", best, Cards.Pick(st, st.turn, best, color)
end

-- A hand as it is shown: by colour, the numbers first, the wild ones last.
local SIGN = { skip = 20, back = 21, two = 22, wild = 0, four = 1 }
function Cards.Sorted(hand)
  local list = {}
  for i, id in ipairs(hand) do list[i] = id end
  local function rank(id) return (ALL[id].s - 1) % 5 * 100 + (ALL[id].r or SIGN[ALL[id].k]) end
  table.sort(list, function(a, b)
    local ra, rb = rank(a), rank(b)
    if ra ~= rb then return ra < rb end
    return a < b
  end)
  return list
end
