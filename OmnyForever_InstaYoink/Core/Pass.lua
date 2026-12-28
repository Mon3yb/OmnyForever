-- InstaYoink: one Yoink of a loot window (pure). Each Round reads the
-- window's slots as they are now and says which to loot (last to first) and
-- which are Left Behind; a slot that is still there after it was looted
-- MAX_TRIES times is Left Behind too (a leftover: lag, a full stack, ...).
-- A locked slot (a roll runs on it, or a loot is on its way) waits: it is
-- neither looted nor shown; if it is still there when the re-checks end,
-- the loot window shows (Main.lua).
local _, ns = ...

local Pass = {}
ns.Pass = Pass

Pass.MAX_TRIES = 3

local Methods = {}
Methods.__index = Methods

function Pass.New(maxTries)
  return setmetatable({ tries = {}, maxTries = maxTries or Pass.MAX_TRIES }, Methods)
end

-- slots: the window's slots that hold something, each { slot (its index),
-- kind, quality, quest, bind, locked } (Rules.LeftBehind); ctx as for
-- Rules.LeftBehind. Returns { take = { slot indices to loot now, highest
-- first }, wait = { locked slot indices }, left = { { slot, reason }, ... }
-- lowest first, reveal (anything is Left Behind: the loot window shows), mail
-- (all that is Left Behind stays for the mail),
-- done (nothing to loot or wait for any more) }.
-- Counts a try for every slot in take.
function Methods:Round(slots, ctx)
  local sorted = {}
  for _, s in ipairs(slots) do sorted[#sorted + 1] = s end
  table.sort(sorted, function(a, b) return a.slot < b.slot end)
  local take, wait, left, mail = {}, {}, {}, true
  for _, s in ipairs(sorted) do
    local reason = ns.Rules.LeftBehind(s, ctx)
    if reason == "locked" then
      wait[#wait + 1] = s.slot
    else
      if not reason and (self.tries[s.slot] or 0) >= self.maxTries then reason = "stuck" end
      if reason then
        left[#left + 1] = { slot = s.slot, reason = reason }
        if reason ~= "mail" then mail = false end
      else table.insert(take, 1, s.slot) end
    end
  end
  for _, i in ipairs(take) do self.tries[i] = (self.tries[i] or 0) + 1 end
  return { take = take, wait = wait, left = left, reveal = #left > 0,
    mail = #left > 0 and mail, done = #take == 0 and #wait == 0 }
end

-- What a Round Left Behind, for other Modules (GoldDigger counts what stays
-- in the corpse): the items of `plan.left` among `slots`, as { { slot, id,
-- reason }, ... }, lowest slot first. Only slots that hold an item whose ID
-- is known.
function Pass.Left(slots, plan)
  local bySlot, left = {}, {}
  for _, s in ipairs(type(slots) == "table" and slots or {}) do bySlot[s.slot] = s end
  for _, l in ipairs(type(plan) == "table" and plan.left or {}) do
    local s = bySlot[l.slot]
    if s and s.kind == "item" and type(s.id) == "number" then
      left[#left + 1] = { slot = l.slot, id = s.id, reason = l.reason }
    end
  end
  return left
end
