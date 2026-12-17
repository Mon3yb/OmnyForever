-- NeedyGreedy: the Board look (pure), kept per account in NeedyGreedyDB.look:
-- the Board's scale, its background opacity, its width, the most of the
-- screen height it grows to before it scrolls, and compact cards. Its
-- defaults are the look before 0.2.0; a stored number out of range is fitted
-- into it, anything else broken or unknown is left out (its default).
local _, ns = ...

local Look = {}
ns.Look = Look

Look.DEFAULTS = { scale = 1, opacity = 0.97, width = 300, maxHeight = 0.6, compact = false }
-- Numbers: { min, max, step }.
Look.RANGES = {
  scale = { 0.6, 1.6, 0.05 }, opacity = { 0.3, 1, 0.05 }, width = { 260, 440, 10 }, maxHeight = { 0.3, 0.9, 0.05 },
}

-- Rounded to 1/100 (steps of 0.05 add up to noise).
local function round(v) return math.floor(v * 100 + 0.5) / 100 end

-- A value as kept, or nil when it is none: a number fitted into its range
-- (whole steps: a whole number), a switch a boolean.
local function valid(key, v)
  local range = Look.RANGES[key]
  if range then
    if type(v) ~= "number" or v ~= v then return nil end
    v = math.max(range[1], math.min(range[2], v))
    if range[3] % 1 == 0 then return math.floor(v + 0.5) end
    return round(v)
  end
  if type(Look.DEFAULTS[key]) == "boolean" and type(v) == "boolean" then return v end
  return nil
end

local Store = {}
Store.__index = Store

-- The look kept in db (NeedyGreedyDB), junk dropped.
function Look.Open(db)
  local clean = {}
  if type(db.look) == "table" then
    for key in pairs(Look.DEFAULTS) do clean[key] = valid(key, db.look[key]) end
  end
  db.look = clean
  return setmetatable({ db = db }, Store)
end

-- The look now: { scale, opacity, width, maxHeight, compact } (a copy, defaults filled in).
function Store:Get()
  local look = {}
  for key, default in pairs(Look.DEFAULTS) do
    local v = self.db.look[key]
    if v == nil then v = default end
    look[key] = v
  end
  return look
end

-- Sets `key` to `value` (a number fitted into its range); false (and nothing
-- changes) for an unknown key or a wrong kind of value.
function Store:Set(key, value)
  if Look.DEFAULTS[key] == nil then return false end
  value = valid(key, value)
  if value == nil then return false end
  self.db.look[key] = value
  return true
end

-- One step up (dir 1) or down (dir -1) of a number, to the next value of its
-- range (from one between two steps, e.g. the background's 0.97: the step
-- next to it). Whether it changed.
function Store:Step(key, dir)
  local range = Look.RANGES[key]
  if not range then return false end
  local lo, hi, step = range[1], range[2], range[3]
  local before = self:Get()[key]
  local k = (before - lo) / step
  k = dir > 0 and math.floor(k + 1e-6) + 1 or math.ceil(k - 1e-6) - 1
  self:Set(key, math.max(lo, math.min(hi, lo + k * step)))
  return self:Get()[key] ~= before
end

-- Back to the defaults (today's look).
function Store:Reset() self.db.look = {} end

-- A number of the look as the tab shows it: the width in px, the rest in
-- percent (the maximum height of the screen's).
function Look.Text(key, value)
  if key == "width" then return value .. " px" end
  return math.floor(value * 100 + 0.5) .. "%"
end
