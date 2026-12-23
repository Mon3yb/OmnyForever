-- NeedyGreedy: the window of the Roll Session. Before the start: the item
-- (dropped here, or picked from the open loot window and the links of the
-- group's chat), the off-spec range and the time. Then the rolls as they
-- come: who is in front on top, Main and Off highest first, and below, in
-- red, every roll that does not count and why. Right-click on a roll decides
-- it by hand. Takes the Board look's scale, strata and maximum height; its
-- place is kept in NeedyGreedyDB.rollWindow. Closing it does not end a session.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local RollWindow = {}
ns.RollWindow = RollWindow

local W, PAD, ROW_H, HEAD_H, BUTTON_H = 324, 9, 17, 19, 24
local LIST_TOP = 90
local WARN = { 1, 0.45, 0.38 }
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"
local NO_ITEM = "Interface\\Icons\\INV_Misc_QuestionMark"
local SHOWN_MISSING = 40

local win, setup, live, primary, secondary, noteText
local rows, heads = {}, {}
local chosen -- the item link chosen for the next session
local offset, maxOffset = 0, 0

local function color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

local function itemName(link)
  return link and ((link:match("^(|c[^|]-)|H") or "") .. (link:match("|h%[(.-)%]|h") or link) .. "|r") or nil
end

local function tooltip(owner, fill)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    fill(self)
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function hint(owner, title, text)
  tooltip(owner, function()
    GameTooltip:AddLine(title, 1, 1, 1)
    GameTooltip:AddLine(text, 0.7, 0.7, 0.7, true)
  end)
end

-- Item button with the item's own tooltip.
local function itemButton(parent, size)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  b.holder = Style.Icon(b, size)
  b.holder:SetPoint("TOPLEFT")
  Style.Highlight(b, 0.3)
  function b:SetItem(link)
    self.link = link
    self.holder.icon:SetTexture(link and ns.Game.ItemIcon(ns.Drop.ItemID(link)) or NO_ITEM)
  end
  b:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  b:SetScript("OnLeave", ns.Game.HideItemTooltip)
  return b
end

-- Before the start ---------------------------------------------------------------------------

-- One of several values of a rule as a row of buttons.
local function choice(y, label, key, options)
  local text = Style.Text(setup, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD, -y - 5)
  text:SetText(label)
  local buttons = {}
  for i, o in ipairs(options) do
    local b = Style.ViewButton(setup, o[2], 52, 20)
    b:SetPoint("TOPLEFT", PAD + 76 + (i - 1) * 56, -y)
    b:SetScript("OnClick", function() ns.Rolls.SetRule(key, o[1]) end)
    buttons[i] = b
  end
  return function(rules)
    for i, o in ipairs(options) do buttons[i]:SetActive(rules[key] == o[1]) end
  end
end

local function createSetup()
  setup = CreateFrame("Frame", nil, win.body)
  setup:SetAllPoints()
  local slot = itemButton(setup, 36)
  slot:SetPoint("TOPLEFT", PAD, -PAD)
  local function drop()
    local link = ns.Group.CursorItem()
    if link then chosen = link; RollWindow.Refresh() end
  end
  slot:SetScript("OnReceiveDrag", drop)
  if slot.RegisterForClicks then slot:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  slot:SetScript("OnClick", function(_, button)
    if button == "RightButton" then chosen = nil; RollWindow.Refresh() else drop() end
  end)
  setup.slot = slot
  setup.name = Style.Text(setup, "GameFontNormal", C.text)
  setup.name:SetPoint("TOPLEFT", slot, "TOPRIGHT", 8, -4)
  setup.name:SetWidth(W - 2 * PAD - 50)
  setup.name:SetJustifyH("LEFT")
  setup.name:SetWordWrap(false)
  setup.hint = Style.Text(setup, "GameFontDisableSmall", C.dim)
  setup.hint:SetPoint("TOPLEFT", slot, "TOPRIGHT", 8, -22)

  local heading = Style.Heading(setup, "Loot window and links in chat")
  heading:SetPoint("TOPLEFT", PAD, -54)
  setup.items = {}
  for i = 1, 9 do
    local b = itemButton(setup, 30)
    b:SetPoint("TOPLEFT", PAD + (i - 1) * 34, -70)
    b:SetScript("OnClick", function(self) chosen = self.link; RollWindow.Refresh() end)
    setup.items[i] = b
  end
  setup.none = Style.Text(setup, "GameFontDisableSmall", C.faint)
  setup.none:SetPoint("TOPLEFT", PAD, -78)
  setup.none:SetText("Nothing yet. An item is not needed to start.")

  local main = Style.Text(setup, "GameFontHighlightSmall", C.dim)
  main:SetPoint("TOPLEFT", PAD, -115)
  main:SetText("Main spec")
  local range = Style.Text(setup, "GameFontHighlightSmall", C.text)
  range:SetPoint("TOPLEFT", PAD + 84, -115)
  range:SetText("/roll 100")
  setup.show = {
    choice(134, "Off spec", "off", { { false, "None" }, { 99, "/roll 99" }, { 50, "/roll 50" } }),
    choice(160, "Time", "seconds", { { 0, "No limit" }, { 15, "15 s" }, { 30, "30 s" }, { 60, "60 s" } }),
  }
  setup.height = 190
end

-- While it runs, and after ---------------------------------------------------------------------

local function rollTooltip(row)
  local s, r = ns.Rolls.Session(), row.roll
  if not (s and r) then return end
  GameTooltip:AddLine(Style.PlayerName(r.name, r.class), 1, 1, 1)
  for _, other in ipairs(s.rolls) do
    if other.key == r.key then
      GameTooltip:AddLine(string.format("%d (%d-%d)  %s", other.roll, other.low, other.high,
        ns.RollSession.IssueText(other) or "counts"), 0.8, 0.8, 0.8)
    end
  end
  local can = s:CanToggle(r)
  GameTooltip:AddLine(can == "out" and "Right-click: does not count" or can == "in" and "Right-click: count this roll"
    or "Can't count: another range. Ask for a new roll.", 0.55, 0.58, 0.63, true)
end

local function rowFrame(i)
  if rows[i] then return rows[i] end
  local row = CreateFrame("Button", nil, live.content)
  row:SetSize(W - 2 * PAD, ROW_H)
  row.fill = Style.Fill(row, { C.accent[1], C.accent[2], C.accent[3], 0.14 })
  Style.Highlight(row, 0.1)
  row.mark = Style.Text(row, "GameFontHighlightSmall", WARN)
  row.mark:SetPoint("LEFT", 4, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 18, 0)
  row.name:SetWidth(126)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.number = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.number:SetPoint("RIGHT", row, "LEFT", 176, 0)
  row.reason = Style.Text(row, "GameFontHighlightSmall", WARN)
  row.reason:SetPoint("RIGHT", -4, 0)
  if row.RegisterForClicks then row:RegisterForClicks("RightButtonUp") end
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" and self.roll then
      GameTooltip:Hide()
      ns.Rolls.Toggle(self.roll)
    end
  end)
  tooltip(row, rollTooltip)
  rows[i] = row
  return row
