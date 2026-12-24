-- Arcade: the table of the Solitaire window: the cards, where they lie, and what is
-- under the mouse. It knows the boards of Core/Solitaire.lua and Core/Spider.lua but
-- changes none; the window asks it for places and tells it to show the board again.
--
-- Measures are a function of the size only (Table.Measure), so no move makes the cards
-- jump to another size, and always whole numbers. A column that gets too long first
-- pushes its face-down cards together, then the others; the strip with rank and suit
-- stays free (Table.Steps). In Klondike that holds for every possible column, a Spider
-- column of more than about 20 open cards in a small window gets smaller ranks.
--
-- Every card is a frame of its own, kept by its number (1 to 52, Spider 1 to 104) with
-- what it shows and where; Layout touches only what differs. A run in the hand hangs on
-- one frame, so dragging moves that frame and nothing else.
--
--   local t = Table.New(parent)
--   t:SetBoard(st, spider)     the board to show (nil: an empty table)
--   t:Resize(w, h, done)       fonts change only with done
--   t:Layout()                 after the board changed
--   t:At(x, y)                 { "s" }, { "w" }, { "f", suit } or { "t", column }, and how many
--                              cards from there on (0: none, or not to be moved); nil beside them all
--   t:Lift(place, n, x, y), t:Carry(x, y), t:Below(), t:Lower()   a run in the hand
--   t:Mark(name, place, n), t:Unmark(name)   an outline: "hover", "from", "to"
--   t:Mouse()                  the cursor on the table
local _, ns = ...

local Style, Art, Solitaire, Spider = ns.Style, ns.Art, ns.Solitaire, ns.Spider
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Table = {}
Table.__index = Table
ns.SolitaireTable = Table

local MARK = { hover = C.accent, from = { 1, 0.808, 0.447 }, to = { 1, 0.808, 0.447 } }
local BACK = { fill = { 0.314, 0.196, 0.541 }, edge = { 0.643, 0.510, 0.871 }, line = { 0.537, 0.396, 0.784 }, count = { 0.180, 0.102, 0.337 } }
-- The suits of the third choice of faces, as the game's icons.
local ICON = { "Spell_Fire_Fire", "INV_Crown_01", "Ability_Hunter_Pet_Wolf", "Spell_Arcane_PortalStormWind" }
local CARD = Art.CARD
local INK = {
  classic = { CARD.red, CARD.red, CARD.ink, CARD.ink },
  four = { CARD.red, CARD.blue, CARD.ink, CARD.green },
  darkmoon = { { 0.66, 0.15, 0.11 }, { 0.66, 0.15, 0.11 }, { 0.12, 0.25, 0.45 }, { 0.12, 0.25, 0.45 } },
}
-- Frame levels above the table's own.
local COLUMN, COUNT, HAND, RING = 4, 20, 150, 145
Table.TOP = 180 -- where the window may put things over the cards

local function round(n) return floor(n + 0.5) end

-- Measures ------------------------------------------------------------------------------

-- The sizes for a table of w x h: cw, ch the card, gap between columns, left the first
-- column's x, top the y of the upper row (small: Spider's lower one), tab the y of the
-- columns, strip the height rank and suit need, font the rank's size.
local function measure(spider, w, h, cw)
  local g = { spider = spider, w = w, h = h, columns = spider and 10 or 7, cw = cw }
  g.gap = max(4, round(w * (spider and 0.009 or 0.014)))
  g.ch = round(g.cw * 1.3)
  g.edge = max(1, round(g.cw / 80))
  g.left = floor((w - g.columns * g.cw - (g.columns - 1) * g.gap) / 2)
  g.top = max(6, min(20, floor(h * 0.022)))
  g.small = spider and 0.6 or 1
  g.smallW, g.smallH = round(g.cw * g.small), round(g.ch * g.small)
  g.tab = g.top + g.smallH + round(g.top * 1.3)
  g.room = h - g.tab - g.ch - max(4, floor(g.top / 2)) -- how far below the first the last card may lie
  g.font = max(9, floor(g.cw * 0.235))
  g.strip = round(g.cw * 0.2) + 1
  g.down = round(g.cw * 0.135)
  g.up = round(g.cw * 0.32)
  g.fan = floor((g.cw + g.gap) / 2) -- the last three cards of the waste
  return g
