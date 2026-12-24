-- GoldDigger: its Module Tab in the Omny Forever Hub. Two columns; the left
-- one has the sub-tabs Farming | Hoard on top (Hoard: UI/HoardView.lua; the
-- chosen one kept for this load), the Ledger stays beside both:
--   left    (Farming) the Session as a card: running or paused its Rate big, its
--           running time, Haul, item count and the split bar of its Haul,
--           Pause / Resume and Stop (as in the Session window); without one
--           the best Rate so far and a Start Session button.
--           Below it the saved Sessions of the account as a table: a
--           header (Zone, Date, Time, Haul, Rate / h; a click on Date, Haul
--           or Rate sorts by it, a second click turns the order round), per
--           Session a row (zone, date, running time, Haul, Rate with a bar
--           as wide as its share of the best Rate; the best one tagged
--           Best; the mouse over it names the character) that a click opens
--           to the split bar of its Haul and its items, the most valuable
--           first; the x of a row deletes the Session (asks first); the
--           mouse wheel scrolls the list
--   right   the Ledger, of the gold, the Hoard's worth or both (Net worth;
--           a switch beside its heading, the choice kept for this load):
--           the account's total big, its change over today, 7
--           days and 30 days as tiles, a chart of its change on each of
--           the last 30 days (the mouse over a day shows its date and
--           change), and the gold per character, the richest first, each
--           with a bar as wide as its share of the richest one's gold, the
--           logged-in character in the accent
-- The page grows with the Hub (Tab.Resize, the page's OmnyResize): the
-- Ledger keeps its width and lists more characters on a taller page; the
-- left column takes the rest of the width (the zone, item and place names
-- get it) and shows more rows on a taller page. Texts keep their size.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAD = 16
-- The sub-tabs on top of the left column, their height and what they push the column down by.
local SUB_TABS = { { key = "farming", label = "Farming", width = 72 }, { key = "hoard", label = "Hoard", width = 60 } }
local SUB_TAB_H, SUB_TABS_H = 18, 26
local REFRESH_EVERY = 1 -- seconds, while the tab is open (a Session's running time, the day turning)
-- The Ledger column: 290 px wide, the page's height less PAD above and
-- below (457 px); inside it PAD all round, so its texts are 258 px wide.
-- From its top (y: px down): the heading 16-28, "TOTAL · 3 CHARACTERS"
-- 40-50, the total big (GameFontHighlightHuge, about 20 px) 54-76, the
-- three tiles 84-118, the chart 130-176 with its baseline at 176 and its
-- axis texts 180-190, a rule at 202, the "Characters" heading 210-220, the
-- character rows from 228 (18 px high, 20 apart) down to 441.
local LEDGER_W = 290
local LEDGER_IN = LEDGER_W - 2 * PAD -- 258
local LEDGER_COUNT_Y, LEDGER_TOTAL_Y = 40, 54
-- The changes shown as tiles: over how many days, and the label.
local CHANGES = { { days = 1, label = "Today" }, { days = 7, label = "7 days" }, { days = 30, label = "30 days" } }
local TILES_Y, TILE_H, TILE_GAP = 84, 34, 3
local TILE_W = (LEDGER_IN - (#CHANGES - 1) * TILE_GAP) / #CHANGES -- 84
-- What the Ledger shows (the switch at the right of its heading).
local SERIES = { { key = "gold", label = "Gold", width = 40, empty = "No gold recorded yet." },
  { key = "hoard", label = "Hoard", width = 46, empty = "No Hoard recorded yet." },
  { key = "net", label = "Net worth", width = 66, empty = "Nothing recorded yet." } }
local SERIES_H, SERIES_GAP = 18, 2
local UP, DOWN = { 0.45, 0.85, 0.5 }, { 0.95, 0.45, 0.45 } -- a gain, a loss (the tiles' texts)
-- The chart of the change per day: CHART_DAYS bars, today the last (right),
-- BAR_GAP px apart, as high as the change (the largest of the days CHART_H).
local CHART_DAYS, CHART_Y, CHART_H, BAR_GAP = 30, 130, 46, 2
local GAIN_BAR, LOSS_BAR = { 0.243, 0.29, 0.165 }, { 0.353, 0.184, 0.208 } -- muted accent (#3E4A2A), muted red (#5A2F35)
local CHARACTERS_Y, CHARACTER_H, CHARACTER_GAP = 228, 18, 2
-- The character rows that fit in the Ledger column of the Core's page (10);
-- beyond that the poorest are summed in one row.
local function charactersFor(pageH)
  return math.floor((pageH - 2 * PAD - PAD - CHARACTERS_Y + CHARACTER_GAP) / (CHARACTER_H + CHARACTER_GAP))
end

-- The left column's width (the card and the list) on the Core's page (500);
-- on a wider page listW is wider by `extra`. The x positions below are for
-- the 500 px column; right of the stretching name column they move by `extra`.
local BASE_LIST_W = OmnyForever.PAGE_W - 3 * PAD - LEDGER_W
-- The Session card on top of it (y: px down from the card's top). Both
-- layers fit the same height, so the list below never moves:
--   running   state line 14-22, Rate (GameFontHighlightHuge, about 20 px)
--             30-50, the labels of Time / Haul / Items 58-68 and their
--             values 71-81, the split bar 92-98, its legend 104-116;
--             Pause 12-34 and Stop 40-62 at the right (x 404-484)
--   none      state line, "Ready to farm?" 34-46, the best Rate 54-64 (up to
--             x 348), Start Session 32-58 (x 364-484), Auto-start 102-120:
--             its switches from the left, Auto-stop's minutes at the right
local CARD_H, STRIPE_W, CARD_IN = 128, 3, 16 -- height; the stripe on the left; where the texts start
local CARD_STATE_Y, CARD_RATE_Y, CARD_VALUES_Y, CARD_BAR_Y, CARD_BAR_H = 14, 30, 58, 92, 6
local CARD_BUTTON_W, START_W = 80, 120
local RESET_Y, RESET_H, RESET_VALUE_W = 68, 18, 34 -- the countdown's setting, at the right of both layers (between Stop / Start and the bar)
-- The row of Auto-start on the card without a Session: where its switches
-- start and the room right of each for its label; Auto-stop's minutes stand
-- below the countdown's.
local AUTO_Y = 102
local AUTO_LOOT_X, AUTO_LOOT_W, AUTO_DUNGEON_X, AUTO_DUNGEON_W = 76, 70, 184, 104
-- The saved Sessions: the rest of the left column, below the card, a rule
-- (LIST_TOP - 32) and the heading (LIST_TOP - 22); the header at LIST_TOP,
-- the rows below it (ROWS_TOP).
local LIST_TOP, HEAD_H = PAD + SUB_TABS_H + CARD_H + 42, 18
local ROWS_TOP = LIST_TOP + HEAD_H
local SESSION_H, SPLIT_H, NOTE_H, ITEM_H, GAP = 24, 34, 18, 18, 2
local VIEWS_H, HEAD_ROW_H, LINE_ROW_H = 20, 14, 18 -- the opened Session's view switch, column heads, Place / Loot from rows
-- The columns of a Session row and the header (x in px from the row's left;
-- the list is 500 px wide): the mark 8-18, the zone 22-146 (with the Best
-- tag 22-54 in front of it, the zone 60-146), the date 150-226 ("09.12.25
-- 21:14" is about 68 px), the time 232-280, the Haul 286-366 ("1234g 45s
-- 67c" is about 73 px), the Rate 374-470 with its bar behind it, the x 476-494.
local COLUMNS = {
  zone = { x = 22, width = 124 },
  date = { x = 150, width = 76 },
  time = { right = 280, width = 48 },
  haul = { right = 366, width = 80 },
  rate = { right = 470, width = 96 },
}
local MARK_X, ROW_TEXT_Y, BEST_W = 8, -6, 32
local EVEN_FILL, OPEN_FILL = C.evenRow, C.openRow
local placeText, rowText, tagBox = Style.PlaceText, Style.RowText, Style.TagBox
local BEST_BORDER = { 0.353, 0.29, 0.071 } -- the Best tag's border, a dark gold (#5A4A12)
-- The opened Session's rows: where they start (INDENT), where their money
-- ends (VALUE_INSET from the right, left of the x column); an item row's
-- name 46-276, count 282-316, price source tag ending at 384, value 390-470.
local INDENT, VALUE_INSET = 26, 30
local REPRICE_W, REPRICE_ALL_W = 56, 76 -- the opened Session's Reprice, the heading's Reprice all
local ITEM_NAME_X, ITEM_NAME_W, ITEM_COUNT_RIGHT, ITEM_TAG_RIGHT = 46, 230, 316, 384
local WHEEL_STEP = 2 -- rows one notch of the mouse wheel scrolls
-- The views of the opened Session (the switch below its split bar).
local VIEWS = { { key = "items", label = "Items" }, { key = "places", label = "Places" }, { key = "loot", label = "Loot from" } }
local VIEW_W = 70
-- The columns of a Place row and of a Loot from row (x: left edge of a
-- left text; right: right edge of a right one; in the 500 px list).
local PLACE_COLS = {
  { key = "name", x = 26, width = 168, head = "Place" },
  { key = "time", right = 250, width = 50, head = "Time" },
  { key = "pct", right = 330, width = 30, head = "Share" },
  { key = "haul", right = 400, width = 66, head = "Haul" },
  { key = "rate", right = 470, width = 66, head = "Rate / h" },
}
local SHARE_X, SHARE_W = 258, 40 -- the Place's share bar, left of its percent
local LOOT_COLS = {
  { key = "name", x = 80, width = 132, head = "From" },
  { key = "looted", right = 254, width = 40, head = "Looted" },
  { key = "each", right = 336, width = 78, head = "Each" },
  { key = "haul", right = 420, width = 78, head = "Haul" },
  { key = "pct", right = 470, width = 44, head = "%" },
}
local KIND_W = 50 -- the kind of a Loot from row, at INDENT (only with more than one kind in the list)
local LOOT_NAME_END = 212 -- the right edge of the From column
-- The kinds of Sources as the tab names them, and their tag colours.
local KIND_TAGS = {
  mob = { text = "Kill", color = { 0.93, 0.47, 0.42 } },
  gather = { text = "Skinned", color = Style.COLOR.accent },
  object = { text = "Node", color = Style.COLOR.auction },
  container = { text = "Opened", color = Style.COLOR.vendor },
  fishing = { text = "Fishing", color = Style.COLOR.auction },
  hidden = { text = "Instance", color = Style.COLOR.dim },
  share = { text = "Group", color = Style.COLOR.money },
  roll = { text = "Roll", color = { 0.64, 0.53, 0.93 } },
  other = { text = "Other", color = Style.COLOR.faint },
}

-- The layout for the page's size (Tab.Resize): the left column's width and
-- what it has more than 500 px, the list's height, the character rows.
local listW, extra = BASE_LIST_W, 0
local listH = OmnyForever.PAGE_H - ROWS_TOP - PAD
local maxCharacters = charactersFor(OmnyForever.PAGE_H)

local subTab = "farming" -- the sub-tab shown (this load)
local views, subTabButtons, subTabRule = {}, {}, nil -- per sub-tab its frame (over the page) and its button
local page, card, savedText, repriceAll, savedRule, savedHead, scroll
local listEmptyText, content, confirmPopup
local headers = {} -- the sortable header labels (buttons) by what they sort by
local view = {} -- per refresh: the best saved Session and its Rate, this year
local opened -- the saved Session shown with the parts of its Haul and its items, nil when none
local openedView = "items" -- which view of it shows: "items", "places" or "loot" (kept for this load)
local offset, maxOffset = 0, 0 -- rows scrolled away at the top; how many can be, so that the last one is fully shown
local ledgerPanel, countText, totalText, emptyText
local series, seriesButtons = SERIES[1], {}
local SPANS = {} -- the days of CHANGES
for i, change in ipairs(CHANGES) do SPANS[i] = change.days end
local changeTexts, characterRows, bars = {}, {}, {}

local function money(copper)
  return Style.Coins(ns.Format.Money(copper))
end

-- "Felwood": where a Session started.
local function zoneOf(s)
  return type(s.zone) == "string" and s.zone or "Unknown zone"
end

-- Session -----------------------------------------------------------------------

-- The card on top of the left column. Running or paused: a state line, the
-- Rate big, Time / Haul / Items, the split bar with its legend, Pause /
-- Resume and Stop on the right. No Session: "Ready to farm?", the best Rate
-- of the saved Sessions, a filled Start Session button and the row of Auto-start.
-- Both are drawn on a layer of their own (`live`, `idle`) of which one shows.
-- While running the stripe, the square and the state line are accent;
-- paused or without a Session the stripe is grey, the others dim.
local function refreshSession()
  local s = ns.App.Session()
  local running = s ~= nil and s.state == "running"
  card.delay.value:SetText(ns.App.ResetDelay() .. " s")
  local color, stripe = running and C.accent or C.dim, running and C.accent or C.track
  card.stripe:SetVertexColor(stripe[1], stripe[2], stripe[3], 1)
  card.dot:SetVertexColor(color[1], color[2], color[3], 1)
  card.state:SetTextColor(color[1], color[2], color[3])
  card.live:SetShown(s ~= nil)
  card.idle:SetShown(s == nil)
  if not s then
    card.state:SetText("NO SESSION")
    card.auto:SetOn(ns.App.Auto())
    card.autoDungeon:SetOn(ns.App.AutoDungeon())
    local minutes = ns.App.AutoIdle()
    card.idleStop.value:SetText(minutes .. (minutes < 100 and " min" or " m"))
    local best, rate = ns.App.Best()
    card.best:SetShown(best ~= nil)
    if best then
      card.best:SetText("Best Rate so far: " .. money(rate) .. " / h in " .. zoneOf(best))
    end
    return
  end
  local now = ns.Game.Now()
  card.state:SetText("SESSION " .. (running and (type(s.awayAt) == "number" and "AWAY" or "RUNNING") or "PAUSED") .. (s.auto and " \194\183 AUTO" or "")
    .. (type(s.zone) == "string" and (" \194\183 " .. s.zone) or ""))
  card.rate:SetText(money(ns.Session.Rate(s, now)))
  card.time:SetText(ns.Format.Duration(ns.Session.RunningTime(s, now)))
  card.haul:SetText(money(ns.Session.Haul(s)))
  card.items:SetText(tostring(ns.Session.ItemCount(s)))
  card.split:SetSplit(ns.Session.Split(s))
  card.pause.label:SetText(running and "Pause" or "Resume")
end

-- A small label (dim, upper case) with its value below it, at x of the live layer.
local function cardValue(label, x)
  local name = Style.Text(card.live, "GameFontHighlightSmall", C.dim)
  name:SetPoint("TOPLEFT", x, -CARD_VALUES_Y)
  name:SetText(label)
  local value = Style.Text(card.live, "GameFontHighlightSmall", C.text)
  value:SetPoint("TOPLEFT", x, -CARD_VALUES_Y - 13)
  return value
end

-- A number set at the right of the card, on `parent` at `y`: `title`, -, the
-- value, +. onStep(-1 or 1) is a click, `lines` the tooltip of both buttons.
local function buildStepper(parent, y, title, lines, onStep)
  local set = {}
  local function step(label, direction)
    local b = Style.Button(parent, label, RESET_H, RESET_H, function() onStep(direction) end)
    b:SetScript("OnEnter", function(self) ns.Game.ShowTextTooltip(self, title, lines) end)
    b:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
    return b
  end
  set.more = step("+", 1)
  set.more:SetPoint("TOPRIGHT", -CARD_IN, -y)
  set.less = step("-", -1)
  set.less:SetPoint("RIGHT", set.more, "LEFT", -RESET_VALUE_W, 0)
  set.value = Style.Text(parent, "GameFontHighlightSmall", C.text)
  set.value:SetPoint("LEFT", set.less, "RIGHT", 0, 0)
  set.value:SetWidth(RESET_VALUE_W)
  set.value:SetJustifyH("CENTER")
  set.label = Style.Text(parent, "GameFontHighlightSmall", C.dim)
  set.label:SetPoint("RIGHT", set.less, "LEFT", -6, 0)
  set.label:SetText(title)
  return set
end

-- One of Auto-start's switches in its row, at `x` with `labelW` px for its
-- label; `lines()` gives its tooltip.
local function buildAutoSwitch(parent, x, labelW, label, title, lines, onChange)
  local switch = Style.Switch(parent, label, onChange)
  switch:SetPoint("TOPLEFT", x, -AUTO_Y - 1)
  switch:SetHitRectInsets(0, -labelW, -3, -3) -- the label is clickable, not the next switch's place
  switch:SetScript("OnEnter", function(self) ns.Game.ShowTextTooltip(self, title, lines()) end)
  switch:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  return switch
end

-- The row of Auto-start (off unless turned on): when a Session starts by
-- itself, and after how many minutes without loot it stops.
local function buildAuto(idle)
  local label = Style.Text(idle, "GameFontHighlightSmall", C.dim)
  label:SetPoint("LEFT", idle, "TOPLEFT", CARD_IN, -AUTO_Y - 9) -- on the switches' middle
  label:SetText("Auto-start")
  card.auto = buildAutoSwitch(idle, AUTO_LOOT_X, AUTO_LOOT_W, "At first loot", "Auto-start at first loot", function()
    return { "With no Session, your first loot starts one by itself.",
      string.format("It stops and is saved after %d minutes without loot, its time ending at the last loot.", ns.App.AutoIdle()),
      "Sessions you start stay until you stop them." }
  end, function(on) ns.App.SetAuto(on) end)
  card.autoDungeon = buildAutoSwitch(idle, AUTO_DUNGEON_X, AUTO_DUNGEON_W, "On dungeon entry", "Auto-start on dungeon entry", function()
    return { "With no Session, entering a dungeon starts one by itself, alone or in a group.",
      "It goes on through deaths, resets and the way back in: one Session for the whole farm.",
      string.format("It never stops in the dungeon. Outside it stops after %d minutes without loot, its time ending when you left.", ns.App.AutoIdle()),
      "Stop it in the dungeon and it stays stopped until you enter again. Not for raids and battlegrounds." }
  end, function(on) ns.App.SetAutoDungeon(on) end)
  card.idleStop = buildStepper(idle, AUTO_Y, "Auto-stop after", {
    "How long a Session that started by itself goes on without loot before it stops and is saved, 1 to 120 min (/gd auto <minutes>).",
    "Sessions you start never stop by themselves." }, function(direction) ns.App.StepAutoIdle(direction) end)
  page.auto, page.autoDungeon = card.auto, card.autoDungeon
end

local function buildSession()
  card = CreateFrame("Frame", nil, views.farming)
  card:SetPoint("TOPLEFT", PAD, -PAD - SUB_TABS_H)
  card:SetSize(listW, CARD_H)
  Style.Fill(card, C.bg)
  Style.Border(card, C.line)
  card.stripe = Style.Rect(card, C.track)
  card.stripe:SetPoint("TOPLEFT")
  card.stripe:SetPoint("BOTTOMLEFT")
  card.stripe:SetWidth(STRIPE_W)
  page.card = card
  card.dot = Style.Rect(card, C.dim, "OVERLAY")
  card.dot:SetSize(8, 8)
  card.dot:SetPoint("TOPLEFT", CARD_IN, -CARD_STATE_Y)
  card.state = Style.Text(card, "GameFontHighlightSmall", C.dim)
  card.state:SetPoint("LEFT", card.dot, "RIGHT", 6, 0)
  card.state:SetJustifyH("LEFT")
  card.state:SetWordWrap(false)
  -- The countdown of the Dungeon Reset, in both layers. The switch itself is in the Session window.
  card.delay = buildStepper(card, RESET_Y, "Auto reset instance after", {
    "How long the Session window counts down once you left a dungeon, 0 to 60 s (/gd reset <seconds>).",
    "Switch it on or off in the Session window while you are in a dungeon." }, function(direction) ns.App.StepResetDelay(direction) end)

  -- Running or paused.
  local live = CreateFrame("Frame", nil, card)
  live:SetAllPoints()
  card.live = live
  card.rate = Style.Text(live, Style.Font("GameFontHighlightHuge", "GameFontHighlightLarge"), C.text)
  card.rate:SetPoint("TOPLEFT", CARD_IN, -CARD_RATE_Y)
  local perHour = Style.Text(live, "GameFontHighlight", C.dim)
  perHour:SetPoint("BOTTOMLEFT", card.rate, "BOTTOMRIGHT", 6, 1)
  perHour:SetText("/ h")
  card.time = cardValue("TIME", CARD_IN)
  card.haul = cardValue("HAUL", CARD_IN + 80)
  card.items = cardValue("ITEMS", CARD_IN + 210)
  card.split = ns.SplitBar.New(live, listW - 2 * CARD_IN, CARD_BAR_H, true)
  card.split:SetPoint("TOPLEFT", CARD_IN, -CARD_BAR_Y)
  card.pause = Style.Button(live, "Pause", CARD_BUTTON_W, 22, function() ns.App.TogglePause() end)
  card.pause:SetPoint("TOPRIGHT", -CARD_IN, -CARD_STATE_Y + 2)
  card.stop = Style.Button(live, "Stop", CARD_BUTTON_W, 22, function() ns.App.Stop() end)
  card.stop:SetPoint("TOPRIGHT", -CARD_IN, -CARD_STATE_Y - 26)

  -- No Session.
  local idle = CreateFrame("Frame", nil, card)
  idle:SetAllPoints()
  card.idle = idle
  local ready = Style.Text(idle, "GameFontHighlight", C.text)
  ready:SetPoint("TOPLEFT", CARD_IN, -CARD_RATE_Y - 4)
  ready:SetText("Ready to farm?")
  card.best = Style.Text(idle, "GameFontHighlightSmall", C.dim)
  card.best:SetPoint("TOPLEFT", CARD_IN, -CARD_RATE_Y - 24)
  card.best:SetJustifyH("LEFT")
  card.best:SetWordWrap(false)
  card.start = Style.PrimaryButton(idle, "Start Session", START_W, 26, function() ns.App.Start() end)
  card.start:SetPoint("TOPRIGHT", -CARD_IN, -CARD_RATE_Y - 2)
  page.start = card.start
  buildAuto(idle)
end

-- The card's widths for the column's width: the state line up to the
-- buttons, the best Rate left of Start Session, the split bar.
local function layoutSession()
  card:SetWidth(listW)
  card.state:SetWidth(listW - 2 * CARD_IN - CARD_BUTTON_W - 14 - 16)
  card.best:SetWidth(listW - 2 * CARD_IN - START_W - 16)
  card.split:SetBarWidth(listW - 2 * CARD_IN)
end

-- Saved Sessions ----------------------------------------------------------------

-- "Omny Bonk, 2026-12-09 21:14, Time 32:00": how a saved Session is described below its zone.
local function detailOf(s)
  return string.format("%s, %s, Time %s", type(s.character) == "string" and s.character or "?",
    ns.Game.DateText(s.startedAt or s.stoppedAt) or "no date", ns.Format.Duration(ns.Session.RunningTime(s, ns.Game.Now())))
end

-- The popup over the page (as NeedyGreedy's Clear History): a dim layer that
-- swallows clicks and a box with the question, a note, the action (Delete or
-- Reprice) and Cancel. confirmPopup.onOk is what the action does.
local function buildConfirmPopup()
  confirmPopup = CreateFrame("Frame", nil, page)
  confirmPopup:SetAllPoints()
  confirmPopup:SetFrameLevel((page:GetFrameLevel() or 0) + 20) -- above the list and its rows
  confirmPopup:EnableMouse(true)
  confirmPopup:EnableMouseWheel(true) -- the list below does not scroll meanwhile
  confirmPopup:SetScript("OnMouseWheel", function() end)
  Style.Fill(confirmPopup, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, confirmPopup)
  box:SetSize(340, 124) -- room for a note of two lines
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  confirmPopup.question = Style.Text(box, "GameFontNormal", C.text)
  confirmPopup.question:SetPoint("TOP", 0, -20)
  confirmPopup.note = Style.Text(box, "GameFontDisableSmall", C.dim)
  confirmPopup.note:SetPoint("TOP", confirmPopup.question, "BOTTOM", 0, -8)
  confirmPopup.note:SetWidth(320)
  confirmPopup.ok = Style.Button(box, "Delete", 130, 24, function()
    local onOk = confirmPopup.onOk
    confirmPopup.onOk = nil
    confirmPopup:Hide()
    if onOk then onOk() end
  end)
  confirmPopup.ok:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 16)
  confirmPopup.cancel = Style.Button(box, "Cancel", 130, 24, function()
    confirmPopup.onOk = nil
    confirmPopup:Hide()
  end)
  confirmPopup.cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 4, 16)
  confirmPopup:Hide()
  page.confirm = confirmPopup
end

-- Shows the popup: `question`, `note` below it, the action button `ok`
-- doing `onOk`.
local function ask(question, note, ok, onOk)
  confirmPopup.question:SetText(question)
  confirmPopup.note:SetText(note)
  confirmPopup.ok.label:SetText(ok)
  confirmPopup.onOk = onOk
  confirmPopup:Show()
end

local function askDelete(s)
  ask("Delete this saved Session?", string.format("%s: %s, Haul %s", zoneOf(s), detailOf(s), money(ns.Session.Haul(s))),
    "Delete", function() ns.App.Delete(s) end)
end

-- "Reprice all" in the heading: every saved Session's items valued again at
-- today's prices; their old values are gone afterwards, so it asks first.
local function askRepriceAll()
  local count = #ns.App.Saved()
  ask("Reprice all saved Sessions?", string.format(
    "%d Session%s, Haul %s. Every item is valued again at today's Auctionator and vendor prices; the old values are replaced.",
    count, count == 1 and "" or "s", money(ns.App.TotalHaul())), "Reprice", function() ns.App.Reprice() end)
end

-- One notch of the mouse wheel over the list or one of its rows.
local function onWheel(_, delta)
  offset = offset + (delta > 0 and -WHEEL_STEP or WHEEL_STEP) -- kept inside the list by refreshSaved
  ns.Game.HideTooltip() -- another row is under the mouse now
  Tab.Refresh()
end

-- A frame of the list (a "Button" or a "Frame") of the given height,
-- scrolling the list with the wheel.
local function listRow(frameType, height)
  local row = CreateFrame(frameType, nil, content)
  row:SetSize(listW, height)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", onWheel)
  return row
end

-- "Repriced 2026-12-15 23:30" when the Session's items were valued again, else nil.
local function repricedOf(s)
  local when = ns.Game.DateText(s.repricedAt)
  return when and ("Repriced " .. when)
end

-- What the mouse over a saved Session's row shows: its zone, character,
-- start, running time, Haul and Rate, and when it was repriced.
local function showSessionTooltip(row)
  local s = row.entry.session
  local now = ns.Game.Now()
  ns.Game.ShowTextTooltip(row, zoneOf(s), {
    type(s.character) == "string" and s.character or "?",
    "Started " .. (ns.Game.DateText(s.startedAt or s.stoppedAt) or "no date"),
    "Time " .. ns.Format.Duration(ns.Session.RunningTime(s, now)),
    "Haul " .. money(ns.Session.Haul(s)),
    "Rate " .. money(ns.Session.Rate(s, now)) .. " / h",
    repricedOf(s),
  })
end

-- The row of a saved Session, one line in the columns of the header: +/-,
-- the Best tag (the best one only), zone, date, running time, Haul, Rate
-- with its bar, the x. A click opens or closes it, its x deletes it, the
-- mouse over it shows the tooltip.
local function newSessionRow()
  local row = listRow("Button", SESSION_H)
  row.fill = Style.Fill(row, C.bg)
  Style.Highlight(row, 0.08)
  row.stripe = Style.Rect(row, C.accent)
  row.stripe:SetPoint("TOPLEFT")
  row.stripe:SetPoint("BOTTOMLEFT")
  row.stripe:SetWidth(2)
  row.rateBar = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.15 })
  row.rateBar:SetHeight(SESSION_H - 10)
  row.mark = rowText(row, C.dim, "LEFT", MARK_X, ROW_TEXT_Y, 10)
  row.best = tagBox(row, BEST_W, 14)
  row.best:SetPoint("LEFT", COLUMNS.zone.x, 0)
  row.best.text:SetText("Best")
  row.best.text:SetTextColor(C.money[1], C.money[2], C.money[3])
  row.best.border(BEST_BORDER[1], BEST_BORDER[2], BEST_BORDER[3])
  row.zone = rowText(row, C.text, "LEFT", COLUMNS.zone.x, ROW_TEXT_Y, COLUMNS.zone.width)
  row.date = rowText(row, C.dim, "LEFT", 0, ROW_TEXT_Y, COLUMNS.date.width)
  row.time = rowText(row, C.dim, "RIGHT", 0, ROW_TEXT_Y, COLUMNS.time.width)
  row.haul = rowText(row, C.text, "RIGHT", 0, ROW_TEXT_Y, COLUMNS.haul.width)
  row.rate = rowText(row, C.text, "RIGHT", 0, ROW_TEXT_Y, COLUMNS.rate.width - 4)
  row:SetScript("OnClick", function(self)
    -- The clicked row stays where it is on the page, whatever opens or
    -- closes above it (only this Session is open afterwards, or none).
    local place = self.entry.index - offset
    opened = opened ~= self.entry.session and self.entry.session or nil
    offset = self.entry.number - place
    Tab.Refresh()
  end)
  row:SetScript("OnEnter", showSessionTooltip)
  row:SetScript("OnLeave", ns.Game.HideTooltip)
  row.delete = Style.Button(row, "x", 18, 18, function() askDelete(row.entry.session) end)
  row.delete:SetPoint("RIGHT", -6, 0)
  return row
end

-- The columns right of the zone, moved by `extra`.
local function layoutSessionRow(row)
  row:SetWidth(listW)
  row.rateBar:ClearAllPoints()
  row.rateBar:SetPoint("TOPLEFT", COLUMNS.rate.right - COLUMNS.rate.width + extra, -5)
  placeText(row, row.date, "LEFT", COLUMNS.date.x + extra, ROW_TEXT_Y, COLUMNS.date.width)
  placeText(row, row.time, "RIGHT", COLUMNS.time.right + extra, ROW_TEXT_Y, COLUMNS.time.width)
  placeText(row, row.haul, "RIGHT", COLUMNS.haul.right + extra, ROW_TEXT_Y, COLUMNS.haul.width)
  placeText(row, row.rate, "RIGHT", COLUMNS.rate.right - 2 + extra, ROW_TEXT_Y, COLUMNS.rate.width - 4)
end

local function fillSession(row, entry)
  local s, isOpen = entry.session, entry.session == opened
  local now = ns.Game.Now()
  row.entry = entry
  -- Even rows slightly lighter; the opened one tinted, with the accent stripe.
  local fill = isOpen and OPEN_FILL or entry.number % 2 == 0 and EVEN_FILL or C.bg
  row.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1)
  row.stripe:SetShown(isOpen)
  row.mark:SetText(isOpen and "-" or "+")
  -- The best one: the Best tag in front of its zone.
  local isBest = s == view.best
  row.best:SetShown(isBest)
  local zoneX = isBest and COLUMNS.zone.x + BEST_W + 6 or COLUMNS.zone.x
  row.zone:ClearAllPoints()
  row.zone:SetPoint("TOPLEFT", zoneX, ROW_TEXT_Y)
  row.zone:SetWidth(COLUMNS.zone.x + COLUMNS.zone.width + extra - zoneX)
  row.zone:SetText(zoneOf(s))
  local color = isOpen and C.accent or C.text
  row.zone:SetTextColor(color[1], color[2], color[3])
  row.date:SetText(ns.Format.ShortDate(ns.Game.DateParts(s.startedAt or s.stoppedAt), view.year) or "no date")
  row.time:SetText(ns.Format.Duration(ns.Session.RunningTime(s, now)))
  row.haul:SetText(money(ns.Session.Haul(s)))
  local rate = ns.Session.Rate(s, now)
  row.rate:SetText(money(rate))
  -- The Rate's bar: as wide as its share of the best Rate (at least 1 px).
  local width = view.bestRate and rate > 0 and math.max(1, math.floor(COLUMNS.rate.width * math.min(1, rate / view.bestRate) + 0.5)) or 0
  row.rateBar:SetShown(width > 0)
  if width > 0 then row.rateBar:SetWidth(width) end
  row.rateWidth = width
end

-- The parts of the opened Session's Haul: the split bar with its legend,
-- and on the legend's line at the right Reprice (its items valued again at
-- today's prices; the mouse over it says so and when it was last done).
local function newSplitRow()
  local row = listRow("Frame", SPLIT_H)
  row.haulSplit = ns.SplitBar.New(row, listW - INDENT - VALUE_INSET, 6, true)
  row.haulSplit:SetPoint("TOPLEFT", INDENT, -6)
  row.reprice = Style.Button(row, "Reprice", REPRICE_W, 16, function() ns.App.Reprice(row.session) end)
  row.reprice:SetScript("OnEnter", function(self)
    ns.Game.ShowTextTooltip(self, "Reprice", { "Value this Session's items again at today's Auctionator and vendor prices.",
      repricedOf(row.session) })
  end)
  row.reprice:SetScript("OnLeave", ns.Game.HideTooltip)
  return row
end

local function layoutSplitRow(row)
  row:SetWidth(listW)
  row.haulSplit:SetBarWidth(listW - INDENT - VALUE_INSET)
  row.reprice:ClearAllPoints()
  row.reprice:SetPoint("TOPRIGHT", row, "TOPLEFT", listW - VALUE_INSET, -16)
end

local function fillSplit(row, entry)
  row.session = entry.session
  row.haulSplit:SetSplit(entry.split)
end

-- A line of text below the opened Session ("No items looted.").
local function newNoteRow()
  local row = listRow("Frame", NOTE_H)
  row.note = rowText(row, C.dim, "LEFT", INDENT, -3, listW - INDENT - VALUE_INSET)
  return row
end

local function layoutNoteRow(row)
  row:SetWidth(listW)
  row.note:SetWidth(listW - INDENT - VALUE_INSET)
end

local function fillNote(row, entry)
  row.note:SetText(entry.text)
end

-- One looted item of the opened Session: icon, name (in its quality colour,
-- from the link), count, price source as a tag, Item Value.
local function newItemRow()
  local row = listRow("Frame", ITEM_H)
  row.icon = Style.Icon(row, 14)
  row.icon:SetPoint("LEFT", INDENT, 0)
  row.name = rowText(row, C.text, "LEFT", ITEM_NAME_X, -3, ITEM_NAME_W)
  row.count = rowText(row, C.dim, "RIGHT", ITEM_COUNT_RIGHT, -3, 34)
  row.source = Style.SourceTag(row)
  row.value = rowText(row, C.text, "RIGHT", listW - VALUE_INSET, -3, 80)
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  row:SetScript("OnLeave", ns.Game.HideTooltip)
  return row
end

-- The name gets `extra`; count, tag and value move by it.
local function layoutItemRow(row)
  row:SetWidth(listW)
  row.name:SetWidth(ITEM_NAME_W + extra)
  placeText(row, row.count, "RIGHT", ITEM_COUNT_RIGHT + extra, -3, 34)
  row.source:ClearAllPoints()
  row.source:SetPoint("RIGHT", row, "LEFT", ITEM_TAG_RIGHT + extra, 0)
  placeText(row, row.value, "RIGHT", listW - VALUE_INSET, -3, 80)
end

local function fillItem(row, entry)
  local item = entry.item
  row.link = item.link
  row.icon.icon:SetTexture(ns.Game.ItemIcon(item.id))
  row.name:SetText(type(item.link) == "string" and item.link or ("item " .. tostring(item.id)))
  row.count:SetText("x" .. item.count)
  -- An item the client did not know when it was looted has no value yet: "?".
  row.source:SetSource(item.source)
  row.value:SetText(item.value and money(item.value) or "?")
  local color = item.value and C.text or C.faint
  -- A Used up item counts 0: its Item Value (`was`), faint, says what it was worth.
  if ns.Session.USED[item.source] then
    row.value:SetText(item.was and money(item.was) or "-")
    color = C.faint
  end
  row.value:SetTextColor(color[1], color[2], color[3])
end

-- The view switch of the opened Session: Items, Places, Loot from (with
-- how many rows each has); the shown one in accent.
local function newViewsRow()
  local row = listRow("Frame", VIEWS_H)
  row.views = {}
  for i, v in ipairs(VIEWS) do
    local b = Style.ViewButton(row, v.label, VIEW_W, 18)
    b:SetScript("OnClick", function()
      openedView = v.key
      Tab.Refresh()
    end)
    b:SetPoint("TOPLEFT", INDENT + (i - 1) * (VIEW_W + 4), -2)
    row.views[v.key] = b
  end
  return row
end

local function layoutWidth(row) row:SetWidth(listW) end

local function fillViews(row, entry)
  for _, v in ipairs(VIEWS) do
    local b, n = row.views[v.key], entry.counts[v.key]
    b.label:SetText(v.label .. (n and (" " .. n) or ""))
    b:SetActive(v.key == openedView)
  end
end

-- A row of texts in the columns `cols` (PLACE_COLS, LOOT_COLS): row.texts[key].
local function columnsRow(height, cols, color)
  local row = listRow("Frame", height)
  row.texts = {}
  for _, col in ipairs(cols) do
    row.texts[col.key] = rowText(row, color, col.x and "LEFT" or "RIGHT", col.x or col.right, -3, col.width)
  end
  return row
end

-- The first column (the name) gets `extra`, the others move by it.
local function layoutColumns(row, cols)
  row:SetWidth(listW)
  for i, col in ipairs(cols) do
    if i == 1 then
      placeText(row, row.texts[col.key], "LEFT", col.x, -3, col.width + extra)
    else
      placeText(row, row.texts[col.key], col.x and "LEFT" or "RIGHT", (col.x or col.right) + extra, -3, col.width)
    end
  end
end

-- The column heads of the Places or the Loot from view.
local function newHeadRow()
  local row = listRow("Frame", HEAD_ROW_H)
  row.place = columnsRow(HEAD_ROW_H, PLACE_COLS, C.faint)
  row.place:SetParent(row); row.place:SetAllPoints()
  row.loot = columnsRow(HEAD_ROW_H, LOOT_COLS, C.faint)
  row.loot:SetParent(row); row.loot:SetAllPoints()
  row.kind = rowText(row.loot, C.faint, "LEFT", INDENT, -3, KIND_W)
  row.kind:SetText("Kind")
  for _, col in ipairs(PLACE_COLS) do row.place.texts[col.key]:SetText(col.head) end
  for _, col in ipairs(LOOT_COLS) do row.loot.texts[col.key]:SetText(col.head) end
  return row
end

local function layoutHeadRow(row)
  row:SetWidth(listW)
  layoutColumns(row.place, PLACE_COLS)
  layoutColumns(row.loot, LOOT_COLS)
end

-- The From column starts behind the kind, or at INDENT when the list has one kind only.
local function placeLootName(text, showKind)
  local x = showKind and LOOT_COLS[1].x or INDENT
  text:ClearAllPoints()
  text:SetPoint("TOPLEFT", x, -3)
  text:SetWidth(LOOT_NAME_END + extra - x)
end

local function fillHead(row, entry)
  row.place:SetShown(entry.of == "place")
  row.loot:SetShown(entry.of == "loot")
  if entry.of == "loot" then
    row.kind:SetShown(entry.showKind)
    placeLootName(row.loot.texts.name, entry.showKind)
  end
end

local function percent(share)
  if not share then return "" end
  if share > 0 and share < 0.005 then return "<1%" end
  return math.floor(share * 100 + 0.5) .. "%"
end

-- One Place of the opened Session: its subzone (or zone), time, share of
-- the Haul (a bar and the percent), Haul and Rate; "On the way" faint.
local function newPlaceRow()
  local row = columnsRow(LINE_ROW_H, PLACE_COLS, C.text)
  row.placeName = true
  row.bar = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.5 })
  row.bar:SetHeight(6)
  return row
end

local function layoutPlaceRow(row)
  layoutColumns(row, PLACE_COLS)
  row.bar:ClearAllPoints()
  row.bar:SetPoint("LEFT", SHARE_X + extra, 0)
end

local function fillPlace(row, entry)
  local p, t = entry.place, row.texts
  local faint = entry.onTheWay
  t.name:SetText(faint and string.format("On the way (%d place%s)", p.places, p.places == 1 and "" or "s")
    or (p.subzone or p.zone or "?"))
  t.time:SetText(ns.Format.Duration(p.seconds))
  t.pct:SetText(percent(p.share))
  t.haul:SetText(money(p.haul) .. (p.unvalued and " ?" or ""))
  t.rate:SetText(p.rate and money(p.rate) or "")
  local color = faint and C.faint or C.text
  for _, key in ipairs({ "name", "haul" }) do t[key]:SetTextColor(color[1], color[2], color[3]) end
  local w = p.share and math.floor(SHARE_W * math.min(1, p.share) + 0.5) or 0
  row.bar:SetShown(w > 0)
  if w > 0 then row.bar:SetWidth(w) end
end

-- One Source of the opened Session: its kind in its colour (only when the
-- list has more than one kind), its name (a group tag behind it when some
-- was looted in a group), how many were looted, the value of one, its Haul
-- and share.
local function newLootRow()
  local row = columnsRow(LINE_ROW_H, LOOT_COLS, C.text)
  row.lootKind = true
  row.kind = rowText(row, C.text, "LEFT", INDENT, -3, KIND_W)
  return row
end

local function layoutLootRow(row) layoutColumns(row, LOOT_COLS) end

local function fillLoot(row, entry)
  local r, t = entry.loot, row.texts
  local tag = KIND_TAGS[r.kind] or KIND_TAGS.other
  row.kind:SetShown(entry.showKind)
  row.kind:SetText(tag.text)
  row.kind:SetTextColor(tag.color[1], tag.color[2], tag.color[3])
  placeLootName(t.name, entry.showKind)
  t.name:SetText(ns.Breakdown.Label(r) .. (r.group and " |cff5c6471\194\183 group|r" or ""))
  t.looted:SetText(r.looted > 0 and tostring(r.looted) or "")
  t.each:SetText(r.each and money(r.each) or "")
  t.haul:SetText(money(r.value) .. (r.unvalued and " ?" or ""))
  t.pct:SetText(percent(r.share))
end

-- The kinds of entries of the list: a row's height, how one is made, laid
-- out for the column's width and filled, and the rows made so far (reused).
local KINDS = {
  views = { height = VIEWS_H, new = newViewsRow, layout = layoutWidth, fill = fillViews, rows = {} },
  head = { height = HEAD_ROW_H, new = newHeadRow, layout = layoutHeadRow, fill = fillHead, rows = {} },
  place = { height = LINE_ROW_H, new = newPlaceRow, layout = layoutPlaceRow, fill = fillPlace, rows = {} },
  loot = { height = LINE_ROW_H, new = newLootRow, layout = layoutLootRow, fill = fillLoot, rows = {} },
  session = { height = SESSION_H, new = newSessionRow, layout = layoutSessionRow, fill = fillSession, rows = {} },
  split = { height = SPLIT_H, new = newSplitRow, layout = layoutSplitRow, fill = fillSplit, rows = {} },
  note = { height = NOTE_H, new = newNoteRow, layout = layoutNoteRow, fill = fillNote, rows = {} },
  item = { height = ITEM_H, new = newItemRow, layout = layoutItemRow, fill = fillItem, rows = {} },
}

-- The list as it is shown, top first, in the order of the header: per saved
-- Session its entry (`number`: the how-manieth Session, `index`: the
-- how-manieth entry) and, for the opened one, the split bar of its Haul and
-- its items. Second result: how many are saved.
local function listEntries()
  local list, saved, found = {}, ns.App.Sorted(), false
  for number, s in ipairs(saved) do
    list[#list + 1] = { kind = "session", session = s, number = number, index = #list + 1 }
    if s == opened then
      found = true
      list[#list + 1] = { kind = "split", split = ns.Session.Split(s), session = s }
      local items = ns.Session.ItemRows(s)
      local recorded = ns.Breakdown.Recorded(s)
      local places = recorded and ns.Breakdown.Places(s, ns.Game.Now()) or { rows = {} }
      local loot = recorded and ns.Breakdown.LootFrom(s, ns.App.NameOf) or {}
      list[#list + 1] = { kind = "views", counts = { items = #items,
        places = recorded and (#places.rows + (places.onTheWay and 1 or 0)) or nil, loot = recorded and #loot or nil } }
      if openedView == "places" or openedView == "loot" then
        if not recorded then
          list[#list + 1] = { kind = "note", text = "Places and Loot from are recorded from GoldDigger 0.14.0 on." }
        elseif openedView == "places" then
          if places.best then
            list[#list + 1] = { kind = "note", text = "Best: " .. (places.best.subzone or places.best.zone or "?") .. " at "
              .. money(places.best.rate) .. " / h" }
          end
          list[#list + 1] = { kind = "head", of = "place" }
          for _, p in ipairs(places.rows) do list[#list + 1] = { kind = "place", place = p } end
          if places.onTheWay then list[#list + 1] = { kind = "place", place = places.onTheWay, onTheWay = true } end
        elseif #loot == 0 then
          list[#list + 1] = { kind = "note", text = "No loot from a known Source." }
        else
          local showKind = ns.Breakdown.Kinds(loot) > 1
          list[#list + 1] = { kind = "head", of = "loot", showKind = showKind }
          for _, r in ipairs(loot) do list[#list + 1] = { kind = "loot", loot = r, showKind = showKind } end
        end
      else
        for _, item in ipairs(items) do list[#list + 1] = { kind = "item", item = item } end
        if #items == 0 then list[#list + 1] = { kind = "note", text = "No items looted." } end
      end
    end
  end
  if not found then opened = nil end -- deleted meanwhile
  return list, #saved
end

-- How many entries can be scrolled away at the top so that the rest just
-- fits the list: 0 when all fit.
local function lastOffset(list)
  local y = -GAP
  for i = #list, 1, -1 do
    y = y + KINDS[list[i].kind].height + GAP
    if y > listH then return i end
  end
  return 0
end

-- Fills the list from entry offset + 1 on, down to its bottom.
local function render(list)
  local y, used = 0, {}
  for i = offset + 1, #list do
    if y >= listH then break end
    local entry = list[i]
    local kind = KINDS[entry.kind]
    local n = (used[kind] or 0) + 1
    used[kind] = n
    kind.rows[n] = kind.rows[n] or kind.new()
    local row = kind.rows[n]
    if row.layoutW ~= listW then -- new, or made for another width
      kind.layout(row)
      row.layoutW = listW
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -y)
    kind.fill(row, entry)
    row:Show()
    y = y + kind.height + GAP
  end
  for _, kind in pairs(KINDS) do
    for i = (used[kind] or 0) + 1, #kind.rows do kind.rows[i]:Hide() end
  end
end

-- The header: the sortable columns' labels, the active one accent with "v"
-- (the highest first) or "^" (turned round) behind it.
local function refreshHeader()
  local by, reversed = ns.App.Sort()
  for key, header in pairs(headers) do
    local active = key == by
    header.label:SetText(header.text .. (active and (reversed and " ^" or " v") or ""))
    local color = active and C.accent or C.faint
    header.label:SetTextColor(color[1], color[2], color[3])
  end
end

local function refreshSaved()
  refreshHeader()
  local best, bestRate = ns.App.Best()
  view.best, view.bestRate, view.year = best, bestRate, ns.Game.Today()
  local list, count = listEntries()
  maxOffset = lastOffset(list)
  offset = math.max(0, math.min(offset, maxOffset))
  render(list)
  listEmptyText:SetShown(count == 0)
  repriceAll:SetShown(count > 0)
  local text = count == 0 and "" or (count .. " \194\183 total " .. money(ns.App.TotalHaul()))
  if maxOffset > 0 then text = text .. "  -  scroll for more" end
  savedText:SetText(text)
end

-- A label of the header at column `column`: plain text, or (with `by`) a
-- button that sorts the list by it.
local headerLabels = {} -- every label of the header with its column and holder, for layoutSaved

local function headerLabel(head, text, column, by)
  local holder = head
  if by then
    holder = CreateFrame("Button", nil, head)
    holder:SetSize(column.width, HEAD_H)
    Style.Highlight(holder, 0.08)
    holder:SetScript("OnClick", function()
      offset = 0 -- the new order from its top
      ns.App.SortBy(by)
    end)
  end
  local label = Style.Text(holder, "GameFontHighlightSmall", C.faint)
  label:SetWordWrap(false)
  label:SetJustifyH(column.x and "LEFT" or "RIGHT")
  label:SetText(text)
  headerLabels[#headerLabels + 1] = { label = label, column = column, holder = by and holder }
  if by then
    holder.label, holder.text = label, text
    headers[by] = holder
  end
end

local function buildSaved()
  local farming = views.farming
  savedRule = Style.Rect(farming, C.line)
  savedRule:SetPoint("TOPLEFT", PAD, -LIST_TOP + 32)
  savedRule:SetHeight(1)
  local heading = Style.Text(farming, "GameFontNormal", C.accent)
  heading:SetPoint("TOPLEFT", PAD, -LIST_TOP + 22)
  heading:SetText("Saved Sessions")
  -- At the heading's right Reprice all (shown while a Session is saved), the
  -- count and total left of it.
  repriceAll = Style.Button(farming, "Reprice all", REPRICE_ALL_W, 18, askRepriceAll)
  repriceAll:SetScript("OnEnter", function(self)
    ns.Game.ShowTextTooltip(self, "Reprice all", { "Value every saved Session's items again at today's Auctionator and vendor prices." })
  end)
  repriceAll:SetScript("OnLeave", ns.Game.HideTooltip)
  page.repriceAll = repriceAll
  savedText = Style.Text(farming, "GameFontHighlightSmall", C.dim)
  savedText:SetJustifyH("RIGHT")

  -- The header: the columns' names, a line below them.
  local head = CreateFrame("Frame", nil, farming)
  head:SetPoint("TOPLEFT", PAD, -LIST_TOP)
  head:SetHeight(HEAD_H)
  savedHead = head
  local line = Style.Rect(head, C.line)
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  headerLabel(head, "ZONE", COLUMNS.zone)
  headerLabel(head, "DATE", COLUMNS.date, "date")
  headerLabel(head, "TIME", COLUMNS.time)
  headerLabel(head, "HAUL", COLUMNS.haul, "haul")
  headerLabel(head, "RATE / H", COLUMNS.rate, "rate")
  page.head = head
  page.headers = headers

  -- Clips the row that does not fit any more at the bottom.
  scroll = CreateFrame("ScrollFrame", nil, farming)
  scroll:SetPoint("TOPLEFT", PAD, -ROWS_TOP)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", onWheel)
  content = CreateFrame("Frame", nil, scroll)
  scroll:SetScrollChild(content)
  page.list = scroll

  listEmptyText = Style.Text(farming, "GameFontHighlightSmall", C.dim)
  listEmptyText:SetPoint("TOPLEFT", PAD, -ROWS_TOP - 4)
  listEmptyText:SetJustifyH("LEFT")
  listEmptyText:SetText("No saved Sessions yet. Stop a Session and it is listed here.")
end

-- The heading line, the header and the list for the column's width and
-- the list's height (the rows follow when render shows them).
local function layoutSaved()
  savedRule:SetWidth(listW)
  repriceAll:ClearAllPoints()
  repriceAll:SetPoint("TOPRIGHT", page, "TOPLEFT", PAD + listW, -LIST_TOP + 24)
  savedText:ClearAllPoints()
  savedText:SetPoint("TOPRIGHT", page, "TOPLEFT", PAD + listW - REPRICE_ALL_W - 8, -LIST_TOP + 20)
  savedHead:SetWidth(listW)
  for _, h in ipairs(headerLabels) do
    local column, label = h.column, h.label
    local width = column == COLUMNS.zone and column.width + extra or column.width
    local x = column == COLUMNS.zone and column.x or (column.x or column.right) + extra
    label:ClearAllPoints()
    label:SetWidth(width)
    if column.x then
      label:SetPoint("TOPLEFT", savedHead, "TOPLEFT", x, -3)
    else
      label:SetPoint("TOPRIGHT", savedHead, "TOPLEFT", x, -3)
    end
    if h.holder then
      h.holder:ClearAllPoints()
      h.holder:SetPoint("TOPLEFT", column.x and x or x - width, 0)
    end
  end
  scroll:SetSize(listW, listH)
  content:SetSize(listW, listH)
  listEmptyText:SetWidth(listW)
end

-- Ledger ------------------------------------------------------------------------

-- A text of the Ledger column in one line, `width` wide, from x at the
-- left (y down from the top of `parent`).
local function ledgerText(parent, template, color, x, y, width)
  local text = Style.Text(parent, template, color)
  text:SetPoint("TOPLEFT", x, -y)
  text:SetWidth(width)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(false)
  return text
end

-- A change in green (a gain) or red (a loss), dim when 0; "-" (dim) when it
-- is not known.
local function setChange(text, copper)
  local color = not copper and C.dim or copper > 0 and UP or copper < 0 and DOWN or C.dim
  text:SetText(copper and Style.Coins(ns.Format.Change(copper)) or "-")
  text:SetTextColor(color[1], color[2], color[3])
end

-- "2026-12-09": the calendar date of a Ledger day.
local function dayText(day)
  local year, month, dayOfMonth = ns.Ledger.Date(day)
  return string.format("%04d-%02d-%02d", year, month, dayOfMonth)
end

-- What the mouse over a day of the chart shows: its date and its change.
local function showDayTooltip(hit)
  local entry = hit.entry
  if not entry then return end
  ns.Game.ShowTextTooltip(hit, dayText(entry.day) .. (hit.isToday and "  (today)" or ""), {
    entry.change and Style.Coins(ns.Format.Change(entry.change)) or "No character played",
  })
end

-- The chart's bars, one per day, today the last: height as the change (the
-- largest change of the days CHART_H, at least 1 px), a gain muted accent, a
-- loss muted red, today in the full colour; no bar for a day without
-- change or without any character played. `days`: Ledger:DailyChanges, nil
-- when the client gives no date (then the chart is empty).
local function refreshChart(days)
  local largest = 0
  for _, entry in ipairs(days or {}) do
    if entry.change then largest = math.max(largest, math.abs(entry.change)) end
  end
  for i, bar in ipairs(bars) do
    local entry = days and days[i]
    local change = entry and entry.change or 0
    bar.hit.entry = entry
    local height = largest > 0 and change ~= 0 and math.max(1, math.floor(CHART_H * math.abs(change) / largest + 0.5)) or 0
    bar:SetShown(height > 0)
    if height > 0 then
      bar:SetHeight(height)
      local color = change > 0 and (bar.hit.isToday and C.accent or GAIN_BAR) or (bar.hit.isToday and DOWN or LOSS_BAR)
      bar:SetVertexColor(color[1], color[2], color[3], 1)
    end
  end
end

-- Row i of the character list: a bar behind it as wide as its share of the
-- richest character's gold (accent at 11 % with a 2 px accent edge; `share`
-- nil: none), its name (accent for the logged-in character) and its gold.
local function setCharacterRow(i, name, copper, share, isCurrent)
  local row = characterRows[i]
  if not row then
    row = CreateFrame("Frame", nil, ledgerPanel)
    row:SetPoint("TOPLEFT", PAD, -CHARACTERS_Y - (i - 1) * (CHARACTER_H + CHARACTER_GAP))
    row:SetSize(LEDGER_IN, CHARACTER_H)
    row.share = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.11 })
    row.share:SetPoint("TOPLEFT")
    row.share:SetPoint("BOTTOMLEFT")
    row.edge = Style.Rect(row, C.accent)
    row.edge:SetPoint("TOPLEFT")
    row.edge:SetPoint("BOTTOMLEFT")
    row.edge:SetWidth(2)
    row.name = ledgerText(row, "GameFontHighlightSmall", C.text, 8, 4, 150)
    row.value = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.value:SetPoint("TOPRIGHT", -6, -4)
    row.value:SetJustifyH("RIGHT")
    characterRows[i] = row
  end
  -- At least the edge's width: a character with a little gold is still seen.
  local width = share and copper > 0 and math.max(2, math.floor(LEDGER_IN * math.min(1, share) + 0.5)) or 0
  row.share:SetShown(width > 0)
  row.edge:SetShown(width > 0)
  if width > 0 then row.share:SetWidth(width) end
  row.shareWidth = width
  row.name:SetText(name)
  local color = isCurrent and C.accent or share and C.text or C.dim
  row.name:SetTextColor(color[1], color[2], color[3])
  row.value:SetText(money(copper))
  row:Show()
end

local function refreshLedger()
  local view = ns.App.Ledger(series.key, CHART_DAYS, SPANS) or { total = 0, characters = {}, changes = {} }
  for key, b in pairs(seriesButtons) do b:SetActive(key == series.key) end
  emptyText:SetText(series.empty)
  local characters = view.characters
  countText:SetText(#characters == 0 and "TOTAL"
    or ("TOTAL \194\183 " .. #characters .. (#characters == 1 and " CHARACTER" or " CHARACTERS")))
  totalText:SetText(money(view.total))
  for _, change in ipairs(CHANGES) do setChange(changeTexts[change.days], view.changes[change.days]) end
  refreshChart(view.days)
  emptyText:SetShown(#characters == 0)
  -- Every character while they fit, else one fewer and the rest summed in the last row.
  local richest = characters[1] and characters[1].gold or 0
  local named = #characters <= maxCharacters and #characters or maxCharacters - 1
  for i = 1, named do
    local c = characters[i]
    setCharacterRow(i, c.character, c.gold, richest > 0 and c.gold / richest or nil, c.character == view.current)
  end
  local rows = named
  if named < #characters then
    local rest = 0
    for i = named + 1, #characters do rest = rest + characters[i].gold end
    rows = named + 1
    setCharacterRow(rows, (#characters - named) .. " more", rest, nil, false)
  end
  for i = rows + 1, #characterRows do characterRows[i]:Hide() end
end

-- The chart: a frame CHART_H high with CHART_DAYS bars standing on a thin
-- baseline, BAR_GAP apart, together LEDGER_IN wide (6 or 7 px each); per
-- day a frame over its whole column for the mouse (the tooltip, also on a
-- day without a bar).
local function buildChart()
  local chart = CreateFrame("Frame", nil, ledgerPanel)
  chart:SetPoint("TOPLEFT", PAD, -CHART_Y)
  chart:SetSize(LEDGER_IN, CHART_H)
  local baseline = Style.Rect(chart, C.line)
  baseline:SetPoint("TOPLEFT", chart, "BOTTOMLEFT", 0, 0)
  baseline:SetSize(LEDGER_IN, 1)
  local step = (LEDGER_IN + BAR_GAP) / CHART_DAYS
  for i = 1, CHART_DAYS do
    local left, right = math.floor((i - 1) * step), math.floor(i * step) - BAR_GAP
    local bar = Style.Rect(chart, GAIN_BAR)
    bar:SetPoint("BOTTOMLEFT", left, 0)
    bar:SetWidth(right - left)
    bar.left, bar.width = left, right - left
    local hit = CreateFrame("Frame", nil, chart)
    hit:SetPoint("TOPLEFT", left, 0)
    hit:SetSize(right - left + BAR_GAP, CHART_H)
    hit.isToday = i == CHART_DAYS
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", showDayTooltip)
    hit:SetScript("OnLeave", ns.Game.HideTooltip)
    bar.hit = hit
    bars[i] = bar
  end
  ledgerPanel.chart, ledgerPanel.bars = chart, bars
  local ago = ledgerText(ledgerPanel, "GameFontHighlightSmall", C.faint, PAD, CHART_Y + CHART_H + 4, LEDGER_IN / 2)
  ago:SetText(CHART_DAYS .. " days ago")
  local today = Style.Text(ledgerPanel, "GameFontHighlightSmall", C.faint)
  today:SetPoint("TOPRIGHT", -PAD, -CHART_Y - CHART_H - 4)
  today:SetJustifyH("RIGHT")
  today:SetText("today")
end

local function buildLedger()
  ledgerPanel = CreateFrame("Frame", nil, page)
  ledgerPanel:SetPoint("TOPRIGHT", -PAD, -PAD)
  ledgerPanel:SetPoint("BOTTOMRIGHT", -PAD, PAD)
  ledgerPanel:SetWidth(LEDGER_W)
  Style.Fill(ledgerPanel, C.bg)
  Style.Border(ledgerPanel, C.line)
  page.ledger = ledgerPanel
  local heading = Style.Text(ledgerPanel, "GameFontNormal", C.accent)
  heading:SetPoint("TOPLEFT", PAD, -PAD)
  heading:SetText("Ledger")
  local right = -PAD
  for i = #SERIES, 1, -1 do
    local s = SERIES[i]
    local b = Style.ViewButton(ledgerPanel, s.label, s.width, SERIES_H)
    b:SetPoint("TOPRIGHT", right, -PAD + 3)
    b:SetScript("OnClick", function()
      series = s
      Tab.Refresh()
    end)
    seriesButtons[s.key] = b
    right = right - s.width - SERIES_GAP
  end
  ledgerPanel.series = seriesButtons
  countText = ledgerText(ledgerPanel, "GameFontHighlightSmall", C.dim, PAD, LEDGER_COUNT_Y, LEDGER_IN)
  totalText = ledgerText(ledgerPanel, Style.Font("GameFontHighlightHuge", "GameFontHighlightLarge"), C.text,
    PAD, LEDGER_TOTAL_Y, LEDGER_IN)
  ledgerPanel.total = totalText
  -- The tiles: a label (dim) and the change below it.
  for i, change in ipairs(CHANGES) do
    local tile = CreateFrame("Frame", nil, ledgerPanel)
    tile:SetPoint("TOPLEFT", PAD + (i - 1) * (TILE_W + TILE_GAP), -TILES_Y)
    tile:SetSize(TILE_W, TILE_H)
    Style.Fill(tile, C.panel)
    Style.Border(tile, C.line)
    local label = ledgerText(tile, "GameFontHighlightSmall", C.dim, 7, 5, TILE_W - 12)
    label:SetText(change.label)
    changeTexts[change.days] = ledgerText(tile, "GameFontHighlightSmall", C.text, 7, 19, TILE_W - 12)
  end
  ledgerPanel.changes = changeTexts
  buildChart()
  local rule = Style.Rect(ledgerPanel, C.line)
  rule:SetPoint("TOPLEFT", PAD, -CHARACTERS_Y + 26)
  rule:SetPoint("TOPRIGHT", -PAD, -CHARACTERS_Y + 26)
  rule:SetHeight(1)
  local charactersHeading = Style.Text(ledgerPanel, "GameFontNormalSmall", C.accent)
  charactersHeading:SetPoint("TOPLEFT", PAD, -CHARACTERS_Y + 18)
  charactersHeading:SetText("Characters")
  ledgerPanel.characters = characterRows
  emptyText = Style.Text(ledgerPanel, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", PAD, -CHARACTERS_Y - 4)
end

-- Tab ---------------------------------------------------------------------------

-- Shows the chosen sub-tab and the Ledger as they are now (when the tab is
-- open).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  for key, view in pairs(views) do
    view:SetShown(key == subTab)
    subTabButtons[key]:SetActive(key == subTab)
  end
  if subTab == "hoard" then
    ns.HoardView.Refresh()
  else
    refreshSession()
    refreshSaved()
  end
  refreshLedger()
end

-- Shows the sub-tab `key` ("farming" or "hoard"), now or when the tab opens.
function Tab.Show(key)
  subTab = key
  ns.Game.HideTooltip()
  ns.HoardView.Stale()
  Tab.Refresh()
end

-- The row of sub-tabs, and per sub-tab a frame over the page for its content.
local function buildSubTabs()
  local x = PAD
  for _, t in ipairs(SUB_TABS) do
    local b = Style.ViewButton(page, t.label, t.width, SUB_TAB_H)
    b:SetPoint("TOPLEFT", x, -PAD)
    b:SetScript("OnClick", function() Tab.Show(t.key) end)
    subTabButtons[t.key] = b
    x = x + t.width + 4
    local view = CreateFrame("Frame", nil, page)
    view:SetAllPoints()
    views[t.key] = view
  end
  subTabRule = Style.Rect(page, C.line, "BORDER")
  subTabRule:SetPoint("TOPLEFT", PAD, -PAD - SUB_TAB_H)
  subTabRule:SetHeight(1)
  page.subTabs = subTabButtons
end

-- Everything in the left column, for its width and the page's height `h`.
local function layoutLeft(h)
  subTabRule:SetWidth(listW)
  layoutSession()
  layoutSaved()
  ns.HoardView.Layout(PAD, PAD + SUB_TABS_H, listW, extra, h - PAD)
end

-- Lays the tab out for a page `w` x `h` px (the Hub calls p.OmnyResize
-- after building it and when it is resized; never smaller than the Core's
-- page): the left column as wide as the Ledger leaves, the list and the
-- character rows as many as fit.
function Tab.Resize(w, h)
  w = math.max(tonumber(w) or OmnyForever.PAGE_W, OmnyForever.PAGE_W)
  h = math.max(tonumber(h) or OmnyForever.PAGE_H, OmnyForever.PAGE_H)
  listW = math.floor(w - 3 * PAD - LEDGER_W)
  extra = listW - BASE_LIST_W
  listH = math.floor(h - ROWS_TOP - PAD)
  maxCharacters = charactersFor(h)
  if not page then return end
  layoutLeft(h)
  Tab.Refresh()
end

-- The layout now: the left column's width, the list's height, the character rows.
function Tab.Layout()
  return { listW = listW, listH = listH, extra = extra, maxCharacters = maxCharacters }
end

-- Builds the Module Tab into `p`, the empty page below the Hub's tab row
-- (OmnyForever.RegisterModule's `tab`; called once, the first time it shows).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  buildLedger()
  buildSubTabs()
  buildSession()
  buildSaved()
  ns.HoardView.Build(views.hoard)
  buildConfirmPopup()
  layoutLeft(OmnyForever.PAGE_H)
  p.OmnyResize = function(w, h) Tab.Resize(w, h) end

  page.sinceRefresh = 0
  page:SetScript("OnUpdate", function(_, elapsed)
    page.sinceRefresh = page.sinceRefresh + elapsed
    if page.sinceRefresh < REFRESH_EVERY then return end
    page.sinceRefresh = 0
    Tab.Refresh()
  end)
  page:SetScript("OnShow", function() -- the Hub shows the page right after building it
    confirmPopup.session = nil
    confirmPopup:Hide()
    ns.HoardView.Stale()
    Tab.Refresh()
  end)
  Tab.Refresh()
end
