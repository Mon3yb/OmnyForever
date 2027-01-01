-- DingDong: the Announcements on screen.
--   Note    a small window with Done, Later and the x; stays until answered (3 at once)
--   Toast   a strip at the right edge, 10 s (the mouse holds it); click = done,
--           right-click = later
--   Banner  big text near the top, click-through, 6 s; one at a time
--   List    "To do here": what was put away or ran out and is still Due here;
--           click = done, right-click = later. A Reminder on profession
--           cooldowns has a row for each that is ready, as far as there is room.
-- For a profession cooldown a click puts away instead: using it is what counts.
-- Announce.Show(notes, toasts, banner, list, ...) draws lists of Reminders. Answers
-- go to ns.App.Answer(id, "Done" | "Later" | "Away"); a Toast or Banner that
-- runs out answers "Away". Every frame is moved with the Hub's Move… and Edit
-- layout; its place is in DingDongDB.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Announce = {}
ns.Announce = Announce

Announce.TOAST_SECONDS, Announce.BANNER_SECONDS = 10, 6
local NOTES, TOASTS, ROWS = 3, 5, 8
local NOTE_W, NOTE_H, TOAST_W, TOAST_H, LIST_W, ROW_H, HEAD_H = 310, 108, 260, 46, 212, 22, 24
local BANNER_W, BANNER_H, NAMES, NAME_H = 700, 70, 2, 13

local holders, restore = {}, {}

local function anchor(key, label, w, h, point, y)
  restore[key] = OmnyForever.RegisterWindowAnchor("DingDong", key, label, C.accent,
    function() return DingDongDB end, function() return holders[key] end, w, h, point, y)
end
anchor("notes", "Notes", NOTE_W, NOTE_H, "TOP", -140)
anchor("toasts", "Toasts", TOAST_W, TOAST_H, "RIGHT", -120)
anchor("banner", "Banner", BANNER_W, BANNER_H, "TOP", -62) -- above the Notes
anchor("list", "To do here", LIST_W, HEAD_H + ROW_H, "LEFT", 160)

local function answer(frame, what)
  if frame.id then ns.App.Answer(frame.id, what) end
end
local function clicked(frame, button) answer(frame, button == "RightButton" and "Later" or "Done") end

-- One of each ------------------------------------------------------------------------

local function newNote(parent, i)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(NOTE_W, NOTE_H)
  f:SetPoint("TOP", 0, -(i - 1) * (NOTE_H + 6))
  f:EnableMouse(true)
  f.fill, f.border = Style.Fill(f, C.bg), Style.Border(f, C.accent)
  f.icon = Style.Icon(f, 34)
  f.icon:SetPoint("TOPLEFT", 10, -10)
  f.title = Style.Text(f, "GameFontNormalLarge", C.text)
  f.title:SetPoint("TOPLEFT", 54, -10)
  f.title:SetWordWrap(false)
  f.text = Style.Text(f, "GameFontHighlightSmall", C.text)
  f.text:SetPoint("TOPLEFT", 54, -31)
  f.ticks = Style.Text(f, "GameFontDisableSmall", C.dim)
  f.ticks:SetPoint("BOTTOMLEFT", 54, 30)
  for _, fs in ipairs({ f.title, f.text, f.ticks }) do
    fs:SetJustifyH("LEFT")
    fs:SetWidth(NOTE_W - 86)
  end
  f.done = Style.Button(f, "Done", NOTE_W / 2, 24, function() answer(f, "Done") end)
  f.done:SetPoint("BOTTOMLEFT")
  f.done.label:SetTextColor(C.accentSoft[1], C.accentSoft[2], C.accentSoft[3])
  f.later = Style.Button(f, "Later", NOTE_W / 2, 24, function() answer(f, "Later") end)
  f.later:SetPoint("BOTTOMRIGHT")
  f.close = Style.CloseButton(f, function() answer(f, "Away") end)
  f.close:SetPoint("TOPRIGHT")
  return f
end

