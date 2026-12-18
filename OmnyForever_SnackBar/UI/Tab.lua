-- SnackBar: its Module Tab in the Omny Forever Hub.
-- Left: the Bar's settings: the Layout (One Bar or Stacked), the
-- orientation, icon size, spacing and scale, when a count is low and when a
-- Buff runs out soon, and switches (Show the Bar, Lock, Background, Click to
-- use, Hide empty), Reset position.
-- Right, top: the Setup the tab shows (its name as a dropdown: a click lists
-- the Setups, a double click renames; New, Rename, Delete, its
-- place in the priority, Pin, Conditions: a view with the Building Blocks,
-- each Ignore / Is / Is not with its values) and whether it shows now.
-- Below: its Snacks in their order on the Bar, each with its count and Buff,
-- move up / down, Forget (the Learned Buff) and Remove. The settings on the
-- left are the same for every Setup.
-- Right, bottom: consumables to add with a click: those in the bags, or the
-- Common ones (well-known consumables and the other characters' Snacks, no
-- need to own one); a box takes any item by ID or name; an item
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
local ROW_H, ICON = 20, 16
local LIST_TOP = 86
local BAGS_TOP = LIST_TOP + ns.Snacks.MAX * ROW_H + 26
local BAG_ICON, BAG_GAP = 28, 4
local BAG_COLS = math.floor((RIGHT_W + BAG_GAP) / (BAG_ICON + BAG_GAP))
local BAG_ROWS = math.max(1, math.floor((PAGE_H - BAGS_TOP - 60) / (BAG_ICON + BAG_GAP)))

local page
local controls = {} -- refresh functions of the settings
local rows, bagButtons = {}, {}
local emptyText, bagsEmpty, bagsMore, bagsBar
local selected -- the index of the Setup the tab shows (nil: the one on the Bar)

-- Whether the tab is on screen (the Hub open on it).
function Tab.Visible() return page ~= nil and page:IsVisible() end

-- The index of the Setup the tab shows.
function Tab.Selected()
  local count = #ns.App.Setups()
  if selected and selected > count then selected = count end
  return selected or ns.App.active
end

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The parent for new texts and controls: the settings column while it is
-- built, else the page.
local left
local function host() return left or page end

local function heading(text, x, y)
  local h = Style.Text(host(), "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", x, -y)
  h:SetText(text)
  return h
end

-- Settings ------------------------------------------------------------------------------

