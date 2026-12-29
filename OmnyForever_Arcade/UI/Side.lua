-- Arcade: the view Side games of the Module Tab: Four or Five in a Row, Zeppelin Hunt and Tic-Tac-Toe, a move now
-- and then beside something else. Left the posters, below them the games that run (invitations first, those of my
-- other characters last and dim), right who plays (App.People) and the big button. Before a game with options
-- (Four or Five in a Row) the panel turns into the step that sets them, as the Challenge view does
-- (UI/SetupStep.lua); the invited player reads them before accepting. They are played in UI/SideWindow.lua.
--   SideTab.Choose(key)   the game chosen, kept in OmnyArcadeDB.sideGame
--   SideTab.Text(key)     the game as it is sent, with its options
local _, ns = ...

local Style, Panel, List, Games, Side, Window, Setup = ns.Style, ns.Panel, ns.List, ns.Games, ns.Side, ns.SideWindow, ns.Setup
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local SideTab = {}
ns.SideTab = SideTab

local POSTER_GAP, POSTER_H = 10, 190
local ROW_H, HEAD_H, BOX_H = 24, 22, 24
local LINE = { five = "Four or five stones in a row", zeppelins = "Three shots into the clouds", tictactoe = "One quick board after another" }

local view, panel, posters, whoHead, people, box, gamesHead, games, none, step
local entries, running = {}, {}
local chosen -- who is to be invited: an entry of App.People, or { name, typed = true }
local setting -- what is being set up before the invitation: { key, name, label, text, go }, nil: nothing

local function S() return ns.App.side end
local function first(name) return Style.Short(name):match("^%S+") or name end

function SideTab.Chosen()
  local key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.sideGame
  for _, k in ipairs(Games.SIDE) do if k == key then return key end end
  return Games.SIDE[1]
end

function SideTab.Choose(key)
  if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.sideGame = key end
  setting = nil
  ns.Tab.Refresh()
end

-- The game as it is sent. Tic-Tac-Toe's own options are a Duel's: a series beside has neither a clock nor
-- boards to win, so it goes as the plain key.
function SideTab.Text(key) return Games.Get(key).sideOptions and Setup.Next(key) or key end

-- Shows the step that sets the options, or nothing (nil).
local function setUp(def)
  setting = def
  ns.Tab.Refresh()
end
SideTab.SetUp = setUp

-- Who plays -------------------------------------------------------------------------------------------------

-- What is known of somebody: text, colour.
local function statusOf(p)
  if S() and S():With(p.name, SideTab.Chosen()) then return "Plays with you", C.accent end
  if p.unreachable then return ns.Names.Words().unreachableBrief, C.faint end
  if Side.HasThem(p.version, SideTab.Text(SideTab.Chosen())) == false then return "Older version", C.low end
  if p.status == "ready" then return "Ready", C.hp elseif p.status == "busy" then return "Playing", C.amber
  elseif p.status == "dnd" then return "Do not disturb", C.dim elseif p.status == "version" then return "Other version", C.low
  elseif p.status == "asking" then return "Asking...", C.dim end
  if p.online == false then return "Offline", C.dim end
  if p.status == "silent" then return "No answer", C.faint end
  if p.version then return "Has Omny Arcade", C.dim end
  if p.from == "recent" then return "Played before", C.dim end
  if p.from == "guild" then return "Guild", C.dim end
  return p.from == "group" and "No Omny Arcade" or p.typed and "Not known" or "Online", p.from == "group" and C.faint or C.dim
end

local function same(a, b) return ns.Session.SameName(a, b) end

-- Fills entries: who was typed in, then everybody else. Keeps the one chosen fresh.
local function gather()
  entries = {}
  local found
  for i, p in ipairs(ns.App.People()) do
    entries[i] = p
    if chosen and same(p.name, chosen.name) then found = p end
  end
  if found then chosen = found
  elseif chosen then
    chosen = { name = chosen.name, class = chosen.class, typed = true, unreachable = ns.App.Unreachable(chosen.name), status = ns.App.lobby:StatusOf(chosen.name, ns.Game.Now()), version = ns.App.lobby:Known(chosen.name) }
    table.insert(entries, 1, chosen)
  end
end

local function choose(p)
  chosen = p
  -- Friends and the group are asked by themselves; anybody else only by this click.
  if not p.unreachable and (p.status == "none" or p.status == "silent") and p.from ~= "group" then ns.App.AskOne(p.name) end
  ns.Tab.Refresh()
end

function SideTab.ChooseName(name)
  name = ns.App.ProperName(name)
  if name == "" then return false end
  if same(name, ns.App.me) then
    ns.App.Print("You cannot play with yourself.")
    return false
  end
  choose({ name = name, unreachable = ns.App.Unreachable(name), status = ns.App.lobby:StatusOf(name, ns.Game.Now()) })
  return true
end

