-- PennyPincher: its Module Tab in the Omny Forever Hub: what shows in the
-- auction house's Sell tab and on Auctionator's Selling tab, and the Caution.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local page, note
local rows, switches, cautions, places = {}, {}, {}, {}
local auctionator -- the row for its Selling tab
local HEAD_H, ROW_H = 60, 44

local SWITCHES = {
  { "enabled", "PennyPincher", "In the auction house's own Sell tab." },
  { "rows", "Margin below Create Auction", "What is left after the 5% cut, what a vendor pays, and the difference." },
  { "marks", "Marks in the price list", "Every price that is not worth posting at is marked." },
  { "usual", "Usual price", "Says so when a price is far from the last days. Needs Auctionator's scans." },
}
local PLACES = { { "column", "Column" }, { "panel", "Side panel" }, { "off", "Off" } }
local CAUTIONS = { { "off", "Off" }, { "normal", "Normal" }, { "high", "High" } }

local function row(i, label, hint)
  local r = Style.Row(page, OmnyForever.PAGE_W - 2 * Style.PAD, label, hint)
  r:SetHeight(ROW_H - 6)
  r:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - (i - 1) * ROW_H)
  rows[i] = r
  if i == 1 then Tab.settings = r end -- where the news link leads
  return r
end

function Tab.Refresh()
  local db = ns.App and ns.App.db
  if not (page and db) then return end
  for key, sw in pairs(switches) do sw:SetOn(db[key]) end
  for key, b in pairs(cautions) do b:SetActive(db.caution == key) end
  for key, b in pairs(places) do b:SetActive(db.auctionator == key) end
  for i = 2, #rows do rows[i]:SetDisabled(not db.enabled) end
  local there = ns.Selling.Available()
  if not there then auctionator:SetDisabled(true, "Needs the AddOn Auctionator.") end
  if there and page:IsVisible() then db.told = true end -- the player reads it here
end

-- A row's buttons for one choice of several, from its right end.
local function choice(r, defs, width, key, buttons)
  for i, def in ipairs(defs) do
    local b = Style.ViewButton(r, def[2], width, 22)
    b:SetPoint("RIGHT", r.value, "RIGHT", -(#defs - i) * (width + 4) - 4, 0)
    b:SetScript("OnClick", function() ns.App.Set(key, def[1]) end)
    buttons[def[1]] = b
  end
end

-- Builds the Module Tab into `p` (OmnyForever.RegisterModule's `tab`).
function Tab.Build(p)
  page = p
  Style.PageHeader(page, "Is it worth posting?", "Shows in the auction house's Sell tab what selling leaves over the vendor.")
  for i, def in ipairs(SWITCHES) do
    local r = row(i, def[2], def[3])
    local sw = Style.Switch(r, "", function(on) ns.App.Set(def[1], on) end)
    sw:SetHitRectInsets(0, 0, -6, -6) -- no label behind it
    sw:SetPoint("RIGHT", r.value, "RIGHT", -4, 0)
    switches[def[1]] = sw
  end
  auctionator = row(#SWITCHES + 1, "On Auctionator's Selling tab",
    "A Margin column in the place of Bid Price, or a panel beside the window.")
  choice(auctionator, PLACES, 74, "auctionator", places)
  Tab.auctionator = auctionator
  local r = row(#SWITCHES + 2, "Caution about the deposit", "How many deposits the margin must reach to be fine: none, one or two.")
  choice(r, CAUTIONS, 60, "caution", cautions)
  note = Style.Text(page, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H - 8)
  note:SetJustifyH("LEFT")
  note:SetSpacing(3)
  note:SetText("The deposit comes back when an item sells and is lost when it does not. A longer auction costs more of it: "
    .. "if a margin is too small, a shorter duration may do.\n\n"
    .. "Auctionator: right-click any column header on its Selling tab to choose which columns show there, the Margin "
    .. "and Bid Price too.")
  local function layout(width)
    local w = width - 2 * Style.PAD
    for _, x in ipairs(rows) do x:SetWidth(w) end
    note:SetWidth(w)
  end
  layout(OmnyForever.PAGE_W)
  page.OmnyResize = layout
  page:SetScript("OnShow", Tab.Refresh)
  Tab.Refresh()
end