end

-- As wide as the columns allow, then smaller until the longest column fits: six cards
-- down and thirteen up in Klondike, for Spider about twenty.
function Table.Measure(spider, w, h)
  local columns = spider and 10 or 7
  local gap = measure(spider, w, h, 20).gap
  local cw = max(20, floor((w - (columns - 1) * gap - 2 * max(6, gap)) / columns))
  if spider then cw = max(20, min(cw, floor((h - 50) / 5.4))) end
  local g = measure(spider, w, h, cw)
  while not spider and cw > 20 and select(2, Table.Steps(g, 6, 13)) < g.strip do
    cw = cw - 1
    g = measure(spider, w, h, cw)
  end
  return g
end

function Table.ColumnX(g, c) return g.left + (c - 1) * (g.cw + g.gap) end

-- How far the next card lies below a face-down and a face-up one, for a column with
-- so many of each.
function Table.Steps(g, down, up)
  local ups = max(0, up - 1)
  if up == 0 then down = down - 1 end -- the last card has none below it
  local d, u = g.down, g.up
  if down * d + ups * u <= g.room then return d, u end
  local least = min(d, max(2, round(g.cw * 0.04)))
  if ups > 0 then u = max(1, min(u, floor((g.room - down * least) / ups))) end
  if down > 0 then d = max(least, min(d, floor((g.room - ups * u) / down))) end
  return d, u
end

-- Cards ------------------------------------------------------------------------------------

-- The game's own font: every client language has one that knows its letters.
local function rankFont()
  local file = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
  return file or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

Table.Font = rankFont

-- A frame's outline: thickness t, to be set again when it changes.
local function outline(f, color, layer)
  local lines = {}
  for i = 1, 4 do lines[i] = Style.Rect(f, color, layer) end
  return lines
end

local function setOutline(lines, inset, t)
  local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
  for _, l in ipairs(lines) do l:ClearAllPoints() end
  top:SetPoint("TOPLEFT", inset, -inset); top:SetPoint("TOPRIGHT", -inset, -inset); top:SetHeight(t)
  bottom:SetPoint("BOTTOMLEFT", inset, inset); bottom:SetPoint("BOTTOMRIGHT", -inset, inset); bottom:SetHeight(t)
  left:SetPoint("TOPLEFT", inset, -inset); left:SetPoint("BOTTOMLEFT", inset, inset); left:SetWidth(t)
  right:SetPoint("TOPRIGHT", -inset, -inset); right:SetPoint("BOTTOMRIGHT", -inset, inset); right:SetWidth(t)
end

local function paint(texture, color, alpha) texture:SetVertexColor(color[1], color[2], color[3], alpha or 1) end

-- A suit's picture into texture, in the chosen faces.
local function setSuit(texture, suit, faces, color, alpha)
  if faces == "darkmoon" then
    texture:SetTexture("Interface\\Icons\\" .. ICON[suit])
    texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    texture:SetVertexColor(1, 1, 1, alpha or 1)
  else
    Art.Set(texture, Art.SUIT[suit])
    paint(texture, color or INK[faces][suit], alpha)
  end
end

-- Its size, size wide (the drawings are not all square).
local function suitSize(suit, faces, size)
  if faces == "darkmoon" then return size, size end
  local art = Art.TEXTURE[Art.SUIT[suit]]
  return size, round(size * art.h / art.w)
end

-- A pixel drawing at the whole multiple that comes nearest to size.
local function pixels(name, size)
  local art = Art.TEXTURE[name]
  local k = max(1, round(size / art.w))
  return art.w * k, art.h * k
end

