-- GoldDigger: its Module Tab in the Omny Forever Hub. A row of sub-tabs,
-- each a page of its own:
--   Dashboard  what the account owns and how it changed, the running
--              Session, the last ones (UI/Dashboard.lua)
--   Sessions   every Session, with its loot beside the table (UI/SessionsView.lua)
--   Stock      what lies in bags, bank and mail (UI/StockView.lua)
--   Settings   (UI/SettingsView.lua)
-- The chosen page is kept for this load. The pages grow with the Hub
-- (Tab.Resize, the page's OmnyResize); texts keep their size. Each page has
--   Layout(w, h, top)  its parts at their places for that size
--   Refresh()          reads what it shows and draws it
--   Reflow()           draws what was read last again for a new size: many
--                      times a second while the Hub's corner is dragged, so
--                      it reads nothing and touches only what changes
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAD = 16
local SUB_TABS = {
  { key = "dashboard", label = "Dashboard", width = 84, view = "Dashboard" },
  { key = "sessions", label = "Sessions", width = 78, view = "SessionsView" },
  { key = "stock", label = "Stock", width = 62, view = "StockView" },
  { key = "settings", label = "Settings", width = 74, view = "SettingsView" },
}
local ROW_Y, ROW_H = 8, 24 -- the sub-tabs
local CONTENT_Y = ROW_Y + ROW_H + 1 -- where the pages start
local REFRESH_EVERY = 1 -- seconds, while the tab is open (a Session's running time, the day turning)
local SETTLE = 0.2 -- seconds without a new size until the page is drawn in full again

local page, rule, confirm
local frames, buttons = {}, {}
local shown = "dashboard"
local width, height = OmnyForever.PAGE_W, OmnyForever.PAGE_H
local laidOut = {} -- the pages laid out for that size; the others are when they are shown
local drawn -- the page last drawn by a Refresh
local settleIn -- seconds until the size counts as settled, nil: it is

local WEEKDAYS = { [0] = "Thu", "Fri", "Sat", "Sun", "Mon", "Tue", "Wed" } -- day 0 (1970-01-01) was a Thursday
-- "Today", "Mon 21.12.": a day of the Ledger as the tab names it.
function Tab.DayName(day)
  local year, month, date = ns.Game.Today()
  if year and ns.Ledger.Day(year, month, date) == day then return "Today" end
  return WEEKDAYS[day % 7] .. " " .. ns.Format.Day(ns.Ledger.Date(day))
end

-- The popup over the page: a dim layer that swallows clicks and a box with
-- the question, a note, the action and Cancel.
local function buildConfirm()
  confirm = CreateFrame("Frame", nil, page)
  confirm:SetAllPoints()
  confirm:SetFrameLevel((page:GetFrameLevel() or 0) + 20) -- above the pages and their rows
  confirm:EnableMouse(true)
  confirm:EnableMouseWheel(true) -- the list below does not scroll meanwhile
  confirm:SetScript("OnMouseWheel", function() end)
  Style.Fill(confirm, { 0, 0, 0, 0.55 })
  local box = CreateFrame("Frame", nil, confirm)
  box:SetSize(340, 124) -- room for a note of two lines
  box:SetPoint("CENTER", 0, 10)
  Style.Fill(box, C.panel)
  Style.Border(box, C.accent)
  confirm.question = Style.Text(box, "GameFontNormal", C.text)
  confirm.question:SetPoint("TOP", 0, -20)
  confirm.note = Style.Text(box, "GameFontDisableSmall", C.dim)
  confirm.note:SetPoint("TOP", confirm.question, "BOTTOM", 0, -8)
  confirm.note:SetWidth(320)
  confirm.ok = Style.Button(box, "Delete", 130, 24, function()
    local onOk = confirm.onOk
    confirm.onOk = nil
    confirm:Hide()
    if onOk then onOk() end
  end)
  confirm.ok:SetPoint("BOTTOMRIGHT", box, "BOTTOM", -4, 16)
  confirm.cancel = Style.Button(box, "Cancel", 130, 24, function()
    confirm.onOk = nil
    confirm:Hide()
  end)
  confirm.cancel:SetPoint("BOTTOMLEFT", box, "BOTTOM", 4, 16)
  confirm:Hide()
  page.confirm = confirm
end

-- Shows the popup: `question`, `note` below it, the action button `ok` doing `onOk`.
function Tab.Ask(question, note, ok, onOk)
  confirm.question:SetText(question)
  confirm.note:SetText(note)
  confirm.ok.label:SetText(ok)
  confirm.onOk = onOk
  confirm:Show()
end

-- Every saved Session's items valued again at today's prices; their old
-- values are gone afterwards, so it asks first.
function Tab.AskRepriceAll()
  local count = #ns.App.Saved()
  if count == 0 then return end
  Tab.Ask("Reprice all saved Sessions?", string.format(
    "%d Session%s, Haul %s. Every item is valued again at today's Auctionator and vendor prices; the old values are replaced.",
    count, count == 1 and "" or "s", Style.Money(ns.App.TotalHaul())), "Reprice", function() ns.App.Reprice() end)
end

-- The chosen page's view, laid out for the size now.
local function shownView()
  for _, t in ipairs(SUB_TABS) do
    if t.key == shown then
      local view = ns[t.view]
      if not laidOut[shown] then
        view.Layout(width, height, CONTENT_Y)
        laidOut[shown] = true
      end
      return view
    end
  end
end

-- Shows the chosen page as it is now (when the tab is open).
function Tab.Refresh()
  if not (page and page:IsVisible()) then return end
  for _, t in ipairs(SUB_TABS) do
    frames[t.key]:SetShown(t.key == shown)
    buttons[t.key]:SetActive(t.key == shown)
  end
  shownView().Refresh()
  ns.ExceptionList.Refresh()
  drawn = shown
end

local function hidePopups()
  confirm:Hide()
  ns.FarmPicker.Hide()
  ns.ExceptionList.Hide()
end

-- Shows the page `key`, now or when the tab opens.
function Tab.Show(key)
  if key ~= "stock" then ns.StockView.Forget() end
  shown = key
  ns.Game.HideTooltip()
  ns.StockView.Stale()
  if page then hidePopups() end
  Tab.Refresh()
end

-- The frame of the page `key`, nil before the tab was built (News.lua points at its parts).
function Tab.Page(key) return frames[key] end

-- Lays the tab out for a page `w` x `h` px (the Hub calls p.OmnyResize after
-- building it and when it is resized; never smaller than the Core's page).
function Tab.Resize(w, h)
  width = math.max(math.floor(tonumber(w) or 0), OmnyForever.PAGE_W)
  height = math.max(math.floor(tonumber(h) or 0), OmnyForever.PAGE_H)
  if not page then return end
  rule:SetWidth(width - 2 * PAD)
  laidOut = {}
  if drawn ~= shown or not page:IsVisible() then Tab.Refresh() return end
  shownView().Reflow()
  settleIn = SETTLE
end

-- Builds the Module Tab into `p`, the empty page below the Hub's tab row
-- (OmnyForever.RegisterModule's `tab`; called once, the first time it shows).
function Tab.Build(p)
  page = p
  Style.Fill(page, C.bg)
  local x = PAD
  for _, t in ipairs(SUB_TABS) do
    local b = Style.ViewButton(page, t.label, t.width, ROW_H)
    b:SetPoint("TOPLEFT", x, -ROW_Y)
    b:SetScript("OnClick", function()
      if t.key == "sessions" and shown ~= "sessions" then ns.SessionsView.Forget() end
      Tab.Show(t.key)
    end)
    buttons[t.key] = b
    x = x + t.width + 4
    local view = CreateFrame("Frame", nil, page)
    view:SetAllPoints()
    view:Hide()
    frames[t.key] = view
    ns[t.view].Build(view)
  end
  rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -ROW_Y - ROW_H)
  rule:SetHeight(1)
  buildConfirm()
  ns.FarmPicker.Build(page)
  ns.ExceptionList.Build(page)
  page.pages, page.subTabs = frames, buttons
  p.OmnyResize = Tab.Resize
  Tab.Resize(width, height)

  page.sinceRefresh = 0
  page:SetScript("OnUpdate", function(_, elapsed)
    if settleIn then
      settleIn = settleIn - elapsed
      if settleIn > 0 then return end
      settleIn, page.sinceRefresh = nil, REFRESH_EVERY
    end
    page.sinceRefresh = page.sinceRefresh + elapsed
    if page.sinceRefresh < REFRESH_EVERY then return end
    page.sinceRefresh = 0
    Tab.Refresh()
  end)
  page:SetScript("OnShow", function() -- the Hub shows the page right after building it
    hidePopups()
    ns.StockView.Forget()
    ns.StockView.Stale()
    Tab.Refresh()
  end)
end
