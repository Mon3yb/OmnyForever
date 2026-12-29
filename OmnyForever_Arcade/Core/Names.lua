-- Arcade: how characters are named. Pure; Adapter/Game.lua says at load which client this is.
--   WoW Forever   "Un Ravell": first name and surname, no realms (the default here)
--   Retail        "Bob-ArgentDawn": always with the realm as the client writes it in messages (no spaces, no
--                 hyphens), also for my own realm, so a name means the same for everybody. Style.Short shows "Bob".
-- An AddOn whisper on Retail only arrives on my realm and those connected with it; anybody else is reached while
-- we are in the same group (Adapter/Comm.lua).
local _, ns = ...

local Names = {}
ns.Names = Names

Names.realms = false -- whether this client has realms (and no surnames)

-- Given by the adapter on Retail: my realm (nil while the client does not know it yet), and the connected ones.
function Names.Home() return nil end
function Names.Connected() return {} end

local function realmKey(realm) return (realm:gsub("[%s%-]", "")) end

-- "Bob", "Argent Dawn" -> "Bob-ArgentDawn"; realm nil or "": what stands behind the hyphen of name, else my own realm.
function Names.Full(name, realm)
  if not Names.realms or type(name) ~= "string" or name == "" then return name end
  local bare, behind = name:match("^([^%-]+)%-(.+)$")
  if type(realm) ~= "string" or realm == "" then realm = behind or Names.Home() end
  realm = realm and realmKey(realm) or ""
  return (bare or name) .. (realm ~= "" and "-" .. realm or "")
end

local function capitalised(text, between)
  local words = {}
  for word in text:gmatch("%S+") do words[#words + 1] = word:sub(1, 1):upper() .. word:sub(2) end
  return table.concat(words, between)
end

-- A typed name as the game writes it: "un  ravell" -> "Un Ravell" (a "-Realm" dropped); on Retail "bob" ->
-- "Bob-MyRealm" and "bob-argent dawn" -> "Bob-ArgentDawn".
function Names.Typed(text)
  text = text or ""
  local name = capitalised(text:match("^([^%-]*)") or "", " ")
  if not Names.realms or name == "" then return name end
  local realm = realmKey(capitalised(text:match("%-(.*)$") or "", ""))
  for _, known in ipairs({ Names.Home() or "", unpack(Names.Connected()) }) do
    if realmKey(known):lower() == realm:lower() then realm = known end
  end
  return Names.Full(name, realm)
end

-- Whether what somebody types is meant as a whole name, not as a search: it has a surname, or a realm.
function Names.LooksWhole(text) return text:find(Names.realms and "%-." or " ") ~= nil end

-- Whether a whisper can go to this name: it has its surname; on Retail its realm is mine or connected with it.
function Names.Whisperable(name)
  if not Names.realms then return name:find(" ", 1, true) ~= nil end
  local realm, home = name:match("%-(.+)$"), Names.Home()
  if not realm or not home then return false end
  realm = realmKey(realm):lower()
  if realm == realmKey(home):lower() then return true end
  for _, known in ipairs(Names.Connected()) do if realmKey(known):lower() == realm then return true end end
  return false
end

-- Whether text can be a character's name: letters (bytes from 128 up are parts of one), an apostrophe and at most
-- one space, at most 50 bytes; on Retail one word of letters and a realm, whose name may have digits and
-- brackets ("Area52", "Aggra(Portugues)"), at most 72 bytes.
function Names.IsName(text)
  if type(text) ~= "string" then return false end
  if Names.realms then return #text <= 72 and text:find("^[%a\128-\255]+%-[%w\128-\255'%(%)]+$") ~= nil end
  return #text <= 50 and text:find("^[%a\128-\255'%s]+$") ~= nil
    and (text:find("^[^%s]+$") or text:find("^[^%s]+ [^%s]+$")) ~= nil and text:find("[%a\128-\255]") ~= nil
end

-- What the windows say about it.
local FOREVER = {
  unreachable = "Only the first name is known", unreachableBrief = "First name only",
  unreachableLong = "The game tells only the first name. Type the whole one.",
  half = "First name and surname, please", typeWhole = "Type the whole name, first name and surname.",
  notWhole = "\"%s\" is not a whole name: first name and surname, please.", usage = "<first name surname>",
}
local RETAIL = {
  unreachable = "Other realm: group up first", unreachableBrief = "Other realm",
  unreachableLong = "They are on another realm. Arcade reaches them once you are in a group together.",
  half = "Other realm: group up first", typeWhole = "Type the whole name and press Enter, for a connected realm Name-Realm.",
  notWhole = "\"%s\" is no name of a character.", usage = "<name>",
}
function Names.Words() return Names.realms and RETAIL or FOREVER end