local function newCard(self)
  local f = CreateFrame("Frame", nil, self.frame)
  f.edge = Style.Fill(f, CARD.edge, "BACKGROUND")
  f.fill = Style.Rect(f, CARD.face, "BORDER")
  f.lines = outline(f, BACK.line, "ARTWORK")
  f.rank = Style.Text(f, "GameFontNormal", CARD.ink)
  f.rank:SetShadowOffset(0, 0)
  f.rank:SetFont(rankFont(), self.g.font, "")
  f.font = self.g.font
  f.pip = f:CreateTexture(nil, "OVERLAY")
  f.big = f:CreateTexture(nil, "OVERLAY") -- the large suit, a crown, or the eye on the back
  f:Hide()
  return f
end

-- The picture of f as it should be: what it shows (s, r, up, faces) and its size.
local function dress(self, f, card)
  local g, faces = self.g, self.faces
  local looks = f.s ~= card.s or f.r ~= card.r or f.up ~= card.up or f.faces ~= faces
  local sized = f.cw ~= g.cw or f.ch ~= g.ch or f.strip ~= self.strip
  if self.font ~= f.font and self.fontNow then
    f.font = self.font
    f.rank:SetFont(rankFont(), self.font, "")
  end
  if not looks and not sized then return end
  f.s, f.r, f.up, f.faces, f.cw, f.ch, f.strip = card.s, card.r, card.up, faces, g.cw, g.ch, self.strip
  if sized then
    f:SetSize(g.cw, g.ch)
    f.fill:ClearAllPoints()
    f.fill:SetPoint("TOPLEFT", g.edge, -g.edge)
    f.fill:SetPoint("BOTTOMRIGHT", -g.edge, g.edge)
    setOutline(f.lines, 3 * g.edge + 1, g.edge)
    f.rank:ClearAllPoints()
    f.rank:SetPoint("LEFT", f, "TOPLEFT", g.edge + max(2, round(g.cw * 0.045)), -round((self.strip + g.edge) / 2))
    f.pip:ClearAllPoints()
    f.pip:SetPoint("LEFT", f.rank, "RIGHT", max(2, round(g.cw * 0.03)), 0)
  end
  local up = card.up and true or false
  local middle = up and round((g.strip + g.edge) / 2) or 0 -- below the strip, or right in the middle
  local w, h
  if up then
    local ink = INK[faces][card.s]
    f.rank:SetText(Solitaire.RANKS[card.r])
    f.rank:SetTextColor(ink[1], ink[2], ink[3])
    setSuit(f.pip, card.s, faces)
    f.pip:SetSize(suitSize(card.s, faces, round(g.cw * 0.17)))
    if card.r > 10 then
      Art.Set(f.big, "Crown")
      paint(f.big, CARD.crown)
      w, h = pixels("Crown", g.cw * 0.5)
    else
      setSuit(f.big, card.s, faces)
      w, h = suitSize(card.s, faces, round(g.cw * 0.48))
    end
  else
    Art.Set(f.big, "Eye")
    paint(f.big, { 1, 1, 1 })
    w, h = pixels("Eye", g.cw * 0.62)
  end
  f.big:SetSize(w, h)
  f.big:ClearAllPoints()
  f.big:SetPoint("TOPLEFT", floor((g.cw - w) / 2), -floor((g.ch - h) / 2) - middle)
  if looks then
    paint(f.edge, up and CARD.edge or BACK.edge)
    paint(f.fill, up and CARD.face or BACK.fill)
    f.rank:SetShown(up)
    f.pip:SetShown(up)
    for _, l in ipairs(f.lines) do l:SetShown(not up) end
  end
end

local function put(self, card, x, y, level, hand)
  local id = card.id or (card.s - 1) * 13 + card.r
  local f = self.cards[id]
  if not f then
    f = newCard(self)
    self.cards[id] = f
  end
  dress(self, f, card)
  f.stamp = self.stamp
  if f.x ~= x or f.y ~= y or f.hand ~= hand then
    f.x, f.y, f.hand = x, y, hand
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", hand and self.hand or self.frame, "TOPLEFT", x, -y)
  end
  if f:GetFrameLevel() ~= self.level + level then f:SetFrameLevel(self.level + level) end
  if not f.on then
    f.on = true
    f:Show()
  end
end

-- Building ------------------------------------------------------------------------------------

