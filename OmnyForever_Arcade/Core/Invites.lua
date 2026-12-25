-- Arcade: invitations to a game night, by whisper: the ones the host has sent, and the ones I have been sent. Who
-- gets a seat decides Tables.lua (Admit): an answer here is only for the eye, the yes is the seat itself. Pure.
--
--   INV|id|game|seated|again   the host: come to my night id; game as in Setup.lua, "-" none yet; seated: how many are;
--                        again 1: the same one once more, for no answer has come
--   INR|id|answer        got (it is there, nobody has decided yet), no, dnd (Do not disturb)
--   INC|id               the host: taken back
--
-- Sent ones: { name, id, at, till (nothing more is said after that), state, saidAt, tries }; state: "sent" (no word yet),
-- "there" (got), "no", "dnd", "quiet" (no word after several tries: offline, or no Omny Arcade that knows invitations).
-- Mine: { from, id, game (text, nil), seated, at, heardAt }.
-- What strangers may do: one new invitation a minute each, KEPT of them in all; the text shown is made here out of
-- the sender's name and keys I know, never out of the message.
local _, ns = ...

local Protocol, Session, Setup, Tables = ns.Protocol, ns.Session, ns.Setup, ns.Tables
local max = math.max

local Invites = {}
Invites.__index = Invites
ns.Invites = Invites

Invites.AGAIN, Invites.TRIES = 6, 3 -- seconds without a word until it is said again, and how often in all
Invites.LIFE = 600 -- seconds an invitation holds
Invites.HOLD = 20 -- so long the first round waits for an answer
Invites.KEPT = 5 -- invitations of others at most
Invites.APART = 60 -- seconds between two new ones of the same player
Invites.MUTE = 900 -- after a no, the same player's do not show for so long

-- opts: me, now(), send(name, key, text) (an unsent one of the same key is replaced), forget(name, key) (one not sent
-- yet need not go any more), may(name) -> nil, "ignored" or "dnd", notify(kind, invitation): "invited" (a new one is
-- here), "refused" (mine), "changed".
function Invites.New(opts)
  return setmetatable({ me = opts.me, now = opts.now, send = opts.send, forget = opts.forget or function() end, may = opts.may or function() end,
    notify = opts.notify or function() end, sent = {}, mine = {}, lastFrom = {}, muted = {} }, Invites)
end

local same = Session.SameName

-- The ones I have sent ----------------------------------------------------------------------------

