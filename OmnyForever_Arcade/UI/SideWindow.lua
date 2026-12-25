-- Arcade: the small window of the side games (OmnyArcadeSideWindow): a tab for each game, the board, whose move it
-- is and what goes on. It stands beside whatever else is played: a move waits three seconds as a pale stone
-- (Undo, or a click elsewhere), nothing in it ever moves by itself, and in a fight it steps back (Alt holds it).
-- Open, folded to one line, or hidden; hidden never gives a game up. When the other player has moved, the line
-- comes back, outside of a fight.
--   SideWindow.Show(id)    opens it (on that game)       SideWindow.IsOpen()
--   SideWindow.News(g)     something has come from them  SideWindow.Refresh(), SideWindow.Tick() (ten times a second)
--   SideWindow.Restore()   after the login, as it was    SideWindow.Hide(), SideWindow.Fold()
--   SideWindow.Note(g, text)        a short note in the footer of that game
--   SideWindow.Face(parent, size)   a player's icon: face:SetPlayer(name, class)
--   SideWindow.Word(g)              what goes on in it, in two words: text, colour
-- Kept in OmnyArcadeDB.sideView[my name]: { state = "open", "folded" or "hidden", game = id }; the place under sideWindow.
local _, ns = ...

local Style, Art, Resize, Five, Side = ns.Style, ns.Art, ns.Resize, ns.Five, ns.Side
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local SideWindow = {}
ns.SideWindow = SideWindow

local WIDTH, NARROW, WIDE = 250, 230, 420
local TITLE_H, TAB_H, TABS_TOP, BOARD_TOP = 25, 22, 29, 55
local MARGIN, PAD, FOOT_H = 5, 4, 25 -- around the plate, inside it, below it
local PAGE_H = 132 -- what stands there instead of a board
local FADED = 0.35
local NOTE_FOR = 6 -- seconds a short note stays in the footer
local MAX_TABS = 5

local PLATE, HOLE, HOVER = { 0.149, 0.251, 0.486 }, { 0.059, 0.082, 0.133 }, { 0.176, 0.247, 0.400 }
local MINE, THEIRS, THEIR_DOT = { 0.345, 0.761, 0.490 }, { 0.878, 0.478, 0.298 }, { 0.541, 0.239, 0.110 }
local WHITE, GOLD, CHOSEN = { 1, 1, 1 }, { 1, 0.808, 0.325 }, { 0.216, 0.173, 0.322 }

Resize.Window("sideWindow", { label = "Side games", width = WIDTH, height = 312, min = { NARROW, 25 }, max = { WIDE, 2000 },
  at = { point = "TOPLEFT", relPoint = "RIGHT", x = -420, y = 160 } })

local frame, sizer, handle, face, who, state, fold, plate, page, foot, left, right, menu, drain, plus
local tabs, fields, squares, mouse = {}, {}, {}, {}
local chosen -- the id of the game shown
local boardShown -- the board as laid out last: its game and the size of its fields
local hovered
local faded, comeBack = false, false -- comeBack: the line has to come back after the fight
local note -- { id, text, till }

local function S() return ns.App.side end
local function view()
  local me = ns.App.me
  if type(OmnyArcadeDB) ~= "table" or not me then return {} end
  if type(OmnyArcadeDB.sideView) ~= "table" then OmnyArcadeDB.sideView = {} end
  local views = OmnyArcadeDB.sideView
  if type(views[me]) ~= "table" then views[me] = {} end
  return views[me]
end
local function first(name) return Style.Short(name):match("^%S+") or name end
local function color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end
local function tint(tex, c, alpha) tex:SetVertexColor(c[1], c[2], c[3], alpha or 1) end
local function width(fs) return math.ceil(fs:GetStringWidth() or 40) end

local function current() return S() and (chosen and S():Find(chosen) or S().games[1]) end
local function isTicTacToe(g) return Side.Key(g.game) == "tictactoe" end
local function gameName(g) return ns.Games.Get(Side.Key(g.game)).name end

-- Who has which mark in Tic-Tac-Toe: the same on both screens.
local function markOf(seat) return seat == 1 and "X" or "O" end