local function newSlot(self, mark)
  local s = CreateFrame("Frame", nil, self.frame)
  s.fill = Style.Fill(s, Art.TABLE.slot)
  Style.Border(s, Art.TABLE.edge)
  if mark == "K" then
    s.text = Style.Text(s, "GameFontNormal", Art.TABLE.mark)
    s.text:SetPoint("CENTER")
    s.text:SetText("K")
  elseif mark then
    s.pip = s:CreateTexture(nil, "ARTWORK")
    s.pip:SetPoint("CENTER")
  end
  s:Hide()
  return s
end

local function newMark(self, color)
  local ring = CreateFrame("Frame", nil, self.frame)
  ring:SetFrameLevel(self.level + RING)
  setOutline(outline(ring, color, "OVERLAY"), 0, 2)
  ring:Hide()
  return ring
end

function Table.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = frame, level = frame:GetFrameLevel() or 1, cards = {}, stamp = 0, faces = "classic",
    g = Table.Measure(false, 860, 600), ys = {}, steps = {} }, Table)
  self.font, self.strip, self.fontNow = self.g.font, self.g.strip, true
  Style.Fill(frame, Art.TABLE.felt)
  self.eye = frame:CreateTexture(nil, "BORDER")
  Art.Set(self.eye, "Eye")
  self.eye:SetVertexColor(1, 1, 1, 0.045)
  self.hand = CreateFrame("Frame", nil, frame)
  self.hand:SetSize(1, 1)

  self.slots = { s = newSlot(self), w = newSlot(self), f = {}, t = {}, done = {} }
  for suit = 1, 4 do self.slots.f[suit] = newSlot(self, true) end
  for c = 1, 10 do self.slots.t[c] = newSlot(self, "K") end
  for i = 1, 8 do self.slots.done[i] = newSlot(self, true) end
  self.packs = {} -- Spider's stock: a small back for every row left
  for i = 1, 5 do
    local p = CreateFrame("Frame", nil, frame)
    p:SetFrameLevel(self.level + COLUMN + i)
    Style.Fill(p, BACK.edge)
    p.fill = Style.Rect(p, BACK.fill, "BORDER")
    p.fill:SetPoint("TOPLEFT", 1, -1)
    p.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    p.eye = p:CreateTexture(nil, "ARTWORK")
    Art.Set(p.eye, "Eye")
    p.eye:SetPoint("CENTER")
    p:Hide()
    self.packs[i] = p
  end
  -- The number of cards (or rows) in the stock, over its card.
  self.count = CreateFrame("Frame", nil, frame)
  self.count:SetFrameLevel(self.level + COUNT)
  self.count.fill = Style.Fill(self.count, BACK.count)
  self.count.text = Style.Text(self.count, "GameFontHighlightSmall", C.text)
  self.count.text:SetPoint("CENTER")
  self.marks = {}
  for name, color in pairs(MARK) do self.marks[name] = newMark(self, color) end
  return self
end

-- For the table of Racing Demon (UI/DemonTable.lua), which lays the same cards out in another way.
-- Its self has frame, hand, cards, stamp, level, g, faces, font, strip and fontNow as here.
Table.Kit = { Put = put, NewSlot = newSlot, NewMark = newMark, SetSuit = setSuit, SuitSize = suitSize, Pixels = pixels, BACK = BACK }

-- The frame levels anew after the window was raised (its own has changed then, and the
-- client may have moved the others closer together). Returns the table's level.
function Table:Relevel()
  self.level = self.frame:GetFrameLevel() or self.level
  for i, p in ipairs(self.packs) do p:SetFrameLevel(self.level + COLUMN + i) end
  self.count:SetFrameLevel(self.level + COUNT)
  for _, ring in pairs(self.marks) do ring:SetFrameLevel(self.level + RING) end
  self:Layout()
  return self.level
end

-- The board and its size ------------------------------------------------------------------------

function Table:SetBoard(st, spider)
  self.held = nil
  self.st = st
  spider = spider and true or false
  if self.g.spider ~= spider then return self:Resize(self.g.w, self.g.h, true, spider) end
  self:Layout()
