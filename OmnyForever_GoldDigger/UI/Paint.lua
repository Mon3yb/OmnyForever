-- GoldDigger: a small drawing area for the chart. A picture is drawn anew
-- between Begin and Finish; the textures, lines and texts behind it are
-- pooled. x runs right, y down, in px from the frame's top left corner.
local _, ns = ...

local Style = ns.Style

local Paint = {}
Paint.__index = Paint
ns.Paint = Paint

function Paint.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  return setmetatable({ frame = frame, pools = {} }, Paint)
end

function Paint:Begin()
  for _, pool in pairs(self.pools) do pool.used = 0 end
end

function Paint:Finish()
  for _, pool in pairs(self.pools) do
    for i = pool.used + 1, #pool do pool[i]:Hide() end
  end
end

-- The next object of the pool `key`, nil when the client makes none.
local function take(self, key, create)
  local pool = self.pools[key]
  if not pool then
    pool = { used = 0 }
    self.pools[key] = pool
  end
  local o = pool[pool.used + 1] or create(self.frame)
  if not o then return nil end
  pool.used = pool.used + 1
  pool[pool.used] = o
  o:Show()
  return o
end

-- A filled rectangle; `level`: what is drawn over what (0 at the bottom, up to 5).
function Paint:Rect(x, y, w, h, color, alpha, level)
  level = level or 0
  local t = take(self, "rect" .. level, function(frame)
    local rect = Style.Rect(frame, color)
    rect:SetDrawLayer("ARTWORK", level)
    return rect
  end)
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
  t:SetSize(w, h)
  return t
end

-- A line from x1, y1 to x2, y2; nothing on a client without lines.
function Paint:Line(x1, y1, x2, y2, thick, color, alpha, level)
  level = level or 0
  local l = take(self, "line" .. level, function(frame)
    local line = frame.CreateLine and frame:CreateLine(nil, "ARTWORK")
    if not line then return nil end
    line:SetDrawLayer("ARTWORK", level)
    return line
  end)
  if not l then return end
  l:SetColorTexture(color[1], color[2], color[3], alpha or 1)
  l:SetThickness(thick)
  l:SetStartPoint("TOPLEFT", self.frame, x1, -y1)
  l:SetEndPoint("TOPLEFT", self.frame, x2, -y2)
end

-- A line of small text (`size`: in that size instead) from x on, up to x
-- ("RIGHT") or around x ("CENTER").
function Paint:Text(x, y, text, color, justify, size)
  local t = take(self, "text" .. (size or ""), function(frame)
    local fs = size and Style.Sized(frame, size, color) or Style.Text(frame, "GameFontHighlightSmall", color)
    fs:SetWordWrap(false)
    return fs
  end)
  Style.Paint(t, color)
  t:SetText(text)
  t:ClearAllPoints()
  t:SetPoint(justify == "RIGHT" and "TOPRIGHT" or justify == "CENTER" and "TOP" or "TOPLEFT", self.frame, "TOPLEFT", x, -y)
  return t
end
