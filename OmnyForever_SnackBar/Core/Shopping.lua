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

-- Works out a row { itemID, name, bindType, want, bags, bank (with the mail of
-- another character), spare = what the character you play can mail to the one
-- shopped for (0 for itself), price = of one, nil unknown }. Adds: missing =
-- the Want less what is owned, send = how many of those to mail, buy = the
-- rest, cost of the rest (nil: none, or no price known), notSold.
function Shopping.Work(row)
  row.missing = math.max(0, row.want - row.bags - row.bank)
  row.notSold = Shopping.NotSold(row.bindType) -- bound: neither sold nor mailed
  row.send = row.notSold and 0 or math.min(row.missing, row.spare or 0)
  row.buy = row.notSold and 0 or row.missing - row.send
  row.cost = row.buy > 0 and row.price and row.price * row.buy or nil
  return row
end

-- What to do about worked rows: { buy, send = lists of { itemID, name, amount }
-- in the order of the rows, notSold = { names }, unnamed = how many to buy or
-- mail have no name loaded yet (Auctionator searches by name), wanted = how
-- many have a Want }.
function Shopping.Plan(rows)
  local plan = { buy = {}, send = {}, notSold = {}, unnamed = 0, wanted = 0 }
  for _, r in ipairs(rows) do
    if r.want > 0 then plan.wanted = plan.wanted + 1 end
    if r.missing > 0 then
      if not r.name then plan.unnamed = plan.unnamed + 1
      elseif r.notSold then plan.notSold[#plan.notSold + 1] = r.name
      else
        for _, what in ipairs({ "buy", "send" }) do
          if r[what] > 0 then
            local list = plan[what]
            list[#list + 1] = { itemID = r.itemID, name = r.name, amount = r[what] }
          end
        end
      end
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

-- Sums up worked rows: { wanted, buy = Snacks to buy, items = how many items
-- that is, send = items to mail, cost, unpriced = Snacks to buy without a price }.
function Shopping.Total(rows)
  local total = { wanted = 0, buy = 0, items = 0, send = 0, cost = 0, unpriced = 0 }
  for _, r in ipairs(rows) do
    if r.want > 0 then total.wanted = total.wanted + 1 end
    total.send = total.send + r.send
    if r.buy > 0 then
      total.buy = total.buy + 1
      total.items = total.items + r.buy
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
