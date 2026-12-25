-- Arcade: what the pages of the Scores view are made of: a table with sortable columns, a row of
-- boxes with one number each, and the few ways numbers are written.
--   local t = ScoreTable.New(parent, onClick)   onClick(item) for items with click = true
--   t:SetColumns(columns, sort)    columns: { title, share (of the width), text(item), and optional:
--                                  get(item) (sorts by it; nil: comes last), up (the first click puts the small ones
--                                  first), left (aligned left), color(item), face(item) (whose icon stands before
--                                  the text: Avatar.Of), short(item) (for a faced text without room) }; sort: the column sorted by at first
--   t:Show(items)                  an item: whatever the columns read, and me (marked), click, name (for
--                                  sorting), note (stands there instead of the numbers from the second column on)
--   t:Resize(width, height), t.frame, t.list
local _, ns = ...

local Style, List, Others = ns.Style, ns.List, ns.Others
local C = Style.COLOR

local ScoreTable = { ROW_H = 22, HEAD_H = 20 }
ScoreTable.__index = ScoreTable
ns.ScoreTable = ScoreTable

local PAD, BAR = 8, 8
local FACE, FACE_W = 18, 24 -- a face, and the room it takes

local function itemName(item) return item.name or "" end

local function newRow(self, row, n)
  if n % 2 == 1 then Style.Fill(row, { 1, 1, 1, 0.025 }) end
  Style.Highlight(row, 0.10)
  row.wash = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.14 }, "BORDER")
  row.wash:SetAllPoints()
  row.cells = {}
  row.note = Style.Text(row, "GameFontHighlightSmall", C.faint)
  row.note:SetJustifyH("LEFT")
  row.note:SetWordWrap(false)
  row:SetScript("OnClick", function(r)
    local item = self.items[r.index]
    if item and item.click then self.onClick(item) end
  end)
end

local function place(fs, column, faced)
  if fs.x == column.x and fs.w == column.w and fs.left == column.left and fs.faced == faced then return end
  fs.x, fs.w, fs.left, fs.faced = column.x, column.w, column.left, faced
  local room = faced and FACE_W or 0
  fs:ClearAllPoints()
  fs:SetPoint("LEFT", column.x + PAD + room, 0)
  fs:SetWidth(math.max(1, column.w - PAD - room))
  fs:SetJustifyH(column.left and "LEFT" or "RIGHT")
end

local function showRow(self, row, i)
  local item = self.items[i]
  row:EnableMouse(item.click == true)
  row.wash:SetShown(item.me == true)
  local faced = false
  for c, column in ipairs(self.columns) do
    local cell = row.cells[c]
    if not cell then
      cell = Style.Text(row, "GameFontHighlightSmall", C.text)
      cell:SetWordWrap(false)
      row.cells[c] = cell
    end
    local face = column.face and column.face(item)
    if face then
      faced = true
      row.face = row.face or ns.Avatar.New(row, FACE)
      row.face:SetPoint("LEFT", self.places[c].x + PAD, 0)
      row.face:Set(face)
    end
    place(cell, self.places[c], face ~= nil)
    local text = (c == 1 or not item.note) and column.text(item) or ""
    if face and column.short then ns.Avatar.Fit(cell, text, column.short(item), self.places[c].w - PAD - FACE_W) else cell:SetText(text) end
    local color = column.color and column.color(item) or c == 1 and C.text or C.dim
    cell:SetTextColor(color[1], color[2], color[3])
  end
  for c = #self.columns + 1, #row.cells do row.cells[c]:SetText("") end
  if row.face then row.face:SetShown(faced) end
  row.note:SetText(item.note or "")
  if item.note then
    local x = self.places[2].x + PAD
    row.note:ClearAllPoints()
    row.note:SetPoint("LEFT", x, 0)
    row.note:SetWidth(math.max(1, self.width - x - BAR))
  end
end

function ScoreTable.New(parent, onClick)
  local self = setmetatable({ frame = CreateFrame("Frame", nil, parent), heads = {}, columns = {}, places = {}, items = {}, width = 0, onClick = onClick }, ScoreTable)
  self.list = List.New(self.frame, ScoreTable.ROW_H, function(row, n) newRow(self, row, n) end, function(row, i) showRow(self, row, i) end)
  self.list.frame:SetPoint("TOPLEFT", 0, -ScoreTable.HEAD_H)
  local line = Style.Rect(self.frame, C.line)
  line:SetPoint("TOPLEFT", 0, -ScoreTable.HEAD_H + 1)
  line:SetPoint("TOPRIGHT", 0, -ScoreTable.HEAD_H + 1)
  line:SetHeight(1)
  return self
