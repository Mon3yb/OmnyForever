-- DustBuster: its Module Tab in the Omny Forever Hub. Left: the character's
-- skill and whether Auctionator's prices are there, the Gain of the
-- Session, today and in total, and below either the newest Disenchants or
-- the Buckets with Own Rates. Right: the account's Enchanters and the
-- settings (the Verdict's and the tooltip's, the Own Rates'). Also its
-- section in the Minimap Button tooltip.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Money = ns.Money

local Tab = {}
ns.Tab = Tab

local PAD = 16
local RIGHT_W = 260 -- the Enchanters column
local ENCHANTER_ROWS = 4
local CARD_W, CARD_H, CARD_GAP = 150, 58, 10
local LIST_TOP, ROW_H, ROWS = 170, 22, 12
local VERDICT_TOP = PAD + 44 + ENCHANTER_ROWS * 20 + 28
local SETTINGS_TOP = VERDICT_TOP + 164
local page, status, enchantersEmpty, enchantersMore, listEmpty, listMore, newestButton, listHint, ratesButton
local useOwnSwitch, sampleText, barsSwitch
-- The rows of choices: { key, buttons = { [value] = button } }.
local choiceRows = {}
local enchanterRows, cards, rows = {}, {}, {}
-- What the list shows: "newest" (the newest Disenchants) or "rates" (the Buckets with Own Rates).
local view = "newest"

local function gainColor(gain)
  if gain > 0 then return 0.45, 0.9, 0.45 end
  if gain < 0 then return 1, 0.45, 0.4 end
  return 0.8, 0.8, 0.8
end

-- "14 disenchants".
local function countText(n)
  return n .. (n == 1 and " disenchant" or " disenchants")
end

-- "+1g 20s (14 disenchants)".
local function gainText(t)
  return Money.Signed(t.gain) .. " (" .. countText(t.count) .. ")"
end

-- The Minimap Button tooltip section: today's Gain.
function Tab.Tooltip(tooltip)
  local today = ns.App.Totals().today
  local r, g, b = gainColor(today.gain)
  tooltip:AddLine("Today " .. gainText(today), r, g, b)
end

local function refreshEnchanters()
  local list = ns.App.Enchanters()
  for i, row in ipairs(enchanterRows) do
    local e = list[i]
    row.name:SetText(e and e.name or "")
    row.skill:SetText(e and tostring(e.skill) or "")
  end
  enchantersEmpty:SetShown(#list == 0)
  enchantersMore:SetText(#list > ENCHANTER_ROWS and ("+" .. (#list - ENCHANTER_ROWS) .. " more (/dust debug lists all)") or "")
end

-- "3x Vision Dust, Lesser Nether Essence" of a Disenchant's Materials.
local function materialsText(d)
  local parts = {}
  for _, m in ipairs(d.materials or {}) do
    local name = ns.Table.MaterialName(m.id) or ("item " .. tostring(m.id))
    parts[#parts + 1] = (m.count and m.count > 1 and (m.count .. "x ") or "") .. name
  end
  return table.concat(parts, ", ")
end

-- "Vision Dust 74% (avg 3.4), Lesser Nether Essence 21%" of a Bucket's Own Rates.
local function sharesText(own)
  local parts = {}
  for _, m in ipairs(own.materials) do
    local name = ns.Table.MaterialName(m.id) or ("item " .. tostring(m.id))
    local avg = m.avg and m.avg ~= 1 and string.format(" (avg %.1f)", m.avg) or ""
    parts[#parts + 1] = string.format("%s %d%%%s", name, math.floor(m.chance * 100 + 0.5), avg)
  end
  return table.concat(parts, ", ")
end

local function refreshNewest()
  local newest = ns.App.Newest(ROWS)
  for i, row in ipairs(rows) do
    local d = newest[i]
    row.item:SetText(d and (d.link or ("item " .. tostring(d.itemID))) or "")
    row.mats:SetText(d and (materialsText(d) .. (d.unpriced and "  (no price for some: counted as 0)" or "")) or "")
    row.gain:SetText(d and Money.Signed(d.gain) or "")
    if d then row.gain:SetTextColor(gainColor(d.gain)) end
  end
  listEmpty:SetText("No Disenchants yet. Hover an item to see its Verdict; /dust <item link> prints it.")
  listEmpty:SetShown(#newest == 0)
  listMore:SetText("")
end

local function refreshRates()
  local settings = ns.App.Settings()
  local buckets = ns.Rates.Buckets(ns.App.RateIndex())
  for i, row in ipairs(rows) do
    local b = i <= ROWS and buckets[i] or nil
    row.item:SetText(b and ns.Table.BucketName(b.key) or "")
    local warning = ""
    if b and #b.surprising > 0 then
      local names = {}
      for j, id in ipairs(b.surprising) do names[j] = ns.Table.MaterialName(id) or ("item " .. id) end
      warning = "|cffff8040table may be wrong (" .. table.concat(names, ", ") .. ")|r  "
    end
    row.mats:SetText(b and (warning .. sharesText(b)) or "")
    local used = b and settings.useOwn and b.n >= settings.sampleSize
    row.gain:SetText(b and ("n=" .. b.n .. (used and ", used" or "")) or "")
    if b then
      local c = used and C.accent or C.dim
      row.gain:SetTextColor(c[1], c[2], c[3])
    end
  end
  listEmpty:SetText("No Disenchants yet: Own Rates come from your own Disenchants.")
  listEmpty:SetShown(#buckets == 0)
  listMore:SetText(#buckets > ROWS and ("+" .. (#buckets - ROWS) .. " more Buckets") or "")
end

local function refreshGain()
  local t = ns.App.Totals()
  for key, card in pairs(cards) do
    local v = t[key]
    card.value:SetText(Money.Signed(v.gain))
    card.value:SetTextColor(gainColor(v.gain))
    card.count:SetText(countText(v.count))
  end
  newestButton:SetActive(view == "newest")
  ratesButton:SetActive(view == "rates")
  if view == "rates" then
    listHint:SetText("each Material's share of your Disenchants per Bucket; used from the Sample Size on")
    refreshRates()
  else
    listHint:SetText("Gain: the Materials at auction house prices minus the 5% cut, minus the vendor price")
    refreshNewest()
  end
end

local function refreshSettings()
  local s = ns.App.Settings()
  useOwnSwitch:SetOn(s.useOwn)
  sampleText:SetText(tostring(s.sampleSize))
  barsSwitch:SetOn(s.bars)
  for _, row in ipairs(choiceRows) do
    for value, button in pairs(row.buttons) do button:SetActive(s[row.key] == value) end
  end
end

-- Shows the skill, the prices, the Gain and the Enchanters as they are now.
function Tab.Refresh()
  if not status then return end
  local skill = ns.App.skill
  status:SetText((skill and ("Enchanting " .. skill) or "This character cannot disenchant")
    .. "  ·  " .. (ns.Auction.Available() and "Auctionator prices" or "Auctionator missing: no prices"))
  refreshEnchanters()
  refreshGain()
  refreshSettings()
end

-- A label and its buttons ({ value, text, width }) to pick setting `key`, at y.
local function choice(label, y, key, options)
  local x = -PAD - RIGHT_W
  local text = Style.Text(page, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", page, "TOPRIGHT", x, y - 4)
  text:SetText(label)
  local buttons, at = {}, x + 88
  for _, o in ipairs(options) do
    local b = Style.ViewButton(page, o[2], o[3], 20)
    b:SetPoint("TOPLEFT", page, "TOPRIGHT", at, y)
    b:SetScript("OnClick", function() ns.App.Set(key, o[1]) end)
    buttons[o[1]] = b
    at = at + o[3] + 4
  end
  choiceRows[#choiceRows + 1] = { key = key, buttons = buttons }
end

local function buildVerdictSettings()
  local x = -PAD - RIGHT_W
  local head = Style.Text(page, "GameFontNormal", C.accent)
  head:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -VERDICT_TOP)
  head:SetText("Verdict and tooltip")
  choice("Auction length", -VERDICT_TOP - 22, "hours", { { 2, "2 h", 50 }, { 8, "8 h", 50 }, { 24, "24 h", 50 } })
  choice("Auction caution", -VERDICT_TOP - 46, "caution",
    { { "off", "Off", 50 }, { "normal", "Normal", 50 }, { "high", "High", 50 } })
  choice("Disenchant", -VERDICT_TOP - 70, "showDisenchant",
    { { "possible", "When possible", 92 }, { "always", "Always", 58 } })
  barsSwitch = Style.Switch(page, "Bars in the tooltip", function(on) ns.App.Set("bars", on) end)
  barsSwitch:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -VERDICT_TOP - 98)
  local note = Style.Text(page, "GameFontDisableSmall", C.dim)
  note:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -VERDICT_TOP - 122)
  note:SetWidth(RIGHT_W)
  note:SetJustifyH("LEFT")
  note:SetText("Auction wins only if it earns more by at least the deposit (High: twice), which is lost if unsold.")
end

local function buildSettings()
  local x = -PAD - RIGHT_W
  local head = Style.Text(page, "GameFontNormal", C.accent)
  head:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -SETTINGS_TOP)
  head:SetText("Own Rates")
  useOwnSwitch = Style.Switch(page, "Use own rates", function(on) ns.App.Set("useOwn", on) end)
  useOwnSwitch:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -SETTINGS_TOP - 24)
  local label = Style.Text(page, "GameFontHighlightSmall", C.dim)
  label:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -SETTINGS_TOP - 54)
  label:SetText("Sample Size")
  -- Steps of 5, of 25 with Shift.
  local function step(sign)
    local size = (IsShiftKeyDown and IsShiftKeyDown()) and 25 or 5
    ns.App.Set("sampleSize", ns.App.Settings().sampleSize + sign * size)
  end
  local minus = Style.Button(page, "-", 22, 18, function() step(-1) end)
  minus:SetPoint("TOPLEFT", page, "TOPRIGHT", x + 90, -SETTINGS_TOP - 51)
  sampleText = Style.Text(page, "GameFontHighlight")
  sampleText:SetPoint("LEFT", minus, "RIGHT", 10, 0)
  local plus = Style.Button(page, "+", 22, 18, function() step(1) end)
  plus:SetPoint("LEFT", minus, "RIGHT", 44, 0)
  local note = Style.Text(page, "GameFontDisableSmall", C.dim)
  note:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -SETTINGS_TOP - 78)
  note:SetWidth(RIGHT_W)
  note:SetJustifyH("LEFT")
  note:SetText("A Bucket with at least this many of your Disenchants uses its Own Rates instead of the Default Table. "
    .. "Shift-click: steps of 25.")
end

local function buildEnchanters()
  local head = Style.Text(page, "GameFontNormal", C.accent)
  head:SetPoint("TOPLEFT", page, "TOPRIGHT", -PAD - RIGHT_W, -PAD - 2)
  head:SetText("Enchanters")
  local note = Style.Text(page, "GameFontDisableSmall", C.dim)
  note:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -4)
  note:SetText("Seen at each character's login and skill-up.")
  for i = 1, ENCHANTER_ROWS do
    local y = -PAD - 44 - (i - 1) * 20
    local name = Style.Text(page, "GameFontHighlight")
    name:SetPoint("TOPLEFT", page, "TOPRIGHT", -PAD - RIGHT_W, y)
    name:SetWidth(RIGHT_W - 50)
    name:SetJustifyH("LEFT")
    local skill = Style.Text(page, "GameFontHighlight", C.dim)
    skill:SetPoint("TOPRIGHT", page, "TOPRIGHT", -PAD, y)
    enchanterRows[i] = { name = name, skill = skill }
  end
  enchantersEmpty = Style.Text(page, "GameFontDisable", C.dim)
  enchantersEmpty:SetPoint("TOPLEFT", page, "TOPRIGHT", -PAD - RIGHT_W, -PAD - 44)
  enchantersEmpty:SetText("None yet: log in your Enchanter once.")
  enchantersMore = Style.Text(page, "GameFontDisableSmall", C.dim)
  enchantersMore:SetPoint("TOPLEFT", page, "TOPRIGHT", -PAD - RIGHT_W, -PAD - 44 - ENCHANTER_ROWS * 20)
end

local function createGainRow(i, width)
  local y = -LIST_TOP - (i - 1) * ROW_H
  local item = Style.Text(page, "GameFontHighlight")
  item:SetPoint("TOPLEFT", PAD + 4, y)
  item:SetWidth(200)
  item:SetWordWrap(false)
  item:SetJustifyH("LEFT")
  local mats = Style.Text(page, "GameFontHighlightSmall", C.dim)
  mats:SetPoint("TOPLEFT", PAD + 210, y - 1)
  mats:SetWidth(width - 300)
  mats:SetWordWrap(false)
  mats:SetJustifyH("LEFT")
  local gain = Style.Text(page, "GameFontHighlight")
  gain:SetPoint("TOPRIGHT", page, "TOPLEFT", PAD + width, y)
  rows[i] = { item = item, mats = mats, gain = gain }
end

local function buildGain(width)
  for i, card in ipairs({ { "session", "Session" }, { "today", "Today" }, { "total", "Total" } }) do
    local f = CreateFrame("Frame", nil, page)
    f:SetSize(CARD_W, CARD_H)
    f:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + (i - 1) * (CARD_W + CARD_GAP), -PAD - 52)
    Style.Fill(f, C.panel or C.bg)
    Style.Border(f, C.line)
    local label = Style.Text(f, "GameFontDisableSmall", C.dim)
    label:SetPoint("TOPLEFT", 10, -8)
    label:SetText(card[2])
    local value = Style.Text(f, "GameFontHighlightLarge")
    value:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
    local count = Style.Text(f, "GameFontDisableSmall", C.dim)
    count:SetPoint("TOPLEFT", value, "BOTTOMLEFT", 0, -2)
    cards[card[1]] = { frame = f, index = i, value = value, count = count }
  end
  newestButton = Style.ViewButton(page, "Newest Disenchants", 132, 22)
  newestButton:SetPoint("TOPLEFT", PAD, -LIST_TOP + 28)
  newestButton:SetScript("OnClick", function() view = "newest"; Tab.Refresh() end)
  ratesButton = Style.ViewButton(page, "Own Rates", 84, 22)
  ratesButton:SetPoint("LEFT", newestButton, "RIGHT", 4, 0)
  ratesButton:SetScript("OnClick", function() view = "rates"; Tab.Refresh() end)
  listHint = Style.Text(page, "GameFontDisableSmall", C.dim)
  listHint:SetPoint("LEFT", ratesButton, "RIGHT", 10, 0)
  listHint:SetWidth(width - 234)
  listHint:SetJustifyH("LEFT")
  for i = 1, ROWS do
    createGainRow(i, width)
  end
  listEmpty = Style.Text(page, "GameFontDisable", C.dim)
  listEmpty:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP)
  listMore = Style.Text(page, "GameFontDisableSmall", C.dim)
  listMore:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP - ROWS * ROW_H)
