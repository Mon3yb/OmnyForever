-- Arcade: a player at the table of Crazy Murlocs: their murloc, their name, the backs of their cards and in large how many, their last move. Whoever
-- is on turn is larger, has the name on gold and a mug of beer: it is the clock, and drunk empty; the others sit in the dark.
--   local m = Seat.Mug(parent)         a frame without a mouse
--   m:Fit(zoom, left)                  so large are its pixels; left: the handle is on that side
--   m:Time(share, seconds)             how full it is; m.text (Seat.Words) gets the seconds: on the mug, unless the caller places it
--   local s = Seat.New(parent, onPick) a Button
--   s:Place(g, seat)                   a seat of Board.Measure
--   s:Set(def)       look, face, color, name, short, points (nil: none), cards (number), open (their ids, once all is over), few, kind ("turn", "soon": is
--                    next, nil), dir, light (how bright the murloc is, 0 to 1), pick (then a click gives it to onPick, and the number of cards
--                    becomes a back to take), least (it is the smallest hand), move { before, card, color, after }
--   s:Time(share, seconds)             while kind is "turn"
--   s:Relevel(level)
local _, ns = ...

local Style, Art, Cards, Board = ns.Style, ns.Art, ns.MurlocCards, ns.MurlocBoard
local Gradient = ns.Poster.Gradient
local floor, max, min = math.floor, math.max, math.min

local Seat = {}
ns.MurlocSeat = Seat

local WHITE, GOLD, RED, CREAM = { 1, 1, 1 }, { 1, 0.878, 0.392 }, { 1, 0.596, 0.506 }, { 1, 0.914, 0.808 }
local FEW = { 1, 0.541, 0.439 } -- one card or two
local INK = { 0.039, 0.027, 0.086 }
Seat.GOLD, Seat.RED, Seat.CREAM = GOLD, RED, CREAM
Seat.LOW = 5 -- so many seconds before the end the beer turns red
Seat.MINI_W, Seat.MINI_H, Seat.MINIS = 24, 34, 24 -- the backs; so many at most
local MINI_W, MINI_H, MINIS = Seat.MINI_W, Seat.MINI_H, Seat.MINIS
local PLATE = { { 0.949, 0.694, 0.235 }, { 1, 0.906, 0.580 }, { 0.165, 0.071, 0.102 } } -- gold: its foot, its top, the ink on it
Seat.PLATE = PLATE
local BEER = { { 0.910, 0.576, 0.141 }, { 1, 0.835, 0.353 } }
local STALE = { { 0.800, 0.200, 0.145 }, { 1, 0.541, 0.361 } } -- for the last seconds
local FILL = { x = 2, y = 3, w = 12, h = 15 } -- the room in the mug's picture, from below

local function round(n) return floor(n + 0.5) end

-- Text with a dark outline, in a size of its own.
function Seat.Words(parent, color)
  local text = Style.Text(parent, "GameFontHighlight", color)
  text:SetWordWrap(false)
  function text:Size(size)
    size = max(8, round(size))
    if self.size == size then return end
    self.size = size
    self:SetFont(ns.SolitaireTable.Font(), size, self.plain and "" or "OUTLINE")
  end
  -- In ink on gold, without the outline.
  function text:Plain(on)
    if self.plain == on then return end
    self.plain = on
    self:SetFont(ns.SolitaireTable.Font(), self.size, on and "" or "OUTLINE")
    self:SetShadowOffset(on and 0 or 1, on and 0 or -1)
  end
  text:Size(12)
  return text
end

-- Fills f with gold; returns the fill, so it can be painted anew.
function Seat.Gold(f)
  Style.Fill(f, PLATE[3])
  local fill = Style.Rect(f, WHITE, "BORDER")
  fill:SetPoint("TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMRIGHT", -1, 1)
  Gradient(fill, PLATE[1], PLATE[2])
  return fill
end

-- The mug ----------------------------------------------------------------------------------------------------

local Mug = {}

