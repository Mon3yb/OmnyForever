-- Arcade: the table of Crazy Murlocs (Core/Murlocs.lua) for two to ten: the others around it in the order of play (UI/MurlocSeat.lua), in the
-- middle what is to be taken, the stock and the pile, below my hand. What they stand on, and where, is UI/MurlocBoard.lua's. Everything
-- is taken where it lies: a click on the stock draws, a click on a card plays it, END TURN lies where the pile's own plate was, and the bubble for
-- the Mrgl! comes up beside my hand only when I may call. The history is a drawer behind a small button. It changes nothing in the game: clicks
-- go to the window (opts).
--
--   local t = MurlocTable.New(parent, opts)   opts: card(id), stock(), stop() (ends the turn), pick(n) (a colour, or whose
--                              hand: so many seats further on), call(), back() (I am here again): clicks
--   t:SetGame(tables, m)       the round (nil: none);  t:Resize(w, h)
--   t:Layout(still)            after anything changed; still: nothing glides
--   t:Relevel()                after the window was raised; returns the table's level (its cards stay below + TOP)
--   t:Pick(id)                 the choice for a card with one (Cards.Choice): the colours, or the others light up; nil: away with it
--   t.myTurn, t.jump           whether I may move; the card I may play out of turn
--   t:Clock(bright)            the time left, in the mug of whoever is due, and the beat of what is wanted of me
--   t:Say(text, badge)         the line above my hand; badge: my mug, the seconds and "YOUR TURN" before it
--   t:History(open)            the drawer
-- Whoever only watches (m.me is nil) sees everybody around the table and no hand.
local _, ns = ...

local Style, Art, Cards, Murlocs, Places, Card = ns.Style, ns.Art, ns.MurlocCards, ns.Murlocs, ns.Places, ns.MurlocCard
local Board, Seat, Log, Murloc = ns.MurlocBoard, ns.MurlocSeat, ns.MurlocLog, ns.Murloc
local Gradient = ns.Poster.Gradient
local C = Style.COLOR
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local MurlocTable = { TOP = 700 }
MurlocTable.__index = MurlocTable
ns.MurlocTable = MurlocTable

local CW, CH = Card.W, Card.H
local GLIDE = 0.28 -- seconds
local LIFT, PICKED = 9, 24 -- a card that may be played stands higher, the one something is picked for more
local MUG = 24 -- the picture of the mug, in its own pixels
local BILL = 16 -- so many of the cards to take are shown
-- Frame levels above the table's own. The hand takes two for each card.
local SEAT, PLATE, PILE, STOCK, HAND, FLY, PICK = 4, 6, 10, 10, 34, 300, 660
local INK = { 0.039, 0.027, 0.086 }
local GOLD, RED, WHITE, TEAL = { 1, 0.878, 0.392 }, { 0.941, 0.439, 0.373 }, { 1, 1, 1 }, { 0.310, 0.765, 0.706 }
local CREAM, DARK = Seat.CREAM, { 0.157, 0.067, 0.106 } -- on the wood; on gold
MurlocTable.GOLD, MurlocTable.RED = GOLD, RED
local DRAWS = { two = 2, four = 4 }

local function clamp(v, low, high) return max(low, min(high, v)) end
local function round(n) return floor(n + 0.5) end

-- Building ------------------------------------------------------------------------------------------

-- The sky inside a frame's edge.
local function newSky(f, inset)
  local sky = Style.Rect(f, WHITE, "BORDER")
  sky:SetPoint("TOPLEFT", inset, -inset)
  sky:SetPoint("BOTTOMRIGHT", -inset, inset)
  return sky
end

-- A plate: a button that says with a picture and a word what a click does.
--   f:Set(look, art, zoom, label, sub, sky)   look: "asleep", "ready", "wanted" (in gold), "alarm" (it beats in red);
--       sub: a small word, below the label when tall or under, else behind it; sky: other colours than the look's
local SKY = {
  asleep = { { 0.145, 0.082, 0.102 }, { 0.212, 0.114, 0.149 } },
  ready = { { 0.063, 0.267, 0.275 }, { 0.129, 0.412, 0.396 } },
  wanted = { { 0.961, 0.675, 0.282 }, { 1, 0.902, 0.608 } },
  alarm = { { 0.561, 0.141, 0.196 }, { 0.824, 0.286, 0.231 } },
  away = { { 0.227, 0.184, 0.333 }, { 0.329, 0.259, 0.486 } },
}
local EDGE = { asleep = INK, ready = { 0.463, 0.812, 0.761 }, wanted = { 1, 0.953, 0.745 }, alarm = WHITE }
local Plate = {}

function Plate:Set(look, art, zoom, label, sub, sky)
  local colors, pic, on = sky or SKY[look], Art.TEXTURE[art], look ~= "asleep"
  self.look = look
  Gradient(self.sky, colors[1], colors[2])
  Art.Set(self.icon, art)
  self.icon:SetSize(pic.w * zoom, pic.h * zoom)
  self.icon:SetAlpha(on and 1 or 0.7)
  self.label:SetText(label)
  self.sub:SetText(sub or "")
  local ink = look == "wanted" and not sky and DARK or on and WHITE or CREAM
  self.label:SetTextColor(ink[1], ink[2], ink[3])
  self.sub:SetTextColor(ink[1], ink[2], ink[3])
  self.label:SetShadowOffset(ink == DARK and 0 or 1, ink == DARK and 0 or -1)
  for _, part in ipairs({ self.icon, self.label, self.sub }) do part:ClearAllPoints() end
  if self.tall then
    self.icon:SetPoint("CENTER", 0, 8)
    self.label:SetPoint("TOP", self.icon, "BOTTOM", 0, -3)
    self.sub:SetPoint("TOP", self.label, "BOTTOM", 0, -3)
  else
    local width, more = self.label:GetStringWidth() or 40, sub and (self.sub:GetStringWidth() or 0) or 0
    width = self.under and max(width, more) or width + (sub and more + 5 or 0)
    self.icon:SetPoint("LEFT", self, "CENTER", -round((width + pic.w * zoom + 5) / 2), 0)
    self.label:SetPoint("LEFT", self.icon, "RIGHT", 5, self.under and 7 or 0)
    if self.under then self.sub:SetPoint("TOPLEFT", self.label, "BOTTOMLEFT", 0, -2) else self.sub:SetPoint("LEFT", self.label, "RIGHT", 5, 0) end
  end
  self:Beat(false)
