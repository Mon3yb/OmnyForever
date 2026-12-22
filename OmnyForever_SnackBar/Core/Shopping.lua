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

-- Copper as text, exact so that the rows add up to the total: "2g 30s 50c",
-- "45s", "80c".
function Shopping.Money(copper)
  copper = math.floor(copper + 0.5)
  local parts = {}
  for _, coin in ipairs({ { math.floor(copper / 10000), "g" }, { math.floor(copper % 10000 / 100), "s" }, { copper % 100, "c" } }) do
    if coin[1] > 0 then parts[#parts + 1] = coin[1] .. coin[2] end
  end
  return #parts > 0 and table.concat(parts, " ") or "0c"
end

-- Sums up rows { want, missing, notSold, cost (nil: no price known) }:
-- { wanted, buy = Snacks to buy, items = how many
-- items that is, cost, unpriced = of those without a price }.
function Shopping.Total(rows)
  local total = { wanted = 0, buy = 0, items = 0, cost = 0, unpriced = 0 }
  for _, r in ipairs(rows) do
    if r.want > 0 then total.wanted = total.wanted + 1 end
    if r.missing > 0 and not r.notSold then
      total.buy = total.buy + 1
      total.items = total.items + r.missing
      if r.cost then total.cost = total.cost + r.cost else total.unpriced = total.unpriced + 1 end
    end
  end
  return total
end

-- "17x Major Mana Potion, 4x Flask of the Titans".
function Shopping.Text(buy)
  local parts = {}
  for i, b in ipairs(buy) do parts[i] = b.amount .. "x " .. b.name end
  return table.concat(parts, ", ")
end
