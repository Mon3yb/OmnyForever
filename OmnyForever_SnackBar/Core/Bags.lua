-- SnackBar: the Snacks of Bag Mode (pure): every consumable in the bags, in a
-- fixed order by kind, so the icons keep their places as things are looted.
-- The class Consumable alone does not say it: it also holds enchants, armor
-- kits, scopes, writs and care packages, while oils, Juju and Dark Runes are
-- filed elsewhere.
local _, ns = ...

local Bags = {}
ns.Bags = Bags

local CONSUMABLE = 0 -- the item class
-- The kinds in their order on the Bar, with the subclass of Consumable each
-- holds (label: for the tab, where it is not the key).
Bags.KINDS = {
  { key = "Flasks", subclass = 3 },
  { key = "Elixirs", subclass = 2 },
  { key = "Food", subclass = 5, label = "Food, drink" },
  { key = "Potions", subclass = 1 },
  { key = "Scrolls", subclass = 4 },
  { key = "Weapon", label = "For weapons" },
  { key = "Bandages", subclass = 7 },
  { key = "Explosives", subclass = 0 },
  { key = "Other" },
}
local RANK, OF_SUBCLASS = {}, {}
for i, kind in ipairs(Bags.KINDS) do
  RANK[kind.key] = i
  if kind.subclass then OF_SUBCLASS[kind.subclass] = kind.key end
end

-- Consumables the client files under another item class (Quest, Trade
-- Goods, Miscellaneous armor): next to the weapon Snacks and the Common Snacks.
local ELSEWHERE = {}
for _, id in ipairs({
  737, -- Holy Spring Water
  5514, -- Mana Agate
  11562, 11563, 11564, 11565, 11567, -- Crystal Restore, Force, Ward, Yield, Spire
  12458, 12459, -- Juju Guile, Juju Escape
  17405, -- Green Garden Tea
  18258, -- Gordok Ogre Suit
  20620, -- Holy Mightstone
  275893, -- Searing Gourd
}) do ELSEWHERE[id] = true end

-- Filed under Consumable with a use, but not used up by it as a Snack is
-- (Forever's client data, build 1.60.1.71427; the leftovers of other game
-- versions in it are not listed).
local ENHANCEMENT = 6 -- the subclass of enchants and armor kits: they stay on the gear
local NO_SNACK = {}
for _, id in ipairs({
  -- Scopes and a weapon enchant: they stay on the weapon.
  4405, 4406, 4407, 5421, 10546, 10548, 18283, 279272,
  -- Tools, banners and quest items that stay after their use.
  5507, 7388, 7970, 10663, 12886, 13156, 15846, 17716, 18606, 18607, 18660, 19045, 19046, 21711, 279276, 279277, 286405,
  -- Pets and sets of looks to learn.
  11825, 11826, 244231, 271731, 271744, 271755, 271765, 279182, 287647,
  -- Sealed writs: opened, not used.
  248206, 262887, 262888, 262889, 262890,
}) do NO_SNACK[id] = true end

-- itemID -> the name of its group of Common Snacks (each one a kind above).
local COMMON = {}
for _, group in ipairs(ns.Common.GROUPS) do
  for _, id in ipairs(group.ids) do COMMON[id] = group.name end
end

-- The kind (a KINDS key) of an item in the bags as a Snack, or nil when it is
-- none. item = { itemID, classID, subclassID, usable (it has a use) }.
function Bags.Kind(item)
  local id = item.itemID
  if ns.Weapons.Info(id) then return "Weapon" end
  if COMMON[id] then return COMMON[id] end
  if ELSEWHERE[id] then return "Other" end
  if item.classID ~= CONSUMABLE or item.subclassID == ENHANCEMENT or not item.usable or NO_SNACK[id] then return nil end
  return OF_SUBCLASS[item.subclassID] or "Other"
end

-- The KINDS entry of any Snack and its place in their order: one a player
-- picked need not be a consumable in the bags (else "Other").
function Bags.KindOf(itemID, classID, subclassID)
  local rank = RANK[Bags.Kind({ itemID = itemID, classID = classID, subclassID = subclassID, usable = true }) or "Other"]
  return Bags.KINDS[rank], rank
end

-- The Snacks among items (a list of Bags.Kind's items): their item IDs, each
-- once, by kind and within a kind by item ID; and { [itemID] = its KINDS
-- entry }. There is no limit: the bags are it.
function Bags.List(items)
  local ids, rank, kinds = {}, {}, {}
  for _, item in ipairs(items) do
    local kind = not rank[item.itemID] and Bags.Kind(item)
    if kind then
      ids[#ids + 1] = item.itemID
      rank[item.itemID] = RANK[kind] or RANK.Other
      kinds[item.itemID] = Bags.KINDS[rank[item.itemID]]
    end
  end
  table.sort(ids, function(a, b)
    if rank[a] ~= rank[b] then return rank[a] < rank[b] end
    return a < b
  end)
  return ids, kinds
end

-- The charges a tooltip line says ("3 Charges"), or nil. format = the client's
-- ITEM_SPELL_CHARGES ("%d |4Charge:Charges;", in its language): the line may
-- hold the plural still unresolved or already as one of its forms.
function Bags.Charges(text, format)
  if type(text) ~= "string" or type(format) ~= "string" then return nil end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local function match(fmt)
    local before, after = fmt:match("^(.-)%%d(.*)$")
    if not before then return nil end
    local function literal(s) return (s:gsub("%p", "%%%0")) end
    return tonumber(text:match("^" .. literal(before) .. "(%d+)" .. literal(after) .. "$"))
  end
  local n = match(format)
  if n then return n end
  local head, forms, tail = format:match("^(.-)|4(.-);(.*)$")
  if not head then return nil end
  for form in forms:gmatch("[^:]+") do
    n = match(head .. form .. tail)
    if n then return n end
  end
  return nil
end

-- Which of an item's places in the bags to use up first: the one with the
-- fewest charges; for an item without charges the smallest stack. places = a
-- list, in bag order, of { count, charges (nil: the client says none) }. Nil
-- when it makes no difference (one place, or all alike).
function Bags.Fewest(places)
  local charged = false
  for _, p in ipairs(places) do charged = charged or p.charges ~= nil end
  local function uses(p)
    if charged then return p.charges or math.huge end
    return p.count or math.huge
  end
  local best, differ
  for _, p in ipairs(places) do
    if best and uses(p) ~= uses(best) then differ = true end
    if not best or uses(p) < uses(best) then best = p end
  end
  return differ and best or nil
end
