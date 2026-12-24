-- Arcade: the Scores view of the Module Tab: the totals of all Duels, then a
-- table: per game, class or opponent, the last Duels, or Solitaire per variant
-- with the dailies solved (there without the totals: nobody was beaten).
local _, ns = ...

local Style, Games, Rules, List = ns.Style, ns.Games, ns.Rules, ns.List
local C = Style.COLOR

local Scores = {}
ns.Scores = Scores

local ROW_H, LIST_TOP = 20, 92
local VIEWS = { "Games", "Classes", "Opponents", "Recent", "Solitaire" }
local VIEW_W = 92
local DAILIES = 60 -- so many days back
local COLUMNS = { 0, 0.34, 0.50, 0.66, 0.82 } -- where each starts, as shares of the width
local WINS = { "", "Won", "Lost", "Draw", "Win rate" }
local HEADS = {
  Games = { "Game", unpack(WINS, 2) }, Classes = { "Your class", unpack(WINS, 2) }, Opponents = { "Opponent", unpack(WINS, 2) },
  Recent = { "Opponent", "Result", "Game", "How it went" },
  Solitaire = { "Deal", "Won", "Played", "Moves", "Time" },
}
local WIDE = { Recent = 4 } -- the last column goes on to the edge
local RESULT = { win = { "Win", C.hp }, loss = { "Loss", C.low }, draw = { "Draw", C.dim } }

local view, totals, rate, list, empty
local heads, buttons = {}, {}
local shown = "Games"
local items = {} -- each { text of every column, share = part won }

local function percent(r) return math.floor(100 * r.w / r.games + 0.5) end

local function versus(name, r)
  if r.games == 0 then return { name, "-", "-", "-", "" } end
  return { name, tostring(r.w), tostring(r.l), tostring(r.d), percent(r) .. "%", share = r.w / r.games }
end

local function className(key) return key and Rules.Class(key) and Rules.Class(key).name or "?" end

-- How a finished Duel went, in the words of its game.
local function howItWent(r, game)
  if game and game.live then
    if not r.home then return "" end
    return "you " .. r.home .. ", they " .. (r.theirHome or 0) .. " home" .. (r.secs and "  ·  " .. ns.SolitaireWindow.Clock(r.secs) or "")
  end
  if game and game.board then return tostring(r.rounds) .. (r.rounds == 1 and " turn" or " turns") end
  return className(r.myClass) .. " vs " .. className(r.theirClass) .. "  ·  Round " .. tostring(r.rounds)
end

