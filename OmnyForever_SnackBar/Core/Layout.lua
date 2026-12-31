-- SnackBar: where each Snack sits on the Bar (pure). Offsets in px from the
-- Bar's top left corner, x to the right, y down.
--
-- One Bar: one icon per Snack, its count and its time on the icon.
--   horizontal: [A][B][C]      vertical: [A]
--                                        [B]
-- Stacked: the Count Bar (icons with their counts) with the Timer Bar on top
-- of it: one timer per Snack, lined up with its icon.
--   horizontal: [ta][tb][tc]   vertical: [ta  ][A]
--               [A ][B ][C ]             [tb  ][B]
-- (vertical: the Timer Bar sits on the outer side, left of the icons).
-- After PER_LINE Snacks (only Bag Mode has more) they go on in the next
-- row below, or the next column to the right, each with its own Timer Bar.
local _, ns = ...

local Layout = {}
ns.Layout = Layout

Layout.PAD = 4 -- around the icons, inside the Bar's background
Layout.PER_LINE = 12 -- Snacks in a row (horizontal) or column (vertical); a Setup fits in one

-- The Timer Bar's thickness for icon size s: its height (horizontal) or its
-- width (vertical: room for "1h59").
function Layout.TimerSize(s, orientation)
  if orientation == "vertical" then return math.max(40, math.floor(s * 1.4 + 0.5)) end
  return math.max(12, math.floor(s * 0.45 + 0.5))
end

-- The Bar for n Snacks with settings { layout, orientation, size, gap }:
-- { width, height, cells = { { x, y } (the icon), timer = { x, y, w, h }
-- (Stacked only) } }.
function Layout.Compute(settings, n)
  local s, gap, pad = settings.size, settings.gap, Layout.PAD
  local vertical = settings.orientation == "vertical"
  local stacked = settings.layout == "stacked"
  local t = stacked and Layout.TimerSize(s, settings.orientation) or 0
  local tgap = stacked and math.max(2, gap) or 0 -- between the Timer Bar and the Count Bar
  local thick = s + t + tgap -- one line across its direction
  local lineGap = stacked and gap + 4 or gap -- a Timer Bar stands apart from the icons of the line before
  local cells = {}
  for i = 1, n do
    local step = ((i - 1) % Layout.PER_LINE) * (s + gap)
    local line = pad + math.floor((i - 1) / Layout.PER_LINE) * (thick + lineGap)
    local cell
    if vertical then
      cell = { x = line + t + tgap, y = pad + step }
      if stacked then cell.timer = { x = line, y = cell.y, w = t, h = s } end
    else
      cell = { x = pad + step, y = line + t + tgap }
      if stacked then cell.timer = { x = cell.x, y = line, w = s, h = t } end
    end
    cells[i] = cell
  end
  local most = math.max(1, math.min(n, Layout.PER_LINE)) -- Snacks in the longest line
  local lines = math.max(1, math.ceil(n / Layout.PER_LINE))
  local long = most * s + (most - 1) * gap
  local short = lines * thick + (lines - 1) * lineGap
  if vertical then return { width = short + 2 * pad, height = long + 2 * pad, cells = cells } end
  return { width = long + 2 * pad, height = short + 2 * pad, cells = cells }
end

-- The Bar's anchor point for an orientation and an Anchor setting: the side
-- that stays put when Snacks come and go ("LEFT", "CENTER", "BOTTOM"...).
local POINTS = {
  horizontal = { start = "LEFT", center = "CENTER", ["end"] = "RIGHT" },
  vertical = { start = "TOP", center = "CENTER", ["end"] = "BOTTOM" },
}
function Layout.AnchorPoint(orientation, anchor)
  local points = POINTS[orientation] or POINTS.horizontal
  return points[anchor] or "CENTER"
end

-- Where Bar n stands until the player moves it: the first below the middle
-- of the screen (as ever), each further one a row above the one before.
Layout.DEFAULT_Y, Layout.DEFAULT_STEP = -180, 52
function Layout.DefaultPlace(n)
  return { point = "CENTER", relPoint = "CENTER", x = 0, y = Layout.DEFAULT_Y + ((n or 1) - 1) * Layout.DEFAULT_STEP }
end

-- Where `point` of a box (left, right, top, bottom) is: x, y.
-- A frame's offsets are in its own scale: for its place on screen to stay
-- when the scale goes from old to new, they become these.
function Layout.Rescale(x, y, old, new)
  return x * old / new, y * old / new
end

function Layout.PointOf(point, left, right, top, bottom)
  local x = (left + right) / 2
  if point:find("LEFT") then x = left elseif point:find("RIGHT") then x = right end
  local y = (top + bottom) / 2
  if point:find("TOP") then y = top elseif point:find("BOTTOM") then y = bottom end
  return x, y
end
