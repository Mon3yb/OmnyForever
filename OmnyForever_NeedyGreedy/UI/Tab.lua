-- NeedyGreedy: its Module Tab in the Omny Forever Hub. Top row: the Board's
-- close delay (a -/+ stepper, 0-60 s), Preview (the Board with sample Drops)
-- and Clear History (asks first). Below: a History | Stats | Board look |
-- Roll effects switch and the view chosen (History or Stats: the last choice
-- kept per account; the other two are for the session). The History: a live search
-- (item name, item ID or a pasted item link; player names too with
-- "Players"), then newest boss kill first, each with its header line and its
-- Drops found as compact cards (UI/Card.lua); the mouse wheel scrolls it one
-- header or card at a time. The Stats: UI/StatsView.lua. The Board look:
-- scale, background, width, maximum height, strata, compact cards, Reset
-- look, Preview. The Roll effects: on or off, what shows, the candle's size
-- and place, sound, each kind by itself with a Try button. Preview opens the Board only when clicked; a second click
-- ends the samples; while a real Drop runs it shows that one and never hides
-- it. The tab fills the Hub's page and follows its size (page.OmnyResize).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local previewButton -- function(parent): a Preview button (defined below)

local PAGE_W, PAGE_H = OmnyForever.PAGE_W, OmnyForever.PAGE_H -- the Hub's page area (838 x 489), published by the Core
local PAD = 16
local LIST_TOP = 74
-- The History list's size: the page's less its margins, set again when the Hub resizes the page (Tab.Resize).
local LIST_W, LIST_H = PAGE_W - 2 * PAD, PAGE_H - LIST_TOP - 8
local HEADER_H, GAP = 18, 4
local SHIFT_STEP = 5 -- seconds a Shift-click on - or + moves the close delay

local page, delayText, countText, emptyText, confirmPopup, content
local historyView, statsView, viewButtons, switchRow -- the two views, the switch's buttons and its row
local headers, cards = {}, {} -- reused widgets of the list
local offset, atEnd = 0, true -- the first item shown; whether the last one is fully shown
local lookView, lookControls = nil, {} -- the Board look view and what shows its values
local chosenPage -- "look" or "effects" while that is the view shown (this session)
local effectsView, effectControls, effectsNote = nil, {}, nil -- the Roll effects view and what shows its values
local historyBar, cachedHistory, drawHistory
local scroll, lookNote -- the History list's scroll frame, the Board look's note
local searchBox, searchClear, searchPlayers -- the History search, its clear button, its "Players" switch
local searchText = "" -- what the History is searched for (this session; kept across views and Hub openings)
local previewButtons = {} -- the Preview buttons (the top row's and the Board look's)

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

-- The Preview buttons say what a click does: "End preview" while the samples show.
function Tab.ShowPreview()
  local on = ns.Board.Previewing()
  for _, b in ipairs(previewButtons) do b.label:SetText(on and "End preview" or "Preview") end
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
end

local function clickPreview()
  ns.Board.TogglePreview()
  Tab.ShowPreview()
end

