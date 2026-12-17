-- InstaYoink: its Module Tab in the Omny Forever Hub. Fast Loot (Yoink at
-- all) with what the auto-loot setting and its modifier do, the BoP setting
-- (Off / In a group / Always), the Feed (on, money, minimum quality, the
-- prices on a Toast, the Verdict chip, Unlock, Reset position, Test), and the
-- status: the auto-loot setting, Auctionator and DustBuster. A view over the
-- page holds Always Yoink: the list (BoP items looted anyway), a box to add
-- one and the BoP items recently Left Behind. Another holds the Feed look
-- (scale, background, width, Toast time, Max Toasts, grow direction, icons,
-- the price line, Reset look); while it is open the Feed shows sample Toasts.
--
-- The box takes an item link, an item ID or a cached name, and an item
-- dragged onto it. No shift-click into it: hooking the chat's link insertion
-- taints the chat edit box on Forever (SnackBar, 2026-12-16); "/yoink always"
-- + shift-click in chat does that instead.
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
local alwaysButton, alwaysView
local lookView, lookControls, feedNote = nil, {}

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

-- The Always Yoink view -------------------------------------------------------------------

local ROW_H, LIST_ROWS = 22, 12
local LIST_TOP = 92
local LIST_W = 400
local RECENT_X = PAD + 4 + LIST_W + 30
local RECENT_W = OmnyForever.PAGE_W - RECENT_X - PAD
local listRows, recentRows, listBar, listEmpty, recentEmpty, listHeading, input = {}, {}
local listOffset = 0

-- The item `id` to show: its name in its quality colour and its link for
-- the tooltip; while the client has not loaded it, from `given` (the link
-- it was Left Behind with), else "item <id>" in white.
local function itemLook(id, given)
  local name, quality, link = ns.Game.ItemDisplay(id)
  if not name and type(given) == "string" then
    name, quality = ns.Format.LinkName(given), ns.Feed.LinkQuality(given)
  end
  return name or ("item " .. id), Style.QUALITY[quality or 1] or Style.QUALITY[1], given or link or ("item:" .. id)
end

-- One row: icon, name, a button on the right (Remove / Add); the item's
-- tooltip on hover. onClick(row) with row.id the item.
local function itemRow(parent, x, y, width, label, onClick)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(width, ROW_H - 2)
  row:SetPoint("TOPLEFT", x, -y)
  Style.Highlight(row, 0.08)
  row.icon = Style.Icon(row, 18)
  row.icon:SetPoint("LEFT", 2, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 26, 0)
  row.name:SetWidth(width - 26 - 70)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.button = Style.Button(row, label, 60, 18, function() onClick(row) end)
  row.button:SetPoint("RIGHT", -2, 0)
  row:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  row:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  row:SetScript("OnReceiveDrag", function() ns.App.DropAlways() end)
  row:Hide()
  return row
end

local function fillRow(row, id, link)
  local name, color, known = itemLook(id, link)
  row.id, row.link = id, known
  row.icon.icon:SetTexture(ns.Game.ItemIcon(id))
  row.name:SetText(name)
  row.name:SetTextColor(color[1], color[2], color[3])
  row:Show()
end

