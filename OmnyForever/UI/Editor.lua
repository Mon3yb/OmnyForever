-- Omny Forever: the layout editor ("Edit layout", docs/UI-Overhaul.md). A
-- full-screen overlay with one labelled dummy per registered anchor
-- (Core.GetAnchors), a toolbar and an anchor list. Everything moves a draft
-- (Logic/Editor.lua); only Save layout hands positions to the anchors, and
-- only those that changed. No Module frame is touched here.
--   Core.OpenEditor(id)    opens it (optionally with that anchor selected)
--   Core.CloseEditor(save) save true: Save layout, else Cancel
--   Core.IsEditing()       true while open, also while paused by combat
-- All sizes and positions are in UIParent units.
local _, ns = ...

local Core = OmnyForever
local Style = Core.Style
local C = Style.COLOR
local E = ns.Editor
local Print = Core.Printer("Omny Forever", "8cd3f5")

local BAR_W, BAR_H, MARGIN = 780, 86, 12
local ROW_H, LIST_ROWS = 22, 14
local LEVEL = 10        -- the overlay's frame level; dummies, list and toolbar stack above it
local DRAG_START = 3     -- cursor travel before a press becomes a drag
local REFRESH = 0.25     -- seconds between size checks (anchors can change size)
local WARN = { 1, 0.62, 0.25 }
local GUIDE = { 1, 0.84, 0.35, 0.9 }

local overlay, bar, list, dialog, events
local gridLines = {}
local guideX, guideY, centreX, centreY
local controls = {}
local dummies = {}       -- pool, reused between sessions

local S = {
  open = false,
  paused = false,        -- hidden by combat, draft kept
  entries = {},          -- in list order: { id, anchor, name, accent, dummy, w, h, box }
  byId = {},
  draft = nil,
  selected = nil,
  focus = false,         -- Focus only: the other dummies hidden
  grid = false,
  hubWasShown = false,
  drag = nil,            -- { entry, cx, cy, box, wasSelected, moving }
  listOffset = 0,
  overlaps = {},
}

-- Helpers ----------------------------------------------------------------------

local function report(err)
  local handler = geterrorhandler and geterrorhandler()
  if handler then handler(err) else print(err) end
end

-- Calls a descriptor function; nil (and the error reported) if it fails.
local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
  report(a)
end

local function inCombat()
  return InCombatLockdown and InCombatLockdown()
end

local function screen()
  return UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
end

local function cursor()
  local x, y = GetCursorPosition()
  local s = UIParent:GetEffectiveScale() or 1
  return (x or 0) / s, (y or 0) / s
end

local function rgb(accent)
  if type(accent) ~= "table" then return C.accent end
  local r, g, b = accent[1] or accent.r, accent[2] or accent.g, accent[3] or accent.b
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return C.accent end
  return { r, g, b }
end

local function sizeOf(e)
  local w, h = try(e.anchor.size)
  w, h = tonumber(w), tonumber(h)
  if not w or w ~= w or w < 8 then w = 8 end
  if not h or h ~= h or h < 8 then h = 8 end
  return math.floor(w + 0.5), math.floor(h + 0.5)
end

local function visible(e)
  return not S.focus or e.id == S.selected
end

