-- NeedyGreedy: a Chat Roll (pure): one result of /roll as the game writes it
-- into chat ("Ann Stone rolls 87 (1-100)"), read with the client's own text
-- RANDOM_ROLL_RESULT, so in any language; and who of the group made it. Only
-- the game writes these lines: nobody can type one.
local _, ns = ...

local ChatRoll = {}
ns.ChatRoll = ChatRoll

ChatRoll.ENGLISH = "%s rolls %d (%d-%d)"

-- Text without links, brackets around a linked name and colours.
local function plain(text)
  text = text:gsub("|H.-|h%[?(.-)%]?|h", "%1")
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", ""))
end

-- function(text) -> { name, roll, low, high }, or nil for any other line.
-- format: RANDOM_ROLL_RESULT ("%s ... %d ... %d ... %d", also numbered "%1$s").
function ChatRoll.Parser(format)
  if type(format) ~= "string" then format = ChatRoll.ENGLISH end
  local parts, order, at = { "^" }, {}, 1
  while true do
    local from, to, position, kind = format:find("%%(%d*)%$?([sd])", at)
    parts[#parts + 1] = (format:sub(at, (from or 0) - 1):gsub("%p", "%%%0"))
    if not from then break end
    order[#order + 1] = tonumber(position) or #order + 1
    parts[#parts + 1] = kind == "s" and "(.+)" or "(%d+)"
    at = to + 1
  end
  parts[#parts + 1] = "$"
  if #order ~= 4 then return ChatRoll.Parser(ChatRoll.ENGLISH) end
  local pattern = table.concat(parts)
  return function(text)
    if type(text) ~= "string" then return nil end
    local found = { plain(text):match(pattern) }
    if #found ~= 4 then return nil end
    local values = {}
    for i, place in ipairs(order) do values[place] = found[i] end
    local name, roll, low, high = values[1], tonumber(values[2]), tonumber(values[3]), tonumber(values[4])
    if not (name and roll and low and high) then return nil end
    return { name = name, roll = roll, low = low, high = high }
  end
end

-- Who of the group (roster: { { name, class } }) a name in chat means: the
-- one of that full name, else the only one with that first name. Second
-- result: true when several share the first name.
function ChatRoll.Member(name, roster)
  local wanted = name:lower()
  local found, several
  for _, member in ipairs(roster) do
    local full = member.name:lower()
    if full == wanted then return member end
    if full:match("^%S+") == wanted then
      several = found ~= nil
      found = found or member
      if several then return nil, true end
    end
  end
  return found
end

-- The item links in a chat line, in its order.
function ChatRoll.Links(text)
  local links = {}
  if type(text) ~= "string" then return links end
  for link in text:gmatch("|c[^|]+|Hitem:[^|]+|h%[[^%]]*%]|h|r") do links[#links + 1] = link end
  return links
end
