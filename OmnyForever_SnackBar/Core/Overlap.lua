-- SnackBar: Snacks whose Buff does not stack with a class Buff (pure).
-- A Scroll of Stamina or an Intellect elixir does nothing while the class Buff
-- of its stat is on you, so the Bar shows it as Covered; with no such Buff on
-- you but a class that casts it in the group (or you), it shows who to ask.
-- Rules: Wowhead "How Consumables Stack in WoW: Forever" (Dec 2026); elixirs
-- of two stats from Forever's client data.
local _, ns = ...

local Overlap = {}
ns.Overlap = Overlap

-- Each Kind: the Snacks (item IDs, all ranks), the class Buffs that replace
-- them (one spell ID per Buff: every rank has the same name, so an Aura is
-- matched by name or spell ID) and the classes that cast them.
-- On Forever an elixir does not stack with the class Buff of its stat either
-- (unlike Classic). Elixirs of two stats are in PARTS.
Overlap.KINDS = {
  {
    key = "stamina", label = "Stamina",
    snacks = { 1180, 1711, 4422, 10307 }, -- Scroll of Stamina I-IV (no single-Stamina elixir on Forever)
    buffs = { 1243, 21562 }, -- Power Word: Fortitude, Prayer of Fortitude
    classes = { PRIEST = "Power Word: Fortitude" },
  },
  {
    key = "intellect", label = "Intellect",
    snacks = {
      955, 2290, 4419, 10308, -- Scroll of Intellect I-IV
      3383, -- Elixir of Wisdom
      250353, -- Elixir of Lesser Intellect
      250354, -- Elixir of Intellect
      9179, -- Elixir of Greater Intellect
      289082, -- Elixir of Endless Intellect
    },
    buffs = { 1459, 23028 }, -- Arcane Intellect, Arcane Brilliance
    classes = { MAGE = "Arcane Intellect" },
  },
  {
    key = "spirit", label = "Spirit",
    snacks = {
      1181, 1712, 4424, 10306, -- Scroll of Spirit I-IV
      250344, -- Elixir of Minor Spirit
      250345, -- Elixir of Lesser Spirit
      250346, -- Elixir of Spirit
      250347, -- Elixir of Greater Spirit
    },
    buffs = { 14752, 27681 }, -- Divine Spirit, Prayer of Spirit
    -- Divine Spirit is a Discipline talent: not every Priest has it.
    classes = { PRIEST = "Divine Spirit (if they have the talent)" },
  },
}

-- Elixirs of two stats (or a stat and crit): a class Buff replaces only the
-- part of its stat. Covered when every part is replaced and nothing else is
-- left; else the tooltip names the part lost ("partial"), the Bar marks nothing.
-- kinds = the KINDS keys of its parts, keeps = what it still gives.
Overlap.PARTS = {
  [13447] = { kinds = { "intellect", "spirit" } }, -- Elixir of the Sages (Int + Spi)
  [250328] = { kinds = { "intellect" }, keeps = "Agility" }, -- Elixir of Cunning (Agi + Int)
  [250337] = { kinds = { "intellect" }, keeps = "2% crit" }, -- Elixir of the Owl (Int + crit)
  [250338] = { kinds = { "spirit" }, keeps = "2% crit" }, -- Elixir of Sages (Spi + crit)
  [250348] = { kinds = { "spirit" }, keeps = "2% crit" }, -- Elixir of the Whale (Spi + crit)
  [13453] = { kinds = { "stamina" }, keeps = "Strength" }, -- Elixir of Brute Force (Str + Sta)
}