-- Entries top first: the selected one, then later ones above earlier ones.
local function stack()
  local out = {}
  local sel = S.byId[S.selected]
  if sel then out[1] = sel end
  for i = #S.entries, 1, -1 do
    local e = S.entries[i]
    if e ~= sel and visible(e) then out[#out + 1] = e end
  end
  return out
end

-- Forward declarations of the drawing steps.
local layoutEntry, refreshAll, refreshToolbar, refreshList, select

-- Dialog -------------------------------------------------------------------------

-- A small question box (Reset all, Resume after combat) above everything.
local function buildDialog()
  dialog = CreateFrame("Frame", "OmnyForeverEditorDialog", UIParent)
  dialog:SetSize(380, 124)
  dialog:SetPoint("CENTER", 0, 120)
  dialog:SetFrameStrata("FULLSCREEN_DIALOG")
  dialog:SetFrameLevel(900)
  dialog:EnableMouse(true)
  Style.Fill(dialog, { C.bg[1], C.bg[2], C.bg[3], 1 })
  Style.Border(dialog, C.line, "OVERLAY")
  local top = Style.Rect(dialog, C.accent, "ARTWORK")
  top:SetPoint("TOPLEFT", 1, -1); top:SetPoint("TOPRIGHT", -1, -1); top:SetHeight(2)
  dialog.title = Style.Text(dialog, "GameFontNormal", C.accent)
  dialog.title:SetPoint("TOPLEFT", 16, -14)
  dialog.text = Style.Text(dialog, "GameFontHighlightSmall", C.text)
  dialog.text:SetPoint("TOPLEFT", 16, -36)
  dialog.text:SetPoint("TOPRIGHT", -16, -36)
  dialog.text:SetJustifyH("LEFT")
  dialog.yes = Style.Button(dialog, "", 110, 24, function()
    local fn = dialog.onYes
    dialog:Hide()
    if fn then fn() end
  end)
  dialog.yes:SetPoint("BOTTOMRIGHT", -16, 14)
  dialog.no = Style.Button(dialog, "", 110, 24, function()
    local fn = dialog.onNo
    dialog:Hide()
    if fn then fn() end
  end)
  dialog.no:SetPoint("RIGHT", dialog.yes, "LEFT", -8, 0)
  dialog:Hide()
end

local function ask(title, text, yes, no, onYes, onNo)
  if not dialog then buildDialog() end
  dialog.title:SetText(title)
  dialog.text:SetText(text)
  dialog.yes.label:SetText(yes)
  dialog.no.label:SetText(no)
  dialog.onYes, dialog.onNo = onYes, onNo
  dialog:Show()
end

local function closeDialog()
  if dialog then dialog.onYes, dialog.onNo = nil, nil; dialog:Hide() end
end

-- Moving -----------------------------------------------------------------------

local function setPos(e, pos)
  local sw, sh = screen()
  if e.anchor.project then pos = e.anchor.project(pos)
  else pos = E.Clamp(pos, e.w, e.h, sw, sh) end
  S.draft:Set(e.id, pos)
  layoutEntry(e)
end

local function nudge(dx, dy)
  local e = S.byId[S.selected]
  if not e then return end
  local sw, sh = screen()
  local p = S.draft:Get(e.id)
  if e.anchor.nudge then setPos(e, e.anchor.nudge(p, dx, dy))
  else setPos(e, E.Nudge(p, dx, dy, e.w, e.h, sw, sh)) end
  refreshAll()
end

local function showGuides(guides)
  local sw, sh = screen()
  if guides and guides.x then
    guideX:ClearAllPoints(); guideX:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", guides.x, 0)
    guideX:SetSize(1, sh); guideX:Show()
  else guideX:Hide() end
  if guides and guides.y then
    guideY:ClearAllPoints(); guideY:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 0, guides.y)
    guideY:SetSize(sw, 1); guideY:Show()
  else guideY:Hide() end
end