end

local function headFrame(i)
  if heads[i] then return heads[i] end
  local head = CreateFrame("Frame", nil, live.content)
  head:SetSize(W - 2 * PAD, HEAD_H)
  local fill = Style.Rect(head, C.title, "BACKGROUND")
  fill:SetPoint("TOPLEFT", 0, -1)
  fill:SetPoint("BOTTOMRIGHT", 0, 1)
  head.left = Style.Text(head, "GameFontNormalSmall", C.text)
  head.left:SetPoint("LEFT", 5, 0)
  head.right = Style.Text(head, "GameFontNormalSmall", C.dim)
  head.right:SetPoint("RIGHT", -4, 0)
  heads[i] = head
  return head
end

local function seek(to)
  offset = math.max(0, math.min(to, maxOffset))
  live.scroll:SetVerticalScroll(offset)
end

local function createLive()
  live = CreateFrame("Frame", nil, win.body)
  live:SetAllPoints()
  live.icon = itemButton(live, 28)
  live.icon:SetPoint("TOPLEFT", PAD, -PAD)
  live.name = Style.Text(live, "GameFontNormal", C.text)
  live.name:SetPoint("TOPLEFT", PAD + 36, -PAD)
  live.name:SetWidth(200)
  live.name:SetJustifyH("LEFT")
  live.name:SetWordWrap(false)
  live.rules = Style.Text(live, "GameFontDisableSmall", C.dim)
  live.rules:SetPoint("TOPLEFT", PAD + 36, -PAD - 16)
  live.clock = Style.Text(live, "GameFontNormal", C.accent)
  live.clock:SetPoint("TOPRIGHT", -PAD, -PAD)
  local track = Style.Rect(live, C.track, "BORDER")
  track:SetPoint("TOPLEFT", PAD, -42)
  track:SetSize(W - 2 * PAD, 2)
  live.track = track
  live.bar = Style.Rect(live, C.accent, "ARTWORK")
  live.bar:SetPoint("TOPLEFT", PAD, -42)
  live.bar:SetHeight(2)

  local banner = CreateFrame("Frame", nil, live)
  banner:SetPoint("TOPLEFT", PAD, -48)
  banner:SetSize(W - 2 * PAD, 36)
  Style.Fill(banner, { C.accent[1], C.accent[2], C.accent[3], 0.1 })
  local edge = Style.Rect(banner, C.accent, "ARTWORK")
  edge:SetPoint("TOPLEFT"); edge:SetPoint("BOTTOMLEFT"); edge:SetWidth(2)
  banner.title = Style.Text(banner, "GameFontNormal", C.accent)
  banner.title:SetPoint("TOPLEFT", 9, -5)
  banner.title:SetWidth(W - 2 * PAD - 18)
  banner.title:SetJustifyH("LEFT")
  banner.title:SetWordWrap(false)
  banner.sub = Style.Text(banner, "GameFontHighlightSmall", C.dim)
  banner.sub:SetPoint("TOPLEFT", 9, -21)
  banner:EnableMouse(true)
  tooltip(banner, function()
    local s = ns.Rolls.Session()
    if not s then return end
    local missing = s:Turnout(ns.Rolls.Roster()).missing
    GameTooltip:AddLine(#missing == 0 and "Everyone has rolled." or "No roll yet", 1, 1, 1)
    for i = 1, math.min(#missing, SHOWN_MISSING) do
      GameTooltip:AddLine(Style.PlayerName(missing[i].name, missing[i].class), 0.8, 0.8, 0.8)
    end
  end)
  live.banner = banner

  live.scroll = CreateFrame("ScrollFrame", nil, live)
  live.scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP)
  live.scroll:EnableMouseWheel(true)
  live.scroll:SetScript("OnMouseWheel", function(_, delta) seek(offset - delta * 3 * ROW_H) end)
  live.content = CreateFrame("Frame", nil, live.scroll)
  live.content:SetSize(W - 2 * PAD, 10)
  live.scroll:SetScrollChild(live.content)
end

-- The names of rolls, in class colours.
local function nameList(list, max)
  local parts = {}
  for i = 1, math.min(#list, max) do parts[i] = Style.PlayerName(list[i].name, list[i].class) end
  return table.concat(parts, ", ") .. (#list > max and (" +" .. (#list - max)) or "")
end

local function showClock(s, now)
  local left = s.endsAt and math.max(0, s.endsAt - now)
  local t = math.floor(s.open and (left and math.ceil(left) or now - s.startedAt) or 0)
  live.clock:SetText(s.open and string.format("%d:%02d", math.floor(t / 60), t % 60) or "Ended")
  local timed = s.open and left ~= nil
  live.track:SetShown(timed)
  live.bar:SetShown(timed and left > 0)
  if timed then live.bar:SetWidth(math.max(1, (W - 2 * PAD) * math.min(1, left / s.seconds))) end
end

local function showBanner(s, best, issues)
  local title
  if #best == 0 then title = s.open and "Waiting for rolls" or "No roll counts"
  elseif #best > 1 then title = "Tied at " .. best[1].roll .. ": " .. nameList(best, 2)
  else title = (s.open and "In front: " or STAR .. " ") .. nameList(best, 1) .. "  " .. best[1].roll end
  live.banner.title:SetText(title)
  local turnout = s:Turnout(ns.Rolls.Roster())
  local sub = turnout.rolled .. " of " .. turnout.total .. " rolled"
  if s.round > 1 then sub = "Tie-break after " .. s.tiedWith .. ", " .. sub end
  if #issues > 0 then sub = sub .. Style.Colored("   " .. #issues .. (#issues == 1 and " does" or " do") .. " not count", WARN) end
  live.banner.sub:SetText(sub)
end

-- The list: a heading and its rows per kind; returns its height.
local function showList(s, best, issues)
  local y, rowCount, headCount = 0, 0, 0
  local front, tries = {}, {}
  for _, r in ipairs(best) do front[r] = true end
  for _, r in ipairs(s.rolls) do tries[r.key] = (tries[r.key] or 0) + 1 end
  local function section(title, right, list, warn)
    headCount = headCount + 1
    local head = headFrame(headCount)
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", 0, -y)
    head.left:SetText(title .. "  " .. #list)
    color(head.left, warn and WARN or C.text)
    head.right:SetText(right)
    head:Show()
    y = y + HEAD_H
    for _, r in ipairs(list) do
      rowCount = rowCount + 1
      local row = rowFrame(rowCount)
      row.roll = r
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, -y)
      row.fill:SetShown(front[r] == true)
      row.mark:SetText(warn and "!" or (front[r] and #best == 1 and not s.open) and STAR or "")
      row.name:SetText(Style.PlayerName(r.name, r.class))
      row.number:SetText(tostring(r.roll))
      color(row.number, warn and C.dim or C.text)
      row.reason:SetText(warn and ns.RollSession.IssueText(r) or tries[r.key] > 1 and ("rolled " .. tries[r.key] .. "x") or "")
      row:Show()
      y = y + ROW_H
    end
    y = y + 3
  end
  section(s.off and "Main spec" or "Rolls", "/roll " .. ns.RollSession.MAIN, s:Standing("Main"))
  if s.off then section("Off spec", "/roll " .. s.off, s:Standing("Off")) end
  if #issues > 0 then section("Do not count", "right-click to count", issues, true) end
  for i = rowCount + 1, #rows do rows[i]:Hide() end
  for i = headCount + 1, #heads do heads[i]:Hide() end
  return y
end

-- Window ---------------------------------------------------------------------------------------

local function savePosition()
  local point, _, relPoint, x, y = win:GetPoint(1)
  if type(NeedyGreedyDB) == "table" then NeedyGreedyDB.rollWindow = { point = point, relPoint = relPoint, x = x, y = y } end
end

local function create()
  win = Style.Window(W, 300, "NeedyGreedy  |cffeff4faRoll session|r", { name = "NeedyGreedyRolls", onMoved = savePosition,
    onClose = function()
      local s = ns.Rolls.Session()
      if s and s.open and not s.demo then ns.App.Print("The Roll session goes on. /ng roll shows it again.") end
    end })
  local p = type(NeedyGreedyDB) == "table" and NeedyGreedyDB.rollWindow
  if type(p) == "table" and p.point then win:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else win:SetPoint("CENTER", UIParent, "CENTER", 260, 60) end
  createSetup()
  createLive()
  noteText = Style.Text(win.body, "GameFontHighlightSmall", C.dim)
  noteText:SetPoint("BOTTOMLEFT", PAD, PAD + BUTTON_H + 6)
  noteText:SetWidth(W - 2 * PAD)
  noteText:SetJustifyH("LEFT")
  noteText:SetWordWrap(false)
  primary = Style.PrimaryButton(win.body, "", 10, BUTTON_H, function() primary.act() end)
  primary:SetPoint("BOTTOMLEFT", PAD, PAD)
  secondary = Style.Button(win.body, "", 104, BUTTON_H, function() secondary.act() end)
  secondary:SetPoint("BOTTOMRIGHT", -PAD, PAD)
  local since = 0
  win:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < 0.1 then return end
    since = 0
    ns.Rolls.Tick()
    local s = ns.Rolls.Session()
    if s and s.open then showClock(s, ns.Game.Now()) end
  end)
end

-- first and second: { label, act }; without a second the first takes the whole width.
local function buttons(first, second)
  primary.label:SetText(first[1])
  primary.act = first[2]
  primary:SetWidth(W - 2 * PAD - (second and 110 or 0))
  secondary:SetShown(second ~= nil)
  if second then
    secondary.label:SetText(second[1])
    secondary.act = second[2]
  end
end

local function start(announce)
  local item = chosen
  chosen = nil
  offset = 0
  ns.Rolls.Start(item, announce)
end

local function refreshSetup()
  setup.slot:SetItem(chosen)
  setup.name:SetText(itemName(chosen) or "Roll for what?")
  setup.hint:SetText(chosen and "Right-click the icon to clear" or "Drop an item here or pick one below")
  local choices = ns.Rolls.Choices()
  for i, b in ipairs(setup.items) do
    b:SetShown(choices[i] ~= nil)
    if choices[i] then b:SetItem(choices[i]) end
  end
  setup.none:SetShown(#choices == 0)
  local rules = ns.Rolls.Rules()
  for _, show in ipairs(setup.show) do show(rules) end
  if ns.Group.InGroup() then
    buttons({ "Start and announce", function() start(true) end }, { "Only watch", function() start(false) end })
  else
    buttons({ "Start", function() start(false) end })
  end
  return setup.height
end

local function refreshLive(s, maxBody, footer)
  live.icon:SetItem(s.item)
  live.name:SetText(itemName(s.item) or "Roll")
  live.rules:SetText(s:RulesText())
  local best, issues = s:Leaders(), s:Issues()
  showClock(s, ns.Game.Now())
  showBanner(s, best, issues)
  local height = showList(s, best, issues)
  local shown = math.min(height, math.max(6 * ROW_H, maxBody - LIST_TOP - footer))
  live.content:SetHeight(height)
  live.scroll:SetSize(W - 2 * PAD, shown)
  maxOffset = math.max(0, height - shown)
  seek(offset)
  local new = { "New item", ns.Rolls.Clear }
  if s.open then buttons({ "Stop", ns.Rolls.Stop })
  elseif #best > 1 then buttons({ "Tie-break", ns.Rolls.TieBreak }, new)
  elseif #best == 1 and s.announce and not s.told then buttons({ "Announce winner", ns.Rolls.AnnounceWinner }, new)
  else buttons(new) end
  return LIST_TOP + shown
end

function RollWindow.Refresh()
  if not (win and win:IsShown()) then return end
  local look = ns.App.Look()
  win:SetScale(look.scale)
  win:SetFrameStrata(look.strata)
  local s = ns.Rolls.Session()
  if s then s:Tick(ns.Game.Now()) end
  local note = ns.Rolls.Note()
  if note then -- about the last announcement: first
  elseif s and ns.Rolls.HiddenLines() > 0 then note = "The game hid chat lines (boss fight): rolls may be missing."
  elseif s and s.open and ns.Group.Locked() then note = "Boss fight: the game hides rolls from AddOns." end
  noteText:SetText(note or "")
  local footer = PAD + BUTTON_H + 6 + (note and 18 or 0)
  setup:SetShown(s == nil)
  live:SetShown(s ~= nil)
  local screen = UIParent:GetHeight()
  local maxBody = (type(screen) == "number" and screen > 0 and screen or 768) * look.maxHeight / look.scale - 30
  local height = s and refreshLive(s, maxBody, footer) or refreshSetup()
  win:SetHeight(30 + height + footer)
end

function RollWindow.Open(item)
  if not win then create() end
  if item then chosen = item end
  offset = 0
  win:Show()
  RollWindow.Refresh()
end