end

function Tab.Build(parent)
  page = parent
  local width = OmnyForever.PAGE_W - 3 * PAD - RIGHT_W
  local title = Style.Text(page, "GameFontHighlightLarge")
  title:SetPoint("TOPLEFT", PAD + 4, -PAD)
  title:SetText("Disenchant, vendor or auction house?")
  status = Style.Text(page, "GameFontHighlight", C.dim)
  status:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  status:SetWidth(width)
  status:SetJustifyH("LEFT")
  local usage = Style.Text(page, "GameFontDisableSmall", C.dim)
  usage:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -4)
  usage:SetText("Verdicts in every item tooltip and as Badges in the bags. Hold Shift for what they are based on.")
  buildGain(width)
  buildEnchanters()
  buildVerdictSettings()
  buildSettings()
  page.OmnyResize = function(w, h)
    width = w - 3 * PAD - RIGHT_W
    status:SetWidth(width)
    listHint:SetWidth(width - 234)
    local cardWidth = math.floor((width - 2 * CARD_GAP) / 3)
    for _, card in pairs(cards) do
      card.frame:SetSize(cardWidth, CARD_H)
      card.frame:ClearAllPoints()
      card.frame:SetPoint("TOPLEFT", PAD + (card.index - 1) * (cardWidth + CARD_GAP), -PAD - 52)
    end
    local fit = math.floor((h - LIST_TOP - 46) / ROW_H)
    for i = #rows + 1, fit do createGainRow(i, width) end
    for i, row in ipairs(rows) do
      row.mats:SetWidth(width - 300)
      row.gain:ClearAllPoints()
      row.gain:SetPoint("TOPRIGHT", page, "TOPLEFT", PAD + width, -LIST_TOP - (i - 1) * ROW_H)
    end
    if ROWS ~= fit then
      ROWS = fit
      listMore:ClearAllPoints()
      listMore:SetPoint("TOPLEFT", PAD + 4, -LIST_TOP - ROWS * ROW_H)
      Tab.Refresh()
    end
  end
  Tab.Refresh()
end
