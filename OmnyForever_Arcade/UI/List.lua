-- Arcade: a scrolled list for the Module Tab ("Who plays?", the group's daily
-- results, the scores). The rows are pooled: they are made when the list gets
-- higher, never while it refreshes. The mouse wheel or
-- dragging the bar scrolls.
local _, ns = ...

local Style = ns.Style

local List = {}
ns.List = List

local BAR_W, BAR_GAP = 3, 4

-- A list with rows rowH high. build(row) fills a new row (a Button) once;
-- show(row, i) puts item i into it. The caller places list.frame.
function List.New(parent, rowH, build, show)
  local frame = CreateFrame("Frame", nil, parent)
  local list = { frame = frame, rows = {}, first = 0, fits = 0, width = 0, height = 0, count = 0 }
  local bar = Style.ScrollBar(frame, BAR_W, 10, function(n)
    list.first = n
    list:Refresh(list.count)
  end)
  bar:SetPoint("TOPRIGHT")

  -- Shows items 1 .. count (from the one scrolled to on).
  function list:Refresh(count)
    self.count = count
    self.first = math.max(0, math.min(self.first, count - self.fits))
    local width = count > self.fits and self.width - BAR_W - BAR_GAP or self.width
    for n, row in ipairs(self.rows) do
      local i = n + self.first
      if n <= self.fits and i <= count then
        if row.width ~= width then
          row.width = width
          row:SetSize(width, rowH)
        end
        row.index = i
        show(row, i)
        row:Show()
      else
        row.index = nil
        row:Hide()
      end
    end
    bar:SetView(self.first, self.fits, count, math.max(1, self.height))
  end

  -- The room for it: as many whole rows as fit, at least one.
  function list:Resize(width, height)
    self.fits = math.max(1, math.floor(height / rowH))
    self.width, self.height = width, self.fits * rowH
    frame:SetSize(width, self.height)
    for n = #self.rows + 1, self.fits do
      local row = CreateFrame("Button", nil, frame)
      row:SetPoint("TOPLEFT", 0, -(n - 1) * rowH)
      row:SetSize(width, rowH)
      row.width = width
      build(row, n)
      row:Hide()
      self.rows[n] = row
    end
  end

  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta)
    list.first = list.first - delta
    list:Refresh(list.count)
  end)
  return list
end

-- What a row of choices looks like: row.left, row.right (row:SetRight(text, color)),
-- and row:SetChosen(on) with the accent stripe.
function List.Choice(row, n)
  local C = Style.COLOR
  if n % 2 == 0 then Style.Fill(row, { 1, 1, 1, 0.02 }) end
  Style.Highlight(row, 0.10)
  local wash = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.18 }, "BORDER")
  wash:SetAllPoints()
  local stripe = Style.Rect(row, C.accent, "ARTWORK")
  stripe:SetPoint("TOPLEFT")
  stripe:SetPoint("BOTTOMLEFT")
  stripe:SetWidth(2)
  row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.right:SetPoint("RIGHT", -8, 0)
  row.left = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.left:SetPoint("LEFT", 9, 0)
  row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
  row.left:SetJustifyH("LEFT")
  row.left:SetWordWrap(false)
  function row:SetRight(text, color)
    self.right:SetText(text)
    self.right:SetTextColor(color[1], color[2], color[3])
  end
  function row:SetChosen(on)
    self.chosen = on
    wash:SetShown(on)
    stripe:SetShown(on)
  end
end