-- A player's icon: Avatar's when it can draw one, else the class.
function SideWindow.Face(parent, size)
  if ns.Avatar and ns.Avatar.New then return ns.Avatar.New(parent, size) end
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  local icon = f:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 1, -1)
  icon:SetPoint("BOTTOMRIGHT", -1, 1)
  Style.Border(f, C.line)
  function f:SetPlayer(_, class) Style.SetClassIcon(icon, class) end
  return f
end

function SideWindow.Word(g)
  local side = S()
  if g.phase == "i" then
    if g.seat == 2 then return "invites you", C.amber end
    return "invited", C.dim
  elseif g.phase == "o" then return "still plays", C.amber
  elseif g.phase == "d" then return "declined", C.dim
  elseif g.phase == "c" then return "closed", C.dim end
  local result = side:Result(g)
  if result then return result == "win" and "you won" or result == "loss" and "they won" or "draw", result == "win" and C.hp or C.dim end
  if side:MyMove(g) then return "your move", C.hp end
  return "their move", C.dim
end

-- Clicks -------------------------------------------------------------------------------------------------------

local function click(i)
  local g = current()
  if g and S():Click(g.id, i) and ns.App.Setting("sideSounds") and not ns.Game.InCombat() then ns.Game.Sound("card") end
end

local function closeGame(g) S():Close(g.id) end

