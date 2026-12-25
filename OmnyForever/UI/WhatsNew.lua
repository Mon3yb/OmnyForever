-- Omny Forever: the What's New window. After an update it opens once by
-- itself and shows what changed in each Loaded Module (their News.lua);
-- coloured words in the text open the page or setting they name. It waits
-- while the player is in combat or in an instance. /omny news and the
-- Overview open it by hand. Built the first time it opens.
local _, ns = ...

local Core = OmnyForever
local Style = Core.Style
local C = Style.COLOR
local News = ns.News

local WhatsNew = {}
ns.WhatsNew = WhatsNew

local CORE = "OmnyForever"
local WIDTH, MIN_H, MAX_H = 540, 190, 480
local TITLE_H, FOOT_H, PAD, BAR_W = 29, 44, 16, 4
local TEXT_W = WIDTH - 2 * PAD - BAR_W - 12
local WAIT = 5 -- seconds after login (or combat, or an instance) before it opens

local db -- OmnyForeverDB.whatsNew: { auto, seen = { [key] = version } }
local base = {} -- the seen versions as the session started: its news stays "new" until the next
local window, scroll, content, bar, older
local lines, viewH, contentH, offset = {}, 0, 0, 0
local showAll = false
local checks = {}

local function num(v) return tonumber(v) or 0 end

-- The Core and every registered Module with its version and news. A version the client cannot
-- tell counts as the newest entry's.
local function modules()
  local list = {}
  local function add(key, name, accent, addOn)
    local news = Core.News(key)
    local entries = news and news.entries
    local version = ns.AddOns.Version(addOn) or entries and entries[1] and entries[1][1] or "0"
    list[#list + 1] = { key = key, name = name, accent = accent, version = version, entries = entries }
  end
  for _, m in ipairs(Core.Modules()) do add(m.key, m.name, m.accent, CORE .. "_" .. m.key) end
  add(CORE, "Omny Forever", C.accent, CORE)
  return list
end

-- The setting ---------------------------------------------------------------------

function WhatsNew.Auto() return db ~= nil and db.auto end

-- Whether there is news the player has not opened yet.
function WhatsNew.Unread() return db ~= nil and #News.Sections(modules(), db.seen) > 0 end

function WhatsNew.SetAuto(on)
  db.auto = on and true or false
  for _, box in ipairs(checks) do box:SetTicked(db.auto) end
end

-- The tick box "Show after updates", in the window and in the Overview: both show the one setting.
function WhatsNew.Check(parent)
  local box = Style.Check(parent, WhatsNew.SetAuto)
  local label = Style.Text(box, "GameFontHighlightSmall", C.text)
  label:SetPoint("LEFT", box, "RIGHT", 7, 0)
  label:SetText("Show after updates")
  box:SetHitRectInsets(0, -118, -4, -4) -- the label is clickable too
  box:SetTicked(WhatsNew.Auto())
  checks[#checks + 1] = box
  return box
end

-- Links ---------------------------------------------------------------------------

local PULSE, PULSES = 0.8, 3
local glow

-- A border around `frame` that pulses for about two seconds.
local function highlight(frame)
  if not glow then
    glow = CreateFrame("Frame", nil, UIParent)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", "SetHeight" }, { "BOTTOMLEFT", "BOTTOMRIGHT", "SetHeight" },
      { "TOPLEFT", "BOTTOMLEFT", "SetWidth" }, { "TOPRIGHT", "BOTTOMRIGHT", "SetWidth" } }) do
      local t = Style.Rect(glow, C.accent, "OVERLAY")
      t:SetPoint(side[1]); t:SetPoint(side[2]); t[side[3]](t, 2)
    end
    glow:SetScript("OnUpdate", function(self, elapsed)
      self.time = self.time + elapsed
      if self.time >= PULSE * PULSES then self:Hide() return end
      self:SetAlpha(math.abs(math.sin(self.time / PULSE * math.pi)))
    end)
    glow:SetScript("OnHide", function(self) self:Hide() end) -- the page left: no rest of it on the next visit
  end
  glow:SetParent(frame)
  glow:ClearAllPoints()
  glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -4, 4)
  glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -4)
  glow:SetFrameLevel((frame:GetFrameLevel() or 0) + Style.LIFT) -- below a popup of the page, as a scroll bar
  glow.time = 0
  glow:SetAlpha(0)
  glow:Show()
