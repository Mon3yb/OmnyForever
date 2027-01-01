-- SnackBar: the Reagents of the character's class (Core/Reagents.lua), one row
-- each, on two pages (UI/Tab.lua shows them): the sub-tab Reagents says what
-- shows (Show, and from which count on: Show at), the Reagents side of Shopping
-- what vendors fill up (Auto-buy) and to how many (Want).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Page = {}
ns.ReagentTab = Page

local PAD = 16
local HEAD_Y, ROWS_Y, ROW_H = 40, 58, 34
local MAX_W = 760
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"
-- The columns of each page: how far their right edge is from the row's.
local COLUMNS = {
  show = {
    { key = "bags", label = "Bags", right = 148, width = 48 },
    { key = "on", label = "Show", right = 84, width = 44 },
    { key = "showAt", label = "Show at", right = 16, width = 52 },
  },
  buy = {
    { key = "bags", label = "Bags", right = 156, width = 48 },
    { key = "buy", label = "Auto-buy", right = 84, width = 56 },
    { key = "want", label = "Want", right = 16, width = 52 },
  },
}
local NAME_RIGHT = 214
local FOOT_H = { show = 24, buy = 74 } -- below the rows; under Shopping with the switches for ammunition

local BUY_INTRO = "With Auto-buy ticked, a vendor who sells it fills you up to its Want."

local pages = {} -- by kind, once built

