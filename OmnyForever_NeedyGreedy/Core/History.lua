-- NeedyGreedy: the History store. Pure Lua, no WoW API: keeps every finished
-- Drop once in NeedyGreedyDB, across reloads and logouts.
local _, ns = ...

local History = {}
ns.History = History

-- The format of the stored History (NeedyGreedyDB.version), for later migrations.
History.VERSION = 1

local Store = {}
Store.__index = Store

-- The History kept in db (NeedyGreedyDB, per account).
function History.Open(db)
  db.version = db.version or History.VERSION
  db.history = db.history or {}
  db.seen = db.seen or {}
  return setmetatable({ db = db }, Store)
end

-- The stored Drops, oldest first.
function Store:Drops()
  return self.db.history
end

-- v, or nil when the game hid it (ns.Drop.SECRET).
local function known(v)
  if v ~= ns.Drop.SECRET then return v end
end

-- A Drop (ns.Drop.ReadEncounter) as the History keeps it, seen at ctx.now by
-- ctx.character. Values the game hides ("?") are left out.
local function stored(d, ctx)
  local players = {}
  for _, group in ipairs(d.groups) do
    for _, p in ipairs(group.players) do
      players[#players + 1] = { name = known(p.name), class = p.class, pick = known(group.pick), roll = known(p.roll),
        isWinner = p.isWinner or nil }
    end
  end
  return {
    key = d.key, itemLink = known(d.itemLink), itemID = d.itemID, time = ctx.now, zone = d.zone, boss = d.boss,
    encounterID = d.encounterID, encounterStart = d.encounterStart, character = ctx.character, players = players,
    winner = d.winner and { name = known(d.winner.name), class = d.winner.class }, allPassed = d.allPassed or nil,
  }
end

-- What names each Drop of one read for good: its key plus the start time of
-- its boss kill (the key alone when the game gives no start time); a further
-- Drop named alike in the same read (e.g. encounters the game hides) gets
-- "+2", "+3", ... in the game's order. Returns { [d] = identity }.
local function identities(drops)
  local ids, count = {}, {}
  for _, d in ipairs(drops) do
    local id = d.encounterStart and (d.key .. "@" .. d.encounterStart) or d.key
    count[id] = (count[id] or 0) + 1
    ids[d] = count[id] > 1 and (id .. "+" .. count[id]) or id
  end
  return ids
end

-- The boss kill a Drop came from, nil when the game hides its encounter.
local function killOf(d)
  return d.encounterID and (d.encounterID .. "@" .. tostring(d.encounterStart))
end

-- The zone of a stored Drop of boss kill `kill`, nil if none is known.
local function killZone(seen, kill)
  if not kill then return nil end
  for _, entry in pairs(seen) do
    if entry.kill == kill and entry.zone then return entry.zone end
  end
end

