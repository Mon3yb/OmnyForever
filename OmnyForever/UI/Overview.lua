-- Omny Forever: the Overview, the Hub's first page.
--   Modules  one row per installed Module of the group, as it is since the
--            last reload (Logic/Status.lua): tick, name in its accent, TOC
--            Notes, status (Loaded / Disabled / Unavailable, with the reason
--            in the row) and Open for a Loaded Module with a page. Open and
--            the tick are separate: a click on a tick asks first ("Disable
--            BetaCarrot and reload?"), then switches the Module for all
--            characters and reloads at once (WoW Forever keeps no
--            per-character state and shows no change before the reload).
--            More rows than fit scroll with the mouse wheel or the bar.
local _, ns = ...

local Core = OmnyForever
local Style = Core.Style
local C = Style.COLOR

local Overview = {}
ns.Overview = Overview

local PAD = Style.PAD
local ROW_H, TOP = 54, 44
local FOOT_H = 44

local LABEL = { loaded = "Loaded", disabled = "Disabled", unavailable = "Unavailable" }
local COLOR = { loaded = { 0.45, 0.85, 0.45 }, disabled = C.dim, unavailable = { 1, 0.42, 0.42 } }

local page, empty, confirmPopup, scrollBar, footer, news
local rowWidgets = {}
local first = 0 -- the first row on screen (0-based): the list scrolls by the mouse wheel

local function visibleRows()
  return math.max(1, math.floor((ns.Hub.PageHeight() - TOP - FOOT_H - 4) / ROW_H))
end

Overview.VisibleRows = visibleRows

local function onWheel(_, delta)
  first = first - delta
  Overview.Refresh()
end

-- The confirm popup over the Overview: a dim layer that swallows clicks and
-- a small box with the question and two buttons.
local function createConfirmPopup()
  confirmPopup = CreateFrame("Frame", nil, page)
  confirmPopup:SetAllPoints()
  confirmPopup:SetFrameLevel((page:GetFrameLevel() or 0) + 20) -- above the rows and their ticks
  confirmPopup:EnableMouse(true)
  Style.Fill(confirmPopup, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, confirmPopup)
  box:SetSize(340, 118)
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  confirmPopup.question = Style.Text(box, "GameFontNormal", C.text)
  confirmPopup.question:SetPoint("TOP", 0, -20)
  confirmPopup.question:SetWidth(310)
  local note = Style.Text(box, "GameFontDisableSmall", C.dim)
  note:SetPoint("TOP", confirmPopup.question, "BOTTOM", 0, -8)
  note:SetText("For all characters. The interface reloads at once.")
  confirmPopup.accept = Style.Button(box, "", 130, 24, function()
    -- The reload must be asked for first in the click (see SwitchAndReload).
    ns.AddOns.SwitchAndReload(confirmPopup.name, confirmPopup.enable)
    confirmPopup:Hide()
  end)
  confirmPopup.accept:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 16)
  local cancel = Style.Button(box, "Cancel", 130, 24, function() Overview.Refresh() end)
  cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 4, 16)
  confirmPopup:Hide()
end

-- Asks before switching the Module of a row on (enable) or off.
local function ask(row, enable)
  confirmPopup.name, confirmPopup.enable = row.name, enable
  confirmPopup.question:SetText((enable and "Enable " or "Disable ") .. row.labelText .. " and reload?")
  confirmPopup.accept.label:SetText(enable and "Enable & Reload" or "Disable & Reload")
  confirmPopup:Show()
end

local function rowWidget(i)
  if rowWidgets[i] then return rowWidgets[i] end
  local r = CreateFrame("Frame", nil, page)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", PAD, -TOP - (i - 1) * ROW_H)
  r:SetPoint("TOPRIGHT", -PAD, -TOP - (i - 1) * ROW_H)
  r.tick = Style.Check(r, function(on) ask(r, on) end)
  r.tick:SetPoint("TOPLEFT", 4, -9)
  r.label = Style.Text(r, "GameFontNormal", C.text)
  r.label:SetPoint("TOPLEFT", r.tick, "TOPRIGHT", 12, 0)
  r.open = Style.Button(r, "Open", 60, 22, function() if r.key then Core.OpenHub(r.key) end end)
  r.open:SetPoint("TOPRIGHT", -8, -7)
  r.status = Style.Text(r, "GameFontHighlightSmall")
  r.status:SetPoint("TOPRIGHT", -80, -9)
  r.status:SetJustifyH("RIGHT")
  r.detail = Style.Text(r, "GameFontDisableSmall", C.dim)
  r.detail:SetPoint("TOPRIGHT", r.status, "BOTTOMRIGHT", 0, -Style.NOTE_GAP)
  r.detail:SetWidth(220)
  r.detail:SetJustifyH("RIGHT")
  r.notes = Style.Text(r, "GameFontDisableSmall", C.dim)
  r.notes:SetPoint("TOPLEFT", r.label, "BOTTOMLEFT", 0, -Style.NOTE_GAP)
  r.notes:SetPoint("RIGHT", -310, 0)
  r.notes:SetJustifyH("LEFT")
  r.notes:SetJustifyV("TOP")
  r.notes:SetHeight(24) -- two lines
  local line = Style.Rect(r, C.line, "BORDER")
  line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(1)
  r:EnableMouseWheel(true)
  r:SetScript("OnMouseWheel", onWheel)
  rowWidgets[i] = r
  return r
