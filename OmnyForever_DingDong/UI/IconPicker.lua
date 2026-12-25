-- DingDong: the icon picker of the editor: a search box over a grid of every
-- icon Core/Icons.lua knows (the mouse wheel scrolls), the suggested ones first.
--   picker = ns.NewIconPicker(page, anchor, onPick)   opens below `anchor`; onPick(name)
--   picker:Open(current)   picker:Hide()   picker:IsShown()
local _, ns = ...

local Style, Widgets = ns.Style, ns.Widgets
local C = Style.COLOR

local COLUMNS, ROWS, CELL = 13, 9, 36
local PAD, GRID_Y = 8, 40

function ns.NewIconPicker(page, anchor, onPick)
  local f = CreateFrame("Frame", nil, page)
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetSize(2 * PAD + COLUMNS * CELL + 6, GRID_Y + ROWS * CELL + 24)
  f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
  Style.Fill(f, C.panel)
  Style.Border(f, C.popupLine, "OVERLAY")

  local found, offset, current = {}, 0, nil -- offset in rows
  local buttons = {}
  local paint -- below
  local bar = Style.ScrollBar(f, 3, ROWS * CELL, function(n)
    offset = n
    paint()
  end)
  bar:SetPoint("TOPRIGHT", -5, -GRID_Y)
  local count = Style.Text(f, "GameFontDisableSmall", C.dim)
  count:SetPoint("LEFT", f, "TOPLEFT", 292, -20)
  local hint = Style.Text(f, "GameFontDisableSmall", C.dim)
  hint:SetPoint("BOTTOMLEFT", PAD + 2, 8)
  local none = Style.Text(f, "GameFontHighlightSmall", C.dim)
  none:SetPoint("TOPLEFT", PAD + 4, -GRID_Y - 8)
  none:SetText("No icon with these words. Try one word, in English.")

  local function pick(name)
    f:Hide()
    onPick(name)
  end

  local function cell(i)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(CELL - 4, CELL - 4)
    b:SetPoint("TOPLEFT", PAD + (i - 1) % COLUMNS * CELL, -GRID_Y - math.floor((i - 1) / COLUMNS) * CELL)
    b.mark = Style.Fill(b, C.accent) -- a rim around the chosen one
    b.icon = Style.Icon(b, CELL - 8)
    b.icon:SetPoint("CENTER")
    Style.Highlight(b, 0.35)
    b:SetScript("OnClick", function(self) pick(self.name) end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
      GameTooltip:AddLine(self.entry.label, 1, 1, 1)
      if self.entry.uses ~= "" then GameTooltip:AddLine(self.entry.uses, 0.7, 0.7, 0.7, true) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons[i] = b
    return b
  end

  function paint()
    local rows = math.ceil(#found / COLUMNS)
    offset = math.max(0, math.min(offset, rows - ROWS))
    GameTooltip:Hide() -- it may name an icon that has just scrolled away
    for i = 1, COLUMNS * ROWS do
      local entry = found[offset * COLUMNS + i]
      local b = buttons[i] or entry and cell(i)
      if b then
        b:SetShown(entry ~= nil)
        if entry then
          b.entry, b.name = entry, entry.name
          b.icon.icon:SetTexture(ns.IconPath(entry.name))
          b.mark:SetShown(entry == current)
        end
      end
    end
    bar:SetView(offset, ROWS, rows)
    none:SetShown(#found == 0)
    count:SetText(#found == 1 and "1 icon" or #found .. " icons")
  end

  local box = Widgets.EditBox(f, 272, 24, "GameFontHighlightSmall", 40, "Search: potion, dragon, hearthstone...", function() end)
  box:SetPoint("TOPLEFT", PAD, -8)
  local function search()
    found, offset = ns.Icons.Search(box:GetText()), 0
    hint:SetText((box:GetText() or "") == "" and "Suggested ones first. The mouse wheel scrolls."
      or "By icon, item or spell name. Enter takes the first.")
    paint()
  end
  box.onChange = function() if f:IsShown() then search() end end
  box:SetScript("OnEnterPressed", function()
    if found[1] and (box:GetText() or ""):find("%S") then pick(found[1].name) end
  end)
  -- Escape empties the search first, then closes.
  box:SetScript("OnEscapePressed", function()
    if (box:GetText() or "") == "" then f:Hide() else box:SetText(""); search() end
  end)
  local close = Style.CloseButton(f, function() f:Hide() end)
  close:SetPoint("TOPRIGHT")

  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 3
    paint()
  end)
  f:SetScript("OnHide", function() box:ClearFocus() end)

  function f.Open(self, name)
    current = ns.Icons.Get(name)
    box:SetText("")
    self:Show()
    search()
    box:SetFocus()
  end
  f.box, f.buttons, f.count = box, buttons, count -- for tests/smoke.lua
  f:Hide()
  return f
end
