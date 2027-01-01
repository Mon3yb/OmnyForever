-- Omny Forever: the What's New window. After an update it opens once by
-- itself and shows what changed in each Loaded Module (their News.lua);
-- its link buttons open the page or setting they name. It waits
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
local WIDTH, ALONE_W, MAX_BODY = 720, 500, 414 -- alone: only one Module has news
local TITLE_H, FOOT_H, PAD, BAR_W = 29, 44, 16, 4
local RAIL_W, RAIL_ROW = 238, 56 -- the list of Modules; its rows get lower where there are many
local HERO_ICON = 58
local HERO_X = PAD + HERO_ICON + 16
local SOFT = { 0.765, 0.808, 0.855 }
local DARK = { 0.063, 0.125, 0.173 } -- on a button filled with an accent
local WAIT = 5 -- seconds after login (or combat, or an instance) before it opens

local db -- OmnyForeverDB.whatsNew: { auto, seen = { [key] = version } }
local base = {} -- the seen versions as the session started: its news stays "new" until the next
local window, scroll, content, bar, older, nextButton, counter, rail, hero
local railRows, rows, bigLinks, rowLinks = {}, {}, { used = 0 }, { used = 0 }
local notices = {} -- [line of the news] = its highlighted box
local viewH, contentH, offset, pageW = 0, 0, 0, 0
local showAll = false
local fresh, sections = {}, {} -- the news of this session's update; what the window shows (News.Sections)
local selected -- the key of the Module whose page shows
local read = {} -- [Module key] = true: its page was shown since the window opened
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

-- Whether an entry is news of this session's update.
local function isNew(key, entry) return base[key] ~= nil and News.Compare(entry[1], base[key]) > 0 end

