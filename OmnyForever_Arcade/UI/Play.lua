-- Arcade: the Play view of the Module Tab. Left the posters of all games, right
-- the panel of the chosen one: who plays (UI/Opponents.lua), for Solitaire the
-- deals (Solo), today's ticket (Daily), the opponent (1v1) or the table (Group,
-- UI/Group.lua), and one big button that always says what a click does. Before a
-- game with options the panel turns into the step that sets them (UI/SetupStep.lua).
local _, ns = ...

local Style, Art, Games, List, Setup = ns.Style, ns.Art, ns.Games, ns.List, ns.Setup
local C = Style.COLOR

local Play = {}
ns.Play = Play

local GAP, POSTER_GAP = 16, 10
local PANEL_SHARE, PANEL_MIN = 0.36, 286
local INSET = 14 -- the panel's edges
local BODY_TOP, BODY_BOTTOM = 92, 88 -- between the panel's head and its big button
local BUTTON_H = 36
local ROW_H, RESULT_H, HEAD_H = 24, 20, 22
local TICKET_H = 72
local STAT_H = 44
local RULES_ROOM = 170 -- so much free height, and the rules of the variant stand below its results
local SOLITAIRE = "solitaire"
local POSTERS = { SOLITAIRE, "boom", "hockey", "shove", "tictactoe", "cards" }
local SEGMENTS = { { "solo", "Solo" }, { "daily", "Daily" }, { "race", "1v1" }, { "group", "Group" } }
local SEGMENT_CAPTION = { solo = "SOLO", daily = "THE SAME DEAL FOR EVERYONE", race = "1V1  ·  FIRST WITH ALL HOME WINS",
  group = "2 TO 5  ·  AT A TABLE IN YOUR GROUP" }
local GOLD = { 1, 0.808, 0.447 }
local TICKET, TICKET_EDGE = { 0.180, 0.157, 0.129 }, { 0.396, 0.310, 0.192 }
local INK, STOP = { 0.063, 0.125, 0.173 }, { 0.208, 0.235, 0.275 }

-- Class Duel has no rules window; its short version for the panel.
local CARD_RULES = {
  "Both pick a class, then one card each Round, in secret. Then both cards are revealed.",
  "Attack beats Control, Control beats Block, Block beats Attack. A Focus is weak to Attacks.",
  "Who falls first loses. After Round 15 more health wins.",
}

local view, panel, posters, who, group, step, cancel
local caption, title, blurb, rules, button, note
local inner = 0 -- the panel's width within its edges
local segments, solo, daily = {}, {}, {}
-- What is being set up: { key (a game's options) or table (true: the game for a table is chosen as
-- well), title, blurb, label, text, go (a click on the big button) }, nil: nothing.
local setting
local dailyShown -- the number of the daily the view shows

local short = Style.Short
local function S() return ns.App.session end
local function window() return ns.SolitaireWindow end

-- What is chosen -------------------------------------------------------------------------

-- Solitaire's segment, kept in OmnyArcadeDB.solitairePlay.
function Play.Segment()
  local key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.solitairePlay
  return (key == "daily" or key == "race" or key == "group") and key or "solo"
end

-- Shows segment key. The race is a game for two as well, so /oa duel then starts it.
function Play.SetSegment(key)
  if type(OmnyArcadeDB) ~= "table" then return end
  OmnyArcadeDB.solitairePlay, setting = key, nil
  if key == "race" then OmnyArcadeDB.duelGame = "race" end
  ns.Tab.Refresh()
end

-- The game for two the panel is about, nil for Solitaire alone.
local function duelGame()
  local key = ns.App.GameChosen()
  if key == SOLITAIRE then return Play.Segment() == "race" and "race" or nil end
  return key
end

-- Shows the panel with the tables, whatever was on show.
function Play.ShowGroup()
  ns.App.ChooseGame(SOLITAIRE)
  Play.SetSegment("group")
  ns.Tab.Show("play")
end

-- Turns the panel into the step before a game (setting, see above).
function Play.SetUp(def)
  setting = def
  ns.Tab.Refresh()
end

local function settingKey() return setting.key or ns.App.TableGame() end