local function newToast(parent, i)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(TOAST_W, TOAST_H)
  b:SetPoint("BOTTOM", 0, (i - 1) * (TOAST_H + 5))
  Style.Fill(b, C.bg)
  Style.Highlight(b)
  b.edge = Style.Rect(b, C.accent)
  b.edge:SetPoint("TOPLEFT"); b.edge:SetPoint("BOTTOMLEFT"); b.edge:SetWidth(3)
  b.icon = Style.Icon(b, 30)
  b.icon:SetPoint("LEFT", 10, 0)
  b.title = Style.Text(b, "GameFontHighlight", C.text)
  b.title:SetPoint("TOPLEFT", 48, -8)
  b.title:SetWidth(TOAST_W - 56)
  b.title:SetJustifyH("LEFT")
  b.title:SetWordWrap(false)
  b.names = {} -- the cooldowns that are ready
  for n = 1, NAMES do
    local fs = Style.Text(b, "GameFontHighlightSmall", C.text)
    fs:SetPoint("TOPLEFT", 48, -25 - (n - 1) * NAME_H)
    fs:SetWidth(TOAST_W - 56)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b.names[n] = fs
  end
  b.hint = Style.Text(b, "GameFontDisableSmall", C.dim)
  b.hint:SetPoint("BOTTOMLEFT", 48, 8)
  b.drain = Style.Rect(b, C.accent)
  b.drain:SetPoint("BOTTOMLEFT"); b.drain:SetSize(TOAST_W, 2)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", clicked)
  b:SetScript("OnUpdate", function(self, elapsed)
    if not self.left or self:IsMouseOver() then return end
    self.left = self.left - elapsed
    self.drain:SetWidth(math.max(1, TOAST_W * self.left / Announce.TOAST_SECONDS))
    if self.left <= 0 then
      self.left = nil
      answer(self, "Away")
    end
  end)
  return b
end

local function newRow(parent, i)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(LIST_W, ROW_H)
  b:SetPoint("TOPLEFT", 0, -HEAD_H - (i - 1) * ROW_H)
  Style.Highlight(b)
  b.box = CreateFrame("Frame", nil, b)
  b.box:SetSize(12, 12)
  b.box:SetPoint("LEFT", 8, 0)
  Style.Border(b.box, C.dim)
  b.title = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.title:SetPoint("LEFT", 27, 0)
  b.title:SetPoint("RIGHT", -6, 0)
  b.title:SetJustifyH("LEFT")
  b.title:SetWordWrap(false)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnClick", clicked)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.of or self.title:GetText() or "", 1, 1, 1)
    if self.of then GameTooltip:AddLine(self.title:GetText() or "", 1, 1, 1) end -- the cooldown of this row
    if self.note and self.note ~= "" then GameTooltip:AddLine(self.note, 0.7, 0.7, 0.7, true) end
    GameTooltip:AddLine(self.onTimer and "Goes away when you use it. Right-click: later" .. (self.several and ", for all of this Reminder." or ".") or "Click: done. Right-click: later.", C.accentSoft[1], C.accentSoft[2], C.accentSoft[3])
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

-- The frames ---------------------------------------------------------------------------

local SIZE = { notes = { NOTE_W, NOTE_H }, toasts = { TOAST_W, TOAST_H }, banner = { BANNER_W, BANNER_H },
  list = { LIST_W, HEAD_H + ROW_H } }
local banner

local function build()
  for key, size in pairs(SIZE) do
    local f = CreateFrame("Frame", "OmnyDingDong_" .. key, UIParent)
    f:SetSize(size[1], size[2])
    f:Hide()
    holders[key] = f
    restore[key]()
  end
  local list = holders.list
  Style.Fill(list, { C.bg[1], C.bg[2], C.bg[3], 0.72 })
  local head = Style.Text(list, "GameFontNormalSmall", C.accent)
  head:SetPoint("TOPLEFT", 8, -7)
  head:SetText("To do here")
  list.count = Style.Text(list, "GameFontNormalSmall", C.dim)
  list.count:SetPoint("TOPRIGHT", -8, -7)

  banner = holders.banner
  banner.title = Style.Text(banner, "GameFontNormalHuge", C.text)
  banner.title:SetPoint("TOP")
  banner.text = Style.Text(banner, "GameFontHighlight", C.text)
  banner.text:SetPoint("TOP", banner.title, "BOTTOM", 0, -6)
  banner:SetScript("OnUpdate", function(self, elapsed)
    self.age = (self.age or 0) + elapsed
    self:SetAlpha(math.max(0, math.min(1, self.age / 0.4, Announce.BANNER_SECONDS - self.age)))
    if self.age >= Announce.BANNER_SECONDS then
      self.age = 0
      answer(self, "Away")
    end
  end)
end

local pools = { notes = {}, toasts = {}, list = {} }

