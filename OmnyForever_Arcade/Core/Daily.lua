-- Arcade: the daily deal of Darkmoon Solitaire. One deal a day (UTC, by the server's
-- clock, so all time zones play the same one), numbered from 1. Its seed and par are
-- in Core/Deals.lua. Pure.
local _, ns = ...

local Daily = {}
ns.Daily = Daily

local DAY = 86400
local FIRST = 20811 * DAY -- 2026-12-24 00:00 UTC is where number 1 starts; before it, 1 as well

Daily.RULES = {
  "One deal a day, the same for everyone, and it can be solved. A new one comes at midnight UTC.",
  "Klondike, one card at a time. No Hint and no Hearthstone.",
  "Undo and Restart are free, but moves and time run on.",
  "Your first solution counts. Par is a good solution, not the best possible one.",
}

-- The number of the day at serverTime (seconds since 1970, as GetServerTime gives them).
function Daily.Number(serverTime)
  return math.max(1, math.floor((serverTime - FIRST) / DAY) + 1)
end

-- Seconds until the next number.
function Daily.Left(serverTime)
  return FIRST + Daily.Number(serverTime) * DAY - math.floor(serverTime)
end

local function clock(secs)
  secs = math.max(0, math.floor(secs))
  local h, m, s = math.floor(secs / 3600), math.floor(secs / 60) % 60, secs % 60
  return h > 0 and string.format("%d:%02d:%02d", h, m, s) or string.format("%d:%02d", m, s)
end

-- The line to share.
function Daily.Line(number, moves, par, secs)
  return string.format("Omny Arcade, Daily Solitaire #%d: solved in %d moves (par %d) and %s.", number, moves, par, clock(secs))
end
