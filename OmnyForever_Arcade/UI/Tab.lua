-- Arcade: its Module Tab in the Omny Forever Hub, with three sub-tabs: Play
-- (UI/Play.lua: the posters and the panel of the chosen game), Scores
-- (UI/Scores.lua) and Settings.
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

local VIEWS = { { "play", "Play" }, { "scores", "Scores" }, { "settings", "Settings" } }
local SWITCHES = {
  { "dnd", "Do not disturb", "Declines every Challenge at once. You can still challenge others." },
  { "sounds", "Sounds", "Sounds of the games, and one when somebody challenges you." },
  { "emotes", "Auto-emotes", "Your character cheers after a win and bows after a loss. Not in Practice." },
  { "share", "Share my scores", "Others with Omny Arcade can see your scores and your results in the daily." },
}

local page, view = nil, "play"
local views, buttons, switches = {}, {}, {}
local options, switchHead -- Solitaire's options (UI/SolitaireOptions.lua)
local status -- the Hub's line as last seen
local askedAt = 0

-- Settings ------------------------------------------------------------------------------------

local function buildSettings()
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

local function refreshSettings()
  for key, switch in pairs(switches) do switch:SetOn(ns.App.Setting(key)) end
  options:Refresh()
end

-- The page ---------------------------------------------------------------------------------------

local function buildHeader()
  local rule = Style.Rect(page, C.line, "BORDER")
  rule:SetPoint("TOPLEFT", PAD, -38)
  rule:SetPoint("TOPRIGHT", -PAD, -38)
  rule:SetHeight(1)
  for i, def in ipairs(VIEWS) do
    local b = Style.ViewButton(page, def[2], 80, 20)
    b:SetPoint("TOPLEFT", PAD + (i - 1) * 84, -14)
    b:SetScript("OnClick", function() Tab.Show(def[1]) end)
    buttons[def[1]] = b
  end
end

local function refresh(ticking)
  if not page or not page:IsVisible() then return end
  if view == "play" then ns.Play.Refresh(ticking)
  elseif not ticking then
    if view == "scores" then ns.Scores.Refresh() else refreshSettings() end
  end
  local now = ns.App.Status()
  if now ~= status then
    status = now
    if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
  end
end

-- Something the tab shows has changed.
function Tab.Refresh() refresh(false) end

-- Shows sub-tab key ("play", "scores" or "settings").
function Tab.Show(key)
  view = views[key] and key or "play"
  for name, frame in pairs(views) do
    frame:SetShown(name == view)
    buttons[name]:SetActive(name == view)
  end
  Tab.Refresh()
end

local function resize(w, h)
  w, h = math.max(PAGE_W, w) - 2 * PAD, math.max(PAGE_H, h) - TOP - PAD
  ns.Play.Resize(w, h)
  ns.Scores.Resize(w, h)
  views.settings:SetSize(w, h)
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
  views.play, views.scores, views.settings = ns.Play.Build(p), ns.Scores.Build(p), buildSettings()
  for _, frame in pairs(views) do frame:SetPoint("TOPLEFT", PAD, -TOP) end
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
