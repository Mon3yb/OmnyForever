-- Arcade: the first page of the Scores view: all in all, a line per game, and who I played against.
-- A click on a game or a player goes to its page.
local _, ns = ...

local Style, ScoreTable = ns.Style, ns.ScoreTable
local C = Style.COLOR
local Percent, Of = ScoreTable.Percent, ScoreTable.Of

local Overview = {}
ns.ScoreOverview = Overview

local frame, boxes, games, opponents, empty

local function number(title, key, share)
  return { title = title, share = share or 9, get = function(item) return item[key] end, text = function(item) return tostring(item[key]) end }
end
local function named(title, text)
  return { title = title, share = 25, left = true, up = true, get = function(item) return item.name:lower() end, text = text }
end
local RATE = { title = "Won %", share = 10, get = function(item) return item.w / item.games end, text = function(item) return Percent(item.w, item.games) end }
local PLAYED = { title = "Played", share = 12, get = function(item) return item.last end, text = function(item) return ScoreTable.Ago(item.last) end }

local GAMES = { named("Game", function(item) return item.name end), number("Won", "w"), number("Lost", "l"), number("Drawn", "d"), RATE,
  number("Best run", "best", 11), PLAYED }
local OPPONENTS = { named("Opponent", ScoreTable.PlayerName), number("Won", "w"), number("Lost", "l"), number("Drawn", "d"), RATE,
  number("Games", "games", 11), PLAYED }
OPPONENTS[1].face = function(item) return item.who end

function Overview.Build(parent)
  frame = CreateFrame("Frame", nil, parent)
  local title, line = ScoreTable.Title(frame)
  title:SetText("Overview")
  line:SetText("Against real players. Practice, and rounds with dummies alone, do not count.")
  boxes = ScoreTable.Boxes.New(frame)
  boxes.frame:SetPoint("TOPLEFT", 0, -ScoreTable.TOP)
  games = ScoreTable.Part(frame, "Your games", function(item) ns.Scores.Show(item.key) end)
  games.table:SetColumns(GAMES, 2)
  opponents = ScoreTable.Part(frame, "Your opponents in games for two", function(item) ns.Scores.ShowPlayer(item.name) end)
  opponents.table:SetColumns(OPPONENTS, 6)
  empty = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOPLEFT", 0, -ScoreTable.BODY)
  empty:SetJustifyH("LEFT")
  empty:SetSpacing(4)
  empty:SetText("No results yet. Challenge somebody, or start a game night: every finished game shows up here."
    .. "\nThe scores of others: under each game on the left, and under Players.")
  return frame
end

-- "W3" (Stats:Streak) for its box.
local function streakBox(streak)
  if not streak then return { "-", "In a row" } end
  local kind = streak:sub(1, 1)
  return { streak:sub(2), (kind == "W" and "Wins" or kind == "L" and "Losses" or "Draws") .. " in a row" }
end

function Overview.Refresh(_, everybody)
  local stats, mine = ns.App.stats, everybody[1].scores
  local two, tables = stats:Totals(), stats:TableTotals()
  local solved, played = 0, 0
  for _, r in pairs(mine.solo) do solved, played = solved + r.won, played + r.played end
  local function won(t, where) return { Of(t.w, t.games), "Won " .. where .. (t.games > 0 and "  ·  " .. Percent(t.w, t.games) or "") } end
  boxes:Show({ won(two, "for two"), won(tables, "in the group"), streakBox(stats:Streak()), { Of(solved, played), "Solitaire solved" },
    { mine.daily and tostring(mine.daily.solved) or "-", "Dailies solved" } })

  local rows, class = {}, {}
  for key, r in pairs(mine.games) do
    rows[#rows + 1] = { key = key, name = ns.Stats.Name(key), click = true, w = r.w, l = r.l, d = r.d, games = r.games, best = r.best, last = r.last }
  end
  for _, player in ipairs(everybody) do if player.name then class[player.name:lower()] = player.class end end
  local list = stats:Opponents()
  for _, r in ipairs(list) do
    r.click, r.class = true, class[r.name:lower()]
    r.who = ns.Avatar.Of(r.name, r.class)
  end
  empty:SetShown(#rows == 0)
  games:SetShown(#rows > 0)
  opponents:SetShown(#list > 0)
  games.table:Show(rows)
  opponents.table:Show(list)
end

function Overview.Resize(width, height)
  frame:SetSize(width, height)
  boxes:Resize(width)
  empty:SetWidth(width)
  ScoreTable.Pair(games, opponents, 0, ScoreTable.BODY, width, height - ScoreTable.BODY, width >= ScoreTable.WIDE, width >= ScoreTable.WIDE and 0.5 or 0.58)
end
