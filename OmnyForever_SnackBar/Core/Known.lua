-- SnackBar: the Known Buffs (pure): which Buff a Snack gives when that Buff
-- comes from another spell than the item casts (food casts "Food", the Buff is
-- "Well Fed"), shipped with SnackBar so a Snack is matched before the account
-- has learned it. What the account learns itself wins (Store:Learned); Forget
-- goes back to this list. Taken from Buffs learned in game on WoW Forever
-- (Dec 2026); only items that cast another spell than their Buff belong here.
local _, ns = ...

local Known = {}
ns.Known = Known

-- [itemID] = { spells = { [spellID] = "Buff name" }, duration = full seconds }
Known.BUFFS = {
  [13928] = { spells = { [1249523] = "Well Fed" }, duration = 900 }, -- Grilled Squid (Forever: Agility)
}

-- A copy of the item's Known Buff ({ spells, duration, known = true }), or nil.
function Known.Of(id)
  local k = Known.BUFFS[id]
  if type(k) ~= "table" or type(k.spells) ~= "table" then return nil end
  local spells = {}
  for spellID, name in pairs(k.spells) do spells[spellID] = name end
  if next(spells) == nil then return nil end
  return { spells = spells, duration = type(k.duration) == "number" and k.duration > 0 and k.duration or nil, known = true }
end