local function variantOf(key)
  for _, v in ipairs(ns.Book.VARIANTS) do if v.key == key then return v end end
end

-- The big button ----------------------------------------------------------------------------

-- Each state of it: label, the line below, the look ("go", "stop", or "off" for a dead
-- one) and what a click does.
local clicks = {}
function clicks.show() ns.App.ShowWindow() end
function clicks.accept() ns.App.AcceptChallenge() end
function clicks.cancel() S():CancelChallenge() end
function clicks.showTable() ns.App.ShowTable() end
function clicks.practice()
  local key = duelGame()
  Play.SetUp({ key = key, title = Games.Get(key).name, blurb = "Against the Training Dummy.", label = "Start",
    text = "Does not count in your scores.", go = function() ns.App.Practice(Setup.Next(key)) end })
end
function clicks.challenge()
  local key, name = duelGame(), ns.App.Opponent()
  Play.SetUp({ key = key, title = Games.Get(key).name, blurb = "Against " .. short(name) .. ".", label = "Send the Challenge",
    text = short(name) .. " reads what you have set before answering. A rematch keeps it.", go = function() ns.App.Challenge(name, Setup.Next(key)) end })
end
-- A new deal of the chosen variant. Klondike has something to set.
function clicks.deal()
  local v = variantOf(ns.Book.Variant())
  if v.kind ~= "klondike" then return window().New(v.key) end
  local game = ns.Book.Game(v.kind)
  Play.SetUp({ key = "klondike", title = v.name, blurb = "A new deal.", label = "Deal", go = function() window().New(v.key) end,
    text = game and "Replaces your " .. variantOf(game.variant).name .. " game. You will be asked first." or "New deal in the window deals another one like it." })
end
function clicks.solo() window().Show(variantOf(ns.Book.Variant()).kind) end
function clicks.daily() window().Show("daily") end

local function countdown(deadline) return math.max(0, math.ceil(deadline - ns.Game.Now())) end

-- What already goes on between two players comes before any choice; nil when nothing does.
local function running()
  local s, t = S(), ns.App.tables
  if t:Playing() then
    return "Show the game", t:Game().name .. " with " .. #t:Match().names .. " players is running.", "go", clicks.showTable
  end
  if s:InDuel() then
    return s:Game().live and "Show the race" or "Show the game", s:Game().name .. " with " .. ns.App.OpponentName() .. " is running.", "go", clicks.show
  end
  if s.incoming then
    return "Accept " .. short(s.incoming.from), string.format("Challenges you to %s. %d s left to answer.",
      ns.App.GameWords(s.incoming.game), countdown(s.incoming.deadline)), "go", clicks.accept
  end
  if s.phase == "challenging" then
    return string.format("Cancel (%d s)", countdown(s.deadline)),
      "Challenge to " .. ns.App.GameWords(s.game) .. " sent to " .. ns.App.OpponentName() .. ".", "stop", clicks.cancel
  end
end

local function forTwo()
  local label, text, look, click = running()
  if label then return label, text, look, click end
  local name, member = ns.App.Opponent()
  if not name then return "Practice", "Against the Training Dummy. Does not count in your scores.", "go", clicks.practice end
  name = short(name)
  local challenge = "Challenge " .. name
  if not member then return challenge, "Not in your group: works if " .. name .. " is online and has Omny Arcade.", "go", clicks.challenge end
  local status = ns.App.lobby:Status(member.name, ns.Game.Now())
  if status == "ready" then return challenge, name .. " has half a minute to answer.", "go", clicks.challenge
  elseif status == "busy" then return challenge, name .. " is playing right now. Wait, or choose somebody else.", "off"
  elseif status == "dnd" then return challenge, name .. " does not want to be disturbed.", "off"
  elseif status == "version" then return challenge, name .. " has another Omny Arcade version. Both need the same one.", "off"
  elseif status == "asking" then return challenge, "Asking " .. name .. "...", "off" end
  return challenge, "No answer from " .. name .. " so far: no Omny Arcade? You can still try.", "go", clicks.challenge
end