end

function Plate:Beat(bright)
  local calls = self.look == "wanted" or self.look == "alarm"
  local edge, inset = EDGE[self.look or "asleep"], self.look == "asleep" and 1 or 2
  local light = calls and not bright and 0.72 or 1
  self.edge:SetVertexColor(edge[1] * light, edge[2] * light, edge[3] * light, 1)
  if inset == self.inset then return end
  self.inset = inset
  self.sky:ClearAllPoints()
  self.sky:SetPoint("TOPLEFT", inset, -inset)
  self.sky:SetPoint("BOTTOMRIGHT", -inset, inset)
end

local function newPlate(self, onClick, kind)
  local f = CreateFrame("Button", nil, self.frame)
  f.edge, f.sky = Style.Fill(f, INK), Style.Rect(f, WHITE, "BORDER")
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.label = Style.Text(f, "GameFontHighlight", WHITE)
  f.sub = Style.Text(f, "GameFontHighlightSmall", WHITE)
  f.label:SetWordWrap(false)
  f.sub:SetWordWrap(false)
  Style.Highlight(f, 0.15)
  f.tall, f.under, f.Set, f.Beat = kind == "tall", kind == "under", Plate.Set, Plate.Beat
  if onClick then f:SetScript("OnClick", function() onClick() end) end
  return f
end

local function newChooser(self, onPick)
  local f = CreateFrame("Frame", nil, self.frame)
  f:EnableMouse(true)
  Style.Fill(f, { 0.047, 0.055, 0.078, 0.96 })
  f.buttons = {}
  for s, name in ipairs(Cards.COLORS) do
    local b, school = CreateFrame("Button", nil, f), Art.SCHOOL[s]
    Style.Fill(b, INK)
    Gradient(newSky(b, 1), school[2], school[1])
    b.sign = b:CreateTexture(nil, "ARTWORK")
    Art.Set(b.sign, school[4])
    b.sign:SetPoint("CENTER", 0, 24)
    b.label = Style.Text(b, "GameFontHighlight", WHITE)
    b.label:SetPoint("CENTER", 0, -16)
    b.label:SetText(name)
    b.hold = Style.Text(b, "GameFontHighlightSmall", WHITE)
    b.hold:SetPoint("CENTER", 0, -34)
    Style.Highlight(b, 0.3)
    b:SetScript("OnClick", function() onPick(s) end)
    f.buttons[s] = b
  end
  f:Hide()
  return f
end

-- What my murloc says beside my hand: a click calls the Mrgl!.
local function newBubble(self, onClick)
  local f = CreateFrame("Button", nil, self.frame)
  Style.Fill(f, { 0.141, 0.067, 0.114 })
  f.edge = Style.Rect(f, WHITE, "BORDER")
  f.edge:SetPoint("TOPLEFT", 3, -3)
  f.edge:SetPoint("BOTTOMRIGHT", -3, 3)
  f.sky = Style.Rect(f, WHITE, "ARTWORK")
  f.sky:SetPoint("TOPLEFT", 6, -6)
  f.sky:SetPoint("BOTTOMRIGHT", -6, 6)
  f.tail = f:CreateTexture(nil, "ARTWORK") -- towards the hand
  Board.Piece(f.tail, "tip")
  f.tail:SetSize(13, 20)
  f.tail:SetPoint("LEFT", f, "RIGHT", -2, 0)
  f.murloc = ns.MurlocPic.New(f, 64)
  f.murloc:SetPoint("BOTTOMLEFT", 8, 6)
  f.label, f.sub = Style.Text(f, "GameFontNormal", DARK), Style.Text(f, "GameFontHighlightSmall", DARK)
  for _, text in ipairs({ f.label, f.sub }) do
    text:SetShadowOffset(0, 0)
    text:SetJustifyH("LEFT")
  end
  f.label:SetPoint("LEFT", f.murloc, "RIGHT", 4, 8)
  f.sub:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -3)
  f.over = Style.Rect(f, { 1, 1, 1, 0.25 }, "HIGHLIGHT")
  f.over:SetAllPoints(f.sky)
  f:SetScript("OnClick", function() onClick() end)
  function f:Set(called, look)
    local edge, ink = called and { 0.208, 0.529, 0.478 } or { 1, 0.965, 0.812 }, called and { 0.890, 1, 0.973 } or DARK
    self.murloc:Set(look, "shout")
    self.edge:SetVertexColor(edge[1], edge[2], edge[3], 1)
    self.tail:SetVertexColor(edge[1], edge[2], edge[3], 1)
    if called then Gradient(self.sky, { 0.098, 0.243, 0.255 }, { 0.118, 0.290, 0.300 }) else Gradient(self.sky, { 1, 0.812, 0.408 }, { 1, 0.957, 0.800 }) end
    self.label:SetText(called and "MRGL!" or "CALL MRGL!")
    self.sub:SetText(called and "Called" or "before playing")
    self.label:SetTextColor(ink[1], ink[2], ink[3])
    self.sub:SetTextColor(ink[1], ink[2], ink[3])
    self:EnableMouse(not called)
  end
  f:Hide()
  return f
end

-- My murloc when it has to call at once, with the time that is left for it.
local function newMust(self, onClick)
  local f = CreateFrame("Button", nil, self.frame)
  f.edge = Style.Fill(f, GOLD)
  Gradient(newSky(f, 3), { 0.078, 0.247, 0.310 }, { 0.184, 0.510, 0.486 })
  f.murloc = ns.MurlocPic.New(f, 64)
  f.murloc:SetPoint("CENTER", 0, 26)
  f.label = Style.Text(f, "GameFontNormalLarge", GOLD)
  f.label:SetPoint("TOP", f.murloc, "BOTTOM", 0, -6)
  f.label:SetText("MRGL!")
  local sub = Style.Text(f, "GameFontHighlightSmall", WHITE)
  sub:SetPoint("TOP", f.label, "BOTTOM", 0, -4)
  sub:SetText("Call now or take two")
  f.bar = Style.Rect(f, GOLD, "OVERLAY")
  f.bar:SetPoint("BOTTOMLEFT", 3, 3)
  f.bar:SetHeight(6)
  Style.Highlight(f, 0.2)
  f:SetScript("OnClick", function() onClick() end)
  f:Hide()
  return f
