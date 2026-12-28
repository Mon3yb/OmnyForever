-- Arcade: the view Solo of the Module Tab: Klondike, Spider and today's Daily, and below them Practice
-- against the Training Dummy in every game for two. The panel has the variants with my results, the
-- ticket of the Daily with the group's, or the options of the Practice.
local _, ns = ...

local Style, Art, Panel, Shelf, Games, List, Setup = ns.Style, ns.Art, ns.Panel, ns.Shelf, ns.Games, ns.List, ns.Setup
local C = Style.COLOR
local floor = math.floor

local Solo = {}
ns.Solo = Solo

local ROW_H, RESULT_H = 24, 20
local TICKET_H, STAT_H = 72, 44
local RULES_ROOM = 150 -- so much free height, and the rules stand below the results
local GOLD = { 1, 0.808, 0.447 }
local TICKET, TICKET_EDGE = { 0.180, 0.157, 0.129 }, { 0.396, 0.310, 0.192 }
local ALONE = { klondike = true, spider = true, daily = true }
local PRACTICE = Games.Offered({ "boom", "hockey", "shove", "hooligans", "gauntlet", "tictactoe", "cards", "race" })
local BLURB = { klondike = "All 52 cards home, Ace to King.", spider = "Eight runs of one suit, King to Ace.", daily = "The same deal for everyone." }

local view, shelf, panel, step
local deals, daily = {}, {}
local setting -- a new deal is being set up: its variant, or DAILY
local DAILY = { kind = "daily", name = "Daily Solitaire" }
local dailyShown -- the number of the daily the view shows

local short = Style.Short
local function window() return ns.SolitaireWindow end

-- What is chosen, kept in OmnyArcadeDB.solo: "klondike", "spider", "daily" or the game of a Practice.
function Solo.Chosen()
  local key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.solo
  local game = Games.Get(key)
  return (ALONE[key] or game and not game.side) and key or "klondike"
end

function Solo.Choose(key)
  if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.solo = key end
  setting = nil
  ns.Tab.Refresh()
end

-- The variant of a kind the panel is about: the chosen one, else that of the game under way, else the first.
local function variantOf(kind)
  local Book = ns.Book
  local chosen = Book.Get(Book.Variant())
  if chosen.kind == kind then return chosen end
  local game = Book.Game(kind)
  if game then return Book.Get(game.variant) end
  for _, v in ipairs(Book.VARIANTS) do if v.kind == kind then return v end end
end

-- Klondike and Spider ---------------------------------------------------------------------------------------

local function homeText(game) return game.home .. " of " .. game.total .. " home" end
local function movesText(game) return game.moves .. (game.moves == 1 and " move" or " moves") end
local function continueText(game) return "Continue: " .. movesText(game) .. ", " .. homeText(game) end

-- A new deal: first what can be set.
local function deal(v)
  ns.Book.SetVariant(v.key)
  setting = v
  ns.Tab.Refresh()
end

local function buildDeals()
  local f = CreateFrame("Frame", nil, panel.body)
  f:SetPoint("TOPLEFT")
  deals.frame, deals.rows, deals.stats = f, {}, {}
  for i = 1, 3 do
    local row = CreateFrame("Button", nil, f)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    List.Choice(row, i)
    row:SetScript("OnClick", function()
      ns.Book.SetVariant(row.variant.key)
      ns.Tab.Refresh()
    end)
    deals.rows[i] = row
  end
  for i, label in ipairs({ "Won", "Fewest moves", "Best time" }) do
    local box = CreateFrame("Frame", nil, f)
    Style.Fill(box, C.bg)
    box.value = Style.Text(box, "GameFontHighlight", C.text)
    box.value:SetPoint("TOP", 0, -8)
    local text = Style.Text(box, "GameFontHighlightSmall", C.dim)
    text:SetPoint("BOTTOM", 0, 7)
    text:SetText(label)
    deals.stats[i] = box
  end
  deals.rules = Style.Text(f, "GameFontHighlightSmall", C.dim)
  deals.rules:SetJustifyH("LEFT")
  deals.rules:SetSpacing(4)
end

local function placeDeals(n)
  local w, h = panel.inner, panel.room
  if deals.w == w and deals.h == h and deals.n == n then return end
  deals.w, deals.h, deals.n = w, h, n
  deals.frame:SetSize(w, h)
  for _, row in ipairs(deals.rows) do row:SetSize(w, ROW_H) end
  local box, y = floor((w - 12) / 3), n * ROW_H + 10
  for i, stat in ipairs(deals.stats) do
    stat:SetSize(box, STAT_H)
    stat:ClearAllPoints()
    stat:SetPoint("TOPLEFT", (i - 1) * (box + 6), -y)
  end
  y = y + STAT_H + 14
  deals.rules:SetShown(h - 30 - y >= RULES_ROOM)
  deals.rules:ClearAllPoints()
  deals.rules:SetPoint("TOPLEFT", 0, -y)
  deals.rules:SetWidth(w)
