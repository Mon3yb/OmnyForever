-- SnackBar: its Module Tab in the Omny Forever Hub. Five sub-tabs and, at the
-- right end of their row, the switch Everything in my bags (Bag Mode): it is
-- for the whole Bar, whichever sub-tab shows. While it is on the Setups rest,
-- which the Setups sub-tab says; they can still be edited.
--
-- Setups (the workspace)
--   Left: how the Bar picks its Setup (Automatic by the Conditions, or one
--   Pinned) with what that means, then the Setups in their order of priority.
--   Two marks that never mix: the highlighted row is the Setup the right side
--   edits; the ON BAR / PINNED tag is the Setup the Bar shows now. New,
--   Presets, Up / Down (priority) below the list; a double click renames, a
--   drag moves a Setup in the priority, a right-click opens its menu.
--   Right: the Setup being edited. Its name with Pin, Rename, Delete and
--   whether and when it shows; below, Snacks (its Snacks in their order on the
--   Bar with count and Buff, move (^ v or a drag), Forget, remove, a
--   right-click menu, all sorted by kind or by name on a click; beside them the picker: the consumables in the bags or
--   the Common ones, a box that searches them and adds any item by ID or name,
--   an item dragged onto the page) and Conditions (the Building
--   Blocks, each Ignore / Is / Is not with its values). On a wide page both
--   show side by side, else as two sub-tabs.
-- In my bags
--   A card with the consumables in the bags now, by kind: what the Bar shows in
--   Bag Mode. A click crosses an item out (off the Bar for good, still in the
--   card), another brings it back.
-- Shopping (UI/Shop.lua)
--   Every Snack of every Setup with its Want, and the Shopping List.
-- Reagents (UI/Reagents.lua)
--   The items the class's spells use up: which are followed, and from which
--   count on they show.
-- Bar appearance
--   The settings of the Bar itself, the same for every Setup: its Layout,
--   direction, Anchor, where a second line goes, sizes; when a count is low and a Buff runs out soon,
--   what is marked; Show, Background, Click to use, Hide empty, Hide used, Ask
--   before replacing. The Bar is moved with the Hub's Move... > Bar (the
--   Core's layout editor, which also resets it), not from this page.
--
-- The page is at least 838 x 489 and grows with the Hub: the Hub calls
-- page.OmnyResize(w, h) (set in Tab.Build) and the tab lays itself out anew.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Format = ns.Format
local Conditions = ns.Conditions

local Tab = {}
ns.Tab = Tab

local MIN_W, MIN_H = OmnyForever.PAGE_W or 838, OmnyForever.PAGE_H or 489
local PAD = 16
local HEAD_H = 34 -- the sub-tab row
local SELECTED = { 0.153, 0.2, 0.271, 1 } -- the row being edited
local QUIET = { 0.765, 0.808, 0.855 }
local RED = "|cffe64c4c"
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

local page
local W, H = MIN_W, MIN_H -- the page as last laid out
local view -- the sub-tab shown: "setups", "bags", "shop", "reagents" or "bar" (first: "bags" in Bag Mode, else "setups")
local modeSwitch
local views, viewButtons = {}, {}
local selected -- the index of the Setup the tab edits (nil: the one on the Bar)

-- Whether the tab is on screen (the Hub open on it).
function Tab.Visible() return page ~= nil and page:IsVisible() end

-- The index of the Setup the tab edits.
function Tab.Selected()
  local count = #ns.App.Setups()
  if selected and selected > count then selected = count end
  return selected or ns.App.active
end

local function setups() return ns.App.Setups() end

local function select(i)
  selected = i
  Tab.Refresh()
end
Tab.Select = select

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

local function tooltip(owner, line, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function heading(parent, text, x, y)
  local h = Style.Text(parent, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", x, -y)
  h:SetText(text)
  return h
end

local function paragraph(parent, template, color)
  local t = Style.Text(parent, template or "GameFontDisableSmall", color or C.faint)
  t:SetJustifyH("LEFT")
  t:SetJustifyV("TOP")
  t:SetSpacing(2)
  return t
end

-- Marks a button as the picked one of its group: accent label and underline.
local function setChosen(b, on)
  if not b.mark then
    b.mark = Style.Rect(b, C.accent, "OVERLAY")
    b.mark:SetPoint("BOTTOMLEFT", 1, 1)
    b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
    b.mark:SetHeight(2)
  end
  b.mark:SetShown(on)
  local color = on and C.accent or C.dim
  b.label:SetTextColor(color[1], color[2], color[3])
end

local function itemTooltip(owner, anchor, itemID, extra)
  GameTooltip:SetOwner(owner, anchor)
  if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, itemID)) then
    GameTooltip:AddLine(ns.App.Item(itemID).name or ("item " .. itemID), 1, 1, 1)
  end
  if extra then GameTooltip:AddLine(extra, C.accent[1], C.accent[2], C.accent[3]) end
  GameTooltip:Show()
end

-- Bar appearance ------------------------------------------------------------------------

local controls = {} -- refresh functions of the settings
local cards = {} -- shape, warn, behave: each lays its rows out from card.y down
local barHint
local CONTROL_X = 120

local function card(key, title)
  local f = CreateFrame("Frame", nil, views.bar)
  Style.Fill(f, C.bg)
  Style.Border(f, C.line)
  heading(f, title, 12, 10)
  f.y, f.notes = 28, {}
  cards[key] = f
  return f
end

