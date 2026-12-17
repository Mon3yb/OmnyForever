-- InstaYoink: its Module Tab in the Omny Forever Hub. A header line (what
-- InstaYoink does right now) and four sub-tabs below it, the chosen one in
-- the accent with a line under it (as NeedyGreedy's History | Stats); no
-- view opens over the page and nothing has a Back button:
--   Loot          Fast Loot, the BoP setting (Off / In a group / Always) and
--                 the status: the auto-loot setting, Auctionator, DustBuster.
--   Feed          the Feed on / off, money, the minimum quality, the prices
--                 on a Toast, the Verdict chip, Unlock, Reset position, Test.
--   Feed look     scale, background, width, Toast time, Max Toasts, strata,
--                 grow direction, icons, the price line, Reset look; while it
--                 is shown the Feed shows sample Toasts.
--   Always yoink  the list (BoP items looted anyway; the x or a right-click
--                 removes one) and the picker: the items in the bags as a
--                 grid of icons (BoP items, or everything with BoP first)
--                 and the BoP items recently Left Behind; a click adds one.
--                 An item dragged onto the sub-tab is added too.
-- Each sub-tab groups its settings in cards (a darker panel with a heading).
--
-- No box to type an item into and no shift-click into the tab: hooking the
-- chat's link insertion taints the chat edit box on Forever (SnackBar,
-- 2026-12-16); "/yoink always" + shift-click in chat does that instead.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAGE_W = OmnyForever.PAGE_W
local PAD = 16
local FULL_W = PAGE_W - 2 * PAD -- a card across the page
local GUTTER = 12 -- between two cards
local HALF_W = (FULL_W - GUTTER) / 2 -- one of two cards side by side
local RIGHT_X = PAD + HALF_W + GUTTER
local TOP = 78 -- where a sub-tab's content starts
local IN = 12 -- a card's inner margin
local HEAD = 34 -- where a card's content starts, below its heading
local CARD = { 0.071, 0.084, 0.106, 1 } -- a card: a shade darker than the page

local BOP_CHOICES = {
  { value = "off", label = "Off", width = 60, note = "BoP items are looted like everything else." },
  { value = "group", label = "In a group", width = 90,
    note = "BoP items stay in the loot window while you are in a party or raid. Solo they are looted." },
  { value = "always", label = "Always", width = 70, note = "BoP items always stay in the loot window." },
}
local QUALITY_CHOICES = {
  { value = 0, label = "Poor", width = 50 }, { value = 1, label = "Common", width = 64 },
  { value = 2, label = "Uncommon", width = 76 }, { value = 3, label = "Rare", width = 50 },
  { value = 4, label = "Epic", width = 50 },
}
local PRICE_CHOICES = {
  { value = "vendor", label = "Vendor", width = 60, note = "The vendor price of the stack." },
  { value = "ah", label = "AH", width = 44, note = "Auctionator's price of the stack, for items that can be sold there." },
  { value = "both", label = "Both", width = 54, note = "The vendor and the auction price of the stack." },
}
local GROW_CHOICES = {
  { value = "up", label = "Up", width = 50, note = "The newest Toast at the bottom of the Feed's place, older ones above it." },
  { value = "down", label = "Down", width = 56, note = "The newest Toast at the top of the Feed's place, older ones below it." },
}
local SOURCE_CHOICES = {
  { value = "bop", label = "BoP items", width = 74, note = "The BoP items in your bags: what the list is for." },
  { value = "all", label = "Everything", width = 78, note = "Every item in your bags, the BoP items first." },
}
local SUBTAB_W = { loot = 52, feed = 52, look = 80, always = 124 }

local page
local view = ns.Text.View(nil) -- the sub-tab shown (this session)
local views, viewButtons = {}, {} -- key -> its frame, its button in the row
local stateDot, stateText
local refreshers = {} -- what shows the settings as they are: fn(settings, look)

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function setColor(fontString, color) fontString:SetTextColor(color[1], color[2], color[3]) end

