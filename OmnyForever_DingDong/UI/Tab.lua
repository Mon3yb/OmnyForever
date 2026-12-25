-- DingDong: its Module Tab in the Omny Forever Hub, two sub-tabs.
-- Reminders: the list on the left (+ New Reminder on top), the chosen one's
-- editor (UI/Editor.lua) on the right; a right-click in the list opens a menu
-- (Duplicate, Rename, On, Delete), and dragging a Reminder there moves it. Settings: when a day starts, how long
-- Later is, combat, the List, the frames' layer, forgetting a character's cooldowns.
local _, ns = ...

local Style, Widgets, Book = ns.Style, ns.Widgets, ns.Book
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local BAR_H, SIDE_W, ROW_H, TOP_H = 30, 206, 38, 42

local page, menu, side, editorArea, empty, settings, bar
local views, viewButtons = {}, {}
local view = "reminders"
local rows, offset, visible = {}, 0, 1
local settingControls = {}
local drag -- while a Reminder is dragged: { id, gap (Book.Move; nil outside the list), wait }
local hold -- while the mouse is down on a Reminder, not yet moved: { row, id, wait }
local dropLine, heldFrame
local HOLD_FOR = 0.2 -- seconds until a held Reminder looks picked up; a click is shorter
local SCROLL_EVERY = 0.12 -- seconds a line, dragging at the list's edge
local refreshList

-- The list --------------------------------------------------------------------------------

-- The menu of the Reminder `id`. It goes by the ID: the row under the menu may
-- show another one by the time an entry is clicked.
local function openMenu(owner, id)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  ns.Editor.Commit() -- a name being typed counts for the copy, too
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateButton("Duplicate", function()
      local new = ns.App.Duplicate(id)
      if new then Tab.Select(new.id) end
    end)
    root:CreateButton("Rename", function()
      if not ns.App.Get(id) then return end
      Tab.Select(id)
      ns.Editor.Rename()
    end)
    root:CreateCheckbox("On", function()
      local r = ns.App.Get(id)
      return r ~= nil and r.on
    end, function()
      local r = ns.App.Get(id)
      if r then
        ns.App.Set(r, "on", not r.on)
        ns.App.Edited()
      end
      return MenuResponse and MenuResponse.CloseAll
    end)
    -- Asks once, like the editor's Delete.
    root:CreateButton("Delete"):CreateButton("Yes, delete", function()
      ns.Editor.Commit()
      ns.App.Delete(ns.App.Get(id))
    end)
  end)
end

local function stopHold()
  if not hold then return end
  hold = nil
  ns.Game.MoveCursor(false)
  side:SetScript("OnUpdate", nil)
  heldFrame:Hide()
  refreshList()
end

-- The client only calls it a drag once the mouse moves; the frame says before
-- that the Reminder is in hand.
local function onHold(_, elapsed)
  if hold.row.id ~= hold.id then return stopHold() end -- scrolled away
  if hold.wait <= 0 then return ns.Game.MoveCursor(true) end
  hold.wait = hold.wait - elapsed
  if hold.wait > 0 then return end
  heldFrame:ClearAllPoints()
  heldFrame:SetAllPoints(hold.row)
  heldFrame:Show()
  ns.Game.MoveCursor(true)
  refreshList()
end

local function startHold(self, button)
  if button ~= "LeftButton" then return end
  hold = { row = self, id = self.id, wait = HOLD_FOR }
  side:SetScript("OnUpdate", onHold)
end

local function stopDrag()
  stopHold()
  if not drag then return end
  drag = nil
  ns.Game.MoveCursor(false)
  side:SetScript("OnUpdate", nil)
  dropLine:Hide()
end

