-- Arcade: who in the group has Omny Arcade. The Module Tab asks the party or
-- raid (PING) and every client with Omny Arcade whispers back its status
-- (PONG); who has solved the day's Solitaire deal adds the result (DAY). Pure: the
-- answers and the time they came.
local _, ns = ...

local Protocol = ns.Protocol

local Lobby = {}
Lobby.__index = Lobby
ns.Lobby = Lobby

Lobby.ANSWER_TIME = 3 -- seconds after asking before "no answer" means no Omny Arcade
Lobby.FORGET_AFTER = 120 -- an answer older than this no longer counts

function Lobby.New() return setmetatable({ answers = {}, dailies = {}, askedAt = nil }, Lobby) end

-- The group was asked at now.
function Lobby:Asked(now) self.askedAt = now end

-- name answered status ("ready", "busy", "dnd") with protocol version at now.
function Lobby:Heard(name, status, version, now)
  self.answers[name:lower()] = { status = status, version = version, at = now }
end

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
