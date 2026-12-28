-- InstaYoink: Boss mail (pure). In the dungeons the player ticked, the blue
-- items of a boss stay in the corpse: the game mails them when the character
-- leaves the dungeon (Zul'Farrak, 2026-12-28: 8 of 8, in one mail, before any
-- reset). This keeps which dungeons are on, what was left (the Receipts) and
-- matches it with the mailbox. Per account in InstaYoinkDB.mail: { on =
-- { [mapID] = true }, proof = { [mapID] = "ok" | "bad" | "new" }, places = { [mapID]
-- = name of a dungeon entered }, items = Receipts, oldest first,
-- log = what the last loot windows with boss mail did (for reports) }.
-- A Receipt: { guid (the corpse), id, link, count, npc, boss, map, who (the
-- character), at (left when), state ("left", "arrived", "missing"), out (when
-- the character was first seen outside), visits (mailboxes looked through
-- since without it), sent (when its mail was sent) }. Times: seconds since 1970.
local _, ns = ...

local Mail = {}
ns.Mail = Mail

Mail.RARE = 3 -- only blue items: nothing says that another quality is mailed
Mail.MAIL_DAYS = 30 -- how long the game's mail lies in the mailbox
Mail.SLACK = 120 -- seconds a mail may seem older than the item left
Mail.SAME_MAIL = 300 -- seconds within which two readings are the same mail
Mail.OUT_MIN = 600 -- a mailbox counts as looked through this long after leaving
Mail.VISITS = 2 -- so many of them without the item: missing
Mail.MAX = 200 -- Receipts kept
-- Dungeons whose bosses' mail was seen to arrive before this Module looked.
Mail.PROVEN = { [209] = true }

local Methods = {}
Methods.__index = Methods

local STATES = { left = true, arrived = true, missing = true }

local function tableOf(db, key)
  if type(db[key]) ~= "table" then db[key] = {} end
  return db[key]
end

