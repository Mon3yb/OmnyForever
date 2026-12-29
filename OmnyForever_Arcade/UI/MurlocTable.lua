-- Arcade: the table of Crazy Murlocs (Core/Murlocs.lua): the others in a row along the top with their cards' backs, at
-- the left the history (UI/MurlocLog.lua), in the middle what is to be taken, the stock, the pile and what I can do
-- besides playing a card (call, end the turn), below my hand. Everything is taken where it lies: a click on the stock
-- draws, a click on a card plays it. It changes nothing in the game: clicks go to the window (opts).
--
--   local t = MurlocTable.New(parent, opts)   opts: card(id), stock(), stop() (ends the turn), pick(n) (a colour, or whose
--                              hand: so many seats further on), call(), back() (I am here again): clicks
--   t:SetGame(tables, m)       the round (nil: none);  t:Resize(w, h)
--   t:Layout(still)            after anything changed; still: nothing glides
--   t:Relevel()                after the window was raised; returns the table's level (its cards stay below + TOP)
--   t:Pick(id)                 the choice for a card with one (Cards.Choice): the colours, or the others light up; nil: away with it
--   t.myTurn, t.jump           whether I may move; the card I may play out of turn
--   t:Clock(bright)            the bars of the time left, and the beat of what is wanted of me
--   t:Say(text, badge)         the line above my hand; badge: "YOUR TURN" before it
-- Whoever only watches (m.me is nil) sees everybody along the top and no hand.
local _, ns = ...

local Style, Art, Cards, Murlocs, Places, Card = ns.Style, ns.Art, ns.MurlocCards, ns.Murlocs, ns.Places, ns.MurlocCard
local Gradient = ns.Poster.Gradient
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local MurlocTable = { TOP = 700 }
MurlocTable.__index = MurlocTable
ns.MurlocTable = MurlocTable

local CW, CH = Card.W, Card.H
local GLIDE = 0.28 -- seconds
local LIFT, PICKED = 9, 24 -- a card that may be played stands higher, the one something is picked for more
local MINI_W, MINI_H, MINIS = 24, 34, 24 -- the backs at a seat; so many at most
local BILL = 16 -- so many of the cards to take are shown
local SEATS = 5
-- Frame levels above the table's own. The hand takes two for each card.
local SEAT, PLATE, PILE, STOCK, HAND, FLY, PICK = 4, 6, 10, 10, 34, 300, 660
local INK = { 0.039, 0.027, 0.086 }
local PANEL, PANEL_ON, PANEL_HIT, PANEL_PICK = { 0.102, 0.122, 0.169 }, { 0.165, 0.137, 0.251 }, { 0.208, 0.125, 0.165 }, { 0.227, 0.184, 0.333 }
local EDGE = { 0.176, 0.204, 0.263 }
local FELT = { { 0.078, 0.094, 0.141 }, { 0.090, 0.110, 0.161 } }
local GOLD, RED, GREEN, WHITE, TEAL = { 1, 0.878, 0.392 }, { 0.941, 0.439, 0.373 }, { 0.471, 0.875, 0.663 }, { 1, 1, 1 }, { 0.310, 0.765, 0.706 }
MurlocTable.GOLD, MurlocTable.RED = GOLD, RED
local DRAWS = { two = 2, four = 4 }

local function clamp(v, low, high) return max(low, min(high, v)) end
local function round(n) return floor(n + 0.5) end
local function between(x, y, t) return round(x + (y - x) * t) end

-- Measures ------------------------------------------------------------------------------------

