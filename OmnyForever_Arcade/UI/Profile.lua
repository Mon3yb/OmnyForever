-- Arcade: the view Profile of the Module Tab. Left what others see of me: my murloc, my level, the title, the frame. Right the
-- fitting room: whole costumes, every part of one place on my own murloc, or another icon. A click puts it on at once; one that is
-- not earned yet says how to get it. Core/Profile.lua knows what is open to me, Core/Murloc.lua what there is.
local _, ns = ...

local Style, Art, Avatar, Profile, Level, Murloc = ns.Style, ns.Art, ns.Avatar, ns.Profile, ns.Level, ns.Murloc
local C = Style.COLOR
local floor, max = math.floor, math.max

local Page = {}
ns.ProfilePage = Page

local LEFT_W, GAP = 226, 16
local PAD, INNER = 14, 198 -- of the card on the left
local PIC_H, FRAME, STEP = 144, 28, 38
local LINE_H, TAB_Y, TAB_H, GRID_Y, WHY_H, SPACE = 28, 37, 44, 90, 24, 5
local CELL_W, CELL_H, ICON = 82, 92, 40
local FACES = { { "idle", "Waiting" }, { "on", "Your turn" }, { "shout", "Mrgl!" }, { "asleep", "Away: a Dummy plays" } }
local TABS = { { id = "costume", name = "Costumes" } }
for _, slot in ipairs(Murloc.SLOTS) do TABS[#TABS + 1] = slot end
TABS[#TABS + 1] = { id = "icon", name = "Icons" }
local ICONS = { {} } -- the first: no icon, the murloc
for _, group in ipairs(Profile.GROUPS) do
  for _, def in ipairs(Profile.ICONS) do if def.group == group then ICONS[#ICONS + 1] = def end end
end

local view, left, right
local model, badge, who, level, bar, title, check, listed, note
local faces, frames, dyes, tabs, grids = {}, {}, {}, {}, {}
local undo, why
local width, height = 0, 0
local tab, face, asked = "hat", "on", nil -- asked: the last locked one clicked, or the last costume with locked parts
local past = {} -- looks to go back to

local function P() return ns.App.profile end

local function take(what, value)
  if P():Set(what, value) then ns.App.Sound("pick") end
  Page.Refresh()
end

local function wear(look, back)
  local old = P():Look()
  if P():Wear(look) then
    if not back and not Murloc.Same(old, P():Look()) then
      past[#past + 1] = old
      if #past > 30 then table.remove(past, 1) end
    end
    ns.App.Sound("pick")
  end
  Page.Refresh()
end

-- Small things ----------------------------------------------------------------------------------------------

local function heading(parent, text)
  local fs = Style.Heading(parent, text)
  fs:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
  return fs
end

local function tip(owner, name, ...)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(name, C.text[1], C.text[2], C.text[3])
  for _, words in ipairs({ ... }) do GameTooltip:AddLine(words, C.dim[1], C.dim[2], C.dim[3], true) end
  GameTooltip:Show()
end
local function hide() GameTooltip:Hide() end

-- What is behind a chosen one: a rim, 2 px around it.
local function newRim(button, color)
  local rim = Style.Rect(button, color or C.accent, "BACKGROUND")
  rim:SetPoint("TOPLEFT", -2, 2)
  rim:SetPoint("BOTTOMRIGHT", 2, -2)
  rim:Hide()
  return rim
end

local function newPadlock(parent)
  local lock = CreateFrame("Frame", nil, parent)
  lock:SetSize(10, 12)
  local function rect(x, y, w, h, color)
    local r = Style.Rect(lock, color or C.amber, color and "OVERLAY" or "ARTWORK")
    r:SetPoint("TOPLEFT", x, -y)
    r:SetSize(w, h)
  end
  rect(0, 5, 10, 7)
  rect(2, 0, 6, 2)
  rect(2, 2, 2, 3)
  rect(6, 2, 2, 3)
  rect(4, 7, 2, 3, C.bg)
  return lock
end

local function newArrow(parent, step, what)
  local b = Style.Button(parent, "", 26, 26, function()
    -- the next title open to me, round and round
    local open, at = { false }, 1
    for _, def in ipairs(Profile.TITLES) do
      if P():HasTitle(def.key) then
        open[#open + 1] = def.key
        if def.key == P():Own().title then at = #open end
      end
    end
    take("title", open[(at - 1 + step) % #open + 1] or nil)
  end)
  local tex = b:CreateTexture(nil, "ARTWORK")
  Art.Set(tex, "Card_way")
  if step < 0 then
    local way = Art.TEXTURE.Card_way
    tex:SetTexCoord(way.right, way.left, way.top, way.bottom)
  end
  tex:SetSize(8, 11)
  tex:SetPoint("CENTER")
  b:SetScript("OnEnter", function(self) tip(self, what) end)
  b:SetScript("OnLeave", hide)
  return b
end

local function featOf(key)
  for _, feat in ipairs(Level.FEATS) do if feat.key == key then return feat end end
end
local function progress(feat) return math.min(feat.have(P().mine.scores), feat.need) .. " of " .. feat.need end
local function gold(text) return Style.Colored(text, C.amber) end

-- The card on the left ------------------------------------------------------------------------------------

local function newFrame(n)
  local def, ink = Level.FRAMES[n], Avatar.FRAMES[n]
  local b = CreateFrame("Button", nil, left)
  b:SetSize(FRAME, FRAME)
  b:SetPoint("TOPLEFT", PAD + 2 + n * STEP, -268)
  b.rim = newRim(b)
  local edge = Style.Rect(b, ink, "BORDER")
  edge:SetAllPoints()
  local inside, thick = Style.Rect(b, C.bg, "ARTWORK"), n == 0 and 1 or 3
  inside:SetPoint("TOPLEFT", thick, -thick)
  inside:SetPoint("BOTTOMRIGHT", -thick, thick)
  Style.Highlight(b, 0.2)
  local lock = newPadlock(b)
  lock:SetPoint("CENTER", 0, 1)
  b.paint = function(open)
    local share = open and 1 or 0.4
    edge:SetVertexColor(ink[1] * share, ink[2] * share, ink[3] * share, 1)
    lock:SetShown(not open)
  end
  b:SetScript("OnClick", function()
    -- The best one goes on with the level, so it is not kept as a choice.
    take("frame", n ~= Level.Frame(P().mine.level) and n or nil)
  end)
  b:SetScript("OnEnter", function(self)
    if P():HasFrame(n) then tip(self, def.name .. " frame") else tip(self, def.name .. " frame", "Opens with level " .. def.level .. ".") end
  end)
  b:SetScript("OnLeave", hide)
  frames[n] = b
end

-- One of the four faces: how it looks at the table of Crazy Murlocs, and in the picture above after a click.
local function newFace(i)
  local id, name = FACES[i][1], FACES[i][2]
  local b = CreateFrame("Button", nil, left)
  b:SetSize(32, 34)
  b:SetPoint("TOPLEFT", PAD + INNER - (5 - i) * 34 + 2, -328)
  b.wash = Style.Fill(b, { C.accent[1], C.accent[2], C.accent[3], 0.28 })
  b.mark = Style.Rect(b, C.accent)
  b.mark:SetPoint("BOTTOMLEFT")
  b.mark:SetPoint("BOTTOMRIGHT")
  b.mark:SetHeight(2)
  Style.Highlight(b)
  b.murloc = ns.MurlocPic.New(b, 32)
  b.murloc:SetPoint("TOP")
  b:SetScript("OnClick", function() face = id Page.Refresh() end)
  b:SetScript("OnEnter", function(self) tip(self, name) end)
  b:SetScript("OnLeave", hide)
  faces[i] = b
end

local function newText(y, template, color)
  local fs = Style.Text(left, template, color)
  fs:SetPoint("TOPLEFT", PAD, -y)
  fs:SetWidth(INNER)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  return fs
end

local function buildLeft()
  left = CreateFrame("Frame", nil, view)
  left:SetPoint("TOPLEFT")
  Style.Fill(left, C.panel)
  Style.Border(left, C.line)
  heading(left, "This is how others see you"):SetPoint("TOPLEFT", PAD, -10)

  local rim = CreateFrame("Frame", nil, left)
  rim:SetPoint("TOPLEFT", PAD, -28)
  rim:SetSize(INNER, PIC_H)
  rim.fill = Style.Fill(rim, C.line)
  local cove = rim:CreateTexture(nil, "BORDER")
  cove:SetPoint("TOPLEFT", 3, -3)
  cove:SetPoint("BOTTOMRIGHT", -3, 3)
  Art.Set(cove, "Cove") -- its left part: the headland, the tower and the moon; pixels as large as those of the murloc would be too few
  local art = Art.TEXTURE.Cove
  local share = (INNER - 6) / (PIC_H - 6) * art.h / art.w
  local from = art.left + (art.right - art.left) * (1 - share) * 0.38
  cove:SetTexCoord(from, from + (art.right - art.left) * share, art.top, art.bottom)
  model = ns.MurlocPic.New(rim, 128)
  model:SetPoint("BOTTOM", 0, 3)
  model.rim = rim.fill
  badge = CreateFrame("Frame", nil, rim)
  badge:SetFrameLevel((model:GetFrameLevel() or 0) + 1)
  badge:SetPoint("BOTTOMRIGHT")
  Style.Fill(badge, C.bg)
  badge.border = Style.Border(badge, C.line)
  badge.text = Style.Text(badge, "GameFontHighlight", C.text)
  badge.text:SetPoint("CENTER")

  who = newText(180, "GameFontHighlightLarge", C.text)
  level = newText(201, "GameFontHighlightSmall", C.dim)
  bar = Style.Bar(left, INNER, 4)
  bar:SetPoint("TOPLEFT", PAD, -217)
  bar:SetColor(C.accent)

  local strip = CreateFrame("Frame", nil, left)
  strip:SetPoint("TOPLEFT", PAD, -231)
  strip:SetSize(INNER, 26)
  Style.Fill(strip, C.bg)
  newArrow(strip, -1, "The title before"):SetPoint("LEFT")
  newArrow(strip, 1, "The next title"):SetPoint("RIGHT")
  title = Style.Text(strip, "GameFontHighlight", C.amber)
  title:SetPoint("CENTER")
  title:SetWidth(INNER - 56)
  title:SetWordWrap(false)

  for n = 0, #Level.FRAMES do newFrame(n) end
  check = Style.Check(left, function(on) take("hideLevel", not on or nil) end)
  check:SetPoint("TOPLEFT", PAD, -305)
  check:SetHitRectInsets(0, -160, -3, -3)
  local label = Style.Text(left, "GameFontHighlightSmall", C.text)
  label:SetPoint("LEFT", check, "RIGHT", 8, 0)
  label:SetText("Show my level to others")
  listed = Avatar.New(left, 24)
  listed:SetPoint("TOPLEFT", PAD, -334)
  local lists = Style.Text(left, "GameFontHighlightSmall", C.dim)
  lists:SetPoint("LEFT", listed, "RIGHT", 7, 0)
  lists:SetText("In\nlists")
  lists:SetJustifyH("LEFT")
  for i = 1, #FACES do newFace(i) end
  note = newText(369, "GameFontHighlightSmall", C.dim)
  note:SetWordWrap(true)
  note:SetJustifyV("TOP")
  note:SetSpacing(2)
end

-- The fitting room ------------------------------------------------------------------------------------------

-- One in the grid, filled anew for whatever it shows: b.def = { look, face, name, on, lock (text), click() }.
local function newCell(row)
  local b = CreateFrame("Button", nil, row)
  b.fill = Style.Fill(b, C.panel)
  b.border = Style.Border(b, C.line)
  Style.Highlight(b)
  b.murloc = ns.MurlocPic.New(b, 64)
  b.murloc:SetPoint("TOP", 0, -6)
  b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
  b.lock = newPadlock(b)
  b:SetScript("OnClick", function(self) self.def.click() end)
  b:SetScript("OnEnter", function(self) if self.def.name and self.def.lock then tip(self, self.def.name) end end)
  b:SetScript("OnLeave", hide)
  return b
end

local function showCell(b, def, w)
  b.def = def
  b:SetSize(w, CELL_H)
  b.murloc:Set(def.look, def.on and "on" or "idle")
  b.murloc:Shade(def.shut and 0.42 or 1)
  b.label:SetText(def.lock or def.name)
  local wash, ink = def.on and { 0.227, 0.184, 0.333 } or C.panel, def.on and C.accent or def.asked and C.amber or C.line
  b.fill:SetVertexColor(wash[1], wash[2], wash[3], 1)
  b.border(ink[1], ink[2], ink[3], 1)
  ink = def.shut and C.amber or def.on and C.text or C.dim
  b.label:SetTextColor(ink[1], ink[2], ink[3])
  local locked = def.lock ~= nil
  b.lock:SetShown(locked)
  b.label:ClearAllPoints()
  b.label:SetPoint("BOTTOM", locked and 8 or 0, 6)
  if locked then
    b.lock:ClearAllPoints()
    b.lock:SetPoint("RIGHT", b.label, "LEFT", -5, 1)
  end
end

local function newIcon(row)
  local b = CreateFrame("Button", nil, row)
  b:SetSize(ICON, ICON)
  b.rim = newRim(b)
  b.icon = Avatar.New(b, ICON)
  b.icon:SetPoint("CENTER")
  local over = CreateFrame("Frame", nil, b) -- the highlight lies over the icon
  over:SetAllPoints()
  over:SetFrameLevel((b.icon:GetFrameLevel() or 0) + 3)
  local glow = Style.Rect(over, { 1, 1, 1, 0.14 }, "OVERLAY")
  glow:SetAllPoints()
  glow:Hide()
  b:SetScript("OnClick", function(self)
    local shut = self.def.key and not P():HasIcon(self.def.key)
    asked = shut and self.def or nil
    if shut then return Page.Refresh() end
    take("icon", self.def.key)
  end)
  b:SetScript("OnEnter", function(self)
    glow:Show()
    local def = self.def
    if not def.key then tip(self, "Your murloc")
    elseif def.feat then tip(self, def.name, def.feat.text, P():HasIcon(def.key) and Style.Colored("Earned", C.hp) or progress(def.feat))
    elseif def.name then tip(self, def.name) end
  end)
  b:SetScript("OnLeave", function()
    glow:Hide()
    hide()
  end)
  return b
end

local function showIcon(b, def)
  b.def = def
  b.icon:Set({ icon = def.key or "m-" .. Murloc.Text(P():Look()), class = def.class })
  b.icon:SetLocked(def.key ~= nil and not P():HasIcon(def.key))
  b.rim:SetShown(P().db.profile.icon == def.key)
end

-- A grid of cells in rows that scroll: make(row) a new one, show(b, item, width) an item in it.
local function newGrid(cellW, cellH, space, make, show)
  local g = { items = {}, cols = 1 }
  g.list = ns.List.New(right, cellH + space, function(row) row.cells = {} end, function(row, n)
    for i = 1, max(g.cols, #row.cells) do
      local item, b = i <= g.cols and g.items[(n - 1) * g.cols + i] or nil, row.cells[i]
      if item and not b then
        b = make(row)
        row.cells[i] = b
      end
      if item then
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", (i - 1) * (g.w + space) + (g.inset or 0), -(g.inset or 0))
        show(b, item, g.w)
      end
      if b then b:SetShown(item ~= nil) end
    end
  end)
  g.list.frame:SetPoint("TOPLEFT", 0, -GRID_Y)
  function g.Resize(w, h)
    g.width = w
    g.cols = max(1, floor((w - 8 + space) / (cellW + space)))
    g.list:Resize(w, h + space)
  end
  function g.Show(items)
    g.items = items
    -- As wide as the room allows, less the bar's when there is one.
    local rows = math.ceil(#items / g.cols)
    local room = g.width - (rows > g.list.fits and 8 or 0)
    g.w = cellH == CELL_H and floor((room + space) / g.cols) - space or cellW
    g.list:Refresh(rows)
  end
  return g
end

local function partItems(slot)
  local look, items = P():Look(), {}
  for _, part in ipairs(Murloc.PARTS[slot]) do
    local open = P():HasPart(slot, part.id)
    local feat = not open and featOf(part.feat)
    items[#items + 1] = { name = part.name, look = Murloc.With(look, slot, part.id), on = look[slot] == part.id, shut = not open, lock = feat and progress(feat) or nil,
      asked = asked == part, click = function()
        asked = not open and part or nil
        if open then wear(Murloc.With(P():Look(), slot, part.id)) else Page.Refresh() end
      end }
  end
  return items
end

-- A costume takes the colour and whatever of it is open to me; the rest stays as it was.
local function costumeItems()
  local look, items = P():Look(), {}
  for _, c in ipairs(Murloc.COSTUMES) do
    local missing = {}
    for _, slot in ipairs(Murloc.SLOTS) do
      if not P():HasPart(slot.id, c.look[slot.id]) then missing[#missing + 1] = Murloc.Part(slot.id, c.look[slot.id]) end
    end
    items[#items + 1] = { name = c.name, look = c.look, on = Murloc.Same(look, c.look), lock = #missing > 0 and c.name or nil, click = function()
      asked = #missing > 0 and { costume = c, missing = missing } or nil
      wear(c.look)
    end }
  end
  return items
end

local function lockedText(part)
  local feat = featOf(part.feat)
  return gold(part.name) .. " comes with " .. feat.name .. ": " .. feat.text .. " " .. gold(progress(feat))
end

-- The line below the grid.
local function whyText(items)
  if asked and asked.missing then
    local part = asked.missing[1]
    return (#asked.missing > 1 and #asked.missing .. " parts are missing. " or "") .. lockedText(part)
  elseif asked and asked.slot == tab then return lockedText(asked)
  elseif asked and asked.feat and tab == "icon" then return gold(asked.name) .. ": " .. asked.feat.text .. " " .. gold(progress(asked.feat))
  elseif tab == "icon" then return "In lists others see this. At the table of Crazy Murlocs it is always your murloc."
  elseif P().db.profile.icon then return "Lists show your icon. Put something on and they show your murloc."
  elseif tab == "costume" then return "A costume puts on every part you have. Change single parts afterwards." end
  local open = 0
  for _, item in ipairs(items) do if not item.shut then open = open + 1 end end
  return open == #items and "All " .. open .. " are yours." or open .. " of " .. #items .. " open. Click a dark one to see how to earn it."
end

local function newTab(i)
  local def = TABS[i]
  local b = CreateFrame("Button", nil, right)
  b.fill = Style.Fill(b, C.button)
  b.border = Style.Border(b, C.line)
  Style.Highlight(b)
  for k, y in ipairs({ 8, 24 }) do
    local fs = Style.Text(b, k == 1 and "GameFontHighlight" or "GameFontHighlightSmall", k == 1 and C.text or C.dim)
    fs:SetPoint("TOPLEFT", 7, -y)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b[k] = fs
  end
  b.label = b[1]
  b.label:SetText(def.name)
  b:SetScript("OnClick", function()
    tab, asked = def.id, nil
    Page.Refresh()
  end)
  tabs[i] = b
end

local function buildRight()
  right = CreateFrame("Frame", nil, view)
  right:SetPoint("TOPLEFT", LEFT_W + GAP, 0)
  for i, color in ipairs(Murloc.COLORS) do
    local b = CreateFrame("Button", nil, right)
    b.rim = newRim(b, C.text)
    local fill = Style.Rect(b, color.rgb, "ARTWORK")
    fill:SetAllPoints()
    Style.Highlight(b, 0.35)
    b:SetScript("OnClick", function() wear(Murloc.With(P():Look(), "color", color.id)) end)
    b:SetScript("OnEnter", function(self) tip(self, color.name) end)
    b:SetScript("OnLeave", hide)
    b.id, dyes[i] = color.id, b
  end
  local surprise = Style.Button(right, "Surprise me", 112, LINE_H, function()
    asked = nil
    wear(P():Surprise(math.random))
  end)
  surprise:SetPoint("TOPRIGHT")
  surprise.label:SetPoint("CENTER", 10, 0)
  local pic = surprise:CreateTexture(nil, "ARTWORK")
  Art.Set(pic, "Act_shuffle")
  pic:SetSize(16, 16)
  pic:SetPoint("RIGHT", surprise.label, "LEFT", -5, 0)
  undo = Style.Button(right, "Undo", 50, LINE_H, function()
    asked = nil
    if #past > 0 then wear(table.remove(past), true) end
  end)
  undo:SetPoint("RIGHT", surprise, "LEFT", -7, 0)
  for i = 1, #TABS do newTab(i) end
  grids.murloc = newGrid(CELL_W, CELL_H, SPACE, newCell, showCell)
  grids.icon = newGrid(ICON, ICON, 8, newIcon, showIcon)
  grids.icon.inset = 2
  why = Style.Text(right, "GameFontHighlightSmall", C.dim)
  why:SetPoint("BOTTOMLEFT", 0, 1)
  why:SetJustifyH("LEFT")
  why:SetJustifyV("MIDDLE")
end

function Page.Build(parent)
  view = CreateFrame("Frame", nil, parent)
  buildLeft()
  buildRight()
  return view
end

-- What there is to see ------------------------------------------------------------------------------------------

local function count(scores)
  local games, solved = 0, 0
  for _, r in pairs(scores.games) do games = games + r.games end
  for _, r in pairs(scores.solo) do solved = solved + r.won end
  if scores.daily then solved = solved + (scores.daily.all or scores.daily.solved) end
  return games, solved
end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local function noteText(mine)
  if not ns.App.Setting("share") then return gold("Nobody sees any of this: \"Share my scores\" is off in the Settings.") end
  local games, solved = count(mine.scores)
  local _, next = Level.Frame(mine.level)
  return (games + solved == 0 and "Games against people and solved Solitaires bring XP." or plural(games, "game") .. (solved > 0 and " and " .. plural(solved, "solved deal") or "") .. " so far.")
    .. (next and " Level " .. next.level .. " opens the " .. next.name .. " frame." or " You have every frame.")
end

local function refreshLeft(own, mine, look)
  local ink = Avatar.FRAMES[own.frame or 0]
  model:Set(look, face)
  model.rim:SetVertexColor(ink[1], ink[2], ink[3], 1)
  badge:SetShown(own.level ~= nil)
  badge.border(ink[1], ink[2], ink[3], 1)
  badge.text:SetText(tostring(own.level or ""))
  badge:SetSize(max(20, (badge.text:GetStringWidth() or 0) + 10), 18)
  who:SetText(Style.PlayerName(Style.Short(own.name or "You"), own.class))
  level:SetText((own.level and "Arcade level " .. own.level or "Level hidden") .. ", " .. mine.have .. " of " .. mine.need .. " XP")
  bar:SetValue(mine.have, mine.need)
  title:SetText(Avatar.Title(own.title) or Style.Colored("No title", C.dim))
  for n = 0, #Level.FRAMES do
    frames[n].paint(P():HasFrame(n))
    frames[n].rim:SetShown(own.frame == n)
  end
  check:SetTicked(own.level ~= nil)
  listed:Set(own)
  for i, b in ipairs(faces) do
    b.murloc:Set(look, FACES[i][1])
    b.wash:SetShown(FACES[i][1] == face)
    b.mark:SetShown(FACES[i][1] == face)
  end
  note:SetText(noteText(mine))
end

local function refreshTabs(look)
  local earned = 0
  for _, def in ipairs(ICONS) do if def.feat and P():HasIcon(def.key) then earned = earned + 1 end end
  for i, def in ipairs(TABS) do
    local b, on = tabs[i], def.id == tab
    b[2]:SetText(def.id == "costume" and #Murloc.COSTUMES .. " to wear" or def.id == "icon" and earned .. " of " .. #Level.FEATS .. " gold" or Murloc.Part(def.id, look[def.id]).name)
    local wash, ink = on and { 0.227, 0.184, 0.333 } or C.button, on and C.accent or C.line
    b.fill:SetVertexColor(wash[1], wash[2], wash[3], 1)
    b.border(ink[1], ink[2], ink[3], 1)
  end
end

function Page.Refresh()
  if not P() or width == 0 then return end -- not logged in yet
  local own, look = P():Own(), P():Look()
  refreshLeft(own, P().mine, look)
  refreshTabs(look)
  for _, b in ipairs(dyes) do b.rim:SetShown(b.id == look.color) end
  local ink = #past > 0 and C.text or C.track
  undo.label:SetTextColor(ink[1], ink[2], ink[3])
  grids.icon.list.frame:SetShown(tab == "icon")
  grids.murloc.list.frame:SetShown(tab ~= "icon")
  local items = tab == "icon" and ICONS or tab == "costume" and costumeItems() or partItems(tab)
  grids[tab == "icon" and "icon" or "murloc"].Show(items)
  why:SetText(whyText(items))
end

-- The tab of that name: costume, hat, eyes, chin, coat, extra, icon.
function Page.Open(id)
  tab, asked = id, nil
  Page.Refresh()
end

function Page.Resize(w, h)
  width, height = w, h
  local room = w - LEFT_W - GAP
  view:SetSize(w, h)
  left:SetSize(LEFT_W, h)
  note:SetHeight(max(12, h - 375))
  right:SetSize(room, h)
  local dye = math.min(30, floor((room - 112 - 50 - 7 - 14) / #dyes) - SPACE)
  for i, b in ipairs(dyes) do
    b:SetSize(dye, 22)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 2 + (i - 1) * (dye + SPACE), -3)
  end
  local tabW = floor((room + SPACE) / #TABS) - SPACE
  for i, b in ipairs(tabs) do
    b:SetSize(tabW, TAB_H)
    for _, fs in ipairs(b) do fs:SetWidth(tabW - 11) end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", (i - 1) * (tabW + SPACE), -TAB_Y)
  end
  for _, g in pairs(grids) do g.Resize(room, h - GRID_Y - WHY_H) end
  why:SetSize(room, WHY_H)
  Page.Refresh()
end
