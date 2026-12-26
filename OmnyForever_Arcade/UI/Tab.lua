-- Arcade: its Module Tab in the Omny Forever Hub, with six sub-tabs: Game night
-- (UI/Night.lua: the door to its window), Challenge (UI/Challenge.lua: one other player), Solo (UI/Solo.lua:
-- Solitaire and Practice), Scores (UI/Scores.lua) and Settings. More of them, and more switches in the
-- Settings, come from the wiring files (Tab.AddView, App.AddSetting).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Tab = {}
ns.Tab = Tab

local PAGE_W, PAGE_H = OmnyForever.PAGE_W, OmnyForever.PAGE_H -- the smallest page (838 x 489)
local PAD = Style.PAD
local TOP = 50 -- the views start below the sub-tabs
local SETTINGS_W = 560 -- a settings row's switch stays near its label
local TICK = 0.5 -- seconds between two refreshes
local ASK_EVERY, ASK_RAID_EVERY = 30, 60 -- seconds: who is ready does not go stale while the tab is open

local BUTTON_W = 104
-- { key, name, view = what has Build(page), Refresh(ticking) and Resize(w, h), still (not refreshed with every tick) }
local SETTINGS = {}
local VIEWS = { { key = "night", name = "Game night", view = ns.Night }, { key = "challenge", name = "Challenge", view = ns.Challenge },
  { key = "solo", name = "Solo", view = ns.Solo }, { key = "scores", name = "Scores", view = ns.Scores, still = true },
  { key = "settings", name = "Settings", view = SETTINGS, still = true } }
local SWITCHES = {
  { "dnd", "Do not disturb", "Declines every Challenge and invitation at once and tells you nothing of game nights. You can still challenge others." },
  { "strip", "Small sign for the game night", "While you are in one and its window is closed. Click opens it, right click offers a break." },
  { "sounds", "Sounds", "Sounds of the games, and one when somebody challenges you." },
  { "emotes", "Auto-emotes", "Your character cheers after a win and bows after a loss. Not in Practice." },
  { "share", "Share my scores", "Others with Omny Arcade can see your scores and your results in the daily." },
}

local page, view = nil, "night"
local views, buttons, switches = {}, {}, {}
local options, switchHead -- Solitaire's options (UI/SolitaireOptions.lua)
local status -- the Hub's line as last seen
local askedAt = 0
local badge -- on the button of the game night: how many there are in mine, else who has one

-- Settings ------------------------------------------------------------------------------------

-- One more switch in the Settings; App.AddSetting calls it.
function Tab.AddSwitch(key, name, text) SWITCHES[#SWITCHES + 1] = { key, name, text } end

function SETTINGS.Build()
  local frame = CreateFrame("Frame", nil, page)
  local function heading(text)
    local fs = Style.Heading(frame, text)
    fs:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
    return fs
  end
  local head = heading("Solitaire")
  head:SetPoint("TOPLEFT", 0, -2)
  options = ns.SolitaireOptions.Build(frame, SETTINGS_W)
  options:SetPoint("TOPLEFT", 0, -24)
  switchHead = heading("All games")
  switchHead:SetPoint("TOPLEFT", options, "BOTTOMLEFT", 0, -16)
  for i, def in ipairs(SWITCHES) do
    local row = Style.Row(frame, SETTINGS_W, def[2], def[3])
    row:SetPoint("TOPLEFT", switchHead, "BOTTOMLEFT", 0, -6 - (i - 1) * (Style.ROW_H + 4))
    local switch = Style.Switch(row, "", function(on) ns.App.SetSetting(def[1], on) end)
    switch:SetPoint("RIGHT", row.value, "RIGHT", 0, 0)
    switch:SetHitRectInsets(-6, -6, -6, -6)
    switches[def[1]] = switch
  end
  return frame
end

function SETTINGS.Refresh()
  for key, switch in pairs(switches) do switch:SetOn(ns.App.Setting(key)) end
  options:Refresh()
end

function SETTINGS.Resize(w, h) views.settings:SetSize(w, h) end

-- The page ---------------------------------------------------------------------------------------

local function buildHeader()
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -38)
  rule:SetPoint("TOPRIGHT", -PAD, -38)
  rule:SetHeight(1)
  for i, def in ipairs(VIEWS) do
    local b = Style.ViewButton(page, def.name, BUTTON_W, 20)
    b:SetPoint("TOPLEFT", PAD + (i - 1) * (BUTTON_W + 4), -14)
    b:SetScript("OnClick", function() Tab.Show(def.key) end)
    buttons[def.key] = b
  end
  badge = CreateFrame("Frame", nil, buttons.night)
  badge:SetHeight(14)
  badge:SetPoint("LEFT", buttons.night.label, "RIGHT", 5, 0)
  Style.Fill(badge, C.accent)
  badge.text = Style.Text(badge, "GameFontHighlightSmall", { 0.063, 0.125, 0.173 })
  badge.text:SetShadowOffset(0, 0)
  badge.text:SetPoint("CENTER")
