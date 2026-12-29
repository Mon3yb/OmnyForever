-- Arcade: the messages Omny Arcade clients whisper each other (AddOn
-- messages, prefix Protocol.PREFIX). Pure: text in, fields out.
--
-- Every message is "<version>|<TYPE>|<fields...>" with "|" between fields.
-- The version and type come first in every version of the protocol, so an
-- older or newer client can still read them and answer "version".
--   PING                          who has Omny Arcade? (party/raid, or a whisper for /oa ping)
--   PONG|<status>                 answer: ready, busy or dnd
--   CHAL|<id>|<game>              a Challenge to a game (Games' key; the sender takes seat 1)
--   ACC|<id>                      Challenge accepted
--   DEC|<id>|<reason>             Challenge declined (declined, busy, dnd, combat, instance, timeout, wait, version)
--   CAN|<id>                      Challenge withdrawn
--   LOCK|<id>|<round>|<hash>|<checksum>   a hidden Pick is made (round 0 = the class, or a random number)
--   SHOW|<id>|<round>|<choice>|<salt>|<auto>   the Pick revealed (auto 1 = picked by the timer)
--   GG|<id>|<reason>              the sender gives up (surrender, afk, closed): the receiver wins
--   BYE|<id>|<reason>             the Duel is called off without a result (desync, cheat, left, noresponse; in a race
--                                 also unconfirmed, late)
-- Solitaire Race, after Round 0 (see Race.lua):
--   RUN|<id>|<deal>|<home>|<down> the best count so far (at most one a second), or a sign of life; deal = a hash of the deal
--   FIN|<id>|<how>|<home>|<down>|<time>|<parts>   the sender has ended (s solved, t time up, d done, b beaten, g gave
--                                 up) after time/100 seconds; so many MOV follow; repeated until GOT
--   MOV|<id>|<part>|<parts>|<moves>   a piece of a solver's own moves (Race.Pack)
--   GOT|<id>|<how>|<mine>         your FIN <how> is here (and its moves are right); mine: the sender's own, "-" none yet
-- A game night, to everybody with a seat, by whisper or the party (an older client ignores them): NIT, NIS, NIU, NIQ
--   see Tables.lua; RES, WAT, WNT Duels.lua; TRN GroupRace.lua, PUT and MID Middle.lua; invitations: INV, INR, INC
--   Invites.lua
-- The daily deal:
--   DAY|<number>|<moves>|<seconds>   follows a PONG when the sender has solved that daily. A message of its own:
--                                 0.2 and 0.3 drop a PONG with more fields, one they do not know they ignore.
-- 0.6.0, whispers an older client ignores:
--   VER|<version>|<rev>           follows a PONG: the sender's version, and a number that grows with every change of its scores
--                                 ("-": it does not share them)
--   ASK|<rev>                     I would like your scores; rev: what I have of them already (0: nothing)
--   STA|<rev>|<part>|<parts>|<list>   the answer, in as many parts as it takes (Others.lua)
--   DYS|<list>                    with it: dailies solved, "number~moves~seconds,...", the newest first; one message each on its own
-- Crazy Murlocs at a table (Murlocs.lua): CRZ
-- A profile (Profile.lua), a whisper to who has just asked for me or plays with me; 0.6.0 ignores it:
--   PRO|<level>|<icon>|<title>|<frame>   level "-": hidden; icon and title are keys, "-": no title; the icon also says the murloc (Core/Profile.lua)
-- Side games (Side.lua), whispers an older client ignores:
--   SG|<id>|<game;opts>|<phase>|<n>|<moves>|<want>|<x>   the whole state of one: phase i invited, p playing, r1 or r2 (that
--                                 seat has given the board up), d declined, c closed, v version; n moves, packed (Five.Pack);
--                                 want 1: answer me, 0: this is an answer; x: the sender's seat and the series so far (boards
--                                 won by seat 1, by seat 2, drawn: "2.1.0.4"), after d, c and v the reason or "-"
local _, ns = ...

local Protocol = {}
ns.Protocol = Protocol

Protocol.PREFIX = "OmnyArcade"
Protocol.VERSION = "2" -- 2: CHAL names the game

-- How many fields (after version and type) each type carries.
local FIELDS = { PING = 0, PONG = 1, CHAL = 2, ACC = 1, DEC = 2, CAN = 1, LOCK = 4, SHOW = 5, GG = 2, BYE = 2,
  RUN = 4, FIN = 6, MOV = 4, GOT = 3, DAY = 3,
  VER = 2, ASK = 1, STA = 4, DYS = 1, CRZ = 4,
  SG = 7, PRO = 4,
  NIT = 15, NIS = 6, NIU = 1, NIQ = 2, INV = 4, INR = 2, INC = 1, RES = 6, WAT = 5, WNT = 3, TRN = 7, PUT = 7, MID = 11 }
Protocol.FIELDS = FIELDS

-- Whether text can be a character's name: letters (bytes from 128 up are parts of one), an apostrophe and at
-- most one space, at most 50 bytes. A message may only name somebody after this has been asked: what is shown
-- of it would else be anybody's text.
function Protocol.IsName(text)
  return type(text) == "string" and #text <= 50 and text:find("^[%a\128-\255'%s]+$") ~= nil
    and (text:find("^[^%s]+$") or text:find("^[^%s]+ [^%s]+$")) ~= nil and text:find("[%a\128-\255]") ~= nil
end

-- The message text for type and its fields (strings or numbers without "|").
function Protocol.Encode(msgType, ...)
  assert(FIELDS[msgType], "unknown message type " .. tostring(msgType))
  local parts = { Protocol.VERSION, msgType }
  for i = 1, select("#", ...) do
    local v = tostring((select(i, ...)))
    assert(not v:find("|", 1, true), "field contains |")
    parts[#parts + 1] = v
  end
  assert(#parts - 2 == FIELDS[msgType], msgType .. " needs " .. FIELDS[msgType] .. " fields")
  return table.concat(parts, "|")
end

-- Reads a message: { version, type, fields = { ... } }, or nil when it is
-- not one (no version or type). A message of the own version must have the
-- right number of fields (nil otherwise); one of another version is
-- returned as it is, for the version answer.
function Protocol.Decode(text)
  if type(text) ~= "string" then return nil end
  local parts = {}
  for field in (text .. "|"):gmatch("([^|]*)|") do parts[#parts + 1] = field end
  local version, msgType = parts[1], parts[2]
  if not version or version == "" or not msgType or msgType == "" then return nil end
  local fields = {}
  for i = 3, #parts do fields[#fields + 1] = parts[i] end
  if version == Protocol.VERSION and FIELDS[msgType] ~= #fields then return nil end
  return { version = version, type = msgType, fields = fields }
end
