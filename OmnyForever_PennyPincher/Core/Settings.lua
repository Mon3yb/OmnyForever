-- PennyPincher: PennyPincherDB (per account). Junk and missing fields get the
-- default; a saved value is kept on updates. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

-- enabled: anything at all; rows: the rows under Create Auction; marks: the
-- Marks in the price list; usual: the Usual Price; caution: Margin.CAUTION;
-- column, panel: the Margin column and the side panel on Auctionator's Selling tab;
-- told: the player has seen that it does, in What's New or in the Module Tab.
-- Nothing of Auctionator's changes before that.
Settings.DEFAULTS = {
  enabled = true, rows = true, marks = true, usual = true, caution = "normal", column = true, panel = false, told = false,
}

function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  local place = db.auctionator -- test builds of 0.2.0 had one choice of three: "column", "panel" or "off"
  if place == "column" or place == "panel" or place == "off" then db.column, db.panel = place == "column", place == "panel" end
  db.auctionator = nil
  for key, default in pairs(Settings.DEFAULTS) do
    if type(db[key]) ~= type(default) then db[key] = default end
  end
  if not ns.Margin.CAUTION[db.caution] then db.caution = Settings.DEFAULTS.caution end
  return db
end

-- Whether the column and the side panel show on Auctionator's Selling tab now.
function Settings.Selling(db)
  local on = db.enabled and db.told
  return on and db.column, on and db.panel
end
