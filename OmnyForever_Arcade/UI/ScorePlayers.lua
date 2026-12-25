-- Arcade: the page of the other players in the Scores view: everybody whose scores are known, a box to
-- look up any other one, and the chosen player's numbers beside mine.
local _, ns = ...

local Style, List, Others, Stats, Book, ScoreTable = ns.Style, ns.List, ns.Others, ns.Stats, ns.Book, ns.ScoreTable
local Avatar = ns.Avatar
local C = Style.COLOR
local floor = math.floor

local Players = {}
ns.ScorePlayers = Players

local LIST_W, BOX_H = 176, 24

local FACE, TOP = 44, 62 -- the head of the page: the icon, and where the numbers start

local frame, box, list, face, title, line, history, versus, empty
local chosen -- a name, nil: the first of the list
local names = {} -- the rows of the list: players of Others:Everybody, or { name } of somebody looked up

local function same(a, b) return a:lower() == b:lower() end

-- The comparison ------------------------------------------------------------------------------------

local WRITE = {
  of = function(n) return ScoreTable.Of(n.part, n.whole) .. (n.whole > 0 and "  ·  " .. ScoreTable.Percent(n.part, n.whole) or "") end,
  clock = ScoreTable.Clock, par = ScoreTable.Par, average = function(n) return ScoreTable.Par(n, true) end,
}
local function write(n, kind) return n and (WRITE[kind] or tostring)(n) or "-" end
local function color(side) return function(item) return item.better == side and C.hp or C.text end end
local function versusColumns(name)
  return {
    { title = "", share = 30, left = true, text = function(item) return item.game or "" end },
    { title = "", share = 28, left = true, text = function(item) return item.name end, color = function() return C.dim end },
    { title = "You", share = 23, text = function(item) return write(item.mine, item.kind) end, color = color("mine") },
    { title = name, share = 27, text = function(item) return write(item.theirs, item.kind) end, color = color("theirs") },
  }
end
local shownFor -- whose name the last column has

local function gameName(key)
  local variant = Book.Get(key)
  return key == "daily" and "Daily Solitaire" or variant and variant.name or Stats.Name(key)
end

-- The page --------------------------------------------------------------------------------------------

function Players.Choose(name)
  chosen = name
  versus.table.list.first = 0
end

-- Looks a typed name up and shows it. false when it is no possible one.
function Players.LookUp(text)
  local name = ns.App.LookUp(text)
  if name then Players.Choose(name) end
  return name ~= nil
end

local function buildBox()
  box = CreateFrame("EditBox", nil, frame)
  box:SetSize(LIST_W, BOX_H)
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetMaxLetters(48)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  local placeholder = Style.Text(box, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 8, 0)
  placeholder:SetText("Look up: name, then Enter")
  box:SetScript("OnTextChanged", function(self) placeholder:SetShown((self:GetText() or "") == "") end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self)
    if Players.LookUp(self:GetText() or "") then self:SetText("") end
    self:ClearFocus()
    ns.Scores.Refresh()
  end)
  Players.box = box
end

