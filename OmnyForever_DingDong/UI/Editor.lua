-- DingDong: the editor of the chosen Reminder (approved variant A, cards):
-- icon, name, On, Preview, Delete; its sentence; then the cards When, Done,
-- Conditions (Ignore / Is / Is not with the values inline) and Show. Every
-- click goes through ns.App and takes effect at once.
--   Editor.Build(parent, page)   once, by UI/Tab.lua (page holds the pop-ups)
--   Editor.Resize(w)             the width of the area
--   Editor.Refresh()             everything; Editor.RefreshState() only why it
--                                shows or not (once a second)
--   Editor.Rename()              puts the cursor into the name, all of it marked
--   Editor.Commit()              hands over what is being typed, closes the pop-ups
local _, ns = ...

local Style, Widgets, Book, Text = ns.Style, ns.Widgets, ns.Book, ns.Text
local C = Style.COLOR

local Editor = {}
ns.Editor = Editor

local PAD, WHEN_W = 16, 345
local TOP_H, WHEN_Y, WHEN_H, COND_Y, COND_H, SHOW_Y, SHOW_H = 76, 78, 116, 202, 164, 374, 82
local ROW_H, SEG_X, VALUES_X = 27, 92, 222

local area, page, menu, icons, picker
local head, when, done, cond, show = {}, {}, {}, {}, {}
local ask -- the question before a name or icon of the player's own changes
local rows = {} -- [block] = the Conditions row
local width = 632
local boxes = {}

local function reminder() return ns.App.Selected() end

-- Runs fn(reminder), then shows and saves the change.
local function edit(fn)
  local r = reminder()
  if not r then return end
  fn(r)
  ns.App.Edited()
end
local function set(field, value)
  edit(function(r) ns.App.Set(r, field, value) end)
end

-- Head -------------------------------------------------------------------------------

-- Delete asks once: the button turns into "Sure?" for a moment.
local function askDelete(b)
  if b.sure then
    -- First, so that a name being typed does not end up on the next one.
    Editor.Commit()
    ns.App.Delete(reminder())
    return
  end
  b.sure = 4
  b.label:SetText("Sure?")
  b.label:SetTextColor(C.bad[1], C.bad[2], C.bad[3])
end
local function calmDelete()
  head.delete.sure = nil
  head.delete.label:SetText("Delete")
  head.delete.label:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
end

