-- Arcade: the table of Crazy Murlocs (Core/Murlocs.lua): the others sit around it with their cards' backs, in
-- the middle the stock, the pile and the colour that counts, below my hand. It changes nothing in the
-- game: a click on a card, the stock or a colour goes to the window (opts). Cards glide to where they belong.
--
--   local t = MurlocTable.New(parent, opts)   opts: card(id), stock(), pick(n) (a colour or a player), call(): clicks
--   t:SetGame(tables, m)       the round (nil: none);  t:Resize(w, h)
--   t:Layout(still)            after anything changed; still: nothing glides
--   t:Relevel()                after the window was raised; returns the table's level (its cards stay below + TOP)
--   t:Pick(id)                 the chooser for a card with a choice (Cards.Choice), nil: away with it
--   t:Call(state, bright)      the murloc in the middle to call Mrgl!: "can", large with "must", nil: none
--   t.myTurn, t.jump           whether I may move; the card I may play out of turn
--   t:Clock()                  the bars of the time left;  t:Say(text) the line above my hand
-- Whoever only watches (m.me is nil) sees everybody around the table and no hand.
local _, ns = ...

local Style, Art, Cards, Murlocs, Places, Card = ns.Style, ns.Art, ns.MurlocCards, ns.Murlocs, ns.Places, ns.MurlocCard
local Gradient = ns.Poster.Gradient
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local MurlocTable = { TOP = 700 }
MurlocTable.__index = MurlocTable
ns.MurlocTable = MurlocTable

local CW, CH = Card.W, Card.H
local GLIDE = 0.25 -- seconds
local LIFT, PICKED = 8, 22 -- a card that may be played stands higher, the one a colour is picked for more
local MINI_W, MINI_H, MINIS = 24, 34, 14 -- the backs at a seat; so many at most
local SEAT_H, SEATS = 74, 5
-- Frame levels above the table's own. The hand takes two for each card.
local PILE, SEAT, STOCK, HAND, FLY, PICK = 10, 4, 10, 30, 300, 660
local PANEL, PANEL_ON, EDGE = { 0.102, 0.122, 0.169 }, { 0.165, 0.137, 0.251 }, { 0.176, 0.204, 0.263 }
local FELT = { { 0.078, 0.094, 0.141 }, { 0.090, 0.110, 0.161 } }
local GOLD, RED, GREEN, WHITE = { 1, 0.878, 0.392 }, { 0.941, 0.439, 0.373 }, { 0.471, 0.875, 0.663 }, { 1, 1, 1 }
MurlocTable.GOLD, MurlocTable.RED = GOLD, RED

local function clamp(v, low, high) return max(low, min(high, v)) end
local function round(n) return floor(n + 0.5) end

-- Measures ------------------------------------------------------------------------------------

-- Where everything lies on a table of w x h with so many others around: seats[i] = { x, y } clockwise from my left
-- (sw wide), the hand (hs: its scale, handY), the piles (ps, stockX, pileX, pileY).
function MurlocTable.Measure(w, h, others)
  local g = { w = w, h = h, hs = clamp((h - 180) / 300, 0.78, 1.3), sw = round(clamp(w / 5.2, 116, 190)), seats = {} }
  g.handY = round(h - 12 - CH * g.hs)
  local left, right, top, side = 10, w - g.sw - 10, 10, others > 3 and 140 or 128
  local function middle(share) return round(w * share - g.sw / 2) end
  local at = ({ { { middle(0.5), top } }, { { middle(0.26), top }, { middle(0.74), top } }, { { left, side }, { middle(0.5), top }, { right, side } },
    { { left, side }, { middle(0.32), top }, { middle(0.68), top }, { right, side } },
    { { left, side }, { middle(0.32), top }, { middle(0.68), top }, { right, side }, { middle(0.5), h - SEAT_H - 14 } } })[others] or {}
  for i, place in ipairs(at) do g.seats[i] = { x = place[1], y = place[2] } end
  local from, to = 90, g.handY - 42
  g.midY = round((from + to) / 2)
  g.ps = clamp((to - from - 40) / CH, 0.55, 1.15)
  if others > 2 then g.ps = min(g.ps, (w / 2 - g.sw - 104) / CW) end
  g.pileX, g.stockX, g.pileY = round(w / 2 + 8), round(w / 2 - 8 - CW * g.ps), round(g.midY - CH * g.ps / 2)
  g.chipX = round(g.pileX + CW * g.ps + 38)
  g.eventsY = others > 2 and side + SEAT_H + 10 or g.midY - 24
  g.eventsW = max(116, g.stockX - 110)
  return g
