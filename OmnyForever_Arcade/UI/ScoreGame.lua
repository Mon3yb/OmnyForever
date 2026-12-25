-- Arcade: the page of one game in the Scores view: my numbers, everybody compared, my last results
-- (for Class Duel also my classes). A variant of Solitaire has the first two.
local _, ns = ...

local Style, Games, Rules, Stats, Book, ScoreTable = ns.Style, ns.Games, ns.Rules, ns.Stats, ns.Book, ns.ScoreTable
local C = Style.COLOR
local Percent, Of, Field, Clock, Ago = ScoreTable.Percent, ScoreTable.Of, ScoreTable.Field, ScoreTable.Clock, ScoreTable.Ago

local GamePage = {}
ns.ScoreGame = GamePage

local RESULT = { win = { "Won", C.hp }, loss = { "Lost", C.low }, draw = { "Drawn", C.dim } }

local frame, title, line, boxes, compare, last, lastEmpty
local tabs = {} -- of Class Duel, instead of the heading: "results", "classes"
local below = "results" -- which of them
local shownKey
local width, height = 0, 0

-- Everybody compared: item.r is the player's record of the game -------------------------------------

local function column(head, key, share, write, up)
  return { title = head, share = share, up = up, get = function(item) return item.r and item.r[key] end,
    text = function(item) return item.r and item.r[key] and write(item.r[key]) or "-" end }
end
local function rate(head, part, whole)
  return { title = head, share = 10, get = function(item) return item.r and item.r[part] / item.r[whole] end,
    text = function(item) return item.r and Percent(item.r[part], item.r[whole]) or "-" end }
end

local SOLO = { ScoreTable.NameColumn(26), ScoreTable.LevelColumn(8), column("Solved", "won", 9, tostring), column("Played", "played", 9, tostring), rate("Solved %", "won", "played"),
  column("Fewest moves", "bestMoves", 14, tostring, true), column("Best time", "bestTime", 11, Clock, true), ScoreTable.HeardColumn(11) }

local columnsOf = {} -- by game, made once

