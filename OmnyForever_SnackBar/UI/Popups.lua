-- SnackBar: the popups of the Setups page (UI/Tab.lua) that have settings in
-- them. A Bar's own settings, opened with the small button at its right: its
-- direction, the side that stays put and where the icons after 12 go. And
-- what a new Setup starts with: its name, its Snacks and the Setup whose Bars it copies.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Tab = ns.Tab

local function setColor(text, color) text:SetTextColor(color[1], color[2], color[3]) end

-- A popup over the whole page (not only its right side), with a title and an x.
local function popup(w, h, onClose)
  local frame = CreateFrame("Frame", nil, Tab.host)
  frame:SetSize(w, h)
  frame:SetFrameLevel((Tab.host:GetFrameLevel() or 0) + 30)
  Style.Fill(frame, C.panel)
  Style.Border(frame, C.popupLine, "OVERLAY")
  frame:EnableMouse(true)
  frame:Hide()
  frame.title = Style.Text(frame, "GameFontHighlightSmall", C.text)
  frame.title:SetPoint("TOPLEFT", 12, -11)
  frame.close = Style.CloseButton(frame, onClose)
  frame.close:SetPoint("TOPRIGHT", -1, -1)
  return frame
end

-- A Bar's own settings ------------------------------------------------------------------

-- Each with the words for a Bar that runs across, and for one that runs down.
local ROWS = {
  { label = "Direction", key = "orientation", options = { { "Horizontal", "horizontal" }, { "Vertical", "vertical" } },
    note = "Across the screen, or down it." },
  { label = "Stays put", key = "anchor", options = { { "Left", "start", down = "Top" }, { "Center", "center" }, { "Right", "end", down = "Bottom" } },
    note = "The side of the Bar that stays in place when Snacks come and go (Hide empty, for example)." },
  { label = "After 12", key = "grow", options = { { "Down", "after", down = "Right" }, { "Up", "before", down = "Left" } },
    note = "Where the Snacks after the first 12 of this Bar go. The first line stays where it is." },
}
local PANEL_W, PANEL_H, ROW_H, OPTION_W = 344, 142, 34, 76
local panel