-- A Preview button: only its click opens the samples, a second click ends
-- them; while a real Drop runs it opens the Board with that one instead.
previewButton = function(parent)
  local b = Style.Button(parent, "Preview", 84, 20, clickPreview)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    if ns.Board.Previewing() then
      GameTooltip:AddLine("Ends the sample Drops and closes the Board.", 1, 1, 1)
    else
      GameTooltip:AddLine("Opens the Board with sample Drops to place and judge it.", 1, 1, 1)
      GameTooltip:AddLine("Click again to end them. A real Drop replaces them; while one runs, Preview shows "
        .. "that one and never hides it.", 0.7, 0.7, 0.7, true)
    end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  previewButtons[#previewButtons + 1] = b
  return b
end

local function createButtons()
  -- Preview is the Hub's header button (Main.lua) and on the Board look sub-tab.
  local clear = Style.Button(page, "Clear History", 96, 20, function() confirmPopup:Show() end)
  clear:SetPoint("TOPRIGHT", -PAD, -PAD + 2)
  local rolls = Style.Button(page, "Roll session...", 104, 20, function() ns.Rolls.Open() end)
  rolls:SetPoint("RIGHT", clear, "LEFT", -6, 0)
  tooltip(rolls, "Roll session", "For loot that is rolled for in chat with /roll: shows who rolled what, and which rolls do not "
    .. "count (also /ng roll, or /ng roll and an item link).")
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
  note:SetWidth(LIST_W - 8)
  note:SetJustifyH("LEFT")
  note:SetText("How the Board looks, for the whole account. Changes show at once on the open Board: Preview opens "
    .. "it with sample Drops (drag it by its title bar, close it with its X or End preview).")
  lookNote = note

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
  local preview = previewButton(lookView)
  preview:SetPoint("TOPLEFT", PAD + 4 + 96, -y)
  lookView:Hide()
end

-- Roll effects ---------------------------------------------------------------------------------

-- One of several choices as a row of buttons; options: { { value, text } }.
local function effectChoice(y, label, key, options)
  local text = Style.Text(effectsView, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  local buttons = {}
  for i, option in ipairs(options) do
    local b = Style.ViewButton(effectsView, option[2], 104, 20)
    b:SetPoint("TOPLEFT", PAD + 4 + 110 + (i - 1) * 108, -y)
    b:SetScript("OnClick", function() ns.App.SetEffect(key, option[1]) end)
    if option[3] then tooltip(b, option[2], option[3]) end
    buttons[i] = b
  end
  effectControls[#effectControls + 1] = function(effects)
    for i, option in ipairs(options) do buttons[i]:SetActive(effects:Get(key) == option[1]) end
  end
end

local EFFECT_TEXT = {
  win = { "Jackpot", "You win with Need, win an epic, or win with a 100." },
  luck = { "Lucky win", "You win with less than " .. ns.RollEffect.LOW .. "." },
  close = { "So close", "You lose by " .. ns.RollEffect.CLOSE .. " or less." },
  tie = { "Tied", "You lose with the Winner's own number." },
  one = { "Rolled a 1", "You lose with a 1." },
}

local function createEffects()
  effectsView = CreateFrame("Frame", nil, page)
  effectsView:SetAllPoints()
  effectsNote = Style.Text(effectsView, "GameFontHighlightSmall", C.dim)
  effectsNote:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP - 6)
  effectsNote:SetWidth(LIST_W - 8)
  effectsNote:SetJustifyH("LEFT")
  effectsNote:SetText("A short effect when one of your Rolls ends in something special. It only shows: it never rolls and "
    .. "can't be clicked. For the whole account.")

  local y = LOOK_TOP
  local on = Style.Switch(effectsView, "Show Roll effects", function(v) ns.App.SetEffect("on", v) end)
  on:SetPoint("TOPLEFT", PAD + 4, -y - 2)
  local sound = Style.Switch(effectsView, "Sound", function(v) ns.App.SetEffect("sound", v) end)
  sound:SetPoint("TOPLEFT", PAD + 4 + 218, -y - 2)
  sound:SetHitRectInsets(0, -50, -3, -3)
  on:SetHitRectInsets(0, -120, -3, -3)
  effectControls[#effectControls + 1] = function(effects)
    on:SetOn(effects:Get("on"))
    sound:SetOn(effects:Get("sound"))
  end
  effectChoice(y + LOOK_STEP + 4, "Show", "mode", {
    { "both", "Both", "The item always flies; the candle comes up for a Jackpot and a 1 only." },
    { "flight", "Item flight", "The item flies into your bag, or off its rim and on to the Winner on the Board." },
    { "candle", "Candle", "The candle of the logo comes up at its place and pulls a face." },
  })
  effectChoice(y + 2 * LOOK_STEP + 4, "Candle", "size", { { "small", "Small" }, { "medium", "Medium" }, { "large", "Large" } })
  if OmnyForever.OpenEditor then
    local move = Style.Button(effectsView, "Move candle...", 104, 20, function() OmnyForever.OpenEditor(ns.Effects.ANCHOR) end)
    move:SetPoint("TOPLEFT", PAD + 4 + 110 + 3 * 108 + 8, -(y + 2 * LOOK_STEP + 4))
    tooltip(move, "Move candle", "Opens Edit layout with the candle selected. The candle stands behind your action bars.")
  end

  y = y + 3 * LOOK_STEP + 16
  local heading = Style.Heading(effectsView, "When")
  heading:SetPoint("TOPLEFT", PAD + 4, -y)
  for i, kind in ipairs(ns.RollEffect.KINDS) do
    local top = y + 20 + (i - 1) * LOOK_STEP
    local wants = Style.Switch(effectsView, EFFECT_TEXT[kind][1], function(v) ns.App.SetWantsEffect(kind, v) end)
    wants:SetPoint("TOPLEFT", PAD + 4, -top - 2)
    wants:SetHitRectInsets(0, -80, -3, -3)
    local try = Style.Button(effectsView, "Try", 50, 20, function() ns.Effects.Try(kind) end)
    try:SetPoint("TOPLEFT", PAD + 4 + 110, -top)
    tooltip(try, "Try", "Plays it with a made-up result. With the Board's Preview open, a lost item flies to the Winner there.")
    local rule = Style.Text(effectsView, "GameFontHighlightSmall", C.dim)
    rule:SetPoint("LEFT", try, "RIGHT", 10, 0)
    rule:SetText(EFFECT_TEXT[kind][2])
    effectControls[#effectControls + 1] = function(effects) wants:SetOn(effects:Wants(kind)) end
  end
  effectsView:Hide()
end

-- Shows the Board look ("look"), the Roll effects ("effects") or the History
-- / Stats chosen last (nil). Also before the tab was built: it then opens on
-- that view.
function Tab.ShowPage(name)
  chosenPage = name
  Tab.Refresh()
end

-- History | Stats | Board look | Roll effects ----------------------------------------------------

local LOOK_VIEW, EFFECTS_VIEW = "Board look", "Roll effects"
local VIEWS = { { name = "History", width = 60 }, { name = "Stats", width = 60 }, { name = LOOK_VIEW, width = 84, page = "look" },
  { name = EFFECTS_VIEW, width = 84, page = "effects" } }

-- The switch below the top row: one flat button per view, the chosen one in
-- gold with a gold line under it.
local function createSwitch()
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -46)
  rule:SetPoint("TOPRIGHT", -PAD, -46)
  rule:SetHeight(1)
  -- The row the switch stands in, across the page (the Stats put their All | Regulars | Pinned filter at its right end).
  switchRow = CreateFrame("Frame", nil, page)
  switchRow:SetPoint("TOPLEFT", PAD, -50)
  switchRow:SetPoint("TOPRIGHT", -PAD, -50)
  switchRow:SetHeight(18)
  viewButtons = {}
  local x = 0
  for _, v in ipairs(VIEWS) do
    local view = v.name
    local b = Style.ViewButton(switchRow, view, v.width, 18)
    b:SetPoint("TOPLEFT", x, 0)
    b:SetScript("OnClick", function()
      if not v.page then ns.App.SetView(view) end
      Tab.ShowPage(v.page)
    end)
    viewButtons[view] = b
    x = x + v.width + 4
  end
  tooltip(viewButtons[LOOK_VIEW], LOOK_VIEW, "Scale, background, width, maximum height, strata and compact cards "
    .. "of the Board; its Preview shows them on sample Drops (also /ng look).")
  tooltip(viewButtons[EFFECTS_VIEW], EFFECTS_VIEW, "A flying item or the candle when you win big or just miss out "
    .. "(also /ng effects).")
end

-- The switch with view `chosen` marked.
local function showSwitch(chosen)
  for view, b in pairs(viewButtons) do
    b:SetActive(view == chosen)
  end
end

-- History list ---------------------------------------------------------------------------

-- Search -------------------------------------------------------------------------------

local SEARCH_X, SEARCH_W = 320, 180 -- in the switch's row, after its buttons
local EMPTY = "No Drops yet. The Board opens by itself when your group rolls on loot."

local function setSearch(text)
  searchText = text or ""
  offset = 0
  Tab.Refresh()
end

-- The search box in the History | Stats row (shown with the History): it
-- searches as it is typed; its x clears it; "Players" makes player names
-- count too (kept per account).
local function createSearch()
  local box = CreateFrame("EditBox", nil, historyView)
  box:SetSize(SEARCH_W, 18)
  box:SetPoint("TOPLEFT", PAD + SEARCH_X, -50)
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(6, 20, 0, 0)
  box:SetMaxLetters(120)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  local placeholder = Style.Text(box, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 6, 0)
  placeholder:SetText("Search item or item ID")
  box.placeholder = placeholder
  box:SetScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    placeholder:SetShown(text == "")
    searchClear:SetShown(text ~= "")
    if text ~= searchText then setSearch(text) end
  end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  tooltip(box, "Search the History", "Type part of an item name or its ID, paste a link or drag an item here.")
  searchBox = box
  box:SetScript("OnReceiveDrag", function(self)
    local id = ns.Game.DroppedItem()
    if not id then return end
    self:SetText(tostring(id))
    if searchText ~= tostring(id) then setSearch(tostring(id)) end
  end)

  searchClear = CreateFrame("Button", nil, box)
  searchClear:SetSize(16, 16)
  searchClear:SetPoint("RIGHT", -2, 0)
  local x = Style.Text(searchClear, "GameFontHighlightSmall", C.dim)
  x:SetPoint("CENTER")
  x:SetText("x")
  searchClear.label = x
  Style.Highlight(searchClear)
  searchClear:SetScript("OnClick", function()
    searchBox:SetText("")
    searchBox:ClearFocus()
    setSearch("")
  end)
  tooltip(searchClear, "Clear search", "Shows the whole History again.")
  searchClear:Hide()

  searchPlayers = Style.Switch(historyView, "Players", function(on)
    ns.App.SetSearchPlayers(on)
    offset = 0
    Tab.Refresh()
  end)
  searchPlayers:SetPoint("LEFT", box, "RIGHT", 10, 0)
  searchPlayers:SetHitRectInsets(0, -50, -3, -3)
  tooltip(searchPlayers, "Players", "Player names count for the search too: every Drop someone of that name "
    .. "picked, rolled on or won.")
end

local function createList()
  historyView = CreateFrame("Frame", nil, page)
  historyView:SetAllPoints()
  countText = Style.Text(historyView, "GameFontDisableSmall", C.faint)
  countText:SetPoint("TOPRIGHT", -PAD, -54)
  countText:SetJustifyH("RIGHT")

  -- Clips the card that does not fit any more at the bottom.
  scroll = CreateFrame("ScrollFrame", nil, historyView)
  scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP)
  scroll:SetSize(LIST_W, LIST_H)
  local function seek(n)
    offset = math.max(0, n)
    if cachedHistory then drawHistory() end
  end
  historyBar = Style.ListBar(historyView, seek)
  historyBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 3, 0)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta)
    if delta < 0 and atEnd then return end
    seek(offset - (delta > 0 and 1 or -1))
  end)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(LIST_W, LIST_H)
  scroll:SetScrollChild(content)

  emptyText = Style.Text(historyView, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", PAD, -LIST_TOP - 4)
  emptyText:SetWidth(LIST_W)
  emptyText:SetJustifyH("LEFT")
  emptyText:SetText(EMPTY)
  createSearch()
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

-- The History as the list shows it for the search, top first: per kill a
-- header, then the cards of its Drops found; with how many Drops were found
-- and how many are stored.
local function historyItems()
  local list, drops = {}, ns.App.Drops()
  local kills, found = ns.History.SearchKills(drops, searchText, ns.App.SearchPlayers())
  for _, kill in ipairs(kills) do
    list[#list + 1] = { header = ns.History.Header(kill, ns.Game.DateText) }
    for _, d in ipairs(kill.drops) do list[#list + 1] = { card = { drop = ns.History.AsDrop(d) } } end
  end
  return list, found, #drops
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
      local resized = f.width ~= LIST_W
      if resized then ns.Card.Resize(f, LIST_W) end
      if f.historyItem ~= item or (resized and ns.Card.WrapChanged(f, item.card)) then
        f.historyHeight = ns.Card.Fill(f, item.card)
        f.historyItem = item
      end
      y = y + f.historyHeight + GAP
    end
  end
  local visible = headerCount + cardCount
  if y - GAP > LIST_H then atEnd = false; visible = visible - 1 end
  historyBar:SetView(offset, math.max(1, visible), #list, LIST_H)
  for i = headerCount + 1, #headers do headers[i]:Hide() end
  for i = cardCount + 1, #cards do cards[i]:Hide() end
end

-- "1 Drop", "12 Drops".
local function dropCount(n) return n == 1 and "1 Drop" or (n .. " Drops") end

-- Shows the search, the History list and its Drop count: "12 Drops", or
-- while searching "3 of 12 Drops" (the Drops found of those stored).
drawHistory = function()
  local list, found, total = unpack(cachedHistory)
  if (searchBox:GetText() or "") ~= searchText then searchBox:SetText(searchText) end
  searchBox.placeholder:SetShown(searchText == "")
  searchClear:SetShown(searchText ~= "")
  searchPlayers:SetOn(ns.App.SearchPlayers())
  local searching = searchText:match("%S") ~= nil
  offset = math.max(0, math.min(offset, #list - 1))
  render(list)
  emptyText:SetShown(found == 0)
  emptyText:SetText((total > 0 and searching) and ("No Drops match \"" .. searchText:match("^%s*(.-)%s*$") .. "\".")
    or EMPTY)
  local text = ""
  if total > 0 then text = searching and (found .. " of " .. dropCount(total)) or dropCount(total) end
  if offset > 0 or not atEnd then text = text .. "  -  scroll for more" end
  countText:SetText(text)
end

-- Shows the close delay and the chosen view, the History or the Stats, while
-- the tab is shown (the page's OnShow catches up on changes made meanwhile).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  showDelay()
  Tab.ShowPreview()
  local view = chosenPage == "look" and LOOK_VIEW or chosenPage == "effects" and EFFECTS_VIEW or ns.App.View()
  showSwitch(view)
  historyView:SetShown(view == "History")
  statsView:SetShown(view == "Stats")
  lookView:SetShown(view == LOOK_VIEW)
  effectsView:SetShown(view == EFFECTS_VIEW)
  if view == LOOK_VIEW then
    local look = ns.App.Look()
    for _, show in ipairs(lookControls) do show(look) end
  elseif view == EFFECTS_VIEW then
    local effects = ns.App.Effects()
    for _, show in ipairs(effects and effectControls or {}) do show(effects) end
  elseif view == "Stats" then
    ns.StatsView.Resize(LIST_W, LIST_H)
    ns.StatsView.Refresh()
  else
    cachedHistory = { historyItems() }
    drawHistory()
  end
end

-- Lays the tab out for a page w x h (the Hub's page area, at least PAGE_W x
-- PAGE_H; smaller is taken as that): the History list and its cards, the
-- Stats and the Board look's note fill it, and a taller page shows more.
function Tab.Resize(w, h)
  if not page then return end
  w = math.max(PAGE_W, type(w) == "number" and w or PAGE_W)
  h = math.max(PAGE_H, type(h) == "number" and h or PAGE_H)
  if LIST_W == w - 2 * PAD and LIST_H == h - LIST_TOP - 8 then return end
  LIST_W, LIST_H = w - 2 * PAD, h - LIST_TOP - 8
  scroll:SetSize(LIST_W, LIST_H)
  content:SetSize(LIST_W, LIST_H)
  emptyText:SetWidth(LIST_W)
  for _, fs in ipairs(headers) do fs:SetWidth(LIST_W) end
  lookNote:SetWidth(LIST_W - 8)
  effectsNote:SetWidth(LIST_W - 8)
  if statsView:IsVisible() then ns.StatsView.Resize(LIST_W, LIST_H)
  elseif historyView:IsVisible() and cachedHistory then drawHistory() end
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
  createEffects()
  -- The Hub calls p.OmnyResize(w, h) on build and whenever its page is
  -- resized (at least 838 x 489); also taken as p:OmnyResize(w, h).
  p.OmnyResize = function(a, b, c)
    if type(a) == "table" then Tab.Resize(b, c) else Tab.Resize(a, b) end
  end
  page:SetScript("OnShow", function()
    confirmPopup:Hide()
    Tab.Refresh()
  end) -- the Hub shows the page right after building it
end