-- Where everything lies on a table of w x h with so many others along the top (me: whether I have a hand).
function MurlocTable.Measure(w, h, others, me)
  local a, b = clamp((w - 620) / 260, 0, 1.35), clamp((h - 450) / 160, 0, 1.35)
  local g = { w = w, h = h, seats = {}, small = min(a, b) < 0.55 }
  g.ps = min(between(120, 161, b) / CH, between(84, 118, a) / CW)
  g.pw, g.ph = round(CW * g.ps), round(CH * g.ps)
  g.hs = between(134, 164, b) / CH
  g.handY = me and round(h - CH * g.hs) - between(12, 18, b) or h - 24
  g.seatH = between(46, 64, b)
  local seatY = between(6, 10, b)
  local top = seatY + g.seatH + between(8, 14, b)
  g.logX, g.logY, g.logW = between(8, 12, a), top, between(134, 196, a)
  g.statusY = g.handY - between(38, 46, b)
  g.logH = g.statusY + (me and 22 or 34) - top
  g.plate = between(26, 32, b)
  g.pileY = top + 20 + max(0, round((g.statusY - top - g.ph - g.plate - 34) / 2))
  g.dockW, g.billW = between(140, 190, a), between(74, 128, a)
  local gap = between(9, 18, a)
  g.from = g.logX + g.logW + 6
  g.billX = round(g.from + (w - g.from - g.billW - g.pw * 2 - g.dockW - gap * 3) / 2)
  g.stockX = g.billX + g.billW + gap
  g.pileX = g.stockX + g.pw + gap
  g.dockX = g.pileX + g.pw + gap
  g.midX = round((g.stockX + g.pileX + g.pw) / 2)
  g.bs = between(54, 80, b) / CH
  g.billY = g.pileY + between(42, 60, b)
  g.ms = between(19, 34, min(b, 1)) / MINI_H
  g.sg = between(8, 24, a)
  local many = others > 3
  g.sw = min(between(many and 144 or 170, many and 196 or 224, a), floor((w - 24 - g.sg * (others - 1)) / max(1, others)))
  local x = (w - g.sw * others - g.sg * (others - 1)) / 2
  for i = 1, others do g.seats[i] = { x = round(x + (i - 1) * (g.sw + g.sg)), y = seatY } end
  return g
end

-- Building ------------------------------------------------------------------------------------------

-- The sky inside a frame's edge.
local function newSky(f, inset)
  local sky = Style.Rect(f, WHITE, "BORDER")
  sky:SetPoint("TOPLEFT", inset, -inset)
  sky:SetPoint("BOTTOMRIGHT", -inset, inset)
  return sky
end

