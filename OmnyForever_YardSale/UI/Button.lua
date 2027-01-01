-- YardSale: the button at the vendor's window, below its bottom right corner
-- one row down: the tabs reach 31 below the window (measured
-- 2027-01-01), and the row beside them is where other AddOns put buttons. Its tooltip names what the next press sells.
local _, ns = ...

local Style = ns.Style
local Text, Batch = ns.Text, ns.Batch

local Button = {}
ns.Button = Button

local button
local items = {}
local continues = false -- a Batch was already sold at this visit

local function showTooltip()
  if not button:IsVisible() or not GameTooltip then return end
  GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine("YardSale", 1, 1, 1)
  local worth = 0
  for i = 1, math.min(#items, Batch.LIMIT) do
    local item = items[i]
    worth = worth + item.vendor * item.count
    local c = Style.QUALITY[item.quality or 1] or Style.QUALITY[1]
    GameTooltip:AddDoubleLine((item.name or "?") .. (item.count > 1 and " x" .. item.count or ""), Text.WHY[item.why],
      c[1], c[2], c[3], 0.6, 0.6, 0.6)
  end
  if #items > 0 then
    GameTooltip:AddLine("For " .. Text.Money(worth) .. ". The vendor's Buyback holds them all.", 0.6, 0.6, 0.6)
  end
  if #items > Batch.LIMIT then
    GameTooltip:AddLine((#items - Batch.LIMIT) .. " more wait for the next press.", 0.6, 0.6, 0.6)
  end
  if continues and #items > 0 then
    GameTooltip:AddLine("Look at Buyback first: these push the items you just sold out of it.", 1, 0.82, 0, true)
  end
  GameTooltip:AddLine("Right-click: choose what is sold.", 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
end

local function build()
  if button or type(MerchantFrame) ~= "table" then return end
  button = Style.Button(MerchantFrame, "", 130, 22, function(_, mouse)
    if mouse == "RightButton" then OmnyForever.OpenHub("YardSale") else ns.App.Sell() end
  end)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", -4, -34)
  button:SetScript("OnEnter", function(self) self.hovered = true; showTooltip() end)
  button:SetScript("OnLeave", function(self) self.hovered = false; if GameTooltip then GameTooltip:Hide() end end)
end

-- Shows `list` (Pick.List) as what is for sale. again: see Text.Button.
function Button.Show(list, selling, again)
  build()
  if not button then return end
  items, continues = list, again or false
  button.label:SetText(Text.Button(#list, selling, again))
  local c = (#list > 0 and not selling) and Style.COLOR.text or Style.COLOR.dim
  button.label:SetTextColor(c[1], c[2], c[3])
  button:Show()
  if button.hovered then showTooltip() end
end
