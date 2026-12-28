-- InstaYoink: its Module Tab in the Omny Forever Hub. What InstaYoink does
-- right now is the Hub's status; the page has five sub-tabs, the chosen one in
-- the accent with a line under it (as NeedyGreedy's History | Stats); no
-- view opens over the page and nothing has a Back button:
--   Loot          Fast Loot, the BoP setting (Off / In a group / Always) and
--                 the status: the auto-loot setting, Auctionator, DustBuster.
--   Feed          the Feed on / off, money, currency, the minimum quality,
--                 the prices on a Toast, the Verdict chip, Test. The Feed is
--                 moved with the Hub's Move Feed... (the Core's layout editor).
--   Feed look     scale, background, width, Toast time, Max Toasts, strata,
--                 grow direction, icons, the price line, Reset look and
--                 Preview: sample Toasts only on that click, never by
--                 themselves when the sub-tab opens.
--   Item lists    one list editor for both lists, a selector on top picks
--                 which: Always yoink (BoP items looted anyway) and Never
--                 yoink (never looted automatically; it wins). The priority
--                 order beside the selector. The list (the x or a
--                 right-click removes one; beside an item the mob that
--                 dropped it, from GoldDigger's Sessions, all of them in
--                 its tooltip), a box to type a name or an item
--                 ID or paste a link (Enter or Add; what was wrong, or what
--                 happened, below it), and the picker: the items in the bags
--                 as a grid of icons (BoP items, or everything with BoP
--                 first) and the items of this session (Always: the BoP
--                 items Left Behind; Never: the items looted); a click adds
--                 one. An item dragged onto the sub-tab is added too.
--   Boss mail     the dungeons where a boss' blue items stay for the mail and
--                 what became of them (UI/Mail.lua).
-- Each sub-tab groups its settings in cards (a darker panel with a heading).
--
-- The page grows with the Hub: the Hub calls page.OmnyResize(w, h) (at least
-- PAGE_W x PAGE_H) after building it and on every resize. Cards across the
-- page take the width; the item lists take the width (list and grid) and
-- the height (more rows, more grid rows).
--
-- No shift-click into the tab's box: hooking the chat's link insertion
-- taints the chat edit box on Forever (SnackBar, 2026-12-16); "/yoink
-- always" (or never) + shift-click in chat does that instead, a dragged
-- item works on the box too.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAGE_W = OmnyForever.PAGE_W
local PAGE_H = OmnyForever.PAGE_H or 489
local W, H = PAGE_W, PAGE_H -- the page as the Hub gives it now
local PAD = 16
local GUTTER = 12 -- between two cards
local TOP = 46 -- where a sub-tab's content starts
local IN = 12 -- a card's inner margin
local HEAD = 34 -- where a card's content starts, below its heading
local CARD = { 0.071, 0.084, 0.106, 1 } -- a card: a shade darker than the page
local GOOD, WARN, BAD = { 0.45, 0.86, 0.5 }, { 1, 0.76, 0.32 }, { 1, 0.45, 0.42 } -- the list editor's result line

-- The page's columns, by its width now.
local function fullW() return W - 2 * PAD end -- a card across the page
local function halfW() return (fullW() - GUTTER) / 2 end -- one of two cards side by side
local function rightX() return PAD + halfW() + GUTTER end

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
  { value = "bop", label = "BoP items", width = 74, note = "The BoP items in your bags." },
  { value = "all", label = "Everything", width = 78, note = "Every item in your bags, the BoP items first." },
}
local LIST_CHOICES = {
  { value = "always", label = "Always yoink", width = 116,
    note = "BoP items looted anyway, also in a group (e.g. BoP crafting mats)." },
  { value = "never", label = "Never yoink", width = 116,
    note = "Items never looted automatically: they stay in the loot window, which shows, for you to loot by hand. "
      .. "Wins over Always yoink." },
}
local SUBTAB_W = { loot = 52, feed = 52, look = 80, always = 100, mail = 84 }

local page
local view = ns.Text.View(nil) -- the sub-tab shown (this session)
local views, viewButtons = {}, {} -- key -> its frame, its button in the row
local refreshers = {} -- what shows the settings as they are: fn(settings, look)
local layouts = {} -- what places a part by the page's size now: fn()

