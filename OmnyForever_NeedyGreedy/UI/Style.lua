-- NeedyGreedy: the Omny Forever Core's flat dark Style in NeedyGreedy's gold
-- (#FFD24A, the colour of its TOC Title bracket).
local _, ns = ...

local Style = OmnyForever.NewStyle({ accent = { 1, 0.82, 0.29 } })
ns.Style = Style

-- Coloured text, shared by the cards and the Stats ----------------------------------

-- "ffRRGGBB" of a colour { r, g, b }.
function Style.Hex(color)
  return string.format("ff%02x%02x%02x", color[1] * 255, color[2] * 255, color[3] * 255)
end

-- text in colour { r, g, b }.
function Style.Colored(text, color)
  return "|c" .. Style.Hex(color) .. text .. "|r"
end

-- A player's name in their class colour (plain when the client does not know the class).
function Style.PlayerName(name, class)
  local color = ns.Game.ClassColor(class)
  return color and ("|c" .. color .. name .. "|r") or name
end

-- A label in gold when it is the chosen one (a view, the sorted column), else dim.
function Style.ShowChosen(label, chosen)
  local color = chosen and Style.COLOR.accent or Style.COLOR.dim
  label:SetTextColor(color[1], color[2], color[3])
end

-- Scroll in rows. Freeze the thumb geometry during a drag because History
-- cards have different heights and the number of visible rows can change.
function Style.ListBar(parent, seek)
  local bar = Style.ScrollBar(parent, 7, 1)
  local update = bar.SetView
  local start, size, travel, limit
  function bar:SetView(first, visible, total, length)
    update(self, first, visible, total, length)
    start, size = OmnyForever.ScrollThumb(first, visible, total, length)
    travel, limit = length - (size or length), total - visible
  end
  local function cursor()
    return bar:GetTop() - select(2, GetCursorPosition()) / bar:GetEffectiveScale()
  end
  bar:EnableMouse(true)
  bar:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" or not start or travel <= 0 then return end
    local pos, span, max = cursor(), travel, limit
    local grab = pos >= start and pos <= start + size and pos - start or size / 2
    local last
    local function move()
      local n = math.floor(math.max(0, math.min(1, (cursor() - grab) / span)) * max + 0.5)
      if n ~= last then last = n; seek(n) end
    end
    self:SetScript("OnUpdate", move)
    move()
  end)
  local function stop(self) self:SetScript("OnUpdate", nil) end
  bar:SetScript("OnMouseUp", stop)
  bar:SetScript("OnHide", stop)
  return bar
end
