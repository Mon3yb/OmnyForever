-- GoldDigger: the Omny Forever Core's flat dark Style in GoldDigger's lime
-- (#B8E04A, the colour of its TOC Title bracket), with the colours of the
-- split bar's parts, far enough apart to tell in a thin bar: money gold
-- (#CFA01A), vendor-valued items copper (#B8593A), auction-valued items
-- blue (#4A90D9).
local _, ns = ...

local Style = OmnyForever.NewStyle({
  accent = { 0.722, 0.878, 0.29 },
  money = { 0.812, 0.627, 0.102 },
  vendor = { 0.722, 0.349, 0.227 },
  auction = { 0.29, 0.565, 0.851 },
  gold = { 0.878, 0.698, 0.235 }, -- the gold's line in the chart (#E0B23C)
  stock = { 0.604, 0.655, 0.706 }, -- the Stock's hatching (#9AA7B4)
  gain = { 0.45, 0.85, 0.5 },
  loss = { 0.95, 0.45, 0.45 },
  group = { 0.373, 0.659, 0.8 }, -- farmed in a group (#5FA8CC)
  onAccent = { 0.067, 0.086, 0.039 }, -- dark text on an accent-filled button (#11160A)
  away = { 1, 0.596, 0.2 }, -- a Session whose character is flagged Away (#FF9833)
  full = { 0.949, 0.373, 0.361 }, -- no Free Slot left, in LockedOut's red (#F25F5C)
  openRow = { 0.110, 0.137, 0.086, 0.97 }, -- the opened row, the chosen cell, tinted to the accent (#1C2316)
})
ns.Style = Style
local C = Style.COLOR

-- Colours a button's label: dark on an accent (or Away) fill, else `color`
-- (nil: the text colour). The font's black shadow would smear dark text.
function Style.LabelOn(label, filled, color)
  local c = filled and C.onAccent or color or C.text
  label:SetTextColor(c[1], c[2], c[3])
  label:SetShadowOffset(filled and 0 or 1, filled and 0 or -1)
end

-- A button filled with the accent, its label dark: the one thing to click
-- (the tab's Start Session). Otherwise as Style.Button.
function Style.PrimaryButton(parent, label, width, height, onClick)
  local b = Style.Button(parent, label, width, height, onClick)
  Style.Fill(b, C.accent, "ARTWORK") -- over the button's own fill and border
  local wash = Style.Rect(b, { 1, 1, 1, 0.18 }, "HIGHLIGHT") -- the accent wash would not show on accent
  wash:SetAllPoints()
  Style.LabelOn(b.label, true)
  return b
end

-- Colours a text.
function Style.Paint(text, color)
  text:SetTextColor(color[1], color[2], color[3])
end

-- An amount of copper with its coins in colour: Style.Short(364099) is
-- "36g 40s", Style.Money every coin of it, Style.Coarse one figure.
function Style.Money(copper) return Style.Coins(ns.Format.Money(copper)) end
function Style.Short(copper) return Style.Coins(ns.Format.Short(copper)) end
function Style.Coarse(copper) return Style.Coins(ns.Format.Coarse(copper)) end

-- "+12g 37s" in green, "-1g" in red, dim for none.
local function hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
local GAIN, LOSS, DIM = hex(C.gain), hex(C.loss), hex(C.dim)
function Style.Change(copper)
  local text = ns.Format.ShortChange(copper)
  return (text == "0c" and DIM or copper < 0 and LOSS or GAIN) .. text .. "|r"
end

-- `text` in the colour `c` within another text.
function Style.Tinted(c, text) return hex(c) .. text .. "|r" end

-- A text in the client's font at `size` px (the client's templates end at about 20).
function Style.Sized(parent, size, color, flags)
  local text = Style.Text(parent, "GameFontHighlight", color)
  local font = text:GetFont()
  if type(font) == "string" then text:SetFont(font, size, flags or "") end
  return text
end

-- One line of text at x, y (px right and down from the parent's top left)
-- with `width`; `justify` "RIGHT": it ends at x.
function Style.Line(parent, template, color, x, y, width, justify)
  local text = type(template) == "number" and Style.Sized(parent, template, color) or Style.Text(parent, template, color)
  text:SetWordWrap(false)
  Style.Place(text, x, y, width, justify)
  return text
end

function Style.Place(text, x, y, width, justify)
  text:ClearAllPoints()
  text:SetPoint(justify == "RIGHT" and "TOPRIGHT" or "TOPLEFT", text:GetParent(), "TOPLEFT", x, -y)
  text:SetJustifyH(justify or "LEFT")
  if width then text:SetWidth(width) end
end

-- A box with a border on the page's darker ground.
function Style.Card(parent)
  local card = CreateFrame("Frame", nil, parent)
  Style.Fill(card, C.panel)
  card.border = Style.Border(card, C.line)
  return card
end

-- The mouse over `frame` shows a tooltip: `fill(frame)` gives its title and
-- lines (nil: none), or an item link as { link = ... }.
function Style.Tip(frame, fill)
  frame:EnableMouse(true)
  frame:SetScript("OnEnter", function(self)
    local title, lines = fill(self)
    if type(title) == "table" then ns.Game.ShowItemTooltip(self, title.link, title.lines)
    elseif title then ns.Game.ShowTextTooltip(self, title, lines or {}) end
  end)
  frame:SetScript("OnLeave", ns.Game.HideTooltip)
end

-- A button that is a row, a tile or a figure: no text of its own, a wash
-- under the mouse, a fill and a border that show it is chosen (b:SetChosen).
function Style.Area(parent, onClick, bordered)
  local b = CreateFrame("Button", nil, parent)
  b.fill = Style.Fill(b, C.openRow)
  if bordered then b.border = Style.Border(b, C.line) end
  Style.Highlight(b, 0.08)
  function b:SetChosen(on)
    self.chosen = on == true
    self.fill:SetShown(self.chosen)
    if self.border then
      local c = on and C.accent or C.line
      self.border(c[1], c[2], c[3], 1)
    end
  end
  b:SetChosen(false)
  b:SetScript("OnClick", onClick)
  return b
end

-- "< 10 min >" as - value +, `width` px for the value; onStep(-1 or 1).
function Style.Stepper(parent, width, onStep)
  local set = CreateFrame("Frame", nil, parent)
  set:SetSize(width + 40, 20)
  set.less = Style.Button(set, "-", 20, 20, function() onStep(-1) end)
  set.less:SetPoint("LEFT")
  set.more = Style.Button(set, "+", 20, 20, function() onStep(1) end)
  set.more:SetPoint("RIGHT")
  set.value = Style.Text(set, "GameFontHighlightSmall", C.text)
  set.value:SetPoint("CENTER")
  return set
end

-- An item's icon in a border of its quality's colour, how many in its
-- corner; slot:SetItem{ id, link, count }. The mouse over it shows the
-- item's tooltip.
function Style.ItemIcon(parent, size)
  local slot = Style.Icon(parent, size)
  slot.edge = Style.Border(slot, C.line, "OVERLAY")
  slot.count = Style.Sized(slot, 11, C.text, "OUTLINE")
  slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
  Style.Tip(slot, function(self) return self.link and { link = self.link, lines = self.lines } or nil end)
  function slot:SetItem(item)
    self.link, self.lines = item.link, item.lines
    self.icon:SetTexture(ns.Game.ItemIcon(item.id))
    local r, g, b = ns.Format.LinkColor(item.link)
    if r and not g then
      local q = Style.QUALITY[r] or Style.QUALITY[1]
      r, g, b = q[1], q[2], q[3]
    end
    self.edge(r or C.line[1], g or C.line[2], b or C.line[3], 1)
    self.count:SetText(item.count > 1 and tostring(item.count) or "")
  end
  return slot
end
