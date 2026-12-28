-- Arcade: the Darkmoon Solitaire window: Klondike, Spider, the daily, the race of two and the
-- race at a table. Top to bottom: title bar (what is played; moves, time, home; Rules, X), in a
-- race how the others do (UI/SolitaireRail.lua for two, UI/Places.lua at a table), the cards
-- (UI/SolitaireTable.lua) with a card over them for questions and results (UI/Overlay.lua), and
-- the buttons. What is set before a game (Core/Setup.lua) is no longer to be changed here. It takes a new width and height and lays itself
-- out anew (UI/Resize.lua; OmnyArcadeDB.solitaireWindow and .sizes).
--
-- Every kind has its own save (Core/Book.lua), so nothing here drops another game. The
-- game on show is `cur`:
--   kind        "klondike", "spider", "daily", "race" or "group" (the race at a table)
--   rules       ns.Solitaire or ns.Spider;  st the board, nil until a race starts
--   text, undo  the board as text, and those before it (one per click, whatever it set off)
--   slot        its save (nil in a race and once solved);  variant;  secs once solved
--   safe        safe cards go home by themselves
--   dragOnly    a click on a card does nothing
--   number, seed, practice   the daily: its number, its deal, solved before
--   session, run             the race
--   tables, match            the race at a table (Core/Tables.lua, Core/GroupRace.lua)
-- The clock runs while the window is open, from the first move to the solution, through
-- Undo and Restart. Time with the window closed does not count, in the daily neither.
--
-- For the tab and Main.lua: Show, New, Hide, IsShown, DailyResult, Share, Clock, ShowRace,
-- RefreshRace, RaceShown, ShowTable, RefreshTable, TableShown.
local _, ns = ...

local Style, Book, Solitaire, Spider = ns.Style, ns.Book, ns.Solitaire, ns.Spider
local Daily, Deals, Rail, Table, Places = ns.Daily, ns.Deals, ns.SolitaireRail, ns.SolitaireTable, ns.Places
local Setup = ns.Setup
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Window = {}
ns.SolitaireWindow = Window

local TITLE_H, FOOT_H, PAD = 30, 42, 10
local MIN_W, MIN_W_SPIDER, MIN_H = 520, 600, 440
local MAX_UNDO = 300
local SURE_FOR = 3 -- seconds a second click confirms throwing a game away
local CONFIRM_FOR = 6 -- seconds the question in a race stays
local TOO_LATE = "Midnight UTC: a new daily is out."
local HINT_FOR = 3
local STEP = 0.07 -- seconds between two cards of Finish
local DRAG_FROM = 6 -- the cursor's way before a click becomes a drag

local frame, night, sizer, winW, winH, titleText, statusText, rail, places, tbl, over, note
local buttons = {}
local cur
local games = {} -- by kind, so Undo survives a look at another one
local grab -- a press on a card: { place, n, x, y, moved }
local finishing, walk = false, 0
local sure, confirmUntil, asked, showRules -- a button waiting for its second click; the race's question; New's; the rules
local hintUntil, hoverX, hoverY
local today -- the daily's number, looked up again and again
local place -- lays the window out, further down

ns.Resize.Window("solitaireWindow", { label = "Solitaire", y = 20,
  size = function(_, screenH) return 880, min(690, floor(screenH * 0.85)) end,
  min = function() -- Edit layout asks as well, before the window was ever open
    local kind = cur and cur.kind or Book.Get(Book.Variant()).kind
    return kind == "spider" and MIN_W_SPIDER or MIN_W, MIN_H
  end })

local function now() return ns.Game.Now() end
local function number() return Daily.Number(ns.Game.ServerTime()) end

function Window.Clock(secs)
  secs = max(0, floor(secs))
  local h, m, s = floor(secs / 3600), floor(secs / 60) % 60, secs % 60
  return h > 0 and string.format("%d:%02d:%02d", h, m, s) or string.format("%d:%02d", m, s)
end

local function won(g) return g.st ~= nil and g.rules.Won(g.st) end
local function underWay(g) return g.st ~= nil and g.st.moves > 0 and not won(g) end

-- Whether the cards may be moved now.
local function playable()
  if not cur or not cur.st or won(cur) then return false end
  if cur.kind == "group" then
    local m = cur.match
    return cur.tables:Match() == m and not m.over and not m.known[m.me].how
  end
  return cur.kind ~= "race" or (cur.session.phase == "race" and cur.run:Playing())
end

-- Whether others play the same deal now.
local function racing() return cur.kind == "race" or cur.kind == "group" end

-- A line over the table for a few seconds.
local function say(text) over:Say(text) end

local function clearMarks()
  hintUntil = nil
  tbl:Unmark("from")
  tbl:Unmark("to")
end

-- The game ------------------------------------------------------------------------------

local function calm() -- nothing half done is left over from the last game or click
  if sure then sure.button.label:SetText(sure.label) end
  tbl:Lower()
  clearMarks()
  finishing, grab, sure, asked, confirmUntil, showRules = false, nil, nil, nil, nil, nil
end

