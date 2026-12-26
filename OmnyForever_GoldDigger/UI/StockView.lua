-- GoldDigger: the page Stock (the Hoard, Core/Hoard.lua): at the left what
-- everyone and each character holds, in all and in bags, bank and mail; each
-- line is a filter for the items at the right, icons with what they are worth, the most
-- valuable or the rarest first, or in a view of their own the ignored ones (Item Exceptions); a box searches
-- both by name. The wheel or a drag of the bar scrolls both. The valuing is done again only
-- when something changed (StockView.Stale) or while the client does not know
-- every item yet.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local StockView = {}
ns.StockView = StockView

local PAD, LIST_W, ROW_H, GROUP_GAP, GAP = 16, 230, 24, 10, 24
local HEAD_H, NOTE_H = 40, 18
local VIEW_W, IGNORED_W, ORDER_W = 46, 78, 56
local SEARCH_MIN, SEARCH_MAX = 90, 180 -- the search box: as wide as the page has room
local PLACES = { { key = "bags", label = "Bags" }, { key = "bank", label = "Bank" }, { key = "mail", label = "Mail" } }

local frame, list, grid, bar, total, totalNote, note, noteButton, missing
local views = {} -- the buttons Items and Ignored
local view = "items" -- or "ignored" (this load)
local order -- the button that names the order
local box, none -- the search, and what is said when it finds nothing
local search = "" -- what is typed there
local found = {} -- the items shown: those of the view the search finds
local rows = {}
local size = { w = OmnyForever.PAGE_W, h = OmnyForever.PAGE_H, top = 0 }
local hoard, stale = nil, true -- what is shown (App.Hoard; nil: no Syndicator), whether it is out of date
local character, place -- the chosen filter; nil: everyone, every place
local offset = 0 -- lines scrolled away at the left
local all = {} -- the lines at the left as last read
local drawnFrom, drawnLines -- which of them are drawn: the offset, how many

local function choose(row)
  if row.unseen then return end
  if character == row.character and place == row.place then character, place = nil, nil -- a second click: everything again
  else character, place = row.character, row.place end
  stale = true
  ns.Game.HideTooltip()
  StockView.Refresh()
end

local function onWheel(_, delta)
  offset = offset + (delta > 0 and -1 or 1) -- kept inside by drawList
  ns.Game.HideTooltip()
  StockView.Refresh()
end

local WHEN = { bank = "As of the last visit to the bank.", mail = "As of the last visit to a mailbox, and what your characters sent each other since." }

local function rowAt(i)
  local row = rows[i]
  if not row then
    row = Style.Area(list, choose, true)
    row:SetSize(LIST_W, ROW_H)
    row.name = Style.Line(row, "GameFontHighlightSmall", C.text, 8, 7, 130)
    row.value = Style.Line(row, "GameFontHighlightSmall", C.text, LIST_W - 8, 7, 90, "RIGHT")
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", onWheel)
    Style.Tip(row, function(self)
      if self.unseen then return "Bank not seen", { "Open the bank on " .. self.character .. " once and it is counted." } end
      if self.place == "bank" and self.missing then return "Bank", { WHEN.bank, "Not seen yet: " .. self.missing } end
      if WHEN[self.place] then return self.place == "bank" and "Bank" or "Mail", { WHEN[self.place] } end
    end)
    rows[i] = row
  end
  return row
end

