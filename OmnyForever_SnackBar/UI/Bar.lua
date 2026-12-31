-- SnackBar: the Bar on screen. One button per Snack (a secure item button: a
-- click uses the Snack, when Click to use is on), in the Layout the player
-- picked (Core/Layout.lua):
--   One Bar: the icon with its count at the bottom right and the Buff's
--     time left on a dark strip at its top; a coloured border while the Buff
--     runs (accent, orange when it runs out soon).
--   Stacked: the Count Bar (icons and counts) with the Timer Bar on top of
--     it, one timer per Snack (a fill that shrinks with the time left, and
--     the time).
-- An icon is grey when none is left in the bags; its count is bigger and
-- orange when low, red at 0. A time with "~" is an Estimate (used while the client hid the
-- Auras). Unlocked, a mover covers the Bar: drag it, right-click locks it.
--
-- Secure buttons cannot be shown, hidden, moved or changed in combat: a
-- change of the Snacks, the Layout or the settings made in combat waits for
-- its end (Bar.Rebuild); the counts, times and colours change at any time
-- (Bar.Update).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Bar = {}
ns.Bar = Bar

local frame, bg, border, mover
local buttons = {}
local pending = false -- a Rebuild waits for the end of combat
local resetPending = false -- a Reset position waits for the end of combat
local appliedScale -- the scale the Bar has (nil until the first Rebuild)
local shownCells = {} -- index -> itemID of the shown buttons, from the last Rebuild
-- The settings the buttons were last placed with (no size: not yet): a change
-- made in combat is drawn only once the Rebuild after combat places it.
local applied = { layout = "one", orientation = "horizontal" }
local width, height -- the Bar's size then
-- Its place, { point, x, y } from the screen's bottom left; nil when it is not
-- known that way (just dragged, or the default place).
local held

local function setColor(fs, color) fs:SetTextColor(color[1], color[2], color[3]) end

-- The Core's layout editor (Edit layout), when this Core has one: then it
-- moves the Bar, and the Bar's own mover stays hidden.
local function editor()
  local core = OmnyForever
  if core and core.OpenEditor and core.CloseEditor and core.IsEditing then return core end
end
Bar.Editor = editor

-- Position ------------------------------------------------------------------------------

local DEFAULT = { point = "CENTER", relPoint = "CENTER", x = 0, y = -180 } -- until the player moves it

local function restorePosition()
  frame:ClearAllPoints()
  local p = ns.Layout.Pin(ns.App.store and ns.App.store:Position() or DEFAULT, ns.App.Settings())
  frame:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
  held = p.relPoint == "BOTTOMLEFT" and p or nil
end

-- Pins the Bar by its Anchor point (Layout.AnchorPoint) where it is now, so a
-- change of size keeps that side in place. False when the client can't say
-- where the Bar is (not drawn yet). Where it is: as it was last held (`held`),
-- not as the client shows it, which pushes a Bar too long for its place back on
-- the screen; else a Bar that turned near an edge would not find back.
local function reanchor(settings)
  local left, right, top, bottom
  if held and width then
    local dx, dy = ns.Layout.PointOf(held.point, 0, width, height, 0)
    left, bottom = held.x - dx, held.y - dy
    right, top = left + width, bottom + height
  else left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom() end
  if not (left and right and top and bottom) then return false end
  local point = ns.Layout.AnchorPoint(settings.orientation, settings.anchor, settings.grow)
  -- By its first line as it is laid out now: that one stays, also when the settings
  -- say from here on that the others go to its other side.
  if applied.size then
    left, right, top, bottom = ns.Layout.FirstLine(applied, left, right, top, bottom)
    if applied.orientation ~= settings.orientation then
      left, right, top, bottom = ns.Layout.Turn(applied, settings, left, right, top, bottom)
    end
  end
  local x, y = ns.Layout.PointOf(point, left, right, top, bottom)
  frame:ClearAllPoints()
  frame:SetPoint(point, UIParent, "BOTTOMLEFT", x, y)
  held = { point = point, x = x, y = y }
  return true
end

local function savePosition()
  reanchor(ns.App.Settings())
  local point, _, relPoint, x, y = frame:GetPoint(1)
  if ns.App.store and point then ns.App.store:SetPosition(point, relPoint, x, y) end
end