-- Puts a game on the table.
local function enter(g)
  local wide = cur ~= nil and cur.kind == "spider"
  cur = g
  calm()
  tbl:SetBoard(g.st, g.kind == "spider")
  if wide ~= (g.kind == "spider") then sizer:Refresh() end -- another smallest width
  place(true)
  Window.Refresh()
end

-- After every change of the board: saved, shown, and the tab knows.
local function changed(g)
  g.text = g.rules.Save(g.st)
  if g.slot then g.slot.game = g.text end
  clearMarks()
  tbl:SetBoard(g.st, g.kind == "spider")
  Window.Refresh()
  ns.Tab.Refresh()
end

local function start(g)
  g.undo, g.text = {}, g.rules.Save(g.st)
  g.slot = { variant = g.variant, number = g.number, game = g.text, secs = 0, safe = g.safe or nil, dragOnly = g.dragOnly or nil }
  games[g.kind] = g
  Book.Put(g.kind, g.slot)
  ns.App.Sound("reveal")
  enter(g)
  ns.Tab.Refresh()
end

local function randomSeed() return floor(ns.Game.Random() * 2147483645) + 1 end

-- Deals a variant into the place of its kind.
local function deal(key)
  local variant = Book.Get(key)
  local g = { kind = variant.kind, variant = key, rules = Book.Rules(variant.kind), dragOnly = Setup.Chosen(variant.kind).move == 1 }
  if g.kind == "spider" then
    g.st = Spider.Deal(randomSeed(), variant.suits)
  else
    local set = Setup.Chosen("klondike")
    g.safe = set.safe == 1
    g.st = Solitaire.Deal(set.solvable == 1 and Deals.Free(variant.draw, ns.Game.Random) or randomSeed(), variant.draw)
  end
  start(g)
end

-- A board under the rules of the daily and the races: no Hearthstone.
local function fixedDeal(seed, draw)
  local st = Solitaire.Deal(seed, draw or 1)
  st.hearth = 0
  return st
end

local function dealDaily(n)
  local seed = Deals.Daily(n)
  start({ kind = "daily", variant = "k1", rules = Solitaire, number = n, seed = seed, st = fixedDeal(seed),
    practice = Book.Daily(n) ~= nil, dragOnly = Setup.Chosen("daily").move == 1 })
end

-- The save of a kind on the table; false when there is none.
local function resume(kind)
  local slot, g = Book.Slot(kind), games[kind]
  if not slot then return false end
  if not g or g.slot ~= slot then
    local st = Book.Board(kind)
    if not st then return false end
    g = { kind = kind, variant = slot.variant, rules = Book.Rules(kind), st = st, text = slot.game, undo = {}, slot = slot,
      safe = slot.safe == true, dragOnly = slot.dragOnly == true }
    slot.secs = tonumber(slot.secs) or 0
    if kind == "daily" then
      g.number, g.seed, g.practice = slot.number, Deals.Daily(slot.number), Book.Daily(slot.number) ~= nil
    end
    games[kind] = g
  end
  enter(g)
  return true
end

-- The board of a daily solved before this login: everything home.
local function allHome(moves)
  local st = { stock = {}, waste = {}, found = {}, tab = { {}, {}, {}, {}, {}, {}, {} }, moves = moves, hearth = 0, draw = 1 }
  for s = 1, 4 do
    st.found[s] = {}
    for r = 1, 13 do st.found[s][r] = { s = s, r = r, up = true } end
  end
  return st
end

-- Today's daily: going on, new, or its result. An unfinished one of another day is dropped by it.
local function openDaily()
  local n = number()
  today = n
  local slot = Book.Slot("daily")
  if slot and slot.number ~= n then Book.Put("daily", nil) end
  if resume("daily") then return end
  local result = Book.Daily(n)
  if not result then return dealDaily(n) end
  local g = games.daily
  if not g or g.number ~= n or not won(g) then
    g = { kind = "daily", variant = "k1", rules = Solitaire, number = n, seed = Deals.Daily(n), st = allHome(result.moves),
      undo = {}, text = "", secs = result.secs }
    games.daily = g
  end
  enter(g)
end

-- The first move of a game: from now on it counts as played, and its clock runs.
local function begun(g)
  if not g.slot or g.slot.counted then return end
  g.slot.counted = true
  if g.kind ~= "daily" then Book.Played(g.variant) end
end

local function solved(g)
  g.secs = g.slot.secs
  if g.kind == "daily" then
    Book.DailySolved(g.number, g.st.moves, g.secs)
  else
    g.fewer, g.faster = Book.Solved(g.variant, g.st.moves, g.secs)
  end
  Book.Put(g.kind, nil)
  g.slot = nil
  local gain = ns.App.Solved()
  g.gain = gain.xp > 0 and gain or nil -- a daily once more is practice
  ns.App.Sound("win")
end

