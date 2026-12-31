-- YardSale: its Module Tab in the Omny Forever Hub: the settings above, the
-- marked items below.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local HEAD_H, ROW_H, LINE_H = 60, 44, 24
local QUALITIES = { { 2, "Green" }, { 3, "Up to blue" }, { 4, "Up to epic" } }
local SWITCHES = {
  { "auto", "Sell when a vendor opens", "Ten items, so you can buy all of them back. The button then continues. Off: only the button at the vendor sells." },
  { "verdict", "Sell what DustBuster rates best for the vendor", "Armor and weapons you have not marked. Never gear you have worn or keep in an equipment set." },
}

local page, listHead, empty, bar, listTop
local rows, switches, qualities, lines = {}, {}, {}, {}
local first, visible = 0, 1

local function row(label, hint)
  local r = Style.Row(page, OmnyForever.PAGE_W - 2 * Style.PAD, label, hint)
  r:SetHeight(ROW_H - 6)
  r:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H)
  rows[#rows + 1] = r
  return r
end

-- The marked items as { id, mark, name, quality, icon }, "sell" first, by name.
local function marked()
  local out = {}
  for id, mark in pairs(ns.App.db.marks) do
    local name, quality, icon = ns.Game.Describe(id)
    out[#out + 1] = { id = id, mark = mark, name = name or ("Item " .. id), quality = quality, icon = icon }
  end
  table.sort(out, function(a, b)
    if a.mark ~= b.mark then return a.mark == "sell" end
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end

local function line(i)
  if lines[i] then return lines[i] end
  local l = CreateFrame("Frame", nil, page)
  l:SetHeight(LINE_H)
  l:SetPoint("TOPLEFT", Style.PAD, -listTop - (i - 1) * LINE_H)
  l:SetPoint("RIGHT", page, "RIGHT", -Style.PAD - 10, 0)
  l.icon = Style.Icon(l, 20)
  l.icon:SetPoint("LEFT")
  l.name = Style.Text(l, "GameFontHighlightSmall")
  l.name:SetPoint("LEFT", 28, 0)
  l.remove = Style.CloseButton(l, function() ns.App.Mark(l.id, nil) end)
  l.remove:SetSize(LINE_H, LINE_H)
  l.remove:SetPoint("RIGHT")
  l.mark = Style.ViewButton(l, "", 60, 20)
  l.mark:SetPoint("RIGHT", -30, 0)
  l.mark:SetScript("OnClick", function() ns.App.Mark(l.id, l.now == "sell" and "keep" or "sell") end)
  lines[i] = l
  return l
end

local function showList()
  local list = marked()
  first = math.max(0, math.min(first, #list - visible))
  for i = 1, math.max(visible, #lines) do
    local e = i <= visible and list[first + i] or nil
    if e then
      local l = line(i)
      l.id, l.now = e.id, e.mark
      l.icon.icon:SetTexture(e.icon)
      local q = Style.QUALITY[e.quality or 1] or Style.QUALITY[1]
      l.name:SetText(e.name)
      l.name:SetTextColor(q[1], q[2], q[3])
      local m = Style.MARK[e.mark]
      l.mark.label:SetText(e.mark == "sell" and "Sell" or "Keep")
      l.mark.label:SetTextColor(m[1], m[2], m[3])
      l:Show()
    elseif lines[i] then lines[i]:Hide() end
  end
  empty:SetShown(#list == 0)
  bar:SetView(first, visible, #list, visible * LINE_H)
end

function Tab.Refresh()
  local db = ns.App and ns.App.db
  if not (page and db and page:IsVisible()) then return end
  for key, sw in pairs(switches) do sw:SetOn(db[key]) end
  for q, b in pairs(qualities) do b:SetActive(db.quality == q) end
  local has = ns.Others.HasVerdicts()
  rows[2]:SetDisabled(not has, "Needs the Module DustBuster.")
  rows[3]:SetDisabled(not (has and db.verdict))
  showList()
end

function Tab.Build(p)
  page = p
  Style.PageHeader(page, "What goes to the vendor?",
    "Alt-click an item in your bags to mark it: sell, keep, no mark. A mark counts for every copy, on all characters.")
  for _, def in ipairs(SWITCHES) do
    local r = row(def[2], def[3])
    local sw = Style.Switch(r, "", function(on) ns.App.Set(def[1], on) end)
    sw:SetHitRectInsets(0, 0, -6, -6)
    sw:SetPoint("RIGHT", r.value, "RIGHT", -4, 0)
    switches[def[1]] = sw
  end
  local r = row("DustBuster may sell", "The best quality it may sell without a mark.")
  for i, def in ipairs(QUALITIES) do
    local b = Style.ViewButton(r, def[2], 76, 22)
    b:SetPoint("RIGHT", r.value, "RIGHT", -(#QUALITIES - i) * 80 - 4, 0)
    b:SetScript("OnClick", function() ns.App.Set("quality", def[1]) end)
    qualities[def[1]] = b
  end
  listTop = HEAD_H + #rows * ROW_H + 34
  listHead = Style.Heading(page, "Marked items")
  listHead:SetPoint("TOPLEFT", Style.PAD, -listTop + 20)
  empty = Style.Text(page, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOPLEFT", Style.PAD, -listTop - 4)
  empty:SetText("None yet. If Alt-click does not work in your bags: /yard sell, then shift-click the item into chat.")
  bar = Style.ScrollBar(page, 3, LINE_H, function(n) first = n; showList() end)
  bar:SetPoint("TOPRIGHT", -Style.PAD, -listTop)
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", function(_, delta) first = first - delta * 3; showList() end)
  page.OmnyResize = function(w, h)
    for _, x in ipairs(rows) do x:SetWidth(w - 2 * Style.PAD) end
    visible = math.max(1, math.floor((h - listTop - Style.PAD) / LINE_H))
    Tab.Refresh()
  end
  page.OmnyResize(OmnyForever.PAGE_W, OmnyForever.PAGE_H or 489)
  page:SetScript("OnShow", Tab.Refresh)
end
