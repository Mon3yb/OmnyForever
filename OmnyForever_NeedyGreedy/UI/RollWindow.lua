-- NeedyGreedy: the window of the Roll Session. Before the start: the item
-- (picked from the loot list, Core/LootList.lua, or dropped here), the
-- off-spec range and the time. A short list has large rows, a long one small
-- rows. The same for the rolls: up to MANY all stand in large rows; with more
-- only the best do, and the others stand small in two columns, so that a raid
-- of 40 fits. What fills the screen (MAX_SCREEN of it) scrolls, with a bar. Then the rolls as they
-- come: who is in front in large on top, Main and Off highest first, each
-- with a bar in class colour as long as the roll is high, and below every
-- roll that does not count and why. The last seconds count down 3, 2, 1. Right-click on a roll decides
-- it by hand. Takes the Board look's scale and strata; its
-- place is kept in NeedyGreedyDB.rollWindow. Closing it does not end a session.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local RollWindow = {}
ns.RollWindow = RollWindow

local W, PAD, ROW_H, ISSUE_H, HEAD_H, BUTTON_H = 360, 10, 22, 18, 20, 26
local IN = W - 2 * PAD
local LIST_TOP, EMPTY_H = 134, 40
local WARN = { 1, 0.45, 0.38 }
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"
local NO_ITEM = "Interface\\Icons\\INV_Misc_QuestionMark"
local SHOWN_MISSING = 40

local win, setup, live, primary, secondary, noteText
local MANY, TOP, SMALL_ROW, MAX_SCREEN, BAR_W = 10, 3, 15, 0.85, 11
local rows, smallRows, issueRows, heads = {}, {}, {}, {}
local chosen -- the loot list entry (its id) chosen for the next session; false: none, nil: the next one
local first = 0 -- the loot rows scrolled past
local FEW, BIG_H, SMALL_H, LIST_Y, RULES_H = 5, 32, 23, 76, 80
local offset, maxOffset = 0, 0
local listShown, listHeight, issuesAt = 0, 0, nil -- the rolls: height on screen, of all, where those that do not count start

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
  local text = Style.Text(setup.rules, "GameFontHighlightSmall", C.dim)
  text:SetPoint("TOPLEFT", PAD, -y - 5)
  text:SetText(label)
  local buttons = {}
  for i, o in ipairs(options) do
    local b = Style.ViewButton(setup.rules, o[2], 52, 20)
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
    if link then chosen = ns.Rolls.Pick(link).id; RollWindow.Refresh() end
  end
  slot:SetScript("OnReceiveDrag", drop)
  if slot.RegisterForClicks then slot:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  slot:SetScript("OnClick", function(_, button)
    if button == "RightButton" then chosen = false; RollWindow.Refresh() else drop() end
  end)
  setup.slot = slot
  setup.name = Style.Text(setup, "GameFontNormal", C.text)
  setup.name:SetPoint("TOPLEFT", slot, "TOPRIGHT", 8, -4)
  setup.name:SetWidth(IN - 50)
  setup.name:SetJustifyH("LEFT")
  setup.name:SetWordWrap(false)
  setup.hint = Style.Text(setup, "GameFontDisableSmall", C.dim)
  setup.hint:SetPoint("TOPLEFT", slot, "TOPRIGHT", 8, -22)

  setup.heading = Style.Text(setup, "GameFontNormalSmall", C.dim)
  setup.heading:SetPoint("TOPLEFT", PAD, -LIST_Y + 18)
  setup.help = Style.Text(setup, "GameFontHighlightSmall", C.faint)
  setup.help:SetPoint("TOPRIGHT", -PAD, -LIST_Y + 18)
  setup.help:SetText("right-click removes")
  setup.none = Style.Text(setup, "GameFontHighlightSmall", C.faint)
  setup.none:SetPoint("TOPLEFT", PAD, -LIST_Y - 4)
  setup.none:SetWidth(IN)
  setup.none:SetJustifyH("LEFT")
  setup.none:SetText("Open a corpse or link an item in the group's chat, and it stands here. You can also start without an item.")
  setup.list = CreateFrame("Frame", nil, setup)
  setup.list:SetPoint("TOPLEFT", PAD, -LIST_Y)
  setup.list:EnableMouseWheel(true)
  setup.list:SetScript("OnMouseWheel", function(_, delta) first = first - delta * 2; RollWindow.Refresh() end)
  setup.bar = Style.ListBar(setup, function(n) first = n; RollWindow.Refresh() end)
  setup.bar:SetPoint("TOPLEFT", setup.list, "TOPRIGHT", 4, 0)
  setup.rows = {}

  setup.rules = CreateFrame("Frame", nil, setup)
  setup.rules:SetSize(W, RULES_H)
  setup.show = {
    choice(0, "Off spec", "off", { { false, "None" }, { 99, "/roll 99" }, { 50, "/roll 50" } }),
    choice(26, "Time", "seconds", { { 0, "No limit" }, { 15, "15 s" }, { 30, "30 s" }, { 60, "60 s" } }),
  }
  local count = Style.Switch(setup.rules, "Count 3, 2, 1 in chat", function(on) ns.Rolls.SetRule("countdown", on) end)
  count:SetPoint("TOPLEFT", PAD + 76, -54)
  setup.show[3] = function(rules) count:SetOn(rules.countdown) end
