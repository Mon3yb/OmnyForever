-- Arcade: the view Profile of the Module Tab. Left how others see me, my level with the way to the next one, the
-- frames and whether the level shows at all; right every icon there is by groups (a gold one says how to earn
-- it) and the titles. A click takes it at once. Core/Profile.lua knows what is open to me.
local _, ns = ...

local Style, Avatar, Profile, Level = ns.Style, ns.Avatar, ns.Profile, ns.Level
local C = Style.COLOR
local floor, max = math.floor, math.max

local Page = {}
ns.ProfilePage = Page

local LEFT_W, GAP = 256, 22
local PAD, INNER = 14, 228 -- of the card on the left
local CELL, STEP, GROUP_H, HEAD_H = 32, 36, 10, 17
local CHIP_H, CHIP_GAP = 21, 5
local HEADS = { arcade = "Arcade", class = "Your class, or any other", client = "Game icons" }

local view, left
local face, who, title, level, line, need, bar, story, check, note, news
local frames, cells, chips, heads = {}, {}, {}, {}
local width = 0

local function P() return ns.App.profile end

local function take(what, value)
  if P():Set(what, value) then ns.App.Sound("pick") end
  Page.Refresh()
end

local function heading(parent, text)
  local fs = Style.Heading(parent, text)
  fs:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  return fs
end

local function text(parent, y, template, color)
  local fs = Style.Text(parent, template, color)
  fs:SetPoint("TOPLEFT", PAD, -y)
  fs:SetWidth(INNER)
  fs:SetJustifyH("LEFT")
  fs:SetJustifyV("TOP")
  return fs
end

local function tip(owner, name, color, ...)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(name, color[1], color[2], color[3])
  for _, words in ipairs({ ... }) do GameTooltip:AddLine(words, C.dim[1], C.dim[2], C.dim[3], true) end
  GameTooltip:Show()
end
local function hide() GameTooltip:Hide() end

-- What is behind a chosen one: an accent rim, 2 px around it.
local function newRim(button)
  local rim = Style.Rect(button, C.accent, "BACKGROUND")
  rim:SetPoint("TOPLEFT", -2, 2)
  rim:SetPoint("BOTTOMRIGHT", 2, -2)
  rim:Hide()
  return rim
end

-- The card on the left ------------------------------------------------------------------------------------

local function newFrame(n)
  local def, ink = Level.FRAMES[n], Avatar.FRAMES[n]
  local b = CreateFrame("Button", nil, left)
  b:SetSize(CELL, CELL)
  b:SetPoint("TOPLEFT", PAD + 2 + n * (CELL + 8), -243)
  b.rim = newRim(b)
  local edge = Style.Rect(b, ink, "BORDER")
  edge:SetAllPoints()
  local inside, thick = Style.Rect(b, C.bg, "ARTWORK"), n == 0 and 1 or 3
  inside:SetPoint("TOPLEFT", thick, -thick)
  inside:SetPoint("BOTTOMRIGHT", -thick, thick)
  Style.Highlight(b, 0.2)
  b.paint = function(open)
    local share = open and 1 or 0.3
    edge:SetVertexColor(ink[1] * share, ink[2] * share, ink[3] * share, 1)
  end
  b:SetScript("OnClick", function()
    -- The best one goes on with the level, so it is not kept as a choice.
    take("frame", n ~= Level.Frame(P().mine.level) and n or nil)
  end)
  b:SetScript("OnEnter", function(self)
    if P():HasFrame(n) then tip(self, def.name, C.text) else tip(self, def.name, C.text, "Opens with level " .. def.level .. ".") end
  end)
  b:SetScript("OnLeave", hide)
  frames[n] = b
end

