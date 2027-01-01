-- PennyPincher: PennyPincherDB (per account). Junk and missing fields get the
-- default; a saved value is kept on updates. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

-- enabled: anything at all; rows: the rows under Create Auction; marks: the
-- Marks in the price list; usual: the Usual Price; caution: Margin.CAUTION;
-- auctionator: how the Margin shows on Auctionator's Selling tab (Settings.PLACES);
-- told: the player has seen that it does, in What's New or in the Module Tab.
-- Nothing of Auctionator's changes before that.
Settings.DEFAULTS = {
  enabled = true, rows = true, marks = true, usual = true, caution = "normal", auctionator = "column", told = false,
}
Settings.PLACES = { column = true, panel = true, off = true }

function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  for key, default in pairs(Settings.DEFAULTS) do
    if type(db[key]) ~= type(default) then db[key] = default end
  end
  if not ns.Margin.CAUTION[db.caution] then db.caution = Settings.DEFAULTS.caution end
  if not Settings.PLACES[db.auctionator] then db.auctionator = Settings.DEFAULTS.auctionator end
  return db
end

-- What to show on Auctionator's Selling tab now: "column", "panel" or "off".
function Settings.Place(db)
  return db.enabled and db.told and db.auctionator or "off"
end
