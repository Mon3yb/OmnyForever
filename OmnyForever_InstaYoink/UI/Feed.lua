-- InstaYoink: the Feed on screen (variant A, "Toast-Stapel"). A stack of
-- Toasts at the bottom right, newest on top: an item Toast has a 2px edge in
-- its quality colour, its icon, its name in that colour with the count dim,
-- on the right what the stack is worth at best (digits with coin icons);
-- below them the known prices (Vendor, AH by the price setting) and on the
-- right DustBuster's Verdict chip when it gives one; a money Toast has a
-- gold edge and the sum with coin icons; a currency Toast (a Real) its
-- icon, name and count with how much the player has below; a BoP
-- hint has a dashed accent border. What Boss mail says has the MAIL field
-- without an item (red when something is missing). An item left for the mail stands out from the
-- looted ones: a bright field with an envelope and MAIL at its left, a tint that
-- fades to the right, and "Will be mailed" and its boss below its name; once it lies in the
-- mailbox the same in green, "Arrived". The Feed look (Settings.Look, applied
-- live by FeedUI.ApplyLook) sets its scale, the Toasts' background opacity,
-- width, Max Toasts (the height of its place), the grow direction (up: the
-- newest at the bottom of its place, older above; down: the newest at the
-- top, older below), the icons and the price line (off: an item Toast is one
-- compact line, its name and its best value). Its own OnUpdate drives the Feed's time
-- (Forever may run C_Timer callbacks out of order); the frame is hidden,
-- and so does not tick, while there is nothing to show.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR
local Format = ns.Format

local FeedUI = {}
ns.FeedUI = FeedUI

local ITEM_H, MONEY_H, COMPACT_H, GAP = 38, 24, 24, 3 -- COMPACT_H: an item Toast without the price line
local ICON, COMPACT_ICON = 26, 18
local CHIP_W = 32 -- room kept on the right for the Verdict chip
local CHIP_H = 13
local GOLD = { 1, 0.82, 0 } -- the money Toast's edge
local BAD = { 1, 0.45, 0.42 } -- Boss mail: something is missing
local DEFAULT = { point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", x = -24, y = 96 } -- above the bags
local DASH, DASH_GAP = 4, 3
local STAMP_W, MAIL_ICON = 36, 22 -- an item left for the mail: the MAIL field, its icon
local STAMP, STAMP_INK = { 0.647, 0.694, 1 }, { 0.063, 0.082, 0.169 }
local ARRIVED = { 0.49, 0.85, 0.56 } -- the MAIL field once the item is in the mailbox
local MAIL_SUB, ARRIVED_SUB = "|cffc8d0ff", "|cff7dd98f"
local ENVELOPE = "Interface\\Icons\\INV_Letter_15"

local frame, mover, feed
local rows = {} -- rows[1] is the bottom one (the oldest), so a new Toast on top moves no row
local hoverRow, tooltipToast
local unlocked = false
local look = ns.Settings.LOOK_DEFAULTS -- the Feed look (FeedUI.ApplyLook)
local lookStamp = 0 -- counts up with every new look: rows shape and draw anew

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

-- The row's dashes for its width (made anew when the width changed; a hint
-- is always ITEM_H high).
local function dashesFor(row, w)
  if row.dashW == w then return end
  if row.dashes then for _, d in ipairs(row.dashes) do d:Hide() end end
  row.dashes, row.dashW = dashed(row, w, ITEM_H), w
end

local function setShown(list, shown)
  for _, t in ipairs(list) do t:SetShown(shown) end
end

local function showTooltip(row)
  local t = row.toast
  tooltipToast = t
  if t and t.link then ns.Game.ShowItemTooltip(row, t.link) else ns.Game.HideTooltip() end
end

