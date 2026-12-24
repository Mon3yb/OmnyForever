-- GoldDigger: the Dashboard's chart. Day by day the account's gold as a
-- filled line, on top of it the Stock hatched, so that the upper edge is the
-- Net Worth. Before the Stock was first noted there is gold alone, and the
-- chart says so. Below on the same days what the Sessions farmed, as
-- columns. A click on a day chooses it, the mouse over it shows its figures.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local WealthChart = {}
ns.WealthChart = WealthChart

local LEFT, RIGHT = 40, 100 -- px for the scale at the left, for the names at the right
local TOP, AXIS_H, FARM_H = 14, 32, 40 -- above the highest line; the dates; the farmed columns
local HATCH = 7 -- px between two lines of the hatching
local MOST_STRIPS, ROUGH_STRIPS = 260, 80 -- the areas are drawn in strips, so many at most; while the size changes

local paint, frame, onChoose
local hits = {}
local shown -- what is drawn, as a text: drawn again only when it changes

local function plain(copper) return ns.Format.Coarse(copper) end
local function dayText(day) return ns.Format.Day(ns.Ledger.Date(day)) end

-- What the mouse over day `d` shows.
local function dayLines(d)
  local lines = {}
  if d.net then lines[#lines + 1] = "Net Worth " .. Style.Short(d.net) end
  lines[#lines + 1] = "Gold " .. Style.Short(d.gold) .. " (" .. Style.Change(d.change) .. ")"
  lines[#lines + 1] = d.stock and ("Stock " .. Style.Short(d.stock)) or "Stock not noted yet"
  if d.sessions > 0 then
    lines[#lines + 1] = "Farmed " .. Style.Short(d.farmed) .. " in " .. d.sessions .. " Session" .. (d.sessions == 1 and "" or "s")
  end
  return lines
end

local function hitFor(i)
  local hit = hits[i]
  if not hit then
    hit = CreateFrame("Button", nil, frame)
    Style.Highlight(hit, 0.06)
    hit:SetScript("OnClick", function(self) onChoose(self.entry.day) end)
    Style.Tip(hit, function(self)
      return ns.Tab.DayName(self.entry.day), dayLines(self.entry)
    end)
    hits[i] = hit
  end
  return hit
end

-- The value of the line `points` ({ x, y }, evenly spaced from left to right) at `x`; nil outside.
local function lineAt(points, x)
  local n = #points
  local first, last = points[1], points[n]
  if not first or x < first.x or x > last.x then return nil end
  if n == 1 then return first.y end
  local at = (x - first.x) / (last.x - first.x) * (n - 1)
  local i = math.min(n - 1, math.floor(at) + 1)
  return points[i].y + (points[i + 1].y - points[i].y) * (at - (i - 1))
end

-- Fills between `upper` and `lower` (a line's points, or a fixed y).
local function area(upper, lower, color, alpha, level, strips)
  local x, last = upper[1].x, upper[#upper].x
  local step = math.max(2, math.ceil((last - x) / strips))
  while x < last do
    local w = math.min(step, last - x)
    local mid = x + w / 2
    local y1 = lineAt(upper, mid)
    local y2 = type(lower) == "number" and lower or lineAt(lower, mid)
    if y1 and y2 and y2 - y1 > 0.5 then paint:Rect(x, y1, w, y2 - y1, color, alpha, level) end
    x = x + w
  end
end

-- Cuts the span `from`..`to` down to where a - b * t is not negative.
local function clip(from, to, a, b)
  if b > 0 then return from, math.min(to, a / b) end
  if b < 0 then return math.max(from, a / b), to end
  if a < 0 then return 1, 0 end
  return from, to
end

-- Diagonal lines between `upper` and `lower` (points at the same x), each cut
-- where it leaves the area. A line is x + y = c; from day to day it is
-- worked out where it is inside, a line going on over a day stays one.
local function hatch(upper, lower, color, alpha, level)
  local function draw(c, from, to)
    if to - from > 1 then paint:Line(from, c - from, to, c - to, 1.5, color, alpha, level) end
  end
  local open = {} -- [c] = the x where a line inside at the last day came in
  for i = 2, #upper do
    local x1, x2 = upper[i - 1].x, upper[i].x
    local up1, up2 = x1 + upper[i - 1].y + 1, x2 + upper[i].y + 1
    local low1, low2 = x1 + lower[i - 1].y - 1, x2 + lower[i].y - 1
    local going = {}
    for c = math.ceil(math.min(up1, up2) / HATCH) * HATCH, math.max(low1, low2), HATCH do
      local from, to = clip(0, 1, c - up1, up2 - up1)
      from, to = clip(from, to, low1 - c, low1 - low2)
      if to > from then
        local start = x1 + (x2 - x1) * from
        if from == 0 and open[c] then start, open[c] = open[c], nil end
        if to == 1 then going[c] = start else draw(c, start, x1 + (x2 - x1) * to) end
      end
    end
    for c, start in pairs(open) do draw(c, start, x1) end
    open = going
  end
  for c, start in pairs(open) do draw(c, start, upper[#upper].x) end
end

local function curve(points, thick, color, level)
  for i = 2, #points do
    paint:Line(points[i - 1].x, points[i - 1].y, points[i].x, points[i].y, thick, color, 1, level)
  end
end

local function dot(x, y, size, color, level)
  paint:Rect(x - size / 2 - 1, y - size / 2 - 1, size + 2, size + 2, C.bg, 1, level)
  paint:Rect(x - size / 2, y - size / 2, size, size, color, 1, math.min(5, level + 1))
end

-- The names at the right ends of the lines, pushed apart where they would overlap.
local function names(x, last, netY, goldY)
  if last.net then
    local y = netY
    paint:Rect(x - 10, netY - 0.5, 7, 1, C.text, 1, 3)
    paint:Text(x, y - 13, "Net Worth", C.text)
    paint:Text(x, y - 1, Style.Coarse(last.net), C.text, nil, 14)
    local stockY = math.max((netY + goldY) / 2, y + 20)
    local _, stock = ns.Wealth.Parts(last, last.net >= 10000 and 10000 or last.net >= 100 and 100 or 1)
    paint:Text(x, stockY, "Stock " .. Style.Coarse(stock), C.stock)
    goldY = math.max(goldY - 5, stockY + 14)
  else
    goldY = goldY - 5
  end
  paint:Text(x, goldY, "Gold " .. Style.Coarse(last.gold), C.gold)
end

local function draw(days, chosen, w, h, rough)
  local strips = rough and ROUGH_STRIPS or MOST_STRIPS
  paint:Begin()
  local n = #days
  local x1, x2 = LEFT, w - RIGHT
  local base = h - FARM_H - AXIS_H
  local wide = (x2 - x1) / math.max(1, n - 1)
  local function xOf(i) return n == 1 and (x1 + x2) / 2 or x1 + (i - 1) * wide end
  local most, mostFarmed = 1, 1
  for _, d in ipairs(days) do most, mostFarmed = math.max(most, d.net or d.gold), math.max(mostFarmed, d.farmed) end
  local step, top = ns.Wealth.Scale(most)
  local function yOf(copper) return base - copper / top * (base - TOP) end

  for value = 0, top, step do
    local y = yOf(value)
    paint:Rect(x1 - 4, y, x2 - x1 + 8, 1, C.line, 1, 0)
    paint:Text(x1 - 8, y - 5, ns.Format.Coarse(value) == "0c" and "0g" or ns.Format.Coarse(value), C.dim, "RIGHT")
  end

  local gold, net, under, firstStock = {}, {}, {}, nil
  for i, d in ipairs(days) do
    gold[#gold + 1] = { x = xOf(i), y = yOf(d.gold) }
    if d.net then
      firstStock = firstStock or i
      net[#net + 1], under[#under + 1] = { x = xOf(i), y = yOf(d.net) }, gold[#gold]
    end
  end
  area(gold, base, C.gold, 0.18, 0, strips)
  if #net > 1 then
    area(net, under, C.stock, 0.10, 0, strips)
    hatch(net, under, C.stock, 0.5, 1)
  end
  if firstStock and firstStock > 1 then
    local x = xOf(firstStock)
    for y = TOP - 8, base - 4, 6 do paint:Rect(x, y, 1, 3, C.faint, 1, 1) end
    if x - x1 > 130 then
      paint:Text(x - 7, TOP - 8, "Stock is noted since " .. dayText(days[firstStock].day), C.dim, "RIGHT")
      paint:Text(x - 7, TOP + 4, "before that: gold only", C.faint, "RIGHT")
    end
  end
  curve(gold, 2, C.gold, 2)
  curve(net, 2.5, C.text, 3)

  -- The dates, as many as fit, today always; under them what was farmed.
  local every = math.max(1, math.ceil(46 / math.max(1, wide)))
  local column = math.max(2, math.min(22, wide * 0.62))
  local farmBase = h - 2
  paint:Rect(x1 - 4, farmBase, x2 - x1 + 8, 1, C.line, 1, 0)
  local farmed = 0
  for i, d in ipairs(days) do
    local x = xOf(i)
    if (n - i) % every == 0 then
      paint:Text(x, base + 6, i == n and "today" or dayText(d.day), d.day == chosen and C.accent or C.dim, "CENTER")
    end
    if d.farmed > 0 then
      farmed = farmed + d.farmed
      local height = math.max(2, d.farmed / mostFarmed * (FARM_H - 14))
      paint:Rect(x - column / 2, farmBase - height, column, height, C.accent, d.day == chosen and 1 or 0.65, 1)
      if wide >= 26 then paint:Text(x, farmBase - height - 11, plain(d.farmed), d.day == chosen and C.accent or C.dim, "CENTER") end
    end
    if d.day == chosen then
      paint:Rect(x, TOP - 4, 1, base - TOP + 4, C.accent, 0.5, 1)
      dot(x, gold[i].y, 6, C.gold, 4)
      if d.net then dot(x, yOf(d.net), 6, C.text, 4) end
    end
    if not rough then -- the mouse is busy meanwhile
      local hit = hitFor(i)
      hit.entry = d
      hit:ClearAllPoints()
      hit:SetPoint("TOPLEFT", x - math.max(4, wide) / 2, 0)
      hit:SetSize(math.max(4, wide), h)
      hit:Show()
    end
  end
  if #net == 1 then dot(net[1].x, net[1].y, 6, C.text, 3) end
  if n == 1 then dot(gold[1].x, gold[1].y, 6, C.gold, 3) end
  for i = n + 1, #hits do hits[i]:Hide() end

  local last = days[n]
  names(x2 + 14, last, last.net and yOf(last.net), yOf(last.gold))
  paint:Text(x2 + 14, farmBase - 24, "Farmed a day", C.accent)
  paint:Text(x2 + 14, farmBase - 11, Style.Coarse(farmed) .. " in " .. n .. (n == 1 and " day" or " days"), C.dim)
  paint:Finish()
end

-- Shows `days` (Wealth.Days, not empty) with the day `chosen` marked, `w` x
-- `h` px. Drawn again only when one could see it: a figure changed by a
-- whole gold, or by less while there is little of it. `rough`: the size is
-- just changing, the same days are drawn with less care.
function WealthChart.Set(days, chosen, w, h, rough)
  if rough then
    shown = nil
    frame:SetSize(w, h)
    draw(days, chosen, w, h, true)
    return
  end
  local most = 0
  for _, d in ipairs(days) do most = math.max(most, d.net or d.gold, d.farmed) end
  local unit = math.max(1, math.min(10000, most / 500))
  local key = { w, h, tostring(chosen), days[1].day }
  for _, d in ipairs(days) do
    key[#key + 1] = math.floor(d.gold / unit) .. "," .. math.floor((d.net or 0) / unit) .. "," .. math.floor(d.farmed / unit) .. "," .. d.sessions
  end
  frame:SetSize(w, h)
  for i, d in ipairs(days) do if hits[i] then hits[i].entry = d end end
  key = table.concat(key, " ")
  if key == shown then return end
  shown = key
  draw(days, chosen, w, h)
end

function WealthChart.Build(parent, choose)
  paint, onChoose, shown, hits = ns.Paint.New(parent), choose, nil, {}
  frame = paint.frame
  return frame
end
