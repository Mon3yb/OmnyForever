-- Arcade: Racing Demon, the cards in front of one player: a deck of the own, 13 cards (or fewer) of
-- it in the demon, four columns, the rest a stock. What lies in the middle is Middle.lua's. Pure.
--
-- Hand: { demon, cols[1..4], stock, waste (piles of { s = suit 1..4, r = rank 1..13, up }, the last one
--   on top), draw (1 or 3), useful (something was played since the stock was last turned over) }
-- A place is "d" (the demon), "w" (the waste) or "t1" .. "t4" (a column).
local _, ns = ...

local Sim, Solitaire = ns.Sim, ns.Solitaire

local Demon = { COLUMNS = 4 }
ns.Demon = Demon

-- The hand of a seat: everybody has another deck out of the one seed.
function Demon.Deal(seed, seat, cards, draw)
  local o, deck = { s = (seed + seat * 7919) % 2147483646 + 1 }, {}
  for s = 1, 4 do for r = 1, 13 do deck[#deck + 1] = { s = s, r = r, up = true } end end
  for i = #deck, 2, -1 do
    local j = Sim.Int(o, i) + 1
    deck[i], deck[j] = deck[j], deck[i]
  end
  local h = { demon = {}, cols = {}, stock = deck, waste = {}, draw = draw, useful = true }
  for i = 1, cards do h.demon[i] = table.remove(deck) end
  for c = 1, Demon.COLUMNS do h.cols[c] = { table.remove(deck) } end
  return h
end

function Demon.Pile(h, place)
  if place == "d" then return h.demon elseif place == "w" then return h.waste end
  return h.cols[tonumber(place:match("^t([1-4])$"))]
end

-- The next cards of the stock, or the waste back into it, in the same order. When nothing could be
-- played in a whole pass and three are drawn, the first card goes to the bottom: other cards come up.
function Demon.Draw(h)
  if #h.stock > 0 then
    for _ = 1, math.min(h.draw, #h.stock) do h.waste[#h.waste + 1] = table.remove(h.stock) end
    return true
  end
  if #h.waste == 0 then return false end
  while #h.waste > 0 do h.stock[#h.stock + 1] = table.remove(h.waste) end
  if not h.useful and h.draw == 3 then table.insert(h.stock, 1, table.remove(h.stock)) end
  h.useful = false
  return true
end

-- Whether card may go onto a column: downwards, red on black and black on red; anything onto an empty one.
function Demon.Fits(h, card, column)
  local pile = h.cols[column]
  local top = pile[#pile]
  return not top or (Solitaire.Warm(top.s) ~= Solitaire.Warm(card.s) and top.r == card.r + 1)
end