end

-- Opens the page of Module `key` and there what its news target names, highlighted. A target
-- that is missing or fails leaves the player on the Module's page.
function Core.OpenNewsTarget(key, target)
  if window then window:SetFrameStrata("MEDIUM") end -- the Hub opens in front; this stays behind it
  Core.OpenHub(key == CORE and "Overview" or key)
  local news = Core.News(key)
  local open = news and news.targets[target]
  if not open then return end
  local ok, frame = pcall(open)
  if ok and type(frame) == "table" and frame.IsVisible and frame:IsVisible() then
    highlight(frame)
    return frame
  end
end

-- The window ------------------------------------------------------------------------

local function scrollTo(to)
  offset = math.max(0, math.min(to, contentH - viewH))
  scroll:SetVerticalScroll(offset)
  bar:SetView(offset, viewH, contentH, viewH)
end

local function createWindow()
  window = Style.Window(WIDTH, MIN_H, "What's New", { name = "OmnyForeverWhatsNew", strata = "DIALOG" })
  window:SetPoint("CENTER", 0, 40)
  tinsert(UISpecialFrames, "OmnyForeverWhatsNew") -- Escape closes it
  local logo = window.bar:CreateTexture(nil, "ARTWORK")
  logo:SetSize(18, 18)
  logo:SetPoint("LEFT", 12, 0)
  logo:SetTexture(Core.ICON)
  logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  window.titleText:ClearAllPoints()
  window.titleText:SetPoint("LEFT", logo, "RIGHT", 8, 0)

  local foot = CreateFrame("Frame", nil, window)
  foot:SetPoint("BOTTOMLEFT", 1, 1); foot:SetPoint("BOTTOMRIGHT", -1, 1); foot:SetHeight(FOOT_H)
  Style.Fill(foot, C.title)
  local rule = Style.Rect(foot, C.line, "BORDER")
  rule:SetPoint("TOPLEFT"); rule:SetPoint("TOPRIGHT"); rule:SetHeight(1)
  WhatsNew.Check(foot):SetPoint("LEFT", PAD, 0)
  local close = Style.Button(foot, "Close", 80, 24, function() window:Hide() end)
  close:SetPoint("RIGHT", -12, 0)
  older = Style.Button(foot, "Older news", 90, 24, function()
    showAll = not showAll
    WhatsNew.Refresh()
  end)
  older:SetPoint("RIGHT", close, "LEFT", -8, 0)

  scroll = CreateFrame("ScrollFrame", nil, window)
  scroll:SetPoint("TOPLEFT", PAD, -(TITLE_H + 6))
  scroll:SetPoint("BOTTOMRIGHT", -(PAD + BAR_W + 12), FOOT_H + 6)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta) scrollTo(offset - delta * 42) end)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(TEXT_W, 1)
  content:EnableMouse(true)
  content:SetHyperlinksEnabled(true)
  content:SetScript("OnHyperlinkClick", function(_, link)
    local key, target = News.Link(link)
    if key then Core.OpenNewsTarget(key, target) end
  end)
  scroll:SetScrollChild(content)
  bar = Style.ScrollBar(window, BAR_W, 100, scrollTo)
  bar:SetPoint("TOPRIGHT", -10, -(TITLE_H + 6))
  window.content, window.older = content, older
end

local function hexOf(color)
  local function byte(v) return math.floor(v * 255 + 0.5) end
  return string.format("%02x%02x%02x", byte(color[1]), byte(color[2]), byte(color[3]))
end

