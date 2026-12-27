-- GoldDigger: the Drop Rates of one mob (pure): what its corpses held, over
-- many Sessions. Counted per corpse looted, not per kill: an empty corpse
-- opens no loot window. Only corpses looted alone give a rate; in a group
-- others loot too and items are rolled for, so that part has counts alone.
local _, ns = ...

local Drops = {}
ns.Drops = Drops

Drops.MIN_CORPSES = 10 -- fewer corpses: no rate at all
Drops.SURE_CORPSES = 30 -- fewer corpses, or
Drops.SURE_COUNT = 5 -- fewer of the item found: the rate is unsure

local function number(v) return type(v) == "number" and v or 0 end
local function each(t) return pairs(type(t) == "table" and t or {}) end

local function part()
  return { corpses = 0, here = 0, money = 0, items = {}, byId = {} }
end

local function itemOf(p, id)
  local item = p.byId[id]
  if not item then
    item = { id = id, count = 0, on = 0, of = 0 }
    p.byId[id], p.items[#p.items + 1] = item, item
  end
  return item
end

-- Adds a Source entry of a Session to the part `p`. An entry without `drops`
-- (before 0.19.0) leaves its skins out: a corpse someone else had emptied
-- counted as a mob then when skinned. In later ones leather is a real drop
-- (the scales of a murloc).
local function add(p, e, isHere, isLeather)
  local looted = number(e.looted)
  local clean = type(e.drops) == "table"
  p.corpses, p.money = p.corpses + looted, p.money + number(e.money)
  if isHere then p.here = p.here + looted end
  for _, items in ipairs({ e.items or false, e.used or false }) do -- one disenchanted or opened later dropped, too
    for id, n in each(items) do
      local leather = isLeather(id)
      if clean or not leather then
        local item = itemOf(p, id)
        item.count, item.leather = item.count + number(n), leather
      end
    end
  end
  if clean then
    p.known = (p.known or 0) + looted
    for id, n in pairs(e.drops) do
      local item = itemOf(p, id)
      item.on = item.on + number(n)
    end
  end
end

local function finish(p, links, rated)
  if p.corpses == 0 and #p.items == 0 then return nil end
  p.rated = rated and p.corpses >= Drops.MIN_CORPSES
  for _, item in ipairs(p.items) do
    item.link = links[item.id]
    local corpses = item.leather and number(p.known) or p.corpses -- those its count is from
    if rated and corpses >= Drops.MIN_CORPSES then
      item.per100 = item.count * 100 / corpses
      item.unsure = corpses < Drops.SURE_CORPSES or item.count < Drops.SURE_COUNT
    end
    if rated and item.on > 0 and number(p.known) > 0 then item.of = p.known else item.on, item.of = nil, nil end
  end
  table.sort(p.items, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return a.id < b.id
  end)
  p.byId, p.known = nil, nil
  return p
end

-- What the corpses of NPC `npc` held in `sessions`, looted alone and in a
-- group: { alone, group }, each nil without any, else { corpses, here (of
-- them in the Session `chosen`), money (copper), rated (enough corpses for a
-- rate), items = { { id, link, count, per100 (how many per 100 corpses; nil:
-- not rated), unsure, on, of (on how many of how many corpses, where that
-- was kept; else nil) } }, the most found first }.
-- `isLeather(id)`: the item is a skin, a hide or a scale.
function Drops.Of(sessions, npc, chosen, isLeather)
  local alone, group, links = part(), part(), {}
  for _, s in ipairs(sessions) do
    local found = false
    for _, e in ipairs(type(s.sources) == "table" and s.sources or {}) do
      if e.kind == "mob" and e.id == npc then
        add(e.group and group or alone, e, s == chosen, isLeather)
        found = true
      end
    end
    for _, item in ipairs(found and s.items or {}) do links[item.id] = links[item.id] or item.link end
  end
  return { alone = finish(alone, links, true), group = finish(group, links, false) }
end

-- Who dropped item `item`: the mobs whose corpses held it in `sessions`, as
-- { { npc, name (the Session's, else nameOf("mob", npc); nil: none known),
-- zone (where most of them were found; nil: not kept), count (how many were
-- found, alone and in a group), per100 and unsure (the Drop Rate as in
-- Drops.Of, from the corpses looted alone; nil without enough of them) } },
-- the most found first. A skin or hide (`isLeather(id)`) is no drop.
function Drops.By(sessions, item, nameOf, isLeather)
  local mobs, byId = {}, {}
  if type(item) ~= "number" or (isLeather and isLeather(item)) then return mobs end
  for _, s in ipairs(type(sessions) == "table" and sessions or {}) do
    for _, e in ipairs(type(s.sources) == "table" and s.sources or {}) do
      if e.kind == "mob" and type(e.id) == "number" then
        local mob = byId[e.id]
        if not mob then
          mob = { npc = e.id, count = 0, corpses = 0, alone = 0, zones = {} }
          byId[e.id] = mob
        end
        mob.name = mob.name or (type(e.name) == "string" and e.name) or nil
        local n = number(type(e.items) == "table" and e.items[item]) + number(type(e.used) == "table" and e.used[item])
        if n > 0 then
          if mob.count == 0 then mobs[#mobs + 1] = mob end
          mob.count = mob.count + n
          if type(e.zone) == "string" and e.zone ~= "" then mob.zones[e.zone] = (mob.zones[e.zone] or 0) + n end
        end
        if not e.group then mob.corpses, mob.alone = mob.corpses + number(e.looted), mob.alone + n end
      end
    end
  end
  for _, mob in ipairs(mobs) do
    mob.name = mob.name or (nameOf and nameOf("mob", mob.npc)) or nil
    local most = 0
    for zone, n in pairs(mob.zones) do
      if n > most or (n == most and zone < mob.zone) then mob.zone, most = zone, n end
    end
    if mob.alone > 0 and mob.corpses >= Drops.MIN_CORPSES then
      mob.per100 = mob.alone * 100 / mob.corpses
      mob.unsure = mob.corpses < Drops.SURE_CORPSES or mob.alone < Drops.SURE_COUNT
    end
    mob.zones, mob.corpses, mob.alone = nil, nil, nil
  end
  table.sort(mobs, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return a.npc < b.npc
  end)
  return mobs
end

-- A rate as it is written: "42%", "~0.8%" (unsure);
-- over 100% when a corpse holds several.
function Drops.RateText(item)
  local per = item.per100
  return (item.unsure and "~" or "") .. (per < 1 and string.format("%.1f", math.max(0.1, per)) or math.floor(per + 0.5)) .. "%"
end