end

local function dealAction(v, game)
  if game and game.variant == v.key then
    panel:Second("New deal", function() deal(v) end)
    return panel:Act(continueText(game), "", "go", function() window().Show(v.kind) end)
  end
  if game then
    return panel:Act("New deal", "Replaces your " .. ns.Book.Get(game.variant).name .. " game (" .. movesText(game)
      .. "). You will be asked first. Pick its row to continue it.", "go", function() deal(v) end)
  end
  panel:Act("Play", v.kind == "spider" and "Not every Spider deal can be solved." or "You choose first which deals.", "go", function() deal(v) end)
end

local function refreshDeals(kind)
  local Book = ns.Book
  local v, game, n = variantOf(kind), Book.Game(kind), 0
  for _, one in ipairs(Book.VARIANTS) do
    if one.kind == kind then
      n = n + 1
      local row, record = deals.rows[n], Book.Record(one.key)
      row.variant = one
      row.left:SetText(one.name)
      row:SetChosen(one == v)
      if game and game.variant == one.key then row:SetRight(homeText(game), C.accent)
      else row:SetRight(record.played > 0 and record.won .. " of " .. record.played .. " won" or "", C.dim) end
    end
  end
  for i, row in ipairs(deals.rows) do row:SetShown(i <= n) end
  placeDeals(n)
  local name, rules = Panel.Rules(kind)
  deals.rules:SetText(table.concat(rules, "\n"))
  local r = Book.Record(v.key)
  deals.stats[1].value:SetText(r.played > 0 and r.won .. " of " .. r.played or "-")
  deals.stats[2].value:SetText(r.bestMoves and tostring(r.bestMoves) or "-")
  deals.stats[3].value:SetText(r.bestTime and window().Clock(r.bestTime) or "-")
  panel:Head("ALONE", name, BLURB[kind], kind)
  dealAction(v, game)
end

local function setUpDeal()
  local v, game = setting, ns.Book.Game(setting.kind)
  panel:Head("SET UP THE GAME", v.name, "A new deal.", v.kind)
  panel:Beside("Cancel", function() setting = nil ns.Tab.Refresh() end)
  panel:Act("Deal", game and "Replaces your " .. ns.Book.Get(game.variant).name .. " game. You will be asked first." or "New deal in the window deals another one like it.", "go", function()
    setting = nil
    window().New(v.key)
    ns.Tab.Refresh()
  end)
end

-- Today's deal --------------------------------------------------------------------------------------------

function Solo.Today() return ns.Daily.Number(ns.Game.ServerTime()) end

-- Time to the next deal: "5 h 12 m".
function Solo.Left(secs)
  local minutes = math.ceil(secs / 60)
  if minutes < 60 then return minutes .. " m" end
  return floor(minutes / 60) .. " h " .. minutes % 60 .. " m"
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
  daily.frame = CreateFrame("Frame", nil, panel.body)
  daily.frame:SetPoint("TOPLEFT")
  buildTicket()
  daily.head = Style.Heading(daily.frame, "")
  daily.head:SetPoint("TOPLEFT", 0, -TICKET_H - 12)
  daily.about = Style.Text(daily.frame, "GameFontHighlightSmall", C.dim)
  daily.about:SetPoint("TOPLEFT", 0, -TICKET_H - 30)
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
  daily.list.frame:SetPoint("TOPLEFT", 0, -TICKET_H - 28)
end

local function placeDaily()
  local w, h = panel.inner, panel.room
  if daily.w == w and daily.h == h then return end
  daily.w, daily.h = w, h
  daily.frame:SetSize(w, h)
  daily.ticket:SetSize(w, TICKET_H)
  daily.about:SetWidth(w)
  daily.list:Resize(w, h - TICKET_H - 28 - 26)
end

local function refreshNext() daily.next:SetText("next in " .. Solo.Left(ns.Daily.Left(ns.Game.ServerTime()))) end

