-- InstaYoink: the Feed on screen (variant A, "Toast-Stapel"). A stack of
-- Toasts at the bottom right, newest on top: an item Toast has a 2px edge in
-- its quality colour, its icon, its name in that colour with the count dim,
-- on the right what the stack is worth at best (digits with coin icons);
-- below them the known prices (Vendor, AH by the price setting) and on the
-- right DustBuster's Verdict chip when it gives one; a money Toast has a
-- gold edge and the sum with coin icons; a BoP
-- hint has a dashed accent border. Its own OnUpdate drives the Feed's time
-- (Forever may run C_Timer callbacks out of order); the frame is hidden,
-- and so does not tick, while there is nothing to show.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Format = ns.Format

local FeedUI = {}
ns.FeedUI = FeedUI

local W = 290 -- a Toast's width
local ITEM_H, MONEY_H, GAP = 38, 24, 3
local ICON = 26
local CHIP_W = 32 -- room kept on the right for the Verdict chip
local CHIP_H = 13
local GOLD = { 1, 0.82, 0 } -- the money Toast's edge
local TEXT_X = 10 + ICON + 8 -- where name and prices start
local DEFAULT = { point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", x = -24, y = 96 } -- above the bags
local DASH, DASH_GAP = 4, 3

local frame, mover, feed
local rows = {} -- rows[1] is the bottom one (the oldest), so a new Toast on top moves no row
local hoverRow, tooltipToast
local unlocked = false

local function hex(color)
  return string.format("%02x%02x%02x", math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
    math.floor(color[3] * 255 + 0.5))
end
local DIM = "|cff" .. hex(C.dim)
local FAINT = "|cff" .. hex(C.faint)

local function qualityColor(q) return Style.QUALITY[q] or Style.QUALITY[1] end

-- A dashed border (WHITE8X8 dashes) of a frame w x h; returns its dashes.
local function dashed(parent, w, h)
  local dashes = {}
  local function dash(point, x, y, dw, dh)
    local d = Style.Rect(parent, C.accent, "BORDER")
    d:SetPoint(point, x, y)
    d:SetSize(dw, dh)
    dashes[#dashes + 1] = d
  end
  for x = 0, w - DASH, DASH + DASH_GAP do
    dash("TOPLEFT", x, 0, DASH, 1)
    dash("BOTTOMLEFT", x, 0, DASH, 1)
  end
  for y = 0, h - DASH, DASH + DASH_GAP do
    dash("TOPLEFT", 0, -y, 1, DASH)
    dash("TOPRIGHT", 0, -y, 1, DASH)
  end
  return dashes
end

local function setShown(list, shown)
  for _, t in ipairs(list) do t:SetShown(shown) end
end

local function showTooltip(row)
  local t = row.toast
  tooltipToast = t
  if t and t.link then ns.Game.ShowItemTooltip(row, t.link) else ns.Game.HideTooltip() end
end

local function newRow()
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(W, ITEM_H)
  row.bg = Style.Fill(row, C.bg)
  row.border = Style.Border(row, C.line)
  row.dashes = dashed(row, W, ITEM_H)
  row.edge = Style.Rect(row, C.text, "ARTWORK")
  row.edge:SetPoint("TOPLEFT", 1, -1)
  row.edge:SetPoint("BOTTOMLEFT", 1, 1)
  row.edge:SetWidth(2)
  row.icon = Style.Icon(row, ICON)
  row.icon:SetPoint("LEFT", 10, 0)
  -- What the stack is worth at best, top right (white digits, coin icons).
  row.value = Style.Text(row, "GameFontHighlight", C.text)
  row.value:SetPoint("TOPRIGHT", -8, -5)
  row.value:SetJustifyH("RIGHT")
  row.value:SetWordWrap(false)
  row.name = Style.Text(row, "GameFontHighlight")
  row.name:SetPoint("TOPLEFT", TEXT_X, -5)
  row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.prices = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.prices:SetPoint("BOTTOMLEFT", TEXT_X, 6)
  row.prices:SetWidth(W - TEXT_X - 8 - CHIP_W)
  row.prices:SetWordWrap(false)
  row.prices:SetJustifyH("LEFT")
  -- DustBuster's Verdict ("AH", "VND", "DE"): small accent text in a 1px accent border.
  row.chip = CreateFrame("Frame", nil, row)
  row.chip:SetSize(CHIP_W - 4, CHIP_H)
  row.chip:SetPoint("BOTTOMRIGHT", -8, 5)
  Style.Border(row.chip, C.accent)
  row.chip.text = Style.Text(row.chip, "GameFontHighlightSmall", C.accent)
  row.chip.text:SetPoint("CENTER", 0, 0)
  row.chip:Hide()
  row.money = Style.Text(row, "GameFontHighlight", C.text)
  row.money:SetPoint("LEFT", 12, 0)
  row:SetScript("OnEnter", function(self)
    hoverRow = self
    showTooltip(self)
  end)
  row:SetScript("OnLeave", function(self)
    if hoverRow == self then hoverRow = nil end
    tooltipToast = nil
    ns.Game.HideTooltip()
  end)
  row:Hide()
  return row
end

-- Draws Toast t into row (texts only set when they change).
-- The price setting and the chip switch (both when the settings are not there).
local function view()
  local settings = ns.App.Settings()
  if not settings then return "both", true end
  return settings:Prices(), settings:Chip()
end

local function signature(t, prices, chip)
  return table.concat({ t.kind, tostring(t.count), tostring(t.copper), tostring(t.vendor), tostring(t.quality),
    tostring(t.ah), tostring(t.verdict), prices, tostring(chip) }, ":")
end

local function draw(row, t)
  local prices, chipOn = view()
  local sig = signature(t, prices, chipOn)
  local changed = row.toast ~= t or row.drawn ~= sig
  row.toast, row.drawn = t, sig
  local money, hint = t.kind == "money", t.kind == "hint"
  row:SetHeight(money and MONEY_H or ITEM_H)
  setShown(row.dashes, hint)
  row.icon:SetShown(not money)
  row.name:SetShown(not money)
  row.prices:SetShown(not money)
  row.prices:SetWidth(W - TEXT_X - 8 - (hint and 0 or CHIP_W)) -- a hint has no chip: its line may be longer
  row.value:SetShown(not money and not hint)
  row.money:SetShown(money)
  row.edge:SetShown(not hint)
  local chip = t.kind == "item" and chipOn and Format.Chip(t.verdict) or nil
  row.chip:SetShown(chip ~= nil)
  if changed then
    if money then
      row.edge:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
      row.money:SetText(DIM .. "+|r " .. Format.Coins(t.copper))
    else
      local q = qualityColor(t.quality)
      row.icon.icon:SetTexture(ns.Game.ItemIcon(t.id))
      row.edge:SetVertexColor(q[1], q[2], q[3], 1)
      if hint then
        row.name:SetTextColor(C.text[1], C.text[2], C.text[3])
        row.name:SetText("BoP still here: |cff" .. hex(q) .. "[" .. Format.LinkName(t.link) .. "]|r")
        row.prices:SetText("Stays in the loot window. Always yoink: /yoink tab.")
        row.value:SetText("")
      else
        row.name:SetTextColor(q[1], q[2], q[3])
        row.name:SetText(Format.LinkName(t.link) .. DIM .. Format.Count(t.count) .. "|r")
        local best = Format.Best(t, prices)
        row.value:SetText(best and Format.Coins(best) or "")
        row.prices:SetText(Format.Detail(t, prices, FAINT))
        if chip then row.chip.text:SetText(chip) end
      end
    end
  end
  -- The border: dashed accent for a hint (pulsing), else the line colour;
  -- a Merge flashes the background in the accent.
  row.border(C.line[1], C.line[2], C.line[3], hint and 0 or 1)
  if hint then
    local a = 0.65 + 0.35 * math.cos((t.age or 0) * math.pi)
    for _, d in ipairs(row.dashes) do d:SetAlpha(a) end
  end
  local f = (t.flash or 0) / ns.Feed.FLASH * 0.35
  row.bg:SetVertexColor(C.bg[1] + (C.accent[1] - C.bg[1]) * f, C.bg[2] + (C.accent[2] - C.bg[2]) * f,
    C.bg[3] + (C.accent[3] - C.bg[3]) * f, C.bg[4])
  row:SetAlpha(feed:Alpha(t))
  row:Show()
end

-- Lays the stack out anew from the Feed: the newest on top, bottom aligned.
function FeedUI.Render()
  if not frame then return end
  local toasts = feed:Toasts()
  local n = #toasts
  local y = 0
  for i = 1, math.max(n, #rows) do
    local t = toasts[n - i + 1] -- the bottom row holds the oldest
    if t then
      rows[i] = rows[i] or newRow()
      local row = rows[i]
      draw(row, t)
      row:ClearAllPoints()
      row:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, y)
      y = y + (t.kind == "money" and MONEY_H or ITEM_H) + GAP
    elseif rows[i] then
      rows[i].toast = nil
      rows[i]:Hide()
    end
  end
  -- The hovered Toast holds; if another one moved under the mouse, its tooltip shows.
  local hovered = hoverRow and hoverRow:IsShown() and hoverRow.toast or nil
  feed:Hover(hovered)
  if hovered and hovered ~= tooltipToast then showTooltip(hoverRow) end
  if n > 0 or unlocked then frame:Show() else frame:Hide() end
end

local function place()
  local p = ns.App.Settings() and ns.App.Settings():Position() or DEFAULT
  frame:ClearAllPoints()
  frame:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
end

local function createMover()
  mover = CreateFrame("Frame", "InstaYoinkFeedMover", frame)
  mover:SetAllPoints()
  mover:SetFrameLevel((frame:GetFrameLevel() or 0) + 20)
  Style.Fill(mover, { C.accent[1], C.accent[2], C.accent[3], 0.25 }, "OVERLAY")
  Style.Border(mover, C.accent, "OVERLAY")
  local label = Style.Text(mover, "GameFontHighlightSmall", C.text)
  label:SetPoint("CENTER")
  label:SetText("InstaYoink Feed: drag to move")
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  mover:SetScript("OnDragStart", function() frame:StartMoving() end)
  mover:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end -- InstaYoinkDB keeps the place
    local point, _, relPoint, x, y = frame:GetPoint(1)
    if point then ns.App.SavePosition(point, relPoint, x, y) end
  end)
  mover:Hide()
end

-- Builds the Feed's frame (once, at login) for the Feed model `model`.
function FeedUI.Create(model)
  if frame then return end
  feed = model
  frame = CreateFrame("Frame", "InstaYoinkFeed", UIParent)
  frame:SetSize(W, ns.Feed.MAX * (ITEM_H + GAP) - GAP)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  createMover()
  place()
  frame:SetScript("OnUpdate", function(_, elapsed)
    feed:Tick(elapsed)
    FeedUI.Render()
  end)
  frame:Hide()
end

-- Unlock: the mover shows over the Feed's place and it can be dragged.
function FeedUI.SetUnlocked(on)
  unlocked = on == true
  if not frame then return end
  mover:SetShown(unlocked)
  FeedUI.Render()
end

function FeedUI.Unlocked() return unlocked end

-- Puts the Feed where the settings say (after Reset position: its default).
function FeedUI.Place()
  if frame then place() end
end