end

-- Building ------------------------------------------------------------------------------------------

local function newMini(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(MINI_W, MINI_H)
  f.edge = Style.Fill(f, { 0.498, 0.863, 0.776 })
  f.sky = Style.Rect(f, WHITE, "BORDER")
  f.sky:SetPoint("TOPLEFT", 1, -1)
  f.sky:SetPoint("BOTTOMRIGHT", -1, 1)
  f.murloc = f:CreateTexture(nil, "ARTWORK")
  Art.Set(f.murloc, "Card_murloc")
  f.murloc:SetSize(20, 19)
  f.murloc:SetPoint("CENTER")
  f.text = Style.Text(f, "GameFontHighlightSmall", WHITE)
  f.text:SetPoint("CENTER")
  return f
end

-- A mini as a back, or open: its colour and what counts.
local SHORT = { skip = "S", back = "F", two = "+2", wild = "P", four = "+4" }
local function dressMini(f, id)
  local card = id and Cards.ALL[id]
  local school = card and (Art.SCHOOL[card.s] or { { 0.106, 0.071, 0.188 }, { 0.365, 0.169, 0.576 } })
  if card then Gradient(f.sky, school[2], school[1]) else Gradient(f.sky, { 0.110, 0.416, 0.424 }, { 0.071, 0.247, 0.322 }) end
  f.murloc:SetShown(not card)
  f.text:SetText(card and tostring(card.r or SHORT[card.k]) or "")
end

local function newSeat(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(SEAT_H)
  f.fill, f.border = Style.Fill(f, PANEL), Style.Border(f, EDGE)
  f.name = Style.Text(f, "GameFontHighlight", C.text)
  f.name:SetPoint("TOPLEFT", 10, -8)
  f.name:SetJustifyH("LEFT")
  f.name:SetWordWrap(false)
  f.count = Style.Text(f, "GameFontNormalLarge", C.text)
  f.count:SetPoint("TOPRIGHT", -9, -6)
  f.sub = Style.Text(f, "GameFontHighlightSmall", C.dim)
  f.sub:SetPoint("BOTTOMRIGHT", -9, 12)
  f.sub:SetJustifyH("RIGHT")
  f.bar = Style.Rect(f, C.accent, "ARTWORK")
  f.bar:SetPoint("BOTTOMLEFT", 1, 1)
  f.bar:SetHeight(3)
  f.minis = {}
  local bubble = CreateFrame("Frame", nil, f)
  bubble:SetSize(50, 20)
  bubble:SetPoint("BOTTOMRIGHT", -6, -10)
  Style.Fill(bubble, GOLD)
  bubble.text = Style.Text(bubble, "GameFontHighlight", { 0.125, 0.078, 0 })
  bubble.text:SetShadowOffset(0, 0)
  bubble.text:SetPoint("CENTER")
  bubble.text:SetText("Mrgl!")
  f.bubble = bubble
  return f
end

local function newChooser(self, onPick)
  local f = CreateFrame("Frame", nil, self.frame)
  f:EnableMouse(true)
  Style.Fill(f, { 0.047, 0.055, 0.078, 0.96 })
  f.buttons = {}
  for s = 1, #Cards.COLORS do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(104, 108)
    Style.Fill(b, { 0.039, 0.027, 0.086 })
    local sky = Style.Rect(b, WHITE, "BORDER")
    sky:SetPoint("TOPLEFT", 1, -1)
    sky:SetPoint("BOTTOMRIGHT", -1, 1)
    b.sky, b.sign = sky, b:CreateTexture(nil, "ARTWORK")
    b.sign:SetPoint("TOP", 0, -12)
    b.label = Style.Text(b, "GameFontHighlight", WHITE)
    b.label:SetPoint("TOP", 0, -62)
    b.label:SetWidth(98)
    b.label:SetWordWrap(false)
    b.hold = Style.Text(b, "GameFontHighlightSmall", WHITE)
    b.hold:SetPoint("TOP", 0, -82)
    Style.Highlight(b, 0.3)
    b:SetScript("OnClick", function() onPick(b.pick) end)
    f.buttons[s] = b
  end
  f:Hide()
  return f
end

-- The murloc in the middle: a click calls.
local CALL = { can = { 84, 86, 3 }, must = { 124, 122, 4 } } -- width, height, zoom of the murloc
local function newCall(self, onClick)
  local f = CreateFrame("Button", nil, self.frame)
  f.edge = Style.Fill(f, GOLD)
  local sky = Style.Rect(f, WHITE, "BORDER")
  sky:SetPoint("TOPLEFT", 3, -3)
  sky:SetPoint("BOTTOMRIGHT", -3, 3)
  Gradient(sky, { 0.110, 0.416, 0.424 }, { 0.071, 0.247, 0.322 })
  f.murloc = f:CreateTexture(nil, "ARTWORK")
  Art.Set(f.murloc, "Card_murloc")
  f.murloc:SetPoint("TOP", 0, -7)
  f.label = Style.Text(f, "GameFontNormalLarge", GOLD)
  f.label:SetPoint("BOTTOM", 0, 7)
  f.label:SetText("Mrgl!")
  Style.Highlight(f, 0.2)
  f:SetScript("OnClick", onClick)
  f:Hide()
  return f
end

local function newStock(self, onClick)
  local f = Card.New(self.frame)
  f:Dress(nil)
  f.under = {}
  for i = 1, 3 do -- the edges of the cards below
    local under = CreateFrame("Frame", nil, self.frame)
    Style.Fill(under, { 0.039, 0.027, 0.086 })
    local fill = Style.Rect(under, { 0.080, 0.290, 0.350 }, "BORDER")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    f.under[i] = under
  end
  f:SetScript("OnClick", onClick)
  return f
end

function MurlocTable.New(parent, opts)
  local frame = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = frame, level = frame:GetFrameLevel() or 1, opts = opts, free = {}, on = {}, at = {}, seats = {}, ways = {}, moving = {},
    g = MurlocTable.Measure(878, 570, 3) }, MurlocTable)
  self.felt = Style.Fill(frame, WHITE)
  for i = 1, SEATS do self.seats[i] = newSeat(frame) end
  self.stock = newStock(self, function() opts.stock() end)
  self.stock:SetScript("OnEnter", function(f) self:_tip(f, "ANCHOR_LEFT", "The stock", "Draw a card. If it fits you may play it at once.") end)
  self.stock:SetScript("OnLeave", function() GameTooltip:Hide() end)
  for i = 1, 8 do
    self.ways[i] = frame:CreateTexture(nil, "ARTWORK")
    self.ways[i]:SetSize(8, 11)
    self.ways[i]:SetVertexColor(0.765, 0.796, 0.859, 0.8)
  end
  self.left = Style.Text(frame, "GameFontNormalLarge", C.text)
  self.leftSub = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  self.leftSub:SetText("to draw")
  local chip = CreateFrame("Frame", nil, frame)
  chip:SetSize(44, 44)
  Style.Fill(chip, { 0.039, 0.027, 0.086 })
  chip.sky = Style.Rect(chip, WHITE, "BORDER")
  chip.sky:SetPoint("TOPLEFT", 1, -1)
  chip.sky:SetPoint("BOTTOMRIGHT", -1, 1)
  chip.sign = chip:CreateTexture(nil, "ARTWORK")
  chip.sign:SetSize(33, 33)
  chip.sign:SetPoint("CENTER")
  self.chip = chip
  self.color = Style.Text(frame, "GameFontHighlight", C.text)
  self.pending = Style.Text(frame, "GameFontNormalLarge", RED)
  self.events = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  self.events:SetJustifyH("LEFT")
  self.events:SetSpacing(2)
  -- Above my hand, over a card that glides by.
  self.over = CreateFrame("Frame", nil, frame)
  self.over:SetAllPoints()
  self.todo = Style.Text(self.over, "GameFontHighlight", C.text)
  self.track, self.bar = Style.Rect(self.over, { 0.149, 0.176, 0.231 }, "BORDER"), Style.Rect(self.over, GREEN, "ARTWORK")
  self.track:SetHeight(3)
  self.bar:SetHeight(3)
  self.chooser = newChooser(self, opts.pick)
  self.call = newCall(self, function() opts.call() end)
  return self
