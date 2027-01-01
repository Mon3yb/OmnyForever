-- YardSale: its Module Tab in the Omny Forever Hub: the settings above, below
-- them the bags, or everything marked Sell or Keep, to mark with a click, and a
-- line that says why the item under the mouse goes or stays.
local _, ns = ...

local Style, Text, Settings = ns.Style, ns.Text, ns.Settings
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local HEAD_H, ROW_H = 60, 44
local RULE_Y, VIEW_Y, GRID_Y, FOOT_H = 156, 202, 234, 58
local CELL, STEP = 40, 48 -- an item, and from one to the next
local CHIP_W, CHIP_STEP = 60, 65
local HINT = "Grey: all. Others: armor and weapons the vendor pays best for." -- short: the switches stand beside it
local NEEDS = "Grey: everything. The others need the Module DustBuster."
local POINT = "Point at an item to see why it goes or stays."

local page, auto, rarityRow, rule, now, info, footLine, empty, bar
local rows, chips, views, cells = {}, {}, {}, {}
local view, over = "bags", nil -- view: "bags", "sell" or "keep"; over: the cell under the mouse
local first, lines, columns = 0, 1, 1

function Tab.Visible() return page ~= nil and page:IsVisible() end

local function row(label, hint)
  local r = Style.Row(page, OmnyForever.PAGE_W - 2 * Style.PAD, label, hint)
  r:SetHeight(ROW_H - 6)
  r:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H)
  rows[#rows + 1] = r
  return r
end

-- The items with this Mark, by name.
local function marked(wanted)
  local out = {}
  for id, mark in pairs(ns.App.db.marks) do if mark == wanted then
    local name, quality, icon = ns.Game.Describe(id)
    out[#out + 1] = { id = id, mark = mark, name = name or ("Item " .. id), quality = quality, icon = icon, count = 1 }
  end end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end

local function showInfo()
  local item = over and over:IsShown() and over.item
  if not item then info:SetText(POINT) return end
  local name = item.name or ("Item " .. item.id)
  if view == "sell" then info:SetText(name .. ": marked Sell. A click marks it Keep.")
  elseif view == "keep" then info:SetText(name .. ": marked Keep. A click takes the mark away.")
  else
    info:SetText(Text.Fate(name, item.quality, item.why, item.stays))
  end
end

local function cell(i)
  if cells[i] then return cells[i] end
  local b = CreateFrame("Button", nil, page)
  b:SetSize(CELL, CELL)
  b.edge = Style.Fill(b, C.line)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.count = Style.Text(b, "NumberFontNormalSmall", C.text, "OVERLAY")
  b.count:SetPoint("BOTTOMRIGHT", -2, 2)
  b.mark = Style.MarkText(b)
  Style.Highlight(b)
  b:SetScript("OnClick", function(self) if self.item then ns.App.CycleMark(self.item.id) end end)
  b:SetScript("OnEnter", function(self) over = self; showInfo() end)
  b:SetScript("OnLeave", function(self) if over == self then over = nil; showInfo() end end)
  cells[i] = b
  return b
end

local function paint(b, item)
  b.item = item
  local mark = ns.App.db.marks[item.id]
  if item.why and not mark then mark = "auto"
  elseif mark ~= "keep" and Style.KEPT[item.stays] then mark = Style.KEPT[item.stays] end -- also when marked Sell: it stays
  local goes = item.why ~= nil or view == "sell"
  local edge = goes and Style.MARK[mark] or ((item.quality or 1) > 1 and Style.QUALITY[item.quality]) or C.line
  b.edge:SetVertexColor(edge[1], edge[2], edge[3], 1)
  local w = goes and 2 or 1
  b.icon:ClearAllPoints()
  b.icon:SetPoint("TOPLEFT", w, -w)
  b.icon:SetPoint("BOTTOMRIGHT", -w, w)
  b.icon:SetTexture(item.icon)
  b.count:SetText(item.count > 1 and item.count or "")
  Style.PaintMark(b.mark, mark)
  b:SetAlpha(mark and 1 or 0.6)
end

local function showGrid(list)
  local total = math.ceil(#list / columns)
  first = math.max(0, math.min(first, total - lines))
  local shown = lines * columns
  for i = 1, math.max(shown, #cells) do
    local item = i <= shown and list[first * columns + i] or nil
    if item then
      local b = cell(i)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", Style.PAD + (i - 1) % columns * STEP, -GRID_Y - math.floor((i - 1) / columns) * STEP)
      paint(b, item)
      b:Show()
    elseif cells[i] then
      cells[i].item = nil
      cells[i]:Hide()
    end
  end
  empty:SetShown(#list == 0)
  empty:SetText(view == "bags" and "Your bags are empty." or "None yet. Click an item under In your bags.")
  bar:SetView(first, lines, total, lines * STEP - (STEP - CELL))
end

function Tab.Refresh()
  local db = ns.App and ns.App.db
  if not (db and Tab.Visible()) then return end
  auto:SetOn(db.auto)
  local has = ns.Others.HasVerdicts()
  rarityRow:SetHint(has and HINT or NEEDS)
  for q, b in pairs(chips) do
    local usable = q == 0 or has
    local on = usable and db.rarity[q] == true
    b:SetActive(on)
    if on then
      local c = Style.QUALITY[q]
      b.label:SetTextColor(c[1], c[2], c[3])
    end
    b:SetEnabled(usable)
    b:SetAlpha(usable and 1 or 0.4)
  end
  local sell, keep = marked("sell"), marked("keep")
  views.sell.label:SetText("Marked Sell (" .. #sell .. ")")
  views.keep.label:SetText("Marked Keep (" .. #keep .. ")")
  for key, b in pairs(views) do b:SetActive(view == key) end
  local items = ns.App.Look()
  local n, worth = 0, 0
  for _, item in ipairs(items) do
    if item.why then n, worth = n + 1, worth + item.vendor * item.count end
  end
  rule:SetText(Text.Rule(db.rarity, has))
  now:SetText(Text.Now(n, worth, db.auto))
  showGrid(view == "bags" and items or view == "sell" and sell or keep)
  showInfo()
end

local function scrollTo(n) first = n; Tab.Refresh() end

local function viewButton(key, label, width, x)
  local b = Style.ViewButton(page, label, width, 22)
  b:SetPoint("TOPLEFT", x, -VIEW_Y)
  b:SetScript("OnClick", function() view = key; scrollTo(0) end)
  views[key] = b
end

local function legend()
  local keys = Style.Text(page, "GameFontHighlightSmall", C.dim)
  keys:SetPoint("BOTTOMLEFT", Style.PAD, 14)
  local parts = {}
  for _, e in ipairs({ { "sell", "you marked it" }, { "auto", "its rarity is on" }, { "keep", "you marked it" },
    { "worn", "you wore it" }, { "set", "equipment set" }, { "safe", "pinned or refundable" } }) do
    local c = Style.MARK[e[1]]
    parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r %s", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), Style.LABEL[e[1]], e[2])
  end
  keys:SetText(table.concat(parts, "    "))
end

local function text(template, color, y)
  local t = Style.Text(page, template, color)
  t:SetPoint("TOPLEFT", Style.PAD, -y)
  return t
end

function Tab.Build(p)
  page = p
  Style.PageHeader(page, "What goes to the vendor?",
    "Click an item below to mark it: sell, keep, no mark. A mark counts for every copy, on all characters.")
  local r = row("Sell when a vendor opens",
    "Ten items, so you can buy all of them back. The button then continues. Off: only the button at the vendor sells.")
  auto = Style.Switch(r, "", function(on) ns.App.Set("auto", on) end)
  auto:SetHitRectInsets(0, 0, -6, -6)
  auto:SetPoint("RIGHT", r.value, "RIGHT", -4, 0)
  rarityRow = row("Sell without a mark", HINT)
  for q = Settings.FIRST, Settings.LAST do
    local b = Style.ViewButton(rarityRow, Text.RARITY[q], CHIP_W, 22)
    Style.Border(b, C.line)
    b:SetPoint("RIGHT", rarityRow.value, "RIGHT", -(Settings.LAST - q) * CHIP_STEP - 4, 0)
    b:SetScript("OnClick", function() ns.App.SetRarity(q, not ns.App.db.rarity[q]) end)
    chips[q] = b
  end
  rule = text("GameFontHighlight", C.accent, RULE_Y)
  now = text("GameFontHighlightSmall", C.text, RULE_Y + 18)
  viewButton("bags", "In your bags", 92, Style.PAD)
  viewButton("sell", "", 116, Style.PAD + 96)
  viewButton("keep", "", 116, Style.PAD + 216)
  legend()
  empty = text("GameFontHighlightSmall", C.dim, GRID_Y + 4)
  footLine = Style.Rect(page, C.line)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", Style.PAD, FOOT_H)
  footLine:SetPoint("BOTTOMRIGHT", -Style.PAD, FOOT_H)
  info = Style.Text(page, "GameFontHighlightSmall", C.text)
  info:SetPoint("BOTTOMLEFT", Style.PAD, 34)
  bar = Style.ScrollBar(page, 3, CELL, scrollTo)
  bar:SetPoint("TOPRIGHT", -Style.PAD + 6, -GRID_Y)
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", function(_, delta) scrollTo(first - delta) end)
  page.OmnyResize = function(w, h)
    for _, x in ipairs(rows) do x:SetWidth(w - 2 * Style.PAD) end
    columns = math.max(1, math.floor((w - 2 * Style.PAD + STEP - CELL) / STEP))
    lines = math.max(1, math.floor((h - GRID_Y - FOOT_H - 4 + STEP - CELL) / STEP))
    Tab.Refresh()
  end
  page.OmnyResize(OmnyForever.PAGE_W, OmnyForever.PAGE_H or 489)
  page:SetScript("OnShow", Tab.Refresh)
end
