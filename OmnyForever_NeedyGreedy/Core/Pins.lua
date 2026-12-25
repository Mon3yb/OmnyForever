-- NeedyGreedy: the Pinned Players. Pure Lua, no WoW API: the players the
-- account keeps at the top of the Stats, and which players the Stats' table
-- shows (All, Regulars or Pinned), saved in NeedyGreedyDB.pins.
local _, ns = ...

local Pins = {}
ns.Pins = Pins

-- What the Stats' table shows besides the Pinned Players: everybody, the
-- Regulars (Core/Together.lua), or nobody else.
Pins.FILTERS = { "All", "Regulars", "Pinned" }

local Store = {}
Store.__index = Store

-- The Pinned Players kept in db (NeedyGreedyDB, per account): db.pins =
-- { pinned = { [name] = true }, autoPinned = { [name] = true } (the own
-- characters pinned by themselves once), filter = "Regulars" or "Pinned" (nil:
-- All) }, by the name without a realm. The switch "Pinned only" of versions up
-- to 0.5.1 (pinnedOnly) becomes the filter Pinned.
function Pins.Open(db)
  db.pins = db.pins or {}
  db.pins.pinned = db.pins.pinned or {}
  db.pins.autoPinned = db.pins.autoPinned or {}
  if db.pins.pinnedOnly then db.pins.filter = db.pins.filter or "Pinned" end
  db.pins.pinnedOnly = nil
  return setmetatable({ db = db.pins }, Store)
end

-- What a player is pinned by: the name part (Stats.NamePart).
local function keyOf(name)
  return ns.Stats.NamePart(name)
end

-- Whether the player named `name` (with or without a realm) is a Pinned Player.
function Store:IsPinned(name)
  local key = keyOf(name)
  return key ~= nil and self.db.pinned[key] == true
end

-- Pins a player who is not pinned, unpins one who is.
function Store:Toggle(name)
  local key = keyOf(name)
  if not key then return end
  self.db.pinned[key] = not self.db.pinned[key] or nil
end

-- Pins the account's own characters ("Omny Bonk") the first time they show
-- up; one the player unpinned since is not pinned again.
function Store:AutoPin(characters)
  for _, character in ipairs(characters) do
    local key = keyOf(character)
    if key and not self.db.autoPinned[key] then
      self.db.autoPinned[key] = true
      self.db.pinned[key] = true
    end
  end
end

-- The account's own characters: every character that saw a stored Drop
-- (the History's, oldest first) and the logged-in one, each once.
function Pins.OwnCharacters(drops, current)
  local list, seen = {}, {}
  local function add(character)
    if type(character) == "string" and not seen[character] then
      seen[character] = true
      list[#list + 1] = character
    end
  end
  for _, d in ipairs(drops) do add(d.character) end
  add(current)
  return list
end

-- The filter chosen for the account, one of Pins.FILTERS; "All" when none was.
function Store:Filter()
  for _, filter in ipairs(Pins.FILTERS) do
    if self.db.filter == filter then return filter end
  end
  return "All"
end

function Store:SetFilter(filter)
  self.db.filter = filter
  local known = self:Filter() -- "All" for an unknown one
  self.db.filter = known ~= "All" and known or nil
end