local function newMini(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(MINI_W, MINI_H)
  Style.Fill(f, { 0.498, 0.863, 0.776 })
  f.sky = newSky(f, 1)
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

local function newSeat(self, onPick)
  local f = CreateFrame("Button", nil, self.frame)
  f.fill, f.border = Style.Fill(f, PANEL), Style.Border(f, EDGE)
  f.name = Style.Text(f, "GameFontHighlight", C.text)
  f.name:SetPoint("TOPLEFT", 10, -7)
  f.name:SetJustifyH("LEFT")
  f.name:SetWordWrap(false)
  f.count = Style.Text(f, "GameFontNormalLarge", C.text)
  f.count:SetPoint("TOPRIGHT", -9, -5)
  f.sub = Style.Text(f, "GameFontHighlightSmall", C.dim)
  f.sub:SetPoint("BOTTOMRIGHT", -9, 8)
  f.sub:SetJustifyH("RIGHT")
  f.sign = f:CreateTexture(nil, "ARTWORK")
  Art.Set(f.sign, "Act_swap")
  f.sign:SetSize(16, 16)
  f.sign:SetPoint("RIGHT", f.sub, "LEFT", -5, 0)
  f.bar = Style.Rect(f, C.accent, "ARTWORK")
  f.bar:SetPoint("BOTTOMLEFT", 1, 1)
  f.bar:SetHeight(3)
  f.minis = {}
  Style.Highlight(f, 0.15)
  f:SetScript("OnClick", function() if f.pick then onPick(f.pick) end end)
  f:EnableMouse(false)
  return f
end

-- A plate: a button that says with a picture and a word what a click does.
--   f:Set(look, art, zoom, label, sub, sky)   look: "asleep", "ready", "wanted" (it beats in gold), "alarm" (in red);
--       sub: a small word, below the label when tall or under, else behind it; sky: other colours than the look's
local SKY = {
  asleep = { { 0.106, 0.129, 0.173 }, { 0.137, 0.165, 0.216 } },
  ready = { { 0.106, 0.333, 0.376 }, { 0.184, 0.510, 0.486 } },
  turn = { { 0.227, 0.184, 0.333 }, { 0.329, 0.259, 0.486 } },
  alarm = { { 0.561, 0.141, 0.196 }, { 0.824, 0.286, 0.231 } },
}
SKY.wanted = SKY.ready
local Plate = {}

function Plate:Set(look, art, zoom, label, sub, sky)
  local colors, pic, on = sky or SKY[look], Art.TEXTURE[art], look ~= "asleep"
  self.look = look
  Gradient(self.sky, colors[1], colors[2])
  Art.Set(self.icon, art)
  self.icon:SetSize(pic.w * zoom, pic.h * zoom)
  self.icon:SetAlpha(on and 1 or 0.55)
  self.label:SetText(label)
  self.sub:SetText(sub or "")
  local ink = on and WHITE or C.dim
  self.label:SetTextColor(ink[1], ink[2], ink[3])
  for _, part in ipairs({ self.icon, self.label, self.sub }) do part:ClearAllPoints() end
  if self.tall then
    self.icon:SetPoint("CENTER", 0, 10)
    self.label:SetPoint("TOP", self.icon, "BOTTOM", 0, -4)
    self.sub:SetPoint("TOP", self.label, "BOTTOM", 0, -3)
  else
    local width, more = self.label:GetStringWidth() or 40, sub and (self.sub:GetStringWidth() or 0) or 0
    width = self.under and max(width, more) or width + (sub and more + 5 or 0)
    self.icon:SetPoint("LEFT", self, "CENTER", -round((width + pic.w * zoom + 7) / 2), 0)
    self.label:SetPoint("LEFT", self.icon, "RIGHT", 7, self.under and 7 or 0)
    if self.under then self.sub:SetPoint("TOPLEFT", self.label, "BOTTOMLEFT", 0, -2) else self.sub:SetPoint("LEFT", self.label, "RIGHT", 5, 0) end
  end
  self:Beat(false)
end

function Plate:Beat(bright)
  local calls = self.look == "wanted" or self.look == "alarm"
  local edge, light, inset = calls and (self.look == "alarm" and WHITE or GOLD) or INK, (bright or not calls) and 1 or 0.65, calls and 2 or 1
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

-- The murloc that asks for the call, with the time that is left for it.
local function newMust(self, onClick)
  local f = CreateFrame("Button", nil, self.frame)
  f.edge = Style.Fill(f, GOLD)
  Gradient(newSky(f, 3), { 0.078, 0.247, 0.310 }, { 0.184, 0.510, 0.486 })
  f.murloc = f:CreateTexture(nil, "ARTWORK")
  Art.Set(f.murloc, "Card_shout")
  f.murloc:SetPoint("CENTER", 0, 24)
  f.label = Style.Text(f, "GameFontNormalLarge", GOLD)
  f.label:SetPoint("TOP", f.murloc, "BOTTOM", 0, -6)
  f.label:SetText("MRGL!")
  local sub = Style.Text(f, "GameFontHighlightSmall", WHITE)
  sub:SetPoint("TOP", f.label, "BOTTOM", 0, -4)
  sub:SetText("or take two")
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
  local self = setmetatable({ frame = frame, level = frame:GetFrameLevel() or 1, opts = opts, free = {}, on = {}, at = {}, seats = {}, ways = {}, moving = {},
    fresh = {}, tags = {}, g = MurlocTable.Measure(878, 610, 3, true) }, MurlocTable)
  self.felt = Style.Fill(frame, WHITE)
  for i = 1, SEATS do self.seats[i] = newSeat(self, opts.pick) end
  for i = 1, SEATS - 1 do -- between the seats: which way play runs
    self.ways[i] = frame:CreateTexture(nil, "ARTWORK")
    self.ways[i]:SetSize(8, 11)
    self.ways[i]:SetVertexColor(0.765, 0.796, 0.859, 0.8)
  end
  self.log = ns.MurlocLog.New(frame)
  local band = CreateFrame("Frame", nil, frame) -- behind my hand while it is my turn
  band.fill, band.border = Style.Fill(band, C.accent), Style.Border(band, C.accent)
  self.band = band
  local hole = CreateFrame("Frame", nil, frame) -- where the stock would lie
  Style.Border(hole, EDGE)
  hole.sign = hole:CreateTexture(nil, "ARTWORK")
  Art.Set(hole.sign, "Act_empty")
  hole.sign:SetSize(32, 32)
  hole.sign:SetPoint("CENTER")
  self.hole = hole
  self.stock = newStock(self, opts.stock)
  self.draw, self.fits = newPlate(self, opts.stock), newPlate(self)
  self.mrgl, self.stop, self.back = newPlate(self, opts.call, "tall"), newPlate(self, opts.stop, "under"), newPlate(self, opts.back, "under")
  self.left = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  local played = CreateFrame("Frame", nil, frame)
  played:EnableMouse(true)
  played.text = Style.Text(played, "GameFontHighlightSmall", C.dim)
  played.text:SetPoint("CENTER")
  played:SetScript("OnEnter", function(f) self:_playedTip(f) end)
  played:SetScript("OnLeave", function() GameTooltip:Hide() end)
  self.played = played
  self.words = CreateFrame("Frame", nil, frame) -- over the cards that are to be taken
  self.words:SetAllPoints()
  self.due = Style.Text(self.words, "GameFontNormalHuge", RED)
  self.dueFor = Style.Text(self.words, "GameFontHighlightSmall", C.dim)
  -- Above my hand, over a card that glides by.
  self.over = CreateFrame("Frame", nil, frame)
  self.over:SetAllPoints()
  self.badge = CreateFrame("Frame", nil, self.over)
  self.badge:SetHeight(20)
  self.badge.fill = Style.Fill(self.badge, C.accent)
  self.badge.text = Style.Text(self.badge, "GameFontHighlight", { 0.063, 0.125, 0.173 })
  self.badge.text:SetShadowOffset(0, 0)
  self.badge.text:SetPoint("CENTER")
  self.badge.text:SetText("YOUR TURN")
  self.badge:SetWidth(floor(self.badge.text:GetStringWidth() or 80) + 18)
  self.todo = Style.Text(self.over, "GameFontHighlight", C.text)
  self.todo:SetWordWrap(false)
  self.mine = Style.Text(self.over, "GameFontHighlightSmall", C.dim) -- my points
  self.track, self.bar = Style.Rect(self.over, { 0.149, 0.176, 0.231 }, "BORDER"), Style.Rect(self.over, GREEN, "ARTWORK")
  self.track:SetHeight(4)
  self.bar:SetHeight(4)
  self.chooser = newChooser(self, opts.pick)
  self.must = newMust(self, opts.call)
  self.stamps = ns.Stamps.New(frame)
  return self
end

function MurlocTable:Relevel()
  self.level = self.frame:GetFrameLevel() or self.level
  local level = self.level
  for _, seat in ipairs(self.seats) do
    seat:SetFrameLevel(level + SEAT)
    for i, mini in ipairs(seat.minis) do mini:SetFrameLevel(level + SEAT + i) end
  end
  self.band:SetFrameLevel(level + 1)
  self.hole:SetFrameLevel(level + 1)
  self.log.frame:SetFrameLevel(level + SEAT)
  for _, f in ipairs({ self.draw, self.fits, self.mrgl, self.stop, self.played }) do f:SetFrameLevel(level + PLATE) end
  self.stock:SetFrameLevel(level + STOCK + 4)
  for i, under in ipairs(self.stock.under) do under:SetFrameLevel(level + STOCK + i - 1) end
  self.words:SetFrameLevel(level + HAND)
  self.over:SetFrameLevel(level + PICK - 10)
  self.back:SetFrameLevel(level + PICK - 5)
  self.chooser:SetFrameLevel(level + PICK)
  for _, b in ipairs(self.chooser.buttons) do b:SetFrameLevel(level + PICK + 2) end
  self.must:SetFrameLevel(level + PICK + 10)
  self.stamps:SetLevel(level + PICK + 20)
  for _, f in pairs(self.on) do if f.depth then f:SetFrameLevel(level + f.depth) end end
  return level
end

-- Which seat sits where: 1, 2, ... from the left in the order of play; 0 is me.
function MurlocTable:_around(seat)
  local me = self.m.me
  return me and (seat - me) % #self.m.names or seat
end

function MurlocTable:SetGame(tables, m)
  self.stamps:Clear()
  self.log:Clear()
  self.tables, self.m, self.picking, self.no, self.said = tables, m, nil, nil, m.st.said
  self:Resize(self.g.w, self.g.h)
end

local function put(self, region, point, x, y)
  region:ClearAllPoints()
  region:SetPoint(point, self.frame, "TOPLEFT", x, -y)
end

function MurlocTable:Resize(w, h)
  local n = self.m and #self.m.names - (self.m.me and 1 or 0) or 3
  local g = MurlocTable.Measure(w, h, n, not self.m or self.m.me ~= nil)
  self.g = g
  self.frame:SetSize(w, h)
  for i, seat in ipairs(self.seats) do
    local place = g.seats[i]
    seat:SetShown(place ~= nil)
    if place then
      put(self, seat, "TOPLEFT", place.x, place.y)
      seat:SetSize(g.sw, g.seatH)
      seat.name:SetWidth(g.sw - 48)
    end
    if self.ways[i] then
      self.ways[i]:SetShown(g.seats[i + 1] ~= nil)
      if g.seats[i + 1] then put(self, self.ways[i], "CENTER", place.x + g.sw + round(g.sg / 2), place.y + round(g.seatH / 2)) end
    end
  end
  self.log:Resize(g.logW, g.logH)
  put(self, self.log.frame, "TOPLEFT", g.logX, g.logY)
  self.stock:SetScale(g.ps)
  put(self, self.stock, "TOPLEFT", g.stockX / g.ps, g.pileY / g.ps)
  for i, under in ipairs(self.stock.under) do
    under:SetSize(g.pw, g.ph)
    put(self, under, "TOPLEFT", g.stockX - (4 - i) * 2, g.pileY - (4 - i) * 2)
  end
  self.hole:SetSize(g.pw, g.ph)
  put(self, self.hole, "TOPLEFT", g.stockX, g.pileY)
  put(self, self.left, "CENTER", g.stockX + g.pw / 2, g.pileY - 19)
  self.played:SetSize(g.pw + 12, 20)
  put(self, self.played, "CENTER", g.pileX + g.pw / 2, g.pileY - 19)
  for plate, x in pairs({ [self.draw] = g.stockX, [self.fits] = g.pileX }) do
    plate:SetSize(g.pw + 6, g.plate)
    put(self, plate, "TOPLEFT", x - 3, g.pileY + g.ph + 6)
  end
  local full = g.ph + g.plate + 6
  local callH, zoom = round(full * 0.6), g.small and 3 or 4
  self.mrgl:SetSize(g.dockW, callH)
  put(self, self.mrgl, "TOPLEFT", g.dockX, g.pileY)
  self.stop:SetSize(g.dockW, full - callH - 8)
  put(self, self.stop, "TOPLEFT", g.dockX, g.pileY + callH + 8)
  self.must:SetSize(g.dockW + 10, full + 12)
  self.must.murloc:SetSize(20 * zoom, 23 * zoom)
  put(self, self.must, "TOPLEFT", g.dockX - 6, g.pileY - 6)
  put(self, self.due, "CENTER", g.billX + g.billW / 2, g.pileY + 12)
  put(self, self.dueFor, "TOP", g.billX + g.billW / 2, g.billY + CH * g.bs + 9)
  self.barW = g.small and 280 or 400
  self.track:SetWidth(self.barW)
  put(self, self.track, "TOPLEFT", g.midX - self.barW / 2, g.statusY + 24)
  put(self, self.bar, "TOPLEFT", g.midX - self.barW / 2, g.statusY + 24)
  put(self, self.mine, "TOPRIGHT", w - 12, g.statusY + 5)
  self.band:SetSize(w - 12, h - g.handY + 9)
  put(self, self.band, "TOPLEFT", 6, g.handY - 15)
  self.back:SetSize(250, 56)
  put(self, self.back, "CENTER", w / 2, g.handY + CH * g.hs / 2)
  local cw = w - g.from - 10
  self.chooser:SetSize(cw, g.ph + g.plate + 36)
  put(self, self.chooser, "TOPLEFT", g.from, g.pileY - 26)
  local each = floor((cw - 10 - 3 * 8) / 4)
  for i, b in ipairs(self.chooser.buttons) do
    b:SetSize(each, g.ph + g.plate + 26)
    b.sign:SetSize(11 * zoom, 11 * zoom)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 5 + (i - 1) * (each + 8), -5)
  end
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
  if seat then return seat.x + 40, seat.y + g.seatH - 6 - MINI_H * g.ms, MINI_W * g.ms / CW end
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