-- The MAIL field at the left of an item left for the mail, and its tint.
local function newStamp(row)
  local s = { bg = Style.Rect(row, STAMP, "ARTWORK"), tint = Style.Rect(row, C.accent, "BORDER"),
    letter = row:CreateTexture(nil, "OVERLAY"), text = Style.Text(row, "GameFontHighlightSmall", STAMP_INK) }
  s.bg:SetPoint("TOPLEFT", 1, -1)
  s.bg:SetPoint("BOTTOMLEFT", 1, 1)
  s.bg:SetWidth(STAMP_W)
  s.tint:SetPoint("TOPLEFT", STAMP_W + 1, -1)
  s.tint:SetPoint("BOTTOMRIGHT", -1, 1)
  s.letter:SetTexture(ENVELOPE)
  s.letter:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  s.letter:SetSize(20, 20)
  s.letter:SetPoint("TOP", s.bg, "TOP", 0, -3)
  s.text:SetText("MAIL")
  if s.text.SetShadowColor then s.text:SetShadowColor(0, 0, 0, 0) end
  return s
end

-- Colours the MAIL field for Toast t: waiting, arrived or missing.
local function colorStamp(s, t)
  local field = t.bad and BAD or t.arrived and ARRIVED or STAMP
  local c = t.bad and BAD or t.arrived and ARRIVED or C.accent
  s.bg:SetVertexColor(field[1], field[2], field[3], 1)
  if not (s.tint.SetGradient and CreateColor
    and pcall(s.tint.SetGradient, s.tint, "HORIZONTAL", CreateColor(c[1], c[2], c[3], 0.35), CreateColor(c[1], c[2], c[3], 0.04))) then
    s.tint:SetVertexColor(c[1], c[2], c[3], 0.18)
  end
  return c
end

local function newRow()
  local row = CreateFrame("Button", nil, frame)
  row:SetSize(look.width, ITEM_H)
  row.bg = Style.Fill(row, C.bg)
  row.border = Style.Border(row, C.line)
  dashesFor(row, look.width)
  row.edge = Style.Rect(row, C.text, "ARTWORK")
  row.edge:SetPoint("TOPLEFT", 1, -1)
  row.edge:SetPoint("BOTTOMLEFT", 1, 1)
  row.edge:SetWidth(2)
  row.icon = Style.Icon(row, ICON)
  row.icon:SetPoint("LEFT", 10, 0)
  -- What the stack is worth at best, top right (white digits, coin icons).
  row.value = Style.Text(row, "GameFontHighlight", C.text)
  row.value:SetJustifyH("RIGHT")
  row.value:SetWordWrap(false)
  row.name = Style.Text(row, "GameFontHighlight")
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.prices = Style.Text(row, "GameFontHighlightSmall", C.dim)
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
  row.stamp = newStamp(row)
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
    tostring(t.total), tostring(t.title), tostring(t.text), tostring(t.boss), tostring(t.arrived), tostring(t.ah), tostring(t.verdict), prices, tostring(chip), lookStamp }, ":")
end

-- Whether item Toast t is one compact line (the price line off).
local function compact(t) return (t.kind == "item" or t.kind == "currency") and not look.priceLine end

local function heightOf(t)
  if t.kind == "money" then return MONEY_H end
  return compact(t) and COMPACT_H or ITEM_H
end

-- Places the row's parts for Toast t by the look (only when its kind, the
-- compact line or the look changed).
local function shape(row, t)
  local small = compact(t)
  local key = t.kind .. ":" .. tostring(small) .. ":" .. lookStamp
  if row.shaped == key then return end
  row.shaped = key
  local w = look.width
  row:SetSize(w, heightOf(t))
  dashesFor(row, w)
  local mailed = t.kind == "mail" or t.kind == "note"
  local iconX, size = 10, small and COMPACT_ICON or ICON
  if mailed then
    iconX, size = STAMP_W + 7, MAIL_ICON
    row.stamp.text:ClearAllPoints()
    if look.icons then row.stamp.text:SetPoint("BOTTOM", row.stamp.bg, "BOTTOM", 0, 2)
    else row.stamp.text:SetPoint("CENTER", row.stamp.bg, "CENTER", 0, 0) end
  end
  for key, part in pairs(row.stamp) do part:SetShown(mailed and (key ~= "letter" or look.icons)) end
  local textX = look.icons and t.kind ~= "note" and (iconX + size + 8) or iconX
  row.icon:SetSize(size, size)
  row.icon:ClearAllPoints()
  row.icon:SetPoint("LEFT", iconX, 0)
  row.value:ClearAllPoints()
  row.name:ClearAllPoints()
  row.prices:ClearAllPoints()
  if small then
    row.value:SetPoint("RIGHT", -8, 0)
    row.name:SetPoint("LEFT", textX, 0)
  else
    row.value:SetPoint("TOPRIGHT", -8, -5)
    row.name:SetPoint("TOPLEFT", textX, -5)
  end
  row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
  row.prices:SetPoint("BOTTOMLEFT", textX, 6)
  local chipless = t.kind == "hint" or t.kind == "note" or t.kind == "currency" -- no chip: the line may be longer
  row.prices:SetWidth(w - textX - 8 - (chipless and 0 or CHIP_W))
