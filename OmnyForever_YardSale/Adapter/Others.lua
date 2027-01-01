-- YardSale: what it asks other AddOns, when they are there: DustBuster for the
-- Verdict, EllesmereUI's bags for what the player pinned or protected.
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
