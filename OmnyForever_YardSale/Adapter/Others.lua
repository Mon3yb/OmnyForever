-- YardSale: what it asks other AddOns, when they are there: DustBuster for the
-- Verdict, EllesmereUI's bags for what the player pinned or protected, Polestar
-- for what its guides and quests still need.
local _, ns = ...

local Others = {}
ns.Others = Others

local function dustBuster()
  local d = OmnyForever_DustBuster
  return type(d) == "table" and type(d.VendorIsBest) == "function" and d or nil
end

function Others.HasVerdicts() return dustBuster() ~= nil end

-- Whether DustBuster rates the item best for the vendor.
function Others.VendorIsBest(id, bound)
  local d = dustBuster()
  if not d then return false end
  local ok, best = pcall(d.VendorIsBest, id, bound)
  return ok and best == true
end

-- Whether EllesmereUI's bags keep the item. When they cannot say: kept.
function Others.Protected(id, link)
  local bags = EUI_Bags
  if type(bags) ~= "table" then return false end
  local ok, kept = pcall(function()
    if bags.IsItemProtected and bags.IsItemProtected(id) then return true end
    local pinned = bags.PinnedItems and bags.PinnedItems()
    return pinned and bags.IsItemPinned and bags.IsItemPinned(pinned, link, id) and true or false
  end)
  return not ok or kept
end

-- Whether Polestar keeps the item: marked to keep, needed later by its guide or
-- by a quest. Polestar sells grey items itself and spares these; so do we. Its
-- own functions, no promised API: gone means no, an error means kept.
function Others.Kept(id)
  local p = Polestar
  if type(p) ~= "table" then return false end
  local ok, kept = pcall(function()
    local marks, quests = p.QoL and p.QoL.Marks, p.QuestDB
    if marks and marks.Protected and marks.Protected(id) then return true end
    return quests and quests.IsItemNeeded and quests.IsItemNeeded(id) and true or false
  end)
  return not ok or kept
end
