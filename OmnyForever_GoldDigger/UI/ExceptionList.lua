-- GoldDigger: the Item Exceptions in the tab: the menu a right-click on an
-- item's icon opens (Sessions, Stock), and the popup that lists them all,
-- the ignored items and those at their vendor price each in a view.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local ExceptionList = {}
ns.ExceptionList = ExceptionList

local W, IN, ROW_H, ROWS = 420, 18, 26, 8
local VIEWS_Y, LIST_Y = 60, 90
local VIEWS = { { key = "ignore", label = "Ignored" }, { key = "vendor", label = "Vendor price" } }
local popup
local view = "ignore" -- the rule whose items are listed
local offset = 0

-- The menu of `item` ({ id, link }) at `owner`; the choice it has is marked.
function ExceptionList.Menu(owner, item)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  ns.Game.HideTooltip()
  MenuUtil.CreateContextMenu(owner, function(_, root)
    for _, choice in ipairs({ { nil, "Best price" }, { "vendor", "Always vendor price" }, { "ignore", "Ignore this item" } }) do
      local rule = choice[1]
      root:CreateRadio(choice[2], function() return ns.App.Exception(item.id) == rule end, function()
        ns.App.SetException(item.id, rule, item.link)
        return MenuResponse and MenuResponse.CloseAll
      end)
    end
  end)
end

local function onWheel(_, delta)
  offset = offset + (delta > 0 and -1 or 1) -- kept inside by Refresh
  ns.Game.HideTooltip()
  ExceptionList.Refresh()
end

local function newRow(i)
  local row = CreateFrame("Frame", nil, popup.box)
  row:SetSize(W - 2 * IN, ROW_H)
  row:SetPoint("TOPLEFT", IN, -LIST_Y - (i - 1) * ROW_H)
  row.slot = Style.ItemIcon(row, 20)
  row.slot:SetPoint("LEFT")
  row.name = Style.Line(row, "GameFontHighlightSmall", C.text, 28, 8, 270)
  row.remove = Style.Button(row, "Remove", 70, 20, function() ns.App.SetException(row.id) end)
  row.remove:SetPoint("RIGHT")
  return row
end

-- Shows the list as it is now, when it is open.
function ExceptionList.Refresh()
  if not (popup and popup:IsShown()) then return end
  local list, count = nil, 0
  for _, v in ipairs(VIEWS) do
    local of = ns.App.Exceptions(v.key)
    if v.key == view then list = of end
    count = count + #of
    popup.views[v.key].label:SetText(v.label .. " " .. #of)
    popup.views[v.key]:SetActive(v.key == view)
  end
  offset = math.max(0, math.min(offset, #list - ROWS))
  for i, row in ipairs(popup.rows) do
    local e = list[offset + i]
    row:SetShown(e ~= nil)
    if e then
      row.id = e.id
      row.slot:SetItem({ id = e.id, link = e.link, count = 1 })
      row.name:SetText(e.name)
    end
  end
  popup.bar:SetView(offset, ROWS, #list, ROWS * ROW_H)
  popup.note:SetText(count > 0 and "Saved Sessions keep their values until you reprice them."
    or "None. Right-click an item in Sessions or Stock.")
end

function ExceptionList.Build(page)
  popup = CreateFrame("Frame", nil, page)
  popup:SetAllPoints()
  popup:SetFrameLevel((page:GetFrameLevel() or 0) + 20)
  popup:EnableMouse(true)
  popup:EnableMouseWheel(true)
  popup:SetScript("OnMouseWheel", onWheel)
  Style.Fill(popup, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, popup)
  box:SetSize(W, LIST_Y + ROWS * ROW_H + 50)
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  Style.Line(box, 15, C.text, IN, 16):SetText("Item exceptions")
  popup.box, popup.rows = box, {}
  popup.note = Style.Line(box, "GameFontHighlightSmall", C.dim, IN, 38, W - 2 * IN)
  popup.views = {}
  for i, v in ipairs(VIEWS) do
    local b = Style.ViewButton(box, v.label, 110, 19)
    b:SetPoint("TOPLEFT", IN + (i - 1) * 114, -VIEWS_Y)
    b:SetScript("OnClick", function()
      view, offset = v.key, 0
      ns.Game.HideTooltip()
      ExceptionList.Refresh()
    end)
    popup.views[v.key] = b
  end
  for i = 1, ROWS do popup.rows[i] = newRow(i) end
  popup.bar = Style.ScrollBar(box, 3, 100, function(n)
    offset = n
    ns.Game.HideTooltip()
    ExceptionList.Refresh()
  end)
  popup.bar:SetPoint("TOPRIGHT", -8, -LIST_Y)
  popup.close = Style.Button(box, "Close", 90, 24, function() popup:Hide() end)
  popup.close:SetPoint("BOTTOMRIGHT", -IN, 14)
  popup:Hide()
  page.exceptionList = popup
end

-- Opens it on the ignored items, or on the others when none is ignored.
function ExceptionList.Open()
  view, offset = #ns.App.Exceptions("ignore") == 0 and #ns.App.Exceptions("vendor") > 0 and "vendor" or "ignore", 0
  popup:Show()
  ExceptionList.Refresh()
end

function ExceptionList.Hide() popup:Hide() end