local function dragTick()
  local d = S.drag
  if not d then return end
  if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
    d.entry.dummy:GetScript("OnMouseUp")(d.entry.dummy, "LeftButton")
    return
  end
  local x, y = cursor()
  local dx, dy = x - d.cx, y - d.cy
  if not d.moving then
    if math.abs(dx) < DRAG_START and math.abs(dy) < DRAG_START then return end
    d.moving = true
  end
  local e = d.entry
  local sw, sh = screen()
  local box = { left = d.box.left + dx, bottom = d.box.bottom + dy, right = d.box.right + dx, top = d.box.top + dy }
  local guides
  if not (IsAltKeyDown and IsAltKeyDown()) then
    local others = {}
    for _, o in ipairs(S.entries) do
      if o ~= e and visible(o) and o.box then others[#others + 1] = o.box end
    end
    local sx, sy
    sx, sy, guides = E.Snap(box, others, sw, sh, { grid = S.grid and E.GRID or nil })
    box.left, box.bottom = box.left + sx, box.bottom + sy
  end
  setPos(e, E.Place(S.draft:Get(e.id), box.left, box.bottom, e.w, e.h, sw, sh))
  showGuides(guides)
  refreshToolbar()
end

local function endDrag()
  if not S.drag then return end
  S.drag = nil
  showGuides(nil)
  refreshAll()
end

-- Dummies ------------------------------------------------------------------------

local function dummyTooltip(self)
  local e = self.entry
  if not e or S.drag then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(e.name, e.accent[1], e.accent[2], e.accent[3])
  GameTooltip:AddLine("Drag to move. Arrow keys: 1 unit, Shift: 10.", C.dim[1], C.dim[2], C.dim[3])
  GameTooltip:AddLine("Alt while dragging: no snapping.", C.dim[1], C.dim[2], C.dim[3])
  if (S.overlaps[e.id] or 0) > 0 then
    GameTooltip:AddLine("Overlaps another anchor. Click again (or right-click) for the one below.", WARN[1], WARN[2], WARN[3], true)
  end
  GameTooltip:Show()
end

local function onDown(self, button)
  local e = self.entry
  if not e then return end
  GameTooltip:Hide()
  if button == "RightButton" then
    local x, y = cursor()
    local entries = {}
    for _, o in ipairs(stack()) do entries[#entries + 1] = { id = o.id, box = o.box } end
    local nextId = E.Next(E.Hits(entries, x, y), S.selected)
    if nextId then select(nextId) end
    return
  end
  if button ~= "LeftButton" then return end
  local wasSelected = S.selected == e.id
  if not wasSelected then select(e.id) end
  local x, y = cursor()
  S.drag = { entry = e, cx = x, cy = y, box = e.box, wasSelected = wasSelected, moving = false }
end

local function onUp(self, button)
  local d = S.drag
  if button ~= "LeftButton" or not d then return end
  if not d.moving and d.wasSelected then
    -- A click on the selected anchor picks the next one under the cursor:
    -- every anchor of a stack stays reachable.
    local entries = {}
    for _, o in ipairs(stack()) do entries[#entries + 1] = { id = o.id, box = o.box } end
    local hits = E.Hits(entries, d.cx, d.cy)
    local nextId = E.Next(hits, d.entry.id)
    S.drag = nil
    if nextId and nextId ~= d.entry.id then select(nextId) end
  end
  endDrag()
end

local function newDummy()
  local d = CreateFrame("Button", nil, overlay)
  d:SetFrameStrata("FULLSCREEN_DIALOG")
  d:EnableMouse(true)
  d:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  d.fill = Style.Fill(d, { 1, 1, 1, 0.2 })
  d.setBorder = Style.Border(d, C.accent, "OVERLAY")
  d.edge = Style.Rect(d, C.accent, "ARTWORK")
  d.edge:SetPoint("TOPLEFT", 1, -1); d.edge:SetPoint("BOTTOMLEFT", 1, 1); d.edge:SetWidth(3)
  d.label = Style.Text(d, "GameFontHighlightSmall", C.text)
  d.label:SetPoint("TOPLEFT", 8, -5)
  d.label:SetPoint("RIGHT", d, "RIGHT", -6, 0)
  d.label:SetJustifyH("LEFT")
  d.label:SetWordWrap(false)
  d.note = Style.Text(d, "GameFontDisableSmall", WARN)
  d.note:SetPoint("BOTTOMLEFT", 8, 5)
  d.note:SetJustifyH("LEFT")
  d:SetScript("OnMouseDown", onDown)
  d:SetScript("OnMouseUp", onUp)
  d:SetScript("OnEnter", dummyTooltip)
  d:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return d
end

layoutEntry = function(e)
  local sw, sh = screen()
  e.w, e.h = sizeOf(e)
  local pos = S.draft:Get(e.id)
  local d = e.dummy
  d:ClearAllPoints()
  d:SetSize(e.w, e.h)
  d:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
  e.box = E.Bounds(pos, e.w, e.h, sw, sh)
  -- Small anchors: only the label, no note line.
  d.note:SetShown(e.h >= 34)
end

-- Colours, levels and visibility after the selection or overlaps changed.
local function styleDummies()
  local base = LEVEL + 5
  for i, e in ipairs(S.entries) do
    local d = e.dummy
    local sel = e.id == S.selected
    local over = (S.overlaps[e.id] or 0) > 0
    local a = e.accent
    d:SetShown(visible(e))
    d:SetFrameLevel(sel and base + 2 * (#S.entries + 1) or base + 2 * i)
    local large = e.w * e.h > 200000
    d.fill:SetVertexColor(a[1], a[2], a[3], large and (sel and 0.14 or 0.045) or (sel and 0.38 or 0.16))
    if sel then d.setBorder(1, 1, 1, 1)
    elseif over then d.setBorder(WARN[1], WARN[2], WARN[3], 0.9)
    else d.setBorder(a[1], a[2], a[3], 0.7) end
    d.edge:SetVertexColor(a[1], a[2], a[3], 1)
    local tc = sel and C.text or C.dim
    d.label:SetTextColor(tc[1], tc[2], tc[3])
    d.label:SetText(e.w < 55 and "+" or e.name)
    if over then
      d.note:SetText(S.overlaps[e.id] == 1 and "Overlaps 1 anchor" or ("Overlaps " .. S.overlaps[e.id] .. " anchors"))
    elseif S.draft:IsChanged(e.id) then
      d.note:SetText("|cff8cd3f5Moved|r")
    else
      d.note:SetText("")
    end
  end
end

-- Grid and guides ------------------------------------------------------------------

local function drawGrid()
  for _, t in ipairs(gridLines) do t:Hide() end
  local sw, sh = screen()
  centreX:ClearAllPoints(); centreX:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", sw / 2, 0); centreX:SetSize(1, sh)
  centreY:ClearAllPoints(); centreY:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 0, sh / 2); centreY:SetSize(sw, 1)
  if not S.grid then return end
  local n = 0
  local function line(x, y, w, h, strong)
    n = n + 1
    local t = gridLines[n]
    if not t then
      t = Style.Rect(overlay, { 1, 1, 1, 1 }, "BORDER")
      gridLines[n] = t
    end
    t:SetVertexColor(1, 1, 1, strong and 0.12 or 0.05)
    t:ClearAllPoints()
    t:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", x, y)
    t:SetSize(w, h)
    t:Show()
  end
  local g = E.GRID
  local k = 1
  while sw / 2 + k * g <= sw do
    local strong = k % 8 == 0
    line(sw / 2 + k * g, 0, 1, sh, strong)
    line(sw / 2 - k * g, 0, 1, sh, strong)
    k = k + 1
  end
  k = 1
  while sh / 2 + k * g <= sh do
    local strong = k % 8 == 0
    line(0, sh / 2 + k * g, sw, 1, strong)
    line(0, sh / 2 - k * g, sw, 1, strong)
    k = k + 1
  end
end

-- Toolbar --------------------------------------------------------------------------

local function placeBar()
  local e = S.byId[S.selected]
  local sw, sh = screen()
  local side = "BOTTOM"
  local scale = math.max(0.4, math.min(1, (sw - 2 * MARGIN) / BAR_W))
  bar:SetScale(scale)
  list:SetScale(scale)
  if e and e.box then
    local left = (sw - BAR_W) / 2
    if e.box.right > left and e.box.left < left + BAR_W then
      side = E.ToolbarSide(e.box, sh, BAR_H, MARGIN)
    end
  end
  if side == S.barSide then return end
  S.barSide = side
  bar:ClearAllPoints()
  bar:SetPoint(side, overlay, side, 0, side == "TOP" and -MARGIN or MARGIN)
  list:ClearAllPoints()
  if side == "TOP" then list:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
  else list:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 4) end
end

refreshToolbar = function()
  local e = S.byId[S.selected]
  local c = controls
  if not e then return end
  c.select.label:SetText(e.name)
  c.select.edge:SetVertexColor(e.accent[1], e.accent[2], e.accent[3], 1)
  local pos = S.draft:Get(e.id)
  c.point:SetText(pos.relPoint == pos.point and pos.point or (pos.point .. "/" .. pos.relPoint))
  if not c.x:HasFocus() then c.x:SetText(string.format("%.0f", pos.x)) end
  if not c.y:HasFocus() then c.y:SetText(string.format("%.0f", pos.y)) end
  local over = S.overlaps[e.id] or 0
  if over > 0 then
    c.status:SetText("Overlaps " .. over)
    c.status:SetTextColor(WARN[1], WARN[2], WARN[3])
  elseif S.draft:IsChanged(e.id) then
    c.status:SetText("Moved")
    c.status:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
  else
    c.status:SetText("")
  end
  local changes = #S.draft:Changes()
  c.save.label:SetText(changes > 0 and ("Save layout (" .. changes .. ")") or "Save layout")
end

refreshAll = function()
  local entries = {}
  for _, e in ipairs(S.entries) do
    if e.box then entries[#entries + 1] = { id = e.id, box = e.box } end
  end
  S.overlaps = E.Overlaps(entries)
  styleDummies()
  placeBar()
  refreshToolbar()
  if list:IsShown() then refreshList() end
end

select = function(id)
  if not S.byId[id] then return end
  S.selected = id
  refreshAll()
end

local function applyField(box, axis)
  local e = S.byId[S.selected]
  local n = tonumber(box:GetText())
  if e and n and n == n and math.abs(n) < 100000 then
    local pos = S.draft:Get(e.id)
    pos[axis] = math.floor(n + 0.5)
    setPos(e, pos)
  end
  box:ClearFocus()
  refreshAll()
end

local function numberBox(parent, axis)
  local b = CreateFrame("EditBox", nil, parent)
  b:SetSize(58, 22)
  b:SetAutoFocus(false)
  b:SetFontObject(GameFontHighlightSmall)
  b:SetTextInsets(6, 6, 0, 0)
  b:SetJustifyH("RIGHT")
  b:SetMaxLetters(7)
  Style.Fill(b, C.panel)
  Style.Border(b, C.track)
  b:SetScript("OnEnterPressed", function(self) applyField(self, axis) end)
  b:SetScript("OnEscapePressed", function(self) self:ClearFocus(); refreshToolbar() end)
  b:SetScript("OnEditFocusLost", function() refreshToolbar() end)
  b:SetScript("OnTabPressed", function(self)
    applyField(self, axis)
    local other = axis == "x" and controls.y or controls.x
    other:SetFocus()
    other:HighlightText()
  end)
  return b
end

local function label(parent, text, anchorTo, gap)
  local t = Style.Text(parent, "GameFontDisableSmall", C.dim)
  t:SetPoint("LEFT", anchorTo, "RIGHT", gap or 14, 0)
  t:SetText(text)
  return t
end

local function switch(parent, text, onChange)
  local s = Style.Switch(parent, text, onChange)
  -- Only its own label is clickable, so neighbours keep their clicks.
  local w = s.label:GetStringWidth() or 40
  s:SetHitRectInsets(0, -(w + 8), -3, -3)
  return s
end

local function buildBar()
  bar = CreateFrame("Frame", nil, overlay)
  bar:SetSize(BAR_W, BAR_H)
  bar:SetFrameStrata("FULLSCREEN_DIALOG")
  bar:SetFrameLevel(LEVEL + 400)
  bar:EnableMouse(true)
  Style.Fill(bar, { C.bg[1], C.bg[2], C.bg[3], 0.98 })
  Style.Border(bar, C.line, "OVERLAY")
  local stripe = Style.Rect(bar, C.accent, "ARTWORK")
  stripe:SetPoint("TOPLEFT", 1, -1); stripe:SetPoint("TOPRIGHT", -1, -1); stripe:SetHeight(2)

  local c = controls
  local title = Style.Text(bar, "GameFontNormal", C.accent)
  title:SetPoint("TOPLEFT", 12, -12)
  title:SetText("Edit layout")

  -- Row 1: the selected anchor, its point, X and Y.
  c.select = Style.Button(bar, "", 200, 22, function()
    if list:IsShown() then list:Hide() else S.listOffset = 0; list:Show(); refreshList() end
  end)
  c.select:SetPoint("LEFT", title, "RIGHT", 14, 0)
  c.select.label:ClearAllPoints()
  c.select.label:SetPoint("LEFT", 10, 0)
  c.select.label:SetPoint("RIGHT", -18, 0)
  c.select.label:SetJustifyH("LEFT")
  c.select.label:SetWordWrap(false)
  c.select.edge = Style.Rect(c.select, C.accent, "ARTWORK")
  c.select.edge:SetPoint("TOPLEFT", 1, -1); c.select.edge:SetPoint("BOTTOMLEFT", 1, 1); c.select.edge:SetWidth(3)
  local caret = Style.Text(c.select, "GameFontDisableSmall", C.dim)
  caret:SetPoint("RIGHT", -7, 0)
  caret:SetText("v")
  c.prev = Style.Button(bar, "<", 22, 22, function()
    local ids = {}
    for _, e in ipairs(S.entries) do ids[#ids + 1] = e.id end
    select(E.Next(ids, S.selected, -1))
  end)
  c.prev:SetPoint("LEFT", c.select, "RIGHT", 4, 0)
  c.next = Style.Button(bar, ">", 22, 22, function()
    local ids = {}
    for _, e in ipairs(S.entries) do ids[#ids + 1] = e.id end
    select(E.Next(ids, S.selected, 1))
  end)
  c.next:SetPoint("LEFT", c.prev, "RIGHT", 2, 0)

  local pointLabel = label(bar, "Point", c.next)
  c.point = Style.Text(bar, "GameFontHighlightSmall", C.text)
  c.point:SetPoint("LEFT", pointLabel, "RIGHT", 6, 0)
  c.point:SetWidth(140)
  c.point:SetJustifyH("LEFT")
  local xLabel = label(bar, "X", c.point, 6)
  c.x = numberBox(bar, "x")
  c.x:SetPoint("LEFT", xLabel, "RIGHT", 6, 0)
  local yLabel = label(bar, "Y", c.x, 10)
  c.y = numberBox(bar, "y")
  c.y:SetPoint("LEFT", yLabel, "RIGHT", 6, 0)

  -- Row 2: view options and resets on the left, Cancel and Save on the right.
  c.grid = switch(bar, "Grid", function(on) S.grid = on; drawGrid() end)
  c.grid:SetPoint("TOPLEFT", 14, -48)
  c.focus = switch(bar, "Focus only", function(on) S.focus = on; refreshAll() end)
  c.focus:SetPoint("LEFT", c.grid, "RIGHT", 52, 0)
  c.reset = Style.Button(bar, "Reset selected", 104, 22, function()
    local e = S.byId[S.selected]
    if not e then return end
    S.draft:Reset(e.id)
    layoutEntry(e)
    refreshAll()
  end)
  c.reset:SetPoint("LEFT", c.focus, "RIGHT", 96, 0)
  c.resetAll = Style.Button(bar, "Reset all...", 90, 22, function()
    list:Hide()
    ask("Reset all positions?",
      "Every anchor of the loaded Modules (" .. #S.entries .. ") goes back to its default position. Nothing is saved until you press Save layout.",
      "Reset all", "Keep", function()
        if not S.open then return end
        S.draft:ResetAll()
        for _, e in ipairs(S.entries) do layoutEntry(e) end
        refreshAll()
      end)
  end)
  c.resetAll:SetPoint("LEFT", c.reset, "RIGHT", 6, 0)

  c.save = Style.PrimaryButton(bar, "Save layout", 130, 24, function() Core.CloseEditor(true) end)
  c.save:SetPoint("TOPRIGHT", -12, -46)
  c.cancel = Style.Button(bar, "Cancel", 80, 24, function() Core.CloseEditor(false) end)
  c.cancel:SetPoint("RIGHT", c.save, "LEFT", -6, 0)
  c.status = Style.Text(bar, "GameFontHighlightSmall", WARN)
  c.status:SetPoint("RIGHT", c.cancel, "LEFT", -12, 0)
  c.status:SetJustifyH("RIGHT")

  local hint = Style.Text(bar, "GameFontDisableSmall", C.faint)
  hint:SetPoint("BOTTOMLEFT", 14, 8)
  hint:SetText("Drag or arrow keys (Shift: 10)   Alt: no snapping   Tab: next anchor   Click a stack again: the one below   Esc: cancel")
end

-- Anchor list ----------------------------------------------------------------------

local listRows = {}

refreshList = function()
  local n = #S.entries
  local shown = math.min(n, LIST_ROWS)
  S.listOffset = math.max(0, math.min(S.listOffset, n - shown))
  list:SetHeight(shown * ROW_H + 8)
  for i = 1, LIST_ROWS do
    local row = listRows[i]
    local e = S.entries[i + S.listOffset]
    if i <= shown and e then
      row.entry = e
      row.name:SetText(e.name)
      row.edge:SetVertexColor(e.accent[1], e.accent[2], e.accent[3], 1)
      local sel = e.id == S.selected
      row.mark:SetShown(sel)
      local tc = sel and C.text or C.dim
      row.name:SetTextColor(tc[1], tc[2], tc[3])
      local over = S.overlaps[e.id] or 0
      if over > 0 then
        row.state:SetText("Overlaps " .. over); row.state:SetTextColor(WARN[1], WARN[2], WARN[3])
      elseif S.draft:IsChanged(e.id) then
        row.state:SetText("Moved"); row.state:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
      else
        row.state:SetText("")
      end
      row:Show()
    else
      row:Hide()
    end
  end
  list.scroll:SetView(S.listOffset, shown, n)
end

local function buildList()
  list = CreateFrame("Frame", nil, overlay)
  list:SetSize(320, ROW_H + 8)
  list:SetFrameStrata("FULLSCREEN_DIALOG")
  list:SetFrameLevel(LEVEL + 450)
  list:EnableMouse(true)
  list:EnableMouseWheel(true)
  Style.Fill(list, { C.bg[1], C.bg[2], C.bg[3], 0.99 })
  Style.Border(list, C.line, "OVERLAY")
  for i = 1, LIST_ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(306, ROW_H)
    row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
    Style.Highlight(row, 0.1)
    row.mark = Style.Rect(row, { C.accent[1], C.accent[2], C.accent[3], 0.14 }, "BACKGROUND")
    row.mark:SetAllPoints()
    row.edge = Style.Rect(row, C.accent, "ARTWORK")
    row.edge:SetPoint("TOPLEFT", 2, -4); row.edge:SetPoint("BOTTOMLEFT", 2, 4); row.edge:SetWidth(3)
    row.name = Style.Text(row, "GameFontHighlightSmall", C.text)
    row.name:SetPoint("LEFT", 12, 0)
    row.name:SetPoint("RIGHT", -86, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.state = Style.Text(row, "GameFontDisableSmall", C.dim)
    row.state:SetPoint("RIGHT", -8, 0)
    row:SetScript("OnClick", function(self)
      if self.entry then select(self.entry.id) end
      list:Hide()
    end)
    listRows[i] = row
  end
  list.scroll = Style.ScrollBar(list, 3, LIST_ROWS * ROW_H)
  list.scroll:SetPoint("TOPRIGHT", -2, -4)
  list:SetScript("OnMouseWheel", function(_, delta)
    S.listOffset = S.listOffset - delta
    refreshList()
  end)
  list:Hide()
end

-- Keyboard -------------------------------------------------------------------------

local ARROWS = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }

local function onKey(self, key)
  local handled = true
  if key == "ESCAPE" then
    if dialog and dialog:IsShown() then
      local fn = dialog.onNo
      dialog:Hide()
      if fn then fn() end
    elseif list:IsShown() then list:Hide()
    else Core.CloseEditor(false) end
  elseif ARROWS[key] and not S.drag then
    local step = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
    nudge(ARROWS[key][1] * step, ARROWS[key][2] * step)
  elseif key == "TAB" then
    local ids = {}
    for _, e in ipairs(S.entries) do ids[#ids + 1] = e.id end
    select(E.Next(ids, S.selected, (IsShiftKeyDown and IsShiftKeyDown()) and -1 or 1))
  else
    handled = false
  end
  -- Other keys (chat, abilities, the camera) reach the game.
  if not inCombat() then self:SetPropagateKeyboardInput(not handled) end
end

-- Overlay --------------------------------------------------------------------------

local function build()
  overlay = CreateFrame("Frame", "OmnyForeverEditor", UIParent)
  overlay:SetAllPoints(UIParent)
  overlay:SetFrameStrata("FULLSCREEN_DIALOG")
  overlay:SetFrameLevel(LEVEL)
  overlay:EnableMouse(false) -- the world stays clickable between the dummies
  overlay:Hide()
  Style.Fill(overlay, { 0.02, 0.03, 0.05, 0.35 })
  centreX = Style.Rect(overlay, { C.accent[1], C.accent[2], C.accent[3], 0.3 }, "BORDER")
  centreY = Style.Rect(overlay, { C.accent[1], C.accent[2], C.accent[3], 0.3 }, "BORDER")
  guideX = Style.Rect(overlay, GUIDE, "OVERLAY")
  guideY = Style.Rect(overlay, GUIDE, "OVERLAY")
  guideX:Hide(); guideY:Hide()
  buildBar()
  buildList()

  local since = 0
  overlay:SetScript("OnUpdate", function(_, elapsed)
    dragTick()
    since = since + (elapsed or 0)
    if since < REFRESH or S.drag then return end
    since = 0
    -- Anchors whose size changed (a fuller feed, another SnackBar setup).
    local changed = false
    for _, e in ipairs(S.entries) do
      local w, h = sizeOf(e)
      if w ~= e.w or h ~= e.h then layoutEntry(e); changed = true end
    end
    if changed then refreshAll() end
  end)
  overlay:SetScript("OnSizeChanged", function()
    if not S.open then return end
    drawGrid()
    for _, e in ipairs(S.entries) do layoutEntry(e) end
    S.barSide = nil
    refreshAll()
  end)
  overlay:SetScript("OnKeyDown", onKey)
end

local function showOverlay()
  overlay:Show()
  overlay:EnableKeyboard(true)
  if not inCombat() then overlay:SetPropagateKeyboardInput(false) end
  drawGrid()
  for _, e in ipairs(S.entries) do layoutEntry(e) end
  S.barSide = nil
  refreshAll()
end

local function hideOverlay()
  if S.drag then S.drag = nil; showGuides(nil) end
  GameTooltip:Hide()
  list:Hide()
  overlay:EnableKeyboard(false)
  overlay:Hide()
end

-- The anchors of the loaded Modules, as entries; invalid descriptors are
-- skipped (and reported), duplicate ids keep the first.
local function collect()
  local anchors = try(Core.GetAnchors) or {}
  local entries, byId, seeds = {}, {}, {}
  for _, a in ipairs(anchors) do
    if type(a) == "table" and type(a.id) == "string" and not byId[a.id]
      and type(a.size) == "function" and type(a.default) == "function" and type(a.save) == "function" then
      local def = E.Copy(try(a.default))
      if def then
        local e = {
          id = a.id, anchor = a, accent = rgb(a.accent),
          name = (a.module and (tostring(a.module) .. " - ") or "") .. tostring(a.label or a.id),
        }
        entries[#entries + 1] = e
        byId[a.id] = e
        seeds[#seeds + 1] = { id = a.id, original = try(a.read), default = def }
      else
        report("OmnyForever editor: anchor " .. a.id .. " has no valid default position")
      end
    end
  end
  return entries, byId, seeds
end

local function finish()
  hideOverlay()
  closeDialog()
  S.open, S.paused, S.draft, S.drag = false, false, nil, nil
  S.entries, S.byId, S.selected, S.overlaps = {}, {}, nil, {}
  if S.hubWasShown and OmnyForeverHub then OmnyForeverHub:Show() end
  S.hubWasShown = false
end

-- Combat -----------------------------------------------------------------------------

local function resume()
  if not S.open then return end
  if inCombat() then return end -- combat again before the answer: asked again after it
  S.paused = false
  showOverlay()
end

events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
  if not S.open then return end
  if event == "PLAYER_REGEN_DISABLED" then
    closeDialog()
    if S.paused then return end
    -- Stop at once: no dummy, toolbar or key capture during combat.
    S.paused = true
    hideOverlay()
    Print("Combat: layout editing paused. Your unsaved changes are kept until combat ends.")
  elseif event == "PLAYER_REGEN_ENABLED" and S.paused then
    local changes = #S.draft:Changes()
    ask("Resume editing the layout?",
      changes > 0 and ("Combat is over. You have " .. changes .. " unsaved change" .. (changes == 1 and "" or "s") .. ".")
        or "Combat is over. Nothing has been moved yet.",
      "Resume", "Discard", resume, function() Core.CloseEditor(false) end)
  end
end)

-- API --------------------------------------------------------------------------------

function Core.IsEditing()
  return S.open
end

-- Opens the editor with every anchor of the loaded Modules (anchor `id`
-- selected if given). Refused in combat. Hides the Hub while it is open.
function Core.OpenEditor(id)
  if inCombat() then
    Print("Edit layout is not available in combat. Try again once combat ends.")
    return false
  end
  if S.open then
    closeDialog()
    if S.paused then resume() end
    S.focus = S.byId[id] ~= nil
    controls.focus:SetOn(S.focus)
    if S.focus then select(id) else refreshAll() end
    return true
  end
  local entries, byId, seeds = collect()
  if #entries == 0 then
    Print("Nothing to move: no loaded Module has a movable element.")
    return false
  end
  if not overlay then build() end
  S.entries, S.byId = entries, byId
  S.draft = E.NewDraft(seeds)
  for i, e in ipairs(entries) do
    dummies[i] = dummies[i] or newDummy()
    e.dummy = dummies[i]
    e.dummy.entry = e
  end
  for i = #entries + 1, #dummies do dummies[i].entry = nil; dummies[i]:Hide() end
  S.open, S.paused, S.drag = true, false, nil
  S.focus = byId[id] ~= nil
  controls.focus:SetOn(S.focus)
  S.selected = byId[id] and id or entries[1].id
  if not S.focus then
    for _, e in ipairs(entries) do
      if e.anchor.module ~= "Core" then S.selected = e.id; break end
    end
  end
  local hub = OmnyForeverHub
  S.hubWasShown = hub and hub:IsShown() and true or false
  if S.hubWasShown then hub:Hide() end
  showOverlay()
  return true
end

-- Leaves the editor. save true: checks every draft position, then hands the
-- changed ones to their anchors (Save layout); refused in combat or when a
-- position is invalid (the editor stays open). Otherwise drops the draft
-- (Cancel). Returns true when the editor closed.
function Core.CloseEditor(save)
  if not S.open then return false end
  if save then
    if inCombat() then
      Print("The layout cannot be saved in combat. It is kept until combat ends.")
      return false
    end
    local ok, bad = S.draft:Validate()
    if not ok then
      Print("Nothing saved: " .. (S.byId[bad] and S.byId[bad].name or bad) .. " has an invalid position.")
      return false
    end
    local changes = S.draft:Changes()
    local failed = 0
    for _, change in ipairs(changes) do
      local e = S.byId[change.id]
      local done, err = pcall(e.anchor.save, change.pos)
      if not done then failed = failed + 1; report(err) end
    end
    finish()
    if failed > 0 then
      Print("Layout partially saved. Failed anchors: " .. failed .. " of " .. #changes .. ".")
      return true
    end
    Print(#changes == 0 and "Layout unchanged." or ("Layout saved (" .. #changes .. " moved)."))
    return true
  end
  finish()
  return true
end