end

local function draw(row, t)
  local prices, chipOn = view()
  local sig = signature(t, prices, chipOn)
  local changed = row.toast ~= t or row.drawn ~= sig
  row.toast, row.drawn = t, sig
  local money, hint, small = t.kind == "money", t.kind == "hint", compact(t)
  local currency, note, mailed = t.kind == "currency", t.kind == "note", t.kind == "mail"
  local stamped = mailed or note
  shape(row, t)
  setShown(row.dashes, hint)
  row.icon:SetShown(not money and not note and look.icons)
  row.name:SetShown(not money)
  row.prices:SetShown(not money and not small)
  row.value:SetShown(not money and not hint and not currency and not note)
  row.money:SetShown(money)
  row.edge:SetShown(not hint and not note and not mailed)
  local chip = ns.Feed.HasWorth(t) and chipOn and not small and Format.Chip(t.verdict) or nil
  row.chip:SetShown(chip ~= nil)
  if changed then
    if money then
      row.edge:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
      row.money:SetText(DIM .. "+|r " .. Format.Coins(t.copper))
    else
      local q = qualityColor(t.quality)
      row.icon.icon:SetTexture(ns.Game.ItemIcon(t.id))
      row.edge:SetVertexColor(q[1], q[2], q[3], 1)
      if currency then
        -- Currency (a Real): its icon and name in its quality colour, the
        -- count, and below how much the player has now.
        row.icon.icon:SetTexture(t.icon or ns.Game.ItemIcon(nil))
        row.name:SetTextColor(q[1], q[2], q[3])
        row.name:SetText((t.name or Format.LinkName(t.link)) .. DIM .. Format.Count(t.count) .. "|r")
        row.prices:SetText(FAINT .. "Currency|r" .. (t.total and ("  ·  you have " .. t.total) or ""))
        row.value:SetText("")
      elseif note then
        local c = t.bad and BAD or C.text
        row.name:SetTextColor(c[1], c[2], c[3])
        row.name:SetText(t.title or "")
        row.prices:SetText(t.text or "")
        row.value:SetText("")
      elseif hint then
        row.name:SetTextColor(C.text[1], C.text[2], C.text[3])
        row.name:SetText("BoP still here: |cff" .. hex(q) .. "[" .. Format.LinkName(t.link) .. "]|r")
        row.prices:SetText("Stays in the loot window. Always yoink: /yoink tab.")
        row.value:SetText("")
      else
        local c = mailed and C.text or q -- always a blue item: white reads better on the tint
        row.name:SetTextColor(c[1], c[2], c[3])
        row.name:SetText(Format.LinkName(t.link) .. DIM .. Format.Count(t.count) .. "|r")
        local best = Format.Best(t, prices)
        row.value:SetText(best and Format.Coins(best) or "")
        row.prices:SetText(mailed and ((t.arrived and ARRIVED_SUB .. "Arrived" or MAIL_SUB .. "Will be mailed") .. "|r" .. (t.boss and ("  ·  " .. t.boss) or ""))
          or Format.Detail(t, prices, FAINT))
        if chip then row.chip.text:SetText(chip) end
      end
    end
  end
  -- The border: dashed accent for a hint (pulsing), else the line colour;
  -- a Merge flashes the background in the accent.
  local line = stamped and colorStamp(row.stamp, t) or C.line
  row.border(line[1], line[2], line[3], hint and 0 or 1)
  if hint then
    local a = 0.65 + 0.35 * math.cos((t.age or 0) * math.pi)
    for _, d in ipairs(row.dashes) do d:SetAlpha(a) end
  end
  local f = (t.flash or 0) / ns.Feed.FLASH * 0.35
  row.bg:SetVertexColor(C.bg[1] + (C.accent[1] - C.bg[1]) * f, C.bg[2] + (C.accent[2] - C.bg[2]) * f,
    C.bg[3] + (C.accent[3] - C.bg[3]) * f, look.opacity)
  row:SetAlpha(feed:Alpha(t))
  row:Show()
