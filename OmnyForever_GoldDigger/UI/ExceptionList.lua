-- GoldDigger: the Item Exceptions in the tab: the menu a right-click on an
-- item's icon opens (Sessions, Stock), and the popup that lists them all.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local ExceptionList = {}
ns.ExceptionList = ExceptionList

local W, IN, ROW_H, ROWS = 420, 18, 26, 8
local LIST_Y = 62
local popup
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

local WORDS = { ignore = "ignored", vendor = "vendor price" }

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
  row.name = Style.Line(row, "GameFontHighlightSmall", C.text, 28, 8, 190)
  row.rule = Style.Line(row, "GameFontHighlightSmall", C.dim, 300, 8, 76, "RIGHT")
  row.remove = Style.Button(row, "Remove", 70, 20, function() ns.App.SetException(row.id) end)
  row.remove:SetPoint("RIGHT")
  return row
end

-- Shows the list as it is now, when it is open.
function ExceptionList.Refresh()
  if not (popup and popup:IsShown()) then return end
  local list = ns.App.Exceptions()
  offset = math.max(0, math.min(offset, #list - ROWS))
  for i, row in ipairs(popup.rows) do
    local e = list[offset + i]
    row:SetShown(e ~= nil)
    if e then
      row.id = e.id
      row.slot:SetItem({ id = e.id, link = e.link, count = 1 })
      row.name:SetText(e.name)
      row.rule:SetText(WORDS[e.rule])
    end
  end
  popup.bar:SetView(offset, ROWS, #list, ROWS * ROW_H)
  popup.note:SetText(#list > 0 and "Saved Sessions keep their values until you reprice them."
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

function ExceptionList.Open()
  offset = 0
  popup:Show()
  ExceptionList.Refresh()
end

function ExceptionList.Hide() popup:Hide() end