function Mug:Fit(zoom, left)
  self.zoom, self.left = zoom, left
  self:SetSize(Board.MUG_W * zoom, Board.MUG_H * zoom)
  local l, r, t, b = Board.Piece(self.glass, "mug")
  if left then l, r = r, l end
  self.glass:SetTexCoord(l, r, t, b)
  self.beer:ClearAllPoints()
  self.beer:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT", (left and -1 or 1) * FILL.x * zoom, FILL.y * zoom)
  self.beer:SetWidth(FILL.w * zoom)
  self.foam:SetSize(FILL.w * zoom, 4 * zoom)
  self.shine:ClearAllPoints()
  self.shine:SetPoint("BOTTOMLEFT", self.beer, "BOTTOMLEFT", 2 * zoom, zoom)
  self.shine:SetWidth(zoom)
  self.text:ClearAllPoints()
  self.text:SetPoint("CENTER", self, "LEFT", (left and 12 or 8) * zoom, -zoom)
  if self.share then self:Time(self.share, self.seconds) end
end

function Mug:Time(share, seconds)
  self.share, self.seconds = share, seconds
  local high, late = max(0.01, FILL.h * self.zoom * share), seconds <= Seat.LOW
  self.beer:SetHeight(high)
  self.shine:SetHeight(max(0.01, high - 3 * self.zoom))
  self.foam:SetShown(share > 0.02)
  if self.late ~= late then
    self.late = late
    local color = late and STALE or BEER
    Gradient(self.beer, color[1], color[2])
  end
  self.text:SetText(tostring(seconds))
end

function Seat.Mug(parent)
  local f = CreateFrame("Frame", nil, parent)
  for k, v in pairs(Mug) do f[k] = v end
  f.glass = f:CreateTexture(nil, "BACKGROUND")
  f.glass:SetAllPoints()
  f.beer = Style.Rect(f, WHITE, "BORDER")
  f.shine = Style.Rect(f, { 1, 1, 1, 0.45 }, "ARTWORK")
  f.foam = f:CreateTexture(nil, "ARTWORK", nil, 2)
  Board.Piece(f.foam, "foam")
  f.foam:SetPoint("BOTTOM", f.beer, "TOP", 0, -1)
  f.text = Seat.Words(f, WHITE)
  f:Fit(1)
  return f
end

-- The backs -----------------------------------------------------------------------------------------------