end

-- Lays the stack out anew from the Feed: the newest on top; growing up
-- bottom aligned in the Feed's place, growing down top aligned.
function FeedUI.Render()
  if not frame then return end
  local toasts = feed:Toasts()
  local n = #toasts
  for i = 1, math.max(n, #rows) do
    local t = toasts[n - i + 1] -- rows[1] holds the oldest
    if t then
      rows[i] = rows[i] or newRow()
      draw(rows[i], t)
    elseif rows[i] then
      rows[i].toast = nil
      rows[i]:Hide()
    end
  end
  local y = 0
  if look.grow == "down" then
    for i = n, 1, -1 do -- the newest first, at the top
      rows[i]:ClearAllPoints()
      rows[i]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -y)
      y = y + heightOf(rows[i].toast) + GAP
    end
  else
    for i = 1, n do -- the oldest first, at the bottom
      rows[i]:ClearAllPoints()
      rows[i]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, y)
      y = y + heightOf(rows[i].toast) + GAP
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
  frame:SetSize(look.width, look.maxToasts * (ITEM_H + GAP) - GAP)
  frame:SetScale(look.scale)
  frame:SetFrameStrata(look.strata)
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

-- The Feed look { scale, opacity, width, maxToasts, grow, icons, priceLine, strata }
-- (Settings.Look; its Toast time goes to the Feed model): applied at once,
-- the Feed's place (and the mover over it) takes the new size and scale.
function FeedUI.ApplyLook(newLook)
  look = newLook or ns.Settings.LOOK_DEFAULTS
  lookStamp = lookStamp + 1
  if not frame then return end
  frame:SetSize(look.width, look.maxToasts * (ITEM_H + GAP) - GAP)
  frame:SetScale(look.scale)
  frame:SetFrameStrata(look.strata) -- the Toasts and the mover are its children: they follow
  place() -- set anew: the client keeps it on screen at the new size
  FeedUI.Render()
end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
-- The Feed's place in the Core's layout editor. The editor speaks in
-- UIParent units; the saved offsets are in the Feed's own scale (SetPoint on
-- a scaled frame), so they are turned by look.scale both ways. Its size is
-- the whole place of Max Toasts (the reserved stack height), also while the
-- Feed is empty: the editor draws its stand-in, no Toast is made.
FeedUI.ANCHOR = "InstaYoink.Feed"

local function scaled(p, s)
  return { point = p.point, relPoint = p.relPoint or p.point, x = (p.x or 0) * s, y = (p.y or 0) * s }
end

function FeedUI.AnchorSize()
  return look.width * look.scale, (look.maxToasts * (ITEM_H + GAP) - GAP) * look.scale
end

function FeedUI.AnchorRead()
  local p = ns.App.Settings() and ns.App.Settings():Position()
  return p and scaled(p, look.scale) or nil
end

function FeedUI.AnchorDefault() return scaled(DEFAULT, look.scale) end

-- Saves position p (UIParent units; nil: the default place) and moves the Feed there.
function FeedUI.AnchorSave(p)
  local settings = ns.App.Settings()
  if settings then
    if p then settings:SetPosition(p.point, p.relPoint or p.point, (p.x or 0) / look.scale, (p.y or 0) / look.scale)
    else settings:ResetPosition() end
  end
  FeedUI.Place()
end

if OmnyForever and OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(FeedUI.ANCHOR, {
    module = "InstaYoink",
    label = "Feed",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = FeedUI.AnchorSize,
    read = FeedUI.AnchorRead,
    default = FeedUI.AnchorDefault,
    save = FeedUI.AnchorSave,
  })
end
