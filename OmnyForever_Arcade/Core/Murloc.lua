-- Arcade: a player's murloc: a colour and five parts, dressed up in the profile and shown wherever the player is. Pure:
-- what there is, what a look is as text, and what somebody wears who has not chosen yet. The pictures: UI/MurlocPic.lua.
--
-- A look is { color, hat, eyes, chin, coat, extra }, the ids below. As text for others it is six letters, one for each in that
-- order: the place in its list ("a" the first), so add new ones at the end only. A letter this version does not know shows
-- the first of its list.
--   Murloc.Text(look), Murloc.Read(text)   the six letters, and the look out of them (nil: it is none)
--   Murloc.For(name)                       the look of somebody who has never chosen one: always the same for a name
--   Murloc.Part(slot, id)                  { id, name, feat (it comes with that one: Level.FEATS), slot }
local _, ns = ...

local Murloc = {}
ns.Murloc = Murloc

Murloc.SLOTS = { { id = "hat", name = "Head" }, { id = "eyes", name = "Eyes" }, { id = "chin", name = "Mouth" }, { id = "coat", name = "Clothes" }, { id = "extra", name = "Extra" } }
local ORDER = { "color", "hat", "eyes", "chin", "coat", "extra" }

local function rgb(hex) return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 } end

-- Also the colours of the players at a table (UI/Places.lua).
Murloc.COLORS = {
  { id = "mint", name = "Mint", rgb = rgb("78dfa9") }, { id = "violet", name = "Violet", rgb = rgb("b98cf5") }, { id = "amber", name = "Amber", rgb = rgb("f2b249") },
  { id = "blue", name = "Blue", rgb = rgb("6cb2f6") }, { id = "red", name = "Red", rgb = rgb("f17373") }, { id = "pink", name = "Pink", rgb = rgb("f79ad3") },
  { id = "lime", name = "Lime", rgb = rgb("d8e06a") }, { id = "sand", name = "Sand", rgb = rgb("d0a27c") }, { id = "sea", name = "Sea", rgb = rgb("5fd4dc") },
  { id = "ghost", name = "Ghost", rgb = rgb("dfe5f2") },
}

-- { id, name, the feat it comes with }.
Murloc.PARTS = {
  hat = {
    { "none", "Bare fins" }, { "straw", "Straw hat" }, { "wizard", "Wizard hat" }, { "pirate", "Pirate hat" }, { "wreath", "Flower wreath" }, { "horns", "Horned helmet" },
    { "mohawk", "Mohawk" }, { "crown", "Crown", "king" }, { "goggles", "Goggles" }, { "top", "Top hat" }, { "hood", "Ranger hood" }, { "toque", "Chef's hat" },
    { "wax", "Candle helm" }, { "cap", "Toadstool" }, { "hen", "Broody hen", "farmer" }, { "cat", "Cat ears", "cat" }, { "ooze", "Pocket ooze" },
    { "crab", "King crab", "allround" }, { "imp", "Imp horns", "tamer" },
  },
  eyes = {
    { "plain", "Plain" }, { "patch", "Eye patch" }, { "monocle", "Monocle" }, { "scar", "Scar" }, { "smitten", "Heart eyes" }, { "lucky", "Starstruck", "par" },
    { "hex", "Hexed", "five" }, { "specs", "Reading specs" }, { "tide", "Tide paint" },
  },
  chin = {
    { "none", "Nothing" }, { "stalk", "Stalk of grass" }, { "white", "Wise beard" }, { "bush", "Bushy beard" }, { "walrus", "Walrus tusks" }, { "curl", "Handlebar" },
    { "slurp", "Tongue out" }, { "gold", "Gold fangs" }, { "bones", "Fish bones" }, { "gum", "Bubblegum", "sport" },
  },
  coat = {
    { "none", "Nothing" }, { "vest", "Angler's vest" }, { "robe", "Blue robe" }, { "captain", "Captain's coat" }, { "garden", "Garden shirt" }, { "fur", "Fur" },
    { "leather", "Leather and studs" }, { "ermine", "Ermine" }, { "apron", "Smith's apron" }, { "tails", "Tailcoat" }, { "cloak", "Ranger's cloak" },
    { "chef", "Kitchen whites" }, { "sailor", "Sailor suit" }, { "lava", "Molten plate", "lava" }, { "pearls", "Pearls" }, { "web", "Web shawl", "legs" }, { "stripes", "Deck stripes" },
  },
  extra = {
    { "none", "Nothing" }, { "rod", "Fishing rod" }, { "hook", "Hook" }, { "bow", "Bow" }, { "potion", "Mana flask" }, { "spoon", "Soup spoon" }, { "key", "Vault key", "hands" },
    { "fuse", "Short fuse", "fuse" }, { "flag", "White flag", "sheep" }, { "ale", "Foamy mug" }, { "fork", "Trident" },
  },
}

