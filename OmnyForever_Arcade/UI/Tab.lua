-- Arcade: its Module Tab in the Omny Forever Hub. On top a tile per game: the
-- chosen one is what Challenge and the Hub's header button (Practice vs Bot)
-- start. Below two columns of equal width. Left: a Challenge by name, the
-- group members with Omny Arcade (asked when the tab shows) and the Challenge
-- waiting for an answer; for Solitaire its own panel. Right: the Stats
-- (totals and Games | Classes | Opponents | Recent) and the settings.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Rules, Games, Solitaire = ns.Rules, ns.Games, ns.Solitaire

local Tab = {}
ns.Tab = Tab

local PAGE_W, PAGE_H = OmnyForever.PAGE_W, OmnyForever.PAGE_H -- the Hub's page area (838 x 489), published by the Core
local PAD, GAP = 16, 32 -- the page's edges, between the columns
local LEFT_W = math.floor((PAGE_W - 2 * PAD - GAP) / 2) -- 387
local RIGHT_X, RIGHT_W = PAD + LEFT_W + GAP, LEFT_W
local TILE_H, TILE_GAP = 46, 8 -- the games on top
local TOP = 72 -- the columns
local GROUP_TOP = TOP + 92 -- the first Group row
local ROW_H = 22
local ROWS = math.floor((PAGE_H - GROUP_TOP - 36) / ROW_H) -- 13, room for the Challenge waiting below
local STATUS_X = math.floor(LEFT_W * 0.4) -- a Group row's status
local LIST_TOP, LIST_ROW_H = TOP + 94, 18 -- the Stats list
local SETTINGS_H = 108 -- below the Stats list: a gap, the header, three switches, the bottom margin
local LIST_ROWS = math.floor((PAGE_H - LIST_TOP - SETTINGS_H) / LIST_ROW_H) -- 11
local SETTINGS_TOP = LIST_TOP + LIST_ROWS * LIST_ROW_H + 12
local VIEWS = { "Games", "Classes", "Opponents", "Recent" }
local VIEW_W = math.floor((RIGHT_W - 2 * (#VIEWS - 1)) / #VIEWS)
-- key, icon, short name (six tiles leave no room for the full ones; the header below has them)
local TILES = { { "shove", "INV_Misc_Head_Dwarf_01", "Shove Off" }, { "boom", "INV_Misc_Bomb_08", "Boomtown" },
  { "hockey", "Spell_Magic_PolymorphChicken", "Air Hockey" }, { "tictactoe", "INV_Misc_Note_01", "Tic-Tac-Toe" },
  { "solitaire", "INV_MISC_TICKET_TAROT_STACK_01", "Solitaire" }, { "cards", "Ability_DualWield", "Class Duel" } }

local page, duelPanel, soloPanel, gameHeader, gameBlurb
local tiles, solo = {}, {}
local nameBox, groupRows, groupEmpty, pendingText, cancelBtn
local totalsText, rateText, viewButtons, listRows, listEmpty
local switches, settingsOrder = {}, {}
local refreshButton, wheel, statsHeader, list, settingsHeader
local view, listOffset, groupOffset = "Games", 0, 0

local function S() return ns.App.session end

local STATUS = {
  ready = { "Ready", "hp" }, busy = { "In a Duel", "amber" }, dnd = { "Do not disturb", "dim" },
  version = { "Other Omny Arcade version", "low" }, asking = { "Asking...", "dim" }, none = { "No Omny Arcade", "faint" },
}

local function tileWidth(pageWidth) return math.floor((pageWidth - 2 * PAD - (#TILES - 1) * TILE_GAP) / #TILES) end

local function header(text, x, y, parent)
  local fs = Style.Text(parent or page, "GameFontHighlightSmall", C.dim)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

-- Top: the games ------------------------------------------------------------------------

local function buildTiles()
  local width = tileWidth(PAGE_W)
  for i, def in ipairs(TILES) do
    local key = def[1]
    local game = Games.Get(key)
    local b = CreateFrame("Button", nil, page)
    b:SetSize(width, TILE_H)
    b:SetPoint("TOPLEFT", PAD + (i - 1) * (width + TILE_GAP), -12)
    Style.Fill(b, C.panel)
    b.border = Style.Border(b, C.line)
    b.wash = Style.Rect(b, { C.accent[1], C.accent[2], C.accent[3], 0.12 }, "BORDER")
    b.wash:SetAllPoints()
    Style.Highlight(b)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetPoint("LEFT", 8, 0)
    icon:SetTexture("Interface\\Icons\\" .. def[2])
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.text)
    b.label:SetPoint("TOPLEFT", 44, -10)
    b.label:SetPoint("RIGHT", -2, 0)
    b.label:SetJustifyH("LEFT")
    b.label:SetWordWrap(false)
    b.label:SetText(def[3])
    b.sub = Style.Text(b, "GameFontHighlightSmall", (not game or game.experimental) and C.amber or C.dim)
    b.sub:SetPoint("BOTTOMLEFT", 44, 9)
    b.sub:SetText((not game or game.experimental) and "Experimental" or "Card duel")
    b:SetScript("OnClick", function() ns.App.ChooseGame(key) end)
    b.key = key
    tiles[i] = b
  end
end

-- Left: play ---------------------------------------------------------------------------

local function challengeTyped()
  local name = (nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return end
  if ns.App.Challenge(name) then nameBox:SetText("") end
  nameBox:ClearFocus()
end

local function addGroupRow(i)
  local row = CreateFrame("Frame", nil, duelPanel)
  row:SetSize(LEFT_W, ROW_H)
  row:SetPoint("TOPLEFT", PAD, -GROUP_TOP - (i - 1) * ROW_H)
  if i % 2 == 0 then Style.Fill(row, C.panel) end
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 6, 0)
  row.name:SetPoint("RIGHT", row, "LEFT", STATUS_X - 6, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.status = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.status:SetPoint("LEFT", STATUS_X, 0)
  row.button = Style.Button(row, "Challenge", 76, 18, function() ns.App.Challenge(row.player) end)
  row.button:SetPoint("RIGHT", -2, 0)
  groupRows[i] = row
end

local function buildLeft()
  duelPanel = CreateFrame("Frame", nil, page)
  duelPanel:SetAllPoints()
  gameHeader = header("", PAD, -TOP) -- Practice vs Bot is the Hub's header button (Main.lua)

  local box = CreateFrame("EditBox", nil, duelPanel)
  box:SetSize(200, 22)
  box:SetPoint("TOPLEFT", PAD, -TOP - 18)
  box:SetAutoFocus(false)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(6, 6, 0, 0)
  box:SetMaxLetters(48)
  Style.Fill(box, C.panel)
  Style.Border(box, C.line)
  box:SetScript("OnEnterPressed", challengeTyped)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  nameBox = box
  local placeholder = Style.Text(box, "GameFontDisableSmall", C.faint)
  placeholder:SetPoint("LEFT", 6, 0)
  placeholder:SetText("Player name")
  box:SetScript("OnTextChanged", function(self) placeholder:SetShown((self:GetText() or "") == "") end)
  local challenge = Style.Button(duelPanel, "Challenge", 76, 22, challengeTyped)
  challenge:SetPoint("LEFT", box, "RIGHT", 6, 0)
  gameBlurb = Style.Text(page, "GameFontHighlightSmall", C.dim)
  gameBlurb:SetPoint("TOPLEFT", PAD, -TOP - 47)
  gameBlurb:SetWidth(LEFT_W)
  gameBlurb:SetJustifyH("LEFT")
  gameBlurb:SetWordWrap(false)

  header("GROUP", PAD, -GROUP_TOP + 16, duelPanel)
  refreshButton = Style.Button(duelPanel, "Refresh", 60, 16, function() ns.App.AskGroup() end)
  refreshButton:SetPoint("TOPLEFT", PAD + LEFT_W - 60, -GROUP_TOP + 18)
  groupRows = {}
  for i = 1, ROWS do
    addGroupRow(i)
  end
  -- A raid has more members than rows: the mouse wheel scrolls them.
  wheel = CreateFrame("Frame", nil, duelPanel)
  wheel:SetSize(LEFT_W, ROWS * ROW_H)
  wheel:SetPoint("TOPLEFT", PAD, -GROUP_TOP)
  wheel:EnableMouseWheel(true)
  wheel:SetScript("OnMouseWheel", function(_, delta)
    groupOffset = math.max(0, groupOffset - delta)
    Tab.Refresh()
  end)
  groupEmpty = Style.Text(duelPanel, "GameFontDisableSmall", C.faint)
  groupEmpty:SetPoint("TOPLEFT", PAD + 6, -GROUP_TOP - 6)
  groupEmpty:SetText("Join a party or raid to see players here.")

  pendingText = Style.Text(page, "GameFontHighlightSmall", C.accent)
  pendingText:SetPoint("BOTTOMLEFT", PAD, 14)
  cancelBtn = Style.Button(page, "Cancel", 60, 18, function() S():CancelChallenge() end)
  cancelBtn:SetPoint("BOTTOMLEFT", PAD + LEFT_W - 60, 11)
end

-- Left, for Solitaire: go on or deal, the results and the rules.
local function buildSolo()
  soloPanel = CreateFrame("Frame", nil, page)
  soloPanel:SetAllPoints()
  solo.play = Style.PrimaryButton(soloPanel, "Play", 130, 24, function() ns.SolitaireWindow.Show() end)
  solo.play:SetPoint("TOPLEFT", PAD, -TOP - 18)
  solo.day = Style.Button(soloPanel, "Deal of the day", 130, 24, function() ns.SolitaireWindow.Show("day") end)
  solo.day:SetPoint("LEFT", solo.play, "RIGHT", 6, 0)
  header("RESULTS", PAD, -GROUP_TOP + 16, soloPanel)
  solo.rows = {}
  for i, label in ipairs({ "Solved", "Fewest moves", "Best time", "Deal of the day" }) do
    local row = CreateFrame("Frame", nil, soloPanel)
    row:SetSize(LEFT_W, ROW_H)
    row:SetPoint("TOPLEFT", PAD, -GROUP_TOP - (i - 1) * ROW_H)
    if i % 2 == 0 then Style.Fill(row, C.panel) end
    local left = Style.Text(row, "GameFontHighlightSmall", C.dim)
    left:SetPoint("LEFT", 6, 0)
    left:SetText(label)
    row.right = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.right:SetPoint("RIGHT", -6, 0)
    solo.rows[i] = row
  end
  header("RULES", PAD, -GROUP_TOP - 4 * ROW_H - 14, soloPanel)
  solo.rules = Style.Text(soloPanel, "GameFontHighlightSmall", C.dim)
  solo.rules:SetPoint("TOPLEFT", PAD, -GROUP_TOP - 4 * ROW_H - 32)
  solo.rules:SetWidth(LEFT_W)
  solo.rules:SetJustifyH("LEFT")
  solo.rules:SetSpacing(3)
  solo.rules:SetText(table.concat(Solitaire.RULES, "\n"))
end

-- Right: Stats and settings ------------------------------------------------------------------

local function percent(r) return r.games > 0 and math.floor(100 * r.w / r.games + 0.5) or 0 end

local function listItems()
  local stats = ns.App.stats
  if not stats then return {} end
  local items = {}
  local function record(r) return r.w .. "-" .. r.l .. (r.d > 0 and ("-" .. r.d) or "") end
  if view == "Games" then
    for _, r in ipairs(stats:Games()) do
      items[#items + 1] = { left = Games.Get(r.game).name, right = record(r), share = r.games > 0 and r.w / r.games or nil }
    end
  elseif view == "Classes" then
    for _, r in ipairs(stats:Classes()) do
      items[#items + 1] = { left = Style.PlayerName(Rules.Class(r.class).name, r.class),
        right = record(r), share = r.games > 0 and r.w / r.games or nil }
    end
  elseif view == "Opponents" then
    for _, r in ipairs(stats:Opponents()) do
      items[#items + 1] = { left = r.name, right = record(r) }
    end
  else
    for _, r in ipairs(stats:Recent()) do
      local mark = r.result == "win" and Style.Colored("W", C.hp) or r.result == "loss" and Style.Colored("L", C.low) or "D"
      local game = Games.Get(r.game or Games.DEFAULT)
      items[#items + 1] = { left = mark .. "  " .. tostring(r.opponent),
        right = game and game.board and game.name .. ", " .. tostring(r.rounds) .. " turns" or (r.myClass and Rules.Class(r.myClass) and Rules.Class(r.myClass).name or "?") .. " vs "
          .. (r.theirClass and Rules.Class(r.theirClass) and Rules.Class(r.theirClass).name or "?") .. ", R" .. tostring(r.rounds) }
    end
  end
  return items
end

local function addStatRow(i)
  local row = CreateFrame("Frame", nil, list)
  row:SetSize(RIGHT_W, LIST_ROW_H)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * LIST_ROW_H)
  if i % 2 == 1 then Style.Fill(row, C.panel) end
  row.left = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.left:SetPoint("LEFT", 6, 0)
  row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.right:SetPoint("RIGHT", -6, 0)
  row.bar = Style.Bar(row, 40, 3)
  row.bar:SetPoint("BOTTOMRIGHT", -6, 1)
  listRows[i] = row
end

local function buildRight()
  statsHeader = header("STATS", RIGHT_X, -TOP)
  totalsText = Style.Text(page, "GameFontNormalLarge", C.text)
  totalsText:SetPoint("TOPLEFT", RIGHT_X, -TOP - 16)
  rateText = Style.Text(page, "GameFontHighlightSmall", C.dim)
  rateText:SetPoint("TOPLEFT", RIGHT_X, -TOP - 38)
  viewButtons = {}
  for i, name in ipairs(VIEWS) do
    local b = Style.ViewButton(page, name, VIEW_W, 18)
    b:SetScript("OnClick", function()
      view, listOffset = name, 0
      Tab.Refresh()
    end)
    b:SetPoint("TOPLEFT", RIGHT_X + (i - 1) * (VIEW_W + 2), -TOP - 58)
    viewButtons[name] = b
  end
  list = CreateFrame("Frame", nil, page)
  list:SetSize(RIGHT_W, LIST_ROWS * LIST_ROW_H)
  list:SetPoint("TOPLEFT", RIGHT_X, -LIST_TOP)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    local max = math.max(0, #listItems() - LIST_ROWS)
    listOffset = math.max(0, math.min(max, listOffset - delta))
    Tab.Refresh()
  end)
  listRows = {}
  for i = 1, LIST_ROWS do
    addStatRow(i)
  end
  listEmpty = Style.Text(list, "GameFontDisableSmall", C.faint)
  listEmpty:SetPoint("TOPLEFT", 6, -4)
  listEmpty:SetWidth(RIGHT_W - 12)
  listEmpty:SetJustifyH("LEFT")
  listEmpty:SetText("No Duels yet. Practice does not count.")

  settingsHeader = header("SETTINGS", RIGHT_X, -SETTINGS_TOP)
  local settings = { { "dnd", "Do not disturb" }, { "sounds", "Sounds" }, { "emotes", "Auto-emotes (cheer, bow)" } }
  for i, s in ipairs(settings) do
    local key = s[1]
    local sw = Style.Switch(page, s[2], function(on) ns.App.SetSetting(key, on) end)
    sw:SetPoint("TOPLEFT", RIGHT_X, -SETTINGS_TOP - 18 - (i - 1) * 22)
    switches[key] = sw
    settingsOrder[i] = sw
  end
end

-- Refresh ----------------------------------------------------------------------------------

local function refreshGroup()
  local members = ns.Game.GroupMembers()
  local now = ns.Game.Now()
  local free = S():IsFree()
  groupOffset = math.max(0, math.min(groupOffset, #members - ROWS))
  for i, row in ipairs(groupRows) do
    local m = i <= ROWS and members[i + groupOffset] or nil
    if m then
      row.player = m.name
      row.name:SetText(Style.PlayerName(Style.Short(m.name), m.class))
      local status = ns.App.lobby:Status(m.name, now)
      local st = STATUS[status] or STATUS.none
      row.status:SetText(st[1])
      local color = C[st[2]] or C.dim
      row.status:SetTextColor(color[1], color[2], color[3])
      row.button:SetShown(status == "ready" and free)
      row:Show()
    else
      row:Hide()
    end
  end
  groupEmpty:SetShown(#members == 0)
end

local function refreshGame()
  local chosen = ns.App.GameChosen()
  for _, b in ipairs(tiles) do
    local on = b.key == chosen
    local edge = on and C.accent or C.line
    b.border(edge[1], edge[2], edge[3], 1)
    b.wash:SetShown(on)
  end
  local game = Games.Get(chosen)
  gameHeader:SetText((game and game.name or "Darkmoon Solitaire"):upper())
  gameBlurb:SetText(game and game.blurb or "The classic with the Darkmoon suits, and one Hearthstone per game.")
  duelPanel:SetShown(game ~= nil)
  soloPanel:SetShown(game == nil)
  if game then return end
  local r = ns.SolitaireWindow.Record()
  local today = type(r.days) == "table" and r.days[ns.Game.Day()]
  local clock = ns.SolitaireWindow.Clock
  solo.play.label:SetText(r.game and r.counted and "Continue" or "Play")
  solo.rows[1].right:SetText((r.won or 0) .. " of " .. (r.played or 0))
  solo.rows[2].right:SetText(r.bestMoves and tostring(r.bestMoves) or "-")
  solo.rows[3].right:SetText(r.bestTime and clock(r.bestTime) or "-")
  solo.rows[4].right:SetText(today and "solved in " .. today.moves .. " moves, " .. clock(today.secs) or "not solved yet")
end

local function refreshPending()
  local s = S()
  if s.phase == "challenging" then
    local left = math.max(0, math.ceil(s.deadline - ns.Game.Now()))
    pendingText:SetText(s:Game().name .. ": Challenge sent to " .. Style.Short(s.opponent) .. "... " .. left .. "s")
    cancelBtn:Show()
  else
    pendingText:SetText(s:InDuel() and (s:Game().name .. " with " .. Style.Short(s.opponent)) or "")
    cancelBtn:Hide()
  end
end

local function refreshStats()
  local stats = ns.App.stats
  local t = stats and stats:Totals() or { w = 0, l = 0, d = 0, games = 0 }
  totalsText:SetText(t.w .. " W  " .. t.l .. " L" .. (t.d > 0 and ("  " .. t.d .. " D") or ""))
  local streak = stats and stats:Streak()
  rateText:SetText(t.games > 0 and (percent(t) .. "% won" .. (streak and ("  -  streak " .. streak) or "")) or "")
  for name, b in pairs(viewButtons) do
    b:SetActive(name == view)
  end
  local items = listItems()
  listOffset = math.min(listOffset, math.max(0, #items - LIST_ROWS))
  for i, row in ipairs(listRows) do
    local item = i <= LIST_ROWS and items[i + listOffset] or nil
    if item then
      row.left:SetText(item.left)
      row.right:SetText(item.right)
      row.bar:SetShown(item.share ~= nil)
      if item.share then row.bar:SetValue(item.share, 1); row.bar:SetColor(C.accent) end
      row:Show()
    else
      row:Hide()
    end
  end
  local empty = #items == 0 or t.games == 0
  listEmpty:SetShown(empty)
  if empty then for _, row in ipairs(listRows) do row:Hide() end end
end

function Tab.Refresh()
  if not page or not page:IsVisible() then return end
  refreshGame()
  refreshGroup()
  refreshPending()
  refreshStats()
  for key, sw in pairs(switches) do sw:SetOn(ns.App.Setting(key)) end
end

local function resize(w, h)
  local function at(frame, point, x, y)
    frame:ClearAllPoints()
    frame:SetPoint(point, x, y)
  end
  LEFT_W = math.floor((w - 2 * PAD - GAP) / 2)
  RIGHT_X, RIGHT_W = PAD + LEFT_W + GAP, LEFT_W
  STATUS_X = math.floor(LEFT_W * 0.4)
  ROWS = math.floor((h - GROUP_TOP - 36) / ROW_H)
  LIST_ROWS = math.floor((h - LIST_TOP - SETTINGS_H) / LIST_ROW_H)
  SETTINGS_TOP = LIST_TOP + LIST_ROWS * LIST_ROW_H + 12
  VIEW_W = math.floor((RIGHT_W - 2 * (#VIEWS - 1)) / #VIEWS)
  local tile = tileWidth(w)
  for i, b in ipairs(tiles) do
    b:SetSize(tile, TILE_H)
    at(b, "TOPLEFT", PAD + (i - 1) * (tile + TILE_GAP), -12)
  end
  gameBlurb:SetWidth(LEFT_W)
  solo.rules:SetWidth(LEFT_W)
  for _, row in ipairs(solo.rows) do row:SetSize(LEFT_W, ROW_H) end
  at(refreshButton, "TOPLEFT", PAD + LEFT_W - 60, -GROUP_TOP + 18)
  at(cancelBtn, "BOTTOMLEFT", PAD + LEFT_W - 60, 11)
  wheel:SetSize(LEFT_W, ROWS * ROW_H)
  for i = #groupRows + 1, ROWS do addGroupRow(i) end
  for _, row in ipairs(groupRows) do
    row:SetSize(LEFT_W, ROW_H)
    row.name:SetPoint("RIGHT", row, "LEFT", STATUS_X - 6, 0)
    at(row.status, "LEFT", STATUS_X, 0)
  end
  at(statsHeader, "TOPLEFT", RIGHT_X, -TOP)
  at(totalsText, "TOPLEFT", RIGHT_X, -TOP - 16)
  at(rateText, "TOPLEFT", RIGHT_X, -TOP - 38)
  for i, key in ipairs(VIEWS) do
    viewButtons[key]:SetSize(VIEW_W, 18)
    at(viewButtons[key], "TOPLEFT", RIGHT_X + (i - 1) * (VIEW_W + 2), -TOP - 58)
  end
  list:SetSize(RIGHT_W, LIST_ROWS * LIST_ROW_H)
  at(list, "TOPLEFT", RIGHT_X, -LIST_TOP)
  listEmpty:SetWidth(RIGHT_W - 12)
  for i = #listRows + 1, LIST_ROWS do addStatRow(i) end
  for _, row in ipairs(listRows) do row:SetSize(RIGHT_W, LIST_ROW_H) end
  at(settingsHeader, "TOPLEFT", RIGHT_X, -SETTINGS_TOP)
  for i, sw in ipairs(settingsOrder) do
    at(sw, "TOPLEFT", RIGHT_X, -SETTINGS_TOP - 18 - (i - 1) * 22)
  end
  Tab.Refresh()
end

function Tab.Build(p)
  p.OmnyResize = resize
  page = p
  buildTiles()
  buildLeft()
  buildSolo()
  buildRight()
  local elapsed = 0
  p:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.5 then return end
    elapsed = 0
    Tab.Refresh()
  end)
  p:SetScript("OnShow", function()
    ns.App.AskGroup()
    Tab.Refresh()
  end)
  ns.App.AskGroup()
  Tab.Refresh()
end
