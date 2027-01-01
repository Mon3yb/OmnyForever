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
local HEAD_LINE, HEAD_H2, GUTTER = 14, 20, 32 -- a heading in the grid, with the gap below it; between the two columns
local SORT_W = 54
local CHIP_W, CHIP_STEP = 60, 65
local HINT = "Grey: all. Others: armor and weapons the vendor pays best for." -- short: the switches stand beside it
local NEEDS = "Grey: everything. The others need the Module DustBuster."
local POINT = "Point at an item to see why it goes or stays."

local AUTO_HINT = "Ten items, so you can buy all of them back. The button then continues. Off: only the button at the vendor sells."
local BOE_HINT = "Gear that binds when equipped can go to the auction house until someone wears it. Sold to a vendor and bought back, it is soulbound. Off: it stays unless you mark it Sell."
local page, boe, boeText, auto, autoRow, ask, rarityRow, rule, now, info, footLine, empty, bar, divider
local rows, chips, views, sorts, signs, cells, heads = {}, {}, {}, {}, {}, {}, {}
local ranks = {} -- sorted by mark: where each item stood when the sorting was chosen (rankOf)
local listed = {} -- the IDs in the tab of marked items since it was chosen (marked)
local view, over = "bags", nil -- view: a key of views; over: the cell under the mouse
local first = 0 -- lines scrolled away
local width, height = 838, 489 -- the page

function Tab.Visible() return page ~= nil and page:IsVisible() end

