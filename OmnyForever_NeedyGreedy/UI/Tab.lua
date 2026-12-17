-- NeedyGreedy: its Module Tab in the Omny Forever Hub. Top row: the Board's
-- close delay (a -/+ stepper, 0-60 s), Preview (the Board with sample Drops)
-- and Clear History (asks first). Below: a History | Stats | Board look
-- switch and the view chosen (History or Stats: the last choice kept per
-- account; the Board look is for the session). The History: newest boss kill
-- first, each with its header line and its Drops as compact cards
-- (UI/Card.lua); the mouse wheel scrolls it one header or card at a time. The
-- Stats: UI/StatsView.lua. The Board look: scale, background, width, maximum
-- height, strata, compact cards, Reset look; showing it opens the Board with
-- Preview's samples to see them.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAGE_W, PAGE_H = OmnyForever.PAGE_W, OmnyForever.PAGE_H -- the Hub's page area (838 x 489), published by the Core
local PAD = 16
local LIST_TOP = 74
local LIST_W, LIST_H = PAGE_W - 2 * PAD, PAGE_H - LIST_TOP - 8
local HEADER_H, GAP = 18, 4
local SHIFT_STEP = 5 -- seconds a Shift-click on - or + moves the close delay

local page, delayText, countText, emptyText, confirmPopup, content
local historyView, statsView, viewButtons, switchRow -- the two views, the switch's buttons and its row
local headers, cards = {}, {} -- reused widgets of the list
local offset, atEnd = 0, true -- the first item shown; whether the last one is fully shown
local lookView, lookControls = nil, {} -- the Board look view and what shows its values
local lookChosen = false -- the Board look is the view shown (this session)

