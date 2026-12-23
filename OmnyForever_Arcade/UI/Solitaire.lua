-- Arcade: the Darkmoon Solitaire window (644x552, movable, position per
-- account in OmnyArcadeDB.solitaireWindow). Click a card to send it where it
-- fits, or drag it. The game goes on where it was left, also after a logout:
-- OmnyArcadeDB.solitaire = { game (Solitaire.Save), secs, day (of a deal of the
-- day), played, won, bestMoves, bestTime, days = { [day] = { moves, secs } } }.
local _, ns = ...

local Style, Solitaire = ns.Style, ns.Solitaire
local C = Style.COLOR

local Window = {}
ns.SolitaireWindow = Window

local W, H, TITLE_H = 644, 552, 24
local PAD, BOARD_W, BOARD_H = 10, 624, 460
local CARD_W, CARD_H, STEP_X, TAB_Y = 78, 104, 88, 124
local DOWN_STEP, UP_STEP = 9, 25 -- how far the next card in a column is below a face-down or face-up one
local MAX_UNDO = 300
local SURE_FOR = 3 -- seconds a second click confirms throwing a game away
local SUIT_ICON = { "Spell_Fire_Fire", "INV_Crown_01", "Ability_Hunter_Pet_Wolf", "Spell_Arcane_PortalStormWind" }
local FACE = { warm = { 0.98, 0.93, 0.86 }, cold = { 0.87, 0.91, 0.96 } }
local INK = { warm = { 0.66, 0.15, 0.11 }, cold = { 0.12, 0.25, 0.45 } }
local EDGE = { warm = { 0.70, 0.45, 0.36 }, cold = { 0.40, 0.52, 0.68 } }

local frame, board, statusText, hintText, stockCount, buttons, sureUntil, solved
local cards = {} -- [suit * 100 + rank] = frame
local game, undo, drag, finishing
local walk = 0
OmnyForever.RegisterWindowAnchor("Arcade", "solitaireWindow", "Solitaire", C.accent,
  function() return OmnyArcadeDB end, function() return frame end, W, H, "CENTER", 30)

local function columnX(c) return 9 + (c - 1) * STEP_X end -- c = 1 .. 7

local function db()
  if type(OmnyArcadeDB) ~= "table" then return {} end
  if type(OmnyArcadeDB.solitaire) ~= "table" then OmnyArcadeDB.solitaire = {} end
  return OmnyArcadeDB.solitaire
end

local function clockText(secs) return string.format("%d:%02d", math.floor(secs / 60), math.floor(secs % 60)) end
Window.Clock = clockText

-- The saved game and results, for the tab.
function Window.Record() return db() end

-- The game ----------------------------------------------------------------------------

local function store()
  local d = db()
  d.game = game and not Solitaire.Won(game) and Solitaire.Save(game) or nil
end

local function finish()
  local d = db()
  d.won = (d.won or 0) + 1
  if not d.bestMoves or game.moves < d.bestMoves then d.bestMoves = game.moves end
  if not d.bestTime or d.secs < d.bestTime then d.bestTime = d.secs end
  if d.day then
    if type(d.days) ~= "table" then d.days = {} end
    local old = d.days[d.day]
    if not old or game.moves < old.moves then d.days[d.day] = { moves = game.moves, secs = math.floor(d.secs) } end
    for day in pairs(d.days) do
      if tonumber(day) and tonumber(day) < tonumber(d.day) - 100 then d.days[day] = nil end -- about a month
    end
  end
  ns.App.Sound("win")
end

