-- SnackBar: the Known Buffs (pure): which Buff a Snack gives when that Buff
-- comes from another spell than the item casts (food casts "Food", the Buff is
-- "Well Fed"), shipped with SnackBar so a Snack is matched before the account
-- has learned it. What the account learns itself wins (Store:Learned); Forget
-- goes back to this list. On Forever every food of one stat gives one shared
-- "Well Fed" spell (Stamina 1248406, Agility 1248420, Intellect 1248421,
-- Strength 1248422, Attack Power 1249519, Spell Damage 1249520, Crit 1249523,
-- Spirit 1249926, Healing 1249927, ...). Item and spell IDs from Forever's
-- client data as listed by Nova Consumes Helper's Forever DB (build
-- 1.60.1.71309), checked against Buffs learned in game (Dec 2026).
local _, ns = ...

local Known = {}
ns.Known = Known

-- [itemID] = { spells = { [spellID] = "Buff name" }, duration = full seconds }
Known.BUFFS = {
  -- Low-level food, seen in game on Forever (Dec 2026, /snack debug)
  [2681] = { spells = { [1248422] = "Well Fed" } }, -- Roasted Boar Meat (+1 Strength)
  [2682] = { spells = { [1248421] = "Well Fed" } }, -- Cooked Crab Claw (+1 Intellect)
  [1082] = { spells = { [1248421] = "Well Fed" } }, -- Redridge Goulash (+3 Intellect)
  [5525] = { spells = { [1248406] = "Well Fed" } }, -- Boiled Clams (+1 Stamina)
  [5095] = { spells = { [1249520] = "Well Fed" } }, -- Rainbow Fin Albacore (+1 Spell Damage)
  -- Agility
  [12212] = { spells = { [1248420] = "Well Fed" } }, -- Jungle Stew (+15 Agility)
  [18045] = { spells = { [1248420] = "Well Fed" } }, -- Tender Wolf Steak (+15 Agility)
  [250069] = { spells = { [1248420] = "Well Fed" } }, -- Flank au Poivre (+20 Agility)
  [250072] = { spells = { [1248420] = "Well Fed" } }, -- Swiftstrike Steak (+20 Agility)
  -- Armor
  [286152] = { spells = { [1319310] = "Well Fed" } }, -- Plated Armorfish (+150 Armor)
  -- Attack Power
  [13927] = { spells = { [1249519] = "Well Fed" } }, -- Cooked Glossy Mightfish (+30 Attack Power)
  [13932] = { spells = { [1249519] = "Well Fed" } }, -- Poached Sunscale Salmon (+40 Attack Power)
  [13934] = { spells = { [1249519] = "Well Fed" } }, -- Mightfish Steak (+40 Attack Power)
  -- Crit
  [13928] = { spells = { [1249523] = "Well Fed" } }, -- Grilled Squid (+1% Crit)
  [13929] = { spells = { [1249523] = "Well Fed" } }, -- Hot Smoked Bass (+1% Crit)
  -- Fishing
  [8957] = { spells = { [1249521] = "Well Fed" } }, -- Spinefin Halibut (+18 Fishing Skill)
  [13930] = { spells = { [1249521] = "Well Fed" } }, -- Filet of Redgill (+18 Fishing Skill)
  -- Healing
  [249869] = { spells = { [1249927] = "Well Fed" } }, -- Sunny Tea (+33 Healing)
  [249870] = { spells = { [1249927] = "Well Fed" } }, -- Sage's Tea (+44 Healing)
  -- Intellect
  [12216] = { spells = { [1248421] = "Well Fed" } }, -- Spiced Chili Crab (+10 Intellect)
  [18254] = { spells = { [1248421] = "Well Fed" } }, -- Runn Tum Tuber Surprise (+15 Intellect)
  [250066] = { spells = { [1248421] = "Well Fed" } }, -- Soaring Pamplona (+20 Intellect)
  [250067] = { spells = { [1248421] = "Well Fed" } }, -- Bat Hachee (+20 Intellect)
  [250075] = { spells = { [1248421] = "Well Fed" } }, -- Prehistoric Pulled Raptor (+20 Intellect)
  [250076] = { spells = { [1248421] = "Well Fed" } }, -- Raptor Rouladen (+15 Intellect)
  -- Speed in Hyjal
  [267341] = { spells = { [1294007] = "Well Fed" } }, -- Sweetpaw Jam (+15% movement speed while in Hyjal)
  -- Spell Damage
  [6887] = { spells = { [1249520] = "Well Fed" } }, -- Spotted Yellowtail (+22 Spell Damage)
  [13931] = { spells = { [1249520] = "Well Fed" } }, -- Nightfin Soup (+22 Spell Damage)
  [13933] = { spells = { [1249520] = "Well Fed" } }, -- Lobster Stew (+28 Spell Damage)
  [13935] = { spells = { [1249520] = "Well Fed" } }, -- Baked Salmon (+28 Spell Damage)
  [21217] = { spells = { [1249520] = "Well Fed" } }, -- Sagefish Delight (+7 Spell Damage)
  -- Spirit
  [249875] = { spells = { [1249926] = "Well Fed" } }, -- Spicy Smoothie (+15 Spirit)
  [249876] = { spells = { [1249926] = "Well Fed" } }, -- Wicked Smoothie (+20 Spirit)
  -- Stamina
  [3663] = { spells = { [1248406] = "Well Fed" } }, -- Murloc Fin Soup (learned in game)
  [12215] = { spells = { [1248406] = "Well Fed" } }, -- Heavy Kodo Stew (+10 Stamina)
  [12218] = { spells = { [1248406] = "Well Fed" } }, -- Monster Omelet (+15 Stamina)
  [16766] = { spells = { [1248406] = "Well Fed" } }, -- Undermine Clam Chowder (+15 Stamina)
  [17222] = { spells = { [1248406] = "Well Fed" } }, -- Spider Sausage (+15 Stamina)
  [250068] = { spells = { [1248406] = "Well Fed" } }, -- Savory Turtle Stew (+20 Stamina)
  [250081] = { spells = { [1248406] = "Well Fed" } }, -- Clam Linguine (+20 Stamina)
  -- Strength
  [20452] = { spells = { [1248422] = "Well Fed" } }, -- Smoked Desert Dumplings (+20 Strength)
  [250065] = { spells = { [1248422] = "Well Fed" } }, -- Savory Stag Sliders (+15 Strength)
  [250070] = { spells = { [1248422] = "Well Fed" } }, -- Bear Bruscitti (+20 Strength)
  [250071] = { spells = { [1248422] = "Well Fed" } }, -- Steaming Stag Steak (+20 Strength)
}

