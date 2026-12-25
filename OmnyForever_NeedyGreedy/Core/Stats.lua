-- NeedyGreedy: the Stats. Pure Lua, no WoW API: numbers about players'
-- Picks, Rolls and Wins, always worked out from the History's stored Drops
-- (format version 1), never stored themselves.
local _, ns = ...

local Stats = {}
ns.Stats = Stats

-- part / whole, nil without a whole.
local function share(part, whole)
  if whole > 0 then return part / whole end
end

-- The stored Drops in the order of their time, the list order where it ties
-- (a Drop without a time takes the one before it).
local function inTimeOrder(drops)
  local order, last = {}, 0
  for i, d in ipairs(drops) do
    last = type(d.time) == "number" and d.time or last
    order[i] = { d = d, i = i, t = last }
  end
  table.sort(order, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    return a.i < b.i
  end)
  for i, o in ipairs(order) do order[i] = o.d end
  return order
end

-- A player's or character's name without its realm ("Omny Bonk-DieAldor" ->
-- "Omny Bonk"); nil for anything but a name.
function Stats.NamePart(name)
  return type(name) == "string" and name:match("^[^-]+") or nil
end

-- The players who could win stored Drop d by luck, as { [stored player] =
-- true } and how many they are: those with a known Roll and the winning kind
-- of Pick (Need, or Greed when nobody picked Need). nil when d does not count
-- for the Fair share: no Winner, or one who is not among them.
local function rollersOf(d)
  local kind = "Greed"
  for _, sp in ipairs(d.players or {}) do
    if sp.pick == "Need" then kind = "Need" end
  end
  local rollers, count, won = {}, 0, false
  for _, sp in ipairs(d.players or {}) do
    if sp.pick == kind and type(sp.roll) == "number" then
      rollers[sp], count = true, count + 1
      won = won or sp.isWinner == true
    end
  end
  if won then return rollers, count end
end