-- Snacks that don't stack with each other (Icy Veins' Forever consumables
-- guides, Dec 2026): while one's Buff is on you, the others are Covered.
Overlap.GROUPS = {
  { label = "2% crit elixir", items = {
    13452, -- Elixir of the Mongoose
    250351, -- Elixir of the Grizzly
    250338, -- Elixir of Sages
    250348, -- Elixir of the Whale
    250337, -- Elixir of the Owl
  } },
  { label = "Strength", items = {
    12451, -- Juju Power (replaces the Grizzly's Strength)
    250351, -- Elixir of the Grizzly
    9206, -- Elixir of Giants
    4426, 10310, -- Scroll of Strength III, IV (no stacking with elixirs)
  } },
  { label = "Agility", items = {
    13452, -- Elixir of the Mongoose
    9187, -- Elixir of Greater Agility
    4425, 10309, -- Scroll of Agility III, IV
  } },
  { label = "attack power", items = {
    12460, -- Juju Might
    12820, -- Winterfall Firewater
    246948, -- Distilled Firewater
  } },
  -- Only one Blasted Lands buff at a time on Forever.
  { label = "Blasted Lands buff", items = {
    8410, -- R.O.I.D.S.
    8411, -- Lung Juice Cocktail
    8412, -- Ground Scorpok Assay
    8423, -- Cerebral Cortex Compound
    8424, -- Gizzard Gum
  } },
}

local CLASS_NAMES = { PRIEST = "Priest", MAGE = "Mage" }

local byItem, byKey = {}, {}
for _, kind in ipairs(Overlap.KINDS) do
  byKey[kind.key] = kind
  for _, id in ipairs(kind.snacks) do byItem[id] = kind end
end

local groupsOf = {}
for _, group in ipairs(Overlap.GROUPS) do
  for _, id in ipairs(group.items) do
    groupsOf[id] = groupsOf[id] or {}
    table.insert(groupsOf[id], group)
  end
end

-- Whether a Snack can be replaced by anything (a class Buff or another Snack).
function Overlap.KindOf(itemID)
  local part = Overlap.PARTS[itemID]
  return byItem[itemID] or (part and byKey[part.kinds[1]]) or (groupsOf[itemID] and groupsOf[itemID][1])
end

-- Every item of the GROUPS (whose use spells the caller looks up).
function Overlap.GroupItems()
  local list = {}
  for id in pairs(groupsOf) do list[#list + 1] = id end
  table.sort(list)
  return list
end

-- Whether aura is one of kind's class Buffs. names = { [spellID] = the
-- client's name of that spell } (any rank's Aura has its name).
local function isBuff(kind, aura, names)
  for _, id in ipairs(kind.buffs) do
    if aura.spellId == id then return true end
    local name = names and names[id]
    if name and aura.name == name then return true end
  end
  return false
end

-- What replaces Snack itemID now, or nil:
--   { covered = true, by = "Power Word: Fortitude" }: such a Buff is on you;
--   { ask = "Priest", buff = "Power Word: Fortitude", self = bool }: none is,
--   but a class that casts it is in the group (self: you are that class).
-- auras = the player's Auras (last readable list, may be nil), names = as
-- above, classes = { [CLASS] = "player" | "group" } of you and your group.
-- itemSpells = { [itemID] = its use spell ID } for the GROUPS' items: the
-- Buff of another Snack of a group is on you when an Aura has its spell ID.
function Overlap.Check(itemID, auras, names, classes, itemSpells)
  for _, group in ipairs(groupsOf[itemID] or {}) do
    for _, other in ipairs(group.items) do
      local spell = other ~= itemID and itemSpells and itemSpells[other]
      if spell then
        for _, a in ipairs(auras or {}) do
          if a.spellId == spell then return { covered = true, by = a.name or group.label } end
        end
      end
    end
  end
  local part = Overlap.PARTS[itemID]
  if part then
    -- Which of its parts a class Buff on you replaces.
    local by, stats, missing = {}, {}, false
    for _, key in ipairs(part.kinds) do
      local found
      for _, a in ipairs(auras or {}) do
        if isBuff(byKey[key], a, names) then found = a.name or byKey[key].label break end
      end
      if found then by[#by + 1] = found; stats[#stats + 1] = byKey[key].label else missing = true end
    end
    if #by == 0 then return nil end
    if not missing and not part.keeps then return { covered = true, byClass = true, by = table.concat(by, " and ") } end
    return { partial = true, by = table.concat(by, " and "), stats = table.concat(stats, " and "), keeps = part.keeps }
  end
  local kind = byItem[itemID]
  if not kind then return nil end
  for _, a in ipairs(auras or {}) do
    if isBuff(kind, a, names) then return { covered = true, byClass = true, by = a.name or kind.label } end
  end
  local best
  for class, buff in pairs(kind.classes) do
    local who = classes and classes[class]
    if who and (not best or who == "player") then
      best = { ask = CLASS_NAMES[class] or class, buff = buff, self = who == "player" }
    end
  end
  return best
end

-- Another food's Buff of the same name: Well Fed from one food replaces Well
-- Fed from another, so while another Snack's (or any other) "Well Fed" runs,
-- a food whose Learned Buff is "Well Fed" is Covered, not missing.
-- learned = the Snack's Learned Buff ({ spells = { [spellID] = name } }) or
-- nil; auras = the player's Auras. An Aura with one of the Learned spell IDs
-- is the Snack's own Buff (not this); one a minute long or shorter is eating.
function Overlap.SameName(learned, auras)
  if not learned or type(learned.spells) ~= "table" then return nil end
  local names = {}
  for _, name in pairs(learned.spells) do
    if type(name) == "string" then names[name] = true end
  end
  if next(names) == nil then return nil end
  local short = ns.Buffs and ns.Buffs.SHORT or 60
  for _, a in ipairs(auras or {}) do
    if a.name and names[a.name] and not (a.spellId and learned.spells[a.spellId])
      and (tonumber(a.duration) or 0) > short then
      local stat = ns.Known and ns.Known.Stat(a.spellId)
      local amount = type(a.points) == "table" and tonumber(a.points[1]) or nil
      return { covered = true, by = a.name, label = stat and stat.short, color = stat and stat.color,
        stat = stat and stat.name, amount = amount }
    end
  end
  return nil
end

-- The Check in one line for tooltips, or nil.
function Overlap.Text(check)
  if not check then return nil end
  if check.covered and check.stat then
    return string.format("%s (%s%s) is on you: this does not stack with it.", check.by, check.stat,
      check.amount and (" +" .. check.amount) or "")
  end
  if check.covered then return check.by .. " is on you: this does not stack with it." end
  if check.partial then
    return check.by .. " is on you: this elixir's " .. check.stats .. " does not stack with it"
      .. (check.keeps and (" (its " .. check.keeps .. " still counts)") or "") .. "."
  end
  if check.self then return "You can cast " .. check.buff .. ": it replaces this." end
  return "A " .. check.ask .. " is in your group: ask for " .. check.buff .. "."
end
