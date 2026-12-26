-- SnackBar: the Common Snacks (pure): well-known consumables, offered in the
-- tab so a Snack can be picked without having one in the bags. Classic Era
-- item IDs (WoW Forever keeps them) plus the items Forever added (marked
-- "Forever"). The names are only for reading this list, the tab shows the
-- client's own.
local _, ns = ...

local Common = {}
ns.Common = Common

Common.GROUPS = {
  { name = "Flasks", ids = {
    13512, -- Flask of Supreme Power
    13510, -- Flask of the Titans
    13511, -- Flask of Distilled Wisdom
    13513, -- Flask of Chromatic Resistance
    274273, -- Flask of Natural Accuracy (Forever)
    274274, -- Flask of Natural Aggression (Forever)
    274275, -- Flask of Natural Precision (Forever)
    274276, -- Flask of Natural Swiftness (Forever)
  } },
  { name = "Elixirs", ids = {
    13454, -- Greater Arcane Elixir
    20007, -- Mageblood Potion
    17708, -- Elixir of Frost Power
    9179, -- Elixir of Greater Intellect
    9206, -- Elixir of Giants
    9187, -- Elixir of Greater Agility
    9224, -- Elixir of Demonslaying
    21546, -- Elixir of Holy Power (Classic: Elixir of Greater Firepower)
    9264, -- Elixir of Shadow Power
    13447, -- Elixir of the Sages
    13453, -- Elixir of Brute Force
    12820, -- Winterfall Firewater
    13452, -- Elixir of the Mongoose
    12451, -- Juju Power
    12460, -- Juju Might
    3825, -- Elixir of Lesser Fortitude (Classic: Elixir of Fortitude)
    13445, -- Elixir of Superior Defense
    20004, -- Major Troll's Blood Potion
    3826, -- Mighty Troll's Blood Potion
    13455, -- Greater Stoneshield Potion
    6373, -- Elixir of Firepower
    12455, -- Juju Ember
    9036, -- Magic Resistance Potion
    12457, -- Juju Chill
    9155, -- Arcane Elixir
    12450, -- Juju Flurry
    8951, -- Elixir of Greater Defense
    250335, -- Elixir of Greater Fortitude (Forever)
    250334, -- Elixir of Fortitude (Forever)
    250329, -- Elixir of the Phalanx (Forever)
    250351, -- Elixir of the Grizzly (Forever)
    250337, -- Elixir of the Owl (Forever)
    250348, -- Elixir of the Whale (Forever)
    250338, -- Elixir of Sages (Forever)
    250328, -- Elixir of Cunning (Forever)
    250350, -- Elixir of Ferocity (Forever)
    250349, -- Elixir of Strength (Forever)
    250343, -- Elixir of Nature Power (Forever)
    250333, -- Greater Cleric's Elixir (Forever)
    250332, -- Cleric's Elixir (Forever)
    250341, -- Greater Mageblood Elixir (Forever)
    250336, -- Elixir of Wicked Regeneration (Forever)
    250347, -- Elixir of Greater Spirit (Forever)
    250346, -- Elixir of Spirit (Forever)
    246948, -- Distilled Firewater (Forever)
    250955, -- Potion of Beast Slaying (Forever)
    250954, -- Potion of Elemental Purging (Forever)
    247755, -- Potion of Minor Force (Forever)
  } },
  { name = "Potions", ids = {
    5634, -- Free Action Potion
    20008, -- Living Action Potion
    3387, -- Limited Invulnerability Potion
    13442, -- Mighty Rage Potion
    13462, -- Purification Potion
    20002, -- Greater Dreamless Sleep Potion
    13506, -- Flask of Petrification
    9030, -- Restorative Potion
    2459, -- Swiftness Potion
    9172, -- Invisibility Potion
    3386, -- Elixir of Poison Resistance
    13446, -- Major Healing Potion
    3928, -- Superior Healing Potion
    13444, -- Major Mana Potion
    13443, -- Superior Mana Potion
    18253, -- Major Rejuvenation Potion
    18841, -- Combat Mana Potion
    18839, -- Combat Healing Potion
    11951, -- Whipper Root Tuber
    250937, -- Major Spellblasting Potion (Forever)
    250936, -- Superior Spellblasting Potion (Forever)
    250943, -- Major Frenzy Potion (Forever)
    250942, -- Superior Frenzy Potion (Forever)
    250949, -- Major Mender's Potion (Forever)
    250948, -- Superior Mender's Potion (Forever)
    13461, -- Greater Arcane Protection Potion
    13457, -- Greater Fire Protection Potion
    13456, -- Greater Frost Protection Potion
    13458, -- Greater Nature Protection Potion
    13459, -- Greater Shadow Protection Potion
    13460, -- Greater Holy Protection Potion
    6049, -- Fire Protection Potion
    6050, -- Frost Protection Potion
    6052, -- Nature Protection Potion
    6048, -- Shadow Protection Potion
    6051, -- Holy Protection Potion
    22682, -- Frozen Rune
  } },
  { name = "Food", ids = {
    18254, -- Runn Tum Tuber Surprise
    13928, -- Grilled Squid
    13931, -- Nightfin Soup
    13810, -- Blessed Sunfruit
    13813, -- Blessed Sunfruit Juice
    21023, -- Dirge's Kickin' Chimaerok Chops
    20452, -- Smoked Desert Dumplings
    12217, -- Dragonbreath Chili
    16971, -- Clamlette Surprise
    12215, -- Heavy Kodo Stew
    12218, -- Monster Omelet
    12216, -- Spiced Chili Crab
    17222, -- Spider Sausage
    18045, -- Tender Wolf Steak
    13927, -- Cooked Glossy Mightfish
    21217, -- Sagefish Delight
    23435, -- Elderberry Pie
    23327, -- Fire-toasted Bun
    23326, -- Midsummer Sausage
    23211, -- Toasted Smorc
    8766, -- Morning Glory Dew
    250072, -- Swiftstrike Steak (Forever)
    250069, -- Flank au Poivre (Forever)
    12212, -- Jungle Stew
    250070, -- Bear Bruscitti (Forever)
    250071, -- Steaming Stag Steak (Forever)
    250065, -- Savory Stag Sliders (Forever)
    13935, -- Baked Salmon
    13933, -- Lobster Stew
    6887, -- Spotted Yellowtail
    249870, -- Sage's Tea (Forever)
    249869, -- Sunny Tea (Forever)
    250066, -- Soaring Pamplona (Forever)
    250067, -- Bat Hachee (Forever)
    250075, -- Prehistoric Pulled Raptor (Forever)
    250076, -- Raptor Rouladen (Forever)
    250068, -- Savory Turtle Stew (Forever)
    250081, -- Clam Linguine (Forever)
    16766, -- Undermine Clam Chowder
    13934, -- Mightfish Steak
    13932, -- Poached Sunscale Salmon
    13929, -- Hot Smoked Bass
    249876, -- Wicked Smoothie (Forever)
    249875, -- Spicy Smoothie (Forever)
    286152, -- Plated Armorfish (Forever)
    267341, -- Sweetpaw Jam (Forever)
    8957, -- Spinefin Halibut
    13930, -- Filet of Redgill
  } },
  { name = "Weapon", ids = {
    -- Oils
    20749, -- Brilliant Wizard Oil
    20748, -- Brilliant Mana Oil
    23123, -- Blessed Wizard Oil
    20750, -- Wizard Oil
    20747, -- Lesser Mana Oil
    20746, -- Lesser Wizard Oil
    20745, -- Minor Mana Oil
    20744, -- Minor Wizard Oil
    3829, -- Frost Oil
    3824, -- Shadow Oil
    -- Sharpening stones
    23122, -- Consecrated Sharpening Stone
    18262, -- Elemental Sharpening Stone
    12404, -- Dense Sharpening Stone
    7964, -- Solid Sharpening Stone
    2871, -- Heavy Sharpening Stone
    2863, -- Coarse Sharpening Stone
    2862, -- Rough Sharpening Stone
    -- Weightstones
    12643, -- Dense Weightstone
    7965, -- Solid Weightstone
    3241, -- Heavy Weightstone
    3240, -- Coarse Weightstone
    3239, -- Rough Weightstone
    -- Imbue scrolls (Forever)
    277502, -- Scroll of Imbue Precision (Forever)
    277500, -- Scroll of Imbue Greater Flame (Forever)
    277501, -- Scroll of Imbue Greater Frost (Forever)
    277494, -- Scroll of Imbue Accuracy (Forever)
    277495, -- Scroll of Imbue Quickening (Forever)
    277496, -- Scroll of Imbue Balefrost (Forever)
    277497, -- Scroll of Imbue Flame (Forever)
    277485, -- Scroll of Imbue Frost (Forever)
    277486, -- Scroll of Imbue Striking (Forever)
    277487, -- Scroll of Imbue Baleflame (Forever)
    277489, -- Scroll of Imbue Spark (Forever)
    277503, -- Scroll of Imbue Spellbreak (Forever)
    274947, -- Scroll of Imbue Lesser Flame (Forever)
    277498, -- Scroll of Imbue Manablade (Forever)
    277488, -- Scroll of Imbue Iceknife (Forever)
    275067, -- Scroll of Imbue Chillknife (Forever)
    -- Poisons
    8928, -- Instant Poison VI
    8927, -- Instant Poison V
    8926, -- Instant Poison IV
    6950, -- Instant Poison III
    6949, -- Instant Poison II
    6947, -- Instant Poison
    20844, -- Deadly Poison V
    8985, -- Deadly Poison IV
    8984, -- Deadly Poison III
    2893, -- Deadly Poison II
    2892, -- Deadly Poison
    10922, -- Wound Poison IV
    10921, -- Wound Poison III
    10920, -- Wound Poison II
    10918, -- Wound Poison
    3776, -- Crippling Poison II
    3775, -- Crippling Poison
    9186, -- Mind-numbing Poison III
    6951, -- Mind-numbing Poison II
    5237, -- Mind-numbing Poison
    -- Fishing lures
    6533, -- Aquadynamic Fish Attractor
    6532, -- Bright Baubles
    7307, -- Flesh Eating Worm
    6811, -- Aquadynamic Fish Lens
    6530, -- Nightcrawlers
    6529, -- Shiny Bauble
    291005, -- Camper's Lure (Forever)
    268880, -- "Secret" Bait (Forever)
    -- Warlock stones (held in the off hand)
    13603, -- Major Spellstone
    13701, -- Major Firestone
  } },
  { name = "Scrolls", ids = {
    4425, -- Scroll of Agility III
    10309, -- Scroll of Agility IV
    4426, -- Scroll of Strength III
    10310, -- Scroll of Strength IV
    4421, -- Scroll of Protection III
    10305, -- Scroll of Protection IV
    4419, -- Scroll of Intellect III
    10308, -- Scroll of Intellect IV
    4424, -- Scroll of Spirit III
    10306, -- Scroll of Spirit IV
    4422, -- Scroll of Stamina III
    10307, -- Scroll of Stamina IV
    277493, -- Scroll of Cat Familiar (Forever)
  } },
  { name = "Other", ids = {
    8424, -- Gizzard Gum
    8412, -- Ground Scorpok Assay
    8410, -- R.O.I.D.S.
    8411, -- Lung Juice Cocktail
    8423, -- Cerebral Cortex Compound
    18284, -- Kreeg's Stout Beatdown
    18269, -- Gordok Green Grog
    21151, -- Rumsey Rum Black Label
    9088, -- Gift of Arthas
    20079, -- Spirit of Zanza
    20081, -- Swiftness of Zanza
    20080, -- Sheen of Zanza
    22237, -- Choc: Dark Desire
    22238, -- Choc: Very Berry Cream
    22236, -- Choc: Buttermilk Delight
    22239, -- Choc: Sweet Surprise
    5206, -- Bogling Root
    23196, -- Greater Mark of the Dawn
    10646, -- Goblin Sapper Charge
    18641, -- Dense Dynamite
    20520, -- Dark Rune
    12662, -- Demonic Rune
    6657, -- Savory Deviate Delight
    8827, -- Elixir of Water Walking
    17048, -- Rumsey Rum
    21114, -- Rumsey Dark Rum
    260814, -- SAF-T Clever Dynamite (Forever)
    260817, -- EZ-Thro Dark Bomb (Forever)
    18588, -- Ez-Thro Dynamite II
    284868, -- Holy Hand Grenade of Alterac (Forever)
    5342, -- Raptor Punch
    7676, -- Thistle Tea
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

-- An effect's text with other ways to say the same: the game writes "mana per
-- 5 sec", "mana every 5 sec" and "mana to the caster every 5 seconds".
function Common.EffectWords(text)
  if text:lower():find("every 5 sec") or text:lower():find("per 5 sec") then text = text .. " per 5 every" end
  return text
end

local function has(...)
  local patterns = { ... }
  return function(text)
    for _, p in ipairs(patterns) do if text:find(p) then return true end end
    return false
  end
end

-- Whether the effect protects from a school of magic: more resistance, or
-- damage of it absorbed (the Protection Potions), not a target's resistance reduced.
local SCHOOLS = { fire = true, frost = true, nature = true, shadow = true, arcane = true, holy = true }
local function resists(text)
  if text:find("resistance") and not text:find("reducing[%a' ]- resistance") then return true end
  local school = text:match("absorbs[%d%s,%.%-to]- (%a+) damage")
  return school ~= nil and SCHOOLS[school] == true
end

-- Whether the item gives a stat: one it only takes away does not count
-- ("increases Spirit by 25, but decreases Intelligence by 5").
local function gives(...)
  local named = has(...)
  return function(text) return named((text:gsub("decreases [%a ]-by", ""))) end
end

local spellDamage, stamina = has("spell damage", "spell %a+ damage", "damage done by magical", "damage done %a+ [%a ]-spells"), gives("stamina")

local hitChance = has("hit chance", "chance to hit") -- not "critical hit chance"

-- Abbreviations (English): a typed word that is one of these means only what
-- is written here, as its letters are in too many other words ("ap" in
-- "applied", "agi" in "magic"). Each is asked with the lower-case words of an
-- item and its ID.
Common.SHORT = {
  hp5 = has("health[%w%s,%.]- every 5 sec", "health[%w%s,%.]- per 5 sec"),
  mp5 = has("mana[%a%s]- every 5 sec", "mana per 5 sec"),
  ap = has("attack power"),
  sp = spellDamage, sd = spellDamage,
  hp = has("%f[%a]health%f[%A]"),
  mp = has("%f[%a]mana%f[%A]"),
  agi = gives("agility"), str = gives("strength"), sta = stamina, stam = stamina,
  int = gives("intellect", "intelligence"), spi = gives("spirit"),
  hit = function(text) return hitChance((text:gsub("critical hit chance", ""))) end,
  fap = function(_, id) return id == 5634 end, -- Free Action Potion
  res = resists, resist = resists, resistance = resists, resistances = resists,
}

-- The item IDs in list that match a typed text, in their order: every word of
-- it, in any order and case, is part of wordsOf(id) (its name, kind and effect); an
-- item ID or link matches that item only. Commas part words as spaces do. A word of Common.SHORT goes by its
-- meaning; beside "res" a school also finds what protects from all schools.
function Common.Search(list, text, wordsOf)
  local found = {}
  local wanted, words = Common.ParseID(text), {}
  local resisting = false
  for word in text:lower():gmatch("[^%s,]+") do
    words[#words + 1] = word
    if Common.SHORT[word] == resists then resisting = true end
  end
  for _, id in ipairs(list) do
    local ok = true
    if wanted then ok = id == wanted
    else
      local its = wordsOf(id):lower()
      for _, word in ipairs(words) do
        local short = Common.SHORT[word]
        if short then ok = ok and short(its, id)
        else ok = ok and (its:find(word, 1, true) ~= nil or resisting and SCHOOLS[word] and its:find("all schools", 1, true) ~= nil) end
      end
    end
    if ok then found[#found + 1] = id end
  end
  return found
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
