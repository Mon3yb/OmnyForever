-- LootWatch: its Module Tab in the Omny Forever Hub. Top: the on/off switch
-- and the group's Loot Rules as they are now. Below: what LootWatch does, the
-- previews of both Popups and Reset position.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAD = 16
local page, switch, rulesText, stateText, about

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local ABOUT = "When you join a group, a Popup shows its loot rules: the loot method, the master looter and the "
  .. "threshold. When they change, a red Popup with the raid warning sound shows only what changed (old -> new); "
  .. "a change back to Group Loot comes without the sound. Drag the Popup to move it."

local function heading(text, y)
  local h = Style.Text(page, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", PAD + 4, y)
  h:SetText(text)
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, y - 14)
  rule:SetPoint("TOPRIGHT", -PAD, y - 14)
  rule:SetHeight(1)
end

-- Shows the switch and the Loot Rules as they are now, while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local App = ns.App
  switch:SetOn(App.db ~= nil and App.db.enabled)
  if App.StandAlone() then
    stateText:SetText("|cffff5555The stand-alone LootWatch AddOn is loaded too: this Module stays quiet. "
      .. "Disable LootWatch in the AddOn list.|r")
  elseif App.Enabled() then
    stateText:SetText("Watching the loot rules.")
  else
    stateText:SetText("Off: no Popups.")
  end
  rulesText:SetText(App.CurrentText())
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  switch = Style.Switch(page, "Watch the loot rules", function(on) ns.App.SetEnabled(on) end)
  switch:SetPoint("TOPLEFT", PAD + 4, -PAD - 2)
  stateText = Style.Text(page, "GameFontHighlightSmall", C.dim)
  stateText:SetPoint("TOPLEFT", PAD + 4, -PAD - 26)
  stateText:SetWidth(OmnyForever.PAGE_W - 2 * PAD - 8)
  stateText:SetJustifyH("LEFT")

  heading("LOOT RULES NOW", -76)
  rulesText = Style.Text(page, "GameFontHighlight", C.text)
  rulesText:SetPoint("TOPLEFT", PAD + 4, -100)
  rulesText:SetJustifyH("LEFT")
  rulesText:SetSpacing(3)

  heading("POPUP", -180)
  about = Style.Text(page, "GameFontHighlightSmall", C.dim)
  about:SetPoint("TOPLEFT", PAD + 4, -204)
  about:SetWidth(OmnyForever.PAGE_W - 2 * PAD - 8)
  about:SetJustifyH("LEFT")
  about:SetSpacing(2)
  about:SetText(ABOUT)
  local join = Style.Button(page, "Preview join", 110, 22, function() ns.App.PreviewJoin() end)
  join:SetPoint("TOPLEFT", PAD + 4, -260)
  tooltip(join, "Shows the Popup of a group you join.", "/lw test")
  local change = Style.Button(page, "Preview change", 110, 22, function() ns.App.PreviewChange() end)
  change:SetPoint("LEFT", join, "RIGHT", 8, 0)
  tooltip(change, "Shows the red Popup of a change, with the raid warning sound.", "/lw testwarn")
  local reset = Style.Button(page, "Reset position", 110, 22, function() ns.App.ResetPlace() end)
  reset:SetPoint("LEFT", change, "RIGHT", 8, 0)
  tooltip(reset, "Puts the Popup back at the top of the screen.", "/lw reset")

  -- The Hub resized: the texts take the page's width.
  page.OmnyResize = function(w)
    stateText:SetWidth(w - 2 * PAD - 8)
    about:SetWidth(w - 2 * PAD - 8)
  end
  page:SetScript("OnShow", Tab.Refresh)
end

-- The Minimap Button tooltip section: the Loot Rules, read when the tooltip opens.
function Tab.Tooltip(tip)
  local App = ns.App
  if not App.Enabled() then
    tip:AddLine(App.StandAlone() and "Quiet: stand-alone LootWatch loaded" or "Off", C.dim[1], C.dim[2], C.dim[3])
    return
  end
  for line in App.CurrentText():gmatch("[^\n]+") do tip:AddLine(line, C.text[1], C.text[2], C.text[3]) end
end