end

local function newStock(self, onClick)
  local f = Card.New(self.frame)
  f:Dress(nil)
  f.under = {}
  for i = 1, 3 do -- the edges of the cards below
    local under = CreateFrame("Frame", nil, self.frame)
    Style.Fill(under, INK)
    newSky(under, 1):SetVertexColor(0.080, 0.290, 0.350, 1)
    f.under[i] = under
  end
  f:SetScript("OnClick", function() onClick() end)
  f:SetScript("OnEnter", function()
    self:_tip(f, "ANCHOR_LEFT", "The stock", self.m.st.pending > 0 and "A click takes all the cards at once." or "Every click draws one card. Any card that fits may be played then.")
  end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return f
end

function MurlocTable.New(parent, opts)
  local frame = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = frame, level = frame:GetFrameLevel() or 1, opts = opts, free = {}, on = {}, at = {}, seats = {}, moving = {},
    fresh = {}, tags = {}, g = Board.Measure(878, 610, 3, true) }, MurlocTable)
  self.board = Board.New(frame)
  for i = 1, Murlocs.ROOM do self.seats[i] = Seat.New(frame, opts.pick) end
  self.own = Seat.Pennant(frame)
  self.log = Log.New(frame)
  self.logButton = Style.Button(frame, "History", 60, 24, function() self:History(not self.open) end)
  local band = Style.Rect(frame, GOLD, "ARTWORK") -- under my hand while it is my turn
  band:SetHeight(3)
  self.band = band
  local hole = CreateFrame("Frame", nil, frame) -- where the stock would lie
  Style.Border(hole, C.line)
  hole.sign = hole:CreateTexture(nil, "ARTWORK")
  Art.Set(hole.sign, "Act_empty")
  hole.sign:SetSize(32, 32)
  hole.sign:SetPoint("CENTER")
  self.hole = hole
  self.stock = newStock(self, opts.stock)
  self.draw, self.fits, self.tag = newPlate(self, opts.stock), newPlate(self), newPlate(self, nil, "tall")
  self.mrgl, self.stop, self.back = newBubble(self, opts.call), newPlate(self, opts.stop), newPlate(self, opts.back, "under")
  self.left = Seat.Words(frame, CREAM)
  local played = CreateFrame("Frame", nil, frame)
  played:EnableMouse(true)
  played.text = Seat.Words(played, CREAM)
  played.text:SetPoint("CENTER")
  played:SetScript("OnEnter", function(f) self:_playedTip(f) end)
  played:SetScript("OnLeave", function() GameTooltip:Hide() end)
  self.played = played
  self.words = CreateFrame("Frame", nil, frame) -- over the cards that are to be taken
  self.words:SetAllPoints()
  self.due = Style.Text(self.words, "GameFontNormalHuge", RED)
  self.dueFor = Seat.Words(self.words, CREAM)
  -- Above my hand, over a card that glides by.
  self.over = CreateFrame("Frame", nil, frame)
  self.over:SetAllPoints()
  self.badge = CreateFrame("Frame", nil, self.over)
  self.badge:SetHeight(20)
  self.badge.fill = Style.Fill(self.badge, GOLD)
  self.badge.text = Style.Text(self.badge, "GameFontHighlight", DARK)
  self.badge.text:SetShadowOffset(0, 0)
  self.badge.text:SetPoint("CENTER")
  self.badge.text:SetText("YOUR TURN")
  self.badge:SetWidth(floor(self.badge.text:GetStringWidth() or 80) + 12)
  self.mug, self.secs = Seat.Mug(self.over), Seat.Words(self.over, WHITE)
  self.mug.text = self.secs
  self.todo = Seat.Words(self.over, CREAM)
  self.mine = Seat.Words(self.over, CREAM) -- my points
  self.chooser = newChooser(self, opts.pick)
  self.must = newMust(self, opts.call)
  self.stamps = ns.Stamps.New(frame)
  return self
end

function MurlocTable:Relevel()
  self.level = self.frame:GetFrameLevel() or self.level
  local level = self.level
  for _, seat in ipairs(self.seats) do seat:Relevel(level + SEAT) end
  self.own:SetFrameLevel(level + SEAT)
  self.own.pic:SetFrameLevel(level + SEAT + 1)
  self.hole:SetFrameLevel(level + 1)
  for _, f in ipairs({ self.draw, self.fits, self.stop, self.tag, self.played, self.logButton }) do f:SetFrameLevel(level + PLATE) end
  self.stop:SetFrameLevel(level + PLATE + 1)
  self.stock:SetFrameLevel(level + STOCK + 4)
  for i, under in ipairs(self.stock.under) do under:SetFrameLevel(level + STOCK + i - 1) end
  self.words:SetFrameLevel(level + HAND)
  self.log:Relevel(level + PICK - 30)
  self.over:SetFrameLevel(level + PICK - 10)
  self.badge:SetFrameLevel(level + PICK - 9)
  self.mug:SetFrameLevel(level + PICK - 9)
  self.back:SetFrameLevel(level + PICK - 5)
  self.mrgl:SetFrameLevel(level + PICK - 5)
  self.mrgl.murloc:SetFrameLevel(level + PICK - 4)
  self.chooser:SetFrameLevel(level + PICK)
  for _, b in ipairs(self.chooser.buttons) do b:SetFrameLevel(level + PICK + 2) end
  self.must:SetFrameLevel(level + PICK + 10)
  self.must.murloc:SetFrameLevel(level + PICK + 11)
  self.stamps:SetLevel(level + PICK + 20)
  for _, f in pairs(self.on) do if f.depth then f:SetFrameLevel(level + f.depth) end end
  return level
end

