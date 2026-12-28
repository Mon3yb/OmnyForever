-- DustBuster: the sub-tab Gain. On top the Gain of a period with the last
-- days as a chart (a click on a day shows only that day), below what
-- Materials came in that time, and the Disenchants themselves; a click on one
-- unfolds what an item of its Bucket can give.
--
-- Two rules for the money: a Gain keeps the prices of its day (as logged),
-- the Materials show what they are worth now ("now").
local _, ns = ...

local Style, Money, Log, Table = ns.Style, ns.Money, ns.Log, ns.Table
local C = Style.COLOR

local View = {}
ns.GainView = View

local PAD, TOP = 16, 48
local HERO_W, HERO_H = 232, 112
local DAYS, LABEL_H = 14, 16
local CELL_W, CELL_H = 156, 36
local LINE_H = 26
local TALL = 640 -- a page from this height on has two lines of Materials
local VENDOR = { 0.73, 0.60, 0.11 }
local PERIODS = { { "session", "Session", 60 }, { "today", "Today", 50 }, { "week", "7 days", 52 }, { "total", "Total", 46 } }
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

local frame, list, empty, big, count, basis, more, caption, line1, line2
local size = { w = 0, h = 0 }
local periodButtons, bars, cells = {}, {}, {}
local period, day, open = "total", nil, nil -- open: the unfolded Disenchant

local function gainColor(gain)
  if gain > 0 then return 0.45, 0.9, 0.45 end
  if gain < 0 then return 1, 0.45, 0.4 end
  return 0.8, 0.8, 0.8
end
View.GainColor = gainColor

local function dayName(d)
  local today = ns.Game.Today()
  local days = Log.Days(today, 2)
  if d == today then return "Today" end
  if d == days[1] then return "Yesterday" end
  local m, n = tostring(d):match("^%d+-(%d+)-(%d+)$")
  if not m then return "" end
  return tonumber(n) .. " " .. (MONTHS[tonumber(m)] or "")
end

local function materialName(id)
  return Table.MaterialName(id) or ("item " .. tostring(id))
end