end

function MurlocTable:Relevel()
  self.level = self.frame:GetFrameLevel() or self.level
  for _, seat in ipairs(self.seats) do
    seat:SetFrameLevel(self.level + SEAT)
    for i, mini in ipairs(seat.minis) do mini:SetFrameLevel(self.level + SEAT + i) end
    seat.bubble:SetFrameLevel(self.level + SEAT + MINIS + 2)
  end
  self.stock:SetFrameLevel(self.level + STOCK + 4)
  for i, under in ipairs(self.stock.under) do under:SetFrameLevel(self.level + STOCK + i - 1) end
  self.over:SetFrameLevel(self.level + PICK - 10)
  self.chooser:SetFrameLevel(self.level + PICK)
  for _, b in ipairs(self.chooser.buttons) do b:SetFrameLevel(self.level + PICK + 2) end
  self.call:SetFrameLevel(self.level + PICK + 10)
  for _, f in pairs(self.on) do if f.depth then f:SetFrameLevel(self.level + f.depth) end end
  return self.level
end

-- Which seat sits where: 1, 2, ... clockwise from my left; 0 is me.
function MurlocTable:_around(seat)
  local me = self.m.me
  return me and (seat - me) % #self.m.names or seat
end

function MurlocTable:SetGame(tables, m)
  self:Call(nil)
  self.tables, self.m, self.picking, self.no = tables, m, nil, nil
  self:Resize(self.g.w, self.g.h)