-- Forever's Well Fed spells, one per stat: a short label for the Bar, its
-- colour and the stat's name for tooltips.
Known.STATS = {
  [1248406] = { short = "Sta", name = "Stamina", color = { 0.95, 0.95, 0.95 } }, -- white
  [1248420] = { short = "Agi", name = "Agility", color = { 0.40, 0.85, 0.30 } }, -- green
  [1248421] = { short = "Int", name = "Intellect", color = { 0.40, 0.65, 1.00 } }, -- blue
  [1248422] = { short = "Str", name = "Strength", color = { 0.95, 0.30, 0.25 } }, -- red
  [1249519] = { short = "AP", name = "Attack Power", color = { 1.00, 0.60, 0.20 } }, -- orange
  [1249520] = { short = "SpD", name = "Spell Damage", color = { 1.00, 0.50, 0.80 } }, -- pink
  [1249521] = { short = "Fish", name = "Fishing", color = { 0.75, 0.65, 0.45 } }, -- tan
  [1249523] = { short = "Crit", name = "Crit", color = { 1.00, 0.90, 0.30 } }, -- yellow
  [1249926] = { short = "Spi", name = "Spirit", color = { 0.75, 0.60, 1.00 } }, -- lilac
  [1249927] = { short = "Heal", name = "Healing", color = { 0.55, 1.00, 0.75 } }, -- mint
  [1319310] = { short = "Arm", name = "Armor", color = { 0.65, 0.65, 0.65 } }, -- grey
  [1294007] = { short = "Run", name = "Speed in Hyjal", color = { 0.75, 0.65, 0.45 } }, -- tan
}

-- The stat of a Well Fed spell ({ short, name }), or nil.
function Known.Stat(spellID) return spellID and Known.STATS[spellID] or nil end

-- A copy of the item's Known Buff ({ spells, duration, known = true }), or nil.
function Known.Of(id)
  local k = Known.BUFFS[id]
  if type(k) ~= "table" or type(k.spells) ~= "table" then return nil end
  local spells = {}
  for spellID, name in pairs(k.spells) do spells[spellID] = name end
  if next(spells) == nil then return nil end
  return { spells = spells, duration = type(k.duration) == "number" and k.duration > 0 and k.duration or nil, known = true }
end
