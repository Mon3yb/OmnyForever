-- InstaYoink: its Module Tab in the Omny Forever Hub. Fast Loot (Yoink at
-- all) with what the auto-loot setting and its modifier do, the BoP setting
-- (Off / In a group / Always), the Feed (on, money, minimum quality, the
-- prices on a Toast, the Verdict chip, Unlock, Reset position, Test), and the
-- status: the auto-loot setting, Auctionator and DustBuster.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAD = 16
local TEXT_W = OmnyForever.PAGE_W - 2 * PAD - 8

local BOP_CHOICES = {
  { mode = "off", label = "Off", width = 60, note = "BoP items are looted like everything else." },
  { mode = "group", label = "In a group", width = 90,
    note = "BoP items stay in the loot window while you are in a party or raid. Solo they are looted." },
  { mode = "always", label = "Always", width = 70, note = "BoP items always stay in the loot window." },
}

local QUALITY_CHOICES = {
  { q = 0, label = "Poor", width = 50 }, { q = 1, label = "Common", width = 64 },
  { q = 2, label = "Uncommon", width = 76 }, { q = 3, label = "Rare", width = 50 }, { q = 4, label = "Epic", width = 50 },
}

local PRICE_CHOICES = {
  { mode = "vendor", label = "Vendor", width = 60, note = "The vendor price of the stack (V)." },
  { mode = "ah", label = "AH", width = 44, note = "Auctionator's price of the stack (AH), for items that can be sold there." },
  { mode = "both", label = "Both", width = 54, note = "The vendor and the auction price of the stack." },
}
local RIGHT_X = PAD + 4 + 440 -- the Feed's right column: prices and the chip

