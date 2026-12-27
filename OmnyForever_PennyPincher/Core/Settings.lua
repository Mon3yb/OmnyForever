-- PennyPincher: PennyPincherDB (per account). Junk and missing fields get the
-- default; a saved value is kept on updates. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

-- enabled: anything at all; rows: the rows under Create Auction; marks: the
-- Marks in the price list; usual: the Usual Price; caution: Margin.CAUTION.
Settings.DEFAULTS = { enabled = true, rows = true, marks = true, usual = true, caution = "normal" }

function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  for key, default in pairs(Settings.DEFAULTS) do
    if type(db[key]) ~= type(default) then db[key] = default end
  end
  if not ns.Margin.CAUTION[db.caution] then db.caution = Settings.DEFAULTS.caution end
  return db
end
