-- NeedyGreedy: Together. Pure Lua, no WoW API: who the account often plays
-- with (the Regulars) and the logged-in character side by side with another
-- player over their Shared Drops. Worked out from the History's stored Drops
-- like the Stats (Core/Stats.lua), never stored.
local _, ns = ...

local Together = {}
ns.Together = Together

-- A Regular was on Drops with one of the account's characters on this many days.
Together.REGULAR_DAYS = 3
-- A day starts at this hour, so that an evening past midnight is one day.
Together.DAY_START = 6

-- The day (its date, "2025-12-22") a Drop stored at `time` belongs to.
-- date(format, time) writes a time in local time (the client's date); nil
-- without a time or when date gives nothing.
function Together.Day(time, date)
  if type(time) ~= "number" then return nil end
  local hour = tonumber(date("%H", time) or nil)
  if not hour then return nil end
  if hour < Together.DAY_START then
    -- Late the evening before: an hour from midnight at least, so that a clock change that night does not matter.
    time = time - (hour + 2) * 3600
  end
  return date("%Y-%m-%d", time)
end

-- The players of stored Drop d by their name part.
local function byName(d)
  local players = {}
  for _, p in ipairs(d.players or {}) do
    local name = ns.Stats.NamePart(p.name)
    if name then players[name] = p end
  end
  return players
end

-- The Regulars of the stored Drops as { [name] = true }: listed on Drops
-- (whatever the Pick, No Roll too) together with one of the account's own
-- characters on REGULAR_DAYS days or more. The own characters are none.
function Together.Regulars(drops, ownCharacters, date)
  local own = {}
  for _, character in ipairs(ownCharacters) do
    local name = ns.Stats.NamePart(character)
    if name then own[name] = true end
  end
  local seen, count, regulars = {}, {}, {}
  for _, d in ipairs(drops) do
    local players, withOwn = byName(d), false
    for name in pairs(players) do withOwn = withOwn or own[name] == true end
    local day = withOwn and Together.Day(d.time, date)
    if day then
      for name in pairs(players) do
        if not own[name] then
          local days = seen[name] or {}
          seen[name] = days
          if not days[day] then
            days[day] = true
            count[name] = (count[name] or 0) + 1
            if count[name] >= Together.REGULAR_DAYS then regulars[name] = true end
          end
        end
      end
    end
  end
  return regulars
end

local PICKED = { Need = true, Greed = true, Pass = true }

-- The logged-in character `character` and the player `other` side by side:
--   shared, days, kills   their Shared Drops (both picked Need, Greed or
--                         Pass), on how many days and of how many Boss Kills
--   samePick              the Shared Drops where both have the same Pick and a
--                         Roll; the numbers below cover only these
--   you, other            each { higher (how often theirs was the higher Roll),
--                         wins, averageRoll (nil without a Roll), needWins (the
--                         wins among bothNeed) }
--   ties                  how often both Rolls were the same
--   bothNeed              how often that Pick was Need
function Together.Compare(drops, character, other, date)
  local you, them = { higher = 0, wins = 0, needWins = 0 }, { higher = 0, wins = 0, needWins = 0 }
  local c = { shared = 0, days = 0, kills = 0, samePick = 0, ties = 0, bothNeed = 0, you = you, other = them }
  local yourName, otherName = ns.Stats.NamePart(character), ns.Stats.NamePart(other)
  if not (yourName and otherName) then return c end
  local days, yourSum, otherSum = {}, 0, 0

  local function count(a, b)
    c.samePick = c.samePick + 1
    yourSum, otherSum = yourSum + a.roll, otherSum + b.roll
    if a.roll > b.roll then you.higher = you.higher + 1
    elseif b.roll > a.roll then them.higher = them.higher + 1
    else c.ties = c.ties + 1 end
    local need = a.pick == "Need"
    if need then c.bothNeed = c.bothNeed + 1 end
    for player, s in pairs({ [a] = you, [b] = them }) do
      if player.isWinner then
        s.wins = s.wins + 1
        if need then s.needWins = s.needWins + 1 end
      end
    end
  end

  for _, kill in ipairs(ns.History.Kills(drops)) do
    local before = c.shared
    for _, d in ipairs(kill.drops) do
      local players = byName(d)
      local a, b = players[yourName], players[otherName]
      if a and b and PICKED[a.pick] and PICKED[b.pick] then
        c.shared = c.shared + 1
        local day = Together.Day(d.time, date)
        if day and not days[day] then
          days[day] = true
          c.days = c.days + 1
        end
        if a.pick == b.pick and type(a.roll) == "number" and type(b.roll) == "number" then count(a, b) end
      end
    end
    if c.shared > before then c.kills = c.kills + 1 end
  end
  if c.samePick > 0 then
    you.averageRoll, them.averageRoll = yourSum / c.samePick, otherSum / c.samePick
  end
  return c
end
