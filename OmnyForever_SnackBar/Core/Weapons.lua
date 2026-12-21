-- SnackBar: weapon Snacks (pure). Sharpening stones, weightstones, oils,
-- poisons, fishing lures, shield coatings and imbue scrolls give no Buff on
-- the player: they put a temporary enchant on a weapon (or shield). Their
-- time left is read from the weapon (Game.WeaponSlots), and a click applies
-- the Snack to the main hand, or to the off hand once the main hand has one.
--
-- ITEMS: from Forever's client data (build 1.60.1.71427): every consumable
-- whose use spell enchants an item temporarily. enchant = the temporary
-- enchant it gives (what the weapon reports), duration in seconds, mask =
-- the weapon types (item subclasses) it fits, 0 = any weapon; shield = goes
-- on a shield only; imbue = an imbue (poisons, imbue scrolls), see below;
-- charges = uses per item (wizard and mana oils: 5, one per bag slot), so
-- the Bar counts the uses left in the bags, not the items.
--
-- A weapon holds two temporary enchants at once on Forever, one of each
-- layer: an imbue (spell effect 360: poisons, imbue scrolls and the Shaman's
-- Windfury, Rockbiter, Flametongue, Frostbrand) and a temporary enchant
-- (effect 54: stones, oils, lures). A Snack replaces only the enchant of its
-- own layer, so an oil goes on next to Windfury or a poison.
local _, ns = ...

local Weapons = {}
ns.Weapons = Weapons

Weapons.MAIN, Weapons.OFF = 16, 17 -- inventory slots
Weapons.SLOT_NAMES = { [16] = "Main hand", [17] = "Off hand" }
local WEAPON, ARMOR, SHIELD, FISHING_POLE = 2, 4, 6, 20

