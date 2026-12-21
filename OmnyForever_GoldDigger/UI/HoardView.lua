-- GoldDigger: the Hoard, a sub-tab of its Module Tab (UI/Tab.lua), in the
-- left column:
--   the card   the Hoard's worth big, the net worth (with the Ledger's gold)
--              at the right; below it a table: per character (and all of
--              them) what its bags, its bank, its mail and all are worth. Each of
--              these cells is a filter: a click shows the items behind it,
--              a second click everything again. More than MAX_CHARACTERS
--              characters scroll with the mouse wheel
--   the items  one row per item, the most valuable first: name, how many in
--              bags, bank and mail, the worth of one, its price source, the worth
--              of all with a bar as wide as its share of what is shown
-- The valuing is done again only when something changed (HoardView.Stale)
-- or while the client does not know every item yet.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local PlaceText, RowText = Style.PlaceText, Style.RowText

local HoardView = {}
ns.HoardView = HoardView

-- The card (y: px down from its top; x for the 500 px column, moved by `extra`).
local IN = 16 -- where its texts start
local STATE_Y, TOTAL_Y, NET_Y, HEADS_Y, RULE_Y, MATRIX_Y = 14, 28, 33, 60, 74, 76
local ROW_H, GAP = 18, 2
local MATRIX_BOTTOM = 10 -- below its last row
local MAX_CHARACTERS = 5 -- rows, below the one of all characters
local EMPTY_H = 128
local CELL_W, CELL_IN = 80, 4
local CELLS = {
  { key = "bags", place = "bags", label = "BAGS", x = 158 },
  { key = "bank", place = "bank", label = "BANK", x = 240 },
  { key = "mail", place = "mail", label = "MAIL", x = 322 },
  { key = "total", label = "TOTAL", x = 404 },
}
local NAME_W = 138
-- The items (x from the row's left; the name gets `extra`, the rest moves by it).
local ITEMS_GAP, HEAD_H = 8, 18 -- between card and header; the header's height
local ICON_X, ITEM_X, ITEM_W = 16, 36, 122
local COLUMNS = {
  { key = "bags", label = "BAGS", right = 192, width = 32 },
  { key = "bank", label = "BANK", right = 226, width = 32 },
  { key = "mail", label = "MAIL", right = 258, width = 30 },
  { key = "each", label = "EACH", right = 338, width = 76 },
  { key = "value", label = "VALUE", right = 478, width = 80 },
}
local TAG_RIGHT, SHARE_X, SHARE_W = 390, 398, 80
local WHEEL_STEP = 3 -- rows one notch of the mouse wheel scrolls

local frame, card, header, scroll, content, itemsBar, emptyText, noteRow
local matrix, rows = {}, {} -- the card's table rows (1: all characters), the item rows
local left, top, listW, extra, bottom = 0, 0, 500, 0, 0 -- the column (HoardView.Layout)
local hoard, stale = nil, true -- what is shown (App.Hoard; nil: no Syndicator), whether it is out of date
local character, place -- the chosen filter; nil: all characters, all places
local offset, characterOffset = 0, 0 -- item rows, character rows scrolled away

local function money(copper) return Style.Coins(ns.Format.Money(copper)) end
local function paint(text, color) text:SetTextColor(color[1], color[2], color[3]) end
local function count(n, noun) return n .. " " .. noun .. (n == 1 and "" or "s") end

-- An invisible frame over `text` that shows a tooltip under the mouse;
-- lines() gives its lines.
local function hover(parent, text, title, lines)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("TOPLEFT", text, "TOPLEFT")
  f:SetPoint("BOTTOMRIGHT", text, "BOTTOMRIGHT")
  f:EnableMouse(true)
  f:SetScript("OnEnter", function(self) ns.Game.ShowTextTooltip(self, title, lines()) end)
  f:SetScript("OnLeave", ns.Game.HideTooltip)
end

-- The card ----------------------------------------------------------------------

-- The characters whose bank Syndicator never saw.
local function unseenBanks()
  local names = {}
  for _, c in ipairs(hoard and hoard.characters or {}) do
    if c.bank == nil then names[#names + 1] = c.character end
  end
  return names
end

-- A click on a cell: only what is behind it; on the chosen one: everything.
local function choose(row, cell)
  local isChosen = character == row.character and place == cell.place
  character, place = nil, nil
  if not isChosen then character, place = row.character, cell.place end
  offset, stale = 0, true
  ns.Game.HideTooltip()
  HoardView.Refresh()
end

-- The mouse over a bank cell says when a bank is missing in it.
local function showCellTooltip(button)
  if button.cell.key ~= "bank" then return end
  local who = button.row.character
  if who then
    if button.unseen then
      ns.Game.ShowTextTooltip(button, "Bank not seen", { "Open the bank on " .. who .. " once and it is counted." })
    end
    return
  end
  local names = unseenBanks()
  if #names > 0 then ns.Game.ShowTextTooltip(button, "Bank", { "Not seen yet: " .. table.concat(names, ", ") }) end
end

local function newMatrixRow(i)
  local row = CreateFrame("Frame", nil, card.full)
  row:SetPoint("TOPLEFT", 0, -MATRIX_Y - (i - 1) * (ROW_H + GAP))
  row:SetHeight(ROW_H)
  row.name = RowText(row, C.text, "LEFT", IN, -4, NAME_W)
  row.cells = {}
  for _, cell in ipairs(CELLS) do
    local b = CreateFrame("Button", nil, row)
    b:SetSize(CELL_W, ROW_H)
    b.row, b.cell = row, cell
    b.fill = Style.Fill(b, C.openRow)
    b.border = Style.Border(b, C.accent)
    Style.Highlight(b, 0.08)
    b.text = Style.Text(b, "GameFontHighlightSmall", C.text)
    b.text:SetPoint("TOPRIGHT", -CELL_IN, -4)
    b:SetScript("OnClick", function(self) if not self.unseen then choose(row, cell) end end)
    b:SetScript("OnEnter", showCellTooltip)
    b:SetScript("OnLeave", ns.Game.HideTooltip)
    row.cells[cell.key] = b
  end
  return row
end

local function layoutMatrixRow(row)
  row:SetWidth(listW)
  row.name:SetWidth(NAME_W + extra)
  for _, cell in ipairs(CELLS) do
    row.cells[cell.key]:ClearAllPoints()
    row.cells[cell.key]:SetPoint("TOPLEFT", cell.x + extra, 0)
  end
end

-- Row i of the table: `who` (nil: all characters) and its `sums` { bags,
-- bank (nil: never seen), mail, total }.
local function setMatrixRow(i, who, sums)
  local row = matrix[i]
  if not row then
    row = newMatrixRow(i)
    matrix[i] = row
  end
  layoutMatrixRow(row)
  row.character = who
  row.name:SetText(who or "All characters")
  paint(row.name, character == who and C.accent or C.text)
  for _, cell in ipairs(CELLS) do
    local b, copper = row.cells[cell.key], sums[cell.key]
    local isChosen = character == who and place == cell.place
    b.unseen, b.chosen = copper == nil, isChosen
    b.text:SetText(copper and money(copper) or "not seen")
    paint(b.text, copper and C.text or C.faint)
    b.fill:SetShown(isChosen)
    b.border(C.accent[1], C.accent[2], C.accent[3], isChosen and 1 or 0)
  end
  row:Show()
end

-- The card without a Hoard: what is missing and what to do.
local function showEmpty(title, text)
  card:SetHeight(EMPTY_H)
  card.full:Hide()
  card.empty:Show()
  card.state:SetText("HOARD")
  card.emptyTitle:SetText(title)
  card.emptyText:SetText(text)
end

-- Fills the card; returns its height.
local function refreshCard()
  local characters = hoard.characters
  local shown = math.min(#characters, MAX_CHARACTERS)
  characterOffset = math.max(0, math.min(characterOffset, #characters - shown))
  card.empty:Hide()
  card.full:Show()
  card.state:SetText("HOARD \194\183 " .. count(#characters, "character"):upper()
    .. (hoard.loading and " \194\183 LOADING PRICES" or ""))
  card.total:SetText(money(hoard.total))
  card.net:SetText(money(ns.App.Gold() + hoard.total))
  for _, cell in ipairs(CELLS) do paint(card.heads[cell.key], place == cell.place and C.accent or C.faint) end
  local bank = #unseenBanks() < #characters and hoard.bank or nil
  setMatrixRow(1, nil, { bags = hoard.bags, bank = bank, mail = hoard.mail, total = hoard.total })
  for i = 1, shown do
    local c = characters[characterOffset + i]
    setMatrixRow(1 + i, c.character, c)
  end
  for i = shown + 2, #matrix do matrix[i]:Hide() end
  card.bar:SetView(characterOffset, shown, #characters, shown * (ROW_H + GAP) - GAP)
  local height = MATRIX_Y + (1 + shown) * (ROW_H + GAP) + MATRIX_BOTTOM
  card:SetHeight(height)
  return height
end

local function buildCard()
  card = CreateFrame("Frame", nil, frame)
  Style.Fill(card, C.bg)
  Style.Border(card, C.line)
  frame.hoardCard = card
  card.matrix = matrix
  card.state = RowText(card, C.dim, "LEFT", IN, -STATE_Y, 300)
  card.full = CreateFrame("Frame", nil, card)
  card.full:SetAllPoints()
  card.total = Style.Text(card.full, Style.Font("GameFontHighlightHuge", "GameFontHighlightLarge"), C.text)
  card.total:SetPoint("TOPLEFT", IN, -TOTAL_Y)
  hover(card.full, card.total, "Hoard", function()
    return { "What your characters hold in bags, bank and mail, at today's prices.",
      "Each item at its auction house or vendor price, whichever is higher;", "a soulbound one at its vendor price." }
  end)
  local label = Style.Text(card.full, "GameFontHighlightSmall", C.dim)
  label:SetPoint("TOPRIGHT", -IN, -STATE_Y)
  label:SetText("NET WORTH")
  card.net = Style.Text(card.full, "GameFontHighlight", C.text)
  card.net:SetPoint("TOPRIGHT", -IN, -NET_Y)
  hover(card.full, card.net, "Net worth", function()
    return { "Gold " .. money(ns.App.Gold()), "Hoard " .. money(hoard and hoard.total or 0) }
  end)
  card.heads = {}
  for _, cell in ipairs(CELLS) do
    card.heads[cell.key] = RowText(card.full, C.faint, "RIGHT", 0, -HEADS_Y, CELL_W - CELL_IN)
    card.heads[cell.key]:SetText(cell.label)
  end
  hover(card.full, card.heads.bank, "Bank", function() return { "As of each character's last visit to its bank." } end)
  hover(card.full, card.heads.mail, "Mail", function()
    return { "As of each character's last visit to a mailbox,", "and what your characters sent each other since." }
  end)
  card.rule = Style.Rect(card.full, C.line)
  card.rule:SetPoint("TOPLEFT", IN, -RULE_Y)
  card.rule:SetHeight(1)
  card.bar = Style.ScrollBar(card.full, 3, ROW_H)
  card.bar:SetPoint("TOPRIGHT", -7, -MATRIX_Y - ROW_H - GAP)
  card:EnableMouseWheel(true)
  card:SetScript("OnMouseWheel", function(_, delta)
    characterOffset = characterOffset + (delta > 0 and -1 or 1) -- kept inside by refreshCard
    ns.Game.HideTooltip()
    HoardView.Refresh()
  end)

  card.empty = CreateFrame("Frame", nil, card)
  card.empty:SetAllPoints()
  card.emptyTitle = Style.Text(card.empty, "GameFontHighlight", C.text)
  card.emptyTitle:SetPoint("TOPLEFT", IN, -34)
  card.emptyText = Style.Text(card.empty, "GameFontHighlightSmall", C.dim)
  card.emptyText:SetPoint("TOPLEFT", IN, -54)
  card.emptyText:SetJustifyH("LEFT")
end

-- The items ---------------------------------------------------------------------

local function onWheel(_, delta)
  offset = offset + (delta > 0 and -WHEEL_STEP or WHEEL_STEP) -- kept inside the list by refreshItems
  ns.Game.HideTooltip()
  HoardView.Refresh()
end

local function newRow()
  local row = CreateFrame("Frame", nil, content)
  row:SetHeight(ROW_H)
  row.fill = Style.Fill(row, C.bg)
  row.share = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.15 })
  row.share:SetHeight(10)
  row.icon = Style.Icon(row, 14)
  row.icon:SetPoint("LEFT", ICON_X, 0)
  row.name = RowText(row, C.text, "LEFT", ITEM_X, -4, ITEM_W)
  row.texts = {}
  for _, col in ipairs(COLUMNS) do
    row.texts[col.key] = RowText(row, col.key == "value" and C.text or C.dim, "RIGHT", col.right, -4, col.width)
  end
  row.source = Style.SourceTag(row)
  row.hoardItem = true
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  row:SetScript("OnLeave", ns.Game.HideTooltip)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", onWheel)
  return row
end

local function layoutRow(row)
  row:SetWidth(listW)
  row.name:SetWidth(ITEM_W + extra)
  row.share:ClearAllPoints()
  row.share:SetPoint("TOPLEFT", SHARE_X + extra, -4)
  row.source:ClearAllPoints()
  row.source:SetPoint("RIGHT", row, "LEFT", TAG_RIGHT + extra, 0)
  for _, col in ipairs(COLUMNS) do PlaceText(row, row.texts[col.key], "RIGHT", col.right + extra, -4, col.width) end
end

local function fillRow(row, item, number)
  row.link = item.link
  local fill = number % 2 == 0 and C.evenRow or C.bg
  row.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1)
  row.icon.icon:SetTexture(ns.Game.ItemIcon(item.id))
  row.name:SetText(item.link or ("item " .. item.id))
  for _, at in ipairs(ns.Hoard.PLACES) do row.texts[at]:SetText(item[at] > 0 and tostring(item[at]) or "") end
  row.texts.each:SetText(money(item.each))
  row.texts.value:SetText(money(item.value))
  row.source:SetSource(item.source)
  row.share:SetWidth(math.max(1, math.floor(SHARE_W * item.share + 0.5)))
end

-- The items below the card, from `y` (px down from the page's top) on; the
-- last line says how many have no price.
local function refreshItems(y)
  local rowsTop = y + HEAD_H
  local listH = bottom - rowsTop
  header:ClearAllPoints()
  header:SetPoint("TOPLEFT", left, -y)
  scroll:ClearAllPoints()
  scroll:SetPoint("TOPLEFT", left, -rowsTop)
  scroll:SetSize(listW, listH)
  content:SetSize(listW, listH)

  local items = hoard.items
  local fits = math.max(1, math.floor((listH + GAP) / (ROW_H + GAP)))
  local lines = math.max(1, #items) + (hoard.worthless > 0 and 1 or 0) -- without an item: the line that says so
  offset = math.max(0, math.min(offset, lines - fits))
  local last = math.min(offset + fits, #items)
  for i = offset + 1, last do
    local n = i - offset
    if not rows[n] then
      rows[n] = newRow()
      rows[n]:SetPoint("TOPLEFT", 0, -(n - 1) * (ROW_H + GAP))
    end
    if rows[n].layoutW ~= listW then
      layoutRow(rows[n])
      rows[n].layoutW = listW
    end
    fillRow(rows[n], items[i], i)
    rows[n]:Show()
  end
  for n = last - offset + 1, #rows do rows[n]:Hide() end

  emptyText:SetShown(#items == 0)
  emptyText:SetText(hoard.waiting > 0 and "Loading prices..." or "Nothing with a price here.")
  noteRow:SetShown(hoard.worthless > 0 and lines <= offset + fits)
  noteRow:ClearAllPoints()
  noteRow:SetPoint("TOPLEFT", #items == 0 and ICON_X or ITEM_X, -(lines - 1 - offset) * (ROW_H + GAP) - 4)
  noteRow:SetText(count(hoard.worthless, "item") .. " without a price " .. (hoard.worthless == 1 and "is" or "are")
    .. " not counted.")
  itemsBar:SetView(offset, fits, lines, listH)
end

local function buildItems()
  header = CreateFrame("Frame", nil, frame)
  header:SetHeight(HEAD_H)
  local line = Style.Rect(header, C.line)
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  RowText(header, C.faint, "LEFT", ITEM_X, -3, ITEM_W):SetText("ITEM")
  header.texts = {}
  for _, col in ipairs(COLUMNS) do
    header.texts[col.key] = RowText(header, C.faint, "RIGHT", col.right, -3, col.width)
    header.texts[col.key]:SetText(col.label)
  end
  scroll = CreateFrame("ScrollFrame", nil, frame)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", onWheel)
  content = CreateFrame("Frame", nil, scroll)
  scroll:SetScrollChild(content)
  frame.hoardList = scroll
  itemsBar = Style.ScrollBar(frame, 3, 100)
  itemsBar:SetPoint("TOPRIGHT", scroll, "TOPRIGHT")
  emptyText = Style.Text(content, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", ICON_X, -4)
  noteRow = Style.Text(content, "GameFontHighlightSmall", C.dim)
end

-- The view ----------------------------------------------------------------------

-- What is shown is out of date: valued again at the next Refresh.
function HoardView.Stale() stale = true end

-- Whether `who` is one of the Hoard's characters.
local function holds(who)
  for _, c in ipairs(hoard.characters) do
    if c.character == who then return true end
  end
  return false
end

-- Shows the Hoard as it is now (Tab.Refresh, while the sub-tab is open).
function HoardView.Refresh()
  if stale or (hoard and hoard.loading) then
    stale = false
    hoard = ns.App.Hoard({ character = character, place = place })
    if hoard and character and not holds(character) then -- deleted in Syndicator meanwhile
      character, place = nil, nil
      hoard = ns.App.Hoard()
    end
  end
  local isFull = hoard ~= nil and #hoard.characters > 0
  header:SetShown(isFull)
  scroll:SetShown(isFull)
  if isFull then
    refreshItems(top + refreshCard() + ITEMS_GAP)
    return
  end
  itemsBar:Hide()
  if hoard then
    showEmpty("Nothing recorded yet", "Log in a character. Open its bank and a mailbox once and they are counted too.")
  else
    showEmpty("Hoard needs Syndicator", "The AddOn Syndicator records what your characters hold in bags, bank and mail. "
      .. "Install and enable it, then log in each character once and open its bank and a mailbox.")
  end
end

-- The view's place on the page: its left and top, its width (`moved` px
-- more than on the Core's page) and its lower end. Refresh fills it.
function HoardView.Layout(x, y, width, moved, lowerEnd)
  left, top, listW, extra, bottom = x, y, width, moved, lowerEnd
  card:ClearAllPoints()
  card:SetPoint("TOPLEFT", left, -top)
  card:SetWidth(listW)
  card.rule:SetWidth(listW - 2 * IN)
  card.emptyText:SetWidth(listW - 2 * IN)
  for _, cell in ipairs(CELLS) do
    PlaceText(card, card.heads[cell.key], "RIGHT", cell.x + CELL_W - CELL_IN + extra, -HEADS_Y, CELL_W - CELL_IN)
  end
  header:SetWidth(listW)
  for _, col in ipairs(COLUMNS) do PlaceText(header, header.texts[col.key], "RIGHT", col.right + extra, -3, col.width) end
end

-- Builds the view into `parent`, its sub-tab's frame over the page.
function HoardView.Build(parent)
  frame = parent
  buildCard()
  buildItems()
end