end

local function refreshBadge()
  local t = ns.App.tables
  local T = t and (t:Table() or t:List()[1])
  local text = T and (t:Table() and tostring(#T.seats) or (Style.Short(T.host):match("^%S+") or ""):sub(1, 6)) or ""
  if badge.shown == text then return end
  badge.shown = text
  badge:SetShown(text ~= "")
  badge.text:SetText(text)
  local wide = math.floor(badge.text:GetStringWidth() or 8) + 8
  badge:SetWidth(wide)
  buttons.night.label:SetPoint("CENTER", text ~= "" and -math.floor(wide / 2) - 2 or 0, 1)
end

local function refresh(ticking)
  if not page or not page:IsVisible() then return end
  refreshBadge()
  for _, def in ipairs(VIEWS) do
    if def.key == view and not (ticking and def.still) then def.view.Refresh(ticking) end
  end
  local now = ns.App.Status()
  if now ~= status then
    status = now
    if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
  end
end

-- One more sub-tab, before the page is built: { key, name, view, still } as in VIEWS; before: the key of the one it
-- stands in front of ("scores").
function Tab.AddView(def)
  assert(not page, "the tab is built already")
  local at = #VIEWS + 1
  for i, other in ipairs(VIEWS) do if other.key == (def.before or "scores") then at = i end end
  table.insert(VIEWS, at, def)
end

-- Something the tab shows has changed.
function Tab.Refresh()
  refresh(false)
  ns.NightWindow.Refresh() -- it shows the same things
end

-- Shows the sub-tab of key ("night" for one there is not).
function Tab.Show(key)
  view = views[key] and key or "night"
  for name, frame in pairs(views) do
    frame:SetShown(name == view)
    buttons[name]:SetActive(name == view)
  end
  Tab.Refresh()
end

local function resize(w, h)
  w, h = math.max(PAGE_W, w) - 2 * PAD, math.max(PAGE_H, h) - TOP - PAD
  for _, def in ipairs(VIEWS) do def.view.Resize(w, h) end
  Tab.Refresh()
end

local function ask(quietly)
  askedAt = ns.Game.Now()
  ns.App.AskGroup(quietly)
end

function Tab.Build(p)
  page = p
  p.OmnyResize = resize
  buildHeader()
  for _, def in ipairs(VIEWS) do
    views[def.key] = def.view.Build(p)
    views[def.key]:SetPoint("TOPLEFT", PAD, -TOP)
  end
  local elapsed = 0
  p:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < TICK then return end
    elapsed = 0
    if ns.Game.Now() - askedAt >= (#ns.App.Members() > 4 and ASK_RAID_EVERY or ASK_EVERY) then ask(true) end
    refresh(true)
  end)
  p:SetScript("OnShow", function()
    ask()
    Tab.Refresh()
  end)
  ask()
  resize(PAGE_W, PAGE_H)
  Tab.Show(view)
end