local function buildHead()
  local b = CreateFrame("Button", nil, area)
  b:SetSize(34, 34)
  b:SetPoint("TOPLEFT", PAD, -8)
  head.texture = Style.Icon(b, 34)
  head.texture:SetPoint("CENTER")
  Style.Highlight(b, 0.3)
  b:SetScript("OnClick", function()
    if picker then picker.CloseZonePicker() end
    if icons:IsShown() then icons:Hide() else icons:Open(reminder().icon) end
  end)
  Widgets.Tooltip(b, "Icon", "Click to search for another one.")
  head.icon = b

  head.name = Widgets.EditBox(area, 230, 26, "GameFontNormalLarge", Book.NAME_MAX, "Name", function(text)
    set("name", text)
  end)
  head.name:SetPoint("TOPLEFT", PAD + 42, -12)
  boxes[#boxes + 1] = head.name

  head.on = Style.Switch(area, "On", function(on) set("on", on) end)
  head.on:SetPoint("LEFT", head.name, "RIGHT", 14, 0)
  head.on:SetHitRectInsets(0, -28, -3, -3)

  head.delete = Style.Button(area, "Delete", 60, 24, askDelete)
  head.delete:SetPoint("TOPRIGHT", -PAD, -13)
  head.delete:SetScript("OnUpdate", function(self, elapsed)
    if not self.sure then return end
    self.sure = self.sure - elapsed
    if self.sure <= 0 then calmDelete() end
  end)
  Widgets.Tooltip(head.delete, "Delete this Reminder", "Asks once: click again on Sure?")
  head.preview = Style.Button(area, "Preview", 70, 24, function()
    Editor.Commit()
    ns.App.Preview(reminder())
  end)
  head.preview:SetPoint("RIGHT", head.delete, "LEFT", -8, 0)
  Widgets.Tooltip(head.preview, "Preview", "Shows it now, wherever you are. Nothing is ticked off by it.")

  head.sentence = Style.Text(area, "GameFontHighlightSmall", C.accentSoft)
  head.sentence:SetPoint("TOPLEFT", PAD, -47)
  head.sentence:SetJustifyH("LEFT")
  head.sentence:SetJustifyV("TOP")
end

-- "Change name and icon as well?", with a look at both: below the Timer.
local function takeLook(id, look)
  local r = ns.App.Get(id)
  if not r then return end
  ns.App.Set(r, "name", look.name)
  ns.App.Set(r, "icon", look.icon)
  ns.App.Edited()
end

local function newAsk(anchor)
  local f = CreateFrame("Frame", nil, page)
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetSize(330, 142)
  f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
  Style.Fill(f, C.panel)
  Style.Border(f, C.popupLine, "OVERLAY")
  local title = Style.Text(f, "GameFontHighlightSmall", C.text)
  title:SetPoint("TOPLEFT", 12, -10)
  title:SetText("Change the name and icon as well?")
  local function line(y, word, color)
    local label = Style.Text(f, "GameFontDisableSmall", C.dim)
    label:SetPoint("TOPLEFT", 12, y - 7)
    label:SetText(word)
    local icon = Style.Icon(f, 24)
    icon:SetPoint("TOPLEFT", 48, y)
    local name = Style.Text(f, "GameFontHighlightSmall", color)
    name:SetPoint("TOPLEFT", 80, y - 7)
    name:SetWidth(238)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    return { icon = icon, name = name, Set = function(self, n, i)
      self.name:SetText(n)
      self.icon.icon:SetTexture(ns.IconPath(i))
    end }
  end
  f.now, f.new = line(-32, "Now", C.dim), line(-64, "New", C.text)
  f.yes = Style.PrimaryButton(f, "Change", 100, 24, function()
    local id, look = f.id, f.look
    f:Hide()
    takeLook(id, look)
  end)
  f.yes:SetPoint("BOTTOMLEFT", 12, 12)
  f.no = Style.Button(f, "Keep mine", 100, 24, function() f:Hide() end)
  f.no:SetPoint("LEFT", f.yes, "RIGHT", 8, 0)
  function f.Open(self, r, look)
    self.id, self.look = r.id, look
    self.now:Set(r.name, r.icon)
    self.new:Set(look.name, look.icon)
    self:Show()
  end
  f:Hide()
  return f
end

local function chooseTimer(key)
  set("timer", key)
  local r = reminder()
  local look = r and Book.Look(r)
  if look and look.ask then ask:Open(r, look) elseif look then takeLook(r.id, look) end
end

-- The cooldown each Reminder had before Own timer, until the next reload:
-- Profession cooldown brings it back, so a click to and fro loses nothing.
local before = {} -- [id] = the Timer

local function chooseKind(kind)
  Editor.Commit() -- hours or a name being typed count
  local r = reminder()
  if not r or (kind == "profession") == ns.Due.OnTimer(r) then return end
  if kind == "own" then
    before[r.id] = r.timer
    set("timer", "hours")
  elseif before[r.id] then set("timer", before[r.id]) -- name and icon were settled then
  else chooseTimer(ns.Cooldowns.ANY) end
end

-- When -------------------------------------------------------------------------------

local EVERY_NOTES = {
  day = "Once per day. A day starts at the daily reset, or at midnight (Settings).",
  days = "On the weekdays you choose.",
  after = "A profession cooldown of the game, or a timer of your own: a number of hours after you did it.",
  visit = "Each time the Conditions become true, e.g. on entering a dungeon. Without Conditions: each login.",
  once = "A single time. Undo makes it due again.",
}

local function buildWhen()
  local card = Widgets.Card(area, "When")
  when.card = card
  when.every = Widgets.Segments(card, { { "day", "Every day", 62 }, { "days", "Weekdays", 64 }, { "after", "Cooldown", 62 },
    { "visit", "Every visit", 66 }, { "once", "Once", 42 } }, function(key) set("every", key) end, nil, EVERY_NOTES)
  when.every:SetPoint("TOPLEFT", 12, -26)

  when.days = CreateFrame("Frame", nil, card)
  when.days:SetPoint("TOPLEFT", 12, -54)
  when.days:SetSize(320, 50)
  when.dayButtons = {}
  for day, name in ipairs(Text.DAYS) do
    local b = CreateFrame("Button", nil, when.days)
    b:SetSize(40, 22)
    b:SetPoint("TOPLEFT", (day - 1) * 43, 0)
    b.fill = Style.Fill(b, C.button)
    b.setBorder = Style.Border(b, C.line)
    Style.Highlight(b, 0.12)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(name)
    b:SetScript("OnClick", function() edit(function(r) ns.App.ToggleDay(r, day) end) end)
    when.dayButtons[day] = b
  end
  when.keep = Style.Switch(when.days, "Stay due until done", function(on) set("keep", on) end)
  when.keep:SetPoint("TOPLEFT", 0, -30)
  Widgets.Tooltip(when.keep, "Stay due until done",
    "On: a day you missed stays due until you did it. Off: it is gone when the day is over.")

  when.after = CreateFrame("Frame", nil, card)
  when.after:SetPoint("TOPLEFT", 12, -51)
  when.after:SetSize(321, 62)
  when.kind = Widgets.Segments(when.after, { { "profession", "Profession cooldown", 134 }, { "own", "Own timer", 84 } }, chooseKind, nil, {
    profession = "The game's own cooldown, such as Transmute, Mooncloth or the Salt Shaker. Using it ticks the Reminder off.",
    own = "A number of hours after you did it, for anything you like.",
  })
  when.kind:SetPoint("TOPLEFT", 0, 0)
  when.which = CreateFrame("Frame", nil, when.after)
  when.which:SetPoint("TOPLEFT", 0, -25)
  when.which:SetSize(321, 22)
  local which = Style.Text(when.which, "GameFontHighlightSmall", C.text)
  which:SetPoint("TOPLEFT", 0, -5)
  which:SetText("Which")
  when.timer = Style.Button(when.which, "", 261, 22, function(self)
    Editor.Commit() -- a name being typed counts as the player's
    local r, items = reminder(), {}
    for _, key in ipairs(ns.App.Timers(r)) do
      items[#items + 1] = { text = Text.Timer(key), active = key == r.timer, onClick = function() chooseTimer(key) end }
    end
    menu:Open(self, items, self:GetWidth())
  end)
  when.timer:SetPoint("TOPLEFT", 60, 0)
  Widgets.Tooltip(when.timer, "Which cooldown", "Lists what your characters have; each has to log in once. "
    .. "Is one missing, open its profession window there. Any: Transmute, Mooncloth and Salt Shaker. "
    .. "A character that is gone: Forget cooldowns in the Settings.")
  when.next = Style.Text(when.after, "GameFontDisableSmall", C.dim)
  when.next:SetPoint("TOPLEFT", 0, -50)
  when.next:SetWidth(WHEN_W - 24)
  when.next:SetJustifyH("LEFT")
  when.next:SetWordWrap(false)
  when.count = CreateFrame("Frame", nil, when.after)
  when.count:SetPoint("TOPLEFT", 0, -25)
  when.count:SetSize(320, 22)
  local label = Style.Text(when.count, "GameFontHighlightSmall", C.text)
  label:SetPoint("TOPLEFT", 0, -5)
  label:SetText("Due again")
  when.hours = Widgets.EditBox(when.count, 44, 22, "GameFontHighlightSmall", 3, "", function(text)
    -- Not a number: Refresh puts the old hours back.
    set("hours", text)
  end)
  when.hours:SetPoint("LEFT", label, "RIGHT", 8, 0)
  if when.hours.SetNumeric then when.hours:SetNumeric(true) end
  boxes[#boxes + 1] = when.hours
  when.tail = Style.Text(when.count, "GameFontHighlightSmall", C.text)
  when.tail:SetPoint("LEFT", when.hours, "RIGHT", 8, 0)

  when.note = Style.Text(card, "GameFontDisableSmall", C.dim)
  when.note:SetPoint("TOPLEFT", 12, -58)
  when.note:SetWidth(WHEN_W - 24)
  when.note:SetJustifyH("LEFT")
end

local function refreshWhen(r)
  when.every:Paint(r.every)
  when.days:SetShown(r.every == "days")
  when.after:SetShown(r.every == "after")
  local onTimer = ns.Due.OnTimer(r)
  when.kind:Paint(onTimer and "profession" or "own")
  when.which:SetShown(onTimer)
  if onTimer then when.timer.label:SetText(Text.Timer(r.timer))
  else when.next:SetText("For anything you do every so often.") end -- else RefreshState
  when.tail:SetText(r.done == "hand" and "hours after I click Done" or "hours after it was done")
  when.count:SetShown(not onTimer)
  local plain = r.every ~= "days" and r.every ~= "after"
  when.note:SetShown(plain)
  if plain then when.note:SetText(EVERY_NOTES[r.every]) end
  local chosen = {}
  for _, day in ipairs(r.days) do chosen[day] = true end
  for day, b in ipairs(when.dayButtons) do
    local on = chosen[day]
    local fill, line, text = on and C.picked or C.button, on and C.accent or C.line, on and C.text or C.dim
    b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
    b.setBorder(line[1], line[2], line[3], 1)
    b.label:SetTextColor(text[1], text[2], text[3])
  end
  when.keep:SetOn(r.keep)
  when.hours:SetValue(tostring(r.hours))
end

-- Done -------------------------------------------------------------------------------

local function buildDone()
  local card = Widgets.Card(area, "Done")
  done.card = card
  done.how = Style.Button(card, "", 200, 22, function(self)
    local items = {}
    for _, key in ipairs(Book.DONE) do
      items[#items + 1] = { text = Text.DONE[key], active = reminder().done == key, onClick = function() set("done", key) end }
    end
    menu:Open(self, items, self:GetWidth())
  end)
  done.how:SetPoint("TOPLEFT", 12, -26)
  done.how:SetPoint("TOPRIGHT", -12, -26)
  Widgets.Tooltip(done.how, "What ticks it off",
    "A click on Done always does. The others tick it off by themselves, wherever you do it. A scan needs Auctionator.")
  done.using = Style.Text(card, "GameFontHighlightSmall", C.text) -- instead, for a profession cooldown
  done.using:SetPoint("TOPLEFT", 12, -31)
  done.using:SetText("Using the cooldown")
  local label = Style.Text(card, "GameFontHighlightSmall", C.text)
  label:SetPoint("TOPLEFT", 12, -58)
  label:SetText("Counts for")
  done.scope = Widgets.Segments(card, { { "account", "Account", 58 }, { "character", "Character", 66 } },
    function(key) set("scope", key) end, nil, {
      account = "Done once is done for all your characters. A profession cooldown: those of all your characters.",
      character = "Each character has to do it. To be reminded on some characters only, use the Character Condition. "
        .. "A profession cooldown: only the one of the character you play.",
    })
  done.scope:SetPoint("TOPRIGHT", -12, -53)
  done.why = Style.Text(card, "GameFontDisableSmall", C.dim)
  done.why:SetPoint("TOPLEFT", 12, -81)
  done.why:SetPoint("TOPRIGHT", -88, -81)
  done.why:SetJustifyH("LEFT")
  done.mark = Style.Button(card, "Mark done", 70, 20, function(self)
    local r = reminder()
    if self.undo then ns.App.Undo(r) else ns.App.MarkDone(r) end
  end)
  done.mark:SetPoint("TOPRIGHT", -12, -82)
end

-- Conditions -----------------------------------------------------------------------------

local STATE_COLORS = { ignore = C.ignored, isnot = C.negated }

-- What a Condition set to Ignore held, until the next reload: Is / Is not
-- bring it back, so a misclick loses nothing.
local ignored = {} -- [id .. block] = the Condition

local function setState(block, state)
  local r = reminder()
  local fresh = Book.State(r, block) == "ignore" and state ~= "ignore"
  if block == "Place" then
    if state == "ignore" then picker.CloseZonePicker() end
  end
  edit(function()
    local memo = r.id .. block
    if state == "ignore" then ignored[memo] = r.conditions[block]
    elseif fresh and ignored[memo] then r.conditions[block] = ignored[memo] end
    Book.SetState(r, block, state)
  end)
  if block == "Place" and fresh and #r.conditions.Place.values == 0 then
    icons:Hide()
    picker.OpenZonePicker(r.id)
  end
end

local function buildRow(block, i)
  local row = CreateFrame("Frame", nil, cond.card)
  row:SetPoint("TOPLEFT", 12, -24 - (i - 1) * ROW_H)
  row:SetHeight(ROW_H)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 0, 0)
  row.name:SetText(Text.BLOCK[block])
  row.state = Widgets.Segments(row, { { "ignore", "Ignore", 46 }, { "is", "Is", 26 }, { "isnot", "Is not", 46 } },
    function(state) setState(block, state) end, STATE_COLORS)
  row.state:SetPoint("LEFT", SEG_X, 0)
  row.items = {} -- the values, laid out left to right
  if block == "Place" then
    row.zones = Style.Button(row, "Zones...", 66, 21, function()
      icons:Hide()
      if picker.IsZonePickerShown() then picker.CloseZonePicker() else picker.OpenZonePicker(reminder().id) end
    end)
    row.zones.label:SetTextColor(C.accentSoft[1], C.accentSoft[2], C.accentSoft[3])
  elseif block == "Time" then
    row.from = Widgets.Stepper(row, 88, function(by) edit(function(r) Book.Shift(r, "from", by) end) end)
    row.from:SetPoint("LEFT", VALUES_X, 0)
    row.to = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.to:SetPoint("LEFT", row.from, "RIGHT", 8, 0)
    row.to:SetText("to")
    row.till = Widgets.Stepper(row, 88, function(by) edit(function(r) Book.Shift(r, "to", by) end) end)
    row.till:SetPoint("LEFT", row.to, "RIGHT", 8, 0)
  end
  row.more = Style.Text(row, "GameFontHighlightSmall", C.dim)
  rows[block] = row
end

-- A Place in the row: a click takes it out.
local function placeChip(row)
  local b = Style.Button(row, "", 40, 21, function(self)
    edit(function(r) Book.Toggle(r, "Place", self.value) end)
  end)
  b.label:SetWordWrap(false)
  b:SetScript("OnEnter", function(self)
    local lines = OmnyForever.Places.EntryDetail(self.value)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(lines[1], 1, 1, 1)
    GameTooltip:AddLine(lines[2], 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine("Click to remove", C.accentSoft[1], C.accentSoft[2], C.accentSoft[3])
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function option(row, block)
  local b
  b = Style.ConditionOption(row, function() edit(function(r) Book.Toggle(r, block, b.value) end) end)
  return b
end

-- The values a row offers: { value, label, on }.
local function valuesOf(block, c)
  local list, chosen = {}, {}
  for _, v in ipairs(c.values) do chosen[v] = true end
  if block == "Place" then
    for _, v in ipairs(c.values) do list[#list + 1] = { v, ns.PlaceLabel(v) .. "  x", true } end
    return list
  end
  local choices = block == "Instance" and Book.INSTANCES or block == "Group" and Book.GROUPS or ns.App.Characters()
  local offered = {}
  for _, v in ipairs(choices) do
    offered[v] = true
    list[#list + 1] = { v, v, chosen[v] or false }
  end
  for _, v in ipairs(c.values) do if not offered[v] then list[#list + 1] = { v, v, true } end end
  return list
end

local function refreshRow(r, block)
  local row, c = rows[block], r.conditions[block]
  row.state:Paint(Book.State(r, block))
  -- Red: nothing chosen yet, so it never holds (the card's note says so).
  row.empty = c ~= nil and block ~= "Time" and #c.values == 0
  local color = row.empty and C.bad or c and C.text or C.dim
  row.name:SetTextColor(color[1], color[2], color[3])
  if block == "Time" then
    row.from:SetShown(c ~= nil); row.to:SetShown(c ~= nil); row.till:SetShown(c ~= nil)
    if c then
      row.from.label:SetText(Text.Hour(c.from))
      row.till.label:SetText(Text.Hour(c.to))
    end
    row.more:Hide()
    return
  end
  local values = c and valuesOf(block, c) or {}
  local x, room = VALUES_X, row:GetWidth()
  -- Room kept free for "+n more" and the Zones... button.
  if block == "Place" then room = room - 74 end
  local shown = 0
  for i, v in ipairs(values) do
    local b = row.items[i]
    if not b then
      b = block == "Place" and placeChip(row) or option(row, block)
      row.items[i] = b
    end
    b.value = v[1]
    b.label:SetWidth(0)
    b.label:SetText(v[2])
    local textW = Widgets.TextWidth(b.label, v[2])
    local w = textW + (block == "Place" and 14 or 33)
    if block == "Place" and w > 170 then
      w = 170
      b.label:SetWidth(w - 14)
    end
    if shown == i - 1 and x + w <= room - (i < #values and 52 or 0) then
      b:SetSize(w, 21)
      b:ClearAllPoints()
      b:SetPoint("LEFT", row, "LEFT", x, 0)
      if block ~= "Place" then Style.PaintOption(b, v[3]) end
      b:Show()
      x = x + w + 4
      shown = i
    else
      b:Hide()
    end
  end
  for i = #values + 1, #row.items do row.items[i]:Hide() end
  row.more:SetShown(shown < #values)
  if shown < #values then
    row.more:SetText("+" .. (#values - shown) .. " more")
    row.more:ClearAllPoints()
    row.more:SetPoint("LEFT", row, "LEFT", x + 2, 0)
    x = x + 50
  end
  if row.zones then
    row.zones:SetShown(c ~= nil)
    row.zones:ClearAllPoints()
    row.zones:SetPoint("LEFT", row, "LEFT", x, 0)
  end
end

local NOTE = "all of them must hold; of several values one is enough"
local function refreshNote()
  local empty = {}
  for _, block in ipairs(ns.Due.BLOCKS) do
    if rows[block].empty then empty[#empty + 1] = Text.BLOCK[block] end
  end
  local color = #empty > 0 and C.bad or C.dim
  cond.card.note:SetText(#empty > 0 and table.concat(empty, ", ") .. ": pick at least one, or it never comes up" or NOTE)
  cond.card.note:SetTextColor(color[1], color[2], color[3])
end

local function buildConditions()
  cond.card = Widgets.Card(area, "Conditions", NOTE)
  for i, block in ipairs(ns.Due.BLOCKS) do buildRow(block, i) end
end

-- Show ---------------------------------------------------------------------------------

local function buildShow()
  local card = Widgets.Card(area, "Show")
  show.card = card
  show.show = Widgets.Segments(card, { { "note", "Note", 44 }, { "toast", "Toast", 46 }, { "banner", "Banner", 52 },
    { "list", "List only", 60 } }, function(key) set("show", key) end, nil, {
    note = "A small window with Done and Later. Stays until you answer.",
    toast = "A strip at the edge of the screen for 10 seconds.",
    banner = "Big text near the top for 6 seconds. You can click through it.",
    list = "Only a line on the To do here list.",
  })
  show.show:SetPoint("TOPLEFT", 12, -26)
  show.sound = Widgets.Segments(card, { { "off", "No sound", 62 }, { "soft", "Soft", 40 }, { "alarm", "Alarm", 48 } },
    function(key)
      set("sound", key)
      ns.Game.Sound(key)
    end, { alarm = C.alarm }, { alarm = "The raid warning sound, and red instead of blue." })
  show.sound:SetPoint("LEFT", show.show, "RIGHT", 12, 0)
  show.text = Widgets.EditBox(card, 300, 22, "GameFontHighlightSmall", Book.TEXT_MAX, "Text below the name (optional)",
    function(text) set("text", text) end)
  show.text:SetPoint("TOPLEFT", 12, -53)
  show.text:SetPoint("TOPRIGHT", -12, -53)
  boxes[#boxes + 1] = show.text
end

-- All of it ------------------------------------------------------------------------------

function Editor.Build(parent, tabPage)
  area, page = parent, tabPage
  menu = Style.Menu(page)
  buildHead()
  icons = ns.NewIconPicker(page, head.icon, function(name) set("icon", name) end)
  buildWhen()
  ask = newAsk(when.timer)
  buildDone()
  buildConditions()
  buildShow()
  when.card:SetPoint("TOPLEFT", PAD, -WHEN_Y)
  when.card:SetSize(WHEN_W, WHEN_H)
  done.card:SetPoint("TOPLEFT", when.card, "TOPRIGHT", 8, 0)
  cond.card:SetPoint("TOPLEFT", PAD, -COND_Y)
  show.card:SetPoint("TOPLEFT", PAD, -SHOW_Y)

  picker = OmnyForever.NewZonePicker(Style, {
    frameName = "OmnyDingDongZonePicker",
    title = function(id) local r = ns.App.Get(id); return r and r.name or "" end,
    world = ns.Game.Where,
    condition = function(id) local r = ns.App.Get(id); return r and r.conditions.Place end,
    toggle = function(id, entry) Book.Toggle(ns.App.Get(id), "Place", entry) end,
    add = function(id, entry) return Book.Toggle(ns.App.Get(id), "Place", entry, true) end,
    edited = function() ns.App.Edited() end,
  })
  picker.BuildZonePicker(page)
  -- For tests/smoke.lua.
  Editor.head, Editor.when, Editor.done, Editor.rows, Editor.show, Editor.menu = head, when, done, rows, show, menu
  Editor.icons, Editor.picker, Editor.note, Editor.ask = icons, picker, cond.card.note, ask
  Editor.Resize(width)
end

function Editor.Resize(w)
  width = w
  local inner = w - 2 * PAD
  head.sentence:SetSize(inner, 26)
  head.name:SetWidth(math.min(360, inner - 42 - 70 - 60 - 70 - 30))
  done.card:SetSize(inner - WHEN_W - 8, WHEN_H)
  cond.card:SetSize(inner, COND_H)
  show.card:SetSize(inner, SHOW_H)
  for _, row in pairs(rows) do row:SetWidth(inner - 24) end
end

function Editor.RefreshState()
  local r = reminder()
  if not r then return end
  local word, why, state = ns.App.Why(r)
  done.why:SetText(why)
  if ns.Due.OnTimer(r) then when.next:SetText(ns.App.Next(r)) end
  done.mark.undo = word == "Done"
  done.mark.label:SetText(done.mark.undo and "Undo" or "Mark done")
  done.mark:SetShown(not ns.Due.OnTimer(r) and state ~= "off" and (state ~= "done" or done.mark.undo))
end

function Editor.Refresh()
  local r = reminder()
  if not r then
    picker.CloseZonePicker()
    icons:Hide()
    ask:Hide()
    return
  end
  head.texture.icon:SetTexture(ns.IconPath(r.icon))
  head.name:SetValue(r.name)
  head.on:SetOn(r.on)
  head.sentence:SetText(Text.Sentence(r))
  refreshWhen(r)
  done.how.label:SetText(Text.DONE[r.done])
  done.how:SetShown(not ns.Due.OnTimer(r))
  done.using:SetShown(ns.Due.OnTimer(r))
  done.scope:Paint(r.scope)
  for _, block in ipairs(ns.Due.BLOCKS) do refreshRow(r, block) end
  refreshNote()
  show.show:Paint(r.show)
  show.sound:Paint(r.sound)
  show.text:SetValue(r.text)
  picker.RefreshZonePicker()
  if ask:IsShown() and (ask.id ~= r.id or not ns.Due.OnTimer(r)) then ask:Hide() end
  Editor.RefreshState()
end

function Editor.Rename()
  if not (area and reminder()) then return end
  head.name:SetFocus()
  head.name:HighlightText()
end

function Editor.Commit()
  if not area then return end
  for _, box in ipairs(boxes) do if box.focused then box:ClearFocus() end end
  menu:Close()
  icons:Hide()
  ask:Hide()
  picker.CloseZonePicker()
  calmDelete()
end
