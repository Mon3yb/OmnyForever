-- DingDong: the small controls its Module Tab is made of.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Widgets = {}
ns.Widgets = Widgets

function Widgets.Tooltip(owner, title, note)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(title, 1, 1, 1)
    if note then GameTooltip:AddLine(note, 0.7, 0.7, 0.7, true) end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- A FontString's width for its text (a rough guess where the client gives none).
function Widgets.TextWidth(fs, text)
  local w = fs:GetStringWidth()
  if type(w) ~= "number" or w <= 0 then w = #(text or "") * 6 end
  return math.ceil(w)
end

-- A panel with a heading and an optional dim note after it.
function Widgets.Card(parent, title, note)
  local card = CreateFrame("Frame", nil, parent)
  Style.Fill(card, C.panel)
  Style.Border(card, C.line)
  local head = Style.Text(card, "GameFontNormalSmall", C.accent)
  head:SetPoint("TOPLEFT", 12, -7)
  head:SetText(title)
  if note then
    local fs = Style.Text(card, "GameFontDisableSmall", C.dim)
    fs:SetPoint("LEFT", head, "RIGHT", 8, 0)
    fs:SetText(note)
    card.note = fs
  end
  return card
end

-- Choices side by side: defs = { { key, label, width }, ... }; onChange(key).
-- seg:Paint(key) marks one; colors = { [key] = fill } for another fill than
-- the accent; notes = { [key] = tooltip text }.
function Widgets.Segments(parent, defs, onChange, colors, notes)
  local seg = CreateFrame("Frame", nil, parent)
  Style.Fill(seg, C.line)
  seg.buttons = {}
  local x = 1
  for _, def in ipairs(defs) do
    local key, label, w = def[1], def[2], def[3]
    local b = CreateFrame("Button", nil, seg)
    b:SetSize(w, 20)
    b:SetPoint("TOPLEFT", x, -1)
    b.fill = Style.Fill(b, C.bg)
    Style.Highlight(b, 0.12)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnClick", function() onChange(key) end)
    if notes and notes[key] then Widgets.Tooltip(b, label, notes[key]) end
    seg.buttons[key] = b
    x = x + w + 1
  end
  seg:SetSize(x, 22)
  function seg.Paint(_, chosen)
    for key, b in pairs(seg.buttons) do
      local fill, text = C.bg, C.dim
      if key == chosen then
        fill = colors and colors[key] or C.accent
        text = fill == C.accent and C.onAccent or C.text
      end
      b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
      b.label:SetTextColor(text[1], text[2], text[3])
    end
  end
  return seg
end

-- A line of text to type in. Enter, or leaving it, hands the text to
-- onCommit(text); Escape puts the old text back. box:SetValue(text) shows a
-- value, but never over what is being typed. box.onChange() runs on every letter.
function Widgets.EditBox(parent, w, h, font, max, placeholder, onCommit)
  local b = CreateFrame("EditBox", nil, parent)
  b:SetSize(w, h)
  b:SetAutoFocus(false)
  b:SetFontObject(font)
  b:SetTextInsets(6, 6, 0, 0)
  b:SetMaxLetters(max)
  Style.Fill(b, C.input)
  local border = Style.Border(b, C.line)
  local hint = Style.Text(b, "GameFontDisableSmall", C.faint)
  hint:SetPoint("LEFT", 7, 0)
  hint:SetText(placeholder or "")
  b.value = ""
  local cancel = false
  function b.SetValue(self, text)
    self.value = text
    if self.focused then return end
    self:SetText(text)
    if self.SetCursorPosition then self:SetCursorPosition(0) end
    hint:SetShown(text == "")
  end
  b:SetScript("OnTextChanged", function(self)
    hint:SetShown((self:GetText() or "") == "")
    if self.onChange then self.onChange() end
  end)
  b:SetScript("OnEditFocusGained", function(self)
    self.focused, cancel = true, false
    border(C.accent[1], C.accent[2], C.accent[3])
  end)
  b:SetScript("OnEditFocusLost", function(self)
    self.focused = false
    border(C.line[1], C.line[2], C.line[3])
    if cancel or self:GetText() == self.value then self:SetValue(self.value) else onCommit(self:GetText()) end
  end)
  b:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  b:SetScript("OnEscapePressed", function(self)
    cancel = true
    self:ClearFocus()
  end)
  return b
end

-- "- 18:00 +": onStep(-1 | 1) on a click or the mouse wheel; stepper.label is
-- the text between.
function Widgets.Stepper(parent, w, onStep)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, 22)
  Style.Fill(f, C.bg)
  local minus = Style.Button(f, "-", 20, 22, function() onStep(-1) end)
  minus:SetPoint("LEFT")
  local plus = Style.Button(f, "+", 20, 22, function() onStep(1) end)
  plus:SetPoint("RIGHT")
  f.minus, f.plus = minus, plus
  f.label = Style.Text(f, "GameFontHighlightSmall", C.text)
  f.label:SetPoint("CENTER")
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, delta) onStep(delta > 0 and 1 or -1) end)
  return f
end
