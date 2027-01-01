-- YardSale: what it asks other AddOns, when they are there: DustBuster for the
-- Verdict, EllesmereUI's bags for what the player pinned or protected, BetaCarrot
-- for the gear of its Situations.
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

-- { names of the BetaCarrot Situations that put the item on, baseline = it is what
-- BetaCarrot puts back on afterwards }, nil when it is in none. This character only.
function Others.Setup(id)
  local b = OmnyForever_BetaCarrot
  if type(b) ~= "table" or type(b.SituationsOf) ~= "function" then return nil end
  local ok, names, baseline = pcall(b.SituationsOf, id)
  if not ok then return {} end -- it cannot say: kept
  if type(names) ~= "table" then return nil end
  local setup = { baseline = baseline == true }
  for i, name in ipairs(names) do setup[i] = name end
  return setup
end

-- Who else sells by itself at a vendor ------------------------------------------------

-- EllesmereUI's "Auto Sell Junk" (EllesmereUIQoL): on unless it was switched off.
-- It has no public interface, so its frame and its setting are looked at; without
-- them it does not sell. Read in 10.2.7.
function Others.EllesmereSells()
  return type(EUI_MerchantHandler) == "table" and type(EllesmereUIDB) == "table" and EllesmereUIDB.autoSellJunk ~= false
end

-- { { key, name, does, off } }: off() switches it off there, true when that
-- worked; without it nobody but the player can.
function Others.AutoSellers()
  local out = {}
  if Others.EllesmereSells() then
    out[1] = { key = "ellesmere", name = "EllesmereUI",
      does = "(Auto Sell Junk) sells every grey item and what you marked as junk in its bags, also when it is marked Keep in YardSale, and without a limit.",
      off = function()
        EllesmereUIDB.autoSellJunk = false
        return not Others.EllesmereSells()
      end }
  end
  -- Dejunk's own setting cannot be seen from here, only that it is there.
  if type(DejunkApi) == "table" then
    out[#out + 1] = { key = "dejunk", name = "Dejunk",
      does = "can sell your junk by itself too. YardSale cannot see whether it is set to, nor switch it off." }
  end
  return out
end
