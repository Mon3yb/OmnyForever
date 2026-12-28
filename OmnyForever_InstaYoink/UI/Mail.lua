-- InstaYoink: the tab's Boss mail sub-tab (Core/Mail.lua). Two pages in one
-- place: the Receipts (how many items are expected, arrived or missing, a
-- click shows only those; where the character is and what happens there; a
-- table of item, dungeon, boss and status) and, on Choose dungeons, every
-- dungeon with a tick: nothing changes before Save choices, Cancel leaves it
-- as it was. Built with the tab's own parts (`kit`, UI/Tab.lua).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local MailView = {}
ns.MailView = MailView

local PAD, TOP = 16, 46
local GOOD, WARN, BAD = { 0.45, 0.86, 0.5 }, { 1, 0.76, 0.32 }, { 1, 0.45, 0.42 }
local METRIC_Y, METRIC_H, METRIC_GAP = TOP + 32, 44, 8
local STRIP_Y, STRIP_H = METRIC_Y + METRIC_H + 10, 30
local TABLE_Y = STRIP_Y + STRIP_H + 10
local ROW_H, HEAD_H = 22, 28
local BOX_H, BOX_GAP, BOX_COLS = 30, 5, 3
local GRID_Y = TOP + 34
local RULES = "Solo only  ·  Blue boss items only  ·  Always yoink wins"

local METRICS = {
  { key = "all", label = "All items", color = C.dim, note = "Every item left in a boss (the last " .. ns.Mail.MAX .. ")." },
  { key = "left", label = "Expected", color = WARN, note = "Left in a boss, not seen in your mailbox yet. The game mails them when "
    .. "you leave the dungeon. Right-click an item to take it off the list." },
  { key = "arrived", label = "Arrived", color = GOOD, note = "Seen in your mailbox." },
  { key = "missing", label = "Missing", color = BAD, note = "Not in the mail at two visits to the mailbox after you left the dungeon. "
    .. "Boss mail then goes off there, unless the rest of that run arrived. Right-click an item to take it off the list." },
}
local STATUS = {}
for _, m in ipairs(METRICS) do STATUS[m.key] = m end

local kit, receipts, choose
local draft -- { [mapID] = ticked } while choosing, nil on the Receipts
local filter, offset = "all", 0
local metrics, rows, boxes, bar = {}, {}, {}, nil
local countText, chooseButton, placeText, placeNote, readyButton, empty
local chosenText, moreText, boxOffset = nil, nil, 0

local function setColor(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end
local function width() return (kit.size()) - 2 * PAD end
local function tableH() local _, h = kit.size() return h - TABLE_Y - 12 end
local function rowCount() return math.max(1, math.floor((tableH() - HEAD_H - 6) / ROW_H)) end
local function boxRows() local _, h = kit.size() return math.max(1, math.floor((h - GRID_Y - 44 + BOX_GAP) / (BOX_H + BOX_GAP))) end

-- The table's columns: x and width by the page's width.
local function columns()
  local w = width() - 24 - 12
  local a, b, c = math.floor(w * 0.36), math.floor(w * 0.24), math.floor(w * 0.27)
  return { { 0, a - 8 }, { a, b - 8 }, { a + b, c - 8 }, { a + b + c, w - a - b - c } }
end

-- The Receipts ------------------------------------------------------------------------------

local function newRow(parent, i)
  local row = CreateFrame("Button", nil, parent)
  row:SetHeight(ROW_H)
  row:SetPoint("TOPLEFT", 12, -HEAD_H - (i - 1) * ROW_H)
  row:SetPoint("RIGHT", parent, "RIGHT", -20, 0)
  Style.Highlight(row, 0.08)
  row.cells = {}
  for n = 1, 4 do
    local t = Style.Text(row, "GameFontHighlightSmall", C.dim)
    t:SetJustifyH("LEFT")
    t:SetWordWrap(false)
    row.cells[n] = t
  end
  row:SetScript("OnEnter", function(self) if self.link then ns.Game.ShowItemTooltip(self, self.link) end end)
  row:SetScript("OnLeave", function() ns.Game.HideTooltip() end)
  row:EnableMouse(true)
  row:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and self.receipt then ns.App.ForgetReceipt(self.receipt) end
  end)
  return row
end