local function columns(key)
  if Book.Get(key) then return SOLO end
  if columnsOf[key] then return columnsOf[key] end
  local list = { ScoreTable.NameColumn(26), ScoreTable.LevelColumn(8), column("Won", "w", 7, tostring), column("Lost", "l", 7, tostring) }
  if Games.Get(key) then list[#list + 1] = column("Drawn", "d", 8, tostring) end
  list[#list + 1] = rate("Won %", "w", "games")
  list[#list + 1] = column("Best run", "best", 11, tostring)
  for _, f in ipairs(Stats.Shown(key)) do
    list[#list + 1] = column(f.head, f.key, 10, function(n) return Field(f, n) end, f.keep == "min")
  end
  list[#list + 1] = ScoreTable.HeardColumn(11)
  columnsOf[key] = list
  return list
end

-- My last results ------------------------------------------------------------------------------------

local function className(key) return key and Rules.Class(key) and Rules.Class(key).name or "?" end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local WENT = {} -- what I did in a round of the group, out of its detail
function WENT.group(d) return d.secs and "solved in " .. Clock(d.secs) or d.home and d.home .. " home" or "" end
function WENT.demon(d) return d.points and plural(d.points, "point") or "" end
function WENT.murlocs(d) return d.points and plural(d.points, "point") or (d.left or 0) > 0 and d.left .. " left in hand" or d.turns and plural(d.turns, "turn") or "" end

-- How a result came about, in the words of its game.
local function howItWent(r)
  local key = r.game or Games.DEFAULT
  local game = Games.Get(key)
  if r.names then return WENT[key] and WENT[key](r.detail or {}) or "" end
  if not game then return "" end
  if game.live then
    if not r.home then return "" end
    return "you " .. r.home .. ", they " .. (r.theirHome or 0) .. " home" .. (r.secs and "  ·  " .. Clock(r.secs) or "")
  end
  if game.board then return plural(r.rounds or 0, "turn") .. (r.detail and r.detail.goals and "  ·  " .. plural(r.detail.goals, "goal") or "") end
  return className(r.myClass) .. " vs " .. className(r.theirClass) .. "  ·  Round " .. tostring(r.rounds)
end

-- Who took part: the opponent, or everybody of the round by place.
local function against(r)
  if not r.names then return Style.Short(r.opponent) end
  local parts, crowd = {}, #r.names > 3 -- all of a big table have room only with their first names
  for i, x in ipairs(r.names) do
    local name = Style.Short((x.name:gsub("[<>]", "")))
    parts[i] = (x.place or "?") .. ". " .. (x.me and "You" or crowd and not x.name:find("<", 1, true) and ScoreTable.FirstName(name) or name)
  end
  return table.concat(parts, "   ")
end

local function result(r) return RESULT[r.result] or RESULT.draw end
local WHEN = { title = "When", share = 14, left = true, text = function(r) return Ago(r.time) end, color = function() return C.dim end }
local HOW = { title = "Result", share = 9, left = true, text = function(r) return result(r)[1] end, color = function(r) return result(r)[2] end }
local function white() return C.text end
local DUELS = { WHEN, HOW, { title = "Against", share = 30, left = true, text = against, color = white }, { title = "How it went", share = 40, left = true, text = howItWent } }
local ROUNDS = { WHEN, HOW, { title = "Places", share = 52, left = true, text = against, color = white }, { title = "You", share = 18, left = true, text = howItWent } }

local function count(head, key) return { title = head, share = 12, text = function(r) return tostring(r[key]) end } end
local CLASSES = { { title = "Your class", share = 27, left = true, text = function(r) return Style.PlayerName(className(r.class), r.class) end },
  count("Won", "w"), count("Lost", "l"), count("Drawn", "d"), { title = "Won %", share = 12, text = function(r) return Percent(r.w, r.games) end } }

local function refreshLast(key)
  local stats, duel = ns.App.stats, key == "cards"
  for which, tab in pairs(tabs) do
    tab:SetShown(duel)
    tab:SetActive(which == below)
  end
  last.head:SetShown(not duel)
  if duel and below == "classes" then
    last.table:SetColumns(CLASSES)
    last.table:Show(stats:Classes())
    lastEmpty:Hide()
    return
  end
  local list = {}
  for i, r in ipairs(stats:Recent(key)) do list[i] = setmetatable({ click = r.opponent ~= nil, name = r.opponent }, { __index = r }) end
  last.table:SetColumns(Games.Get(key) and DUELS or ROUNDS)
  last.table:Show(list)
  lastEmpty:SetShown(#list == 0)
end

-- The page -----------------------------------------------------------------------------------------------

function GamePage.Build(parent)
  frame = CreateFrame("Frame", nil, parent)
  title, line = ScoreTable.Title(frame)
  boxes = ScoreTable.Boxes.New(frame)
  boxes.frame:SetPoint("TOPLEFT", 0, -ScoreTable.TOP)
  local function player(item) ns.Scores.ShowPlayer(item.name) end
  compare = ScoreTable.Part(frame, "Compare", player)
  last = ScoreTable.Part(frame, "Your last results", player)
  lastEmpty = Style.Text(last.table.frame, "GameFontHighlightSmall", C.faint)
  lastEmpty:SetPoint("TOPLEFT", 8, -ScoreTable.HEAD_H - 5)
  lastEmpty:SetText("None yet. Practice does not count.")
  for i, def in ipairs({ { "results", "Your last results", 118 }, { "classes", "Your classes", 92 } }) do
    local tab = Style.ViewButton(frame, def[2], def[3], 18)
    tab:SetPoint("TOPLEFT", last.head, "TOPLEFT", (i - 1) * 122, 5)
    tab:SetScript("OnClick", function()
      below = def[1]
      ns.Scores.Refresh()
    end)
    tabs[def[1]] = tab
  end
  return frame
end

local function boxesOf(key, r)
  if Book.Get(key) then
    return { { r and Of(r.won, r.played) or "-", "Solved" .. (r and "  ·  " .. Percent(r.won, r.played) or "") },
      { r and r.bestMoves and tostring(r.bestMoves) or "-", "Fewest moves" }, { r and r.bestTime and Clock(r.bestTime) or "-", "Best time" } }
  end
  local list = { { r and Of(r.w, r.games) or "-", "Won" .. (r and "  ·  " .. Percent(r.w, r.games) or "") },
    { r and r.run .. " (best " .. r.best .. ")" or "-", "Wins in a row" } }
  for _, f in ipairs(Stats.Shown(key)) do list[#list + 1] = { Field(f, r and r[f.key]), f.name } end
  return list
end

local function layout()
  local room = height - ScoreTable.BODY
  if shownKey and Book.Get(shownKey) then compare:Place(0, ScoreTable.BODY, width, room)
  else ScoreTable.Pair(compare, last, 0, ScoreTable.BODY, width, room, width >= ScoreTable.WIDE, 0.56) end
end

function GamePage.Refresh(key, everybody)
  local variant = Book.Get(key)
  if shownKey ~= key then
    shownKey, last.table.list.first = key, 0
    compare.table:SetColumns(columns(key), 3)
    layout()
  end
  local part = variant and "solo" or "games"
  local mine = everybody[1].scores[part][key]
  title:SetText(variant and variant.name or Stats.Name(key))
  line:SetText(variant and "Darkmoon Solitaire, alone." or not mine and (Games.Get(key) and "Not played yet. Challenge somebody." or "Not played yet. Pick it for a game night.")
    or mine.last and "Last played: " .. Ago(mine.last) .. "." or "")
  boxes:Show(boxesOf(key, mine))
  local rows = {}
  for _, player in ipairs(everybody) do
    local r = player.scores and player.scores[part][key]
    if player.me or player.group or r then
      local item = ScoreTable.Item(player)
      item.r = r
      if not r then item.note = (player.me or player.state == "known") and "not played yet" or ScoreTable.Note(player) end
      rows[#rows + 1] = item
    end
  end
  for _, item in ipairs(rows) do
    if item.who.guess then
      local said = line:GetText() or ""
      line:SetText(said .. (said == "" and "" or "   ") .. "~ a level reckoned from the scores of an older Arcade")
      break
    end
  end
  compare.table:Show(rows)
  last:SetShown(variant == nil)
  if variant then for _, tab in pairs(tabs) do tab:Hide() end else refreshLast(key) end
end

function GamePage.Resize(w, h)
  width, height = w, h
  frame:SetSize(w, h)
  boxes:Resize(w)
  layout()
end