end

function Table:SetFaces(faces)
  self.faces = faces
  self:_slots()
  self:Layout()
end

local function putSlot(slot, x, y, w, h)
  slot:SetSize(w, h)
  slot:ClearAllPoints()
  slot:SetPoint("TOPLEFT", x, -y)
  slot:Show()
end
Table.Kit.PutSlot = putSlot

function Table:_slots()
  local g, slots = self.g, self.slots
  for _, list in ipairs({ slots.f, slots.t, slots.done, { slots.s, slots.w } }) do
    for _, slot in ipairs(list) do slot:Hide() end
  end
  for c = 1, g.columns do
    putSlot(slots.t[c], Table.ColumnX(g, c), g.tab, g.cw, g.ch)
    if self.fontNow then slots.t[c].text:SetFont(rankFont(), max(10, floor(g.cw * 0.34)), "") end
  end
  if g.spider then
    for i = 1, 8 do
      putSlot(slots.done[i], Table.ColumnX(g, i + 2) + floor((g.cw - g.smallW) / 2), g.top, g.smallW, g.smallH)
    end
    local step = max(3, round(g.smallW * 0.16))
    for i, p in ipairs(self.packs) do
      p:SetSize(g.smallW, g.smallH)
      p:ClearAllPoints()
      p:SetPoint("TOPLEFT", g.left + (i - 1) * step, -g.top)
      p.eye:SetSize(pixels("Eye", g.smallW * 0.6))
    end
    self.packStep = step
  else
    putSlot(slots.s, g.left, g.top, g.cw, g.ch)
    putSlot(slots.w, Table.ColumnX(g, 2), g.top, g.cw, g.ch)
    for suit = 1, 4 do
      local slot = slots.f[suit]
      putSlot(slot, Table.ColumnX(g, 3 + suit), g.top, g.cw, g.ch)
      setSuit(slot.pip, suit, self.faces, Art.TABLE.mark, self.faces == "darkmoon" and 0.3 or 1)
      slot.pip:SetSize(suitSize(suit, self.faces, round(g.cw * 0.4)))
    end
  end
  local w, h = pixels("Eye", min(g.w * 0.34, g.h * 0.4))
  self.eye:SetSize(w, h)
  self.eye:ClearAllPoints()
  self.eye:SetPoint("TOPLEFT", floor((g.w - w) / 2), -(g.h - h - floor(g.h * 0.05)))
end

-- A new size (whole numbers). The fonts wait for the end of the sizing (done).
function Table:Resize(w, h, done, spider)
  if spider == nil then spider = self.g.spider end
  self.g, self.fontNow = Table.Measure(spider, w, h), done ~= false
  self.frame:SetSize(w, h)
  self:_slots()
  self:Layout()
end

-- Laying out ----------------------------------------------------------------------------------------

