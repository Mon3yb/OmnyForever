-- GoldDigger: what a Session's Places and Sources say to the farmer (pure):
-- the Haul and Rate per Place, the short Places folded into "On the way",
-- and per Source ("Loot from" in the tab) how many were looted and what
-- they were worth. An item's worth is its Item Value in the Session (so a
-- Reprice moves it too).
local _, ns = ...
local Session = ns.Session

local Breakdown = {}
ns.Breakdown = Breakdown

-- A Place with less running time than this, or without loot, is "On the way".
Breakdown.FOLD_SECONDS = 2 * 60
-- A Place with less running time than this shows no Rate (20 s and one
-- corpse would make a Rate of hundreds of gold).
Breakdown.MIN_RATE_SECONDS = 3 * 60

-- Whether the Session recorded Places or Sources (0.14.0 on).
function Breakdown.Recorded(s)
  return (type(s.places) == "table" and #s.places > 0) or (type(s.sources) == "table" and #s.sources > 0)
    or type(s.place) == "table"
end

-- The worth of one of each item the Session holds valued: { [id] = copper }
-- (its value over its count, all price sources together; Used up ones left
-- out), and a link per item.
local function units(s)
  local value, count, links = {}, {}, {}
  for _, e in ipairs(type(s.items) == "table" and s.items or {}) do
    if type(e.id) == "number" then
      links[e.id] = links[e.id] or e.link
      if type(e.value) == "number" and type(e.count) == "number" and e.count > 0 and not Session.USED[e.source] then
        value[e.id], count[e.id] = (value[e.id] or 0) + e.value, (count[e.id] or 0) + e.count
      end
    end
  end
  local unit = {}
  for id, v in pairs(value) do unit[id] = v / count[id] end
  return unit, links
end

-- What a Source entry's loot is worth: its money and its items at their
-- worth; second result: whether some item has no value yet. Third: its most
-- valuable item's ID (for naming an object by what it gave).
local function worth(e, unit)
  local value, unvalued, top, topValue = type(e.money) == "number" and e.money or 0, false, nil, -1
  for id, n in pairs(type(e.items) == "table" and e.items or {}) do
    if unit[id] then
      local v = math.floor(unit[id] * n + 0.5)
      value = value + v
      if v > topValue then top, topValue = id, v end
    else
      unvalued = true
      if top == nil then top = id end
    end
  end
  return value, unvalued, top
end

local function samePlace(a, b)
  return a.zone == b.zone and a.subzone == b.subzone
end

-- The Places of `s` until `now`, the most valuable first: { rows = { {
-- mapID, zone, subzone, seconds, haul, unvalued, rate (copper per hour; nil
-- under MIN_RATE_SECONDS), share (of the Session's Haul; nil without one) } },
-- onTheWay = { seconds, haul, places } or nil, best = the row with the
-- highest Rate or nil }.
function Breakdown.Places(s, now)
  local unit = units(s)
  local places = {}
  for _, p in ipairs(Session.Places(s, now)) do
    places[#places + 1] = { mapID = p.mapID, zone = p.zone, subzone = p.subzone, seconds = p.seconds, haul = 0, unvalued = false }
  end
  for _, e in ipairs(type(s.sources) == "table" and s.sources or {}) do
    for _, p in ipairs(places) do
      if samePlace(p, e) then
        local value, unvalued = worth(e, unit)
        p.haul, p.unvalued = p.haul + value, p.unvalued or unvalued
        break
      end
    end
  end
  local total = Session.Haul(s)
  local rows, onTheWay, best = {}, nil, nil
  for _, p in ipairs(places) do
    if p.seconds < Breakdown.FOLD_SECONDS or (p.haul == 0 and not p.unvalued) then
      onTheWay = onTheWay or { seconds = 0, haul = 0, places = 0 }
      onTheWay.seconds, onTheWay.haul, onTheWay.places = onTheWay.seconds + p.seconds, onTheWay.haul + p.haul, onTheWay.places + 1
    else
      if p.seconds >= Breakdown.MIN_RATE_SECONDS then p.rate = math.floor(p.haul * 3600 / p.seconds + 0.5) end
      if total > 0 then p.share = p.haul / total end
      rows[#rows + 1] = p
      if p.rate and (not best or p.rate > best.rate) then best = p end
    end
  end
  table.sort(rows, function(a, b)
    if a.haul ~= b.haul then return a.haul > b.haul end
    return a.seconds > b.seconds
  end)
  return { rows = rows, onTheWay = onTheWay, best = best }
end

-- The Sources of `s` over all its Places, solo and in a group together, the
-- most valuable first: { { kind, id, name, looted, money, value, unvalued,
-- each (value per one looted; nil when none was counted), share, group
-- (some of it in a group), topLink (its most valuable item's link) } }.
-- `nameOf(kind, id)` (optional): a name the Session did not keep.
function Breakdown.LootFrom(s, nameOf)
  local unit, links = units(s)
  local rows, byKey = {}, {}
  for _, e in ipairs(type(s.sources) == "table" and s.sources or {}) do
    local key = tostring(e.kind) .. ":" .. tostring(e.id)
    local row = byKey[key]
    if not row then
      row = { kind = e.kind, id = e.id, looted = 0, money = 0, value = 0, unvalued = false, group = false, items = {} }
      byKey[key], rows[#rows + 1] = row, row
    end
    row.name = row.name or e.name
    row.looted = row.looted + (type(e.looted) == "number" and e.looted or 0)
    row.money = row.money + (type(e.money) == "number" and e.money or 0)
    for id, n in pairs(type(e.items) == "table" and e.items or {}) do row.items[id] = (row.items[id] or 0) + n end
    row.group = row.group or e.group == true
  end
  local total = Session.Haul(s)
  for _, row in ipairs(rows) do
    local value, unvalued, top = worth(row, unit)
    row.value, row.unvalued, row.topLink = value, unvalued, top and links[top]
    if not row.name and nameOf and row.id then row.name = nameOf(row.kind, row.id) end
    if row.looted > 0 then row.each = math.floor(value / row.looted + 0.5) end
    if total > 0 then row.share = value / total end
    row.items = nil
  end
  table.sort(rows, function(a, b) return a.value > b.value end)
  return rows
end

-- What the tab calls a Source that has no name.
local UNNAMED = {
  container = "From your bags", fishing = "Fishing loot", hidden = "Loot in the instance",
  share = "Group money", roll = "Won rolls", other = "Other loot",
}

-- The label of a LootFrom row: its name; an NPC without one (inside an
-- instance the client hides who was targeted) "NPC 7267 · <its most valuable
-- item>"; an object its most valuable item.
function Breakdown.Label(r)
  if r.name then return r.name end
  local top = r.topLink and ns.Format.LinkName(r.topLink)
  if r.kind == "object" and top then return top end
  if (r.kind == "mob" or r.kind == "gather") and r.id then return "NPC " .. r.id .. (top and (" \194\183 " .. top) or "") end
  if r.kind == "object" and r.id then return "Object " .. r.id end
  return UNNAMED[r.kind] or tostring(r.kind)
end

-- How many kinds of Sources `rows` has.
function Breakdown.Kinds(rows)
  local seen, n = {}, 0
  for _, r in ipairs(rows) do
    if not seen[r.kind] then seen[r.kind], n = true, n + 1 end
  end
  return n
end
