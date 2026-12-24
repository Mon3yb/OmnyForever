-- Arcade: "Set up the game", the step between the click on the big button of the Play view and
-- the game: every option of it (Core/Setup.lua) with its few choices, the last ones chosen
-- already, so a second click plays as the last time. Nothing of it can be changed later.
--   local step = SetupStep.New(parent)
--   step:Resize(w, h), step:Refresh(rows)
--       rows: { { name, hint, choices = { { label, chosen, pick() } } } }
--   SetupStep.Rows(key, changed)   the rows of a game's options; changed() after every choice
local _, ns = ...

local Style, Setup = ns.Style, ns.Setup
local C = Style.COLOR
local floor = math.floor

local SetupStep = {}
SetupStep.__index = SetupStep
ns.SetupStep = SetupStep

local ROWS, CHOICES = 5, 3 -- the most a game has
local ROW_H, BUTTON_H = 47, 24
SetupStep.HEIGHT = ROWS * ROW_H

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
      row.choices[n] = b
    end
    row:Hide()
    self.rows[i] = row
  end
  return self
end

function SetupStep:Resize(w, h)
  self.w = w
  self.frame:SetSize(w, h)
  for _, row in ipairs(self.rows) do row:SetSize(w, ROW_H) end
end

local function paint(b, on)
  local edge, text = on and C.accent or C.line, on and C.text or C.dim
  b.chosen = on
  b.border(edge[1], edge[2], edge[3], 1)
  b.fill:SetVertexColor(on and 0.21 or C.button[1], on and 0.16 or C.button[2], on and 0.32 or C.button[3], 1)
  b.label:SetTextColor(text[1], text[2], text[3])
end

function SetupStep:Refresh(rows)
  for i, row in ipairs(self.rows) do
    local def = rows[i]
    row:SetShown(def ~= nil)
    if def then
      row.name:SetText(def.name)
      row.hint:SetText(def.hint or "")
      local each = floor((self.w - 4 * (#def.choices - 1)) / #def.choices)
      for n, b in ipairs(row.choices) do
        local choice = def.choices[n]
        b:SetShown(choice ~= nil)
        if choice then
          b:SetSize(each, BUTTON_H)
          b:ClearAllPoints()
          b:SetPoint("TOPLEFT", (n - 1) * (each + 4), -16)
          b.label:SetText(choice.label)
          b.pick = choice.pick
          paint(b, choice.chosen)
        end
      end
    end
  end
end

function SetupStep.Rows(key, changed)
  local rows, set = {}, Setup.Chosen(key)
  for i, o in ipairs(Setup.OPTIONS[key]) do
    local row = { name = o.name, hint = set[o.field] ~= o.usual and "usually " .. o.label(o.usual) or nil, choices = {} }
    for n, value in ipairs(o.values) do
      row.choices[n] = { label = o.label(value), chosen = set[o.field] == value, pick = function()
        Setup.Choose(key, o.field, value)
        ns.App.Sound("pick")
        changed()
      end }
    end
    rows[i] = row
  end
  return rows
end