-- The loot history read again: stores each finished Drop (ns.Drop.ReadEncounter's)
-- not stored yet. ctx: { now = the time (seconds since 1970), character =
-- the player's full name, "Omny Bonk" }.
--
-- Which Drops are stored already: NeedyGreedyDB.seen, by identity. With the
-- encounter's start time that is a lasting name and stays. Without it, the
-- key alone is none (the next kill of the same boss may get the same key), so
-- such an entry is forgotten once the loot history reports Drops but not that
-- one, or starts over (Store:FreshLogin). An empty loot history forgets
-- nothing: right after a reload the game may not have sent it yet.
--
-- The zone of a Drop is where the player is when it is read (ns.Drop), unless
-- a Drop of the same boss kill was stored already: then that one's, so a Drop
-- read after a reload or after leaving the instance keeps its kill's zone.
function Store:Read(drops, ctx)
  local seen, ids = self.db.seen, identities(drops)
  if #drops > 0 then
    local reported = {}
    for _, d in ipairs(drops) do reported[ids[d]] = true end
    for id, entry in pairs(seen) do
      if not entry.lasting and not reported[id] then seen[id] = nil end
    end
  end
  for _, d in ipairs(drops) do
    local id = ids[d]
    if d.finished and not seen[id] then
      local drop = stored(d, ctx)
      drop.zone = killZone(seen, killOf(d)) or drop.zone
      table.insert(self.db.history, drop)
      seen[id] = { kill = killOf(d), zone = drop.zone, lasting = d.encounterStart ~= nil or nil }
    end
  end
end

-- A fresh login (not a reload), with the Drops the loot history reports then.
-- When it is empty, the game started it over: a key without a start time no
-- longer names a stored Drop. When the game kept it, its Drops stay known.
function Store:FreshLogin(drops)
  if #drops > 0 then return end
  for id, entry in pairs(self.db.seen) do
    if not entry.lasting then self.db.seen[id] = nil end
  end
end

-- Clear History: empties it. The Drops the loot history still reports stay
-- known, so they do not come back with the next read.
function Store:Clear()
  self.db.history = {}
end

-- Module Tab ----------------------------------------------------------------------

-- Seconds between two Drops of one boss kill at most, when the game gives no
-- start time for it: Drops without one (no boss, or a start time the game
-- hides) of the same boss, zone and character this close are one kill.
History.KILL_WINDOW = 600

-- What names the boss kill of stored Drop d for good (its kill as killOf
-- names it, seen by its character), nil when the game gave no start time.
local function killKey(d)
  local kill = d.encounterStart and killOf(d)
  return kill and (kill .. "|" .. tostring(d.character))
end

-- What Drops without a start time share to be one kill (plus being close in time).
local function lookalike(d)
  return tostring(d.boss) .. "|" .. tostring(d.zone) .. "|" .. tostring(d.character)
end

-- The stored Drops (oldest first, as Store:Drops gives them) grouped by boss
-- kill, newest kill first: { { boss, zone, time, character, drops } } with
-- the kill's Drops newest first and the time of its first (oldest) Drop.
-- A kill is the Drops of one encounter and start time; without a start time,
-- the Drops of the same boss (or none), zone and character no more than
-- KILL_WINDOW apart, one after the other.
function History.Kills(drops)
  local kills, byKey, open = {}, {}, {}
  for i = #drops, 1, -1 do
    local d = drops[i]
    local key, kill = killKey(d), nil
    if key then
      kill = byKey[key]
    else
      local last = open[lookalike(d)]
      if last and type(d.time) == "number" and type(last.time) == "number" and last.time - d.time <= History.KILL_WINDOW then
        kill = last
      end
    end
    if not kill then
      kill = { boss = d.boss, character = d.character, drops = {} }
      kills[#kills + 1] = kill
      if key then byKey[key] = kill else open[lookalike(d)] = kill end
    end
    table.insert(kill.drops, d)
    kill.time = d.time or kill.time
    kill.zone = kill.zone or d.zone
  end
  return kills
end

-- A kill's header line: "Ragnaros · Molten Core · 05.12. 21:14 · Omny-Bonk"
-- (boss, zone, the time of its first Drop as dateText(time) writes it, the
-- character); what the History does not know is left out, "?" if nothing is known.
function History.Header(kill, dateText)
  local all, parts = { kill.boss, kill.zone, kill.time and dateText(kill.time), kill.character }, {}
  for i = 1, 4 do
    if type(all[i]) == "string" and all[i] ~= "" then parts[#parts + 1] = all[i] end
  end
  return #parts > 0 and table.concat(parts, " · ") or ns.Drop.SECRET
end

-- A stored Drop read back as a Drop the cards show (ns.Drop.Read's itemLink,
-- itemID, groups, winner, allPassed, finished): the players grouped by Pick
-- and sorted again by ns.Drop.Groups (Drops stored before 0.3.3 do not have the
-- Winner first; one stored as Waiting, before No Roll existed, reads as No
-- Roll). What the game hid (left out when stored) reads as "?".
function History.AsDrop(d)
  local SECRET = ns.Drop.SECRET
  local byPick = {}
  for _, p in ipairs(d.players or {}) do
    local pick = ns.Drop.Settled(p.pick or SECRET, true)
    byPick[pick] = byPick[pick] or {}
    table.insert(byPick[pick], { name = p.name or SECRET, class = p.class, roll = p.roll, isWinner = p.isWinner == true })
  end
  return {
    itemLink = d.itemLink or SECRET, itemID = d.itemID, groups = ns.Drop.Groups(byPick), finished = true,
    winner = d.winner and { name = d.winner.name or SECRET, class = d.winner.class }, allPassed = d.allPassed == true,
  }
end

-- Drops stored twice --------------------------------------------------------------------

-- Up to 0.5.0 a Drop the game reported twice (ns.Drop.ReadEncounter) was
-- stored twice, the second time as a further copy ("#2") with the same Rolls.
-- Takes those out and returns how many. What the loot history still reports
-- stays known (seen), so nothing comes back.
function Store:DropDoubles()
  local kept, copies, count = {}, {}, 0
  for _, d in ipairs(self.db.history) do
    local key = tostring(d.key):gsub("#%d+$", "")
    local id = key .. "@" .. tostring(d.encounterStart) .. "|" .. tostring(d.character)
    local same, double = copies[id] or {}, false
    copies[id] = same
    if key ~= d.key then
      for _, other in ipairs(same) do double = double or ns.Drop.Same(History.AsDrop(other), History.AsDrop(d)) end
    end
    if double then count = count + 1 else
      same[#same + 1], kept[#kept + 1] = d, d
    end
  end
  if count > 0 then self.db.history = kept end
  return count
end

-- Characters stored under the first name alone ------------------------------------------

-- The one player of the Drops with that first name ("Omny" -> "Omny Bonk");
-- nil when there is none, or more than one, or a player of just that name.
local function fullNameOf(first, drops)
  local full
  for _, d in ipairs(drops) do
    for _, p in ipairs(d.players or {}) do
      if p.name == first then return nil end
      if type(p.name) == "string" and p.name:sub(1, #first + 1) == first .. " " then
        if full and full ~= p.name then return nil end
        full = p.name
      end
    end
  end
  return full
end

-- Up to 0.3.2 a Drop was stored under its character's first name alone, the
-- same for "Omny Bonk" and "Omny Snack". Gives those Drops the full name of
-- the player with that first name in their boss kill (History.Kills, so a
-- kill stays one); left as they are when that is not exactly one player.
-- Returns how many Drops it named.
function Store:NameCharacters()
  local count = 0
  for _, kill in ipairs(History.Kills(self.db.history)) do
    local first = kill.character
    local full = type(first) == "string" and first:find("^[^ %-]+$") and fullNameOf(first, kill.drops)
    if full then
      for _, d in ipairs(kill.drops) do d.character = full end
      count = count + #kill.drops
    end
  end
  return count
end

-- Search ------------------------------------------------------------------------------

-- The item name of a stored Drop's link ("[Arcanist Belt]" -> "Arcanist Belt"), nil without a link.
local function itemName(d)
  return type(d.itemLink) == "string" and d.itemLink:match("|h%[(.-)%]|h") or nil
end

local function holds(text, part)
  return type(text) == "string" and text:lower():find(part, 1, true) ~= nil
end

-- Whether stored Drop d is one search s (History.Search's, made ready) finds.
local function found(d, s)
  if s.itemID then return d.itemID == s.itemID end
  if s.number and d.itemID == s.number then return true end
  if holds(itemName(d), s.text) then return true end
  if not s.players then return false end
  for _, p in ipairs(d.players or {}) do
    if holds(p.name, s.text) then return true end
  end
  return d.winner ~= nil and holds(d.winner.name, s.text)
end

-- The stored Drops (in their order) that search `text` finds: those whose
-- item name holds it (any case, plain text, spaces around it ignored); a
-- whole number also finds the Drop of that item ID exactly; a pasted item
-- link (or "|Hitem:<id>") only the Drops of its item ID. players: player
-- names count too (any player of the Drop, by part of the name). No text
-- (nil, empty or only spaces): drops itself, every Drop.
function History.Search(drops, text, players)
  text = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
  if text == "" then return drops end
  local s = { text = text:lower(), players = players == true, itemID = tonumber(text:match("|Hitem:(%d+)")) }
  s.number = text:match("^%d+$") and tonumber(text) or nil
  local list = {}
  for _, d in ipairs(drops) do
    if found(d, s) then list[#list + 1] = d end
  end
  return list
end

-- The History as the Module Tab lists it for search `text` (History.Search's
-- text and players): the kills of all stored Drops (History.Kills, so a
-- kill's header and grouping stay what they are without the search), each
-- with only its Drops found, kills without one left out; and how many Drops
-- were found.
function History.SearchKills(drops, text, players)
  local hits = History.Search(drops, text, players)
  local kills = History.Kills(drops)
  if hits == drops then return kills, #drops end
  local isHit = {}
  for _, d in ipairs(hits) do isHit[d] = true end
  local list = {}
  for _, kill in ipairs(kills) do
    local kept = {}
    for _, d in ipairs(kill.drops) do
      if isHit[d] then kept[#kept + 1] = d end
    end
    if #kept > 0 then
      kill.drops = kept
      list[#list + 1] = kill
    end
  end
  return list, #hits
end