local function showList()
  local list = ns.App.AlwaysList()
  listOffset = math.max(0, math.min(listOffset, #list - LIST_ROWS))
  for i, row in ipairs(listRows) do
    local id = list[listOffset + i]
    if id then fillRow(row, id) else row:Hide() end
  end
  listBar:SetView(listOffset, LIST_ROWS, #list)
  listEmpty:SetShown(#list == 0)
  listHeading:SetText("ON THE LIST (" .. #list .. ")")
  local recent = ns.App.Recent()
  for i, row in ipairs(recentRows) do
    local e = recent[i]
    if e then
      fillRow(row, e.id, e.link)
      row.button:SetShown(not ns.App.IsAlways(e.id))
    else
      row:Hide()
    end
  end
  recentEmpty:SetShown(#recent == 0)
end

local function submit()
  local text = input:GetText()
  if text and text:match("%S") and ns.App.AddAlways(text) then input:SetText("") end
  input:ClearFocus()
end

local function buildAlways()
  alwaysView = CreateFrame("Frame", nil, page)
  alwaysView:SetAllPoints()
  alwaysView:SetFrameLevel(page:GetFrameLevel() + 30)
  alwaysView:EnableMouse(true)
  Style.Fill(alwaysView, C.panel)
  alwaysView:SetScript("OnReceiveDrag", function() ns.App.DropAlways() end)
  alwaysView:SetScript("OnMouseUp", function() ns.App.DropAlways() end)
  local h = Style.Text(alwaysView, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", PAD + 4, -PAD)
  h:SetText("ALWAYS YOINK (BoP items looted anyway)")
  local back = Style.Button(alwaysView, "Back", 60, 20, function() Tab.ShowAlways(false) end)
  back:SetPoint("TOPRIGHT", -PAD, -PAD + 4)
  local note = Style.Text(alwaysView, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", PAD + 4, -PAD - 18)
  note:SetWidth(TEXT_W - 70)
  note:SetJustifyH("LEFT")
  note:SetText("These items are never left behind for being BoP, also in a group (e.g. BoP crafting mats). Master "
    .. "loot, full bags and quest items stay as they are.")

  listHeading = Style.Text(alwaysView, "GameFontDisableSmall", C.accent)
  listHeading:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP + 18)
  local list = CreateFrame("Frame", nil, alwaysView)
  list:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP)
  list:SetSize(LIST_W, LIST_ROWS * ROW_H)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    listOffset = listOffset - delta * 3
    showList()
  end)
  for i = 1, LIST_ROWS do
    listRows[i] = itemRow(list, 0, (i - 1) * ROW_H, LIST_W, "Remove", function(row) ns.App.RemoveAlways(row.id) end)
    listRows[i]:EnableMouseWheel(true)
    listRows[i]:SetScript("OnMouseWheel", function(_, delta)
      listOffset = listOffset - delta * 3
      showList()
    end)
  end
  listBar = Style.ScrollBar(alwaysView, 3, LIST_ROWS * ROW_H - 2)
  listBar:SetPoint("TOPLEFT", PAD + 4 + LIST_W + 4, -LIST_TOP)
  listEmpty = Style.Text(alwaysView, "GameFontHighlightSmall", C.faint)
  listEmpty:SetPoint("TOPLEFT", PAD + 8, -LIST_TOP - 4)
  listEmpty:SetText("Nothing yet: add an item below, or one you left behind on the right.")

  local y = LIST_TOP + LIST_ROWS * ROW_H + 12
  input = CreateFrame("EditBox", nil, alwaysView)
  input:SetSize(240, 20)
  input:SetPoint("TOPLEFT", PAD + 4, -y)
  Style.Fill(input, C.bg)
  Style.Border(input, C.line)
  input:SetFontObject("GameFontHighlightSmall")
  input:SetTextInsets(6, 6, 0, 0)
  input:SetAutoFocus(false)
  input:SetMaxLetters(255)
  local hint = Style.Text(input, "GameFontDisableSmall", C.faint)
  hint:SetPoint("LEFT", 6, 0)
  hint:SetText("Item link, item ID or name")
  input:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
  input:SetScript("OnEnterPressed", submit)
  input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  input:SetScript("OnReceiveDrag", function() ns.App.DropAlways() end)
  local add = Style.Button(alwaysView, "Add", 50, 20, submit)
  add:SetPoint("LEFT", input, "RIGHT", 6, 0)
  local how = Style.Text(alwaysView, "GameFontDisableSmall", C.faint)
  how:SetPoint("TOPLEFT", PAD + 4, -y - 26)
  how:SetWidth(LIST_W)
  how:SetJustifyH("LEFT")
  how:SetText("Or drag an item here, or type /yoink always and shift-click the item into chat. A name works for "
    .. "items the game has seen.")

  local r = Style.Text(alwaysView, "GameFontDisableSmall", C.accent)
  r:SetPoint("TOPLEFT", RECENT_X, -LIST_TOP + 18)
  r:SetText("RECENTLY LEFT BEHIND (BoP)")
  for i = 1, ns.Always.Recent.MAX do
    recentRows[i] = itemRow(alwaysView, RECENT_X, LIST_TOP + (i - 1) * ROW_H, RECENT_W, "Add",
      function(row) ns.App.AddAlways(row.id) end)
  end
  recentEmpty = Style.Text(alwaysView, "GameFontHighlightSmall", C.faint)
  recentEmpty:SetPoint("TOPLEFT", RECENT_X + 4, -LIST_TOP - 4)
  recentEmpty:SetWidth(RECENT_W - 8)
  recentEmpty:SetJustifyH("LEFT")
  recentEmpty:SetText("BoP items InstaYoink leaves in the loot window show here (this session).")

  alwaysView:SetScript("OnShow", showList)
  alwaysView:SetScript("OnHide", function() input:ClearFocus() end)
  alwaysView:Hide()
end

-- Shows the Always Yoink view over the page (true) or the settings (false).
function Tab.ShowAlways(on)
  if not alwaysView then return end
  if on and lookView then lookView:Hide() end
  alwaysView:SetShown(on == true)
  Tab.Refresh()
end

-- The Feed look view ----------------------------------------------------------------------

local LOOK_TOP = 74
local LOOK_STEP = 26
local GROW_CHOICES = {
  { mode = "up", label = "Up", width = 50, note = "The newest Toast at the bottom of the Feed's place, older ones above it." },
  { mode = "down", label = "Down", width = 56, note = "The newest Toast at the top of the Feed's place, older ones below it." },
}

-- A number of the look with - and + (one step of its range each).
local function lookStepper(y, label, key, note)
  local text = Style.Text(lookView, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  local hit = CreateFrame("Frame", nil, lookView)
  hit:SetAllPoints(text)
  hit:EnableMouse(true)
  tooltip(hit, label, note)
  local minus = Style.Button(lookView, "-", 20, 20, function() ns.App.StepLook(key, -1) end)
  minus:SetPoint("TOPLEFT", PAD + 4 + 110, -y)
  local value = Style.Text(lookView, "GameFontHighlightSmall", C.text)
  value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  value:SetWidth(70)
  value:SetJustifyH("CENTER")
  local plus = Style.Button(lookView, "+", 20, 20, function() ns.App.StepLook(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  lookControls[#lookControls + 1] = function(look) value:SetText(ns.Format.Look(key, look[key])) end
end

local function lookSwitch(x, y, label, key, note)
  local sw = Style.Switch(lookView, label, function(on) ns.App.SetLook(key, on) end)
  sw:SetPoint("TOPLEFT", x, -y)
  tooltip(sw, label, note)
  lookControls[#lookControls + 1] = function(look) sw:SetOn(look[key]) end
end

local function buildLook()
  lookView = CreateFrame("Frame", nil, page)
  lookView:SetAllPoints()
  lookView:SetFrameLevel(page:GetFrameLevel() + 30)
  lookView:EnableMouse(true)
  Style.Fill(lookView, C.panel)
  local h = Style.Text(lookView, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", PAD + 4, -PAD)
  h:SetText("FEED LOOK")
  local back = Style.Button(lookView, "Back", 60, 20, function() Tab.ShowLook(false) end)
  back:SetPoint("TOPRIGHT", -PAD, -PAD + 4)
  local note = Style.Text(lookView, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", PAD + 4, -PAD - 18)
  note:SetWidth(TEXT_W - 70)
  note:SetJustifyH("LEFT")
  note:SetText("How the Feed's Toasts look, for the whole account. Changes show at once: while this view is open the "
    .. "Feed shows sample Toasts.")

  local y = LOOK_TOP
  lookStepper(y, "Scale", "scale", "The size of the whole Feed (60% to 160%).")
  lookStepper(y + LOOK_STEP, "Background", "opacity", "How solid a Toast's background is (30% to 100%).")
  lookStepper(y + 2 * LOOK_STEP, "Width", "width", "The width of a Toast (240 to 380 px).")
  lookStepper(y + 3 * LOOK_STEP, "Toast time", "life", "How long a Toast shows before it fades (3 to 30 s). A "
    .. "BoP hint stays until you take the item or close the loot window.")
  lookStepper(y + 4 * LOOK_STEP, "Max Toasts", "maxToasts", "How many Toasts show at once (3 to 10); past that the "
    .. "one closest to its end goes.")

  local growLabel = Style.Text(lookView, "GameFontHighlightSmall", C.dim)
  growLabel:SetPoint("TOPLEFT", RIGHT_X, -y - 4)
  growLabel:SetText("Grow")
  local x = RIGHT_X + 44
  for _, choice in ipairs(GROW_CHOICES) do
    local b = Style.Button(lookView, choice.label, choice.width, 20, function() ns.App.SetLook("grow", choice.mode) end)
    b:SetPoint("TOPLEFT", x, -y)
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
    tooltip(b, "Grow " .. choice.label, choice.note)
    lookControls[#lookControls + 1] = function(look)
      local on = look.grow == choice.mode
      local color = on and C.accent or C.dim
      b.label:SetTextColor(color[1], color[2], color[3])
      b.mark:SetShown(on)
    end
    x = x + choice.width + 4
  end
  lookSwitch(RIGHT_X, y + LOOK_STEP + 2, "Show icons", "icons", "The item's icon on the left of a Toast.")
  lookSwitch(RIGHT_X, y + 2 * LOOK_STEP + 2, "Show the price line", "priceLine", "The second line of an item "
    .. "Toast: the vendor and the auction price and the Verdict chip. Off: one compact line with the name and the "
    .. "best value.")

  y = y + 5 * LOOK_STEP + 16
  local reset = Style.Button(lookView, "Reset look", 90, 20, function() ns.App.ResetLook() end)
  reset:SetPoint("TOPLEFT", PAD + 4, -y)
  tooltip(reset, "Reset look", "Back to the look InstaYoink starts with: 100%, 97%, 290 px, 10 s, 6 Toasts, growing "
    .. "up, icons and price line on.")
  local test = Style.Button(lookView, "Test", 60, 20, function() ns.App.Test() end)
  test:SetPoint("TOPLEFT", PAD + 4 + 94, -y)
  tooltip(test, "Test", "Shows sample Toasts again (also /yoink test).")
  local unlock = Style.Button(lookView, "Unlock", 70, 20, function() ns.App.SetUnlocked(not ns.App.Unlocked()) end)
  unlock:SetPoint("TOPLEFT", PAD + 4 + 158, -y)
  tooltip(unlock, "Unlock / Lock", "Unlock to drag the Feed where you want it; Lock when it is in place.")
  lookControls[#lookControls + 1] = function() unlock.label:SetText(ns.App.Unlocked() and "Lock" or "Unlock") end
  local where = Style.Text(lookView, "GameFontDisableSmall", C.faint)
  where:SetPoint("TOPLEFT", PAD + 4, -y - 30)
  where:SetWidth(TEXT_W)
  where:SetJustifyH("LEFT")
  where:SetText("Unlocked, the Feed's place shows as a box: it is as big as Max Toasts at the width and scale above. "
    .. "Growing down, the Toasts start at the top of the box.")

  lookView:SetScript("OnShow", function()
    Tab.Refresh()
    ns.App.Preview()
  end)
  lookView:Hide()
end

-- Shows the Feed look view over the page (true) or the settings (false).
function Tab.ShowLook(on)
  if not lookView then return end
  if on and alwaysView then alwaysView:Hide() end
  lookView:SetShown(on == true)
  Tab.Refresh()
end

-- Whether the Feed look view is on screen (the Feed then shows samples).
function Tab.LookShown() return lookView ~= nil and lookView:IsVisible() end

-- Shows the settings and the status as they are now, while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  if alwaysView and alwaysView:IsShown() then showList() end
  local look = ns.App.Look()
  if lookView and lookView:IsShown() then
    for _, show in ipairs(lookControls) do show(look) end
  end
  feedNote:SetText("Hover a Toast to see the item and keep it. Toasts fade after " .. look.life .. " seconds; a BoP "
    .. "hint stays until you take the item or close the loot window.")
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
  alwaysButton.label:SetText("Always yoink (" .. #ns.App.AlwaysList() .. ")")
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
  alwaysButton = Style.Button(page, "Always yoink", 120, 20, function() Tab.ShowAlways(true) end)
  alwaysButton:SetPoint("TOPLEFT", x + 12, -184)
  tooltip(alwaysButton, "Always yoink", "BoP items you want looted anyway, also in a group (e.g. BoP crafting mats): "
    .. "the list, and the BoP items recently left behind to add (also /yoink tab, /yoink always).")
  local bopNote = line(212)
  bopNote:SetText("An item whose bind type the game has not loaded yet counts as BoP, unless it is on the Always yoink "
    .. "list. Quest items are always looted.")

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
  local lookButton = Style.Button(page, "Feed look", 80, 20, function() Tab.ShowLook(true) end)
  lookButton:SetPoint("TOPLEFT", PAD + 4 + 242, -324)
  tooltip(lookButton, "Feed look", "Scale, background, width, Toast time, Max Toasts, grow direction, icons and the "
    .. "price line, with sample Toasts to see them (also /yoink look).")
  feedNote = line(352)

  heading("STATUS", 384)
  autoLine = line(402, C.text)
  auctionatorLine = line(424)
  dustLine = line(442)

  buildAlways()
  buildLook()
  page:SetScript("OnShow", Tab.Refresh) -- the Hub shows the page right after building it
end
