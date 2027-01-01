-- The Conditions editor BetaCarrot and SnackBar share: one row per Building
-- Block with its name, Ignore / Is / Is not and its values (options to tick;
-- for Place chips and "Zones..."). A row is as high as its values need, Place
-- comes last, and what does not fit scrolls.
--
-- OmnyForever.NewConditionsEditor(Style, source) -> editor
--   source.model                   the Module's Conditions (SharedConditions.New)
--   source.valueName(value)        a value's text (default: SharedConditions.VALUE_NAME)
--   source.options(block)          the values on offer of a block without fixed `options` (not Place)
--   source.entry(value)            a Place value as a Place entry (default: the value)
--   source.setState(block, state)  "ignore" | "is" | "isnot"
--   source.toggle(block, value)    ticks a value or takes it away
--   source.edited()                after an edit: save, evaluate, refresh
--   source.openPlaces() / source.closePlaces()   the zone picker
-- editor.Build(parent), once; editor.view is then its frame, for the Module to
--   place. editor.Resize(width, height), then editor.Refresh(key, conditions): what
--   it shows (`key`: whose Conditions they are, unique).
-- A misclick on Ignore loses nothing: the values come back with Is / Is not
-- (until the next reload).
local Shared = OmnyForever.SharedConditions
local Places = OmnyForever.Places

local ROW_H = 37       -- a row with one line of values: BetaCarrot's eight fit the smallest page
local LINE_H = 24      -- each more
local TOP = 8          -- above a row's name, buttons and values
local BAR_W = 12       -- kept free on the right for the scroll bar
local STEP = 30        -- px per notch of the wheel
local NARROW = 590     -- below this width the names get less room

