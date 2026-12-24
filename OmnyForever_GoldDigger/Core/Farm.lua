-- GoldDigger: what a Session farmed (pure). Where it was started says
-- nothing (a Zul'Farrak evening often starts in Tanaris); where its loot
-- fell does. A Farm is a zone or a dungeon, alone or in a group. A Session is
-- read into its legs, one per zone with loot of its own and MIN_LEG seconds;
-- the time between them belongs to no Farm. A Session that kept no Places
-- (before 0.14.0) is compared with the loot of the others and gets a
-- guess; the player can put any Session of one leg right (s.farm).
local _, ns = ...
local Session, Breakdown = ns.Session, ns.Breakdown

local Farm = {}
ns.Farm = Farm

Farm.MIN_LEG = 5 * 60 -- seconds: a zone passed through is no leg
Farm.MIN_BOXES = 5 -- this many containers opened from the bags are a part of their own (saved up, not farmed here); fewer count where they were opened
Farm.GUESS_SHARE = 0.75 -- of its kinds of items another Farm must have dropped, too
Farm.GUESS_ITEMS = 5 -- fewer kinds of items say too little
Farm.LUCK, Farm.LUCK_MIN, Farm.LUCK_MAX = 10, 1, 500 -- gold: a single item worth this is luck, not what a Farm usually pays
Farm.UNKNOWN = "Unknown zone"

-- The luck limit's next step up (`direction` 1) or down (-1).
local LUCK_STEPS = { 1, 2, 3, 5, 10, 15, 20, 30, 50, 75, 100, 150, 200, 300, 500 }
function Farm.StepLuck(gold, direction)
  return ns.Steps.Next(LUCK_STEPS, gold, direction)
end

local function list(t) return type(t) == "table" and t or {} end
local function number(v) return type(v) == "number" and v or 0 end

local function perHour(copper, seconds)
  return seconds > 0 and copper * 3600 / seconds or 0
end
Farm.PerHour = perHour

-- What of the items `counts` ({ [id] = count }) is luck: single items worth
-- `luck` copper or more.
local function luckOf(counts, unit, luck)
  local value = 0
  for id, n in pairs(counts) do
    if unit[id] and unit[id] >= luck then value = value + unit[id] * n end
  end
  return value
end

-- The zones of `s` until `now` in the order first seen: { place, time,
-- value, grouped (value looted in a group), money, items, kills ({ [boss] = looted }),
-- boxValue, boxItems (from containers opened there, in none of the others) },
-- and the containers opened: { count, value }.
local function zones(s, now, unit)
  local order, byName = {}, {}
  local boxes = { count = 0, value = 0 }
  local function zone(name)
    name = type(name) == "string" and name or Farm.UNKNOWN
    if not byName[name] then
      byName[name] = { place = name, time = 0, value = 0, grouped = 0, money = 0, items = {}, kills = {}, boxValue = 0, boxItems = {} }
      order[#order + 1] = byName[name]
    end
    return byName[name]
  end
  for _, p in ipairs(Session.Places(s, now)) do
    local z = zone(p.zone)
    z.time = z.time + p.seconds
  end
  for _, e in ipairs(list(s.sources)) do
    local value = number(e.money)
    for id, n in pairs(list(e.items)) do value = value + (unit[id] or 0) * n end
    if e.kind == "container" then
      boxes.count, boxes.value = boxes.count + number(e.looted), boxes.value + value
      local z = zone(e.zone)
      z.boxValue = z.boxValue + value
      for id, n in pairs(list(e.items)) do z.boxItems[id] = (z.boxItems[id] or 0) + n end
    else
      local z = zone(e.zone)
      z.value, z.money = z.value + value, z.money + number(e.money)
      if e.group then z.grouped = z.grouped + value end
      for id, n in pairs(list(e.items)) do z.items[id] = (z.items[id] or 0) + n end
      if e.kind == "mob" and ns.Bosses[e.id] then z.kills[e.id] = (z.kills[e.id] or 0) + number(e.looted) end
    end
  end
  return order, boxes
end

local function isGroup(z)
  if z.value <= 0 then return nil end
  return z.grouped > z.value / 2
end

local function runsOf(z)
  local runs = 0
  for _, n in pairs(z.kills) do runs = math.max(runs, n) end
  return runs
end

-- Session `s` read until `now`; `luck` in copper. Returns { legs = { {
-- place, group (true, false; nil: not known), time, haul, luck (part of
-- haul), runs } }, way, wayHaul (seconds between the legs and what was
-- looted there), boxes ({ count, value } or nil), recorded (its Places are known), haul, time }. One leg covers the
-- whole Session, way and boxes included.
function Farm.Read(s, now, luck)
  local unit = Breakdown.Units(s)
  local time, haul = Session.RunningTime(s, now), Session.Haul(s)
  local reading = { legs = {}, way = 0, wayHaul = 0, haul = haul, time = time, recorded = Breakdown.Recorded(s) }
  local order, boxes = zones(s, now, unit)
  local real = {}
  for _, z in ipairs(order) do
    if z.time >= Farm.MIN_LEG and z.value > 0 then real[#real + 1] = z end
  end
  if #real > 1 then
    if boxes.count >= Farm.MIN_BOXES then reading.boxes = boxes end
    local covered, inLegs = 0, 0
    for i, z in ipairs(real) do
      local value, lucky = z.value, luckOf(z.items, unit, luck)
      if not reading.boxes then value, lucky = value + z.boxValue, lucky + luckOf(z.boxItems, unit, luck) end
      covered, inLegs = covered + z.time, inLegs + value
      reading.legs[i] = { place = z.place, group = isGroup(z), time = z.time, haul = value, luck = lucky, runs = runsOf(z) }
    end
    reading.way = math.max(0, time - covered)
    reading.wayHaul = math.max(0, haul - inLegs - (reading.boxes and boxes.value or 0)) -- so that all parts add up to the Haul
    return reading
  end
  -- One leg: the only real one, else the zone with the most loot, else where it was started.
  local top = real[1]
  if not top then
    for _, z in ipairs(order) do
      if z.value > 0 and (not top or z.value > top.value) then top = z end
    end
  end
  local all = {}
  for _, e in ipairs(s.items) do
    if not Session.USED[e.source] then all[e.id] = (all[e.id] or 0) + e.count end
  end
  local leg = { place = top and top.place or type(s.zone) == "string" and s.zone or Farm.UNKNOWN,
    time = time, haul = haul, luck = luckOf(all, unit, luck), runs = top and runsOf(top) or 0 }
  if top then leg.group = isGroup(top) end
  local fixed = s.farm
  if type(fixed) == "table" then
    if type(fixed.name) == "string" then leg.place = fixed.name end
    if type(fixed.group) == "boolean" then leg.group = fixed.group end
    reading.fixed = true
  end
  reading.legs[1] = leg
  return reading
end

-- "Zul'Farrak", "4 dungeons" (every leg had bosses), "2 places".
local function nameOf(reading)
  local legs = reading.legs
  if #legs == 1 then return legs[1].place end
  local dungeons = true
  for _, leg in ipairs(legs) do dungeons = dungeons and leg.runs > 0 end
  return #legs .. (dungeons and " dungeons" or " places")
end

-- In a group or alone, when all its legs agree; nil: not known or both.
local function groupOf(reading)
  local group = reading.legs[1].group
  for _, leg in ipairs(reading.legs) do
    if leg.group ~= group then return nil end
  end
  return group
end

local function runsIn(reading)
  local runs = 0
  for _, leg in ipairs(reading.legs) do runs = runs + leg.runs end
  return runs
end

local function finish(reading)
  reading.name, reading.group, reading.runs = nameOf(reading), groupOf(reading), runsIn(reading)
  return reading
end

-- The kinds of items (IDs) `s` holds: a set and how many.
local function kinds(s)
  local set, n = {}, 0
  for _, e in ipairs(s.items) do
    if not set[e.id] then set[e.id], n = true, n + 1 end
  end
  return set, n
end

-- Gives the Sessions without Places a guess: { place, hits, of, from } when
-- at least GUESS_SHARE of its kinds of items dropped in another Farm, and
-- more of them than in the one it was started in. `seen` is what dropped
-- where: at first in the Sessions known for sure, then also in the old ones
-- whose loot fits best where they were started.
local function guess(saved, of)
  local seen, unsure = {}, {}
  local function learn(place, set)
    seen[place] = seen[place] or {}
    for id in pairs(set) do seen[place][id] = true end
  end
  for _, s in ipairs(saved) do
    local r = of[s]
    if r.recorded or r.fixed then
      if #r.legs == 1 then learn(r.legs[1].place, (kinds(s))) end
    else
      unsure[#unsure + 1] = { s = s, leg = r.legs[1] }
    end
  end
  local function hitsAt(place, set)
    local found = 0
    for id in pairs(set) do if seen[place] and seen[place][id] then found = found + 1 end end
    return found
  end
  -- The other Farm with the most of `set`, how many, and how many where it was started.
  local function likeliest(set, from)
    local best, hits
    for place in pairs(seen) do
      local found = hitsAt(place, set)
      if place ~= from and (found > (hits or 0) or (found == hits and place < best)) then best, hits = place, found end
    end
    return best, hits or 0, hitsAt(from, set)
  end
  local right = {}
  for _, u in ipairs(unsure) do
    u.set, u.n = kinds(u.s)
    local _, hits, own = likeliest(u.set, u.leg.place)
    if seen[u.leg.place] and own >= hits then right[#right + 1] = u end
  end
  for _, u in ipairs(right) do learn(u.leg.place, u.set) end
  for _, u in ipairs(unsure) do
    local best, hits, own = likeliest(u.set, u.leg.place)
    if best and hits > own and u.n >= Farm.GUESS_ITEMS and hits / u.n >= Farm.GUESS_SHARE then
      of[u.s].guess = { place = best, hits = hits, of = u.n, from = u.leg.place }
      u.leg.place = best
    end
  end
end

-- Whether a Farm is done alone or in a group, for the legs that do not know:
-- what all the others at the same place say.
local function fillGroups(saved, of)
  local known = {}
  for _, s in ipairs(saved) do
    for _, leg in ipairs(of[s].legs) do
      if leg.group ~= nil then
        if known[leg.place] == nil then known[leg.place] = leg.group
        elseif known[leg.place] ~= leg.group then known[leg.place] = "both" end
      end
    end
  end
  for _, s in ipairs(saved) do
    for _, leg in ipairs(of[s].legs) do
      if leg.group == nil and type(known[leg.place]) == "boolean" then leg.group = known[leg.place] end
    end
  end
end

function Farm.Key(place, group) return place .. (group and "|group" or "|alone") end

-- The saved Sessions as Farms: { of = { [session] = reading (Farm.Read with
-- name, group, runs and guess ({ place, hits, of, from }, nil when sure)) },
-- farms = { { key, place, group, sessions, time, haul, luck, rate (usual:
-- without the luck), runs, runTime, runHaul (of one run, without luck; nil
-- without runs) } } the best usual Rate first (those with less than ten
-- minutes last), byKey }.
function Farm.Book(saved, luck)
  local book = { of = {}, farms = {}, byKey = {} }
  for _, s in ipairs(saved) do book.of[s] = Farm.Read(s, s.stoppedAt or 0, luck) end
  guess(saved, book.of)
  fillGroups(saved, book.of)
  for _, s in ipairs(saved) do
    local reading, counted = finish(book.of[s]), {}
    reading.keys = {}
    for _, leg in ipairs(reading.legs) do
      local key = Farm.Key(leg.place, leg.group)
      local f = book.byKey[key]
      if not f then
        f = { key = key, place = leg.place, group = leg.group == true, sessions = 0, time = 0, haul = 0, luck = 0,
          runs = 0, inRuns = 0, runsHaul = 0 }
        book.byKey[key], book.farms[#book.farms + 1] = f, f
      end
      if not counted[key] then f.sessions, counted[key] = f.sessions + 1, true end
      reading.keys[key] = true
      f.time, f.haul, f.luck = f.time + leg.time, f.haul + leg.haul, f.luck + leg.luck
      if leg.runs > 0 then
        f.runs, f.inRuns, f.runsHaul = f.runs + leg.runs, f.inRuns + leg.time, f.runsHaul + leg.haul - leg.luck
      end
    end
  end
  for _, f in ipairs(book.farms) do
    f.rate = perHour(f.haul - f.luck, f.time)
    if f.runs > 0 then f.runTime, f.runHaul = f.inRuns / f.runs, f.runsHaul / f.runs end
  end
  table.sort(book.farms, function(a, b)
    local longA, longB = a.time >= 600, b.time >= 600
    if longA ~= longB then return longA end
    if a.rate ~= b.rate then return a.rate > b.rate end
    return a.key < b.key
  end)
  return book
end

-- The running or paused Session: Farm.Read with name, group and runs, and
-- `usual`, the usual Rate of the Farm in `book` it is in (nil: none yet).
-- `inDungeon`: the character is in a dungeon now, that is the Farm, loot or
-- not, and `grouped` says how while no loot there does. Outside and without
-- loot it is on the way (`onTheWay`), its name the zone.
function Farm.Live(s, now, luck, book, inDungeon, grouped)
  local reading = finish(Farm.Read(s, now, luck))
  local here = type(s.place) == "table" and s.place.zone or nil
  if inDungeon and here and #reading.legs == 1 and not reading.fixed then
    local leg = reading.legs[1]
    if leg.place ~= here then leg.runs, leg.group = 0, nil end
    if leg.group == nil then leg.group = grouped == true end
    leg.place, reading.name, reading.group, reading.runs = here, here, leg.group, leg.runs
  elseif reading.haul == 0 then
    reading.onTheWay, reading.name = true, here or reading.name
  end
  local farm = #reading.legs == 1 and not reading.onTheWay and book.byKey[Farm.Key(reading.legs[1].place, reading.group)]
  reading.usual = farm and farm.rate or nil
  return reading
end

-- The player says what `s` farmed: the place and whether in a group (nil:
-- as read); nothing for both takes it back. Only text and booleans are kept.
function Farm.Fix(s, name, group)
  name = type(name) == "string" and name:match("^%s*(.-)%s*$") or nil
  if name == "" then name = nil end
  if type(group) ~= "boolean" then group = nil end
  s.farm = (name ~= nil or group ~= nil) and { name = name, group = group } or nil
end

-- The places to choose from for `s`, the likeliest first: the guess, what it
-- is read as, where it was started, then the other Farms by time spent.
function Farm.Choices(s, book, most)
  local choices, seen = {}, {}
  local function add(place)
    if type(place) == "string" and place ~= Farm.UNKNOWN and not seen[place] and #choices < most then
      seen[place], choices[#choices + 1] = true, place
    end
  end
  local r = book.of[s]
  if r then add(r.legs[1].place) end
  add(s.zone)
  for _, p in ipairs(Session.Places(s, 0)) do if p.seconds >= Farm.MIN_LEG then add(p.zone) end end
  local others = {}
  for i, f in ipairs(book.farms) do others[i] = f end
  table.sort(others, function(a, b)
    if a.time ~= b.time then return a.time > b.time end
    return a.key < b.key
  end)
  for _, f in ipairs(others) do add(f.place) end
  return choices
end
