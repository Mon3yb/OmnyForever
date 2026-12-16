-- SnackBar: the store (pure). Everything SnackBar keeps in SnackBarDB (per
-- account): the Snacks each character tracks, in their order on the Bar; the
-- Learned Buffs (per item, for every character); the Bar's settings and its
-- position. A value that is missing or broken reads as its default.
local _, ns = ...

local Snacks = {}
ns.Snacks = Snacks

Snacks.VERSION = 1
Snacks.MAX = 12 -- Snacks per character

-- The Layouts: "one" = One Bar (count and time on each icon), "stacked" =
-- Stacked (the Count Bar with the Timer Bar on top of it).
Snacks.LAYOUTS = { "one", "stacked" }
Snacks.ORIENTATIONS = { "horizontal", "vertical" }

-- The settings: their defaults and, for numbers, { min, max, step }.
Snacks.DEFAULTS = {
  layout = "one", orientation = "horizontal",
  size = 36, gap = 4, scale = 100,
  lowCount = 3, -- a count at or below it is shown as low (0 = never)
  warnSeconds = 120, -- a Buff with this little time left is shown as running out (0 = never)
  shown = true, locked = false, background = true, clickToUse = true, hideEmpty = false,
}
Snacks.RANGES = {
  size = { 24, 56, 2 }, gap = { 0, 12, 1 }, scale = { 50, 200, 10 },
  lowCount = { 0, 20, 1 }, warnSeconds = { 0, 600, 30 },
}
local CHOICES = { layout = Snacks.LAYOUTS, orientation = Snacks.ORIENTATIONS }

local function isChoice(key, value)
  for _, v in ipairs(CHOICES[key] or {}) do if v == value then return true end end
  return false
end

-- value fitted into key's range and step, or nil when it is no number.
local function fit(key, value)
  local range = Snacks.RANGES[key]
  value = tonumber(value)
  if not value then return nil end
  local lo, hi, step = range[1], range[2], range[3]
  value = lo + math.floor((value - lo) / step + 0.5) * step
  return math.max(lo, math.min(hi, value))
end

-- A setting as stored, or its default when the stored one is no valid value.
local function valid(key, value)
  local default = Snacks.DEFAULTS[key]
  if CHOICES[key] then return isChoice(key, value) and value or default end
  if Snacks.RANGES[key] then return fit(key, value) or default end
  if type(default) == "boolean" then
    if type(value) == "boolean" then return value end
    return default
  end
  return default
end

local Store = {}
Store.__index = Store

-- Opens the store on db (SnackBarDB, a table), repairing what is broken.
function Snacks.Open(db)
  db.version = Snacks.VERSION
  if type(db.settings) ~= "table" then db.settings = {} end
  if type(db.characters) ~= "table" then db.characters = {} end
  if type(db.buffs) ~= "table" then db.buffs = {} end
  return setmetatable({ db = db }, Store)
end

-- The settings, each a valid value (a copy).
function Store:Settings()
  local s = {}
  for key in pairs(Snacks.DEFAULTS) do s[key] = valid(key, self.db.settings[key]) end
  return s
end

-- Sets key to value (fitted into its range); false for an unknown key or an
-- invalid value.
function Store:Set(key, value)
  if Snacks.DEFAULTS[key] == nil then return false end
  if CHOICES[key] and not isChoice(key, value) then return false end
  if Snacks.RANGES[key] then
    value = fit(key, value)
    if not value then return false end
  end
  if type(Snacks.DEFAULTS[key]) == "boolean" and type(value) ~= "boolean" then return false end
  self.db.settings[key] = value
  return true
end

-- One step up (dir 1) or down (dir -1) for a number setting.
function Store:Step(key, dir)
  local range = Snacks.RANGES[key]
  if not range then return false end
  return self:Set(key, valid(key, self.db.settings[key]) + dir * range[3])
end