local function homeText(game) return game.home .. " of " .. game.total .. " home" end
local function movesText(game) return game.moves .. (game.moves == 1 and " move" or " moves") end
local function continueText(game) return "Continue: " .. movesText(game) .. ", " .. homeText(game) end

-- A race needs the Solitaire window, and nothing else goes on during a round at a table.
local function occupied()
  return ns.App.tables:Playing() or (S():InDuel() and S():Game().live)
end

local function alone(segment)
  if occupied() then return running() end
  local Book = ns.Book
  if segment == "daily" then
    local number = Play.Today()
    local slot, saved = Book.Slot("daily"), Book.Game("daily")
    local drops = saved and slot.number ~= number and "Opening it drops your unfinished Daily #" .. slot.number .. "."
    if saved and drops then saved = nil end
    if Book.Daily(number) then
      return saved and continueText(saved) or "Play it again", drops or "Practice: your first solution stands.", "go", clicks.daily
    end
    if saved then return continueText(saved), "Undo and Restart are free, but moves and time run on.", "go", clicks.daily end
    return "Play today's deal", drops or "Your first solution counts.", "go", clicks.daily
  end
  local v = variantOf(Book.Variant())
  local game = Book.Game(v.kind)
  if game and game.variant == v.key then return continueText(game), "", "go", clicks.solo end
  if game then
    return "New deal", "Replaces your " .. variantOf(game.variant).name .. " game (" .. movesText(game)
      .. "). You will be asked first. Pick its row to continue it.", "go", clicks.deal
  end
  if v.kind == "spider" then return "Play", "Not every Spider deal can be solved.", "go", clicks.deal end
  return "Play", "You choose first which deals.", "go", clicks.deal
end

local function finishSetting()
  local go = setting.go
  setting = nil
  go()
  ns.Tab.Refresh()
end

-- label, line, look and click of the big button now.
function Play.Action()
  if setting then return setting.label, setting.text, "go", finishSetting end
  if Play.Segment() == "group" and ns.App.GameChosen() == SOLITAIRE then
    local label, text, look, click = running()
    if label then return label, text, look, click end
    return ns.Group.Action()
  end
  if duelGame() then return forTwo() end
  return alone(Play.Segment())
end

local function buildButton()
  button = Style.PrimaryButton(panel, "", 10, BUTTON_H, function(self) if self.click then self.click() end end)
  button:SetPoint("BOTTOMLEFT", INSET, 44)
  note = Style.Text(panel, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", INSET, 38)
  note:SetJustifyH("LEFT")
  cancel = Style.Button(panel, "Cancel", 64, BUTTON_H, function() Play.SetUp(nil) end)
  cancel:SetPoint("BOTTOMRIGHT", -INSET, 44)
  Play.button, Play.note, Play.rules, Play.step = button, note, rules, step
end

local function refreshButton()
  local label, text, look, click = Play.Action()
  cancel:SetShown(setting ~= nil)
  button:SetSize(inner - (setting and 68 or 0), BUTTON_H)
  button.click = click
  button.label:SetText(label)
  note:SetText(text)
  if button.look == look then return end
  button.look = look
  if button.SetEnabled then button:SetEnabled(look ~= "off") end
  local fill, ink = look == "go" and C.accent or STOP, look == "go" and INK or look == "off" and C.dim or C.text
  button.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
  button.label:SetTextColor(ink[1], ink[2], ink[3])
end

-- The panel's head -------------------------------------------------------------------------

-- The rules with the options as they stand now.
local function currentRules()
  if setting and setting.key ~= "klondike" or not setting and Play.Segment() == "group" and ns.App.GameChosen() == SOLITAIRE then
    local T = ns.App.tables:Table()
    local text = not setting and T and T.game or Setup.Next(setting and settingKey() or ns.App.TableGame())
    local key, set = Setup.Read(text)
    local atTable = ns.Tables.GAMES[key]
    if atTable then return atTable.Rules(set), atTable.name end
    return Games.Get(text).RULES or CARD_RULES, Games.Get(text).name
  end
  local key = duelGame()
  if key then return Games.Get(Setup.Next(key)).RULES or CARD_RULES, Games.Get(key).name end
  if Play.Segment() == "daily" then return ns.Daily.RULES, "Daily Solitaire" end
  local v = variantOf(ns.Book.Variant())
  return v.kind == "spider" and ns.Spider.RULES or ns.Solitaire.RULES, v.name
end

local function buildHead()
  caption = Style.Text(panel, "GameFontNormalSmall", C.accent)
  caption:SetPoint("TOPLEFT", INSET, -14)
  title = Style.Text(panel, "GameFontHighlightLarge", C.text)
  title:SetPoint("TOPLEFT", INSET, -30)
  blurb = Style.Text(panel, "GameFontHighlightSmall", C.dim)
  blurb:SetPoint("TOPLEFT", INSET, -54)
  blurb:SetJustifyH("LEFT")
  blurb:SetJustifyV("TOP")

  rules = CreateFrame("Button", nil, panel)
  rules:SetSize(40, 18)
  rules:SetPoint("TOPRIGHT", -INSET + 4, -10)
  rules.label = Style.Text(rules, "GameFontHighlightSmall", C.dim)
  rules.label:SetPoint("RIGHT", -4, 0)
  rules.label:SetText("Rules")
  rules:SetScript("OnEnter", function(self)
    rules.label:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
    local lines, name = currentRules()
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(name, C.accent[1], C.accent[2], C.accent[3])
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, C.text[1], C.text[2], C.text[3], true) end
    GameTooltip:Show()
  end)
  rules:SetScript("OnLeave", function()
    rules.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    GameTooltip:Hide()
  end)

  for i, def in ipairs(SEGMENTS) do
    local b = Style.ViewButton(panel, def[2], 10, 24)
    b:SetScript("OnClick", function() Play.SetSegment(def[1]) end)
    segments[i] = b
  end