-- Draws the news: a heading per Module with its newest version, its lines, and any older versions
-- below with their number.
function WhatsNew.Refresh()
  local list = modules()
  local fresh, all = News.Sections(list, base), News.Sections(list)
  if #fresh == 0 then showAll = true end
  local sections = showAll and all or fresh
  local y, used = 8, 0
  local function put(text, font, color, x, gap)
    used = used + 1
    local fs = lines[used]
    if not fs then
      fs = Style.Text(content, "GameFontHighlight", C.text)
      fs:SetJustifyH("LEFT")
      fs:SetJustifyV("TOP")
      fs:SetSpacing(2)
      lines[used] = fs
    end
    fs:SetFontObject(font)
    fs:SetTextColor(color[1], color[2], color[3])
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", x, -y)
    fs:SetWidth(TEXT_W - x)
    fs:SetText(text)
    fs:Show()
    y = y + math.max(12, num(fs:GetStringHeight())) + gap
    return fs
  end
  for _, s in ipairs(sections) do
    local news = Core.News(s.key)
    local function has(target) return news.targets[target] ~= nil end
    for i, entry in ipairs(s.entries) do
      if i == 1 then
        put(s.name .. "  |cff" .. hexOf(C.dim) .. entry[1] .. "|r", GameFontNormal, s.accent, 0, 6)
      else
        put(entry[1], GameFontHighlightSmall, C.dim, 0, 4)
      end
      for n = 2, #entry do
        local top = y
        put(News.Text(entry[n], s.key, hexOf(s.accent), has), GameFontHighlight, C.text, 14, 5)
        local below = y
        y = top
        put("•", GameFontHighlight, C.dim, 3, 0)
        y = below
      end
      y = y + 3
    end
    y = y + 9
  end
  if #sections == 0 then put("No news yet.", GameFontHighlight, C.dim, 0, 8) end
  for i = used + 1, #lines do lines[i]:Hide() end

  contentH = y
  local chrome = TITLE_H + FOOT_H + 12
  local height = math.max(MIN_H, math.min(MAX_H, contentH + chrome))
  viewH = height - chrome
  window:SetHeight(height)
  content:SetHeight(contentH)
  older.label:SetText(showAll and "Only new" or "Older news")
  older:SetShown(#fresh > 0)
  scrollTo(0)
end

-- Opens the window on the news of this session's update, or on all news if there is none.
function WhatsNew.Open()
  if not db then return end
  if not window then createWindow() end
  showAll = false
  window:SetFrameStrata("DIALOG")
  window:Show()
  window:Raise()
  WhatsNew.Refresh()
  News.Read(modules(), db.seen)
  ns.Overview.RefreshNews()
end

-- Opening by itself --------------------------------------------------------------------

local waiter = CreateFrame("Frame")

local function busy() return InCombatLockdown() or (IsInInstance()) and true or false end

local function tryOpen()
  if not (db.auto and WhatsNew.Unread()) then
    waiter:UnregisterAllEvents()
  elseif busy() then -- leaving combat or an instance tries again
    waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
    waiter:RegisterEvent("PLAYER_ENTERING_WORLD")
  else
    waiter:UnregisterAllEvents()
    WhatsNew.Open()
  end
end

waiter:SetScript("OnEvent", function() C_Timer.After(WAIT, tryOpen) end)

-- At login, with the saved variables in place. fresh: the Core is new to this account.
function WhatsNew.Init(saved, fresh)
  db = saved
  db.seen = News.Start(modules(), db.seen, fresh)
  for key, version in pairs(db.seen) do base[key] = version end
  C_Timer.After(WAIT, tryOpen)
end

-- For /omny debug.
function WhatsNew.DebugLines(print)
  print("  What's New = " .. (db.auto and "opens after updates" or "off") .. (WhatsNew.Unread() and ", unread" or ""))
  for _, m in ipairs(modules()) do
    print(string.format("    %s %s, seen %s, at login %s, %s", m.key, m.version, tostring(db.seen[m.key]),
      tostring(base[m.key]), m.entries and #m.entries .. " entries" or "no news"))
  end
end
