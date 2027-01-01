-- YardSale: YardSaleDB (per account). Junk and missing fields get the
-- default; a saved value is kept on updates. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

-- auto: a Batch by itself when a vendor opens. A wrong sale costs, so it is off.
-- boe: gear that binds when equipped and is not bound yet goes by its rarity too. A
-- vendor gives it back soulbound, so that is off as well.
Settings.DEFAULTS = { auto = false, boe = false }
-- The rarities that can be sold without a Mark, each with its own switch: 0
-- grey, 1 white, 2 green, 3 blue, 4 epic, 5 legendary. All off at first.
Settings.FIRST, Settings.LAST = 0, 5

-- What the grid in the Tab can be sorted by; the first at first.
Settings.SORTS = { "rarity", "mark", "worth", "name" }
local SORTS = {}
for _, how in ipairs(Settings.SORTS) do SORTS[how] = true end

-- What shows on the items in the bags: nothing, the player's Marks, or every sign
-- of the Tab (AUTO, WORN, ... too).
Settings.SIGNS = { "off", "marks", "all" }
local SIGNS = { off = true, marks = true, all = true }

local MARKS = { sell = true, keep = true }

-- rarity = { [0..5] = true }, only what is on; marks = { [item ID] = "sell" | "keep" }; worn = { [character] = { [item ID]
-- = true } }, a character is in it once its bags were looked at (Main.lua);
-- agreed = { [key of Others.AutoSellers] = true }: YardSale was chosen beside an
-- AddOn it cannot switch off, so it does not ask again.
function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  for key, default in pairs(Settings.DEFAULTS) do
    if type(db[key]) ~= type(default) then db[key] = default end
  end
  if type(db.rarity) ~= "table" then
    db.rarity = {}
    -- 0.1.0's test builds: one switch and a limit ("up to blue").
    if db.verdict == true then
      for q = 2, math.min(type(db.quality) == "number" and db.quality or 2, 4) do db.rarity[q] = true end
    end
  end
  db.verdict, db.quality = nil, nil
  for q, on in pairs(db.rarity) do
    if on ~= true or type(q) ~= "number" or q < Settings.FIRST or q > Settings.LAST or q % 1 ~= 0 then db.rarity[q] = nil end
  end
  if not SORTS[db.sort] then db.sort = Settings.SORTS[1] end
  if not SIGNS[db.signs] then db.signs = "marks" end
  if type(db.agreed) ~= "table" then db.agreed = {} end
  if type(db.marks) ~= "table" then db.marks = {} end
  for id, mark in pairs(db.marks) do
    if type(id) ~= "number" or not MARKS[mark] then db.marks[id] = nil end
  end
  if type(db.worn) ~= "table" then db.worn = {} end
  for character, ids in pairs(db.worn) do
    if type(ids) ~= "table" then db.worn[character] = nil end
  end
  return db
end

-- What a click makes of a Mark: none, sell, keep, none. blocked: Sell would not
-- count for the item (Pick.Blocked), so a click leaves it out.
function Settings.NextMark(mark, blocked)
  if mark == "keep" then return nil end
  return mark == nil and not blocked and "sell" or "keep"
end