Weapons.ITEMS = {
  [2862] = { enchant = 40, duration = 1800, mask = 33219, name = "Sharpened +2" }, -- Rough Sharpening Stone
  [2863] = { enchant = 13, duration = 1800, mask = 33219, name = "Sharpened +3" }, -- Coarse Sharpening Stone
  [2871] = { enchant = 14, duration = 1800, mask = 33219, name = "Sharpened +4" }, -- Heavy Sharpening Stone
  [2892] = { enchant = 7, duration = 1800, mask = 173555, imbue = true, name = "Deadly Poison" }, -- Deadly Poison
  [2893] = { enchant = 8, duration = 1800, mask = 173555, imbue = true, name = "Deadly Poison II" }, -- Deadly Poison II
  [3239] = { enchant = 19, duration = 1800, mask = 9264, name = "Weighted +2" }, -- Rough Weightstone
  [3240] = { enchant = 20, duration = 1800, mask = 9264, name = "Weighted +3" }, -- Coarse Weightstone
  [3241] = { enchant = 21, duration = 1800, mask = 9264, name = "Weighted +4" }, -- Heavy Weightstone
  [3775] = { enchant = 22, duration = 1800, mask = 173555, imbue = true, name = "Crippling Poison" }, -- Crippling Poison
  [3776] = { enchant = 603, duration = 1800, mask = 173555, imbue = true, name = "Crippling Poison II" }, -- Crippling Poison II
  [3824] = { enchant = 25, duration = 1800, mask = 173555, name = "Shadow Oil" }, -- Shadow Oil
  [3829] = { enchant = 26, duration = 1800, mask = 173555, name = "Frost Oil" }, -- Frost Oil
  [5237] = { enchant = 35, duration = 1800, mask = 173555, imbue = true, name = "Mind Numbing Poison" }, -- Mind-numbing Poison
  [6529] = { enchant = 263, duration = 600, mask = 1048576, name = "Fishing Lure +25" }, -- Shiny Bauble
  [6530] = { enchant = 264, duration = 600, mask = 1048576, name = "Fishing Lure +50" }, -- Nightcrawlers
  [6532] = { enchant = 265, duration = 600, mask = 1048576, name = "Fishing Lure +75" }, -- Bright Baubles
  [6533] = { enchant = 266, duration = 300, mask = 1048576, name = "Fishing Lure +100" }, -- Aquadynamic Fish Attractor
  [6811] = { enchant = 264, duration = 600, mask = 1048576, name = "Fishing Lure +50" }, -- Aquadynamic Fish Lens
  [6947] = { enchant = 323, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison" }, -- Instant Poison
  [6949] = { enchant = 324, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison II" }, -- Instant Poison II
  [6950] = { enchant = 325, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison III" }, -- Instant Poison III
  [6951] = { enchant = 23, duration = 1800, mask = 173555, imbue = true, name = "Mind-numbing Poison II" }, -- Mind-numbing Poison II
  [7307] = { enchant = 265, duration = 600, mask = 1048576, name = "Fishing Lure +75" }, -- Flesh Eating Worm
  [7964] = { enchant = 483, duration = 1800, mask = 33219, name = "Sharpened +6" }, -- Solid Sharpening Stone
  [7965] = { enchant = 484, duration = 1800, mask = 9264, name = "Weighted +6" }, -- Solid Weightstone
  [8926] = { enchant = 623, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison IV" }, -- Instant Poison IV
  [8927] = { enchant = 624, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison V" }, -- Instant Poison V
  [8928] = { enchant = 625, duration = 1800, mask = 173555, imbue = true, name = "Instant Poison VI" }, -- Instant Poison VI
  [8984] = { enchant = 626, duration = 1800, mask = 173555, imbue = true, name = "Deadly Poison III" }, -- Deadly Poison III
  [8985] = { enchant = 627, duration = 1800, mask = 173555, imbue = true, name = "Deadly Poison IV" }, -- Deadly Poison IV
  [9186] = { enchant = 643, duration = 1800, mask = 173555, imbue = true, name = "Mind-Numbing Poison III" }, -- Mind-numbing Poison III
  [10918] = { enchant = 703, duration = 1800, mask = 173555, imbue = true, name = "Wound Poison" }, -- Wound Poison
  [10920] = { enchant = 704, duration = 1800, mask = 173555, imbue = true, name = "Wound Poison II" }, -- Wound Poison II
  [10921] = { enchant = 705, duration = 1800, mask = 173555, imbue = true, name = "Wound Poison III" }, -- Wound Poison III
  [10922] = { enchant = 706, duration = 1800, mask = 173555, imbue = true, name = "Wound Poison IV" }, -- Wound Poison IV
  [12404] = { enchant = 1643, duration = 1800, mask = 33219, name = "Sharpened +8" }, -- Dense Sharpening Stone
  [12643] = { enchant = 1703, duration = 1800, mask = 9264, name = "Weighted +8" }, -- Dense Weightstone
  [18262] = { enchant = 2506, duration = 1800, mask = 42483, name = "Critical +2%" }, -- Elemental Sharpening Stone
  [20744] = { enchant = 2623, duration = 1800, mask = 0, charges = 5, name = "Minor Wizard Oil" }, -- Minor Wizard Oil
  [20745] = { enchant = 2624, duration = 1800, mask = 0, charges = 5, name = "Minor Mana Oil" }, -- Minor Mana Oil
  [20746] = { enchant = 2626, duration = 1800, mask = 0, charges = 5, name = "Lesser Wizard Oil" }, -- Lesser Wizard Oil
  [20747] = { enchant = 2625, duration = 1800, mask = 0, charges = 5, name = "Lesser Mana Oil" }, -- Lesser Mana Oil
  [20748] = { enchant = 2629, duration = 1800, mask = 0, charges = 5, name = "Brilliant Mana Oil" }, -- Brilliant Mana Oil
  [20749] = { enchant = 2628, duration = 1800, mask = 0, charges = 5, name = "Brilliant Wizard Oil" }, -- Brilliant Wizard Oil
  [20750] = { enchant = 2627, duration = 1800, mask = 0, charges = 5, name = "Wizard Oil" }, -- Wizard Oil
  [20844] = { enchant = 2630, duration = 1800, mask = 173555, imbue = true, name = "Deadly Poison V" }, -- Deadly Poison V
  [23122] = { enchant = 2684, duration = 3600, mask = 1097203, name = "+100 Attack Power vs Undead" }, -- Consecrated Sharpening Stone
  [23123] = { enchant = 2685, duration = 3600, mask = 0, name = "+60 Spell Damage vs Undead" }, -- Blessed Wizard Oil
  [211845] = { enchant = 7098, duration = 1800, mask = 42483, name = "Hit +2%" }, -- Blackfathom Sharpening Stone
  [217345] = { enchant = 7254, duration = 1800, mask = 173555, name = "Sebacious Poison" }, -- Sebacious Poison
  [217346] = { enchant = 7255, duration = 1800, mask = 173555, name = "Numbing Poison" }, -- Numbing Poison
  [217347] = { enchant = 7256, duration = 1800, mask = 173555, name = "Atrophic Poison" }, -- Atrophic Poison
  [226374] = { enchant = 7542, duration = 1800, mask = 173555, name = "Occult Poison I" }, -- Occult Poison I
  [228980] = { enchant = 7602, duration = 1800, mask = 0, charges = 5, shield = true, name = "Conductive Shield Coating" }, -- Conductive Shield Coating
  [232611] = { enchant = 7644, duration = 1800, mask = 0, charges = 5, shield = true, name = "Magnificent Trollshine" }, -- Magnificent Trollshine
  [234444] = { enchant = 7651, duration = 1800, mask = 173555, name = "Occult Poison II" }, -- Occult Poison II
  [268880] = { enchant = 263, duration = 600, mask = 1048576, name = "Fishing Lure +25" }, -- "Secret" Bait
  [274947] = { enchant = 8700, duration = 3600, mask = 1024, imbue = true, name = "Lesser Flame" }, -- Scroll of Imbue Lesser Flame
  [275067] = { enchant = 8698, duration = 3600, mask = 32768, imbue = true, name = "Chillknife" }, -- Scroll of Imbue Chillknife
  [277485] = { enchant = 8709, duration = 3600, mask = 1024, imbue = true, name = "Frost" }, -- Scroll of Imbue Frost
  [277486] = { enchant = 8708, duration = 3600, mask = 1024, imbue = true, name = "Striking" }, -- Scroll of Imbue Striking
  [277487] = { enchant = 8706, duration = 3600, mask = 1024, imbue = true, name = "Baleflame" }, -- Scroll of Imbue Baleflame
  [277488] = { enchant = 8710, duration = 3600, mask = 32768, imbue = true, name = "Iceknife" }, -- Scroll of Imbue Iceknife
  [277489] = { enchant = 8707, duration = 3600, mask = 128, imbue = true, name = "Spark" }, -- Scroll of Imbue Spark
  [277494] = { enchant = 8711, duration = 3600, mask = 1024, imbue = true, name = "Accuracy" }, -- Scroll of Imbue Accuracy
  [277495] = { enchant = 8712, duration = 3600, mask = 1024, imbue = true, name = "Quickening" }, -- Scroll of Imbue Quickening
  [277496] = { enchant = 8714, duration = 3600, mask = 1024, imbue = true, name = "Balefrost" }, -- Scroll of Imbue Balefrost
  [277497] = { enchant = 8713, duration = 3600, mask = 1024, imbue = true, name = "Flame" }, -- Scroll of Imbue Flame
  [277498] = { enchant = 8715, duration = 3600, mask = 32768, imbue = true, name = "Manablade" }, -- Scroll of Imbue Manablade
  [277500] = { enchant = 8716, duration = 3600, mask = 1024, imbue = true, name = "Greater Flame" }, -- Scroll of Imbue Greater Flame
  [277501] = { enchant = 8717, duration = 3600, mask = 1024, imbue = true, name = "Greater Frost" }, -- Scroll of Imbue Greater Frost
  [277502] = { enchant = 8718, duration = 3600, mask = 1024, imbue = true, name = "Precision" }, -- Scroll of Imbue Precision
  -- Spellbreak: Forever's data (and Wowhead, 1.60.2 PTR too) give it the use spell of
  -- Imbue Lesser Flame (1295720), so it really puts Lesser Flame on the staff.
  [277503] = { enchant = 8700, duration = 3600, mask = 1024, imbue = true, name = "Lesser Flame" }, -- Scroll of Imbue Spellbreak
  [287978] = { enchant = 40, duration = 1800, mask = 33219, name = "Sharpened +2" }, -- Rough Sharpening Stone
  [287979] = { enchant = 2626, duration = 1800, mask = 0, charges = 5, name = "Lesser Wizard Oil" }, -- Lesser Wizard Oil
  [287980] = { enchant = 2506, duration = 1800, mask = 42483, name = "Critical +2%" }, -- Elemental Sharpening Stone
  [291005] = { enchant = 8773, duration = 300, mask = 1048576, name = "Fishing Lure +" }, -- Camper's Lure
}

-- Every imbue enchant (effect 360) in Forever's client data (build 71427).
Weapons.IMBUE_ENCHANTS = {}
for _, id in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 12, 22, 23, 29, 35, 42, 283, 284, 323, 324, 325, 503, 523, 524,
  525, 603, 623, 624, 625, 626, 627, 643, 683, 703, 704, 705, 706, 1663, 1664, 1665, 1666, 1667, 1668, 1669, 1803,
  1823, 1824, 1825, 2630, 8059, 8060, 8061, 8696, 8698, 8700, 8706, 8707, 8708, 8709, 8710, 8711, 8712, 8713, 8714,
  8715, 8716, 8717, 8718 }) do
  Weapons.IMBUE_ENCHANTS[id] = true
end

function Weapons.Info(itemID) return Weapons.ITEMS[itemID] end

-- The layer of a Snack (an ITEMS entry): "imbue" or "temporary".
function Weapons.LayerOf(info)
  return info and info.imbue and "imbue" or "temporary"
end

-- The enchant of layer on a weapon (a Game.WeaponSlots entry), or nil.
-- layers = { imbue, temporary } when the client lists both; else the one
-- enchant the weapon reports (enchant) is sorted by its ID, and one of
-- unknown ID counts for either layer.
function Weapons.EnchantIn(slot, layer)
  if slot.layers then return slot.layers[layer] end
  local e = slot.enchant
  if not e or e.id == nil then return e end
  local isImbue = Weapons.IMBUE_ENCHANTS[e.id] == true
  if isImbue == (layer == "imbue") then return e end
  return nil
end

-- Whether bit `index` is set in mask.
local function hasBit(mask, index)
  return math.floor(mask / 2 ^ index) % 2 == 1
end

-- Whether the Snack (an ITEMS entry) can go on gear = { classID, subclassID }.
function Weapons.Fits(info, gear)
  if not info or not gear or not gear.classID then return false end
  if info.shield then return gear.classID == ARMOR and gear.subclassID == SHIELD end
  if gear.classID ~= WEAPON or not gear.subclassID then return false end
  if info.mask == 0 then return gear.subclassID ~= FISHING_POLE end
  return hasBit(info.mask, gear.subclassID)
end

-- What the weapons say about Snack itemID. slots = Game.WeaponSlots(): a
-- list in slot order of { slot, gear (nil: empty), enchant = { id, remaining }
-- (nil: none; remaining nil: unknown, e.g. hidden in combat), layers (see
-- EnchantIn) }. Only the enchants of the Snack's layer count.
-- Returns nil for a Snack that is no weapon Snack, else {
--   info, eligible = the slots it fits (main hand first),
--   own = { slot = remaining } for the eligible slots that have its enchant,
--   timer = { remaining, duration } of its enchant, the shortest, or nil,
--   free = the first eligible slot without an enchant of its layer, or nil,
--   missing = an eligible slot has no enchant of its layer,
--   other = every eligible slot has one and none is its own,
--   enchants = { slot = enchant } of the eligible slots }.
function Weapons.State(itemID, slots)
  local info = Weapons.ITEMS[itemID]
  if not info then return nil end
  local state = { info = info, eligible = {}, own = {}, enchants = {}, missing = false, other = false }
  local anyOwn = false
  local layer = Weapons.LayerOf(info)
  for _, s in ipairs(slots or {}) do
    if Weapons.Fits(info, s.gear) then
      state.eligible[#state.eligible + 1] = s.slot
      local e = Weapons.EnchantIn(s, layer)
      state.enchants[s.slot] = e
      if not e then
        state.missing = true
        state.free = state.free or s.slot
      elseif e.id == info.enchant then
        anyOwn = true
        state.own[s.slot] = e.remaining
        if e.remaining and (not state.timer or e.remaining < state.timer.remaining) then
          state.timer = { remaining = e.remaining, duration = math.max(info.duration, e.remaining) }
        end
      end
    end
  end
  state.other = #state.eligible > 0 and not state.missing and not anyOwn
  return state
end

-- What a click on the Snack does: { kind = "apply", slot } (straight on that
-- slot), { kind = "ask", slots } (every eligible slot has an enchant: ask
-- first, when ask is on) or { kind = "none" } (no weapon it fits). Without
-- asking, the enchant that runs out first is replaced (main hand on a tie):
-- that plan has replaces = true, the only one whose click may say yes to the
-- game's "Do you want to replace ...?" by itself.
function Weapons.Plan(state, ask)
  if not state or #state.eligible == 0 then return { kind = "none" } end
  if state.free then return { kind = "apply", slot = state.free } end
  if ask then return { kind = "ask", slots = state.eligible } end
  local best, bestLeft
  for _, slot in ipairs(state.eligible) do
    local e = state.enchants[slot]
    local left = e and e.remaining or math.huge
    if not best or left < bestLeft then best, bestLeft = slot, left end
  end
  return { kind = "apply", slot = best, replaces = true }
end

-- The plan as one key, to tell when a button's action must change.
function Weapons.PlanKey(plan)
  return plan.kind .. ":" .. tostring(plan.slot or "") .. (plan.replaces and ":replace" or "")
end

-- Whether name is the enchant name of one of ITEMS (to tell an unknown
-- enchant's tooltip line from ours).
function Weapons.IsOurName(name)
  for _, info in pairs(Weapons.ITEMS) do
    if info.name == name then return true end
  end
  return false
end

-- The name of the enchant on a slot for the replace popup: ours from ITEMS,
-- else the name the game gives (fallback), else "an enchant".
function Weapons.EnchantName(enchantID, fallback)
  for _, info in pairs(Weapons.ITEMS) do
    if info.enchant == enchantID then return info.name end
  end
  return fallback or "an enchant"
end
