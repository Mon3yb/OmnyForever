-- GoldDigger: the Dashboard, the tab's first page. At the left what the
-- account owns: the Net Worth big, what it is made of (Gold + Stock), day by
-- day as a chart (UI/WealthChart.lua) and the gold per character. At the
-- right the running Session (or a button that starts one), what the chosen
-- day changed, and the last Sessions; a click on one opens it on the page
-- Sessions. On a larger page the chart and the last Sessions grow.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Dashboard = {}
ns.Dashboard = Dashboard

local PAD, SIDE_W, GAP = 16, 242, 16
local HERO_H, HEAD_H, WHO_H = 88, 32, 40
local LIVE_H, DAY_H, CARD_GAP, IN = 112, 136, 8, 12
local ROW_H, LIST_HEAD = 18, 28
local WHO_LABEL, WHO_W = 100, 146 -- "Gold by character"; one character
local SPANS = { { days = 7, label = "7 days", width = 54 }, { days = 30, label = "30 days", width = 60 }, { label = "All", width = 60 } }

local frame, hero, spanButtons, spanHead, emptyText, who, live, dayCard, last
local span = SPANS[3] -- of the chart (this load)
local chosenDay -- of the chart and the day card; nil: today
local size = { w = OmnyForever.PAGE_W, h = OmnyForever.PAGE_H, top = 0 }
local days = {} -- Wealth.Days as of the last Refresh
local newest = {} -- the saved Sessions as of then, the last one first

-- What is owned ----------------------------------------------------------------------

local function figure(parent, x, name, sizePx, swatch)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(HERO_H - 8)
  local labelX = 0
  if swatch then
    local square = Style.Rect(f, swatch)
    square:SetSize(9, 9)
    square:SetPoint("TOPLEFT", 0, -17)
    labelX = 15
  end
  f.label = Style.Line(f, "GameFontHighlightSmall", swatch and C.dim or C.text, labelX, swatch and 16 or 2)
  f.label:SetText(name)
  f.number = Style.Sized(f, sizePx, C.text)
  f.number:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, -60)
  f.sub = Style.Line(f, "GameFontHighlightSmall", C.dim, 0, 67)
  f.x = x
  return f
end