local function row(label, hint)
  local r = Style.Row(page, OmnyForever.PAGE_W - 2 * Style.PAD, label, hint)
  r:SetHeight(ROW_H - 6)
  r:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H)
  rows[#rows + 1] = r
  return r
end

-- Sorted by mark an item stays where it is while it is clicked through the marks:
-- else the next click would meet another one. New places come with a click on the
-- sorting or a tab, and when the page opens.
local function rankOf(item)
  local key = item.id .. "|" .. (item.bare or "")
  if not ranks[key] then ranks[key] = ns.Pick.Rank(item) end
  return ranks[key]
end

-- The items with this Mark, and how many. In its own tab an item stays in the list
-- after a click changed its Mark, until the tab is chosen anew: else the next one
-- would move under the mouse, and a double click would change that one too.
local function marked(wanted)
  local out, ids, n = {}, {}, 0
  for id, mark in pairs(ns.App.db.marks) do if mark == wanted then ids[id], n = true, n + 1 end end
  if view == wanted then
    for id in pairs(ids) do listed[id] = true end
    ids = listed
  end
  for id in pairs(ids) do
    local name, quality, icon, vendor = ns.Game.Describe(id)
    out[#out + 1] = { id = id, name = name or ("Item " .. id), quality = quality, icon = icon, vendor = vendor, count = 1 }
  end
  return out, n
end

local function title(item)
  local name = item.name or ("Item " .. item.id)
  return (item.slots or 1) > 1 and name .. " (" .. item.slots .. " bag slots)" or name
end

-- Why the item goes or stays, or what a click on it does.
local function reason(item)
  local name = title(item)
  local mark = view ~= "bags" and ns.App.db.marks[item.id]
  if mark == "sell" then return name .. ": marked Sell. A click marks it Keep." end
  local also = not item.why and not item.worthless and ns.Others.EllesmereSells() and Text.Ellesmere(item.quality, item.stays) or ""
  if mark == "keep" then return name .. ": marked Keep. A click takes the mark away." .. also end
  if view ~= "bags" then return name .. ": no mark any more. A click marks it " .. (item.blocked and "Keep." or "Sell.") end
  return Text.Fate(name, item.quality, item.why, item.stays, item.worthless, item.setup) .. also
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
    info:SetText(POINT)
  end
end

local function leave(b)
  if over ~= b then return end
  over = nil
  if GameTooltip then GameTooltip:Hide() end
  showInfo()
end

-- The menu of an item (right-click): its Mark, and Sell greyed out where it
-- would not count.
local function menu(b)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  local id, name, blocked = b.item.id, b.item.name or ("Item " .. b.item.id), b.item.blocked
  if GameTooltip then GameTooltip:Hide() end
  MenuUtil.CreateContextMenu(b, function(_, root)
    root:CreateTitle(name)
    local function entry(text, mark)
      return root:CreateRadio(text, function() return ns.App.db.marks[id] == mark end, function()
        ns.App.Mark(id, mark)
        return MenuResponse and MenuResponse.CloseAll -- a radio leaves the menu open else
      end)
    end
    entry(Text.SellEntry(blocked), "sell"):SetEnabled(not blocked)
    entry("Keep", "keep")
    entry("No mark", nil)
  end)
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
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(self, button)
    if not self.item or self.item.worthless then return end
    if button == "RightButton" then return menu(self) end
    ns.App.CycleMark(self.item.id, self.item.blocked)
  end)
  b:SetScript("OnEnter", function(self) over = self; showInfo() end)
  b:SetScript("OnLeave", leave)
  b:SetScript("OnHide", leave)
  cells[i] = b
  return b
end

local function paint(b, item)
  b.item = item
  local mark = Style.SignOf(ns.App.db.marks[item.id], item.why, item.stays)
  local goes = item.why ~= nil or view ~= "bags" and ns.App.db.marks[item.id] == "sell"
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

-- Layout: runs with every frame while the Hub's corner is dragged, so it reads
-- nothing from the game, and touches only what stands or shows differently.

-- Places a region of the page, when it is not there already.
local function place(region, x, y)
  if region.atX == x and region.atY == y then return end
  region.atX, region.atY = x, y
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", x, -y)
end

local function head(i, x, y, w, name, hint)
  local f = heads[i]
  if not f then
    f = CreateFrame("Frame", nil, page)
    f:SetHeight(HEAD_LINE)
    f.text = Style.Text(f, "GameFontHighlightSmall", C.text)
    f.text:SetPoint("LEFT")
    f.hint = Style.Text(f, "GameFontHighlightSmall", C.dim)
    f.hint:SetPoint("LEFT", f.text, "RIGHT", 7, 0)
    local line = Style.Rect(f, C.line)
    line:SetHeight(1)
    line:SetPoint("LEFT", f.hint, "RIGHT", 7, 0)
    line:SetPoint("RIGHT")
    heads[i] = f
  end
  if f.name ~= name then
    f.name = name
    f.text:SetText(name)
    f.hint:SetText(hint)
  end
  if f.w ~= w then
    f.w = w
    f:SetWidth(w)
  end
  place(f, Style.PAD + x, y)
  f.used = true
end

-- Lays out `columns` side by side: each { x, per (items in a line), groups: lists
-- below each other, from the second on with `name` and `hint` above }. All scroll
-- together, by lines; what does not fit whole is left out.
local function showGrid(columns, top)
  local room = height - top - FOOT_H - 4
  local lines = math.max(1, math.floor((room + STEP - CELL) / STEP))
  local tall = 0
  for _, column in ipairs(columns) do
    local y = 0
    for i, group in ipairs(column) do
      if i > 1 then
        group.y = y + 2
        y = group.y + HEAD_H2
      end
      group.top = y
      y = y + math.ceil(#group / column.per) * STEP
    end
    tall = math.max(tall, y - (STEP - CELL))
  end
  local more = math.max(0, math.ceil((tall - room) / STEP))
  first = math.max(0, math.min(first, more))
  local offset, used = first * STEP, 0
  for c, column in ipairs(columns) do
    for i, group in ipairs(column) do
      local y = (group.y or 0) - offset
      if i > 1 and y >= 0 and y + HEAD_LINE <= room then head(1 + c, column.x, top + y, column.width, group.name, group.hint) end
      for n, item in ipairs(group) do
        y = group.top + math.floor((n - 1) / column.per) * STEP - offset
        if y >= 0 and y + CELL <= room then
          used = used + 1
          local b = cell(used)
          place(b, Style.PAD + column.x + (n - 1) % column.per * STEP, top + y)
          if b.item ~= item then paint(b, item) end -- a read of the bags makes new items
          b:Show()
        end
      end
    end
  end
  for i = used + 1, #cells do
    if cells[i].item then
      cells[i].item = nil
      cells[i]:Hide()
    end
  end
  if bar.top ~= top then
    bar.top = top
    bar:ClearAllPoints()
    bar:SetPoint("TOPRIGHT", -Style.PAD + 6, -top)
  end
  local seen = first .. "/" .. lines .. "/" .. more
  if bar.seen ~= seen then
    bar.seen = seen
    bar:SetView(first, lines, lines + more, lines * STEP - (STEP - CELL))
  end
end

-- The bags in two columns: what can go without a Mark on the left, the rest on
-- the right, below it what no vendor buys (Pick.Group).
local function showBags(groups)
  local all = math.max(6, math.floor((width - 2 * Style.PAD - GUTTER + STEP - CELL) / STEP))
  local right = math.max(2, math.floor(all * 0.36 + 0.5))
  local left = all - right
  local x = left * STEP - (STEP - CELL) + GUTTER
  local leftW, rightW = left * STEP - (STEP - CELL), right * STEP - (STEP - CELL)
  head(1, 0, GRID_Y, leftW, "Armor, weapons and grey (" .. #groups.free .. ")", "can go without a mark")
  head(2, x, GRID_Y, rightW, "Everything else (" .. #groups.mark .. ")", "only with a mark")
  place(divider, Style.PAD + x - GUTTER / 2, GRID_Y)
  divider:SetHeight(height - GRID_Y - FOOT_H - 8)
  showGrid({ { x = 0, per = left, width = leftW, groups.free },
    { x = x, per = right, width = rightW, groups.mark, #groups.none > 0 and groups.none or nil } }, GRID_Y + HEAD_H2)
end

local content -- what the grid shows: groups (the bags' columns) or list

local function grouped(items)
  local groups = { free = {}, mark = {}, none = { hint = "no vendor buys them" } }
  for _, item in ipairs(items) do
    local list = groups[ns.Pick.Group(item)]
    list[#list + 1] = item
  end
  groups.none.name = "No selling price (" .. #groups.none .. ")"
  return groups
end

local function layout()
  if not content then return end
  for _, f in pairs(heads) do f.used = false end
  if content.groups then showBags(content.groups)
  else showGrid({ { x = 0, per = math.max(1, math.floor((width - 2 * Style.PAD + STEP - CELL) / STEP)), content.list } }, GRID_Y) end
  for _, f in pairs(heads) do f:SetShown(f.used) end
  divider:SetShown(content.groups ~= nil)
end

-- Reads everything anew and shows it.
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
  boe:SetOn(db.boe)
  boe:SetEnabled(has)
  boe:SetAlpha(has and 1 or 0.4)
  boeText:SetAlpha(has and 1 or 0.4)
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
  local n, worth, blocked, waits = 0, 0, ns.Pick.BlockedIDs(items), false
  for _, item in ipairs(items) do
    item.blocked = ns.Pick.Blocked(item)
    waits = waits or item.waits
    if item.why then n, worth = n + 1, worth + item.vendor * item.count end
  end
  rule:SetText(Text.Rule(db.rarity, has, db.boe))
  now:SetText(Text.Now(n, worth, db.auto and #clashes == 0, waits))
  local lists, counts = { bags = ns.Pick.Merge(items) }, {}
  for _, key in ipairs({ "sell", "keep" }) do lists[key], counts[key] = marked(key) end
  for _, key in ipairs({ "sell", "keep" }) do
    for _, item in ipairs(lists[key]) do item.blocked = blocked[item.id] or nil end
  end
  views.sell.label:SetText("Marked Sell (" .. counts.sell .. ")")
  views.keep.label:SetText("Marked Keep (" .. counts.keep .. ")")
  for key, b in pairs(views) do b:SetActive(view == key) end
  for what, b in pairs(signs) do b:SetActive(db.signs == what) end
  for how, b in pairs(sorts) do b:SetActive(db.sort == how) end
  local list = ns.Pick.Sort(lists[view], db.sort, rankOf)
  content = view == "bags" and #list > 0 and { groups = grouped(list) } or { list = list }
  layout()
  empty:SetShown(#list == 0)
  empty:SetText(view == "bags" and "Your bags are empty." or "None yet. Click an item under In your bags.")
  showInfo()
end

local function scrollTo(n)
  first = n
  layout()
  showInfo()
end

local function viewButton(key, label, width, x)
  local b = Style.ViewButton(page, label, width, 22)
  b:SetPoint("TOPLEFT", x, -VIEW_Y)
  b:SetScript("OnClick", function() view, ranks, listed, first = key, {}, {}, 0; Tab.Refresh() end)
  views[key] = b
end

local function sortButtons()
  local right = Style.PAD
  for i = #Settings.SORTS, 1, -1 do
    local how = Settings.SORTS[i]
    local b = Style.ViewButton(page, how:sub(1, 1):upper() .. how:sub(2), SORT_W, 22)
    b:SetPoint("TOPRIGHT", -right, -VIEW_Y)
    b:SetScript("OnClick", function()
      ranks, listed, first = {}, {}, 0
      ns.App.Set("sort", how)
    end)
    sorts[how] = b
    right = right + SORT_W + 2
  end
  local label = Style.Text(page, "GameFontHighlightSmall", C.dim)
  label:SetPoint("RIGHT", sorts[Settings.SORTS[1]], "LEFT", -6, 0)
  label:SetText("Sort by")
end

-- What shows in the bags, at the right of the page's title.
local function signButtons()
  local right = Style.PAD
  for _, e in ipairs({ { "all", "All signs", 66 }, { "marks", "Marks", 54 }, { "off", "Off", 40 } }) do
    local b = Style.ViewButton(page, e[2], e[3], 22)
    b:SetPoint("TOPRIGHT", -right, -12)
    b:SetScript("OnClick", function() ns.App.SetSigns(e[1]) end)
    signs[e[1]] = b
    right = right + e[3] + 2
  end
  local label = Style.Text(page, "GameFontHighlightSmall", C.dim)
  label:SetPoint("RIGHT", signs.off, "LEFT", -6, 0)
  label:SetText("Show in your bags")
end

local function legend()
  local keys = Style.Text(page, "GameFontHighlightSmall", C.dim)
  keys:SetPoint("BOTTOMLEFT", Style.PAD, 14)
  local parts = {}
  for _, e in ipairs({ { "sell", "marked" }, { "auto", "rarity is on" }, { "keep", "marked" }, { "boe", "not bound" },
    { "worn", "worn" }, { "quest", "quest" }, { "set", "gear set" }, { "safe", "pinned or refundable" } }) do
    local c = Style.MARK[e[1]]
    parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r %s", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), Style.LABEL[e[1]], e[2])
  end
  keys:SetText(table.concat(parts, "   "))
end

-- At the right, below the rarities: unbound gear.
local function boeSwitch()
  boe = Style.Switch(page, "", function(on) ranks = {}; ns.App.SetBoe(on) end)
  boe:SetPoint("TOPRIGHT", -Style.PAD - 4, -RULE_Y - 16)
  boe:SetHitRectInsets(-200, 0, -3, -3) -- its label stands at its left
  boeText = Style.Text(page, "GameFontHighlightSmall", C.text)
  boeText:SetPoint("RIGHT", boe, "LEFT", -7, 0)
  boeText:SetText("Sell gear that isn't bound yet (BoE)")
  boe:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
    GameTooltip:AddLine("Gear that isn't bound yet", 1, 1, 1)
    GameTooltip:AddLine(BOE_HINT, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  boe:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

local function text(template, color, y)
  local t = Style.Text(page, template, color)
  t:SetPoint("TOPLEFT", Style.PAD, -y)
  return t
end

function Tab.Build(p)
  page = p
  Style.PageHeader(page, "What goes to the vendor?",
    "Click an item to mark it: sell, keep, no mark. Right-click: menu. A mark counts for every copy, on all characters.")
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
    b:SetScript("OnClick", function() ranks = {}; ns.App.SetRarity(q, not ns.App.db.rarity[q]) end)
    chips[q] = b
  end
  rule = text("GameFontHighlight", C.accent, RULE_Y)
  now = text("GameFontHighlightSmall", C.text, RULE_Y + 18)
  boeSwitch()
  viewButton("bags", "In your bags", 92, Style.PAD)
  viewButton("sell", "", 116, Style.PAD + 96)
  viewButton("keep", "", 116, Style.PAD + 216)
  sortButtons()
  signButtons()
  legend()
  empty = text("GameFontHighlightSmall", C.dim, GRID_Y + 4)
  footLine = Style.Rect(page, C.line)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", Style.PAD, FOOT_H)
  footLine:SetPoint("BOTTOMRIGHT", -Style.PAD, FOOT_H)
  info = Style.Text(page, "GameFontHighlightSmall", C.text)
  info:SetPoint("BOTTOMLEFT", Style.PAD, 34)
  bar = Style.ScrollBar(page, 3, CELL, scrollTo)
  divider = Style.Rect(page, C.line)
  divider:SetWidth(1)
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", function(_, delta) scrollTo(first - delta) end)
  page.OmnyResize = function(w, h)
    for _, x in ipairs(rows) do x:SetWidth(w - 2 * Style.PAD) end
    width, height = w, h
    layout()
  end
  page.OmnyResize(OmnyForever.PAGE_W, OmnyForever.PAGE_H or 489)
  page:SetScript("OnShow", function() ranks, listed = {}, {}; Tab.Refresh() end)
end
