-- GoldDigger: the Item Exceptions of the account (pure), kept in
-- GoldDiggerDB.exceptions: { [item ID] = { rule, link } }. An item with the
-- rule "ignore" is worth nothing (still looted), one with "vendor" always
-- its vendor price (Core/ItemValue.lua); any other has the best price.
local _, ns = ...

local Exceptions = {}
Exceptions.__index = Exceptions
ns.Exceptions = Exceptions

local RULES = { ignore = true, vendor = true }

-- The exceptions kept in `db` (GoldDiggerDB); what is broken there is dropped.
function Exceptions.Open(db)
  local kept = {}
  for id, e in pairs(type(db.exceptions) == "table" and db.exceptions or {}) do
    if type(id) == "number" and type(e) == "table" and RULES[e.rule] then
      kept[id] = { rule = e.rule, link = type(e.link) == "string" and e.link or nil }
    end
  end
  db.exceptions = kept
  return setmetatable({ kept = kept }, Exceptions)
end

-- The rule of item `id`: "ignore", "vendor" or nil (the best price).
function Exceptions:Rule(id)
  local e = self.kept[id]
  return e and e.rule
end

-- Gives item `id` the `rule` (nil: takes its exception back); `link` names it
-- in the list. Returns whether that changed its rule.
function Exceptions:Set(id, rule, link)
  if type(id) ~= "number" or (rule ~= nil and not RULES[rule]) or self:Rule(id) == rule then return false end
  self.kept[id] = rule and { rule = rule, link = link } or nil
  return true
end

-- Every exception (only those of `rule` when given) as { id, rule, link, name }, by name.
function Exceptions:List(rule)
  local list = {}
  for id, e in pairs(self.kept) do
    if rule == nil or e.rule == rule then
      list[#list + 1] = { id = id, rule = e.rule, link = e.link, name = ns.Format.LinkName(e.link) or "Item " .. id }
    end
  end
  table.sort(list, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return list
end
