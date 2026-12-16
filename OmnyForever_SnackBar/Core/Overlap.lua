-- SnackBar: Snacks whose Buff does not stack with a class Buff (pure).
-- A Scroll of Stamina does nothing while Power Word: Fortitude is on you, so
-- the Bar shows it as Covered; with no such Buff on you but a class that casts
-- it in the group (or you), it shows who to ask.
local _, ns = ...

local Overlap = {}
ns.Overlap = Overlap

-- Each Kind: the Snacks (item IDs, all ranks), the class Buffs that replace
-- them (one spell ID per Buff: every rank has the same name, so an Aura is
-- matched by name or spell ID) and the classes that cast them.
-- Classic rule: a scroll does not stack with the class Buff of the same stat.
Overlap.KINDS = {
  {
    key = "stamina", label = "Stamina",
    snacks = { 1180, 1711, 4422, 10307 }, -- Scroll of Stamina I-IV
    buffs = { 1243, 21562 }, -- Power Word: Fortitude, Prayer of Fortitude
    classes = { PRIEST = "Power Word: Fortitude" },
  },
  {
    key = "intellect", label = "Intellect",
    snacks = { 955, 2290, 4419, 10308 }, -- Scroll of Intellect I-IV
    buffs = { 1459, 23028 }, -- Arcane Intellect, Arcane Brilliance
    classes = { MAGE = "Arcane Intellect" },
  },
  {
    key = "spirit", label = "Spirit",
    snacks = { 1181, 1712, 4424, 10306 }, -- Scroll of Spirit I-IV
    buffs = { 14752, 27681 }, -- Divine Spirit, Prayer of Spirit
    -- Divine Spirit is a Discipline talent: not every Priest has it.
    classes = { PRIEST = "Divine Spirit (if they have the talent)" },
  },
}

local CLASS_NAMES = { PRIEST = "Priest", MAGE = "Mage" }

local byItem = {}
for _, kind in ipairs(Overlap.KINDS) do
  for _, id in ipairs(kind.snacks) do byItem[id] = kind end
end

-- The Kind of a Snack, or nil.
function Overlap.KindOf(itemID) return byItem[itemID] end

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
function Overlap.Check(itemID, auras, names, classes)
  local kind = byItem[itemID]
  if not kind then return nil end
  for _, a in ipairs(auras or {}) do
    if isBuff(kind, a, names) then return { covered = true, by = a.name or kind.label } end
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

-- The Check in one line for tooltips, or nil.
function Overlap.Text(check)
  if not check then return nil end
  if check.covered then return check.by .. " is on you: this does not stack with it." end
  if check.self then return "You can cast " .. check.buff .. ": it replaces this." end
  return "A " .. check.ask .. " is in your group: ask for " .. check.buff .. "."
end
