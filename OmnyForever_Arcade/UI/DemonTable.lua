-- Arcade: the table of Racing Demon (Core/Middle.lua): in the middle, on top, the piles of all, four
-- times as many as there are players, by suits; below it my own cards: the demon, four columns, the
-- stock and the waste. The cards are those of the Solitaire table (UI/SolitaireTable.lua, Kit). It
-- changes nothing in the game; the window asks it for places and tells it to show them again.
--
-- A place is "s" (the stock), "w", "d", "t1" .. "t4" (as in Core/Demon.lua) or "m" (the middle).
--   local t = DemonTable.New(parent)
--   t:SetGame(m)               the round (nil: an empty table);  t:SetFaces(faces)
--   t:Resize(w, h, done), t:Layout(), t:Relevel(), t:Tick(now)
--   t:At(x, y)                 a place, and how many cards from there on (0: none to be taken)
--   t:Lift(place, n, x, y), t:Carry(x, y), t:Below(), t:Lower(), t:Mark(name, place, n), t:Unmark(name), t:Mouse()
local _, ns = ...

local Style, Art, Demon, Middle, Places, Table = ns.Style, ns.Art, ns.Demon, ns.Middle, ns.Places, ns.SolitaireTable
local Kit = Table.Kit
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local DemonTable = {}
DemonTable.__index = DemonTable
ns.DemonTable = DemonTable

local COLUMNS, SEATS = Demon.COLUMNS, 5
local CARD, COUNT, RING, HAND = 4, 40, 145, 150 -- frame levels above the table's own
DemonTable.TOP = Table.TOP
local GLOW = 0.7 -- seconds a card new in the middle shines

local function round(n) return floor(n + 0.5) end

-- Measures ------------------------------------------------------------------------------------

local function cardSize(cw, share)
  return { cw = cw, ch = round(cw * 1.3), edge = max(1, round(cw / 80)), strip = round(cw * (share and 0.32 or 0.2)) + 1,
    font = max(9, floor(cw * (share and 0.32 or 0.235))) }
end

-- The sizes for a table of w x h and n players: mid (the cards in the middle: also x, y and per row),
-- line (the y between the middle and mine), the card of mine and where everything of mine starts.
local function measure(w, h, n, share)
  local edge = max(6, min(14, floor(w * 0.012)))
  local best
  for rows = 1, 2 do
    local each = 4 * n / rows
    local room = floor((w - 2 * edge) / each) - 4
    local high = floor((h * share - rows * 9) / rows / 1.3)
    local cw = max(16, min(room, high, floor(w / 11)))
    if not best or cw > best.cw then
      best = cardSize(cw, true)
      best.rows, best.each = rows, each
    end
  end
  local g = { w = w, h = h, n = n, mid = best }
  best.stepX, best.stepY = floor(min((w - 2 * edge) / best.each, best.cw * 1.35)), best.ch + 9
  best.x, best.y = floor((w - best.each * best.stepX + best.stepX - best.cw) / 2), edge
  g.line = best.y + best.rows * best.stepY + 2
  local top = g.line + edge
  -- Mine: demon, four columns, stock and three cards of the waste in a row of 8.9 cards; a whole
  -- suit in a column must fit below each other.
  local cw = max(20, floor((w - 2 * edge) / 8.9))
  local size = cardSize(cw)
  while cw > 20 and top + size.ch + 12 * size.strip > h - 6 do
    cw = cw - 1
    size = cardSize(cw)
  end
  for key, value in pairs(size) do g[key] = value end
  g.top, g.gap, g.fan = top, max(4, round(cw * 0.12)), round(cw * 0.42)
  g.room = h - 6 - top - g.ch
  g.up = round(cw * 0.32)
  local wide = 6 * cw + 3 * g.gap + 2 * round(cw * 0.3) + cw + 2 * g.fan + g.gap
  local x = floor((w - wide) / 2)
  g.demonX = x
  x = x + cw + round(cw * 0.3)
  g.columnX = {}
  for c = 1, COLUMNS do g.columnX[c], x = x, x + cw + g.gap end
  g.stockX = x - g.gap + round(cw * 0.3)
  g.wasteX = g.stockX + cw + g.gap
  return g
end

-- The middle takes as much of the height as leaves my own cards the larger ones.
function DemonTable.Measure(w, h, n)
  local g
  for share = 30, 15, -3 do
    g = measure(w, h, n, share / 100)
    if g.mid.cw <= g.cw * 0.85 then break end
  end
  return g
