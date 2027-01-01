-- YardSale: the window that warns when another AddOn also sells by itself at a
-- vendor, and asks which one shall (App.ResolveClash). It opens when "Sell when a
-- vendor opens" is switched on, at the vendor, and from the Tab. Closed without a
-- choice, YardSale keeps waiting; its button sells all the same.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Clash = {}
ns.Clash = Clash

local WIDTH, ROWS_Y, ROW_H, FOOT_H = 400, 52, 42, 88
local BAR_H = 29 -- Style.Window's title bar and its border

local window, question, note, other
local rows = {}

local function text(template, color)
  local t = Style.Text(window.body, template, color)
  t:SetWidth(WIDTH - 26)
  t:SetJustifyH("LEFT")
  return t
end

local function choose(who)
  window:Hide()
  ns.App.ResolveClash(who)
end

local function create()
  window = Style.Window(WIDTH, 240, "YardSale  |cffff9d38Two addons sell by themselves|r", { name = "OmnyForeverYardSaleClash", strata = "DIALOG" })
  window:SetPoint("CENTER", 0, -120) -- SnackBar's own warning sits above the middle
  if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, "OmnyForeverYardSaleClash") end -- Escape closes it
  local intro = text("GameFontHighlightSmall", C.text)
  intro:SetPoint("TOPLEFT", 12, -10)
  intro:SetText("Only YardSale knows your Keep marks and stops after ten items, so that Buyback holds them all. It does not sell by itself until you choose.")
  question = text("GameFontHighlightSmall", C.accent)
  question:SetPoint("BOTTOMLEFT", 12, 70)
  question:SetText("Which one should sell when a vendor opens?")
  Style.Button(window.body, "YardSale sells", 182, 22, function() choose("yardsale") end):SetPoint("BOTTOMLEFT", 12, 42)
  other = Style.Button(window.body, "", 182, 22, function() choose("other") end)
  other:SetPoint("BOTTOMRIGHT", -12, 42)
  note = text("GameFontDisableSmall", C.faint)
  note:SetPoint("BOTTOMLEFT", 12, 8)
  note:SetHeight(28)
  note:SetJustifyV("TOP")
end

-- Shows who else sells by itself; nothing (and false) when nobody does.
function Clash.Open()
  local list = ns.App.Clashes()
  if #list == 0 then
    Clash.Hide()
    return false
  end
  if not window then create() end
  for i = 1, math.max(#rows, #list) do
    if not rows[i] then
      rows[i] = text("GameFontHighlightSmall", C.text)
      rows[i]:SetPoint("TOPLEFT", 12, -(ROWS_Y + (i - 1) * ROW_H))
    end
    rows[i]:SetShown(list[i] ~= nil)
    if list[i] then rows[i]:SetText("|cffff9d38" .. list[i].name .. "|r " .. list[i].does) end
  end
  other.label:SetText(#list == 1 and list[1].name .. " sells" or "The others sell")
  note:SetText(ns.Text.ClashNote(list, ns.App.db.rarity[0]))
  window:SetHeight(BAR_H + ROWS_Y + #list * ROW_H + FOOT_H + 6)
  window:Show()
  window:Raise()
  return true
end

function Clash.Hide() if window then window:Hide() end end

function Clash.IsShown() return window ~= nil and window:IsShown() end