local function buildPeople()
  whoHead = Style.Heading(panel.body, "Who plays?")
  whoHead:SetPoint("TOPLEFT", 0, -3)
  people = List.New(panel.body, ROW_H, function(row, n)
    List.Choice(row, n)
    row.face = Window.Face(row, 18)
    row.face:SetPoint("LEFT", 7, 0)
    row.left:ClearAllPoints()
    row.left:SetPoint("LEFT", 31, 0)
    row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
    row:SetScript("OnClick", function(self) if entries[self.index] then choose(entries[self.index]) end end)
  end, function(row, i)
    local p = entries[i]
    row.face:SetPlayer(p.name, p.class)
    row.left:SetText(Style.PlayerName(Style.Short(p.name), p.class))
    row:SetRight(statusOf(p))
    row:SetChosen(p == chosen)
  end)
  people.frame:SetPoint("TOPLEFT", 0, -HEAD_H)
  none = Style.Text(people.frame, "GameFontDisableSmall", C.faint)
  none:SetPoint("TOPLEFT", 9, -7)
  none:SetJustifyH("LEFT")
  none:SetText("Nobody here yet. Friends who are online, your group and those you have played before show up here.")
  step = ns.SetupStep.New(panel.body)
  step.frame:SetPoint("TOPLEFT")
  box = ns.Opponents.Box(panel.body, "Somebody else: name, then Enter", function(name)
    if not SideTab.ChooseName(name) then return false end
    people.first = 0
    return true
  end)
end

-- Why the version of the one chosen cannot play the game as it is set, nil when it can (or is not known).
local function tooOld(key)
  local text = SideTab.Text(key)
  if Side.HasThem(chosen.version, text) ~= false then return nil end
  return string.format("%s has version %s, %s needs %s.", first(chosen.name), chosen.version, text ~= key and "this board" or "this", Side.Since(text))
end

-- The big button: label, line, look, click.
local function action()
  local key = SideTab.Chosen()
  local name = chosen and first(chosen.name)
  if not chosen then return "Invite", "Click who you want to play with, or type a name.", "off" end
  local label, side = "Invite " .. name, S()
  if chosen.unreachable then return label, ns.Names.Words().unreachableLong, "off" end
  if not side then return label, "One moment...", "off" end
  local g = side:With(chosen.name, key)
  if g and side:Waits(g) then
    return "Play with " .. name, name .. (g.phase == "o" and " is still playing with you." or " has invited you."), "go", function() SideTab.Accept(g) end
  elseif g and g.phase ~= "d" and g.phase ~= "c" then
    local text = g.phase == "i" and "Your invitation waits for " .. name .. "." or side:Placing(g) and "Your fleet waits for you." or side:MyMove(g) and "It is your move." or "It is their move."
    if side:Result(g) then text = "The board is over." end
    return "Open the game", text, "go", function() Window.Show(g.id) end
  end
  if side:Mine(chosen.name) then return label, "That is one of your own characters.", "off" end
  if not side:HasRoom() then return label, "You have " .. Side.MAX .. " side games already. Close one first.", "off" end
  local old = tooOld(key)
  if old and not Games.Get(key).sideOptions then return label, old, "off" end -- with other options it may do
  local text = "Play it beside whatever else you do."
  if chosen.status == "dnd" then text = name .. " does not want to be disturbed."
  elseif chosen.online == false then text = name .. " is offline. The invitation waits seven days."
  elseif not chosen.version and chosen.status ~= "ready" and chosen.status ~= "busy" then text = "Works if " .. name .. " has Omny Arcade. It waits seven days." end
  local who, class = chosen.name, chosen.class
  local function invite() ns.App.InviteAside(who, SideTab.Text(key), class) end
  if not Games.Get(key).sideOptions then return label, text, "go", invite end
  return "Set it up", text, "go", function()
    setUp({ key = key, name = name, label = label, text = name .. " reads what you have set before answering.", go = invite })
  end
end

-- The games that run ---------------------------------------------------------------------------------------

function SideTab.Accept(g)
  if S():Accept(g.id) then Window.Show(g.id) else ns.App.SideFull() end
end