local function openMenu(tab)
  local g = S():Find(tab.id)
  if not g then return end
  local items = { { heading = first(g.who) .. ", " .. gameName(g) } }
  if S():CanResign(g) then items[#items + 1] = { text = "Resign this board", accent = C.amber, onClick = function() S():Resign(g.id) end } end
  items[#items + 1] = { text = g.phase == "i" and (g.seat == 2 and "Decline" or "Withdraw") or g.phase == "p" and "Close the game" or "Remove",
    accent = C.low, onClick = function() closeGame(g) end }
  menu:Open(tabs[1], items, 190) -- from the left edge, so it never hangs out of the window
end

local function pick(id)
  chosen = id
  view().game = id
  SideWindow.Refresh()
end

-- Building -----------------------------------------------------------------------------------------------------

-- Everything that takes the mouse is known, so clicks can go through all of it in a fight.
local function button(parent)
  local b = CreateFrame("Button", nil, parent)
  mouse[#mouse + 1] = b
  return b
end

local function smallButton(text, x, y, onClick)
  local b = button(handle)
  b:SetSize(18, 20)
  b:SetPoint("RIGHT", x, 0)
  local sign = Style.Text(b, "GameFontHighlight", C.dim)
  sign:SetPoint("CENTER", 0, y)
  sign:SetText(text)
  b:SetScript("OnEnter", function() color(sign, C.text) end)
  b:SetScript("OnLeave", function() color(sign, C.dim) end)
  b:SetScript("OnClick", onClick)
  return b
end

local function picture(parent, name, sub)
  local tex = parent:CreateTexture(nil, "ARTWORK", nil, sub)
  Art.Set(tex, name)
  tex:SetPoint("CENTER")
  return tex
end

local function field(i)
  local b = button(plate)
  b:SetScript("OnClick", function() click(i) end)
  b:SetScript("OnEnter", function()
    hovered = i
    SideWindow.Paint()
  end)
  b:SetScript("OnLeave", function()
    if hovered == i then hovered = nil end
    SideWindow.Paint()
  end)
  b:Hide()
  return b
end

local function buildFields()
  for i = 1, 121 do
    local b = field(i)
    b.stone, b.dot, b.ring = picture(b, "Stone", 1), picture(b, "Stone", 2), picture(b, "StoneRing", 3)
    fields[i] = b
  end
  for i = 1, 9 do
    local b = field(i)
    b.back = Style.Rect(b, HOLE, "BACKGROUND")
    b.back:SetPoint("TOPLEFT", 2, -2)
    b.back:SetPoint("BOTTOMRIGHT", -2, 2)
    b.edge = CreateFrame("Frame", nil, b)
    b.edge:SetPoint("TOPLEFT", 1, -1)
    b.edge:SetPoint("BOTTOMRIGHT", -1, 1)
    b.edge.paint = Style.Border(b.edge, GOLD)
    b.marks = { X = picture(b, "Cross", 1), O = picture(b, "Nought", 1) }
    squares[i] = b
  end
end

local function tabTooltip(self)
  local g = S():Find(self.id)
  if not g or not GameTooltip then return end
  local w, l, d = S():Series(g)
  local series = g.phase == "p" and w + l + d > 0 and string.format("  %d : %d%s", w, l, d > 0 and ", " .. d .. " drawn" or "") or ""
  GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
  GameTooltip:SetText(Style.PlayerName(Style.Short(g.who), g.class), 1, 1, 1)
  GameTooltip:AddLine(gameName(g) .. series, C.text[1], C.text[2], C.text[3])
  GameTooltip:AddLine(S():CanResign(g) and "Right-click: resign or close" or "Right-click: close", C.dim[1], C.dim[2], C.dim[3])
  GameTooltip:Show()
end

local function newTab(i)
  local b = button(frame)
  b:SetHeight(TAB_H)
  b.fill = Style.Fill(b, C.panel)
  b.edge = Style.Border(b, C.line)
  Style.Highlight(b, 0.08)
  b.face = SideWindow.Face(b, 15)
  b.face:SetPoint("LEFT", 3, 0)
  b.name = Style.Text(b, "GameFontHighlightSmall", C.dim)
  b.name:SetPoint("LEFT", b.face, "RIGHT", 5, 0)
  b.name:SetJustifyH("LEFT")
  b.name:SetWordWrap(false)
  b.glyph = b:CreateTexture(nil, "ARTWORK")
  b.glyph:SetSize(8, 8)
  b.dot = Style.Rect(b, MINE, "OVERLAY")
  b.dot:SetSize(6, 6)
  b.dot:SetPoint("RIGHT", -5, 0)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(self, key)
    if GameTooltip then GameTooltip:Hide() end
    if key == "RightButton" then openMenu(self) else pick(self.id) end
  end)
  b:SetScript("OnEnter", tabTooltip)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  tabs[i] = b
end

local function buildTitle()
  handle = Style.TitleBar(frame, "", TITLE_H)
  mouse[#mouse + 1] = handle
  face = SideWindow.Face(handle, 18)
  face:SetPoint("LEFT", 10, 0)
  who = Style.Text(handle, "GameFontHighlightSmall", C.text)
  who:SetPoint("LEFT", face, "RIGHT", 7, 0)
  state = Style.Text(handle, "GameFontHighlightSmall", C.dim)
  state:SetPoint("LEFT", who, "RIGHT", 7, 0)
  smallButton("x", -4, 1, function() SideWindow.Hide() end)
  fold = smallButton("_", -22, 4, function() SideWindow.Fold() end)
  -- A click on the folded line opens it; a drag of it is none.
  handle:SetScript("OnMouseDown", function() handle.x, handle.y = GetCursorPosition() end)
  handle:SetScript("OnMouseUp", function(_, key)
    local x, y = GetCursorPosition()
    local still = handle.x and math.abs(x - handle.x) + math.abs(y - handle.y) < 5
    if still and view().state == "folded" and key == "LeftButton" then SideWindow.Show(handle.game) end
  end)
end

local function buildPlate()
  plate = CreateFrame("Frame", nil, frame)
  plate:SetPoint("TOPLEFT", MARGIN, -BOARD_TOP)
  Style.Fill(plate, PLATE)
  buildFields()
  drain = CreateFrame("Frame", nil, frame)
  drain:SetPoint("TOPLEFT", plate, "BOTTOMLEFT")
  drain:SetSize(1, 2)
  Style.Rect(drain, MINE, "OVERLAY"):SetAllPoints()
  drain:SetScript("OnUpdate", function(self)
    local g = current()
    local share = g and S():DraftLeft(g)
    if share then self:SetWidth(max(1, (plate:GetWidth() or 1) * share)) else self:Hide() end
  end)
  drain:Hide()
end

local function run(b) if b.click then b.click() end end

local function buildPage()
  page = CreateFrame("Frame", nil, frame)
  page:SetPoint("TOPLEFT", MARGIN, -BOARD_TOP)
  Style.Fill(page, C.panel)
  page.title = Style.Text(page, "GameFontHighlight", C.text)
  page.title:SetPoint("TOPLEFT", 10, -11)
  page.title:SetJustifyH("LEFT")
  page.title:SetWordWrap(false)
  page.text = Style.Text(page, "GameFontHighlightSmall", C.dim)
  page.text:SetPoint("TOPLEFT", page.title, "BOTTOMLEFT", 0, -6)
  page.text:SetJustifyH("LEFT")
  page.text:SetSpacing(2)
  page.yes = Style.PrimaryButton(page, "", 100, 24, run)
  page.yes:SetPoint("BOTTOMLEFT", 10, 10)
  page.no = Style.Button(page, "", 80, 24, run)
  mouse[#mouse + 1], mouse[#mouse + 2] = page.yes, page.no
end

local function buildFoot()
  foot = CreateFrame("Frame", nil, frame)
  foot:SetPoint("BOTTOMLEFT", 7, 1)
  foot:SetPoint("BOTTOMRIGHT", -19, 1) -- the grip has the corner
  foot:SetHeight(FOOT_H - 3)
  left = Style.Text(foot, "GameFontHighlightSmall", C.dim)
  left:SetPoint("LEFT")
  right = button(foot)
  right:SetHeight(18)
  right:SetPoint("RIGHT")
  right.label = Style.Text(right, "GameFontHighlightSmall", C.accent)
  right.label:SetPoint("RIGHT")
  right:SetScript("OnEnter", function(self) if self.click then color(self.label, C.text) end end)
  right:SetScript("OnLeave", function(self) color(self.label, self.click and C.accent or C.dim) end)
  right:SetScript("OnClick", run)
end

local fit, layout, open, fade

local function build()
  frame = CreateFrame("Frame", "OmnyArcadeSideWindow", UIParent)
  frame:SetFrameStrata("MEDIUM")
  frame:EnableMouse(true)
  frame:Hide()
  mouse[1] = frame
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  SideWindow.tabs, SideWindow.fields, SideWindow.squares = tabs, fields, squares
  buildTitle()
  for i = 1, MAX_TABS do newTab(i) end
  plus = button(frame)
  plus:SetSize(TAB_H, TAB_H)
  Style.Fill(plus, C.panel)
  Style.Border(plus, C.line)
  Style.Highlight(plus, 0.08)
  local sign = Style.Text(plus, "GameFontHighlightSmall", C.dim)
  sign:SetPoint("CENTER")
  sign:SetText("+")
  plus:SetScript("OnClick", function() ns.App.OpenSide() end)
  buildPlate()
  buildPage()
  buildFoot()
  menu = Style.Menu(frame)
  sizer = Resize.Free(frame, { key = "sideWindow", handle = handle, fit = function(w) return fit(w) end, onResize = function(w)
    layout(w)
    if sizer and sizer:Dragging() then open(current()) end
  end })
  mouse[#mouse + 1] = sizer.grip
  -- Nothing puts the window somewhere else while it is dragged.
  local start, stop = handle:GetScript("OnDragStart"), handle:GetScript("OnDragStop")
  handle:SetScript("OnDragStart", function(...)
    handle.moving = true
    start(...)
  end)
  handle:SetScript("OnDragStop", function(...)
    stop(...)
    handle.moving = false
    fade()
  end)
  handle:SetScript("OnHide", function() if handle.moving then handle:GetScript("OnDragStop")(handle) end end)
end

-- Sizes -------------------------------------------------------------------------------------------------------------

-- The board of g and the size of its fields, nil when a page of words stands there.
local function boardOf(g, w)
  if not g or g.phase ~= "p" then return nil end
  local kind = Five.KINDS[g.game]
  return kind, floor((w - 2 * (MARGIN + PAD) - 2) / kind.w)
end

-- The window's real width and height for a width.
function fit(w)
  if view().state == "folded" then return frame.lineW or 180, TITLE_H end
  local kind, cell = boardOf(current(), w)
  return w, BOARD_TOP + (kind and kind.h * cell + 2 * PAD or PAGE_H) + FOOT_H
end

local function place(list, kind, cell, x)
  for i, b in ipairs(list) do
    local on = kind ~= nil and i <= kind.w * kind.h
    if on then
      b:SetSize(cell, cell)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", x + (i - 1) % kind.w * cell, -PAD - floor((i - 1) / kind.w) * cell)
      if b.stone then
        b.stone:SetSize(cell - 2, cell - 2)
        b.ring:SetSize(cell + 1, cell + 1)
        b.dot:SetSize(floor(cell * 0.36), floor(cell * 0.36))
      else
        for _, mark in pairs(b.marks) do mark:SetSize(floor(cell * 0.9), floor(cell * 0.9)) end
      end
    end
    b:SetShown(on)
  end
end

-- Puts the board, or the page, of the game shown into a window of that width.
function layout(w)
  if view().state == "folded" then return end
  local kind, cell = boardOf(current(), w)
  local inner = w - 2 * MARGIN
  plate:SetShown(kind ~= nil)
  page:SetShown(kind == nil)
  if not kind then
    page:SetSize(inner, PAGE_H)
    page.title:SetWidth(inner - 20)
    page.text:SetWidth(inner - 20)
    page.yes:SetWidth(floor((inner - 26) * 0.5))
    page.no:SetWidth(floor((inner - 26) * 0.5))
    return
  end
  local text = kind.w .. "x" .. kind.h .. " " .. cell .. " " .. w
  if text == boardShown then return end
  boardShown = text
  plate:SetSize(inner, kind.h * cell + 2 * PAD)
  local x, small = floor((inner - kind.w * cell) / 2), kind.w == 3
  place(fields, not small and kind or nil, cell, x)
  place(squares, small and kind or nil, cell, x)
end

-- What it shows -----------------------------------------------------------------------------------------------------

local function paintSquare(b, g, seat, draft, over, isAt, isWon, isLast)
  local mark = draft and markOf(g.seat) or seat ~= 0 and markOf(seat)
  for name, tex in pairs(b.marks) do
    tex:SetShown(name == mark)
    if name == mark then tint(tex, (draft or seat == g.seat) and MINE or THEIRS, draft and 0.5 or 1) end
  end
  tint(b.back, isAt and not mark and HOVER or HOLE)
  local edge = isWon and GOLD or isLast and not over and WHITE
  b.edge:SetShown(edge and true or false)
  if edge then b.edge.paint(edge[1], edge[2], edge[3], isWon and 1 or 0.55) end
end

-- Theirs differ by more than the colour: they have a dark middle.
local function paintField(b, g, seat, draft, over, isAt, isWon, isLast)
  local c = (draft or seat == g.seat) and MINE or seat ~= 0 and THEIRS or isAt and HOVER or HOLE
  tint(b.stone, c, draft and 0.5 or 1)
  b.dot:SetShown(c == THEIRS)
  tint(b.dot, THEIR_DOT)
  local ring = isWon and GOLD or isLast and not (over and g.resigned == nil) and WHITE
  b.ring:SetShown(ring and true or false)
  if ring then tint(b.ring, ring) end
end

-- The board: stones or marks, the draft, the last move, the row that won.
function SideWindow.Paint()
  local g = current()
  if not frame or not g or g.phase ~= "p" or view().state ~= "open" then return end
  local side, won = S(), {}
  local st, over = side:Board(g), side:Result(g)
  local at = hovered and side:MyMove(g) and Five.Landing(st, hovered) or nil
  for _, i in ipairs(st.line or {}) do won[i] = true end
  local list, paint = fields, paintField
  if isTicTacToe(g) then list, paint = squares, paintSquare end
  for i = 1, #st.cells do paint(list[i], g, st.cells[i], g.draft == i, over, at == i, won[i], i == st.last) end
end

local function score(g)
  local w, l, d = S():Series(g)
  return w + l + d > 0 and string.format("%d : %d%s", w, l, d > 0 and "  " .. d .. " drawn" or "") or nil
end

-- What the line to them is like, nil when all is well.
local function trouble(g)
  local line, name = S():State(g), first(g.who)
  if line == "checking" then return "Checking with " .. name .. "..." end
  if line == "waiting" then return ns.Comm.line:State(g.who) == "offline" and name .. " is offline" or "No answer from " .. name end
end

-- What the finished board has brought (a new level says so instead: there is room for one of them), "" when nothing is known of it (any more).
local function gained(g)
  local gain = ns.App.GainOf(S():ResultId(g))
  if not gain then return "" end
  if gain.up then return Style.Colored("   Level " .. gain.level, C.accent) end
  return Style.Colored("   " .. (gain.early and "No XP" or "+" .. gain.xp .. " XP"), C.dim)
end

-- The footer: left text and its colour, right text, and what a click on that does (nil: it is just text).
local function footer(g)
  if g.phase ~= "p" then return "", C.dim, "" end
  local side, silent, small = S(), trouble(g), isTicTacToe(g)
  if note and note.id == g.id and ns.Game.Now() < note.till then return note.text, C.amber, "" end
  if g.draft then
    return side.held and "Sent after the fight" or silent or "Click again to send", C.text, "Undo", function() side:Undo(g.id) end
  end
  if side:Result(g) then
    local w, l, d = side:Series(g)
    local text = Style.Colored(w, MINE) .. " : " .. l .. (d > 0 and Style.Colored("  " .. d .. " drawn", C.dim) or "") .. gained(g)
    if small then return text, C.text, silent and first(g.who) .. " is away" or "Next board..." end
    if side:CanGoOn(g) then return text, C.text, "Play again", function() side:Again(g.id) end end
    return text, C.text, side:State(g) == "checking" and "One moment..." or first(g.who) .. " is away"
  end
  if silent and side:State(g) == "waiting" then return silent, C.dim, score(g) or "" end
  return small and "You are " .. markOf(g.seat) or "You are green", MINE, score(g) or gameName(g)
end

local function paintFooter(g)
  local text, c, more, onClick = footer(g)
  if left.text ~= text or left.c ~= c then
    left.text, left.c = text, c
    left:SetText(text)
    color(left, c)
  end
  local link = onClick ~= nil
  right.click = onClick
  if right.text ~= more or right.link ~= link then
    right.text, right.link = more, link
    right.label:SetText(more)
    right:SetWidth(max(1, width(right.label) + 2))
    color(right.label, link and C.accent or C.dim)
  end
end

-- Pages of words: title, text, a big button (or none) and a small one.
local PAGES = {
  mine = function(_, name)
    return "Waiting for " .. name, name .. " hears of it as soon as you are both online. It waits seven days.", nil, nil, "Withdraw"
  end,
  theirs = function(g, name)
    local words = ns.Setup.Words(g.game)
    return name .. " invites you", gameName(g) .. (words and " (" .. words .. ")" or "") .. ": a move now and then, whenever you like.",
      "Play", function() if not S():Accept(g.id) then ns.App.SideFull() end end, "Decline"
  end,
  o = function(g, name)
    return name .. " still plays with you", "Your side has lost this game of " .. gameName(g) .. ". Go on with what " .. name .. " has?",
      "Go on", function() if not S():Accept(g.id) then ns.App.SideFull() end end, "Drop it"
  end,
  d = function(g, name)
    return name .. " does not play", g.reason == "version" and name .. " needs Omny Arcade " .. Side.NEEDS .. " or later for " .. gameName(g) .. "."
      or g.reason == "dnd" and name .. " does not want to be disturbed now." or "Perhaps another time.", nil, nil, "Remove"
  end,
  c = function(g, name)
    local result = score(g)
    return name .. " has closed the game", gameName(g) .. (result and ", " .. result or "") .. ".",
      "Invite again", function() ns.App.InviteAside(g.who, g.game, g.class) end, "Remove"
  end,
}

local function paintPage(g)
  local title, text, yes, onYes, no = PAGES[g.phase == "i" and (g.seat == 1 and "mine" or "theirs") or g.phase](g, first(g.who))
  page.title:SetText(title)
  page.text:SetText(text)
  page.yes:SetShown(yes ~= nil)
  page.yes.label:SetText(yes or "")
  page.yes.click = onYes
  page.no.label:SetText(no)
  page.no.click = function() closeGame(g) end
  page.no:ClearAllPoints()
  page.no:SetPoint(yes and "BOTTOMRIGHT" or "BOTTOMLEFT", yes and -10 or 10, 10)
end

-- The games that have a tab: mine, and one that waits for an answer (the others are in the sub-tab).
local function tabbed()
  local side, g, list, waiting = S(), current(), {}, nil
  if side:Waits(g) then waiting = g end
  for _, x in ipairs(side.games) do
    if not side:Waits(x) then list[#list + 1] = x else waiting = waiting or x end
  end
  list[#list + 1] = waiting
  return list
end

-- The dot on a tab: green, my move; amber, something else that waits for me.
local function dotOf(g) return S():MyMove(g) and MINE or (S():Waits(g) or g.news) and C.amber or nil end

local FACE, GAP, ENOUGH = 15 + 3, 3, 95 -- ENOUGH: a tab with room for a name
local function paintTab(b, g, on, w, bare, glyph)
  local dot = dotOf(g)
  b:SetWidth(w)
  b.name:SetShown(not bare)
  if not bare then b.name:SetWidth(max(1, w - FACE - 5 - 5 - 8 - 6 - (dot and 10 or 0))) end
  b.glyph:SetShown(glyph)
  b.glyph:ClearAllPoints()
  if bare then b.glyph:SetPoint("LEFT", b.face, "RIGHT", 4, 0) else b.glyph:SetPoint("RIGHT", dot and -16 or -6, 0) end
  b.dot:SetShown(dot ~= nil)
  if dot then tint(b.dot, dot) end
  local edge, ink = on and C.accent or C.line, on and C.text or C.dim
  tint(b.fill, on and CHOSEN or C.panel)
  b.edge(edge[1], edge[2], edge[3], 1)
  color(b.name, ink)
  tint(b.glyph, ink)
end

local function paintTabs(g, w)
  local list, wide, natural = tabbed(), {}, 0
  local room = w - 2 * MARGIN - TAB_H
  for i, b in ipairs(tabs) do
    local x = list[i]
    b:SetShown(x ~= nil)
    if x then
      b.id = x.id
      b.face:SetPlayer(x.who, x.class)
      Art.Set(b.glyph, "Glyph_" .. Side.Key(x.game))
      b.name:SetWidth(0)
      b.name:SetText(first(x.who))
      wide[i] = FACE + 5 + width(b.name) + 1 + 5 + 8 + 6 + (dotOf(x) and 10 or 0)
      natural = natural + wide[i] + GAP
    end
  end
  -- Too many of them: the others show their icon alone, with the game's sign as long as there is room.
  local tight = natural > room
  local small = #list > 4 and 32 or 45
  local rest = room - (#list - 1) * (small + GAP) - GAP -- for the one shown; too little for a name: the title has that
  local at = MARGIN
  for i, x in ipairs(list) do
    local on = x == g
    local bare = tight and (not on or min(wide[i], rest) < ENOUGH and wide[i] > rest)
    local mine = not tight and wide[i] or not on and small or bare and 45 or min(wide[i], rest)
    paintTab(tabs[i], x, on, mine, bare, not bare or on or small > 40)
    tabs[i]:ClearAllPoints()
    tabs[i]:SetPoint("TOPLEFT", at, -TABS_TOP)
    at = at + mine + GAP
  end
  plus:ClearAllPoints()
  plus:SetPoint("TOPLEFT", at, -TABS_TOP)
end

-- The title: the whole name when there is room for it.
local function paintTitle(g, w)
  local text, c = SideWindow.Word(g)
  face:SetPlayer(g.who, g.class)
  state:SetText(text)
  color(state, c)
  who:SetText(Style.PlayerName(Style.Short(g.who), g.class))
  if 35 + width(who) + 7 + width(state) > w - 44 then who:SetText(Style.PlayerName(first(g.who), g.class)) end
end

-- What the folded line is about: who waits for me, else the game shown last. And how many more wait.
local function calling()
  local side, list = S(), {}
  for _, g in ipairs(side.games) do if side:Waits(g) then list[#list + 1] = g end end
  for _, g in ipairs(side:MyMoves()) do list[#list + 1] = g end
  for _, g in ipairs(side.games) do if g.news and not side:Waits(g) and not side:MyMove(g) then list[#list + 1] = g end end
  return list[1] or current(), max(0, #list - 1)
end

local function paintLine()
  local g, more = calling()
  local text, c = SideWindow.Word(g)
  handle.game = g.id
  face:SetPlayer(g.who, g.class)
  who:SetText(Style.PlayerName(first(g.who), g.class))
  state:SetText(text .. (more > 0 and "  +" .. more or ""))
  color(state, c)
  frame.lineW = 35 + width(who) + 7 + width(state) + 28
end

-- In a fight: pale, and clicks go through, unless Alt is held. Not in the middle of a drag: without the mouse the
-- title bar might never hear of its end.
function fade()
  if handle.moving then return end
  local on = ns.App.Setting("sideFade") and ns.Game.InCombat() and not ns.Game.AltHeld()
  if on == faded then return end
  faded = on
  frame:SetAlpha(on and FADED or 1)
  for _, f in ipairs(mouse) do f:EnableMouse(not on) end
  if on then
    hovered = nil
    menu:Close()
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
  end
end

function open(g)
  local w = sizer:Size()
  layout(w)
  paintTitle(g, w)
  paintTabs(g, w)
  if g.phase == "p" then SideWindow.Paint() else paintPage(g) end
  paintFooter(g)
  drain:SetShown(S():DraftLeft(g) ~= nil)
end

function SideWindow.Refresh()
  if not S() then return end
  local v, g = view(), current()
  if not g or (v.state ~= "open" and v.state ~= "folded") then
    if frame then frame:Hide() end
    if not g then
      chosen = nil
      if v.state then v.state = "hidden" end
    end
    return
  end
  if not frame then build() end
  chosen = g.id
  local folded = v.state == "folded"
  if folded then paintLine() end
  for _, f in ipairs({ plus, foot, fold, sizer.grip }) do f:SetShown(not folded) end
  if folded then
    for _, list in ipairs({ tabs, { plate, page, drain } }) do for _, f in ipairs(list) do f:Hide() end end
  end
  frame:Show()
  -- Another height, or the line: not while it is being dragged.
  local shape = folded and "line " .. frame.lineW or g.phase == "p" and g.game or "page"
  if shape ~= frame.shape and not handle.moving and not sizer:Dragging() then
    frame.shape = shape
    sizer:Refresh()
  end
  if not folded then open(g) end
  fade()
end

function SideWindow.Tick()
  if comeBack and not ns.Game.InCombat() then
    comeBack = false
    if view().state ~= "open" then
      view().state = "folded"
      SideWindow.Refresh()
    end
  end
  if not frame or not frame:IsShown() then return end
  fade()
  local g = current()
  if not g or view().state ~= "open" then return end
  paintFooter(g)
  if g.news and not faded then
    S():Seen(g.id)
    SideWindow.Refresh()
  end
end

function SideWindow.News(g)
  if view().state == "open" or not S():Find(g.id) then return end
  comeBack = true
  SideWindow.Tick()
end

function SideWindow.Note(g, text) note = { id = g.id, text = text, till = ns.Game.Now() + NOTE_FOR } end

function SideWindow.Show(id)
  if not S() then return end
  if id and S():Find(id) then chosen = id end
  view().state, view().game, comeBack = "open", chosen, false
  SideWindow.Refresh()
end

function SideWindow.Fold()
  view().state = "folded"
  SideWindow.Refresh()
end

function SideWindow.Hide()
  view().state, comeBack = "hidden", false
  for _, g in ipairs(S() and S().games or {}) do g.news = nil end
  SideWindow.Refresh()
end

function SideWindow.IsOpen() return frame ~= nil and frame:IsShown() and view().state == "open" end

function SideWindow.Restore()
  chosen = view().game
  SideWindow.Refresh()
end
