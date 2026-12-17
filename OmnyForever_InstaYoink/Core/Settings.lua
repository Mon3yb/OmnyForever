-- InstaYoink: its settings in InstaYoinkDB, per account (pure). Fast Loot
-- (Yoink at all), the BoP setting and the Feed's (on, minimum quality, money,
-- the prices on a Toast, the Verdict chip, its place on screen); a missing or
-- broken value is its default.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

Settings.VERSION = 1
-- The BoP setting: when BoP items are Left Behind (Rules.LeftBehind).
Settings.BOP_MODES = { "off", "group", "always" }
-- The price setting: which prices a Toast shows (Format.Prices).
Settings.PRICE_MODES = { "vendor", "ah", "both" }
local DEFAULTS = { fastLoot = true, bop = "group", feed = true, minQuality = 0, money = true, prices = "both", chip = true }
-- The Feed's minimum quality: poor (grey, everything) ... epic.
Settings.MIN_QUALITY, Settings.MAX_QUALITY = 0, 4

local function validQuality(v)
  return type(v) == "number" and v % 1 == 0 and v >= Settings.MIN_QUALITY and v <= Settings.MAX_QUALITY
end

local function validPosition(p)
  return type(p) == "table" and type(p.point) == "string" and type(p.relPoint) == "string"
    and type(p.x) == "number" and type(p.y) == "number"
end

local function oneOf(v, list)
  for _, mode in ipairs(list) do if v == mode then return true end end
  return false
end
local function validBoP(v) return oneOf(v, Settings.BOP_MODES) end
local function validPrices(v) return oneOf(v, Settings.PRICE_MODES) end

local Methods = {}
Methods.__index = Methods

-- The settings kept in `db` (InstaYoinkDB), defaults filled in.
function Settings.Open(db)
  if type(db.fastLoot) ~= "boolean" then db.fastLoot = DEFAULTS.fastLoot end
  if not validBoP(db.bop) then db.bop = DEFAULTS.bop end
  if type(db.feed) ~= "boolean" then db.feed = DEFAULTS.feed end
  if not validQuality(db.minQuality) then db.minQuality = DEFAULTS.minQuality end
  if type(db.money) ~= "boolean" then db.money = DEFAULTS.money end
  if not validPrices(db.prices) then db.prices = DEFAULTS.prices end
  if type(db.chip) ~= "boolean" then db.chip = DEFAULTS.chip end
  if db.position ~= nil and not validPosition(db.position) then db.position = nil end
  db.version = Settings.VERSION
  return setmetatable({ db = db }, Methods)
end

function Methods:FastLoot() return self.db.fastLoot end
function Methods:SetFastLoot(on) self.db.fastLoot = on == true end
function Methods:BoP() return self.db.bop end

-- Sets the BoP setting; false (and nothing changes) for an unknown value.
function Methods:SetBoP(mode)
  if not validBoP(mode) then return false end
  self.db.bop = mode
  return true
end

-- The Feed: on at all, the minimum quality of the items it shows, whether it
-- shows looted money.
function Methods:Feed() return self.db.feed end
function Methods:SetFeed(on) self.db.feed = on == true end
function Methods:ShowMoney() return self.db.money end
function Methods:SetShowMoney(on) self.db.money = on == true end
function Methods:MinQuality() return self.db.minQuality end

-- Sets the minimum quality; false (and nothing changes) for one out of range.
function Methods:SetMinQuality(q)
  if not validQuality(q) then return false end
  self.db.minQuality = q
  return true
end

-- Which prices a Toast shows: "vendor", "ah" or "both"; false (and nothing
-- changes) for an unknown value.
function Methods:Prices() return self.db.prices end
function Methods:SetPrices(mode)
  if not validPrices(mode) then return false end
  self.db.prices = mode
  return true
end

-- Whether a Toast shows DustBuster's Verdict chip (when DustBuster gives one).
function Methods:Chip() return self.db.chip end
function Methods:SetChip(on) self.db.chip = on == true end

-- Where the Feed was dragged to: { point, relPoint, x, y } on UIParent; nil
-- for its default place.
function Methods:Position() return self.db.position end
function Methods:SetPosition(point, relPoint, x, y)
  local p = { point = point, relPoint = relPoint, x = x, y = y }
  if validPosition(p) then self.db.position = p end
end
function Methods:ResetPosition() self.db.position = nil end
