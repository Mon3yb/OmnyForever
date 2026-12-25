-- Arcade: who in the group has Omny Arcade. The Module Tab asks the party or
-- raid (PING) and every client with Omny Arcade whispers back its status
-- (PONG), its version (VER, from 0.6.0 on) and, when it has solved the day's Solitaire
-- deal, the result (DAY). Pure: the answers and the time they came.
-- Beyond the group: People puts everybody one could play with into one list (the group, friends who are online,
-- recent opponents, on request the guild), for the side games and the Game night.
local _, ns = ...

local Protocol = ns.Protocol

local Lobby = {}
Lobby.__index = Lobby
ns.Lobby = Lobby

Lobby.ANSWER_TIME = 3 -- seconds after asking before "no answer" means no Omny Arcade
Lobby.FORGET_AFTER = 120 -- an answer older than this no longer counts
Lobby.ANSWER_EVERY = 10 -- seconds before the same player's PING is answered again
Lobby.STRANGERS_EVERY = 2 -- and between two answers to players outside my group, whoever they are
Lobby.KEPT = 100 -- players whose version is remembered over a logout
Lobby.ONE_ANSWER = 6 -- seconds a single player asked by whisper may take
Lobby.FRIEND_EVERY, Lobby.FRIENDS_APART = 600, 2 -- seconds before the same friend is asked again, and between two of them
Lobby.KNOWN_EVERY = 60 -- the same for a friend who is known to have it: they may host a game night by now

function Lobby.New() return setmetatable({ answers = {}, dailies = {}, versions = {}, answered = {}, asked = {}, known = {}, askedAt = nil }, Lobby) end

-- The group was asked at now.
function Lobby:Asked(now) self.askedAt = now end

-- Whether a PING of name is answered (member: in my group): an answer is up to three messages, and a flood
-- of questions must not use up what my own games may send.
function Lobby:MayAnswer(name, now, member)
  for key, at in pairs(self.answered) do if now - at >= Lobby.ANSWER_EVERY then self.answered[key] = nil end end
  local key = name:lower()
  if self.answered[key] or (not member and now - (self.strangerAt or -100) < Lobby.STRANGERS_EVERY) then return false end
  self.answered[key] = now
  if not member then self.strangerAt = now end
  return true
end

-- name answered status ("ready", "busy", "dnd") with protocol version at now.
function Lobby:Heard(name, status, version, now)
  self.answers[name:lower()] = { status = status, version = version, at = now }
end

-- name has version of the AddOn ("0.6.0"); time: the server's, for what is remembered over a logout.
function Lobby:HeardVersion(name, version, time)
  if #version > 20 or not version:match("^%d[%w%.%-]*$") then return end
  self.versions[name:lower()] = version
  if not time or not Protocol.IsName(name) then return end
  self.known[name:lower()] = { name = name, version = version, at = time }
  local n, oldest = 0, nil
  for key, k in pairs(self.known) do
    n = n + 1
    if not oldest or k.at < self.known[oldest].at then oldest = key end
  end
  if n > Lobby.KEPT then self.known[oldest] = nil end
end

-- saved: { [name in small letters] = { name, version, at } }, kept by the caller; broken entries go.
function Lobby:Keep(saved)
  for key, k in pairs(saved) do
    if type(k) ~= "table" or type(k.name) ~= "string" or type(k.version) ~= "string" or type(k.at) ~= "number" then saved[key] = nil end
  end
  self.known = saved
end

-- The version name had when last heard of, also days ago; nil: never.
function Lobby:Known(name)
  local k = self.known[name:lower()]
  return self.versions[name:lower()] or k and k.version
end

-- The AddOn's version name told last, nil when there was none: older than 0.6.0, or not heard yet (it
-- comes a moment after the PONG, later while that player's line is busy).
function Lobby:Version(name) return self.versions[name:lower()] end