-- Buttons -------------------------------------------------------------------------------

local function tooltip(button)
  local item = button.itemID and ns.App.Item(button.itemID)
  if not item then return end
  GameTooltip:SetOwner(button, "ANCHOR_TOP")
  local ok = GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, item.itemID)
  if not ok then GameTooltip:AddLine(item.name or ("item " .. item.itemID), 1, 1, 1) end
  GameTooltip:AddLine(ns.App.Line(item.itemID), C.accent[1], C.accent[2], C.accent[3])
  local weapon = ns.App.WeaponLines(item.itemID)
  if weapon then
    for _, line in ipairs(weapon) do GameTooltip:AddLine(line, 1, 1, 1) end
  else
    local overlap = ns.Overlap.Text(ns.App.Overlap(item.itemID))
    if overlap and ns.App.Settings().showOverlap ~= false then GameTooltip:AddLine(overlap, C.ask[1], C.ask[2], C.ask[3], true) end
  end
  GameTooltip:Show()
end

-- Around a click on a secure item button (its PreClick and PostClick, on both
-- phases): it names the item by its place with the fewest charges only while
-- the click runs, so the place is never out of date. In combat a button cannot
-- change: there it names just the item, and the game picks which one.
function Bar.PickSlot(b, itemID)
  if not itemID or ns.Game.InCombat() or b:GetAttribute("type") ~= "item" then return end
  local place = ns.Game.FewestSlot(itemID)
  if place then b:SetAttribute("item", place) end
end

function Bar.UnpickSlot(b, itemID)
  if not itemID or ns.Game.InCombat() or b:GetAttribute("type") ~= "item" then return end
  b:SetAttribute("item", "item:" .. itemID)
end