end

local function heading(parent, text, y)
  local fs = Style.Heading(parent, text)
  fs:SetPoint("TOPLEFT", 0, y)
  return fs
end

-- Solitaire alone -----------------------------------------------------------------------------

local function buildSolo()
  solo.frame = CreateFrame("Frame", nil, panel)
  heading(solo.frame, "Which one?", -3)
  solo.rows = {}
  for i, v in ipairs(ns.Book.VARIANTS) do
    local row = CreateFrame("Button", nil, solo.frame)
    row:SetPoint("TOPLEFT", 0, -HEAD_H - (i - 1) * ROW_H)
    List.Choice(row, i)
    row.left:SetText(v.name)
    row.variant = v
    row:SetScript("OnClick", function()
      ns.Book.SetVariant(v.key)
      ns.Tab.Refresh()
    end)
    solo.rows[i] = row
  end
  solo.stats = {}
  for i, label in ipairs({ "Won", "Fewest moves", "Best time" }) do
    local box = CreateFrame("Frame", nil, solo.frame)
    Style.Fill(box, C.bg)
    box.value = Style.Text(box, "GameFontHighlight", C.text)
    box.value:SetPoint("TOP", 0, -8)
    local text = Style.Text(box, "GameFontHighlightSmall", C.dim)
    text:SetPoint("BOTTOM", 0, 7)
    text:SetText(label)
    solo.stats[i] = box
  end
  solo.rules = CreateFrame("Frame", nil, solo.frame)
  heading(solo.rules, "Rules", 0)
  solo.rulesText = Style.Text(solo.rules, "GameFontHighlightSmall", C.dim)
  solo.rulesText:SetPoint("TOPLEFT", 0, -18)
  solo.rulesText:SetJustifyH("LEFT")
  solo.rulesText:SetSpacing(4)
  solo.new = Style.Button(solo.frame, "New deal", 10, 24, clicks.deal)
  solo.new:SetPoint("BOTTOMLEFT")
end

