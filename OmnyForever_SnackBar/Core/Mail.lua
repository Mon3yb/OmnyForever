-- SnackBar: filling a mail (pure): which stacks from the bags go into it.
local _, ns = ...

local Mail = {}
ns.Mail = Mail

-- Whom the worked rows (Core/Shopping.lua) have something to send to: a list
-- of { name, needs = { { itemID, name, amount } } }. `who` is the one shopped for;
-- nil: every character, in the order they come up in the rows.
function Mail.Receivers(rows, who)
  local list, byName = {}, {}
  local function add(name, r, amount)
    if amount <= 0 then return end
    local to = byName[name]
    if not to then
      to = { name = name, needs = {} }
      byName[name], list[#list + 1] = to, to
    end
    to.needs[#to.needs + 1] = { itemID = r.itemID, name = r.name, amount = amount }
  end
  for _, r in ipairs(rows) do
    if who then add(who, r, r.send)
    else for _, part in ipairs(r.parts or {}) do add(part.name, r, part.send) end end
  end
  return list
end

-- Picks from stacks (list of { bag, slot, itemID, count }) what the needs ask
-- for, into `room` free places of the mail; `attached` (item ID -> count) is
-- in it already. Whole stacks first, the biggest first; what is left comes off
-- the smallest stack that is bigger. Returns { picks = list of { stack, amount,
-- split = true when only a part of the stack goes }, items = how many that is,
-- later = how many are in the bags but did not fit, short = how many are not
-- in the bags }.
function Mail.Pick(needs, stacks, room, attached)
  local plan = { picks = {}, items = 0, later = 0, short = 0 }
  for _, need in ipairs(needs) do
    local left = need.amount - (attached and attached[need.itemID] or 0)
    local mine, inBags = {}, 0
    for _, s in ipairs(stacks) do
      if s.itemID == need.itemID then mine[#mine + 1] = s; inBags = inBags + s.count end
    end
    table.sort(mine, function(a, b)
      if a.count ~= b.count then return a.count > b.count end
      if a.bag ~= b.bag then return a.bag < b.bag end
      return a.slot < b.slot
    end)
    if left > 0 then
      plan.short = plan.short + math.max(0, left - inBags)
      left = math.min(left, inBags)
      local bigger
      local function take(stack, amount)
        if #plan.picks >= room then return end
        plan.picks[#plan.picks + 1] = { stack = stack, amount = amount, split = amount < stack.count or nil }
        plan.items, left = plan.items + amount, left - amount
      end
      for _, s in ipairs(mine) do
        if left > 0 and s.count <= left then take(s, s.count) elseif s.count > left then bigger = s end
      end
      if left > 0 and bigger and bigger.count > left then take(bigger, left) end
      plan.later = plan.later + left
    end
  end
  return plan
end