-- What to show for name: "ready", "busy", "dnd", "version" (another Omny
-- Arcade version), "asking" (asked, waiting for the answer) or "none" (no
-- Omny Arcade, or never asked).
function Lobby:Status(name, now)
  local a = self.answers[name:lower()]
  if a and now - a.at <= Lobby.FORGET_AFTER then
    if a.version ~= Protocol.VERSION then return "version" end
    if a.status == "busy" or a.status == "dnd" then return a.status end
    return "ready"
  end
  if self.askedAt and now - self.askedAt < Lobby.ANSWER_TIME then return "asking" end
  return "none"
end

-- name solved the daily deal number in so many moves and seconds.
function Lobby:HeardDaily(name, number, moves, secs)
  number, moves, secs = tonumber(number), tonumber(moves), tonumber(secs)
  if not number or not moves or not secs or moves < 1 or secs < 0 then return end
  self.dailies[name:lower()] = { name = name, number = number, moves = moves, secs = secs }
end

-- The result of name in the daily deal number: { name, number, moves, secs }, nil when none is known.
function Lobby:Daily(name, number)
  local d = self.dailies[name:lower()]
  return d and d.number == number and d or nil
end

-- Everybody one could play with -------------------------------------------------------------------------

-- name alone was asked (a whisper PING) at now.
function Lobby:AskedOne(name, now) self.asked[name:lower()] = now end

-- The status of somebody asked alone: as Status, also "silent" (asked, no answer).
function Lobby:StatusOf(name, now)
  local status, asked = self:Status(name, now), self.asked[name:lower()]
  local a = self.answers[name:lower()]
  if not asked or status ~= "none" and status ~= "asking" then return status end
  if a and a.at >= asked then return status end
  return now - asked < Lobby.ONE_ANSWER and "asking" or "silent"
end

local ANSWERED = { ready = true, busy = true, dnd = true, version = true }

local function rank(p)
  if p.unreachable then return 7 end
  if ANSWERED[p.status] then return 1 end
  if p.from == "group" then return 2 end
  if p.online and p.version then return 3 end
  if p.online then return p.from == "guild" and 6 or 4 end
  return p.version and 4 or 5
end

-- One list out of several. sources: { { from = "group", "friend", "recent" or "guild", list = { { name, class, online (nil:
-- nobody knows), unreachable } } }, ... }, the ones named first go before; everybody is in it once. An entry: name, class, from,
-- online, unreachable (the client does not tell the whole name), status (StatusOf), version (nil: Omny Arcade never seen there).
-- Friends and guild members who are offline are only in it when they are known to have Omny Arcade.
function Lobby:People(sources, now, me)
  local list, has = {}, { [(me or ""):lower()] = true }
  for _, source in ipairs(sources) do
    for _, p in ipairs(source.list) do
      local key = p.name:lower()
      local there = has[key]
      if type(there) == "table" then
        there.class = there.class or p.class
        if there.online == nil then there.online = p.online end
      elseif not there and (p.online or source.from == "group" or source.from == "recent" or self:Known(p.name)) then
        local entry = { name = p.name, class = p.class, from = source.from, unreachable = p.unreachable, status = self:StatusOf(p.name, now), version = self:Known(p.name) }
        entry.online = p.online
        if source.from == "group" or ANSWERED[entry.status] then entry.online = true end
        list[#list + 1], has[key] = entry, entry
      end
    end
  end
  for i, p in ipairs(list) do p.rank, p.at = rank(p), i end
  table.sort(list, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if (a.from == "recent") ~= (b.from == "recent") then return b.from == "recent" end
    if a.from == "recent" then return a.at < b.at end -- as they come: the last one first
    return a.name:lower() < b.name:lower()
  end)
  return list
end

-- The next friend to ask by themselves whether they have Omny Arcade, nil: nobody now. Only friends who are
-- online: nobody else is asked without a click, the guild never.
function Lobby:NextFriend(people, now)
  if now - (self.friendAt or -100) < Lobby.FRIENDS_APART then return nil end
  for _, p in ipairs(people) do
    local asked = self.asked[p.name:lower()]
    if p.from == "friend" and p.online and not p.unreachable and (p.version or not ANSWERED[p.status])
      and (not asked or now - asked >= (p.version and Lobby.KNOWN_EVERY or Lobby.FRIEND_EVERY)) then
      self.friendAt = now
      return p.name
    end
  end
end