-- The y of every card of column c, in a list that is used again.
local function columnY(self, c)
  local g, pile, ys = self.g, self.st.tab[c], self.ys[c] or {}
  self.ys[c] = ys
  local down = 0
  for i = 1, #pile do if not pile[i].up then down = down + 1 end end
  local d, u = Table.Steps(g, down, #pile - down)
  local y = g.tab
  for i = 1, #pile do
    ys[i] = y
    y = y + (i <= down and d or u)
  end
  for i = #pile + 1, #ys do ys[i] = nil end
  self.steps[c] = u
  return ys, #pile - down > 1 and u or nil
end

local function heldIn(self, kind, at)
  local h = self.held
  return h and h.place[1] == kind and h.place[2] == at and h.n or 0
end

local function layoutTop(self)
  local g, st = self.g, self.st
  for _, p in ipairs(self.packs) do p:Hide() end -- a game of Spider may have been on the table
  local n = #st.stock
  if n > 0 then put(self, st.stock[n], g.left, g.top, COLUMN) end
  local x = Table.ColumnX(g, 2)
  local first = max(1, #st.waste - (st.draw == 3 and 2 or 0))
  n = #st.waste - heldIn(self, "w")
  if n > 0 then
    for i = min(first, n), n do put(self, st.waste[i], x + max(0, i - first) * g.fan, g.top, COLUMN + i - min(first, n)) end
  end
  for suit = 1, 4 do
    n = #st.found[suit] - heldIn(self, "f", suit)
    if n > 0 then put(self, st.found[suit][n], Table.ColumnX(g, 3 + suit), g.top, COLUMN) end
  end
end

local function layoutRuns(self)
  local g, st = self.g, self.st
  local rows = math.ceil(#st.stock / Spider.ROW)
  for i, p in ipairs(self.packs) do p:SetShown(i <= rows) end
  for i, slot in ipairs(self.slots.done) do
    local run = st.done[i]
    slot.pip:SetShown(run ~= nil)
    paint(slot.fill, run and CARD.face or Art.TABLE.slot)
    if run then
      setSuit(slot.pip, run[1].s, self.faces)
      slot.pip:SetSize(suitSize(run[1].s, self.faces, round(g.smallW * 0.55)))
    end
  end
end

local function layoutCount(self)
  local g, st, count = self.g, self.st, self.count
  local n = g.spider and math.ceil(#st.stock / Spider.ROW) or #st.stock
  local again = not g.spider and n == 0 and #st.waste > 0
  count:SetShown(n > 0 or again)
  count.fill:SetShown(n > 0)
  count.text:SetText(again and "Turn\nover" or tostring(n))
  count:SetSize(again and 40 or n > 9 and 24 or 18, again and 28 or 14)
  count:ClearAllPoints()
  local x = g.left + floor(g.smallW / 2) + (g.spider and max(0, n - 1) * self.packStep or 0)
  count:SetPoint("CENTER", self.frame, "TOPLEFT", x, again and -g.top - floor(g.ch / 2) or -g.top - g.smallH + floor(g.smallH * 0.06) + 8)
end

function Table:Layout()
  local g, st = self.g, self.st
  self.stamp = self.stamp + 1
  self.level = self.frame:GetFrameLevel() or self.level -- a click raises the window too
  for c = 1, g.columns do self.slots.t[c].text:SetShown(st ~= nil and not g.spider) end
  if st then
    local least = g.up
    for c = 1, g.columns do
      local _, u = columnY(self, c)
      least = min(least, u or least)
    end
    -- Only a very long Spider column leaves less than the strip: then the ranks get smaller.
    self.strip = min(g.strip, max(9, least))
    self.font = floor(g.font * self.strip / g.strip)
    if g.spider then layoutRuns(self) else layoutTop(self) end
    for c = 1, g.columns do
      local pile, ys, x = st.tab[c], self.ys[c], Table.ColumnX(g, c)
      for i = 1, #pile - heldIn(self, "t", c) do put(self, pile[i], x, ys[i], COLUMN + i) end
    end
    local h = self.held
    if h then
      local pile = self:_pile(h.place)
      for i = 1, h.n do put(self, pile[#pile - h.n + i], 0, (i - 1) * h.step, HAND + i, true) end
    end
    layoutCount(self)
  else
    self.count:Hide()
    for _, p in ipairs(self.packs) do p:Hide() end
    for _, slot in ipairs(self.slots.done) do
      slot.pip:Hide()
      paint(slot.fill, Art.TABLE.slot)
    end
  end
  for _, f in pairs(self.cards) do
    if f.on and f.stamp ~= self.stamp then
      f.on = false
      f:Hide()
    end
  end
  self:Unmark("hover")
end

function Table:_pile(place) return (self.g.spider and Spider or Solitaire).Pile(self.st, place) end

-- What is where -----------------------------------------------------------------------------------------

local function inside(x, y, left, top, w, h) return x >= left and x < left + w and y >= top and y < top + h end

-- The box of the last n cards of a place (n = 0 or nil: of its top card or empty slot): x, y, w, h.
function Table:Box(place, n)
  local g, st = self.g, self.st
  local kind, at = place[1], place[2]
  if kind == "s" then
    local rows = g.spider and math.ceil(#st.stock / Spider.ROW) or 1
    return g.left, g.top, g.smallW + max(0, rows - 1) * (g.spider and self.packStep or 0), g.smallH
  elseif kind == "w" then
    return Table.ColumnX(g, 2) + (st.draw == 3 and max(0, min(3, #st.waste) - 1) * g.fan or 0), g.top, g.cw, g.ch
  elseif kind == "f" then
    return Table.ColumnX(g, 3 + at), g.top, g.cw, g.ch
  end
  local ys = self.ys[at]
  local last = ys[#ys] or g.tab
  local first = ys[#ys - max(1, n or 1) + 1] or last
  return Table.ColumnX(g, at), first, g.cw, last - first + g.ch
end

function Table:At(x, y)
  local g, st = self.g, self.st
  if not st then return nil end
  if inside(x, y, self:Box({ "s" })) and (not g.spider or #st.stock > 0) then return { "s" }, 0 end
  if not g.spider then
    if inside(x, y, self:Box({ "w" })) then return { "w" }, #st.waste > 0 and 1 or 0 end
    for suit = 1, 4 do
      if inside(x, y, self:Box({ "f", suit })) then return { "f", suit }, #st.found[suit] > 0 and 1 or 0 end
    end
  end
  for c = 1, g.columns do
    local left = Table.ColumnX(g, c)
    if x >= left and x < left + g.cw then
      local pile, ys = st.tab[c], self.ys[c]
      for i = #ys, 1, -1 do
        if y >= ys[i] and y < ys[i] + g.ch then
          local n = #ys - i + 1
          return { "t", c }, pile[i].up and (not g.spider or n <= Spider.Run(st, c)) and n or 0
        end
      end
      return nil
    end
  end
end

function Table:Mouse()
  local x, y = GetCursorPosition()
  local scale = self.frame:GetEffectiveScale() or 1
  return x / scale - (self.frame:GetLeft() or 0), (self.frame:GetTop() or 0) - y / scale
end

-- The hand --------------------------------------------------------------------------------------------------

-- Takes the last n cards of place, held where x, y is on them now.
function Table:Lift(place, n, x, y)
  local left, top = self:Box(place, n)
  self.held = { place = place, n = n, dx = x - left, dy = y - top, x = left, y = top, step = place[1] == "t" and self.steps[place[2]] or 0 }
  self:Carry(x, y)
  self:Layout()
end

function Table:Carry(x, y)
  local h = self.held
  local left, top = round(x - h.dx), round(y - h.dy)
  if left == h.x and top == h.y and h.placed then return end
  h.x, h.y, h.placed = left, top, true
  self.hand:SetPoint("TOPLEFT", self.frame, "TOPLEFT", left, -top)
end

-- The places the first card in the hand lies over, the one it covers most first.
function Table:Below()
  local g, h, found = self.g, self.held, {}
  local function over(place, area)
    local x, y, w, height = self:Box(place, area)
    local across = min(x + w, h.x + g.cw) - max(x, h.x)
    local down = min(y + height, h.y + g.ch) - max(y, h.y)
    if across > 0 and down > 0 then found[#found + 1] = { place = place, area = across * down } end
  end
  for c = 1, g.columns do over({ "t", c }, #self.st.tab[c]) end
  if not g.spider then
    over({ "w" })
    for suit = 1, 4 do over({ "f", suit }) end
  end
  table.sort(found, function(a, b) return a.area > b.area end)
  for i, f in ipairs(found) do found[i] = f.place end
  return found
end

-- Puts the cards back to where the board has them.
function Table:Lower()
  if not self.held then return end
  self.held = nil
  self:Layout()
end

-- Outlines ------------------------------------------------------------------------------------------------------

function Table:Mark(name, place, n)
  local ring, x, y, w, h = self.marks[name], self:Box(place, n)
  if ring.x ~= x or ring.y ~= y or ring.w ~= w or ring.h ~= h then
    ring.x, ring.y, ring.w, ring.h = x, y, w, h
    ring:ClearAllPoints()
    ring:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x - 1, 1 - y)
    ring:SetSize(w + 2, h + 2)
  end
  ring:Show()
end

function Table:Unmark(name) self.marks[name]:Hide() end