end

-- How far the next card of a column lies below, for so many cards.
function DemonTable.Step(g, cards) return cards < 2 and g.up or max(1, min(g.up, floor(g.room / (cards - 1)))) end

local function pileAt(g, i) -- the corner of pile i in the middle
  local at = i - 1
  return g.mid.x + at % g.mid.each * g.mid.stepX, g.mid.y + floor(at / g.mid.each) * g.mid.stepY
end

-- Building ------------------------------------------------------------------------------------------

function DemonTable.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local g = DemonTable.Measure(860, 560, 2)
  local self = setmetatable({ frame = frame, level = frame:GetFrameLevel() or 1, cards = {}, stamp = 0, faces = "classic", g = g,
    font = g.font, strip = g.strip, fontNow = true, ys = { {}, {}, {}, {} } }, DemonTable)
  Style.Fill(frame, Art.TABLE.felt)
  self.shade = Style.Rect(frame, { 0, 0, 0, 0.18 }, "BORDER")
  self.shade:SetPoint("TOPLEFT")
  self.shade:SetPoint("TOPRIGHT")
  self.hand = CreateFrame("Frame", nil, frame)
  self.hand:SetSize(1, 1)
  -- The cards in the middle: a second lot of another size on the same frame, numbered by their pile.
  self.middle = { frame = frame, cards = {}, stamp = 0, faces = "classic", g = g.mid, font = g.mid.font, strip = g.mid.strip, fontNow = true }
  self.slots = { d = Kit.NewSlot(self), s = Kit.NewSlot(self), w = Kit.NewSlot(self), t = {}, m = {} }
  for c = 1, COLUMNS do self.slots.t[c] = Kit.NewSlot(self) end
  self.owner, self.glow, self.seen, self.shining = {}, {}, {}, {}
  for i = 1, 4 * SEATS do
    self.slots.m[i] = Kit.NewSlot(self, true)
    self.owner[i] = Style.Rect(frame, C.accent, "ARTWORK") -- whose card is on top
    local glow = CreateFrame("Frame", nil, frame)
    glow.fill = Style.Fill(glow, C.accent)
    glow:Hide()
    self.glow[i] = glow
  end
  self.counts = {}
  for _, key in ipairs({ "d", "s" }) do
    local count = CreateFrame("Frame", nil, frame)
    count.fill = Style.Fill(count, Kit.BACK.count)
    count.text = Style.Text(count, "GameFontHighlightSmall", C.text)
    count.text:SetPoint("CENTER")
    self.counts[key] = count
  end
  self.label = Style.Text(frame, "GameFontHighlightSmall", C.faint)
  self.label:SetText("Your demon")
  self.marks = { hover = Kit.NewMark(self, C.accent) }
  return self
end

-- The frame levels anew after the window was raised. Returns the table's level.
function DemonTable:Relevel()
  self.level = self.frame:GetFrameLevel() or self.level
  for _, glow in ipairs(self.glow) do glow:SetFrameLevel(self.level + 2) end
  for _, count in pairs(self.counts) do count:SetFrameLevel(self.level + COUNT) end
  for _, ring in pairs(self.marks) do ring:SetFrameLevel(self.level + RING) end
  self:Layout()
  return self.level
end

function DemonTable:SetGame(m)
  self.m, self.held = m, nil
  self.seen, self.shining = {}, {}
  self:Resize(self.g.w, self.g.h, true)
end

function DemonTable:SetFaces(faces)
  self.faces, self.middle.faces = faces, faces
  self:Resize(self.g.w, self.g.h, true)
end

