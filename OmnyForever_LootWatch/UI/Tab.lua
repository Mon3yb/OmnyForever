-- LootWatch: its Module Tab in the Omny Forever Hub, in two columns.
-- Left: the on/off switch, the group's Loot Rules as they are now, the
-- Popup (what it does, the previews, Reset position) and SHOW (Join Popup,
-- Sound, Chat lines). Right: ON A CHANGE, the Reaction (Alarm, Popup, Off)
-- to each loot method, a new master looter and the threshold rising or falling.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Rules = ns.Rules

local Tab = {}
ns.Tab = Tab

local PAD = 16
local ROW = 26
local page, left, right, switch, rulesText, stateText, about, changeNote
local options = {}   -- { [key] = switch } for joinPopup, sound, chat
local reactRows = {} -- { [part] = row } with row.segments

-- A tooltip on `owner`: the title, a wrapped note, and `extra()` if given,
-- a last line read when the tooltip opens (text and its colour).
local function tooltip(owner, line, note, extra)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(line, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    if extra then
      local text, c = extra()
      if text then GameTooltip:AddLine(text, c[1], c[2], c[3]) end
    end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local ABOUT = "When you join a group, a Popup shows its loot rules: the loot method, the master looter and the "
  .. "threshold. When they change, a Popup shows only what changed (old -> new), as set on the right. "
  .. "Drag the Popup to move it."

local CHANGE_NOTE = "Point at a row or a button to see what it does. When several things change at once, "
  .. "the loudest wins."

-- What each row reacts to (its tooltip).
local ROW_NOTES = {
  masterlooter = "The leader switches to Master Looter: one player hands out the items at or above the threshold. "
    .. "You can't roll on those.",
  needbeforegreed = "Everyone rolls on items at or above the threshold; Need only on items your class can use.",
  freeforall = "Anyone can loot anything, first come, first served.",
  roundrobin = "Players take turns looting; no rolls.",
  personal = "Each player loots their own items. WoW: Forever has no Personal Loot, so this should not come up.",
  group = "The default of a new group: everyone rolls Need or Greed on items at or above the threshold; "
    .. "below it, players take turns.",
  looter = "The loot stays Master Looter, but another player hands out the items now.",
  thresholdUp = "e.g. Uncommon -> Rare: fewer items are rolled for or go to the master looter.",
  thresholdDown = "e.g. Rare -> Uncommon: more items are rolled for or go to the master looter.",
}

-- What each Reaction does (the buttons' tooltip).
local SEG_NOTES = {
  alarm = "A red Popup with the raid warning sound, 20 seconds, and a red chat line.",
  popup = "A quiet Popup with what changed, 8 seconds, and a chat line.",
  off = "Nothing: no Popup, no sound, no chat line.",
}
local SEG_TEXT = { alarm = "|cffff5555Alarm|r", popup = "|cffe0a458Popup|r", off = "|cff8a94a1Off|r" }

local function heading(parent, text, y)
  local h = Style.Text(parent, "GameFontDisableSmall", C.accent)
  h:SetPoint("TOPLEFT", PAD + 4, y)
  h:SetText(text)
  local rule = Style.Rect(parent, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, y - 14)
  rule:SetPoint("TOPRIGHT", -PAD, y - 14)
  rule:SetHeight(1)
end

-- The Reaction control: Alarm, Popup, Off side by side; onChange(reaction).
local SEGMENTS = { { "alarm", "Alarm", 52 }, { "popup", "Popup", 52 }, { "off", "Off", 40 } }
local SEG_COLOR = { alarm = C.alarm, popup = C.accent, off = C.track }

local function segments(row, rowLabel, onChange)
  local seg = CreateFrame("Frame", nil, row)
  seg:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  seg:SetSize(2, 22)
  Style.Fill(seg, C.line)
  local x = 1
  row.segments = {}
  for _, def in ipairs(SEGMENTS) do
    local state, label, w = def[1], def[2], def[3]
    local b = CreateFrame("Button", nil, seg)
    b:SetSize(w, 20)
    b:SetPoint("TOPLEFT", x, -1)
    b.fill = Style.Fill(b, C.button)
    Style.Highlight(b, 0.12)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnClick", function() onChange(state) end)
    tooltip(b, label .. " - " .. rowLabel, SEG_NOTES[state] .. " Click to choose.")
    row.segments[state] = b
    x = x + w + 1
  end
  seg:SetWidth(x)
end

local function paint(row, state)
  for s, b in pairs(row.segments) do
    local fill, text = C.button, C.dim
    if s == state then
      fill = SEG_COLOR[s]
      text = s == "popup" and C.bg or C.text
    end
    b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
    b.label:SetTextColor(text[1], text[2], text[3])
  end
end

-- The Reaction set for `part` now.
local function current(part)
  local db = ns.App.db
  if not db then return nil end
  return db.react.method[part] or db.react[part]
end

local function reactRow(part, label, y)
  local row = CreateFrame("Frame", nil, right)
  row:SetPoint("TOPLEFT", PAD + 4, y)
  row:SetPoint("TOPRIGHT", -PAD, y)
  row:SetHeight(22)
  row.label = Style.Text(row, "GameFontHighlight", C.text)
  row.label:SetPoint("LEFT", 0, 0)
  row.label:SetText(label)
  segments(row, label, function(reaction) ns.App.SetReaction(part, reaction) end)
  -- The label's own hover area, so it never covers the buttons.
  local hit = CreateFrame("Frame", nil, row)
  hit:SetPoint("TOPLEFT", row.label, "TOPLEFT", -2, 4)
  hit:SetPoint("BOTTOMRIGHT", row.label, "BOTTOMRIGHT", 2, -4)
  hit:EnableMouse(true)
  tooltip(hit, label, ROW_NOTES[part], function()
    local r = current(part)
    return r and ("Now: " .. SEG_TEXT[r]), C.text
  end)
  row.hit = hit
  reactRows[part] = row
  return row
end

-- Shows the switches, the Reactions and the Loot Rules as they are now, while the tab is shown.
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  local App = ns.App
  local db = App.db
  switch:SetOn(db ~= nil and db.enabled)
  if App.StandAlone() then
    stateText:SetText("|cffff5555The stand-alone LootWatch AddOn is loaded too: this Module stays quiet. "
      .. "Disable LootWatch in the AddOn list.|r")
  elseif App.Enabled() then
    stateText:SetText("Watching the loot rules.")
  else
    stateText:SetText("Off: no Popups.")
  end
  rulesText:SetText(App.CurrentText())
  if not db then return end
  for key, sw in pairs(options) do sw:SetOn(db[key]) end
  for part, row in pairs(reactRows) do paint(row, current(part)) end
end

-- Lays the two columns out for a page `w` px wide.
local function layout(w)
  local half = math.floor(w / 2)
  left:SetWidth(half)
  right:SetWidth(w - half)
  local textW = half - 2 * PAD - 8
  stateText:SetWidth(textW)
  about:SetWidth(textW)
  changeNote:SetWidth(w - half - 2 * PAD - 8)
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.panel)
  left = CreateFrame("Frame", nil, page)
  left:SetPoint("TOPLEFT")
  left:SetPoint("BOTTOMLEFT")
  right = CreateFrame("Frame", nil, page)
  right:SetPoint("TOPRIGHT")
  right:SetPoint("BOTTOMRIGHT")

  -- Left: on/off, the rules now, the Popup, what shows.
  switch = Style.Switch(left, "Watch the loot rules", function(on) ns.App.SetEnabled(on) end)
  switch:SetPoint("TOPLEFT", PAD + 4, -PAD - 2)
  stateText = Style.Text(left, "GameFontHighlightSmall", C.dim)
  stateText:SetPoint("TOPLEFT", PAD + 4, -PAD - 26)
  stateText:SetJustifyH("LEFT")

  heading(left, "LOOT RULES NOW", -76)
  rulesText = Style.Text(left, "GameFontHighlight", C.text)
  rulesText:SetPoint("TOPLEFT", PAD + 4, -100)
  rulesText:SetJustifyH("LEFT")
  rulesText:SetSpacing(3)

  heading(left, "POPUP", -170)
  about = Style.Text(left, "GameFontHighlightSmall", C.dim)
  about:SetPoint("TOPLEFT", PAD + 4, -194)
  about:SetJustifyH("LEFT")
  about:SetSpacing(2)
  about:SetText(ABOUT)
  local join = Style.Button(left, "Preview join", 110, 22, function() ns.App.PreviewJoin() end)
  join:SetPoint("TOPLEFT", PAD + 4, -270)
  tooltip(join, "Shows the Popup of a group you join.", "/lw test")
  local change = Style.Button(left, "Preview change", 110, 22, function() ns.App.PreviewChange() end)
  change:SetPoint("LEFT", join, "RIGHT", 8, 0)
  tooltip(change, "Shows the red Popup of a change, with the raid warning sound.", "/lw testwarn")
  local reset = Style.Button(left, "Reset position", 110, 22, function() ns.App.ResetPlace() end)
  reset:SetPoint("LEFT", change, "RIGHT", 8, 0)
  tooltip(reset, "Puts the Popup back at the top of the screen.", "/lw reset")

  heading(left, "SHOW", -310)
  local y = -336
  for _, def in ipairs({
    { "joinPopup", "Join Popup", "The Popup with the loot rules when you join a group. Off: only changes show." },
    { "sound", "Sound", "The soft click of the Join Popup and the raid warning sound of the Alarm." },
    { "chat", "Chat lines", "The loot rules and their changes in chat too." },
  }) do
    local key = def[1]
    local sw = Style.Switch(left, def[2], function(on) ns.App.SetOption(key, on) end)
    sw:SetPoint("TOPLEFT", PAD + 4, y)
    tooltip(sw, def[2], def[3])
    options[key] = sw
    y = y - 26
  end

  -- Right: the Reaction to each kind of change.
  heading(right, "ON A CHANGE", -PAD - 2)
  y = -PAD - 26
  for _, key in ipairs(Rules.METHODS) do
    reactRow(key, "To " .. Rules.MethodText(key), y)
    y = y - ROW
  end
  y = y - 6
  reactRow("looter", "New master looter", y)
  y = y - ROW
  reactRow("thresholdUp", "Threshold rises", y)
  y = y - ROW
  reactRow("thresholdDown", "Threshold falls", y)
  y = y - ROW - 6
  changeNote = Style.Text(right, "GameFontHighlightSmall", C.dim)
  changeNote:SetPoint("TOPLEFT", PAD + 4, y)
  changeNote:SetJustifyH("LEFT")
  changeNote:SetSpacing(2)
  changeNote:SetText(CHANGE_NOTE)

  layout(OmnyForever.PAGE_W)
  -- The Hub resized: the columns share the page's width.
  page.OmnyResize = function(w) layout(w) end
  page:SetScript("OnShow", Tab.Refresh)
end

-- The Minimap Button tooltip section: the Loot Rules, read when the tooltip opens.
function Tab.Tooltip(tip)
  local App = ns.App
  if not App.Enabled() then
    tip:AddLine(App.StandAlone() and "Quiet: stand-alone LootWatch loaded" or "Off", C.dim[1], C.dim[2], C.dim[3])
    return
  end
  for line in App.CurrentText():gmatch("[^\n]+") do tip:AddLine(line, C.text[1], C.text[2], C.text[3]) end
end
