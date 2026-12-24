-- NeedyGreedy: the items to roll for (pure), kept in NeedyGreedyDB.rollLoot:
-- what the opened corpses held, links from the group's chat and items added by
-- hand, one entry per copy, with who won it. An entry stays when the loot
-- window closes or the item is handed out, for an hour. Opening the same
-- corpse again adds nothing; a link in chat of an item listed already
-- neither. Entries: { id, link, from (the corpse, "chat" or "hand"), at,
-- quality, done = { name, class, roll } }.
local _, ns = ...

local LootList = {}
ns.LootList = LootList

LootList.KEEP = 3600

-- What makes two links the same item: its ID (a link from chat may differ in the rest).
local function item(link) return link:match("item:(%d+)") or link end

local List = {}
List.__index = List

function LootList.Open(db)
  local kept = type(db.rollLoot) == "table" and db.rollLoot or {}
  local clean = {}
  for _, e in ipairs(type(kept.list) == "table" and kept.list or {}) do
    if type(e) == "table" and type(e.id) == "number" and type(e.link) == "string" and type(e.at) == "number" then clean[#clean + 1] = e end
  end
  db.rollLoot = { next = type(kept.next) == "number" and kept.next or 1, list = clean }
  return setmetatable({ db = db.rollLoot }, List)
end

function List:Add(link, from, now, quality)
  local e = { id = self.db.next, link = link, from = from, at = now, quality = quality }
  self.db.next = e.id + 1
  table.insert(self.db.list, e)
  return e
end

-- What the open loot window holds: { { link, from, quality } } per slot.
function List:Read(slots, now)
  local have, seen = {}, {}
  for _, e in ipairs(self.db.list) do
    local key = e.from .. item(e.link)
    have[key] = (have[key] or 0) + 1
  end
  for _, s in ipairs(slots) do
    local key = s.from .. item(s.link)
    seen[key] = (seen[key] or 0) + 1
    if seen[key] > (have[key] or 0) then self:Add(s.link, s.from, now, s.quality) end
  end
end

-- An item linked in the group's chat: new only when no entry has it.
function List:Linked(link, now, quality)
  for _, e in ipairs(self.db.list) do if item(e.link) == item(link) then return end end
  self:Add(link, "chat", now, quality)
end

-- The entry to roll for when an item is named by hand: an open one, else a new one.
function List:Pick(link, now, quality)
  for _, e in ipairs(self.db.list) do if item(e.link) == item(link) and not e.done and not e.hidden then return e end end
  return self:Add(link, "hand", now, quality)
end

-- Off the list; remembered while it is kept, so the same corpse does not bring it back.
function List:Remove(id)
  local e = self:Get(id)
  if e then e.hidden = true end
end

function List:Get(id)
  for _, e in ipairs(self.db.list) do if e.id == id then return e end end
end

function List:Done(id, result)
  local e = self:Get(id)
  if e then e.done = result end
end

-- The entries to show: still to roll for first (newest corpse, best quality),
-- then those with a winner in the order they were listed; how many are to do.
function List:Rows(now)
  local list = self.db.list
  for i = #list, 1, -1 do if now - list[i].at > LootList.KEEP or list[i].at > now + 60 then table.remove(list, i) end end
  local rows, open = {}, 0
  for _, e in ipairs(list) do
    if not e.hidden then
      rows[#rows + 1] = e
      if not e.done then open = open + 1 end
    end
  end
  table.sort(rows, function(a, b)
    if (a.done ~= nil) ~= (b.done ~= nil) then return b.done ~= nil end
    if not a.done then
      if a.at ~= b.at then return a.at > b.at end
      if (a.quality or 0) ~= (b.quality or 0) then return (a.quality or 0) > (b.quality or 0) end
    end
    return a.id < b.id
  end)
  return rows, open
end
