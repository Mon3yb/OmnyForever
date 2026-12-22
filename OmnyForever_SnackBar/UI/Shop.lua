-- SnackBar: the Shopping sub-tab (UI/Tab.lua shows it). A table of the Snacks
-- of every Setup, each once: how many are in the bags and the bank, the Want
-- (typed here), what is missing and about what it costs (Auctionator's last
-- scan), closed by a Total row. Below, the button that writes the Shopping List.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Shopping = ns.Shopping

local Shop = {}
ns.Shop = Shop

local PAD = 16
local HEAD_Y, ROWS_Y, FOOT_H, ROW_H = 40, 58, 46, 30
local MAX_W = 760 -- on a wide page the numbers stay near the names
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"
-- The columns: how far their right edge is from the row's, and their width.
local COLUMNS = {
  { key = "bags", label = "Bags", right = 320, width = 48 }, { key = "bank", label = "Bank", right = 264, width = 48 },
  { key = "want", label = "Want", right = 204, width = 40 }, { key = "buy", label = "Buy", right = 128, width = 60 },
  { key = "cost", label = "About", right = 8, width = 104 },
}

local view, body, bar, totalRow, sum, empty, more, filter, send
local rows = {}
local offset, visible = 0, 1
local onlyMissing = false

-- Keeps what was typed into a Want box, for the Snack it was typed for (the
-- row may show another by now). False when nothing was being typed.
local function keep(box)
  local id = box.editing
  if not id then return false end
  box.editing = nil
  ns.App.SetWant(id, tonumber(box:GetText()) or 0)
  return true
end

-- Keeps every number still being typed (before the page goes or is used).
function Shop.Commit()
  for _, row in ipairs(rows) do
    if keep(row.want) then row.want:ClearFocus() end
  end
end

local function setColor(text, color) text:SetTextColor(color[1], color[2], color[3]) end

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function createWant(row, column)
  local box = CreateFrame("EditBox", nil, row)
  box.wantBox = true
  box:SetSize(column.width, 19)
  box:SetPoint("RIGHT", -column.right, 0)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  box:SetFontObject("GameFontHighlightSmall")
  box:SetJustifyH("CENTER")
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(3)
  box:SetScript("OnEditFocusGained", function(self)
    self.editing = row.itemID
    self:HighlightText()
  end)
  box:SetScript("OnEditFocusLost", function(self)
    self:HighlightText(0, 0)
    if keep(self) then ns.Tab.Refresh() end
  end)
  box:SetScript("OnEnterPressed", function(self)
    if keep(self) then ns.Tab.Refresh() end
    self:ClearFocus()
  end)
  box:SetScript("OnEscapePressed", function(self)
    self.editing = nil
    self:ClearFocus()
    ns.Tab.Refresh()
  end)
  tooltip(box, "How many you want to carry", "The same in every Setup of this character. Empty: never on the shopping list.")
  row.want = box
end