function OmnyForever.NewConditionsEditor(Style, source)
  local C = Style.COLOR
  local model = source.model
  local editor = { rows = {} }
  local rows = editor.rows
  local clip, content, bar
  local width, height, valuesX = 0, 0, 0
  local offset, total = 0, 0
  local key, current -- whose Conditions are shown, and they
  local ignored = {} -- ["<key>/<block>"] = values

  local function valueName(value)
    return source.valueName and source.valueName(value) or Shared.VALUE_NAME[value] or value
  end

  -- A FontString's width for its text (a rough guess where the client gives none).
  local function textWidth(fs, text)
    local w = fs:GetStringWidth()
    if type(w) ~= "number" or w <= 0 then w = #(text or "") * 6 end
    return math.ceil(w)
  end

  local function tooltip(owner, lines)
    owner:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      for i, line in ipairs(type(lines) == "function" and lines(self) or lines) do
        if i == 1 then GameTooltip:AddLine(line) else GameTooltip:AddLine(line, 1, 1, 1, true) end
      end
      GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  local function room() return width - BAR_W - valuesX end

  -- Lays `items` (each with .w) out from left to right, wrapping; returns the lines used.
  local function flow(row, items)
    local x, line, most = 0, 1, room()
    for _, item in ipairs(items) do
      if x > 0 and x + item.w > most then x, line = 0, line + 1 end
      item:ClearAllPoints()
      local down = item == row.warn and 5 or 0 -- level with the text in the buttons beside it
      item:SetPoint("TOPLEFT", row.values, "TOPLEFT", x, -(line - 1) * LINE_H - down)
      x = x + item.w + 4
    end
    return line
  end

  local function setState(block, state)
    local before, memo = current[block], key .. "/" .. block
    if state == "ignore" and before then ignored[memo] = before.values end
    local restored = not before and state ~= "ignore" and ignored[memo] or {}
    source.setState(block, state)
    for _, value in ipairs(restored) do source.toggle(block, value) end
    if block == "Place" then
      -- A new, empty Place Condition opens the picker at once; Ignore closes it.
      if state == "ignore" then source.closePlaces()
      elseif not before and #restored == 0 then source.openPlaces() end
    end
    source.edited()
  end

  local function toggle(block, value)
    source.toggle(block, value)
    source.edited()
  end

  -- Values ----------------------------------------------------------------------------

  local function option(row, i)
    local b = row.options[i]
    if not b then
      b = Style.ConditionOption(row.values, function(self) toggle(row.block, self.value) end)
      b.label:SetWordWrap(false)
      b.label:SetJustifyH("LEFT")
      row.options[i] = b
    end
    return b
  end

  local function showOptions(row, values, on)
    local offered = model.BLOCK[row.block].options or source.options(row.block)
    local items = {}
    for i, value in ipairs(offered) do
      local b, name = option(row, i), valueName(value)
      local ticked = false
      for _, v in ipairs(values) do if v == value then ticked = true end end
      b.value = value
      b.label:SetWidth(0)
      b.label:SetText(name)
      b.w = math.min(33 + textWidth(b.label, name), room()) -- a long name is cut
      b.label:SetWidth(b.w - 30)
      b:SetWidth(b.w)
      Style.PaintOption(b, ticked)
      b:SetEnabled(on)
      b:Show()
      items[#items + 1] = b
    end
    for i = #offered + 1, #row.options do row.options[i]:Hide() end
    return items
  end

  local function chip(row, i)
    local c = row.chips[i]
    if c then return c end
    c = CreateFrame("Button", nil, row.values)
    c:SetHeight(20)
    Style.Fill(c, C.chip)
    Style.Border(c, C.line)
    c.label = Style.Text(c, "GameFontHighlightSmall", C.text)
    c.label:SetPoint("LEFT", 7, 0)
    c.label:SetJustifyH("LEFT")
    c.label:SetWordWrap(false)
    c.tag = Style.Text(c, "GameFontDisableSmall", C.faint)
    c.tag:SetPoint("LEFT", c.label, "RIGHT", 5, 0)
    c.remove = CreateFrame("Button", nil, c)
    c.remove:SetSize(16, 18)
    c.remove:SetPoint("RIGHT", -1, 0)
    Style.Highlight(c.remove, 0.2)
    c.remove.label = Style.Text(c.remove, "GameFontHighlightSmall", C.faint)
    c.remove.label:SetPoint("CENTER")
    c.remove.label:SetText("x")
    c.remove:SetScript("OnClick", function() toggle("Place", c.value) end)
    tooltip(c.remove, { "Remove", "Takes this Place out of the Condition." })
    tooltip(c, function(self) return Places.EntryDetail(self.entry) end)
    row.chips[i] = c
    return c
  end

  local function showPlaces(row, values, on)
    local items = {}
    for i, value in ipairs(values) do
      local c = chip(row, i)
      c.value, c.entry = value, source.entry and source.entry(value) or value
      local label, tag = Places.EntryLabel(c.entry), Places.EntryTag(c.entry)
      c.label:SetWidth(0)
      c.label:SetText(label)
      c.tag:SetText(tag or "")
      c.tag:SetShown(tag ~= nil)
      local tagW = tag and (5 + textWidth(c.tag, tag)) or 0
      local labelW = math.min(textWidth(c.label, label), room() - 7 - tagW - 21) -- a long typed name is cut
      c.label:SetWidth(labelW)
      c.w = 7 + labelW + tagW + 4 + 17
      c:SetWidth(c.w)
      c:Show()
      items[#items + 1] = c
    end
    for i = #values + 1, #row.chips do row.chips[i]:Hide() end
    local text = #values > 0 and "Zones..." or "+ Choose zones..."
    row.zones.label:SetText(text)
    row.zones.w = textWidth(row.zones.label, text) + 18
    row.zones:SetWidth(row.zones.w)
    row.zones:SetEnabled(on)
    items[#items + 1] = row.zones
    return items
  end

  -- Rows ------------------------------------------------------------------------------

  local function createRow(block)
    local def = model.BLOCK[block]
    local row = CreateFrame("Frame", nil, content)
    row.block = block
    local rule = Style.Rect(row, C.line, "BORDER")
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
    rule:SetHeight(1)
    -- The name and its line, with the whole story in a tooltip.
    row.head = CreateFrame("Frame", nil, row)
    row.head:SetPoint("TOPLEFT")
    row.head:EnableMouse(true)
    tooltip(row.head, { def.name, def.note })
    row.name = Style.Text(row.head, "GameFontHighlight", C.text)
    row.name:SetPoint("TOPLEFT", 0, -6)
    row.name:SetText(def.name)
    row.desc = Style.Text(row.head, "GameFontDisableSmall", C.faint)
    row.desc:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
    row.desc:SetText(def.desc)
    Style.ConditionSegments(row, 0, function(state) setState(block, state) end)
    row.values = CreateFrame("Frame", nil, row)
    if model.HAS_VALUES[block] then
      row.warn = Style.Text(row.values, "GameFontHighlightSmall", C.bad)
    end
    if block == "Place" then
      row.chips = {}
      row.zones = Style.Button(row.values, "Zones...", 64, 20, function() source.openPlaces() end)
      row.zones.label:SetTextColor(C.accentSoft[1], C.accentSoft[2], C.accentSoft[3])
      Style.Border(row.zones, C.changed, "OVERLAY")
    elseif model.HAS_VALUES[block] then
      row.options = {}
    end
    rows[block] = row
  end

  local function scroll(to)
    offset = math.max(0, math.min(to, total - height))
    clip:SetVerticalScroll(offset)
    bar:SetView(offset, height, total, height)
  end

  function editor.Build(parent)
    local view = CreateFrame("Frame", nil, parent)
    editor.view = view
    clip = CreateFrame("ScrollFrame", nil, view)
    clip:SetAllPoints()
    content = CreateFrame("Frame", nil, clip)
    content:SetPoint("TOPLEFT")
    clip:SetScrollChild(content)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, delta) scroll(offset - delta * STEP) end)
    bar = Style.ScrollBar(view, 4, 100, scroll)
    bar:SetPoint("TOPRIGHT")
    for _, block in ipairs(model.BLOCKS) do createRow(block) end
  end

  -- The room it has; Refresh lays the rows out in it.
  function editor.Resize(w, h)
    width, height = w, h
    editor.layout = { width = w, height = h, total = total } -- for the tests
    editor.view:SetSize(w, h)
    local nameW = w < NARROW and 106 or 150
    valuesX = nameW + 10 + 132
    for _, row in pairs(rows) do
      row.head:SetSize(nameW, ROW_H - 2)
      row.segmentFrame:ClearAllPoints()
      row.segmentFrame:SetPoint("TOPLEFT", nameW + 10, -TOP)
      row.values:ClearAllPoints()
      row.values:SetPoint("TOPLEFT", valuesX, -TOP)
    end
  end

  function editor.Refresh(newKey, conditions)
    if newKey ~= key then offset = 0 end
    key, current = newKey, conditions
    total = 0
    for _, block in ipairs(model.BLOCKS) do
      local row, condition = rows[block], conditions[block]
      local on = condition ~= nil
      local values = on and condition.values or {}
      row.state = not on and "ignore" or condition.negated and "isnot" or "is"
      Style.PaintSegments(row, row.state)
      local lines = 1
      row.empty = on and model.HAS_VALUES[block] and #values == 0 or false
      if model.HAS_VALUES[block] then
        local items = block == "Place" and showPlaces(row, values, on) or showOptions(row, values, on)
        local nothing = #items == 0 -- no equipment sets to choose from
        row.warn:SetShown(row.empty or nothing)
        if row.empty or nothing then
          local text = nothing and "None to choose from yet" or block == "Place" and "none yet" or "Pick at least one"
          row.warn:SetText(text)
          row.warn.w = textWidth(row.warn, text)
          items[#items + 1] = row.warn
        end
        lines = flow(row, items)
      end
      row.values:SetAlpha(on and 1 or 0.3)
      local color = row.empty and C.bad or on and C.text or C.dim
      row.name:SetTextColor(color[1], color[2], color[3])
      local rowH = ROW_H + (lines - 1) * LINE_H
      row.values:SetSize(room(), rowH - TOP)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, -total)
      row:SetSize(width - BAR_W, rowH)
      total = total + rowH
    end
    content:SetSize(width - BAR_W, total)
    editor.layout.total = total
    scroll(offset)
  end

  function editor.scrolled() return offset end -- for the tests

  return editor
end