end

-- One item of the loot list: icon, name in quality colour, and on the right who won it.
local function lootRow(i)
  if setup.rows[i] then return setup.rows[i] end
  local row = CreateFrame("Button", nil, setup.list)
  local back = Style.Rect(row, C.panel, "BACKGROUND")
  back:SetPoint("TOPLEFT", 0, -1); back:SetPoint("BOTTOMRIGHT", 0, 1)
  row.on = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.2 }, "BORDER")
  row.on:SetPoint("TOPLEFT", 0, -1); row.on:SetPoint("BOTTOMRIGHT", 0, 1)
  row.edge = Style.Rect(row, C.accent, "ARTWORK")
  row.edge:SetPoint("TOPLEFT", 0, -1); row.edge:SetPoint("BOTTOMLEFT", 0, 1); row.edge:SetWidth(3)
  Style.Highlight(row, 0.1)
  row.icon = Style.Icon(row, SMALL_H - 4)
  row.icon:SetPoint("LEFT", 6, 0)
  row.name = Style.Text(row, "GameFontHighlight", C.text)
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.right = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.right:SetPoint("RIGHT", -6, 0)
  row.right:SetWidth(120)
  row.right:SetJustifyH("RIGHT")
  row.right:SetWordWrap(false)
  if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" then
      if chosen == self.id then chosen = nil end
      ns.Game.HideItemTooltip()
      ns.Rolls.RemoveLoot(self.id)
    else
      chosen = self.id
      RollWindow.Refresh()
    end
  end)
  row:SetScript("OnEnter", function(self) ns.Game.ShowItemTooltip(self, self.link) end)
  row:SetScript("OnLeave", ns.Game.HideItemTooltip)
  setup.rows[i] = row
  return row
end

