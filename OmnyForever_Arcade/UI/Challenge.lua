-- Arcade: the view Challenge of the Module Tab: one other player, one game. Left the posters of the
-- games for two, right who plays (UI/Opponents.lua) and the big button. Before a game with options the
-- panel turns into the step that sets them (UI/SetupStep.lua).
local _, ns = ...

local Style, Panel, Games, Setup = ns.Style, ns.Panel, ns.Games, ns.Setup
local C = Style.COLOR
local floor = math.floor

local Challenge = {}
ns.Challenge = Challenge

local POSTER_GAP = 10
-- Seven posters stand three above four: the three longest names go above, where a poster is wider.
local ORDER = Games.Offered({ "hockey", "hooligans", "gauntlet", "boom", "shove", "tictactoe", "cards", "race" })
local ART = { race = "solitaire" }

local view, panel, who, step
local posters = {}
local setting -- what is being set up: { key, blurb, label, text, go }, nil: nothing

local short = Style.Short
local function S() return ns.App.session end

local function setUp(def)
  setting = def
  ns.Tab.Refresh()
end
Challenge.SetUp = setUp

local function send()
  local key, name = ns.App.GameChosen(), ns.App.Opponent()
  setUp({ key = key, blurb = "Against " .. short(name) .. ".", label = "Send the Challenge",
    text = short(name) .. " reads what you have set before answering. A rematch keeps it.", go = function() ns.App.Challenge(name, Setup.Next(key)) end })
end

-- The big button ------------------------------------------------------------------------------------------

local function countdown(deadline) return math.max(0, math.ceil(deadline - ns.Game.Now())) end

-- What already goes on comes before any choice: label, line, look and click; nil when nothing does.
function Challenge.Running()
  local s, t = S(), ns.App.tables
  if t:Playing() and not s:InDuel() then
    return "Show the game", t:Game().name .. " with " .. #t:Match().names .. " players is running.", "go", ns.App.ShowGame
  end
  if s:InDuel() then
    return s:Game().live and "Show the race" or "Show the game", s:Game().name .. " with " .. ns.App.OpponentName() .. " is running.", "go", ns.App.ShowWindow
  end
  if s.incoming then
    return "Accept " .. short(s.incoming.from), string.format("Challenges you to %s. %d s left to answer.",
      ns.App.GameWords(s.incoming.game), countdown(s.incoming.deadline)), "go", ns.App.AcceptChallenge
  end
  if s.phase == "challenging" then
    return string.format("Cancel (%d s)", countdown(s.deadline)),
      "Challenge to " .. ns.App.GameWords(s.game) .. " sent to " .. ns.App.OpponentName() .. ".", "stop", function() s:CancelChallenge() end
  end
end

local BUT = {
  busy = "%s is playing right now. Wait, or choose somebody else.",
  dnd = "%s does not want to be disturbed.",
  version = "%s has another Omny Arcade version. Both need the same one.",
  asking = "Asking %s...",
}

local function action()
  if Challenge.Running() then return Challenge.Running() end
  local name, member = ns.App.Opponent()
  if not name then
    return "Challenge", ns.App.Members()[1] and "Click who you want to play against." or "Type a name below the list, or join a group.", "off"
  end
  name = short(name)
  local challenge = "Challenge " .. name
  if not member then return challenge, "Not in your group: works if " .. name .. " is online and has Omny Arcade.", "go", send end
  local status = ns.App.lobby:Status(member.name, ns.Game.Now())
  if BUT[status] then return challenge, BUT[status]:format(name), "off" end
  if status == "ready" then
    return challenge, ns.App.tables:Table() and "Your game night goes on, rounds skip you meanwhile." or name .. " has half a minute to answer.", "go", send
  end
  return challenge, "No answer from " .. name .. " so far: no Omny Arcade? You can still try.", "go", send
end

local function finishSetting()
  local go = setting.go
  setting = nil
  go()
  ns.Tab.Refresh()
end

-- The view ----------------------------------------------------------------------------------------------------

function Challenge.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  for i, key in ipairs(ORDER) do
    local game = Games.Get(key)
    posters[i] = ns.Poster.New(view, key, game.name, "1v1  ·  " .. game.genre, ns.App.ChooseGame, ART[key])
  end
  panel = Panel.New(view)
  who = ns.Opponents.New(panel.body)
  who:SetPoint("TOPLEFT")
  step = ns.SetupStep.New(panel.body)
  step.frame:SetPoint("TOPLEFT")
  Challenge.panel, Challenge.who = panel, who
  return view
end

function Challenge.Resize(width, height)
  view:SetSize(width, height)
  local panelW = Panel.Width(width)
  -- Two lines: the upper one has the smaller half, so its posters are the wider ones when the number is odd.
  local all, h = width - Panel.GAP - panelW, floor((height - POSTER_GAP) / 2)
  local above = floor(#posters / 2)
  local function wide(n) return floor((all - (n - 1) * POSTER_GAP) / n) end
  for i, poster in ipairs(posters) do
    local up = i <= above
    local w, x, y = wide(up and above or #posters - above), up and i - 1 or i - above - 1, up and 0 or 1
    poster:Resize(w, h)
    poster:ClearAllPoints()
    poster:SetPoint("TOPLEFT", x * (w + POSTER_GAP), -y * (h + POSTER_GAP))
  end
  panel:Resize(panelW, height)
end

local function refreshBody()
  if who.wide ~= panel.inner or who.high ~= panel.room then
    who.wide, who.high = panel.inner, panel.room
    who:Resize(panel.inner, panel.room)
    step:Resize(panel.inner, panel.room)
  end
  who:SetShown(setting == nil)
  step.frame:SetShown(setting ~= nil)
  if setting then step:Refresh(ns.SetupStep.Rows(setting.key, ns.Tab.Refresh)) else who:Refresh() end
end

-- Twice a second (ticking): who is ready, and the seconds on the button.
function Challenge.Refresh(ticking)
  -- A game that starts or a Challenge to answer goes before what is being set up.
  if setting and (Challenge.Running() or setting.key ~= ns.App.GameChosen()) then setting = nil elseif setting and ticking then return end
  local key = ns.App.GameChosen()
  local game = Games.Get(key)
  for _, poster in ipairs(posters) do poster:SetChosen(poster.key == key) end
  panel:Head(setting and "SET UP THE GAME" or "1V1  ·  " .. game.genre:upper() .. (game.experimental and Style.Colored("  ·  EXPERIMENTAL", C.amber) or ""),
    game.name, setting and setting.blurb or game.blurb, Setup.Next(key))
  refreshBody()
  panel:Beside(setting and "Cancel" or nil, function() setUp(nil) end)
  if setting then return panel:Act(setting.label, setting.text, "go", finishSetting) end
  panel:Act(action())
end
