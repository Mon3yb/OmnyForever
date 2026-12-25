-- GoldDigger: the Name Book (pure): what an NPC is called, by its ID. From
-- the list GoldDigger ships (Core/NPCNames.lua, in a client of its language),
-- else from the book the account keeps (GoldDiggerDB.names), and the queue of
-- the NPCs the client is still to be asked for (Game.AskNPCName).
local _, ns = ...

local Names = {}
ns.Names = Names
Names.__index = Names

Names.MAX = 5000 -- NPCs in the book
Names.AGAIN = { 5, 20 } -- seconds until an NPC without an answer is asked for again; then not in this load

-- The book in `db` for a client in the language `locale` (nil: unknown),
-- with the shipped `list` { locale, names } (or nil). A book of another
-- language, or from before 0.23.0 (then it also learned the names players
-- gave their pets), is asked for again: db.namesStale holds the NPCs still to
-- be asked for; until its answer comes each keeps the name it has.
function Names.Open(db, locale, list)
  if type(db.names) ~= "table" then db.names = {} end
  if type(db.namesStale) ~= "table" then db.namesStale = nil end
  local self = setmetatable({ db = db, max = Names.MAX, queue = {}, state = {}, asked = 0, named = 0, secret = 0, given = 0 }, Names)
  self.list = list and locale and list.locale == locale and list.names or {}
  if locale and db.namesLocale ~= locale then
    db.namesLocale, db.namesStale = locale, {}
    for id in pairs(db.names) do
      if self.list[id] then db.names[id] = self.list[id] else db.namesStale[id] = true end
    end
  end
  self.count = 0
  for _ in pairs(db.names) do self.count = self.count + 1 end
  local stale = {}
  for id in pairs(db.namesStale or {}) do
    if db.names[id] then stale[#stale + 1] = id end
  end
  table.sort(stale)
  for _, id in ipairs(stale) do self:Queue(id) end
  self:Fresh()
  return self
end

-- The name of NPC `id`; nil when neither the list nor the book has one.
function Names:Of(id)
  return self.list[id] or self.db.names[id]
end

-- No longer to be asked for: NPC `id` (nil: only looks whether any is left).
function Names:Fresh(id)
  local stale = self.db.namesStale
  if not stale then return end
  if id then stale[id] = nil end
  if next(stale) == nil then self.db.namesStale = nil end
end

-- The client called NPC `id` `name`.
function Names:Learn(id, name)
  if type(id) ~= "number" or type(name) ~= "string" then return end
  local book = self.db.names
  if book[id] == nil then
    if self.count >= self.max then return end
    self.count = self.count + 1
  end
  book[id] = name
  self:Fresh(id)
  if self.state[id] then self:Drop(id) end
end

function Names:Queue(id, first)
  self.state[id] = { tries = 0, due = 0 }
  table.insert(self.queue, first and 1 or #self.queue + 1, id)
end

function Names:Drop(id)
  self.state[id] = nil
  for i, other in ipairs(self.queue) do
    if other == id then table.remove(self.queue, i) return end
  end
end

-- The player looted NPC `id`: asked for before all others, unless it has a
-- name, waits already or was given up in this load.
function Names:Want(id)
  if type(id) == "number" and not self:Of(id) and self.state[id] == nil then self:Queue(id, true) end
end

-- How many NPCs wait for a name.
function Names:Waiting() return #self.queue end

-- The NPC to ask the client for at `now`; nil when none is due.
function Names:Next(now)
  for _, id in ipairs(self.queue) do
    if self.state[id].due <= now then return id end
  end
end

-- The client's answer for NPC `id`: its `name`, or nil (`why` "secret": it hides it).
function Names:Answer(id, name, now, why)
  self.asked = self.asked + 1
  if name then
    self.named = self.named + 1
    self:Learn(id, name)
    if self.state[id] then self:Drop(id) end -- the book is full
    return
  end
  if why == "secret" then self.secret = self.secret + 1 end
  local state = self.state[id]
  if not state then return end
  state.tries = state.tries + 1
  local again = Names.AGAIN[state.tries]
  if again then state.due = now + again return end
  self:Drop(id)
  self.state[id] = false -- given up until the next load
  self.given = self.given + 1
end
