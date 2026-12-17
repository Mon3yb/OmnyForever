-- InstaYoink: its settings in InstaYoinkDB, per account (pure). Fast Loot
-- (Yoink at all), the BoP setting and the Feed's (on, minimum quality, money,
-- the prices on a Toast, the Verdict chip, its place on screen) and the
-- Always Yoink list (BoP items looted anyway) and the Feed look (scale,
-- background, width, Toast time, Max Toasts, grow direction, icons, the
-- price line); a missing or broken value is its default.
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

-- The Feed look (InstaYoinkDB.look): its defaults are the look before 0.5.0.
-- A number has { min, max, step }; a stored number out of range is fitted
-- into it, one that is no number is its default.
-- The strata (0.6.0) is Dialog at first (it was Medium).
Settings.LOOK_DEFAULTS = { scale = 1, opacity = 0.97, width = 290, life = 10, maxToasts = 6, grow = "up",
  icons = true, priceLine = true, strata = "DIALOG" }
Settings.LOOK_RANGES = {
  scale = { 0.6, 1.6, 0.05 }, opacity = { 0.3, 1, 0.05 }, width = { 240, 380, 10 }, life = { 3, 30, 1 },
  maxToasts = { 3, 10, 1 },
}
-- The grow direction: "up" (the newest at the bottom of the Feed's place,
-- the stack grows upward) or "down" (the newest at its top, growing downward).
Settings.GROW_MODES = { "up", "down" }
-- The frame strata the Feed can stand in, lowest first (the client's names).
-- Dialog at first: Toasts show above the game's windows and the Hub; the
-- game's menus (Fullscreen dialog) and tooltips stay above them.
Settings.STRATA = { "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN_DIALOG", "TOOLTIP" }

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

-- An item ID: a whole number above 0.
local function validID(v)
  return type(v) == "number" and v % 1 == 0 and v > 0
end

-- The Always Yoink list as saved ({ [itemID] = true }), junk left out.
local function cleanAlways(v)
  local set = {}
  if type(v) ~= "table" then return set end
  for id, on in pairs(v) do
    if validID(id) and on == true then set[id] = true end
  end
  return set
end

-- A number of the look rounded to 1/100 (steps of 0.05 add up to noise).
local function round(v) return math.floor(v * 100 + 0.5) / 100 end

-- A look value as kept, or nil when it is none: a number fitted into its
-- range, a choice one of its list, a switch a boolean.
local function lookValue(key, v)
  local range = Settings.LOOK_RANGES[key]
  if range then
    if type(v) ~= "number" or v ~= v then return nil end
    v = math.max(range[1], math.min(range[2], v))
    if range[3] % 1 == 0 then return math.floor(v + 0.5) end -- whole steps: a whole number
    return round(v)
  end
  if key == "grow" then return oneOf(v, Settings.GROW_MODES) and v or nil end
  if key == "strata" then return oneOf(v, Settings.STRATA) and v or nil end
  if type(Settings.LOOK_DEFAULTS[key]) == "boolean" and type(v) == "boolean" then return v end
  return nil
end

-- The look as saved, junk and unknown keys left out (a default is not stored).
local function cleanLook(v)
  local look = {}
  if type(v) ~= "table" then return look end
  for key in pairs(Settings.LOOK_DEFAULTS) do
    local value = lookValue(key, v[key])
    if value ~= nil then look[key] = value end
  end
  return look
end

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
  db.always = cleanAlways(db.always)
  db.look = cleanLook(db.look)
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

-- The Always Yoink list: BoP items (by item ID) that are never Left Behind
-- for being BoP (Rules.LeftBehind). Empty on first start.
function Methods:Always()
  local list = {}
  for id in pairs(self.db.always) do list[#list + 1] = id end
  table.sort(list)
  return list
end

-- The list as a set { [itemID] = true }, for Rules.LeftBehind's ctx.always.
function Methods:AlwaysSet() return self.db.always end
function Methods:IsAlways(id) return validID(id) and self.db.always[id] == true end

-- Adds item `id`; false (and nothing changes) for no item ID or one already
-- on the list.
function Methods:AddAlways(id)
  if not validID(id) or self.db.always[id] then return false end
  self.db.always[id] = true
  return true
end

-- Removes item `id`; false when it was not on the list.
function Methods:RemoveAlways(id)
  if not self:IsAlways(id) then return false end
  self.db.always[id] = nil
  return true
end

-- The Feed look ------------------------------------------------------------------------

-- The look now: { scale, opacity, width, life, maxToasts, grow, icons,
-- priceLine, strata } (a copy, defaults filled in).
function Methods:Look()
  local look = {}
  for key, default in pairs(Settings.LOOK_DEFAULTS) do
    local v = self.db.look[key]
    if v == nil then v = default end
    look[key] = v
  end
  return look
end

-- Sets look `key` to `value` (a number fitted into its range); false (and
-- nothing changes) for an unknown key or a wrong kind of value.
function Methods:SetLook(key, value)
  if Settings.LOOK_DEFAULTS[key] == nil then return false end
  value = lookValue(key, value)
  if value == nil then return false end
  self.db.look[key] = value
  return true
end

-- One step up (dir 1) or down (dir -1) of a number of the look, to the next
-- value of its range (from one between two steps, e.g. the background's
-- 0.97: the step next to it), or of the strata to the next one of STRATA.
-- Whether it changed.
function Methods:StepLook(key, dir)
  if key == "strata" then
    local now = self:Look().strata
    for i, name in ipairs(Settings.STRATA) do
      if name == now then
        local to = Settings.STRATA[i + (dir > 0 and 1 or -1)]
        return to ~= nil and self:SetLook("strata", to)
      end
    end
    return false
  end
  local range = Settings.LOOK_RANGES[key]
  if not range then return false end
  local lo, hi, step = range[1], range[2], range[3]
  local now = self:Look()[key]
  local k = (now - lo) / step
  local eps = 1e-6
  k = dir > 0 and math.floor(k + eps) + 1 or math.ceil(k - eps) - 1
  local before = now
  self:SetLook(key, math.max(lo, math.min(hi, lo + k * step)))
  return self:Look()[key] ~= before
end

-- Reset look: back to the defaults (today's look).
function Methods:ResetLook() self.db.look = {} end
