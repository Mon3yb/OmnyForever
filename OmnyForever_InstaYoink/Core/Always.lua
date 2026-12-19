-- InstaYoink: the item lists, Always Yoink and Never Yoink (pure). What an
-- item is given by (Always.Read: an item link, an item ID, a name, which
-- Main.lua looks up in the client), the BoP items
-- recently Left Behind and the items in the bags, which the tab's picker
-- offers to add (BoP first), and how its grid scrolls. The list itself is in
-- Settings (InstaYoinkDB).
local _, ns = ...

local Always = {}
ns.Always = Always

-- The item ID in `text`: from an item link ("item:12345:..."), or the text
-- is a number; nil for anything else (a name, nothing, 0).
function Always.ParseID(text)
  if type(text) ~= "string" then return nil end
  local id = tonumber(text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$"))
  if id and id > 0 then return id end
end

-- The highest item ID taken (a 32-bit whole number; Forever's go past 1000000).
Always.MAX_ID = 2147483647

-- What the player typed (or the link given), checked: { id, how = "link" |
-- "id" } for an item link or an item ID, { name } for a name to look up (its
-- brackets and the spaces around it left out), or { error } with what is
-- wrong: "empty" (nothing), "currency" (a currency link: only items go on a
-- list), "link" (a link of anything else: a spell, a quest...), "number"
-- (a number that is no item ID: 0, below 0, a fraction, too big).
function Always.Read(text)
  if type(text) == "number" then text = tostring(text) end
  if type(text) ~= "string" or not text:match("%S") then return { error = "empty" } end
  local item = text:match("|Hitem:(%d+)") or text:match("^%s*item:(%d+)")
  if item then
    local id = tonumber(item)
    if id > 0 and id <= Always.MAX_ID then return { id = id, how = "link" } end
    return { error = "number" }
  end
  if text:find("|Hcurrency:", 1, true) or text:match("^%s*currency:%d") then return { error = "currency" } end
  if text:find("|H", 1, true) then return { error = "link" } end
  local trimmed = text:match("^%s*(.-)%s*$")
  if trimmed:match("^[%-%+]?[%d%.,]+$") then
    local id = trimmed:match("^%d+$") and tonumber(trimmed)
    if id and id > 0 and id <= Always.MAX_ID then return { id = id, how = "id" } end
    return { error = "number" }
  end
  local name = trimmed:match("^%[(.-)%]$") or trimmed
  name = name:match("^%s*(.-)%s*$")
  if name == "" then return { error = "empty" } end
  return { name = name }
end

-- The BoP items recently Left Behind, for this session: newest first, each
-- item once, at most MAX.
local Recent = {}
Always.Recent = Recent
Recent.MAX = 8

local Methods = {}
Methods.__index = Methods

function Recent.New()
  return setmetatable({ list = {} }, Methods)
end

-- An item Left Behind for being BoP: { id, link }. An item already there
-- moves to the top with its newest link; one without an item ID is not kept.
function Methods:Add(entry)
  if type(entry) ~= "table" or type(entry.id) ~= "number" then return end
  for i, e in ipairs(self.list) do
    if e.id == entry.id then
      table.remove(self.list, i)
      break
    end
  end
  table.insert(self.list, 1, { id = entry.id, link = entry.link })
  while #self.list > Recent.MAX do table.remove(self.list) end
end

function Methods:List() return self.list end

-- The recent ones not on the Always Yoink list `onList` ({ [itemID] = true })
-- yet: what the tab offers to add, newest first.
function Methods:Offered(onList)
  local offered = {}
  for _, e in ipairs(self.list) do
    if not (onList and onList[e.id]) then offered[#offered + 1] = e end
  end
  return offered
end

-- What the tab's picker offers from the bags: the item IDs of `items`
-- ({ id, bind } per bag slot, in bag order; bind the item's bind type, nil
-- when the client has not loaded it), each once, none already on the list
-- `onList` ({ [itemID] = true }). BoP items (bind type 1) come first: they
-- are what the list is for; `bopOnly` leaves the others out.
function Always.Candidates(items, onList, bopOnly)
  local bop, others, seen = {}, {}, {}
  for _, item in ipairs(type(items) == "table" and items or {}) do
    local id = type(item) == "table" and item.id or nil
    if type(id) == "number" and not seen[id] then
      seen[id] = true
      if not (onList and onList[id]) then
        local into = item.bind == 1 and bop or others
        into[#into + 1] = id
      end
    end
  end
  if not bopOnly then
    for _, id in ipairs(others) do bop[#bop + 1] = id end
  end
  return bop
end

-- A grid of `total` cells in `cols` columns showing `rows` rows from cell
-- `offset` + 1 on, scrolled by `delta` rows: the new offset, a whole row,
-- no further than the last row at the bottom (0 when everything fits).
function Always.Scroll(offset, delta, total, cols, rows)
  local last = math.max(0, math.ceil(total / cols) - rows) * cols
  return math.max(0, math.min(last, offset + delta * cols))
end