end

function MurlocTable:Resize(w, h)
  local n = self.m and #self.m.names - (self.m.me and 1 or 0) or 3
  local g = MurlocTable.Measure(w, h, n)
  self.g = g
  self.frame:SetSize(w, h)
  for i, seat in ipairs(self.seats) do
    local place = g.seats[i]
    seat:SetShown(place ~= nil)
    if place then
      seat:ClearAllPoints()
      seat:SetPoint("TOPLEFT", place.x, -place.y)
      seat:SetWidth(g.sw)
      seat.name:SetWidth(g.sw - 48)
    end
  end
  local function put(region, point, x, y)
    region:ClearAllPoints()
    region:SetPoint(point, self.frame, "TOPLEFT", x, -y)
  end
  local pw, ph = CW * g.ps, CH * g.ps
  self.stock:SetScale(g.ps)
  put(self.stock, "TOPLEFT", g.stockX / g.ps, g.pileY / g.ps)
  for i, under in ipairs(self.stock.under) do
    under:SetSize(pw, ph)
    put(under, "TOPLEFT", g.stockX - (4 - i) * 2, g.pileY - (4 - i) * 2)
  end
  for i = 1, 4 do
    put(self.ways[i], "CENTER", w / 2 + (i - 2.5) * 30, g.pileY - 13)
    put(self.ways[i + 4], "CENTER", w / 2 + (i - 2.5) * 30, g.pileY + ph + 14)
  end
  put(self.left, "TOPRIGHT", g.stockX - 18, g.midY - 16)
  put(self.leftSub, "TOPRIGHT", g.stockX - 18, g.midY + 4)
  put(self.chip, "TOPLEFT", g.chipX, g.midY - 40)
  put(self.color, "TOPLEFT", g.chipX, g.midY + 12)
  put(self.pending, "TOPLEFT", g.chipX, g.midY + 30)
  put(self.events, "TOPLEFT", 14, g.eventsY)
  self.events:SetWidth(g.eventsW)
  self.todo:ClearAllPoints()
  self.todo:SetPoint("CENTER", self.frame, "TOPLEFT", w / 2, -(g.handY - 28))
  put(self.track, "TOPLEFT", round(w / 4), g.handY - 15)
  put(self.bar, "TOPLEFT", round(w / 4), g.handY - 15)
  self.track:SetWidth(round(w / 2))
  self.chooser:ClearAllPoints()
  self.chooser:SetPoint("TOP", self.frame, "TOPLEFT", w / 2, -(g.pileY - 14))
  self.chooser:SetSize(min(500, w - 20), max(120, ph + 28))
  self:_placeCall()
  self:Layout(true)
end

-- Cards on their way -----------------------------------------------------------------------------------

local function show(f, x, y, s)
  f.x, f.y, f.s = x, y, s
  f:SetScale(s)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", f:GetParent(), "TOPLEFT", x / s, -y / s)
end

local function settle(self, f)
  self.moving[f] = nil
  if f.leaves then return self:_drop(f) end
  f:SetFrameLevel(self.level + f.depth)
end

