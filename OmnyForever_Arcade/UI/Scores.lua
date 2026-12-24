-- Arcade: the Scores view of the Module Tab. Left the list of what there is: the overview, the players,
-- every game, Solitaire's variants and the Daily; right the page of the chosen one (UI/ScoreOverview.lua,
-- ScorePlayers.lua, ScoreGame.lua, ScoreDaily.lua). While it is open the scores of others are asked for.
--   Scores.Show(key)          "overview", "players", a game's key, a variant's key or "daily"
--   Scores.ShowPlayer(name)   that player beside me, from anywhere
--   Scores.LookUp(text)       the same for a typed name, which is asked first
local _, ns = ...

local Style, Games, Stats, Book, List = ns.Style, ns.Games, ns.Stats, ns.Book, ns.List
local C = Style.COLOR

local Scores = {}
ns.Scores = Scores

local NAV_W, GAP, ROW_H = 176, 18, 19
local ASK_EVERY, LOOK_EVERY = 0.5, 5 -- seconds: a question to somebody when it is time for one, and a look at how old all is

local view, nav, rule
local pages = {} -- "overview", "players", "game", "daily"
local frames = {}
local shown = "overview"
local entries = {} -- of the list: { key, name, right } or { heading }

-- The list on the left -----------------------------------------------------------------------------

local function gameName(key)
  local game = Games.Get(key) or ns.Tables.GAMES[key]
  return game and game.name or Stats.Name(key)
end

local function gather(everybody)
  local mine = everybody[1].scores
  entries = { { key = "overview", name = "Overview" }, { key = "players", name = "Players", right = #everybody > 1 and tostring(#everybody - 1) } }
  local function add(key, name, part, whole) entries[#entries + 1] = { key = key, name = name, right = (whole or 0) > 0 and part .. " / " .. whole } end
  local tables, heading = {}, { heading = "For two" }
  entries[#entries + 1] = heading
  for _, key in ipairs(ns.App.stats:Keys()) do
    if Games.Get(key) then
      local r = mine.games[key]
      add(key, gameName(key), r and r.w, r and r.games)
    else tables[#tables + 1] = key end
  end
  entries[#entries + 1] = { heading = "For the group" }
  for _, key in ipairs(tables) do
    local r = mine.games[key]
    add(key, gameName(key), r and r.w, r and r.games)
  end
  entries[#entries + 1] = { heading = "Solitaire alone" }
  entries[#entries + 1] = { key = "daily", name = "Daily", right = mine.daily and tostring(mine.daily.solved) }
  for _, v in ipairs(Book.VARIANTS) do
    local r = mine.solo[v.key]
    add(v.key, v.name, r and r.won, r and r.played)
  end
end

local function buildNav()
  nav = List.New(view, ROW_H, function(row)
    List.Choice(row, 1)
    row.heading = Style.Text(row, "GameFontNormalSmall", C.faint)
    row.heading:SetPoint("BOTTOMLEFT", 0, 3)
    row:SetScript("OnClick", function(self) Scores.Show(entries[self.index].key) end)
  end, function(row, i)
    local entry = entries[i]
    row:EnableMouse(entry.key ~= nil)
    row.heading:SetText(entry.heading and entry.heading:upper() or "")
    row.left:SetText(entry.name or "")
    row:SetRight(entry.right or "", C.faint)
    row:SetChosen(entry.key == shown)
  end)
  nav.frame:SetPoint("TOPLEFT")
  rule = Style.Rect(view, C.line)
  rule:SetPoint("TOPLEFT", NAV_W + GAP / 2, 0)
  rule:SetWidth(1)
end

-- What is shown ------------------------------------------------------------------------------------------

-- The members of my group who have Omny Arcade.
local function groupWithArcade()
  local list, now = {}, ns.Game.Now()
  for _, member in ipairs(ns.App.Members()) do
    local status = ns.App.lobby:Status(member.name, now)
    if status ~= "none" and status ~= "asking" or ns.App.others:Get(member.name) then list[#list + 1] = member end
  end
  return list
end

local function pageOf(key) return pages[key] and key or "game" end

function Scores.Refresh()
  if not ns.App.others then return end -- not logged in yet
  local everybody = ns.App.others:Everybody(groupWithArcade())
  gather(everybody)
  nav:Refresh(#entries)
  local page = pageOf(shown)
  for name, frame in pairs(frames) do frame:SetShown(name == page) end
  pages[page].Refresh(shown, everybody)
end

function Scores.Show(key)
  shown = key
  Scores.Refresh()
end

function Scores.ShowPlayer(name)
  ns.ScorePlayers.Choose(name)
  shown = "players"
  ns.Tab.Show("scores")
end

function Scores.LookUp(text)
  if ns.ScorePlayers.LookUp(text) then shown = "players" else shown = "overview" end
  Scores.Refresh()
end

function Scores.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  buildNav()
  pages.overview, pages.players, pages.game, pages.daily = ns.ScoreOverview, ns.ScorePlayers, ns.ScoreGame, ns.ScoreDaily
  for name, page in pairs(pages) do
    frames[name] = page.Build(view)
    frames[name]:SetPoint("TOPLEFT", NAV_W + GAP, 0)
  end
  local asked, looked, waited = 0, 0, false
  view:SetScript("OnUpdate", function(_, dt)
    asked, looked = asked + dt, looked + dt
    if asked < ASK_EVERY then return end
    asked = 0
    ns.App.others:Ask()
    local waiting = shown == "players" and ns.ScorePlayers.Waiting()
    if looked >= LOOK_EVERY or waiting or waited then
      looked, waited = 0, waiting
      Scores.Refresh()
    end
  end)
  return view
end

function Scores.Resize(width, height)
  view:SetSize(width, height)
  nav:Resize(NAV_W, height)
  rule:SetHeight(height)
  for _, page in pairs(pages) do page.Resize(width - NAV_W - GAP, height) end
end
