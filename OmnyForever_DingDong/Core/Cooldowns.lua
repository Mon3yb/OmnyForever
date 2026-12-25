-- DingDong: the profession cooldowns: which there are, when each is ready on
-- which character, and what a look at the client changes about that. Pure.
--   store  DingDongDB.cooldowns: { [character] = { [key] = entry } }
--   entry  { readyAt = epoch seconds; sure = true when the client surely says
--            whether the character has it; gone = true when it no longer does }
local _, ns = ...

local Cooldowns = {}
ns.Cooldowns = Cooldowns

-- In display order. `icon` is that of what it makes. `spells` share one cooldown; `any` = part of "Any
-- profession cooldown" (the others are short, or no crafting). The client says
-- how long each lasts (client tables of build 1.60.1.71619: Arcanite and
-- Legionite 47 h, elemental transmutes 23 h, Mooncloth 95 h, Salt Shaker 71 h,
-- Dedicated Study 23 h, the last two 1 h).
Cooldowns.LIST = {
  { key = "transmute", name = "Transmute", icon = "INV_Misc_StoneTablet_05", any = true, -- an Arcanite Bar
    spells = { 17187, 1317279, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 22430, 25146 } },
  { key = "mooncloth", name = "Mooncloth", icon = "INV_Fabric_MoonRag_01", any = true, spells = { 18560 } },
  { key = "saltshaker", name = "Salt Shaker", icon = "INV_Misc_Dust_01", any = true, item = 15846 },
  { key = "study", name = "Dedicated Study", icon = "INV_Misc_Book_08", spells = { 1225469 } },
  { key = "irongold", name = "Transmute: Iron to Gold", icon = "INV_Ingot_03", spells = { 11479 } },
  { key = "mithriltruesilver", name = "Transmute: Mithril to Truesilver", icon = "INV_Ingot_08",
    spells = { 11480 } },
}
Cooldowns.ANY = "any"

local SHORT = 3600        -- a shorter one (Elemental Fire, 10 min) is not worth a word
local UNKNOWN = 900       -- without its duration, so little may be the global cooldown or Elemental Fire
local LONGEST = 14 * 86400 -- more is junk
local SAME = 60           -- a ready time that moves by less is the same one

local BY_KEY = {}
for i, def in ipairs(Cooldowns.LIST) do def.order = i; BY_KEY[def.key] = def end

function Cooldowns.Get(key) return BY_KEY[key] end

-- Whether a Reminder can have this Timer.
function Cooldowns.Valid(timer) return timer == Cooldowns.ANY or BY_KEY[timer] ~= nil end

-- The name and icon a Reminder on this Timer gets.
function Cooldowns.Look(timer)
  local def = BY_KEY[timer]
  if def then return def.name .. " ready", def.icon end
  return "Profession cooldown ready", "Trade_Alchemy"
end

-- The saved table, made whole.
function Cooldowns.Open(saved)
  local store = {}
  for character, entries in pairs(type(saved) == "table" and saved or {}) do
    if type(character) == "string" and type(entries) == "table" then
      store[character] = {}
      for key, e in pairs(entries) do
        if BY_KEY[key] and type(e) == "table" and type(e.readyAt) == "number" then
          store[character][key] = { readyAt = e.readyAt, sure = e.sure == true or nil, gone = e.gone == true or nil }
        end
      end
    end
  end
  return store
end

-- Takes in what the client says about `key` on `character`. The reading:
-- { has, sure, left, duration }, seconds; nil when it could not be read. settled
-- = the login is long enough ago: before, the client may say 0 or "not there".
-- A cooldown never gets shorter, so an earlier ready time is not believed.
function Cooldowns.Learn(store, character, key, reading, now, settled)
  if not reading then return end
  local mine = store[character]
  if not mine then mine = {}; store[character] = mine end
  local e = mine[key]
  if not reading.has then
    if e and e.sure and settled then e.gone = true end
    return
  end
  local left = reading.left
  if left and left > LONGEST then left = nil end
  local whole = reading.duration
  -- Says nothing of the long one.
  if left and left > 0 and (whole and whole < SHORT or not whole and left <= UNKNOWN) then left = nil end
  if e then
    e.gone, e.sure = nil, reading.sure or e.sure
    if left and left > 0 and now + left >= e.readyAt + SAME then e.readyAt = now + left end
  elseif left and (left > 0 or settled) then
    mine[key] = { readyAt = now + left, sure = reading.sure or nil }
  end
end

-- Who has cooldowns, by name: { { character = "...", names = { "Transmute", ... } }, ... }.
function Cooldowns.Characters(store)
  local list = {}
  for character, entries in pairs(store or {}) do
    local names = {}
    for _, def in ipairs(Cooldowns.LIST) do
      if entries[def.key] and not entries[def.key].gone then names[#names + 1] = def.name end
    end
    if #names > 0 then list[#list + 1] = { character = character, names = names } end
  end
  table.sort(list, function(a, b) return a.character < b.character end)
  return list
end

-- For a character that is deleted, renamed or without its profession: only its
-- own login could tell. One that still has them is learned again there.
function Cooldowns.Forget(store, character) store[character] = nil end

-- What Reminder r counts, soonest first: { { key, name, character, readyAt }, ... }.
function Cooldowns.Of(store, r, character)
  local list = {}
  for who, entries in pairs(store or {}) do
    if r.scope ~= "character" or who == character then
      for key, e in pairs(entries) do
        local def = BY_KEY[key]
        if not e.gone and (r.timer == key or r.timer == Cooldowns.ANY and def.any) then
          list[#list + 1] = { key = key, name = def.name, character = who, readyAt = e.readyAt, order = def.order }
        end
      end
    end
  end
  table.sort(list, function(a, b)
    if a.readyAt ~= b.readyAt then return a.readyAt < b.readyAt end
    if a.order ~= b.order then return a.order < b.order end
    return a.character < b.character
  end)
  return list
end

-- Splits that list: ready, and still running.
function Cooldowns.Split(list, now)
  local ready, running = {}, {}
  for _, c in ipairs(list) do
    local to = c.readyAt > now and running or ready
    to[#to + 1] = c
  end
  return ready, running
end

-- The keys any character has, in display order.
function Cooldowns.Found(store)
  local found = {}
  for _, def in ipairs(Cooldowns.LIST) do
    for _, entries in pairs(store or {}) do
      if entries[def.key] and not entries[def.key].gone then found[#found + 1] = def.key break end
    end
  end
  return found
end