local function buildLeft()
  left = CreateFrame("Frame", nil, view)
  left:SetPoint("TOPLEFT")
  Style.Fill(left, C.panel)
  Style.Border(left, C.line)
  local head = Style.Heading(left, "This is how others see you")
  head:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
  head:SetPoint("TOPLEFT", PAD, -13)
  face = Avatar.New(left, 72)
  face:SetPoint("TOPLEFT", PAD, -36)
  who = Style.Text(left, "GameFontHighlightLarge", C.text)
  title = Style.Text(left, "GameFontHighlight", C.amber)
  level = Style.Text(left, "GameFontHighlightSmall", C.dim)
  for i, fs in ipairs({ who, title, level }) do
    fs:SetPoint("TOPLEFT", PAD + 86, -({ 43, 66, 86 })[i])
    fs:SetWidth(INNER - 86)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  line = Style.Text(left, "GameFontHighlight", C.text)
  line:SetPoint("TOPLEFT", PAD, -128)
  need = Style.Text(left, "GameFontHighlightSmall", C.dim)
  need:SetPoint("TOPRIGHT", left, "TOPLEFT", PAD + INNER, -129)
  bar = Style.Bar(left, INNER, 5)
  bar:SetPoint("TOPLEFT", PAD, -147)
  bar:SetColor(C.accent)
  story = text(left, 160, "GameFontHighlightSmall", C.dim)
  story:SetSpacing(3)
  heading(left, "Frame"):SetPoint("TOPLEFT", PAD, -222)
  for n = 0, #Level.FRAMES do newFrame(n) end
  check = Style.Check(left, function(on) take("hideLevel", not on or nil) end)
  check:SetPoint("TOPLEFT", PAD, -293)
  check:SetHitRectInsets(0, -180, -3, -3)
  local label = Style.Text(left, "GameFontHighlight", C.text)
  label:SetPoint("LEFT", check, "RIGHT", 8, 0)
  label:SetText("Show my level to others")
  note = text(left, 321, "GameFontHighlightSmall", C.dim)
  note:SetSpacing(3)
  news = text(left, 365, "GameFontHighlightSmall", C.accent)
  news:SetSpacing(3)
end

-- The icons and the titles ------------------------------------------------------------------------------------

local function feat(owner, def, open)
  local have = def.have(P().mine.scores)
  tip(owner, def.name, C.amber, def.text, open and Style.Colored("Earned: a gold icon and a title", C.hp)
    or def.need > 1 and math.min(have, def.need) .. " of " .. def.need or "Not yet")
end

local function newCell(def)
  local b = CreateFrame("Button", nil, view)
  b:SetSize(CELL, CELL)
  b.rim = newRim(b)
  b.icon = Avatar.New(b, CELL)
  b.icon:SetPoint("CENTER")
  b.icon:Set({ icon = def.key, class = def.class })
  local over = CreateFrame("Frame", nil, b) -- the highlight lies over the icon
  over:SetAllPoints()
  over:SetFrameLevel((b.icon:GetFrameLevel() or 0) + 2)
  local glow = Style.Rect(over, { 1, 1, 1, 0.14 }, "OVERLAY")
  glow:SetAllPoints()
  glow:Hide()
  b:SetScript("OnClick", function() take("icon", def.key) end)
  b:SetScript("OnEnter", function(self)
    glow:Show()
    if def.feat then feat(self, def.feat, P():HasIcon(def.key)) elseif def.name then tip(self, def.name, C.text) end
  end)
  b:SetScript("OnLeave", function()
    glow:Hide()
    hide()
  end)
  b.def = def
  return b
end

local function newChip(def)
  local b = CreateFrame("Button", nil, view)
  b:SetHeight(CHIP_H)
  Style.Fill(b, C.button)
  b.wash = Style.Rect(b, { C.accent[1], C.accent[2], C.accent[3], 0.28 }, "BORDER")
  b.wash:SetAllPoints()
  b.border = Style.Border(b, C.line, "ARTWORK")
  Style.Highlight(b)
  b.label = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.label:SetPoint("CENTER")
  b.label:SetText(def.name)
  b:SetScript("OnClick", function() take("title", def.key) end)
  b:SetScript("OnEnter", function(self) if def.feat then feat(self, def.feat, true) end end)
  b:SetScript("OnLeave", hide)
  b.def = def
  return b
end