-- The button for today's deal, or the step before it.
local function dailyAction(number, solved)
  local slot, saved = ns.Book.Slot("daily"), ns.Book.Game("daily")
  local drops = saved and slot.number ~= number and "Opening it drops your unfinished Daily #" .. slot.number .. "."
  if drops then saved = nil end
  local function show() window().Show("daily") end
  local function go()
    setting = DAILY
    ns.Tab.Refresh()
  end
  if setting then
    panel:Head("SET UP THE GAME", DAILY.name, BLURB.daily, "daily")
    panel:Beside("Cancel", function() setting = nil ns.Tab.Refresh() end)
    return panel:Act("Deal", drops or solved and "Practice: your first solution stands." or "Your first solution counts.", "go", function()
      setting = nil
      show()
      ns.Tab.Refresh()
    end)
  end
  if solved then
    panel:Second("Share in chat", function() window().Share() end)
    return panel:Act(saved and continueText(saved) or "Play it again", drops or "Practice: your first solution stands.", "go", saved and show or go)
  end
  if saved then return panel:Act(continueText(saved), "Undo and Restart are free, but moves and time run on.", "go", show) end
  panel:Act("Play today's deal", drops or "Your first solution counts.", "go", go)
end

local function refreshDaily()
  local Book, number = ns.Book, Solo.Today()
  dailyShown = number
  local solved, open = Book.Daily(number), Book.DailyOpen(number) and Book.Game("daily")
  local _, par = ns.Deals.Daily(number)
  panel:Head("ALONE", "Daily Solitaire", BLURB.daily, "daily")
  placeDaily()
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
  refreshNext()
  dailyAction(number, solved)
end

-- Practice ---------------------------------------------------------------------------------------------------

local function practice(key)
  panel:Head("PRACTICE", Games.Get(key).name, Games.Get(key).blurb, Setup.Next(key))
  local label, text, look, click = ns.Challenge.Running()
  if label then return panel:Act(label, text, look, click) end
  panel:Act("Start", "Against the Training Dummy. Does not count in your scores.", "go", function() ns.App.Practice(Setup.Next(key)) end)
end

-- Nothing else is dealt while a race runs.
local function racing()
  local s, t = ns.App.session, ns.App.tables
  if s:InDuel() and s:Game().live or t:Playing() and t:Match().key == "group" then return ns.Challenge.Running() end
end

-- The view --------------------------------------------------------------------------------------------------------

function Solo.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  local small = {}
  for i, key in ipairs(PRACTICE) do
    local name = key == "race" and "Race" or ns.NightWindow.SHORT[key]
    -- Seven in a row are too narrow for the longer names at the smallest window when all are equally wide: each
    -- gets room by the length of its name, a short one that of eight and a half letters (for its picture, which else gets smaller than the others).
    small[i] = { key = key, name = name, art = key == "race" and "solitaire" or nil, share = math.max(#name, 8.6) + 2.5 }
  end
  shelf = Shelf.New(view, { large = { head = "Alone", posters = { { key = "klondike", name = "Klondike", line = "Draw 1 or 3", art = "solitaire" },
    { key = "spider", name = "Spider", line = "1, 2 or 4 suits" }, { key = "daily", name = "Daily", line = "One deal a day" } } },
    small = { head = "Practice against the Training Dummy", posters = small }, click = Solo.Choose, share = 0.64 })
  shelf.frame:SetPoint("TOPLEFT")
  panel = Panel.New(view)
  buildDeals()
  buildDaily()
  step = ns.SetupStep.New(panel.body)
  step.frame:SetPoint("TOPLEFT")
  Solo.panel, Solo.shelf = panel, shelf
  return view
end

function Solo.Resize(w, h)
  view:SetSize(w, h)
  local panelW = Panel.Width(w)
  shelf:Resize(w - Panel.GAP - panelW, h)
  panel:Resize(panelW, h)
end

function Solo.Refresh(ticking)
  local key = Solo.Chosen()
  if ticking then
    if key ~= "daily" or racing() then return end
    if dailyShown == Solo.Today() then return refreshNext() end
  end
  if setting and (key ~= setting.kind or racing()) then setting = nil end
  for name, poster in pairs(shelf.posters) do poster:SetChosen(name == key) end
  panel:Second(nil)
  panel:Beside(nil)
  local forTwo = not ALONE[key]
  deals.frame:SetShown(not forTwo and key ~= "daily" and not setting)
  daily.frame:SetShown(key == "daily" and not setting)
  step.frame:SetShown(forTwo or setting ~= nil)
  if forTwo then practice(key) elseif key == "daily" then refreshDaily() elseif setting then setUpDeal() else refreshDeals(key) end
  if forTwo or setting then
    step:Resize(panel.inner, panel.room)
    step:Refresh(ns.SetupStep.Rows(key, ns.Tab.Refresh, nil, forTwo))
  end
  local label, text, look, click = racing()
  if label then
    panel:Second(nil)
    panel:Act(label, text, look, click)
  end
end