local page, priceButtons, chipSwitch, fastLoot, fastHint, bopButtons, autoLine, auctionatorLine, dustLine
local feedSwitch, moneySwitch, qualityButtons, unlockButton

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function heading(text, y)
  local h = Style.Text(page, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", PAD + 4, -y)
  h:SetText(text)
  return h
end

local function line(y, color, template)
  local t = Style.Text(page, template or "GameFontHighlightSmall", color or C.dim)
  t:SetPoint("TOPLEFT", PAD + 4, -y)
  t:SetWidth(TEXT_W)
  t:SetJustifyH("LEFT")
  return t
end

local function modifierName() return ns.Text.Modifier(ns.Game.ModifierKey()) end

-- Shows the settings and the status as they are now, while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local settings = ns.App.Settings()
  local modifier = modifierName()
  if settings then
    fastLoot:SetOn(settings:FastLoot())
    for _, b in ipairs(bopButtons) do
      local color = settings:BoP() == b.mode and C.accent or C.dim
      b.label:SetTextColor(color[1], color[2], color[3])
    end
  end
  if settings then
    feedSwitch:SetOn(settings:Feed())
    moneySwitch:SetOn(settings:ShowMoney())
    for _, b in ipairs(qualityButtons) do
      local on = settings:MinQuality() == b.q
      local color = on and Style.QUALITY[b.q] or C.dim
      b.label:SetTextColor(color[1], color[2], color[3])
      b.mark:SetShown(on)
    end
    for _, b in ipairs(priceButtons) do
      local on = settings:Prices() == b.mode
      local color = on and C.accent or C.dim
      b.label:SetTextColor(color[1], color[2], color[3])
      b.mark:SetShown(on)
    end
    chipSwitch:SetOn(settings:Chip())
  end
  unlockButton.label:SetText(ns.App.Unlocked() and "Lock" or "Unlock")
  fastHint:SetText("Hold " .. modifier .. " while looting to flip it: the game's auto-loot setting and its key decide, "
    .. "InstaYoink never fights them.")
  autoLine:SetText(ns.Text.AutoLoot(ns.Game.AutoLootDefault(), modifier))
  auctionatorLine:SetText(ns.Text.Detected("Auctionator", ns.Game.Loaded("Auctionator")))
  dustLine:SetText(ns.Text.Detected("DustBuster", ns.Game.Loaded("OmnyForever_DustBuster")))
end

-- Builds the Module Tab into `p`, the empty page below the Hub's tab row
-- (OmnyForever.RegisterModule's `tab`; called once, the first time it shows).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)

  local intro = line(PAD, C.text, "GameFontHighlight")
  intro:SetText("InstaYoink empties every loot window the moment it opens.")
  local more = line(PAD + 22)
  more:SetText("What stays behind (BoP items by the setting below, master loot, full bags) is left in the loot window, "
    .. "which then shows. Quest items are always looted.")

  heading("FAST LOOT", 86)
  fastLoot = Style.Switch(page, "Fast Loot", function(on) ns.App.SetFastLoot(on) end)
  fastLoot:SetPoint("TOPLEFT", PAD + 4, -104)
  tooltip(fastLoot, "Fast Loot", "Empties a loot window at once whenever the game would auto-loot it. Off: the loot "
    .. "window behaves as usual.")
  fastHint = line(128)

  heading("BOP ITEMS LEFT BEHIND", 166)
  bopButtons = {}
  local x = PAD + 4
  for _, choice in ipairs(BOP_CHOICES) do
    local b = Style.Button(page, choice.label, choice.width, 20, function() ns.App.SetBoP(choice.mode) end)
    b:SetPoint("TOPLEFT", x, -184)
    b.mode = choice.mode
    tooltip(b, choice.label, choice.note)
    bopButtons[#bopButtons + 1] = b
    x = x + choice.width + 4
  end
  local bopNote = line(212)
  bopNote:SetText("An item whose bind type the game has not loaded yet counts as BoP. Quest items are always looted.")

  heading("FEED", 250)
  feedSwitch = Style.Switch(page, "Feed", function(on) ns.App.SetFeed(on) end)
  feedSwitch:SetPoint("TOPLEFT", PAD + 4, -268)
  tooltip(feedSwitch, "Feed", "Shows each item you loot as a Toast at the bottom right, with the vendor and auction "
    .. "price of the stack and DustBuster's Verdict. The same item again counts up on its Toast. A BoP item left in the loot window gets a hint.")
  moneySwitch = Style.Switch(page, "Show money", function(on) ns.App.SetShowMoney(on) end)
  moneySwitch:SetPoint("TOPLEFT", PAD + 4 + 220, -268)
  tooltip(moneySwitch, "Show money", "Looted money (also your share in a group) as a Toast in the Feed.")
  local from = line(298, C.dim)
  from:SetWidth(60)
  from:SetText("From")
  qualityButtons = {}
  x = PAD + 4 + 44
  for _, choice in ipairs(QUALITY_CHOICES) do
    local b = Style.Button(page, choice.label, choice.width, 20, function() ns.App.SetMinQuality(choice.q) end)
    b:SetPoint("TOPLEFT", x, -294)
    b.q = choice.q
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
    tooltip(b, "From " .. choice.label, "Items below this quality get no Toast. A BoP hint always shows.")
    qualityButtons[#qualityButtons + 1] = b
    x = x + choice.width + 4
  end
  local pricesLabel = Style.Text(page, "GameFontHighlightSmall", C.dim)
  pricesLabel:SetPoint("TOPLEFT", RIGHT_X, -298)
  pricesLabel:SetText("Prices")
  priceButtons = {}
  x = RIGHT_X + 44
  for _, choice in ipairs(PRICE_CHOICES) do
    local b = Style.Button(page, choice.label, choice.width, 20, function() ns.App.SetPrices(choice.mode) end)
    b:SetPoint("TOPLEFT", x, -294)
    b.mode = choice.mode
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
    tooltip(b, "Prices: " .. choice.label, choice.note .. " A price not known is a dash.")
    priceButtons[#priceButtons + 1] = b
    x = x + choice.width + 4
  end
  chipSwitch = Style.Switch(page, "Verdict chip", function(on) ns.App.SetChip(on) end)
  chipSwitch:SetPoint("TOPLEFT", RIGHT_X, -324)
  tooltip(chipSwitch, "Verdict chip", "DustBuster's Verdict on the right of a Toast: AH (auction house), VND (vendor) "
    .. "or DE (disenchant). Only with DustBuster, and only for items it gives a Verdict (green, blue and epic armor "
    .. "and weapons).")
  unlockButton = Style.Button(page, "Unlock", 70, 20, function() ns.App.SetUnlocked(not ns.App.Unlocked()) end)
  unlockButton:SetPoint("TOPLEFT", PAD + 4, -324)
  tooltip(unlockButton, "Unlock / Lock", "Unlock to drag the Feed where you want it; Lock when it is in place.")
  local reset = Style.Button(page, "Reset position", 100, 20, function() ns.App.ResetPosition() end)
  reset:SetPoint("TOPLEFT", PAD + 4 + 74, -324)
  tooltip(reset, "Reset position", "Puts the Feed back at the bottom right, above the bags.")
  local test = Style.Button(page, "Test", 60, 20, function() ns.App.Test() end)
  test:SetPoint("TOPLEFT", PAD + 4 + 178, -324)
  tooltip(test, "Test", "Shows sample Toasts: items, money and a BoP hint (also /yoink test).")
  local feedNote = line(352)
  feedNote:SetText("Hover a Toast to see the item and keep it. Toasts fade after 6 seconds; a BoP hint stays until "
    .. "you take the item or close the loot window.")

  heading("STATUS", 384)
  autoLine = line(402, C.text)
  auctionatorLine = line(424)
  dustLine = line(442)

  page:SetScript("OnShow", Tab.Refresh) -- the Hub shows the page right after building it
end
