-- DingDong: its Module Tab in the Omny Forever Hub, two sub-tabs.
-- Reminders: the list on the left (+ New Reminder on top), the chosen one's
-- editor (UI/Editor.lua) on the right. Settings: when a day starts, how long
-- Later is, combat, the List, the frames' layer.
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

-- The list --------------------------------------------------------------------------------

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
  b:SetScript("OnClick", function(self) Tab.Select(self.id) end)
  return b
end

local function paintState(b, r)
  local word, _, state = ns.App.Why(r)
  local c = (state == "announce" or state == "list" or state == "combat") and C.accentSoft or C.dim
  b.state:SetText(word)
  b.state:SetTextColor(c[1], c[2], c[3])
end

local function refreshList()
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
        b:SetAlpha(r.on and 1 or 0.5)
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
  segments("layer", "Layer on screen", "How far in front of other windows Notes, Toasts, Banner and list are.",
    { { "MEDIUM", "Medium", 58 }, { "HIGH", "High", 48 }, { "DIALOG", "Top", 48 } })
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