local function remember(g)
  g.undo[#g.undo + 1] = g.text
  if #g.undo > MAX_UNDO then table.remove(g.undo, 1) end
end

-- The race wants the board after every single step.
local function tellRace(g)
  if g.kind == "race" then g.session:RaceBoard(g.st) elseif g.kind == "group" then g.tables:Act("board", g.st) end
end

-- Does change(st) to the board, with Undo and saving; false when it did nothing. Safe cards
-- that follow by themselves belong to the same step of Undo.
local function act(change, sound)
  if not playable() then return false end
  local g = cur
  if not change(g.st) then return false end
  remember(g)
  tellRace(g)
  if g.safe then
    while Solitaire.StepSafe(g.st) do tellRace(g) end
  end
  begun(g)
  ns.App.Sound(sound or "card")
  if g.slot and won(g) then solved(g) end
  changed(g)
  return true
end

local function undo()
  local g = cur
  if finishing or not playable() or #g.undo == 0 then return end
  local moves = g.st.moves
  g.st = g.rules.Load(table.remove(g.undo))
  g.st.moves = moves + 1 -- taking back is a move too
  tellRace(g)
  changed(g)
end

-- The same deal once more (daily, races): moves and clock run on, and Undo takes it back.
local function restart()
  local g = cur
  if finishing or not playable() or g.st.moves == 0 then return end
  local moves = g.st.moves
  remember(g)
  g.st = g.kind == "group" and ns.GroupRace.Deal(g.match) or fixedDeal(g.seed, g.draw)
  g.st.moves = moves + 1
  tellRace(g)
  ns.App.Sound("reveal")
  changed(g)
end

local function hint()
  if finishing or not playable() then return end
  local h = cur.rules.Hint(cur.st)
  clearMarks()
  if not h then
    return say(cur.kind == "spider" and "No useful move found. Undo may help."
      or cur.st.hearth > 0 and "No useful move left. Undo or the Hearthstone may help." or "No useful move left. Undo may help.")
  end
  if h.from then
    tbl:Mark("from", h.from, h.n)
    tbl:Mark("to", h.to, 0)
  else
    tbl:Mark("to", { "s" })
  end
  hintUntil = now() + HINT_FOR
end

local function hearthstone()
  local g = cur
  if not finishing and act(Solitaire.Hearthstone, "reveal") then
    g.undo = {}
    Window.Refresh()
  end
end

-- Runs go() at once, or on a second click when that is needed.
local function ask(button, question, needed, go)
  if needed and not (sure and sure.button == button) then
    if sure then sure.button.label:SetText(sure.label) end
    sure = { button = button, label = button.label:GetText(), at = now() + SURE_FOR }
    button.label:SetText(question)
    return
  end
  if sure then sure.button.label:SetText(sure.label) end
  sure = nil
  go()
end

-- The mouse ---------------------------------------------------------------------------------

local function press()
  if finishing or over:IsShown() or not playable() then return end
  tbl:Lower()
  local x, y = tbl:Mouse()
  local where, n = tbl:At(x, y)
  if not where then return end
  if where[1] == "s" then
    if cur.kind ~= "spider" then
      act(Solitaire.Draw)
    elseif not act(Spider.Row) then
      ns.App.Sound("no")
      say("Fill the empty columns first.")
    end
  elseif n > 0 then
    grab = { place = where, n = n, x = x, y = y }
  elseif where[1] == "t" and cur.kind == "spider" then
    ns.App.Sound("no")
  end
end

local function release()
  local d = grab
  grab = nil
  if not d then return end
  if not d.moved then
    if cur.dragOnly then
      ns.App.Sound("no")
      return say("Drag the card to where it should go.")
    end
    if not act(function(st) return cur.rules.Auto(st, d.place, d.n) end) then ns.App.Sound("no") end
    return
  end
  local below = tbl:Below()
  tbl:Lower()
  local suit
  if cur.kind ~= "spider" then
    local pile = Solitaire.Pile(cur.st, d.place)
    suit = pile[#pile].s
  end
  for _, to in ipairs(below) do
    if to[1] == d.place[1] and to[2] == d.place[2] then return end -- put back
    if to[1] == "f" then to = { "f", suit } end -- any of the four homes takes it to its own
    if to[1] ~= "w" and act(function(st) return cur.rules.Move(st, d.place, d.n, to) end) then return end
  end
end

local function dragging()
  if ns.Game.MouseHeld() == false then return release() end -- let go where nobody heard it
  local x, y = tbl:Mouse()
  if not grab.moved then
    if math.abs(x - grab.x) + math.abs(y - grab.y) <= DRAG_FROM then return end
    grab.moved = true
    clearMarks()
    tbl:Lift(grab.place, grab.n, grab.x, grab.y)
  end
  tbl:Carry(x, y)
end

-- The outline of what a click would take. Looked up only when the cursor has moved.
local function hover()
  local x, y = tbl:Mouse()
  if x == hoverX and y == hoverY then return end
  hoverX, hoverY = x, y
  if over:IsShown() or finishing or not playable() or not tbl.frame:IsMouseOver() then
    return tbl:Unmark("hover")
  end
  local where, n = tbl:At(x, y)
  if where and (n > 0 or where[1] == "s") then tbl:Mark("hover", where, n) else tbl:Unmark("hover") end
end

-- Building -------------------------------------------------------------------------------------

local function button(name, label, width, onClick, primary)
  local b = (primary and Style.PrimaryButton or Style.Button)(frame, label, width, 26, onClick)
  b.name, b.w = name, width
  buttons[name] = b
  b:Hide()
end

local function usable(b, on)
  local color = on and C.text or C.faint
  b.label:SetTextColor(color[1], color[2], color[3])
end

local function buildBar()
  local bar
  bar, titleText = Style.TitleBar(frame, "", TITLE_H)
  local close = Style.Button(bar, "X", 22, 22, function() if Window.TableShown() then Window.Hide() else Window.AskClose() end end)
  close:SetPoint("RIGHT", -4, 0)
  local rules = Style.Button(bar, "Rules", 46, 22, function()
    showRules = not showRules
    Window.Refresh()
  end)
  night = ns.NightBar.New(frame, bar, titleText, close, rules)
  statusText = Style.Text(bar, "GameFontHighlightSmall", C.text)
  statusText:SetPoint("RIGHT", rules, "LEFT", -12, 0)
  statusText:SetJustifyH("RIGHT")
  titleText:SetPoint("RIGHT", statusText, "LEFT", -8, 0)
  titleText:SetJustifyH("LEFT")
  titleText:SetWordWrap(false)
  return bar
end

local function buildButtons()
  button("undo", "Undo", 54, undo)
  button("hint", "Hint", 50, hint)
  button("hearth", "Hearthstone", 92, hearthstone)
  button("again", "Start over", 84, function(self) ask(self, "Start again?", underWay(cur), restart) end)
  button("finish", "Finish", 66, function() finishing = playable() and Solitaire.Open(cur.st) end, true)
  button("new", "New deal", 112, function(self) -- of the same kind, as set the last time
    ask(self, "Drop this game?", underWay(cur), function() deal(cur.variant) end)
  end)
  button("restart", "Restart", 84, function(self) ask(self, "Start again?", underWay(cur), restart) end)
  button("today", "Today's daily", 100, function(self) ask(self, "Drop this one?", underWay(cur), openDaily) end)
  button("give", "Give up", 66, function() Window.AskClose() end)
  button("done", "Stop here", 116, function(self)
    local count = cur.kind == "group" and cur.match.known[cur.match.me] or cur.run.mine
    ask(self, "Stop at " .. count.home .. " home?", true, function()
      if cur.kind == "group" then cur.tables:Act("stop") else cur.session:RaceDone() end
      Window.Refresh()
    end)
  end)
  note = Style.Text(frame, "GameFontDisableSmall", C.dim)
  note:SetJustifyH("CENTER")
end

-- Over everything else, also over the Hub it was opened from.
local function raise()
  frame:Show()
  frame:Raise()
  over:SetLevel(tbl:Relevel() + Table.TOP)
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeSolitaireWindow", UIParent)
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  frame:Hide()
  local bar = buildBar()
  rail = Rail.New(frame)
  rail.frame:SetPoint("TOPLEFT", 1, -TITLE_H)
  places = Places.New(frame)
  places.frame:SetPoint("TOPLEFT", 1, -TITLE_H)

  tbl = Table.New(frame)
  tbl:SetFaces(Book.Option("faces"))
  tbl.frame:EnableMouse(true)
  tbl.frame:SetScript("OnMouseDown", function(_, which) if which == "LeftButton" then press() end end)
  tbl.frame:SetScript("OnMouseUp", function(_, which) if which == "LeftButton" then release() end end)
  over = ns.Overlay.New(tbl.frame, function() Window.Hide() end)
  buildButtons()

  frame:SetScript("OnUpdate", function(_, dt) Window.Tick(dt) end)
  frame:SetScript("OnShow", function() Window.Refresh() end)
  frame:SetScript("OnHide", calm)
  sizer = ns.Resize.Free(frame, { key = "solitaireWindow", handle = bar,
    onResize = function(w, h, done)
      winW, winH = w, h
      place(done)
    end })
end

-- Lays the window out: the table takes what title bar, rail and buttons leave.
function place(done)
  local kind = cur and cur.kind
  local top = TITLE_H + (kind == "race" and Rail.HEIGHT or kind == "group" and Places.HEIGHT or 0)
  rail.frame:SetShown(kind == "race")
  if kind == "race" then rail:Resize(winW - 2) end
  places.frame:SetShown(kind == "group")
  if kind == "group" then places:Resize(winW - 2, cur.tables) end
  tbl.frame:ClearAllPoints()
  tbl.frame:SetPoint("TOPLEFT", 1, -top)
  grab, tbl.held, hoverX = nil, nil, nil
  clearMarks()
  tbl:Resize(winW - 2, winH - top - FOOT_H, done)
  Window.Buttons()
end

-- Refresh -----------------------------------------------------------------------------------------

local LEFT = { klondike = { "undo", "hint", "hearth", "finish" }, spider = { "undo", "hint" }, daily = { "undo", "finish" },
  race = { "undo", "again", "finish" }, group = { "undo", "again", "finish" } }
local RIGHT = { klondike = { "new" }, spider = { "new" }, daily = { "restart", "today" }, race = { "done", "give" },
  group = { "done", "give" } }

local function shownNow(name)
  if (name == "undo" or name == "hint" or name == "hearth") and won(cur) then return false end
  if cur.kind == "race" and (cur.session.phase ~= "race" or cur.run.mine.ended or not cur.st and name ~= "give") then return false end
  if cur.kind == "group" and not playable() and (cur.st or name ~= "give") then return false end
  if name == "finish" then return playable() and Solitaire.Open(cur.st) end
  if name == "today" then return cur.number ~= today end
  if name == "restart" then return not won(cur) end
  return true
end

-- The buttons of the game on show, from both sides; the note takes what is left between them.
local footKey, noteText
function Window.Buttons()
  if not cur then return end
  local sides, key = { LEFT[cur.kind], RIGHT[cur.kind] }, cur.kind .. winW
  for _, side in ipairs(sides) do
    for _, name in ipairs(side) do key = key .. (shownNow(name) and name or "-") end
  end
  if key == footKey then return end
  footKey = key
  for _, b in pairs(buttons) do if b.name then b:Hide() end end
  local x = { PAD, PAD + 10 } -- clear of the grip
  for i, side in ipairs(sides) do
    for _, name in ipairs(side) do
      if shownNow(name) then
        local b = buttons[name]
        b:ClearAllPoints()
        b:SetPoint(i == 1 and "BOTTOMLEFT" or "BOTTOMRIGHT", i == 1 and x[i] or -x[i], 8)
        b:Show()
        x[i] = x[i] + b.w + 5
      end
    end
  end
  note.room = winW - x[1] - x[2] - 16
  note:ClearAllPoints()
  note:SetPoint("LEFT", frame, "BOTTOMLEFT", x[1] + 8, 21) -- its middle: it can be two lines
  note:SetWidth(max(1, note.room))
  note:SetShown(note.room >= 90)
  note:SetText(noteText())
end

function noteText()
  local wide = (note.room or 0) >= 300
  if cur.kind == "race" then
    if cur.session.phase ~= "race" or not cur.st then return "" end
    local ended = cur.run.mine.ended
    local them = Rail.Name(cur.session)
    if ended == "done" then
      local home = cur.run.mine.home
      return string.format("Your %d home %s. Waiting: %s must pass them, stop too, or run out of time.", home,
        home == 1 and "stands" or "stand", them)
    elseif ended == "time" then
      return "Waiting for " .. them .. "."
    end
    return wide and "The first with all 52 cards home wins." or "52 home wins."
  elseif cur.kind == "group" then
    local mine = cur.match.known[cur.match.me]
    if cur.match.over or not cur.st or mine.how == "s" then return "" end
    if mine.how then return "Your " .. mine.home .. " home stand" .. (mine.home == 1 and "s" or "") .. ". The others play on." end
    return cur.match.call and "Last call: more cards home, then fewer face down." or wide and "The first with all 52 cards home wins." or "52 home wins."
  elseif cur.kind == "daily" then
    local _, par = Deals.Daily(cur.number)
    if won(cur) then return "" end
    if cur.number ~= today then return wide and TOO_LATE or "A new daily is out." end
    if cur.practice then return wide and "Practice. Your first solution stays the result." or "Practice" end
    return "Par " .. par .. (wide and ". Your first solution counts." or "")
  end
  if not wide or won(cur) then return "" end
  return cur.dragOnly and "Drag each card to where it should go." or "Click a card to send it where it fits, or drag it."
end

local function titleNow()
  if cur.kind == "race" then return "Race vs " .. Rail.Name(cur.session) end
  if cur.kind == "group" then return "Solitaire Race, " .. #cur.match.names .. " players" end
  if cur.kind ~= "daily" then return Book.Get(cur.variant).name end
  return "Daily #" .. cur.number .. (cur.practice and ", practice" or cur.number ~= today and ", not today's" or "")
end

local function refreshStatus()
  if not cur.st then return statusText:SetText("") end
  local text = string.format("%d/%d home", cur.rules.Home(cur.st), cur.kind == "spider" and 104 or 52)
  if Book.Option("clock") then
    local time = not racing() and "    " .. Window.Clock(cur.slot and cur.slot.secs or cur.secs or 0) or ""
    text = cur.st.moves .. (cur.st.moves == 1 and " move" or " moves") .. time .. "    " .. text
  end
  statusText:SetText(text)
end

local function keepPlaying()
  confirmUntil, asked = nil, nil
  Window.Refresh()
end

local function raceCard()
  local s, run = cur.session, cur.run
  local them = Rail.Name(s)
  if confirmUntil then
    local waiting = run.mine.ended ~= nil -- stopped, or out of time
    return over:Card({ title = waiting and "LEAVE?" or "GIVE UP?", color = C.low,
      text = waiting and "Leave now and you lose this race." or "You lose this race.",
      main = waiting and "Leave" or "Yes, give up", onMain = function()
        confirmUntil = nil
        s:Surrender("surrender")
        Window.Refresh()
      end, other = waiting and "Keep waiting" or "Keep playing", onOther = keepPlaying })
  elseif s.phase == "class" then
    return over:Big("...", "Shuffling the same deal for both.")
  elseif s.phase == "race" then
    if run:Countdown() > 0 then
      return over:Big(tostring(math.ceil(run:Countdown())), "The first with all 52 cards home wins.")
    elseif run.mine.ended == "solved" then
      return over:Card({ title = "SOLVED", color = C.hp, text = "Checking with " .. them .. "..." })
    elseif run.mine.ended == "gaveup" then
      return over:Card({ title = "GIVING UP", color = C.dim, text = "Telling " .. them .. "..." })
    end
  elseif s.phase == "over" then
    local title, color, text = Rail.Result(s)
    local theirs, gain = s.incoming and s.incoming.rematch, ns.App.GainOf(s.id)
    local more = gain and (gain.up or gain.feats[1])
    return over:Card({ title = title, color = color, text = text, width = 420, faces = { ns.App.me, s.opponent }, gain = gain,
      main = s.opponent == ns.Practice.BOT and "Play again" or theirs and "Accept rematch" or "Rematch", onMain = function() ns.App.Rematch() end,
      other = more and "Open Profile" or "Close", onOther = function()
        Window.AskClose()
        if more then ns.App.OpenProfile() end
      end })
  elseif s.phase == "challenging" then
    return over:Card({ title = "WAITING", color = C.dim, text = "for " .. them .. " to accept.", main = "Cancel", onMain = function() s:CancelChallenge() end })
  end
  over:Hide()
end

local function groupCard()
  local t, m = cur.tables, cur.match
  if m.over then return over:Card(Places.Result(t, Window.Hide)) end
  if confirmUntil then
    return over:Card({ title = "GIVE UP?", color = C.low, text = "You are out of this round. You are in again for the next one.",
      main = "Yes, give up", onMain = function()
        confirmUntil = nil
        t:Quit()
        Window.Refresh()
      end, other = "Keep playing", onOther = keepPlaying })
  end
  if t:Countdown() > 0 then return over:Big(tostring(math.ceil(t:Countdown())), "The first with all 52 cards home wins.") end
  local mine = m.known[m.me]
  if mine.how == "s" or mine.how == "g" then
    return over:Card({ title = mine.how == "s" and "SOLVED" or "YOU GAVE UP", color = mine.how == "s" and C.hp or C.dim,
      text = "The others play on. You can close the window: the result will open it again.", main = "Close", onMain = Window.Hide })
  end
  over:Hide()
end

local function nextIn()
  local minutes = math.ceil(Daily.Left(ns.Game.ServerTime()) / 60)
  if minutes < 60 then return minutes .. " m" end
  return string.format("%d h %d m", floor(minutes / 60), minutes % 60)
end

local nextShown -- the time to the next one on the card
local function dailyCard()
  local result, _, par = Book.Daily(cur.number), Deals.Daily(cur.number)
  local lines = { string.format("%d moves (par %d) in %s.", result.moves, par, Window.Clock(result.secs)) }
  if cur.practice then
    lines[1] = "Your result: " .. lines[1]
    table.insert(lines, 1, string.format("This time %d moves in %s, as practice.", cur.st.moves, Window.Clock(cur.secs or 0)))
  end
  local old = cur.number ~= today
  nextShown = nextIn()
  lines[#lines + 1] = old and "A new daily is out." or "The next daily comes in " .. nextShown .. "."
  over:Card({ title = "DAILY #" .. cur.number .. " SOLVED", color = C.hp, text = table.concat(lines, "\n"), width = 420, gain = cur.gain,
    main = "Share", onMain = function() Window.Share() end, other = old and "Today's daily" or "Play again", onOther = function()
      if cur.number ~= number() then openDaily() else dealDaily(cur.number) end
    end, close = true })
end

local function solvedCard()
  local lines = { string.format("%d moves in %s.", cur.st.moves, Window.Clock(cur.secs or 0)) }
  if cur.fewer or cur.faster then
    lines[2] = cur.fewer and cur.faster and "Your fewest moves and your best time." or cur.fewer and "Your fewest moves so far."
      or "Your best time so far."
  end
  over:Card({ title = "SOLVED", color = C.hp, text = table.concat(lines, "\n"), gain = cur.gain, main = "New deal", onMain = function() deal(cur.variant) end,
    other = "Close", onOther = function() Window.Hide() end })
end

local function rulesNow()
  if cur.kind == "race" then return ns.Race.name, cur.session:Game().RULES end
  if cur.kind == "group" then return ns.GroupRace.name, ns.GroupRace.Rules(cur.match.set) end
  if cur.kind == "daily" then return "Daily Solitaire", Daily.RULES end
  if cur.kind == "spider" then return "Spider", Spider.RULES end
  return "Klondike", Solitaire.RULES
end

local function counting()
  if cur.kind == "race" then return cur.session.phase == "race" and cur.run:Countdown() > 0 end
  return cur.kind == "group" and not cur.match.over and cur.tables:Countdown() > 0
end

local function refreshCard()
  if showRules and not counting() and not confirmUntil then
    local name, rules = rulesNow()
    over:Rules(name, rules, function()
      showRules = nil
      Window.Refresh()
    end)
  elseif cur.kind == "race" then
    raceCard()
  elseif cur.kind == "group" then
    groupCard()
  elseif asked then
    local key = asked
    over:Card({ title = "NEW DEAL?", color = C.amber, text = string.format("This drops your game of %s:\n%d %s, %d of %d cards home.", Book.Get(cur.variant).name,
      cur.st.moves, cur.st.moves == 1 and "move" or "moves", cur.rules.Home(cur.st), cur.kind == "spider" and 104 or 52), width = 380,
      main = "Drop it and deal", onMain = function()
        Book.SetVariant(key)
        deal(key)
      end, other = "Keep playing", onOther = keepPlaying })
  elseif not won(cur) then
    over:Hide()
  elseif cur.kind == "daily" then
    dailyCard()
  else
    solvedCard()
  end
end

function Window.Refresh()
  if not frame or not frame:IsShown() or not cur then return end
  today = number()
  if grab and not playable() then -- the race ended while a card was in the hand
    grab = nil
    tbl:Lower()
  end
  titleText:SetText(titleNow())
  night:Refresh(cur.kind == "group", "play")
  refreshStatus()
  Window.Buttons()
  note:SetText(noteText())
  local can = playable()
  usable(buttons.undo, can and #cur.undo > 0)
  usable(buttons.hint, can)
  usable(buttons.hearth, can and (cur.st.hearth or 0) > 0)
  usable(buttons.restart, can and cur.st.moves > 0)
  usable(buttons.again, can and cur.st.moves > 0)
  if cur.kind == "race" then rail:Refresh(cur.session) elseif cur.kind == "group" then places:Refresh(cur.tables) end
  refreshCard()
  hoverX = nil
end

-- How the cards look was changed in the tab's Settings.
function Window.OptionsChanged()
  if frame then
    if tbl.faces ~= Book.Option("faces") then tbl:SetFaces(Book.Option("faces")) end
    Window.Refresh()
  end
  ns.Tab.Refresh()
end

-- Time ----------------------------------------------------------------------------------------------

local slow, lastCount = 0, nil

-- The race's part: another game took its place, the countdown, the start.
local function tickRace()
  local s = cur.session
  if not s:Game().live or s.phase == "idle" or (s.phase == "challenging" and not s.rematching) then
    cur = nil
    return frame:Hide()
  end
  if cur.run ~= s.race then return Window.RefreshRace(s) end
  rail:Tick(s)
  if s.phase ~= "race" or cur.st then return end
  local count = math.ceil(cur.run:Countdown())
  if count > 0 then
    if count ~= lastCount then
      lastCount = count
      refreshCard()
    end
    return
  end
  lastCount = nil
  cur.seed, cur.draw = cur.run.seed, cur.run.draw
  cur.st = fixedDeal(cur.seed, cur.draw)
  cur.text = Solitaire.Save(cur.st)
  ns.App.Sound("reveal")
  tbl:SetBoard(cur.st, false)
  Window.Refresh()
end

-- The race at a table: another round took its place, the countdown, the start, the others.
local function tickGroup()
  local t, m = cur.tables, cur.match
  if t:Match() ~= m then
    cur = nil
    return frame:Hide()
  end
  places:Tick(t)
  if m.over or cur.st then return end
  local count = math.ceil(t:Countdown())
  if count > 0 then
    if count ~= lastCount then
      lastCount = count
      refreshCard()
    end
    return
  end
  lastCount = nil
  cur.st = m.hands[m.me].st
  cur.text = Solitaire.Save(cur.st)
  ns.App.Sound("reveal")
  tbl:SetBoard(cur.st, false)
  Window.Refresh()
end

local function tickSlowly()
  local t = now()
  if sure and t >= sure.at then
    sure.button.label:SetText(sure.label)
    sure = nil
  end
  over:Tick(t)
  if hintUntil and t >= hintUntil then clearMarks() end
  if confirmUntil and t >= confirmUntil then keepPlaying() end
  if cur.kind == "race" then return tickRace() elseif cur.kind == "group" then return tickGroup() end
  if cur.kind ~= "daily" then return end
  if number() ~= today then
    Window.Refresh()
    if not won(cur) then say(cur.practice and TOO_LATE or TOO_LATE .. " You can still finish this one.") end
  elseif won(cur) and nextIn() ~= nextShown then
    refreshCard()
  end
end

function Window.Tick(dt)
  if not cur then return end
  if grab then dragging() else hover() end
  if finishing then
    walk = walk + dt
    if walk >= STEP then
      walk = 0
      finishing = act(Solitaire.StepHome) and playable()
    end
  end
  local slot = cur.slot
  if slot and slot.counted then
    local before = floor(slot.secs)
    slot.secs = slot.secs + min(dt, 1) -- a loading screen is no thinking time
    if floor(slot.secs) ~= before then refreshStatus() end
  end
  slow = slow + dt
  if slow >= 0.1 then
    slow = 0
    tickSlowly()
  end
end

-- From outside -----------------------------------------------------------------------------------------

-- A race whose result is still on show gives way to something else.
local function leaveRace()
  if not cur or not racing() then return end
  local old = cur.session
  cur = nil
  if old and old.phase == "over" and old:Game().live then old:Close() end
end

-- Gets the window ready for a game on one's own. False while a race runs: then that is shown.
local function ready()
  local s = ns.App.session
  if s and s:InDuel() and s:Game().live then
    ns.App.Print("Finish the race first.")
    Window.ShowRace(s)
    return false
  end
  local t = ns.App.tables
  if t and t:Playing() and t:Match().key == "group" then
    ns.App.Print("Finish the race first.")
    Window.ShowTable(t)
    return false
  end
  if not frame then build() end
  leaveRace()
  over:Quiet()
  raise()
  return true
end

-- Opens the window on the save of a kind ("klondike", "spider", "daily"; nil: that of the
-- chosen variant), else on a new deal of the chosen variant or today's daily.
function Window.Show(kind)
  if not ready() then return end
  if kind == "daily" then return openDaily() end
  local variant = Book.Get(Book.Variant())
  if (kind == "klondike" or kind == "spider") and variant.kind ~= kind then -- the last one of this kind, else its first
    variant = games[kind] and Book.Get(games[kind].variant) or Book.VARIANTS[kind == "spider" and 3 or 1]
  end
  local slot = Book.Slot(variant.kind)
  if slot and (Book.Game(variant.kind) or slot.variant == variant.key) and resume(variant.kind) then return end
  deal(variant.key)
end

-- A new deal of a variant (nil: the chosen one); asks when that drops a game under way.
function Window.New(key)
  local variant = Book.Get(key) or Book.Get(Book.Variant())
  if not ready() then return end
  if Book.Game(variant.kind) and resume(variant.kind) then
    asked = variant.key
    return Window.Refresh()
  end
  Book.SetVariant(variant.key)
  deal(variant.key)
end

function Window.Hide()
  if not frame then return end
  frame:Hide()
  ns.Tab.Refresh()
end

function Window.IsShown() return frame ~= nil and frame:IsShown() end

-- The table itself (UI/SolitaireTable.lua), for the tests and the renderer.
function Window.Table() return tbl end

-- The X: a running race asks first.
function Window.AskClose()
  if cur and cur.kind == "group" and not cur.match.over and not cur.match.known[cur.match.me].how then
    confirmUntil = now() + CONFIRM_FOR
    return Window.Refresh()
  end
  if not cur or cur.kind ~= "race" then return Window.Hide() end
  local s = cur.session
  if s:InDuel() then
    if s.phase == "class" then return s:Surrender("surrender") end
    local ended = cur.run.mine.ended
    if ended == "solved" or ended == "gaveup" then return Window.Hide() end -- nothing left to give up
    confirmUntil = now() + CONFIRM_FOR
    return Window.Refresh()
  end
  if s.phase == "challenging" then s:CancelChallenge() end
  cur = nil
  s:Close()
  frame:Hide()
  ns.App.AfterClose()
end

-- Today's daily once it is solved: number, moves, seconds.
function Window.DailyResult()
  local n = number()
  local result = Book.Daily(n)
  if result then return n, result.moves, result.secs end
end

-- The line about the daily on show (else today's) into the chat box, not sent. False when it is not solved.
function Window.Share()
  local n = Window.IsShown() and cur and cur.kind == "daily" and cur.number or number()
  local result, _, par = Book.Daily(n), Deals.Daily(n)
  if not result then return false end
  return ns.Game.OpenChat(Daily.Line(n, result.moves, par, result.secs))
end

-- The race ------------------------------------------------------------------------------------------------

local function newRace(session)
  lastCount = nil
  local run = session.race
  enter({ kind = "race", rules = Solitaire, undo = {}, session = session, run = run, safe = run ~= nil and run.safe,
    dragOnly = run ~= nil and run.dragOnly })
end

function Window.RaceShown() return Window.IsShown() and cur ~= nil and cur.kind == "race" end

-- Opens the window on the race of the Session: countdown, race or result.
function Window.ShowRace(session)
  if not frame then build() end
  over:Quiet()
  raise()
  if not cur or cur.kind ~= "race" or cur.run ~= session.race or not session.race then return newRace(session) end
  Window.Refresh()
end

-- Something the race shows has changed.
function Window.RefreshRace(session)
  if not Window.RaceShown() then return end
  if session.phase == "idle" or (session.phase == "challenging" and not session.rematching) then
    cur = nil
    return frame:Hide()
  end
  if cur.run ~= session.race then return newRace(session) end
  Window.Refresh()
end

-- The race at a table ----------------------------------------------------------------------------------------

function Window.TableShown() return Window.IsShown() and cur ~= nil and cur.kind == "group" end

-- Opens the window on the round at the table: countdown, race or result.
function Window.ShowTable(tables)
  if not frame then build() end
  raise()
  local m = tables:Match()
  if not cur or cur.kind ~= "group" or cur.match ~= m then
    leaveRace()
    over:Quiet()
    lastCount = nil
    return enter({ kind = "group", rules = Solitaire, undo = {}, tables = tables, match = m, safe = m.set.safe == 1,
      dragOnly = m.set.move == 1 })
  end
  Window.Refresh()
end

-- Something the round shows has changed. Its result opens the window again.
function Window.RefreshTable(tables)
  local m = tables:Match()
  if cur and cur.kind == "group" and cur.match == m and m.over and not cur.told then
    cur.told = true
    over:Quiet()
    if tables:Table() and ns.App.session:IsFree() and not ns.Game.InCombat() and not ns.NightWindow.IsShown() then raise() end
  end
  if not Window.TableShown() or cur.match ~= m then return end
  local n = tables.note
  if n and n ~= cur.note and not m.over then
    cur.note = n
    over:Say(n.text, n.bad)
  end
  Window.Refresh()
end
