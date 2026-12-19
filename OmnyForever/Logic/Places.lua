-- Shared Place matching, Classic zone catalogue and picker rows.
local _, core = ...
local Places = {}
core.Places = Places

local function inInstance(world)
  return world.instanceType ~= nil and world.instanceType ~= "none"
end

-- Case-insensitive comparison key; also folds the German umlauts, which
-- string.lower leaves alone.
local UPPER_UMLAUT = { ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü" }
function Places.Fold(text)
  return (text:lower():gsub("\195[\132\150\156]", UPPER_UMLAUT))
end
local fold = Places.Fold

local function sameName(a, b)
  return a ~= nil and b ~= nil and fold(a) == fold(b)
end

local function anyName(names, text)
  for _, name in ipairs(names or {}) do
    if sameName(name, text) then return true end
  end
  return false
end

local function placeMatches(entry, world)
  local inside = inInstance(world)
  local kind = entry.kind
  if kind == "current" then
    kind = entry.instanceID and "instance" or "zone"
    entry = { mapID = entry.mapID, instanceID = entry.instanceID, names = { entry.name } }
  end
  if kind == "zone" then
    return not inside and ((entry.mapID ~= nil and entry.mapID == world.mapID) or anyName(entry.names, world.zoneText))
  elseif kind == "instance" then
    return inside
      and ((entry.instanceID ~= nil and entry.instanceID == world.instanceID) or anyName(entry.names, world.zoneText))
  elseif kind == "id" then
    if inside then return entry.id == world.instanceID end
    return entry.id == world.mapID
  elseif kind == "name" then
    if inside then return sameName(entry.text, world.zoneText) end
    return sameName(entry.text, world.zoneText) or sameName(entry.text, world.subZoneText)
  end
  return false
end

function Places.SameValue(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  if a.kind ~= b.kind then return false end
  if a.kind == "name" then return sameName(a.text, b.text) end
  return a.mapID == b.mapID and a.instanceID == b.instanceID and a.id == b.id
end

function Places.EntryFromText(text, places)
  text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  local number = text:match("^%d+$") and tonumber(text)
  for _, place in ipairs(places or {}) do
    if number then
      if place.mapID == number or place.instanceID == number then return place end
    elseif anyName(place.names, text) then
      return place
    end
  end
  if number then return { kind = "id", id = number } end
  return { kind = "name", text = text }
end

-- A zone / instance entry whose ID is the one the game reports (Place rule:
-- zones outside, instances inside).
local function sameID(place, world)
  if inInstance(world) then
    return place.kind == "instance" and place.instanceID ~= nil and place.instanceID == world.instanceID
  end
  return place.kind == "zone" and place.mapID ~= nil and place.mapID == world.mapID
end

function Places.EntryFromWorld(world, places)
  -- IDs first: an entry matching only by name must not win over a later one
  -- whose ID matches.
  for _, place in ipairs(places or {}) do
    if sameID(place, world) then return place end
  end
  for _, place in ipairs(places or {}) do
    if placeMatches(place, world) then return place end
  end
  return {
    kind = "current", mapID = world.mapID, name = world.zoneText,
    instanceID = inInstance(world) and world.instanceID or nil,
  }
end

Places.Matches, Places.InInstance = placeMatches, inInstance

-- Omny Forever: the Zone List (pure Lua data, no WoW API).
--
-- Every Classic Era zone (Eastern Kingdoms, Kalimdor, the capitals included),
-- dungeon, raid and battleground as a Place entry (see Conditions):
--   { kind = "zone", mapID, names }          uiMapID, Classic Era numbering (14xx)
--   { kind = "instance", instanceID, names } instance ID (8th return of GetInstanceInfo())
-- names = { enUS, deDE, other spellings... }; the names are the fallback when
-- the game reports no ID, and what a typed name and the search match.
-- No two entries share an ID (map IDs and instance IDs together) or a name.
--
-- ZoneList.GROUPS   { { key, name }, ... } in picker order
-- ZoneList.ENTRIES  every entry, by group, then by enUS name
-- ZoneList.Get(kind, id) -> the entry | nil
-- ZoneList.GroupOf(entry) -> group key | nil (by kind and ID, so a saved copy works too)
--
-- IDs are Classic Era's and unverified on Forever. Entries marked UNSURE below
-- have a name (or ID) we are not sure of; see docs/SPEC.md.


local ZoneList = {}
Places.ZoneList = ZoneList

ZoneList.GROUPS = {
  { key = "EasternKingdoms", name = "Eastern Kingdoms" },
  { key = "Kalimdor", name = "Kalimdor" },
  { key = "Dungeons", name = "Dungeons" },
  { key = "Raids", name = "Raids" },
  { key = "Battlegrounds", name = "Battlegrounds" },
}

-- { group, kind, ID, enUS, deDE, other spellings... }
local DATA = {
  { "EasternKingdoms", "zone", 1416, "Alterac Mountains", "Alteracgebirge" },
  { "EasternKingdoms", "zone", 1417, "Arathi Highlands", "Arathihochland" },
  { "EasternKingdoms", "zone", 1418, "Badlands", "Ödland" },
  { "EasternKingdoms", "zone", 1419, "Blasted Lands", "Verwüstete Lande" },
  { "EasternKingdoms", "zone", 1428, "Burning Steppes", "Brennende Steppe" },
  { "EasternKingdoms", "zone", 1430, "Deadwind Pass", "Gebirgspass der Totenwinde" },
  { "EasternKingdoms", "zone", 1426, "Dun Morogh", "Dun Morogh" },
  { "EasternKingdoms", "zone", 1431, "Duskwood", "Dämmerwald" },
  { "EasternKingdoms", "zone", 1423, "Eastern Plaguelands", "Östliche Pestländer" },
  { "EasternKingdoms", "zone", 1429, "Elwynn Forest", "Wald von Elwynn" },
  { "EasternKingdoms", "zone", 1424, "Hillsbrad Foothills", "Vorgebirge des Hügellands" },
  { "EasternKingdoms", "zone", 1455, "Ironforge", "Eisenschmiede" },
  { "EasternKingdoms", "zone", 1432, "Loch Modan", "Loch Modan" },
  { "EasternKingdoms", "zone", 1433, "Redridge Mountains", "Rotkammgebirge" },
  { "EasternKingdoms", "zone", 1427, "Searing Gorge", "Sengende Schlucht" },
  { "EasternKingdoms", "zone", 1421, "Silverpine Forest", "Silberwald" },
  { "EasternKingdoms", "zone", 1453, "Stormwind City", "Sturmwind" },
  { "EasternKingdoms", "zone", 1434, "Stranglethorn Vale", "Schlingendorntal" },
  { "EasternKingdoms", "zone", 1435, "Swamp of Sorrows", "Sümpfe des Elends" },
  -- UNSURE: deDE with or without the article.
  { "EasternKingdoms", "zone", 1425, "The Hinterlands", "Das Hinterland", "Hinterland" },
  { "EasternKingdoms", "zone", 1420, "Tirisfal Glades", "Tirisfal" },
  { "EasternKingdoms", "zone", 1458, "Undercity", "Unterstadt" },
  { "EasternKingdoms", "zone", 1422, "Western Plaguelands", "Westliche Pestländer" },
  { "EasternKingdoms", "zone", 1436, "Westfall", "Westfall" },
  { "EasternKingdoms", "zone", 1437, "Wetlands", "Sumpfland" },

  { "Kalimdor", "zone", 1440, "Ashenvale", "Eschental" },
  { "Kalimdor", "zone", 1447, "Azshara", "Azshara" },
  { "Kalimdor", "zone", 1439, "Darkshore", "Dunkelküste" },
  { "Kalimdor", "zone", 1457, "Darnassus", "Darnassus" },
  { "Kalimdor", "zone", 1443, "Desolace", "Desolace" },
  { "Kalimdor", "zone", 1411, "Durotar", "Durotar" },
  { "Kalimdor", "zone", 1445, "Dustwallow Marsh", "Düstermarschen" },
  { "Kalimdor", "zone", 1448, "Felwood", "Teufelswald" },
  { "Kalimdor", "zone", 1444, "Feralas", "Feralas" },
  { "Kalimdor", "zone", 1450, "Moonglade", "Mondlichtung" },
  { "Kalimdor", "zone", 1412, "Mulgore", "Mulgore" },
  { "Kalimdor", "zone", 1454, "Orgrimmar", "Orgrimmar" },
  { "Kalimdor", "zone", 1451, "Silithus", "Silithus" },
  { "Kalimdor", "zone", 1442, "Stonetalon Mountains", "Steinkrallengebirge" },
  { "Kalimdor", "zone", 1446, "Tanaris", "Tanaris" },
  { "Kalimdor", "zone", 1438, "Teldrassil", "Teldrassil" },
  -- "Das Brachland" is the spelling of BetaCarrot's Desert list since 1.3.0.
  { "Kalimdor", "zone", 1413, "The Barrens", "Brachland", "Das Brachland" },
  { "Kalimdor", "zone", 1441, "Thousand Needles", "Tausend Nadeln" },
  { "Kalimdor", "zone", 1456, "Thunder Bluff", "Donnerfels" },
  { "Kalimdor", "zone", 1449, "Un'Goro Crater", "Krater von Un'Goro" },
  { "Kalimdor", "zone", 1452, "Winterspring", "Winterquell" },

  { "Dungeons", "instance", 48, "Blackfathom Deeps", "Tiefschwarze Grotte" },
  { "Dungeons", "instance", 230, "Blackrock Depths", "Schwarzfelstiefen" },
  -- Lower and Upper Blackrock Spire share the instance ID.
  { "Dungeons", "instance", 229, "Blackrock Spire", "Schwarzfelsspitze" },
  { "Dungeons", "instance", 429, "Dire Maul", "Düsterbruch" },
  { "Dungeons", "instance", 90, "Gnomeregan", "Gnomeregan" },
  { "Dungeons", "instance", 349, "Maraudon", "Maraudon" },
  -- UNSURE: deDE with or without the article.
  { "Dungeons", "instance", 389, "Ragefire Chasm", "Flammenschlund", "Der Flammenschlund" },
  { "Dungeons", "instance", 129, "Razorfen Downs", "Hügel der Klingenhauer" },
  { "Dungeons", "instance", 47, "Razorfen Kraul", "Kral der Klingenhauer" },
  -- UNSURE: deDE "Das Scharlachrote Kloster" or "Scharlachrotes Kloster".
  { "Dungeons", "instance", 189, "Scarlet Monastery", "Das Scharlachrote Kloster", "Scharlachrotes Kloster" },
  { "Dungeons", "instance", 289, "Scholomance", "Scholomance" },
  { "Dungeons", "instance", 33, "Shadowfang Keep", "Burg Schattenfang" },
  { "Dungeons", "instance", 329, "Stratholme", "Stratholme" },
  -- UNSURE: the zone text inside may be "The Temple of Atal'Hakkar" (deDE "Der
  -- Tempel von Atal'Hakkar") rather than the dungeon's name.
  { "Dungeons", "instance", 109, "Sunken Temple", "Der Tempel von Atal'Hakkar", "The Temple of Atal'Hakkar",
    "Versunkener Tempel" },
  { "Dungeons", "instance", 36, "The Deadmines", "Die Todesminen" },
  { "Dungeons", "instance", 34, "The Stockade", "Das Verlies", "Stormwind Stockade" },
  { "Dungeons", "instance", 70, "Uldaman", "Uldaman" },
  { "Dungeons", "instance", 43, "Wailing Caverns", "Die Höhlen des Wehklagens" },
  { "Dungeons", "instance", 209, "Zul'Farrak", "Zul'Farrak" },

  { "Raids", "instance", 469, "Blackwing Lair", "Pechschwingenhort" },
  { "Raids", "instance", 409, "Molten Core", "Geschmolzener Kern" },
  { "Raids", "instance", 533, "Naxxramas", "Naxxramas" },
  { "Raids", "instance", 249, "Onyxia's Lair", "Onyxias Hort" },
  { "Raids", "instance", 509, "Ruins of Ahn'Qiraj", "Ruinen von Ahn'Qiraj" },
  -- UNSURE: the zone text inside may be "Ahn'Qiraj Temple" / "Ahn'Qiraj".
  { "Raids", "instance", 531, "Temple of Ahn'Qiraj", "Tempel von Ahn'Qiraj", "Ahn'Qiraj Temple" },
  { "Raids", "instance", 309, "Zul'Gurub", "Zul'Gurub" },

  { "Battlegrounds", "instance", 30, "Alterac Valley", "Alteractal" },
  { "Battlegrounds", "instance", 529, "Arathi Basin", "Arathibecken" },
  { "Battlegrounds", "instance", 489, "Warsong Gulch", "Kriegshymnenschlucht" },
}

ZoneList.ENTRIES = {}
local byKey, groupByKey = {}, {}

local function keyOf(kind, id) return kind .. ":" .. tostring(id) end

for _, row in ipairs(DATA) do
  local group, kind, id = row[1], row[2], row[3]
  local entry = { kind = kind, names = { select(4, unpack(row)) } }
  if kind == "zone" then entry.mapID = id else entry.instanceID = id end
  ZoneList.ENTRIES[#ZoneList.ENTRIES + 1] = entry
  byKey[keyOf(kind, id)] = entry
  groupByKey[keyOf(kind, id)] = group
end

function ZoneList.Get(kind, id)
  return byKey[keyOf(kind, id)]
end

function ZoneList.GroupOf(entry)
  if type(entry) ~= "table" then return nil end
  return groupByKey[keyOf(entry.kind, entry.mapID or entry.instanceID)]
end

local function matches(entry, query)
  if tostring(entry.mapID or entry.instanceID):find(query, 1, true) then return true end
  for _, name in ipairs(entry.names) do
    if Places.Fold(name):find(query, 1, true) then return true end
  end
  return false
end

-- ZoneList.Search(text) -> { { key, name, entries }, ... }: the groups with
-- an entry whose ID or a name (enUS, deDE, any case) contains `text`, in
-- picker order; a blank text gives every entry.
function ZoneList.Search(text)
  local trimmed = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local query = Places.Fold(trimmed)
  local result = {}
  for _, group in ipairs(ZoneList.GROUPS) do
    local hits = {}
    for _, entry in ipairs(ZoneList.ENTRIES) do
      if ZoneList.GroupOf(entry) == group.key and (query == "" or matches(entry, query)) then
        hits[#hits + 1] = entry
      end
    end
    if #hits > 0 then result[#result + 1] = { key = group.key, name = group.name, entries = hits } end
  end
  return result
end

-- ZoneList.Describe(world) -> one line for /carrot debug: the list entry where
-- the player stands and whether its ID matches what the game reports (the IDs
-- are unverified on Forever) or only its name.
function ZoneList.Describe(world)
  local entry = Places.EntryFromWorld(world, ZoneList.ENTRIES)
  if entry.kind == "current" then return "Zone List: not listed" end
  local label, listed, reported = "map ID", entry.mapID, world.mapID
  if entry.kind == "instance" then label, listed, reported = "instance ID", entry.instanceID, world.instanceID end
  if listed == reported then
    return string.format("Zone List: %s, %s %d matches", entry.names[1], label, listed)
  end
  return string.format("Zone List: %s by name only (list %s %d, game %s)", entry.names[1], label, listed,
    tostring(reported))
end

-- A Place entry's text on a chip and in the hint: a list or current entry by
-- its (enUS) name, a typed name in quotes, a typed number as it is.
function Places.EntryLabel(entry)
  if entry.kind == "name" then return '"' .. entry.text .. '"' end
  if entry.kind == "id" then return tostring(entry.id) end
  if entry.kind == "current" then return entry.name or ("map ID " .. tostring(entry.mapID)) end
  return entry.names[1]
end

-- The small tag on a chip: nil for a Zone List entry.
local TAG = { name = "NAME", id = "ID", current = "HERE" }
function Places.EntryTag(entry)
  return TAG[entry.kind]
end

-- The tooltip lines of a chip (and of a "Your entries" row in the picker).
function Places.EntryDetail(entry)
  local kind = entry.kind
  if kind == "zone" or kind == "instance" then
    local id = kind == "zone" and ("Zone, map ID " .. entry.mapID) or ("Instance, instance ID " .. entry.instanceID)
    return { entry.names[1] .. " / " .. (entry.names[2] or entry.names[1]), id }
  elseif kind == "current" then
    local where = entry.instanceID and ("instance ID " .. entry.instanceID .. " (an instance)")
      or ("map ID " .. tostring(entry.mapID) .. " (a zone)")
    return { Places.EntryLabel(entry), "Taken from where you stood: " .. where }
  elseif kind == "id" then
    return { "Number " .. entry.id, "Matches the map ID outside instances, the instance ID inside." }
  end
  return { "Name " .. Places.EntryLabel(entry),
    "Matches the zone or subzone name outside instances, the instance name inside; any case." }
end

local function isTicked(values, entry)
  for _, value in ipairs(values) do
    if Places.SameValue(value, entry) then return true end
  end
  return false
end

-- Places.PickerRows(values, search, collapsed) -> rows of the zone picker for a
-- Place Condition's `values`, the search text and the collapsed groups
-- ({ [group key] = true }):
--   { kind = "group", key, name, count, open }  a group header; count = ticked
--       entries of the whole group; a search opens every group with a hit
--   { kind = "entry", entry, ticked, id, other? } a Zone List entry; id = "1446"
--       (map ID) or "i209" (instance ID); other = the deDE name while searching
--   { kind = "own", entry, label, tag }  "Your entries" (group key "Own", on
--       top): typed, current and other entries the Zone List does not know
--   { kind = "none" }  the search found nothing in the Zone List
function Places.PickerRows(values, search, collapsed)
  local ZoneList = Places.ZoneList
  local rows, own = {}, {}
  for _, value in ipairs(values) do
    if not ZoneList.GroupOf(value) then own[#own + 1] = value end
  end
  if #own > 0 then
    rows[1] = { kind = "group", key = "Own", name = "Your entries", count = #own, open = true }
    for _, entry in ipairs(own) do
      rows[#rows + 1] = { kind = "own", entry = entry, label = Places.EntryLabel(entry), tag = Places.EntryTag(entry) or "" }
    end
  end
  local searching = (search or ""):match("%S") ~= nil
  local groups = ZoneList.Search(search)
  for _, group in ipairs(groups) do
    local count = 0
    for _, value in ipairs(values) do
      if ZoneList.GroupOf(value) == group.key then count = count + 1 end
    end
    local open = searching or not (collapsed or {})[group.key]
    rows[#rows + 1] = { kind = "group", key = group.key, name = group.name, count = count, open = open }
    if open then
      for _, entry in ipairs(group.entries) do
        local other = entry.names[2]
        rows[#rows + 1] = {
          kind = "entry", entry = entry, ticked = isTicked(values, entry),
          id = entry.mapID and tostring(entry.mapID) or ("i" .. entry.instanceID),
          other = searching and other ~= entry.names[1] and other or nil,
        }
      end
    end
  end
  if #groups == 0 then rows[#rows + 1] = { kind = "none" } end
  return rows
end

-- Places.AddedMessage(text | nil, entry, added) -> the picker's one-line
-- message after the player typed `text` (nil: "Add current zone") and it
-- became `entry`; `added` is false when the entry was already picked.
function Places.AddedMessage(text, entry, added)
  local listed = entry.kind == "zone" or entry.kind == "instance"
  if listed then
    local what = text and ('"' .. text .. '" is ' .. entry.names[1]) or (entry.names[1] .. " is")
    return what .. " in the Zone List: " .. (added and "ticked there." or "already ticked.")
  end
  if not added then return (text and ('"' .. text .. '"') or Places.EntryLabel(entry)) .. " is already picked." end
  if entry.kind == "id" then return "Added the number " .. entry.id .. " (map ID or instance ID)." end
  if entry.kind == "name" then return "Added the name " .. Places.EntryLabel(entry) .. " (zone or subzone, any case)." end
  local id = entry.instanceID and ("instance ID " .. entry.instanceID) or ("map ID " .. tostring(entry.mapID))
  return "Added " .. Places.EntryLabel(entry) .. " (" .. id .. ") from where you stand."
end