local function newButton(i)
  local ok, b = pcall(CreateFrame, "Button", "OmnyForeverSnackBarButton" .. i, frame, "SecureActionButtonTemplate")
  if not ok or not b then b = CreateFrame("Button", "OmnyForeverSnackBarButton" .. i, frame) end
  b:RegisterForClicks("AnyUp", "AnyDown")
  b.fill = Style.Fill(b, C.line)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 1, -1)
  b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.setBorder = Style.Border(b, C.line, "OVERLAY")
  b.strip = Style.Rect(b, { 0, 0, 0, 0.6 }, "OVERLAY")
  b.strip:SetPoint("TOPLEFT", 1, -1)
  b.strip:SetPoint("TOPRIGHT", -1, -1)
  b.time = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.time:SetPoint("TOP", 0, -2)
  -- Highlight missing: a second red border just inside the first (2 px in
  -- all), so the icon itself stays untinted and its count readable.
  b.miss = CreateFrame("Frame", nil, b)
  b.miss:SetPoint("TOPLEFT", 1, -1)
  b.miss:SetPoint("BOTTOMRIGHT", -1, 1)
  Style.Border(b.miss, C.empty, "OVERLAY")
  b.miss:Hide()
  -- The item's cooldown (the game's swipe, as in the bags). On the button's
  -- own frame level so the count and time stay readable over it; the
  -- game's countdown numbers are off (the count sits there) but on a
  -- healing or mana potion, a healthstone or a rune (drawCooldown).
  local okCd, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
  if okCd and cd then
    cd:SetAllPoints(b.icon)
    pcall(cd.SetFrameLevel, cd, b:GetFrameLevel())
    pcall(cd.SetHideCountdownNumbers, cd, true)
    pcall(cd.SetDrawEdge, cd, false)
    pcall(cd.SetDrawBling, cd, false)
    cd:Hide()
    b.cooldown = cd
  end
  b.count = Style.Text(b, "NumberFontNormal", C.text)
  b.count:SetPoint("BOTTOMRIGHT", -2, 2)
  b.count:SetJustifyH("RIGHT")
  b.countFont, b.countSize = b.count:GetFont()
  -- The Timer Bar's cell (Stacked), a sibling so it can sit outside the icon.
  local t = CreateFrame("Frame", nil, frame)
  Style.Fill(t, C.panel)
  t.setBorder = Style.Border(t, C.line)
  t.bar = Style.Rect(t, C.accent, "ARTWORK")
  t.text = Style.Text(t, "GameFontHighlightSmall", C.text)
  t.text:SetPoint("CENTER")
  b.timer = t
  b:SetScript("OnEnter", tooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- A weapon Snack whose button applies nothing itself (every weapon has an
  -- enchant, or none takes it): the Replace popup or a word why (Main.lua).
  -- Once per click: only on the phase the secure action runs on (clicks
  -- register on press and release, Game.IsActionPhase).
  -- A click whose plan replaces an enchant ("Ask before replacing" off) has
  -- chosen to replace it: armed before the use. Only that plan: a button
  -- keeps its plan through combat, so "apply to the free main hand" can meet
  -- the enchant its own first click put there; the game's question is then
  -- left to the player. The setting is read again, it may have changed since.
  b:SetScript("PreClick", function(self, _, down)
    Bar.PickSlot(self, self.itemID)
    if not ns.Game.IsActionPhase(down) then return end
    local plan = self.plan
    if plan and plan.kind == "apply" and plan.replaces and self.itemID and not ns.App.Settings().askReplace then
      local state = ns.App.Weapon(self.itemID)
      if state and state.enchants[plan.slot] then ns.App.ReplaceConfirmed(self.itemID, plan.slot) end
    end
  end)
  b:SetScript("PostClick", function(self, _, down)
    Bar.UnpickSlot(self, self.itemID)
    if not ns.Game.IsActionPhase(down) then return end
    local plan = self.plan
    if not plan or plan.kind == "apply" or not self.itemID then return end
    ns.App.WeaponClick(self.itemID, plan)
  end)
  buttons[i] = b
  return b
end

-- The secure part of a button: what a click uses. A weapon Snack goes on
-- the weapon its plan names (target-slot: main hand first, the off hand once
-- the main hand has an enchant); when it would replace an enchant (and asks
-- first) or no weapon takes it, the button uses nothing and PostClick opens
-- the Replace popup instead. Not in combat (Bar.Rebuild, Bar.Update).
local function setAction(b, itemID, clickToUse)
  b.itemID = itemID
  local plan = clickToUse and itemID and ns.App.WeaponPlan(itemID) or nil
  b.plan, b.planKey = plan, plan and ns.Weapons.PlanKey(plan) or nil
  if clickToUse and itemID and (not plan or plan.kind == "apply") then
    b:SetAttribute("type", "item")
    b:SetAttribute("item", "item:" .. itemID)
    b:SetAttribute("target-slot", plan and plan.slot or nil)
  else
    b:SetAttribute("type", nil)
    b:SetAttribute("item", nil)
    b:SetAttribute("target-slot", nil)
  end
end

-- Draws a button's cell (count, time, colours): safe in combat.
local function draw(b, cell, stacked, vertical)
  b.icon:SetTexture(cell.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  b.icon:SetDesaturated(cell.stock == "empty" or cell.covered == true)
  b.icon:SetAlpha((cell.stock == "empty" or cell.covered) and 0.6 or 1)
  -- Doesn't stack: a class Buff replaces it ("class") or one can be asked for ("ask").
  local note = cell.covered and (cell.coveredByClass and "class" or cell.coveredLabel or "other") or (cell.ask and "ask") or nil
  local noteColor = cell.covered and C.dim or C.ask
  local labelColor = cell.coveredColor or noteColor -- a stat label in its colour; the border stays dim
  b.count:SetText(cell.countText)
  -- Low or empty: a bigger count with a thick outline, in orange or red.
  local alarm = cell.stock ~= "ok"
  if b.countFont then
    b.count:SetFont(b.countFont, alarm and b.countSize + 2 or b.countSize, alarm and "THICKOUTLINE" or "OUTLINE")
  end
  -- Charges (wizard and mana oils): the uses left, in the accent colour.
  setColor(b.count, cell.stock == "empty" and C.empty or (cell.stock == "low" and C.warn or (cell.charges and C.accent or C.text)))
  local color = cell.expiring and C.warn or C.accent
  b.miss:SetShown(cell.missing)
  if stacked then
    b.time:Hide()
    b.strip:Hide()
    b.setBorder(C.line[1], C.line[2], C.line[3])
    local t = b.timer
    if cell.active then
      local w, h = t:GetWidth() - 2, t:GetHeight() - 2
      t.bar:ClearAllPoints()
      if vertical then
        t.bar:SetPoint("TOPRIGHT", -1, -1)
        t.bar:SetPoint("BOTTOMRIGHT", -1, 1)
        t.bar:SetWidth(math.max(1, w * cell.fraction))
      else
        t.bar:SetPoint("BOTTOMLEFT", 1, 1)
        t.bar:SetPoint("BOTTOMRIGHT", -1, 1)
        t.bar:SetHeight(math.max(1, h * cell.fraction))
      end
      t.bar:SetVertexColor(color[1], color[2], color[3], 0.55)
      t.bar:Show()
      t.text:SetText(cell.timeText)
      setColor(t.text, cell.expiring and C.warn or C.text)
      t.setBorder(color[1], color[2], color[3])
    elseif note then
      t.bar:Hide()
      t.text:SetText(note)
      setColor(t.text, labelColor)
      t.setBorder(noteColor[1], noteColor[2], noteColor[3])
    elseif cell.missing then
      t.bar:Hide()
      t.text:SetText("!")
      setColor(t.text, C.empty)
      t.setBorder(C.empty[1], C.empty[2], C.empty[3])
    else
      t.bar:Hide()
      t.text:SetText("")
      t.setBorder(C.line[1], C.line[2], C.line[3])
    end
  else
    b.time:SetShown(cell.active or note ~= nil)
    b.strip:SetShown(cell.active or note ~= nil)
    b.time:SetText(note or cell.timeText)
    setColor(b.time, note and labelColor or (cell.expiring and C.warn or C.text))
    if cell.active then b.setBorder(color[1], color[2], color[3])
    elseif note then b.setBorder(noteColor[1], noteColor[2], noteColor[3])
    elseif cell.missing then b.setBorder(C.empty[1], C.empty[2], C.empty[3])
    else b.setBorder(C.line[1], C.line[2], C.line[3]) end
  end
end

-- Mover ---------------------------------------------------------------------------------

local function createMover()
  mover = CreateFrame("Frame", nil, frame)
  mover:SetAllPoints()
  mover:SetFrameLevel(frame:GetFrameLevel() + 20)
  Style.Fill(mover, { C.accent[1], C.accent[2], C.accent[3], 0.25 }, "OVERLAY")
  local label = Style.Text(mover, "GameFontHighlightSmall", C.text)
  label:SetPoint("CENTER")
  label:SetText("SnackBar")
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  -- The Bar holds secure buttons: it cannot move in combat.
  local moving = false
  mover:SetScript("OnDragStart", function()
    if ns.Game.InCombat() then
      ns.App.Print("The Bar cannot be moved in combat.")
      return
    end
    moving = true
    held = nil
    frame:StartMoving()
  end)
  mover:SetScript("OnDragStop", function()
    if not moving then return end
    moving = false
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false) -- SnackBarDB keeps the position
    savePosition()
  end)
  mover:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then ns.App.SetSetting("locked", true) end
  end)
  mover:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("SnackBar", C.accent[1], C.accent[2], C.accent[3])
    GameTooltip:AddLine("Drag to move. Right-click to lock.", 1, 1, 1)
    GameTooltip:Show()
  end)
  mover:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Build ---------------------------------------------------------------------------------