-- Whether a section holds an entry from before it.
local function isOlder(s) return not isNew(s.key, s.entries[#s.entries]) end

local function hexOf(color)
  local function byte(v) return math.floor(v * 255 + 0.5) end
  return string.format("%02x%02x%02x", byte(color[1]), byte(color[2]), byte(color[3]))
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
-- Left the Modules with news, each with its icon and its headline; right the page of the
-- chosen one: its first news large, the others as rows. One Module alone has no list.

local function scrollTo(to)
  offset = math.max(0, math.min(to, contentH - viewH))
  scroll:SetVerticalScroll(offset)
  bar:SetView(offset, viewH, contentH, viewH)
end

local function paint(fs, color) fs:SetTextColor(color[1], color[2], color[3]) end

-- A wrapping text of the page, from its top left.
local function pageText(parent, template, color)
  local fs = Style.Text(parent, template, color)
  fs:SetJustifyH("LEFT")
  fs:SetJustifyV("TOP")
  fs:SetSpacing(2)
  return fs
end

local function textHeight(fs) return math.max(10, num(fs:GetStringHeight())) end

-- `color` from the left, fading out to the right.
local function wash(tex, color)
  local r, g, b = color[1], color[2], color[3]
  if tex.SetGradient and CreateColor
    and pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(r, g, b, 0.18), CreateColor(r, g, b, 0)) then return end
  tex:SetVertexColor(r, g, b, 0.08)
end

-- The link buttons of the page, reused. big: filled in the accent, below the large news; else
-- small beside a row's headline.
local function linkButton(big, link, accent, parent)
  local pool = big and bigLinks or rowLinks
  pool.used = pool.used + 1
  local b = pool[pool.used]
  if not b then
    if big then
      b = Style.PrimaryButton(content, "", 60, 24)
      b.label:SetFontObject(GameFontHighlightSmall)
      b.label:SetTextColor(DARK[1], DARK[2], DARK[3])
      b.label:SetShadowOffset(0, 0)
    else
      b = Style.Button(content, "", 60, 20)
    end
    b:SetScript("OnClick", function(self) Core.OpenNewsTarget(self.key, self.target) end)
    pool[pool.used] = b
  end
  b:SetParent(parent)
  b.key, b.target = selected, link.target
  b.label:SetText(link.label)
  if big then b.fill:SetVertexColor(accent[1], accent[2], accent[3], 1) else paint(b.label, accent) end
  b:SetWidth(math.floor(num(b.label:GetStringWidth()) + 0.5) + (big and 24 or 16))
  b:ClearAllPoints()
  b:Show()
  return b
end

local function createHero()
  hero = CreateFrame("Frame", nil, content)
  hero:SetPoint("TOPLEFT")
  hero.wash = Style.Fill(hero, { 1, 1, 1, 1 })
  local rule = Style.Rect(hero, C.line, "BORDER")
  rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
  hero.icon = Style.Icon(hero, HERO_ICON)
  hero.icon:SetPoint("CENTER", hero, "TOPLEFT", PAD + HERO_ICON / 2, -(PAD + HERO_ICON / 2))
  hero.edge = Style.Border(hero.icon, C.line, "OVERLAY")
  hero.icon.icon:ClearAllPoints() -- fills its frame at any size, for the way it opens
  hero.icon.icon:SetPoint("TOPLEFT", 1, -1); hero.icon.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  hero.who = Style.Text(hero, "GameFontHighlightSmall", C.text)
  hero.who:SetPoint("TOPLEFT", HERO_X, -PAD)
  hero.title = pageText(hero, "GameFontNormalHuge", C.text)
  hero.title:SetPoint("TOPLEFT", HERO_X, -(PAD + 16))
  hero.text = pageText(hero, "GameFontHighlight", SOFT)
end

-- Row i of the page: a news below the large one, or the heading of an older version.
local function rowFrame(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Frame", nil, content)
  r.fill = Style.Fill(r, C.panel)
  r.rule = Style.Rect(r, C.line, "BORDER")
  r.rule:SetPoint("BOTTOMLEFT"); r.rule:SetPoint("BOTTOMRIGHT"); r.rule:SetHeight(1)
  r.title = Style.Text(r, "GameFontHighlight", C.text)
  r.text = pageText(r, "GameFontHighlight", SOFT)
  r.text:SetPoint("TOPLEFT", PAD, -32)
  r.note = Style.Text(r, "GameFontHighlightSmall", C.dim)
  r.note:SetPoint("LEFT", PAD, 0)
  rows[i] = r
  return r
end

-- The lines of a section's new versions that carry a notice (Logic/News.lua).
local function noticesOf(s)
  local list = {}
  for _, entry in ipairs(s.entries) do
    for n = 2, #entry do
      if entry[n].notice and isNew(s.key, entry) then list[#list + 1] = entry[n] end
    end
  end
  return list
end

-- The highlighted box of a notice: an accent frame with its text and its switch.
local function noticeBox(line, accent)
  local box = notices[line]
  if box then return box end
  local own = Core.NewStyle({ accent = accent })
  box = CreateFrame("Frame", nil, content)
  own.Fill(box, { accent[1], accent[2], accent[3], 0.12 })
  own.Border(box, accent)
  local edge = own.Rect(box, accent)
  edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMLEFT"); edge:SetWidth(3)
  box.title = own.Text(box, "GameFontNormalLarge", accent)
  box.title:SetPoint("TOPLEFT", 14, -10)
  box.title:SetText(line[1])
  box.text = pageText(box, "GameFontHighlight", C.text)
  box.text:SetPoint("TOPLEFT", 14, -32)
  box.text:SetText(News.Plain(line[2]))
  box.switch = own.Switch(box, line.notice.label, function(on) line.notice.set(on) end)
  box.switch:SetPoint("BOTTOMLEFT", 14, 13)
  notices[line] = box
  return box
end

-- Draws the page of section `s`, `width` wide; returns its height.
local function drawPage(s, width)
  local news = Core.News(s.key)
  local function has(target) return news.targets[target] ~= nil end
  bigLinks.used, rowLinks.used = 0, 0
  selected = s.key

  local first = s.entries[1]
  local lead = first[2]
  local boxed = noticesOf(s)
  local textW = width - HERO_X - PAD
  wash(hero.wash, s.accent)
  hero.icon.icon:SetTexture(news.icon)
  hero.edge(s.accent[1], s.accent[2], s.accent[3])
  hero.who:SetText("|cff" .. hexOf(s.accent) .. s.name .. "|r  |cff" .. hexOf(C.dim) .. first[1]
    .. (isNew(s.key, first) and "" or ", seen before") .. "|r")
  hero.title:SetWidth(textW)
  hero.title:SetText(lead[1])
  local y = PAD + 16 + textHeight(hero.title) + 7
  hero.text:SetPoint("TOPLEFT", HERO_X, -y)
  hero.text:SetWidth(textW)
  hero.text:SetText(News.Plain(lead[2]))
  y = y + textHeight(hero.text)
  local x = HERO_X
  local links = News.Links(lead[2], has)
  for _, link in ipairs(links) do
    local b = linkButton(true, link, s.accent, hero)
    b:SetPoint("TOPLEFT", x, -(y + 11))
    x = x + b:GetWidth() + 6
  end
  if #links > 0 then y = y + 11 + 24 end
  y = math.max(y, PAD + HERO_ICON) + PAD
  hero:SetSize(width, y)

  for _, box in pairs(notices) do box:Hide() end
  for _, line in ipairs(boxed) do
    local box = noticeBox(line, s.accent)
    box.text:SetWidth(width - 2 * PAD - 28)
    local height = 32 + textHeight(box.text) + 12 + 16 + 13
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", PAD, -(y + 10))
    box:SetSize(width - 2 * PAD, height)
    box.switch:SetOn(line.notice.get() and true or false)
    local right = -12
    for _, link in ipairs(News.Links(line[2], has)) do
      local b = linkButton(false, link, s.accent, box)
      b:SetPoint("BOTTOMRIGHT", right, 11)
      right = right - b:GetWidth() - 5
    end
    box:Show()
    y = y + 10 + height
  end
  if #boxed > 0 then y = y + 10 end

  local used = 0
  local function row(height)
    local r = rows[used]
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 0, -y)
    r:SetSize(width, height)
    r:Show()
    y = y + height
  end
  local function note(text, asHeading)
    used = used + 1
    local r = rowFrame(used)
    r.title:Hide(); r.text:Hide(); r.note:Show()
    r.fill:SetShown(asHeading)
    r.note:SetText(text)
    row(26)
  end
  local function item(line)
    used = used + 1
    local r = rowFrame(used)
    r.title:Show(); r.text:Show(); r.note:Hide(); r.fill:Hide()
    r.title:ClearAllPoints()
    r.title:SetPoint("LEFT", r, "TOPLEFT", PAD, -20)
    r.title:SetText(line[1])
    r.text:SetWidth(width - 2 * PAD)
    r.text:SetText(News.Plain(line[2]))
    local right = -PAD
    local rowOf = News.Links(line[2], has)
    for i = #rowOf, 1, -1 do -- from the right edge
      local b = linkButton(false, rowOf[i], s.accent, r)
      b:SetPoint("TOPRIGHT", right, -10)
      right = right - b:GetWidth() - 5
    end
    row(32 + textHeight(r.text) + 11)
  end
  -- The notices of new versions stand in their boxes above.
  local function items(entry, from)
    for n = from, #entry do
      if not (entry[n].notice and isNew(s.key, entry)) then item(entry[n]) end
    end
  end
  items(first, 3)
  for i = 2, #s.entries do
    local entry = s.entries[i]
    note("|cff" .. hexOf(s.accent) .. entry[1] .. "|r   "
      .. (isNew(s.key, entry) and "You skipped this one, so it is new too" or "Seen before"), true)
    items(entry, 2)
  end
  if showAll and #fresh > 0 and not isOlder(s) then note("No older news for " .. s.name .. ".") end
  for i = used + 1, #rows do rows[i]:Hide() end
  for _, pool in ipairs({ bigLinks, rowLinks }) do
    for i = pool.used + 1, #pool do pool[i]:Hide() end
  end
  return y
end

-- The page comes in: the icon grows into its place, the news fade in one after the other.
local function animate(self, elapsed)
  self.time = self.time + elapsed
  local function part(delay, length) return math.max(0, math.min(1, (self.time - delay) / length)) end
  local grow = part(0, 0.22)
  hero.icon:SetSize(HERO_ICON * (0.7 + 0.3 * grow), HERO_ICON * (0.7 + 0.3 * grow))
  hero:SetAlpha(part(0, 0.22))
  for i, r in ipairs(rows) do r:SetAlpha(part(i * 0.045, 0.22)) end
  if self.time >= 0.22 + #rows * 0.045 then self:SetScript("OnUpdate", nil) end
end

local function railButton(i)
  local b = railRows[i]
  if b then return b end
  b = CreateFrame("Button", nil, rail)
  b.active = Style.Fill(b, { 0.145, 0.176, 0.220, 1 })
  Style.Highlight(b, 0.06)
  b.edge = Style.Rect(b, C.accent, "OVERLAY")
  b.edge:SetPoint("TOPLEFT"); b.edge:SetPoint("BOTTOMLEFT"); b.edge:SetWidth(3)
  local rule = Style.Rect(b, C.line, "BORDER")
  rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
  b.icon = Style.Icon(b, 30)
  b.name = Style.Text(b, "GameFontHighlightSmall")
  b.label = Style.Text(b, "GameFontHighlight", C.text) -- the headline
  for _, fs in ipairs({ b.name, b.label }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    fs:SetWidth(RAIL_W - 53 - 20)
  end
  b.dot = Style.Rect(b, C.accent, "OVERLAY")
  b.dot:SetSize(6, 6)
  b.dot:SetPoint("RIGHT", -9, 0)
  b:SetScript("OnClick", function(self) WhatsNew.Select(self.key) end)
  railRows[i] = b
  return b
end

-- The list of Modules and the button to the next one with unread news.
local function drawRail()
  local at, nextOne, nextAfter = 1, nil, nil
  for i, s in ipairs(sections) do if s.key == selected then at = i end end
  local height = math.min(RAIL_ROW, math.floor(MAX_BODY / math.max(1, #sections)))
  for i, s in ipairs(sections) do
    local b = railButton(i)
    local a, active = s.accent, i == at
    local unread = isNew(s.key, s.entries[1]) and not read[s.key]
    if unread then
      if i > at then nextAfter = nextAfter or s else nextOne = nextOne or s end
    end
    b.key = s.key
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 0, -(i - 1) * height)
    b:SetSize(RAIL_W - 1, height)
    b.active:SetShown(active)
    b.edge:SetVertexColor(a[1], a[2], a[3], active and 1 or 0.35)
    local size = math.min(30, height - 8)
    b.icon:SetSize(size, size)
    b.icon:ClearAllPoints()
    b.icon:SetPoint("CENTER", b, "LEFT", 28, 0)
    b.icon.icon:SetTexture(Core.News(s.key).icon)
    b.name:SetText(s.name)
    paint(b.name, a)
    b.name:SetPoint("BOTTOMLEFT", b, "LEFT", 53, 2)
    b.label:SetText(s.entries[1][2][1])
    paint(b.label, (unread or active) and C.text or SOFT)
    b.label:SetPoint("TOPLEFT", b, "LEFT", 53, 0)
    b.dot:SetVertexColor(a[1], a[2], a[3], 1)
    b.dot:SetShown(unread)
    b:Show()
  end
  for i = #sections + 1, #railRows do railRows[i]:Hide() end
  nextOne = nextAfter or nextOne
  nextButton:SetShown(nextOne ~= nil)
  nextButton.key = nextOne and nextOne.key
  if nextOne then nextButton.label:SetText("Next: " .. nextOne.name) end
end

-- Shows the page of Module `key`, or of the first one with a notice, or else with news.
function WhatsNew.Select(key)
  local s = sections[1]
  for i = #sections, 1, -1 do
    local section = sections[i]
    if section.key == key or not key and #noticesOf(section) > 0 then s = section end
  end
  if not s then return end
  read[s.key] = true
  contentH = drawPage(s, pageW)
  content:SetHeight(contentH)
  drawRail()
  scrollTo(0)
  content.time = 0
  content:SetScript("OnUpdate", animate)
  animate(content, 0)
  for _, line in ipairs(noticesOf(s)) do
    if line.notice.shown then line.notice.shown() end
  end
end

local function createWindow()
  window = Style.Window(WIDTH, 200, "What's New", { name = "OmnyForeverWhatsNew", strata = "DIALOG" })
  window:SetPoint("CENTER", 0, 40)
  tinsert(UISpecialFrames, "OmnyForeverWhatsNew") -- Escape closes it
  local logo = window.bar:CreateTexture(nil, "ARTWORK")
  logo:SetSize(18, 18)
  logo:SetPoint("LEFT", 12, 0)
  logo:SetTexture(Core.ICON)
  logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  window.titleText:ClearAllPoints()
  window.titleText:SetPoint("LEFT", logo, "RIGHT", 8, 0)
  counter = Style.Text(window.bar, "GameFontHighlightSmall", C.dim)
  counter:SetPoint("LEFT", window.titleText, "RIGHT", 8, 0)

  local foot = CreateFrame("Frame", nil, window)
  foot:SetPoint("BOTTOMLEFT", 1, 1); foot:SetPoint("BOTTOMRIGHT", -1, 1); foot:SetHeight(FOOT_H)
  Style.Fill(foot, C.title)
  local rule = Style.Rect(foot, C.line, "BORDER")
  rule:SetPoint("TOPLEFT"); rule:SetPoint("TOPRIGHT"); rule:SetHeight(1)
  WhatsNew.Check(foot):SetPoint("LEFT", PAD, 0)
  local close = Style.Button(foot, "Close", 60, 24, function() window:Hide() end)
  close:SetPoint("RIGHT", -12, 0)
  older = Style.Button(foot, "Older news", 80, 24, function()
    showAll = not showAll
    WhatsNew.Refresh(selected)
  end)
  older:SetPoint("RIGHT", close, "LEFT", -8, 0)
  nextButton = Style.PrimaryButton(foot, "", 150, 24, function(self) WhatsNew.Select(self.key) end)
  nextButton:SetPoint("RIGHT", older, "LEFT", -8, 0)

  rail = CreateFrame("Frame", nil, window)
  rail:SetPoint("TOPLEFT", 1, -TITLE_H)
  rail:SetPoint("BOTTOMLEFT", 1, FOOT_H + 1)
  rail:SetWidth(RAIL_W)
  Style.Fill(rail, C.panel)
  local edge = Style.Rect(rail, C.line, "BORDER")
  edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)

  scroll = CreateFrame("ScrollFrame", nil, window)
  scroll:SetPoint("BOTTOMRIGHT", -1, FOOT_H + 1)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta) scrollTo(offset - delta * 42) end)
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(1, 1)
  scroll:SetScrollChild(content)
  createHero()
  bar = Style.ScrollBar(window, BAR_W, 100, scrollTo)
  bar:SetPoint("TOPRIGHT", -2, -TITLE_H)
  window.content, window.older, window.next, window.rail, window.railRows, window.links = content, older, nextButton, rail, railRows, { big = bigLinks, row = rowLinks }
  window.notices = notices
end

-- Lays the window out for the news to show and opens the page of Module `key`: as high as the
-- longest page or the list needs, so that nothing jumps from page to page.
function WhatsNew.Refresh(key)
  local list = modules()
  fresh = News.Sections(list, base)
  if #fresh == 0 then showAll = true end
  sections = showAll and News.Sections(list) or fresh
  local alone = #sections == 1
  local width = alone and ALONE_W or WIDTH
  pageW = width - 2 - (alone and 0 or RAIL_W)
  scroll:SetPoint("TOPLEFT", alone and 1 or 1 + RAIL_W, -TITLE_H)
  content:SetWidth(pageW)
  rail:SetShown(not alone)
  counter:SetText(showAll and "all news" or #sections .. " updated")
  older.label:SetText(showAll and "Only new" or "Older news")
  older:SetShown(#fresh > 0)
  viewH = alone and 0 or math.min(RAIL_ROW, math.floor(MAX_BODY / math.max(1, #sections))) * #sections
  for _, s in ipairs(sections) do viewH = math.max(viewH, drawPage(s, pageW)) end
  viewH = math.min(viewH, MAX_BODY)
  window:SetSize(width, viewH + TITLE_H + FOOT_H + 1)
  -- Older news were asked for on a page that has none: the first page that has.
  if showAll and #fresh > 0 then
    local target
    for _, s in ipairs(sections) do
      if isOlder(s) and (s.key == key or not target) then target = s.key end
    end
    key = target or key
  end
  WhatsNew.Select(key)
end

-- Opens the window on the news of this session's update, or on all news if there is none.
function WhatsNew.Open()
  if not db then return end
  if not window then createWindow() end
  showAll, read = false, {}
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
