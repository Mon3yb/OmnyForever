-- DustBuster: its Module Tab in the Omny Forever Hub: three sub-tabs, Gain
-- (UI/GainView.lua), Own Rates (UI/RatesView.lua) and Settings
-- (UI/SettingsView.lua), and beside them the character's skill and the age of
-- the prices. Also its section in the Minimap Button tooltip.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAD = 16
local VIEWS = {
  { key = "gain", label = "Gain", width = 64, view = ns.GainView },
  { key = "rates", label = "Own Rates", width = 88, view = ns.RatesView },
  { key = "settings", label = "Settings", width = 78, view = ns.SettingsView },
}
local page, status
local shown = "gain"

-- The Minimap Button tooltip section: today's Gain.
function Tab.Tooltip(tooltip)
  local today = ns.App.Totals().today
  local r, g, b = ns.GainView.GainColor(today.gain)
  tooltip:AddLine("Today " .. ns.Money.Signed(today.gain) .. " (" .. today.count
    .. (today.count == 1 and " disenchant)" or " disenchants)"), r, g, b)
end

local function pricesText()
  if not ns.Auction.Available() then return "Auctionator missing: no prices" end
  return "Auctionator prices"
end

-- Shows everything as it is now (only the sub-tab on screen draws).
function Tab.Refresh()
  if not page then return end
  local skill = ns.App.skill
  status:SetText((skill and ("Enchanting " .. skill) or "This character cannot disenchant") .. "  ·  " .. pricesText())
  for _, v in ipairs(VIEWS) do
    if v.key == shown then v.view.Refresh() end
  end
end

-- Opens a sub-tab: "gain", "rates" or "settings".
function Tab.Show(key)
  shown = key
  if not page then return end
  for _, v in ipairs(VIEWS) do
    v.frame:SetShown(v.key == key)
    v.button:SetActive(v.key == key)
  end
  Tab.Refresh()
end

function Tab.Build(parent)
  page = parent
  local x = PAD
  for _, v in ipairs(VIEWS) do
    v.button = Style.ViewButton(page, v.label, v.width, 22)
    v.button:SetPoint("TOPLEFT", x, -14)
    v.button:SetScript("OnClick", function() Tab.Show(v.key) end)
    x = x + v.width + 4
    v.frame = CreateFrame("Frame", nil, page)
    v.frame:SetAllPoints(page)
    v.view.Build(v.frame)
  end
  status = Style.Text(page, "GameFontHighlightSmall", C.dim)
  status:SetPoint("TOPRIGHT", -PAD, -19)
  page.OmnyResize = function(w, h)
    for _, v in ipairs(VIEWS) do v.view.Resize(w, h) end
  end
  page.OmnyResize(OmnyForever.PAGE_W, OmnyForever.PAGE_H or 489)
  Tab.Show(shown)
end