-- Shows the loot list in at most `room` of height; returns the height it takes.
local function showLoot(room)
  local list, left = ns.Rolls.LootRows()
  setup.heading:SetText(#list == 0 and "LOOT" or "LOOT  " .. left .. (left < #list and " of " .. #list or "") .. " TO ROLL FOR")
  setup.help:SetShown(#list > 0)
  setup.none:SetShown(#list == 0)
  setup.list:SetShown(#list > 0)
  local h = #list <= FEW and BIG_H or SMALL_H
  local shown = math.min(#list, math.max(FEW, math.floor(room / h)))
  first = math.max(0, math.min(first, #list - shown))
  local width = IN - (shown < #list and 11 or 0)
  for i = 1, shown do
    local e, row = list[first + i], lootRow(i)
    row.id, row.link = e.id, e.link
    row:SetSize(width, h)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 0, -(i - 1) * h)
    row.icon:SetSize(h - 4, h - 4)
    row.icon.icon:SetTexture(ns.Game.ItemIcon(ns.Drop.ItemID(e.link)))
    row.name:SetText(itemName(e.link))
    row.name:SetWidth(width - h - 16 - (e.done and 124 or e.from == "chat" and 44 or 0))
    row.right:SetText(e.done and (Style.PlayerName(e.done.name, e.done.class) .. "  " .. e.done.roll)
      or e.from == "chat" and "in chat" or "")
    row.on:SetShown(chosen == e.id)
    row.edge:SetShown(chosen == e.id)
    row:SetAlpha(e.done and chosen ~= e.id and 0.55 or 1)
    row:Show()
  end
  for i = shown + 1, #setup.rows do setup.rows[i]:Hide() end
  setup.list:SetSize(width, math.max(1, shown * h))
  setup.bar:SetView(first, math.max(1, shown), #list, math.max(1, shown * h))
  return #list == 0 and 32 or shown * h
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

-- { r, g, b } of a class, grey when it is not known.
local function classRGB(class)
  local hex = ns.Game.ClassColor(class)
  local r, g, b = (hex or ""):match("^%x%x(%x%x)(%x%x)(%x%x)$")
  if not r then return 0.5, 0.52, 0.56 end
  return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- What a roll that counts and one that does not have in common.
local function baseRow(height)
  local row = CreateFrame("Button", nil, live.content)
  row:SetSize(IN, height)
  if row.RegisterForClicks then row:RegisterForClicks("RightButtonUp") end
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" and self.roll then
      GameTooltip:Hide()
      ns.Rolls.Toggle(self.roll)
    end
  end)
  tooltip(row, rollTooltip)
  return row
end

local function rowFrame(i)
  if rows[i] then return rows[i] end
  local row = baseRow(ROW_H)
  local back = Style.Rect(row, C.panel, "BACKGROUND")
  back:SetPoint("TOPLEFT", 0, -1); back:SetPoint("BOTTOMRIGHT", 0, 1)
  row.bar = Style.Rect(row, { 1, 1, 1, 1 }, "BORDER")
  row.bar:SetPoint("TOPLEFT", 0, -1); row.bar:SetPoint("BOTTOMLEFT", 0, 1)
  row.edge = Style.Rect(row, C.accent, "ARTWORK")
  row.edge:SetPoint("TOPLEFT", 0, -1); row.edge:SetPoint("BOTTOMLEFT", 0, 1); row.edge:SetWidth(3)
  Style.Highlight(row, 0.1)
  row.rank = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.rank:SetPoint("RIGHT", row, "LEFT", 22, 0)
  row.name = Style.Text(row, "GameFontHighlight", C.text)
  row.name:SetPoint("LEFT", 30, 0)
  row.name:SetWidth(190)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.number = Style.Text(row, "GameFontHighlight", C.text)
  row.number:SetPoint("RIGHT", -8, 0)
  row.reason = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.reason:SetPoint("RIGHT", -48, 0)
  rows[i] = row
  return row
end

-- A roll in one of the two columns: rank, name, number, on a faint bar.
local function smallFrame(i)
  if smallRows[i] then return smallRows[i] end
  local row = baseRow(SMALL_ROW)
  row.bar = Style.Rect(row, { 1, 1, 1, 1 }, "BORDER")
  row.bar:SetPoint("TOPLEFT", 0, -1); row.bar:SetPoint("BOTTOMLEFT")
  Style.Highlight(row, 0.1)
  row.rank = Style.Text(row, "GameFontDisableSmall", C.faint)
  row.rank:SetPoint("RIGHT", row, "LEFT", 17, 0)
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 22, 0)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.number = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.number:SetPoint("RIGHT", -4, 0)
  row.reason = Style.Text(row, "GameFontNormalSmall", WARN)
  row.reason:SetPoint("RIGHT", -27, 0)
  smallRows[i] = row
  return row
end

local function issueFrame(i)
  if issueRows[i] then return issueRows[i] end
  local row = baseRow(ISSUE_H)
  Style.Highlight(row, 0.1)
  local mark = Style.Text(row, "GameFontNormalSmall", WARN)
  mark:SetPoint("LEFT", 14, 0)
  mark:SetText("!")
  row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.name:SetPoint("LEFT", 30, 0)
  row.name:SetWidth(130)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.reason = Style.Text(row, "GameFontHighlightSmall", WARN)
  row.reason:SetPoint("RIGHT", -44, 0)
  row.number = Style.Text(row, "GameFontHighlightSmall", C.dim)
  row.number:SetPoint("RIGHT", -8, 0)
  issueRows[i] = row
  return row
end

local function headFrame(i)
  if heads[i] then return heads[i] end
  local head = CreateFrame("Frame", nil, live.content)
  head:SetSize(IN, HEAD_H)
  head.left = Style.Text(head, "GameFontNormalSmall", C.dim)
  head.left:SetPoint("LEFT", 0, 0)
  head.right = Style.Text(head, "GameFontHighlightSmall", C.faint)
  head.right:SetPoint("RIGHT", 0, 0)
  heads[i] = head
  return head
end

local function seek(to)
  offset = math.max(0, math.min(to, maxOffset))
  live.scroll:SetVerticalScroll(offset)
  live.scrollBar:SetView(offset, math.max(1, listShown), listHeight, math.max(1, listShown))
end

local function createLive()
  live = CreateFrame("Frame", nil, win.body)
  live:SetAllPoints()
  live.icon = itemButton(live, 36)
  live.icon:SetPoint("TOPLEFT", PAD, -PAD)
  live.name = Style.Text(live, "GameFontNormal", C.text)
  live.name:SetPoint("TOPLEFT", PAD + 45, -PAD - 4)
  live.name:SetWidth(IN - 45 - 56)
  live.name:SetJustifyH("LEFT")
  live.name:SetWordWrap(false)
  live.rules = Style.Text(live, "GameFontHighlightSmall", C.dim)
  live.rules:SetPoint("TOPLEFT", PAD + 45, -PAD - 21)
  live.clock = Style.Text(live, "GameFontHighlightLarge", C.accent)
  live.clock:SetPoint("RIGHT", live, "TOPRIGHT", -PAD, -PAD - 18)
  -- 3, 2, 1: a red field in place of the clock that fades with each second.
  local count = CreateFrame("Frame", nil, live)
  count:SetSize(44, 36)
  count:SetPoint("TOPRIGHT", -PAD, -PAD)
  count.fill = Style.Fill(count, { 0.85, 0.16, 0.12, 1 })
  count.text = Style.Text(count, "GameFontHighlightHuge", { 1, 1, 1 })
  count.text:SetPoint("CENTER")
  count:Hide()
  live.count = count
  live.track = Style.Rect(live, C.track, "BORDER")
  live.track:SetPoint("TOPLEFT", PAD, -52)
  live.track:SetSize(IN, 3)
  live.bar = Style.Rect(live, C.accent, "ARTWORK")
  live.bar:SetPoint("TOPLEFT", PAD, -52)
  live.bar:SetHeight(3)

  -- Who is in front, in large.
  local hero = CreateFrame("Frame", nil, live)
  hero:SetPoint("TOPLEFT", PAD, -61)
  hero:SetSize(IN, 48)
  hero.fill = Style.Fill(hero, { 1, 1, 1, 1 })
  hero.edge = Style.Rect(hero, C.accent, "ARTWORK")
  hero.edge:SetPoint("TOPLEFT"); hero.edge:SetPoint("BOTTOMLEFT"); hero.edge:SetWidth(3)
  hero.label = Style.Text(hero, "GameFontNormalSmall", C.accent)
  hero.label:SetPoint("TOPLEFT", 12, -7)
  hero.name = Style.Text(hero, "GameFontHighlightLarge", C.text)
  hero.name:SetPoint("TOPLEFT", 12, -23)
  hero.name:SetWidth(IN - 80)
  hero.name:SetJustifyH("LEFT")
  hero.name:SetWordWrap(false)
  hero.number = Style.Text(hero, "GameFontNormalHuge", C.accent)
  hero.number:SetPoint("RIGHT", -12, 0)
  live.hero = hero

  local status = CreateFrame("Frame", nil, live)
  status:SetPoint("TOPLEFT", PAD, -113)
  status:SetSize(IN, 18)
  status.left = Style.Text(status, "GameFontHighlightSmall", C.dim)
  status.left:SetPoint("LEFT", 0, 0)
  status:EnableMouse(true)
  tooltip(status, function()
    local s = ns.Rolls.Session()
    if not s then return end
    local missing = s:Turnout(ns.Rolls.Roster()).missing
    GameTooltip:AddLine(#missing == 0 and "Everyone has rolled." or "No roll yet", 1, 1, 1)
    for i = 1, math.min(#missing, SHOWN_MISSING) do
      GameTooltip:AddLine(Style.PlayerName(missing[i].name, missing[i].class), 0.8, 0.8, 0.8)
    end
  end)
  live.status = status
  -- "! 4 do not count": hover lists them, a click goes there, a second one back up.
  local jump = CreateFrame("Button", nil, status)
  jump:SetPoint("TOPRIGHT")
  jump:SetSize(120, 18)
  status.right = Style.Text(jump, "GameFontHighlightSmall", WARN)
  status.right:SetPoint("RIGHT", 0, 0)
  Style.Highlight(jump, 0.1)
  jump:SetScript("OnClick", function() seek(offset == 0 and issuesAt or 0) end)
  tooltip(jump, function()
    local s = ns.Rolls.Session()
    GameTooltip:AddLine("These do not count", 1, 1, 1)
    for _, r in ipairs(s and s:Issues() or {}) do
      GameTooltip:AddLine(Style.PlayerName(r.name, r.class) .. "  " .. r.roll .. "  " .. Style.Colored(ns.RollSession.IssueText(r), WARN),
        0.8, 0.8, 0.8)
    end
  end)
  status.jump = jump
  live.empty = Style.Text(live, "GameFontHighlightSmall", C.faint)
  live.empty:SetPoint("TOPLEFT", PAD, -LIST_TOP - 10)

  live.scroll = CreateFrame("ScrollFrame", nil, live)
  live.scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP)
  live.scroll:EnableMouseWheel(true)
  live.scroll:SetScript("OnMouseWheel", function(_, delta) seek(offset - delta * 2 * ROW_H) end)
  live.content = CreateFrame("Frame", nil, live.scroll)
  live.content:SetSize(IN, 10)
  live.scrollBar = Style.ListBar(live, function(n) seek(n) end)
  live.scrollBar:SetPoint("TOPLEFT", live.scroll, "TOPRIGHT", 4, 0)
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
  local n = s:Counted(now)
  live.count:SetShown(n ~= nil)
  live.clock:SetShown(n == nil)
  if n then
    live.count.text:SetText(tostring(n))
    live.count.fill:SetVertexColor(0.85, 0.16, 0.12, 0.35 + 0.65 * (1 - (n - left)))
  end
  local t = math.floor(s.open and (left and math.ceil(left) or now - s.startedAt) or 0)
  live.clock:SetText(s.open and string.format("%d:%02d", math.floor(t / 60), t % 60) or "Ended")
  color(live.clock, s.open and C.accent or C.dim)
  local timed = s.open and left ~= nil
  live.track:SetShown(timed)
  live.bar:SetShown(timed and left > 0)
  if timed then
    local whole = s.seconds > 0 and s.seconds or ns.RollSession.COUNT
    live.bar:SetWidth(math.max(1, IN * math.min(1, left / whole)))
    if n then live.bar:SetVertexColor(0.85, 0.16, 0.12, 1) else live.bar:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1) end
  end
end

local function showHero(s, best, issues)
  local hero, r = live.hero, best[1]
  local label
  if #best == 0 then label = s.open and "ROLLS ARE OPEN" or "NOBODY WINS"
  elseif #best > 1 then label = #best .. " TIED"
  else
    label = (s.open and "IN FRONT" or "WINNER") .. (s.off and (r.kind == "Main" and " - MAIN SPEC" or " - OFF SPEC") or "")
  end
  if s.round > 1 then label = label .. " - TIE-BREAK AFTER " .. s.tiedWith end
  hero.label:SetText(label)
  hero.name:SetText(#best == 0 and Style.Colored(s.open and "Waiting for the first roll" or "No roll counts", C.dim)
    or (#best == 1 and not s.open and STAR .. " " or "") .. nameList(best, 2))
  hero.number:SetText(r and tostring(r.roll) or "")
  local strong = #best == 1 and not s.open
  hero.fill:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], strong and 0.22 or #best > 0 and 0.12 or 0.05)
  local turnout = s:Turnout(ns.Rolls.Roster())
  live.status.left:SetText(turnout.rolled .. " of " .. turnout.total .. " rolled")
  live.status.jump:SetShown(#issues > 0)
  live.status.right:SetText(#issues > 0 and ("! " .. #issues .. (#issues == 1 and " does" or " do") .. " not count") or "")
end

-- The list `width` wide: a heading and its rows per kind, all large, or
-- (`dense`) the best large and the others small in two columns; returns its height.
local function layList(s, best, issues, width, dense)
  local y, rowCount, smallCount, headCount = 0, 0, 0, 0
  local front, tries = {}, {}
  for _, r in ipairs(best) do front[r] = true end
  for _, r in ipairs(s.rolls) do tries[r.key] = (tries[r.key] or 0) + 1 end
  local function heading(left, right, warn)
    headCount = headCount + 1
    local head = headFrame(headCount)
    head:SetSize(width, HEAD_H)
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", 0, -y)
    head.left:SetText(left)
    color(head.left, warn and WARN or C.dim)
    head.right:SetText(right)
    head:Show()
    y = y + HEAD_H
  end
  local function place(row, r, x, top, w, h)
    row.roll = r
    row:SetSize(w, h)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", x, -top)
    row.number:SetText(tostring(r.roll))
    row:Show()
  end
  local function standing(title, max, kind, leads)
    local list = s:Standing(kind)
    if #list == 0 then return end
    heading(title .. "  " .. #list, "/roll " .. max)
    local large = not dense and #list or leads and math.min(#list, math.max(TOP, #best)) or 0
    local rank
    local top, half, columnW = y + large * ROW_H, math.ceil((#list - large) / 2), math.floor((width - 6) / 2)
    for i, r in ipairs(list) do
      if i == 1 or r.roll ~= list[i - 1].roll then rank = i end
      local red, green, blue = classRGB(r.class)
      local row
      if i <= large then
        rowCount = rowCount + 1
        row = rowFrame(rowCount)
        place(row, r, 0, y + (i - 1) * ROW_H, width, ROW_H)
        row.bar:SetVertexColor(red, green, blue, front[r] and 0.42 or 0.22)
        row.bar:SetWidth(math.max(1, (width - 40) * math.min(1, r.roll / max)))
        row.edge:SetShown(front[r] == true)
        -- On the bar the name is white: class colour on class colour is hard to read.
        row.name:SetText(r.name)
        color(row.number, front[r] and C.accent or C.text)
        row.reason:SetText(tries[r.key] > 1 and ("rolled " .. tries[r.key] .. "x") or "")
      else
        smallCount = smallCount + 1
        row = smallFrame(smallCount)
        local n = i - large - 1 -- down the left column, then down the right one
        place(row, r, n < half and 0 or columnW + 6, top + (n % half) * SMALL_ROW, columnW, SMALL_ROW)
        row.bar:SetVertexColor(red, green, blue, 0.13)
        row.bar:SetWidth(math.max(1, columnW * math.min(1, r.roll / max)))
        row.name:SetText(Style.PlayerName(r.name, r.class))
        row.name:SetWidth(columnW - 22 - (tries[r.key] > 1 and 36 or 28))
        row.reason:SetText(tries[r.key] > 1 and "!" or "")
      end
      row.rank:SetText(tostring(rank))
    end
    y = top + half * SMALL_ROW + 4
  end
  local main = #s:Standing("Main") > 0
  standing(s.off and "MAIN SPEC" or "ROLLS", ns.RollSession.MAIN, "Main", true)
  if s.off then standing("OFF SPEC", s.off, "Off", not main) end
  issuesAt = #issues > 0 and y or nil
  if #issues > 0 then
    heading("DO NOT COUNT  " .. #issues, "right-click to count", true)
    local h = dense and SMALL_ROW or ISSUE_H
    for i, r in ipairs(issues) do
      local row = issueFrame(i)
      place(row, r, 0, y, width, h)
      row.name:SetText(Style.PlayerName(r.name, r.class))
      row.reason:SetText(ns.RollSession.IssueText(r))
      y = y + h
    end
  end
  for i = rowCount + 1, #rows do rows[i]:Hide() end
  for i = smallCount + 1, #smallRows do smallRows[i]:Hide() end
  for i = #issues + 1, #issueRows do issueRows[i]:Hide() end
  for i = headCount + 1, #heads do heads[i]:Hide() end
  live.empty:SetShown(#s.rolls == 0)
  live.empty:SetText(#s.rolls == 0 and (s:RulesText() .. (s.open and ": rolls show up here." or ": nobody rolled.")) or "")
  return math.max(y, EMPTY_H)
end

-- The rolls in at most `room` of height; returns the height they take.
local function showList(s, best, issues, room)
  local dense = #s.rolls - #issues > MANY
  local height = layList(s, best, issues, IN, dense)
  if height > room and not dense then
    dense = true
    height = layList(s, best, issues, IN, dense)
  end
  local width = IN
  if height > room then
    width = IN - BAR_W
    height = layList(s, best, issues, width, dense)
  end
  listShown, listHeight = math.min(height, room), height
  live.content:SetSize(width, height)
  live.scroll:SetSize(width, listShown)
  maxOffset = height - listShown
  seek(offset)
  return listShown
end

-- Window ---------------------------------------------------------------------------------------

local function savePosition()
  -- By its top left corner: the window grows downwards as rolls come in.
  local point, relPoint, x, y = "TOPLEFT", "BOTTOMLEFT", win:GetLeft(), win:GetTop()
  if type(x) ~= "number" or type(y) ~= "number" then return end
  win:ClearAllPoints()
  win:SetPoint(point, UIParent, relPoint, x, y)
  if type(NeedyGreedyDB) == "table" then NeedyGreedyDB.rollWindow = { point = point, relPoint = relPoint, x = x, y = y } end
end

local function create()
  win = Style.Window(W, 300, "NeedyGreedy  |cffeff4faRoll session|r", { name = "NeedyGreedyRolls", onMoved = savePosition,
    onClose = function()
      if ns.Rolls.InDemo() then return ns.Rolls.EndDemo() end
      local s = ns.Rolls.Session()
      if s and s.open then ns.App.Print("The Roll session goes on. /ng roll shows it again.") end
    end })
  local p = type(NeedyGreedyDB) == "table" and NeedyGreedyDB.rollWindow
  if type(p) == "table" and p.point then win:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
  else win:SetPoint("TOPLEFT", UIParent, "CENTER", 120, 260) end
  createSetup()
  createLive()
  noteText = Style.Text(win.body, "GameFontHighlightSmall", C.dim)
  noteText:SetPoint("BOTTOMLEFT", PAD, PAD + BUTTON_H + 6)
  noteText:SetWidth(IN)
  noteText:SetJustifyH("LEFT")
  noteText:SetWordWrap(false)
  primary = Style.PrimaryButton(win.body, "", 10, BUTTON_H, function() primary.act() end)
  primary:SetPoint("BOTTOMLEFT", PAD, PAD)
  secondary = Style.Button(win.body, "", 104, BUTTON_H, function() secondary.act() end)
  secondary:SetPoint("BOTTOMRIGHT", -PAD, PAD)
  local since = 0
  win:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < 0.05 then return end
    since = 0
    local s = ns.Rolls.Session()
    if s and s.open then showClock(s, ns.Game.Now()) end
  end)
end

-- first and second: { label, act }; without a second the first takes the whole width.
local function buttons(first, second)
  primary.label:SetText(first[1])
  primary.act = first[2]
  primary:SetWidth(IN - (second and 110 or 0))
  secondary:SetShown(second ~= nil)
  if second then
    secondary.label:SetText(second[1])
    secondary.act = second[2]
  end
end

-- The chosen entry of the loot list; the first one still to roll for when none was chosen.
local function chosenEntry()
  if chosen == nil then
    local first = ns.Rolls.LootRows()[1]
    if first and not first.done then chosen = first.id end
  end
  return chosen and ns.Rolls.Loot():Get(chosen) or nil
end

local function start(announce)
  local entry = chosenEntry()
  chosen, offset = nil, 0
  ns.Rolls.Start(entry, announce)
end

local function refreshSetup(maxBody, footer)
  local entry = chosenEntry()
  setup.slot:SetItem(entry and entry.link)
  setup.name:SetText(entry and itemName(entry.link) or "Roll for what?")
  setup.hint:SetText(entry and "Next to roll for (right-click the icon: no item)" or "Pick an item below or drop one here")
  local height = LIST_Y + showLoot(maxBody - LIST_Y - 10 - RULES_H - footer) + 10
  setup.rules:ClearAllPoints()
  setup.rules:SetPoint("TOPLEFT", 0, -height)
  local rules = ns.Rolls.Rules()
  for _, show in ipairs(setup.show) do show(rules) end
  if ns.Group.InGroup() then
    buttons({ "Start and announce", function() start(true) end }, { "Only watch", function() start(false) end })
  else
    buttons({ "Start", function() start(false) end })
  end
  return height + RULES_H
end

local function refreshLive(s, maxBody, footer)
  live.icon:SetItem(s.item)
  live.name:SetText(itemName(s.item) or "Roll")
  live.rules:SetText(s:RulesText())
  local best, issues = s:Leaders(), s:Issues()
  showClock(s, ns.Game.Now())
  showHero(s, best, issues)
  local shown = showList(s, best, issues, math.max(5 * ROW_H, maxBody - LIST_TOP - footer))
  local _, left = ns.Rolls.LootRows()
  local new = { left > 0 and "Next item (" .. left .. ")" or "New item", function() first = 0; ns.Rolls.Clear() end }
  if s.open then buttons({ s:Counted(ns.Game.Now()) and "Stop now" or "Stop with 3, 2, 1", ns.Rolls.Stop })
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
  local maxBody = (type(screen) == "number" and screen > 0 and screen or 768) * MAX_SCREEN / look.scale - 30
  local height = s and refreshLive(s, maxBody, footer) or refreshSetup(maxBody, footer)
  win:SetHeight(30 + height + footer)
end

function RollWindow.Open(item)
  if not win then create() end
  if item then chosen = item end
  offset, first = 0, 0
  win:Show()
  RollWindow.Refresh()
end