-- Follows the mouse: the line shows where the Reminder would go; near the top
-- or bottom the list scrolls.
local function onDrag(_, elapsed)
  ns.Game.MoveCursor(true)
  local x, y = GetCursorPosition()
  local scale = side:GetEffectiveScale()
  x, y = x / scale - side:GetLeft(), side:GetTop() - y / scale - TOP_H
  -- Two rows of leeway above and below: there the list scrolls, too.
  if x < 0 or x > SIDE_W or y < -2 * ROW_H or y > (visible + 2) * ROW_H then
    drag.gap = nil
    dropLine:Hide()
    return
  end
  local count = #ns.App.Reminders()
  local by = y < ROW_H / 3 and -1 or y > (visible - 1 / 3) * ROW_H and 1 or 0
  drag.wait = by == 0 and SCROLL_EVERY or drag.wait - elapsed
  if drag.wait <= 0 then
    drag.wait = SCROLL_EVERY
    offset = offset + by
    refreshList()
  end
  local shown = math.max(0, math.min(visible, count - offset))
  local line = math.max(0, math.min(shown, math.floor(y / ROW_H + 0.5)))
  drag.gap = offset + line
  dropLine:ClearAllPoints()
  dropLine:SetPoint("TOPLEFT", 0, -TOP_H - line * ROW_H + 1)
  dropLine:Show()
end

local function startDrag(self)
  stopHold()
  drag = { id = self.id, wait = SCROLL_EVERY }
  side:SetScript("OnUpdate", onDrag)
  refreshList()
end

local function drop()
  if not drag then return end
  local id, gap = drag.id, drag.gap
  stopDrag()
  if gap then ns.App.Move(id, gap) else refreshList() end
end

local function createRow(i)
  local b = CreateFrame("Button", nil, side)
  b:SetSize(SIDE_W - 1, ROW_H)
  b:SetPoint("TOPLEFT", 0, -TOP_H - (i - 1) * ROW_H)
  b.wash = Style.Fill(b, { C.accent[1], C.accent[2], C.accent[3], 0.15 })
  b.edge = Style.Rect(b, C.accent)
  b.edge:SetPoint("TOPLEFT"); b.edge:SetPoint("BOTTOMLEFT"); b.edge:SetWidth(3)
  Style.Highlight(b, 0.08)
  b.icon = Style.Icon(b, 24)
  b.icon:SetPoint("LEFT", 11, 0)
  b.name = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.name:SetPoint("TOPLEFT", 43, -6)
  b.name:SetPoint("TOPRIGHT", -8, -6)
  b.state = Style.Text(b, "GameFontDisableSmall", C.dim)
  b.state:SetPoint("TOPLEFT", 43, -20)
  b.state:SetPoint("TOPRIGHT", -8, -20)
  for _, fs in ipairs({ b.name, b.state }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", function(self, button)
    if button == "RightButton" then openMenu(self, self.id) else Tab.Select(self.id) end
  end)
  b:SetScript("OnMouseDown", startHold)
  b:SetScript("OnMouseUp", stopHold)
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnDragStart", startDrag)
  b:SetScript("OnDragStop", drop)
  return b
end

local function paintState(b, r)
  local word, _, state = ns.App.Why(r)
  local c = (state == "announce" or state == "list" or state == "combat") and C.accentSoft or C.dim
  b.state:SetText(word)
  b.state:SetTextColor(c[1], c[2], c[3])
end

-- Faded while dragged, a little while held, and when switched off.
local function rowAlpha(r)
  if drag and drag.id == r.id then return 0.25 end
  local alpha = r.on and 1 or 0.5
  return hold and hold.wait <= 0 and hold.id == r.id and alpha * 0.75 or alpha
end