local function buildHero()
  hero = CreateFrame("Frame", nil, frame)
  hero:SetHeight(HERO_H)
  hero.net = figure(hero, 0, "Net Worth", 40)
  hero.equals = Style.Sized(hero, 20, C.faint)
  hero.equals:SetText("=")
  hero.gold = figure(hero, 226, "Gold", 24, C.gold)
  hero.plus = Style.Sized(hero, 20, C.faint)
  hero.plus:SetText("+")
  hero.stock = figure(hero, 408, "Stock", 24, C.stock)
  Style.Tip(hero.net, function()
    return "Net Worth", { "Your gold plus your Stock." }
  end)
  Style.Tip(hero.gold, function()
    local lines, d = {}, days[#days]
    for _, c in ipairs(d and ns.Dashboard.Characters(d) or {}) do lines[#lines + 1] = c.name .. "  " .. Style.Money(c.gold) end
    return "Gold", lines
  end)
  local button = CreateFrame("Button", nil, hero.stock)
  button:SetAllPoints()
  Style.Highlight(button, 0.06)
  button:SetScript("OnClick", function() ns.Tab.Show("stock") end)
  Style.Tip(button, function()
    return "Stock", { "What your characters hold in bags, bank and mail, at today's prices.", "Click to see the items." }
  end)
  hero.stock.button = button
  local rule = Style.Rect(hero, C.line)
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  rule:SetHeight(1)
end

local function dayText(day) return ns.Format.Day(ns.Ledger.Date(day)) end

-- "+53g today, +212g since 21.12." for one field of the days.
local function changeText(field)
  local parts = {}
  local today = ns.Wealth.Since(days, field, 1)
  if today then parts[1] = Style.Change(today) .. " today" end
  local over, back = ns.Wealth.Since(days, field, 7)
  if over and back > 1 then
    parts[#parts + 1] = Style.Change(over) .. (back == 7 and " in 7 days" or " since " .. dayText(days[#days].day - back))
  end
  return table.concat(parts, ", ")
end

local function refreshHero()
  local d = days[#days]
  hero:SetShown(d ~= nil)
  if not d then return end
  hero.net.label:SetText(d.net and "Net Worth" or "Gold")
  hero.net.number:SetText(Style.Short(d.net or d.gold))
  hero.net.sub:SetText(changeText(d.net and "net" or "gold"))
  for _, part in ipairs({ hero.equals, hero.gold, hero.plus }) do part:SetShown(d.net ~= nil) end
  if d.net then
    -- What Short cuts off is cut off for all three, so that they add up.
    local gold, stock = ns.Wealth.Parts(d, d.net >= 1000000 and 10000 or d.net >= 100 and 100 or 1)
    hero.gold.number:SetText(Style.Short(gold))
    hero.gold.sub:SetText(changeText("gold"))
    hero.stock.number:SetText(Style.Short(stock))
    local items = ns.App.StockItems()
    local today = d.stockChange and Style.Change(d.stockChange) .. " today" or ""
    hero.stock.sub:SetText(today .. (items and ((today ~= "" and ", " or "") .. items .. (items == 1 and " item" or " items")) or ""))
  else
    hero.stock.number:SetText(Style.Tinted(C.faint, "?"))
    hero.stock.sub:SetText(ns.Holdings.Characters() and "not valued yet" or "needs Syndicator")
  end
end

-- The richest first: { name, gold }.
function Dashboard.Characters(d)
  local list = {}
  for name, gold in pairs(d.who) do list[#list + 1] = { name = name, gold = gold } end
  table.sort(list, function(a, b)
    if a.gold ~= b.gold then return a.gold > b.gold end
    return a.name < b.name
  end)
  return list
end

local function whoPart(i)
  local part = who.parts[i]
  if not part then
    part = CreateFrame("Frame", nil, who)
    part:SetSize(WHO_W - 16, WHO_H)
    part:SetPoint("TOPLEFT", WHO_LABEL + (i - 1) * WHO_W, 0)
    part.name = Style.Line(part, "GameFontHighlightSmall", C.text, 0, 12, WHO_W - 16 - 52)
    part.gold = Style.Line(part, "GameFontHighlightSmall", C.text, WHO_W - 16, 12, 60, "RIGHT")
    part.track = Style.Rect(part, C.line)
    part.track:SetPoint("TOPLEFT", 0, -27)
    part.track:SetSize(WHO_W - 16, 3)
    part.bar = Style.Rect(part, C.gold, "OVERLAY")
    part.bar:SetPoint("TOPLEFT", 0, -27)
    part.bar:SetHeight(3)
    who.parts[i] = part
  end
  return part
end

-- The gold per character: as many as fit, the poorest summed in the last.
local function whoFits() return math.max(1, math.floor((size.w - 2 * PAD - SIDE_W - GAP - WHO_LABEL + 16) / WHO_W)) end

local function refreshWho()
  local d = days[#days]
  local list = d and Dashboard.Characters(d) or {}
  local fits = whoFits()
  who.fits = fits
  local current = ns.App.Character()
  local n = math.min(#list, fits)
  for i = 1, n do
    local part, c = whoPart(i), list[i]
    local name, gold = c.name, c.gold
    if i == fits and #list > fits then
      for k = i + 1, #list do gold = gold + list[k].gold end
      name = (#list - fits + 1) .. " more"
    end
    part.name:SetText(name)
    Style.Paint(part.name, name == current and C.accent or C.text)
    part.gold:SetText(Style.Short(gold))
    part.bar:SetShown(gold > 0)
    if gold > 0 then part.bar:SetWidth(math.max(2, math.min(1, gold / math.max(1, list[1].gold)) * (WHO_W - 16))) end
    part:Show()
  end
  for i = n + 1, #who.parts do who.parts[i]:Hide() end
end

-- The running Session ----------------------------------------------------------------

local function buildLive()
  live = Style.Card(frame)
  live:SetSize(SIDE_W, LIVE_H)
  live.dot = Style.Rect(live, C.dim, "OVERLAY")
  live.dot:SetSize(8, 8)
  live.dot:SetPoint("TOPLEFT", IN, -14)
  live.name = Style.Line(live, "GameFontHighlight", C.text, IN + 15, 11, 150)
  live.time = Style.Line(live, "GameFontHighlightSmall", C.dim, SIDE_W - IN, 13, 60, "RIGHT")
  live.haul = Style.Line(live, 22, C.text, IN, 30, 130)
  live.rate = Style.Line(live, "GameFontHighlight", C.text, SIDE_W - IN, 38, 100, "RIGHT")
  live.note = Style.Line(live, "GameFontHighlightSmall", C.dim, IN, 60, SIDE_W - 2 * IN)
  local half = (SIDE_W - 2 * IN - 8) / 2
  live.pause = Style.Button(live, "Pause", half, 22, function() ns.App.TogglePause() end)
  live.pause:SetPoint("BOTTOMLEFT", IN, 10)
  live.stop = Style.Button(live, "Stop", half, 22, function() ns.App.Stop() end)
  live.stop:SetPoint("BOTTOMRIGHT", -IN, 10)
  live.start = Style.PrimaryButton(live, "Start Session", SIDE_W - 2 * IN, 24, function() ns.App.Start() end)
  live.start:SetPoint("BOTTOMLEFT", IN, 10)
end

-- What stands below the running Session's figures.
local function liveNote(s, reading)
  local reset = ns.App.ResetView()
  if reset then return reset.text, reset.tone == "away" and C.away or C.accent end
  if s.state == "paused" then return "Paused, the clock stands", C.dim end
  if type(s.awayAt) == "number" then return "Away, the clock stands", C.away end
  if reading.onTheWay then return "Named by where your loot falls", C.dim end
  local parts = {}
  if reading.runs > 0 then parts[1] = reading.runs .. (reading.runs == 1 and " run" or " runs") end
  if reading.usual then parts[#parts + 1] = "usual here " .. Style.Short(reading.usual) .. " / h" end
  if #parts == 0 then parts[1] = ns.Session.ItemCount(s) .. " items looted" end
  return table.concat(parts, ", "), C.dim
end

local function refreshLive()
  local s = ns.App.Session()
  for _, part in ipairs({ live.haul, live.rate, live.time, live.pause, live.stop }) do part:SetShown(s ~= nil) end
  live.start:SetShown(s == nil)
  local color, border = C.faint, C.line
  if not s then
    live.name:SetText("No Session")
    Style.Paint(live.name, C.text)
    local newest = ns.App.Newest()
    local r = newest and ns.App.Reading(newest)
    Style.Place(live.note, IN, 34, SIDE_W - 2 * IN)
    live.note:SetText(r and string.format("Last: %s, %s at %s / h", r.name, Style.Short(r.haul),
      Style.Short(ns.Farm.PerHour(r.haul, r.time))) or "Start one and farm: it counts what you loot.")
    Style.Paint(live.note, C.dim)
  else
    local now, reading = ns.Game.Now(), ns.App.LiveReading()
    local away = type(s.awayAt) == "number"
    if s.state == "running" then color = away and C.away or C.accent end
    if s.state == "running" then border = away and C.away or { C.accent[1] * 0.4, C.accent[2] * 0.4, C.accent[3] * 0.4 } end
    live.name:SetText((reading.onTheWay and "On the way" or reading.name)
      .. (reading.group and "  " .. Style.Tinted(C.group, "group") or ""))
    Style.Paint(live.name, away and C.away or C.text)
    live.time:SetText(ns.Format.Duration(reading.time))
    live.haul:SetText(Style.Short(reading.haul))
    live.rate:SetText(Style.Short(ns.Session.Rate(s, now)) .. Style.Tinted(C.dim, " / h"))
    local note, noteColor = liveNote(s, reading)
    Style.Place(live.note, IN, 60, SIDE_W - 2 * IN)
    live.note:SetText(note)
    Style.Paint(live.note, noteColor)
    live.pause.label:SetText(s.state == "paused" and "Resume" or "Pause")
  end
  live.dot:SetVertexColor(color[1], color[2], color[3], 1)
  live.border(border[1], border[2], border[3], 1)
end

-- The chosen day -----------------------------------------------------------------------

local function indexOf(day)
  for i, d in ipairs(days) do if d.day == day then return i end end
  return #days
end

local function choose(day)
  chosenDay = days[#days] and day ~= days[#days].day and day or nil
  ns.Tab.Refresh()
end

local function stepDay(by)
  local d = days[math.max(1, math.min(#days, indexOf(chosenDay) + by))]
  if d then choose(d.day) end
end

local DAY_ROWS = {
  { key = "gold", label = "Gold", y = 36 },
  { key = "looted", label = "Looted coins", y = 53, inner = true },
  { key = "rest", label = "Sales and spending", y = 69, inner = true },
  { key = "stock", label = "Stock", y = 87 },
  { key = "farmed", label = "Farmed", y = 107 },
}

local function buildDay()
  dayCard = Style.Card(frame)
  dayCard:SetSize(SIDE_W, DAY_H)
  dayCard.title = Style.Line(dayCard, "GameFontNormal", C.accent, IN, 11, 150)
  dayCard.newer = Style.Button(dayCard, ">", 18, 18, function() stepDay(1) end)
  dayCard.newer:SetPoint("TOPRIGHT", -IN, -8)
  dayCard.older = Style.Button(dayCard, "<", 18, 18, function() stepDay(-1) end)
  dayCard.older:SetPoint("RIGHT", dayCard.newer, "LEFT", -3, 0)
  dayCard.values = {}
  for _, row in ipairs(DAY_ROWS) do
    local label = Style.Line(dayCard, "GameFontHighlightSmall", row.inner and C.dim or C.text, row.inner and IN + 10 or IN, row.y, 110)
    label:SetText(row.label)
    dayCard.values[row.key] = Style.Line(dayCard, "GameFontHighlightSmall", C.text, SIDE_W - IN, row.y, 125, "RIGHT")
  end
end

local function refreshDay()
  local i = indexOf(chosenDay)
  local d, v = days[i], dayCard.values
  local function faint(text) return Style.Tinted(C.faint, text) end
  dayCard.title:SetText(d and ns.Tab.DayName(d.day) or "Today")
  dayCard.older:SetAlpha(i > 1 and 1 or 0.35)
  dayCard.newer:SetAlpha(i < #days and 1 or 0.35)
  if not d then
    for _, text in pairs(v) do text:SetText(faint("-")) end
    return
  end
  v.gold:SetText(Style.Change(d.change))
  v.looted:SetText(d.looted > 0 and Style.Change(d.looted) or faint("none"))
  v.rest:SetText(Style.Change(d.change - d.looted))
  v.stock:SetText(d.stockChange and Style.Change(d.stockChange) or d.stock and Style.Short(d.stock) .. faint(" first note") or faint("not noted yet"))
  v.farmed:SetText(d.sessions > 0 and Style.Short(d.farmed)
    .. Style.Tinted(C.dim, " in " .. d.sessions .. (d.sessions == 1 and " Session" or " Sessions")) or faint("no Session"))
end

-- The last Sessions -------------------------------------------------------------------

local function buildLast()
  last = Style.Card(frame)
  last:SetWidth(SIDE_W)
  local title = Style.Line(last, "GameFontNormal", C.accent, IN, 9, 130)
  title:SetText("Last Sessions")
  last.all = CreateFrame("Button", nil, last)
  last.all:SetSize(70, 18)
  last.all:SetPoint("TOPRIGHT", -6, -6)
  Style.Highlight(last.all, 0.12)
  last.all.label = Style.Text(last.all, "GameFontHighlightSmall", C.group)
  last.all.label:SetPoint("RIGHT", -6, 0)
  last.all:SetScript("OnClick", function()
    ns.SessionsView.Forget() -- all of them, not the Farm chosen last
    ns.Tab.Show("sessions")
  end)
  last.empty = Style.Line(last, "GameFontHighlightSmall", C.dim, IN, 32, SIDE_W - 2 * IN)
  last.empty:SetText("Stop a Session and it is listed here.")
  last.rows = {}
end

local function lastRow(i)
  local row = last.rows[i]
  if not row then
    row = Style.Area(last, function(self) ns.SessionsView.Open(self.session) end)
    row:SetSize(SIDE_W - 2 * IN + 12, ROW_H)
    row:SetPoint("TOPLEFT", IN - 6, -LIST_HEAD - (i - 1) * ROW_H)
    row.name = Style.Line(row, "GameFontHighlightSmall", C.text, 6, 4, 118)
    row.date = Style.Line(row, "GameFontHighlightSmall", C.dim, 128, 4, 36)
    row.haul = Style.Line(row, "GameFontHighlightSmall", C.text, SIDE_W - 2 * IN + 6, 4, 60, "RIGHT")
    Style.Tip(row, function(self) return ns.SessionsView.Tooltip(self.session) end)
    last.rows[i] = row
  end
  return row
end

local function lastFits()
  return math.floor((size.h - size.top - 12 - LIVE_H - DAY_H - 2 * CARD_GAP - PAD - LIST_HEAD - 6) / ROW_H)
end

local function refreshLast()
  local list = newest
  last.all.label:SetText("All " .. #list)
  last.all:SetShown(#list > 0)
  last.empty:SetShown(#list == 0)
  last.fits = lastFits()
  local n = math.min(#list, last.fits)
  for i = 1, n do
    local row, s = lastRow(i), list[i]
    local r = ns.App.Reading(s)
    row.session = s
    row.name:SetText(r.name)
    local day = ns.App.DayOf(s.startedAt or s.stoppedAt)
    row.date:SetText(day and dayText(day) or "")
    row.haul:SetText(Style.Short(r.haul))
    row:Show()
  end
  for i = n + 1, #last.rows do last.rows[i]:Hide() end
end

-- The page -----------------------------------------------------------------------------

-- The days the chart shows: the last ones of the chosen span.
local function chartDays()
  if not span.days or #days <= span.days then return days end
  local list = {}
  for i = #days - span.days + 1, #days do list[#list + 1] = days[i] end
  return list
end

local function refreshSpans()
  for _, s in ipairs(SPANS) do spanButtons[s]:SetActive(s == span) end
  spanButtons[SPANS[3]].label:SetText("All " .. #days)
end

local function drawChart(rough)
  local w, shown = size.w - 2 * PAD - SIDE_W - GAP, chartDays()
  local top = size.top + 6 + HERO_H + HEAD_H
  frame.chart:SetShown(#shown > 0)
  emptyText:SetShown(#shown == 0)
  if #shown > 0 then ns.WealthChart.Set(shown, days[indexOf(chosenDay)].day, w, size.h - top - WHO_H - 8, rough) end
end

function Dashboard.Refresh()
  days, newest = ns.App.Days(), ns.App.NewestFirst()
  refreshHero()
  refreshSpans()
  drawChart()
  refreshWho()
  refreshLive()
  refreshDay()
  refreshLast()
end

function Dashboard.Reflow()
  drawChart(true)
  if whoFits() ~= who.fits then refreshWho() end
  if lastFits() ~= last.fits then refreshLast() end
end

-- The page `w` x `h` px, its content from `top` down. Refresh fills it.
function Dashboard.Layout(w, h, top)
  size.w, size.h, size.top = w, h, top
  local mainW = w - 2 * PAD - SIDE_W - GAP
  local wider = mainW / 548
  hero:ClearAllPoints()
  hero:SetPoint("TOPLEFT", PAD, -top - 6)
  hero:SetWidth(mainW)
  local goldX, stockX = math.floor(hero.gold.x * wider), math.floor(hero.stock.x * wider)
  local at = { { hero.net, 0, goldX - 36 }, { hero.gold, goldX, stockX - goldX - 36 }, { hero.stock, stockX, mainW - stockX } }
  for _, part in ipairs(at) do
    part[1]:ClearAllPoints()
    part[1]:SetPoint("TOPLEFT", part[2], 0)
    part[1]:SetWidth(part[3])
    part[1].sub:SetWidth(part[3] + 14)
  end
  hero.equals:ClearAllPoints()
  hero.equals:SetPoint("BOTTOMRIGHT", hero, "TOPLEFT", goldX - 14, -60)
  hero.plus:ClearAllPoints()
  hero.plus:SetPoint("BOTTOMRIGHT", hero, "TOPLEFT", stockX - 14, -60)
  spanHead:ClearAllPoints()
  spanHead:SetPoint("TOPLEFT", PAD, -top - 6 - HERO_H)
  spanHead:SetSize(mainW, HEAD_H)
  frame.chart:ClearAllPoints()
  frame.chart:SetPoint("TOPLEFT", PAD, -top - 6 - HERO_H - HEAD_H)
  who:ClearAllPoints()
  who:SetPoint("BOTTOMLEFT", PAD, 6)
  who:SetSize(mainW, WHO_H)
  local x, y = w - PAD - SIDE_W, top + 12
  for _, card in ipairs({ { live, LIVE_H }, { dayCard, DAY_H }, { last, h - top - 12 - LIVE_H - DAY_H - 2 * CARD_GAP - PAD } }) do
    card[1]:ClearAllPoints()
    card[1]:SetPoint("TOPLEFT", x, -y)
    card[1]:SetHeight(card[2])
    y = y + card[2] + CARD_GAP
  end
end

function Dashboard.Build(parent)
  frame = parent
  buildHero()
  spanHead = CreateFrame("Frame", nil, frame)
  Style.Line(spanHead, "GameFontHighlightSmall", C.dim, 0, 11):SetText("Day by day")
  spanButtons = {}
  local right = 0
  for i = #SPANS, 1, -1 do
    local s = SPANS[i]
    local b = Style.ViewButton(spanHead, s.label, s.width, 20)
    b:SetPoint("TOPRIGHT", right, -6)
    b:SetScript("OnClick", function() span = s; ns.Tab.Refresh() end)
    spanButtons[s] = b
    right = right - s.width - 2
  end
  frame.chart = ns.WealthChart.Build(frame, choose)
  emptyText = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", PAD, -150)
  emptyText:SetText("No gold recorded yet. It is noted from your next login on.")
  who = CreateFrame("Frame", nil, frame)
  who.parts = {}
  Style.Line(who, "GameFontHighlightSmall", C.dim, 0, 12):SetText("Gold by character")
  buildLive()
  buildDay()
  buildLast()
  frame.parts = { hero = hero, live = live, day = dayCard, last = last, who = who, spans = spanButtons, spanList = SPANS }
end
