-- YardSale: the button in the vendor's window, in the strip along its bottom edge
-- left of the player's money, which is empty at ordinary vendors (measured
-- 2027-01-01: 208 x 22 from the left; below the window other AddOns put buttons).
-- Its tooltip names what the next press sells.
local _, ns = ...

local Style = ns.Style
local Text, Batch = ns.Text, ns.Batch

local Button = {}
ns.Button = Button

local button
local items = {}
local continues = false -- a Batch was already sold at this visit

-- The line above the total, in the middle of an empty row. It is a texture of the
-- tooltip itself: a frame of our own lay under the tooltip's background however high its
-- level was (seen in game at 500 and at 9000, 2027-01-01). Others use the tooltip too, so
-- the line goes whenever the tooltip is cleared or hidden.
local sum
local function hideSum() if sum then sum:Hide() end end
local function hideTooltip()
  hideSum()
  if GameTooltip then GameTooltip:Hide() end
end

local function drawSum(row)
  local text = _G["GameTooltipTextLeft" .. row]
  local width = ns.Game.Number(GameTooltip:GetWidth())
  if not (text and width) then return end
  if not sum then
    sum = Style.Rect(GameTooltip, { 0.6, 0.6, 0.6, 1 }, "OVERLAY")
    GameTooltip:HookScript("OnTooltipCleared", hideSum)
    GameTooltip:HookScript("OnHide", hideSum)
  end
  sum:SetSize(width - 20, 1) -- the tooltip keeps 10 free on each side
  sum:ClearAllPoints()
  sum:SetPoint("LEFT", text, "LEFT")
  sum:Show()
end

local function showTooltip()
  hideSum()
  if not button:IsVisible() or not GameTooltip then return end
  GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine("YardSale", 1, 1, 1)
  local worth, row = 0, nil
  for i = 1, math.min(#items, Batch.LIMIT) do
    local item = items[i]
    local price = item.vendor * item.count -- of the whole stack, so the lines add up to the sum below
    worth = worth + price
    local c = Style.QUALITY[item.quality or 1] or Style.QUALITY[1]
    GameTooltip:AddDoubleLine((item.name or "?") .. (item.count > 1 and " x" .. item.count or "") .. "  |cff999999" .. Text.WHY[item.why] .. "|r", Text.Column(price),
      c[1], c[2], c[3], 1, 1, 1)
  end
  if #items > 0 then
    GameTooltip:AddLine(" ")
    row = GameTooltip:NumLines()
    GameTooltip:AddDoubleLine("Total", Text.Column(worth), 1, 0.82, 0, 1, 0.82, 0)
    GameTooltip:AddLine("The vendor's Buyback holds them all.", 0.6, 0.6, 0.6)
  end
  if #items > Batch.LIMIT then
    GameTooltip:AddLine((#items - Batch.LIMIT) .. " more wait for the next press.", 0.6, 0.6, 0.6)
  end
  if continues and #items > 0 then
    GameTooltip:AddLine("Look at Buyback first: these push the items you just sold out of it.", 1, 0.82, 0, true)
  end
  GameTooltip:AddLine("Right-click: choose what is sold.", 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
  if row then drawSum(row) end
end

-- A vendor who takes other currencies shows them in the strip: then the button hangs
-- below the window, one row under the tabs and other AddOns' buttons.
-- The window's metal border and its shadow cover the lowest 7 units (screenshot and probe).
-- Asked of the vendor at every look, not of the frame that shows them: that one
-- starts out shown, and is put away before it was ever visible, without an OnHide.
local function place()
  button:ClearAllPoints()
  if ns.Game.OtherCurrencies() then button:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", -4, -34)
  else button:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", 9, 8) end
end

local function build()
  if button or type(MerchantFrame) ~= "table" then return end
  button = Style.Button(MerchantFrame, "", 150, 15, function(_, mouse)
    if mouse == "RightButton" then OmnyForever.OpenHub("YardSale") else ns.App.Sell() end
  end)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetFrameLevel((ns.Game.Number(MerchantFrame:GetFrameLevel()) or 1) + 10) -- above the window's border
  -- The logo and a coloured border, as on SnackBar's button at the auction house.
  Style.Border(button, Style.COLOR.accent, "ARTWORK")
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(OmnyForever.ICON)
  icon:SetSize(12, 12)
  icon:SetPoint("LEFT", 4, 0)
  button.label:ClearAllPoints()
  button.label:SetPoint("LEFT", icon, "RIGHT", 5, 0)
  button:SetScript("OnEnter", function(self) self.hovered = true; showTooltip() end)
  button:SetScript("OnLeave", function(self) self.hovered = false; hideTooltip() end)
end

-- Shows `list` (Pick.List) as what is for sale. again: see Text.Button.
function Button.Show(list, selling, again)
  build()
  if not button then return end
  items, continues = list, again or false
  place()
  button.label:SetText(Text.Button(#list, selling, again))
  local c = (#list > 0 and not selling) and Style.COLOR.accent or Style.COLOR.dim
  button.label:SetTextColor(c[1], c[2], c[3])
  button:Show()
  if button.hovered then showTooltip() end
end
