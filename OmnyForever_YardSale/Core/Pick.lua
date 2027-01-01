-- YardSale: which items in the bags are for sale, and why. Pure. In doubt an
-- item stays: what the client has not loaded or hides is never sold.
local _, ns = ...

local Pick = {}
ns.Pick = Pick

local function isWorn(item, ctx)
  -- Bound although it binds when equipped: someone wore it.
  return item.gear and ((ctx.worn and ctx.worn[item.id]) or (item.bound == true and item.equipBind))
end

-- Whether the item in a bag slot is for sale: "mark" (the player's Mark),
-- "grey" or "verdict" (its rarity is switched on; DustBuster rates it best for
-- the vendor), else nil and why it stays (Text.STAYS).
-- item = { id, link, quality, bound, gear (armor or a weapon, no tool), equipBind (binds
--   when equipped), vendor (copper each), refundable, inSet (an equipment set),
--   setup (part of a BetaCarrot Situation, Others.Setup),
--   protected (pinned or protected in EllesmereUI's bags), quest (a quest item) }
-- ctx = { marks, rarity, boe (settings), worn ({ [id] = true } of this character; nil
--   while it is not known), best = function(id, bound), alone (a sale without a
--   press: no gear this character has worn, whatever its Mark: a Mark is for all
--   characters, and here it may be the second set) }
function Pick.Of(item, ctx)
  local mark = ctx.marks[item.id]
  if mark == "keep" then return nil, "keep" end
  if not item.vendor or item.vendor <= 0 then return nil, "no price" end
  if item.refundable then return nil, "refundable" end
  if item.inSet then return nil, "set" end
  if item.setup then return nil, "setup" end
  if item.protected then return nil, "protected" end
  if ctx.alone and item.gear and (not ctx.worn or isWorn(item, ctx)) then return nil, "worn" end
  if mark == "sell" then return "mark" end
  if item.quest then return nil, "quest" end
  if not item.quality then return nil, "unknown" end
  if item.quality > 0 and isWorn(item, ctx) then return nil, "worn" end
  if not ctx.rarity[item.quality] then return nil, "rarity off" end
  if item.quality == 0 then return "grey" end
  if not item.gear then return nil, "no gear" end
  if type(item.bound) ~= "boolean" or not ctx.worn then return nil, "unknown" end
  if not ctx.best(item.id, item.bound) then return nil, "worth more" end
  -- Bought back from a vendor it is soulbound: its own switch.
  if item.equipBind and not item.bound and not ctx.boe then return nil, "boe" end
  return "verdict"
end

-- Why a Mark Sell would not count for an item of App.Look, else nil.
local BLOCKS = { refundable = true, set = true, setup = true, protected = true }
function Pick.Blocked(item) return BLOCKS[item.bare] and item.bare or nil end

-- The same by item ID, where a Mark is for every copy: only what counts for none
-- of those in `items` is in it.
function Pick.BlockedIDs(items)
  local out = {}
  for _, item in ipairs(items) do
    local why = Pick.Blocked(item)
    if not why then out[item.id] = false
    elseif out[item.id] == nil then out[item.id] = why end
  end
  return out
end

-- Where an item stands in the bags' grid: "free" can go without a Mark (armor,
-- weapons, everything grey), whether its rarity is on or not; "mark" goes only
-- with one; "none" has no selling price. A click never moves an item.
function Pick.Group(item)
  if item.worthless then return "none" end
  return not item.quest and (item.gear or item.quality == 0) and "free" or "mark"
end

-- The items for sale in bag order, each with its `why` (Pick.Of).
function Pick.List(items, ctx)
  local out = {}
  for _, item in ipairs(items) do
    local why = Pick.Of(item, ctx)
    if why then
      item.why = why
      out[#out + 1] = item
    end
  end
  return out
end

-- The order of a list to look at: the best quality first, then by name. Where an
-- item lies in the bags does not count, so sorting them moves nothing here.
function Pick.Order(a, b)
  local qa, qb = a.quality or -1, b.quality or -1
  if qa ~= qb then return qa > qb end
  if a.name ~= b.name then return (a.name or "") < (b.name or "") end
  if a.id ~= b.id then return a.id < b.id end
  return (a.bare or "") < (b.bare or "")
end

-- How the sign on an item ranks when the grid is sorted by mark: what goes first
-- (Sell, then without a mark), then Keep and what stays by itself, then the rest.
local SIGNS = { keep = 3, boe = 4, worn = 5, quest = 6, set = 7, setup = 7, protected = 8, refundable = 8 }
function Pick.Rank(item)
  if item.why then return item.why == "mark" and 1 or 2 end
  return SIGNS[item.stays] or 9
end

-- Sorts a list to look at by `how` (Settings.SORTS); equal ones are in Pick.Order.
-- rank(item) replaces Pick.Rank.
function Pick.Sort(list, how, rank)
  local of
  if how == "mark" then
    of = rank or Pick.Rank
  elseif how == "worth" then
    of = function(item) return -(item.vendor or 0) * (item.count or 1) end
  elseif how == "name" then
    of = function(item) return item.name or "" end
  end
  table.sort(list, function(a, b)
    if of then
      local x, y = of(a), of(b)
      if x ~= y then return x < y end
    end
    return Pick.Order(a, b)
  end)
  return list
end

-- The same items with equal copies as one: split stacks, several of a kind.
-- `count` is their sum, `slots` how many bag slots they take; the rest is the
-- first one's. Copies that fare differently (one worn, one not) or are named
-- differently ("of the Bear") stay apart: `bare` says how each fares without a
-- Mark, so that a click on a Mark neither joins nor parts them. In Pick.Order.
function Pick.Merge(items)
  local out, seen = {}, {}
  for _, item in ipairs(items) do
    local key = table.concat({ item.id, item.name or "", item.bare or "", tostring(item.worthless) }, "|")
    local one = seen[key]
    if one then
      one.count, one.slots = one.count + item.count, one.slots + 1
    else
      one = {}
      for k, v in pairs(item) do one[k] = v end
      one.slots = 1
      seen[key] = one
      out[#out + 1] = one
    end
  end
  table.sort(out, Pick.Order)
  return out
end