-- The words at the lower right of a seat, and their colour.
function MurlocTable:_said(seat)
  local m, st = self.m, self.m.st
  local on = not st.over and not m.over and st.turn == seat
  if st.quit[seat] then return "dummy plays", C.faint end
  if on and st.pending > 0 then return (self.g.small and "+" or "to take +") .. due(st), RED end
  if self.tags[seat] then return self.tags[seat].text, RED end
  if st.called[seat] and #st.hands[seat] == 1 then return "Mrgl!", GOLD end
  if st.kept[seat] then return "not here", C.amber end
  local next = not on and st.owes == 0 and st.n > 2 and not st.over and Cards.Next(st) == seat
  if m.set.points > 0 then return st.points[seat] .. " pts" .. (next and not self.g.small and "  ·  next" or ""), C.dim end
  return next and "next" or "", C.dim
end

function MurlocTable:_seat(seat, cell)
  local m, st, g = self.m, self.m.st, self.g
  local hand, color, on = st.hands[seat], Places.ColorOf(m, seat), Cards.Due(st) == seat and not m.over
  local hit = on and st.pending > 0
  local by = self.picking and Cards.Choice(st, m.me, self.picking) == "player" and Cards.Between(st, m.me, seat) or nil
  cell.seat, cell.pick = seat, by
  cell:EnableMouse(by ~= nil)
  ns.Avatar.Fit(cell.name, Places.Name(self.tables, seat), firstName(self, seat), g.sw - 48)
  cell.name:SetTextColor(color[1], color[2], color[3])
  cell.count:SetText(tostring(#hand))
  local ink = #hand <= 2 and RED or C.text
  cell.count:SetTextColor(ink[1], ink[2], ink[3])
  ink = by and PANEL_PICK or hit and PANEL_HIT or on and PANEL_ON or PANEL
  cell.fill:SetVertexColor(ink[1], ink[2], ink[3], 1)
  ink = by and GOLD or hit and RED or on and C.accent or EDGE
  cell.border(ink[1], ink[2], ink[3], 1)
  local sub, tone = self:_said(seat)
  if by then sub, tone = "take", GOLD end
  cell.sub:SetText(sub)
  cell.sub:SetTextColor(tone[1], tone[2], tone[3])
  cell.sign:SetShown(by ~= nil)
  local n, open = min(#hand, MINIS), st.over and Cards.Sorted(hand)
  local step = n > 1 and min(13, (g.sw - 24 - MINI_W * g.ms - (g.small and 40 or 74)) / (n - 1)) or 0
  for i = 1, max(n, #cell.minis) do
    local mini = cell.minis[i]
    if not mini then
      mini = newMini(cell)
      mini:SetFrameLevel(self.level + SEAT + i)
      cell.minis[i] = mini
    end
    mini:SetShown(i <= n)
    if i <= n then
      mini:SetScale(g.ms)
      mini:ClearAllPoints()
      mini:SetPoint("BOTTOMLEFT", (10 + round((i - 1) * step)) / g.ms, 6 / g.ms)
      dressMini(mini, open and open[i] or nil)
    end
  end
end

-- What happened, as words over the table.
function MurlocTable:_show(e)
  local g, m, st = self.g, self.m, self.m.st
  local seat, mine = g.seats[self:_around(e.seat)], e.seat == m.me
  if e.seat == 0 then seat = nil end
  local x, below = seat and seat.x + g.sw / 2 or g.midX, seat and seat.y + g.seatH + (g.small and 12 or 18) or g.statusY - (g.small and 14 or 24)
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
      x = x - 24, y = below, after = 0.3, ["for"] = 2.1 })
    if seat then self.stamps:Flash(seat.x, seat.y, g.sw, g.seatH, RED) end
  elseif e.what == "call" then
    self.stamps:Show({ text = "Mrgl!", size = 22, color = GOLD, x = mine and g.dockX + g.dockW / 2 or x, y = mine and g.pileY - 8 or below, ["for"] = 1.5 })
  elseif e.what == "skipped" then
    self.stamps:Show({ text = mine and "You miss a turn" or "Misses a turn", size = 18, x = x, y = below, after = 0.25 })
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
  self.stock:EnableMouse(can or stop)
  self.stock:Glow(can and (pend and RED or none and GOLD or TEAL) or nil)
  for i, under in ipairs(self.stock.under) do under:SetShown(rests > 4 - i) end
  self.hole:SetShown(rests == 0)
  self.hole.sign:SetShown(empty)
  self.left:SetText(#st.stock .. " left")
  self.played.text:SetText((Cards.Played(st)) .. " played")
  local zoom = g.small and 1 or 1.5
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
  write(self.dueFor, pend, st.turn == m.me and Style.Colored("for you", RED) or "for " .. Style.Colored(firstName(self, st.turn), Places.ColorOf(m, st.turn)))
  self:_dock(can, stop, none)
  Gradient(self.felt, { FELT[2][1] * 0.8 + school[2][1] * 0.2, FELT[2][2] * 0.8 + school[2][2] * 0.2, FELT[2][3] * 0.8 + school[2][3] * 0.2 }, FELT[1])
  local art = Art.TEXTURE.Card_way
  for _, way in ipairs(self.ways) do
    Art.Set(way, "Card_way")
    if st.dir < 0 then way:SetTexCoord(art.right, art.left, art.top, art.bottom) end
  end
  local color = pend and RED or C.accent
  self.band:SetShown(mine)
  self.band.fill:SetVertexColor(color[1], color[2], color[3], 0.14)
  self.band.border(color[1], color[2], color[3], 0.9)
  write(self.mine, m.me ~= nil and m.set.points > 0, "You " .. (m.me and st.points[m.me] or 0) .. " / " .. m.set.points)
end

-- Beside the pile, what I do without a card: call, end the turn; and I am here again.
function MurlocTable:_dock(can, stop, none)
  local g, m, st = self.g, self.m, self.m.st
  local me, small = m.me, g.small
  self.mrgl:SetShown(me ~= nil)
  self.stop:SetShown(stop and #st.stock > 0)
  self.stop:Set(none and not can and "wanted" or "ready", "Act_end", small and 1.5 or 2, "END TURN", #st.drew > 1 and "keep the cards" or "keep the card", SKY.turn)
  self.must:SetShown(me ~= nil and st.owes == me and not m.away and not st.over)
  self.back:SetShown(m.away == true and not m.over and not st.over)
  self.back:Set("wanted", "Card_murloc", 2, "I'M BACK", "a dummy plays for you", SKY.turn)
  if not me then return end
  local called = #st.hands[me] <= 2 and not st.over and (m.calling or st.called[me])
  local awake = not called and self.myTurn and not self.picking and not none and Murlocs.CanCall(m)
  if called then self.mrgl:Set("ready", "Card_shout", small and 2 or 3, "CALLED!")
  elseif awake then self.mrgl:Set("wanted", "Card_murloc", small and 2 or 3, "CALL MRGL!")
  else self.mrgl:Set("asleep", "Card_asleep", small and 1 or 2, "Mrgl!") end
  self.mrgl:EnableMouse(awake)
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
  if m.me then self:_mark(still) end
  for seat = 1, #m.names do
    local at = self:_around(seat)
    if at > 0 then self:_seat(seat, self.seats[at]) end
  end
  self:_middle()
  self:_pile(still)
  self:_bill(still)
  if m.me then self:_hand(still) end
  self:_remember(still)
  for _, f in pairs(self.on) do
    if f.stamp ~= self.stamp and not f.leaves then self:_drop(f) end
  end
  self.log:Set(st, function(seat) return firstName(self, seat) end, function(seat) return Places.ColorOf(m, seat) end)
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
  local g, y = self.g, -(self.g.statusY + 11)
  self.todo:SetText(text)
  self.badge:SetShown(badge == true)
  local aside = badge and (self.badge:GetWidth() or 80) + 10 or 0
  local width = (self.todo:GetStringWidth() or 0) + aside
  local x = round(clamp(g.midX - width / 2, g.from, max(g.from, g.w - width - 8)))
  if badge then
    local color = self.m.st.pending > 0 and RED or C.accent
    self.badge.fill:SetVertexColor(color[1], color[2], color[3], 1)
    self.badge:ClearAllPoints()
    self.badge:SetPoint("LEFT", self.frame, "TOPLEFT", x, y)
  end
  self.todo:ClearAllPoints()
  self.todo:SetPoint("LEFT", self.frame, "TOPLEFT", x + aside, y)
end

-- The time left: at whoever is due, and mine above my hand.
function MurlocTable:Clock(bright)
  local m, st, g = self.m, self.m.st, self.g
  local left, of = Murlocs.Clock(self.tables, m)
  local share, on = clamp(left / of, 0, 1), not m.over and Cards.Due(st)
  for seat = 1, #m.names do
    local cell = self.seats[self:_around(seat)]
    if cell then
      cell.bar:SetShown(on == seat and share > 0)
      cell.bar:SetWidth(max(1, (g.sw - 2) * share))
    end
  end
  self.track:SetShown(self.myTurn)
  self.bar:SetShown(self.myTurn)
  self.bar:SetWidth(max(1, self.barW * share))
  local color = left <= 4 and RED or left <= 8 and GOLD or GREEN
  self.bar:SetVertexColor(color[1], color[2], color[3], 1)
  self.must.bar:SetWidth(max(1, (g.dockW + 4) * share))
  color = bright and WHITE or GOLD
  self.must.edge:SetVertexColor(color[1], color[2], color[3], 1)
  for _, plate in ipairs({ self.draw, self.mrgl, self.stop, self.back }) do plate:Beat(bright) end
end