-- A row of buttons for a choice setting; the picked one in the accent.
local function choice(y, label, key, options)
  local text = Style.Text(host(), "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  local list = {}
  local x = 110
  for _, o in ipairs(options) do
    local b = Style.Button(host(), o.label, o.width or 80, 20, function() ns.App.SetSetting(key, o.value) end)
    b:SetPoint("TOPLEFT", x, -y)
    if o.note then tooltip(b, o.label, o.note) end
    x = x + (o.width or 80) + 4
    list[#list + 1] = { button = b, value = o.value, labels = o.labels }
  end
  controls[#controls + 1] = function(settings)
    for _, entry in ipairs(list) do
      -- A label that depends on the direction (Anchor: Left / Top).
      if entry.labels then entry.button.label:SetText(entry.labels[settings.orientation] or entry.labels.horizontal) end
      local color = settings[key] == entry.value and C.accent or C.dim
      entry.button.label:SetTextColor(color[1], color[2], color[3])
    end
  end
end

-- "-" value "+" for a number setting.
local function stepper(y, label, key, note)
  local text = Style.Text(host(), "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD + 4, -y - 4)
  text:SetText(label)
  if note then
    local hit = CreateFrame("Frame", nil, host())
    hit:SetAllPoints(text)
    hit:EnableMouse(true)
    tooltip(hit, label, note)
  end
  local minus = Style.Button(host(), "-", 20, 20, function() ns.App.StepSetting(key, -1) end)
  minus:SetPoint("TOPLEFT", 110, -y)
  local value = Style.Text(host(), "GameFontHighlightSmall", C.text)
  value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  value:SetWidth(104)
  value:SetJustifyH("CENTER")
  local plus = Style.Button(host(), "+", 20, 20, function() ns.App.StepSetting(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  controls[#controls + 1] = function(settings) value:SetText(Format.Setting(key, settings[key])) end
end

-- A switch for setting `key`; `set` and `get` instead of the setting itself when given.
local function switch(y, label, key, note, set, get)
  local s = Style.Switch(host(), label, set or function(on) ns.App.SetSetting(key, on) end)
  s:SetPoint("TOPLEFT", PAD + 4, -y)
  if note then tooltip(s, label, note) end
  controls[#controls + 1] = function(settings)
    if get then s:SetOn(get() == true) else s:SetOn(settings[key]) end
  end
end

local function createSettings()
  local column = CreateFrame("Frame", nil, page)
  column:SetPoint("TOPLEFT")
  column:SetPoint("BOTTOMLEFT")
  column:SetWidth(LEFT_W)
  Style.Fill(column, C.panel)
  left = column -- the texts and controls of the column live on it (else its fill would hide them)
  local edge = Style.Rect(column, C.line, "BORDER")
  edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)

  heading("THE BAR", PAD + 4, PAD)
  local own = Style.Text(column, "GameFontDisableSmall", C.faint)
  own:SetPoint("TOPLEFT", PAD + 90, -PAD)
  own:SetText("The same for every Setup")
  choice(40, "Layout", "layout", {
    { label = "One Bar", value = "one", note = "Each icon shows its count and the time left of its Buff." },
    { label = "Stacked", value = "stacked",
      note = "Two bars: the counts at the bottom, the times of the Buffs on top of them." },
  })
  choice(66, "Direction", "orientation", {
    { label = "Horizontal", value = "horizontal" }, { label = "Vertical", value = "vertical" },
  })
  local anchorNote = "The side of the Bar that stays in place when Snacks come and go (Hide empty, another Setup)."
  choice(92, "Anchor", "anchor", {
    { label = "Left", value = "start", width = 54, note = anchorNote, labels = { horizontal = "Left", vertical = "Top" } },
    { label = "Center", value = "center", width = 54, note = anchorNote },
    { label = "Right", value = "end", width = 54, note = anchorNote, labels = { horizontal = "Right", vertical = "Bottom" } },
  })
  stepper(122, "Icon size", "size")
  stepper(146, "Spacing", "gap")
  stepper(170, "Scale", "scale")
  stepper(196, "Low count", "lowCount", "A count at or below this is shown bigger and in orange.")
  stepper(220, "Running out", "warnSeconds", "A Buff with this little time left is shown in orange.")
  switch(250, "Show the Bar", "shown")
  switch(274, "Lock position", "locked", "Unlock to move the Bar (Edit layout opens with the Bar"
    .. " selected); Lock saves its place.", ns.App.SetLocked, ns.App.Locked)
  switch(298, "Background", "background")
  switch(322, "Click to use", "clickToUse", "A click on an icon uses that Snack.")
  switch(346, "Hide empty", "hideEmpty", "A Snack with none left in the bags and no Buff running is left off the Bar.")
  switch(370, "Highlight missing Buffs", "highlightMissing",
    "A Snack whose Buff is not running is marked red (only Snacks SnackBar has seen give a Buff).")
  switch(394, "Show what doesn't stack", "showOverlap",
    "Scrolls and some elixirs don't stack with the class Buff of their stat, nor with each other (one crit"
      .. " elixir, Juju Power over Grizzly...). Marked \"class\" or \"other\" (grey) while such a Buff is on you,"
      .. " and \"ask\" (blue) when a class that casts it is in your group or you are one.")
  switch(418, "Ask before replacing", "askReplace",
    "Stones, oils and poisons go on the main hand, then on the off hand. When every weapon already has an"
      .. " enchant, a click opens a popup with the time each has left and asks which to replace (not in"
      .. " combat). Off: the enchant that runs out first is replaced.")
  -- Beside "Lock position" (the column has no room below the switches).
  local reset = Style.Button(column, "Reset position", 100, 20, function() ns.Bar.ResetPosition() end)
  reset:SetPoint("TOPLEFT", LEFT_W - PAD - 100, -272)
  local hint = Style.Text(column, "GameFontDisableSmall", C.faint)
  hint:SetPoint("TOPLEFT", PAD + 4, -446)
  hint:SetWidth(LEFT_W - 2 * PAD - 8)
  hint:SetJustifyH("LEFT")
  hint:SetSpacing(2)
  hint:SetText("Changes made in combat show once it ends. A time with ~ is an estimate: in combat the game may hide"
    .. " your buffs.")
  left = nil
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
  row.remove = Style.Button(row, "Remove", 54, 16, function() ns.App.Remove(row.itemID, Tab.Selected()) end)
  row.remove:SetPoint("RIGHT", -4, 0)
  row.forget = Style.Button(row, "Forget", 48, 16, function() ns.App.Forget(row.itemID) end)
  row.forget:SetPoint("RIGHT", row.remove, "LEFT", -4, 0)
  tooltip(row.forget, "Forget its Buff", "SnackBar learns the Buff again the next time you use it; until then a food it knows uses its built-in Buff.")
  row.down = Style.Button(row, "v", 18, 16, function() ns.App.Move(row.itemID, 1, Tab.Selected()) end)
  row.down:SetPoint("RIGHT", row.forget, "LEFT", -4, 0)
  tooltip(row.down, "Move right / down on the Bar")
  row.up = Style.Button(row, "^", 18, 16, function() ns.App.Move(row.itemID, -1, Tab.Selected()) end)
  row.up:SetPoint("RIGHT", row.down, "LEFT", -2, 0)
  tooltip(row.up, "Move left / up on the Bar")
  row.remove.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  -- Hovering the row shows the item's own tooltip (the buttons keep theirs).
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)) then
      GameTooltip:AddLine(ns.App.Item(self.itemID).name or ("item " .. self.itemID), 1, 1, 1)
    end
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = row
end

local function createList()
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
  local list = ns.App.List(Tab.Selected())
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
      row.forget:SetShown(ns.App.CanForget(id))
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
  if source == "common" then return ns.App.CommonCandidates(Tab.Selected()) end
  return ns.App.BagCandidates(Tab.Selected())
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
  bagsBar:SetView(offset / BAG_COLS, BAG_ROWS, math.ceil(#list / BAG_COLS))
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
  -- In the page's right margin, beside the icons.
  bagsBar = Style.ScrollBar(page, 3, BAG_ROWS * (BAG_ICON + BAG_GAP) - BAG_GAP)
  bagsBar:SetPoint("TOPLEFT", page, "TOPLEFT", RIGHT_X + RIGHT_W + 5, -BAGS_TOP - 4)
  grid.scrollBar = bagsBar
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

-- The box for any item: an item ID, a pasted item link or the name of an
-- item the game knows.
local function createInput()
  local y = PAGE_H - PAD - 20
  input = CreateFrame("EditBox", nil, page)
  input.itemBox = true
  input:SetSize(260, 20)
  input:SetPoint("TOPLEFT", RIGHT_X + 4, -y)
  Style.Fill(input, C.bg)
  Style.Border(input, C.line)
  input:SetFontObject("GameFontHighlightSmall")
  input:SetTextInsets(6, 6, 0, 0)
  input:SetAutoFocus(false)
  input:SetMaxLetters(255)
  local hint = Style.Text(input, "GameFontDisableSmall", C.faint)
  hint:SetPoint("LEFT", 6, 0)
  hint:SetText("Item ID or name")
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
  -- No shift-click into this box: hooking the chat's link insertion taints
  -- the chat edit box on Forever (secret header width when sending a
  -- whisper). "/snack add" in chat takes a shift-clicked link instead.
  local other = Style.Text(page, "GameFontDisableSmall", C.faint)
  other:SetPoint("LEFT", add, "RIGHT", 8, 0)
  other:SetText("or /snack add + shift-click")
end

-- The Setup ---------------------------------------------------------------------------------

local setupName, setupState, renameBox, nameButton
local setupButtons = {}
local conditionsView
local Conditions = ns.Conditions

local function setups() return ns.App.Setups() end

local function select(i)
  selected = i
  Tab.Refresh()
end
Tab.Select = select

-- Presets: a menu of class > spec > Raid / Dungeon (MenuUtil); picking one
-- starts a new Setup with that list. Without MenuUtil, /snack preset says how.
local function presetMenu(owner)
  local Presets = ns.Presets
  local function apply(p, kind)
    local i = ns.App.ApplyPreset(p, kind)
    if i then select(i) end
  end
  if not (MenuUtil and MenuUtil.CreateContextMenu) then
    ns.App.Print("/snack preset <class> <spec> [dungeon], e.g. /snack preset shaman enhancement")
    return
  end
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle("New Setup from a Preset")
    for _, class in ipairs(Presets.Classes(ns.App.PlayerClass())) do
      local classMenu = root:CreateButton(Presets.CLASS_NAMES[class])
      for _, p in ipairs(Presets.ForClass(class)) do
        if p.dungeon then
          local specMenu = classMenu:CreateButton(p.spec)
          specMenu:CreateButton("Raid", function() apply(p, "raid") end)
          specMenu:CreateButton("Dungeon (cheap)", function() apply(p, "dungeon") end)
        else
          classMenu:CreateButton(p.spec, function() apply(p, "raid") end)
        end
      end
    end
  end)
end

-- The Setups as a menu (MenuUtil), the one the tab shows ticked and the one
-- on the Bar marked; picking one shows it. Without MenuUtil: the next Setup.
local menuClosedAt -- when the Setups menu last closed without a pick (GetTime)
local picked -- a Setup was picked in the open menu

local function setupMenu(owner)
  local list, shown = setups(), Tab.Selected()
  if not (MenuUtil and MenuUtil.CreateContextMenu) then
    select(shown < #list and shown + 1 or 1)
    return
  end
  GameTooltip:Hide()
  local function generate(_, root)
    root:CreateTitle("Setups")
    for i, s in ipairs(list) do
      local text = (i == shown and "> " or "   ") .. s.name .. (i == ns.App.active and "  (on the Bar)" or "")
      root:CreateButton(text, function()
        picked = true
        select(i)
      end)
    end
  end
  -- Under the box like a dropdown (a context menu would open at the cursor).
  if Menu and Menu.GetManager and MenuVariants and AnchorUtil and MenuUtil.CreateRootMenuDescription then
    local root = MenuUtil.CreateRootMenuDescription(MenuVariants.GetDefaultMenuMixin())
    generate(owner, root)
    picked = false
    -- Closed by a click on the box (not by a pick): that click only closes it.
    if root.AddMenuReleasedCallback then
      root:AddMenuReleasedCallback(function() menuClosedAt = not picked and GetTime() or nil end)
    end
    Menu.GetManager():OpenMenu(owner, root, AnchorUtil.CreateAnchor("TOPLEFT", owner, "BOTTOMLEFT", 0, -2))
  else
    MenuUtil.CreateContextMenu(owner, generate)
  end
end

local function startRename()
  renameBox:SetText(setups()[Tab.Selected()].name)
  renameBox:Show()
  renameBox:SetFocus()
end

local function createSetup()
  heading("SETUP", RIGHT_X + 4, PAD + 4)
  -- The Setup's name as a dropdown: a click opens the Setups menu, a double
  -- click renames. The menu waits a moment, so a double click doesn't open
  -- it first.
  local nameHit = CreateFrame("Button", nil, page)
  nameHit:SetSize(184, 20)
  nameHit:SetPoint("TOPLEFT", RIGHT_X + 50, -PAD)
  Style.Fill(nameHit, C.button)
  Style.Border(nameHit, C.line)
  Style.Highlight(nameHit)
  setupName = Style.Text(nameHit, "GameFontHighlight", C.text)
  setupName:SetPoint("LEFT", 8, 0)
  setupName:SetPoint("RIGHT", -24, 0)
  setupName:SetJustifyH("LEFT")
  setupName:SetWordWrap(false)
  -- The dropdown marker: a divider and a small "v" chevron on the right.
  local divider = Style.Rect(nameHit, C.line, "BORDER")
  divider:SetPoint("TOPRIGHT", -20, 0)
  divider:SetPoint("BOTTOMRIGHT", -20, 0)
  divider:SetWidth(1)
  for side = -1, 1, 2 do
    local stroke = Style.Rect(nameHit, C.dim, "ARTWORK")
    stroke:SetSize(6, 2)
    stroke:SetPoint("CENTER", nameHit, "RIGHT", -10 + side * 2, -1)
    stroke:SetRotation(side * math.pi / 4) -- left stroke falls, right one rises: "v"
  end
  nameHit:RegisterForClicks("LeftButtonUp")
  nameButton = nameHit
  tooltip(nameHit, "Setups", "Click: pick a Setup (in their order of priority). Double-click: rename it.")
  local pending
  nameHit:SetScript("OnClick", function(self)
    -- A click on the box while the menu is open closes it (the press already
    -- did) instead of opening it again.
    if menuClosedAt and GetTime() - menuClosedAt < 0.5 then
      menuClosedAt = nil
      return
    end
    menuClosedAt = nil
    if pending then
      pending = nil
      startRename()
      return
    end
    local token = {}
    pending = token
    C_Timer.After(0.3, function()
      if pending ~= token then return end
      pending = nil
      setupMenu(self)
    end)
  end)

  renameBox = CreateFrame("EditBox", nil, page)
  renameBox:SetAllPoints(nameButton)
  renameBox:SetFrameLevel(nameButton:GetFrameLevel() + 2)
  Style.Fill(renameBox, C.bg)
  Style.Border(renameBox, C.accent)
  renameBox:SetFontObject("GameFontHighlightSmall")
  renameBox:SetTextInsets(6, 6, 0, 0)
  renameBox:SetAutoFocus(false)
  renameBox:SetMaxLetters(ns.Snacks.NAME_MAX)
  renameBox:Hide()
  -- Enter or a click elsewhere keeps the name typed, Escape the old one;
  -- either way the box closes (it would else stay open without focus).
  local cancel = false
  renameBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  renameBox:SetScript("OnEscapePressed", function(self)
    cancel = true
    self:ClearFocus()
  end)
  renameBox:SetScript("OnEditFocusLost", function(self)
    if not self:IsShown() then return end
    if not cancel then ns.App.RenameSetup(Tab.Selected(), self:GetText()) end
    cancel = false
    self:Hide()
    Tab.Refresh()
  end)

  local x = RIGHT_X + 50 + 184 + 12
  local function button(key, label, w, onClick, line, note)
    local b = Style.Button(page, label, w, 20, onClick)
    b:SetPoint("TOPLEFT", x, -PAD)
    x = x + w + 4
    tooltip(b, line, note)
    setupButtons[key] = b
    return b
  end
  button("new", "New", 42, function()
    local i = ns.App.NewSetup(Tab.Selected())
    if i then select(i) end
  end, "New Setup", "Starts with this Setup's Snacks, on top of the priority. Give it Conditions to make"
    .. " it show.")
  button("rename", "Rename", 54, startRename, "Rename this Setup", "Or double-click its name.")
  button("delete", "Delete", 50, function()
    if ns.App.DeleteSetup(Tab.Selected()) then select(nil) end
  end, "Delete this Setup", "The Default Setup cannot be deleted.")
  button("up", "^", 18, function()
    local i = Tab.Selected()
    if ns.App.MoveSetup(i, -1) then select(i - 1) end
  end, "Higher priority", "When several Setups hold, the highest one shows.")
  button("down", "v", 18, function()
    local i = Tab.Selected()
    if ns.App.MoveSetup(i, 1) then select(i + 1) end
  end, "Lower priority", "The Default Setup always stays last.")

  setupState = Style.Text(page, "GameFontHighlightSmall", C.dim)
  setupState:SetPoint("TOPLEFT", RIGHT_X + 4, -PAD - 30)
  setupState:SetWidth(RIGHT_W - 230)
  setupState:SetJustifyH("LEFT")
  setupState:SetWordWrap(false)
  local conditions = Style.Button(page, "Conditions", 80, 20, function()
    conditionsView:SetShown(not conditionsView:IsShown())
    Tab.Refresh()
  end)
  conditions:SetPoint("TOPRIGHT", -PAD, -PAD - 26)
  tooltip(conditions, "When this Setup shows", "Instance type, group, resting, equipment set, place.")
  setupButtons.conditions = conditions
  local pin = Style.Button(page, "Pin", 50, 20, function()
    local s = setups()[Tab.Selected()]
    if ns.App.Pinned() == s.name then ns.App.Pin(nil) else ns.App.Pin(s.name) end
  end)
  pin:SetPoint("RIGHT", conditions, "LEFT", -4, 0)
  local presets = Style.Button(page, "Presets", 64, 20, function(self) presetMenu(self) end)
  presets:SetPoint("RIGHT", pin, "LEFT", -4, 0)
  tooltip(presets, "New Setup from a Preset", "Optional: a ready list of consumables per class and spec, from "
    .. ns.Presets.SOURCE .. ". It starts a new Setup you can trim; give it Conditions or Pin it to show it.")
  setupButtons.presets = presets
  tooltip(pin, "Pin / Unpin", "A pinned Setup shows whatever its Conditions say, until unpinned (/snack use auto).")
  setupButtons.pin = pin
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", RIGHT_X, -LIST_TOP + 4)
  rule:SetPoint("TOPRIGHT", -PAD, -LIST_TOP + 4)
  rule:SetHeight(1)
end

local function showSetup()
  local list, i = setups(), Tab.Selected()
  local s = list[i]
  setupName:SetText(s.name)
  local color = i == ns.App.active and C.accent or C.text
  setupName:SetTextColor(color[1], color[2], color[3])
  local pinned = ns.App.Pinned()
  local state
  if i == ns.App.active then state = "|cff2ec4b6On the Bar now|r" .. (pinned == s.name and " (pinned)" or "")
  else state = "Not on the Bar" end
  local rule
  if s.default then rule = "shows when no other Setup does"
  else rule = Conditions.Summary(s.conditions)
    rule = rule and ("shows when: " .. rule) or "|cffe64c4cno Conditions: never shows|r" end
  setupState:SetText(state .. " - " .. rule)
  setupButtons.delete:SetShown(not s.default)
  setupButtons.rename:SetShown(true)
  setupButtons.up:SetShown(not s.default and i > 1)
  setupButtons.down:SetShown(not s.default and list[i + 1] ~= nil and not list[i + 1].default)
  setupButtons.conditions:SetShown(not s.default)
  setupButtons.pin.label:SetText(pinned == s.name and "Unpin" or "Pin")
  setupButtons.new:SetShown(#list < ns.Snacks.MAX_SETUPS)
  if s.default and conditionsView:IsShown() then conditionsView:Hide() end
end

-- Conditions --------------------------------------------------------------------------------

local SEGMENTS = { { "ignore", "Ignore", 46 }, { "is", "Is", 28 }, { "isnot", "Is not", 46 } }
local BLOCK_H = { InstanceType = 54, Group = 30, Resting = 30, EquipmentSet = 56, Place = 92 }
local LABEL_X, SEG_X, VALUES_X = 8, 110, 244
local VALUES_W = RIGHT_W - VALUES_X - 8
local blockRows = {}

local function stateOf(cond)
  if not cond then return "ignore" end
  return cond.negated and "isnot" or "is"
end

-- A button from row's pool (created on first use).
local function pooled(row, k)
  row.pool = row.pool or {}
  local b = row.pool[k]
  if not b then
    b = Style.Button(row, "", 40, 20, function(self) self.onClick() end)
    row.pool[k] = b
  end
  return b
end

-- Lays out buttons for values (text, ticked, onClick) from VALUES_X, wrapping.
local function flow(row, items, top)
  local x, y = 0, 0
  for k, item in ipairs(items) do
    local b = pooled(row, k)
    b.label:SetText(item.text)
    -- The text's real width where the client gives it (a guess from its length else).
    local textW = b.label.GetStringWidth and b.label:GetStringWidth()
    if type(textW) ~= "number" or textW <= 0 then textW = #item.text * 6 end
    local w = math.max(30, math.ceil(textW) + 16)
    if x > 0 and x + w > VALUES_W then x, y = 0, y + 24 end
    b:SetSize(w, 20)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", VALUES_X + x, -(top or 4) - y)
    b.label:SetText(item.text)
    local color = item.ticked and C.accent or C.dim
    b.label:SetTextColor(color[1], color[2], color[3])
    b.onClick = item.onClick
    b:Show()
    x = x + w + 4
  end
  for k = #items + 1, #(row.pool or {}) do row.pool[k]:Hide() end
end

local placeBox

local function createConditions()
  conditionsView = CreateFrame("Frame", nil, page)
  conditionsView:SetPoint("TOPLEFT", RIGHT_X, -LIST_TOP + 2)
  conditionsView:SetSize(RIGHT_W, PAGE_H - LIST_TOP - 2)
  conditionsView:SetFrameLevel(page:GetFrameLevel() + 30)
  conditionsView:EnableMouse(true)
  Style.Fill(conditionsView, C.panel)
  local intro = Style.Text(conditionsView, "GameFontHighlightSmall", C.dim)
  intro:SetPoint("TOPLEFT", 8, -8)
  intro:SetWidth(RIGHT_W - 124)
  intro:SetJustifyH("LEFT")
  intro:SetWordWrap(false)
  intro:SetText("Shows when every row holds (several values: any one).")
  local back = Style.Button(conditionsView, "Back to Snacks", 100, 20, function()
    conditionsView:Hide()
    Tab.Refresh()
  end)
  back:SetPoint("TOPRIGHT", -4, -4)
  local y = 32
  for _, block in ipairs(Conditions.BLOCKS) do
    local row = CreateFrame("Frame", nil, conditionsView)
    row:SetPoint("TOPLEFT", 0, -y)
    row:SetSize(RIGHT_W, BLOCK_H[block])
    local label = Style.Text(row, "GameFontHighlightSmall", C.text)
    label:SetPoint("TOPLEFT", LABEL_X, -8)
    label:SetText(Conditions.LABELS[block])
    row.segments = {}
    local x = SEG_X
    for _, seg in ipairs(SEGMENTS) do
      local b = Style.Button(row, seg[2], seg[3], 20, function() ns.App.SetBlock(Tab.Selected(), block, seg[1]) end)
      b:SetPoint("TOPLEFT", x, -4)
      x = x + seg[3] + 2
      row.segments[seg[1]] = b
    end
    row.note = Style.Text(row, "GameFontDisableSmall", C.faint)
    row.note:SetPoint("TOPLEFT", VALUES_X, -8)
    row.note:SetWidth(VALUES_W)
    row.note:SetJustifyH("LEFT")
    local line = Style.Rect(row, C.line, "BORDER")
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    blockRows[block] = row
    y = y + BLOCK_H[block]
  end
  -- Place: a box for a name and "Add current zone".
  local row = blockRows.Place
  placeBox = CreateFrame("EditBox", nil, row)
  placeBox:SetSize(150, 20)
  placeBox:SetPoint("TOPLEFT", VALUES_X, -(BLOCK_H.Place - 26))
  Style.Fill(placeBox, C.bg)
  Style.Border(placeBox, C.line)
  placeBox:SetFontObject("GameFontHighlightSmall")
  placeBox:SetTextInsets(6, 6, 0, 0)
  placeBox:SetAutoFocus(false)
  local function addPlace()
    local text = (placeBox:GetText() or ""):match("^%s*(.-)%s*$")
    if text ~= "" then ns.App.ToggleValue(Tab.Selected(), "Place", text) end
    placeBox:SetText("")
    placeBox:ClearFocus()
  end
  placeBox:SetScript("OnEnterPressed", addPlace)
  placeBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  row.add = Style.Button(row, "Add", 40, 20, addPlace)
  row.add:SetPoint("LEFT", placeBox, "RIGHT", 4, 0)
  row.current = Style.Button(row, "Add current zone", 110, 20, function()
    local here = ns.Game.CurrentPlace()
    if here then ns.App.ToggleValue(Tab.Selected(), "Place", here) end
  end)
  row.current:SetPoint("LEFT", row.add, "RIGHT", 4, 0)
  tooltip(row.add, "Add a place", "A zone, subzone or instance name, as the game shows it (any case).")
  conditionsView:Hide()
end

local function showConditions()
  if not conditionsView:IsShown() then return end
  local i = Tab.Selected()
  local s = setups()[i]
  if not s or s.default then conditionsView:Hide() return end
  for _, block in ipairs(Conditions.BLOCKS) do
    local row, cond = blockRows[block], s.conditions[block]
    local state = stateOf(cond)
    for key, b in pairs(row.segments) do
      local color = key == state and C.accent or C.dim
      b.label:SetTextColor(color[1], color[2], color[3])
    end
    local items = {}
    local values = cond and cond.values or {}
    local function has(v)
      for _, x in ipairs(values) do if x:lower() == v:lower() then return true end end
      return false
    end
    local note
    if cond and Conditions.HAS_VALUES[block] then
      if block == "InstanceType" or block == "Group" then
        for _, v in ipairs(Conditions.OPTIONS[block]) do
          items[#items + 1] = { text = Conditions.LABELS[v], ticked = has(v),
            onClick = function() ns.App.ToggleValue(i, block, v) end }
        end
      elseif block == "EquipmentSet" then
        local names, seen = {}, {}
        for _, set in ipairs(ns.Game.EquipmentSets()) do
          if not seen[set.name] then seen[set.name] = true; names[#names + 1] = set.name end
        end
        for _, v in ipairs(values) do if not seen[v] then seen[v] = true; names[#names + 1] = v end end
        for _, v in ipairs(names) do
          items[#items + 1] = { text = v, ticked = has(v), onClick = function() ns.App.ToggleValue(i, block, v) end }
        end
        if #names == 0 then note = "No equipment sets yet: make one in the character window." end
      else -- Place: one chip per name, a click takes it away
        for _, v in ipairs(values) do
          items[#items + 1] = { text = v .. "  x", ticked = true, onClick = function() ns.App.ToggleValue(i, block, v) end }
        end
        if #values == 0 then note = "Type a place below, or add the current zone." end
      end
      if not note and #values == 0 then note = "|cffe64c4cPick at least one.|r" end
    elseif cond then
      note = "In an inn or a city." -- Resting
    else
      note = "Ignored."
    end
    flow(row, items, 4)
    row.note:ClearAllPoints()
    row.note:SetPoint("TOPLEFT", VALUES_X, #items > 0 and -(4 + 24) or -8)
    row.note:SetText(note or "")
    if block == "Place" then
      local on = cond ~= nil
      placeBox:SetShown(on)
      row.add:SetShown(on)
      row.current:SetShown(on)
    end
  end
end

-- Refresh / Build ------------------------------------------------------------------------

-- Shows the settings, the Snacks and the bags as they are now, while the tab
-- is shown (the page's OnShow catches up on changes made meanwhile).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local settings = ns.App.Settings()
  for _, refresh in ipairs(controls) do refresh(settings) end
  showSetup()
  showList()
  showBags()
  showConditions()
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`; once).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  createSettings()
  createList()
  createBags()
  createInput()
  createSetup()
  createConditions()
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
  local all = ns.App.Setups()
  if #all > 1 then
    local s = all[ns.App.active]
    tip:AddLine("Setup: " .. (s and s.name or "?") .. (ns.App.Pinned() and " (pinned)" or ""), C.dim[1], C.dim[2], C.dim[3])
  end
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