function Mail.Open(db)
  for _, key in ipairs({ "on", "proof", "places" }) do
    for map, v in pairs(tableOf(db, key)) do
      local good = type(map) == "number" and (key == "on" and v == true or key == "proof" and (v == "ok" or v == "bad" or v == "new")
        or key == "places" and type(v) == "string")
      if not good then db[key][map] = nil end
    end
  end
  tableOf(db, "log")
  local items = {}
  for _, e in ipairs(tableOf(db, "items")) do
    if type(e) == "table" and type(e.guid) == "string" and type(e.id) == "number" and type(e.map) == "number"
      and type(e.at) == "number" and STATES[e.state] then items[#items + 1] = e end
  end
  db.items = items
  return setmetatable({ db = db }, Methods)
end

-- The dungeons ------------------------------------------------------------------------

function Methods:On(map) return map ~= nil and self.db.on[map] == true end

-- "ok" (its boss mail arrived), "bad" (it did not: it was turned off), nil
-- (not tested yet).
function Methods:Proof(map)
  if map == nil then return nil end
  local proof = self.db.proof[map] or (Mail.PROVEN[map] and "ok") or nil
  return proof ~= "new" and proof or nil
end

-- Whether InstaYoink knows a boss of dungeon `map`; without one it leaves nothing.
function Mail.Known(map) return map ~= nil and ns.Bosses[map] ~= nil end

-- Turns dungeon `map` on or off; whether it changed. On again after mail
-- went missing: it has to prove itself anew.
function Methods:Set(map, on)
  on = on == true
  if type(map) ~= "number" or self:On(map) == on or (on and not Mail.Known(map)) then return false end
  self.db.on[map] = on or nil
  if on and self.db.proof[map] == "bad" then self.db.proof[map] = "new" end
  return true
end

-- The character entered dungeon `map` named `name` (the client's language).
function Methods:Entered(map, name)
  if type(map) == "number" and type(name) == "string" and name ~= "" then self.db.places[map] = name end
end

-- A dungeon's name without its wing ("Stratholme (Main Gate)", "Scarlet Monastery - Library").
function Mail.PlainName(name)
  return (name:gsub("%s*%b()%s*$", ""):gsub("%s+%-%s+.*$", ""))
end

-- The dungeons to choose from, by name: { { map, name, known }, ... }, one per
-- map: the group finder's (`finder`: { { map, name }, ... }, one per wing), the
-- ones entered and the ones that are on. `nameOf(map)` (optional): the
-- client's own name of the instance.
function Methods:Dungeons(finder, nameOf)
  local names = {}
  local function offer(map, name, wing)
    if type(map) ~= "number" or names[map] then return end
    local own = nameOf and nameOf(map)
    names[map] = own or (name and (wing and Mail.PlainName(name) or name)) or (ns.Bosses[map] and ns.Bosses[map].name)
      or ("dungeon " .. map)
  end
  for map, name in pairs(self.db.places) do offer(map, name) end
  for _, d in ipairs(finder or {}) do offer(d.map, d.name, true) end
  for map in pairs(ns.Bosses) do offer(map, ns.Bosses[map].name) end
  for map in pairs(self.db.on) do offer(map) end
  local list = {}
  for map, name in pairs(names) do list[#list + 1] = { map = map, name = name, known = Mail.Known(map) } end
  -- By name, "The Deadmines" under D.
  local function key(d) return (d.name:lower():gsub("^the ", "")) end
  table.sort(list, function(a, b)
    if key(a) ~= key(b) then return key(a) < key(b) end
    return a.map < b.map
  end)
  return list
end

function Methods:CountOn()
  local n = 0
  for _ in pairs(self.db.on) do n = n + 1 end
  return n
end

-- What a loot window leaves -------------------------------------------------------------

-- The dungeon whose bosses' items stay in the corpse now, nil for none:
-- `place` = { map, kind ("party": a dungeon) }, only alone and while
-- InstaYoink loots by itself (`own`: Fast Loot with Own auto-loot, else the
-- game takes everything).
function Methods:Here(place, inGroup, own)
  if not place or place.kind ~= "party" or inGroup ~= false or own ~= true then return nil end
  return self:On(place.map) and Mail.Known(place.map) and place.map or nil
end

-- The NPC of a corpse's GUID ("Creature-0-<server>-<map>-<zone>-<npcID>-<spawn>").
function Mail.Npc(guid)
  if type(guid) ~= "string" then return nil end
  local kind, id = guid:match("^(%a+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
  if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

-- Whether loot slot `slot` (Rules.LeftBehind) stays for the mail in dungeon
-- `map`: a blue item, no quest item, out of one corpse (`guids`: every one it
-- comes from; a hidden one is no string) of a boss of that dungeon. Returns
-- { guid, npc, boss } or nil.
function Mail.Keeps(slot, guids, map)
  local dungeon = ns.Bosses[map]
  if not dungeon or slot.kind ~= "item" or type(slot.id) ~= "number" or slot.quality ~= Mail.RARE then return nil end
  if slot.quest == true or slot.bind == ns.Rules.BIND_QUEST or type(guids) ~= "table" or #guids ~= 1 then return nil end
  local npc = Mail.Npc(guids[1])
  local boss = npc and dungeon.npcs[npc]
  return boss and { guid = guids[1], npc = npc, boss = boss } or nil
end

-- The Receipts --------------------------------------------------------------------------

-- The Receipt of item `id` left in corpse `guid`, and where it is in the list.
function Methods:Find(guid, id)
  for i, e in ipairs(self.db.items) do
    if e.guid == guid and e.id == id then return e, i end
  end
end

-- Whether anything was left in corpse `guid`.
function Methods:Opened(guid)
  for _, e in ipairs(self.db.items) do
    if e.guid == guid then return true end
  end
  return false
end

local function trim(items)
  while #items > Mail.MAX do
    local drop = 1
    for i, e in ipairs(items) do
      if e.state ~= "left" then drop = i; break end
    end
    table.remove(items, drop)
  end
end

-- An item stays in its corpse: { guid, id, link, count, npc, boss, map, who }.
-- Once per corpse; whether it is new.
function Methods:Leave(item, now)
  if type(now) ~= "number" or self:Find(item.guid, item.id) then return false end
  local e = { at = now, state = "left" }
  for _, k in ipairs({ "guid", "id", "link", "count", "npc", "boss", "map", "who" }) do e[k] = item[k] end
  self.db.items[#self.db.items + 1] = e
  trim(self.db.items)
  return true
end

-- The player took the item out of the corpse after all: no Receipt.
function Methods:Taken(guid, id)
  local e, i = self:Find(guid, id)
  if not e or e.state ~= "left" then return false end
  table.remove(self.db.items, i)
  return true
end

-- Takes Receipt `e` off the list, unless it arrived; whether it did.
function Methods:Forget(e)
  if e.state == "arrived" then return false end
  for i, other in ipairs(self.db.items) do
    if other == e then table.remove(self.db.items, i) return true end
  end
  return false
end

-- Whether other items of the run Receipt `e` is from arrived: the dungeon's
-- mail works, this one was rather taken by hand unseen.
local function restArrived(items, e)
  for _, o in ipairs(items) do
    if o.state == "arrived" and o.who == e.who and o.map == e.map and o.out == e.out then return true end
  end
  return false
end

-- Character `who` stands in map `map` at `now` (nil: outside): what it left
-- elsewhere can be in the mail from now on.
function Methods:Moved(who, map, now)
  for _, e in ipairs(self.db.items) do
    if e.state == "left" and e.who == who and e.map ~= map and not e.out then e.out = now end
  end
end

-- The mailbox of `who` as read at `now`: { { daysLeft, items = { { id, count },
-- ... } }, ... }, only mail that no player sent. An item is a Receipt's when
-- it was sent after it was left, each once: also one that already arrived and
-- still lies there. Returns what arrived just now, per dungeon: { { map,
-- arrived, items (their Receipts), first (this proves the dungeon) }, ... }.
function Methods:Read(who, now, mails)
  local units = {}
  for _, m in ipairs(mails) do
    if type(m.daysLeft) == "number" then
      local sent = now - (Mail.MAIL_DAYS - m.daysLeft) * 86400
      for _, item in ipairs(m.items) do units[#units + 1] = { id = item.id, sent = sent } end
    end
  end
  local function take(id, fits)
    for _, u in ipairs(units) do
      if u.id == id and not u.used and fits(u) then u.used = true; return u end
    end
  end
  for _, e in ipairs(self.db.items) do
    if e.who == who and e.state == "arrived" and e.sent then
      take(e.id, function(u) return math.abs(u.sent - e.sent) <= Mail.SAME_MAIL end)
    end
  end
  local result, byMap = {}, {}
  for _, e in ipairs(self.db.items) do
    if e.who == who and e.state ~= "arrived" then
      local u = take(e.id, function(u) return u.sent >= e.at - Mail.SLACK end)
      if u then
        e.state, e.sent, e.visits = "arrived", u.sent, nil
        local r = byMap[e.map]
        if not r then
          r = { map = e.map, arrived = 0, items = {}, first = self:Proof(e.map) ~= "ok" }
          byMap[e.map], result[#result + 1] = r, r
        end
        r.arrived = r.arrived + 1
        r.items[r.arrived] = e
        self.db.proof[e.map] = "ok"
      end
    end
  end
  return result
end

-- `who` closed a mailbox that was read to its end: what is still not there
-- after VISITS of them, each OUT_MIN after the dungeon was left, is missing,
-- and its dungeon goes off, unless the rest of that run arrived. Returns
-- { { map, missing, off (the dungeon went off) }, ... }.
function Methods:Closed(who, now)
  local result, byMap = {}, {}
  for _, e in ipairs(self.db.items) do
    if e.who == who and e.state == "left" and e.out and now - e.out >= Mail.OUT_MIN then
      e.visits = (e.visits or 0) + 1
      if e.visits >= Mail.VISITS then
        e.state = "missing"
        local r = byMap[e.map]
        if not r then
          r = { map = e.map, missing = 0 }
          byMap[e.map], result[#result + 1] = r, r
        end
        r.missing = r.missing + 1
        if not restArrived(self.db.items, e) then
          self.db.on[e.map], self.db.proof[e.map], r.off = nil, "bad", true
        end
      end
    end
  end
  return result
end

local ORDER = { missing = 1, left = 2, arrived = 3 }

-- The Receipts to show: those in `state` (nil: all), missing first, then
-- expected, then arrived, each the newest first; and how many there are per
-- state ({ all, left, arrived, missing }).
function Methods:Receipts(state)
  local list, counts, index = {}, { all = 0, left = 0, arrived = 0, missing = 0 }, {}
  for i, e in ipairs(self.db.items) do
    counts.all, counts[e.state] = counts.all + 1, counts[e.state] + 1
    if state == nil or e.state == state then list[#list + 1], index[e] = e, i end
  end
  table.sort(list, function(a, b)
    if a.state ~= b.state then return ORDER[a.state] < ORDER[b.state] end
    return index[a] > index[b]
  end)
  return list, counts
end
