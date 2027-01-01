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
local PRICELESS = "These are in your bags too, but left out there: they have no selling price, so no vendor buys them."

local AUTO_HINT = "Ten items, so you can buy all of them back. The button then continues. Off: only the button at the vendor sells."
local page, auto, autoRow, ask, rarityRow, rule, now, info, footLine, empty, bar
local rows, chips, views, cells = {}, {}, {}, {}
local view, over = "bags", nil -- view: a key of views; over: the cell under the mouse
local first, lines, columns = 0, 1, 1

function Tab.Visible() return page ~= nil and page:IsVisible() end

local function row(label, hint)
  local r = Style.Row(page, OmnyForever.PAGE_W - 2 * Style.PAD, label, hint)
  r:SetHeight(ROW_H - 6)
  r:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H)
  rows[#rows + 1] = r
  return r
end

-- The items with this Mark (Pick.Order).
local function marked(wanted)
  local out = {}
  for id, mark in pairs(ns.App.db.marks) do if mark == wanted then
    local name, quality, icon = ns.Game.Describe(id)
    out[#out + 1] = { id = id, mark = mark, name = name or ("Item " .. id), quality = quality, icon = icon, count = 1 }
  end end
  table.sort(out, ns.Pick.Order)
  return out
end

local function title(item)
  local name = item.name or ("Item " .. item.id)
  return (item.slots or 1) > 1 and name .. " (" .. item.slots .. " bag slots)" or name
end

-- Why the item goes or stays, or what a click on it does.
local function reason(item)
  local name = title(item)
  if view == "sell" then return name .. ": marked Sell. A click marks it Keep." end
  local also = not item.why and not item.worthless and ns.Others.EllesmereSells() and Text.Ellesmere(item.quality, item.stays) or ""
  if view == "keep" then return name .. ": marked Keep. A click takes the mark away." .. also end
  return Text.Fate(name, item.quality, item.why, item.stays, item.worthless) .. also
end

-- The game's own tooltip beside the item, with YardSale's line at its end: near
-- the top of the screen a tall one can lie over the line at the bottom.
local function showTooltip(b, item)
  if not GameTooltip then return end
  GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
  local ok = item.slot and pcall(GameTooltip.SetBagItem, GameTooltip, item.bag, item.slot)
  if not ok and not pcall(GameTooltip.SetHyperlink, GameTooltip, item.link or "item:" .. item.id) then GameTooltip:AddLine(item.name) end
  local line = reason(item):sub(#title(item) + 3)
  GameTooltip:AddLine("YardSale: " .. line, C.accent[1], C.accent[2], C.accent[3], true)
  GameTooltip:Show()
end

local function showInfo()
  local item = over and over:IsVisible() and over.item
  if item then
    info:SetText(reason(item))
    showTooltip(over, item)
  else
    info:SetText(view == "priceless" and PRICELESS or POINT)
  end
end

local function leave(b)
  if over ~= b then return end
  over = nil
  if GameTooltip then GameTooltip:Hide() end
  showInfo()
end

local function cell(i)
  if cells[i] then return cells[i] end
  local b = CreateFrame("Button", nil, page)
  b:SetSize(CELL, CELL)
  b.edge = Style.Fill(b, C.line)
  -- Two of the same icon: the coloured one thin over the grey one is an item
  -- that stays, slightly greyed.
  b.grey = b:CreateTexture(nil, "BORDER")
  b.grey:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.grey:SetDesaturated(true)
  b.grey:SetVertexColor(0.6, 0.6, 0.6)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.count = Style.Text(b, "NumberFontNormalSmall", C.text, "OVERLAY")
  b.count:SetPoint("BOTTOMRIGHT", -2, 2)
  b.mark = Style.MarkText(b)
  Style.Highlight(b)
  b:SetScript("OnClick", function(self) if self.item and not self.item.worthless then ns.App.CycleMark(self.item.id) end end)
  b:SetScript("OnEnter", function(self) over = self; showInfo() end)
  b:SetScript("OnLeave", leave)
  b:SetScript("OnHide", leave)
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
  b.edge:SetVertexColor(edge[1], edge[2], edge[3], goes and 1 or 0.5)
  local w = goes and 2 or 1
  for _, icon in ipairs({ b.grey, b.icon }) do
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", w, -w)
    icon:SetPoint("BOTTOMRIGHT", -w, w)
    icon:SetTexture(item.icon)
  end
  b.icon:SetAlpha(goes and 1 or 0.35)
  b.count:SetText(item.count > 1 and item.count or "")
  Style.PaintMark(b.mark, mark)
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
  empty:SetText(view == "bags" and "Nothing in your bags that a vendor buys." or "None yet. Click an item under In your bags.")
  bar:SetView(first, lines, total, lines * STEP - (STEP - CELL))
end

function Tab.Refresh()
  local db = ns.App and ns.App.db
  if not (db and Tab.Visible()) then return end
  auto:SetOn(db.auto)
  local clashes = ns.App.Clashes()
  ask:SetShown(#clashes > 0)
  autoRow:SetHint(#clashes == 0 and AUTO_HINT or "|cffff9d38" .. (#clashes == 1 and clashes[1].name or "Another addon")
    .. (clashes[1].off and " sells by itself too." or " may sell by itself too.") .. " YardSale waits until you choose.|r")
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
  local items = ns.App.Look()
  local n, worth = 0, 0
  local bags, priceless = {}, {}
  for _, item in ipairs(items) do
    if item.why then n, worth = n + 1, worth + item.vendor * item.count end
  end
  for _, item in ipairs(ns.Pick.Merge(items)) do
    local list = item.worthless and priceless or bags
    list[#list + 1] = item
  end
  rule:SetText(Text.Rule(db.rarity, has))
  now:SetText(Text.Now(n, worth, db.auto and #clashes == 0))
  local lists = { bags = bags, sell = marked("sell"), keep = marked("keep"), priceless = priceless }
  if view == "priceless" and #priceless == 0 then view = "bags" end
  views.sell.label:SetText("Marked Sell (" .. #lists.sell .. ")")
  views.keep.label:SetText("Marked Keep (" .. #lists.keep .. ")")
  views.priceless.label:SetText("No selling price (" .. #priceless .. ")")
  views.priceless:SetShown(#priceless > 0)
  for key, b in pairs(views) do b:SetActive(view == key) end
  showGrid(lists[view])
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
  for _, e in ipairs({ { "sell", "marked" }, { "auto", "rarity is on" }, { "keep", "marked" },
    { "worn", "you wore it" }, { "quest", "quest item" }, { "set", "equipment set" }, { "safe", "pinned or refundable" } }) do
    local c = Style.MARK[e[1]]
    parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r %s", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), Style.LABEL[e[1]], e[2])
  end
  keys:SetText(table.concat(parts, "   "))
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
  local r = row("Sell when a vendor opens", AUTO_HINT)
  autoRow = r
  auto = Style.Switch(r, "", function(on) ns.App.SetAuto(on) end)
  auto:SetHitRectInsets(0, 0, -6, -6)
  auto:SetPoint("RIGHT", r.value, "RIGHT", -4, 0)
  ask = Style.Button(r, "Choose...", 80, 22, function() ns.Clash.Open() end)
  ask:SetPoint("RIGHT", r.value, "RIGHT", -56, 0)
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
  viewButton("priceless", "", 136, Style.PAD + 336)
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
