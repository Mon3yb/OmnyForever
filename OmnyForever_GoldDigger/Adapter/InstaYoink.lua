-- GoldDigger: what InstaYoink left in the open loot window on purpose, from
-- its public OmnyForever_InstaYoink.LeftBehind (an optional dependency), for
-- the loot that stays in the corpse and comes by mail. Read at the time of
-- asking; guarded: it may be missing, error or give something else.
local _, ns = ...

local Yoink = {}
ns.Yoink = Yoink

-- Why InstaYoink left an item for good: it is on the Never Yoink list, or
-- BoP by the BoP setting. Not master loot, full bags or a slot that lags:
-- those items are still to be looted.
Yoink.REASONS = { never = true, bop = true }

local function leftBehind()
  local yoink = rawget(_G, "OmnyForever_InstaYoink")
  local fn = type(yoink) == "table" and yoink.LeftBehind
  return type(fn) == "function" and fn or nil
end

-- Whether InstaYoink is there and says what it leaves.
function Yoink.Has()
  return leftBehind() ~= nil
end

-- The slots InstaYoink left for good in the newest loot window:
-- { { slot, id }, ... }; empty without InstaYoink or when it left none.
function Yoink.Left()
  local left = {}
  local fn = leftBehind()
  if not fn then return left end
  local ok, list = pcall(fn)
  if not ok or type(list) ~= "table" then return left end
  for _, l in ipairs(list) do
    if type(l) == "table" and type(l.slot) == "number" and type(l.id) == "number" and Yoink.REASONS[l.reason] then
      left[#left + 1] = { slot = l.slot, id = l.id }
    end
  end
  return left
end