function Bar.Create()
  if frame then return end
  frame = CreateFrame("Frame", "OmnyForeverSnackBar", UIParent)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  bg = Style.Fill(frame, C.bg)
  border = CreateFrame("Frame", nil, frame)
  border:SetAllPoints()
  Style.Border(border, C.line)
  createMover()
  restorePosition()
  frame:Hide()
  -- The tick runs on a frame of its own: with Hide used every Snack can be
  -- off the Bar (hidden), and one must come back when its Buff runs out.
  local ticker = CreateFrame("Frame")
  local waited = 0
  ticker:SetScript("OnUpdate", function(_, elapsed)
    waited = waited + elapsed
    if waited < 0.2 then return end
    waited = 0
    Bar.Update()
  end)
end

-- Lays the Bar out anew from the Snacks and settings: the buttons, their
-- places and actions, its size, scale and visibility. In combat it waits
-- for the end (Bar.CombatEnded). Then draws it.
function Bar.Rebuild()
  if not frame then return end
  if ns.Game.InCombat() then
    pending = true
    return
  end
  pending = false
  local settings = ns.App.Settings()
  local cells = ns.View.Shown(ns.App.Cells(), settings)
  local layout = ns.Layout.Compute(settings, #cells)
  -- Keep the Anchor side in place across the change of size and of scale
  -- (and save it). The offsets are in the Bar's own scale: after a change of
  -- Scale they are turned so its place on screen stays. At login the saved
  -- ones already are in the saved scale.
  local scale = settings.scale / 100
  local placed = reanchor(settings)
  frame:SetScale(scale)
  if placed and appliedScale and appliedScale ~= scale then
    local point, rel, relPoint, x, y = frame:GetPoint(1)
    x, y = ns.Layout.Rescale(x, y, appliedScale, scale)
    frame:ClearAllPoints()
    frame:SetPoint(point, rel, relPoint, x, y)
    held = { point = point, x = x, y = y }
  end
  appliedScale = scale
  if placed and ns.App.store and ns.App.store:Position() then
    local point, _, relPoint, x, y = frame:GetPoint(1)
    ns.App.store:SetPosition(point, relPoint, x, y)
  end
  frame:SetSize(layout.width, layout.height)
  width, height = layout.width, layout.height
  bg:SetShown(settings.background)
  border:SetShown(settings.background)
  local stacked = settings.layout == "stacked"
  applied = settings
  shownCells = {}
  for i = 1, math.max(#cells, #buttons) do
    local cell, place = cells[i], layout.cells[i]
    local b = buttons[i] or (cell and newButton(i))
    if b then
      if cell then
        b:ClearAllPoints()
        b:SetSize(settings.size, settings.size)
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", place.x, -place.y)
        b.strip:SetHeight(math.max(10, math.floor(settings.size * 0.36)))
        setAction(b, cell.itemID, settings.clickToUse)
        b:Show()
        local t = b.timer
        if stacked then
          t:ClearAllPoints()
          t:SetSize(place.timer.w, place.timer.h)
          t:SetPoint("TOPLEFT", frame, "TOPLEFT", place.timer.x, -place.timer.y)
          t:Show()
        else
          t:Hide()
        end
        shownCells[i] = cell.itemID
      else
        setAction(b, nil, false)
        b:Hide()
        b.timer:Hide()
      end
    end
  end
  local unlocked = not settings.locked and not editor()
  mover:SetShown(unlocked)
  frame:SetShown(settings.shown and #ns.App.List() > 0 and (#cells > 0 or unlocked))
  Bar.Update()
end

-- Whether cells are the Snacks the Bar shows now, in the same order.
local function same(cells)
  if #cells ~= #shownCells then return false end
  for i, cell in ipairs(cells) do
    if shownCells[i] ~= cell.itemID then return false end
  end
  return true
end

-- Sets a button's cooldown swipe from the client (Game.Cooldown), or clears it.
-- On a healing or mana potion, a healthstone or a Demonic or Dark Rune
-- (Known.Restores) the game may write the seconds
-- left on it: the client draws them itself, and only while its own option
-- "Show Numbers for Cooldowns" (CVar countdownForCooldowns) is on, so there is
-- nothing to read or listen to here. A button serves another Snack after a
-- Rebuild, so this is set again whenever it changes.
local function drawCooldown(b, show)
  local cd = b.cooldown
  if not cd then return end
  local numbers = b.itemID ~= nil and ns.Known.Restores(b.itemID) ~= nil
  if cd.numbers ~= numbers and pcall(cd.SetHideCountdownNumbers, cd, not numbers) then cd.numbers = numbers end
  local start, duration = nil, nil
  if show and b.itemID then start, duration = ns.Game.Cooldown(b.itemID) end
  if start then
    pcall(cd.SetCooldown, cd, start, duration)
    cd:Show()
  else
    pcall(cd.Clear, cd)
    cd:Hide()
  end
end

-- The cooldown swipes of the shown buttons (BAG_UPDATE_COOLDOWN, a use).
function Bar.UpdateCooldowns()
  if not frame or not frame:IsShown() then return end
  local show = ns.App.Settings().showCooldown ~= false
  for i in ipairs(shownCells) do
    if buttons[i] then drawCooldown(buttons[i], show) end
  end
end

-- Draws the counts, times and colours of the shown buttons (any time). A
-- Snack that should now appear or go (Hide empty, Hide used) asks for a Rebuild.
function Bar.Update()
  if not frame then return end
  local settings = ns.App.Settings()
  local all = ns.App.Cells()
  local cells = ns.View.Shown(all, settings)
  if not same(cells) then
    if not ns.Game.InCombat() then return Bar.Rebuild() end
    pending = true
  end
  if not frame:IsShown() then return end
  -- Each shown button draws its own Snack: in combat a Snack Hide empty
  -- would drop, or one of a Setup no longer chosen, stays until it ends.
  local byID = {}
  for _, cell in ipairs(all) do byID[cell.itemID] = cell end
  local stacked, vertical = applied.layout == "stacked", applied.orientation == "vertical"
  local combat = ns.Game.InCombat()
  for i, itemID in ipairs(shownCells) do
    local b, cell = buttons[i], byID[itemID] or ns.App.Cell(itemID)
    if b and cell then
      draw(b, cell, stacked, vertical)
      drawCooldown(b, settings.showCooldown ~= false)
      -- A weapon Snack's target changes as enchants come and go: out of combat only.
      if cell.weapon and not combat and settings.clickToUse then
        local plan = ns.App.WeaponPlan(itemID)
        if plan and ns.Weapons.PlanKey(plan) ~= b.planKey then setAction(b, itemID, true) end
      end
    end
  end
end

-- The end of combat: a Reset position and a Rebuild that waited run now.
function Bar.CombatEnded()
  if resetPending and frame then restorePosition() end
  resetPending = false
  if pending then Bar.Rebuild() end
end

-- Puts the Bar back to its default place. In combat it moves when combat
-- ends: false then.
function Bar.ResetPosition()
  if ns.App.store then ns.App.store:SetPosition(nil) end
  if not frame then return true end
  if ns.Game.InCombat() then
    resetPending = true
    return false
  end
  restorePosition()
  return true
end

-- Whether the Bar is on screen (for /snack debug).
function Bar.IsShown() return frame ~= nil and frame:IsShown() end
function Bar.Pending() return pending end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
-- The Bar's place in the Core's layout editor. The editor speaks in
-- UIParent units; the saved offsets are in the Bar's own scale (Scale), so
-- they are turned both ways. Its size is the Bar of the Setup shown now (at
-- least one icon, also while no Snack shows): the editor draws its
-- stand-in, no button changes. Saved, the Bar is pinned by its Anchor side
-- again (savePosition), so it keeps growing from there. In combat the Bar
-- (secure buttons) moves when combat ends.
Bar.ANCHOR = "SnackBar.Bar"

local function scaleNow() return ns.App.Settings().scale / 100 end

local function scaled(p, s)
  return { point = p.point, relPoint = p.relPoint or p.point, x = (p.x or 0) * s, y = (p.y or 0) * s }
end

function Bar.AnchorSize()
  local settings = ns.App.Settings()
  local n = #ns.View.Shown(ns.App.Cells(), settings)
  if n == 0 then n = math.max(1, #ns.App.List()) end
  local layout = ns.Layout.Compute(settings, n)
  local s = settings.scale / 100
  return layout.width * s, layout.height * s
end

function Bar.AnchorRead()
  local p = ns.App.store and ns.App.store:Position()
  return p and scaled(p, scaleNow()) or nil
end

function Bar.AnchorDefault() return scaled(ns.Layout.Pin(DEFAULT, ns.App.Settings()), scaleNow()) end

-- Saves position p (UIParent units; nil: the default place) and moves the Bar there.
function Bar.AnchorSave(p)
  if not p then return Bar.ResetPosition() end
  local s = scaleNow()
  local w, h = Bar.AnchorSize()
  local settings = ns.App.Settings()
  p = ns.Layout.Pin(scaled(p, 1 / s), settings, (settings.orientation == "vertical" and w or h) / s)
  if ns.App.store then ns.App.store:SetPosition(p.point, p.relPoint, p.x, p.y) end
  if not frame then return true end
  if ns.Game.InCombat() then
    resetPending = true -- restorePosition when combat ends
    return false
  end
  restorePosition()
  savePosition()
  return true
end

if OmnyForever and OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(Bar.ANCHOR, {
    module = "SnackBar",
    label = "Bar",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = Bar.AnchorSize,
    read = Bar.AnchorRead,
    default = Bar.AnchorDefault,
    save = Bar.AnchorSave,
  })
end