local function newMini(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(MINI_W, MINI_H)
  Style.Fill(f, { 0.498, 0.863, 0.776 })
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

-- What somebody did: words, the card, words, all in the middle of a line.
function Seat.Move(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(1, 15)
  f.before, f.after, f.chip = Seat.Words(f, CREAM), Seat.Words(f, CREAM), ns.MurlocLog.Chip(f)
  function f:Set(move, size)
    local w, parts = 0, {}
    self.before:Size(size)
    self.after:Size(size)
    self.before:SetText(move and move.before or "")
    self.after:SetText(move and move.after or "")
    self.chip:SetShown(move ~= nil and move.card ~= nil)
    for _, key in ipairs({ "before", "after" }) do if move and move[key] then parts[key] = floor(self[key]:GetStringWidth() or 10) end end
    if move and move.card then parts.chip = self.chip:Set(move.card, move.color) end
    for _, key in ipairs({ "before", "chip", "after" }) do
      if parts[key] then
        self[key]:ClearAllPoints()
        self[key]:SetPoint("LEFT", w, 0)
        w = w + parts[key] + 4
      end
    end
    self:SetWidth(max(1, w - 4))
  end
  return f
end

-- The seat -------------------------------------------------------------------------------------------------

local Place = {}

function Place:Place(g, seat)
  self.g, self.seat = g, seat
  self:SetSize(seat.w, seat.h)
  self.name:Size(g.lerp(11, 13))
  self.count:Size(g.digits)
  local c = seat.count
  self.count:ClearAllPoints()
  self.count:SetPoint("CENTER", self, "TOPLEFT", c.x + c.w / 2, -(c.y + c.h / 2))
  -- The back that stands for a hand to take lies where the number stands.
  local h = round(seat.pos == 0 and g.lerp(32, 44) or min(g.lerp(30, 42), seat.mh + 8))
  local w = max(c.w, round(h * 0.82))
  self.back:SetSize(w, h)
  self.back.x = seat.pos == 0 and c.x or seat.pos < 0 and seat.start - 2 or seat.start + seat.room - w + 2
  self.back.y = seat.pos == 0 and g.rim - h - 1 or seat.my - 1
  self.back.text:Size(h * 0.62)
  self.back.star:SetSize(g.small and 11 or 14, g.small and 11 or 14)
end

-- While the mouse is on somebody whose hand may be taken: the back rises, and says so.
function Place:Over(on)
  on = on and self.pick ~= nil
  local back = self.back
  back:ClearAllPoints()
  back:SetPoint("TOPLEFT", back.x, -(back.y - (on and 4 or 0)))
  if on then Gradient(back.sky, { 0.165, 0.639, 0.612 }, { 0.114, 0.416, 0.486 }) else Gradient(back.sky, { 0.110, 0.416, 0.424 }, { 0.071, 0.247, 0.322 }) end
  local edge = (on or self.least) and GOLD or WHITE
  back.edge:SetVertexColor(edge[1], edge[2], edge[3], 1)
  self.wash:SetShown(on)
  if self.pick then self.move:Set(on and { before = Style.Colored("Take", GOLD) } or nil, self.g.small and 10 or 12) self:_move() end
end

-- What they did, below their cards.
function Place:_move()
  local g, seat = self.g, self.seat
  local side = seat.pos == 0 and "" or seat.pos < 0 and "LEFT" or "RIGHT"
  self.move:ClearAllPoints()
  self.move:SetPoint(side == "" and "CENTER" or side, self, "TOPLEFT", side == "" and seat.w / 2 or seat.start + (side == "RIGHT" and seat.room or 0), -(seat.my + seat.mh + 3 + g.chip / 2))
end

function Place:Set(def)
  local g, seat = self.g, self.seat
  local flat, on = seat.pos == 0, def.kind == "turn"
  self.pick, self.least = def.pick, def.least
  self:EnableMouse(def.pick ~= nil)
  local size = round(on and seat.big or seat.head)
  local wide = flat and 0 or max(size, seat.face) / 2 - 1
  local x = flat and seat.hx or seat.pos < 0 and wide or seat.w - wide
  local y = flat and (on and g.rim + 7 - size or g.line) or (seat.h - size) / 2 - (on and 3 or 0)
  self.pic:SetSize(size, size)
  self.pic:ClearAllPoints()
  self.pic:SetPoint("TOPLEFT", round(x - size / 2), -round(y))
  -- At the far end they look the way play runs, at the sides always to the table.
  self.pic:Set(def.look, def.face, flat and def.dir or -seat.pos, size < 28)
  self.pic:Shade(def.light)
  self.mug:SetShown(on)
  if on then
    local zoom = g.lerp(1.5, 2)
    local mw, mh = Board.MUG_W * zoom, Board.MUG_H * zoom
    self.mug.text:Size(g.lerp(15, 19))
    self.mug:Fit(zoom, seat.pos <= 0)
    local mx = flat and x - seat.big / 2 - mw + 4 or seat.pos < 0 and max(0, x - mw / 2 - 4) or x - mw / 2 + 4
    self.mug:ClearAllPoints()
    self.mug:SetPoint("TOPLEFT", round(mx), -round(flat and g.rim - mh + 6 or seat.h - mh + 5))
  end
  local points = def.points and (on and " |cff5c2f16" or " |cffffeacb") .. def.points .. "|r" or ""
  self.name:Size(g.lerp(11, 13))
  ns.Avatar.Fit(self.name, def.name .. points, def.short .. points, seat.room - (on and 12 or 0))
  local ink = on and PLATE[3] or def.color
  self.name:SetTextColor(ink[1], ink[2], ink[3])
  self.name:Plain(on)
  self.name:ClearAllPoints()
  local side, inset = flat and "CENTER" or seat.pos < 0 and "LEFT" or "RIGHT", on and 6 or 0
  self.name:SetPoint(side, self, "TOPLEFT", flat and seat.w / 2 or seat.pos < 0 and seat.start + inset or seat.start + seat.room - inset, -(flat and g.line / 2 + (on and 1 or 0) or seat.my - 2 - g.line / 2))
  self.plate:SetShown(on)
  self.plate:SetHeight(g.line + 2)
  local fan, step = Board.Fan(g, seat, def.cards)
  local n, scale = min(def.cards, MINIS), seat.mh / MINI_H
  if def.cards > MINIS then step = step * (def.cards - 1) / (MINIS - 1) end
  for i = 1, max(n, #self.minis) do
    local mini = self.minis[i]
    if not mini then
      mini = newMini(self)
      mini:SetFrameLevel((self:GetFrameLevel() or 1) + i)
      self.minis[i] = mini
    end
    mini:SetShown(i <= n)
    if i <= n then
      mini:SetScale(scale)
      mini:ClearAllPoints()
      mini:SetPoint("TOPLEFT", (fan + (i - 1) * step) / scale, -seat.my / scale)
      dressMini(mini, def.open and def.open[i] or nil)
    end
  end
  self.count:SetText(tostring(def.cards))
  self.count:SetShown(def.pick == nil)
  local few = def.few and FEW or WHITE
  self.count:SetTextColor(few[1], few[2], few[3])
  self.back:SetShown(def.pick ~= nil)
  self.back.text:SetText(tostring(def.cards))
  self.back.star:SetShown(def.least == true)
  self.move:Set(def.move, g.small and 10 or 12)
  self:_move()
  self:Over(def.pick ~= nil and self:IsMouseOver() == true)
end

function Place:Time(share, seconds) self.mug:Time(share, seconds) end

function Place:Relevel(level)
  self:SetFrameLevel(level)
  self.pic:SetFrameLevel(level + 1)
  self.front:SetFrameLevel(level + MINIS + 1)
  self.plate:SetFrameLevel(level + MINIS) -- after its parent, which takes it along
  self.mug:SetFrameLevel(level + MINIS + 2)
  self.back:SetFrameLevel(level + MINIS + 3)
  for i, mini in ipairs(self.minis) do mini:SetFrameLevel(level + i) end
  self.move:SetFrameLevel(level + MINIS + 1)
  self.move.chip:SetFrameLevel(level + MINIS + 2)
end

local function newBack(parent)
  local f = CreateFrame("Frame", nil, parent)
  local ink = Style.Fill(f, INK)
  ink:ClearAllPoints()
  ink:SetPoint("TOPLEFT", -2, 2)
  ink:SetPoint("BOTTOMRIGHT", 2, -2)
  f.edge = Style.Rect(f, WHITE, "BORDER")
  f.edge:SetAllPoints()
  f.sky = Style.Rect(f, WHITE, "ARTWORK")
  f.sky:SetPoint("TOPLEFT", 2, -2)
  f.sky:SetPoint("BOTTOMRIGHT", -2, 2)
  f.text = Seat.Words(f, WHITE)
  f.text:SetPoint("CENTER", 0, 0)
  f.star = f:CreateTexture(nil, "OVERLAY")
  Board.Piece(f.star, "star")
  f.star:SetPoint("CENTER", f, "TOPRIGHT", 0, 0)
  return f
end

function Seat.New(parent, onPick)
  local f = CreateFrame("Button", nil, parent)
  for k, v in pairs(Place) do f[k] = v end
  f.wash = Style.Fill(f, { GOLD[1], GOLD[2], GOLD[3], 0.15 }) -- while the mouse is on them, to take their hand
  f.wash:Hide()
  f.pic = ns.MurlocPic.New(f, 32)
  f.front = CreateFrame("Frame", nil, f) -- before the murloc and the backs
  f.front:SetAllPoints()
  f.name, f.count, f.move, f.minis = Seat.Words(f.front, CREAM), Seat.Words(f.front, WHITE), Seat.Move(f), {}
  f.plate = CreateFrame("Frame", nil, f.front)
  f.plate:SetPoint("LEFT", f.name, "LEFT", -6, 0)
  f.plate:SetPoint("RIGHT", f.name, "RIGHT", 6, 0)
  Seat.Gold(f.plate)
  f.mug, f.back = Seat.Mug(f.front), newBack(f)
  f:SetScript("OnClick", function() if f.pick then onPick(f.pick) end end)
  f:SetScript("OnEnter", function() f:Over(true) end)
  f:SetScript("OnLeave", function() f:Over(false) end)
  f:EnableMouse(false)
  return f
end
