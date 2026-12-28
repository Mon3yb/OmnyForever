-- GoldDigger: the Session window (D1, D2 and D3 of the design page). Small,
-- shown only while the character has a Session, in one of two modes (kept
-- per account in GoldDiggerDB.compact; a right-click on the title bar or on
-- the bar, or /gd compact, switches):
--   normal (D1 + D2): the title bar with a square for the state and the zone
--     (accent while running, dim while paused) on the left, the running time
--     (dim) on the right. Below it the Rate big, "/ h" behind it, the Haul in
--     a row and a thin split bar of its parts; below a thin rule the loot
--     ticker, the last Loot Burst's 3 most valuable lines (the lower ones
--     fainter) and "+N more" for the rest; then a Pause / Resume button and
--     a Stop button.
--   compact (D3): one line, a stripe and a square for the state, the running
--     time, the Haul, the Rate in accent, two small buttons (pause / resume
--     and stop). As wide as its content.
-- While the clock stands (paused, or the character flagged Away) the window
-- says so in one place: a strip below the title bar (16 px, the window grows
-- by it), tinted in the state's colour (grey PAUSED, orange AWAY) with a
-- 2 px edge, "AWAY · clock stopped" and how long it has stood; the square
-- and the zone in that colour; the Rate, the Haul, the split bar and the
-- ticker without their coin and quality colours (dim, the bar in greys).
-- Paused, Resume is the filled accent button. The compact bar is tinted,
-- its stripe in the colour, "AWAY 0:30" in place of the square, its values dim.
-- In a dungeon the window has the switch "Auto reset instance" (App.AutoReset:
-- what it is as the character plays now, alone or in a group; none for a
-- member of someone else's group): a row above the buttons, in the compact
-- bar a button "R", filled while it is on.
-- After a dungeon was left (Dungeon Reset, App.ResetView) a second strip
-- counts down, asks or says what the game answered: in
-- the normal window below the title bar (and the state strip), 52 px with its
-- two buttons, 20 px without; in the compact one a 24 px line below the bar.
-- At its right LockedOut's Free Slots ("3/5 free", red at 0), when it runs.
-- From the Session's first dungeon on, with LockedOut (App.LimitView), the
-- window has its count against the hourly Limit: in the normal window a row
-- above the switch and the buttons, "Instances 3/5" left, "next free in
-- 12:34" right; in the compact bar "3/5" behind the Rate, the rest in its
-- tooltip. Red at the Limit.
-- With loot left for the mail (InstaYoink's Boss mail; App.MailValue) the
-- normal window has one more row above that one, "of which left for mail" and
-- its worth.
-- Movable (left button) by the title bar or the bar; the position is kept in
-- GoldDiggerDB.window (per account), the same for both modes.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local SessionWindow = {}
ns.SessionWindow = SessionWindow

local WIDTH, PAD, TITLE_H, BUTTON_H = 190, 8, 22, 20
local DOT = 8 -- the state square
local RATE_Y = -TITLE_H - PAD -- the Rate's top; GameFontHighlightLarge is about 16 px high
local HAUL_Y = RATE_Y - 22 -- the Haul row's top (small text, about 10 px)
local BAR_Y, BAR_H = HAUL_Y - 16, 4 -- the split bar
local HEIGHT = -BAR_Y + BAR_H + PAD + BUTTON_H + PAD -- D1, without the ticker (108 px)
-- The loot ticker: a rule RULE_GAP below the split bar, then one line per
-- line of the Loot Burst (at most Session.RECENT) and one "+N more" line.
-- With n lines the window is TICKER_TOP + n * LINE_H taller.
local RULE_GAP, LINE_GAP, LINE_H = 6, 3, 14
local RULE_Y = BAR_Y - BAR_H - RULE_GAP
local TICKER_TOP = RULE_GAP + 1 + LINE_GAP -- from the split bar's bottom to the first line
local LINE_ALPHA = { 1, 0.85, 0.7 } -- the most valuable line first
local VALUE_W = 70 -- the ticker's value column ("+12g 34s 56c" is about 62 px)
local LINE_ICON = 12 -- the icon in front of a ticker line (the item's, a coin for money)
local MONEY_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
-- The compact bar: its height, the stripe, the gaps, the buttons.
local COMPACT_H, STRIPE_W, GAP, ICON_BUTTON, BUTTON_GAP = 26, 3, 10, 18, 4
local EDGE = (COMPACT_H - ICON_BUTTON) / 2 -- px right of the stop button (as above and below it)
local DOT_X = 1 + STRIPE_W + 6 -- the square's left (the border is 1 px)
local RENDER_EVERY = 1 -- seconds between renders of the running time
local STRIP_H = 16 -- the state strip below the title bar while the clock stands
local SWITCH_H, SWITCH_ROW_H = 16, 22 -- the switch Auto reset instance; its row above the buttons with the gap below
local LIMIT_ROW_H, LIMIT_TEXT_H = 16, 10 -- LockedOut's row above the switch and the buttons, its text
local RESET_H, RESET_LINE_H, RESET_BUTTON_H = 52, 20, 18 -- the reset strip with buttons, without, its buttons
local RESET_BAR_H, RESET_BAR_BUTTON_H = 24, 16 -- the same below the compact bar, its content 1 px up, off the countdown's line
local ZONE_W = WIDTH - PAD - DOT - 6 - 8 - 46 - PAD -- the zone left of the time ("1:00:00" is about 40 px)

local frame, normal, bar
local dot, zoneText, timeText, rateText, haulText, splitBar, pauseButton, resumeButton, rule, strip, resetStrip, autoReset, limitRow, mailRow, body
local lines = {}

-- Position ----------------------------------------------------------------------------

local function savePosition()
  if type(GoldDiggerDB) ~= "table" then return end
  local point, _, relPoint, x, y = frame:GetPoint(1)
  GoldDiggerDB.window = { point = point, relPoint = relPoint, x = x, y = y }
end

-- The saved position, else the left side of the screen, a bit above the middle.
local function restorePosition()
  frame:ClearAllPoints()
  local p = type(GoldDiggerDB) == "table" and GoldDiggerDB.window
  if type(p) == "table" and type(p.point) == "string" then
    frame:SetPoint(p.point, UIParent, type(p.relPoint) == "string" and p.relPoint or p.point,
      tonumber(p.x) or 0, tonumber(p.y) or 0)
  else
    frame:SetPoint("LEFT", UIParent, "LEFT", 40, 120)
  end
end

-- `handle` (the title bar, the compact bar) moves the window with the left
-- button; a right-click on it switches between normal and compact.
local function makeHandle(handle)
  handle:EnableMouse(true)
  handle:RegisterForDrag("LeftButton")
  handle:SetScript("OnDragStart", function() frame:StartMoving() end)
  handle:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false) -- GoldDiggerDB keeps the position, not the layout cache
    savePosition()
  end)
  handle:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then ns.App.ToggleCompact() end
  end)
