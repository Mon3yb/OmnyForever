-- SnackBar: the Shopping List (pure): what is missing of each Snack up to the
-- amount the player wants of it (its Want), for Auctionator to look up.
local _, ns = ...

local Shopping = {}
ns.Shopping = Shopping

-- The name of the list in Auctionator. Written anew each time.
Shopping.LIST = "SnackBar"

-- Bind types (Enum.ItemBind) that never are at the auction house: bound on
-- pickup, quest items, bound to the account.
local NOT_SOLD = { [1] = true, [4] = true, [7] = true, [8] = true }

function Shopping.NotSold(bindType) return NOT_SOLD[bindType] == true end

-- How many are missing: want less what is owned, never below 0.
function Shopping.Missing(want, owned) return math.max(0, (want or 0) - (owned or 0)) end

-- What to buy of the Snacks `ids`: want(id) = the Want (0 none), owned(id) =
-- how many are in the bags and the bank, item(id) = { name, bindType }.
-- Returns { buy = { { itemID, name, amount } } in the order of ids,
-- notSold = { names }, unnamed = how many have no name loaded yet (Auctionator
-- searches by name), wanted = how many Snacks have a Want }.
function Shopping.Plan(ids, want, owned, item)
  local plan = { buy = {}, notSold = {}, unnamed = 0, wanted = 0 }
  for _, id in ipairs(ids) do
    local amount = want(id)
    if amount > 0 then plan.wanted = plan.wanted + 1 end
    local missing = Shopping.Missing(amount, owned(id))
    if missing > 0 then
      local it = item(id)
      if not it.name then plan.unnamed = plan.unnamed + 1
      elseif Shopping.NotSold(it.bindType) then plan.notSold[#plan.notSold + 1] = it.name
      else plan.buy[#plan.buy + 1] = { itemID = id, name = it.name, amount = missing } end
    end
  end
  return plan
end

-- "24 bags, 14 bank", or "24 in bags" with none in the bank. Short: the rows
-- of the tab are narrow.
function Shopping.Owned(inBags, inBank)
  if inBank <= 0 then return inBags .. " in bags" end
  return inBags .. " bags, " .. inBank .. " bank"
end

-- "17x Major Mana Potion, 4x Flask of the Titans".
function Shopping.Text(buy)
  local parts = {}
  for i, b in ipairs(buy) do parts[i] = b.amount .. "x " .. b.name end
  return table.concat(parts, ", ")
end