-- Which seat is whose in this hand: so many places after me, clockwise; 0 is me. A new hand has a new order.
function MurlocTable:_around(seat)
  local me, st = self.m.me, self.m.st
  if not st.place[seat] then return 0 end
  return me and Cards.Between(st, me, seat) or st.place[seat]
end

-- The look of a player, in the colour they have at this table.
function MurlocTable:_look(seat)
  local name, profile = self.m.names[seat], ns.App.profile
  local look = not ns.Tables.IsDummy(name) and profile and profile:LookOf(name) or Murloc.For(name)
  return Murloc.With(look, "color", Places.ColorIdOf(self.m, seat))
end

function MurlocTable:SetGame(tables, m)
  self.stamps:Clear()
  self.log:Clear()
  self.tables, self.m, self.picking, self.no, self.said, self.open = tables, m, nil, nil, m.st.said, false
  self:Resize(self.g.w, self.g.h)
end

local function put(self, region, point, x, y)
  region:ClearAllPoints()
  region:SetPoint(point, self.frame, "TOPLEFT", x, -y)
end

local function box(self, f, at)
  f:SetSize(at.w, at.h)
  put(self, f, "TOPLEFT", at.x, at.y)
end

function MurlocTable:Resize(w, h)
  local n = self.m and #self.m.names - (self.m.me and 1 or 0) or 3
  local g = Board.Measure(w, h, n, not self.m or self.m.me ~= nil)
  self.g = g
  self.frame:SetSize(w, h)
  self.board:Resize(g)
  for i, seat in ipairs(self.seats) do
    local at = g.seats[i]
    seat:SetShown(at ~= nil)
    if at then
      seat:Place(g, at)
      put(self, seat, "TOPLEFT", at.x, at.y)
    end
  end
  self.mug:Fit(g.mug)
  self.secs:Size(g.small and 26 or 34)
  self.log:Resize(g.drawer.w, g.drawer.h)
  put(self, self.log.frame, "TOPLEFT", g.drawer.x, g.drawer.y)
  box(self, self.logButton, g.button)
  self.stock:SetScale(g.ps)
  put(self, self.stock, "TOPLEFT", g.stockX / g.ps, g.pileY / g.ps)
  for i, under in ipairs(self.stock.under) do
    under:SetSize(g.pw, g.ph)
    put(self, under, "TOPLEFT", g.stockX - (4 - i) * 2, g.pileY - (4 - i) * 2)
  end
  self.hole:SetSize(g.pw, g.ph)
  put(self, self.hole, "TOPLEFT", g.stockX, g.pileY)
  local small = g.small and 11 or 12
  for _, text in ipairs({ self.left, self.played.text, self.dueFor, self.todo }) do text:Size(small) end
  self.mine:Size(small)
  for _, plate in ipairs({ self.draw, self.fits, self.stop, self.tag }) do plate.label:SetFont(ns.SolitaireTable.Font(), (plate == self.fits or plate == self.tag) and g.small and 10 or small, "") end
  put(self, self.left, "CENTER", g.stockX + g.pw / 2, g.pileY - 19)
  self.played:SetSize(g.pw + 12, 20)
  put(self, self.played, "CENTER", g.pileX + g.pw / 2, g.pileY - 19)
  for plate, x in pairs({ [self.draw] = g.stockX, [self.fits] = g.pileX }) do
    plate:SetSize(g.pw + 6, g.plate)
    put(self, plate, "TOPLEFT", x - 3, g.pileY + g.ph + 6)
  end
  box(self, self.stop, g.stop)
  box(self, self.tag, g.tag)
  box(self, self.mrgl, g.mrgl)
  box(self, self.must, g.must)
  local head = g.small and 48 or 64
  self.mrgl.murloc:SetSize(head, head)
  head = clamp(g.must.h - 78, 48, 96)
  self.must.murloc:SetSize(head, head)
  put(self, self.due, "CENTER", g.billX + g.billW / 2, g.pileY + 12)
  put(self, self.dueFor, "TOP", g.billX + g.billW / 2, g.billY + CH * g.bs + 9)
  put(self, self.mine, "CENTER", g.mine.x + g.mine.w / 2, g.mine.y + g.mine.h / 2)
  self.band:SetWidth(w)
  put(self, self.band, "BOTTOMLEFT", 0, h)
  self.back:SetSize(250, 56)
  put(self, self.back, "CENTER", w / 2, g.handY + CH * g.hs / 2)
  box(self, self.chooser, g.chooser)
  local each = floor((g.chooser.w - 10 - 3 * 8) / 4)
  local zoom = g.small and 3 or 4
  for i, b in ipairs(self.chooser.buttons) do
    b:SetSize(each, g.chooser.h - 10)
    b.sign:SetSize(11 * zoom, 11 * zoom)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 5 + (i - 1) * (each + 8), -5)
  end
  self:Layout(true)
end

function MurlocTable:History(open)
  self.open = open == true
  self:_drawer()
end

-- While somebody is to be picked, nobody may be covered.
function MurlocTable:_drawer()
  self.log.frame:SetShown(self.open == true and not self.picking)
  local color = self.open and GOLD or C.text
  self.logButton.label:SetTextColor(color[1], color[2], color[3])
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
  f:EnableMouse(f.mine)
end

