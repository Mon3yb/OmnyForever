-- Arcade: the Training Dummies at a table (Tables.lua), played by the host's client: in Solitaire
-- Race like the one of the race for two (Practice.lua: by Solitaire's Hint, worked out in small steps,
-- now and then overlooking a move), in Racing Demon by a few rules of thumb (Crazy Murlocs: Murlocs.lua). No faster than a person. Pure.
local _, ns = ...

local Demon, Practice, Solitaire = ns.Demon, ns.Practice, ns.Solitaire

local Dummies = {}
ns.Dummies = Dummies

Dummies.MOVE_MIN, Dummies.MOVE_SPREAD = 1.4, 1.8 -- Racing Demon: seconds for a move
Dummies.OVERLOOK = 0.15

-- Each hand's search for the next move: no plain data, so not in the match (a reload starts it anew).
local hints = setmetatable({}, { __mode = "k" })

-- One small step of thinking for the dummies of a race; true while there is more to do.
function Dummies.Think(c)
  local m = c:Match()
  if not m or m.over or m.key ~= "group" then return false end
  for seat, h in pairs(m.hands) do
    if seat ~= m.me and not m.known[seat].how then
      local search = hints[h]
      if not search then
        search = Solitaire.HintSteps(h.st)
        hints[h] = search
      end
      if search:Step() then return true end
    end
  end
  return false
end

local function race(c, m, seat, h)
  local k = m.known[seat]
  if k.how then return true end
  local search = hints[h]
  if not search or not search.done then return false end
  local home, down, st = k.home, k.down, h.st
  local hint = (h.idle or 0) < Practice.STUCK and search.hint
  if hint and #st.stock > 0 and c.random() < Practice.OVERLOOK then hint = { draw = true } end
  hints[h] = nil
  if hint and (hint.draw and Solitaire.Draw(st) or hint.from and Solitaire.Move(st, hint.from, hint.n, hint.to)) then
    while m.set.safe == 1 and Solitaire.StepSafe(st) do end
    c:Game().Act(c, m, seat, "board", st)
    h.idle = (k.home ~= home or k.down ~= down) and 0 or (h.idle or 0) + 1
  else
    c:Game().Act(c, m, seat, "stop")
  end
  return true
end

local PLACES = { "d", "t1", "t2", "t3", "t4", "w" }

local function demon(c, m, seat, h)
  if c.random() < Dummies.OVERLOOK then return end
  local function try(...) return c:Game().Act(c, m, seat, ...) end
  for _, place in ipairs(PLACES) do if try("middle", place) then return end end
  for column = 1, Demon.COLUMNS do if #h.cols[column] > 0 and try("move", "d", 1, column) then return end end
  for a = 1, Demon.COLUMNS do
    for b = 1, Demon.COLUMNS do
      if a ~= b and #h.cols[a] > 0 and #h.cols[b] > 0 and try("move", "t" .. a, #h.cols[a], b) then return end
    end
  end
  for column = 1, Demon.COLUMNS do if try("move", "w", 1, column) then return end end
  try("draw")
end

-- One move of a seat this client plays.
function Dummies.Move(c, m, seat)
  local h = m.hands[seat]
  if m.key == "group" then return race(c, m, seat, h) end
  demon(c, m, seat, h)
  return true
end

function Dummies.Tick(c, m)
  local now = c.now()
  if m.over or now < m.startAt or c:Game().duel or m.key == "murlocs" then return end -- one in a match for two is Practice (Duels.lua), in Crazy Murlocs its move waits for its turn (Murlocs.lua)
  local min, spread = Dummies.MOVE_MIN, Dummies.MOVE_SPREAD
  if m.key == "group" then min, spread = Practice.MOVE_MIN, Practice.MOVE_SPREAD end
  for seat, h in pairs(m.hands) do
    if seat ~= m.me then
      h.nextAt = h.nextAt or m.startAt + min + c.random() * spread
      if now >= h.nextAt and Dummies.Move(c, m, seat) then h.nextAt = now + min + c.random() * spread end
    end
  end
end
