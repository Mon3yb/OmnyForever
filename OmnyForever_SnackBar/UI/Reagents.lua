-- SnackBar: the Reagents sub-tab (UI/Tab.lua shows it). One row for each
-- Reagent of the character's class (Core/Reagents.lua): how many are in the
-- bags, whether it shows on the Strip (Show) and at which count (Show at),
-- whether vendors fill it up (Auto-buy) and to how many (Want).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Page = {}
ns.ReagentTab = Page

local PAD = 16
local HEAD_Y, ROWS_Y, FOOT_H, ROW_H = 40, 58, 52, 34
local MAX_W = 760
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"
-- How far each column's right edge is from the row's.
local COLUMNS = {
  { key = "bags", label = "Bags", right = 254, width = 48 },
  { key = "on", label = "Show", right = 204, width = 44 },
  { key = "showAt", label = "Show at", right = 146, width = 52 },
  { key = "buy", label = "Auto-buy", right = 66, width = 56 },
  { key = "want", label = "Want", right = 8, width = 52 },
}
local NAME_RIGHT = 312

local view, body, bar, empty, more, intro, docked, move, upgrade, fillBag
local rows = {}
local offset, visible = 0, 1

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
  for _, row in ipairs(rows) do
    if keep(row.showAt) then row.showAt:ClearFocus() end
    if keep(row.want) then row.want:ClearFocus() end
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
  return box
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
  row.bags = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.bags:SetPoint("RIGHT", -COLUMNS[1].right, 0)
  row.bags:SetWidth(COLUMNS[1].width)
  row.bags:SetJustifyH("CENTER")
  row.on = Style.Check(row, function(on)
    if row.itemID then
      ns.App.SetReagent(row.itemID, "on", on)
      ns.Tab.Refresh()
    end
  end)
  row.on.reagentSwitch = true
  row.on:SetPoint("RIGHT", -(COLUMNS[2].right + (COLUMNS[2].width - 16) / 2), 0)
  tooltip(row.on, "Show", "Shows its icon once your bags hold as many as Show at says, or fewer.")
  row.buy = Style.Check(row, function(on)
    if row.itemID then
      Page.Commit()
      ns.App.SetReagent(row.itemID, "buy", on)
      ns.Tab.Refresh()
    end
  end)
  row.buy.buySwitch = true
  row.buy:SetPoint("RIGHT", -(COLUMNS[4].right + (COLUMNS[4].width - 16) / 2), 0)
  tooltip(row.buy, "Auto-buy", "When you open a vendor who sells it, it is bought up to its Want, with your money. The chat says what"
    .. " was bought.")
  tooltip(createBox(row, COLUMNS[3], "showAt"), "Show at", function()
    return "The Reagent shows once your bags hold this many or fewer. 0: only once you have none."
      .. (row.shipped and (" Empty: back to " .. row.shipped .. ".") or "")
  end)
  tooltip(createBox(row, COLUMNS[5], "want"), "Want", function()
    if row.unsold then return "How many you like to carry. Empty: none set. "
      .. (ns.Reagents.BOUND_AMMO[row.itemID] and "Neither vendors nor the auction house sell it."
        or "Vendors don't sell it. What you are short of goes on the Shopping page and its Auctionator list.") end
    return "How many you like to carry. Empty: none set."
      .. " With Auto-buy ticked a vendor who sells it fills you up to this."
  end)
  row.noWant = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.noWant:SetPoint("RIGHT", -COLUMNS[5].right, 0)
  row.noWant:SetWidth(COLUMNS[5].width)
  row.noWant:SetJustifyH("CENTER")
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
  rows[i] = row
  return row
end

local function fill(row, r)
  row.itemID, row.tipID, row.shipped, row.ammo, row.slotted, row.unsold = r.id, r.itemID, r.shipped, r.ammo, r.slotted, r.unsold
  row.icon.icon:SetTexture(r.icon or QUESTION_MARK)
  local used = r.on or r.buy or r.unsold and r.want ~= nil
  row.icon:SetAlpha(used and 1 or 0.45)
  row.name:SetText(r.name or ("item " .. r.itemID))
  setColor(row.name, used and (Style.QUALITY[r.quality or 1] or C.text) or C.dim)
  row.spells:SetText(ns.Reagents.UseText(r))
  setColor(row.spells, r.loose and C.warn or r.slotted and C.accent or C.faint)
  row.bags:SetText(tostring(r.count))
  setColor(row.bags, r.on and r.low and C.warn or r.count > 0 and C.text or C.dim)
  row.on:SetTicked(r.on)
  row.buy:SetShown(r.canBuy)
  row.buy:SetTicked(r.buy)
  if not row.showAt.editing then row.showAt:SetText(tostring(r.showAt)) end
  setColor(row.showAt, r.on and C.text or C.dim)
  local full = r.fill and r.buy
  local typed = r.canWant and not full
  row.want:SetShown(typed)
  row.noWant:SetShown(not typed)
  row.noWant:SetText(full and "full bag" or "-")
  if not row.want.editing then row.want:SetText(r.want and tostring(r.want) or "") end
  setColor(row.want, (r.buy or r.unsold) and C.text or C.dim)
end

