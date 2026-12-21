-- GoldDigger: what every character of the account holds in its bags and its
-- bank, from Syndicator (an optional dependency), which records it: the bags
-- as they are now, a bank as of the character's last visit to it. Guarded
-- like every client call: Syndicator may be missing, its API may raise an
-- error and its data may look different one day.
local _, ns = ...

local Holdings = {}
ns.Holdings = Holdings

local function api()
  local a = type(Syndicator) == "table" and Syndicator.API
  if type(a) == "table" and type(a.GetAllCharacters) == "function" and type(a.GetByCharacterFullName) == "function" then
    return a
  end
end

local function readable(v, kind)
  return not ns.Game.IsSecret(v) and type(v) == kind
end

-- Adds the items in `slots` (Syndicator's list of one bag; an empty slot is
-- an empty table) to `stacks`, as Core/Hoard.lua takes them.
local function addSlots(stacks, slots)
  for _, slot in pairs(type(slots) == "table" and slots or {}) do
    if type(slot) == "table" and readable(slot.itemID, "number") and readable(slot.itemCount, "number")
      and slot.itemCount > 0 then
      stacks[#stacks + 1] = { id = slot.itemID, count = slot.itemCount,
        link = readable(slot.itemLink, "string") and slot.itemLink or nil,
        bound = not ns.Game.IsSecret(slot.isBound) and slot.isBound == true }
    end
  end
end

-- The stacks in `bags`, a list of bags whose slots `slotsOf` gives; nil when
-- there is no bag at all.
local function stacksOf(bags, slotsOf)
  if type(bags) ~= "table" or next(bags) == nil then return nil end
  local stacks = {}
  for _, bag in pairs(bags) do addSlots(stacks, slotsOf(bag)) end
  return stacks
end

local function same(bag) return bag end
local function tabSlots(tab) return type(tab) == "table" and tab.slots end

-- Every character Syndicator knows as Core/Hoard.lua takes it: { character
-- (first name and surname), bags, bank }; `bank` nil when that bank was
-- never opened since Syndicator is there. nil without Syndicator.
function Holdings.Characters()
  local a = api()
  if not a then return nil end
  local ok, names = pcall(a.GetAllCharacters)
  local holders = {}
  for _, fullName in ipairs(ok and type(names) == "table" and names or {}) do
    local okData, data = pcall(a.GetByCharacterFullName, fullName)
    if okData and type(data) == "table" then
      local details = type(data.details) == "table" and data.details or {}
      holders[#holders + 1] = {
        character = readable(details.character, "string") and details.character or fullName,
        bags = stacksOf(data.bags, same) or {},
        -- WoW Forever's bank has tabs; `bank` is the one of older clients.
        bank = stacksOf(data.bankTabs, tabSlots) or stacksOf(data.bank, same),
      }
    end
  end
  return holders
end

-- Calls fn whenever what Syndicator knows of bags or banks changed.
function Holdings.OnChange(fn)
  local registry = type(Syndicator) == "table" and Syndicator.CallbackRegistry
  if type(registry) ~= "table" or type(registry.RegisterCallback) ~= "function" then return end
  for _, event in ipairs({ "Ready", "BagCacheUpdate", "CharacterDeleted" }) do
    pcall(registry.RegisterCallback, registry, event, function() fn() end, Holdings)
  end
end
