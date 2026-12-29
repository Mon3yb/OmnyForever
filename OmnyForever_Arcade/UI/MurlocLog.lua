-- Arcade: the history of a round of Crazy Murlocs, a drawer over the table: who did what, a line for each turn, the last one
-- at the bottom. The wheel or the bar scrolls back; then it stays there, and a button leads to the latest.
--   local log = MurlocLog.New(parent)     the caller places log.frame
--   log:Resize(w, h)
--   log:Clear()                           before another round: its players may be others
--   log:Set(rows, name, color)            the lines of a round; name(seat), color(seat): how a player is written
--   log:Relevel(level)
--   MurlocLog.Chip(parent)                a card in small: chip:Set(id, color) (color: what a wild one was made) returns its width
--   MurlocLog.Rows(st)                    the lines: { line, deal (a new hand) } (a word across), or { seat, turn, drew, took, forgot, card,
--                                         color, jump, sum (cards to take so far), swap (a seat), round, call }
local _, ns = ...

local Style, Art, Cards = ns.Style, ns.Art, ns.MurlocCards
local Gradient = ns.Poster.Gradient
local C = Style.COLOR
local floor, max = math.floor, math.max

local Log = {}
Log.__index = Log
ns.MurlocLog = Log

local ROW_H, HEAD_H, NEW_H = 19, 24, 22
local RED, GOLD = { 0.941, 0.439, 0.373 }, { 1, 0.878, 0.392 }
local WILD = { { 0.106, 0.071, 0.188 }, { 0.365, 0.169, 0.576 } }
Log.SHORT = { skip = "Sap", back = "Fear", two = "+2", wild = "Poly", four = "+4" }
local DRAWS = { two = 2, four = 4 }

