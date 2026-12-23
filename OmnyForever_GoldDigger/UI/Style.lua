-- GoldDigger: the Omny Forever Core's flat dark Style in GoldDigger's lime
-- (#B8E04A, the colour of its TOC Title bracket), with the colours of the
-- split bar's parts: money gold (#FFD100), vendor-valued items silver-grey
-- (#C7C7CF), auction-valued items Omny ice blue (#8CD3F5). No green, so they
-- do not clash with the coin letters or the Ledger's gain.
local _, ns = ...

local Style = OmnyForever.NewStyle({
  accent = { 0.722, 0.878, 0.29 },
  money = { 1, 0.82, 0 },
  vendor = { 0.78, 0.78, 0.812 },
  auction = { 0.549, 0.827, 0.961 },
  disenchanted = { 0.769, 0.588, 0.957 }, -- an item disenchanted (Used up), in Enchanting's purple (#C496F4)
  onAccent = { 0.067, 0.086, 0.039 }, -- dark text on an accent-filled button (#11160A)
  away = { 1, 0.596, 0.2 }, -- a Session whose character is flagged Away (#FF9833)
  full = { 0.949, 0.373, 0.361 }, -- no Free Slot left, in LockedOut's red (#F25F5C)
  evenRow = { 0.078, 0.094, 0.125, 0.97 }, -- a list's even rows, a little lighter than bg (#141820)
  openRow = { 0.110, 0.137, 0.086, 0.97 }, -- the opened row, the chosen cell, tinted to the accent (#1C2316)
})
ns.Style = Style
local C = Style.COLOR

-- The font template `preferred` when the client has it, else `fallback`: a
-- font string made from a template the client lacks has no font, and
-- setting its text errors.
function Style.Font(preferred, fallback)
  return _G[preferred] and preferred or fallback
end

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

-- A text of `row` in one line, `width` wide: from x at the left, or (`justify`
-- "RIGHT") ending at x from the row's left; `y` down from its top.
function Style.PlaceText(row, text, justify, x, y, width)
  text:ClearAllPoints()
  if justify == "LEFT" then text:SetPoint("TOPLEFT", x, y) else text:SetPoint("TOPRIGHT", row, "TOPLEFT", x, y) end
  text:SetWidth(width)
end

function Style.RowText(row, color, justify, x, y, width)
  local text = Style.Text(row, "GameFontHighlightSmall", color)
  Style.PlaceText(row, text, justify, x, y, width)
  text:SetJustifyH(justify)
  text:SetWordWrap(false)
  return text
end

-- A small box with a 1 px border and a text in it (the Best tag, an item's
-- price source); box.text, box.border(r, g, b) recolours the border.
function Style.TagBox(parent, width, height)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(width, height)
  box.border = Style.Border(box, C.line)
  box.text = Style.Text(box, "GameFontHighlightSmall", C.text)
  box.text:SetPoint("CENTER", 0, 0)
  return box
end

-- The price source tags: text, width, text colour and border colour.
local SOURCE_TAGS = {
  auction = { text = "AH", width = 24, color = C.auction, border = { 0.173, 0.29, 0.353 } },
  vendor = { text = "Vendor", width = 44, color = C.vendor, border = { 0.267, 0.275, 0.302 } },
  none = { text = "?", width = 18, color = C.faint, border = C.line },
  -- Used up (Session.USED): no price source, worth 0 in the Haul.
  disenchanted = { text = "DE", width = 24, color = C.disenchanted, border = { 0.302, 0.208, 0.388 } },
  opened = { text = "Opened", width = 44, color = C.dim, border = C.line },
}

-- The tag of a price source ("AH", "Vendor", "?"), 14 px high: a TagBox with
-- tag:SetSource("auction" | "vendor" | "disenchanted" | "opened" (Used up) |
-- nil: not valued yet).
function Style.SourceTag(parent)
  local box = Style.TagBox(parent, SOURCE_TAGS.auction.width, 14)
  function box:SetSource(source)
    local tag = SOURCE_TAGS[source] or SOURCE_TAGS.none
    self:SetWidth(tag.width)
    self.text:SetText(tag.text)
    self.text:SetTextColor(tag.color[1], tag.color[2], tag.color[3])
    self.border(tag.border[1], tag.border[2], tag.border[3])
  end
  return box
end