function MurlocTable:_drop(f)
  self.moving[f], self.on[f.key], f.leaves, f.lifted = nil, nil, nil, nil
  f:Glow(nil)
  f:New(false)
  f:Hide()
  self.free[#self.free + 1] = f
end

local function glide(self, dt)
  for f, way in pairs(self.moving) do
    way.t = way.t + dt / GLIDE
    if way.t >= 1 then
      show(f, way.x, way.y, way.s)
      settle(self, f)
    elseif way.t > 0 then
      local left = (1 - way.t) * (1 - way.t)
      show(f, way.x + (way.fx - way.x) * left, way.y + (way.fy - way.y) * left, way.s + (way.fs - way.s) * left)
    end
  end
  if not next(self.moving) then self.frame:SetScript("OnUpdate", nil) end
end

-- Sends a card there (depth: its frame level once it lies there; wait: seconds until it goes).
local function send(self, f, x, y, s, depth, still, wait)
  f.depth = depth
  local way = self.moving[f]
  if still or (not way and f.x == x and f.y == y and f.s == s) then
    show(f, x, y, s)
    return settle(self, f)
  end
  if way and way.x == x and way.y == y and way.s == s then return end
  self.moving[f] = { fx = f.x, fy = f.y, fs = f.s, x = x, y = y, s = s, t = -(wait or 0) / GLIDE }
  if not f.lifted then f:EnableMouse(false) end -- a second click on the stock is meant for the stock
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
  f:SetHitRectInsets(0, 0, 0, 0)
  local x, y, s = from()
  show(f, x, y, s)
  f:Show()
  return f
end

-- The place a card comes from: "stock", "bill" (the cards to take), "pile" or a seat.
function MurlocTable:_place(at)
  local g = self.g
  if at == "stock" then return g.stockX, g.pileY, g.ps end
  if at == "bill" then return round(g.billX + (g.billW - CW * g.bs) / 2), g.billY, g.bs end
  local seat = type(at) == "number" and g.seats[self:_around(at)]
  if seat then
    local x = Board.Fan(g, seat, #self.m.st.hands[at])
    return round(seat.x + x), seat.y + seat.my, seat.mh / CH
  end
  if type(at) == "number" then return round(g.w / 2 - CW * g.hs / 2), g.handY, g.hs end
  return g.pileX, g.pileY, g.ps
end

-- Laying out ---------------------------------------------------------------------------------------------

local SWAP, ROUND = " You swap hands with a player of your choice.", " Everybody passes the hand on to the next player."
local TEXT = {
  n = "Fits on its colour and on every other %s.",
  skip = "The next player misses a turn.",
  back = "Play runs the other way. With two players the other one misses a turn.",
  two = "The next player takes two cards and misses the turn.",
  wild = "Fits on everything. You pick the colour.",
  four = "Fits on everything. You pick the colour, and the next player takes four cards and misses the turn.",
}

function MurlocTable:_tip(owner, anchor, title, text, note)
  GameTooltip:SetOwner(owner, anchor)
  GameTooltip:AddLine(title, 1, 1, 1)
  GameTooltip:AddLine(text, C.text[1], C.text[2], C.text[3], true)
  if note then GameTooltip:AddLine(note, C.dim[1], C.dim[2], C.dim[3], true) end
  GameTooltip:Show()
end

function MurlocTable:_playedTip(owner)
  local st = self.m.st
  local hand, all = Cards.Played(st)
  GameTooltip:SetOwner(owner, "ANCHOR_TOP")
  GameTooltip:AddLine("Cards played", 1, 1, 1)
  for seat = 1, st.n do
    local color = Places.ColorOf(self.m, seat)
    GameTooltip:AddLine(Places.Name(self.tables, seat) .. ": " .. st.played[seat], color[1], color[2], color[3])
  end
  if all > hand then GameTooltip:AddLine(all .. " in all hands", C.dim[1], C.dim[2], C.dim[3]) end
  GameTooltip:Show()
end

function MurlocTable:_hover(f, on)
  self.hovered = on and f.id or nil
  if on then
    local card = Cards.ALL[f.id]
    local swap = self.m.set.swap
    local more = self.m.set.stack > 0 and DRAWS[card.k] and " Unless they answer with a draw card."
      or swap > 0 and card.r == 7 and SWAP or swap == 2 and card.r == 1 and ROUND or ""
    local note = self.jump == f.id and "The same card as on the pile: click it to play it now, out of turn." or self.myTurn and not f.can and "Does not fit now." or nil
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
  for _, held in ipairs(self.m.me and self.m.st.hands[self.m.me] or {}) do if held == id then return true end end
  return false
end

function MurlocTable:_hand(still)
  local g, m, st = self.g, self.m, self.m.st
  local hand, can, hover = Cards.Sorted(st.hands[m.me]), {}, nil
  if self.myTurn then for _, id in ipairs(Cards.Playable(st)) do can[id] = true end elseif self.jump then can[self.jump] = true end
  local cw = CW * g.hs
  local step = #hand > 1 and min(cw + 6, (g.w - 36 - cw) / (#hand - 1)) or 0
  local x, spread = (g.w - cw - step * (#hand - 1)) / 2, step < 50 and 22 or 0
  for i, id in ipairs(hand) do if id == self.hovered then hover = i end end
  local rest = not self.myTurn and not st.over and 0.7 or false
  for i, id in ipairs(hand) do
    local from = self.at[id] or "stock"
    if from == "stock" and self.paid then from = "bill" end
    local f = frameOf(self, id, id, function() return self:_place(from) end)
    f.stamp, f.mine, f.can = self.stamp, true, can[id] == true
    if not self.moving[f] then f:EnableMouse(true) end
    f:Dress(id, self.myTurn and not can[id] or id ~= self.jump and rest)
    local up = id == self.picking and PICKED or (can[id] and LIFT or 0) + (self.hovered == id and (can[id] or not self.myTurn) and LIFT or 0)
    f:SetHitRectInsets(0, 0, 0, -up / g.hs) -- the mouse stays on a card that rises
    f:New(self.fresh[id])
    f:Glow((id == self.picking or id == self.jump) and GOLD or f.can and (self.hovered == id and WHITE or st.pending > 0 and RED) or nil)
    local aside = hover and i > hover and spread * (1 - (i - hover) / (#hand - hover + 1)) or 0 -- a full hand makes room for the one under the mouse
    send(self, f, round(x + (i - 1) * step + aside), g.handY - up, g.hs, HAND + 2 * i, still)
    f.lifted = true -- from now on it moves within its row
  end
end

-- So many cards whoever is due has to take.
local function due(st) return min(st.pending, #st.stock + #st.pile - 1) end

local function firstName(self, seat)
  local name = Places.Name(self.tables, seat)
  local first = name:match("^%S*")
  return #first > 2 and first ~= "Dummy" and first or name
end

-- What a player did last, short: what a line of the history says of it.
local function moveOf(row)
  if not row then return nil end
  local red, before = Seat.RED, {}
  if row.took then before[1] = Style.Colored("took " .. row.took, red) end
  if row.forgot then before[1] = Style.Colored("+" .. row.forgot, red) end
  if row.drew then before[#before + 1] = "drew " .. row.drew end
  if row.jump then before[#before + 1] = Style.Colored("in!", GOLD) end
  return { before = before[1] and table.concat(before, " ") or nil, card = row.card, color = row.color, after = row.swap and "swaps" or nil }
end

-- What stands below a player's cards.
function MurlocTable:_did(seat, by)
  local m, st = self.m, self.m.st
  if by then return { before = Style.Colored("Take", GOLD) } end
  if st.turn == seat and st.pending > 0 and not st.over and not m.over then return { before = Style.Colored("+" .. due(st) .. " to take", Seat.RED) } end
  if st.called[seat] and #st.hands[seat] == 1 then return { before = Style.Colored("Mrgl!", GOLD) } end
  if self.tags[seat] then return { before = Style.Colored(self.tags[seat].text, Seat.RED) } end
  if st.kept[seat] and not st.quit[seat] then return { before = Style.Colored("not here", C.amber) } end
  return moveOf(self.last[seat]) or st.quit[seat] and { before = "dummy" } or nil
end

-- What somebody's pennant says: "turn", "soon" (next) or nothing; and what face their murloc makes.
function MurlocTable:_kind(seat)
  local m, st = self.m, self.m.st
  local due, away = Cards.Due(st), st.quit[seat] or seat == m.me and m.away
  local on = due == seat and not m.over
  local soon = not on and due and not m.over and (st.owes > 0 and st.turn or Cards.Next(st)) == seat
  return on and "turn" or soon and "soon" or nil, away and "asleep" or st.called[seat] and #st.hands[seat] == 1 and "shout" or on and "on" or "idle"
end

function MurlocTable:_seat(seat, cell)
  local m, st = self.m, self.m.st
  local by = self.picking and Cards.Choice(st, m.me, self.picking) == "player" and Cards.Between(st, m.me, seat) or nil
  local kind, face = self:_kind(seat)
  cell.of = seat
  cell:Set({ look = self:_look(seat), face = face, color = Places.ColorOf(m, seat), name = Places.Name(self.tables, seat), short = firstName(self, seat),
    points = m.set.points > 0 and st.points[seat] or nil, cards = #st.hands[seat], few = #st.hands[seat] <= 2, open = st.over and Cards.Sorted(st.hands[seat]) or nil,
    kind = kind, dir = st.dir, pick = by, move = self:_did(seat, by) })
end

-- My own pennant: in so many turns it is me.
function MurlocTable:_me()
  local g, m, st, me = self.g, self.m, self.m.st, self.m.me
  self.own:SetShown(me ~= nil)
  if not me then return end
  local kind, face = self:_kind(me)
  local ahead = Cards.Between(st, st.turn, me)
  if st.dir < 0 then ahead = (st.n - ahead) % st.n end
  local z = min(1, g.z)
  local forward = -st.dir -- I sit at the near end
  local w = kind == "turn" and round(g.own.h * 1.5) or g.own.w
  put(self, self.own, "TOPLEFT", g.own.x + round((g.own.w - w) / 2), g.own.y)
  self.own:Set({ kind = kind, pos = 0, forward = forward, w = w, h = g.own.h, z = z, head = g.own.h - (kind == "turn" and 2 or 0), look = self:_look(me), face = face, dir = forward,
    label = kind == "soon" and "NEXT" or kind == nil and not st.over and not m.over and ahead > 0 and "In " .. ahead or nil })
end

-- What happened, as words over the table.
function MurlocTable:_show(e)
  local g, m, st = self.g, self.m, self.m.st
  local seat, mine = g.seats[self:_around(e.seat)], e.seat == m.me
  if e.seat == 0 then seat = nil end
  local x, y = seat and seat.x + seat.w / 2 or g.midX, seat and seat.y + min(seat.h / 2, 70) or g.statusY - (g.small and 14 or 24)
  local pileX, pileY = g.pileX + g.pw / 2, g.pileY + g.ph / 2
  local n = e.card and DRAWS[Cards.ALL[e.card].k]
  if n and not st.over and st.pending > 0 then -- out of the pile, over to the cards that are to be taken
    local lag = st.pending - n
    self.lag = lag
    self.stamps:Show({ text = "+" .. n, size = 40, color = RED, x = pileX, y = pileY, after = 0.15, ["for"] = 0.6, to = { g.billX + g.billW / 2, g.pileY + 12 }, done = function()
      if self.lag ~= lag then return end
      self.lag = nil
      self:_middle()
    end })
  end
  if e.what == "jump" then
    self.stamps:Show({ text = (mine and "You jump" or firstName(self, e.seat) .. " jumps") .. " in!", size = 22, color = GOLD, x = pileX, y = pileY - 10, after = 0.15 })
  elseif e.what == "hit" or e.what == "forgot" then
    self.tags[e.seat] = { text = "took " .. e.n, turns = st.turns }
    self.stamps:Show({ text = "+" .. e.n, sub = e.what == "forgot" and "no Mrgl!" or e.n == 1 and "card" or "cards", size = seat and 28 or 46, color = RED,
      x = x - 24, y = y, after = 0.3, ["for"] = 2.1 })
    if seat then self.stamps:Flash(seat.x, seat.y, seat.w, seat.h, RED) end
  elseif e.what == "call" then
    self.stamps:Show({ text = "Mrgl!", size = 22, color = GOLD, x = mine and g.mrgl.x + g.mrgl.w / 2 or x, y = mine and g.mrgl.y or y, ["for"] = 1.5 })
  elseif e.what == "skipped" then
    self.stamps:Show({ text = mine and "You miss a turn" or "Sapped", size = 18, x = x, y = y, after = 0.25 })
  elseif e.what == "shuffle" then
    self.stamps:Show({ text = "Reshuffled", size = 14, color = { 0.576, 0.902, 0.8 }, x = g.stockX + g.pw / 2, y = pileY, after = 0.1, ["for"] = 1.3 })
  end
end

function MurlocTable:_news(still)
  local st = self.m.st
  local n = min(#st.events, 12, max(0, st.said - self.said))
  self.said = st.said
  for seat, tag in pairs(self.tags) do if st.turn == seat and st.turns > tag.turns then self.tags[seat] = nil end end
  if still then return end
  for i = #st.events - n + 1, #st.events do self:_show(st.events[i]) end
end

-- What I have just got keeps a mark: cards I drew until my turn is over, those I had to take until I am due again.
function MurlocTable:_mark(still)
  local st, me = self.m.st, self.m.me
  if self.turns ~= st.turns then
    if st.turn == me or self.wasMine then self.fresh = {} end
    self.turns = st.turns
  end
  local has = {}
  for _, id in ipairs(st.hands[me]) do
    has[id] = true
    if self.had and not still and not self.had[id] then self.fresh[id] = true end
  end
  self.had, self.wasMine = has, st.turn == me
end

local function write(text, on, words)
  text:SetShown(on)
  if on then text:SetText(words) end
end

-- The stock and what a click on it does; the pile and what fits on it.
function MurlocTable:_middle()
  local g, m, st = self.g, self.m, self.m.st
  local top, school = Cards.ALL[st.pile[#st.pile]], Art.SCHOOL[st.color]
  local mine, pend, free = self.myTurn, st.pending > 0 and not st.over, self.myTurn and not self.picking
  local count, drawn, none, empty = due(st), #st.drew, mine and #Cards.Playable(st) == 0, #st.stock == 0
  local can, stop = free and Cards.CanDraw(st), free and Cards.CanEnd(st)
  local rests = max(0, #st.stock - (pend and min(count, BILL) or 0))
  self.stock:SetShown(rests > 0)
  self.stock:EnableMouse(can or (stop and empty))
  self.stock:Glow(can and (pend and RED or none and GOLD or TEAL) or nil)
  for i, under in ipairs(self.stock.under) do under:SetShown(rests > 4 - i) end
  self.hole:SetShown(rests == 0)
  self.hole.sign:SetShown(empty)
  self.left:SetText(#st.stock .. " left")
  self.played.text:SetText((Cards.Played(st)) .. " played")
  local zoom = g.small and 1 or 1.375
  if pend then self.draw:Set(mine and "alarm" or "asleep", "Act_grab", zoom, (mine and "TAKE " or "+") .. count)
  elseif mine and empty then self.draw:Set("wanted", "Act_empty", zoom, "PASS")
  elseif mine and drawn > 0 then
    self.draw:Set(can and (st.draws == 9 and "wanted" or "ready") or "asleep", "Act_again", zoom, can and "AGAIN" or "DRAWN", st.draws == 3 and not g.small and drawn .. "/3" or nil)
  else self.draw:Set(can and (none and "wanted" or "ready") or "asleep", "Act_draw", zoom, "DRAW") end
  self.draw:EnableMouse(can or (stop and empty))
  self.fits:Set("ready", school[4], g.small and 1 or 2, Cards.COLORS[st.color] .. (top.r and " / " .. top.r or ""), nil, { school[2], school[1] })
  self.fits:EnableMouse(false)
  write(self.due, pend, self.lag and (self.lag > 0 and "+" .. self.lag or "") or "+" .. count)
  self.due:SetFont(ns.SolitaireTable.Font(), g.small and 30 or count >= 8 and 50 or 42, "THICKOUTLINE")
  write(self.dueFor, pend, st.turn == m.me and Style.Colored("for you", Seat.RED) or "for " .. Style.Colored(firstName(self, st.turn), Places.ColorOf(m, st.turn)))
  self:_dock(can, stop, none)
  local shows = self.stop:IsShown() -- END TURN lies over what fits: then it stands beside the runner
  self.fits:SetShown(not shows)
  self.tag:SetShown(shows)
  if shows then self.tag:Set("ready", school[4], g.small and 1 or 2, Cards.COLORS[st.color] .. (top.r and " / " .. top.r or ""), nil, { school[2], school[1] }) end
  self.tag:EnableMouse(false)
  self.board:School(st.color)
  self.board:Way(st.dir)
  self.band:SetShown(mine)
  local color = pend and RED or GOLD
  self.band:SetVertexColor(color[1], color[2], color[3], 1)
  local points = m.me ~= nil and m.set.points > 0
  self.board.points:SetShown(points)
  write(self.mine, points, "You " .. (m.me and st.points[m.me] or 0) .. " / " .. m.set.points)
end

-- What I do without a card: call, end the turn; and I am here again.
function MurlocTable:_dock(can, stop, none)
  local g, m, st = self.g, self.m, self.m.st
  local me = m.me
  self.stop:SetShown(stop == true and #st.stock > 0)
  self.stop:Set(none and "wanted" or "ready", "Act_end", g.small and 1 or 1.375, "END TURN")
  self.back:SetShown(m.away == true and not m.over and not st.over)
  self.back:Set("wanted", "Card_murloc", 2, "I'M BACK", "a dummy plays for you", SKY.away)
  local must = me ~= nil and st.owes == me and not m.away and not st.over
  self.must:SetShown(must)
  if must then self.must.murloc:Set(self:_look(me), "shout") end
  local called = me and #st.hands[me] <= 2 and not st.over and (m.calling or st.called[me])
  local awake = me and not called and self.myTurn and not self.picking and not none and Murlocs.CanCall(m)
  self.mrgl:SetShown((called or awake) and not must and not m.away or false)
  if called or awake then self.mrgl:Set(called and true or false, self:_look(me)) end
end

-- The backs that wait beside the stock for whoever has to take them.
function MurlocTable:_bill(still)
  local g, st = self.g, self.m.st
  local n = st.over and 0 or min(st.pending, max(0, #st.stock - 1), BILL)
  local width = CW * g.bs
  local step = n > 1 and min(20, (g.billW - width) / (n - 1)) or 0
  local x = g.billX + (g.billW - width - step * (n - 1)) / 2
  for i = 1, n do
    local new = not self.on["bill" .. i]
    local f = frameOf(self, "bill" .. i, nil, function() return self:_place("stock") end)
    f.stamp = self.stamp
    send(self, f, round(x + (i - 1) * step), g.billY + (i % 2) * 3, g.bs, STOCK + 5 + i, still, new and 0.3 + 0.03 * i or 0)
  end
end

local PILE_X, PILE_Y = { 0, 5, 10 }, { 0, -4, -8 }
function MurlocTable:_pile(still)
  local g, pile = self.g, self.m.st.pile
  for k = min(3, #pile), 1, -1 do
    local id = pile[#pile - k + 1]
    local f = frameOf(self, id, id, function() return self:_place(self.at[id] or "pile") end)
    f.stamp, f.mine, f.can, f.lifted = self.stamp, false, false, self.at[id] == "pile"
    f:EnableMouse(false)
    f:SetHitRectInsets(0, 0, 0, 0)
    f:Dress(id, false)
    f:Glow(nil)
    f:New(false)
    send(self, f, g.pileX + PILE_X[k], g.pileY + PILE_Y[k], g.ps, PILE + 2 * (4 - k), still)
  end
end

-- Where every card lies now, so the next layout knows where it came from; what others drew flies to them, all at once.
function MurlocTable:_remember(still)
  local st, at, drawn = self.m.st, {}, 0
  for _, id in ipairs(st.stock) do at[id] = "stock" end
  for _, id in ipairs(st.pile) do at[id] = "pile" end
  for seat, hand in ipairs(st.hands) do
    for _, id in ipairs(hand) do
      at[id] = seat
      if not still and seat ~= self.m.me and self.at[id] == "stock" and drawn < BILL then
        drawn = drawn + 1
        local f = frameOf(self, "back" .. id, nil, function() return self:_place(self.paid and "bill" or "stock") end)
        f.stamp, f.leaves = self.stamp, true
        local x, y, s = self:_place(seat)
        send(self, f, x + 3 * drawn, y, s, 2 * drawn, false)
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
  if self.no ~= st.no then -- a new hand
    still, self.no, self.at, self.hovered, self.had, self.turns, self.owed = true, st.no, {}, nil, nil, nil, 0
    self.fresh, self.tags = {}, {}
  end
  self.paid, self.owed = self.owed > 0 and st.pending == 0, st.pending
  if st.pending == 0 then self.lag = nil end
  self.myTurn, self.jump = self:_mine()
  if self.hovered and not self:_held(self.hovered) then -- played: the mouse may never "leave" it
    self.hovered = nil
    GameTooltip:Hide()
  end
  if self.picking and (not (self.myTurn or self.jump == self.picking) or not self:_held(self.picking)) then self.picking = nil end
  self:_news(still)
  local rows = Log.Rows(st)
  self.last = {}
  for i = #rows, 1, -1 do
    local row = rows[i]
    if row.deal then break end
    if row.seat and not self.last[row.seat] then self.last[row.seat] = row end
  end
  if m.me then self:_mark(still) end
  for seat = 1, #m.names do
    local at = self:_around(seat)
    if at > 0 then self:_seat(seat, self.seats[at]) end
  end
  self:_me()
  self:_middle()
  self:_pile(still)
  self:_bill(still)
  if m.me then self:_hand(still) end
  self:_remember(still)
  for _, f in pairs(self.on) do
    if f.stamp ~= self.stamp and not f.leaves then self:_drop(f) end
  end
  self:_drawer()
  self.log:Set(rows, function(seat) return firstName(self, seat) end, function(seat) return Places.ColorOf(m, seat) end)
  self:_colors()
  self:Clock()
end

function MurlocTable:Pick(id)
  self.picking = id
  self:Layout()
end

function MurlocTable:_colors()
  local st, me = self.m.st, self.m.me
  local on = self.picking ~= nil and Cards.Choice(st, me, self.picking) == "color"
  self.chooser:SetShown(on)
  if not on then return end
  for s, b in ipairs(self.chooser.buttons) do
    local n = 0
    for _, held in ipairs(st.hands[me]) do if Cards.ALL[held].s == s then n = n + 1 end end
    b.hold:SetText("you hold " .. n)
  end
end

function MurlocTable:Say(text, badge)
  local g, y = self.g, -(self.g.statusY + 8)
  self.todo:SetText(text)
  self.badge:SetShown(badge == true)
  self.mug:SetShown(badge == true)
  self.secs:SetShown(badge == true)
  local mug, digits = MUG * g.mug, g.small and 38 or 50
  local clock = badge and mug + digits or 0
  local aside = badge and clock + (self.badge:GetWidth() or 80) + 8 or 0
  local width = (self.todo:GetStringWidth() or 0) + aside
  local x = round(max(g.sayX, g.sayX + (g.sayW - width) / 2))
  if badge then -- the mug keeps its place, however long the sentence is
    x = round(max(g.sayX, min(g.midX - (g.small and 186 or 250), (self.board.points:IsShown() and g.mine.x + g.w * 0.02 or g.w - 12) - width)))
    self.mug:ClearAllPoints()
    self.mug:SetPoint("LEFT", self.frame, "TOPLEFT", x, y + 3)
    self.secs:ClearAllPoints()
    self.secs:SetPoint("CENTER", self.frame, "TOPLEFT", x + mug + digits / 2 - 4, y)
  end
  if badge then
    local color = self.m.st.pending > 0 and Seat.RED or GOLD
    self.badge.fill:SetVertexColor(color[1], color[2], color[3], 1)
    self.badge:ClearAllPoints()
    self.badge:SetPoint("LEFT", self.frame, "TOPLEFT", x + clock, y)
  end
  self.todo:ClearAllPoints()
  self.todo:SetPoint("LEFT", self.frame, "TOPLEFT", x + aside, y)
end

-- The time left: the mug of whoever is due is drunk empty.
function MurlocTable:Clock(bright)
  local m, st = self.m, self.m.st
  local left, of = Murlocs.Clock(self.tables, m)
  local share, due = clamp(left / of, 0, 1), not m.over and Cards.Due(st)
  if due then
    local cell = due == m.me and self.mug or self.seats[self:_around(due)]
    if cell then cell:Time(share, max(0, ceil(left))) end
  end
  self.must.bar:SetWidth(max(1, (self.g.must.w - 6) * share))
  local color = bright and WHITE or GOLD
  self.must.edge:SetVertexColor(color[1], color[2], color[3], 1)
  for _, plate in ipairs({ self.draw, self.stop, self.back }) do plate:Beat(bright) end
end