-- "3x Vision Dust, Lesser Nether Essence" of a Disenchant's Materials.
local function materialsText(d)
  local parts = {}
  for _, m in ipairs(d.materials or {}) do
    parts[#parts + 1] = (m.count and m.count > 1 and (m.count .. "x ") or "") .. materialName(m.id)
  end
  return table.concat(parts, ", ")
end

local function setIcon(holder, id)
  holder.icon:SetTexture(ns.Game.Icon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
end

-- A line of text with one line only, cut off at its width.
local function text(parent, template, color, justify)
  local t = Style.Text(parent, template, color)
  t:SetWordWrap(false)
  t:SetJustifyH(justify or "LEFT")
  return t
end

-- The list's rows -------------------------------------------------------------------------

-- Where a row's columns are, for the row's width.
local function columns(w)
  local item = math.floor((w - 32 - 96) * 0.32)
  local got = math.floor((w - 32 - 96) * 0.36)
  return { item = 32, itemW = item - 8, got = 32 + item, gotW = got - 8, bars = 32 + item + got,
    barsW = w - 96 - 32 - item - got }
end

local function buildRow(parent)
  local r = CreateFrame("Button", nil, parent)
  Style.Highlight(r, 0.08)
  r.fill = Style.Fill(r, { C.accent[1], C.accent[2], C.accent[3], 0.14 })
  r.icon = Style.Icon(r, 22)
  r.icon:SetPoint("LEFT", 2, 0)
  r.name = text(r, "GameFontHighlight")
  r.material = Style.Icon(r, 20)
  r.got = text(r, "GameFontHighlightSmall")
  r.worth = Style.Rect(r, ns.Style.VERDICT.disenchant)
  r.vendor = Style.Rect(r, VENDOR)
  r.gain = text(r, "GameFontHighlight", nil, "RIGHT")
  r.gain:SetPoint("RIGHT", -4, 0)
  r:SetScript("OnClick", function(self)
    local d = self.item.d
    open = open ~= d and d or nil
    View.Refresh()
  end)
  return r
end

local function fillRow(r, item, w)
  local d, c = item.d, columns(w)
  r.fill:SetShown(open == d)
  setIcon(r.icon, d.itemID)
  -- The link without its brackets.
  r.name:SetText(d.link and d.link:gsub("|h%[(.-)%]|h", "|h%1|h") or ("item " .. tostring(d.itemID)))
  r.name:ClearAllPoints()
  r.name:SetPoint("LEFT", c.item, 0)
  r.name:SetWidth(c.itemW)
  local first = (d.materials or {})[1]
  r.material:SetShown(first ~= nil)
  if first then setIcon(r.material, first.id) end
  r.material:ClearAllPoints()
  r.material:SetPoint("LEFT", c.got, 0)
  r.got:SetText(materialsText(d) .. (d.unpriced and " |cffff8040(no price)|r" or ""))
  r.got:ClearAllPoints()
  r.got:SetPoint("LEFT", c.got + 26, 0)
  r.got:SetWidth(c.gotW - 26)
  local vendor, worth = d.vendor or 0, (d.gain or 0) + (d.vendor or 0)
  for _, b in ipairs({ { r.worth, worth, 4 }, { r.vendor, vendor, -4 } }) do
    b[1]:SetShown(b[2] > 0)
    b[1]:ClearAllPoints()
    b[1]:SetPoint("LEFT", c.bars, b[3])
    b[1]:SetSize(math.max(1, c.barsW * math.min(1, b[2] / item.most)), 5)
  end
  r.gain:SetText(Money.Signed(d.gain))
  r.gain:SetTextColor(gainColor(d.gain or 0))
end

-- What the unfolded Disenchant's Bucket can give: a tile per Material.
local function buildOdds(parent)
  local r = CreateFrame("Frame", nil, parent)
  Style.Fill(r, { C.accent[1], C.accent[2], C.accent[3], 0.07 })
  r.tiles = {}
  r.when = text(r, "GameFontDisableSmall", C.dim, "RIGHT")
  r.when:SetPoint("BOTTOMRIGHT", -6, 10)
  r.luck = text(r, "GameFontHighlightSmall", nil, "RIGHT")
  r.luck:SetPoint("BOTTOMRIGHT", r.when, "TOPRIGHT", 0, 4)
  r.none = text(r, "GameFontHighlightSmall", C.dim)
  r.none:SetPoint("LEFT", 32, 0)
  r.none:SetText("This item cannot be disenchanted: an older version took the wrong one.")
  return r
end

local function tile(r, i)
  local t = r.tiles[i]
  if t then return t end
  t = CreateFrame("Frame", nil, r)
  t.border = Style.Border(t, C.line)
  t.icon = Style.Icon(t, 28)
  t.icon:SetPoint("LEFT", 4, 0)
  t.chance = text(t, "GameFontHighlight")
  t.chance:SetPoint("TOPLEFT", 38, -5)
  t.name = text(t, "GameFontHighlightSmall")
  t.name:SetPoint("BOTTOMLEFT", 38, 6)
  r.tiles[i] = t
  return t
end

local function percent(chance)
  if chance > 0 and chance < 0.01 then return "<1%" end
  return math.floor(chance * 100 + 0.5) .. "%"
end

-- How rare what came was: "The usual result", "A rare one: 1 in 20".
local function luckText(chance)
  if not chance then return "Not in the Default Table" end
  if chance >= 0.99 then return "Always gives this" end
  if chance >= 0.5 then return "The usual result" end
  return "A rarer one: 1 in " .. math.floor(1 / chance + 0.5)
end

local function fillOdds(r, item, w)
  local d = item.d
  local yield = d.bucket and Table.Yield(d.bucket)
  local came, luck = {}, nil
  for _, m in ipairs(d.materials or {}) do came[m.id] = true end
  local materials = yield and yield.materials or {}
  local tileW = math.min(196, math.floor((w - 32 - 150) / math.max(3, #materials)) - 6)
  for i, m in ipairs(materials) do
    local t, hit = tile(r, i), came[m.id]
    if hit then luck = m.chance end
    t:SetPoint("LEFT", 32 + (i - 1) * (tileW + 6), 0)
    t:SetSize(tileW, 40)
    setIcon(t.icon, m.id)
    t.chance:SetText(percent(m.chance))
    t.name:SetWidth(tileW - 42)
    t.name:SetText((m.max > 1 and (m.min == m.max and m.min or m.min .. "-" .. m.max) .. "x " or "") .. materialName(m.id))
    t:SetAlpha(hit and 1 or 0.55)
    local b = hit and ns.Style.VERDICT.disenchant or C.line
    t.border(b[1], b[2], b[3])
    t:Show()
  end
  for i = #materials + 1, #r.tiles do r.tiles[i]:Hide() end
  r.none:SetShown(not yield)
  r.luck:SetText(yield and luckText(luck) or "")
  local time = d.at and ns.Game.TimeOfDay(d.at)
  r.when:SetText(dayName(d.day) .. (time and time ~= "" and (", " .. time) or ""))
end

-- The chart --------------------------------------------------------------------------------

local function buildBar(i)
  local b = CreateFrame("Button", nil, frame)
  Style.Highlight(b, 0.12)
  b.chosen = Style.Fill(b, { C.accent[1], C.accent[2], C.accent[3], 0.2 })
  b.bar = Style.Rect(b, C.accent)
  b.label = text(b, "GameFontDisableSmall", C.dim, "CENTER")
  b.label:SetPoint("BOTTOM", 0, 0)
  b:SetScript("OnClick", function(self)
    day = day ~= self.day and self.day or nil
    open = nil
    list.first = 0
    View.Refresh()
  end)
  bars[i] = b
end

local function drawChart()
  local x, w = PAD + HERO_W, size.w - 2 * PAD - HERO_W
  local days = Log.PerDay(ns.App.Disenchants(), Log.Days(ns.Game.Today(), DAYS))
  local high, low = 1, 0
  for _, d in ipairs(days) do high, low = math.max(high, d.gain), math.min(low, d.gain) end
  local room, step = HERO_H - LABEL_H - 6, w / DAYS
  local zero = LABEL_H + room * -low / (high - low) -- above the bottom
  line1:ClearAllPoints()
  line1:SetPoint("TOPLEFT", x, -(TOP + HERO_H - zero))
  line1:SetSize(w, 1)
  line1:SetShown(#days > 0)
  for i = 1, DAYS do
    local b, d = bars[i], days[i]
    b:SetShown(d ~= nil)
    if d then
      b.day = d.day
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", frame, "TOPLEFT", x + (i - 1) * step, -TOP)
      b:SetSize(step, HERO_H)
      b.chosen:SetShown(day == d.day)
      local tall = d.count > 0 and math.max(2, room * math.abs(d.gain) / (high - low)) or 0
      b.bar:SetShown(tall > 0)
      b.bar:ClearAllPoints()
      b.bar:SetPoint(d.gain < 0 and "TOP" or "BOTTOM", b, "BOTTOM", 0, zero)
      b.bar:SetSize(math.max(2, step - 12), math.max(1, tall))
      if d.gain < 0 then b.bar:SetVertexColor(1, 0.48, 0.42, 1)
      else b.bar:SetVertexColor(0.65, 0.36, 0.88, (day == nil or day == d.day) and 1 or 0.45) end
      b.label:SetText(i == DAYS and "Today" or tostring(tonumber(d.day:sub(9))))
      local c = day == d.day and C.text or C.dim
      b.label:SetTextColor(c[1], c[2], c[3])
    end
  end
end

-- The Materials ------------------------------------------------------------------------------

local function cell(i)
  if cells[i] then return cells[i] end
  local f = CreateFrame("Frame", nil, frame)
  f:SetSize(CELL_W, CELL_H)
  f.icon = Style.Icon(f, 28)
  f.icon:SetPoint("LEFT")
  f.name = text(f, "GameFontHighlightSmall")
  f.name:SetPoint("TOPLEFT", 34, -5)
  f.worth = text(f, "GameFontDisableSmall", C.dim)
  f.worth:SetPoint("BOTTOMLEFT", 34, 5)
  cells[i] = f
  return f
end

-- Draws the Materials of `selected`; returns the height they take.
local function drawMaterials(selected)
  local materials = Log.Materials(selected, ns.Auction.Price)
  local w = size.w - 2 * PAD
  local per = math.max(1, math.floor(w / CELL_W))
  local lines = math.min(math.ceil(#materials / per), size.h >= TALL and 2 or 1)
  local fit = lines * per
  local shown = #materials > fit and fit - 1 or #materials
  local cellW, y = math.floor(w / per), TOP + HERO_H + 18
  for i = 1, shown do
    local f, m = cell(i), materials[i]
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", PAD + ((i - 1) % per) * cellW, -(y + math.floor((i - 1) / per) * CELL_H))
    setIcon(f.icon, m.id)
    f.name:SetWidth(cellW - 38)
    f.name:SetText(m.count .. " " .. materialName(m.id))
    f.worth:SetText(m.worth and ("worth " .. Money.Short(m.worth) .. " now") or "no price")
    f:Show()
  end
  for i = shown + 1, #cells do cells[i]:Hide() end
  more:SetShown(shown < #materials)
  if shown < #materials then
    local worth = 0
    for i = shown + 1, #materials do worth = worth + (materials[i].worth or 0) end
    more:SetText("+" .. (#materials - shown) .. " more, " .. Money.Short(worth))
    more:ClearAllPoints()
    more:SetPoint("TOPLEFT", PAD + ((fit - 1) % per) * cellW, -(y + (lines - 1) * CELL_H + 12))
  end
  return lines * CELL_H
end

-- The view -------------------------------------------------------------------------------------

function View.Refresh()
  if not frame or not frame:IsShown() then return end
  local selected = ns.App.Select(period, day)
  local total = Log.Sum(selected)
  for key, b in pairs(periodButtons) do b:SetActive(not day and key == period) end
  big:SetText(Money.Signed(total.gain))
  big:SetTextColor(gainColor(total.gain))
  count:SetText((day and (dayName(day) .. ", ") or "") .. total.count .. (total.count == 1 and " disenchant" or " disenchants"))
  drawChart()

  empty:SetShown(#selected == 0)
  empty:SetText(#ns.App.Disenchants() == 0 and "No Disenchants yet. The first one shows up here with its Materials and its Gain."
    or "No Disenchants in this time.")
  local stripH = drawMaterials(selected)
  line2:SetShown(#selected > 0)
  line2:ClearAllPoints()
  line2:SetPoint("TOPLEFT", PAD, -(TOP + HERO_H + 18 + stripH + 6))
  line2:SetSize(size.w - 2 * PAD, 1)
  local top = TOP + HERO_H + 18 + stripH + 12
  local rowW = size.w - 2 * PAD - ns.List.BAR_ROOM
  local c = columns(rowW)
  caption:SetShown(#selected > 0)
  caption:ClearAllPoints()
  caption:SetPoint("TOPLEFT", PAD, -top)
  caption:SetSize(rowW, 16)
  caption.item:SetPoint("LEFT", c.item, 0)
  caption.got:SetPoint("LEFT", c.got, 0)
  caption.bars:SetPoint("LEFT", c.bars, 0)

  -- The bars' full length: what nine in ten stay below, so that one crystal
  -- does not make all others too short to compare (longer ones are cut).
  local tops, items = {}, {}
  for i, d in ipairs(selected) do tops[i] = math.max(1, d.vendor or 0, (d.gain or 0) + (d.vendor or 0)) end
  table.sort(tops)
  local most = tops[math.ceil(#tops * 0.9)] or 1
  for _, d in ipairs(selected) do
    items[#items + 1] = { kind = "row", d = d, most = most }
    if d == open then items[#items + 1] = { kind = "odds", span = 2, d = d } end
  end
  list:Place(PAD, top + 18, size.w - 2 * PAD, size.h - top - 18 - 10)
  list:Set(items)
end

function View.Resize(w, h)
  size.w, size.h = w, h
  View.Refresh()
end

function View.Build(parent)
  frame = parent
  local x = PAD - 8
  for _, p in ipairs(PERIODS) do
    local b = Style.ViewButton(frame, p[2], p[3], 20)
    b:SetPoint("TOPLEFT", x, -TOP)
    b:SetScript("OnClick", function()
      period, day, open = p[1], nil, nil
      list.first = 0
      View.Refresh()
    end)
    periodButtons[p[1]] = b
    x = x + p[3] + 2
  end
  big = text(frame, "GameFontNormalHuge", C.text)
  big:SetPoint("TOPLEFT", PAD, -TOP - 34)
  count = text(frame, "GameFontHighlightSmall")
  count:SetPoint("TOPLEFT", PAD, -TOP - 64)
  basis = text(frame, "GameFontDisableSmall", C.dim)
  basis:SetPoint("TOPLEFT", PAD, -TOP - 80)
  basis:SetWidth(HERO_W - 10)
  basis:SetText("over the vendor, at each day's prices")
  for i = 1, DAYS do buildBar(i) end
  line1, line2 = Style.Rect(frame, C.track), Style.Rect(frame, C.line)
  more = text(frame, "GameFontDisableSmall", C.dim)
  caption = CreateFrame("Frame", nil, frame)
  caption.item = text(caption, "GameFontDisableSmall", C.dim)
  caption.item:SetText("Item")
  caption.got = text(caption, "GameFontDisableSmall", C.dim)
  caption.got:SetText("Got")
  caption.bars = text(caption, "GameFontDisableSmall", C.dim)
  caption.bars:SetText("|cffbf73ffMaterials|r and |cffba991cvendor|r")
  caption.gain = text(caption, "GameFontDisableSmall", C.dim, "RIGHT")
  caption.gain:SetPoint("RIGHT", -4, 0)
  caption.gain:SetText("Gain")
  list = ns.List.New(frame, LINE_H, { row = { build = buildRow, fill = fillRow }, odds = { build = buildOdds, fill = fillOdds } })
  empty = Style.Text(frame, "GameFontDisable", C.dim)
  empty:SetPoint("TOP", 0, -TOP - HERO_H - 70)
end
