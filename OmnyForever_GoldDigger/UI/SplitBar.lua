-- GoldDigger: the split bar, one building block for the page Sessions and
-- the Session window. Three Rects side by side, as wide as the parts of a
-- Haul in their colours (Core/Split.lua does the arithmetic), 1px apart; a
-- part of 0 copper is not drawn; an empty Haul shows the bar in the track
-- colour.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local SplitBar = {}
ns.SplitBar = SplitBar

local GAP = 1 -- px between two parts

-- A split bar on `parent`, `width` x `height` px. Place it with
-- bar:SetPoint; bar:SetSplit(split) draws a Session.Split.
function SplitBar.New(parent, width, height)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetSize(width, height)
  bar.track = Style.Fill(bar, C.track)
  bar.parts = {}
  for _, part in ipairs(ns.Split.PARTS) do
    local rect = Style.Rect(bar, C[part])
    rect:SetHeight(height)
    bar.parts[part] = rect
  end

  -- Draws `split` ({ money, vendor, auction } in copper): each part as wide
  -- as its share, left to right.
  function bar:SetSplit(split)
    self.split = split
    local widths = ns.Split.Widths(split, width, GAP)
    local x = 0
    for _, part in ipairs(ns.Split.PARTS) do
      local rect, w = self.parts[part], widths[part]
      rect:ClearAllPoints()
      if w > 0 then
        rect:SetPoint("TOPLEFT", self, "TOPLEFT", x, 0)
        rect:SetWidth(w)
        rect:Show()
        x = x + w + GAP
      else
        rect:Hide()
      end
    end
    self.widths = widths
    self.track:SetShown(x == 0) -- nothing drawn: an empty Haul
  end

  -- A new width (the Hub's page resized): the bar redraws its last split.
  function bar:SetBarWidth(w)
    if w == width then return end
    width = w
    self:SetWidth(w)
    if self.split then self:SetSplit(self.split) end
  end

  -- `on`: the parts in greys (the Session's clock stands), else in their colours.
  local MONO = { C.dim, C.faint }
  function bar:SetMono(on)
    for i, part in ipairs(ns.Split.PARTS) do
      local c = on and MONO[(i - 1) % 2 + 1] or C[part]
      self.parts[part]:SetVertexColor(c[1], c[2], c[3], 1)
    end
  end

  return bar
end