local FILL = {}
function FILL.Games(stats)
  for _, r in ipairs(stats:Games()) do items[#items + 1] = versus(Games.Get(r.game).name, r) end
  for _, r in ipairs(stats:Tables()) do items[#items + 1] = versus(ns.Tables.GAMES[r.game].name .. ", table", r) end
end
function FILL.Classes(stats)
  for _, r in ipairs(stats:Classes()) do items[#items + 1] = versus(Style.PlayerName(className(r.class), r.class), r) end
end
function FILL.Opponents(stats) for _, r in ipairs(stats:Opponents()) do items[#items + 1] = versus(Style.Short(r.name), r) end end
function FILL.Recent(stats)
  for _, r in ipairs(stats:Recent()) do
    local game = Games.Get(r.game or Games.DEFAULT)
    local result = RESULT[r.result] or RESULT.draw
    items[#items + 1] = { Style.Short(r.opponent), Style.Colored(result[1], result[2]), game and game.name or "?", howItWent(r, game) }
  end
end
function FILL.Solitaire()
  local clock = ns.SolitaireWindow.Clock
  for _, v in ipairs(ns.Book.VARIANTS) do
    local r = ns.Book.Record(v.key)
    items[#items + 1] = { v.name, tostring(r.won), tostring(r.played), r.bestMoves and tostring(r.bestMoves) or "-", r.bestTime and clock(r.bestTime) or "-" }
  end
  local today = ns.Play.Today()
  for number = today, math.max(1, today - DAILIES + 1), -1 do
    local r = ns.Book.Daily(number)
    if r then items[#items + 1] = { "Daily #" .. number, "", "", r.moves .. " (par " .. select(2, ns.Deals.Daily(number)) .. ")", clock(r.secs) } end
  end
end

-- Whether the view shown has nothing to say yet.
local function nothing(stats)
  if shown == "Solitaire" then return false end
  return not stats or stats:Totals().games == 0 and (shown ~= "Games" or #stats:Tables() == 0)
end

function Scores.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  totals = Style.Text(view, "GameFontNormalLarge", C.text)
  totals:SetPoint("TOPLEFT", 0, -4)
  rate = Style.Text(view, "GameFontHighlightSmall", C.dim)
  rate:SetPoint("TOPLEFT", 0, -26)
  for i, name in ipairs(VIEWS) do
    local b = Style.ViewButton(view, name, VIEW_W, 20)
    b:SetPoint("TOPLEFT", (i - 1) * (VIEW_W + 2), -46)
    b:SetScript("OnClick", function()
      shown, list.first = name, 0
      Scores.Refresh()
    end)
    buttons[name] = b
  end
  for i = 1, #COLUMNS do heads[i] = Style.Text(view, "GameFontHighlightSmall", C.faint) end
  list = List.New(view, ROW_H, function(row, n)
    if n % 2 == 1 then Style.Fill(row, C.panel) end
    row.cells = {}
    for i = 1, #COLUMNS do
      local cell = Style.Text(row, "GameFontHighlightSmall", i == 1 and C.text or C.dim)
      cell:SetJustifyH("LEFT")
      cell:SetWordWrap(false)
      row.cells[i] = cell
    end
    row.bar = Style.Bar(row, 60, 4)
    row.bar:SetColor(C.accent)
  end, function(row, i)
    local item = items[i]
    local left = 8
    for n, cell in ipairs(row.cells) do
      cell:SetText(item[n] or "")
      local x = math.floor(COLUMNS[n] * list.width) + left
      local stop = (n == #COLUMNS or WIDE[shown] == n) and row.width or math.floor(COLUMNS[n + 1] * list.width)
      if cell.x ~= x or cell.stop ~= stop then
        cell.x, cell.stop = x, stop
        cell:ClearAllPoints()
        cell:SetPoint("LEFT", x, 0)
        cell:SetWidth(math.max(1, stop - x))
        if n == #COLUMNS then
          row.bar:ClearAllPoints()
          row.bar:SetPoint("LEFT", x + 38, 0)
        end
      end
    end
    row.bar:SetShown(item.share ~= nil)
    if item.share then row.bar:SetValue(item.share, 1) end
  end)
  list.frame:SetPoint("TOPLEFT", 0, -LIST_TOP)
  empty = Style.Text(view, "GameFontDisableSmall", C.faint)
  empty:SetPoint("TOPLEFT", 8, -LIST_TOP - 6)
  empty:SetText("No Duels yet. Practice does not count.")
  return view
end

function Scores.Refresh()
  local stats = ns.App.stats
  local t = stats and stats:Totals() or { w = 0, l = 0, d = 0, games = 0 }
  totals:SetText(t.w .. " won   " .. t.l .. " lost" .. (t.d > 0 and "   " .. t.d .. " drawn" or ""))
  local streak = stats and stats:Streak()
  rate:SetText(t.games > 0 and percent(t) .. "% won" .. (streak and "  ·  streak " .. streak or "") or "All games for two, against real players.")
  totals:SetShown(shown ~= "Solitaire")
  rate:SetShown(shown ~= "Solitaire")
  for name, b in pairs(buttons) do b:SetActive(name == shown) end
  for i = #items, 1, -1 do items[i] = nil end
  local none = nothing(stats)
  if not none then FILL[shown](stats) end
  for i, fs in ipairs(heads) do fs:SetText(not none and HEADS[shown][i] or "") end
  empty:SetShown(none)
  list:Refresh(#items)
end

function Scores.Resize(width, height)
  view:SetSize(width, height)
  list:Resize(width, height - LIST_TOP)
  for i, fs in ipairs(heads) do
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", math.floor(COLUMNS[i] * width) + 8, -LIST_TOP + 16)
  end
end
