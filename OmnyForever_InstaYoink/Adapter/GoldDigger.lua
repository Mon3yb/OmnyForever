-- InstaYoink: who dropped an item, from GoldDigger's public
-- OmnyForever_GoldDigger.DroppedBy (an optional dependency): the mobs whose
-- corpses held it in the account's Sessions. InstaYoink keeps no such record
-- itself. Read at the time of asking (GoldDigger may load later or not at
-- all); guarded: it may be missing, error or give something else.
local _, ns = ...

local Droppers = {}
ns.Droppers = Droppers

-- How long (seconds) an answer is kept: the List editor asks for every row
-- each time it is shown anew, and GoldDigger reads all its Sessions for one.
Droppers.KEEP = 5

local kept = {} -- [item ID] = { at, list }

local function droppedBy()
  local gd = rawget(_G, "OmnyForever_GoldDigger")
  local fn = type(gd) == "table" and gd.DroppedBy
  return type(fn) == "function" and fn or nil
end

local function plain(v, kind)
  if ns.Game.IsSecret(v) or type(v) ~= kind then return nil end
  return v
end

-- Whether GoldDigger's DroppedBy is there.
function Droppers.Available()
  return droppedBy() ~= nil
end

-- Forgets the answers kept (GoldDigger is asked again).
function Droppers.Forget()
  kept = {}
end

-- The mobs that dropped item `id`, the most found first: { { name, zone
-- (nil: not known), count (how many were found), rate (the Drop Rate as
-- GoldDigger writes it, "42%"; nil: none), boss (a dungeon boss) }, ... }.
-- Empty without GoldDigger, for an item it never saw drop, or when its
-- answer is not a list; an entry without a name is left out.
function Droppers.Of(id)
  local list = {}
  local fn = droppedBy()
  if not fn or type(id) ~= "number" then return list end
  local now = ns.Game.Now()
  local k = kept[id]
  if k and now and now >= k.at and now - k.at <= Droppers.KEEP then return k.list end
  local ok, answer = pcall(fn, id)
  if ok and type(answer) == "table" then
    for _, mob in ipairs(answer) do
      local name = type(mob) == "table" and plain(mob.name, "string")
      if name and name ~= "" then
        list[#list + 1] = { name = name, zone = plain(mob.zone, "string"), count = plain(mob.count, "number") or 0,
          rate = plain(mob.rate, "string"), boss = plain(mob.boss, "boolean") == true }
      end
    end
  end
  if now then kept[id] = { at = now, list = list } end
  return list
end
