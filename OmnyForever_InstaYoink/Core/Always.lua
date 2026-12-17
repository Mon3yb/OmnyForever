-- InstaYoink: Always Yoink (pure). What the tab's input and /yoink always
-- take (an item link, an item ID; a name is looked up in the client, Main.lua),
-- and the BoP items recently Left Behind, which the tab offers to add. The
-- list itself is in Settings (InstaYoinkDB).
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