local function placeCells(parent, cells)
  for n, col in ipairs(columns()) do
    cells[n]:ClearAllPoints()
    cells[n]:SetPoint("LEFT", parent, "LEFT", col[1], 0)
    cells[n]:SetWidth(col[2])
  end
end

local function showReceipts()
  local mail = ns.App.Mail()
  if not mail then return end
  local list, counts = mail:Receipts(filter ~= "all" and filter or nil)
  chooseButton.label:SetText("Choose dungeons (" .. mail:CountOn() .. " on)")
  for _, m in ipairs(METRICS) do
    local b = metrics[m.key]
    b.count:SetText(tostring(counts[m.key]))
    b.mark:SetShown(filter == m.key)
  end

  local place, map = ns.App.Place()
  local ready = ns.App.MailReady()
  local state, note, color = nil, nil, C.dim
  if not map then
    state, note = "Outside a dungeon", mail:CountOn() == 0 and "No dungeon is on yet: Choose dungeons."
      or "Works by itself in the dungeons you chose."
  elseif not ns.Mail.Known(map) then
    state, note = "Off", "InstaYoink knows no boss here yet: everything is looted."
  elseif mail:Proof(map) == "bad" and not mail:On(map) then
    state, note, color = "Off", "Mail went missing here. Turn it on again to give it another try.", BAD
  elseif not mail:On(map) then
    state, note = "Off", "Everything is looted. /yoink mail turns it on here."
  elseif ns.Game.InGroup() then
    state, note = "Paused in a group", "In a group everything is looted as usual."
  elseif mail:Proof(map) == "ok" then
    state, note = "On", "Mail confirmed: the window closes by itself. Hold Shift to loot all."
  else
    state, note, color = "On", "Not tested yet: the loot window stays open, take the items or leave them.", WARN
  end
  if not ready then note, color = "Needs Fast Loot and Own auto-loot, or the game loots everything first.", WARN end
  placeText:SetText((map and (ns.App.DungeonName(map) .. "  ·  ") or "") .. state)
  placeNote:SetText(note)
  setColor(placeNote, color)
  placeNote:ClearAllPoints()
  placeNote:SetPoint("RIGHT", ready and -10 or -96, 0)
  readyButton:SetShown(not ready)

  local n = rowCount()
  offset = math.max(0, math.min(offset, #list - n))
  for i = #rows + 1, n do rows[i] = newRow(receipts.table, i) end
  placeCells(receipts.heads, receipts.heads.cells)
  for i, row in ipairs(rows) do
    local e = i <= n and list[offset + i]
    if e then
      local name, quality, link = ns.Game.ItemDisplay(e.link or e.id)
      placeCells(row, row.cells)
      row.link, row.receipt = e.link or link, e
      row.cells[1]:SetText((name or ns.Format.LinkName(e.link)) .. ns.Format.Count(e.count))
      setColor(row.cells[1], Style.QUALITY[quality or 3] or C.text)
      row.cells[2]:SetText(ns.App.DungeonName(e.map))
      setColor(row.cells[2], C.text)
      row.cells[3]:SetText(e.boss or "")
      row.cells[4]:SetText(STATUS[e.state].label)
      setColor(row.cells[4], STATUS[e.state].color)
      row:Show()
    else
      row:Hide()
    end
  end
  bar:SetView(offset, n, #list, n * ROW_H)
  empty:SetShown(#list == 0)
  empty:SetText(counts.all == 0 and "Nothing left for the mail yet. Choose your dungeons, then loot a boss there on your own."
    or "No item with this status.")
end

local function buildReceipts(view)
  receipts = CreateFrame("Frame", nil, view)
  receipts:SetAllPoints()
  local title = Style.Text(receipts, "GameFontNormal", C.text)
  title:SetPoint("TOPLEFT", PAD, -TOP - 4)
  title:SetText("Boss mail receipts")
  local rules = Style.Text(receipts, "GameFontHighlightSmall", C.dim)
  rules:SetPoint("LEFT", title, "RIGHT", 16, 0)
  rules:SetText(RULES)
  chooseButton = Style.PrimaryButton(receipts, "Choose dungeons", 170, 22, function()
    local mail = ns.App.Mail()
    if not mail then return end
    draft, boxOffset = {}, 0
    for map in pairs(mail.db.on) do draft[map] = true end
    MailView.Refresh()
  end)
  kit.at(chooseButton, function() return PAD + width() - 170 end, TOP)
  kit.tooltip(chooseButton, "Choose dungeons", "In a dungeon you tick, the blue items of a boss stay in the corpse and the "
    .. "game mails them to you. Your bags stay free; it stays on until you turn it off.")

  for i, m in ipairs(METRICS) do
    local function w() return math.floor((width() - 3 * METRIC_GAP) / 4) end
    local b = Style.Button(receipts, "", 100, METRIC_H, function()
      filter, offset = m.key, 0
      showReceipts()
    end)
    kit.at(b, function() return PAD + (i - 1) * (w() + METRIC_GAP) end, METRIC_Y, w, METRIC_H)
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT", 12, -7)
    b.label:SetText(m.label)
    setColor(b.label, m.color)
    b.count = Style.Text(b, "GameFontHighlight", C.text)
    b.count:SetPoint("BOTTOMLEFT", 12, 7)
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
    kit.tooltip(b, m.label, m.note)
    metrics[m.key] = b
  end

  local strip = CreateFrame("Frame", nil, receipts)
  kit.at(strip, PAD, STRIP_Y, width, STRIP_H)
  Style.Fill(strip, kit.CARD)
  local edge = Style.Rect(strip, C.accent, "ARTWORK")
  edge:SetPoint("TOPLEFT")
  edge:SetPoint("BOTTOMLEFT")
  edge:SetWidth(2)
  placeText = Style.Text(strip, "GameFontHighlightSmall", C.text)
  placeText:SetPoint("LEFT", 12, 0)
  placeNote = Style.Text(strip, "GameFontHighlightSmall", C.dim)
  placeNote:SetPoint("RIGHT", -10, 0)
  readyButton = Style.Button(strip, "Turn on", 78, 20, function()
    ns.App.SetFastLoot(true)
    ns.App.SetOwnLoot(true)
  end)
  readyButton:SetPoint("RIGHT", -10, 0)
  kit.tooltip(readyButton, "Turn on", "Fast Loot and Own auto-loot (the Loot sub-tab): the game's auto-loot goes off and InstaYoink "
    .. "loots every window itself. Off again puts it back.")

  receipts.table = CreateFrame("Frame", nil, receipts)
  kit.at(receipts.table, PAD, TABLE_Y, width, tableH)
  Style.Fill(receipts.table, kit.CARD)
  Style.Border(receipts.table, C.line)
  receipts.table:EnableMouseWheel(true)
  receipts.table:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 3
    showReceipts()
  end)
  receipts.heads = CreateFrame("Frame", nil, receipts.table)
  receipts.heads:SetPoint("TOPLEFT", 12, -4)
  receipts.heads:SetPoint("RIGHT", receipts.table, "RIGHT", -20, 0)
  receipts.heads:SetHeight(ROW_H)
  receipts.heads.cells = {}
  for n, name in ipairs({ "Item", "Dungeon", "Boss", "Status" }) do
    local t = Style.Text(receipts.heads, "GameFontDisableSmall", C.faint)
    t:SetJustifyH("LEFT")
    t:SetText(name)
    receipts.heads.cells[n] = t
  end
  bar = Style.ScrollBar(receipts.table, 3, 100, function(first)
    offset = first
    showReceipts()
  end)
  bar:SetPoint("TOPRIGHT", -8, -HEAD_H)
  empty = Style.Text(receipts.table, "GameFontHighlightSmall", C.faint)
  empty:SetPoint("TOPLEFT", 12, -HEAD_H - 6)
end

-- Choose dungeons ---------------------------------------------------------------------------

local function showChosen(list)
  local n = 0
  for _, on in pairs(draft) do if on then n = n + 1 end end
  chosenText:SetText("Choose dungeons  ·  " .. n .. " of " .. #list .. " selected")
end

local showChoices

local function newBox(parent)
  local b = CreateFrame("Button", nil, parent)
  Style.Fill(b, kit.CARD)
  b.border = Style.Border(b, C.line)
  Style.Highlight(b, 0.08)
  b.check = Style.Check(b, function(on) b:Pick(on) end)
  b.check:SetPoint("LEFT", 8, 0)
  b.state = Style.Text(b, "GameFontDisableSmall", C.dim)
  b.state:SetPoint("RIGHT", -8, 0)
  b.name = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.name:SetPoint("LEFT", 32, 0)
  b.name:SetPoint("RIGHT", b.state, "LEFT", -6, 0)
  b.name:SetJustifyH("LEFT")
  b.name:SetWordWrap(false)
  function b:Pick(on)
    if self.known and draft then draft[self.map] = on end
    showChoices()
  end
  b:SetScript("OnClick", function(self) self:Pick(not (draft and draft[self.map])) end)
  b:EnableMouseWheel(true)
  b:SetScript("OnMouseWheel", function(_, delta) MailView.ScrollBoxes(delta) end)
  return b
end

showChoices = function()
  local mail = ns.App.Mail()
  if not (mail and draft) then return end
  local list = ns.App.Dungeons()
  local per, w = boxRows(), math.floor((width() - (BOX_COLS - 1) * BOX_GAP) / BOX_COLS)
  local total = math.ceil(#list / BOX_COLS)
  boxOffset = math.max(0, math.min(boxOffset, total - per))
  for i = #boxes + 1, per * BOX_COLS do boxes[i] = newBox(choose) end
  for i, b in ipairs(boxes) do

    local col, row = (i - 1) % BOX_COLS, math.floor((i - 1) / BOX_COLS)
    local d = i <= per * BOX_COLS and list[boxOffset * BOX_COLS + i]
    if d then
      b.map, b.known = d.map, d.known
      b:SetSize(w, BOX_H)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", PAD + col * (w + BOX_GAP), -GRID_Y - row * (BOX_H + BOX_GAP))
      local on, proof = draft[d.map] == true, mail:Proof(d.map)
      b.check:SetTicked(on)
      b.name:SetText(d.name)
      setColor(b.name, d.known and (on and C.text or C.dim) or C.faint)
      local edge = on and C.accent or C.line
      b.border(edge[1], edge[2], edge[3], 1)
      local label = not d.known and "No bosses known" or proof == "ok" and "Confirmed" or proof == "bad" and "Missing" or "New"
      b.state:SetText(label)
      setColor(b.state, not d.known and C.faint or proof == "ok" and GOOD or proof == "bad" and BAD or C.dim)
      b:Show()
    else
      b:Hide()
    end
  end
  moreText:SetText(total > per and "Scroll with the mouse wheel for more."
    or "New: not tested yet, the loot window stays open until mail has arrived once.")
  showChosen(list)
end

function MailView.ScrollBoxes(delta)
  boxOffset = boxOffset - delta
  showChoices()
end

local function buildChoose(view)
  choose = CreateFrame("Frame", nil, view)
  choose:SetAllPoints()
  choose:EnableMouseWheel(true)
  choose:SetScript("OnMouseWheel", function(_, delta) MailView.ScrollBoxes(delta) end)
  chosenText = Style.Text(choose, "GameFontNormal", C.text)
  chosenText:SetPoint("TOPLEFT", PAD, -TOP - 4)
  local rules = Style.Text(choose, "GameFontHighlightSmall", C.dim)
  rules:SetPoint("TOPRIGHT", -PAD, -TOP - 6)
  rules:SetText(RULES)
  local save = Style.PrimaryButton(choose, "Save choices", 104, 22, function()
    local mail, choice = ns.App.Mail(), draft
    draft = nil
    for map in pairs(mail and mail.db.on or {}) do if not choice[map] then choice[map] = false end end
    ns.App.SetMail(choice)
    MailView.Refresh()
  end)
  save:SetPoint("BOTTOMRIGHT", -PAD, 12)
  local cancel = Style.Button(choose, "Cancel", 74, 22, function()
    draft = nil
    MailView.Refresh()
  end)
  cancel:SetPoint("RIGHT", save, "LEFT", -6, 0)
  moreText = Style.Text(choose, "GameFontHighlightSmall", C.dim)
  moreText:SetPoint("BOTTOMLEFT", PAD, 17)
end

-- Builds the sub-tab into `view`; tabKit: { at, tooltip, size, CARD } (UI/Tab.lua).
function MailView.Build(view, tabKit)
  kit = tabKit
  buildReceipts(view)
  buildChoose(view)
end

-- Shows it as it is now.
function MailView.Refresh()
  if not receipts then return end
  receipts:SetShown(draft == nil)
  choose:SetShown(draft ~= nil)
  if draft then showChoices() else showReceipts() end
end
