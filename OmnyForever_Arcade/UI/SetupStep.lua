-- Arcade: "Set up the game", the options before a game (Challenge, Solo, and the host of a
-- Game night): every option of it (Core/Setup.lua) with its few choices, the last ones chosen
-- already, so a second click plays as the last time. Nothing of it can be changed later.
--   local step = SetupStep.New(parent)
--   step:Resize(w, h, columns (1), rowH), step:Refresh(rows)
--       rows: { { name, hint, tip (on hover), choices = { { label, chosen, pick() (nil: only to read) } } } }
--   SetupStep.Rows(key, changed, set, dummy)   the rows of a game's options; changed() after every choice, nil: only
--       to read, with the values of set. dummy: also what is set for the Training Dummy (Setup.DUMMY), below them
local _, ns = ...

local Style, Setup = ns.Style, ns.Setup
local C = Style.COLOR
local floor, min = math.floor, math.min

local SetupStep = {}
SetupStep.__index = SetupStep
ns.SetupStep = SetupStep

local ROWS, CHOICES = 8, 4 -- the most a game has
local ROW_H, BUTTON_H, COLUMN_GAP = 47, 24, 16
SetupStep.HEIGHT = 5 * ROW_H -- the games for one or two have no more

function SetupStep.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = frame, rows = {} }, SetupStep)
  for i = 1, ROWS do
    local row = CreateFrame("Frame", nil, frame)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.name:SetPoint("TOPLEFT", 0, -1)
    row.hint = Style.Text(row, "GameFontHighlightSmall", C.faint)
    row.hint:SetPoint("TOPRIGHT", 0, -1)
    row.choices = {}
    for n = 1, CHOICES do
      local b = CreateFrame("Button", nil, row)
      b.fill = Style.Fill(b, C.button)
      b.border = Style.Border(b, C.line)
      Style.Highlight(b)
      b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
      b.label:SetPoint("CENTER")
      b:SetScript("OnClick", function(button) if button.pick then button.pick() end end)
      b:SetScript("OnEnter", function(button)
        if not row.tip then return end
        GameTooltip:SetOwner(button, "ANCHOR_TOP")
        GameTooltip:AddLine(row.name:GetText(), 1, 1, 1)
        GameTooltip:AddLine(row.tip, C.text[1], C.text[2], C.text[3], true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      row.choices[n] = b
    end
    row:Hide()
    self.rows[i] = row
  end
  return self
end

function SetupStep:Resize(w, h, columns, rowH)
  columns, rowH = columns or 1, rowH or ROW_H
  self.columns, self.rowH, self.usualH = columns, rowH, rowH
  self.frame:SetSize(w, h)
  self.w = floor((w - (columns - 1) * COLUMN_GAP) / columns)
  self.h = h
  self:_place()
end

function SetupStep:_place()
  for i, row in ipairs(self.rows) do
    row:SetSize(self.w, self.rowH)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", (i - 1) % self.columns * (self.w + COLUMN_GAP), -floor((i - 1) / self.columns) * self.rowH)
  end
end

local function paint(b, on)
  local edge, text = on and C.accent or C.line, on and C.text or C.dim
  b.chosen = on
  b.border(edge[1], edge[2], edge[3], 1)
  b.fill:SetVertexColor(on and 0.21 or C.button[1], on and 0.16 or C.button[2], on and 0.32 or C.button[3], 1)
  b.label:SetTextColor(text[1], text[2], text[3])
end

function SetupStep:Refresh(rows)
  -- More rows than there is room for at the usual height: lower ones.
  local rowH = min(self.usualH, floor(self.h / math.ceil(#rows / self.columns)))
  if rowH ~= self.rowH then
    self.rowH = rowH
    self:_place()
  end
  local buttonH = min(BUTTON_H, rowH - 16)
  for i, row in ipairs(self.rows) do
    local def = rows[i]
    row:SetShown(def ~= nil)
    if def then
      row.tip = def.tip
      row.name:SetText(def.name)
      row.hint:SetText(def.hint or "")
      local each = floor((self.w - 4 * (#def.choices - 1)) / #def.choices)
      for n, b in ipairs(row.choices) do
        local choice = def.choices[n]
        b:SetShown(choice ~= nil)
        if choice then
          b:SetSize(each, buttonH)
          b:ClearAllPoints()
          b:SetPoint("TOPLEFT", (n - 1) * (each + 4), buttonH < BUTTON_H and -13 or -16)
          b.label:SetText(choice.label)
          b.pick = choice.pick
          b:EnableMouse(choice.pick ~= nil or def.tip ~= nil)
          paint(b, choice.chosen)
        end
      end
    end
  end
end

function SetupStep.Rows(key, changed, set, dummy)
  local rows, options = {}, {}
  set = not changed and set or Setup.Chosen(key)
  for _, o in ipairs(Setup.OPTIONS[key]) do options[#options + 1] = o end
  if dummy and changed and Setup.DUMMY[key] then
    for _, o in ipairs(Setup.DUMMY[key]) do options[#options + 1] = o end
    for field, value in pairs(Setup.Dummy(key)) do set[field] = value end
  end
  for i, o in ipairs(options) do
    local row = { name = o.name, hint = set[o.field] ~= o.usual and "usually " .. o.label(o.usual, set) or nil, tip = o.tip, choices = {} }
    for n, value in ipairs(o.values) do
      row.choices[n] = { label = o.label(value, set), chosen = set[o.field] == value, pick = changed and function()
        Setup.Choose(key, o.field, value)
        ns.App.Sound("pick")
        changed()
      end or nil }
    end
    rows[i] = row
  end
  return rows
end