function Players.Build(parent)
  frame = CreateFrame("Frame", nil, parent)
  buildBox()
  box:SetPoint("TOPLEFT", 0, 0)
  list = List.New(frame, 24, function(row, n)
    List.Choice(row, n)
    row.face = Avatar.New(row, 18)
    row.face:SetPoint("LEFT", 8, 0)
    row.left:SetPoint("LEFT", 32, 0)
    row:SetScript("OnClick", function(self)
      Players.Choose(names[self.index].name)
      ns.Scores.Refresh()
    end)
  end, function(row, i)
    local player = names[i]
    row.face:SetPlayer(player.name, player.class)
    row:SetRight(player.group and "group" or ScoreTable.Ago(player.at), player.group and C.dim or C.faint)
    local room = LIST_W - 32 - 16 - floor(row.right:GetStringWidth() or 40)
    Avatar.Fit(row.left, ScoreTable.PlayerName(player), Style.PlayerName(ScoreTable.FirstName(Style.Short(player.name)), player.class), room)
    row:SetChosen(same(player.name, chosen))
  end)
  list.frame:SetPoint("TOPLEFT", 0, -BOX_H - 8)
  title, line = ScoreTable.Title(frame)
  face = Avatar.New(frame, FACE)
  face:SetPoint("TOPLEFT", LIST_W + 2 * ScoreTable.GAP, 0)
  history = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  for _, fs in ipairs({ title, line, history }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  versus = ScoreTable.Part(frame, "Side by side")
  empty = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOPLEFT", LIST_W + 2 * ScoreTable.GAP, -TOP)
  empty:SetJustifyH("LEFT")
  empty:SetSpacing(4)
  return frame
end

-- The players of the list, the group first; the chosen one always among them.
local function gather(everybody)
  names = {}
  for i = 2, #everybody do names[#names + 1] = everybody[i] end
  local player
  for _, p in ipairs(names) do if chosen and same(p.name, chosen) then player = p end end
  if chosen and not player then
    player = { name = chosen, state = ns.App.others:State(chosen) }
    table.insert(names, 1, player)
  end
  player = player or names[1]
  chosen = player and player.name
  return player
end

local HINT = {
  asking = "Asking %s...",
  old = "%s has an Omny Arcade from before 0.6.0, which does not tell its scores.",
  hidden = "%s does not share scores.",
  silent = "No answer from %s. Offline, or no Omny Arcade?",
}

-- What there is to say about a player besides the numbers.
local function about(player)
  local parts = {}
  if player.at then parts[1] = "Heard: " .. ScoreTable.Ago(player.at) end
  for _, r in ipairs(ns.App.stats:Opponents()) do
    if same(r.name, player.name) then
      parts[#parts + 1] = "your games for two against each other: " .. r.w .. " won, " .. r.l .. " lost" .. (r.d > 0 and ", " .. r.d .. " drawn" or "")
    end
  end
  return table.concat(parts, "  ·  ")
end

-- Title, level and how much they have played.
local function standing(who, scores)
  local parts, called = {}, Avatar.Title(who.title)
  if called then parts[1] = Style.Colored(called, C.amber) end
  if who.level then parts[#parts + 1] = "Level " .. (who.guess and "~" or "") .. who.level end
  local games = 0
  for _, r in pairs(scores and scores.games or {}) do games = games + r.games end
  if games > 0 then parts[#parts + 1] = games .. (games == 1 and " game" or " games") end
  return table.concat(parts, "  ·  ")
end

function Players.Refresh(_, everybody)
  local player = gather(everybody)
  list:Refresh(#names)
  title:SetText(player and ScoreTable.PlayerName(player) or "Players")
  local who = player and Avatar.Of(player.name, player.class)
  face:SetShown(player ~= nil)
  if player then face:Set(who) end
  line:SetText(player and standing(who, player.scores) or "")
  history:SetText(player and about(player) or "")
  local rows = player and player.scores and Others.Versus(everybody[1].scores, player.scores, ns.App.stats:Keys()) or {}
  for _, row in ipairs(rows) do row.game = row.head and gameName(row.key) end
  versus:SetShown(#rows > 0)
  if player and shownFor ~= player.name then
    shownFor = player.name
    versus.table:SetColumns(versusColumns(ScoreTable.FirstName(player.name)))
  end
  versus.table:Show(rows)
  empty:SetShown(#rows == 0)
  if not player then
    empty:SetText("Nobody's scores are known yet.\nMembers of your group who have Omny Arcade 0.6.0 or newer show up here by themselves"
      .. " while you look at the scores. Anybody else: write the name into the box and press Enter.")
  else
    empty:SetText(string.format(HINT[player.state] or "Nothing heard from %s yet. The box on the left asks: name, then Enter.", Style.Short(player.name)))
  end
end

-- Whether an answer is on its way, so the page looks again soon.
function Players.Waiting() return chosen ~= nil and ns.App.others:State(chosen) == "asking" end

function Players.Resize(width, height)
  frame:SetSize(width, height)
  list:Resize(LIST_W, height - BOX_H - 8)
  local x = LIST_W + 2 * ScoreTable.GAP
  for i, fs in ipairs({ title, line, history }) do
    fs:SetPoint("TOPLEFT", x + FACE + 14, -({ 0, 21, 37 })[i])
    fs:SetWidth(width - x - FACE - 14)
  end
  empty:SetWidth(width - x)
  versus:Place(x, TOP, math.min(width - x, 760), height - TOP)
end