local function createPanel()
  panel = popup(PANEL_W, PANEL_H, function() Tab.ClosePopups() end)
  Tab.barPanel = panel -- for tests/smoke.lua
  panel.rows = {}
  for i, def in ipairs(ROWS) do
    local y = 34 + (i - 1) * ROW_H
    local line = CreateFrame("Frame", nil, panel)
    line:SetPoint("TOPLEFT", 12, -y)
    line:SetSize(PANEL_W - 24, ROW_H - 4)
    line:EnableMouse(true)
    local label = Style.Text(line, "GameFontHighlightSmall", C.dim)
    label:SetPoint("LEFT")
    label:SetText(def.label)
    local function explain(owner)
      owner:SetScript("OnEnter", function()
        GameTooltip:SetOwner(line, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint("TOPRIGHT", panel, "TOPLEFT", -6, 0)
        GameTooltip:AddLine(def.label, 1, 1, 1)
        GameTooltip:AddLine(def.note, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
      end)
      owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    explain(line)
    line.options = {}
    for k = #def.options, 1, -1 do
      local o = def.options[k]
      local b = Style.Button(line, o[1], OPTION_W, 20, function() ns.App.SetBarSetting(panel.bar, def.key, o[2], panel.setup) end)
      b:SetPoint("RIGHT", -(#def.options - k) * (OPTION_W + 4), 0)
      b.mark = Style.Rect(b, C.accent, "OVERLAY")
      b.mark:SetPoint("BOTTOMLEFT", 1, 1)
      b.mark:SetPoint("BOTTOMRIGHT", -1, 1)
      b.mark:SetHeight(2)
      explain(b)
      line.options[k] = b
    end
    panel.rows[i] = line
  end
end

-- Shows the settings of the Bar in Tab.setting (nil: none), left of `x`, its top at
-- `y` or as low as the page (`height`) allows.
function Tab.ShowBarPanel(x, y, height)
  local n = Tab.setting
  if not n then
    if panel then panel:Hide() end
    return
  end
  if not panel then createPanel() end
  local i = Tab.BarsOpen()
  panel.bar, panel.setup = n, i
  local settings = ns.App.BarSettings(n, i)
  panel.title:SetText(i == 0 and "The Bar of Everything in my bags" or ns.App.BarTitle(n, i))
  for r, def in ipairs(ROWS) do
    for k, o in ipairs(def.options) do
      local b, on = panel.rows[r].options[k], settings[def.key] == o[2]
      b.label:SetText(settings.orientation == "vertical" and o.down or o[1])
      b.mark:SetShown(on)
      setColor(b.label, on and C.accent or C.dim)
    end
  end
  panel:ClearAllPoints()
  panel:SetPoint("TOPRIGHT", Tab.host, "TOPLEFT", x, -math.max(0, math.min(y, height - PANEL_H - 6)))
  panel:Show()
end

-- A new Setup ---------------------------------------------------------------------------

local FORM_W, FORM_H = 270, 206
local MENU_ROOM = 380 -- from the form's top to the end of its longest list
local form, menu
local start -- what it starts with: { kind = "copy", setup = name }, { kind = "none" } or { kind = "preset", preset, raid }
local like -- the name of the Setup whose Bars it copies
local typed -- the name is the player's own, no longer the one suggested

local function indexOf(name)
  for k, s in ipairs(ns.App.Setups()) do if s.name == name then return k end end
end

local function presetTitle(p, kind) return p.spec .. (kind == "dungeon" and " Dungeon" or " Raid") end

local function paint()
  form.snacks.text:SetText(start.kind == "copy" and ("Copy of " .. start.setup) or start.kind == "none" and "None yet"
    or ("Preset: " .. presetTitle(start.preset, start.raid)))
  form.bars.text:SetText(like)
  if not typed then form.name:SetText(start.kind == "preset" and presetTitle(start.preset, start.raid) or ns.App.FreeSetupName()) end
end

local function choose(what)
  start = what
  paint()
end

-- The Presets of a class, each as a choice.
local function presetItems(items, class)
  for _, p in ipairs(ns.Presets.ForClass(class)) do
    for _, kind in ipairs(p.dungeon and { "raid", "dungeon" } or { "raid" }) do
      items[#items + 1] = { text = presetTitle(p, kind), onClick = function() choose({ kind = "preset", preset = p, raid = kind }) end,
        active = start.preset == p and start.raid == kind }
    end
  end
  return items
end

local function classMenu()
  local items = { { heading = "Presets for" } }
  for _, class in ipairs(ns.Presets.Classes(ns.App.PlayerClass())) do
    items[#items + 1] = { text = ns.Presets.CLASS_NAMES[class], onClick = function()
      menu:Open(form.snacks, presetItems({ { heading = ns.Presets.CLASS_NAMES[class] } }, class), FORM_W - 24)
    end }
  end
  menu:Open(form.snacks, items, FORM_W - 24)
end

local function snacksMenu()
  local shown = ns.App.Setups()[Tab.Selected()].name
  local items = {
    { text = "Copy of " .. shown, active = start.kind == "copy", onClick = function() choose({ kind = "copy", setup = shown }) end },
    { text = "None yet", active = start.kind == "none", onClick = function() choose({ kind = "none" }) end },
  }
  local own = ns.App.PlayerClass()
  if ns.Presets.CLASS_NAMES[own] then
    items[#items + 1] = { heading = "Presets for " .. ns.Presets.CLASS_NAMES[own] }
    presetItems(items, own)
  end
  items[#items + 1] = { text = "Presets of all classes...", onClick = classMenu }
  menu:Open(form.snacks, items, FORM_W - 24)
end

local function barsMenu()
  local items = {}
  for _, s in ipairs(ns.App.Setups()) do
    items[#items + 1] = { text = s.name, active = s.name == like, onClick = function() like = s.name; paint() end }
  end
  menu:Open(form.bars, items, FORM_W - 24)
end

local function create()
  local from, bars = indexOf(start.setup) or Tab.Selected(), indexOf(like) or Tab.Selected()
  local name = form.name:GetText():match("^%s*(.-)%s*$")
  if name == "" then name = nil end
  local i
  if start.kind == "preset" then i = ns.App.ApplyPreset(start.preset, start.raid, bars, name)
  else i = ns.App.NewSetup(start.kind == "copy" and from or 0, bars, name) end
  if i then Tab.Select(i) end
end

local function createForm()
  form = popup(FORM_W, FORM_H, function() form:Hide() end)
  Tab.newForm = form -- for tests/smoke.lua
  form.title:SetText("New Setup")
  menu = Style.Menu(Tab.host)
  form.menu = menu
  form:SetScript("OnHide", function() menu:Close() end)
  local function label(text, y)
    local l = Style.Text(form, "GameFontHighlightSmall", C.dim)
    l:SetPoint("TOPLEFT", 12, -y)
    l:SetText(text)
  end
  local function field(y, onClick, tip, note)
    local b = Style.Button(form, "", FORM_W - 24, 22, function(self)
      form.name:ClearFocus()
      if menu:IsShown() then menu:Close() else onClick(self) end
    end)
    b:SetPoint("TOPLEFT", 12, -y)
    b.text = b.label
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", 8, 0)
    b.text:SetPoint("RIGHT", -20, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    local arrow = Style.Text(b, "GameFontHighlightSmall", C.accent)
    arrow:SetPoint("RIGHT", -8, 0)
    arrow:SetText("v")
    Tab.Tip(b, tip, note)
    return b
  end
  label("Name", 34)
  form.name = CreateFrame("EditBox", nil, form)
  form.name:SetSize(FORM_W - 24, 22)
  form.name:SetPoint("TOPLEFT", 12, -48)
  Style.Fill(form.name, C.bg)
  Style.Border(form.name, C.line)
  form.name:SetFontObject("GameFontHighlightSmall")
  form.name:SetTextInsets(8, 6, 0, 0)
  form.name:SetAutoFocus(false)
  form.name:SetMaxLetters(ns.Snacks.NAME_MAX)
  form.name:SetScript("OnTextChanged", function(_, byHand) if byHand then typed = true end end)
  form.name:SetScript("OnEnterPressed", create)
  form.name:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    form:Hide()
  end)
  label("Snacks", 78)
  form.snacks = field(92, snacksMenu, "Its Snacks", "Those of the Setup shown, none, or a ready list for a class and spec from " .. ns.Presets.SOURCE .. ".")
  label("Bars like", 122)
  form.bars = field(136, barsMenu, "Bars like", "The new Setup gets a copy of that Setup's Bars: how many, their names, places and directions. Each has its own from then on.")
  form.create = Style.Button(form, "Create", 80, 22, create)
  form.create:SetPoint("BOTTOMRIGHT", -12, 12)
  setColor(form.create.label, C.accent)
end

-- Opens the form at x, y of the page (`height` high), or closes it.
function Tab.OpenNew(x, y, height)
  if form and form:IsShown() then return form:Hide() end
  Tab.ClosePopups()
  if not form then createForm() end
  local shown = ns.App.Setups()[Tab.Selected()].name
  start, like, typed = { kind = "copy", setup = shown }, shown, false
  paint()
  form:ClearAllPoints()
  form:SetPoint("TOPLEFT", Tab.host, "TOPLEFT", x, -math.max(0, math.min(y, height - MENU_ROOM)))
  form:Show()
  form.name:SetFocus()
  form.name:HighlightText()
end

function Tab.CloseNew() if form then form:Hide() end end