-- A text of `parent` at (x, -y), `width` wide (it wraps), dim unless told.
local function text(parent, x, y, width, color, template)
  local t = Style.Text(parent, template or "GameFontHighlightSmall", color or C.dim)
  t:SetPoint("TOPLEFT", x, -y)
  if width then
    t:SetWidth(width)
    t:SetJustifyH("LEFT")
  end
  return t
end

-- A card of sub-tab `parent`: a darker panel with a 1px edge and its heading
-- in the accent; returns the card and the heading.
local function card(parent, x, y, width, height, title)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("TOPLEFT", x, -y)
  f:SetSize(width, height)
  Style.Fill(f, CARD)
  Style.Border(f, C.line)
  local h = Style.Text(f, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", IN, -11)
  h:SetText(title)
  return f, h
end

-- A row of buttons to pick one of `choices` ({ value, label, width, note }),
-- the picked one marked with a line under it; pick(value) on click. Returns
-- show(value, colorOf): marks `value` (its label in colorOf(value) or the
-- accent), and the x past the last button.
local function segment(parent, x, y, choices, pick, title)
  local buttons = {}
  for _, choice in ipairs(choices) do
    local b = Style.Button(parent, choice.label, choice.width, 20, function() pick(choice.value) end)
    b:SetPoint("TOPLEFT", x, -y)
    b.value = choice.value
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
    tooltip(b, title and (title .. choice.label) or choice.label, choice.note)
    buttons[#buttons + 1] = b
    x = x + choice.width + 4
  end
  return function(value, colorOf)
    for _, b in ipairs(buttons) do
      local on = b.value == value
      setColor(b.label, on and (colorOf and colorOf(value) or C.accent) or C.dim)
      b.mark:SetShown(on)
    end
  end, x
end

-- A switch of the settings: `get(settings)` says whether it is on.
local function switch(parent, x, y, label, note, set, get)
  local sw = Style.Switch(parent, label, set)
  sw:SetPoint("TOPLEFT", x, -y)
  tooltip(sw, label, note)
  refreshers[#refreshers + 1] = function(settings) sw:SetOn(get(settings)) end
  return sw
end

-- The Unlock / Lock button of the Feed (on the Feed and the Feed look sub-tab).
local function unlockButton(parent, x, y)
  local b = Style.Button(parent, "Unlock", 70, 20, function() ns.App.SetUnlocked(not ns.App.Unlocked()) end)
  b:SetPoint("TOPLEFT", x, -y)
  tooltip(b, "Unlock / Lock", "Unlock to drag the Feed where you want it; Lock when it is in place.")
  refreshers[#refreshers + 1] = function() b.label:SetText(ns.App.Unlocked() and "Lock" or "Unlock") end
  return b
end

local function testButton(parent, x, y)
  local b = Style.Button(parent, "Test", 60, 20, function() ns.App.Test() end)
  b:SetPoint("TOPLEFT", x, -y)
  tooltip(b, "Test", "Shows sample Toasts: items, money and a BoP hint (also /yoink test).")
  return b
end

-- A small square that says yes (the accent) or no (faint), with its text.
local function lamp(parent, x, y)
  local dot = Style.Rect(parent, C.faint, "ARTWORK")
  dot:SetSize(6, 6)
  dot:SetPoint("TOPLEFT", x, -y - 3)
  local t = text(parent, x + 12, y)
  return function(label, on)
    local color = on and C.accent or C.faint
    dot:SetVertexColor(color[1], color[2], color[3], 1)
    t:SetText(label)
    setColor(t, on and C.text or C.dim)
  end
end

local function modifierName() return ns.Text.Modifier(ns.Game.ModifierKey()) end

-- A sub-tab's frame: over the whole page, shown when it is the chosen one.
local function newView(key)
  local f = CreateFrame("Frame", nil, page)
  f:SetAllPoints()
  f:Hide()
  views[key] = f
  return f
end

-- Loot --------------------------------------------------------------------------------------

local function buildLoot()
  local v = newView("loot")

  local fast = card(v, PAD, TOP, FULL_W, 96, "FAST LOOT")
  switch(fast, IN, HEAD, "Fast Loot", "Empties a loot window at once whenever the game would auto-loot it. Off: "
    .. "the loot window behaves as usual.", function(on) ns.App.SetFastLoot(on) end, function(s) return s:FastLoot() end)
  local fastHint = text(fast, IN, HEAD + 26, FULL_W - 2 * IN)
  refreshers[#refreshers + 1] = function()
    fastHint:SetText("Every loot window is emptied the moment it opens, whenever the game would auto-loot it. Hold "
      .. modifierName() .. " while looting to flip that: the game's auto-loot setting and its key decide, InstaYoink "
      .. "never fights them.")
  end

  local y = TOP + 96 + GUTTER
  local bop = card(v, PAD, y, FULL_W, 112, "BOP ITEMS LEFT BEHIND")
  local showBoP, past = segment(bop, IN, HEAD, BOP_CHOICES, function(mode) ns.App.SetBoP(mode) end)
  local bopNote = text(bop, past + 12, HEAD + 4, FULL_W - past - 12 - IN, C.text)
  refreshers[#refreshers + 1] = function(settings)
    showBoP(settings:BoP())
    for _, choice in ipairs(BOP_CHOICES) do
      if choice.value == settings:BoP() then bopNote:SetText(choice.note) end
    end
  end
  local bopMore = text(bop, IN, HEAD + 34, FULL_W - 2 * IN)
  bopMore:SetText("An item whose bind type the game has not loaded yet counts as BoP. Quest items are always looted, "
    .. "and so are the items on the Always yoink list. What stays behind (also master loot and full bags) is left in "
    .. "the loot window, which then shows: nothing is swallowed.")

  y = y + 112 + GUTTER
  local status = card(v, PAD, y, FULL_W, 84, "STATUS")
  local autoLine = text(status, IN, HEAD, FULL_W - 2 * IN, C.text)
  local auctionator, dust = lamp(status, IN, HEAD + 24), lamp(status, IN + 200, HEAD + 24)
  refreshers[#refreshers + 1] = function()
    autoLine:SetText(ns.Text.AutoLoot(ns.Game.AutoLootDefault(), modifierName()))
    local hasAuctionator, hasDust = ns.Game.Loaded("Auctionator"), ns.Game.Loaded("OmnyForever_DustBuster")
    auctionator(ns.Text.Detected("Auctionator", hasAuctionator), hasAuctionator)
    dust(ns.Text.Detected("DustBuster", hasDust), hasDust)
  end
end

-- Feed --------------------------------------------------------------------------------------

local function buildFeed()
  local v = newView("feed")

  local toasts = card(v, PAD, TOP, HALF_W, 142, "TOASTS")
  switch(toasts, IN, HEAD, "Feed", "Shows each item you loot as a Toast at the bottom right, with the vendor and "
    .. "auction price of the stack and DustBuster's Verdict. The same item again counts up on its Toast. A BoP item "
    .. "left in the loot window gets a hint.", function(on) ns.App.SetFeed(on) end, function(s) return s:Feed() end)
  switch(toasts, IN, HEAD + 26, "Show money", "Looted money (also your share in a group) as a Toast in the Feed.",
    function(on) ns.App.SetShowMoney(on) end, function(s) return s:ShowMoney() end)
  text(toasts, IN, HEAD + 58):SetText("Show items from")
  for _, choice in ipairs(QUALITY_CHOICES) do
    choice.note = "Items below this quality get no Toast. A BoP hint always shows."
  end
  local showQuality = segment(toasts, IN, HEAD + 76, QUALITY_CHOICES, function(q) ns.App.SetMinQuality(q) end, "From ")
  refreshers[#refreshers + 1] = function(settings)
    showQuality(settings:MinQuality(), function(q) return Style.QUALITY[q] end)
  end

  local prices = card(v, RIGHT_X, TOP, HALF_W, 142, "PRICES")
  text(prices, IN, HEAD + 4):SetText("On a Toast")
  for _, choice in ipairs(PRICE_CHOICES) do choice.note = choice.note .. " A price not known is left out." end
  local showPrices = segment(prices, IN + 76, HEAD, PRICE_CHOICES, function(mode) ns.App.SetPrices(mode) end, "Prices: ")
  refreshers[#refreshers + 1] = function(settings) showPrices(settings:Prices()) end
  switch(prices, IN, HEAD + 38, "Verdict chip", "DustBuster's Verdict on the right of a Toast: AH (auction house), "
    .. "VND (vendor) or DE (disenchant). Only with DustBuster, and only for items it gives a Verdict (green, blue "
    .. "and epic armor and weapons).", function(on) ns.App.SetChip(on) end, function(s) return s:Chip() end)
  text(prices, IN, HEAD + 64, HALF_W - 2 * IN):SetText("Auction prices come from Auctionator, the Verdict (AH, VND "
    .. "or DE) from DustBuster. Without them a Toast shows the vendor price.")

  local y = TOP + 142 + GUTTER
  local place = card(v, PAD, y, FULL_W, 98, "PLACE")
  unlockButton(place, IN, HEAD)
  local reset = Style.Button(place, "Reset position", 104, 20, function() ns.App.ResetPosition() end)
  reset:SetPoint("TOPLEFT", IN + 74, -HEAD)
  tooltip(reset, "Reset position", "Puts the Feed back at the bottom right, above the bags.")
  testButton(place, IN + 182, HEAD)
  local feedNote = text(place, IN, HEAD + 30, FULL_W - 2 * IN)
  refreshers[#refreshers + 1] = function(_, look)
    feedNote:SetText("Unlock to drag the Feed where you want it. Hover a Toast to see the item and keep it. Toasts "
      .. "fade after " .. look.life .. " seconds; a BoP hint stays until you take the item or close the loot window. "
      .. "Size, time and more: the Feed look sub-tab.")
  end
end

-- Feed look ---------------------------------------------------------------------------------

local LOOK_TOP = TOP + 28
local LOOK_STEP = 26
local LOOK_H = HEAD + 6 * LOOK_STEP + 6

-- A number of the look, or its strata, with - and + (one step each).
local function lookStepper(parent, row, label, key, note)
  local y = HEAD + (row - 1) * LOOK_STEP
  local name = text(parent, IN, y + 4)
  name:SetText(label)
  local hit = CreateFrame("Frame", nil, parent)
  hit:SetAllPoints(name)
  hit:EnableMouse(true)
  tooltip(hit, label, note)
  local minus = Style.Button(parent, "-", 20, 20, function() ns.App.StepLook(key, -1) end)
  minus:SetPoint("TOPLEFT", IN + 110, -y)
  local value = Style.Text(parent, "GameFontHighlightSmall", C.text)
  value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  value:SetWidth(104) -- "Fullscreen dialog" fits
  value:SetJustifyH("CENTER")
  local plus = Style.Button(parent, "+", 20, 20, function() ns.App.StepLook(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function(_, look) value:SetText(ns.Format.Look(key, look[key])) end
end

local function lookSwitch(parent, y, label, key, note)
  local sw = Style.Switch(parent, label, function(on) ns.App.SetLook(key, on) end)
  sw:SetPoint("TOPLEFT", IN, -y)
  tooltip(sw, label, note)
  refreshers[#refreshers + 1] = function(_, look) sw:SetOn(look[key]) end
end

local function buildLook()
  local v = newView("look")
  text(v, PAD + 4, TOP + 4, FULL_W - 8):SetText("How the Feed's Toasts look, for the whole account. Changes show at "
    .. "once: while this sub-tab is open the Feed shows sample Toasts.")

  local size = card(v, PAD, LOOK_TOP, HALF_W, LOOK_H, "SIZE AND TIME")
  lookStepper(size, 1, "Scale", "scale", "The size of the whole Feed (60% to 160%).")
  lookStepper(size, 2, "Background", "opacity", "How solid a Toast's background is (30% to 100%).")
  lookStepper(size, 3, "Width", "width", "The width of a Toast (240 to 380 px).")
  lookStepper(size, 4, "Toast time", "life", "How long a Toast shows before it fades (3 to 30 s). A BoP hint stays "
    .. "until you take the item or close the loot window.")
  lookStepper(size, 5, "Max Toasts", "maxToasts", "How many Toasts show at once (3 to 10); past that the one closest "
    .. "to its end goes.")
  lookStepper(size, 6, "Strata", "strata", "The frame strata the Feed stands in: what it covers and what covers it. "
    .. "Low and Medium are below most of the game's windows, High above them, Dialog (the default) also above the "
    .. "Hub and level with the game's popups, Fullscreen dialog and Tooltip above nearly everything.")

  local layout = card(v, RIGHT_X, LOOK_TOP, HALF_W, LOOK_H, "LAYOUT")
  text(layout, IN, HEAD + 4):SetText("Grow")
  local showGrow = segment(layout, IN + 50, HEAD, GROW_CHOICES, function(mode) ns.App.SetLook("grow", mode) end, "Grow ")
  refreshers[#refreshers + 1] = function(_, look) showGrow(look.grow) end
  lookSwitch(layout, HEAD + LOOK_STEP + 6, "Show icons", "icons", "The item's icon on the left of a Toast.")
  lookSwitch(layout, HEAD + 2 * LOOK_STEP + 6, "Show the price line", "priceLine", "The second line of an item Toast: "
    .. "the vendor and the auction price and the Verdict chip. Off: one compact line with the name and the best value.")
  text(layout, IN, HEAD + 3 * LOOK_STEP + 10, HALF_W - 2 * IN, C.faint, "GameFontDisableSmall"):SetText("Unlocked, the "
    .. "Feed's place shows as a box: it is as big as Max Toasts at the width and scale on the left. Growing down, the "
    .. "Toasts start at the top of the box.")

  local y = LOOK_TOP + LOOK_H + GUTTER
  local reset = Style.Button(v, "Reset look", 90, 20, function() ns.App.ResetLook() end)
  reset:SetPoint("TOPLEFT", PAD, -y)
  tooltip(reset, "Reset look", "Back to the look InstaYoink starts with: 100%, 97%, 290 px, 10 s, 6 Toasts, Dialog, "
    .. "growing up, icons and price line on.")
  testButton(v, PAD + 94, y)
  unlockButton(v, PAD + 158, y)

  v:SetScript("OnShow", function()
    if v:IsVisible() then ns.App.Preview() end
  end)
end

-- Always yoink ------------------------------------------------------------------------------

local ALWAYS_TOP = TOP + 28
local LIST_W = 380
local ROW_H, LIST_ROWS = 24, 13
local LIST_H = HEAD + LIST_ROWS * ROW_H + 8
local PICK_X = PAD + LIST_W + GUTTER
local PICK_W = PAGE_W - PICK_X - PAD
local CELL, CELL_GAP = 30, 4
local GRID_COLS = math.floor((PICK_W - 2 * IN - 8 + CELL_GAP) / (CELL + CELL_GAP))
local GRID_ROWS = 4
local GRID_H = GRID_ROWS * (CELL + CELL_GAP) - CELL_GAP
local BAGS_H = HEAD + 4 + GRID_H + 24
local RECENT_H = LIST_H - BAGS_H - GUTTER

local listRows, bagCells, recentCells = {}, {}, {}
local listHeading, listEmpty, listBar, bagsEmpty, bagsMore, bagsBar, recentEmpty, showSource
local listOffset, bagOffset, source = 0, 0, "bop"
local alwaysDirty = false -- an item loaded or the bags changed: shown anew at the next frame

-- The item `id` to show: its name, its quality colour and its link for the
-- tooltip; while the client has not loaded it, from `given` (the link it
-- was Left Behind with), else "item <id>" in white.
local function itemLook(id, given)
  local name, quality, link = ns.Game.ItemDisplay(id)
  if not name and type(given) == "string" then
    name, quality = ns.Format.LinkName(given), ns.Feed.LinkQuality(given)
  end
  return name or ("item " .. id), Style.QUALITY[quality or 1] or Style.QUALITY[1], given or link or ("item:" .. id)
end

local function drop() ns.App.DropAlways() end

-- One icon of the picker: the item's tooltip on hover, a click adds it.
local function pickCell(parent, x, y)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(CELL, CELL)
  b:SetPoint("TOPLEFT", x, -y)
  b.holder = Style.Icon(b, CELL)
  b.holder:SetAllPoints()
  Style.Highlight(b, 0.3)
  b:SetScript("OnClick", function(self)
    if ns.Game.CursorItem() then return drop() end
    ns.App.AddAlways(self.id)
  end)
  b:SetScript("OnReceiveDrag", drop)
  b:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link, "Click to always yoink it.") end)
  b:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  b:Hide()
  return b
end

local function fillCell(cell, id, given)
  local _, _, link = itemLook(id, given)
  cell.id, cell.link = id, link
  cell.holder.icon:SetTexture(ns.Game.ItemIcon(id))
  cell:Show()
end

-- One row of the list: icon, name, an x on the right; the item's tooltip on
-- hover; the x or a right-click takes it off the list.
local function listRow(parent, i)
  local row = CreateFrame("Button", nil, parent)
  row:SetSize(LIST_W - 2 * IN - 8, ROW_H - 2)
  row:SetPoint("TOPLEFT", IN, -HEAD - (i - 1) * ROW_H)
  Style.Highlight(row, 0.08)
  row.icon = Style.Icon(row, 20)
  row.icon:SetPoint("LEFT", 1, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 28, 0)
  row.name:SetWidth(LIST_W - 2 * IN - 8 - 28 - 26)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.remove = Style.Button(row, "x", 18, 18, function() ns.App.RemoveAlways(row.id) end)
  row.remove:SetPoint("RIGHT", -1, 0)
  setColor(row.remove.label, C.dim)
  tooltip(row.remove, "Remove", "Takes the item off the Always yoink list (also a right-click on its row).")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, mouse)
    if mouse == "RightButton" then ns.App.RemoveAlways(self.id) elseif ns.Game.CursorItem() then drop() end
  end)
  row:SetScript("OnReceiveDrag", drop)
  row:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link, "Right-click to remove it.") end)
  row:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  row:Hide()
  return row
end

local function showAlways()
  alwaysDirty = false
  local list = ns.App.AlwaysList()
  listOffset = ns.Always.Scroll(listOffset, 0, #list, 1, LIST_ROWS)
  for i, row in ipairs(listRows) do
    local id = list[listOffset + i]
    if id then
      local name, color, link = itemLook(id)
      row.id, row.link = id, link
      row.icon.icon:SetTexture(ns.Game.ItemIcon(id))
      row.name:SetText(name)
      setColor(row.name, color)
      row:Show()
    else
      row:Hide()
    end
  end
  listBar:SetView(listOffset, LIST_ROWS, #list)
  listEmpty:SetShown(#list == 0)
  listHeading:SetText("ON THE LIST (" .. #list .. ")")

  local bags = ns.App.BagCandidates(source == "bop")
  bagOffset = ns.Always.Scroll(bagOffset, 0, #bags, GRID_COLS, GRID_ROWS)
  for i, cell in ipairs(bagCells) do
    local id = bags[bagOffset + i]
    if id then fillCell(cell, id) else cell:Hide() end
  end
  bagsBar:SetView(bagOffset / GRID_COLS, GRID_ROWS, math.ceil(#bags / GRID_COLS))
  bagsEmpty:SetText(source == "bop" and "No BoP items in your bags that are not on the list. Try Everything."
    or "Nothing in your bags that is not on the list.")
  bagsEmpty:SetShown(#bags == 0)
  local below = #bags - bagOffset - #bagCells
  bagsMore:SetText(below > 0 and ("and " .. below .. " more: scroll with the mouse wheel") or "")
  showSource(source)

  local recent = ns.App.RecentOffered()
  for i, cell in ipairs(recentCells) do
    local e = recent[i]
    if e then fillCell(cell, e.id, e.link) else cell:Hide() end
  end
  recentEmpty:SetText(#ns.App.Recent() == 0 and "Nothing yet: BoP items InstaYoink leaves in the loot window show here."
    or "Everything left behind this session is on the list.")
  recentEmpty:SetShown(#recent == 0)
end

local function buildAlways()
  local v = newView("always")
  -- An item dragged onto the sub-tab and let go is added: caught below the
  -- cards and below the header (the sub-tabs' buttons stay clickable).
  v.catcher = CreateFrame("Frame", nil, v)
  v.catcher:SetPoint("TOPLEFT", 0, -TOP + 4)
  v.catcher:SetPoint("BOTTOMRIGHT")
  v.catcher:SetFrameLevel(v:GetFrameLevel())
  v.catcher:EnableMouse(true)
  v.catcher:SetScript("OnReceiveDrag", drop)
  v.catcher:SetScript("OnMouseUp", drop)
  v:SetScript("OnUpdate", function()
    if alwaysDirty then showAlways() end
  end)
  text(v, PAD + 4, TOP + 4, FULL_W - 8):SetText("Items on this list are never left behind for being BoP, also in a "
    .. "group (e.g. BoP crafting mats). Master loot and full bags still leave them.")

  local list
  list, listHeading = card(v, PAD, ALWAYS_TOP, LIST_W, LIST_H, "ON THE LIST")
  list:EnableMouse(true)
  list:SetScript("OnReceiveDrag", drop)
  list:SetScript("OnMouseUp", drop)
  local function scrollList(_, delta)
    listOffset = ns.Always.Scroll(listOffset, -delta * 3, #ns.App.AlwaysList(), 1, LIST_ROWS)
    showAlways()
  end
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", scrollList)
  for i = 1, LIST_ROWS do
    listRows[i] = listRow(list, i)
    listRows[i]:EnableMouseWheel(true)
    listRows[i]:SetScript("OnMouseWheel", scrollList)
  end
  listBar = Style.ScrollBar(list, 3, LIST_ROWS * ROW_H - 2)
  listBar:SetPoint("TOPRIGHT", -IN + 4, -HEAD)
  listEmpty = text(list, IN, HEAD + 4, LIST_W - 2 * IN, C.faint)
  listEmpty:SetText("Nothing yet. Click an item on the right, or drag one from your bags onto this page.")

  local bags = card(v, PICK_X, ALWAYS_TOP, PICK_W, BAGS_H, "ADD FROM YOUR BAGS")
  local sourceW = SOURCE_CHOICES[1].width + SOURCE_CHOICES[2].width + 4
  showSource = segment(bags, PICK_W - IN - sourceW, 6, SOURCE_CHOICES, function(key)
    source, bagOffset = key, 0
    showAlways()
  end)
  local grid = CreateFrame("Frame", nil, bags)
  grid:SetPoint("TOPLEFT", IN, -HEAD - 4)
  grid:SetSize(GRID_COLS * (CELL + CELL_GAP) - CELL_GAP, GRID_H)
  local function scrollBags(_, delta)
    bagOffset = ns.Always.Scroll(bagOffset, -delta, #ns.App.BagCandidates(source == "bop"), GRID_COLS, GRID_ROWS)
    showAlways()
  end
  grid:EnableMouseWheel(true)
  grid:SetScript("OnMouseWheel", scrollBags)
  for i = 1, GRID_COLS * GRID_ROWS do
    local col, row = (i - 1) % GRID_COLS, math.floor((i - 1) / GRID_COLS)
    bagCells[i] = pickCell(grid, col * (CELL + CELL_GAP), row * (CELL + CELL_GAP))
    bagCells[i]:EnableMouseWheel(true)
    bagCells[i]:SetScript("OnMouseWheel", scrollBags)
  end
  bagsBar = Style.ScrollBar(bags, 3, GRID_H)
  bagsBar:SetPoint("TOPRIGHT", -IN + 4, -HEAD - 4)
  bagsEmpty = text(bags, IN, HEAD + 8, PICK_W - 2 * IN, C.faint)
  bagsMore = text(bags, IN, HEAD + 4 + GRID_H + 6, nil, C.faint, "GameFontDisableSmall")

  local recent = card(v, PICK_X, ALWAYS_TOP + BAGS_H + GUTTER, PICK_W, RECENT_H, "RECENTLY LEFT BEHIND (BoP)")
  for i = 1, ns.Always.Recent.MAX do
    recentCells[i] = pickCell(recent, IN + (i - 1) * (CELL + CELL_GAP), HEAD)
  end
  recentEmpty = text(recent, IN, HEAD + 8, PICK_W - 2 * IN, C.faint)
  text(recent, IN, HEAD + CELL + 12, PICK_W - 2 * IN, C.faint, "GameFontDisableSmall"):SetText("Click an icon to add "
    .. "the item. You can also drag any item onto this page, or type /yoink always and shift-click it into chat.")
end

-- An item loaded or the bags changed: the Always yoink sub-tab shows anew at
-- the next frame (many such events come at once).
function Tab.ItemsChanged() alwaysDirty = true end

-- The sub-tabs ------------------------------------------------------------------------------

local function buildHeader()
  stateDot = Style.Rect(page, C.accent, "ARTWORK")
  stateDot:SetSize(8, 8)
  stateDot:SetPoint("TOPLEFT", PAD + 4, -PAD - 3)
  stateText = Style.Text(page, "GameFontHighlight", C.text)
  stateText:SetPoint("TOPLEFT", PAD + 20, -PAD)
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -42)
  rule:SetPoint("TOPRIGHT", -PAD, -42)
  rule:SetHeight(1)
  local x = PAD
  for _, v in ipairs(ns.Text.VIEWS) do
    local b = CreateFrame("Button", nil, page)
    b:SetSize(SUBTAB_W[v.key], 20)
    b:SetPoint("TOPLEFT", x, -46)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontNormalSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(v.label)
    b.mark = Style.Rect(b, C.accent)
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetPoint("BOTTOMRIGHT")
    b.mark:SetHeight(2)
    b:SetScript("OnClick", function() Tab.Show(v.key) end)
    viewButtons[v.key] = b
    x = x + SUBTAB_W[v.key] + 4
  end
end

-- Only the chosen sub-tab's frame is shown. Also while the Hub is closed: a
-- frame left shown would run its OnShow when the Hub opens (the Feed look's
-- shows the samples).
local function showView()
  for key, frame in pairs(views) do frame:SetShown(key == view) end
end

-- Shows sub-tab `key` ("loot", "feed", "look", "always"; anything else: Loot).
-- Also before the tab was built: it then opens on that sub-tab.
function Tab.Show(key)
  view = ns.Text.View(key)
  showView()
  Tab.Refresh()
end

-- The sub-tab shown (or to show once the tab opens).
function Tab.View() return view end

-- Whether the Feed look sub-tab is on screen (the Feed then shows samples).
function Tab.LookShown() return views.look ~= nil and views.look:IsVisible() end

-- Shows the header, the chosen sub-tab and the settings as they are now,
-- while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local settings = ns.App.Settings()
  local modifier = modifierName()
  local state, yoinking = ns.Text.State(settings == nil or settings:FastLoot(), ns.Game.AutoLootDefault(), modifier)
  stateText:SetText(state)
  local dot = yoinking and C.accent or C.faint
  stateDot:SetVertexColor(dot[1], dot[2], dot[3], 1)
  local count = #ns.App.AlwaysList()
  for _, v in ipairs(ns.Text.VIEWS) do
    local b = viewButtons[v.key]
    setColor(b.label, v.key == view and C.accent or C.dim)
    b.mark:SetShown(v.key == view)
    if v.key == "always" then b.label:SetText(count > 0 and (v.label .. " (" .. count .. ")") or v.label) end
  end
  if settings then
    local look = ns.App.Look()
    for _, show in ipairs(refreshers) do show(settings, look) end
  end
  showView() -- the Feed look's OnShow shows the samples
  if view == "always" then showAlways() end
end

-- Builds the Module Tab into `p`, the empty page below the Hub's tab row
-- (OmnyForever.RegisterModule's `tab`; called once, the first time it shows).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  buildHeader()
  buildLoot()
  buildFeed()
  buildLook()
  buildAlways()
  page:SetScript("OnShow", Tab.Refresh) -- the Hub shows the page right after building it
end
