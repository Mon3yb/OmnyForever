-- PennyPincher: its Module Tab in the Omny Forever Hub: what shows in the
-- auction house's Sell tab and on Auctionator's Selling tab, and the Caution.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local page, note
local rows, switches, cautions = {}, {}, {}
local HEAD_H, ROW_H = 60, 44

-- { setting, label, hint, for Auctionator's Selling tab }
local SWITCHES = {
  { "enabled", "PennyPincher", "In the auction house's own Sell tab and on Auctionator's Selling tab." },
  { "rows", "Margin below Create Auction", "What is left after the 5% cut, what a vendor pays, and the difference." },
  { "marks", "Marks in the price list", "Every price that is not worth posting at is marked." },
  { "usual", "Usual price", "Says so when a price is far from the last days. Needs Auctionator's scans." },
  { "column", "Margin column in Auctionator", "On its Selling tab, in the place of Bid Price. A right click on a column header there switches it too.", true },
  { "panel", "Side panel for Auctionator", "Beside its Selling tab: the cut, the vendor and the margin of what you post.", true },
}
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
  for i = 2, #rows do rows[i]:SetDisabled(not db.enabled) end
  local there = ns.Selling.Available()
  for i, def in ipairs(SWITCHES) do
    if def[4] and not there then rows[i]:SetDisabled(true, "Needs the AddOn Auctionator.") end
  end
  if there and page:IsVisible() then db.told = true end -- the player reads it here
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
    if def[1] == "column" then Tab.auctionator = r end -- where the news link leads
  end
  local r = row(#SWITCHES + 1, "Caution about the deposit", "How many deposits the margin must reach to be fine: none, one or two.")
  for i, def in ipairs(CAUTIONS) do
    local b = Style.ViewButton(r, def[2], 60, 22)
    b:SetPoint("RIGHT", r.value, "RIGHT", -(#CAUTIONS - i) * 64 - 4, 0)
    b:SetScript("OnClick", function() ns.App.Set("caution", def[1]) end)
    cautions[def[1]] = b
  end
  note = Style.Text(page, "GameFontHighlightSmall", C.dim)
  note:SetPoint("TOPLEFT", Style.PAD, -HEAD_H - #rows * ROW_H - 8)
  note:SetJustifyH("LEFT")
  note:SetSpacing(3)
  note:SetText("The deposit comes back when an item sells and is lost when it does not. A longer auction costs more of it: "
    .. "if a margin is too small, a shorter duration may do.\n\n"
    .. "Auctionator: right-click any column header on its Selling tab to choose which columns show there. Margin "
    .. "in that menu is the same switch as here, and you can have Bid Price back beside it.")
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
