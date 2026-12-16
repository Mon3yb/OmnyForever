-- SnackBar: its Module Tab in the Omny Forever Hub.
-- Left: the Bar's settings: the Layout (One Bar or Stacked), the
-- orientation, icon size, spacing and scale, when a count is low and when a
-- Buff runs out soon, and switches (Show the Bar, Lock, Background, Click to
-- use, Hide empty), Reset position.
-- Right, top: the character's Snacks in their order on the Bar, each with
-- its count and Buff, move up / down, Forget (the Learned Buff) and Remove.
-- Right, bottom: consumables to add with a click: those in the bags, or the
-- Common ones (well-known consumables and the other characters' Snacks, no
-- need to own one); a box takes any item by ID, link or name; an item
-- dragged onto the tab is added too. A Snack not owned shows with 0.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Format = ns.Format

local Tab = {}
ns.Tab = Tab

local PAGE_W, PAGE_H = OmnyForever.PAGE_W, OmnyForever.PAGE_H
local PAD = 16
local LEFT_W = 290 -- the settings column
local RIGHT_X = LEFT_W + PAD
local RIGHT_W = PAGE_W - RIGHT_X - PAD
local ROW_H, ICON = 22, 18
local LIST_TOP = 40
local BAGS_TOP = LIST_TOP + ns.Snacks.MAX * ROW_H + 26
local BAG_ICON, BAG_GAP = 28, 4
local BAG_COLS = math.floor((RIGHT_W + BAG_GAP) / (BAG_ICON + BAG_GAP))
local BAG_ROWS = math.max(1, math.floor((PAGE_H - BAGS_TOP - 60) / (BAG_ICON + BAG_GAP)))

