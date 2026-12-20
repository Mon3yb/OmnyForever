-- LootSnitch: the Loot Rules as text. Pure: no client calls. A Loot Rules
-- table is { method = key, master = name or nil, threshold = number or nil };
-- the method key is the client's loot method in lower case ("group",
-- "needbeforegreed", "masterlooter", ...).
local _, ns = ...

local Rules = {}
ns.Rules = Rules

-- The names the player reads for each method key (the client's Enum.LootMethod
-- names lowered, and the older global API's strings).
Rules.METHOD_NAMES = {
  freeforall = "Free for All",
  roundrobin = "Round Robin",
  master = "Master Looter",
  masterlooter = "Master Looter",
  group = "Group Loot",
  needbeforegreed = "Need Before Greed",
  personal = "Personal Loot",
  personalloot = "Personal Loot",
}

-- The loot methods a Reaction can be set for, in the tab's order. The keys
-- are canonical: Rules.Canon maps the client's other spellings onto them.
Rules.METHODS = { "masterlooter", "needbeforegreed", "freeforall", "roundrobin", "personal", "group" }

local CANON = { master = "masterlooter", personalloot = "personal" }

-- The canonical key of a method key ("master" -> "masterlooter").
function Rules.Canon(key)
  return CANON[key] or key
end

-- How a Change Popup reacts: "alarm" (red, raid warning sound), "popup"
-- (quiet), "off" (nothing). The stronger wins when several parts change.
Rules.REACTIONS = { "alarm", "popup", "off" }
local STRENGTH = { off = 0, popup = 1, alarm = 2 }

-- The Reaction to the change from `old` to `new` Loot Rules under `react`
-- ({ method = { [key] = reaction }, looter, thresholdUp, thresholdDown }):
-- the method's row when the method changed (an unknown method: "alarm"),
-- `looter` when only the master looter changed, `thresholdUp`/`thresholdDown`
-- when the threshold rose or fell (an unknown threshold counts as rising).
function Rules.Reaction(old, new, react)
  local best = "off"
  local function take(r)
    if STRENGTH[r] and STRENGTH[r] > STRENGTH[best] then best = r end
  end
  if old.method ~= new.method then
    take((react.method or {})[Rules.Canon(new.method)] or "alarm")
  elseif Rules.IsMaster(new.method) and old.master ~= new.master then
    take(react.looter)
  end
  if old.threshold ~= new.threshold then
    local fell = type(old.threshold) == "number" and type(new.threshold) == "number" and new.threshold < old.threshold
    take(fell and react.thresholdDown or react.thresholdUp)
  end
  return best
end

-- { [number] = key } from the client's Enum.LootMethod ({ Group = 3, ... }).
function Rules.EnumKeys(enum)
  local keys = {}
  if type(enum) == "table" then
    for name, value in pairs(enum) do
      if type(name) == "string" then keys[value] = name:lower() end
    end
  end
  return keys
end

-- The method key of what the client returned: a number through `enumKeys`
-- ("method7" for one the enum does not name), a string lowered, nil for nil.
function Rules.MethodKey(method, enumKeys)
  if method == nil then return nil end
  if type(method) == "number" then return (enumKeys and enumKeys[method]) or ("method" .. method) end
  return tostring(method):lower()
end

function Rules.IsMaster(key)
  return key == "master" or key == "masterlooter"
end

-- The quality names and colours the texts use: quality(t) returns the name of
-- quality t and its colour as "|cffrrggbb" (either may be nil). Set by Main
-- from the client; the default names a quality by its number.
local quality = function() end
function Rules.SetQuality(fn) quality = fn or function() end end

function Rules.MethodText(key)
  if not key then return "|cffaaaaaaunknown|r" end
  return Rules.METHOD_NAMES[key] or key
end

-- "Uncommon" in its quality colour, nil for no threshold.
function Rules.ThresholdText(t)
  if t == nil then return nil end
  local name, hex = quality(t)
  name = name or ("quality " .. tostring(t))
  if hex then return hex .. name .. "|r" end
  return name
end

-- The Loot Rules, one line each: Loot, Master looter (with master loot), Threshold.
function Rules.Text(r)
  local lines = { "Loot: |cffffffff" .. Rules.MethodText(r.method) .. "|r" }
  if Rules.IsMaster(r.method) then lines[#lines + 1] = "Master looter: |cffffff00" .. (r.master or "?") .. "|r" end
  local t = Rules.ThresholdText(r.threshold)
  if t then lines[#lines + 1] = "Threshold: " .. t end
  return table.concat(lines, "\n")
end

local ARROW = " |cffffd100->|r "

-- Only what changed from `old` to `new`, as "old -> new" lines (so it never
-- reads "Uncommon -> Uncommon"); the whole rules when nothing it shows changed.
function Rules.ChangeText(old, new)
  local lines = {}
  if old.method ~= new.method then
    lines[#lines + 1] = "Loot: |cffaaaaaa" .. Rules.MethodText(old.method) .. "|r" .. ARROW
      .. "|cffffffff" .. Rules.MethodText(new.method) .. "|r"
  end
  if Rules.IsMaster(new.method) and (old.master ~= new.master or old.method ~= new.method) then
    lines[#lines + 1] = "Master looter: |cffffff00" .. (new.master or "?") .. "|r"
  end
  if old.threshold ~= new.threshold then
    lines[#lines + 1] = "Threshold: " .. (Rules.ThresholdText(old.threshold) or "?") .. ARROW
      .. (Rules.ThresholdText(new.threshold) or "?")
  end
  if #lines == 0 then return Rules.Text(new) end
  return table.concat(lines, "\n")
end

-- Whether two Loot Rules are the same.
function Rules.Same(a, b)
  return a.method == b.method and a.master == b.master and a.threshold == b.threshold
end

-- The text as one chat line.
function Rules.Line(text)
  return (text:gsub("\n", ", "))
end
