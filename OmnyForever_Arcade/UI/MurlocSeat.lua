-- Arcade: a player at the table of Crazy Murlocs: their murloc, their name, the backs of their cards and how many, their last move. Whoever
-- is on turn has a golden pennant, whoever comes next a hollow one; both point the way play runs. The gold is the clock: it runs out
-- towards the point.
--   local p = Seat.Pennant(parent)     a frame without a mouse; the caller places it
--   p:Set(def)       kind ("turn", "soon", nil: only the murloc), pos (0: lies along the table, -1 or 1: hangs at the left or right side), forward
--                    (1: to the right or down, -1), w, h, z (0 the smallest window, 1 the usual one), head (the murloc's size), look, face, dir, label
--   p:Time(share, seconds)             what is left, while kind is "turn"
--   local s = Seat.New(parent, onPick) a Button
--   s:Place(g, seat)                   a seat of Board.Measure
--   s:Set(def)       look, face, color, name, short, points (nil: none), cards (number), open (their ids, once all is over), few, kind, dir, pick
--                    (then a click gives it to onPick), move { before, card, color, after }
--   s:Relevel(level)
local _, ns = ...

local Style, Art, Cards, Board = ns.Style, ns.Art, ns.MurlocCards, ns.MurlocBoard
local Gradient = ns.Poster.Gradient
local floor, max, min = math.floor, math.max, math.min

local Seat = {}
ns.MurlocSeat = Seat

local WHITE, GOLD, RED, CREAM = { 1, 1, 1 }, { 1, 0.878, 0.392 }, { 1, 0.596, 0.506 }, { 1, 0.914, 0.808 }
local INK = { 0.039, 0.027, 0.086 }
Seat.GOLD, Seat.RED, Seat.CREAM = GOLD, RED, CREAM
Seat.LOW = 5 -- so many seconds before the end the cloth turns red
Seat.MINI_W, Seat.MINI_H, Seat.MINIS = 24, 34, 24 -- the backs; so many at most
local MINI_W, MINI_H, MINIS = Seat.MINI_W, Seat.MINI_H, Seat.MINIS
local LOOK = {
  turn = { cloth = { 0.365, 0.204, 0.137 }, rim = { 1, 0.945, 0.678 }, word = WHITE, edge = 2 },
  soon = { cloth = { 0.071, 0.141, 0.227 }, rim = { 0.612, 1, 1 }, word = { 0.667, 0.965, 0.953 }, edge = 3 },
  later = { word = { 1, 0.875, 0.541 } },
}
local GOLDEN, LATE, LATE_RIM = { 1, 0.788, 0.271 }, { 1, 0.478, 0.302 }, { 1, 0.690, 0.549 }

local function round(n) return floor(n + 0.5) end
local function lerp(a, b, t) return a + (b - a) * t end
local function tint(tex, c) tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end

-- Text with a dark outline, in a size of its own.
function Seat.Words(parent, color)
  local text = Style.Text(parent, "GameFontHighlight", color)
  text:SetWordWrap(false)
  function text:Size(size, flags)
    size = max(8, round(size))
    if self.size == size then return end
    self.size = size
    self:SetFont(ns.SolitaireTable.Font(), size, flags or "OUTLINE")
  end
  text:Size(12)
  return text
end

-- The pennant -------------------------------------------------------------------------------------------

local Pennant = {}
Pennant.__index = Pennant

-- Puts tex over the part from a to b along the pennant (0: its end, length: its point), from side c to d across.
function Pennant:_along(tex, a, b, c, d)
  local def = self.def
  local all = def.pos == 0 and def.w or def.h
  if def.forward < 0 then a, b = all - b, all - a end
  tex:ClearAllPoints()
  if def.pos == 0 then
    tex:SetPoint("TOPLEFT", a, -c)
    tex:SetSize(max(0.01, b - a), d - c)
  else
    tex:SetPoint("TOPLEFT", c, -a)
    tex:SetSize(d - c, max(0.01, b - a))
  end
end

-- The point, from share f of it on.
function Pennant:_point(tex, name, f)
  local def, room, tip = self.def, self.room, self.tip
  local l, r, t, b = Board.Piece(tex, def.pos == 0 and name or name == "tip" and "down" or "downRim")
  if def.pos == 0 then
    l = l + (r - l) * f
    if def.forward < 0 then l, r = r, l end
  else
    t = t + (b - t) * f
    if def.forward < 0 then t, b = b, t end
  end
  tex:SetTexCoord(l, r, t, b)
  self:_along(tex, room + tip * f, room + tip, 0, def.pos == 0 and def.h or def.w)
end

function Pennant:Set(def)
  self.def = def
  local look = LOOK[def.kind or "later"]
  local flat = def.pos == 0
  local long, across = flat and def.w or def.h, flat and def.h or def.w
  self:SetSize(def.w, def.h)
  self.tip = flat and lerp(13, 19, def.z) or lerp(11, 16, def.z)
  self.room = long - self.tip
  local room, big = self.room, def.kind ~= nil
  for _, part in ipairs(self.parts) do part:SetShown(big) end
  self.gold:SetShown(def.kind == "turn")
  self.goldTip:SetShown(def.kind == "turn")
  if big then
    self:_along(self.cloth, 0, room, 0, across)
    self:_point(self.clothTip, "tip", 0)
    tint(self.cloth, look.cloth)
    tint(self.clothTip, look.cloth)
    self:_along(self.ends, 0, look.edge, 0, across)
    self:_along(self.one, look.edge, room, 0, look.edge)
    self:_along(self.two, look.edge, room, across - look.edge, across)
    self:_point(self.rim, "rim", 0)
    self:_rim(look.rim)
  end
  -- The murloc at the end, the word before the point.
  local text = def.label and (flat and min(lerp(36, 52, def.z), room * 0.48) or lerp(14, 18, def.z)) or 0
  local head = max(12, floor((big or text > 0) and min(def.head, room - text) or def.head))
  local share = def.label and room - text or long
  local mid = share / 2
  if def.forward < 0 then mid = long - mid end
  if not def.label then mid = long / 2 end
  self.pic:SetSize(head, head)
  self.pic:ClearAllPoints()
  if flat then self.pic:SetPoint("BOTTOM", self, "BOTTOMLEFT", mid, big and 1 or 0) else self.pic:SetPoint("CENTER", self, "TOP", 0, -mid) end
  self.pic:Set(def.look, def.face, def.dir, head < 28)
  self.pic:Shade(def.face == "asleep" and 0.78 or 1)
  self.word:SetShown(def.label ~= nil)
  if def.label then
    local at = room - text / 2
    if def.forward < 0 then at = long - at end
    self.word:ClearAllPoints()
    if flat then self.word:SetPoint("CENTER", self, "LEFT", at, 0) else self.word:SetPoint("CENTER", self, "TOP", 0, -at) end
    if def.kind == "turn" then self.word:Size(min(lerp(15, 23, def.z), flat and text / 1.35 or text + 5)) else self.word:Size(min(lerp(12, 17, def.z), flat and text / 2.6 or def.w / 3.2)) end
    self.word:SetText(def.label)
    self.word:SetTextColor(look.word[1], look.word[2], look.word[3])
  end
  if def.kind == "turn" then self:Time(self.share or 1, self.seconds or 99) end
end

function Pennant:_rim(color) for _, part in ipairs({ self.ends, self.one, self.two, self.rim }) do tint(part, color) end end

function Pennant:Time(share, seconds)
  self.share, self.seconds = share, seconds
  if not self.def or self.def.kind ~= "turn" then return end
  local def, room, tip = self.def, self.room, self.tip
  local gone, late = (room + tip) * (1 - share), seconds <= Seat.LOW
  self.gold:SetShown(gone < room)
  self:_along(self.gold, min(gone, room), room, 0, def.pos == 0 and def.h or def.w)
  local f = max(0, (gone - room) / tip)
  self.goldTip:SetShown(f < 0.98)
  if f < 0.98 then self:_point(self.goldTip, "tip", f) end
  tint(self.gold, late and LATE or GOLDEN)
  tint(self.goldTip, late and LATE or GOLDEN)
  self:_rim(late and LATE_RIM or LOOK.turn.rim)
  self.word:SetText(tostring(seconds))
end

function Seat.Pennant(parent)
  local f = CreateFrame("Frame", nil, parent)
  for k, v in pairs(Pennant) do if type(v) == "function" then f[k] = v end end
  local function part(layer, sub)
    local tex = Style.Rect(f, WHITE, layer)
    tex:SetDrawLayer(layer, sub or 0)
    return tex
  end
  f.cloth, f.clothTip, f.gold, f.goldTip = part("BACKGROUND"), part("BACKGROUND"), part("BORDER"), part("BORDER")
  f.ends, f.one, f.two, f.rim = part("ARTWORK"), part("ARTWORK"), part("ARTWORK"), part("ARTWORK")
  f.parts = { f.cloth, f.clothTip, f.ends, f.one, f.two, f.rim }
  f.pic = ns.MurlocPic.New(f, 32)
  f.word = Seat.Words(f, WHITE)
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
  self.name:Size(lerp(11, 13, min(1, g.z)))
  self.count:Size(g.small and 15 or 18)
end

function Place:Set(def)
  local g, seat = self.g, self.seat
  local z, flat = min(1, g.z), seat.pos == 0
  self.pick = def.pick
  self:EnableMouse(def.pick ~= nil)
  self.choose:SetShown(def.pick ~= nil)
  local forward = flat and def.dir or seat.pos * def.dir
  local w, h = flat and min(seat.w, seat.head + lerp(64, 96, z)) or seat.face - 4, flat and seat.head or seat.h - 4
  self.pennant:Set({ kind = def.kind, pos = seat.pos, forward = forward, w = round(w), h = round(h), z = z, head = seat.head, look = def.look, face = def.face,
    dir = flat and forward or -seat.pos * def.dir, label = def.kind == "turn" and "" or def.kind == "soon" and "NEXT" or nil })
  self.pennant:ClearAllPoints()
  if flat then self.pennant:SetPoint("TOP", 0, -g.line) elseif seat.pos < 0 then self.pennant:SetPoint("LEFT") else self.pennant:SetPoint("RIGHT") end
  local mid = seat.start + seat.room / 2
  local points = def.points and " |cffffeacb" .. def.points .. "|r" or ""
  ns.Avatar.Fit(self.name, def.name .. points, def.short .. points, seat.room)
  self.name:SetTextColor(def.color[1], def.color[2], def.color[3])
  self.name:ClearAllPoints()
  self.name:SetPoint("CENTER", self, "TOPLEFT", mid, -(flat and g.line / 2 or seat.my - 2 - g.line / 2))
  local x, step, nx = Board.Fan(g, seat, def.cards)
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
      mini:SetPoint("TOPLEFT", (x + (i - 1) * step) / scale, -seat.my / scale)
      dressMini(mini, def.open and def.open[i] or nil)
    end
  end
  self.x = x
  self.count:SetText(tostring(def.cards))
  local ink = def.few and RED or CREAM
  self.count:SetTextColor(ink[1], ink[2], ink[3])
  self.count:ClearAllPoints()
  self.count:SetPoint("LEFT", self, "TOPLEFT", nx, -(seat.my + seat.mh / 2))
  self.move:ClearAllPoints()
  self.move:SetPoint("CENTER", self, "TOPLEFT", mid, -(seat.my + seat.mh + 3 + g.chip / 2))
  self.move:Set(def.move, g.small and 10 or 12)
end

function Place:Relevel(level)
  self:SetFrameLevel(level)
  self.pennant:SetFrameLevel(level + 1)
  self.pennant.pic:SetFrameLevel(level + 2)
  for i, mini in ipairs(self.minis) do mini:SetFrameLevel(level + i) end
  self.move:SetFrameLevel(level + 1)
  self.move.chip:SetFrameLevel(level + 2)
  self.choose:SetFrameLevel(level + MINIS + 1)
end

function Seat.New(parent, onPick)
  local f = CreateFrame("Button", nil, parent)
  for k, v in pairs(Place) do f[k] = v end
  f.pennant = Seat.Pennant(f)
  f.name, f.count, f.move, f.minis = Seat.Words(f, CREAM), Seat.Words(f, CREAM), Seat.Move(f), {}
  f.choose = CreateFrame("Frame", nil, f) -- around whoever may be picked
  f.choose:SetAllPoints()
  Style.Fill(f.choose, { GOLD[1], GOLD[2], GOLD[3], 0.10 })
  Style.Border(f.choose, GOLD)
  Style.Highlight(f, 0.2)
  f:SetScript("OnClick", function() if f.pick then onPick(f.pick) end end)
  f:EnableMouse(false)
  return f
end
Seat.INK = INK