-- Whole ones: { name, look }.
Murloc.COSTUMES = {}
for _, c in ipairs({
  { "Sous-chef", "blue", "toque", "plain", "curl", "chef", "spoon" }, { "Delver", "amber", "wax", "specs", "walrus", "apron", "ale" },
  { "Card shark", "pink", "top", "monocle", "gold", "tails", "key" }, { "Hothead", "sea", "mohawk", "scar", "slurp", "lava", "potion" },
  { "Mouser", "sand", "cat", "smitten", "bones", "pearls", "none" }, { "Captain", "red", "pirate", "patch", "gold", "captain", "hook" },
  { "Angler", "mint", "straw", "plain", "stalk", "vest", "rod" }, { "Castaway", "violet", "none", "tide", "bush", "none", "flag" },
  { "Deckhand", "lime", "goggles", "plain", "gum", "sailor", "ale" }, { "Reef guard", "blue", "crab", "tide", "walrus", "sailor", "fork" },
  { "Forager", "mint", "cap", "specs", "slurp", "garden", "potion" }, { "Alchemist", "violet", "ooze", "hex", "gold", "robe", "fuse" },
  { "Scout", "ghost", "hood", "scar", "stalk", "cloak", "bow" }, { "Farmer", "sea", "hen", "plain", "curl", "stripes", "none" },
  { "Florist", "pink", "wreath", "smitten", "none", "garden", "spoon" }, { "Archmage", "amber", "wizard", "lucky", "white", "robe", "potion" },
  { "Binder", "lime", "imp", "tide", "walrus", "web", "fork" }, { "Royalty", "violet", "crown", "plain", "gold", "ermine", "ale" },
  { "Berserker", "red", "horns", "scar", "none", "fur", "ale" }, { "Rogue", "blue", "goggles", "patch", "none", "leather", "bow" },
}) do
  local look = {}
  for i, field in ipairs(ORDER) do look[field] = c[i + 1] end
  Murloc.COSTUMES[#Murloc.COSTUMES + 1] = { name = c[1], look = look }
end

-- By field: the list, and the place of every id in it.
local LISTS, PLACE = { color = Murloc.COLORS }, {}
for slot, list in pairs(Murloc.PARTS) do
  LISTS[slot] = list
  for i, p in ipairs(list) do list[i] = { id = p[1], name = p[2], feat = p[3], slot = slot } end
end
for field, list in pairs(LISTS) do
  PLACE[field] = {}
  for i, x in ipairs(list) do PLACE[field][x.id] = i end
end

local LETTERS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

function Murloc.Part(slot, id) return Murloc.PARTS[slot][PLACE[slot][id] or 1] end
function Murloc.Color(id) return Murloc.COLORS[PLACE.color[id] or 1] end
function Murloc.Has(field, id) return PLACE[field] ~= nil and PLACE[field][id] ~= nil end

function Murloc.Text(look)
  local out = {}
  for i, field in ipairs(ORDER) do
    local at = PLACE[field][look[field]] or 1
    out[i] = LETTERS:sub(at, at)
  end
  return table.concat(out)
end

function Murloc.Read(text)
  if type(text) ~= "string" or not text:match("^%a%a%a%a%a%a$") then return nil end
  local look = {}
  for i, field in ipairs(ORDER) do look[field] = (LISTS[field][LETTERS:find(text:sub(i, i), 1, true)] or LISTS[field][1]).id end
  return look
end

function Murloc.Same(a, b)
  for _, field in ipairs(ORDER) do if a[field] ~= b[field] then return false end end
  return true
end

-- A copy, with one thing changed (field nil: none).
function Murloc.With(look, field, id)
  local new = {}
  for _, f in ipairs(ORDER) do new[f] = look[f] end
  if field then new[field] = id end
  return new
end

-- Nobody has earned anything here, so what comes with a feat is left out.
local OPEN = {}
for _, c in ipairs(Murloc.COSTUMES) do
  local open = true
  for _, slot in ipairs(Murloc.SLOTS) do open = open and not Murloc.Part(slot.id, c.look[slot.id]).feat end
  if open then OPEN[#OPEN + 1] = c.look end
end
function Murloc.For(name)
  local h = 7
  for i = 1, #name do h = (h * 31 + name:lower():byte(i)) % 1000003 end
  return Murloc.With(OPEN[h % #OPEN + 1], "color", Murloc.COLORS[math.floor(h / 97) % #Murloc.COLORS + 1].id)
end