function Page.Refresh()
  local list = ns.App.ReagentRows()
  offset = math.max(0, math.min(offset, #list - visible))
  -- A number being typed for a Reagent that leaves its row is kept first.
  for i, row in ipairs(rows) do
    local r = i <= visible and list[offset + i]
    for _, box in ipairs({ row.showAt, row.want }) do
      if box.editing and box.editing ~= (r and r.id) then
        Page.Commit()
        return Page.Refresh()
      end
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
  view.head:SetShown(#list > 0)
  empty:SetShown(#list == 0)
  local beside = ns.App.Settings().reagentsDocked
  docked:SetOn(beside)
  move:SetShown(not beside and ns.Bar.Editor() ~= nil)
  upgrade:SetOn(ns.App.Settings().ammoUpgrade)
  upgrade:SetShown(list[1] ~= nil and list[1].ammo ~= nil)
  local ammo = list[1] and list[1].canFill and list[1]
  fillBag:SetShown(ammo and true or false)
  if ammo then fillBag:SetOn(ammo.fill) end
  local low = 0
  for _, r in ipairs(list) do if r.on and r.low then low = low + 1 end end
  intro:SetText(low > 0 and (low .. (low == 1 and " Reagent is" or " Reagents are") .. " low.")
    or "The items your spells and shots use up. One ticked under Show appears once it is low.")
end

-- Lays the page out for a view of w x h.
function Page.Layout(w, h)
  local width = math.min(MAX_W, w - 2 * PAD - 8)
  visible = math.max(1, math.floor((h - ROWS_Y - FOOT_H) / ROW_H))
  body:SetSize(width, visible * ROW_H)
  view.head:SetWidth(width)
end

-- Builds the page into `frame` (once).
function Page.Build(frame)
  view = frame
  intro = Style.Text(view, "GameFontHighlightSmall", C.dim)
  intro:SetPoint("TOPLEFT", PAD, -14)
  local head = CreateFrame("Frame", nil, view)
  view.head = head
  head:SetPoint("TOPLEFT", PAD, 0)
  head:SetHeight(ROWS_Y)
  docked = Style.Switch(view, "Beside the Bar", function(on) ns.App.SetSetting("reagentsDocked", on) end)
  docked:SetPoint("TOPRIGHT", head, "TOPRIGHT", -96, -11)
  docked:SetHitRectInsets(0, -100, -3, -3) -- its label too, not beyond the page
  tooltip(docked, "Beside the Bar", "Reagents that are low show at the end of the first Bar. Off: they have a place of"
    .. " their own, set with Move...")
  move = Style.Button(view, "Move...", 64, 20, function()
    local core = ns.Bar.Editor()
    if core then core.OpenEditor(ns.Strip.ANCHOR) end
  end)
  move:SetPoint("RIGHT", docked, "LEFT", -10, 0)
  local name = Style.Text(head, "GameFontDisableSmall", C.faint)
  name:SetPoint("TOPLEFT", 36, -HEAD_Y)
  name:SetText("Reagent")
  for _, column in ipairs(COLUMNS) do
    local label = Style.Text(head, "GameFontDisableSmall", C.faint)
    label:SetPoint("TOPRIGHT", -column.right, -HEAD_Y)
    label:SetWidth(column.width)
    label:SetJustifyH("CENTER")
    label:SetText(column.label)
  end

  body = CreateFrame("Frame", nil, view)
  body:SetPoint("TOPLEFT", PAD, -ROWS_Y)
  body:EnableMouseWheel(true)
  body:SetScript("OnMouseWheel", function(_, delta)
    Page.Commit()
    offset = offset - delta * 2
    Page.Refresh()
  end)
  bar = Style.ScrollBar(view, 3, 100, function(n)
    offset = n
    Page.Refresh()
  end)
  bar:SetPoint("TOPLEFT", body, "TOPRIGHT", 3, 0)
  more = Style.Text(view, "GameFontDisableSmall", C.faint)
  more:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -3)
  -- What Auto-buy does about ammunition.
  upgrade = Style.Switch(view, "Always upgrade", function(on)
    Page.Commit()
    ns.App.SetSetting("ammoUpgrade", on)
    Page.Refresh()
  end)
  upgrade:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 4, -24)
  upgrade:SetHitRectInsets(0, -96, -3, -3)
  tooltip(upgrade, "Always upgrade", "When a vendor sells stronger ammunition that you can use, Auto-buy buys that"
    .. " in place of the strongest one ticked, with the same numbers. You still put it in your ammo slot yourself.")
  fillBag = Style.Switch(view, "Fill ammo bag", function(on)
    Page.Commit()
    ns.App.SetReagent(ns.Reagents.AMMO, "fill", on)
    Page.Refresh()
  end)
  fillBag:SetPoint("LEFT", upgrade, "RIGHT", 122, 0)
  fillBag:SetHitRectInsets(0, -90, -3, -3)
  tooltip(fillBag, "Fill ammo bag", "Auto-buy buys as much of the strongest ammunition ticked under Auto-buy as your quiver or ammo pouch still"
    .. " takes, in place of a number under Want.")
  empty = Style.Text(view, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOPLEFT", PAD + 4, -(ROWS_Y + 8))
  empty:SetText("The spells of your class use up no items, and you wear no weapon that shoots.")
end