-- The character's entry, created on first write.
local function character(self, name, create)
  local c = self.db.characters[name]
  if type(c) ~= "table" then
    if not create then return nil end
    c = {}
    self.db.characters[name] = c
  end
  if type(c.snacks) ~= "table" then c.snacks = {} end
  return c
end

-- The item IDs of the character's Snacks in their order on the Bar (a copy;
-- broken and repeated ones left out).
function Store:List(name)
  local c = name and character(self, name, false)
  local list, seen = {}, {}
  for _, id in ipairs(c and c.snacks or {}) do
    id = tonumber(id)
    if id and id > 0 and not seen[id] and #list < Snacks.MAX then
      seen[id] = true
      list[#list + 1] = id
    end
  end
  return list
end

-- Adds item ID to the end of the character's Snacks. Returns true, or false
-- and why not ("tracked", "full", "invalid").
function Store:Add(name, id)
  id = tonumber(id)
  if not name or not id or id <= 0 then return false, "invalid" end
  local list = self:List(name)
  for _, v in ipairs(list) do if v == id then return false, "tracked" end end
  if #list >= Snacks.MAX then return false, "full" end
  list[#list + 1] = id
  character(self, name, true).snacks = list
  return true
end

function Store:Remove(name, id)
  local list, kept = self:List(name), {}
  for _, v in ipairs(list) do if v ~= id then kept[#kept + 1] = v end end
  if #kept == #list then return false end
  character(self, name, true).snacks = kept
  return true
end

-- Moves item ID one place towards the start (dir -1) or the end (dir 1).
function Store:Move(name, id, dir)
  local list = self:List(name)
  for i, v in ipairs(list) do
    local j = i + dir
    if v == id and list[j] then
      list[i], list[j] = list[j], list[i]
      character(self, name, true).snacks = list
      return true
    end
  end
  return false
end

-- The Snacks of the account's other characters (each once, sorted by item
-- ID), to offer in the tab.
function Store:Others(name)
  local list, seen = {}, {}
  for other in pairs(self.db.characters) do
    if other ~= name then
      for _, id in ipairs(self:List(other)) do
        if not seen[id] then seen[id] = true; list[#list + 1] = id end
      end
    end
  end
  table.sort(list)
  return list
end

-- Learned Buffs ------------------------------------------------------------------------

-- The Learned Buff of an item: { spells = { [spellID] = name }, duration }
-- or nil. duration is the full time of its Buff as last seen (nil unknown).
function Store:Learned(id)
  local b = self.db.buffs[id]
  if type(b) ~= "table" then return nil end
  if type(b.spells) ~= "table" then b.spells = {} end
  if type(b.duration) ~= "number" or b.duration <= 0 then b.duration = nil end
  return b
end

-- Remembers that the item gives the Buff spellID (name for the tab).
function Store:Learn(id, spellID, name)
  if type(id) ~= "number" or type(spellID) ~= "number" then return false end
  local b = self:Learned(id) or {}
  b.spells = b.spells or {}
  b.spells[spellID] = type(name) == "string" and name or true
  self.db.buffs[id] = b
  return true
end

-- Remembers the full time of the item's Buff, for the Estimate.
function Store:SetDuration(id, duration)
  if type(id) ~= "number" or type(duration) ~= "number" or duration <= 0 then return end
  local b = self:Learned(id) or { spells = {} }
  b.duration = duration
  self.db.buffs[id] = b
end

-- Forgets what was learned about the item's Buff.
function Store:Forget(id)
  local had = self.db.buffs[id] ~= nil
  self.db.buffs[id] = nil
  return had
end

-- Position ------------------------------------------------------------------------------

function Store:Position()
  local p = self.db.position
  if type(p) == "table" and type(p.point) == "string" then
    return { point = p.point, relPoint = type(p.relPoint) == "string" and p.relPoint or p.point,
      x = tonumber(p.x) or 0, y = tonumber(p.y) or 0 }
  end
end

function Store:SetPosition(point, relPoint, x, y)
  if point == nil then self.db.position = nil return end
  self.db.position = { point = point, relPoint = relPoint, x = x, y = y }
end