-- Every player of the stored Drops (oldest first, as History's Drops), one
-- per name (the name part: the same name with or without a realm is the same
-- player), each { name, class, drops, wins, picks = { Need, Greed, Pass }, needRate,
-- greedRate, passRate, needWins, needWinRate } (no Rates without Drops, no
-- Need Win Rate without a Need Pick), rolls (how many) and averageRoll (their
-- mean, none without a Roll), dryStreak (the Dry Streak now) and
-- longestDryStreak, counted in the order of the Drops' time; fairDrops (the
-- Drops that count for the Fair share: a Winner among the rollers, see
-- rollersOf), fairWins (the Wins on those), fairShare (1 / rollers for each)
-- and difference (fairWins - fairShare, none without such a Drop).
function Stats.Players(drops)
  local list, byName = {}, {}
  for _, d in ipairs(inTimeOrder(drops)) do
    local rollers, rollerCount = rollersOf(d)
    for _, sp in ipairs(d.players or {}) do
      local name = Stats.NamePart(sp.name)
      if name then
        local s = byName[name]
        if not s then
          s = { name = name, drops = 0, wins = 0, needWins = 0, rolls = 0, rollSum = 0, dryStreak = 0, longestDryStreak = 0,
            fairDrops = 0, fairWins = 0, fairShare = 0,
            picks = { Need = 0, Greed = 0, Pass = 0 } }
          byName[name] = s
          list[#list + 1] = s
        end
        s.class = sp.class or s.class
        if s.picks[sp.pick] then -- Need, Greed or Pass: Waiting, No Roll and hidden Picks do not count
          s.drops = s.drops + 1
          s.picks[sp.pick] = s.picks[sp.pick] + 1
        end
        if sp.pick == "Need" and not sp.isWinner then
          s.dryStreak = s.dryStreak + 1
          s.longestDryStreak = math.max(s.longestDryStreak, s.dryStreak)
        end
        if type(sp.roll) == "number" then
          s.rolls, s.rollSum = s.rolls + 1, s.rollSum + sp.roll
        end
        if rollers and rollers[sp] then
          s.fairDrops, s.fairShare = s.fairDrops + 1, s.fairShare + 1 / rollerCount
          if sp.isWinner then s.fairWins = s.fairWins + 1 end
        end
        if sp.isWinner then
          s.dryStreak = 0
          s.wins = s.wins + 1
          if sp.pick == "Need" then s.needWins = s.needWins + 1 end
        end
      end
    end
  end
  for _, s in ipairs(list) do
    s.needRate, s.greedRate, s.passRate =
      share(s.picks.Need, s.drops), share(s.picks.Greed, s.drops), share(s.picks.Pass, s.drops)
    s.needWinRate = share(s.needWins, s.picks.Need)
    s.averageRoll = share(s.rollSum, s.rolls)
    if s.fairDrops > 0 then s.difference = s.fairWins - s.fairShare end
  end
  return list
end

-- You: the player of Stats.Players' list named like the logged-in character
-- ("Omny Bonk", as the History keeps it), matched by the name part; nil when
-- that character has no Drops yet.
function Stats.You(players, character)
  local name = Stats.NamePart(character)
  if not name then return nil end
  for _, s in ipairs(players) do
    if s.name == name then return s end
  end
end

-- What a missing number reads as (a player without Drops or without a Roll).
Stats.NONE = "–"

-- A Rate (0 to 1) as "67%", Stats.NONE without one.
function Stats.PercentText(rate)
  if type(rate) ~= "number" then return Stats.NONE end
  return string.format("%d%%", math.floor(rate * 100 + 0.5))
end

-- An Average Roll or a Fair share as "52.5", Stats.NONE without one.
function Stats.RollText(average)
  if type(average) ~= "number" then return Stats.NONE end
  return string.format("%.1f", average)
end

-- A Difference as "+16.5" or "-2.2" ("0.0" when nothing is left after
-- rounding), Stats.NONE without one.
function Stats.DifferenceText(difference)
  if type(difference) ~= "number" then return Stats.NONE end
  local text = string.format("%+.1f", difference)
  return (text == "+0.0" or text == "-0.0") and "0.0" or text
end

-- The player table ------------------------------------------------------------------

-- How the table is sorted until the player clicks a column header: the highest
-- Difference first (by Wins, whoever was at every Drop is on top).
Stats.DEFAULT_SORT = { column = "difference", descending = true }

-- A copy of players sorted by sort { column (a field of Stats.Players'), descending };
-- a player without a value there last either way, ties by name.
function Stats.Sort(players, sort)
  local list = {}
  for i, s in ipairs(players) do list[i] = s end
  local column, descending = sort.column, sort.descending
  table.sort(list, function(a, b)
    local x, y = a[column], b[column]
    if x ~= y then
      if x == nil or y == nil then return y == nil end -- no value: last both ways
      if descending then return x > y end
      return x < y
    end
    return a.name < b.name
  end)
  return list
end

-- The sort after a click on column's header, from sort: that column the other
-- way round when it is sorted by it already, else that column in its own
-- direction (the Player A to Z, numbers most first).
function Stats.SortBy(sort, column)
  if sort.column == column then return { column = column, descending = not sort.descending } end
  return { column = column, descending = column ~= "name" }
end

-- Fewer Drops than this, and a player's percentages say little (the table greys them).
Stats.SMALL_SAMPLE = 5

function Stats.IsSmallSample(s)
  return s.drops < Stats.SMALL_SAMPLE
end

-- Fewer Rolls than this say little about luck (the Difference, two players side by side).
Stats.FEW_ROLLS = 20

function Stats.IsFewRolls(count)
  return count < Stats.FEW_ROLLS
end

-- The table's rows: the Pinned Players (isPinned(player) true) on top, then
-- the rest (those isShown(player) is true for; without isShown everybody),
-- each block sorted by sort.
-- Returns the rows and how many of them, from the top, are pinned.
function Stats.Table(players, sort, isPinned, isShown)
  local pinned, rest = {}, {}
  for _, s in ipairs(players) do
    if isPinned(s) then pinned[#pinned + 1] = s
    elseif not isShown or isShown(s) then rest[#rest + 1] = s end
  end
  local rows = Stats.Sort(pinned, sort)
  for _, s in ipairs(Stats.Sort(rest, sort)) do rows[#rows + 1] = s end
  return rows, #pinned
end