local function gatherGames()
  local waiting, rest = {}, {}
  for _, g in ipairs(S() and S().games or {}) do table.insert(S():Waits(g) and waiting or rest, g) end
  running = waiting
  for _, g in ipairs(rest) do running[#running + 1] = g end
  for _, x in ipairs(S() and S():Elsewhere() or {}) do running[#running + 1] = x end
end

local function buildGames()
  gamesHead = Style.Heading(view, "Your games")
  games = List.New(view, ROW_H, function(row, n)
    List.Choice(row, n)
    row:SetChosen(false)
    row.face = Window.Face(row, 18)
    row.face:SetPoint("LEFT", 7, 0)
    row.left:ClearAllPoints()
    row.left:SetPoint("LEFT", 31, 0)
    row.left:SetPoint("RIGHT", -110, 0)
    row.no = Style.Button(row, "Decline", 54, 18, function() S():Close(running[row.index].id) end)
    row.no:SetPoint("RIGHT", -4, 0)
    row.yes = Style.Button(row, "Play", 44, 18, function() SideTab.Accept(running[row.index]) end)
    row.yes:SetPoint("RIGHT", row.no, "LEFT", -4, 0)
    row:SetScript("OnClick", function(self)
      local g = running[self.index]
      if g and not g.owner then Window.Show(g.id) end
    end)
  end, function(row, i)
    local g = running[i]
    local waits = not g.owner and S():Waits(g)
    row.face:SetPlayer(g.who, g.class)
    row.yes:SetShown(waits)
    row.no:SetShown(waits)
    local name = Games.Get(g.game).name
    row:SetAlpha(g.owner and 0.5 or 1)
    if g.owner then
      row.left:SetText(Style.Short(g.who) .. "  " .. name)
      return row:SetRight("on " .. Style.Short(g.owner), C.dim)
    end
    local w, l = S():Series(g)
    local series = g.phase == "p" and w + l > 0 and "  " .. w .. " : " .. l or ""
    row.left:SetText(Style.PlayerName(Style.Short(g.who), g.class) .. Style.Colored("   " .. name .. series, C.dim))
    if waits then row:SetRight("", C.dim) else row:SetRight(Window.Word(g)) end
  end)
  games.none = Style.Text(games.frame, "GameFontDisableSmall", C.faint)
  games.none:SetPoint("TOPLEFT", 1, -5)
  games.none:SetJustifyH("LEFT")
  games.none:SetText("None yet. A game stays for seven days, also when one of you logs out.")
end

-- The view ----------------------------------------------------------------------------------------------------

function SideTab.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  posters = {}
  for i, key in ipairs(Games.SIDE) do posters[i] = ns.Poster.New(view, key, Games.Get(key).name, LINE[key], SideTab.Choose) end
  panel = Panel.New(view)
  buildPeople()
  buildGames()
  SideTab.panel, SideTab.people, SideTab.games, SideTab.box, SideTab.step = panel, people, games, box, step
  return view
end

function SideTab.Resize(width, height)
  view:SetSize(width, height)
  local panelW = Panel.Width(width)
  local n = #posters
  local all = width - Panel.GAP - panelW
  local w = floor((all - (n - 1) * POSTER_GAP) / n)
  local h = max(POSTER_H, min(floor(height * 0.45), floor(w * 0.9)))
  for i, poster in ipairs(posters) do
    poster:Resize(w, h)
    poster:ClearAllPoints()
    poster:SetPoint("TOPLEFT", (i - 1) * (w + POSTER_GAP), 0)
  end
  gamesHead:ClearAllPoints()
  gamesHead:SetPoint("TOPLEFT", 0, -h - 14)
  games.frame:ClearAllPoints()
  games.frame:SetPoint("TOPLEFT", 0, -h - 14 - HEAD_H + 4)
  games:Resize(all, height - h - 14 - HEAD_H + 4)
  games.none:SetWidth(all - POSTER_GAP)
  panel:Resize(panelW, height)
  panel.laid = nil
end

local function layBody()
  local laid = panel.inner .. " " .. panel.room
  if panel.laid == laid then return end
  panel.laid = laid
  local listH = panel.room - HEAD_H - BOX_H - 5
  people:Resize(panel.inner, listH)
  step:Resize(panel.inner, panel.room)
  none:SetWidth(panel.inner - 18)
  box:SetWidth(panel.inner)
  box:ClearAllPoints()
  box:SetPoint("TOPLEFT", 0, -HEAD_H - people.height - 5)
end

local function finishSetting()
  local go = setting.go
  setting = nil
  go()
  ns.Tab.Refresh()
end

function SideTab.Refresh()
  ns.App.AskFriends()
  local key = SideTab.Chosen()
  -- Somebody else chosen, or the game gone: what was being set up is no longer what it was about.
  if setting and (setting.key ~= key or not chosen or Style.Short(chosen.name):match("^%S+") ~= setting.name) then setting = nil end
  local text = SideTab.Text(key)
  local game, words = Games.Get(text), Games.SIDE_WORDS[key]
  for _, poster in ipairs(posters) do poster:SetChosen(poster.key == key) end
  panel:Head(setting and "SET UP THE GAME" or "SIDE GAME  ·  1V1", game.name,
    setting and "Against " .. setting.name .. "." or (words or game).blurb, words and "side:" .. key or text)
  layBody()
  for _, f in ipairs({ whoHead, people.frame, box }) do f:SetShown(setting == nil) end
  step.frame:SetShown(setting ~= nil)
  if setting then step:Refresh(ns.SetupStep.Rows(key, ns.Tab.Refresh)) end
  gather()
  people:Refresh(#entries)
  none:SetShown(setting == nil and #entries == 0)
  gatherGames()
  games:Refresh(#running)
  games.none:SetShown(#running == 0)
  panel:Beside(setting and "Cancel" or nil, function() setUp(nil) end)
  if setting then
    local old = tooOld(key)
    return panel:Act(setting.label, old or setting.text, old and "off" or "go", finishSetting)
  end
  panel:Act(action())
end
