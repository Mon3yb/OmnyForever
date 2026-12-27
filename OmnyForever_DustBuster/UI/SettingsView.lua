-- DustBuster: the sub-tab Settings, in four cards: the auction (length and
-- Caution), the tooltip, the Own Rates and the account's Enchanters.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local View = {}
ns.SettingsView = View

local PAD, TOP, GAP, IN = 16, 48, 12, 14
local CARD_H, MAX_W = 136, 480
local ENCHANTER_ROWS = 4

local frame, useOwn, bars, sample, enchantersEmpty, enchantersMore
local cards, choices, enchanterRows, notes = {}, {}, {}, {}

local function card(i, title, note)
  local f = CreateFrame("Frame", nil, frame)
  Style.Fill(f, C.panel)
  Style.Border(f, C.line)
  local head = Style.Text(f, "GameFontNormal", ns.Style.VERDICT.disenchant)
  head:SetPoint("TOPLEFT", IN, -12)
  head:SetText(title)
  if note then
    local n = Style.Text(f, "GameFontDisableSmall", C.dim)
    n:SetPoint("BOTTOMLEFT", IN, 11)
    n:SetJustifyH("LEFT")
    n:SetText(note)
    notes[#notes + 1] = n
  end
  cards[i] = f
  return f
end

local function label(f, y, what)
  local t = Style.Text(f, "GameFontHighlightSmall")
  t:SetPoint("TOPLEFT", IN, y - 5)
  t:SetText(what)
end

-- A label and its buttons ({ value, text, width }) at the right to pick setting `key`.
local function choice(f, y, what, key, options)
  label(f, y, what)
  local buttons, x = {}, -IN
  for i = #options, 1, -1 do
    local o = options[i]
    local b = Style.ViewButton(f, o[2], o[3], 20)
    b:SetPoint("TOPRIGHT", x, y)
    b:SetScript("OnClick", function() ns.App.Set(key, o[1]) end)
    buttons[o[1]] = b
    x = x - o[3] - 4
  end
  choices[#choices + 1] = { key = key, buttons = buttons }
end

function View.Refresh()
  if not frame or not frame:IsShown() then return end
  local s = ns.App.Settings()
  useOwn:SetOn(s.useOwn)
  bars:SetOn(s.bars)
  sample:SetText(tostring(s.sampleSize))
  for _, c in ipairs(choices) do
    for value, b in pairs(c.buttons) do b:SetActive(s[c.key] == value) end
  end
  local list = ns.App.Enchanters()
  for i, row in ipairs(enchanterRows) do
    row.name:SetText(list[i] and list[i].name or "")
    row.skill:SetText(list[i] and tostring(list[i].skill) or "")
  end
  enchantersEmpty:SetShown(#list == 0)
  enchantersMore:SetText(#list > ENCHANTER_ROWS and ("+" .. (#list - ENCHANTER_ROWS) .. " more") or "")
end

function View.Resize(w)
  local cw = math.min(MAX_W, math.floor((w - 2 * PAD - GAP) / 2))
  for i, f in ipairs(cards) do
    f:SetSize(cw, CARD_H)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", PAD + ((i - 1) % 2) * (cw + GAP), -TOP - math.floor((i - 1) / 2) * (CARD_H + GAP))
  end
  for _, n in ipairs(notes) do n:SetWidth(cw - 2 * IN) end
  View.Refresh()
end

function View.Build(parent)
  frame = parent
  local auction = card(1, "Auction", "Auction wins only if it earns more by at least the deposit (High: twice), which is lost if unsold.")
  choice(auction, -36, "Length", "hours", { { 2, "2 h", 50 }, { 8, "8 h", 50 }, { 24, "24 h", 50 } })
  choice(auction, -62, "Caution", "caution", { { "off", "Off", 50 }, { "normal", "Normal", 56 }, { "high", "High", 50 } })

  local tooltip = card(2, "Tooltip", "Verdicts are in every item tooltip and as Badges in the bags. Hold Shift for what they are based on.")
  choice(tooltip, -36, "Show Disenchant", "showDisenchant", { { "possible", "When possible", 92 }, { "always", "Always", 58 } })
  bars = Style.Switch(tooltip, "Bars in the tooltip", function(on) ns.App.Set("bars", on) end)
  bars:SetPoint("TOPLEFT", IN, -66)

  local rates = card(3, "Own Rates", "From this many of your own Disenchants of a kind on, what they gave replaces the Default Table. Shift: steps of 25.")
  useOwn = Style.Switch(rates, "Use own rates", function(on) ns.App.Set("useOwn", on) end)
  useOwn:SetPoint("TOPLEFT", IN, -38)
  label(rates, -62, "Sample Size")
  local function step(sign)
    local by = (IsShiftKeyDown and IsShiftKeyDown()) and 25 or 5
    ns.App.Set("sampleSize", ns.App.Settings().sampleSize + sign * by)
  end
  local plus = Style.Button(rates, "+", 22, 20, function() step(1) end)
  plus:SetPoint("TOPRIGHT", -IN, -62)
  local minus = Style.Button(rates, "-", 22, 20, function() step(-1) end)
  minus:SetPoint("TOPRIGHT", -IN - 62, -62)
  sample = Style.Text(rates, "GameFontHighlight")
  sample:SetPoint("CENTER", plus, "CENTER", -31, 0)

  local enchanters = card(4, "Enchanters")
  for i = 1, ENCHANTER_ROWS do
    local y = -36 - (i - 1) * 18
    local name = Style.Text(enchanters, "GameFontHighlightSmall")
    name:SetPoint("TOPLEFT", IN, y)
    local skill = Style.Text(enchanters, "GameFontHighlightSmall", C.dim)
    skill:SetPoint("TOPRIGHT", -IN, y)
    enchanterRows[i] = { name = name, skill = skill }
  end
  enchantersEmpty = Style.Text(enchanters, "GameFontHighlightSmall", C.dim)
  enchantersEmpty:SetPoint("TOPLEFT", IN, -36)
  enchantersEmpty:SetText("None yet: log in your Enchanter once.")
  local seen = Style.Text(enchanters, "GameFontDisableSmall", C.dim)
  seen:SetPoint("BOTTOMLEFT", IN, 11)
  seen:SetText("Seen at each character's login and skill-up.")
  enchantersMore = Style.Text(enchanters, "GameFontDisableSmall", C.dim)
  enchantersMore:SetPoint("BOTTOMRIGHT", -IN, 11)
end