local function onLayout(fn) layouts[#layouts + 1] = fn end
local function value(v) if type(v) == "function" then return v() end return v end

-- Places `frame` at (x, -y) of its parent, `width` wide and `height` high
-- (each a number, or a function of the page's size now: placed again on a
-- resize; width and height nil: left as they are).
local function at(frame, x, y, width, height)
  local function apply()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", value(x), -value(y))
    if width then frame:SetWidth(value(width)) end
    if height then frame:SetHeight(value(height)) end
  end
  apply()
  for _, v in ipairs({ x, y, width or 0, height or 0 }) do
    if type(v) == "function" then return onLayout(apply) end
  end
end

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

-- A text of `parent` at (x, -y), `width` wide (it wraps; a number or a
-- function of the page's size), dim unless told.
local function text(parent, x, y, width, color, template)
  local t = Style.Text(parent, template or "GameFontHighlightSmall", color or C.dim)
  if width then t:SetJustifyH("LEFT") end
  at(t, x, y, width)
  return t
end

-- A card of sub-tab `parent`: a darker panel with a 1px edge and its heading
-- in the accent; returns the card and the heading. Place and size as `at`.
local function card(parent, x, y, width, height, title)
  local f = CreateFrame("Frame", nil, parent)
  at(f, x, y, width, height)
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
-- accent), the x past the last button, and the buttons by value.
local function segment(parent, x, y, choices, pick, title)
  local buttons, byValue = {}, {}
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
    byValue[choice.value] = b
    x = x + choice.width + 4
  end
  return function(v, colorOf)
    for _, b in ipairs(buttons) do
      local on = b.value == v
      setColor(b.label, on and (colorOf and colorOf(v) or C.accent) or C.dim)
      b.mark:SetShown(on)
    end
  end, x, byValue
end

-- A switch of the settings: `get(settings)` says whether it is on.
local function switch(parent, x, y, label, note, set, get)
  local sw = Style.Switch(parent, label, set)
  sw:SetPoint("TOPLEFT", x, -y)
  tooltip(sw, label, note)
  refreshers[#refreshers + 1] = function(settings) sw:SetOn(get(settings)) end
  return sw
end

local function testButton(parent, x, y)
  local b = Style.Button(parent, "Test", 60, 20, function() ns.App.Test() end)
  b:SetPoint("TOPLEFT", x, -y)
  tooltip(b, "Test", "Shows sample Toasts: items, money, a Real and a BoP hint (also /yoink test).")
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
  local inner = function() return fullW() - 2 * IN end

  local FAST_H = 122
  local fast = card(v, PAD, TOP, fullW, FAST_H, "FAST LOOT")
  switch(fast, IN, HEAD, "Fast Loot", "Empties a loot window at once whenever the game would auto-loot it. Off: "
    .. "the loot window behaves as usual.", function(on) ns.App.SetFastLoot(on) end, function(s) return s:FastLoot() end)
  switch(fast, IN + 200, HEAD, "Own auto-loot", "Turns the game's auto-loot off and lets InstaYoink loot every "
    .. "window itself, so the Never yoink list and the BoP rule really hold (the game's own auto-loot takes "
    .. "everything). Off again: the game's auto-loot is put back as it was.",
    function(on) ns.App.SetOwnLoot(on) end, function(s) return s:OwnLoot() end)
  local fastHint = text(fast, IN, HEAD + 26, inner)
  refreshers[#refreshers + 1] = function(settings)
    if settings:OwnLoot() then
      fastHint:SetText("Own auto-loot: the game's auto-loot is off and InstaYoink empties every loot window itself, "
        .. "by its rules: Never yoink items and BoP items in a group stay in the window. Hold " .. modifierName()
        .. " while looting and the game loots everything by itself, past the lists.")
    else
      fastHint:SetText("Every loot window is emptied the moment it opens, whenever the game would auto-loot it. Hold "
        .. modifierName() .. " while looting to flip that. The game's own auto-loot takes everything, also Never "
        .. "yoink items: turn on Own auto-loot for the lists to hold.")
    end
  end

  local y = TOP + FAST_H + GUTTER
  local bop = card(v, PAD, y, fullW, 112, "BOP ITEMS LEFT BEHIND")
  local showBoP, past = segment(bop, IN, HEAD, BOP_CHOICES, function(mode) ns.App.SetBoP(mode) end)
  local bopNote = text(bop, past + 12, HEAD + 4, function() return fullW() - past - 12 - IN end, C.text)
  refreshers[#refreshers + 1] = function(settings)
    showBoP(settings:BoP())
    for _, choice in ipairs(BOP_CHOICES) do
      if choice.value == settings:BoP() then bopNote:SetText(choice.note) end
    end
  end
  local bopMore = text(bop, IN, HEAD + 34, inner)
  bopMore:SetText("An item whose bind type the game has not loaded yet counts as BoP. Quest items are always looted, "
    .. "and so are the items on Always yoink; items on Never yoink never are (Item lists). What stays behind (also "
    .. "master loot and full bags) is left in the loot window, which then shows: nothing is swallowed.")

  y = y + 112 + GUTTER
  local status = card(v, PAD, y, fullW, 84, "STATUS")
  local autoLine = text(status, IN, HEAD, inner, C.text)
  local auctionator, dust = lamp(status, IN, HEAD + 24), lamp(status, IN + 200, HEAD + 24)
  refreshers[#refreshers + 1] = function()
    local settings = ns.App.Settings()
    autoLine:SetText(ns.Text.AutoLoot(ns.Game.AutoLootDefault(), modifierName(), settings and settings:OwnLoot()))
    local hasAuctionator, hasDust = ns.Game.Loaded("Auctionator"), ns.Game.Loaded("OmnyForever_DustBuster")
    auctionator(ns.Text.Detected("Auctionator", hasAuctionator), hasAuctionator)
    dust(ns.Text.Detected("DustBuster", hasDust), hasDust)
  end
end

-- Feed --------------------------------------------------------------------------------------

local function buildFeed()
  local v = newView("feed")

  local toasts = card(v, PAD, TOP, halfW, 168, "TOASTS")
  switch(toasts, IN, HEAD, "Feed", "Shows each item you loot as a Toast at the bottom right, with the vendor and "
    .. "auction price of the stack and DustBuster's Verdict. The same item again counts up on its Toast. A BoP item "
    .. "left in the loot window gets a hint.", function(on) ns.App.SetFeed(on) end, function(s) return s:Feed() end)
  switch(toasts, IN, HEAD + 26, "Show money", "Looted money (also your share in a group) as a Toast in the Feed.",
    function(on) ns.App.SetShowMoney(on) end, function(s) return s:ShowMoney() end)
  switch(toasts, IN, HEAD + 52, "Show currency", "Looted currency as a Toast, the Reals too, with how much you "
    .. "have now. The game tells a Real twice (a chat line and the currency's update): it is one Toast.",
    function(on) ns.App.SetShowCurrency(on) end, function(s) return s:ShowCurrency() end)
  text(toasts, IN, HEAD + 84):SetText("Show items from")
  for _, choice in ipairs(QUALITY_CHOICES) do
    choice.note = "Items below this quality get no Toast. A BoP hint always shows."
  end
  local showQuality = segment(toasts, IN, HEAD + 102, QUALITY_CHOICES, function(q) ns.App.SetMinQuality(q) end, "From ")
  refreshers[#refreshers + 1] = function(settings)
    showQuality(settings:MinQuality(), function(q) return Style.QUALITY[q] end)
  end

  local prices = card(v, rightX, TOP, halfW, 168, "PRICES")
  text(prices, IN, HEAD + 4):SetText("On a Toast")
  for _, choice in ipairs(PRICE_CHOICES) do choice.note = choice.note .. " A price not known is left out." end
  local showPrices = segment(prices, IN + 76, HEAD, PRICE_CHOICES, function(mode) ns.App.SetPrices(mode) end, "Prices: ")
  refreshers[#refreshers + 1] = function(settings) showPrices(settings:Prices()) end
  switch(prices, IN, HEAD + 38, "Verdict chip", "DustBuster's Verdict on the right of a Toast: AH (auction house), "
    .. "VND (vendor) or DE (disenchant). Only with DustBuster, and only for items it gives a Verdict (green, blue "
    .. "and epic armor and weapons).", function(on) ns.App.SetChip(on) end, function(s) return s:Chip() end)
  text(prices, IN, HEAD + 64, function() return halfW() - 2 * IN end):SetText("Auction prices come from Auctionator, "
    .. "the Verdict (AH, VND or DE) from DustBuster. Without them a Toast shows the vendor price.")

  local y = TOP + 168 + GUTTER
  local place = card(v, PAD, y, fullW, 98, "PLACE")
  testButton(place, IN, HEAD)
  local feedNote = text(place, IN, HEAD + 30, function() return fullW() - 2 * IN end)
  refreshers[#refreshers + 1] = function(_, look)
    feedNote:SetText("Move Feed... at the top moves the Feed (or puts it back with Reset selected). Hover a Toast to see the item and keep it. Toasts "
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
  local v = Style.Text(parent, "GameFontHighlightSmall", C.text)
  v:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  v:SetWidth(104) -- "Fullscreen dialog" fits
  v:SetJustifyH("CENTER")
  local plus = Style.Button(parent, "+", 20, 20, function() ns.App.StepLook(key, 1) end)
  plus:SetPoint("LEFT", v, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function(_, look) v:SetText(ns.Format.Look(key, look[key])) end
end

local function lookSwitch(parent, y, label, key, note)
  local sw = Style.Switch(parent, label, function(on) ns.App.SetLook(key, on) end)
  sw:SetPoint("TOPLEFT", IN, -y)
  tooltip(sw, label, note)
  refreshers[#refreshers + 1] = function(_, look) sw:SetOn(look[key]) end
end

local function buildLook()
  local v = newView("look")
  text(v, PAD + 4, TOP + 4, function() return fullW() - 8 end):SetText("How the Feed's Toasts look, for the whole "
    .. "account. Changes apply at once; Preview shows sample Toasts to see them.")

  local size = card(v, PAD, LOOK_TOP, halfW, LOOK_H, "SIZE AND TIME")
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

  local layout = card(v, rightX, LOOK_TOP, halfW, LOOK_H, "LAYOUT")
  text(layout, IN, HEAD + 4):SetText("Grow")
  local showGrow = segment(layout, IN + 50, HEAD, GROW_CHOICES, function(mode) ns.App.SetLook("grow", mode) end, "Grow ")
  refreshers[#refreshers + 1] = function(_, look) showGrow(look.grow) end
  lookSwitch(layout, HEAD + LOOK_STEP + 6, "Show icons", "icons", "The item's icon on the left of a Toast.")
  lookSwitch(layout, HEAD + 2 * LOOK_STEP + 6, "Show the price line", "priceLine", "The second line of an item Toast: "
    .. "the vendor and the auction price and the Verdict chip. Off: one compact line with the name and the best value.")
  text(layout, IN, HEAD + 3 * LOOK_STEP + 10, function() return halfW() - 2 * IN end, C.faint, "GameFontDisableSmall")
    :SetText("In the layout editor, the Feed's place shows as a box: it is as big as Max Toasts at the width and scale on the "
      .. "left. Growing down, the Toasts start at the top of the box.")

  local y = LOOK_TOP + LOOK_H + GUTTER
  local preview = Style.PrimaryButton(v, "Preview", 80, 20, function() ns.App.Preview() end)
  preview:SetPoint("TOPLEFT", PAD, -y)
  tooltip(preview, "Preview", "Shows sample Toasts in the Feed with this look: items, money, a Real and a BoP hint. "
    .. "Only on this click, never by itself.")
  local reset = Style.Button(v, "Reset look", 90, 20, function() ns.App.ResetLook() end)
  reset:SetPoint("TOPLEFT", PAD + 84, -y)
  tooltip(reset, "Reset look", "Back to the look InstaYoink starts with: 100%, 97%, 290 px, 10 s, 6 Toasts, Dialog, "
    .. "growing up, icons and price line on.")
end

-- Item lists ---------------------------------------------------------------------------------

local LISTS_TOP = TOP + 34
local ROW_H = 24
local CELL, CELL_GAP = 30, 4
local INPUT_H = 22
local ROWS_Y = HEAD + INPUT_H + 26 -- the first row of the list, below the box and its result line
local RECENT_H = HEAD + CELL + 12 + 26

-- The editor's size by the page's now: the list's width (it takes part of
-- a wider page), the cards' height (the rest of the page), how many rows
-- and grid cells fit.
local function listW() return math.floor(math.min(560, 380 + (W - PAGE_W) * 0.4)) end
local function pickX() return PAD + listW() + GUTTER end
local function pickW() return W - pickX() - PAD end
local function cardH() return H - LISTS_TOP - GUTTER end
local function listRows() return math.max(3, math.floor((cardH() - ROWS_Y - 8) / ROW_H)) end
local function bagsH() return cardH() - RECENT_H - GUTTER end
local function gridCols() return math.max(1, math.floor((pickW() - 2 * IN - 8 + CELL_GAP) / (CELL + CELL_GAP))) end
local function gridRows() return math.max(1, math.floor((bagsH() - HEAD - 4 - 24 + CELL_GAP) / (CELL + CELL_GAP))) end
local function gridH() return gridRows() * (CELL + CELL_GAP) - CELL_GAP end
local function fromW() return math.floor((listW() - 2 * IN - 8) * 0.4) end -- a row's Dropped by

local listFrame, rowsFrame, grid
local listRowsList, bagCells, recentCells = {}, {}, {}
local listHeading, listEmpty, listBar, bagsEmpty, bagsMore, bagsBar, recentHeading, recentEmpty, recentNote
local showKind, kindButtons, showSource, input, placeholder, resultLine
local kind = "always" -- the list the editor shows (this session)
local listOffset, bagOffset = { always = 0, never = 0 }, 0
local source = { always = "bop", never = "all" } -- the bags the picker shows, per list
local result = {} -- per list: the last { text, level } of the box, a click or a drag
local alwaysDirty = false -- an item loaded or the bags changed: shown anew at the next frame

local function listName(k) return ns.App.LIST_NAMES and ns.App.LIST_NAMES[k] or k end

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

local showAlways -- below

-- What an add (the box, a click, a drag) did: shown below the box.
local function said(r)
  if r then result[kind] = { text = r.text, level = r.level } end
  showAlways()
end

local function add(what) said(ns.App.Add(kind, what)) end
local function drop() said(ns.App.Drop(kind)) end
local function remove(id)
  ns.App.Remove(kind, id)
  result[kind] = nil
  showAlways()
end

-- The box: what it holds goes on the list (Enter or Add); emptied when it did.
local function submit()
  local r = ns.App.Add(kind, input:GetText() or "")
  if r.ok then input:SetText("") end
  said(r)
end

-- One icon of the picker: the item's tooltip on hover, a click adds it.
local function pickCell(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(CELL, CELL)
  b.holder = Style.Icon(b, CELL)
  b.holder:SetAllPoints()
  Style.Highlight(b, 0.3)
  b:SetScript("OnClick", function(self)
    if ns.Game.CursorItem() then return drop() end
    add(self.id)
  end)
  b:SetScript("OnReceiveDrag", drop)
  b:SetScript("OnEnter", function(self)
    ns.Game.ShowItemTooltip(self, self.link, "Click to put it on " .. listName(kind) .. ".")
  end)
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

-- One row of the list: icon, name, who dropped it (dim; only when
-- GoldDigger knows) and an x on the right; the item's tooltip on hover, with
-- every mob that dropped it; the x or a right-click takes it off the list.
-- Its width follows the list's.
local function listRow(i)
  local row = CreateFrame("Button", nil, rowsFrame)
  row:SetHeight(ROW_H - 2)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("RIGHT", rowsFrame, "RIGHT", 0, 0)
  Style.Highlight(row, 0.08)
  row.icon = Style.Icon(row, 20)
  row.icon:SetPoint("LEFT", 1, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 28, 0)
  row.name:SetPoint("RIGHT", -26, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.from = Style.Text(row, "GameFontDisableSmall", C.dim)
  row.from:SetPoint("RIGHT", -26, 0)
  row.from:SetJustifyH("RIGHT")
  row.from:SetWordWrap(false)
  row.from:Hide()
  row.remove = Style.Button(row, "x", 18, 18, function() remove(row.id) end)
  row.remove:SetPoint("RIGHT", -1, 0)
  setColor(row.remove.label, C.dim)
  tooltip(row.remove, "Remove", "Takes the item off the list (also a right-click on its row).")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, mouse)
    if mouse == "RightButton" then remove(self.id) elseif ns.Game.CursorItem() then drop() end
  end)
  row:SetScript("OnReceiveDrag", drop)
  row:SetScript("OnEnter", function(self)
    ns.Game.ShowItemTooltip(self, self.link, "Right-click to remove it.", ns.Format.DroppedLines(self.droppers))
  end)
  row:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(_, delta) Tab.ScrollList(delta) end)
  row:Hide()
  return row
end

local function scrollBags(_, delta)
  bagOffset = ns.Always.Scroll(bagOffset, -delta, #ns.App.BagCandidates(source[kind] == "bop"), gridCols(), gridRows())
  showAlways()
end

-- The rows and cells the page's size needs now (made when first needed),
-- the grid's cells placed by its columns.
local function fitEditor()
  for i = #listRowsList + 1, listRows() do listRowsList[i] = listRow(i) end
  local cols, cells = gridCols(), gridCols() * gridRows()
  for i = #bagCells + 1, cells do
    bagCells[i] = pickCell(grid)
    bagCells[i]:EnableMouseWheel(true)
    bagCells[i]:SetScript("OnMouseWheel", scrollBags)
  end
  for i, cell in ipairs(bagCells) do
    local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
    cell:ClearAllPoints()
    cell:SetPoint("TOPLEFT", col * (CELL + CELL_GAP), -row * (CELL + CELL_GAP))
  end
end

local RESULT_COLOR = { ok = GOOD, warn = WARN, same = C.dim, error = BAD }

showAlways = function()
  if not listFrame then return end
  alwaysDirty = false
  fitEditor()
  local rows, cols, gridN = listRows(), gridCols(), gridCols() * gridRows()
  local list = ns.App.List(kind)
  listOffset[kind] = ns.Always.Scroll(listOffset[kind], 0, #list, 1, rows)
  for i, row in ipairs(listRowsList) do
    local id = i <= rows and list[listOffset[kind] + i]
    if id then
      local name, color, link = itemLook(id)
      row.id, row.link = id, link
      row.icon.icon:SetTexture(ns.Game.ItemIcon(id))
      row.name:SetText(name)
      setColor(row.name, color)
      -- Who dropped it (GoldDigger's Sessions); without it the name has the row.
      row.droppers = ns.Droppers.Of(id)
      local from = ns.Format.DroppedBy(row.droppers)
      row.from:SetText(from or "")
      row.from:SetWidth(fromW())
      row.from:SetShown(from ~= nil)
      row.name:SetPoint("RIGHT", from and -(26 + fromW() + 6) or -26, 0)
      row:Show()
    else
      row:Hide()
    end
  end
  listBar:SetView(listOffset[kind], rows, #list, rows * ROW_H - 2)
  listEmpty:SetShown(#list == 0)
  listEmpty:SetText(kind == "never" and "Nothing yet. Items here are never looted automatically: type one above, "
    .. "click one on the right, or drag one from your bags onto this page."
    or "Nothing yet. Type an item above, click one on the right, or drag one from your bags onto this page.")
  listHeading:SetText(listName(kind):upper() .. " (" .. #list .. ")")
  showKind(kind, function(k) return k == "never" and BAD or C.accent end)
  for _, choice in ipairs(LIST_CHOICES) do
    local n = #ns.App.List(choice.value)
    kindButtons[choice.value].label:SetText(n > 0 and (choice.label .. " (" .. n .. ")") or choice.label)
  end
  local r = result[kind]
  if r then
    resultLine:SetText(r.text)
    setColor(resultLine, RESULT_COLOR[r.level] or C.dim)
  else
    resultLine:SetText(kind == "never" and "Name, item ID or link. Never yoink wins over Always yoink."
      or "Name, item ID or link. BoP items on it are looted anyway.")
    setColor(resultLine, C.faint)
  end
  placeholder:SetShown((input:GetText() or "") == "" and not (input.HasFocus and input:HasFocus()))

  local bags = ns.App.BagCandidates(source[kind] == "bop")
  bagOffset = ns.Always.Scroll(bagOffset, 0, #bags, cols, gridRows())
  for i, cell in ipairs(bagCells) do
    local id = i <= gridN and bags[bagOffset + i]
    if id then fillCell(cell, id) else cell:Hide() end
  end
  bagsBar:SetView(bagOffset / cols, gridRows(), math.ceil(#bags / cols), gridH())
  bagsEmpty:SetText(source[kind] == "bop" and "No BoP items in your bags that are not on a list. Try Everything."
    or "Nothing in your bags that is not on a list.")
  bagsEmpty:SetShown(#bags == 0)
  local below = #bags - bagOffset - gridN
  bagsMore:SetText(below > 0 and ("and " .. below .. " more: scroll with the mouse wheel") or "")
  showSource(source[kind])

  local recent = ns.App.RecentOffered(kind)
  for i, cell in ipairs(recentCells) do
    local e = recent[i]
    if e then fillCell(cell, e.id, e.link) else cell:Hide() end
  end
  if kind == "never" then
    recentHeading:SetText("RECENTLY LOOTED")
    recentEmpty:SetText(#ns.App.Yoinked() == 0 and "Nothing yet: what you loot this session shows here."
      or "Everything looted this session is on a list.")
  else
    recentHeading:SetText("RECENTLY LEFT BEHIND (BoP)")
    recentEmpty:SetText(#ns.App.Recent() == 0 and "Nothing yet: BoP items InstaYoink leaves in the loot window show here."
      or "Everything left behind this session is on a list.")
  end
  recentEmpty:SetShown(#recent == 0)
end

-- Scrolls the list by the mouse wheel's `delta` (3 rows a notch).
function Tab.ScrollList(delta)
  listOffset[kind] = ns.Always.Scroll(listOffset[kind], -delta * 3, #ns.App.List(kind), 1, listRows())
  showAlways()
end

-- The box: an EditBox in the Core's flat look, with a faint placeholder.
local function buildInput(parent)
  input = CreateFrame("EditBox", nil, parent)
  at(input, IN, HEAD, function() return listW() - 2 * IN - 64 end, INPUT_H)
  input:SetAutoFocus(false)
  input:SetFontObject(GameFontHighlightSmall)
  input:SetTextInsets(6, 6, 0, 0)
  input:SetMaxLetters(255)
  Style.Fill(input, C.panel)
  Style.Border(input, C.track)
  input:SetScript("OnEnterPressed", submit)
  input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  input:SetScript("OnTextChanged", function() placeholder:SetShown((input:GetText() or "") == "" and not input:HasFocus()) end)
  input:SetScript("OnEditFocusGained", function() placeholder:Hide() end)
  input:SetScript("OnEditFocusLost", function() placeholder:SetShown((input:GetText() or "") == "") end)
  input:SetScript("OnReceiveDrag", drop)
  input:SetScript("OnMouseUp", function() if ns.Game.CursorItem() then drop() end end)
  placeholder = Style.Text(input, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 7, 0)
  placeholder:SetText("Item name, item ID or link")
  local addButton = Style.PrimaryButton(parent, "Add", 56, INPUT_H, submit)
  at(addButton, function() return listW() - IN - 56 end, HEAD)
  tooltip(addButton, "Add", "Puts what the box holds on the list shown: an item name (only items the client has "
    .. "seen: your bags, this session), an item ID, or an item link. Enter does the same.")
  resultLine = text(parent, IN, HEAD + INPUT_H + 6, function() return listW() - 2 * IN end, C.faint)
  resultLine:SetWordWrap(false)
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

  -- Which list, and the priorities.
  local past
  showKind, past, kindButtons = segment(v, PAD, TOP, LIST_CHOICES, function(k) Tab.ShowList(k) end)
  text(v, past + 8, TOP - 2, function() return W - past - 8 - PAD end, C.dim):SetText("Priority: |cffff736bNever "
    .. "yoink|r first (never looted automatically, also quest items: loot them by hand), then master loot and full "
    .. "bags, then |cff7c8cffAlways yoink|r (BoP looted anyway), then the BoP setting.")

  local list
  list, listHeading = card(v, PAD, LISTS_TOP, listW, cardH, "ALWAYS YOINK")
  listFrame = list
  list:EnableMouse(true)
  list:SetScript("OnReceiveDrag", drop)
  list:SetScript("OnMouseUp", drop)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta) Tab.ScrollList(delta) end)
  buildInput(list)
  rowsFrame = CreateFrame("Frame", nil, list)
  at(rowsFrame, IN, ROWS_Y, function() return listW() - 2 * IN - 8 end, function() return listRows() * ROW_H end)
  listBar = Style.ScrollBar(list, 3, listRows() * ROW_H - 2, function(n)
    listOffset[kind] = n
    showAlways()
  end)
  listBar:SetPoint("TOPRIGHT", -IN + 4, -ROWS_Y)
  listEmpty = text(list, IN, ROWS_Y + 4, function() return listW() - 2 * IN end, C.faint)

  local bags = card(v, pickX, LISTS_TOP, pickW, bagsH, "ADD FROM YOUR BAGS")
  local sourceW = SOURCE_CHOICES[1].width + SOURCE_CHOICES[2].width + 4
  local sourceRow = CreateFrame("Frame", nil, bags)
  sourceRow:SetSize(sourceW, 20)
  at(sourceRow, function() return pickW() - IN - sourceW end, 6)
  showSource = segment(sourceRow, 0, 0, SOURCE_CHOICES, function(key)
    source[kind], bagOffset = key, 0
    showAlways()
  end)
  grid = CreateFrame("Frame", nil, bags)
  at(grid, IN, HEAD + 4, function() return gridCols() * (CELL + CELL_GAP) - CELL_GAP end, gridH)
  grid:EnableMouseWheel(true)
  grid:SetScript("OnMouseWheel", scrollBags)
  bagsBar = Style.ScrollBar(bags, 3, gridH(), function(n)
    bagOffset = n * gridCols()
    showAlways()
  end)
  bagsBar:SetPoint("TOPRIGHT", -IN + 4, -HEAD - 4)
  bagsEmpty = text(bags, IN, HEAD + 8, function() return pickW() - 2 * IN end, C.faint)
  bagsMore = text(bags, IN, function() return HEAD + 4 + gridH() + 6 end, nil, C.faint, "GameFontDisableSmall")

  local recent
  recent, recentHeading = card(v, pickX, function() return LISTS_TOP + bagsH() + GUTTER end, pickW, RECENT_H,
    "RECENTLY LEFT BEHIND (BoP)")
  for i = 1, ns.Always.Recent.MAX do
    recentCells[i] = pickCell(recent)
    recentCells[i]:SetPoint("TOPLEFT", IN + (i - 1) * (CELL + CELL_GAP), -HEAD)
  end
  recentEmpty = text(recent, IN, HEAD + 8, function() return pickW() - 2 * IN end, C.faint)
  recentNote = text(recent, IN, HEAD + CELL + 12, function() return pickW() - 2 * IN end, C.faint, "GameFontDisableSmall")
  recentNote:SetText("Click an icon to add the item. You can also drag any item onto this page, or type /yoink "
    .. "always (or never) and shift-click it into chat.")
end

local function buildMail()
  ns.MailView.Build(newView("mail"), { at = at, tooltip = tooltip, CARD = CARD, size = function() return W, H end })
end

-- An item loaded or the bags changed: the item lists show anew at the next
-- frame (many such events come at once).
function Tab.ItemsChanged() alwaysDirty = true end

-- Shows list `k` ("always" or "never") in the editor (also before the tab
-- was built: it then opens on that list).
function Tab.ShowList(k)
  kind = k == "never" and "never" or "always"
  bagOffset = 0
  showAlways()
end

-- The list the editor shows.
function Tab.List() return kind end

-- The sub-tabs ------------------------------------------------------------------------------

-- What InstaYoink does right now is the Hub's status (Main.lua, Tab.State); the page
-- starts with its sub-tabs.
local function buildHeader()
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -38)
  rule:SetPoint("TOPRIGHT", -PAD, -38)
  rule:SetHeight(1)
  local x = PAD
  for _, v in ipairs(ns.Text.VIEWS) do
    local b = Style.ViewButton(page, v.label, SUBTAB_W[v.key], 20)
    b:SetPoint("TOPLEFT", x, -14)
    b:SetScript("OnClick", function() Tab.Show(v.key) end)
    viewButtons[v.key] = b
    x = x + SUBTAB_W[v.key] + 4
  end
end

-- Only the chosen sub-tab's frame is shown.
local function showView()
  for key, frame in pairs(views) do frame:SetShown(key == view) end
end

-- Shows sub-tab `key` ("loot", "feed", "look", "always", "mail"; anything else: Loot).
-- Also before the tab was built: it then opens on that sub-tab.
function Tab.Show(key)
  view = ns.Text.View(key)
  showView()
  Tab.Refresh()
end

-- The sub-tab shown (or to show once the tab opens).
function Tab.View() return view end

-- Whether the Feed look sub-tab is on screen.
function Tab.LookShown() return views.look ~= nil and views.look:IsVisible() end

-- What InstaYoink does right now (the Hub's status) and whether it yoinks.
function Tab.State()
  local settings = ns.App.Settings()
  return ns.Text.State(settings == nil or settings:FastLoot(), ns.Game.AutoLootDefault(), modifierName(),
    settings and settings:OwnLoot())
end

-- Shows the chosen sub-tab and the settings as they are now,
-- while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local settings = ns.App.Settings()
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
  for _, v in ipairs(ns.Text.VIEWS) do viewButtons[v.key]:SetActive(v.key == view) end
  if settings then
    local look = ns.App.Look()
    for _, show in ipairs(refreshers) do show(settings, look) end
  end
  showView()
  if view == "always" then showAlways() end
  if view == "mail" then ns.MailView.Refresh() end
end

-- The page's size now (the Hub's page.OmnyResize; never below PAGE_W x
-- PAGE_H): every part placed anew, the item lists fitted.
local function resize(w, h)
  W = math.max(PAGE_W, math.floor(tonumber(w) or PAGE_W))
  H = math.max(PAGE_H, math.floor(tonumber(h) or PAGE_H))
  for _, fn in ipairs(layouts) do fn() end
  Tab.Refresh()
end

-- The page's size as laid out (for tests and /yoink debug).
function Tab.Size() return W, H end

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
  buildMail()
  page.OmnyResize = resize
  page:SetScript("OnShow", Tab.Refresh) -- the Hub shows the page right after building it
end