-- One faint line explaining the row above it.
local function note(f, x, text)
  local n = Style.Text(f, "GameFontDisableSmall", C.faint)
  n:SetPoint("TOPLEFT", x, -f.y)
  n:SetJustifyH("LEFT")
  n:SetWordWrap(false)
  n:SetText(text)
  f.notes[#f.notes + 1] = { text = n, x = x }
  f.y = f.y + 16
end

-- A row of buttons for a choice setting; the picked one marked.
local function choice(f, label, key, options)
  local text = Style.Text(f, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", 12, -f.y - 4)
  text:SetText(label)
  local list = {}
  local x = CONTROL_X
  for _, o in ipairs(options) do
    local b = Style.Button(f, o.label, o.width or 80, 20, function() ns.App.SetSetting(key, o.value) end)
    b:SetPoint("TOPLEFT", x, -f.y)
    if o.note then tooltip(b, o.label, o.note) end
    x = x + (o.width or 80) + 4
    list[#list + 1] = { button = b, value = o.value, labels = o.labels }
  end
  f.y = f.y + 26
  controls[#controls + 1] = function(settings)
    for _, entry in ipairs(list) do
      -- A label that depends on the direction (Anchor: Left / Top).
      if entry.labels then entry.button.label:SetText(entry.labels[settings.orientation] or entry.labels.horizontal) end
      setChosen(entry.button, settings[key] == entry.value)
    end
  end
end

-- "-" value "+" for a number setting.
local function stepper(f, label, key, noteText)
  local text = Style.Text(f, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", 12, -f.y - 4)
  text:SetText(label)
  local minus = Style.Button(f, "-", 20, 20, function() ns.App.StepSetting(key, -1) end)
  minus:SetPoint("TOPLEFT", CONTROL_X, -f.y)
  local value = Style.Text(f, "GameFontHighlightSmall", C.text)
  value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
  value:SetWidth(104)
  value:SetJustifyH("CENTER")
  local plus = Style.Button(f, "+", 20, 20, function() ns.App.StepSetting(key, 1) end)
  plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
  f.y = f.y + 24
  if noteText then
    note(f, 12, noteText)
    f.y = f.y + 2
  end
  controls[#controls + 1] = function(settings) value:SetText(Format.Setting(key, settings[key])) end
end

-- A switch for setting `key` with one line saying what it does (and the long
-- story as its tooltip); `set` and `get` instead of the setting itself when given.
local function switch(f, label, key, noteText, tip, set, get)
  local s = Style.Switch(f, label, set or function(on) ns.App.SetSetting(key, on) end)
  s:SetPoint("TOPLEFT", 12, -f.y - 2)
  if tip then tooltip(s, label, tip) end
  f.y = f.y + 20
  if noteText then note(f, 49, noteText) end
  f.y = f.y + 4
  controls[#controls + 1] = function(settings)
    if get then s:SetOn(get() == true) else s:SetOn(settings[key]) end
  end
  return s
end

local function createBarView()
  local v = views.bar
  local intro = Style.Text(v, "GameFontHighlightSmall", C.dim)
  intro:SetPoint("TOPLEFT", PAD, -10)
  intro:SetText("How the Bar looks and behaves. These settings are the same for every Setup and every Bar.")

  local f = card("shape", "SHAPE AND SIZE")
  choice(f, "Layout", "layout", {
    { label = "One Bar", value = "one", note = "Each icon shows its count and the time left of its Buff." },
    { label = "Stacked", value = "stacked",
      note = "Two bars: the counts at the bottom, the times of the Buffs on top of them." },
  })
  choice(f, "Direction", "orientation", {
    { label = "Horizontal", value = "horizontal" }, { label = "Vertical", value = "vertical" },
  })
  local anchorNote = "The side of the Bar that stays in place when Snacks come and go (Hide empty, another Setup)."
  choice(f, "Anchor", "anchor", {
    { label = "Left", value = "start", width = 54, note = anchorNote, labels = { horizontal = "Left", vertical = "Top" } },
    { label = "Center", value = "center", width = 54, note = anchorNote },
    { label = "Right", value = "end", width = 54, note = anchorNote, labels = { horizontal = "Right", vertical = "Bottom" } },
  })
  local growNote = "Where the Snacks after the first 12 go. The first line stays where it is."
  choice(f, "After 12", "grow", {
    { label = "Down", value = "after", width = 54, note = growNote, labels = { horizontal = "Down", vertical = "Right" } },
    { label = "Up", value = "before", width = 54, note = growNote, labels = { horizontal = "Up", vertical = "Left" } },
  })
  f.y = f.y + 4
  stepper(f, "Icon size", "size")
  stepper(f, "Spacing", "gap")
  stepper(f, "Scale", "scale")
  f.y = f.y + 4
  -- Bars: one more, or the last one less (its Snacks are on Bar 1 again).
  do
    local text = Style.Text(f, "GameFontHighlightSmall", C.dim)
    text:SetPoint("TOPLEFT", 12, -f.y - 4)
    text:SetText("Bars")
    local minus = Style.Button(f, "-", 20, 20, function() ns.App.RemoveBar() end)
    minus:SetPoint("TOPLEFT", CONTROL_X, -f.y)
    tooltip(minus, "Remove the last Bar", "Its Snacks are on Bar 1 again, in every Setup of every character.")
    local value = Style.Text(f, "GameFontHighlightSmall", C.text)
    value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
    value:SetWidth(104)
    value:SetJustifyH("CENTER")
    local plus = Style.Button(f, "+", 20, 20, function() ns.App.AddBar() end)
    plus:SetPoint("LEFT", value, "RIGHT", 6, 0)
    tooltip(plus, "Add a Bar", "One more Bar, empty at first. A right-click on a Snack of a Setup (Show on) puts it there;"
      .. " Move... places each Bar on its own.")
    f.y = f.y + 24
    note(f, 12, "Each Bar is placed with Move... A Snack's Bar: right-click its row.")
    f.y = f.y + 2
    controls[#controls + 1] = function()
      local n = ns.App.Bars()
      value:SetText(n .. " of " .. ns.Snacks.MAX_BARS)
      minus:SetAlpha(n > 1 and 1 or 0.4)
      plus:SetAlpha(n < ns.Snacks.MAX_BARS and 1 or 0.4)
    end
  end
  f.y = f.y + 4

  f = card("warn", "WARNINGS")
  stepper(f, "Low count", "lowCount", "At or below this the count is bigger and orange.")
  stepper(f, "Running out", "warnSeconds", "A Buff with this little time left turns orange.")
  switch(f, "Highlight missing Buffs", "highlightMissing", "Marks a Snack red while its Buff is not running.",
    "A Snack whose Buff is not running is marked red (only Snacks SnackBar has seen give a Buff).")
  switch(f, "Show what doesn't stack", "showOverlap", "Marks Snacks a Buff on you or a class Buff replaces.",
    "Scrolls and some elixirs don't stack with the class Buff of their stat, nor with each other (one crit"
      .. " elixir, Juju Power over Grizzly...). Marked \"class\" or \"other\" (grey) while such a Buff is on you,"
      .. " and \"ask\" (blue) when a class that casts it is in your group or you are one.")
  f.y = f.y + 2

  f = card("behave", "BEHAVIOUR")
  switch(f, "Show the Bar", "shown")
  switch(f, "Background", "background")
  switch(f, "Click to use", "clickToUse", "A click on an icon uses that Snack.")
  switch(f, "Hide empty", "hideEmpty", "Leaves out a Snack with none left and no Buff running.",
    "A Snack with none left in the bags and no Buff running is left off the Bar.")
  switch(f, "Hide used", "hideUsed", "Leaves out a Snack while its Buff runs, until it runs out.",
    "A Snack whose Buff is running is left off the Bar and comes back once the Buff has as little time left as"
      .. " Running out says (or has ended, with Running out at never). Changes in combat show once it ends.")
  switch(f, "Twins count as one", "twins", "A food stands for every food with the very same Well Fed.",
    "A food Snack stands for every food that gives the very same Well Fed (its Twins, for example each +20"
      .. " Agility food). The Bar counts all of them in your bags and a click eats what is there: leftovers"
      .. " first, the food you picked last. Well Fed from any of them is its Buff. The Shopping page counts"
      .. " them together and buys the cheapest. Off: only the food you picked counts.")
  switch(f, "Ask before replacing", "askReplace", "Weapon Snacks ask which enchant to replace.",
    "Stones, oils and poisons go on the main hand, then on the off hand. When every weapon already has an"
      .. " enchant, a click opens a popup with the time each has left and asks which to replace (not in"
      .. " combat). Off: the enchant that runs out first is replaced.")
  switch(f, "Show cooldowns", "showCooldown", "The item's cooldown as a swipe over its icon.",
    "The item's cooldown as a swipe over its icon, as in your bags: the short wait after any use, the shared"
      .. " potion cooldown, a food's own.")
  f.y = f.y + 2

  barHint = paragraph(v)
  barHint:SetText("Changes made in combat show once it ends. A time with ~ is an estimate: in combat the game may"
    .. " hide your buffs.")
end

-- Two columns of cards (Shape, Warnings below it | Behaviour); three on a wide page.
local function layoutBar()
  local three = W >= 1180
  local n, gap, top = three and 3 or 2, 12, 32
  local cw = math.min(460, math.floor((W - 2 * PAD - (n - 1) * gap) / n))
  local function place(f, col, y)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", PAD + col * (cw + gap), -y)
    f:SetSize(cw, f.y)
    for _, entry in ipairs(f.notes) do entry.text:SetWidth(cw - entry.x - 12) end
  end
  place(cards.shape, 0, top)
  if three then
    place(cards.warn, 1, top)
    place(cards.behave, 2, top)
  else
    place(cards.warn, 0, top + cards.shape.y + gap)
    place(cards.behave, 1, top)
  end
  barHint:ClearAllPoints()
  barHint:SetPoint("TOPLEFT", PAD + (n - 1) * (cw + gap) + 2, -(top + cards.behave.y + gap))
  barHint:SetWidth(cw - 4)
end

-- Dragging a row to another place, and the right-click menus ---------------------------------

-- The two lists whose rows can be dragged (as DingDong's Reminders): "items"
-- (the Snacks of the Setup, by item ID) and "setups" (by name; not the
-- Default). Each: rows, step (a row's height with its gap), count() (the rows
-- that can move), key(row) (what the row shows, nil when it cannot move) and
-- move(key, gap) (`gap` rows stand above the place it was let go). A list that
-- scrolls has view() (how many are above the first row, how many rows show) and
-- scroll(n) (n further down) too.
local lists = {}
local renameBox -- the box a Setup is renamed in (made with the detail)
local drag -- while a row is dragged: { list, key, gap (nil outside the list) }
local hold -- while the mouse is down on a row, not yet moved: { list, row, key, wait }
local dragDriver, dropLine, heldFrame
local SCROLL_EVERY = 0.12 -- seconds from row to row while one is dragged past the end of what shows
local HOLD_FOR = 0.2 -- seconds until a held row looks picked up; a click is shorter

-- Whether the row showing `key` in list `name` is the one being dragged.
local function dragged(name, key)
  return drag ~= nil and drag.list == lists[name] and drag.key == key
end

local function stopHold()
  if not hold then return end
  hold = nil
  ns.Game.MoveCursor(false)
  heldFrame:Hide()
  if not drag then dragDriver:Hide() end
end

local function stopDrag()
  stopHold()
  if not drag then return end
  drag = nil
  ns.Game.MoveCursor(false)
  dropLine:Hide()
  dragDriver:Hide()
end

-- The client only calls it a drag once the mouse moves; the frame says before
-- that the row is in hand.
local function onHold(elapsed)
  if hold.list.key(hold.row) ~= hold.key then return stopHold() end -- the row shows something else now
  if hold.wait <= 0 then return ns.Game.MoveCursor(true) end
  hold.wait = hold.wait - elapsed
  if hold.wait > 0 then return end
  heldFrame:ClearAllPoints()
  heldFrame:SetAllPoints(hold.row)
  heldFrame:Show()
  ns.Game.MoveCursor(true)
end

-- Follows the mouse: the line shows where the row would go. Beside the list,
-- or more than a row above or below it, there is no such place. Just above or
-- below the rows a list that has more scrolls on.
local function onDrag(elapsed)
  ns.Game.MoveCursor(true)
  local list = drag.list
  local first, above, count = list.rows[1], 0, list.count()
  if list.view then above, count = list.view() end
  local left, top = first:GetLeft(), first:GetTop()
  if not (left and top) then return end
  local x, y = GetCursorPosition()
  local scale = first:GetEffectiveScale()
  x, y = x / scale - left, top - y / scale
  if x < 0 or x > first:GetWidth() or y < -list.step or y > (count + 1) * list.step then
    drag.gap = nil
    dropLine:Hide()
    return
  end
  if list.scroll then
    local way = y < 0 and -1 or y > count * list.step and 1 or nil
    drag.wait = way and (drag.wait or SCROLL_EVERY) - elapsed or nil
    if way and drag.wait <= 0 then
      drag.wait = nil
      list.scroll(way)
      above, count = list.view()
    end
  end
  local line = clamp(math.floor(y / list.step + 0.5), 0, count)
  drag.gap = above + line
  dropLine:ClearAllPoints()
  dropLine:SetPoint("TOPLEFT", first, "TOPLEFT", 0, 1 - line * list.step)
  dropLine:SetWidth(first:GetWidth())
  dropLine:Show()
end

local function startHold(list, row, button)
  if button ~= "LeftButton" then return end
  local key = list.key(row)
  if key == nil then return end
  hold = { list = list, row = row, key = key, wait = HOLD_FOR }
  dragDriver:Show()
end

local function startDrag(list, row)
  stopHold()
  local key = list.key(row)
  if key == nil then return end
  drag = { list = list, key = key }
  GameTooltip:Hide()
  dragDriver:Show()
  Tab.Refresh()
end

local function drop()
  if not drag then return end
  local list, key, gap = drag.list, drag.key, drag.gap
  stopDrag()
  if not (gap and list.move(key, gap)) then Tab.Refresh() end
end

-- Makes `row` one that can be dragged within list `name`; onUp(row, button)
-- is what else letting go of a mouse button on it does.
local function draggable(row, name, onUp)
  row:SetScript("OnMouseDown", function(self, button) startHold(lists[name], self, button) end)
  row:SetScript("OnMouseUp", function(self, button)
    stopHold()
    if onUp then onUp(self, button) end
  end)
  row:RegisterForDrag("LeftButton")
  row:SetScript("OnDragStart", function(self) startDrag(lists[name], self) end)
  row:SetScript("OnDragStop", drop)
end

local function createDrag()
  local host = views.setups
  dragDriver = CreateFrame("Frame", nil, host)
  dragDriver:Hide()
  dragDriver:SetScript("OnUpdate", function(_, elapsed)
    if drag then onDrag(elapsed) elseif hold then onHold(elapsed) end
  end)
  host:SetScript("OnHide", stopDrag) -- another sub-tab, or the Hub closed
  dropLine = CreateFrame("Frame", nil, host)
  dropLine:SetHeight(2)
  dropLine:SetFrameLevel((host:GetFrameLevel() or 0) + 15) -- above the rows
  Style.Fill(dropLine, C.accent)
  dropLine:Hide()
  heldFrame = CreateFrame("Frame", nil, host)
  heldFrame:SetFrameLevel((host:GetFrameLevel() or 0) + 15)
  Style.Border(heldFrame, C.accent, "OVERLAY")
  heldFrame:Hide()
  Tab.dropLine, Tab.heldFrame = dropLine, heldFrame -- for tests/smoke.lua
end

-- The index of the Setup named `name` (names are unique per character).
local function setupIndex(name)
  for k, s in ipairs(setups()) do if s.name == name then return k end end
end

-- Puts the Setup named `name` where `gap` Setups stand above it; the tab goes
-- on editing the Setup it edited.
local function moveSetup(name, gap)
  local edited = setups()[Tab.Selected()]
  local from = setupIndex(name)
  if not (from and ns.App.MoveSetupTo(from, gap)) then return false end
  if selected and edited then select(setupIndex(edited.name)) end
  return true
end

local startRename -- defined with the list of Setups

-- The menu of a Setup (right-click). It goes by the name: the list may have
-- changed by the time an entry is clicked.
local function setupMenu(owner, name)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  renameBox:ClearFocus() -- a rename still open is taken first
  local i = setupIndex(name)
  local s = i and setups()[i]
  if not s then return end
  local movable = #setups() - 1
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(name)
    root:CreateButton(ns.App.Pinned() == name and "Unpin" or "Pin to the Bar", function()
      if not setupIndex(name) then return end
      ns.App.Pin(ns.App.Pinned() ~= name and name or nil)
    end)
    root:CreateButton("Rename", function()
      local k = setupIndex(name)
      if not k then return end
      select(k)
      startRename()
    end)
    if #setups() < ns.Snacks.MAX_SETUPS then
      root:CreateButton("Duplicate", function()
        local k = setupIndex(name)
        local new = k and ns.App.NewSetup(k)
        if new then select(new) end
      end)
    end
    if not s.default then
      if i > 1 then root:CreateButton("Move to top", function() moveSetup(name, 0) end) end
      if i < movable then root:CreateButton("Move to bottom", function() moveSetup(name, movable) end) end
      root:CreateButton("Delete", function() Tab.AskDelete(setupIndex(name)) end) -- asks first
    end
  end)
end

-- The menu of a Snack of the Setup being edited (right-click).
local function snackMenu(owner, itemID)
  if not (itemID and MenuUtil and MenuUtil.CreateContextMenu) then return end
  local edited = setups()[Tab.Selected()]
  local list = ns.App.List(Tab.Selected())
  local at
  for k, id in ipairs(list) do if id == itemID then at = k end end
  if not (edited and at) then return end
  -- The Setup the menu was opened for, while it is still there.
  local function index() return setupIndex(edited.name) end
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(ns.App.Item(itemID).name or ("item " .. itemID))
    if at > 1 then
      root:CreateButton("Move to top", function() if index() then ns.App.MoveTo(itemID, 0, index()) end end)
    end
    if at < #list then
      root:CreateButton("Move to bottom", function() if index() then ns.App.MoveTo(itemID, #list, index()) end end)
    end
    local others
    for _, s in ipairs(setups()) do
      if s.name ~= edited.name then
        others = others or root:CreateButton("Copy to")
        others:CreateButton(s.name, function()
          local k = setupIndex(s.name)
          if k then ns.App.Add(itemID, k) end
        end)
      end
    end
    -- Several Bars: the one this Snack of this Setup sits on.
    if ns.App.Bars() > 1 then
      local on = root:CreateButton("Show on")
      for n = 1, ns.App.Bars() do
        local function isOn() return index() ~= nil and ns.App.BarOf(itemID, index()) == n end
        local function set() if index() then ns.App.SetBarOf(itemID, n, index()) end end
        if on.CreateRadio then on:CreateRadio("Bar " .. n, isOn, set)
        else on:CreateButton("Bar " .. n .. (isOn() and " (now)" or ""), set) end
      end
    end
    if ns.App.CanForget(itemID) then
      root:CreateButton("Forget its Buff", function() ns.App.Forget(itemID) end)
    end
    root:CreateButton("Remove", function() if index() then ns.App.Remove(itemID, index()) end end)
  end)
end

-- Setups: the list on the left -------------------------------------------------------------

local leftCol, detail
local leftW = 264
local LIST_Y = 130 -- where the Setup rows start in the left column
local modeAuto, modePin, modeText, legend
local setupRows, leftButtons = {}, {}
local lastRowClick = {} -- { index, at }: for the double click that renames

function startRename()
  renameBox:SetText(setups()[Tab.Selected()].name)
  renameBox:Show()
  renameBox:SetFocus()
end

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

-- When a Setup shows, in a few words (for its row in the list).
local function ruleOf(s)
  if s.default then return "when no other Setup shows" end
  local rule = Conditions.Summary(s.conditions)
  return rule or (RED .. "no Conditions: never shows|r")
end

local function createSetupRow(i)
  local row = CreateFrame("Button", nil, leftCol)
  row.setupIndex = i
  row.sel = Style.Fill(row, SELECTED)
  row.bar = Style.Rect(row, C.accent, "OVERLAY") -- the edge of the row being edited
  row.bar:SetPoint("TOPLEFT")
  row.bar:SetPoint("BOTTOMLEFT")
  row.bar:SetWidth(3)
  Style.Highlight(row, 0.08)
  row.rank = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.rank:SetPoint("TOPLEFT", 10, -4)
  row.title = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.title:SetPoint("TOPLEFT", 26, -3)
  row.title:SetPoint("TOPRIGHT", -62, -3)
  row.title:SetJustifyH("LEFT")
  row.title:SetWordWrap(false)
  row.rule = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.rule:SetPoint("TOPLEFT", 26, -15)
  row.rule:SetPoint("TOPRIGHT", -6, -15)
  row.rule:SetJustifyH("LEFT")
  row.rule:SetWordWrap(false)
  -- The Setup the Bar shows now: a tag, apart from the highlight of the row being edited.
  row.tag = CreateFrame("Frame", nil, row)
  row.tag:SetSize(52, 13)
  row.tag:SetPoint("TOPRIGHT", -5, -3)
  Style.Fill(row.tag, { C.accent[1], C.accent[2], C.accent[3], 0.2 })
  row.tag.text = Style.Text(row.tag, "GameFontDisableSmall", C.accent)
  row.tag.text:SetPoint("CENTER")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" then return setupMenu(self, self.setupName) end
    local now = GetTime()
    if Tab.Selected() == i and lastRowClick.index == i and now - lastRowClick.at < 0.4 then
      lastRowClick.index = nil
      startRename()
      return
    end
    lastRowClick.index, lastRowClick.at = i, now
    select(i)
  end)
  row:SetScript("OnEnter", function(self)
    local s = setups()[i]
    if not s or drag then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(s.name, 1, 1, 1)
    GameTooltip:AddLine("Shows " .. (s.default and "" or "when: ") .. ruleOf(s), 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine("Click: edit it on the right. Double-click: rename.", C.accent[1], C.accent[2], C.accent[3])
    GameTooltip:AddLine((s.default and "" or "Drag: change its priority. ") .. "Right-click: menu.",
      C.accent[1], C.accent[2], C.accent[3])
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  draggable(row, "setups")
  setupRows[i] = row
end

local function createLeft()
  leftCol = CreateFrame("Frame", nil, views.setups)
  leftCol:SetPoint("TOPLEFT")
  leftCol:SetPoint("BOTTOMLEFT")
  Style.Fill(leftCol, C.bg)
  local edge = Style.Rect(leftCol, C.line, "BORDER")
  edge:SetPoint("TOPRIGHT")
  edge:SetPoint("BOTTOMRIGHT")
  edge:SetWidth(1)

  -- Automatic or Pinned: which Setup the Bar shows.
  heading(leftCol, "WHICH SETUP THE BAR SHOWS", 12, 12)
  modeAuto = Style.Button(leftCol, "Automatic", 118, 22, function() ns.App.Pin(nil) end)
  modeAuto:SetPoint("TOPLEFT", 12, -30)
  tooltip(modeAuto, "Automatic", "The Conditions choose the Setup (/snack use auto).")
  modePin = Style.Button(leftCol, "Pinned", 118, 22, function()
    local s = setups()[Tab.Selected()]
    if s then ns.App.Pin(s.name) end
  end)
  modePin:SetPoint("LEFT", modeAuto, "RIGHT", 4, 0)
  tooltip(modePin, "Pin the Setup you edit", "The highlighted Setup stays on the Bar whatever the Conditions say,"
    .. " until you choose Automatic again (/snack use <name>).")
  modeText = paragraph(leftCol, "GameFontHighlightSmall", C.dim)
  modeText:SetPoint("TOPLEFT", 12, -58)
  local rule = Style.Rect(leftCol, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", 12, -104)
  rule:SetPoint("TOPRIGHT", -12, -104)
  rule:SetHeight(1)

  heading(leftCol, "SETUPS", 12, 112)
  local order = Style.Text(leftCol, "GameFontDisableSmall", C.faint)
  order:SetPoint("TOPRIGHT", -12, -112)
  order:SetText("highest priority first")
  for i = 1, ns.Snacks.MAX_SETUPS do createSetupRow(i) end
  lists.setups = {
    rows = setupRows,
    step = 30,
    count = function() return #setups() - 1 end, -- the Default stays last
    key = function(row) if row.setupName and not row.isDefault then return row.setupName end end,
    move = moveSetup,
  }

  local function button(key, label, w, onClick, line, noteText)
    local b = Style.Button(leftCol, label, w, 22, onClick)
    tooltip(b, line, noteText)
    leftButtons[key] = b
    return b
  end
  button("new", "New", 44, function()
    local i = ns.App.NewSetup(Tab.Selected())
    if i then select(i) end
  end, "New Setup", "Starts with the Snacks of the Setup you edit, on top of the priority. Give it Conditions"
    .. " or pin it to make it show.")
  button("presets", "Presets", 58, function(self) presetMenu(self) end, "New Setup from a Preset",
    "Optional: a ready list of consumables per class and spec, from " .. ns.Presets.SOURCE
      .. ". It starts a new Setup you can trim; give it Conditions or pin it to show it.")
  button("up", "Up", 36, function()
    local i = Tab.Selected()
    if ns.App.MoveSetup(i, -1) then select(i - 1) end
  end, "Higher priority", "When the Conditions of several Setups hold, the highest one shows. Or drag the Setup.")
  button("down", "Down", 46, function()
    local i = Tab.Selected()
    if ns.App.MoveSetup(i, 1) then select(i + 1) end
  end, "Lower priority", "The Default Setup always stays last.")
  legend = paragraph(leftCol)
  legend:SetText("Highlighted: the Setup you edit on the right. ON BAR or PINNED: the Setup the Bar shows now.")
end

local function showSetups()
  local list, edit, active, pinned = setups(), Tab.Selected(), ns.App.active, ns.App.Pinned()
  local resting = ns.App.BagMode()
  for i, row in ipairs(setupRows) do
    local s = list[i]
    row:SetShown(s ~= nil)
    if s then
      local editing = i == edit
      row.setupName, row.isDefault = s.name, s.default
      row.rank:SetText(s.default and "" or tostring(i))
      row.title:SetText(s.name)
      local color = editing and C.text or QUIET
      row.title:SetTextColor(color[1], color[2], color[3])
      row.rule:SetText(ruleOf(s))
      row.sel:SetShown(editing)
      row.bar:SetShown(editing)
      row.tag:SetShown(i == active and not resting)
      row:SetAlpha(dragged("setups", s.name) and 0.25 or resting and 0.6 or 1)
      row.tag.text:SetText(pinned == s.name and "PINNED" or "ON BAR")
    end
  end
  setChosen(modeAuto, not pinned)
  setChosen(modePin, pinned ~= nil)
  if resting then
    modeText:SetText("|cff2ec4b6Your Setups rest:|r Everything in my bags is on. Switch it off (top right) and they"
      .. " choose the Bar again.")
  elseif pinned then
    modeText:SetText("|cff2ec4b6" .. pinned .. "|r is pinned: it stays on the Bar whatever the Conditions say."
      .. " Choose Automatic to let them decide again.")
  else
    modeText:SetText("The Bar shows the first Setup in this list whose Conditions all hold. Default comes last:"
      .. " it shows when no other does.")
  end
  local s = list[edit]
  leftButtons.new:SetShown(#list < ns.Snacks.MAX_SETUPS)
  leftButtons.presets:SetShown(#list < ns.Snacks.MAX_SETUPS)
  leftButtons.up:SetShown(not s.default and edit > 1)
  leftButtons.down:SetShown(not s.default and list[edit + 1] ~= nil and not list[edit + 1].default)
end

-- Setups: the Setup being edited (right) ------------------------------------------------------

local setupName, setupState
local headButtons = {} -- pin, rename, delete
local pane = "items" -- on a narrow page: "items" (Snacks), "rules" (Conditions) or "worth"
local wide = false -- two panes side by side: the Snacks, and Conditions or Worth
local triple = false -- a very wide page: the Snacks, Worth and Conditions, all three
local paneButtons, paneRule = {}, nil
local itemsPane, rulesPane, worthPane

-- Money with its g / s / c in coin colours, as on the Shopping page.
local function money(copper) return Style.Coins(ns.Shopping.Money(copper)) end

-- Copper as text; from 1g on without the copper, to read at a glance.
local function coarse(copper)
  return money(copper >= 10000 and math.floor(copper / 100 + 0.5) * 100 or copper)
end

-- "12g 40s": what has a price added up (each Snack's row says which has
-- none); "no price" when nothing has one.
local function worthMoney(sum, exact)
  if sum.count == 0 then return "nothing" end
  if sum.unpriced == sum.count then return "no price" end
  return exact and money(sum.cost) or coarse(sum.cost)
end

local function createDetail()
  detail = CreateFrame("Frame", nil, views.setups)
  setupName = Style.Text(detail, "GameFontNormalLarge", C.text)
  setupName:SetPoint("TOPLEFT", PAD, -13)
  setupName:SetPoint("TOPRIGHT", -PAD - 236, -13)
  setupName:SetJustifyH("LEFT")
  setupName:SetWordWrap(false)

  renameBox = CreateFrame("EditBox", nil, detail)
  renameBox:SetSize(230, 22)
  renameBox:SetPoint("TOPLEFT", PAD - 6, -11)
  renameBox:SetFrameLevel(detail:GetFrameLevel() + 5)
  Style.Fill(renameBox, C.bg)
  Style.Border(renameBox, C.accent)
  renameBox:SetFontObject("GameFontHighlight")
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

  local function button(key, label, w, onClick, line, noteText)
    local b = Style.Button(detail, label, w, 22, onClick)
    b.w = w
    tooltip(b, line, noteText)
    headButtons[key] = b
  end
  button("pin", "Pin to the Bar", 96, function()
    local s = setups()[Tab.Selected()]
    if ns.App.Pinned() == s.name then ns.App.Pin(nil) else ns.App.Pin(s.name) end
  end, "Pin / Unpin", "A pinned Setup shows whatever its Conditions say, until unpinned (/snack use auto).")
  button("rename", "Rename", 58, startRename, "Rename this Setup", "Or double-click it in the list.")
  button("delete", "Delete", 54, function() Tab.AskDelete(Tab.Selected()) end,
    "Delete this Setup", "Asks first. The Default Setup cannot be deleted.")
  headButtons.delete.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])

  setupState = Style.Text(detail, "GameFontHighlightSmall", C.dim)
  setupState:SetPoint("TOPLEFT", PAD, -40)
  setupState:SetPoint("TOPRIGHT", -PAD, -40)
  setupState:SetJustifyH("LEFT")
  setupState:SetWordWrap(false)

  -- Placed by the layout: Worth is as wide as its label, which names the cost.
  for _, p in ipairs({ { "items", "Snacks", 80 }, { "rules", "Conditions", 96 }, { "worth", "Worth", 70 } }) do
    local b = Style.ViewButton(detail, p[2], p[3], 22)
    b.w = p[3]
    b:SetScript("OnClick", function()
      pane = p[1]
      Tab.Refresh()
    end)
    paneButtons[p[1]] = b
  end
  tooltip(paneButtons.rules, "When this Setup shows", "Instance type, group, resting, equipment set, place.")
  -- A right-click on Worth changes the sum it names: Full buffs or Per wipe (for the account).
  paneButtons.worth:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  paneButtons.worth:SetScript("OnClick", function(self, button)
    if button == "RightButton" then
      ns.App.SetSetting("worthShows", ns.App.Settings().worthShows == "wipe" and "full" or "wipe")
      if self:IsMouseOver() then Tab.WorthTip(self) end -- the refresh took the table away
      return
    end
    pane = "worth"
    Tab.Refresh()
  end)
  -- Hovering Worth shows its table at once (Tab.WorthTip, built further down).
  paneButtons.worth:SetScript("OnEnter", function(self) Tab.WorthTip(self) end)
  paneButtons.worth:SetScript("OnLeave", function() Tab.WorthTip(nil) end)
  paneRule = Style.Rect(detail, C.line, "BORDER")
  paneRule:SetHeight(1)

  itemsPane = CreateFrame("Frame", nil, detail)
  rulesPane = CreateFrame("Frame", nil, detail)
  worthPane = CreateFrame("Frame", nil, detail)
end

local function showSetup()
  local list, i = setups(), Tab.Selected()
  local s = list[i]
  setupName:SetText(s.name)
  local pinned = ns.App.Pinned()
  local state
  if ns.App.BagMode() then state = "|cff2ec4b6Resting|r"
  elseif i == ns.App.active then state = "|cff2ec4b6On the Bar now|r" .. (pinned == s.name and " (pinned)" or "")
  else state = "Not on the Bar" end
  local rule
  if s.default then rule = "shows when no other Setup does"
  else rule = Conditions.Summary(s.conditions)
    rule = rule and ("shows when: " .. rule) or (RED .. "no Conditions: never shows|r") end
  setupState:SetText(state .. " - " .. rule)
  headButtons.pin.label:SetText(pinned == s.name and "Unpin" or "Pin to the Bar")
  headButtons.delete:SetShown(not s.default)
  -- From the right edge: Delete, Rename, Pin (those shown).
  local x = -PAD
  for _, key in ipairs({ "delete", "rename", "pin" }) do
    local b = headButtons[key]
    if b:IsShown() then
      b:ClearAllPoints()
      b:SetPoint("TOPRIGHT", x, -11)
      x = x - b.w - 4
    end
  end
  -- The Worth button names what full buffs cost, or a wipe (a right-click changes it): "Worth 2g 39s".
  local worth = ns.App.Worth(i)
  local sum = ns.App.Settings().worthShows == "wipe" and worth.wipe or worth.full
  local cost = sum.count > 0 and sum.unpriced < sum.count and ("  |cffffffff" .. coarse(sum.cost):gsub("|r", "|r|cffffffff") .. "|r") or ""
  paneButtons.worth.label:SetText("Worth" .. cost)
  paneButtons.worth.w = math.max(70, math.floor((paneButtons.worth.label:GetStringWidth() or 60) + 0.5) + 28)
  paneButtons.worth:SetWidth(paneButtons.worth.w)
  -- Side by side the Snacks always show; the buttons choose what is beside them.
  -- With all three there is nothing to choose.
  local right = (pane == "worth") and "worth" or (wide or pane == "rules") and "rules" or nil
  local x = wide and paneButtons.rules.x or PAD
  for _, key in ipairs({ "items", "rules", "worth" }) do
    local b = paneButtons[key]
    b:SetShown(not triple and not (wide and key == "items"))
    b:SetActive(wide and key == right or not wide and key == pane)
    if b:IsShown() then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", x, -62)
      x = x + b.w + 4
    end
  end
  itemsPane:SetShown(wide or pane == "items")
  rulesPane:SetShown(triple or right == "rules")
  worthPane:SetShown(triple or right == "worth")
end

-- Snacks of the Setup ----------------------------------------------------------------------

local rows = {}
local listCount, emptyText
local sortKind, sortName
local ITEM_ROWS = 12 -- the rows the smallest page has room for; a longer list scrolls
local itemsAt, itemsFit = 0, ITEM_ROWS -- the Snacks above the first row, and the rows that show
local listedSetup, listedCount -- what the list showed last
local itemsBar
local scrollList -- defined with showList
local ROW_BUTTONS = 124 -- what the buttons of a Snack row take on its right
local ROW_BAR = 22 -- and the Bar's number beside them, with several Bars

local function createRow(i)
  local row = CreateFrame("Frame", nil, itemsPane)
  row.zebra = Style.Fill(row, { 1, 1, 1, 0.025 })
  row.icon = Style.Icon(row, 20)
  row.icon:SetPoint("LEFT", 4, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall")
  row.name:SetPoint("BOTTOMLEFT", row, "LEFT", 30, 1)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.state = Style.Text(row, "GameFontDisableSmall", C.dim)
  row.state:SetPoint("TOPLEFT", row, "LEFT", 30, -1)
  row.state:SetJustifyH("LEFT")
  row.state:SetWordWrap(false)
  -- What one use costs and what it gives, left of the buttons.
  row.price = Style.Text(row, "GameFontHighlightSmall")
  row.price:SetPoint("BOTTOMRIGHT", row, "RIGHT", -ROW_BUTTONS, 1)
  row.price:SetJustifyH("RIGHT")
  row.price:SetWordWrap(false)
  row.gains = Style.Text(row, "GameFontDisableSmall", C.accent)
  row.gains:SetPoint("TOPRIGHT", row, "RIGHT", -ROW_BUTTONS, -1)
  row.gains:SetJustifyH("RIGHT")
  row.gains:SetWordWrap(false)
  row.remove = Style.Button(row, "x", 18, 16, function() ns.App.Remove(row.itemID, Tab.Selected()) end)
  row.remove:SetPoint("RIGHT", -4, 0)
  row.remove.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  tooltip(row.remove, "Remove from this Setup")
  row.forget = Style.Button(row, "Forget", 48, 16, function() ns.App.Forget(row.itemID) end)
  row.forget:SetPoint("RIGHT", row.remove, "LEFT", -4, 0)
  tooltip(row.forget, "Forget its Buff", "SnackBar learns the Buff again the next time you use it; until then a"
    .. " food it knows uses its built-in Buff.")
  row.down = Style.Button(row, "v", 18, 16, function() ns.App.Move(row.itemID, 1, Tab.Selected()) end)
  row.down:SetPoint("RIGHT", row.forget, "LEFT", -4, 0)
  tooltip(row.down, "Move right / down on the Bar")
  row.up = Style.Button(row, "^", 18, 16, function() ns.App.Move(row.itemID, -1, Tab.Selected()) end)
  row.up:SetPoint("RIGHT", row.down, "LEFT", -2, 0)
  tooltip(row.up, "Move left / up on the Bar")
  -- Several Bars: the number of the Bar it sits on; a click puts it on the next.
  row.bar = Style.Button(row, "1", 18, 16, function()
    local n = ns.App.BarOf(row.itemID, Tab.Selected()) % ns.App.Bars() + 1
    ns.App.SetBarOf(row.itemID, n, Tab.Selected())
  end)
  row.bar:SetPoint("RIGHT", row, "RIGHT", -ROW_BUTTONS + 4, 0)
  tooltip(row.bar, "The Bar it shows on", "Click: the next Bar. The same choice is in the right-click menu (Show on).")
  row.bar:Hide()
  -- Hovering the row shows the item's own tooltip (the buttons keep theirs).
  row:EnableMouse(true)
  row:SetScript("OnEnter", function(self)
    if self.itemID and not drag then
      itemTooltip(self, "ANCHOR_RIGHT", self.itemID, "Drag: move it on the Bar. Right-click: menu.")
    end
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(self, delta)
    scrollList(-delta)
    self:GetScript("OnEnter")(self) -- another Snack is under the mouse now
  end)
  draggable(row, "items", function(self, button)
    if button == "RightButton" then snackMenu(self, self.itemID) end
  end)
  rows[i] = row
end

local function createList()
  heading(itemsPane, "ITEMS", 0, 0)
  listCount = Style.Text(itemsPane, "GameFontDisableSmall", C.faint)
  listCount:SetPoint("TOPLEFT", 76, 0)
  -- One click puts the Snacks in order, on the Bar too (placed by the layout).
  local function sorter(by, note)
    local b = Style.Button(itemsPane, "By " .. by, 52, 16, function() ns.App.Sort(by, Tab.Selected()) end)
    b.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
    tooltip(b, "Sort by " .. by, note .. " This is their order on the Bar too, in place of the one they have now.")
    return b
  end
  sortKind = sorter("kind", "Flasks, elixirs, food, potions, scrolls, for weapons, bandages, explosives, other; by name within a kind.")
  sortName = sorter("name", "From A to Z.")
  for i = 1, ns.Snacks.MAX do createRow(i) end
  lists.items = {
    rows = rows,
    step = 28,
    count = function() return #ns.App.List(Tab.Selected()) end,
    key = function(row) if row:IsShown() then return row.itemID end end,
    move = function(id, gap) return ns.App.MoveTo(id, gap, Tab.Selected()) end,
    view = function() return itemsAt, math.min(itemsFit, #ns.App.List(Tab.Selected()) - itemsAt) end,
    scroll = function(n) scrollList(n) end,
  }
  itemsBar = Style.ScrollBar(itemsPane, 3, 100, function(n) scrollList(n - itemsAt) end)
  Tab.itemsBar = itemsBar -- for tests/smoke.lua
  emptyText = paragraph(itemsPane, "GameFontHighlightSmall", C.dim)
  emptyText:SetPoint("TOPLEFT", 4, -24)
  emptyText:SetText("No Snacks yet. Add the consumables you want on the Bar from the picker on the right: from your"
    .. " bags, from the Common ones (no need to own them), or by item ID or name. SnackBar shows how many you carry"
    .. " and how long their buffs last.")
end

local function showList()
  local list = ns.App.List(Tab.Selected())
  local worth = ns.App.Worth(Tab.Selected())
  local several = ns.App.Bars() > 1
  local barW = several and ROW_BAR or 0
  -- Another Setup starts at its top; a Snack just added (at the end) is brought on screen.
  local setup = setups()[Tab.Selected()].name
  if setup ~= listedSetup then itemsAt = 0 elseif #list > listedCount then itemsAt = #list end
  listedSetup, listedCount = setup, #list
  itemsAt = clamp(itemsAt, 0, math.max(0, #list - itemsFit))
  for k, row in ipairs(rows) do
    local i = itemsAt + k -- its place in the Setup
    local id = k <= itemsFit and list[i] or nil
    row:SetShown(id ~= nil)
    if id then
      row.zebra:SetShown(i % 2 == 1)
      -- With several Bars the Bar's number stands left of the buttons, the price and stats left of it.
      row.bar:SetShown(several)
      if several then
        local n = ns.App.BarOf(id, Tab.Selected())
        local bc = n > 1 and C.accent or C.dim
        row.bar.label:SetText(tostring(n))
        row.bar.label:SetTextColor(bc[1], bc[2], bc[3])
      end
      if row.barW ~= barW then
        row.barW = barW
        row.price:ClearAllPoints()
        row.price:SetPoint("BOTTOMRIGHT", row, "RIGHT", -ROW_BUTTONS - barW, 1)
        row.gains:ClearAllPoints()
        row.gains:SetPoint("TOPRIGHT", row, "RIGHT", -ROW_BUTTONS - barW, -1)
      end
      local item = ns.App.Item(id)
      row.itemID = id
      row:SetAlpha(dragged("items", id) and 0.25 or 1)
      row.icon.icon:SetTexture(item.icon or QUESTION_MARK)
      row.name:SetText(item.name or ("item " .. id))
      local q = Style.QUALITY[item.quality or 1] or C.text
      row.name:SetTextColor(q[1], q[2], q[3])
      local learned = ns.App.LearnedText(id)
      row.state:SetText(ns.App.Line(id) .. (learned and (" (" .. learned .. ")") or ""))
      row.forget:SetShown(ns.App.CanForget(id))
      -- Its price and stats; grey when it does not count (its slot is taken).
      local line = worth.lines[i]
      local off = line.part == "off"
      row.price:SetText(line.price and coarse(line.price) or "")
      -- Its full room first: a text reports no more width than it was given.
      row.gains:SetWidth(row.gainsW or 1)
      row.gains:SetText(ns.Gains.Text(line.stats, true))
      local pc, gc = off and C.faint or C.text, off and C.faint or C.accent
      row.price:SetTextColor(pc[1], pc[2], pc[3])
      row.gains:SetTextColor(gc[1], gc[2], gc[3])
      -- The name and state end where these begin.
      local textW = (row.textW or 160) - barW
      local priceW = line.price and math.min((row.price:GetStringWidth() or 52) + 8, textW - 60) or 0
      local gainsW = row.gainsW and line.stats and math.min((row.gains:GetStringWidth() or 200) + 8, row.gainsW) or 0
      row.gains:SetShown(gainsW > 0)
      row.name:SetWidth(textW - priceW)
      row.state:SetWidth(textW - gainsW)
      row.up:SetShown(i > 1)
      row.down:SetShown(list[i + 1] ~= nil)
    end
  end
  listCount:SetText(#list .. " of " .. ns.Snacks.MAX .. ", in their order")
  sortKind:SetShown(#list > 1)
  sortName:SetShown(#list > 1)
  emptyText:SetShown(#list == 0)
  itemsBar:SetView(itemsAt, itemsFit, #list, itemsFit * lists.items.step)
end

scrollList = function(n)
  itemsAt = itemsAt + n
  showList()
end

-- Worth: what a wipe costs and the stats of the Setup -------------------------------------

-- The Snacks by what a death does to them; within each the dearest first.
local PARTS = {
  { key = "wipe", title = "GONE WHEN YOU DIE", note = "a wipe costs one of each" },
  { key = "kept", title = "STAYS THROUGH DEATH", note = "flask, weapon" },
  { key = "off", title = "NOT COUNTED", note = "another Snack of the Setup fills its slot" },
  { key = "none", title = "NO BUFF TO RENEW", note = "not counted" },
}
local WORTH_LINES = ns.Snacks.MAX + #PARTS + 2
local WORTH_FIT = 18 -- the lines the smallest page (about) and the tooltip have room for
local worthTable, worthTip -- the pane's table, and the one that pops up at the Worth button

-- A table of what a Setup is worth in `parent`: its lines (a group's title,
-- a Snack or a sum; name, stats and price each in a column), the stats added
-- up and a note below. With more lines than fit the pane's table scrolls
-- (`scrolls`), the tooltip's says how many are left out; the sums always show.
local showWorth
local function createWorth(parent, title, scrolls)
  local t = { frame = parent, lines = {}, rowH = 18 }
  t.title = heading(parent, title, 0, 0)
  for i = 1, WORTH_LINES do
    local line = CreateFrame("Frame", nil, parent)
    line.icon = Style.Icon(line, 14)
    line.icon:SetPoint("LEFT", 2, 0)
    line.name = Style.Text(line, "GameFontHighlightSmall")
    line.name:SetJustifyH("LEFT")
    line.name:SetWordWrap(false)
    line.stats = Style.Text(line, "GameFontDisableSmall", C.dim)
    line.stats:SetJustifyH("LEFT")
    line.stats:SetWordWrap(false)
    line.price = Style.Text(line, "GameFontHighlightSmall")
    line.price:SetPoint("RIGHT", -4, 0)
    line.price:SetJustifyH("RIGHT")
    line:EnableMouse(true)
    line:SetScript("OnEnter", function(self)
      if self.itemID then itemTooltip(self, "ANCHOR_RIGHT", self.itemID, self.why) end
    end)
    line:SetScript("OnLeave", function() GameTooltip:Hide() end)
    t.lines[i] = line
  end
  if scrolls then
    t.at = 0 -- the lines above the first one shown
    parent:EnableMouseWheel(true)
    parent:SetScript("OnMouseWheel", function(_, delta) t.at = t.at - delta; showWorth(t) end)
    t.bar = Style.ScrollBar(parent, 3, 100, function(n) t.at = n; showWorth(t) end)
    Tab.worthBar = t.bar -- for tests/smoke.lua
  end
  t.stats = paragraph(parent, "GameFontHighlightSmall", C.accent)
  t.note = paragraph(parent)
  t.empty = paragraph(parent, "GameFontHighlightSmall", C.dim)
  t.empty:SetPoint("TOPLEFT", 4, -24)
  t.empty:SetText("Nothing to add up yet: this Setup has no Snack with a Buff or a weapon enchant.")
  return t
end

-- One line of the pane: a group's title, a Snack, or a sum.
local function setWorthLine(line, entry, y)
  line:ClearAllPoints()
  line:SetPoint("TOPLEFT", 0, -y)
  line:Show()
  line.itemID, line.why = entry.itemID, entry.why
  line.icon:SetShown(entry.itemID ~= nil)
  line.name:ClearAllPoints()
  line.name:SetPoint("LEFT", entry.itemID and 22 or 2, 0)
  line.name:SetWidth(entry.itemID and line.nameW or (line.nameW + 20))
  local color = entry.color or C.text
  line.name:SetTextColor(color[1], color[2], color[3])
  line.name:SetText(entry.name)
  line.stats:SetText(entry.stats or "")
  line.price:SetText(entry.price or "")
  local pc = entry.faint and C.faint or C.text
  line.price:SetTextColor(pc[1], pc[2], pc[3])
  if entry.itemID then line.icon.icon:SetTexture(ns.App.Item(entry.itemID).icon or QUESTION_MARK) end
end

-- Fills the table for the Setup shown; returns where its lines end.
showWorth = function(t)
  local worth = ns.App.Worth(Tab.Selected())
  local entries, sums = {}, {}
  for _, part in ipairs(PARTS) do
    local lines = {}
    for n, line in ipairs(worth.lines) do
      if line.part == part.key then lines[#lines + 1] = { line = line, n = n, price = line.price and line.price * line.uses or -1 } end
    end
    table.sort(lines, function(a, b)
      if a.price ~= b.price then return a.price > b.price end
      return a.n < b.n
    end)
    if #lines > 0 then entries[#entries + 1] = { name = part.title, stats = part.note, color = C.accent } end
    for _, entry in ipairs(lines) do
      local line = entry.line
      local item = ns.App.Item(line.itemID)
      local counts = part.key == "wipe" or part.key == "kept"
      entries[#entries + 1] = { itemID = line.itemID, name = (line.uses > 1 and line.uses .. "x " or "") .. (item.name or ("item " .. line.itemID)),
        color = Style.QUALITY[item.quality or 1], stats = part.key == "off" and line.why or ns.Gains.Text(line.stats),
        why = part.key == "off" and ("Not counted: " .. line.why) or nil,
        price = line.price and money(line.price * line.uses) or (counts and "no price" or ""), faint = not counts or not line.price }
    end
  end
  local some = worth.full.count > 0
  if some then
    -- The sum the Worth button names is marked.
    local shows = ns.App.Settings().worthShows
    local function mark(key) return shows == key and " (on the button)" or "" end
    sums[#sums + 1] = { name = "Per wipe" .. mark("wipe"), stats = "Buffs that are lost on wipe", color = { 1, 0.82, 0 }, price = worthMoney(worth.wipe, true), gap = true }
    sums[#sums + 1] = { name = "Full buffs" .. mark("full"), stats = "Cost of fully buffing", color = { 1, 0.82, 0 }, price = worthMoney(worth.full, true) }
  end
  -- What there is room for beside the sums.
  local total, room = #entries, t.fit - #sums
  local shown = {}
  if t.bar then
    local setup = setups()[Tab.Selected()].name
    if setup ~= t.setup then t.setup, t.at = setup, 0 end
    t.at = clamp(t.at, 0, math.max(0, total - room))
    for i = 1, math.min(room, total) do shown[i] = entries[t.at + i] end
    t.bar:SetView(t.at, room, total, room * t.rowH)
  elseif total <= room then shown = entries
  else
    local left = 0
    for i, entry in ipairs(entries) do
      if i < room then shown[i] = entry elseif entry.itemID then left = left + 1 end
    end
    shown[room] = { name = "and " .. left .. " more", stats = "click Worth to see them all", color = C.dim }
  end
  for _, sum in ipairs(sums) do shown[#shown + 1] = sum end
  local y = 20
  for i, line in ipairs(t.lines) do
    local entry = shown[i]
    if entry then
      if entry.gap then y = y + 6 end
      setWorthLine(line, entry, y)
      y = y + t.rowH
    else line:Hide() end
  end
  t.empty:SetShown(#shown == 0)
  local stats = some and ns.Gains.Text(worth.stats) or ""
  t.stats:ClearAllPoints()
  t.stats:SetPoint("TOPLEFT", 2, -(y + 8))
  t.stats:SetText(stats)
  t.stats:SetShown(stats ~= "")
  t.note:ClearAllPoints()
  t.note:SetPoint("BOTTOMLEFT", 2, 0)
  t.note:SetText("Prices: Auctionator's last scan" .. (ns.Auction.Available() and "" or " (not installed)")
    .. "; an oil counts one charge. Stats: the game's data, without class Buffs; of two elixirs or scrolls of one stat the stronger.")
  t.note:SetShown(#shown > 0 and not t.short)
  return y + 8 + (stats ~= "" and ((t.stats:GetStringHeight() or 28) + 8) or 0), #shown
end

-- Columns for a table w wide; its lines rowH high, at most `fit` of them.
local function layoutWorth(t, w, rowH, fit)
  t.rowH, t.fit = rowH, fit
  if t.bar then
    t.bar:ClearAllPoints()
    t.bar:SetPoint("TOPLEFT", w + 2, -20)
  end
  local nameW = clamp(math.floor(w * 0.4), 150, 260)
  for _, line in ipairs(t.lines) do
    line:SetSize(w, rowH)
    line.nameW = nameW
    line.stats:ClearAllPoints()
    line.stats:SetPoint("LEFT", 22 + nameW + 8, 0)
    line.stats:SetWidth(math.max(1, w - 22 - nameW - 8 - 96))
    line.price:SetWidth(90)
  end
  t.stats:SetWidth(w - 4)
  t.note:SetWidth(w - 4)
  t.empty:SetWidth(w - 8)
end

-- The same table as a tooltip under the Worth button (not while its pane is
-- open: that is the table).
local TIP_W, TIP_PAD = 480, 10
local function showWorthTip(button)
  if worthPane:IsShown() then return end
  if not worthTip then
    local f = CreateFrame("Frame", nil, detail)
    f:SetFrameStrata("TOOLTIP")
    Style.Fill(f, C.bg)
    Style.Border(f, C.line)
    f.inner = CreateFrame("Frame", nil, f)
    f.inner:SetPoint("TOPLEFT", TIP_PAD, -TIP_PAD)
    f.inner:SetPoint("BOTTOMRIGHT", -TIP_PAD, TIP_PAD)
    worthTip = createWorth(f.inner, "")
    worthTip.short, worthTip.box = true, f
    layoutWorth(worthTip, TIP_W - 2 * TIP_PAD, 17, WORTH_FIT)
  end
  worthTip.title:SetText("WHAT " .. setups()[Tab.Selected()].name:upper() .. " IS WORTH")
  local height, entries = showWorth(worthTip)
  -- In place of the pane's note: how to change the sum on the button.
  worthTip.note:SetText("Right-click Worth: the button names "
    .. (ns.App.Settings().worthShows == "wipe" and "Full buffs" or "Per wipe") .. " instead.")
  worthTip.note:Show()
  worthTip.box:ClearAllPoints()
  worthTip.box:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -4)
  worthTip.box:SetSize(TIP_W, (entries > 0 and height or 44) + 18 + 2 * TIP_PAD)
  worthTip.box:Show()
end
local function hideWorthTip() if worthTip then worthTip.box:Hide() end end

function Tab.WorthTip(button)
  if button then showWorthTip(button) else hideWorthTip() end
end

-- Adding: in the bags, Common, by text ---------------------------------------------------

-- What the grid offers: "bags" (the consumables in the bags) or "common"
-- (the other characters' Snacks and the Common Snacks: no need to own one).
local source, offset = "bags", 0
local sourceButtons = {}
local addArea, grid, input, addButton
local ADD_W, addWidth = 58, 200 -- the Add button; the width it and the box share
local bagButtons = {}
local bagsEmpty, bagsMore, bagsBar
local CELL, CELL_GAP = 28, 4
local gridCols, gridRows = 6, 7

-- What is typed into the box, nil for nothing.
local function searched()
  local text = input:GetText() or ""
  return text:find("%S") and text or nil
end

-- What the source offers, only what matches the box while something is typed,
-- and which of it is on the Setup already ({ [id] = true }): shown greyed out.
local function candidates()
  local list, onSetup
  if source == "common" then list, onSetup = ns.App.CommonCandidates(Tab.Selected())
  else list, onSetup = ns.App.BagCandidates(Tab.Selected()) end
  local text = searched()
  return text and ns.Common.Search(list, text, ns.App.SearchWords) or list, onSetup
end

-- Those of the list that can still be added.
local function addable(list, onSetup)
  local free = {}
  for _, id in ipairs(list) do if not onSetup[id] then free[#free + 1] = id end end
  return free
end

-- The i-th icon of the grid (created on first use: a bigger page has more).
local function bagButton(i)
  local b = bagButtons[i]
  if b then return b end
  b = CreateFrame("Button", nil, grid)
  b:SetSize(CELL, CELL)
  b.holder = Style.Icon(b, CELL)
  b.holder:SetAllPoints()
  b.check = b.holder:CreateTexture(nil, "OVERLAY")
  b.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  b.check:SetSize(14, 14)
  b.check:SetPoint("BOTTOMRIGHT", 1, -1)
  Style.Highlight(b, 0.3)
  b:SetScript("OnClick", function(self) if not self.onSetup then ns.App.Add(self.itemID) end end)
  b:SetScript("OnEnter", function(self)
    itemTooltip(self, "ANCHOR_BOTTOMRIGHT", self.itemID, self.onSetup and "Already on this Setup." or "Click to add it to this Setup.")
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide()
  bagButtons[i] = b
  return b
end

-- The one item the box stands for: the one its ID or full name says (once the
-- client knows it), else the only icon left that is not on the Setup. nil:
-- none, several, or on the Setup already.
local function toAdd(list, onSetup)
  local text = searched()
  if not text then return nil end
  local id = ns.App.FindText(text)
  if not id then
    local free = addable(list, onSetup)
    return #free == 1 and free[1] or nil
  end
  for _, tracked in ipairs(ns.App.List(Tab.Selected())) do if tracked == id then return nil end end
  return ns.App.Item(id).name and id or nil
end

-- Add shows only while it would add something, with that item's icon.
local function showAdd(list, onSetup)
  local id = toAdd(list, onSetup)
  addButton.itemID = id
  if id then addButton.holder.icon:SetTexture(ns.App.Item(id).icon or QUESTION_MARK) end
  addButton:SetShown(id ~= nil)
  input:SetWidth(id and addWidth - ADD_W - 6 or addWidth)
end

local function showBags()
  local list, onSetup = candidates()
  local cells = gridCols * gridRows
  local maxOffset = math.max(0, math.ceil((#list - cells) / gridCols) * gridCols)
  offset = math.max(0, math.min(offset, maxOffset))
  local step = CELL + CELL_GAP
  for i = 1, math.min(cells, #list - offset) do bagButton(i) end
  for i, b in ipairs(bagButtons) do
    local id = i <= cells and list[offset + i] or nil
    b:SetShown(id ~= nil)
    if id then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", ((i - 1) % gridCols) * step, -math.floor((i - 1) / gridCols) * step)
      b.itemID = id
      b.onSetup = onSetup[id] == true
      b.holder.icon:SetTexture(ns.App.Item(id).icon or QUESTION_MARK)
      b.holder.icon:SetDesaturated(b.onSetup)
      b.holder.icon:SetAlpha(b.onSetup and 0.45 or 1)
      b.check:SetShown(b.onSetup)
    end
  end
  bagsEmpty:SetText(searched() and ((source == "common" and "No Common Snack matches." or "Nothing in your bags matches. Try Common.")
      .. " For any other item type its ID or full name.")
    or source == "common" and "No Common Snacks."
    or "No consumables in your bags. Try Common, or type an item above.")
  bagsEmpty:SetShown(#list == 0)
  local below = #list - offset - cells
  bagsMore:SetText(below > 0 and (below .. " more: scroll with the mouse wheel") or "")
  bagsBar:SetView(offset / gridCols, gridRows, math.ceil(#list / gridCols), gridRows * (CELL + CELL_GAP) - CELL_GAP)
  for key, b in pairs(sourceButtons) do setChosen(b, key == source) end
  showAdd(list, onSetup)
end

local function setSource(key)
  source, offset = key, 0
  showBags()
end

-- How to search, on the box: what to type and what it finds.
local SEARCH_TIPS = {
  { "mongoose", "part of a name" },
  { "flask", "a kind" },
  { "agility", "what it does" },
  { "str, sta", "has both" },
  { "fire res", "protects from fire" },
  { "13452", "an item ID" },
}
local SEARCH_SHORT = "Short forms: str, agi, sta, int, spi, ap, sp, crit, hit, hp, mp, hp5, mp5, res, fap"

local function searchTips(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT") -- above: the icons it narrows down stay in view
  GameTooltip:AddLine("Search tips", 1, 1, 1)
  for _, tip in ipairs(SEARCH_TIPS) do
    GameTooltip:AddDoubleLine(tip[1], tip[2], C.accent[1], C.accent[2], C.accent[3], 0.7, 0.7, 0.7)
  end
  GameTooltip:AddLine(SEARCH_SHORT, 0.7, 0.7, 0.7, true)
  GameTooltip:AddLine("Enter adds the item when only one is left. Escape empties the box.", 0.7, 0.7, 0.7, true)
  GameTooltip:Show()
end

local function createAdd()
  addArea = CreateFrame("Frame", nil, itemsPane)
  heading(addArea, "ADD A SNACK", 0, 0)
  local bags = Style.Button(addArea, "In your bags", 84, 20, function() setSource("bags") end)
  bags:SetPoint("TOPLEFT", 0, -44)
  local common = Style.Button(addArea, "Common", 64, 20, function() setSource("common") end)
  common:SetPoint("LEFT", bags, "RIGHT", 4, 0)
  tooltip(common, "Common consumables", "Well-known flasks, elixirs, potions, food and more, and the Snacks of your"
    .. " other characters. You do not need to own one: it shows with 0 until you do.")
  sourceButtons.bags, sourceButtons.common = bags, common

  grid = CreateFrame("Frame", nil, addArea)
  grid:SetPoint("TOPLEFT", 0, -70)
  grid:EnableMouseWheel(true)
  grid:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * gridCols
    showBags()
  end)
  bagsBar = Style.ScrollBar(addArea, 3, 100, function(n)
    offset = n * gridCols
    showBags()
  end)
  bagsBar:SetPoint("TOPLEFT", grid, "TOPRIGHT", 1, 0)
  grid.scrollBar = bagsBar
  bagsEmpty = paragraph(addArea, "GameFontHighlightSmall", C.dim)
  bagsEmpty:SetPoint("TOPLEFT", 0, -76)
  bagsMore = Style.Text(addArea, "GameFontDisableSmall", C.faint)
  bagsMore:SetPoint("TOPLEFT", grid, "BOTTOMLEFT", 0, -2)

  -- The box: what is typed narrows the icons below down (by name, kind or effect).
  -- Enter or Add takes any item: an item ID, a pasted item link, the name of
  -- an item the game knows, or the only icon left.
  input = CreateFrame("EditBox", nil, addArea)
  input.itemBox = true
  input:SetHeight(20)
  input:SetPoint("TOPLEFT", 0, -18)
  Style.Fill(input, C.bg)
  Style.Border(input, C.line)
  input:SetFontObject("GameFontHighlightSmall")
  input:SetTextInsets(6, 6, 0, 0)
  input:SetAutoFocus(false)
  input:SetMaxLetters(255)
  local hint = Style.Text(input, "GameFontDisableSmall", C.faint)
  hint:SetPoint("LEFT", 6, 0)
  hint:SetText("Search, or item ID")
  local function submit()
    local text = input:GetText()
    if searched() and not ns.App.FindText(text) then
      local found = addable(candidates())
      if #found > 1 then return end -- still a choice: click one or type on
      if found[1] then
        ns.App.Add(found[1])
        input:SetText("")
        input:ClearFocus()
        return
      end
    end
    if ns.App.AddText(text) then input:SetText("") end
    input:ClearFocus()
  end
  input:SetScript("OnEnter", searchTips)
  input:SetScript("OnLeave", function() GameTooltip:Hide() end)
  input:SetScript("OnTextChanged", function(self, typed)
    if typed then GameTooltip:Hide() end
    hint:SetShown((self:GetText() or "") == "")
    offset = 0
    showBags()
  end)
  input:SetScript("OnEnterPressed", submit)
  input:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
  end)
  addButton = Style.Button(addArea, "Add", ADD_W, 20, submit)
  addButton:SetPoint("LEFT", input, "RIGHT", 6, 0)
  addButton.holder = Style.Icon(addButton, 16)
  addButton.holder:SetPoint("LEFT", 3, 0)
  addButton.label:ClearAllPoints()
  addButton.label:SetPoint("LEFT", addButton.holder, "RIGHT", 6, 0)
  addButton:SetScript("OnEnter", function(self)
    if self.itemID then itemTooltip(self, "ANCHOR_BOTTOMRIGHT", self.itemID, "Click to add it to this Setup.") end
  end)
  addButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
  addButton:Hide()
  -- No shift-click into this box: hooking the chat's link insertion taints
  -- the chat edit box on Forever (secret header width when sending a
  -- whisper). "/snack add" in chat takes a shift-clicked link instead.
  local other = paragraph(addArea)
  other:SetPoint("BOTTOMLEFT", 0, 0)
  other:SetHeight(26)
  other:SetText("Or drag an item onto this page, or type /snack add and shift-click it.")
  addArea.other = other
end

-- In my bags ------------------------------------------------------------------------------

local ICONS_X, ICONS_Y = 100, 54 -- the icons in the card: beside their kind, below its heading and hint
local bagCard, bagIntro, bagCount, bagHint, bagEmpty, bagScroll
local bagIcons, bagLabels = {}, {}
local bagCols, bagLines, bagOffset = 12, 8, 0

local function createBagView()
  local v = views.bags
  bagIntro = Style.Text(v, "GameFontHighlightSmall", C.dim)
  bagIntro:SetPoint("TOPLEFT", PAD, -10)
  bagCard = CreateFrame("Frame", nil, v)
  bagCard:SetPoint("TOPLEFT", PAD, -32)
  bagCard:SetPoint("BOTTOMRIGHT", -PAD, 12)
  Style.Fill(bagCard, C.bg)
  Style.Border(bagCard, C.line)
  heading(bagCard, "IN YOUR BAGS NOW", 12, 10)
  bagCount = Style.Text(bagCard, "GameFontHighlightSmall", C.dim)
  bagCount:SetPoint("TOPRIGHT", -12, -9)
  bagHint = Style.Text(bagCard, "GameFontHighlightSmall", C.dim)
  bagHint:SetPoint("TOPLEFT", 12, -28)
  bagHint:SetText("Click an item to cross it out: it stays off the Bar, also when you loot it again. Click it again to bring it back.")
  bagEmpty = paragraph(bagCard, "GameFontHighlightSmall", C.dim)
  bagEmpty:SetPoint("TOPLEFT", 12, -28)
  bagEmpty:SetText("No consumables in your bags. They show here as soon as you carry some.")
  bagScroll = Style.ScrollBar(bagCard, 3, 100, function(n)
    bagOffset = n
    Tab.Refresh()
  end)
  bagScroll:SetPoint("TOPRIGHT", -6, -ICONS_Y)
  bagCard:EnableMouseWheel(true)
  bagCard:SetScript("OnMouseWheel", function(_, delta)
    bagOffset = bagOffset - delta
    Tab.Refresh()
  end)
end

-- The i-th icon of the card (created on first use).
local function bagIcon(i)
  local b = bagIcons[i]
  if b then return b end
  b = CreateFrame("Button", nil, bagCard)
  b:SetSize(CELL, CELL)
  b.bagItem = Style.Icon(b, CELL)
  b.bagItem:SetAllPoints()
  b.count = Style.Text(b.bagItem, "NumberFontNormalSmall", C.text, "OVERLAY")
  b.count:SetPoint("BOTTOMRIGHT", -2, 2)
  b.cross = b.bagItem:CreateTexture(nil, "OVERLAY")
  b.cross:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
  b.cross:SetSize(CELL - 6, CELL - 6)
  b.cross:SetPoint("CENTER")
  Style.Highlight(b, 0.3)
  local function enter(self)
    itemTooltip(self, "ANCHOR_BOTTOMRIGHT", self.itemID, ns.App.IsCrossedOut(self.itemID)
      and "Crossed out: not on the Bar. Click to bring it back." or (ns.App.Line(self.itemID) .. ". Click to cross it out."))
  end
  b:SetScript("OnClick", function(self)
    ns.App.ToggleCrossedOut(self.itemID)
    enter(self)
  end)
  b:SetScript("OnEnter", enter)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  bagIcons[i] = b
  return b
end

local function showBagView()
  local bags, on = ns.App.BagSnacks(), ns.App.BagMode()
  bagIntro:SetText(on and "The Bar shows every consumable you carry. Your Setups rest until you switch this off (top right)."
    or "|cffff9d38Switched off:|r the Bar shows your Setups. Switch on Everything in my bags (top right) to show all this instead.")
  -- One line per kind, more when its icons don't fit in one.
  local lines = {}
  for _, id in ipairs(bags.all) do
    local line, kind = lines[#lines], bags.kinds[id]
    if not line or line.kind ~= kind or #line.ids >= bagCols then
      line = { kind = kind, ids = {}, first = not line or line.kind ~= kind }
      lines[#lines + 1] = line
    end
    line.ids[#line.ids + 1] = id
  end
  bagOffset = clamp(bagOffset, 0, math.max(0, #lines - bagLines))
  local used, step = 0, CELL + CELL_GAP
  for n = 1, math.max(bagLines, #bagLabels) do
    local line = n <= bagLines and lines[bagOffset + n] or nil
    local label = bagLabels[n]
    if line and not label then
      label = Style.Text(bagCard, "GameFontHighlightSmall", C.dim)
      label:SetPoint("TOPLEFT", 12, -(ICONS_Y + (n - 1) * step + 8))
      bagLabels[n] = label
    end
    if label then
      label:SetShown(line ~= nil)
      -- The kind again on the first line shown, when the list is scrolled.
      label:SetText(line and (line.first or n == 1) and (line.kind.label or line.kind.key) or "")
    end
    for k, id in ipairs(line and line.ids or {}) do
      used = used + 1
      local b, cell, crossed = bagIcon(used), ns.App.Cell(id), ns.App.IsCrossedOut(id)
      b.itemID = id
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", ICONS_X + (k - 1) * step, -(ICONS_Y + (n - 1) * step))
      b.bagItem.icon:SetTexture(cell.icon or QUESTION_MARK)
      b.bagItem.icon:SetDesaturated(crossed)
      b.bagItem.icon:SetAlpha(crossed and 0.35 or 1)
      b.cross:SetShown(crossed)
      b.count:SetText(crossed and "" or cell.countText)
      b:Show()
    end
  end
  for i = used + 1, #bagIcons do bagIcons[i]:Hide() end
  bagScroll:SetView(bagOffset, bagLines, #lines, bagLines * step - CELL_GAP)
  bagEmpty:SetShown(#bags.all == 0)
  bagHint:SetShown(#bags.all > 0)
  local crossedOut = #bags.all - #bags.shown
  bagCount:SetText(#bags.shown .. (on and " on the Bar" or " for the Bar") .. (crossedOut > 0 and (", " .. crossedOut .. " crossed out") or ""))
end

local function layoutBags()
  local step, w, h = CELL + CELL_GAP, W - 2 * PAD, H - HEAD_H - 32 - 12
  bagCols = math.max(1, math.floor((w - ICONS_X - 14 + CELL_GAP) / step))
  bagLines = math.max(1, math.floor((h - ICONS_Y - 10 + CELL_GAP) / step))
end

-- Conditions --------------------------------------------------------------------------------

local BLOCK_H = { InstanceType = 58, Group = 48, Resting = 48, EquipmentSet = 58, Place = 90 }
local DESC = { InstanceType = "Where you are", Group = "Party size", Resting = "Inn or city",
  EquipmentSet = "Gear worn", Place = "Zone or area" }
local LABEL_X, SEG_X, VALUES_X = 0, 110, 242
local valuesW = 280 -- the room for a row's values (set by the layout)
local blockRows = {}
local rulesIntro, defaultNote
local Places = OmnyForever.Places

-- Bind to the unique Setup name so a reorder or selection change can never
-- write into another Setup while the picker is open.
local function currentPlace(setup)
  if view ~= "setups" or not rulesPane:IsShown() then return end
  local current = setups()[Tab.Selected()]
  if current and current.name == setup.name then return current.conditions.Place end
end

local function changePlace(setup, entry, addOnly)
  local cond = currentPlace(setup)
  if not cond then return end
  for _, name in ipairs(cond.values or {}) do
    if Places.SameValue(Conditions.PlaceEntry(name), entry) then
      if not addOnly then ns.App.ToggleValue(Tab.Selected(), "Place", name) end
      return false
    end
  end
  local name = entry.names and entry.names[1] or entry.text or entry.name
  local id = entry.id or entry.instanceID or entry.mapID
  if not name or name == "" then name = id and tostring(id) end
  if not name then return end
  ns.App.ToggleValue(Tab.Selected(), "Place", name)
  return true
end

local picker = OmnyForever.NewZonePicker(Style, {
  frameName = "SnackBarZonePicker",
  title = function(setup) return setup.name end,
  world = ns.Game.World,
  condition = function(setup)
    local cond = currentPlace(setup)
    if not cond then return end
    local values = {}
    for _, name in ipairs(cond.values or {}) do values[#values + 1] = Conditions.PlaceEntry(name) end
    return { values = values }
  end,
  toggle = changePlace,
  add = function(setup, entry) return changePlace(setup, entry, true) end,
  edited = function() Tab.Refresh() end,
})

local function stateOf(cond)
  if not cond then return "ignore" end
  return cond.negated and "isnot" or "is"
end

-- A button from row's pool (created on first use).
local function pooled(row, k)
  row.pool = row.pool or {}
  local b = row.pool[k]
  if not b then
    local click = function(self) self.onClick() end
    b = row.place and Style.Button(row, "", 40, 22, click) or Style.ConditionOption(row, click)
    row.pool[k] = b
  end
  return b
end

-- Lays out buttons for values (text, ticked, onClick) from VALUES_X, wrapping.
local function flow(row, items, top)
  local x, line = 0, 0
  local room = valuesW - 8
  for k, item in ipairs(items) do
    local b = pooled(row, k)
    b.label:SetWidth(0)
    b.label:SetText(item.text)
    local textW = b.label:GetStringWidth()
    if type(textW) ~= "number" or textW <= 0 then textW = #item.text * 6 end
    local pad = row.place and 16 or 33
    local w = math.min(room, math.ceil(textW) + pad)
    if x > 0 and x + w > room then x, line = 0, line + 1 end
    b:SetSize(w, 22)
    b.label:SetWidth(w - pad)
    b.label:SetWordWrap(false)
    b.line, b.x, b.onClick = line, x, item.onClick
    if row.place then setChosen(b, true) else Style.PaintOption(b, item.ticked) end
    b:SetEnabled(row.enabled)
    x = x + w + 4
  end
  local lines = #items > 0 and line + 1 or 0
  row.maxOffset = math.max(0, lines - row.capacity)
  row.offset = math.min(row.offset, row.maxOffset)
  for k, b in ipairs(row.pool or {}) do
    local n = b.line - row.offset
    local show = k <= #items and n >= 0 and n < row.capacity
    b:SetShown(show)
    if show then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", VALUES_X + b.x, -top - n * 24)
    end
  end
  row.bar:SetView(row.offset, row.capacity, lines, row.capacity * 24)
end

local function createConditions()
  heading(rulesPane, "WHEN THIS SETUP SHOWS", 0, 0)
  rulesIntro = Style.Text(rulesPane, "GameFontHighlightSmall", C.dim)
  rulesIntro:SetPoint("TOPLEFT", 0, -18)
  rulesIntro:SetText("Shows when every row holds (several values: any one).")
  defaultNote = paragraph(rulesPane, "GameFontHighlightSmall", C.dim)
  defaultNote:SetPoint("TOPLEFT", 0, -18)
  defaultNote:SetText("The Default Setup has no Conditions: it is the last in the priority and shows whenever no"
    .. " other Setup does. To show other Snacks in a raid, in a dungeon or with a set of gear, make a New Setup and"
    .. " give that one Conditions.")
  local y = 40
  for _, block in ipairs(Conditions.BLOCKS) do
    local row = CreateFrame("Frame", nil, rulesPane)
    row:SetPoint("TOPLEFT", 0, -y)
    row:SetPoint("TOPRIGHT", 0, -y)
    row:SetHeight(BLOCK_H[block])
    local label = Style.Text(row, "GameFontHighlight", C.text)
    label:SetPoint("TOPLEFT", LABEL_X, -8)
    label:SetText(Conditions.LABELS[block])
    local desc = Style.Text(row, "GameFontDisableSmall", C.faint)
    desc:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3)
    desc:SetText(DESC[block])
    Style.ConditionSegments(row, SEG_X, function(state)
      local setup = setups()[Tab.Selected()]
      local newPlace = block == "Place" and not setup.conditions.Place
      ns.App.SetBlock(Tab.Selected(), block, state)
      if newPlace and state ~= "ignore" then picker.OpenZonePicker(setup) end
    end)
    row.warn = Style.Text(row, "GameFontHighlightSmall", C.empty)
    row.warn:SetPoint("TOPLEFT", SEG_X, -31)
    row.warn:SetText("Pick at least one")
    row.place = block == "Place"
    row.offset, row.capacity = 0, block == "Group" and 1 or 2
    row.bar = Style.ScrollBar(row, 3, 48, function(n)
      row.offset = n
      Tab.Refresh()
    end)
    row.bar:SetPoint("TOPRIGHT", -1, -6)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
      row.offset = math.max(0, math.min(row.maxOffset or 0, row.offset - delta))
      Tab.Refresh()
    end)
    row.note = Style.Text(row, "GameFontDisableSmall", C.faint)
    row.note:SetPoint("TOPLEFT", VALUES_X, -8)
    row.note:SetJustifyH("LEFT")
    local line = Style.Rect(row, C.line, "BORDER")
    line:SetPoint("TOPLEFT")
    line:SetPoint("TOPRIGHT")
    line:SetHeight(1)
    blockRows[block] = row
    y = y + BLOCK_H[block]
  end
  local row = blockRows.Place
  row.zones = Style.Button(row, "Zones...", 120, 22, function()
    picker.OpenZonePicker(setups()[Tab.Selected()])
  end)
  row.zones:SetPoint("TOPLEFT", VALUES_X, -60)
  picker.BuildZonePicker(page)
end

local function showConditions()
  if not rulesPane:IsShown() then return end
  local i = Tab.Selected()
  local s = setups()[i]
  local editable = s ~= nil and not s.default
  rulesIntro:SetShown(editable)
  defaultNote:SetShown(not editable)
  for _, block in ipairs(Conditions.BLOCKS) do blockRows[block]:SetShown(editable) end
  if not editable then return end
  for _, block in ipairs(Conditions.BLOCKS) do
    local row, cond = blockRows[block], s.conditions[block]
    local state = stateOf(cond)
    Style.PaintSegments(row, state)
    if row.setup ~= s.name then row.setup, row.offset = s.name, 0 end
    row.enabled = cond ~= nil
    local items = {}
    local values = cond and cond.values or {}
    local function has(v)
      for _, x in ipairs(values) do if x:lower() == v:lower() then return true end end
      return false
    end
    local noteText
    if Conditions.HAS_VALUES[block] and (cond or block ~= "Place") then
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
        if #names == 0 then noteText = "No equipment sets yet: make one in the character window." end
      else -- Place: one chip per name, a click takes it away
        for _, v in ipairs(values) do
          items[#items + 1] = { text = v .. "  x", ticked = true, onClick = function() ns.App.ToggleValue(i, block, v) end }
        end
        if #values == 0 then noteText = "Choose zones or add a custom place." end
      end

    elseif cond then
      noteText = "In an inn or a city." -- Resting
    else
      noteText = "Ignored."
    end
    row.warn:SetShown(cond ~= nil and Conditions.HAS_VALUES[block] and #values == 0 or false)
    flow(row, items, 6)
    row.note:ClearAllPoints()
    row.note:SetPoint("TOPLEFT", VALUES_X, -10)
    row.note:SetWidth(valuesW)
    row.note:SetText(noteText or "")
    if block == "Place" then
      row.zones:SetShown(cond ~= nil)
      row.zones.label:SetText(#values > 0 and "Zones..." or "+ Choose zones...")
    end
  end
end

-- Layout -----------------------------------------------------------------------------------

-- The Setups sub-tab for a page of W x H. Extra width goes to the list of
-- Setups (a little), the Snack rows and the picker's columns; from about
-- 1560 on, the Snacks and one more pane (Conditions or Worth) show side by
-- side, from about 2020 on all three. Extra height gives taller rows and
-- more rows of icons to pick from.
local ITEMS_MAX_W = 480 + 14 + 14 * (28 + 4) + 8 -- the list, the gap, the picker
local ITEMS_MIN_W = 700 -- beside other panes: a list of 420, whose rows have room for their stats

local function layoutSetups()
  local viewH = H - HEAD_H
  leftW = math.min(320, 264 + math.floor((W - MIN_W) * 0.12))
  leftCol:SetWidth(leftW)
  detail:ClearAllPoints()
  detail:SetPoint("TOPLEFT", leftW, 0)
  detail:SetPoint("BOTTOMRIGHT")

  -- Left: the mode, the Setup rows, their buttons, the legend.
  local half = math.floor((leftW - 24 - 4) / 2)
  modeAuto:SetWidth(half)
  modePin:SetWidth(half)
  modeText:SetWidth(leftW - 24)
  local rowH = clamp(math.floor((viewH - LIST_Y - 96) / ns.Snacks.MAX_SETUPS), 28, 36)
  lists.setups.step = rowH
  for i, row in ipairs(setupRows) do
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 8, -(LIST_Y + (i - 1) * rowH))
    row:SetSize(leftW - 17, rowH - 2)
  end
  local y = LIST_Y + ns.Snacks.MAX_SETUPS * rowH + 6
  leftButtons.new:ClearAllPoints()
  leftButtons.new:SetPoint("TOPLEFT", 12, -y)
  leftButtons.presets:ClearAllPoints()
  leftButtons.presets:SetPoint("TOPLEFT", 60, -y)
  leftButtons.down:ClearAllPoints()
  leftButtons.down:SetPoint("TOPRIGHT", -12, -y)
  leftButtons.up:ClearAllPoints()
  leftButtons.up:SetPoint("TOPRIGHT", -62, -y)
  legend:ClearAllPoints()
  legend:SetPoint("TOPLEFT", 12, -(y + 30))
  legend:SetWidth(leftW - 24)

  -- Right: the panes, one at a time or side by side.
  local dw = W - leftW - 2 * PAD
  -- A pane opens beside the Snacks only when they keep ITEMS_MIN_W: the room
  -- for a list whose rows still show their stats, and the picker.
  wide = dw >= ITEMS_MIN_W + 24 + 480
  triple = dw >= ITEMS_MIN_W + 2 * 24 + 440 + 480
  local top = triple and 68 or 94 -- below the name, the state and (unless all three show) the pane buttons
  local ch = viewH - top - 12
  -- The Snacks grow first, up to a full list and a picker of some 14 icons
  -- across (beyond that the picker would only stretch); then the others.
  local itemsW = wide and clamp(dw - (triple and 968 or 504), ITEMS_MIN_W, ITEMS_MAX_W) or dw
  local rest = dw - itemsW - (triple and 48 or 24)
  local worthW = triple and clamp(math.floor(rest * 0.47), 440, 560) or math.min(600, rest)
  local rulesW = wide and math.min(600, triple and (rest - worthW) or rest) or dw
  if not wide then worthW = dw end
  local besideX = wide and (PAD + itemsW + 24) or PAD
  paneRule:ClearAllPoints()
  paneRule:SetPoint("TOPLEFT", PAD, -(top - 9))
  paneRule:SetPoint("TOPRIGHT", -PAD, -(top - 9))
  itemsPane:ClearAllPoints()
  itemsPane:SetPoint("TOPLEFT", PAD, -top)
  itemsPane:SetSize(itemsW, ch)
  -- Beside the Snacks: Worth, then (or in its place) the Conditions.
  worthPane:ClearAllPoints()
  worthPane:SetPoint("TOPLEFT", besideX, -top)
  worthPane:SetSize(worthW, ch)
  rulesPane:ClearAllPoints()
  rulesPane:SetPoint("TOPLEFT", besideX + (triple and (worthW + 24) or 0), -top)
  rulesPane:SetSize(rulesW, ch)
  paneButtons.rules.x = besideX -- where the buttons start side by side
  local worthH = clamp(math.floor((ch - 20 - 70) / WORTH_FIT), 15, 20)
  layoutWorth(worthTable, worthW, worthH, math.floor((ch - 20 - 70) / worthH))
  valuesW = rulesW - VALUES_X - 4
  defaultNote:SetWidth(rulesW - 8)

  -- The Snacks and, beside them, the picker.
  local listW = clamp(math.floor(itemsW * 0.6), 328, 480)
  local addW = itemsW - listW - 14
  local snackH = clamp(math.floor((ch - 20) / ITEM_ROWS), 26, 32)
  lists.items.step = snackH
  itemsFit = clamp(math.floor((ch - 20) / snackH), 1, ns.Snacks.MAX)
  itemsBar:ClearAllPoints()
  itemsBar:SetPoint("TOPLEFT", listW + 4, -20)
  for i, row in ipairs(rows) do
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -(20 + (i - 1) * snackH))
    row:SetSize(listW, snackH)
    -- showList shares the text's width out: the stats get at most 45% of
    -- it, and none on a list too narrow for them.
    row.textW = listW - 30 - ROW_BUTTONS
    row.gainsW = row.textW >= 230 and math.floor(row.textW * 0.45) or nil
  end
  sortName:ClearAllPoints()
  sortName:SetPoint("TOPRIGHT", itemsPane, "TOPLEFT", listW, 2)
  sortKind:ClearAllPoints()
  sortKind:SetPoint("RIGHT", sortName, "LEFT", -4, 0)
  emptyText:SetWidth(listW - 8)
  addArea:ClearAllPoints()
  addArea:SetPoint("TOPLEFT", listW + 14, 0)
  addArea:SetSize(addW, ch)
  local step = CELL + CELL_GAP
  gridCols = math.max(1, math.floor((addW - 8 + CELL_GAP) / step))
  gridRows = math.max(1, math.floor((ch - 44 - 76 + CELL_GAP) / step))
  grid:SetSize(gridCols * step, gridRows * step)
  bagsEmpty:SetWidth(addW)
  addWidth = addW -- showAdd shares it out
  addArea.other:SetWidth(addW)
end

-- Lays the tab out for a page of w x h (at least 838 x 489) and shows it anew.
local function layout(w, h)
  if not page then return end
  W = math.max(MIN_W, tonumber(w) or 0)
  H = math.max(MIN_H, tonumber(h) or 0)
  layoutBar()
  layoutBags()
  layoutSetups()
  ns.Shop.Layout(W, H - HEAD_H)
  ns.ReagentTab.Layout(W, H - HEAD_H)
  Tab.Refresh()
end

-- Refresh / Build ------------------------------------------------------------------------

-- The question before a Setup is deleted (as BetaCarrot asks before a
-- Situation goes): a dark layer over the page with Delete and Cancel. It keeps
-- the Setup's name (unique per character), not its index: /snack preset may put
-- another Setup on top while it is open.
local confirm
function Tab.AskDelete(i)
  renameBox:ClearFocus() -- a rename still open is taken first
  picker.CloseZonePicker()
  local s = i and setups()[i]
  if not s then return end
  if not confirm then
    confirm = CreateFrame("Button", "SnackBarDeleteConfirm", page)
    confirm:SetAllPoints()
    confirm:SetFrameStrata("DIALOG")
    confirm:EnableMouse(true)
    confirm:EnableMouseWheel(true)
    confirm:SetScript("OnMouseWheel", function() end) -- the lists below it stay put
    Style.Fill(confirm, { 0, 0, 0, 0.55 })
    local box = CreateFrame("Frame", nil, confirm)
    box:SetSize(380, 118)
    box:SetPoint("CENTER")
    box:EnableMouse(true)
    Style.Fill(box, C.panel)
    Style.Border(box, C.popupLine, "OVERLAY")
    confirm.question = Style.Text(box, "GameFontHighlight")
    confirm.question:SetPoint("TOPLEFT", 18, -18)
    confirm.question:SetPoint("TOPRIGHT", -18, -18)
    confirm.question:SetJustifyH("LEFT")
    confirm.question:SetWordWrap(false)
    local detail = Style.Text(box, "GameFontDisableSmall", C.dim)
    detail:SetPoint("TOPLEFT", confirm.question, "BOTTOMLEFT", 0, -8)
    detail:SetWidth(344)
    detail:SetJustifyH("LEFT")
    detail:SetText("Its Snacks, Conditions and own Wants are gone with it.")
    local cancel = Style.Button(box, "Cancel", 72, 22, function() confirm:Hide() end)
    cancel:SetPoint("BOTTOMRIGHT", -18, 14)
    confirm.delete = Style.Button(box, "Delete", 72, 22, function()
      confirm:Hide()
      for k, setup in ipairs(setups()) do
        if setup.name == confirm.setup then
          if ns.App.DeleteSetup(k) then select(nil) end
          return
        end
      end
    end)
    confirm.delete:SetPoint("RIGHT", cancel, "LEFT", -6, 0)
    confirm.delete.label:SetTextColor(C.empty[1], C.empty[2], C.empty[3])
  end
  confirm.setup = s.name
  confirm.question:SetText("Delete the Setup \"" .. s.name .. "\"?")
  confirm:Show()
end

local SUB_TABS = { setups = true, bags = true, shop = true, reagents = true, bar = true }

-- Shows sub-tab `key` (SUB_TABS), also before the tab was built.
function Tab.Show(key)
  if page then -- a number still being typed is kept
    ns.Shop.Commit()
    ns.ReagentTab.Commit()
  end
  view = SUB_TABS[key] and key or "setups"
  Tab.Refresh()
end

-- The search box under Add a Snack, brought on screen (What's New links to it).
function Tab.ShowSearch()
  pane = "items"
  Tab.Show("setups")
  return input
end

-- "Shopping: 3 to buy" when Snacks are missing, else "": the end of the status.
local function shoppingState()
  local missing = ns.App.ShoppingCount()
  return missing > 0 and ("   Shopping: |cffff9d38" .. missing .. "|r to buy") or ""
end

-- "On the Bar: <Setup> (pinned | automatic)", in Bag Mode what is crossed
-- out, and what is to buy: the Hub's status (not repeated on the page).
function Tab.BarState()
  if ns.App.BagMode() then
    local bags = ns.App.BagSnacks()
    local crossedOut = #bags.all - #bags.shown
    return "On the Bar: |cff2ec4b6everything in my bags|r" .. (crossedOut > 0 and (" (" .. crossedOut .. " crossed out)") or "") .. shoppingState()
  end
  local s = setups()[ns.App.active]
  return "On the Bar: |cff2ec4b6" .. (s and s.name or "?") .. "|r"
    .. (ns.App.Pinned() and " (pinned)" or " (automatic)")
    .. shoppingState()
end

-- Shows the sub-tab chosen as things are now, while the tab is shown (the
-- page's OnShow catches up on changes made meanwhile).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  for key, frame in pairs(views) do frame:SetShown(key == view) end
  for key, b in pairs(viewButtons) do b:SetActive(key == view) end
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
  modeSwitch:SetOn(ns.App.BagMode())
  if view == "shop" then
    picker.CloseZonePicker()
    ns.Shop.Refresh()
    return
  end
  if view == "reagents" then
    picker.CloseZonePicker()
    ns.ReagentTab.Refresh()
    return
  end
  if view == "bags" then
    picker.CloseZonePicker()
    showBagView()
    return
  end
  if view == "bar" then
    picker.CloseZonePicker()
    local settings = ns.App.Settings()
    for _, refresh in ipairs(controls) do refresh(settings) end
    return
  end
  showSetups()
  showSetup()
  showList()
  if worthPane:IsShown() then showWorth(worthTable) end
  hideWorthTip()
  showBags()
  showConditions()
  picker.RefreshZonePicker()
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`; once).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)

  -- The sub-tab row: Setups | In my bags | Shopping | Reagents | Bar appearance, and the switch for the whole Bar.
  view = view or (ns.App.BagMode() and "bags" or "setups")
  local x = PAD
  for _, v in ipairs({ { "setups", "Setups", 80 }, { "bags", "In my bags", 96 }, { "shop", "Shopping", 100 }, { "reagents", "Reagents", 84 }, { "bar", "Bar appearance", 116 } }) do
    local b = Style.ViewButton(page, v[2], v[3], 22)
    b:SetPoint("TOPLEFT", x, -6)
    b:SetScript("OnClick", function() Tab.Show(v[1]) end)
    viewButtons[v[1]] = b
    x = x + v[3] + 4
    local frame = CreateFrame("Frame", nil, page)
    frame:SetPoint("TOPLEFT", 0, -HEAD_H)
    frame:SetPoint("BOTTOMRIGHT")
    views[v[1]] = frame
  end
  modeSwitch = Style.Switch(page, "Everything in my bags", function(on)
    ns.App.SetSetting("bags", on)
    -- On: what the Bar shows now. Off: the Setups, which decide again.
    if on then Tab.Show("bags") elseif view == "bags" then Tab.Show("setups") end
  end)
  modeSwitch:SetPoint("TOPRIGHT", -(PAD + 142), -9)
  modeSwitch:SetHitRectInsets(0, -148, -3, -3) -- its label too, not beyond the page
  tooltip(modeSwitch, "Everything in my bags", "The Bar shows every consumable you carry, whichever Setup would show: what"
    .. " you loot appears, what is used up goes (in combat once it ends). Your Setups, their Conditions and Snacks are"
    .. " kept and choose the Bar again when you switch this off.")
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", 0, -(HEAD_H - 1))
  rule:SetPoint("TOPRIGHT", 0, -(HEAD_H - 1))
  rule:SetHeight(1)

  createBarView()
  ns.Shop.Build(views.shop)
  ns.ReagentTab.Build(views.reagents)
  createDrag()
  createLeft()
  createDetail()
  createList()
  worthTable = createWorth(worthPane, "WHAT THIS SETUP IS WORTH", true)
  createAdd()
  createBagView()
  createConditions()

  -- An item dragged from the bags and let go over the Setups sub-tab is added.
  local function drop() if view == "setups" then ns.App.Drop() end end
  page:EnableMouse(true)
  page:SetScript("OnReceiveDrag", drop)
  page:SetScript("OnMouseUp", drop)
  page:SetScript("OnShow", Tab.Refresh)
  page:SetScript("OnHide", function()
    ns.Shop.Commit()
    ns.ReagentTab.Commit()
    picker.CloseZonePicker()
    if confirm then confirm:Hide() end -- not left open for the next visit
  end)
  -- The times in the list run while it is shown.
  local waited = 0
  page:SetScript("OnUpdate", function(_, elapsed)
    waited = waited + elapsed
    if waited < 1 then return end
    waited = 0
    if itemsPane:IsVisible() then showList() elseif view == "bags" then showBagView() end
  end)

  -- The Hub says how big the page is: after the build and whenever it is resized.
  page.OmnyResize = layout
  layout(MIN_W, MIN_H)
end

-- The Minimap Button tooltip section: each Snack on the Bar with its count and
-- Buff (at most TIP_LINES; in Bag Mode there can be more, the last line says how many).
local TIP_LINES = 12
function Tab.Tooltip(tip)
  local list = ns.App.List()
  local all = ns.App.Setups()
  if ns.App.BagMode() then
    tip:AddLine("Everything in my bags", C.dim[1], C.dim[2], C.dim[3])
    if #list == 0 then
      tip:AddLine("Nothing for the Bar in your bags", C.dim[1], C.dim[2], C.dim[3])
      return
    end
  elseif #all > 1 then
    local s = all[ns.App.active]
    tip:AddLine("Setup: " .. (s and s.name or "?") .. (ns.App.Pinned() and " (pinned)" or ""), C.dim[1], C.dim[2], C.dim[3])
  end
  if #list == 0 then
    tip:AddLine("No Snacks tracked", C.dim[1], C.dim[2], C.dim[3])
    return
  end
  for i, id in ipairs(list) do
    if i > TIP_LINES then
      tip:AddLine("and " .. (#list - TIP_LINES) .. " more on the Bar", C.dim[1], C.dim[2], C.dim[3])
      break
    end
    local cell = ns.App.Cell(id)
    local color = cell.stock == "empty" and C.empty or ((cell.stock == "low" or cell.expiring) and C.warn or C.text)
    tip:AddLine((cell.name or ("item " .. id)) .. ": " .. ns.App.Line(id), color[1], color[2], color[3])
  end
end