local function setColor(text, color) text:SetTextColor(color[1], color[2], color[3]) end

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(type(line) == "function" and line(self) or line, 1, 1, 1)
    GameTooltip:AddLine(type(note) == "function" and note(self) or note, 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Keeps what was typed into a number box, for the Reagent it was typed for.
-- False when nothing was being typed.
local function keep(box)
  local id = box.editing
  if not id then return false end
  box.editing = nil
  if box:GetText() ~= box.before then ns.App.SetReagent(id, box.field, box:GetText()) end
  return true
end

-- Keeps every number still being typed (before the page goes).
function Page.Commit()
  for _, p in pairs(pages) do
    for _, row in ipairs(p.rows) do
      for _, box in ipairs(row.boxes) do
        if keep(box) then box:ClearFocus() end
      end
    end
  end
end

local function createBox(row, column, field)
  local box = CreateFrame("EditBox", nil, row)
  box.reagentBox, box.field = field, field
  box:SetSize(column.width, 19)
  box:SetPoint("RIGHT", -column.right, 0)
  Style.Fill(box, C.bg)
  Style.Border(box, C.line)
  box:SetFontObject("GameFontHighlightSmall")
  box:SetJustifyH("CENTER")
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(4)
  box:SetScript("OnEditFocusGained", function(self)
    self.editing, self.before = row.itemID, self:GetText()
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
  row[field] = box
  row.boxes[#row.boxes + 1] = box
  return box
end

-- What a column holds in a row.
local CREATE = {}

function CREATE.bags(row, column)
  row.bags = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.bags:SetPoint("RIGHT", -column.right, 0)
  row.bags:SetWidth(column.width)
  row.bags:SetJustifyH("CENTER")
end

local function createTick(row, column, field, note)
  local box = Style.Check(row, function(on)
    if not row.itemID then return end
    Page.Commit()
    ns.App.SetReagent(row.itemID, field, on)
    ns.Tab.Refresh()
    if field == "buy" and on then
      for _, c in ipairs(ns.App.BuyClashes()) do if c.itemID == row.itemID then return ns.Clash.Open() end end
    end
  end)
  box:SetPoint("RIGHT", -(column.right + (column.width - 16) / 2), 0)
  tooltip(box, column.label, note)
  row[field] = box
  return box
end

function CREATE.on(row, column)
  createTick(row, column, "on", "Shows its icon once your bags hold as many as Show at says, or fewer. Not before you have learned a spell that uses it.").reagentSwitch = true
end

function CREATE.buy(row, column)
  createTick(row, column, "buy", "When you open a vendor who sells it, it is bought up to its Want, with your money. The chat says what"
    .. " was bought.").buySwitch = true
end

function CREATE.showAt(row, column)
  tooltip(createBox(row, column, "showAt"), "Show at", function()
    return "The Reagent shows once your bags hold this many or fewer. 0: only once you have none."
      .. (row.shipped and (" Empty: back to " .. row.shipped .. ".") or "")
  end)
end

function CREATE.want(row, column)
  tooltip(createBox(row, column, "want"), "Want", function()
    if row.unsold then return "How many you like to carry. Empty: none set. "
      .. (ns.Reagents.BOUND_AMMO[row.itemID] and "Neither vendors nor the auction house sell it."
        or "Vendors don't sell it. What you are short of is on the Snacks side of this page, for the Auctionator list.") end
    return "How many you like to carry. Empty: none set."
      .. " With Auto-buy ticked a vendor who sells it fills you up to this."
  end)
  row.noWant = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.noWant:SetPoint("RIGHT", -column.right, 0)
  row.noWant:SetWidth(column.width)
  row.noWant:SetJustifyH("CENTER")
end

-- The i-th row of page p on screen (created on first use: a bigger page has more).
local function rowAt(p, i)
  local row = p.rows[i]
  if row then return row end
  row = CreateFrame("Frame", nil, p.body)
  row.boxes = {}
  row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW_H)
  row:SetHeight(ROW_H)
  Style.Fill(row, { 1, 1, 1, 0.025 }):SetShown(i % 2 == 1)
  row.icon = Style.Icon(row, 24)
  row.icon:SetPoint("LEFT", 4, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", 36, 7)
  row.name:SetPoint("RIGHT", -NAME_RIGHT, 7)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.spells = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.spells:SetPoint("LEFT", 36, -7)
  row.spells:SetPoint("RIGHT", -NAME_RIGHT, -7)
  row.spells:SetJustifyH("LEFT")
  row.spells:SetWordWrap(false)
  for _, column in ipairs(COLUMNS[p.kind]) do CREATE[column.key](row, column) end
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (GameTooltip.SetItemByID and self.tipID and pcall(GameTooltip.SetItemByID, GameTooltip, self.tipID)) then
      GameTooltip:AddLine(self.name:GetText(), 1, 1, 1)
    end
    if self.ammo then
      GameTooltip:AddLine(self.slotted and "Right-click: swap to other ammunition you carry." or "Right-click: put it in your ammo slot.", 0.7, 0.7, 0.7, true)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and self.ammo then ns.App.SwapAmmo(self.itemID) end
  end)
  p.rows[i] = row
  return row
end

local function fill(p, row, r, clash)
  row.itemID, row.tipID, row.shipped, row.ammo, row.slotted, row.unsold = r.id, r.itemID, r.shipped, r.ammo, r.slotted, r.unsold
  local used = p.kind == "show" and r.on and not r.unlearned or p.kind == "buy" and (r.buy or r.unsold and r.want ~= nil)
  row.icon.icon:SetTexture(r.icon or QUESTION_MARK)
  row.icon:SetAlpha(used and 1 or 0.45)
  row.name:SetText(r.name or ("item " .. r.itemID))
  setColor(row.name, used and (Style.QUALITY[r.quality or 1] or C.text) or C.dim)
  row.spells:SetText(ns.Reagents.UseText(r))
  setColor(row.spells, r.unlearned and C.dim or r.loose and C.warn or r.slotted and C.accent or C.faint)
  if clash then
    row.spells:SetText("EllesmereUI buys this too: waits for your choice")
    setColor(row.spells, C.warn)
  end
  row.bags:SetText(tostring(r.count))
  if p.kind == "show" then
    setColor(row.bags, used and r.low and C.warn or r.count > 0 and C.text or C.dim)
    row.on:SetTicked(r.on)
    row.on:SetAlpha(r.unlearned and 0.45 or 1)
    if not row.showAt.editing then row.showAt:SetText(tostring(r.showAt)) end
    setColor(row.showAt, used and C.text or C.dim)
    return
  end
  local full = r.fill and r.buy
  setColor(row.bags, r.buy and not full and r.want and r.count < r.want and C.warn or r.count > 0 and C.text or C.dim)
  row.buy:SetShown(r.canBuy)
  row.buy:SetTicked(r.buy)
  local typed = r.canWant and not full
  row.want:SetShown(typed)
  row.noWant:SetShown(not typed)
  row.noWant:SetText(full and "full bag" or "-")
  if not row.want.editing then row.want:SetText(r.want and tostring(r.want) or "") end
  setColor(row.want, (r.buy or r.unsold) and C.text or C.dim)
end

-- The Reagents on page p: under Shopping only those that can be bought.
local function listOf(p)
  local all = ns.App.ReagentRows()
  if p.kind == "show" then return all, all end
  local list = {}
  for _, r in ipairs(all) do if r.canWant then list[#list + 1] = r end end
  return list, all
end

local function refresh(p)
  local list, all = listOf(p)
  local visible = p.visible
  p.offset = math.max(0, math.min(p.offset, #list - visible))
  -- A number being typed for a Reagent that leaves its row is kept first.
  for i, row in ipairs(p.rows) do
    local r = i <= visible and list[p.offset + i]
    for _, box in ipairs(row.boxes) do
      if box.editing and box.editing ~= (r and r.id) then
        Page.Commit()
        return refresh(p)
      end
    end
  end
  local clashes, clash = p.kind == "buy" and ns.App.BuyClashes(all) or {}, {}
  for _, c in ipairs(clashes) do clash[c.itemID] = true end
  for i = 1, math.max(#p.rows, math.min(visible, #list)) do
    local row, r = rowAt(p, i), i <= visible and list[p.offset + i] or nil
    row:SetShown(r ~= nil)
    if r then fill(p, row, r, clash[r.itemID]) else row.itemID = nil end
  end
  p.bar:SetView(p.offset, visible, #list, visible * ROW_H)
  local below = #list - p.offset - visible
  p.more:SetText(below > 0 and (below .. " more: scroll with the mouse wheel") or "")
  p.head:SetShown(#list > 0)
  p.empty:SetShown(#list == 0)
  p.empty:SetText(#all > 0 and "Vendors sell none of what your spells use up."
    or "The spells of your class use up no items, and you wear no weapon that shoots.")
  if p.kind == "buy" then
    local ammo = all[1] and all[1].ammo ~= nil
    p.upgrade:SetShown(ammo or false)
    p.upgrade:SetOn(ns.App.Settings().ammoUpgrade)
    p.fillBag:SetShown(ammo and all[1].canFill and true or false)
    p.fillBag:SetOn(all[1] ~= nil and all[1].fill or false)
    p.choose:SetShown(#clashes > 0)
    p.intro:SetText(#clashes > 0 and "EllesmereUI's restock buys some of these too." or BUY_INTRO)
    setColor(p.intro, #clashes > 0 and C.warn or C.dim)
    return
  end
  local low = 0
  for _, r in ipairs(list) do if r.on and r.low and not r.unlearned then low = low + 1 end end
  p.intro:SetText(low > 0 and (low .. (low == 1 and " Reagent is" or " Reagents are") .. " low.")
    or "The items your spells and shots use up. One ticked under Show appears once it is low.")
end

function Page.Refresh()
  for _, p in pairs(pages) do
    if p.view:IsVisible() then refresh(p) end
  end
end

-- Lays the pages out for a view of w x h. Whether another number of rows fits now.
function Page.Layout(w, h)
  local width, other = math.min(MAX_W, w - 2 * PAD - 8), false
  for kind, p in pairs(pages) do
    local before = p.visible
    p.visible = math.max(1, math.floor((h - ROWS_Y - FOOT_H[kind]) / ROW_H))
    p.body:SetSize(width, p.visible * ROW_H)
    p.head:SetWidth(width)
    other = other or p.visible ~= before
  end
  return other
end

-- A switch under the rows for what Auto-buy does about ammunition, with one line beside it.
local function ammoSwitch(p, label, y, note, tip, set)
  local s = Style.Switch(p.view, label, function(on)
    Page.Commit()
    set(on)
    ns.Tab.Refresh()
  end)
  s:SetPoint("TOPLEFT", p.body, "BOTTOMLEFT", 4, -y)
  s:SetHitRectInsets(0, -96, -3, -3)
  local text = Style.Text(s, "GameFontDisableSmall", C.dim)
  text:SetPoint("LEFT", s, "RIGHT", 118, 0)
  text:SetText(note)
  tooltip(s, label, tip)
  return s
end

-- Builds page `kind` into `frame` (once): "show" or "buy".
function Page.Build(frame, kind)
  local p = { kind = kind, view = frame, rows = {}, offset = 0, visible = 1 }
  pages[kind] = p
  p.intro = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  if kind == "show" then p.intro:SetPoint("TOPLEFT", PAD, -14)
  else -- beside the two buttons of the Shopping page
    p.intro:SetPoint("TOPLEFT", PAD + ns.Shop.PARTS_W + 14, -14)
    p.intro:SetText(BUY_INTRO)
    p.choose = Style.Button(frame, "Choose who buys", 112, 20, function()
      Page.Commit()
      ns.Clash.Open()
    end)
    p.choose:SetPoint("LEFT", p.intro, "RIGHT", 10, 0)
    p.choose:Hide()
  end
  p.head = CreateFrame("Frame", nil, frame)
  p.head:SetPoint("TOPLEFT", PAD, 0)
  p.head:SetHeight(ROWS_Y)
  local name = Style.Text(p.head, "GameFontDisableSmall", C.faint)
  name:SetPoint("TOPLEFT", 36, -HEAD_Y)
  name:SetText("Reagent")
  for _, column in ipairs(COLUMNS[kind]) do
    local label = Style.Text(p.head, "GameFontDisableSmall", C.faint)
    label:SetPoint("TOPRIGHT", -column.right, -HEAD_Y)
    label:SetWidth(column.width)
    label:SetJustifyH("CENTER")
    label:SetText(column.label)
  end

  p.body = CreateFrame("Frame", nil, frame)
  p.body:SetPoint("TOPLEFT", PAD, -ROWS_Y)
  p.body:EnableMouseWheel(true)
  p.body:SetScript("OnMouseWheel", function(_, delta)
    Page.Commit()
    p.offset = p.offset - delta * 2
    refresh(p)
  end)
  p.bar = Style.ScrollBar(frame, 3, 100, function(n)
    p.offset = n
    refresh(p)
  end)
  p.bar:SetPoint("TOPLEFT", p.body, "TOPRIGHT", 3, 0)
  p.more = Style.Text(frame, "GameFontDisableSmall", C.faint)
  p.more:SetPoint("TOPLEFT", p.body, "BOTTOMLEFT", 0, -3)
  if kind == "buy" then
    p.upgrade = ammoSwitch(p, "Always upgrade", 24, "Buys stronger ammunition you can use when the vendor sells it.",
      "When a vendor sells stronger ammunition that you can use, Auto-buy buys that in place of the strongest one ticked, with the"
        .. " same numbers. You still put it in your ammo slot yourself.",
      function(on) ns.App.SetSetting("ammoUpgrade", on) end)
    p.fillBag = ammoSwitch(p, "Fill ammo bag", 48, "Buys until your quiver or ammo pouch is full, in place of the Want.",
      "Auto-buy buys as much of the strongest ammunition ticked under Auto-buy as your quiver or ammo pouch still takes, in place of"
        .. " a number under Want.",
      function(on) ns.App.SetReagent(ns.Reagents.AMMO, "fill", on) end)
  end
  p.empty = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  p.empty:SetPoint("TOPLEFT", PAD + 4, -(ROWS_Y + 8))
end
