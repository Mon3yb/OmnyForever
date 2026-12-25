-- GoldDigger: items as a grid of icons, each with what it is worth below
-- it (the Stock, the loot of a Session). As many columns as fit; the mouse
-- wheel or dragging the bar scrolls by rows, a right-click on an icon sets
-- its Item Exception (UI/ExceptionList.lua).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local ItemGrid = {}
ItemGrid.__index = ItemGrid
ns.ItemGrid = ItemGrid

-- A grid on `parent` with icons of `icon` px in cells `cellW` x `cellH` px.
function ItemGrid.New(parent, icon, cellW, cellH)
  local grid = setmetatable({ icon = icon, cellW = cellW, cellH = cellH, cells = {}, items = {}, offset = 0, w = 1, h = 1 }, ItemGrid)
  local frame = CreateFrame("Frame", nil, parent)
  grid.frame = frame
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta) grid:Scroll(delta > 0 and -1 or 1) end)
  grid.bar = Style.ScrollBar(frame, 3, 100, function(n) grid:Scroll(n - grid.offset) end)
  grid.bar:SetPoint("TOPRIGHT", 8, 0)
  return grid
end

function ItemGrid:Scroll(rows)
  self.offset = self.offset + rows -- kept inside by Draw
  ns.Game.HideTooltip()
  self:Draw()
end

local function newCell(grid)
  local cell = CreateFrame("Frame", nil, grid.frame)
  cell:SetSize(grid.cellW, grid.cellH)
  cell.slot = Style.ItemIcon(cell, grid.icon)
  cell.slot:SetPoint("TOP", 0, 0)
  cell.slot:SetScript("OnMouseUp", function(slot, button)
    if button == "RightButton" and cell.item then ns.ExceptionList.Menu(slot, cell.item) end
  end)
  cell.value = Style.Text(cell, "GameFontHighlightSmall", C.text)
  cell.value:SetPoint("TOP", cell.slot, "BOTTOM", 0, -3)
  return cell
end

function ItemGrid:Draw()
  local columns = math.max(1, math.floor((self.w + 4) / self.cellW))
  local fits = math.max(1, math.floor((self.h + 6) / self.cellH))
  local rows = math.ceil(#self.items / columns)
  self.offset = math.max(0, math.min(self.offset, rows - fits))
  local n = 0
  for i = self.offset * columns + 1, math.min(#self.items, (self.offset + fits) * columns) do
    n = n + 1
    local cell, item = self.cells[n], self.items[i]
    if not cell then
      cell = newCell(self)
      self.cells[n] = cell
    end
    if cell.columns ~= columns then
      cell.columns = columns
      cell:ClearAllPoints()
      cell:SetPoint("TOPLEFT", ((n - 1) % columns) * self.cellW, -math.floor((n - 1) / columns) * self.cellH)
    end
    if cell.item ~= item then
      cell.item = item
      cell.slot:SetItem(item)
      cell:SetAlpha(item.dim and 0.45 or 1)
      cell.value:SetText(item.tag or item.value and Style.Coarse(item.value) or "?")
      Style.Paint(cell.value, (item.tag or not item.value) and C.faint or item.value >= 10000 and C.text or C.dim)
    end
    cell:Show()
  end
  for i = n + 1, #self.cells do self.cells[i]:Hide() end
  self.bar:SetView(self.offset, fits, rows, self.h)
end

-- Shows `items` ({ id, link, count, value (nil: not known yet), tag (said
-- instead of the value), dim }) on `w` x `h` px; another `of` starts at the top.
-- An item already drawn in its cell is not drawn again: a changed one is a new table.
function ItemGrid:Set(items, w, h, of)
  if of ~= self.of then self.offset = 0 end
  self.items, self.w, self.h, self.of = items, w, h, of
  self.frame:SetSize(w, h)
  self:Draw()
end
