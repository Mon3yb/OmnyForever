-- SnackBar: Auctionator's shopping lists (Auctionator.API.v1), if it is
-- installed. Its functions raise an error when something is wrong, so every
-- call is guarded.
local _, ns = ...

local CALLER_ID = "SnackBar"

local Auction = {}
ns.Auction = Auction

local function api()
  local a = Auctionator
  local v1 = type(a) == "table" and type(a.API) == "table" and a.API.v1
  if type(v1) == "table" and v1.CreateShoppingList and v1.ConvertToSearchString then return v1 end
end

-- Whether Auctionator is there and can keep shopping lists.
function Auction.Available() return api() ~= nil end

-- Writes the list `name` with buy = { { name, amount } }, in place of the one
-- of that name. Works anywhere; with the auction house open Auctionator shows
-- it at once. Returns true, or false and the error's text.
function Auction.Write(name, buy)
  local v1 = api()
  if not v1 then return false, "Auctionator is missing" end
  local ok, err = pcall(function()
    local terms = {}
    for i, b in ipairs(buy) do
      -- Exact: "Mana Potion" would find "Major Mana Potion" too.
      terms[i] = v1.ConvertToSearchString(CALLER_ID, { searchString = b.name, isExact = true, quantity = b.amount })
    end
    v1.CreateShoppingList(CALLER_ID, name, terms)
  end)
  if ok then return true end
  return false, tostring(err)
end

-- Empties the list `name` if there is one with items (nothing is missing any more).
function Auction.Clear(name)
  local v1 = api()
  if not v1 or not v1.GetShoppingListItems then return end
  local ok, items = pcall(v1.GetShoppingListItems, CALLER_ID, name) -- an error when there is no such list
  if ok and type(items) == "table" and #items > 0 then Auction.Write(name, {}) end
end