function MurlocTable:_drop(f)
  self.moving[f], self.on[f.key], f.leaves, f.lifted = nil, nil, nil, nil
  f:Glow(nil)
  f:Hide()
  self.free[#self.free + 1] = f
end

local function glide(self, dt)
  for f, way in pairs(self.moving) do
    way.t = way.t + dt / GLIDE
    if way.t >= 1 then
      show(f, way.x, way.y, way.s)
      settle(self, f)
    else
      local left = (1 - way.t) * (1 - way.t)
      show(f, way.x + (way.fx - way.x) * left, way.y + (way.fy - way.y) * left, way.s + (way.fs - way.s) * left)
    end
  end
  if not next(self.moving) then self.frame:SetScript("OnUpdate", nil) end
end

-- Sends a card there (depth: its frame level once it lies there).
local function send(self, f, x, y, s, depth, still)
  f.depth = depth
  local way = self.moving[f]
  if still or (not way and f.x == x and f.y == y and f.s == s) then
    show(f, x, y, s)
    return settle(self, f)
  end
  if way and way.x == x and way.y == y and way.s == s then return end
  self.moving[f] = { fx = f.x, fy = f.y, fs = f.s, x = x, y = y, s = s, t = 0 }
  f:SetFrameLevel(self.level + (f.lifted and depth or FLY + depth))
  self.frame:SetScript("OnUpdate", function(_, dt) glide(self, dt) end)
end

-- The frame of a card (key: its number, or a name for a back), at first where from() says.
local function frameOf(self, key, id, from)
  local f = self.on[key]
  if f then return f end
  f = table.remove(self.free)
  if not f then
    f = Card.New(self.frame)
    f:SetScript("OnClick", function() if f.mine then self.opts.card(f.id) end end)
    f:SetScript("OnEnter", function() if f.mine then self:_hover(f, true) end end)
    f:SetScript("OnLeave", function() if self.hovered == f.id then self:_hover(f, false) end end)
  end
  self.on[key], f.key, f.mine, f.leaves, f.lifted = f, key, false, nil, nil
  f:Dress(id)
  local x, y, s = from()
  show(f, x, y, s)
  f:Show()
  return f
end

-- The place a card comes from: "stock", "pile" or a seat.
function MurlocTable:_place(at)
  local g = self.g
  if at == "stock" then return g.stockX, g.pileY, g.ps end
  local seat = type(at) == "number" and g.seats[self:_around(at)]
  if seat then return seat.x + 40, seat.y + 32, MINI_W / CW end
  if type(at) == "number" then return round(g.w / 2 - CW * g.hs / 2), g.handY, g.hs end
  return g.pileX, g.pileY, g.ps
end

-- Laying out ---------------------------------------------------------------------------------------------

local SWAP, ROUND = " You swap hands with a player of your choice.", " Everybody passes the hand on to the next player."
local TEXT = {
  n = "Fits on its colour and on every other %s.",
  skip = "The next player misses a turn.",
  back = "Play runs the other way. With two players the other one misses a turn.",
  two = "The next player draws two cards and misses the turn.",
  wild = "Fits on everything. You pick the colour.",
  four = "Fits on everything. You pick the colour, and the next player draws four cards and misses the turn.",
}

function MurlocTable:_tip(owner, anchor, title, text, note)
  GameTooltip:SetOwner(owner, anchor)
  GameTooltip:AddLine(title, 1, 1, 1)
  GameTooltip:AddLine(text, C.text[1], C.text[2], C.text[3], true)
  if note then GameTooltip:AddLine(note, C.dim[1], C.dim[2], C.dim[3], true) end
  GameTooltip:Show()
end

function MurlocTable:_hover(f, on)
  self.hovered = on and f.id or nil
  f:Glow(on and f.can and WHITE or f.picked and WHITE or f.id == self.jump and GOLD or nil)
  if on then
    local card = Cards.ALL[f.id]
    local swap = self.m.set.swap
    local more = self.m.set.stack > 0 and (card.k == "two" or card.k == "four") and " Unless they answer with a draw card."
      or swap > 0 and card.r == 7 and SWAP or swap == 2 and card.r == 1 and ROUND or ""
    local note = self.jump == f.id and "The same card as on the pile: play it now, out of turn." or self.myTurn and not f.can and "Does not fit now." or nil
    -- Below the card, so the line above my hand stays readable.
    self:_tip(f, "ANCHOR_BOTTOM", Cards.Name(f.id), string.format(TEXT[card.k], card.r or "") .. more, note)
  else GameTooltip:Hide() end
  self:_hand(false)
end

-- Whether I may move now, and the card I may play out of turn.
function MurlocTable:_mine()
  local t, m = self.tables, self.m
  if m.me == nil or t:Match() ~= m or not t:Playing() or m.away or t:Countdown() > 0 or m.st.owes > 0 then return false, nil end
  return Cards.Due(m.st) == m.me, Murlocs.CanJump(t, m)
end

function MurlocTable:_held(id)
  for _, held in ipairs(self.m.st.hands[self.m.me]) do if held == id then return true end end
  return false
end

function MurlocTable:_hand(still)
  local g, m, st = self.g, self.m, self.m.st
  local hand, can = Cards.Sorted(st.hands[m.me]), {}
  if self.myTurn then for _, id in ipairs(Cards.Playable(st)) do can[id] = true end elseif self.jump then can[self.jump] = true end
  local cw = CW * g.hs
  local step = #hand > 1 and min(cw + 6, (g.w - 36 - cw) / (#hand - 1)) or 0
  local x = (g.w - cw - step * (#hand - 1)) / 2
  for i, id in ipairs(hand) do
    local f = frameOf(self, id, id, function() return self:_place(self.at[id] or "stock") end)
    f.stamp, f.mine, f.can, f.picked = self.stamp, true, can[id] == true, id == self.picking
    f:EnableMouse(true)
    f:Dress(id, self.myTurn and not can[id])
    local up = f.picked and PICKED or (can[id] and LIFT or 0) + (self.hovered == id and LIFT or 0)
    f:SetHitRectInsets(0, 0, 0, -up / g.hs) -- the mouse stays on a card that rises
    if self.hovered ~= id then f:Glow(f.picked and WHITE or id == self.jump and GOLD or nil) end
    send(self, f, round(x + (i - 1) * step), g.handY - up, g.hs, HAND + 2 * i, still)
    f.lifted = true -- from now on it moves within its row
  end
end

function MurlocTable:_seat(seat, cell)
  local m, st = self.m, self.m.st
  local hand, color, on = st.hands[seat], Places.ColorOf(m, seat), Cards.Due(st) == seat and not m.over
  local away = st.quit[seat]
  cell.name:SetText(Places.Name(self.tables, seat))
  local ink = away and C.faint or color
  cell.name:SetTextColor(ink[1], ink[2], ink[3])
  cell.count:SetText(away and "" or tostring(#hand))
  ink = #hand <= 2 and RED or C.text
  cell.count:SetTextColor(ink[1], ink[2], ink[3])
  ink = on and PANEL_ON or PANEL
  cell.fill:SetVertexColor(ink[1], ink[2], ink[3], 1)
  ink = on and C.accent or EDGE
  cell.border(ink[1], ink[2], ink[3], 1)
  local sub = away and "left the round" or st.kept[seat] and Style.Colored("not here", C.amber) or m.set.points > 0 and st.points[seat] .. " pts" or ""
  cell.sub:SetText(sub)
  cell.bubble:SetShown(st.called[seat] and #hand == 1)
  local n, open = min(#hand, MINIS), st.over and Cards.Sorted(hand)
  local step = n > 1 and min(13, (self.g.sw - (sub == "" and 20 or 70) - MINI_W) / (n - 1)) or 0
  for i = 1, max(n, #cell.minis) do
    local mini = cell.minis[i]
    if not mini then
      mini = newMini(cell)
      mini:SetFrameLevel(self.level + SEAT + i)
      cell.minis[i] = mini
    end
    mini:SetShown(i <= n)
    if i <= n then
      mini:ClearAllPoints()
      mini:SetPoint("TOPLEFT", 10 + round((i - 1) * step), -31)
      dressMini(mini, open and open[i] or nil)
    end
  end
end

-- What happened last, in as many lines as there is room for.
local function first(name) return #name:match("^%S*") > 2 and not name:find("^Dummy") and name:match("^%S*") or name end
function MurlocTable:_words(e)
  local you = e.seat == self.m.me
  local who = e.seat > 0 and Style.Colored(first(Places.Name(self.tables, e.seat)), Places.ColorOf(self.m, e.seat)) or ""
  local s, es = you and "" or "s", you and "" or "es"
  local cards = Style.Colored(e.n .. (e.n == 1 and " card" or " cards"), RED)
  if e.what == "play" or e.what == "jump" then
    return who .. (e.what == "jump" and " jump" .. s .. " in with " or " play" .. s .. " ") .. Cards.Name(e.card) .. (Cards.IsWild(e.card) and ", now " .. Cards.COLORS[e.color] or "") .. "."
  elseif e.what == "draw" then return who .. " draw" .. s .. (e.n > 1 and " " .. cards .. "." or e.n == 1 and " a card." or " nothing: no cards left.")
  elseif e.what == "swap" then return who .. " swap" .. s .. " hands with " .. (e.n == self.m.me and "you" or Style.Colored(first(Places.Name(self.tables, e.n)), Places.ColorOf(self.m, e.n))) .. "."
  elseif e.what == "round" then return "All hands go on to the next player."
  elseif e.what == "hit" then return who .. " take" .. s .. " " .. cards .. " and miss" .. es .. " the turn."
  elseif e.what == "skipped" then return who .. " miss" .. es .. " the turn."
  elseif e.what == "call" then return who .. " call" .. s .. " " .. Style.Colored("Mrgl!", GOLD)
  elseif e.what == "forgot" then return who .. " forgot to call Mrgl: " .. cards .. "."
  elseif e.what == "quit" then return who .. " left the round."
  end
  return "The played cards are shuffled."
end

function MurlocTable:_events()
  local events, g = self.m.st.events, self.g
  local room = (self.m.me and g.handY - 40 or g.h - 8) - g.eventsY
  for n = min(3, #events), 1, -1 do
    local lines = {}
    for i = #events - n + 1, #events do
      local text = self:_words(events[i])
      lines[#lines + 1] = i == #events and Style.Colored(text:gsub("|r", "|r|c" .. Style.Hex(C.text)), C.text) or text
    end
    self.events:SetText(table.concat(lines, "\n"))
    if (self.events:GetStringHeight() or 0) <= room then return end
  end
  if #events == 0 then self.events:SetText("") end
end

function MurlocTable:_middle()
  local st = self.m.st
  local school = Art.SCHOOL[st.color]
  self.stock:SetShown(#st.stock > 0)
  for i, under in ipairs(self.stock.under) do under:SetShown(#st.stock > 4 - i) end
  self.stock:Glow(self.myTurn and st.drawn == 0 and #Cards.Playable(st) == 0 and GOLD or nil)
  self.left:SetText(tostring(#st.stock))
  Gradient(self.chip.sky, school[2], school[1])
  Art.Set(self.chip.sign, school[4])
  self.color:SetText(Cards.COLORS[st.color])
  self.pending:SetText(st.pending > 0 and "+" .. st.pending or "")
  Gradient(self.felt, { FELT[2][1] * 0.8 + school[2][1] * 0.2, FELT[2][2] * 0.8 + school[2][2] * 0.2, FELT[2][3] * 0.8 + school[2][3] * 0.2 }, FELT[1])
  local art = Art.TEXTURE.Card_way
  for i, way in ipairs(self.ways) do -- the upper ones run clockwise to the right
    Art.Set(way, "Card_way")
    if (i <= 4) ~= (st.dir > 0) then way:SetTexCoord(art.right, art.left, art.top, art.bottom) end
  end
end

local PILE_X, PILE_Y = { 0, 9, 18 }, { 0, -3, 3 }
function MurlocTable:_pile(still)
  local g, pile = self.g, self.m.st.pile
  for k = min(3, #pile), 1, -1 do
    local id = pile[#pile - k + 1]
    local f = frameOf(self, id, id, function() return self:_place(self.at[id] or "pile") end)
    f.stamp, f.mine, f.can, f.picked, f.lifted = self.stamp, false, false, false, self.at[id] == "pile"
    f:EnableMouse(false)
    f:SetHitRectInsets(0, 0, 0, 0)
    f:Dress(id, false)
    f:Glow(nil)
    send(self, f, g.pileX + PILE_X[k], g.pileY + PILE_Y[k], g.ps, PILE + 2 * (4 - k), still)
  end
end

-- Where every card lies now, so the next layout knows where it came from; what others drew flies to them.
function MurlocTable:_remember(still)
  local st, at, drawn = self.m.st, {}, 0
  for _, id in ipairs(st.stock) do at[id] = "stock" end
  for _, id in ipairs(st.pile) do at[id] = "pile" end
  for seat, hand in ipairs(st.hands) do
    for _, id in ipairs(hand) do
      at[id] = seat
      if not still and seat ~= self.m.me and self.at[id] == "stock" and drawn < 6 then
        drawn = drawn + 1
        local key = "back" .. id
        local f = frameOf(self, key, nil, function() return self:_place("stock") end)
        f.stamp, f.leaves = self.stamp, true
        f:EnableMouse(false)
        local x, y, s = self:_place(seat)
        send(self, f, x + 4 * drawn, y, s, 2 * drawn, false)
      end
    end
  end
  self.at = at
end

function MurlocTable:Layout(still)
  local m = self.m
  if not m then return end
  local st = m.st
  self.level, self.stamp = self.frame:GetFrameLevel() or self.level, (self.stamp or 0) + 1
  if self.no ~= st.no then still, self.no, self.at, self.hovered = true, st.no, {}, nil end -- a new hand
  self.myTurn, self.jump = self:_mine()
  if self.hovered and not self:_held(self.hovered) then -- played: the mouse may never "leave" it
    self.hovered = nil
    GameTooltip:Hide()
  end
  if self.picking and (not (self.myTurn or self.jump == self.picking) or not self:_held(self.picking)) then self.picking = nil end
  for seat = 1, #m.names do
    local at = self:_around(seat)
    if at > 0 then self:_seat(seat, self.seats[at]) end
  end
  self:_middle()
  self:_pile(still)
  if m.me then self:_hand(still) end
  self:_remember(still)
  for _, f in pairs(self.on) do
    if f.stamp ~= self.stamp and not f.leaves then self:_drop(f) end
  end
  self:_events()
  self.chooser:SetShown(self.picking ~= nil)
  self.track:SetShown(self.myTurn)
  self.bar:SetShown(self.myTurn)
  self:Clock()
end

function MurlocTable:Pick(id)
  self.picking = id
  if id then self:_choices(id) end
  self:Layout()
end

-- What there is to choose from: a colour, or whose hand to take.
function MurlocTable:_choices(id)
  local st, me, list = self.m.st, self.m.me, {}
  if Cards.Choice(st, me, id) == "player" then
    for by = 1, st.n - 1 do
      local seat = Cards.Other(st, me, by)
      if seat then
        local n = #st.hands[seat]
        list[#list + 1] = { by, Places.Name(self.tables, seat), n .. (n == 1 and " card" or " cards"), "Card_murloc", 2, { 0.110, 0.416, 0.424 }, { 0.071, 0.247, 0.322 } }
      end
    end
  else
    for s, name in ipairs(Cards.COLORS) do
      local n, school = 0, Art.SCHOOL[s]
      for _, held in ipairs(st.hands[me]) do if Cards.ALL[held].s == s then n = n + 1 end end
      list[s] = { s, name, "you hold " .. n, school[4], 4, school[2], school[1] }
    end
  end
  for i, b in ipairs(self.chooser.buttons) do
    local def = list[i]
    b:SetShown(def ~= nil)
    if def then
      local art = Art.TEXTURE[def[4]]
      b.pick = def[1]
      b:ClearAllPoints()
      b:SetPoint("CENTER", (i - (#list + 1) / 2) * 112, 0)
      b.label:SetText(def[2])
      b.hold:SetText(def[3])
      Art.Set(b.sign, def[4])
      b.sign:SetSize(art.w * def[5], art.h * def[5])
      Gradient(b.sky, def[6], def[7])
    end
  end
end

-- Before the last but one card it lies over the stock, so the pile stays readable; once the call is due,
-- everybody waits for it and it takes the middle.
function MurlocTable:_placeCall()
  local g, look = self.g, CALL[self.calling]
  if not look then return end
  local art = Art.TEXTURE.Card_murloc
  self.call:SetSize(look[1], look[2])
  self.call.murloc:SetSize(art.w * look[3], art.h * look[3])
  self.call:ClearAllPoints()
  self.call:SetPoint("CENTER", self.frame, "TOPLEFT", self.calling == "must" and g.w / 2 or round(g.stockX + CW * g.ps / 2), -g.midY)
end

function MurlocTable:Call(state, bright)
  if state ~= self.calling then
    self.calling = state
    self.call:SetShown(state ~= nil)
    self:_placeCall()
  end
  local edge = state == "must" and bright and WHITE or GOLD
  self.call.edge:SetVertexColor(edge[1], edge[2], edge[3], 1)
end

function MurlocTable:Say(text) self.todo:SetText(text) end

-- The time left: at whoever is due, and mine above my hand.
function MurlocTable:Clock()
  local m, st = self.m, self.m.st
  local left, of = Murlocs.Clock(self.tables, m)
  local share, due = clamp(left / of, 0, 1), not m.over and Cards.Due(st)
  for seat = 1, #m.names do
    local cell = self.seats[self:_around(seat)]
    if cell then
      cell.bar:SetShown(due == seat and share > 0)
      cell.bar:SetWidth(max(1, (self.g.sw - 2) * share))
    end
  end
  self.bar:SetWidth(max(1, self.g.w / 2 * share))
  local color = share < 0.25 and RED or GREEN
  self.bar:SetVertexColor(color[1], color[2], color[3], 1)
end