local function tooltip(owner, title, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(title, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Close delay -------------------------------------------------------------------------

local function showDelay()
  delayText:SetText(tostring(ns.App.CloseDelay()))
end

local function stepDelay(seconds)
  ns.App.SetCloseDelay(ns.App.CloseDelay() + seconds)
  showDelay()
end

local function shiftDown()
  return type(IsShiftKeyDown) == "function" and IsShiftKeyDown() == true
end

-- "Close the Board [-] 10 [+] s after the last Winner"; Shift-click steps by 5,
-- the mouse wheel over the number by 1.
local function createDelay()
  local label = Style.Text(page, "GameFontHighlightSmall", C.text)
  label:SetPoint("TOPLEFT", PAD, -PAD - 3)
  label:SetText("Close the Board")
  local minus = Style.Button(page, "-", 18, 18, function() stepDelay(shiftDown() and -SHIFT_STEP or -1) end)
  minus:SetPoint("LEFT", label, "RIGHT", 8, 0)
  local box = CreateFrame("Frame", nil, page)
  box:SetSize(28, 18)
  box:SetPoint("LEFT", minus, "RIGHT", 2, 0)
  Style.Fill(box, C.bg)
  box:EnableMouseWheel(true)
  box:SetScript("OnMouseWheel", function(_, delta) stepDelay(delta > 0 and 1 or -1) end)
  delayText = Style.Text(box, "GameFontHighlightSmall", C.accent)
  delayText:SetPoint("CENTER")
  local plus = Style.Button(page, "+", 18, 18, function() stepDelay(shiftDown() and SHIFT_STEP or 1) end)
  plus:SetPoint("LEFT", box, "RIGHT", 2, 0)
  local after = Style.Text(page, "GameFontHighlightSmall", C.text)
  after:SetPoint("LEFT", plus, "RIGHT", 8, 0)
  after:SetText("s after the last Winner")
end

-- Clear History ------------------------------------------------------------------------

-- The popup over the page (as the Overview's): a dim layer that swallows
-- clicks and a box with the question, Clear and Cancel.
local function createConfirmPopup()
  confirmPopup = CreateFrame("Frame", nil, page) -- dims the whole page
  confirmPopup:SetAllPoints()
  confirmPopup:SetFrameLevel((page:GetFrameLevel() or 0) + 20) -- above the list and its cards
  confirmPopup:EnableMouse(true)
  Style.Fill(confirmPopup, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, confirmPopup)
  box:SetSize(320, 108)
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  local question = Style.Text(box, "GameFontNormal", C.text)
  question:SetPoint("TOP", 0, -20)
  question:SetText("Clear the whole History?")
  local note = Style.Text(box, "GameFontDisableSmall", C.dim)
  note:SetPoint("TOP", question, "BOTTOM", 0, -8)
  note:SetText("Every stored Drop, of all your characters.")
  confirmPopup.clear = Style.Button(box, "Clear", 130, 24, function()
    confirmPopup:Hide()
    ns.App.ClearHistory()
    offset = 0
    Tab.Refresh()
  end)
  confirmPopup.clear:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 16)
  confirmPopup.cancel = Style.Button(box, "Cancel", 130, 24, function() confirmPopup:Hide() end)
  confirmPopup.cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 4, 16)
  confirmPopup:Hide()
end

local function createButtons()
  local clear = Style.Button(page, "Clear History", 96, 20, function() confirmPopup:Show() end)
  clear:SetPoint("TOPRIGHT", -PAD, -PAD + 2)
  local preview = Style.Button(page, "Preview", 70, 20, function() ns.Board.Preview() end)
  preview:SetPoint("RIGHT", clear, "LEFT", -6, 0)
  preview:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Opens the Board with sample Drops to place and judge it.", 1, 1, 1)
    GameTooltip:AddLine("A real Drop replaces them.", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  preview:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Board look ---------------------------------------------------------------------------------

local LOOK_TOP, LOOK_STEP = LIST_TOP + 44, 26

-- A number of the look, or its strata, with - and + (one step each).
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
  value:SetWidth(104) -- "Fullscreen dialog" fits
  value:SetJustifyH("CENTER")
  local plus = Style.Button(lookView, "+", 20, 20, function() ns.App.StepLook(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  lookControls[#lookControls + 1] = function(look) value:SetText(ns.Look.Text(key, look[key])) end
end

local function createLook()
  lookView = CreateFrame("Frame", nil, page)
  lookView:SetAllPoints()
  local note = Style.Text(lookView, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP - 6)
  note:SetWidth(PAGE_W - 2 * PAD - 8)
  note:SetJustifyH("LEFT")
  note:SetText("How the Board looks, for the whole account. Changes show at once: this view opens the Board with "
    .. "the sample Drops (drag it by its title bar, close it with its X).")

  lookStepper(LOOK_TOP, "Scale", "scale", "The size of the whole Board (60% to 160%).")
  lookStepper(LOOK_TOP + LOOK_STEP, "Background", "opacity", "How solid the Board and its cards are (30% to 100%); "
    .. "the title bar stays solid.")
  lookStepper(LOOK_TOP + 2 * LOOK_STEP, "Width", "width", "The width of the Board (260 to 440 px).")
  lookStepper(LOOK_TOP + 3 * LOOK_STEP, "Max height", "maxHeight", "How much of the screen height the Board grows to "
    .. "(30% to 90%); past that it scrolls with the mouse wheel.")
  lookStepper(LOOK_TOP + 4 * LOOK_STEP, "Strata", "strata", "The frame strata the Board stands in: what it covers "
    .. "and what covers it. Low and Medium are below most of the game's windows, High (the default) above them, "
    .. "Dialog level with the game's roll frames and popups, Fullscreen dialog and Tooltip above nearly everything.")
  local compact = Style.Switch(lookView, "Compact cards", function(on) ns.App.SetLook("compact", on) end)
  compact:SetPoint("TOPLEFT", PAD + 4, -(LOOK_TOP + 5 * LOOK_STEP + 4))
  tooltip(compact, "Compact cards", "A smaller icon and item name on each card, as in the History: more Drops fit.")
  lookControls[#lookControls + 1] = function(look) compact:SetOn(look.compact) end

  local y = LOOK_TOP + 6 * LOOK_STEP + 12
  local reset = Style.Button(lookView, "Reset look", 90, 20, function() ns.App.ResetLook() end)
  reset:SetPoint("TOPLEFT", PAD + 4, -y)
  tooltip(reset, "Reset look", "Back to the look NeedyGreedy starts with: 100%, 97%, 300 px, 60% of the screen, "
    .. "High, full cards.")
  local preview = Style.Button(lookView, "Preview", 70, 20, function() ns.Board.Preview() end)
  preview:SetPoint("TOPLEFT", PAD + 4 + 96, -y)
  tooltip(preview, "Preview", "Opens the Board with sample Drops again.")

  lookView:SetScript("OnShow", function()
    if not ns.Board.IsShown() then ns.Board.Preview() end
  end)
  lookView:Hide()
end

-- Shows the Board look (true) or the History / Stats chosen last (false).
-- Also before the tab was built: it then opens on that view.
function Tab.ShowLook(on)
  lookChosen = on == true
  -- Also while the Hub is closed: left shown, its OnShow would open the Board when the Hub opens.
  if lookView and not lookChosen then lookView:Hide() end
  Tab.Refresh()
end

-- History | Stats | Board look -----------------------------------------------------------------

local LOOK_VIEW = "Board look"
local VIEWS = { { name = "History", width = 60 }, { name = "Stats", width = 60 }, { name = LOOK_VIEW, width = 84 } }

-- The switch below the top row: one flat button per view, the chosen one in
-- gold with a gold line under it.
local function createSwitch()
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -46)
  rule:SetPoint("TOPRIGHT", -PAD, -46)
  rule:SetHeight(1)
  -- The row the switch stands in, across the page (the Stats put "Pinned only" at its right end).
  switchRow = CreateFrame("Frame", nil, page)
  switchRow:SetPoint("TOPLEFT", PAD, -50)
  switchRow:SetPoint("TOPRIGHT", -PAD, -50)
  switchRow:SetHeight(18)
  viewButtons = {}
  local x = 0
  for _, v in ipairs(VIEWS) do
    local view = v.name
    local b = CreateFrame("Button", nil, switchRow)
    b:SetSize(v.width, 18)
    b:SetPoint("TOPLEFT", x, 0)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontNormalSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(view)
    b.mark = Style.Rect(b, C.accent)
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetPoint("BOTTOMRIGHT")
    b.mark:SetHeight(2)
    b:SetScript("OnClick", function()
      if view ~= LOOK_VIEW then ns.App.SetView(view) end
      Tab.ShowLook(view == LOOK_VIEW)
    end)
    viewButtons[view] = b
    x = x + v.width + 4
  end
  tooltip(viewButtons[LOOK_VIEW], LOOK_VIEW, "Scale, background, width, maximum height and compact cards of the "
    .. "Board, with the sample Drops to see them (also /ng look).")
end

-- The switch with view `chosen` marked.
local function showSwitch(chosen)
  for view, b in pairs(viewButtons) do
    Style.ShowChosen(b.label, view == chosen)
    b.mark:SetShown(view == chosen)
  end
end

-- History list ---------------------------------------------------------------------------

local function createList()
  historyView = CreateFrame("Frame", nil, page)
  historyView:SetAllPoints()
  countText = Style.Text(historyView, "GameFontDisableSmall", C.faint)
  countText:SetPoint("TOPRIGHT", -PAD, -54)
  countText:SetJustifyH("RIGHT")

  -- Clips the card that does not fit any more at the bottom.
  local scroll = CreateFrame("ScrollFrame", nil, historyView)
  scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP)
  scroll:SetSize(LIST_W, LIST_H)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta)
    if delta < 0 and atEnd then return end
    offset = math.max(0, offset - (delta > 0 and 1 or -1))
    Tab.Refresh()
  end)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(LIST_W, LIST_H)
  scroll:SetScrollChild(content)

  emptyText = Style.Text(historyView, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", PAD, -LIST_TOP - 4)
  emptyText:SetWidth(LIST_W)
  emptyText:SetJustifyH("LEFT")
  emptyText:SetText("No Drops yet. The Board opens by itself when your group rolls on loot.")
end

local function header(i)
  if not headers[i] then
    headers[i] = Style.Text(content, "GameFontNormalSmall", C.accent)
    headers[i]:SetJustifyH("LEFT")
    headers[i]:SetWidth(LIST_W)
  end
  return headers[i]
end

local function card(i)
  cards[i] = cards[i] or ns.Card.New(content, LIST_W, true)
  return cards[i]
end

-- The History as the list shows it, top first: per kill a header, then its Drops' cards.
local function historyItems()
  local list, drops = {}, ns.App.Drops()
  for _, kill in ipairs(ns.History.Kills(drops)) do
    list[#list + 1] = { header = ns.History.Header(kill, ns.Game.DateText) }
    for _, d in ipairs(kill.drops) do list[#list + 1] = { card = { drop = ns.History.AsDrop(d) } } end
  end
  return list, #drops
end

-- Fills the list from item offset + 1 on, down to the bottom of the list.
local function render(list)
  local y, headerCount, cardCount = 0, 0, 0
  atEnd = true
  for i = offset + 1, #list do
    if y >= LIST_H then atEnd = false; break end
    local item = list[i]
    if item.header then
      headerCount = headerCount + 1
      local h = header(headerCount)
      if i > offset + 1 then y = y + GAP end
      h:ClearAllPoints()
      h:SetPoint("TOPLEFT", 0, -y - 4)
      h:SetText(item.header)
      h:Show()
      y = y + HEADER_H
    else
      cardCount = cardCount + 1
      local f = card(cardCount)
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", 0, -y)
      f:Show()
      y = y + ns.Card.Fill(f, item.card) + GAP
    end
  end
  if y - GAP > LIST_H then atEnd = false end
  for i = headerCount + 1, #headers do headers[i]:Hide() end
  for i = cardCount + 1, #cards do cards[i]:Hide() end
end

-- Shows the History list and its Drop count.
local function refreshHistory()
  local list, count = historyItems()
  offset = math.max(0, math.min(offset, #list - 1))
  render(list)
  emptyText:SetShown(count == 0)
  local text = count == 0 and "" or (count == 1 and "1 Drop" or (count .. " Drops"))
  if offset > 0 or not atEnd then text = text .. "  -  scroll for more" end
  countText:SetText(text)
end

-- Shows the close delay and the chosen view, the History or the Stats, while
-- the tab is shown (the page's OnShow catches up on changes made meanwhile).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  showDelay()
  local view = lookChosen and LOOK_VIEW or ns.App.View()
  showSwitch(view)
  historyView:SetShown(view == "History")
  statsView:SetShown(view == "Stats")
  lookView:SetShown(view == LOOK_VIEW) -- its OnShow opens the Board with the samples
  if view == LOOK_VIEW then
    local look = ns.App.Look()
    for _, show in ipairs(lookControls) do show(look) end
  elseif view == "Stats" then
    ns.StatsView.Refresh()
  else
    refreshHistory()
  end
end

-- Builds the Module Tab into `p`, the empty page below the Hub's tab row
-- (OmnyForever.RegisterModule's `tab`; called once, the first time it shows).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  createDelay()
  createButtons()
  createSwitch()
  createList()
  statsView = ns.StatsView.Build(page, PAD, -LIST_TOP, LIST_W, LIST_H, switchRow)
  createConfirmPopup()
  createLook()
  page:SetScript("OnShow", function()
    confirmPopup:Hide()
    Tab.Refresh()
  end) -- the Hub shows the page right after building it
end
