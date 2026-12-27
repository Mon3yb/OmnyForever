-- SnackBar: what the Bar shows for each Snack (pure).
local _, ns = ...

local Format = ns.Format

local View = {}
ns.View = View

-- One Snack on the Bar. item = { itemID, name, icon } (name and icon nil
-- while the client has not loaded the item), count = in the bags, timer =
-- the Tracker's Timer or nil, settings = the store's Settings.
-- (for a weapon Snack with charges, count = the uses left: cell.charges).
-- Returns { itemID, name, icon, count, countText, stock ("empty", "low",
-- "ok"), active, permanent, timeText, fraction (time left of the full time,
-- 0..1), expiring, estimated, eating }. eatLeft = seconds still to eat for
-- the Buff (Tracker:EatLeft) or nil: while set, the cell counts it down.
-- knownBuff = whether the Snack is known to give a Buff: with Highlight
-- missing on, `missing` marks one whose Buff is not running.
-- overlap = Overlap.Check's result or nil: with Show stacking on, `covered`
-- marks a Snack whose Buff a class Buff on you replaces and `ask` one a class
-- in the group (or you) can replace; neither is then marked missing.
-- weapon = Weapons.State for a weapon Snack (stone, oil, poison ...), else
-- nil: its timer is its enchant's on the weapon; it is missing while a
-- weapon it fits has no temporary enchant (also when the other one has its
-- own), and shows "other" while every such weapon has another enchant.
function View.Cell(item, count, timer, settings, eatLeft, knownBuff, overlap, weapon)
  count = math.max(0, math.floor(tonumber(count) or 0))
  local cell = {
    itemID = item.itemID, name = item.name, icon = item.icon,
    count = count, countText = Format.Count(count),
    stock = count == 0 and "empty" or ((settings.lowCount > 0 and count <= settings.lowCount) and "low" or "ok"),
    charges = weapon and weapon.info and weapon.info.charges or nil, -- count = uses, not items
    active = timer ~= nil, permanent = false, timeText = "", fraction = 0, expiring = false, estimated = false,
  }
  if eatLeft then
    -- Eating: how long still to eat for the Buff, counting down.
    cell.active, cell.eating = true, true
    cell.timeText = "eat " .. math.ceil(eatLeft)
    cell.fraction = math.max(0, math.min(1, eatLeft / ns.Buffs.EAT))
  elseif timer and timer.permanent then
    cell.permanent, cell.fraction, cell.timeText = true, 1, "on"
  elseif timer then
    cell.timeText = (timer.estimated and "~" or "") .. Format.Time(timer.remaining)
    cell.fraction = math.max(0, math.min(1, timer.remaining / timer.duration))
    cell.expiring = settings.warnSeconds > 0 and timer.remaining <= settings.warnSeconds
    cell.estimated = timer.estimated
  end
  -- Highlight missing: a Snack known to give a Buff (one was seen or
  -- learned) whose Buff is not running.
  if settings.showOverlap ~= false and overlap and not cell.active then
    cell.covered = overlap.covered == true
    cell.coveredByClass = cell.covered and overlap.byClass == true
    cell.coveredLabel = cell.covered and overlap.label or nil -- the other food's stat ("Str")
    cell.coveredColor = cell.coveredLabel and overlap.color or nil -- and its colour
    cell.ask = not cell.covered and overlap.ask ~= nil
  end
  cell.missing = settings.highlightMissing == true and knownBuff == true and not cell.active
    and not cell.covered and not cell.ask
  if weapon then
    cell.weapon = true
    if not cell.active and weapon.other and settings.showOverlap ~= false then
      cell.covered, cell.coveredLabel = true, "other"
    end
    cell.missing = settings.highlightMissing == true and weapon.missing == true
  end
  return cell
end

-- The cells the Bar shows: all, or with Hide empty only those with a Snack
-- left in the bags or a Buff running, and with Hide used only those whose
-- Buff is not running or is running out (eating still shows: no Buff yet).
function View.Shown(cells, settings)
  if not settings.hideEmpty and not settings.hideUsed then return cells end
  local shown = {}
  for _, c in ipairs(cells) do
    local empty = settings.hideEmpty and not (c.count > 0 or c.active)
    local used = settings.hideUsed and c.active and not c.eating and not c.expiring
    if not empty and not used then shown[#shown + 1] = c end
  end
  return shown
end

-- The shown cells by Bar: a list of `count` lists, each in the cells' order.
-- barOf(itemID) = the Bar the Snack sits on; one that names no Bar there is
-- goes on the first.
function View.Split(cells, barOf, count)
  local bars = {}
  for n = 1, math.max(1, count or 1) do bars[n] = {} end
  for _, c in ipairs(cells) do
    local list = bars[barOf and barOf(c.itemID) or 1] or bars[1]
    list[#list + 1] = c
  end
  return bars
end

-- A Snack's state in one line for the tab and the Minimap Button tooltip:
-- "12 in bags, 1 h 59 min left", "none in bags, no Buff".
function View.Line(cell, timer)
  local stock = cell.count == 0 and "none in bags" or (cell.count .. " in bags")
  if cell.charges then
    stock = (cell.count == 0 and "no charges" or (cell.count .. (cell.count == 1 and " charge" or " charges")))
      .. " in bags (" .. cell.charges .. " per item)"
  end
  local buff = cell.weapon and cell.covered and "another enchant is on the weapon"
    or cell.covered and (cell.coveredByClass and "a class Buff replaces it"
    or (cell.coveredLabel and ("another food's Well Fed (" .. cell.coveredLabel .. ") is on you"))
    or "another Snack's Buff replaces it")
    or (cell.weapon and "not on a weapon" or "no Buff")
  if cell.eating then buff = cell.timeText .. " s more for the Buff"
  elseif timer and timer.permanent then buff = "Buff on"
  elseif timer then buff = (timer.estimated and "about " or "") .. Format.LongTime(timer.remaining) .. " left" end
  return stock .. ", " .. buff
end