end

-- The heads as they stand: the column sorted by in the accent.
local function colorHeads(self)
  for c in ipairs(self.columns) do
    local color = self.by == c and C.accent or C.dim
    self.heads[c].label:SetTextColor(color[1], color[2], color[3])
  end
end

local function newHead(self, c)
  local head = CreateFrame("Button", nil, self.frame)
  head:SetHeight(ScoreTable.HEAD_H - 2)
  head.label = Style.Text(head, "GameFontHighlightSmall", C.dim)
  head.label:SetWordWrap(false)
  head:SetScript("OnEnter", function() head.label:SetTextColor(C.text[1], C.text[2], C.text[3]) end)
  head:SetScript("OnLeave", function() colorHeads(self) end)
  head:SetScript("OnClick", function()
    if self.by == c then self.down = not self.down else self.by, self.down = c, not self.columns[c].up end
    self.list.first = 0
    self:Show(self.items)
  end)
  return head
end

local function layout(self)
  local sum, x, width = 0, 0, self.width - BAR
  for _, column in ipairs(self.columns) do sum = sum + column.share end
  for c, column in ipairs(self.columns) do
    self.places[c] = { x = math.floor(width * x / sum), w = math.floor(width * column.share / sum), left = column.left }
    x = x + column.share
    local head = self.heads[c] or newHead(self, c)
    self.heads[c] = head
    head:Show()
    head:EnableMouse(column.get ~= nil)
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", self.places[c].x, 0)
    head:SetWidth(math.max(1, self.places[c].w))
    head.label:SetText(column.title)
    place(head.label, { x = 0, w = self.places[c].w, left = column.left })
  end
  for c = #self.columns + 1, #self.heads do self.heads[c]:Hide() end
  colorHeads(self)
end

function ScoreTable:SetColumns(columns, sort)
  if self.columns == columns then return end
  self.columns, self.by, self.down, self.list.first = columns, sort, sort and not columns[sort].up, 0
  layout(self)
end