-- The lines at the left: everyone, then each character, the richest first.
-- A place where nothing lies is left out for a character, a bank never seen is said.
local function lines()
  local out, unseen = {}, {}
  for _, c in ipairs(hoard.characters) do
    if c.bank == nil then unseen[#unseen + 1] = c.character end
  end
  out[1] = { name = "Everyone", value = hoard.total }
  for _, p in ipairs(PLACES) do
    out[#out + 1] = { name = p.label, place = p.key, value = hoard[p.key], inner = true,
      missing = p.key == "bank" and #unseen > 0 and table.concat(unseen, ", ") or nil }
  end
  for _, c in ipairs(hoard.characters) do
    out[#out + 1] = { name = c.character, character = c.character, value = c.total, first = true }
    for _, p in ipairs(PLACES) do
      if c[p.key] == nil or c[p.key] > 0 then
        out[#out + 1] = { name = p.label, character = c.character, place = p.key, value = c[p.key], inner = true }
      end
    end
  end
  return out
end

local function drawList(again)
  local h = size.h - size.top - 12 - PAD
  local function heightFrom(first)
    local y, n = 0, 0
    for i = first, #all do
      local need = ROW_H + 2 + (all[i].first and i > first and GROUP_GAP or 0)
      if y + need - 2 > h then break end
      y, n = y + need, n + 1
    end
    return n
  end
  local most = math.max(0, #all - 1)
  while most > 0 and most - 1 + heightFrom(most) >= #all do most = most - 1 end -- the last line is in view: no further
  offset = math.max(0, math.min(offset, most))
  local fits, y = heightFrom(offset + 1), 0
  bar:SetView(offset, #all - most, #all, h) -- by the last page: the gaps make `fits` vary, and a drag must reach the end
  if not again and offset == drawnFrom and fits == drawnLines then return end
  drawnFrom, drawnLines = offset, fits
  for i = 1, fits do
    local row, line = rowAt(i), all[offset + i]
    if line.first and i > 1 then y = y + GROUP_GAP end
    row.character, row.place, row.missing, row.unseen = line.character, line.place, line.missing, line.value == nil
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -y)
    row.name:SetText(line.name)
    Style.Place(row.name, line.inner and 20 or 8, 7, 130)
    Style.Paint(row.name, line.inner and C.dim or C.text)
    row.value:SetText(line.value and Style.Short(line.value) or "not seen")
    Style.Paint(row.value, line.value and C.text or C.faint)
    row:SetChosen(character == line.character and place == line.place)
    row:Show()
    y = y + ROW_H + 2
  end
  for i = fits + 1, #rows do rows[i]:Hide() end
end

local WHERE = { { "bags", "in bags" }, { "bank", "in the bank" }, { "mail", "in the mail" } }
local SOURCES = { auction = "auction price", vendor = "vendor price" }
-- What the mouse over an item says below its tooltip.
local function itemLines(item)
  local places = {}
  for _, p in ipairs(WHERE) do
    if item[p[1]] > 0 then places[#places + 1] = item[p[1]] .. " " .. p[2] end
  end
  local where = table.concat(places, ", ")
  if not item.value then return { where } end -- an ignored one
  return { where, Style.Money(item.value)
    .. (item.count > 1 and " (" .. item.count .. " at " .. Style.Money(item.each) .. ")" or "") .. ", " .. SOURCES[item.source]
    .. (item.source == "vendor" and ns.App.Exception(item.id) == "vendor" and " (always)" or "") }
end

local function drawItems()
  local x = PAD + LIST_W + GAP
  local w, h = size.w - x - PAD - 8, size.h - size.top - 12 - HEAD_H - PAD - NOTE_H
  grid:Set(found, w, h, ns.App.StockSort() .. "|" .. search .. "|" .. view .. "|" .. (character or "") .. "|" .. (place or ""))
end

-- The last line: what the numbers leave out.
local function leftOut()
  local n, ignored = hoard.worthless, hoard.ignored
  local tinted = Style.Tinted(C.accent, ignored .. " ignored")
  if n == 0 and ignored == 0 then return "" end
  if n == 0 then return string.format("%s item%s not counted.", tinted, ignored == 1 and " is" or "s are") end
  local without = string.format("%d item%s without a price", n, n == 1 and "" or "s")
  if ignored > 0 then return without .. " and " .. tinted .. " are not counted." end
  return without .. (n == 1 and " is" or " are") .. " not counted."
end

-- The view stays when a filter leaves nothing ignored; the buttons are there while there is a choice.
local function refreshItems()
  local ignoring = view == "ignored"
  for _, items in ipairs({ hoard.items, hoard.ignoredItems }) do
    for _, item in ipairs(items) do item.lines = item.lines or itemLines(item) end
  end
  for _, item in ipairs(hoard.ignoredItems) do item.tag = "" end -- no worth below the icon
  local searching = search:find("%S") ~= nil
  local of, others = hoard.items, hoard.ignoredItems
  if ignoring then of, others = others, of end
  local worth
  found, worth = ns.Hoard.Search(ns.Hoard.Sorted(of, ns.App.StockSort()), search)
  total:SetText(ignoring and hoard.ignored .. " ignored" or Style.Short(hoard.shown))
  if #of == 0 then totalNote:SetText(ignoring and "Nothing ignored here." or "Nothing with a price here.")
  elseif searching then
    totalNote:SetText(#found .. " of " .. #of .. (not ignoring and #found > 0 and ", worth " .. Style.Short(worth) or ""))
  else
    totalNote:SetText(ignoring and "" or string.format("in %d item%s%s", #of, #of == 1 and "" or "s", hoard.loading and ", loading prices..." or ""))
  end
  local elsewhere = searching and #found == 0 and #ns.Hoard.Search(others, search) or 0
  none:SetShown(searching and #found == 0)
  none:SetText("No match here." .. (elsewhere > 0 and string.format(" %d in %s.", elsewhere, ignoring and "Items" or "Ignored") or ""))
  views.ignored.label:SetText("Ignored " .. hoard.ignored)
  for key, b in pairs(views) do
    b:SetShown(ignoring or hoard.ignored > 0)
    b:SetActive(key == view)
  end
  order.label:SetText(ns.App.StockSort() == "rarity" and "By rarity" or ignoring and "By name" or "By value")
  order:ClearAllPoints() -- beside the views, or in their place
  if ignoring or hoard.ignored > 0 then order:SetPoint("TOPRIGHT", views.items, "TOPLEFT", -8, 0)
  else order:SetPoint("TOPRIGHT", views.ignored, "TOPRIGHT") end
  note:SetText(not ignoring and leftOut() or #hoard.ignoredItems > 0 and "Right-click an item to take it back." or "")
  noteButton:SetShown(not ignoring and hoard.ignored > 0)
  drawItems()
end

-- What is shown is out of date: valued again at the next Refresh.
function StockView.Stale() stale = true end

-- Empties the search (the Stock is left).
function StockView.Forget()
  search = ""
  if not box then return end
  box:SetText("")
  box:ClearFocus()
  box.hint:Show()
  box.clear:Hide()
end

local function holds(who)
  for _, c in ipairs(hoard.characters) do
    if c.character == who then return true end
  end
  return false
end

function StockView.Refresh()
  if stale or (hoard and hoard.loading) then
    stale = false
    hoard = ns.App.Hoard((character or place) and { character = character, place = place } or nil)
    if hoard and character and not holds(character) then -- deleted in Syndicator meanwhile
      character, place = nil, nil
      hoard = ns.App.Hoard()
    end
  end
  local full = hoard ~= nil and #hoard.characters > 0
  for _, part in ipairs({ list, grid.frame, total, totalNote, note, order, box, none }) do part:SetShown(full) end
  missing:SetShown(not full)
  noteButton:SetShown(full)
  for _, b in pairs(views) do b:SetShown(full) end
  if full then
    all = lines()
    drawList(true)
    refreshItems()
  elseif hoard then
    missing.title:SetText("Nothing recorded yet")
    missing.text:SetText("Log in a character. Open its bank and a mailbox once and they are counted, too.")
  else
    missing.title:SetText("Stock needs Syndicator")
    missing.text:SetText("The AddOn Syndicator records what your characters hold in bags, bank and mail. "
      .. "Install and enable it, then log in each character once and open its bank and a mailbox.")
  end
end

function StockView.Reflow()
  if not hoard or #hoard.characters == 0 then return end
  drawList(false)
  drawItems()
end

function StockView.Layout(w, h, top)
  size.w, size.h, size.top = w, h, top
  list:ClearAllPoints()
  list:SetPoint("TOPLEFT", PAD, -top - 12)
  list:SetSize(LIST_W, h - top - 12 - PAD)
  local x = PAD + LIST_W + GAP
  Style.Place(total, x, top + 12)
  totalNote:ClearAllPoints()
  totalNote:SetPoint("BOTTOMLEFT", total, "BOTTOMRIGHT", 8, 2)
  views.ignored:ClearAllPoints()
  views.ignored:SetPoint("TOPLEFT", w - PAD - 8 - IGNORED_W, -top - 14)
  views.items:ClearAllPoints()
  views.items:SetPoint("TOPRIGHT", views.ignored, "TOPLEFT", -2, 0)
  grid.frame:ClearAllPoints()
  grid.frame:SetPoint("TOPLEFT", x, -top - 12 - HEAD_H)
  box:SetWidth(math.max(SEARCH_MIN, math.min(SEARCH_MAX, SEARCH_MIN + w - OmnyForever.PAGE_W)))
  Style.Place(none, x, top + 12 + HEAD_H)
  note:ClearAllPoints()
  note:SetPoint("BOTTOMLEFT", x, PAD)
end

-- The search box: what is typed narrows the items down at once. Escape or its x empties it.
local function buildSearch()
  box = CreateFrame("EditBox", nil, frame)
  box:SetSize(SEARCH_MIN, 19)
  box:SetPoint("TOPRIGHT", order, "TOPLEFT", -6, 0)
  box:SetAutoFocus(false)
  box:SetFontObject("GameFontHighlightSmall")
  box:SetTextInsets(6, 18, 0, 0)
  box:SetMaxLetters(60)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  box.hint = Style.Text(box, "GameFontDisableSmall", C.faint)
  box.hint:SetPoint("LEFT", 6, 0)
  box.hint:SetText("Search")
  local function empty()
    box:SetText("")
    box:ClearFocus()
  end
  box.clear = Style.CloseButton(box, empty)
  box.clear:SetSize(18, 19)
  box.clear:SetPoint("RIGHT")
  box.clear:Hide()
  box:SetScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    self.hint:SetShown(text == "")
    self.clear:SetShown(text ~= "")
    if text == search then return end
    search = text
    ns.Game.HideTooltip()
    if hoard and #hoard.characters > 0 then refreshItems() end
  end)
  box:SetScript("OnEscapePressed", empty)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  none = Style.Text(frame, "GameFontHighlightSmall", C.dim)
end

function StockView.Build(parent)
  frame = parent
  list = CreateFrame("Frame", nil, frame)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", onWheel)
  bar = Style.ScrollBar(list, 3, 100, function(n)
    offset = n
    ns.Game.HideTooltip()
    StockView.Refresh()
  end)
  bar:SetPoint("TOPRIGHT", 8, 0)
  grid = ns.ItemGrid.New(frame, 38, 49, 58)
  total = Style.Sized(frame, 22, C.text)
  totalNote = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  note = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  noteButton = CreateFrame("Button", nil, frame) -- over the note: the ignored items
  noteButton:SetAllPoints(note)
  local function show(key)
    return function()
      view = key
      ns.Game.HideTooltip()
      StockView.Refresh()
    end
  end
  noteButton:SetScript("OnClick", show("ignored"))
  views.items = Style.ViewButton(frame, "Items", VIEW_W, 19)
  views.items:SetScript("OnClick", show("items"))
  views.ignored = Style.ViewButton(frame, "Ignored", IGNORED_W, 19)
  views.ignored:SetScript("OnClick", show("ignored"))
  order = Style.Button(frame, "", ORDER_W, 19, function()
    ns.Game.HideTooltip()
    ns.App.SwitchStockSort()
  end)
  Style.Paint(order.label, C.dim)
  Style.Tip(order, function()
    local usual = view == "ignored" and "name" or "value"
    if ns.App.StockSort() == "rarity" then
      return "Sorted by rarity", { (usual == "value" and "The most valuable first within a rarity. " or "") .. "Click to sort by " .. usual .. "." }
    end
    return "Sorted by " .. usual, { "Click to sort by rarity." }
  end)
  buildSearch()
  missing = Style.Card(frame)
  missing:SetPoint("TOPLEFT", PAD, -44)
  missing:SetSize(500, 84)
  missing.title = Style.Line(missing, "GameFontHighlight", C.text, 16, 16)
  missing.text = Style.Text(missing, "GameFontHighlightSmall", C.dim)
  missing.text:SetPoint("TOPLEFT", 16, -38)
  missing.text:SetWidth(468)
  missing.text:SetJustifyH("LEFT")
  frame.parts = { list = list, bar = bar, rows = rows, grid = grid, total = total, note = note, noteButton = noteButton, missing = missing,
    views = views, totalNote = totalNote, search = box, none = none, order = order }
end
