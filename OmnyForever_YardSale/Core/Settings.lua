-- YardSale: YardSaleDB (per account). Junk and missing fields get the
-- default; a saved value is kept on updates. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

-- auto: a Batch by itself when a vendor opens; verdict: also sell what
-- DustBuster rates best for the vendor; quality: the best quality the Verdict
-- may sell (2 green, 3 blue, 4 epic). A wrong sale costs, so both are off.
Settings.DEFAULTS = { auto = false, verdict = false, quality = 2 }
Settings.QUALITIES = { [2] = true, [3] = true, [4] = true }

local MARKS = { sell = true, keep = true }

-- marks = { [item ID] = "sell" | "keep" }; worn = { [character] = { [item ID]
-- = true } }, a character is in it once its bags were looked at (Main.lua).
function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  for key, default in pairs(Settings.DEFAULTS) do
    if type(db[key]) ~= type(default) then db[key] = default end
  end
  if not Settings.QUALITIES[db.quality] then db.quality = Settings.DEFAULTS.quality end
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

-- What an Alt-click makes of a Mark: none, sell, keep, none.
function Settings.NextMark(mark)
  if mark == nil then return "sell" end
  if mark == "sell" then return "keep" end
  return nil
end