function DemonTable:Resize(w, h, done)
  local g = DemonTable.Measure(w, h, self.m and #self.m.names or 2)
  self.g, self.middle.g = g, g.mid
  self.font, self.strip, self.fontNow = g.font, g.strip, done ~= false
  self.middle.font, self.middle.strip, self.middle.fontNow = g.mid.font, g.mid.strip, self.fontNow
  self.frame:SetSize(w, h)
  self.shade:SetHeight(g.line)
  Kit.PutSlot(self.slots.d, g.demonX, g.top, g.cw, g.ch)
  Kit.PutSlot(self.slots.s, g.stockX, g.top, g.cw, g.ch)
  Kit.PutSlot(self.slots.w, g.wasteX, g.top, g.cw, g.ch)
  self.label:ClearAllPoints()
  self.label:SetPoint("TOP", self.frame, "TOPLEFT", g.demonX + floor(g.cw / 2), -(g.top + g.ch + 5))
  for c, slot in ipairs(self.slots.t) do Kit.PutSlot(slot, g.columnX[c], g.top, g.cw, g.ch) end
  for i, slot in ipairs(self.slots.m) do
    local on = i <= 4 * g.n
    slot:SetShown(on)
    self.owner[i]:SetShown(false)
    if on then
      local x, y = pileAt(g, i)
      local suit = floor((i - 1) / g.n) + 1
      Kit.PutSlot(slot, x, y, g.mid.cw, g.mid.ch)
      Kit.SetSuit(slot.pip, suit, self.faces, Art.TABLE.mark, self.faces == "darkmoon" and 0.3 or 1)
      slot.pip:SetSize(Kit.SuitSize(suit, self.faces, round(g.mid.cw * 0.45)))
      self.owner[i]:ClearAllPoints()
      self.owner[i]:SetPoint("TOPLEFT", x, -(y + g.mid.ch + 1))
      self.owner[i]:SetSize(g.mid.cw, 3)
      self.glow[i]:ClearAllPoints()
      self.glow[i]:SetPoint("TOPLEFT", x - 3, 3 - y)
      self.glow[i]:SetSize(g.mid.cw + 6, g.mid.ch + 6)
    end
  end
  self:Layout()
end

-- Laying out -------------------------------------------------------------------------------------------

local function show(self, card, x, y, level, pale, hand)
  Kit.Put(self, card, x, y, level, hand)
  local f = self.cards[card.id or (card.s - 1) * 13 + card.r]
  if f.pale ~= pale then
    f.pale = pale
    f:SetAlpha(pale and 0.45 or 1)
  end
end

local function sweep(self)
  for _, f in pairs(self.cards) do
    if f.on and f.stamp ~= self.stamp then
      f.on = false
      f:Hide()
    end
  end
end

local function layoutMiddle(self)
  local m, middle = self.m, self.middle
  middle.stamp, middle.level = middle.stamp + 1, self.level
  for i, p in ipairs(m and Middle.View(m, m.me) or {}) do
    self.owner[i]:SetShown(p.r > 0 and not p.pending)
    if p.r > 0 then
      local x, y = pileAt(self.g, i)
      show(middle, { id = i, s = floor((i - 1) / self.g.n) + 1, r = p.r, up = true }, x, y, CARD, p.pending == true)
      local color = Places.ColorOf(m, p.o)
      self.owner[i]:SetVertexColor(color[1], color[2], color[3], 1)
      if not p.pending and self.seen[i] and self.seen[i] ~= p.r then
        self.glow[i].fill:SetVertexColor(color[1], color[2], color[3], 1)
        self.shining[i] = GLOW
      end
    end
    if not p.pending then self.seen[i] = p.r end
  end
  sweep(middle)
end

local function count(self, key, text, x, large)
  local f, g = self.counts[key], self.g
  f:SetShown(text ~= nil)
  if not text then return end
  f.text:SetText(text)
  f.fill:SetShown(not large)
  f:SetSize(large and 40 or #text > 1 and 24 or 18, large and 28 or 14)
  f:ClearAllPoints()
  f:SetPoint("CENTER", self.frame, "TOPLEFT", x + floor(g.cw / 2), large and -g.top - floor(g.ch / 2) or -g.top - g.ch + 10)
end

function DemonTable:Layout()
  local g, m = self.g, self.m
  self.stamp = self.stamp + 1
  self.level = self.frame:GetFrameLevel() or self.level -- a click raises the window too
  layoutMiddle(self)
  local h = m and m.hands[m.me]
  if h then
    local held = self.held
    local function left(place, pile) return #pile - (held and held.place == place and held.n or 0) end
    local n = left("d", h.demon)
    if n > 0 then show(self, h.demon[n], g.demonX, g.top, CARD, Middle.Locked(h, "d")) end
    for c = 1, COLUMNS do
      local pile, ys = h.cols[c], self.ys[c]
      local step = DemonTable.Step(g, #pile)
      for i = 1, max(#pile, #ys) do ys[i] = pile[i] and g.top + (i - 1) * step or nil end
      n = left("t" .. c, pile)
      for i = 1, n do show(self, pile[i], g.columnX[c], ys[i], CARD + i, i == #pile and Middle.Locked(h, "t" .. c)) end
    end
    if #h.stock > 0 then
      local top = h.stock[#h.stock]
      show(self, { s = top.s, r = top.r, up = false }, g.stockX, g.top, CARD)
    end
    n = left("w", h.waste)
    local first = max(1, #h.waste - (h.draw == 3 and 2 or 0))
    for i = min(first, n), n do
      if i > 0 then show(self, h.waste[i], g.wasteX + max(0, i - first) * g.fan, g.top, CARD + i - min(first, n)) end
    end
    if held then
      local pile = Demon.Pile(h, held.place)
      for i = 1, held.n do show(self, pile[#pile - held.n + i], 0, (i - 1) * held.step, HAND + i, nil, true) end
    end
    count(self, "d", tostring(#h.demon), g.demonX)
    count(self, "s", #h.stock > 0 and tostring(#h.stock) or #h.waste > 0 and "Turn\nover" or nil, g.stockX, #h.stock == 0)
  else
    count(self, "d")
    count(self, "s")
  end
  sweep(self)
  self:Unmark("hover")
end

-- Lets what is new in the middle shine for a moment.
function DemonTable:Tick(dt)
  for i, left in pairs(self.shining) do
    left = left - dt
    self.shining[i] = left > 0 and left or nil
    self.glow[i]:SetAlpha(max(0, left / GLOW))
    self.glow[i]:SetShown(left > 0)
  end
end

-- What is where ----------------------------------------------------------------------------------------------

local function inside(x, y, left, top, w, h) return x >= left and x < left + w and y >= top and y < top + h end

-- The box of the last n cards of a place (nil or 0: its top card or empty slot): x, y, w, h.
function DemonTable:Box(place, n)
  local g, h = self.g, self.m.hands[self.m.me]
  if place == "m" then return 0, 0, g.w, g.line
  elseif place == "s" then return g.stockX, g.top, g.cw, g.ch
  elseif place == "d" then return g.demonX, g.top, g.cw, g.ch
  elseif place == "w" then return g.wasteX + (h.draw == 3 and max(0, min(3, #h.waste) - 1) * g.fan or 0), g.top, g.cw, g.ch end
  local c = tonumber(place:sub(2))
  local ys = self.ys[c]
  local last = ys[#ys] or g.top
  local first = ys[#ys - max(1, n or 1) + 1] or last
  return g.columnX[c], first, g.cw, last - first + g.ch
end

function DemonTable:At(x, y)
  local g, m = self.g, self.m
  local h = m and m.hands[m.me]
  if not h then return nil end
  if y < g.line then return "m", 0 end
  if inside(x, y, self:Box("s")) then return "s", 0 end
  if inside(x, y, self:Box("w")) then return "w", #h.waste > 0 and 1 or 0 end
  if inside(x, y, self:Box("d")) then return "d", #h.demon > 0 and not Middle.Locked(h, "d") and 1 or 0 end
  for c = 1, COLUMNS do
    if x >= g.columnX[c] and x < g.columnX[c] + g.cw then
      local ys = self.ys[c]
      for i = #ys, 1, -1 do
        if y >= ys[i] and y < ys[i] + g.ch then return "t" .. c, Middle.Locked(h, "t" .. c) and 0 or #ys - i + 1 end
      end
      return "t" .. c, 0
    end
  end
end

DemonTable.Mouse = Table.Mouse

-- The hand --------------------------------------------------------------------------------------------------------

function DemonTable:Lift(place, n, x, y)
  local left, top = self:Box(place, n)
  local column = tonumber(place:match("^t(%d)$"))
  self.held = { place = place, n = n, dx = x - left, dy = y - top, x = left, y = top,
    step = column and DemonTable.Step(self.g, #self.m.hands[self.m.me].cols[column]) or 0 }
  self:Carry(x, y)
  self:Layout()
end

DemonTable.Carry, DemonTable.Lower = Table.Carry, Table.Lower

-- The places the first card in the hand lies over, the one it covers most first.
function DemonTable:Below()
  local g, h, found = self.g, self.held, {}
  local function over(place, x, y, w, height)
    local across = min(x + w, h.x + g.cw) - max(x, h.x)
    local down = min(y + height, h.y + g.ch) - max(y, h.y)
    if across > 0 and down > 0 then found[#found + 1] = { place = place, area = across * down } end
  end
  over("m", self:Box("m"))
  for c = 1, COLUMNS do over("t" .. c, self:Box("t" .. c, #self.ys[c])) end
  table.sort(found, function(a, b) return a.area > b.area end)
  for i, f in ipairs(found) do found[i] = f.place end
  return found
end

DemonTable.Mark, DemonTable.Unmark = Table.Mark, Table.Unmark