end

-- The Modules that registered a page, by key.
local function pagesByKey()
  local byKey = {}
  for _, m in ipairs(Core.Modules()) do
    if m.tab then byKey[m.key] = true end
  end
  return byKey
end

-- What's New: the button (a dot while there is unread news) and its setting.
local function createNews()
  news = CreateFrame("Frame", nil, page)
  news:SetSize(238, 22)
  news:SetPoint("LEFT", footer, "RIGHT", 24, 0)
  local open = Style.Button(news, "What's New", 90, 22, function() ns.WhatsNew.Open() end)
  open:SetPoint("LEFT")
  news.dot = Style.Rect(open, C.accent, "OVERLAY")
  news.dot:SetSize(6, 6)
  news.dot:SetPoint("TOPRIGHT", -3, -3)
  ns.WhatsNew.Check(news):SetPoint("LEFT", open, "RIGHT", 10, 0)
end

function Overview.Build(parent)
  page = parent
  local heading = Style.Heading(page, "Modules")
  heading:SetPoint("TOPLEFT", PAD + 4, -PAD)
  local hint = Style.Text(page, "GameFontDisableSmall", C.faint)
  hint:SetPoint("TOPRIGHT", -PAD - 4, -PAD - 1)
  hint:SetText("Open shows a Module's page. A tick switches it for all characters and reloads.")
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -TOP + 1)
  rule:SetPoint("TOPRIGHT", -PAD, -TOP + 1)
  rule:SetHeight(1)

  empty = Style.Text(page, "GameFontHighlightSmall", C.dim)
  empty:SetPoint("TOP", 0, -TOP - 24)
  empty:SetText("No Omny Forever Modules installed.")
  scrollBar = Style.ScrollBar(page, 3, visibleRows() * ROW_H, function(n)
    first = n
    Overview.Refresh()
  end)
  scrollBar:SetPoint("TOPRIGHT", -7, -TOP)
  page.scrollBar = scrollBar
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", onWheel)
  footer = Style.Text(page, "GameFontHighlightSmall", C.dim)
  footer:SetPoint("BOTTOMLEFT", PAD + 4, PAD)
  if ns.WhatsNew then createNews() end -- missing until the client restarts, see Main.lua
  local hintResize = Style.Text(page, "GameFontHighlightSmall", C.dim)
  hintResize:SetPoint("BOTTOMRIGHT", -32, PAD)
  hintResize:SetText("Drag the corner to resize. Right-click to reset.")
  createConfirmPopup()
end

-- The What's New button and its tick box (where its own news links to).
function Overview.NewsControls() return news end

-- The dot on the What's New button.
function Overview.RefreshNews()
  if news then news.dot:SetShown(ns.WhatsNew.Unread()) end
end

-- Shows every Module as it is since the last reload (also closes an open
-- confirm popup and puts back a tick it left changed).
function Overview.Refresh()
  if not page then return end
  confirmPopup:Hide()
  local rows = ns.Status.Overview(ns.AddOns.Installed(), Core.Modules())
  local pages = pagesByKey()
  local fit = visibleRows()
  first = math.max(0, math.min(first, #rows - fit))
  local shown = math.min(fit, #rows - first)
  for i = 1, shown do
    local row, r = rows[first + i], rowWidget(i)
    r.name, r.labelText = row.name, row.label
    r.key = row.name:match("^OmnyForever_(.+)$")
    r.tick:SetTicked(row.ticked)
    local accent = row.accent or C.text
    r.label:SetText(row.label)
    r.label:SetTextColor(accent[1], accent[2], accent[3])
    r.notes:SetText(row.notes or "")
    local color = COLOR[row.status]
    r.status:SetText(LABEL[row.status])
    r.status:SetTextColor(color[1], color[2], color[3])
    r.detail:SetText(row.detail or "")
    r.open:SetShown(row.status == "loaded" and r.key ~= nil and pages[r.key] == true)
    r:Show()
  end
  for i = shown + 1, #rowWidgets do rowWidgets[i]:Hide() end
  empty:SetShown(#rows == 0)
  scrollBar:SetView(first, fit, #rows, fit * ROW_H)
  local n = #Core.GetAnchors()
  Overview.RefreshNews()
  footer:SetText(n .. (n == 1 and " movable element" or " movable elements") .. "   /omny edit")
end