end

-- Content -----------------------------------------------------------------------------

local function money(copper)
  return Style.Coins(ns.Format.Money(copper))
end

-- One line of the ticker for a line of the Loot Burst (Session.Ticker):
-- a coin icon and "Money" for its money, an item's icon and its name in its
-- quality colour ("x2" for more than one); on the right what it added, "?"
-- while the item is not valued yet. The mouse over an item line shows the
-- item's tooltip.
local function fillLine(line, event, mono)
  line.link = not event.money and event.link or nil
  line.icon.icon:SetTexture(event.money and MONEY_ICON or ns.Game.ItemIcon(event.id))
  line.icon:Show()
  if event.money then
    line.name:SetText("Money")
    line.name:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  else
    local name, color = ns.Format.LinkName(event.link)
    name = (name or ("item " .. tostring(event.id))) .. (event.count > 1 and (" x" .. event.count) or "")
    line.name:SetText((color and not mono) and (color .. name .. "|r") or name)
    local c = mono and C.dim or C.text
    line.name:SetTextColor(c[1], c[2], c[3])
  end
  local value = event.money or event.value
  line.value:SetText(value and ("+" .. (mono and ns.Format.Money(value) or money(value))) or "?")
  local color = (value and not mono) and C.text or (value and C.dim or C.faint)
  line.value:SetTextColor(color[1], color[2], color[3])
end

-- The ticker's last line: "+6 more" and what they added together (faint),
-- "?" when nothing of them is valued but some wait for their value.
local function fillMore(line, more)
  line.link = nil
  line.icon:Hide() -- no single item; the name stays in line with the others
  line.name:SetText("+" .. more.lines .. " more")
  line.value:SetText((more.value > 0 or not more.unvalued) and ("+" .. money(more.value)) or "?")
  for _, text in ipairs({ line.name, line.value }) do text:SetTextColor(C.faint[1], C.faint[2], C.faint[3]) end
end

-- What the window says of the Session's clock: nil while it runs, else
-- { text, color, since }: "AWAY" (running, the character flagged Away) or
-- "PAUSED", and since when (Session.StoodSince; nil when not known).
local function standing(s)
  local since = ns.Session.StoodSince(s)
  if s.state ~= "running" then return { text = "PAUSED", color = C.dim, since = since } end
  if type(s.awayAt) == "number" then return { text = "AWAY", color = C.away, since = since } end
end

local function stoodFor(stand, now)
  return stand.since and now >= stand.since and ns.Format.Duration(now - stand.since) or nil
end

-- Money in its coin colours, or (`mono`, the clock stands) plain.
local function shownMoney(copper, mono)
  return mono and ns.Format.Money(copper) or money(copper)
end