function refreshList()
  local list, chosen = ns.App.Reminders(), ns.App.Selected()
  offset = math.max(0, math.min(offset, #list - visible))
  for i = 1, math.max(visible, #rows) do
    local r = i <= visible and list[i + offset] or nil
    if r and not rows[i] then rows[i] = createRow(i) end
    local b = rows[i]
    if b then
      b:SetShown(r ~= nil)
      b.id = r and r.id
      if r then
        b.icon.icon:SetTexture(ns.IconPath(r.icon))
        b.name:SetText(r.name)
        b:SetAlpha(rowAlpha(r))
        b.wash:SetShown(r == chosen)
        b.edge:SetShown(r == chosen)
        paintState(b, r)
      end
    end
  end
  bar:SetView(offset, visible, #list, visible * ROW_H)
end

-- Scrolls the chosen Reminder into sight.
local function reveal()
  local chosen = ns.App.Selected()
  for i, r in ipairs(ns.App.Reminders()) do
    if r == chosen then
      if i <= offset then offset = i - 1 elseif i > offset + visible then offset = i - visible end
    end
  end
end

function Tab.Select(id)
  ns.Editor.Commit()
  ns.App.Select(id)
  reveal()
  Tab.Refresh()
end

local function openNew(button)
  ns.Editor.Commit()
  local items = {}
  for _, t in ipairs(ns.App.Templates()) do
    items[#items + 1] = { text = t.name, onClick = function() Tab.Select(ns.App.Create(t).id) end }
  end
  items[#items + 1] = { text = "Empty Reminder", onClick = function() Tab.Select(ns.App.Create().id) end }
  menu:Open(button, items, SIDE_W - 16)
end

local function buildReminders()
  local f = views.reminders
  side = CreateFrame("Frame", nil, f)
  side:SetPoint("TOPLEFT"); side:SetPoint("BOTTOMLEFT"); side:SetWidth(SIDE_W)
  Style.Fill(side, C.panel)
  local line = Style.Rect(side, C.line, "BORDER")
  line:SetPoint("TOPRIGHT"); line:SetPoint("BOTTOMRIGHT"); line:SetWidth(1)
  Tab.new = Style.PrimaryButton(side, "+ New Reminder", SIDE_W - 17, 26, openNew)
  Tab.new:SetPoint("TOPLEFT", 8, -8)
  bar = Style.ScrollBar(side, 3, 100, function(n)
    offset = n
    refreshList()
  end)
  bar:SetPoint("TOPRIGHT", -2, -TOP_H)
  dropLine = CreateFrame("Frame", nil, side)
  dropLine:SetSize(SIDE_W - 1, 2)
  dropLine:SetFrameLevel((side:GetFrameLevel() or 0) + 15) -- above the rows
  Style.Fill(dropLine, C.accent)
  dropLine:Hide()
  heldFrame = CreateFrame("Frame", nil, side)
  heldFrame:SetFrameLevel((side:GetFrameLevel() or 0) + 15)
  Style.Border(heldFrame, C.accent, "OVERLAY")
  heldFrame:Hide()
  Tab.side, Tab.dropLine, Tab.heldFrame = side, dropLine, heldFrame -- for tests/smoke.lua
  side:SetScript("OnHide", stopDrag)
  side:EnableMouseWheel(true)
  side:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta
    refreshList()
  end)
  editorArea = CreateFrame("Frame", nil, f)
  editorArea:SetPoint("TOPLEFT", SIDE_W, 0)
  editorArea:SetPoint("BOTTOMRIGHT")
  ns.Editor.Build(editorArea, page)
  empty = Style.Text(f, "GameFontHighlight", C.dim)
  empty:SetPoint("TOPLEFT", SIDE_W + 24, -24)
  empty:SetJustifyH("LEFT")
  empty:SetText("No Reminders. Start with + New Reminder: pick a template or an empty one.")
end

-- Settings ---------------------------------------------------------------------------------

local function choose(key) return function(value) ns.App.SetSetting(key, value) end end

-- What a character's cooldowns are called in the menu, two of them by name.
local function forgetLabel(c)
  local more = #c.names - 2
  return c.character .. " (" .. table.concat(c.names, ", ", 1, math.min(2, #c.names)) .. (more > 0 and " and " .. more .. " more" or "") .. ")"
end

local function openForget(button)
  local items = {}
  for _, c in ipairs(ns.App.CooldownCharacters()) do
    items[#items + 1] = { text = forgetLabel(c), onClick = function() ns.App.ForgetCooldowns(c.character) end }
  end
  if #items == 0 then items[1] = { heading = "No cooldowns saved" } end
  menu:Open(button, items, 380, true)
end

local function buildSettings()
  local f = views.settings
  settings = {}
  local y = -16
  local function row(label, hint, control)
    local line = Style.Row(f, 600, label, hint)
    line:SetHeight(40)
    line:SetPoint("TOPLEFT", 16, y)
    control:SetParent(line)
    control:SetPoint("RIGHT", line.value, "RIGHT", 0, 0)
    settings[#settings + 1] = line
    y = y - 46
  end
  local function segments(key, label, hint, defs)
    local seg = Widgets.Segments(f, defs, choose(key))
    settingControls[key] = function(v) seg:Paint(v) end
    row(label, hint, seg)
  end
  local function switch(key, label, hint)
    local sw = Style.Switch(f, "", choose(key))
    sw:SetHitRectInsets(0, 0, -3, -3)
    settingControls[key] = function(v) sw:SetOn(v) end
    row(label, hint, sw)
  end
  segments("dayStart", "A day starts at", "For Every day and Weekdays. The daily reset is the game's own.",
    { { "reset", "Daily reset", 76 }, { "midnight", "Midnight", 66 } })
  segments("later", "Later means", "How long an answered Later keeps a Reminder quiet.",
    { { 5, "5 min", 52 }, { 15, "15 min", 52 }, { 60, "1 hour", 52 } })
  switch("holdCombat", "Hold in combat", "Announcements wait until combat ends.")
  switch("list", "To do here list", "Shows what you put away while it is still due where you are.")
  segments("layer", "Layer on screen", "How far in front Notes, Toasts and Banner are. The list stays behind windows.",
    { { "MEDIUM", "Medium", 58 }, { "HIGH", "High", 48 }, { "DIALOG", "Top", 48 } })
  Tab.forget = Style.Button(f, "Choose...", 80, 22, openForget)
  row("Forget cooldowns", "Of a character that is gone or renamed. Others get theirs back on their next login.", Tab.forget)
end

-- The page -----------------------------------------------------------------------------------

-- "reminders" or "settings" (/ding settings).
function Tab.Show(name)
  view = name
  if not page then return end
  ns.Editor.Commit()
  Tab.Refresh()
end

local function layout(w, h)
  visible = math.max(1, math.floor((h - BAR_H - TOP_H - 6) / ROW_H))
  ns.Editor.Resize(w - SIDE_W)
  for _, line in ipairs(settings) do line:SetWidth(math.min(760, w - 32)) end
end

function Tab.Build(p)
  page = p
  Style.Fill(page, C.bg)
  local x = 12
  for _, def in ipairs({ { "reminders", "Reminders", 92 }, { "settings", "Settings", 82 } }) do
    local b = Style.ViewButton(page, def[2], def[3], BAR_H - 1)
    b:SetPoint("TOPLEFT", x, 0)
    b:SetScript("OnClick", function() Tab.Show(def[1]) end)
    viewButtons[def[1]] = b
    x = x + def[3] + 2
    local f = CreateFrame("Frame", nil, page)
    f:SetPoint("TOPLEFT", 0, -BAR_H)
    f:SetPoint("BOTTOMRIGHT")
    views[def[1]] = f
  end
  local line = Style.Rect(page, C.line, "BORDER")
  line:SetPoint("TOPLEFT", 0, -BAR_H + 1); line:SetPoint("TOPRIGHT", 0, -BAR_H + 1); line:SetHeight(1)
  menu = Style.Menu(page)
  Tab.menu, Tab.rows, Tab.settings = menu, rows, settingControls -- for tests/smoke.lua
  buildReminders()
  buildSettings()
  layout(OmnyForever.PAGE_W, OmnyForever.PAGE_H or 489)
  page.OmnyResize = function(w, h)
    layout(w, h)
    reveal()
    Tab.Refresh()
  end
  page:SetScript("OnShow", Tab.Refresh)
  page:SetScript("OnHide", ns.Editor.Commit)
  Tab.Refresh()
end

function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  for name, f in pairs(views) do
    f:SetShown(name == view)
    viewButtons[name]:SetActive(name == view)
  end
  if view == "settings" then
    for key, paint in pairs(settingControls) do paint(ns.App.db.settings[key]) end
    return
  end
  local any = ns.App.Selected() ~= nil
  editorArea:SetShown(any)
  empty:SetShown(not any)
  refreshList()
  ns.Editor.Refresh()
end

-- Once a second: only what the clock and the world change.
function Tab.RefreshState()
  if not (page and page:IsVisible() and view == "reminders") then return end
  for _, b in ipairs(rows) do
    local r = b:IsShown() and ns.App.Get(b.id)
    if r then paintState(b, r) end
  end
  ns.Editor.RefreshState()
end

-- The Minimap Button tooltip section: what is Due here.
function Tab.Tooltip(tip)
  local any = false
  for _, r in ipairs(ns.App.Reminders()) do
    local word, _, state = ns.App.Why(r)
    if state == "announce" or state == "list" or state == "later" or state == "combat" then
      any = true
      tip:AddDoubleLine(r.name, word, C.text[1], C.text[2], C.text[3], C.dim[1], C.dim[2], C.dim[3])
    end
  end
  if not any then tip:AddLine("Nothing to do here", C.dim[1], C.dim[2], C.dim[3]) end
end