local page
local controls = {} -- refresh functions of the settings
local rows, bagButtons = {}, {}
local emptyText, bagsEmpty, bagsMore

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function heading(text, x, y)
  local h = Style.Text(page, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", x, -y)
  h:SetText(text)
  return h
end

-- Settings ------------------------------------------------------------------------------

-- A row of buttons for a choice setting; the picked one in the accent.
local function choice(y, label, key, options)
  local text = Style.Text(page, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  local list = {}
  local x = 110
  for _, o in ipairs(options) do
    local b = Style.Button(page, o.label, o.width or 80, 20, function() ns.App.SetSetting(key, o.value) end)
    b:SetPoint("TOPLEFT", x, -y)
    if o.note then tooltip(b, o.label, o.note) end
    x = x + (o.width or 80) + 4
    list[#list + 1] = { button = b, value = o.value }
  end
  controls[#controls + 1] = function(settings)
    for _, entry in ipairs(list) do
      local color = settings[key] == entry.value and C.accent or C.dim
      entry.button.label:SetTextColor(color[1], color[2], color[3])
    end
  end
end

-- "-" value "+" for a number setting.
local function stepper(y, label, key, note)
  local text = Style.Text(page, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  if note then
    local hit = CreateFrame("Frame", nil, page)
    hit:SetAllPoints(text)
    hit:EnableMouse(true)
    tooltip(hit, label, note)
  end
  local minus = Style.Button(page, "-", 20, 20, function() ns.App.StepSetting(key, -1) end)
  minus:SetPoint("TOPLEFT", 110, -y)
  local value = Style.Text(page, "GameFontHighlightSmall", C.text)
  value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  value:SetWidth(104)
  value:SetJustifyH("CENTER")
  local plus = Style.Button(page, "+", 20, 20, function() ns.App.StepSetting(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  controls[#controls + 1] = function(settings) value:SetText(Format.Setting(key, settings[key])) end
end

local function switch(y, label, key, note)
  local s = Style.Switch(page, label, function(on) ns.App.SetSetting(key, on) end)
  s:SetPoint("TOPLEFT", PAD + 4, -y)
  if note then tooltip(s, label, note) end
  controls[#controls + 1] = function(settings) s:SetOn(settings[key]) end
end

local function createSettings()
  local column = CreateFrame("Frame", nil, page)
  column:SetPoint("TOPLEFT")
  column:SetPoint("BOTTOMLEFT")
  column:SetWidth(LEFT_W)
  Style.Fill(column, C.panel)
  local edge = Style.Rect(column, C.line, "BORDER")
  edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)

  heading("THE BAR", PAD + 4, PAD)
  choice(40, "Layout", "layout", {
    { label = "One Bar", value = "one", note = "Each icon shows its count and the time left of its Buff." },
    { label = "Stacked", value = "stacked",
      note = "Two bars: the counts at the bottom, the times of the Buffs on top of them." },
  })
  choice(66, "Direction", "orientation", {
    { label = "Across", value = "horizontal" }, { label = "Down", value = "vertical" },
  })
  stepper(100, "Icon size", "size")
  stepper(126, "Spacing", "gap")
  stepper(152, "Scale", "scale")
  stepper(186, "Low count", "lowCount", "A count at or below this is shown in orange.")
  stepper(212, "Running out", "warnSeconds", "A Buff with this little time left is shown in orange.")
  switch(250, "Show the Bar", "shown")
  switch(276, "Lock position", "locked", "Unlocked, drag the Bar to move it; right-click it to lock.")
  switch(302, "Background", "background")
  switch(328, "Click to use", "clickToUse", "A click on an icon uses that Snack.")
  switch(354, "Hide empty", "hideEmpty", "A Snack with none left in the bags and no Buff running is left off the Bar.")
  local reset = Style.Button(page, "Reset position", 110, 20, function() ns.Bar.ResetPosition() end)
  reset:SetPoint("TOPLEFT", PAD + 4, -392)
  local hint = Style.Text(page, "GameFontDisableSmall", C.faint)
  hint:SetPoint("TOPLEFT", PAD + 4, -424)
  hint:SetWidth(LEFT_W - 2 * PAD - 8)
  hint:SetJustifyH("LEFT")
  hint:SetSpacing(2)
  hint:SetText("Changes made in combat show once it ends. A time with ~ is an estimate: in combat the game may hide"
    .. " your buffs.")
end

-- Tracked Snacks -------------------------------------------------------------------------

local function createRow(i)
  local row = CreateFrame("Frame", nil, page)
  row:SetSize(RIGHT_W, ROW_H)
  row:SetPoint("TOPLEFT", RIGHT_X, -LIST_TOP - (i - 1) * ROW_H)
  row.zebra = Style.Fill(row, { 1, 1, 1, 0.025 })
  row.zebra:SetShown(i % 2 == 1)
  row.icon = Style.Icon(row, ICON)
  row.icon:SetPoint("LEFT", 4, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
  row.name:SetWidth(150)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.state = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.state:SetPoint("LEFT", 182, 0)
  row.state:SetWidth(170)
  row.state:SetJustifyH("LEFT")
  row.state:SetWordWrap(false)
  row.remove = Style.Button(row, "Remove", 54, 18, function() ns.App.Remove(row.itemID) end)
  row.remove:SetPoint("RIGHT", -4, 0)
  row.forget = Style.Button(row, "Forget", 48, 18, function() ns.App.Forget(row.itemID) end)
  row.forget:SetPoint("RIGHT", row.remove, "LEFT", -4, 0)
  tooltip(row.forget, "Forget its Buff", "SnackBar learns the Buff again the next time you use it.")
  row.down = Style.Button(row, "v", 18, 18, function() ns.App.Move(row.itemID, 1) end)
  row.down:SetPoint("RIGHT", row.forget, "LEFT", -4, 0)
  tooltip(row.down, "Move right / down on the Bar")
  row.up = Style.Button(row, "^", 18, 18, function() ns.App.Move(row.itemID, -1) end)
  row.up:SetPoint("RIGHT", row.down, "LEFT", -2, 0)
  tooltip(row.up, "Move left / up on the Bar")
  row.remove.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  rows[i] = row
end

local function createList()
  heading("YOUR SNACKS", RIGHT_X + 4, PAD)
  for i = 1, ns.Snacks.MAX do createRow(i) end
  emptyText = Style.Text(page, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", RIGHT_X + 4, -LIST_TOP - 4)
  emptyText:SetWidth(RIGHT_W - 8)
  emptyText:SetJustifyH("LEFT")
  emptyText:SetSpacing(2)
  emptyText:SetText("No Snacks yet. Pick the consumables you want on the Bar below: from your bags, from the"
    .. " Common ones (no need to own them), or type an item ID or name. SnackBar shows how many you carry and how long their buffs last.")
end

local function showList()
  local list = ns.App.List()
  for i, row in ipairs(rows) do
    local id = list[i]
    row:SetShown(id ~= nil)
    if id then
      local item = ns.App.Item(id)
      row.itemID = id
      row.icon.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.name:SetText(item.name or ("item " .. id))
      local q = Style.QUALITY[item.quality or 1] or C.text
      row.name:SetTextColor(q[1], q[2], q[3])
      local learned = ns.App.LearnedText(id)
      row.state:SetText(ns.App.Line(id) .. (learned and (" (" .. learned .. ")") or ""))
      row.forget:SetShown(learned ~= nil)
      row.up:SetShown(i > 1)
      row.down:SetShown(list[i + 1] ~= nil)
    end
  end
  emptyText:SetShown(#list == 0)
end

-- Adding: in the bags, Common, by text ---------------------------------------------------

-- What the grid offers: "bags" (the consumables in the bags) or "common"
-- (the other characters' Snacks and the Common Snacks: no need to own one).
local source, offset = "bags", 0
local sourceButtons = {}
local input

local function candidates()
  if source == "common" then return ns.App.CommonCandidates() end
  return ns.App.BagCandidates()
end

local function showBags()
  local list = candidates()
  local cells = #bagButtons
  local maxOffset = math.max(0, math.ceil((#list - cells) / BAG_COLS) * BAG_COLS)
  offset = math.max(0, math.min(offset, maxOffset))
  for i, b in ipairs(bagButtons) do
    local id = list[offset + i]
    b:SetShown(id ~= nil)
    if id then
      b.itemID = id
      b.holder.icon:SetTexture(ns.App.Item(id).icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
  end
  bagsEmpty:SetText(source == "common" and "Every Common Snack is tracked already."
    or "No other consumables in your bags. Try Common, or type an item below.")
  bagsEmpty:SetShown(#list == 0)
  local below = #list - offset - cells
  bagsMore:SetText(below > 0 and ("and " .. below .. " more: scroll with the mouse wheel") or "")
  for key, b in pairs(sourceButtons) do
    local color = key == source and C.accent or C.dim
    b.label:SetTextColor(color[1], color[2], color[3])
  end
end

local function setSource(key)
  source, offset = key, 0
  showBags()
end

local function createBags()
  heading("ADD (click an icon)", RIGHT_X + 4, BAGS_TOP - 20)
  local bags = Style.Button(page, "In your bags", 84, 18, function() setSource("bags") end)
  bags:SetPoint("TOPLEFT", RIGHT_X + 130, -BAGS_TOP + 24)
  local common = Style.Button(page, "Common", 64, 18, function() setSource("common") end)
  common:SetPoint("LEFT", bags, "RIGHT", 4, 0)
  tooltip(common, "Common consumables", "Well-known flasks, elixirs, potions, food and more, and the Snacks of your"
    .. " other characters. You do not need to own one: it shows with 0 until you do.")
  sourceButtons.bags, sourceButtons.common = bags, common
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", RIGHT_X, -BAGS_TOP + 4)
  rule:SetPoint("TOPRIGHT", -PAD, -BAGS_TOP + 4)
  rule:SetHeight(1)
  local grid = CreateFrame("Frame", nil, page)
  grid:SetPoint("TOPLEFT", RIGHT_X, -BAGS_TOP)
  grid:SetSize(RIGHT_W, BAG_ROWS * (BAG_ICON + BAG_GAP) + 4)
  grid:EnableMouseWheel(true)
  grid:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * BAG_COLS
    showBags()
  end)
  for i = 1, BAG_COLS * BAG_ROWS do
    local col, line = (i - 1) % BAG_COLS, math.floor((i - 1) / BAG_COLS)
    local b = CreateFrame("Button", nil, grid)
    b:SetSize(BAG_ICON, BAG_ICON)
    b:SetPoint("TOPLEFT", page, "TOPLEFT", RIGHT_X + 4 + col * (BAG_ICON + BAG_GAP),
      -BAGS_TOP - 4 - line * (BAG_ICON + BAG_GAP))
    b.holder = Style.Icon(b, BAG_ICON)
    b.holder:SetAllPoints()
    Style.Highlight(b, 0.3)
    b:SetScript("OnClick", function(self) ns.App.Add(self.itemID) end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
      if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)) then
        GameTooltip:AddLine(ns.App.Item(self.itemID).name or ("item " .. self.itemID), 1, 1, 1)
      end
      GameTooltip:AddLine("Click to add it to the Bar.", C.accent[1], C.accent[2], C.accent[3])
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bagButtons[i] = b
  end
  bagsEmpty = Style.Text(page, "GameFontHighlightSmall", C.dim)
  bagsEmpty:SetPoint("TOPLEFT", RIGHT_X + 4, -BAGS_TOP - 8)
  bagsMore = Style.Text(page, "GameFontDisableSmall", C.faint)
  bagsMore:SetPoint("TOPLEFT", RIGHT_X + 4, -BAGS_TOP - 6 - BAG_ROWS * (BAG_ICON + BAG_GAP))
end

-- The box for any item: an item ID, an item link (shift-click an item while
-- the box has focus, or paste one) or the name of an item the game knows.
local function createInput()
  local y = PAGE_H - PAD - 20
  input = CreateFrame("EditBox", nil, page)
  input:SetSize(300, 20)
  input:SetPoint("TOPLEFT", RIGHT_X + 4, -y)
  Style.Fill(input, C.bg)
  Style.Border(input, C.line)
  input:SetFontObject("GameFontHighlightSmall")
  input:SetTextInsets(6, 6, 0, 0)
  input:SetAutoFocus(false)
  input:SetMaxLetters(255)
  local hint = Style.Text(input, "GameFontDisableSmall", C.faint)
  hint:SetPoint("LEFT", 6, 0)
  hint:SetText("Item ID, name, or shift-click an item")
  local function submit()
    local text = input:GetText()
    if ns.App.AddText(text) then input:SetText("") end
    input:ClearFocus()
  end
  input:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
  input:SetScript("OnEnterPressed", submit)
  input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local add = Style.Button(page, "Add", 50, 20, submit)
  add:SetPoint("LEFT", input, "RIGHT", 6, 0)
  -- Shift-click on an item puts its link into the box while it has focus.
  if type(hooksecurefunc) == "function" and type(ChatEdit_InsertLink) == "function" then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
      if input:IsVisible() and input:HasFocus() and type(link) == "string" then input:SetText(link) end
    end)
  end
end

-- Refresh / Build ------------------------------------------------------------------------

-- Shows the settings, the Snacks and the bags as they are now, while the tab
-- is shown (the page's OnShow catches up on changes made meanwhile).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local settings = ns.App.Settings()
  for _, refresh in ipairs(controls) do refresh(settings) end
  showList()
  showBags()
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`; once).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  createSettings()
  createList()
  createBags()
  createInput()
  -- An item dragged from the bags and let go over the tab is added.
  page:EnableMouse(true)
  page:SetScript("OnReceiveDrag", function() ns.App.Drop() end)
  page:SetScript("OnMouseUp", function() ns.App.Drop() end)
  page:SetScript("OnShow", Tab.Refresh)
  -- The times in the list run while the tab is shown.
  local waited = 0
  page:SetScript("OnUpdate", function(_, elapsed)
    waited = waited + elapsed
    if waited < 1 then return end
    waited = 0
    showList()
  end)
end

-- The Minimap Button tooltip section: each Snack with its count and Buff.
function Tab.Tooltip(tip)
  local list = ns.App.List()
  if #list == 0 then
    tip:AddLine("No Snacks tracked", C.dim[1], C.dim[2], C.dim[3])
    return
  end
  for _, id in ipairs(list) do
    local cell = ns.App.Cell(id)
    local color = cell.stock == "empty" and C.empty or ((cell.stock == "low" or cell.expiring) and C.warn or C.text)
    tip:AddLine((cell.name or ("item " .. id)) .. ": " .. ns.App.Line(id), color[1], color[2], color[3])
  end
end