-- Does change() to the game, with Undo and saving; false when it did nothing.
local function act(change, sound)
  if not game or Solitaire.Won(game) then return false end
  local before = Solitaire.Save(game)
  if not change() then return false end
  undo[#undo + 1] = before
  if #undo > MAX_UNDO then table.remove(undo, 1) end
  local d = db()
  if not d.counted then
    d.counted = true
    d.played = (d.played or 0) + 1
  end
  ns.App.Sound(sound or "card")
  if Solitaire.Won(game) then finish() end
  store()
  Window.Refresh()
  return true
end

local function deal(day)
  local d = db()
  game = Solitaire.Deal(day and Solitaire.DaySeed(day) or math.floor(ns.Game.Random() * 2147483645) + 1)
  undo, drag, finishing = {}, nil, false
  d.day, d.secs, d.counted = day, 0, nil
  store()
  ns.App.Sound("reveal")
  Window.Refresh()
end

-- Places --------------------------------------------------------------------------------

-- The y of every card of column c (closer together when the column is long).
local function columnY(c)
  local pile = game.tab[c]
  local down = 0
  for _, card in ipairs(pile) do if not card.up then down = down + 1 end end
  local ups = #pile - down
  local need = down * DOWN_STEP + math.max(0, ups - 1) * UP_STEP
  local squeeze = math.min(1, (BOARD_H - TAB_Y - CARD_H - 4) / math.max(1, need))
  local ys = {}
  for i = 1, #pile do ys[i] = TAB_Y + squeeze * (math.min(i - 1, down) * DOWN_STEP + math.max(0, i - 1 - down) * UP_STEP) end
  return ys
end

-- What is at x, y: a place and how many cards from there to the end of its pile.
local function placeAt(x, y)
  if y < TAB_Y - 6 then
    if x < columnX(1) + CARD_W + 4 then return { "s" }, 0 end
    if x < columnX(2) + CARD_W + 4 then return { "w" }, #game.waste > 0 and 1 or 0 end
    for suit = 1, 4 do
      local left = columnX(3 + suit)
      if x >= left - 5 and x < left + CARD_W + 5 then return { "f", suit }, #game.found[suit] > 0 and 1 or 0 end
    end
    return nil
  end
  local c = math.max(1, math.min(7, math.floor((x - 4) / STEP_X) + 1))
  local ys = columnY(c)
  for i = #ys, 1, -1 do
    if y >= ys[i] and y < ys[i] + CARD_H then return { "t", c }, game.tab[c][i].up and #ys - i + 1 or 0 end
  end
  return { "t", c }, 0
end

-- The mouse -------------------------------------------------------------------------------

local function mouse()
  local x, y = GetCursorPosition()
  local scale = board:GetEffectiveScale() or 1
  return x / scale - (board:GetLeft() or 0), (board:GetTop() or 0) - y / scale
end

local function press()
  if not game or Solitaire.Won(game) or finishing then return end
  local x, y = mouse()
  local place, n = placeAt(x, y)
  if not place then return end
  if place[1] == "s" then
    act(function() return Solitaire.Draw(game) end)
    return
  end
  if n == 0 then return end
  local left, top = columnX(2), 10
  if place[1] == "f" then left = columnX(3 + place[2])
  elseif place[1] == "t" then left, top = columnX(place[2]), columnY(place[2])[#game.tab[place[2]] - n + 1] end
  drag = { place = place, n = n, x = x, y = y, fromX = x, fromY = y, dx = x - left, dy = y - top }
end

local function release()
  local d = drag
  drag = nil
  if not d then return end
  if not d.moved then
    if not act(function() return Solitaire.Auto(game, d.place, d.n) end) then
      ns.App.Sound("no")
      Window.Refresh()
    end
    return
  end
  -- Where the top of the dragged card is.
  local to = placeAt(d.x - d.dx + CARD_W / 2, math.max(5, d.y - d.dy + 30))
  if to and to[1] == "f" then -- any of the four homes takes it to its own
    local pile = Solitaire.Pile(game, d.place)
    to = { "f", pile[#pile].s }
  end
  if not (to and to[1] ~= "s" and to[1] ~= "w" and act(function() return Solitaire.Move(game, d.place, d.n, to) end)) then
    Window.Refresh()
  end
end

-- Cards ------------------------------------------------------------------------------------

local function cardFrame(card)
  local key = card.s * 100 + card.r
  if cards[key] then return cards[key] end
  local tone = Solitaire.Warm(card.s) and "warm" or "cold"
  local f = CreateFrame("Frame", nil, board)
  f:SetSize(CARD_W, CARD_H)
  f.face = Style.Fill(f, FACE[tone])
  f.border = Style.Border(f, EDGE[tone], "OVERLAY")
  f.rank = Style.Text(f, "GameFontNormalLarge", INK[tone])
  f.rank:SetPoint("TOPLEFT", 6, -5)
  f.rank:SetShadowOffset(0, 0)
  f.rank:SetText(Solitaire.RANKS[card.r])
  local function icon(size, point, x, y)
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetPoint(point, x, y)
    t:SetTexture("Interface\\Icons\\" .. SUIT_ICON[card.s])
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return t
  end
  f.small, f.big = icon(16, "TOPRIGHT", -5, -5), icon(40, "CENTER", 0, -10)
  f.back = Style.Rect(f, { 0.29, 0.18, 0.53, 1 }, "ARTWORK")
  f.back:SetAllPoints()
  f.sigil = f:CreateTexture(nil, "OVERLAY")
  f.sigil:SetSize(44, 44)
  f.sigil:SetPoint("CENTER")
  f.sigil:SetTexture("Interface\\Icons\\INV_MISC_TICKET_TAROT_STACK_01")
  f.sigil:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  cards[key] = f
  return f
end

local function put(card, x, y, level)
  local f = cardFrame(card)
  if f.up ~= card.up then
    f.up = card.up
    f.back:SetShown(not card.up)
    f.sigil:SetShown(not card.up)
    f.rank:SetShown(card.up)
    f.small:SetShown(card.up)
    f.big:SetShown(card.up)
    local edge = card.up and EDGE[Solitaire.Warm(card.s) and "warm" or "cold"] or { 0.55, 0.40, 0.85 }
    f.border(edge[1], edge[2], edge[3], 1)
  end
  f:SetFrameLevel((board:GetFrameLevel() or 1) + level)
  f:SetPoint("TOPLEFT", x, -y)
  f:Show()
end

local function layout()
  for _, f in pairs(cards) do f:Hide() end
  local function place(pile, id, x, ys, onlyTop)
    local held = drag and drag.moved and drag.place[1] == id[1] and drag.place[2] == id[2] and drag.n or 0
    local n = #pile - held
    for i = onlyTop and math.max(1, n) or 1, n do put(pile[i], x, type(ys) == "table" and ys[i] or ys, 2 + i) end
  end
  place(game.stock, { "s" }, columnX(1), 10, true)
  place(game.waste, { "w" }, columnX(2), 10, true)
  for suit = 1, 4 do place(game.found[suit], { "f", suit }, columnX(3 + suit), 10, true) end
  for c = 1, 7 do place(game.tab[c], { "t", c }, columnX(c), columnY(c)) end
  if drag and drag.moved then
    local pile = Solitaire.Pile(game, drag.place)
    for i = 1, drag.n do put(pile[#pile - drag.n + i], drag.x - drag.dx, drag.y - drag.dy + (i - 1) * UP_STEP, 40 + i) end
  end
  stockCount:SetText(#game.stock > 0 and tostring(#game.stock) or #game.waste > 0 and "Turn over" or "")
end

-- Building ------------------------------------------------------------------------------------

local function savePosition(point, relPoint, x, y)
  if type(OmnyArcadeDB) == "table" then OmnyArcadeDB.solitaireWindow = { point = point, relPoint = relPoint, x = x, y = y } end
end

-- Runs start() at once, or on a second click while a game is under way.
local function ask(button, label, start)
  if game and game.moves > 0 and not Solitaire.Won(game) and not (sureUntil and sureUntil.button == button) then
    sureUntil = { button = button, label = label, at = ns.Game.Now() + SURE_FOR }
    button.label:SetText("Drop this game?")
    return
  end
  if sureUntil then sureUntil.button.label:SetText(sureUntil.label) end
  sureUntil = nil
  start()
end

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeSolitaireWindow", UIParent)
  frame:SetSize(W, H)
  frame:SetFrameStrata("HIGH")
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  frame:Hide()
  local bar = Style.TitleBar(frame, "Darkmoon Solitaire", TITLE_H)
  Style.Movable(frame, bar, savePosition)
  statusText = Style.Text(bar, "GameFontHighlightSmall", C.text)
  statusText:SetPoint("CENTER")
  local close = Style.Button(bar, "X", 18, 18, function() Window.Hide() end)
  close:SetPoint("RIGHT", -4, 0)

  board = CreateFrame("Frame", nil, frame)
  board:SetSize(BOARD_W, BOARD_H)
  board:SetPoint("TOPLEFT", PAD, -TITLE_H - 8)
  Style.Fill(board, { 0.12, 0.23, 0.20, 1 })
  board:EnableMouse(true)
  board:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then press() end end)
  board:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then release() end end)
  local function slot(x, y, suit)
    local s = CreateFrame("Frame", nil, board)
    s:SetSize(CARD_W, CARD_H)
    s:SetPoint("TOPLEFT", x, -y)
    Style.Border(s, { 0.25, 0.42, 0.37, 1 })
    if suit then
      local t = s:CreateTexture(nil, "ARTWORK")
      t:SetSize(40, 40)
      t:SetPoint("CENTER")
      t:SetTexture("Interface\\Icons\\" .. SUIT_ICON[suit])
      t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      t:SetVertexColor(1, 1, 1, 0.3)
    end
  end
  for c = 1, 7 do slot(columnX(c), TAB_Y) end
  slot(columnX(1), 10)
  slot(columnX(2), 10)
  for suit = 1, 4 do slot(columnX(3 + suit), 10, suit) end
  local over = CreateFrame("Frame", nil, board) -- above the stock's cards
  over:SetAllPoints()
  over:SetFrameLevel((board:GetFrameLevel() or 1) + 30)
  stockCount = Style.Text(over, "GameFontHighlightSmall", C.text)
  stockCount:SetPoint("CENTER", over, "TOPLEFT", columnX(1) + CARD_W / 2, -102)
  solved = Style.Text(over, "GameFontNormalHuge", C.accent)
  solved:SetPoint("CENTER", 0, -20)

  buttons = {}
  local y = -TITLE_H - 8 - BOARD_H - 8
  buttons.undo = Style.Button(frame, "Undo", 60, 24, function()
    if finishing or #undo == 0 or not game or Solitaire.Won(game) then return end
    local moves = game.moves
    game = Solitaire.Load(table.remove(undo))
    game.moves = moves + 1 -- taking back is a move too
    store()
    Window.Refresh()
  end)
  buttons.hearth = Style.Button(frame, "Hearthstone", 100, 24, function()
    if act(function() return Solitaire.Hearthstone(game) end, "reveal") then undo = {} end
    Window.Refresh()
  end)
  buttons.finish = Style.PrimaryButton(frame, "Finish", 70, 24, function() finishing = Solitaire.Open(game) end)
  buttons.undo:SetPoint("TOPLEFT", PAD, y)
  buttons.hearth:SetPoint("LEFT", buttons.undo, "RIGHT", 4, 0)
  buttons.finish:SetPoint("LEFT", buttons.hearth, "RIGHT", 4, 0)
  buttons.new = Style.Button(frame, "New deal", 110, 24, function(self) ask(self, "New deal", function() deal() end) end)
  buttons.new:SetPoint("TOPRIGHT", -PAD, y)
  buttons.day = Style.Button(frame, "Deal of the day", 110, 24, function(self)
    ask(self, "Deal of the day", function() deal(ns.Game.Day()) end)
  end)
  buttons.day:SetPoint("RIGHT", buttons.new, "LEFT", -4, 0)
  hintText = Style.Text(frame, "GameFontDisableSmall", C.dim)
  hintText:SetPoint("TOPLEFT", PAD + 2, y - 30)

  frame:SetScript("OnUpdate", function(_, dt) Window.Tick(dt) end)
  local p = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.solitaireWindow
  if type(p) == "table" and p.point then
    frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
  end
end

-- Refresh ----------------------------------------------------------------------------------------

local function refreshStatus()
  local d = db()
  statusText:SetText(string.format("%sMoves %d    Time %s    Home %d/52", d.day and "Deal of the day    " or "", game.moves,
    clockText(d.secs or 0), Solitaire.Home(game)))
end

local function usable(button, on)
  local color = on and C.text or C.faint
  button.label:SetTextColor(color[1], color[2], color[3])
end

function Window.Refresh()
  if not frame or not frame:IsShown() or not game then return end
  layout()
  refreshStatus()
  local won = Solitaire.Won(game)
  usable(buttons.undo, #undo > 0 and not won)
  usable(buttons.hearth, game.hearth > 0 and not won)
  buttons.finish:SetShown(Solitaire.Open(game))
  solved:SetText(won and "SOLVED" or "")
  hintText:SetText(won and "Solved in " .. game.moves .. " moves and " .. clockText(db().secs or 0) .. "."
    or game.hearth > 0 and "Click a card to send it where it fits, or drag it. Stuck? The Hearthstone shuffles what lies face down, once."
    or "Click a card to send it where it fits, or drag it.")
end

function Window.Tick(dt)
  if not game then return end
  if sureUntil and ns.Game.Now() >= sureUntil.at then
    sureUntil.button.label:SetText(sureUntil.label)
    sureUntil = nil
  end
  if drag then
    drag.x, drag.y = mouse()
    if math.abs(drag.x - drag.fromX) + math.abs(drag.y - drag.fromY) > 7 then drag.moved = true end
    if drag.moved then layout() end
  end
  if finishing then
    walk = walk + dt
    if walk > 0.07 then
      walk = 0
      if not act(function() return Solitaire.StepHome(game) end) then finishing = false end
    end
  end
  local d = db()
  if d.counted and not Solitaire.Won(game) then
    local before = math.floor(d.secs or 0)
    d.secs = (d.secs or 0) + dt
    if math.floor(d.secs) ~= before then refreshStatus() end
  end
end

-- Opens the window: how = "day" (the deal of the day), "new", or nil: goes on
-- with the saved game (a new deal when there is none). A game under way is
-- only dropped by the buttons in the window, which ask first.
function Window.Show(how)
  if not frame then build() end
  if not game then
    game, undo = Solitaire.Load(db().game), {}
  end
  frame:Show()
  if not game or Solitaire.Won(game) or (how and game.moves == 0) then
    deal(how == "day" and ns.Game.Day() or nil)
  elseif how then
    ns.App.Print("Your last Solitaire game is still open. Start a new one with the buttons below it.")
  end
  Window.Refresh()
end

function Window.Hide()
  if not frame then return end
  drag = nil
  frame:Hide()
  ns.Tab.Refresh()
end

function Window.IsShown() return frame ~= nil and frame:IsShown() end
