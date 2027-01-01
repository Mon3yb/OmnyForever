-- PennyPincher: the side panel for Auctionator's Selling tab: what the rows
-- under Create Auction say in the game's own tab, in a small window of ours
-- right of the auction house. Nothing of Auctionator's is moved.
local _, ns = ...

local Style, Text, Block, Selling = ns.Style, ns.Text, ns.Block, ns.Selling
local C = Style.COLOR

local Panel = {}
ns.Panel = Panel

local WIDTH, PAD, ROW, TOP, GAP = 200, 10, 16, 28, 4
local GOLD = { 1, 0.82, 0 }

local panel -- { frame, rows, line, result, from }

local function create()
  local f = CreateFrame("Button", nil, AuctionHouseFrame)
  panel = { frame = f, rows = {} }
  f:SetWidth(WIDTH)
  f:SetClampedToScreen(true)
  Style.Fill(f, C.bg)
  Style.Border(f, C.accent)
  local title = Style.Text(f, "GameFontNormal", C.accent)
  title:SetPoint("TOPLEFT", PAD, -8)
  title:SetText("PennyPincher")
  for i = 1, 3 do
    local row = { label = Style.Text(f, "GameFontNormalSmall", GOLD), value = Style.Text(f, "GameFontHighlightSmall") }
    row.label:SetPoint("TOPLEFT", PAD, -TOP - (i - 1) * ROW)
    row.value:SetPoint("TOPRIGHT", -PAD, -TOP - (i - 1) * ROW)
    panel.rows[i] = row
  end
  panel.line = Style.Text(f, "GameFontHighlightSmall")
  panel.line:SetPoint("TOPLEFT", PAD, -TOP - 3 * ROW - 4)
  panel.line:SetWidth(WIDTH - 2 * PAD)
  panel.line:SetJustifyH("LEFT")
  panel.line:SetSpacing(3)
  f:SetScript("OnEnter", function() Block.Tooltip(panel) end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f:SetScript("OnClick", function()
    if panel.from then Selling.SetPrice(panel.from) end
  end)
  f:Hide()
end

-- Right of the auction house, or of UwUnravelator's panel while that is there.
function Panel.Dock()
  if not panel then return end
  local beside, other = AuctionHouseFrame, _G.UwUnravelatorPanel
  if other and other:IsVisible() and other:GetPoint() == "TOPLEFT" then beside = other end
  if panel.beside == beside then return end
  panel.beside = beside
  panel.frame:ClearAllPoints()
  panel.frame:SetPoint("TOPLEFT", beside, "TOPRIGHT", GAP, 0)
end

-- As Block:Show.
function Panel.Show(r, count, from, hint)
  if not panel then create() end
  local fix = Text.Fix(r, from)
  panel.result, panel.from = r, fix and from or nil
  for i, t in ipairs(Text.Rows(r, count)) do
    panel.rows[i].label:SetText(t[1])
    panel.rows[i].value:SetText(t[2])
  end
  local c = Style.RATING[r.rating]
  panel.rows[3].value:SetTextColor(c[1], c[2], c[3])
  local line = {}
  if fix then line[1] = "|T" .. Text.ICONS[r.rating] .. ":14|t " .. fix end
  if hint then line[#line + 1] = "|cffa0a0a0" .. hint .. "|r" end
  panel.line:SetText(table.concat(line, "\n"))
  local height = #line > 0 and math.max(12 * #line, tonumber(panel.line:GetStringHeight()) or 0) + 4 or 0
  panel.frame:SetHeight(TOP + 3 * ROW + height + 8)
  Panel.Dock()
  panel.frame:Show()
end

function Panel.Hide()
  if not panel then return end
  panel.result, panel.from = nil, nil
  panel.frame:Hide()
end