-- Shows `items` (up to limit) in the pool of `key`; paint(frame, reminder,
-- fresh) fills one, fresh when the frame did not show this Reminder yet.
local function fill(key, make, items, limit, paint)
  local pool, n = pools[key], math.min(#items, limit)
  for i = 1, math.max(n, #pool) do
    local f, r = pool[i], i <= n and items[i] or nil
    if r and not f then
      f = make(holders[key], i)
      f:Hide()
      pool[i] = f
    end
    if r then
      local fresh = f.id ~= r.id or not f:IsShown()
      f.id = r.id
      f.title:SetText(r.name)
      f.onTimer = ns.Due.OnTimer(r)
      if f.done then f.done.label:SetText(f.onTimer and "Put away" or "Done") end
      if f.hint then f.hint:SetText(f.onTimer and "Click: put away    Right-click: later" or "Click: done    Right-click: later") end
      if f.box then f.box:SetShown(not f.onTimer) end -- nothing to tick
      if f.icon then f.icon.icon:SetTexture(ns.IconPath(r.icon)) end
      paint(f, r, fresh)
    else
      f.id = nil
    end
    f:SetShown(r ~= nil)
  end
  holders[key]:SetShown(n > 0)
  return n
end

-- What stands below the name: the player's text, then the cooldowns that are ready.
local function below(r)
  local parts = ns.App.Ready(r, NAMES)
  if r.text ~= "" then table.insert(parts, 1, r.text) end
  return table.concat(parts, "\n")
end

-- The List's rows: a Reminder, or one for each of its cooldowns that are ready,
-- named after the cooldown (`of` = the Reminder's own name). Such a row reads
-- as its Reminder otherwise, so an answer on any of them is for all. Where they
-- would push other Reminders off the List, each gets fewer rows: the last one
-- says how many more are ready, and with a single row it is the Reminder itself.
-- Also returns how many rows it would be with room for all.
local function rows(list)
  local ready, total, most = {}, 0, ROWS
  for i, r in ipairs(list) do
    ready[i] = ns.App.Ready(r, math.huge)
    total = total + math.max(1, #ready[i])
  end
  local function needed()
    local n = 0
    for _, names in ipairs(ready) do n = n + math.max(1, math.min(most, #names)) end
    return n
  end
  while most > 1 and needed() > ROWS do most = most - 1 end
  local all = {}
  for i, r in ipairs(list) do
    local names = ready[i]
    local cut = #names > most
    if #names == 0 or cut and most == 1 then
      all[#all + 1] = r
    else
      for n = 1, math.min(most, #names) do
        local name = cut and n == most and "and " .. #names - most + 1 .. " more" or names[n]
        all[#all + 1] = setmetatable({ name = name, of = r.name, several = #names > 1 }, { __index = r })
      end
    end
  end
  return all, total
end

local function color(r) return r.sound == "alarm" and C.alarm or C.accent end

-- settings: DingDongDB.settings (`layer` the strata of all but the List, `later` minutes);
-- previews: { [id] = true } for those only shown by Preview.
function Announce.Show(notes, toasts, big, list, settings, previews)
  if not banner then build() end
  if holders.layer ~= settings.layer then
    holders.layer = settings.layer
    for key in pairs(SIZE) do
      -- The List stays on screen: behind every window, like the quest tracker.
      -- On a window's own strata the two would show through each other.
      holders[key]:SetFrameStrata(key == "list" and "LOW" or settings.layer)
    end
  end
  fill("notes", newNote, notes, NOTES, function(f, r)
    local bg, line = r.sound == "alarm" and C.alarmBg or C.bg, color(r)
    f.fill:SetVertexColor(bg[1], bg[2], bg[3], bg[4])
    f.border(line[1], line[2], line[3])
    f.text:SetText(below(r))
    -- With both a text and cooldowns there is no room for how it ticks itself off.
    local full = r.text ~= "" and ns.Due.OnTimer(r)
    f.ticks:SetText(previews[r.id] and "Preview: answers change nothing." or not full and ns.Text.Ticks(r) or "")
    f.later.label:SetText("Later (" .. settings.later .. " min)")
  end)
  local y = 0 -- a Toast grows with the cooldowns it names
  fill("toasts", newToast, toasts, TOASTS, function(f, r, fresh)
    local names = ns.App.Ready(r, NAMES)
    for n, fs in ipairs(f.names) do fs:SetText(names[n] or "") end
    f:SetHeight(TOAST_H + #names * NAME_H)
    f:SetPoint("BOTTOM", 0, y)
    y = y + TOAST_H + #names * NAME_H + 5
    local line = color(r)
    f.edge:SetVertexColor(line[1], line[2], line[3], 1)
    if fresh then f.left = Announce.TOAST_SECONDS end
  end)
  local all, total = rows(list)
  local n = fill("list", newRow, all, ROWS, function(f, r) f.note, f.of, f.several = r.text, r.of, r.several end)
  holders.list:SetHeight(HEAD_H + n * ROW_H + 3)
  holders.list.count:SetText(total)
  if big then
    if banner.id ~= big.id or not banner:IsShown() then
      banner.id, banner.age = big.id, 0
      banner:SetAlpha(0)
    end
    banner.title:SetText(big.name)
    banner.text:SetText(below(big))
    local c = big.sound == "alarm" and C.alarm or C.text
    banner.title:SetTextColor(c[1], c[2], c[3])
  else
    banner.id = nil
  end
  banner:SetShown(big ~= nil)
end

-- Puts every frame back to its default place (/ding place).
function Announce.ResetPlaces()
  for key in pairs(SIZE) do DingDongDB[key] = nil end
  if banner then for key in pairs(SIZE) do restore[key]() end end
end
