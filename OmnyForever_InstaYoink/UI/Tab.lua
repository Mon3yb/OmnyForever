-- InstaYoink: its Module Tab in the Omny Forever Hub. Fast Loot (Yoink at
-- all) with what the auto-loot setting and its modifier do, the BoP setting
-- (Off / In a group / Always), and the status: the auto-loot setting,
-- Auctionator and DustBuster.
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

local page, fastLoot, fastHint, bopButtons, autoLine, auctionatorLine, dustLine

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

  heading("STATUS", 250)
  autoLine = line(268, C.text)
  auctionatorLine = line(290)
  dustLine = line(308)
  local later = line(334, C.faint, "GameFontDisableSmall")
  later:SetText("Coming next: the Feed of what you loot, with vendor and auction prices and DustBuster's Verdict.")

  page:SetScript("OnShow", Tab.Refresh) -- the Hub shows the page right after building it
end