-- Fills a reset strip (`r`, below the title or below the compact bar) with
-- what App.ResetView says: the text in its tone, at the right the seconds
-- until the next try or the Free Slots, the buttons (one filled in the
-- tone). `room`: the px the text and its right share (nil: as much as they
-- need); the Free Slots are shortened before the text is cut off.
local function fillReset(r, view, room)
  local c = C[view.tone]
  r.fill:SetVertexColor(c[1], c[2], c[3], 0.1)
  if r.edge then r.edge:SetVertexColor(c[1], c[2], c[3], 1) end
  r.text:SetText(view.text)
  r.text:SetTextColor(c[1], c[2], c[3])
  r.text:SetWidth(0) -- as wide as the text, to measure it
  local function fits()
    return not room or math.ceil(r.text:GetStringWidth() or 0) + 4 + math.ceil(r.right:GetStringWidth() or 0) <= room
  end
  local free, limit
  if view.slots then free, limit = ns.Slots.Free() end
  r.right:SetText(view.seconds and (view.seconds .. " s") or free and string.format("%d/%d free", free, limit) or "")
  if free and not fits() then r.right:SetText(string.format("%d/%d", free, limit)) end
  if room then r.text:SetWidth(room - math.ceil(r.right:GetStringWidth() or 0) - 4) end
  local rc = free == 0 and C.full or C.dim
  r.right:SetTextColor(rc[1], rc[2], rc[3])
  for key, b in pairs({ reset = r.reset, keep = r.keep }) do
    b:SetShown(view[key] ~= nil)
    if view[key] then b.label:SetText(view[key]) end
    local filled = view.filled == key
    b.paint:SetShown(filled)
    b.paint:SetVertexColor(c[1], c[2], c[3], 1)
    Style.LabelOn(b.label, filled)
  end
end

-- The 2 px line of the countdown along the strip's bottom, on a faint track;
-- `width`: the window's. The clock counts whole seconds, so the line is set
-- when the time left changes and glides on through that second (OnUpdate).
local function fillCountdown(r, view, width)
  local on = view.share ~= nil and view.share > 0
  r.left:SetShown(on)
  r.track:SetShown(on)
  if not on then r.share = nil; return end
  local full = width - r.inset - 1
  if r.share == view.share and r.full == full then return end
  local c = C[view.tone]
  r.left:SetVertexColor(c[1], c[2], c[3], 1)
  r.track:SetVertexColor(c[1], c[2], c[3], 0.2)
  r.share, r.full, r.speed = view.share, full, full / view.total
  r.length = full * view.share
  r.low = math.max(0, r.length - r.speed)
  r.left:SetWidth(math.max(1, r.length))
end

local function glide(r, elapsed)
  if not r.share or r.length <= r.low then return end
  r.length = math.max(r.low, r.length - r.speed * elapsed)
  r.left:SetWidth(math.max(1, r.length))
end

-- Shows the normal window's reset strip `top` px below the title bar;
-- returns its height, 0 when there is nothing to say.
local function renderReset(top)
  local view = ns.App.ResetView()
  resetStrip:SetShown(view ~= nil)
  if not view then resetStrip.share = nil; return 0 end
  fillReset(resetStrip, view, WIDTH - 2 * PAD)
  local h = view.reset and RESET_H or RESET_LINE_H
  resetStrip:ClearAllPoints()
  resetStrip:SetPoint("TOPLEFT", 0, -TITLE_H - top)
  resetStrip:SetPoint("TOPRIGHT", 0, -TITLE_H - top)
  resetStrip:SetHeight(h)
  local y = view.reset and -7 or -5
  resetStrip.text:SetPoint("TOPLEFT", PAD, y)
  resetStrip.right:SetPoint("TOPRIGHT", -PAD, y)
  fillCountdown(resetStrip, view, WIDTH)
  return h
end