function ScoreTable:Show(items)
  self.items = items
  if self.by then Others.Sort(items, self.columns[self.by].get, self.down, itemName) end
  colorHeads(self)
  self.list:Refresh(#items)
end

function ScoreTable:Resize(width, height)
  self.width = width
  self.frame:SetSize(width, height)
  self.list:Resize(width, height - ScoreTable.HEAD_H)
  layout(self)
end

-- Boxes: one number each, its meaning below -------------------------------------------------------------

local Boxes = { HEIGHT = 46 }
Boxes.__index = Boxes
ScoreTable.Boxes = Boxes
local GAP = 6

function Boxes.New(parent)
  local self = setmetatable({ frame = CreateFrame("Frame", nil, parent), boxes = {}, width = 0 }, Boxes)
  self.frame:SetHeight(Boxes.HEIGHT)
  return self
end

local function newBox(self)
  local box = CreateFrame("Frame", nil, self.frame)
  box:SetHeight(Boxes.HEIGHT)
  Style.Fill(box, C.panel)
  box.value = Style.Text(box, "GameFontHighlight", C.text)
  box.value:SetPoint("TOP", 0, -8)
  box.value:SetWordWrap(false)
  box.label = Style.Text(box, "GameFontHighlightSmall", C.dim)
  box.label:SetPoint("BOTTOM", 0, 8)
  box.label:SetWordWrap(false)
  return box
end

-- list: { { value, label }, ... }
function Boxes:Show(list)
  local each = math.floor((self.width - GAP * (#list - 1)) / #list)
  for i, item in ipairs(list) do
    local box = self.boxes[i] or newBox(self)
    self.boxes[i] = box
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", (i - 1) * (each + GAP), 0)
    box:SetWidth(each)
    box.value:SetWidth(each - 4)
    box.label:SetWidth(each - 4)
    box.value:SetText(item[1])
    box.label:SetText(item[2])
    box:Show()
  end
  for i = #list + 1, #self.boxes do self.boxes[i]:Hide() end
end

function Boxes:Resize(width)
  self.width = width
  self.frame:SetWidth(width)
end

-- Numbers in words -------------------------------------------------------------------------------------------

function ScoreTable.Clock(secs) return ns.SolitaireWindow.Clock(secs) end

function ScoreTable.Percent(part, whole)
  return whole > 0 and math.floor(100 * part / whole + 0.5) .. "%" or "-"
end

-- "12 of 20", "-" for none at all.
function ScoreTable.Of(part, whole) return whole > 0 and part .. " of " .. whole or "-" end

-- Moves against par: "+6", "-4", "par"; an average with a digit behind the point.
function ScoreTable.Par(diff, average)
  if average then return string.format("%+.1f", diff) end
  return diff == 0 and "par" or string.format("%+d", diff)
end

-- A number of a game's FIELDS (Stats.lua).
function ScoreTable.Field(field, n)
  if not n then return "-" end
  return field.clock and ScoreTable.Clock(n) or string.format("%d", n)
end

function ScoreTable.Ago(at) return at and Others.Ago(ns.Game.ServerTime() - at) or "-" end

-- A player of Others:Everybody as a table writes the name; items name me "You".
function ScoreTable.PlayerName(item) return item.me and "You" or Style.PlayerName(Style.Short(item.name), item.class) end

-- The first of the two names, for where a whole one has no room.
function ScoreTable.FirstName(name) return (name:match("^%S+")) or name end

-- What stands there instead of the numbers of a player nothing is known of.
local NOTE = { asking = "asking...", old = "has an older Omny Arcade", hidden = "does not share scores", silent = "no answer" }
function ScoreTable.Note(player) return NOTE[player.state] or "nothing heard yet" end

-- A row about a player, for any of the tables.
function ScoreTable.Item(player)
  return { me = player.me, name = player.me and "You" or player.name, class = player.class, at = player.at, click = not player.me,
    who = ns.Avatar.Of(player.me and ns.App.me or player.name, player.class) }
end

-- The columns every table of players has: the name, and how old the numbers are.
function ScoreTable.NameColumn(share)
  return { title = "Player", share = share, left = true, up = true, get = function(item) return item.name:lower() end, text = ScoreTable.PlayerName,
    short = function(item) return item.me and "You" or Style.PlayerName(ScoreTable.FirstName(item.name), item.class) end,
    color = function() return C.text end, face = function(item) return item.who end }
end
-- The level; with a "~" when it is only reckoned from the scores of somebody whose Arcade knows none.
function ScoreTable.LevelColumn(share)
  return { title = "Level", share = share, get = function(item) return item.who.level end,
    text = function(item) return item.who.level and (item.who.guess and "~" or "") .. item.who.level or "-" end }
end
function ScoreTable.HeardColumn(share)
  return { title = "Heard", share = share, get = function(item) return item.at end, text = function(item) return item.me and "" or ScoreTable.Ago(item.at) end }
end

-- The parts of a page: a title with a line below it, then the boxes, then the tables under headings.
ScoreTable.TOP = 44 -- where the boxes start
ScoreTable.BODY = ScoreTable.TOP + Boxes.HEIGHT + 14 -- and the tables
ScoreTable.GAP, ScoreTable.TITLE_H = 14, 18 -- between two tables, and a heading
ScoreTable.WIDE = 900 -- a page from this width on puts its tables side by side

function ScoreTable.Title(frame)
  local title, line = Style.Text(frame, "GameFontHighlightLarge", C.text), Style.Text(frame, "GameFontHighlightSmall", C.dim)
  title:SetPoint("TOPLEFT", 0, -1)
  line:SetPoint("TOPLEFT", 0, -22)
  return title, line
end

-- A heading in the accent, and its table. part:Place(x, y, w, h, headH) puts both there; part:SetShown(on).
function ScoreTable.Part(frame, text, onClick)
  local part = { head = Style.Heading(frame, text), table = ScoreTable.New(frame, onClick) }
  part.head:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
  function part:Place(x, y, w, h)
    self.head:ClearAllPoints()
    self.head:SetPoint("TOPLEFT", x, -y)
    self.table.frame:ClearAllPoints()
    self.table.frame:SetPoint("TOPLEFT", x, -y - ScoreTable.TITLE_H)
    self.table:Resize(w, h - ScoreTable.TITLE_H)
  end
  function part:SetShown(on)
    self.head:SetShown(on)
    self.table.frame:SetShown(on)
  end
  return part
end

-- Two parts in the room x, y, w, h: side by side on a wide page, else one above the other. share: the first one's.
function ScoreTable.Pair(first, second, x, y, w, h, wide, share)
  local gap = ScoreTable.GAP
  if wide then
    local left = math.floor((w - 2 * gap) * share)
    first:Place(x, y, left, h)
    second:Place(x + left + 2 * gap, y, w - left - 2 * gap, h)
  else
    local top = math.floor((h - gap) * share)
    first:Place(x, y, w, top)
    second:Place(x, y + top + gap, w, h - top - gap)
  end
end
