-- SnackBar: the Common Snacks (pure): well-known consumables of the
-- original game, offered in the tab so a Snack can be picked without having
-- one in the bags. Item IDs of Classic Era (WoW Forever uses the same); the
-- names are only for reading this list, the tab shows the client's own.
local _, ns = ...

local Common = {}
ns.Common = Common

Common.GROUPS = {
  { name = "Flasks", ids = {
    13510, -- Flask of the Titans
    13511, -- Flask of Distilled Wisdom
    13512, -- Flask of Supreme Power
    13513, -- Flask of Chromatic Resistance
    13506, -- Flask of Petrification
  } },
  { name = "Elixirs", ids = {
    13452, -- Elixir of the Mongoose
    9187, -- Elixir of Greater Agility
    9206, -- Elixir of Giants
    13453, -- Elixir of Brute Force
    13445, -- Elixir of Superior Defense
    3825, -- Elixir of Fortitude
    13447, -- Elixir of the Sages
    13454, -- Greater Arcane Elixir
    9264, -- Elixir of Shadow Power
    21546, -- Elixir of Greater Firepower
    17708, -- Elixir of Frost Power
    20004, -- Major Troll's Blood Potion
    20007, -- Mageblood Potion
  } },
  { name = "Potions", ids = {
    13446, -- Major Healing Potion
    13444, -- Major Mana Potion
    5634, -- Free Action Potion
    3387, -- Limited Invulnerability Potion
    13442, -- Mighty Rage Potion
    9172, -- Invisibility Potion
    13457, -- Greater Fire Protection Potion
    13456, -- Greater Frost Protection Potion
    13458, -- Greater Nature Protection Potion
    13459, -- Greater Shadow Protection Potion
    13461, -- Greater Arcane Protection Potion
  } },
  { name = "Food", ids = {
    13931, -- Nightfin Soup
    20452, -- Smoked Desert Dumplings
    13928, -- Grilled Squid
    21023, -- Dirge's Kickin' Chimaerok Chops
    18254, -- Runn Tum Tuber Surprise
    12218, -- Monster Omelet
    13810, -- Blessed Sunfruit
    13813, -- Blessed Sunfruit Juice
  } },
  { name = "Other", ids = {
    20749, -- Brilliant Wizard Oil
    20748, -- Brilliant Mana Oil
    12404, -- Dense Sharpening Stone
    18262, -- Elemental Sharpening Stone
    12451, -- Juju Power
    12460, -- Juju Might
    12455, -- Juju Ember
    12457, -- Juju Chill
    8410, -- R.O.I.D.S.
    8412, -- Ground Scorpok Assay
    8423, -- Cerebral Cortex Compound
    8424, -- Gizzard Gum
    8411, -- Lung Juice Cocktail
    20079, -- Spirit of Zanza
    20081, -- Swiftness of Zanza
    9088, -- Gift of Arthas
    21151, -- Rumsey Rum Black Label
    10305, -- Scroll of Protection IV
    10307, -- Scroll of Stamina IV
    10308, -- Scroll of Intellect IV
    10309, -- Scroll of Agility IV
    10310, -- Scroll of Strength IV
  } },
}

-- The item IDs to offer: first `first` (the Snacks of the account's other
-- characters), then the Common Snacks, each once, none of `tracked` ({ [id]
-- = true }, the character's own Snacks).
function Common.Offer(first, tracked)
  local list, seen = {}, {}
  local function add(id)
    if type(id) == "number" and not seen[id] and not tracked[id] then
      seen[id] = true
      list[#list + 1] = id
    end
  end
  for _, id in ipairs(first or {}) do add(id) end
  for _, group in ipairs(Common.GROUPS) do
    for _, id in ipairs(group.ids) do add(id) end
  end
  return list
end

-- The item ID in a text the player typed or pasted: an item link or
-- "item:123", a bare number; nil for anything else (a name is looked up by
-- the client).
function Common.ParseID(text)
  if type(text) ~= "string" then return nil end
  local id = text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$")
  id = tonumber(id)
  if id and id > 0 then return id end
end