local function say(self, i, T, again)
  i.saidAt, i.tries = self.now(), i.tries + 1
  self.send(i.name, "INV", Protocol.Encode("INV", i.id, T.game or "-", #T.seats, again and 1 or 0))
end

function Invites:To(name)
  for _, i in ipairs(self.sent) do if same(i.name, name) then return i end end
end

-- Invites name to my night T; once more says it anew.
function Invites:Invite(name, T)
  local i = self:To(name)
  if i and i.id ~= T.id then
    self:_drop(i)
    i = nil
  end
  if not i then
    i = { name = name, id = T.id }
    self.sent[#self.sent + 1] = i
  end
  i.at, i.till, i.state, i.tries = self.now(), self.now() + Invites.LIFE, "sent", 0
  say(self, i, T)
  self.notify("changed", i)
end

function Invites:_drop(i)
  for n, other in ipairs(self.sent) do if other == i then table.remove(self.sent, n) break end end
end

-- Takes one back. nil: all of them (the night is over, or somebody else's).
function Invites:Cancel(name)
  local list = {}
  for _, i in ipairs(self.sent) do if not name or same(i.name, name) then list[#list + 1] = i end end
  for _, i in ipairs(list) do
    self:_drop(i)
    self.forget(i.name, "INV")
    if i.state ~= "no" and i.state ~= "dnd" then self.send(i.name, "INC", Protocol.Encode("INC", i.id)) end
  end
  if list[1] then self.notify("changed") end
end

-- Whoever sits is no longer invited: call it with my night (nil: I host none) now and then.
function Invites:Tick(T)
  local now, changed = self.now(), false
  for n = #self.sent, 1, -1 do
    local i = self.sent[n]
    if not T or T.id ~= i.id then
      self:Cancel()
      break
    elseif Tables.SeatOf(T, i.name) or now >= i.till then
      table.remove(self.sent, n)
      changed = true
    elseif i.state == "sent" and now - i.saidAt >= Invites.AGAIN then
      if i.tries < Invites.TRIES then say(self, i, T, true)
      else i.state, changed = "quiet", true end
    end
  end
  for n = #self.mine, 1, -1 do
    if now - self.mine[n].heardAt >= Invites.LIFE then
      table.remove(self.mine, n)
      changed = true
    end
  end
  if changed then self.notify("changed") end
end

-- Seconds the first round should still wait for an answer, and whose; nil: for none.
function Invites:Waiting()
  local left, whose
  for _, i in ipairs(self.sent) do
    local wait = Invites.HOLD - (self.now() - i.at)
    if (i.state == "sent" or i.state == "there") and wait > max(0, left or 0) then left, whose = wait, i.name end
  end
  return left, whose
end

-- The ones I have been sent --------------------------------------------------------------------------

-- A reload does not lose them.
function Invites:Export() return self.mine[1] and { me = self.me, now = self.now(), mine = self.mine } or nil end
function Invites:Restore(saved)
  if type(saved) ~= "table" or saved.me ~= self.me or type(saved.mine) ~= "table" or type(saved.now) ~= "number" or saved.now > self.now() then return end
  for _, i in ipairs(saved.mine) do if type(i) == "table" and type(i.heardAt) == "number" and Protocol.IsName(i.from) then self.mine[#self.mine + 1] = i end end
end

local function answer(self, name, id, what) self.send(name, "INR", Protocol.Encode("INR", id, what)) end

local function find(self, id, from)
  for n, i in ipairs(self.mine) do if i.id == id and (not from or same(i.from, from)) then return i, n end end
end
function Invites:Mine(id) return (find(self, id)) end

-- No, thank you.
function Invites:Decline(id)
  local i, n = find(self, id)
  if not i then return end
  table.remove(self.mine, n)
  self.muted[i.from:lower()] = self.now()
  answer(self, i.from, id, "no")
  self.notify("changed")
end

-- It is answered with a seat, or has nothing behind it any more.
function Invites:Done(id)
  local i, n = find(self, id)
  if not i then return end
  table.remove(self.mine, n)
  self.muted[i.from:lower()] = nil
  self.notify("changed")
end

local receive = {}

function receive.INV(self, from, f)
  local id, seated, now = f[1], tonumber(f[3]), self.now()
  if not id:match("^%d%d%d%d%d%d%d%d$") or not f[3]:match("^[1-5]$") or not Protocol.IsName(from) then return end
  local game = f[2]
  if not (Setup.Read(game) and Tables.GameOf((Setup.Read(game)))) then game = nil end -- one I do not know: they may still pick another
  local why = self.may(from)
  if why == "ignored" then return end
  local key = from:lower()
  local i = find(self, id, from)
  if i then
    i.game, i.seated, i.heardAt = game, seated, now
    answer(self, from, id, "got")
    return self.notify("changed", i)
  end
  if self.muted[key] and now - self.muted[key] < Invites.MUTE then return answer(self, from, id, "no") end
  if now - (self.lastFrom[key] or -1000) < Invites.APART then return end
  -- A player has one night at a time.
  for n = #self.mine, 1, -1 do if same(self.mine[n].from, from) then table.remove(self.mine, n) end end
  if #self.mine >= Invites.KEPT then return end
  for name, at in pairs(self.lastFrom) do if now - at >= Invites.APART then self.lastFrom[name] = nil end end
  self.lastFrom[key] = now
  if why then return answer(self, from, id, "dnd") end
  i = { from = from, id = id, game = game, seated = seated, at = now, heardAt = now }
  table.insert(self.mine, 1, i)
  answer(self, from, id, "got")
  self.notify("invited", i)
end

function receive.INC(self, from, f)
  local i, n = find(self, f[1], from)
  if not i then return end
  table.remove(self.mine, n)
  self.lastFrom[from:lower()] = nil -- they may change their mind
  self.notify("changed")
end

local ANSWERS = { got = "there", no = "no", dnd = "dnd" }
function receive.INR(self, from, f)
  local i, state = self:To(from), ANSWERS[f[2]]
  if not i or i.id ~= f[1] or not state or i.state == state or (state == "there" and (i.state == "no" or i.state == "dnd")) then return end
  i.state = state
  self.notify(state == "there" and "changed" or "refused", i)
end

Invites.TYPES = { INV = true, INR = true, INC = true }
function Invites:Receive(from, msgType, f)
  if not same(from, self.me) then receive[msgType](self, from, f) end
end