local function refreshSolo()
  local Book = ns.Book
  local chosen = Book.Variant()
  solo.klondike, solo.spider = Book.Game("klondike"), Book.Game("spider")
  for _, row in ipairs(solo.rows) do
    local v = row.variant
    local game, record = solo[v.kind], Book.Record(v.key)
    row:SetChosen(v.key == chosen)
    if game and game.variant == v.key then row:SetRight(homeText(game), C.accent)
    else row:SetRight(record.played > 0 and record.won .. " of " .. record.played .. " won" or "", C.dim) end
  end
  local r = Book.Record(chosen)
  solo.rulesText:SetText(table.concat(currentRules(), "\n"))
  solo.stats[1].value:SetText(r.played > 0 and r.won .. " of " .. r.played or "-")
  solo.stats[2].value:SetText(r.bestMoves and tostring(r.bestMoves) or "-")
  solo.stats[3].value:SetText(r.bestTime and window().Clock(r.bestTime) or "-")
  local game = solo[variantOf(chosen).kind]
  solo.new:SetShown(game ~= nil and game.variant == chosen)
end

-- Today's deal --------------------------------------------------------------------------------

function Play.Today() return ns.Daily.Number(ns.Game.ServerTime()) end

-- Time to the next deal: "5 h 12 m".
function Play.Left(secs)
  local minutes = math.ceil(secs / 60)
  if minutes < 60 then return minutes .. " m" end
  return math.floor(minutes / 60) .. " h " .. minutes % 60 .. " m"
end

local results = {} -- the group's: { name, class, moves, secs }, the best first

