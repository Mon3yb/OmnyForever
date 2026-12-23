-- NeedyGreedy: the Roll Effects (pure Lua, no WoW API): which finished Drop is
-- worth one, which Drops finished just now, and the settings
-- (NeedyGreedyDB.effects, per account; off at first). What an effect looks
-- like: UI/EffectArt.lua and UI/Effects.lua.
local _, ns = ...

local RollEffect = {}
ns.RollEffect = RollEffect

-- The kinds, in the order the Module Tab lists them.
RollEffect.KINDS = { "win", "luck", "close", "tie", "one" }

-- Lost by at most this much is "close"; won with less than this is "luck".
RollEffect.CLOSE, RollEffect.LOW = 3, 40
local EPIC = 4 -- item quality

-- A player's first name ("Omny Bonk": "Omny"), nil when the game hides it.
local function firstName(p)
  if p.name == ns.Drop.SECRET then return nil end
  return p.name:match("^%S+")
end

-- The player `me` with a Roll in Drop d, and the players who rolled with the
-- same Pick: a Need and a Greed Roll do not compete.
local function rolledWith(d, me)
  for _, group in ipairs(d.groups) do
    local rolled, mine = {}, nil
    for _, p in ipairs(group.players) do
      if type(p.roll) == "number" then
        rolled[#rolled + 1] = p
        if p.name == me then mine = p end
      end
    end
    if mine then return mine, rolled end
  end
end

-- The Roll Effect of finished Drop d (ns.Drop.Read's) for character `me`
-- (full name): { kind, head, sub }, nil when it is worth none. quality: the
-- item's (4 = epic), nil when unknown. Only Drops `me` rolled on against
-- someone else count.
--   win    won with Need, an epic, or a Roll of 100
--   luck   won with less than LOW
--   tie    lost with the Winner's own number
--   one    lost with a 1
--   close  lost by CLOSE or less
function RollEffect.Of(d, me, quality)
  if not d.finished or not d.winner or not me or me == ns.Drop.SECRET then return nil end
  local mine, rolled = rolledWith(d, me)
  if not mine or #rolled < 2 then return nil end
  local winner, second
  for _, p in ipairs(rolled) do
    if p.isWinner then winner = p end
    if p ~= mine and (not second or p.roll > second) then second = p.roll end
  end
  if not winner then return nil end
  if winner == mine then
    if mine.roll < RollEffect.LOW then
      return { kind = "luck", head = "With a " .. mine.roll .. "?!", sub = "Everyone else was worse" }
    end
    local need = false
    for _, group in ipairs(d.groups) do
      if group.pick == "Need" then
        for _, p in ipairs(group.players) do need = need or p == mine end
      end
    end
    if need or mine.roll == 100 or (quality or 0) >= EPIC then
      return { kind = "win", head = "Jackpot!", sub = mine.roll .. (mine.roll == second and " ties " or " beats ") .. second }
    end
    return nil
  end
  local name, gap = firstName(winner), winner.roll - mine.roll
  if gap == 0 then
    return { kind = "tie", head = "Tied at " .. mine.roll, sub = "The game picked " .. (name or "the other one") }
  elseif mine.roll == 1 then
    return { kind = "one", head = "You rolled a 1", sub = (name or "Someone") .. " did better" }
  elseif gap > 0 and gap <= RollEffect.CLOSE then
    return { kind = "close", head = "So close", sub = mine.roll .. " to " .. (name and name .. "'s " or "") .. winner.roll }
  end
end

-- Which Drops finished just now ----------------------------------------------------

local Watch = {}
Watch.__index = Watch

-- Sees every read of the loot history and says which Drops ended since the
-- last one. A Drop that was over when it was first seen (after a login or a
-- reload) is old news, unless the player was offered its item to roll on
-- meanwhile (the loot history may report a Drop only once it is over).
function RollEffect.NewWatch()
  return setmetatable({ states = {}, offered = {} }, Watch)
end

-- The player may roll on an item (START_LOOT_ROLL); nil when the game hides it.
function Watch:Offer(itemID)
  if itemID then self.offered[itemID] = (self.offered[itemID] or 0) + 1 end
end

-- The loot history read again (ns.Drop.ReadEncounter's Drops): those that
-- finished since the last read, in the game's order.
function Watch:Read(drops)
  local ended = {}
  for _, d in ipairs(drops) do
    local id = d.key .. "@" .. tostring(d.encounterStart)
    local before = self.states[id]
    if not d.finished then
      self.states[id] = "running"
    elseif before ~= "done" then
      local offers = d.itemID and self.offered[d.itemID] or 0
      if before == "running" or offers > 0 then ended[#ended + 1] = d end
      if offers > 0 then self.offered[d.itemID] = offers - 1 end
      self.states[id] = "done"
    end
  end
  return ended
end

-- Settings ---------------------------------------------------------------------------

-- What shows: both = the item flight for every effect, the candle for a
-- jackpot and a 1; or only the one of them, for every effect.
RollEffect.MODES = { "both", "flight", "candle" }
RollEffect.SIZES = { small = 0.8, medium = 1.15, large = 1.6 } -- the candle's; 1 is 200 high
RollEffect.DEFAULTS = { on = false, mode = "both", size = "medium", sound = true }

local function valid(key, v)
  if key == "mode" then
    for _, mode in ipairs(RollEffect.MODES) do if v == mode then return v end end
    return nil
  end
  if key == "size" then return type(v) == "string" and RollEffect.SIZES[v] and v or nil end
  if type(v) == "boolean" then return v end
end

local function validPlace(p)
  if type(p) ~= "table" or type(p.point) ~= "string" then return nil end
  return { point = p.point, relPoint = type(p.relPoint) == "string" and p.relPoint or p.point,
    x = tonumber(p.x) or 0, y = tonumber(p.y) or 0 }
end

local Store = {}
Store.__index = Store

-- The settings kept in db (NeedyGreedyDB), junk dropped.
function RollEffect.Open(db)
  local old, clean = type(db.effects) == "table" and db.effects or {}, { skip = {} }
  for key in pairs(RollEffect.DEFAULTS) do clean[key] = valid(key, old[key]) end
  for _, kind in ipairs(RollEffect.KINDS) do
    if type(old.skip) == "table" and old.skip[kind] == true then clean.skip[kind] = true end
  end
  clean.candle = validPlace(old.candle)
  db.effects = clean
  return setmetatable({ db = db }, Store)
end

-- One of on, mode, size, sound.
function Store:Get(key)
  local v = self.db.effects[key]
  if v == nil then return RollEffect.DEFAULTS[key] end
  return v
end

-- Sets it; false (and nothing changes) for an unknown key or a wrong value.
function Store:Set(key, v)
  if RollEffect.DEFAULTS[key] == nil then return false end
  v = valid(key, v)
  if v == nil then return false end
  self.db.effects[key] = v
  return true
end

-- Whether effects of `kind` show (each kind can be switched off by itself).
function Store:Wants(kind) return not self.db.effects.skip[kind] end
function Store:SetWants(kind, on) self.db.effects.skip[kind] = not on or nil end

-- The candle's place { point, relPoint, x, y } in UIParent units, nil: the default one.
function Store:CandlePlace() return self.db.effects.candle end
function Store:SetCandlePlace(p) self.db.effects.candle = validPlace(p) end