function Page.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  buildLeft()
  for _, group in ipairs(Profile.GROUPS) do
    heads[group] = heading(view, HEADS[group])
    cells[group] = {}
  end
  for _, def in ipairs(Profile.ICONS) do
    local list = cells[def.group]
    list[#list + 1] = newCell(def)
  end
  heads.title = heading(view, "Title")
  chips[1] = newChip({ name = "No title" })
  for _, def in ipairs(Profile.TITLES) do chips[#chips + 1] = newChip(def) end
  return view
end

-- Everything on the right, one below the other in the room there is.
local function layout()
  local x0, y = LEFT_W + GAP, 0
  local room = width - x0
  local fit = max(1, floor((room + STEP - CELL) / STEP))
  local function at(fs)
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", x0, -y - 2)
    y = y + HEAD_H
  end
  for _, group in ipairs(Profile.GROUPS) do
    at(heads[group])
    for i, b in ipairs(cells[group]) do
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", x0 + 2 + (i - 1) % fit * STEP, -y - 2 - floor((i - 1) / fit) * STEP)
    end
    y = y + math.ceil(#cells[group] / fit) * STEP + GROUP_H - 4
  end
  at(heads.title)
  local x = 0
  for _, b in ipairs(chips) do
    if b:IsShown() then
      local w = floor(b.label:GetStringWidth() or 80) + 17
      if x > 0 and x + w > room then x, y = 0, y + CHIP_H + CHIP_GAP - 1 end
      b:SetWidth(w)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", x0 + x, -y - 1)
      x = x + w + CHIP_GAP
    end
  end
end

local function count(scores)
  local games, solved = 0, 0
  for _, r in pairs(scores.games) do games = games + r.games end
  for _, r in pairs(scores.solo) do solved = solved + r.won end
  if scores.daily then solved = solved + (scores.daily.all or scores.daily.solved) end
  return games, solved
end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local function refreshLeft(own, mine)
  face:Set(own)
  who:SetText(Style.PlayerName(Style.Short(own.name or "You"), own.class))
  title:SetText(Avatar.Title(own.title) or "")
  level:SetText(own.level and "Arcade level " .. own.level or "Level hidden")
  line:SetText("Level " .. mine.level)
  need:SetText(mine.have .. " of " .. mine.need .. " XP")
  bar:SetValue(mine.have, mine.need)
  local games, solved = count(mine.scores)
  local _, next = Level.Frame(mine.level)
  story:SetText((games + solved == 0 and "Every game against people brings XP, and every Solitaire you solve."
    or "From " .. plural(games, "game") .. " with people and " .. plural(solved, "solved Solitaire deal") .. ".")
    .. (next and " Level " .. next.level .. " opens the " .. next.name .. " frame." or " You have every frame."))
  for n = 0, #Level.FRAMES do
    frames[n].paint(P():HasFrame(n))
    frames[n].rim:SetShown(own.frame == n)
  end
  check:SetTicked(own.level ~= nil)
  note:SetText(ns.App.Setting("share") and "Others get this together with your scores. \"Share my scores\" in the Settings turns both off."
    or Style.Colored("Nobody sees any of this: \"Share my scores\" is off in the Settings.", C.amber))
  news:SetText(ns.App.stats.credited and "New: levels. Your results so far have been counted." or "")
end

function Page.Refresh()
  if not P() then return end -- not logged in yet
  local own, mine, earned = P():Own(), P().mine, 0
  refreshLeft(own, mine)
  for _, group in ipairs(Profile.GROUPS) do
    for _, b in ipairs(cells[group]) do
      local open = P():HasIcon(b.def.key)
      b.rim:SetShown(own.icon == b.def.key)
      b.icon:SetLocked(not open)
      if b.def.feat and open then earned = earned + 1 end
    end
  end
  heads.feat:SetText("EARNED " .. Style.Colored(earned .. " OF " .. #Level.FEATS, C.accent))
  for _, b in ipairs(chips) do
    local on = own.title == b.def.key
    b:SetShown(b.def.key == nil or P():HasTitle(b.def.key))
    b.wash:SetShown(on)
    local ink = on and C.accent or C.line
    b.border(ink[1], ink[2], ink[3], 1)
  end
  layout()
end

function Page.Resize(w, h)
  width = w
  view:SetSize(w, h)
  left:SetSize(LEFT_W, h)
end
