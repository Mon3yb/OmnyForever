-- LootWatch: decides what to show when the group or its Loot Rules may have
-- changed. Pure: Main reads the client and calls Update.
local _, ns = ...

local Rules = ns.Rules

local Watch = {}
ns.Watch = Watch
Watch.__index = Watch

-- How often a master looter not known yet is read again (once a second)
-- before the rules are shown with "?" for the name.
Watch.MASTER_TRIES = 5

function Watch.New()
  return setmetatable({ last = nil, tries = 0 }, Watch)
end

-- What to do now that the player is (or is not) in a group with these Loot
-- Rules (nil = the client gave none):
--   nil                                          nothing to show
--   { kind = "wait" }                            read again in a second (the master looter is not known yet)
--   { kind = "joined", text }                    the Join Popup: the rules of a group the player is new in
--   { kind = "changed", text, alarm }            the Change Popup, with the Alarm unless back to Group Loot
function Watch:Update(inGroup, rules)
  if not inGroup then
    self.last, self.tries = nil, 0
    return nil
  end
  if not rules or rules.method == nil then return nil end
  if Rules.IsMaster(rules.method) and not rules.master and self.tries < Watch.MASTER_TRIES then
    self.tries = self.tries + 1
    return { kind = "wait" }
  end
  self.tries = 0
  local last = self.last
  self.last = { method = rules.method, master = rules.master, threshold = rules.threshold }
  if not last then return { kind = "joined", text = Rules.Text(rules) } end
  if Rules.Same(last, rules) then return nil end
  return { kind = "changed", text = Rules.ChangeText(last, rules), alarm = rules.method ~= Rules.DEFAULT_METHOD }
end

-- The Loot Rules last shown, nil outside a group.
function Watch:Current()
  return self.last
end
