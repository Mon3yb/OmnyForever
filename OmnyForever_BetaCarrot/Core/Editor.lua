-- BetaCarrot: what the Conditions editor and the zone picker show (pure Lua,
-- no WoW API). The changes themselves go through Settings.
--
-- Editor.Hint(definition | nil) -> text, never
--   The generated line under a Situation's heading ("Active when mounted and
--   in Durotar, The Barrens, Thousand Needles +6."). `never` is true when the
--   Situation can never be active (no Conditions, or a Condition without values).
-- Editor.EntryLabel(entry) / EntryTag(entry) / EntryDetail(entry)
--   A Place entry on a chip: its text, the NAME / ID / HERE tag (nil for a
--   Zone List entry) and the tooltip lines.
-- Editor.PickerRows(values, search, collapsed) -> the zone picker's rows (below)
-- Editor.AddedMessage(text | nil, entry, added) -> the picker's one-line message
-- Editor.DeleteQuestion(definition, gearCount) -> the Delete popup's question and detail line
-- Editor.PresetButtonLabel(deletedCount) -> "+ Preset (n)" / "+ Preset"
local _, ns = ...

local Editor = {}
ns.Editor = Editor

-- More Places than this are cut to the first three and "+n".
local PLACES_SHOWN = 4

-- How a value reads in the hint.
local VALUE_PHRASE = {
  Primary = "your Primary talents", Secondary = "your Secondary talents",
  Solo = "solo", Party = "in a party",
  OpenWorld = "the open world", Dungeon = "a dungeon", Raid = "a raid", Battleground = "a battleground",
  Mining = "ore veins", Herbalism = "herbs", Skinning = "skinnable corpses",
}

local places = ns.Places or OmnyForever.Places
for _, name in ipairs({ "EntryLabel", "EntryTag", "EntryDetail", "PickerRows", "AddedMessage" }) do
  Editor[name] = places[name]
end

local function placeList(values)
  local labels = {}
  for _, entry in ipairs(values) do labels[#labels + 1] = Editor.EntryLabel(entry) end
  if #labels > PLACES_SHOWN then
    return table.concat(labels, ", ", 1, PLACES_SHOWN - 1) .. " +" .. (#labels - PLACES_SHOWN + 1)
  end
  return table.concat(labels, ", ")
end

local function valueList(values)
  local phrases = {}
  for _, value in ipairs(values) do phrases[#phrases + 1] = VALUE_PHRASE[value] or tostring(value) end
  return table.concat(phrases, " or ")
end

local function nt(c) return c.negated and "not " or "" end

local function groupList(values)
  local phrases = {}
  for i, value in ipairs(values) do phrases[i] = value == "Raid" and "in a raid group" or VALUE_PHRASE[value] end
  return table.concat(phrases, " or ")
end

local PHRASE = {
  Talents = function(c) return nt(c) .. "using " .. valueList(c.values) end,
  Group = function(c) return nt(c) .. groupList(c.values) end,
  Resting = function(c) return nt(c) .. "resting" end,
  Mounted = function(c) return nt(c) .. "mounted" end,
  InstanceType = function(c) return nt(c) .. "in " .. valueList(c.values) end,
  Place = function(c) return nt(c) .. "in " .. placeList(c.values) end,
  FishingPole = function(c) return nt(c) .. "holding a fishing pole" end,
  Gathering = function(c) return nt(c) .. "hovering " .. valueList(c.values) end,
}

local function joinNames(names)
  if #names == 1 then return names[1] end
  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

function Editor.Hint(definition)
  local parts, empty = {}, {}
  for _, block in ipairs(ns.Conditions.BLOCKS) do
    local condition = definition and definition.conditions[block]
    if condition then
      if ns.Conditions.HAS_VALUES[block] and #(condition.values or {}) == 0 then
        empty[#empty + 1] = ns.Conditions.BLOCK[block].name
      else
        parts[#parts + 1] = PHRASE[block](condition)
      end
    end
  end
  if #empty == 1 then return "Never active until " .. empty[1] .. " has a value.", true end
  if #empty > 1 then return "Never active until " .. joinNames(empty) .. " have values.", true end
  if #parts == 0 then return "No Conditions yet: never active.", true end
  return "Active when " .. table.concat(parts, " and ") .. ".", false
end

-- Editor.DeleteQuestion(definition, gearCount) -> question, detail
-- The Delete popup's text: the Situation by name, how many items of its
-- Assignment are forgotten, and whether a Preset can come back.
function Editor.DeleteQuestion(definition, gearCount)
  local gear = gearCount > 0
    and ("Its gear (" .. gearCount .. (gearCount == 1 and " item" or " items") .. ") is forgotten. ") or ""
  local back = definition.preset and "You can add the Preset again with + Preset (with empty gear)."
    or "This cannot be undone."
  return "Delete " .. definition.name .. "?", gear .. back
end

-- Editor.PresetButtonLabel(deletedCount) -> "+ Preset (n)", or "+ Preset" when no Preset is deleted.
function Editor.PresetButtonLabel(deletedCount)
  return deletedCount > 0 and ("+ Preset (" .. deletedCount .. ")") or "+ Preset"
end
