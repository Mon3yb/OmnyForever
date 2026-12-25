-- Arcade: who in the group has Omny Arcade. The Module Tab asks the party or
-- raid (PING) and every client with Omny Arcade whispers back its status
-- (PONG), its version (VER, from 0.6.0 on) and, when it has solved the day's Solitaire
-- deal, the result (DAY). Pure: the answers and the time they came.
local _, ns = ...

local Protocol = ns.Protocol

local Lobby = {}
Lobby.__index = Lobby
ns.Lobby = Lobby

Lobby.ANSWER_TIME = 3 -- seconds after asking before "no answer" means no Omny Arcade
Lobby.FORGET_AFTER = 120 -- an answer older than this no longer counts
Lobby.ANSWER_EVERY = 10 -- seconds before the same player's PING is answered again
Lobby.STRANGERS_EVERY = 2 -- and between two answers to players outside my group, whoever they are

function Lobby.New() return setmetatable({ answers = {}, dailies = {}, versions = {}, answered = {}, askedAt = nil }, Lobby) end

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

-- name has version of the AddOn ("0.6.0").
function Lobby:HeardVersion(name, version)
  if #version <= 20 and version:match("^%d[%w%.%-]*$") then self.versions[name:lower()] = version end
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