-- The normal window: the title, the state strip while the clock stands, the
-- Rate, the Haul, the split bar and the ticker; as tall as D1 plus the
-- strips and the ticker's lines.
local function renderNormal(s, now, color)
  local stand = standing(s)
  local mono = stand ~= nil
  dot:SetVertexColor(color[1], color[2], color[3], 1)
  zoneText:SetText(type(s.zone) == "string" and s.zone or "GoldDigger")
  zoneText:SetTextColor(color[1], color[2], color[3])
  strip:SetShown(mono)
  local top = mono and STRIP_H or 0
  top = top + renderReset(top)
  body:ClearAllPoints()
  body:SetPoint("TOPLEFT", 0, -top)
  body:SetPoint("TOPRIGHT", 0, -top)
  if mono then
    local c = stand.color
    strip.fill:SetVertexColor(c[1], c[2], c[3], 0.15)
    strip.edge:SetVertexColor(c[1], c[2], c[3], 1)
    strip.word:SetText(stand.text)
    strip.word:SetTextColor(c[1], c[2], c[3])
    strip.since:SetText(stoodFor(stand, now) or "")
  end
  timeText:SetText(ns.Format.Duration(ns.Session.RunningTime(s, now)))
  rateText:SetText(shownMoney(ns.Session.Rate(s, now), mono))
  local rc = mono and C.dim or C.text
  rateText:SetTextColor(rc[1], rc[2], rc[3])
  haulText:SetText(shownMoney(ns.Session.Haul(s), mono))
  haulText:SetTextColor(rc[1], rc[2], rc[3])
  splitBar:SetSplit(ns.Session.Split(s))
  splitBar:SetMono(mono)
  local running = s.state == "running"
  pauseButton:SetShown(running)
  resumeButton:SetShown(not running)
  local shown, more = ns.Session.Ticker(s)
  for i, line in ipairs(lines) do
    if shown[i] then fillLine(line, shown[i], mono) end
    line:SetShown(shown[i] ~= nil)
  end
  local moreLine = lines[#lines]
  if more then fillMore(moreLine, more) end
  moreLine:SetShown(more ~= nil)
  local auto = ns.App.AutoReset()
  autoReset:SetShown(auto ~= nil)
  if auto ~= nil then autoReset:Set(auto) end
  local limit = ns.App.LimitView()
  limitRow:SetShown(limit ~= nil)
  if limit then
    local c = limit.full and C.full or C.dim
    for _, side in ipairs({ "left", "right" }) do
      limitRow[side]:SetText(limit[side])
      limitRow[side]:SetTextColor(c[1], c[2], c[3])
    end
    local y = PAD + BUTTON_H + (auto ~= nil and SWITCH_ROW_H or 0) + LIMIT_ROW_H - LIMIT_TEXT_H
    limitRow:ClearAllPoints()
    limitRow:SetPoint("BOTTOMLEFT", PAD, y)
    limitRow:SetPoint("BOTTOMRIGHT", -PAD, y)
  end
  local mailed = ns.App.MailValue()
  mailRow:SetShown(mailed ~= nil)
  if mailed then
    mailRow.right:SetText(shownMoney(mailed, mono))
    local y = PAD + BUTTON_H + (auto ~= nil and SWITCH_ROW_H or 0) + (limit and LIMIT_ROW_H or 0) + LIMIT_ROW_H - LIMIT_TEXT_H
    mailRow:ClearAllPoints()
    mailRow:SetPoint("BOTTOMLEFT", PAD, y)
    mailRow:SetPoint("BOTTOMRIGHT", -PAD, y)
  end
  local n = #shown + (more and 1 or 0)
  rule:SetShown(n > 0)
  frame:SetSize(WIDTH, HEIGHT + top + (limit and LIMIT_ROW_H or 0) + (mailed and LIMIT_ROW_H or 0)
    + (auto ~= nil and SWITCH_ROW_H or 0) + (n > 0 and (TICKER_TOP + n * LINE_H) or 0))
end

-- The strip below the compact bar; returns its width and height (0, 0 when
-- there is nothing to say). The window is as wide as the wider of the two.
local function renderBarReset()
  local r = bar.reset
  local view = ns.App.ResetView()
  r:SetShown(view ~= nil)
  if not view then r.share = nil; return 0, 0 end
  fillReset(r, view)
  local w = DOT_X + math.ceil(r.text:GetStringWidth() or 0) + GAP + math.ceil(r.right:GetStringWidth() or 0) + EDGE
  r.right:ClearAllPoints()
  if view.reset then
    for _, b in ipairs({ r.reset, r.keep }) do
      local bw = math.ceil(b.label:GetStringWidth() or 0) + 14
      b:SetWidth(bw)
      w = w + bw + BUTTON_GAP
    end
    r.right:SetPoint("RIGHT", r.reset, "LEFT", -6, 0)
    w = w + 6 - BUTTON_GAP
  else
    r.right:SetPoint("RIGHT", -EDGE - 2, 1)
    w = w + 2
  end
  return w, RESET_BAR_H, view
end

-- The compact bar: stripe, square (or the state and how long it has stood),
-- time, Haul, Rate, buttons; as wide as that.
local function renderCompact(s, now, color)
  local running = s.state == "running"
  local stand = standing(s)
  local mono = stand ~= nil
  local stripe = mono and stand.color or C.accent
  bar.stripe:SetVertexColor(stripe[1], stripe[2], stripe[3], 1)
  bar.tint:SetShown(mono)
  bar.dot:SetShown(not mono)
  bar.state:SetShown(mono)
  bar.time:ClearAllPoints()
  local lead = DOT
  if mono then
    bar.tint:SetVertexColor(stand.color[1], stand.color[2], stand.color[3], 0.10)
    local since = stoodFor(stand, now)
    bar.state:SetText(stand.text .. (since and (" " .. since) or ""))
    bar.state:SetTextColor(stand.color[1], stand.color[2], stand.color[3])
    bar.time:SetPoint("LEFT", bar.state, "RIGHT", 6, 0)
    lead = math.ceil(bar.state:GetStringWidth() or 0)
  else
    bar.dot:SetVertexColor(color[1], color[2], color[3], 1)
    bar.time:SetPoint("LEFT", bar.dot, "RIGHT", 6, 0)
  end
  bar.time:SetText(ns.Format.Duration(ns.Session.RunningTime(s, now)))
  bar.haul:SetText(shownMoney(ns.Session.Haul(s), mono))
  local hc = mono and C.dim or C.text
  bar.haul:SetTextColor(hc[1], hc[2], hc[3])
  bar.rate:SetText(shownMoney(ns.Session.Rate(s, now), mono) .. " / h")
  local rc = mono and C.dim or C.accent
  bar.rate:SetTextColor(rc[1], rc[2], rc[3])
  bar.pause.label:SetText(running and "II" or ">")
  local texts = 0
  for _, text in ipairs({ bar.time, bar.haul, bar.rate }) do texts = texts + math.ceil(text:GetStringWidth() or 0) end
  local auto = ns.App.AutoReset()
  bar.autoReset:SetShown(auto ~= nil)
  if auto ~= nil then bar.autoReset:Set(auto) end
  local limit, limitW = ns.App.LimitView(), 0
  bar.limit:SetShown(limit ~= nil)
  if limit then
    local c = limit.full and C.full or C.dim
    bar.limit.text:SetText(limit.short)
    bar.limit.text:SetTextColor(c[1], c[2], c[3])
    bar.limit.title, bar.limit.next = limit.left, limit.right
    local w = math.max(1, math.ceil(bar.limit.text:GetStringWidth() or 0))
    bar.limit:SetWidth(w)
    limitW = GAP + w
  end
  local resetW, resetH, resetView = renderBarReset()
  local buttons = (auto ~= nil and 3 or 2) * (ICON_BUTTON + BUTTON_GAP) - BUTTON_GAP
  local width = math.max(DOT_X + lead + 6 + texts + limitW + 3 * GAP + buttons + EDGE, resetW)
  if resetView then fillCountdown(bar.reset, resetView, width) end
  frame:SetSize(width, COMPACT_H + resetH)
end

local function render()
  local s = ns.App.Session()
  if not s then return end
  local compact = ns.App.Compact()
  normal:SetShown(not compact)
  bar:SetShown(compact)
  local stand = standing(s)
  local color = stand and stand.color or C.accent
  if compact then renderCompact(s, ns.Game.Now(), color) else renderNormal(s, ns.Game.Now(), color) end
end

-- The state strip below the title bar: a tinted fill, a 2 px edge in the
-- state's colour, "AWAY · clock stopped" and how long it has stood.
local function createStrip()
  strip = CreateFrame("Frame", nil, normal)
  strip:SetPoint("TOPLEFT", 0, -TITLE_H)
  strip:SetPoint("TOPRIGHT", 0, -TITLE_H)
  strip:SetHeight(STRIP_H)
  strip.fill = Style.Fill(strip, C.dim)
  strip.edge = Style.Rect(strip, C.dim)
  strip.edge:SetPoint("TOPLEFT", 1, 0)
  strip.edge:SetPoint("BOTTOMLEFT", 1, 0)
  strip.edge:SetWidth(2)
  strip.word = Style.Text(strip, "GameFontNormalSmall", C.dim)
  strip.word:SetPoint("LEFT", PAD, 0)
  strip.rest = Style.Text(strip, "GameFontHighlightSmall", C.dim)
  strip.rest:SetPoint("LEFT", strip.word, "RIGHT", 0, 0)
  strip.rest:SetText(" \194\183 clock stopped")
  strip.since = Style.Text(strip, "GameFontHighlightSmall", C.dim)
  strip.since:SetPoint("RIGHT", -PAD, 0)
  strip:Hide()
  frame.strip = strip
end

-- A reset strip on `parent`, not placed yet: a tinted fill inside the
-- window's border, an edge of `edge` px (0: none), the text and what stands
-- at its right, two buttons `buttonH` px high (each with a fill in the
-- strip's tone for the one that stands out) and the line of the countdown along the bottom, right of the edge.
local function newReset(parent, edge, buttonH)
  local r = CreateFrame("Frame", nil, parent)
  r.fill = Style.Rect(r, C.accent, "BACKGROUND")
  r.fill:SetPoint("TOPLEFT", 1, 0)
  r.fill:SetPoint("BOTTOMRIGHT", -1, 0)
  if edge > 0 then
    r.edge = Style.Rect(r, C.accent)
    r.edge:SetPoint("TOPLEFT", 1, 0)
    r.edge:SetPoint("BOTTOMLEFT", 1, 0)
    r.edge:SetWidth(edge)
  end
  r.inset = 1 + edge
  r.text = Style.Text(r, "GameFontHighlightSmall", C.accent)
  r.text:SetJustifyH("LEFT")
  r.text:SetWordWrap(false)
  r.right = Style.Text(r, "GameFontHighlightSmall", C.dim)
  local function button(onClick, line)
    local b = Style.Button(r, "", 10, buttonH, onClick)
    b.paint = Style.Fill(b, C.accent, "ARTWORK")
    local wash = Style.Rect(b, { 1, 1, 1, 0.12 }, "HIGHLIGHT")
    wash:SetAllPoints()
    b:SetScript("OnEnter", function(self) ns.Game.ShowTextTooltip(self, self.label:GetText() or "", { line }) end)
    b:SetScript("OnLeave", ns.Game.HideTooltip)
    return b
  end
  r.reset = button(function() ns.Game.HideTooltip(); ns.App.ResetDungeon() end,
    "Resets all of your instances, not only the last one.")
  r.keep = button(function() ns.Game.HideTooltip(); ns.App.KeepDungeon() end, "Resets nothing and closes this line.")
  r.left = Style.Rect(r, C.accent, "OVERLAY")
  r.left:SetPoint("BOTTOMLEFT", r.inset, 0)
  r.left:SetHeight(2)
  r.track = Style.Rect(r, C.accent)
  r.track:SetPoint("BOTTOMLEFT", r.inset, 0)
  r.track:SetPoint("BOTTOMRIGHT", -1, 0)
  r.track:SetHeight(2)
  r:SetScript("OnUpdate", glide)
  r:Hide()
  return r
end

-- The reset strip of the normal window: a line of text, the buttons below.
local function createResetStrip()
  resetStrip = newReset(normal, 0, RESET_BUTTON_H)
  local w = (WIDTH - 3 * PAD) / 2
  resetStrip.reset:SetWidth(w)
  resetStrip.reset:SetPoint("BOTTOMLEFT", PAD, 10)
  resetStrip.keep:SetWidth(w)
  resetStrip.keep:SetPoint("BOTTOMRIGHT", -PAD, 10)
  frame.resetStrip = resetStrip
end

local function createTitle()
  local title = CreateFrame("Frame", nil, normal)
  title:SetPoint("TOPLEFT"); title:SetPoint("TOPRIGHT"); title:SetHeight(TITLE_H)
  Style.Fill(title, C.title)
  makeHandle(title)
  frame.title = title
  dot = Style.Rect(title, C.accent, "OVERLAY")
  dot:SetSize(DOT, DOT)
  dot:SetPoint("LEFT", PAD, 0)
  frame.dot = dot
  timeText = Style.Text(title, "GameFontHighlightSmall", C.dim)
  timeText:SetPoint("RIGHT", -PAD, 0)
  zoneText = Style.Text(title, "GameFontNormalSmall", C.accent)
  zoneText:SetPoint("LEFT", dot, "RIGHT", 6, 0)
  frame.zone = zoneText
  zoneText:SetWidth(ZONE_W)
  zoneText:SetJustifyH("LEFT")
  zoneText:SetWordWrap(false)
  createStrip()
  createResetStrip()
  -- What is below the title bar, moved down by the strips while they show.
  body = CreateFrame("Frame", nil, normal)
  body:SetPoint("TOPLEFT")
  body:SetPoint("TOPRIGHT")
  body:SetHeight(1)
end

-- The Rate big with "/ h" behind it, the Haul row, the split bar.
local function createBody()
  rateText = Style.Text(body, "GameFontHighlightLarge", C.text)
  rateText:SetPoint("TOPLEFT", PAD, RATE_Y)
  frame.rate = rateText
  local perHour = Style.Text(body, "GameFontHighlightSmall", C.dim)
  perHour:SetPoint("BOTTOMLEFT", rateText, "BOTTOMRIGHT", 4, 1)
  perHour:SetText("/ h")
  local haulLabel = Style.Text(body, "GameFontHighlightSmall", C.dim)
  haulLabel:SetPoint("TOPLEFT", PAD, HAUL_Y)
  haulLabel:SetText("Haul")
  haulText = Style.Text(body, "GameFontHighlightSmall", C.text)
  haulText:SetPoint("TOPRIGHT", -PAD, HAUL_Y)
  splitBar = ns.SplitBar.New(body, WIDTH - 2 * PAD, BAR_H)
  splitBar:SetPoint("TOPLEFT", PAD, BAR_Y)
  frame.split = splitBar
end

-- The loot ticker below a thin rule: one line per line of the Loot Burst,
-- name left, value right, the lower ones fainter; then the "+N more" line.
local function createTicker()
  rule = Style.Rect(body, C.line)
  rule:SetPoint("TOPLEFT", PAD, RULE_Y)
  rule:SetPoint("TOPRIGHT", -PAD, RULE_Y)
  rule:SetHeight(1)
  frame.rule = rule
  for i = 1, ns.Session.RECENT + 1 do
    local line = CreateFrame("Frame", nil, body)
    line:SetPoint("TOPLEFT", PAD, BAR_Y - BAR_H - TICKER_TOP - (i - 1) * LINE_H)
    line:SetSize(WIDTH - 2 * PAD, LINE_H)
    line:SetAlpha(LINE_ALPHA[i] or 1) -- the "+N more" line is faint by its colour
    line.icon = Style.Icon(line, LINE_ICON)
    line.icon:SetPoint("LEFT")
    line.name = Style.Text(line, "GameFontHighlightSmall", C.text)
    line.name:SetPoint("LEFT", LINE_ICON + 4, 0)
    line.name:SetWidth(WIDTH - 2 * PAD - VALUE_W - 6 - LINE_ICON - 4)
    line.name:SetJustifyH("LEFT")
    line.name:SetWordWrap(false)
    line.value = Style.Text(line, "GameFontHighlightSmall", C.text)
    line.value:SetPoint("RIGHT")
    line.value:SetWidth(VALUE_W)
    line.value:SetJustifyH("RIGHT")
    line.value:SetWordWrap(false)
    line:EnableMouse(true)
    line:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
    line:SetScript("OnLeave", ns.Game.HideTooltip)
    line:Hide()
    lines[i] = line
  end
  frame.ticker = lines
end

-- What the switch Auto reset instance does, for its tooltip in both modes.
local function showResetTooltip(owner, on)
  ns.Game.ShowTextTooltip(owner, "Auto reset instance: " .. (on and "on" or "off"), {
    string.format("On: leaving a dungeon alive resets it after %d s. Keep or walking back in stops it.", ns.App.ResetDelay()),
    "After a death it only asks.",
    "In a group it is off until you switch it on, for that group.",
    "The game resets all of your instances at once." })
end

-- The switch Auto reset instance above the buttons: its label left, the
-- switch right; the whole row is clickable.
local function createAutoReset()
  autoReset = Style.Switch(normal, "", function(on)
    ns.Game.HideTooltip()
    ns.App.SetAutoReset(on)
  end)
  autoReset:SetPoint("BOTTOMRIGHT", -PAD, PAD + BUTTON_H + SWITCH_ROW_H - SWITCH_H)
  autoReset:SetHitRectInsets(-(WIDTH - 2 * PAD - 30), 0, -2, -2)
  local label = Style.Text(autoReset, "GameFontHighlightSmall", C.dim)
  label:SetPoint("RIGHT", autoReset, "RIGHT", -(WIDTH - 2 * PAD) + 110, 0)
  label:SetWidth(110)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(false)
  label:SetText("Auto reset instance")
  function autoReset:Set(on)
    self:SetOn(on)
    local c = on and C.text or C.dim
    label:SetTextColor(c[1], c[2], c[3])
  end
  autoReset:SetScript("OnEnter", function(self) showResetTooltip(self, self.on) end)
  autoReset:SetScript("OnLeave", ns.Game.HideTooltip)
  autoReset:Hide()
  frame.autoReset = autoReset
end

-- LockedOut's row: the count left, when the next slot frees up right.
local LIMIT_NOTE = "New instances this hour against the Limit, from LockedOut."

local function textRow()
  local row = CreateFrame("Frame", nil, normal)
  row:SetHeight(LIMIT_TEXT_H)
  row.left = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.left:SetPoint("LEFT")
  row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.right:SetPoint("RIGHT")
  row:Hide()
  return row
end

local function createLimit()
  limitRow, mailRow = textRow(), textRow()
  mailRow.left:SetText("of which left for mail")
  frame.limit, frame.mail = limitRow, mailRow
end

local function createButtons()
  local w = (WIDTH - 3 * PAD) / 2
  pauseButton = Style.Button(normal, "Pause", w, BUTTON_H, function() ns.App.TogglePause() end)
  pauseButton:SetPoint("BOTTOMLEFT", PAD, PAD)
  frame.pause = pauseButton
  -- Paused: Resume is the one thing to do, the filled accent button.
  resumeButton = Style.PrimaryButton(normal, "Resume", w, BUTTON_H, function() ns.App.TogglePause() end)
  resumeButton:SetPoint("BOTTOMLEFT", PAD, PAD)
  resumeButton:Hide()
  frame.resume = resumeButton
  frame.stop = Style.Button(normal, "Stop", w, BUTTON_H, function() ns.App.Stop() end)
  frame.stop:SetPoint("BOTTOMRIGHT", -PAD, PAD)
end

-- A small square button of the compact bar, its tooltip saying what it does.
local function iconButton(label, onClick, tooltip)
  local b = Style.Button(bar, label, ICON_BUTTON, ICON_BUTTON, onClick)
  b:SetScript("OnEnter", function(self) ns.Game.ShowTextTooltip(self, tooltip(), {}) end)
  b:SetScript("OnLeave", ns.Game.HideTooltip)
  return b
end

-- The compact bar (D3). FRIZQT has no pause or stop glyph: "II" / ">" and "X".
local function createCompact()
  bar = CreateFrame("Frame", nil, frame)
  bar:SetPoint("TOPLEFT")
  bar:SetPoint("TOPRIGHT")
  bar:SetHeight(COMPACT_H)
  makeHandle(bar)
  frame.compact = bar
  bar.stripe = Style.Rect(bar, C.accent)
  bar.stripe:SetPoint("TOPLEFT", 1, -1)
  bar.stripe:SetPoint("BOTTOMLEFT", 1, 1)
  bar.stripe:SetWidth(STRIPE_W)
  bar.dot = Style.Rect(bar, C.accent, "OVERLAY")
  bar.dot:SetSize(DOT, DOT)
  bar.dot:SetPoint("LEFT", DOT_X, 0)
  bar.tint = Style.Fill(bar, C.dim, "BORDER")
  bar.tint:Hide()
  bar.state = Style.Text(bar, "GameFontNormalSmall", C.dim)
  bar.state:SetPoint("LEFT", DOT_X, 0)
  bar.state:Hide()
  bar.time = Style.Text(bar, "GameFontHighlightSmall", C.dim)
  bar.time:SetPoint("LEFT", bar.dot, "RIGHT", 6, 0)
  bar.haul = Style.Text(bar, "GameFontHighlightSmall", C.text)
  bar.haul:SetPoint("LEFT", bar.time, "RIGHT", GAP, 0)
  bar.rate = Style.Text(bar, "GameFontHighlightSmall", C.accent)
  bar.rate:SetPoint("LEFT", bar.haul, "RIGHT", GAP, 0)
  bar.stop = iconButton("X", function() ns.App.Stop() end, function() return "Stop and save the Session" end)
  bar.stop:SetPoint("RIGHT", -EDGE, 0)
  bar.pause = iconButton("II", function() ns.App.TogglePause() end, function()
    local s = ns.App.Session()
    return s and s.state == "paused" and "Resume the Session" or "Pause the Session"
  end)
  bar.pause:SetPoint("RIGHT", bar.stop, "LEFT", -BUTTON_GAP, 0)
  -- LockedOut's count behind the Rate, "3/5"; the rest in its tooltip. It
  -- moves and switches the window as the bar under it does.
  local limit = CreateFrame("Frame", nil, bar)
  makeHandle(limit)
  limit:SetHeight(COMPACT_H - 2)
  limit:SetPoint("LEFT", bar.rate, "RIGHT", GAP, 0)
  limit.text = Style.Text(limit, "GameFontHighlightSmall", C.dim)
  limit.text:SetPoint("LEFT")
  limit:SetScript("OnEnter", function(self)
    local lines = { LIMIT_NOTE }
    if self.next and self.next ~= "" then table.insert(lines, 1, self.next) end
    ns.Game.ShowTextTooltip(self, self.title or "", lines)
  end)
  limit:SetScript("OnLeave", ns.Game.HideTooltip)
  limit:Hide()
  bar.limit = limit
  -- Auto reset instance: "R", filled while it is on.
  local auto = Style.Button(bar, "R", ICON_BUTTON, ICON_BUTTON, function(self)
    ns.Game.HideTooltip()
    ns.App.SetAutoReset(not self.on)
  end)
  auto.paint = Style.Fill(auto, C.accent, "ARTWORK")
  function auto:Set(on)
    self.on = on
    self.paint:SetShown(on)
    Style.LabelOn(self.label, on, C.faint)
  end
  auto:SetScript("OnEnter", function(self) showResetTooltip(self, self.on) end)
  auto:SetScript("OnLeave", ns.Game.HideTooltip)
  auto:SetPoint("RIGHT", bar.pause, "LEFT", -BUTTON_GAP, 0)
  auto:Hide()
  bar.autoReset = auto
  -- The reset strip below the bar: all in one line.
  local r = newReset(bar, STRIPE_W, RESET_BAR_BUTTON_H)
  r:SetPoint("TOPLEFT", bar, "BOTTOMLEFT")
  r:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT")
  r:SetHeight(RESET_BAR_H)
  r.text:SetPoint("LEFT", DOT_X, 1)
  r.keep:SetPoint("RIGHT", -EDGE, 1)
  r.reset:SetPoint("RIGHT", r.keep, "LEFT", -BUTTON_GAP, 0)
  bar.reset = r
  bar:Hide()
end

local function create()
  frame = CreateFrame("Frame", "GoldDiggerSessionWindow", UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:Hide()
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line, "OVERLAY")
  normal = CreateFrame("Frame", nil, frame)
  normal:SetAllPoints()
  frame.normal = normal
  createTitle()
  createBody()
  createTicker()
  createButtons()
  createAutoReset()
  createLimit()
  createCompact()
  frame.sinceRender = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    frame.sinceRender = frame.sinceRender + elapsed
    if frame.sinceRender < RENDER_EVERY then return end
    frame.sinceRender = 0
    render()
  end)
  frame:SetScript("OnShow", restorePosition)
end

-- Shows the window with the character's Session (normal or compact), or
-- hides it when there is none.
function SessionWindow.Refresh()
  if not ns.App.Session() then
    if frame then frame:Hide() end
    return
  end
  if not frame then create() end
  frame:Show()
  render()
end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
-- The window's place in the Core's layout editor (no scale of its own: its
-- position is in UIParent units as saved). Its size: the window as it shows
-- now; without a Session the normal window with the whole ticker (the
-- details hanging below it), or the compact bar. The editor draws its
-- stand-in: no Session is started, the window does not open.
SessionWindow.ANCHOR = "GoldDigger.Session"
local DEFAULT = { point = "LEFT", relPoint = "LEFT", x = 40, y = 120 }

function SessionWindow.AnchorSize()
  if frame and frame:IsShown() then
    local w, h = frame:GetWidth(), frame:GetHeight()
    if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then return w, h end
  end
  if ns.App.Compact() then return WIDTH, COMPACT_H end
  return WIDTH, HEIGHT + TICKER_TOP + (ns.Session.RECENT + 1) * LINE_H
end

function SessionWindow.AnchorRead()
  local p = type(GoldDiggerDB) == "table" and GoldDiggerDB.window
  if type(p) ~= "table" or type(p.point) ~= "string" then return nil end
  return { point = p.point, relPoint = type(p.relPoint) == "string" and p.relPoint or p.point,
    x = tonumber(p.x) or 0, y = tonumber(p.y) or 0 }
end

function SessionWindow.AnchorDefault()
  return { point = DEFAULT.point, relPoint = DEFAULT.relPoint, x = DEFAULT.x, y = DEFAULT.y }
end

-- Saves position p (UIParent units; nil: the default place) and moves the window there.
function SessionWindow.AnchorSave(p)
  if type(GoldDiggerDB) == "table" then
    GoldDiggerDB.window = p and { point = p.point, relPoint = p.relPoint or p.point, x = p.x or 0, y = p.y or 0 } or nil
  end
  if frame then restorePosition() end
end

if OmnyForever and OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(SessionWindow.ANCHOR, {
    module = "GoldDigger",
    label = "Session window",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = SessionWindow.AnchorSize,
    read = SessionWindow.AnchorRead,
    default = SessionWindow.AnchorDefault,
    save = SessionWindow.AnchorSave,
  })
end