function Log.Rows(st)
  local rows = {}
  for _, e in ipairs(st.events) do
    local last = rows[#rows]
    local function row()
      if last and last.seat == e.seat and last.turn == e.turn then return last end
      last = { seat = e.seat, turn = e.turn }
      rows[#rows + 1] = last
      return last
    end
    local what = e.what
    if what == "play" or what == "jump" then
      local r = row()
      r.card, r.color, r.jump = e.card, e.color, what == "jump"
      if e.n > (DRAWS[Cards.ALL[e.card].k] or 0) then r.sum = e.n end
    elseif what == "draw" then row().drew = e.n
    elseif what == "hit" then row().took = e.n
    elseif what == "call" then
      -- With the last but one card, or once the turn has gone on already.
      for i = #rows, max(1, #rows - 2), -1 do
        if rows[i].seat == e.seat and rows[i].card then
          rows[i].call = true
          break
        end
      end
    elseif what == "forgot" then rows[#rows + 1] = { seat = e.seat, turn = -1, forgot = e.n }
    elseif what == "swap" and last then last.swap = e.n
    elseif what == "round" and last then last.round = true
    elseif what == "quit" then rows[#rows + 1] = { seat = e.seat, turn = -1, left = true }
    elseif what == "shuffle" then rows[#rows + 1] = { line = "Reshuffled, " .. e.n .. " cards" }
    elseif what == "deal" then rows[#rows + 1] = { line = "Hand " .. e.n .. (st.n > 2 and ", new seats" or ""), deal = true } end
  end
  return rows
end

function Log.Chip(parent)
  local chip = CreateFrame("Frame", nil, parent)
  chip:SetHeight(15)
  Style.Fill(chip, { 0.039, 0.027, 0.086 })
  chip.sky = Style.Rect(chip, { 1, 1, 1 }, "BORDER")
  chip.sky:SetPoint("TOPLEFT", 1, -1)
  chip.sky:SetPoint("BOTTOMRIGHT", -1, 1)
  chip.sign = chip:CreateTexture(nil, "ARTWORK")
  chip.sign:SetSize(11, 11)
  chip.sign:SetPoint("LEFT", 3, 0)
  chip.text = Style.Text(chip, "GameFontHighlightSmall", { 1, 1, 1 })
  chip.text:SetPoint("LEFT", 17, 0)
  function chip:Set(id, color)
    local card = Cards.ALL[id]
    local school = Art.SCHOOL[card.s > 0 and card.s or color] or WILD
    Gradient(self.sky, school[2], school[1])
    Art.Set(self.sign, school[4] or "Card_arcane")
    self.text:SetText(tostring(card.r or Log.SHORT[card.k]))
    local w = floor(self.text:GetStringWidth() or 8) + 22
    self:SetWidth(w)
    return w
  end
  return chip
end

local function newRow(row)
  row.wash = Style.Rect(row, { 0.165, 0.137, 0.251, 1 }, "BACKGROUND")
  row.wash:SetAllPoints()
  row:EnableMouse(false)
  local function text(color)
    local fs = Style.Text(row, "GameFontHighlightSmall", color)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
  end
  row.who, row.before, row.after, row.line = text(C.text), text(C.dim), text(C.dim), text(C.faint)
  row.who:SetPoint("LEFT", 7, 0)
  row.line:SetPoint("CENTER")
  row.chip = Log.Chip(row)
end

local function show(self, row, i)
  local r = self.rows[i]
  if i == self.list.first + 1 then self:_button() end -- it was scrolled
  row.wash:SetShown(i == #self.rows and r.line == nil)
  row.line:SetText(r.line or "")
  for _, part in ipairs({ row.who, row.before, row.after }) do part:SetShown(r.line == nil) end
  row.chip:SetShown(r.card ~= nil)
  if r.line then return end
  local color, x = self.color(r.seat), self.nameW + 12
  row.who:SetText(self.name(r.seat))
  row.who:SetWidth(self.nameW)
  row.who:SetTextColor(color[1], color[2], color[3])
  local before, after = {}, {}
  if r.took then before[1] = Style.Colored("took " .. r.took, RED) end
  if r.forgot then before[1] = Style.Colored("no Mrgl! +" .. r.forgot, RED) end
  if r.left then before[1] = "left the round" end
  if r.drew then before[#before + 1] = "drew " .. r.drew end
  if r.jump then before[#before + 1] = Style.Colored("in!", GOLD) end
  row.before:SetText(table.concat(before, " "))
  row.before:ClearAllPoints()
  row.before:SetPoint("LEFT", x, 0)
  if before[1] then x = x + floor(row.before:GetStringWidth() or 0) + 5 end
  if r.card then
    local w = row.chip:Set(r.card, r.color)
    row.chip:ClearAllPoints()
    row.chip:SetPoint("LEFT", x, 0)
    x = x + w + 5
  end
  if r.sum then after[1] = Style.Colored("= " .. r.sum, RED) end
  if r.swap then after[#after + 1] = "swaps with " .. self.name(r.swap) end
  if r.round then after[#after + 1] = "all hands go on" end
  if r.call then after[#after + 1] = Style.Colored("Mrgl!", GOLD) end
  row.after:SetText(table.concat(after, " "))
  row.after:ClearAllPoints()
  row.after:SetPoint("LEFT", x, 0)
  row.after:SetWidth(max(1, row.width - x - 2))
end

function Log.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:EnableMouse(true)
  Style.Fill(frame, { 0.059, 0.075, 0.110, 0.98 })
  Style.Border(frame, C.accent)
  frame:Hide()
  local head = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  head:SetPoint("TOPLEFT", 8, -6)
  head:SetText("History")
  local self = setmetatable({ frame = frame, rows = {}, nameW = 60 }, Log)
  self.list = ns.List.New(frame, ROW_H, newRow, function(row, i) show(self, row, i) end)
  self.list.frame:SetPoint("TOPLEFT", 1, -HEAD_H)
  self.latest = Style.Button(frame, "To the latest", 10, NEW_H, function()
    self.list.first = #self.rows
    self:_refresh()
  end)
  self.latest:SetPoint("TOPRIGHT", -2, -1)
  self.latest:Hide()
  return self
end

function Log:Relevel(level)
  self.frame:SetFrameLevel(level)
  self.list.frame:SetFrameLevel(level + 1)
  self.latest:SetFrameLevel(level + 3)
end

function Log:_atEnd() return self.list.first >= #self.rows - self.list.fits end
function Log:_button() self.latest:SetShown(not self:_atEnd()) end
function Log:_refresh()
  self.list:Refresh(#self.rows)
  self:_button()
end

function Log:Resize(w, h)
  local atEnd = self:_atEnd()
  self.frame:SetSize(w, h)
  self.nameW = max(46, floor(w * 0.34))
  self.latest:SetWidth(floor(w * 0.6))
  self.list:Resize(w - 5, h - HEAD_H - 2)
  if atEnd then self.list.first = #self.rows end
  if self.name then self:_refresh() end
end

-- The old lines name seats of the old round, so nothing may draw them until Set brings the new ones.
function Log:Clear()
  self.rows, self.name, self.color = {}, nil, nil
  self.list.first = 0
end

function Log:Set(rows, name, color)
  local atEnd = self:_atEnd()
  self.rows, self.name, self.color = rows, name, color
  if atEnd then self.list.first = #self.rows end
  self:_refresh()
end