-- The i-th row on screen (created on first use: a bigger page has more).
local function rowAt(i)
  local row = rows[i]
  if row then return row end
  row = CreateFrame("Frame", nil, body)
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW_H)
  row:SetHeight(ROW_H)
  Style.Fill(row, { 1, 1, 1, 0.025 }):SetShown(i % 2 == 1)
  row.icon = Style.Icon(row, 22)
  row.icon:SetPoint("LEFT", 4, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", 34, 0)
  row.name:SetPoint("RIGHT", -(COLUMNS[1].right + COLUMNS[1].width + 8), 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  for _, column in ipairs(COLUMNS) do
    if column.key == "want" then createWant(row, column)
    else
      local text = Style.Text(row, "GameFontHighlightSmall", C.dim)
      text:SetPoint("RIGHT", -column.right, 0)
      text:SetWidth(column.width)
      text:SetJustifyH("RIGHT")
      text:SetWordWrap(false)
      row[column.key] = text
    end
  end
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)) then
      GameTooltip:AddLine(self.name:GetText(), 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = row
  return row
end

local function money(copper) return Style.Coins(Shopping.Money(copper)) end

local function fill(row, r)
  row.itemID = r.itemID
  row.icon.icon:SetTexture(r.icon or QUESTION_MARK)
  row.name:SetText(r.name or ("item " .. r.itemID))
  setColor(row.name, Style.QUALITY[r.quality or 1] or C.text)
  row.bags:SetText(tostring(r.bags))
  setColor(row.bags, r.bags > 0 and C.text or C.dim)
  row.bank:SetText(r.bank > 0 and tostring(r.bank) or "-")
  if not row.want.editing then row.want:SetText(r.want > 0 and tostring(r.want) or "") end
  row.buy:SetText(r.missing > 0 and r.notSold and "not sold" or tostring(r.missing))
  setColor(row.buy, r.missing > 0 and not r.notSold and C.warn or C.dim)
  row.cost:SetText(r.cost and money(r.cost) or (r.missing > 0 and not r.notSold and "no price") or "-")
end

function Shop.Refresh()
  local all = ns.App.ShoppingRows()
  local list = all
  if onlyMissing then
    list = {}
    for _, r in ipairs(all) do if r.missing > 0 then list[#list + 1] = r end end
  end
  offset = math.max(0, math.min(offset, #list - visible))
  -- A number being typed for a Snack that leaves its row is kept first; the
  -- rows are then read anew with it.
  for i, row in ipairs(rows) do
    local r = i <= visible and list[offset + i]
    if row.want.editing and row.want.editing ~= (r and r.itemID) then
      Shop.Commit()
      return Shop.Refresh()
    end
  end
  for i = 1, math.max(#rows, math.min(visible, #list)) do
    local row, r = rowAt(i), i <= visible and list[offset + i] or nil
    row:SetShown(r ~= nil)
    if r then fill(row, r) else row.itemID = nil end
  end
  bar:SetView(offset, visible, #list, visible * ROW_H)
  local below = #list - offset - visible
  more:SetText(below > 0 and (below .. " more: scroll with the mouse wheel") or "")
  empty:SetText(#all == 0 and "No Snacks yet. Add them to a Setup first." or "Nothing is missing.")
  empty:SetShown(#list == 0)

  -- The Total row closes the table: right below its last row.
  local total = Shopping.Total(all)
  totalRow:SetShown(#list > 0 and total.wanted > 0)
  totalRow:ClearAllPoints()
  totalRow:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -math.min(visible, #list) * ROW_H)
  totalRow.buy:SetText(tostring(total.items))
  setColor(totalRow.buy, total.items > 0 and C.warn or C.text)
  totalRow.cost:SetText(total.cost > 0 and money(total.cost) or (total.buy > 0 and "no price") or "-")
  local text = ""
  if total.wanted == 0 then text = "Type how many you want to carry."
  elseif total.buy == 0 then text = "You have everything you want."
  elseif total.cost > 0 and total.unpriced > 0 then
    text = "The total leaves out " .. total.unpriced .. (total.unpriced == 1 and " Snack" or " Snacks") .. " without a price."
  end
  sum:SetText(text)
  setColor(filter.label, onlyMissing and C.accent or C.dim)
  filter.mark:SetShown(onlyMissing)
  setColor(send.label, total.buy > 0 and ns.Auction.Available() and C.accent or C.dim)
end

-- Lays the page out for a view of w x h.
function Shop.Layout(w, h)
  local width = math.min(MAX_W, w - 2 * PAD - 8)
  visible = math.max(1, math.floor((h - ROWS_Y - FOOT_H - 18) / ROW_H) - 1) -- one is the Total row
  body:SetSize(width, visible * ROW_H)
  totalRow:SetWidth(width)
  view.head:SetWidth(width)
  view.foot:SetWidth(width)
end

-- Builds the page into `frame` (once).
function Shop.Build(frame)
  view = frame
  local head = CreateFrame("Frame", nil, view)
  view.head = head
  head:SetPoint("TOPLEFT", PAD, 0)
  head:SetHeight(ROWS_Y)
  local intro = Style.Text(head, "GameFontHighlightSmall", C.dim)
  intro:SetPoint("TOPLEFT", 0, -14)
  intro:SetText("What you want to carry, from every Setup.")
  filter = Style.Button(head, "Only missing", 96, 22, function()
    Shop.Commit()
    onlyMissing, offset = not onlyMissing, 0
    ns.Tab.Refresh()
  end)
  filter:SetPoint("TOPRIGHT", 0, -9)
  filter.mark = Style.Rect(filter, C.accent, "OVERLAY")
  filter.mark:SetPoint("BOTTOMLEFT", 1, 1)
  filter.mark:SetPoint("BOTTOMRIGHT", -1, 1)
  filter.mark:SetHeight(2)
  local name = Style.Text(head, "GameFontDisableSmall", C.faint)
  name:SetPoint("TOPLEFT", 34, -HEAD_Y)
  name:SetText("Snack")
  for _, column in ipairs(COLUMNS) do
    local label = Style.Text(head, "GameFontDisableSmall", C.faint)
    label:SetPoint("TOPRIGHT", -column.right, -HEAD_Y)
    label:SetWidth(column.width)
    label:SetJustifyH(column.key == "want" and "CENTER" or "RIGHT")
    label:SetText(column.label)
  end

  body = CreateFrame("Frame", nil, view)
  body:SetPoint("TOPLEFT", PAD, -ROWS_Y)
  body:EnableMouseWheel(true)
  body:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 2
    Shop.Refresh()
  end)
  bar = Style.ScrollBar(view, 3, 100)
  bar:SetPoint("TOPLEFT", body, "TOPRIGHT", 3, 0)
  more = Style.Text(view, "GameFontDisableSmall", C.faint)
  more:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -ROW_H - 3) -- below the Total row
  empty = Style.Text(view, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOPLEFT", body, "TOPLEFT", 4, -8)

  totalRow = CreateFrame("Frame", nil, view)
  totalRow:SetHeight(ROW_H)
  local above = Style.Rect(totalRow, C.dim, "BORDER")
  above:SetPoint("TOPLEFT")
  above:SetPoint("TOPRIGHT")
  above:SetHeight(1)
  local label = Style.Text(totalRow, "GameFontHighlightSmall", C.text)
  label:SetPoint("LEFT", 34, 0)
  label:SetText("Total")
  for _, column in ipairs(COLUMNS) do
    if column.key == "buy" or column.key == "cost" then
      local text = Style.Text(totalRow, "GameFontHighlightSmall", C.text)
      text:SetPoint("RIGHT", -column.right, 0)
      text:SetWidth(column.width)
      text:SetJustifyH("RIGHT")
      totalRow[column.key] = text
    end
  end

  local foot = CreateFrame("Frame", nil, view)
  view.foot = foot
  foot:SetPoint("BOTTOMLEFT", PAD, 0)
  foot:SetHeight(FOOT_H)
  local line = Style.Rect(foot, C.line, "BORDER")
  line:SetPoint("TOPLEFT")
  line:SetPoint("TOPRIGHT")
  line:SetHeight(1)
  sum = Style.Text(foot, "GameFontHighlightSmall", C.text)
  sum:SetPoint("LEFT", 0, 0)
  send = Style.Button(foot, "Send to Auctionator", 150, 24, function()
    Shop.Commit() -- a number still being typed counts
    ns.App.WriteShoppingList()
    ns.Tab.Refresh()
  end)
  send:SetPoint("RIGHT", 0, 0)
  tooltip(send, "Send to Auctionator", "Puts what is missing on the Auctionator shopping list '" .. Shopping.LIST
    .. "', in place of the last one. Needs Auctionator. Also: /snack shop.")
end