local function gatherResults(number, mine)
  for i = #results, 1, -1 do results[i] = nil end
  if not mine then return end
  results[1] = { name = "You", moves = mine.moves, secs = mine.secs }
  for _, member in ipairs(ns.App.Members()) do
    local d = ns.App.lobby:Daily(member.name, number)
    if d then results[#results + 1] = { name = short(member.name), class = member.class, moves = d.moves, secs = d.secs } end
  end
  table.sort(results, function(a, b)
    if a.moves ~= b.moves then return a.moves < b.moves end
    if a.secs ~= b.secs then return a.secs < b.secs end
    return a.name < b.name
  end)
end

local function buildTicket()
  local ticket = CreateFrame("Frame", nil, daily.frame)
  ticket:SetPoint("TOPLEFT")
  Style.Fill(ticket, TICKET)
  Style.Border(ticket, TICKET_EDGE)
  local sun = ticket:CreateTexture(nil, "ARTWORK")
  Art.Set(sun, "Sun")
  sun:SetSize(33, 33)
  sun:SetPoint("CENTER", ticket, "LEFT", 28, 0)
  for i = 0, 7 do -- the stub to tear off
    local hole = Style.Rect(ticket, TICKET_EDGE)
    hole:SetSize(1, 5)
    hole:SetPoint("TOPLEFT", 56, -5 - i * 8)
  end
  daily.number = Style.Text(ticket, "GameFontNormalSmall", GOLD)
  daily.number:SetPoint("TOPLEFT", 68, -10)
  daily.next = Style.Text(ticket, "GameFontHighlightSmall", C.dim)
  daily.next:SetPoint("TOPRIGHT", -10, -10)
  daily.state = Style.Text(ticket, "GameFontHighlightLarge", C.text)
  daily.state:SetPoint("TOPLEFT", 68, -26)
  daily.line = Style.Text(ticket, "GameFontHighlightSmall", C.dim)
  daily.line:SetPoint("TOPLEFT", 68, -49)
  daily.ticket = ticket
end

local function buildDaily()
  daily.frame = CreateFrame("Frame", nil, panel)
  buildTicket()
  daily.head = heading(daily.frame, "", -TICKET_H - 14)
  daily.about = Style.Text(daily.frame, "GameFontHighlightSmall", C.dim)
  daily.about:SetPoint("TOPLEFT", 0, -TICKET_H - 33)
  daily.about:SetJustifyH("LEFT")
  daily.about:SetSpacing(3)
  daily.about:SetText("One deal a day, the same for everyone, and it can be solved. No Hint and no Hearthstone."
    .. "\nOnce you have solved it, you see here how your group did.")
  daily.list = List.New(daily.frame, RESULT_H, function(row, n)
    List.Choice(row, n)
    row.time = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.time:SetPoint("RIGHT", -8, 0)
    row.right:ClearAllPoints()
    row.right:SetPoint("RIGHT", -52, 0)
  end, function(row, i)
    local r = results[i]
    row.left:SetText(i .. "  " .. Style.PlayerName(r.name, r.class))
    row:SetRight(r.moves .. " moves", C.text)
    row.time:SetText(window().Clock(r.secs))
    row:SetChosen(r.class == nil and r.name == "You")
  end)
  daily.list.frame:SetPoint("TOPLEFT", 0, -TICKET_H - 32)
  daily.share = Style.Button(daily.frame, "Share in chat", 10, 24, function() window().Share() end)
  daily.share:SetPoint("BOTTOMLEFT")
end

local function refreshNext()
  daily.next:SetText("next in " .. Play.Left(ns.Daily.Left(ns.Game.ServerTime())))
end

local function refreshDaily()
  local Book, number = ns.Book, Play.Today()
  dailyShown = number
  local solved, open = Book.Daily(number), Book.DailyOpen(number) and Book.Game("daily")
  local _, par = ns.Deals.Daily(number)
  daily.number:SetText("DAILY #" .. number)
  daily.state:SetText(solved and "Solved" or open and "Under way" or "Not played yet")
  if solved then daily.line:SetText(solved.moves .. " moves, " .. window().Clock(solved.secs) .. "  ·  par " .. par)
  elseif open then daily.line:SetText(homeText(open) .. ", " .. open.moves .. " moves  ·  par " .. par)
  else daily.line:SetText("Klondike, draw 1  ·  par " .. par) end
  gatherResults(number, solved)
  daily.head:SetText(solved and "YOUR GROUP TODAY" or "HOW IT WORKS")
  daily.about:SetShown(not solved)
  daily.list.frame:SetShown(solved ~= nil)
  daily.list:Refresh(#results)
  daily.share:SetShown(solved ~= nil)
  refreshNext()
end

-- The whole view --------------------------------------------------------------------------------

function Play.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  posters = {}
  for i, key in ipairs(POSTERS) do
    local game = Games.Get(key)
    posters[i] = ns.Poster.New(view, key, game and game.name or "Darkmoon Solitaire", game and "1v1  ·  " .. game.genre or "Solo, 1v1, 2 to 5", ns.App.ChooseGame)
  end
  panel = CreateFrame("Frame", nil, view)
  panel:SetPoint("TOPRIGHT")
  Style.Fill(panel, C.panel)
  Style.Border(panel, C.line)
  Play.panel = panel
  buildHead()
  buildSolo()
  buildDaily()
  group, step = ns.Group.New(panel), ns.SetupStep.New(panel)
  group.frame:SetPoint("TOPLEFT", INSET, -BODY_TOP)
  step.frame:SetPoint("TOPLEFT", INSET, -BODY_TOP)
  Play.group = group
  who = ns.Opponents.New(panel)
  who:SetPoint("TOPLEFT", INSET, -BODY_TOP)
  solo.frame:SetPoint("TOPLEFT", INSET, -BODY_TOP)
  daily.frame:SetPoint("TOPLEFT", INSET, -BODY_TOP)
  buildButton()
  Play.who = who
  return view
end

function Play.Resize(width, height)
  view:SetSize(width, height)
  local panelW = math.max(PANEL_MIN, math.floor((width - GAP) * PANEL_SHARE))
  local gridW = width - GAP - panelW
  local w, h = math.floor((gridW - 2 * POSTER_GAP) / 3), math.floor((height - POSTER_GAP) / 2)
  for i, poster in ipairs(posters) do
    poster:Resize(w, h)
    poster:ClearAllPoints()
    poster:SetPoint("TOPLEFT", (i - 1) % 3 * (w + POSTER_GAP), -math.floor((i - 1) / 3) * (h + POSTER_GAP))
  end
  panel:SetSize(panelW, height)
  local body = height - BODY_TOP - BODY_BOTTOM
  inner = panelW - 2 * INSET
  blurb:SetWidth(inner)
  note:SetWidth(inner)
  local quarter = math.floor((inner - 6) / 4)
  for i, b in ipairs(segments) do
    b:SetSize(quarter, 24)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", INSET + (i - 1) * (quarter + 2), -56)
  end
  who:Resize(inner, body)
  group:Resize(inner, body)
  step:Resize(inner, body)

  solo.frame:SetSize(inner, body)
  for _, row in ipairs(solo.rows) do row:SetSize(inner, ROW_H) end
  local box = math.floor((inner - 12) / 3)
  for i, stat in ipairs(solo.stats) do
    stat:SetSize(box, STAT_H)
    stat:ClearAllPoints()
    stat:SetPoint("TOPLEFT", (i - 1) * (box + 6), -HEAD_H - #solo.rows * ROW_H - 10)
  end
  local below = HEAD_H + #solo.rows * ROW_H + 10 + STAT_H + 18
  solo.rules:SetShown(body - 24 - below >= RULES_ROOM)
  solo.rules:SetSize(inner, RULES_ROOM)
  solo.rules:ClearAllPoints()
  solo.rules:SetPoint("TOPLEFT", 0, -below)
  solo.rulesText:SetWidth(inner)
  solo.new:SetSize(inner, 24)

  daily.frame:SetSize(inner, body)
  daily.ticket:SetSize(inner, TICKET_H)
  daily.about:SetWidth(inner)
  daily.list:Resize(inner, body - TICKET_H - 32 - 30)
  daily.share:SetSize(inner, 24)
end

-- The rows of the step: a table's game comes first, then the game's options.
local function settingRows()
  local rows = ns.SetupStep.Rows(settingKey(), ns.Tab.Refresh)
  if not setting.table then return rows end
  local choices = {}
  for i, key in ipairs(ns.Tables.ORDER) do
    choices[i] = { label = ns.Tables.GAMES[key].name, chosen = key == ns.App.TableGame(), pick = function()
      ns.App.ChooseTableGame(key)
      ns.Tab.Refresh()
    end }
  end
  table.insert(rows, 1, { name = "Game", choices = choices })
  return rows
end

-- "Group", and how many tables of others are open.
local function groupLabel()
  local open = 0
  for _, T in ipairs(ns.App.tables:List()) do if T.state == "open" and not T.mine then open = open + 1 end end
  return open > 0 and not ns.App.tables:Table() and "Group (" .. open .. ")" or "Group"
end

-- Twice a second only what the time changes (ticking); all of it when something has changed.
function Play.Refresh(ticking)
  -- A game that starts or a Challenge to answer goes before what is being set up.
  if setting and running() then
    setting = nil
    ticking = false
  end
  local chosen, segment, forGame = ns.App.GameChosen(), Play.Segment(), duelGame()
  if ticking then
    if setting then return end
    if forGame then
      who:Refresh()
      refreshButton()
    elseif segment == "daily" then
      if dailyShown == Play.Today() then return refreshNext() end
      refreshDaily()
      refreshButton()
    elseif segment == "group" then
      refreshButton()
    end
    return
  end
  for _, poster in ipairs(posters) do poster:SetChosen(poster.key == chosen) end
  local solitaire = chosen == SOLITAIRE
  local game = not solitaire and Games.Get(chosen) or nil
  caption:SetText(setting and "SET UP THE GAME" or game and "1V1  ·  " .. game.genre:upper() .. (game.experimental and Style.Colored("  ·  EXPERIMENTAL", C.amber) or "") or SEGMENT_CAPTION[segment])
  title:SetText(setting and (setting.title or "A table for two to five") or game and game.name or "Darkmoon Solitaire")
  blurb:SetText(setting and (setting.blurb or ns.Tables.GAMES[ns.App.TableGame()].blurb) or game and game.blurb or "")
  for i, b in ipairs(segments) do
    b:SetShown(solitaire and not setting)
    b:SetActive(SEGMENTS[i][1] == segment)
  end
  segments[4].label:SetText(groupLabel())
  local plain = solitaire and not setting
  solo.frame:SetShown(plain and segment == "solo")
  daily.frame:SetShown(plain and segment == "daily")
  group.frame:SetShown(plain and segment == "group")
  who:SetShown(forGame ~= nil and not setting)
  step.frame:SetShown(setting ~= nil)
  if setting then step:Refresh(settingRows())
  elseif solitaire and segment == "group" then group:Refresh()
  elseif forGame then who:Refresh() elseif segment == "daily" then refreshDaily() else refreshSolo() end
  refreshButton()
end
