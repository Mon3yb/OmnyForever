-- Arcade: what goes out, to whom, when. Every receiver has a lane, so one who cannot be reached holds
-- nobody else up; the party or raid as a whole is one more lane (Line.GROUP). Pure: posting, the clock and
-- the client's locks are injected, so a test can be the server. Adapter/Comm.lua is the shell on the client.
--
-- Two kinds of messages:
--   Send   a finished text that goes out once (a Duel's): in order per receiver, before everything else
--   Cast   the newest state under a key: an unsent one of the same key and receiver is replaced, and make()
--          gives the text only at the moment it goes out, so a "starts in 3 s" is right
-- A result of 0 says that a message is gone, never that it has arrived: only an answer proves that.
--
-- What the client answers (Enum.SendAddonMessageResult) and what is done:
--   0             gone
--   3, 8          throttled: kept, nothing goes out until there is room again, at half the rate; that eases off
--   9, an error   kept, again after 1, 2 and 4 s, then this one is dropped
--   11            messages are locked (a boss fight): everything is kept until the lock is off
--   12            the receiver is offline: casts wait for a sign of them, a one-shot is dropped
--   5             not in that group: whispers instead where the names are known
--   the rest      a mistake of ours: dropped
local _, ns = ...

local huge, max, min = math.huge, math.max, math.min

local Line = {}
Line.__index = Line
ns.Line = Line

Line.GROUP = "*" -- instead of names: the party or raid the player is in

-- What the client lets through per prefix: so many at once, then so many a second. The numbers of the newer
-- clients, NOT MEASURED on Forever; all kinds count, whispers too, until somebody has measured that outside
-- of instances they do not (then WHISPERS_FREE, and a budget of their own).
Line.BURST, Line.RATE = 10, 1
Line.WHISPERS_FREE = false

Line.RESERVE = 2 -- so many are kept for what is urgent
Line.SPARE = 6 -- what is quiet leaves so many: more than a running game uses at once
Line.RATE_MIN, Line.EASE = 1 / 4, 30 -- the rate after refusals; doubled after so many seconds without one
Line.RETRY = { 1, 2, 4 }
Line.PROBE, Line.PROBES = 60, 5 -- somebody offline is tried again so often
Line.PATIENCE = 2 -- seconds the client may take to say "No player named ..."
Line.LOST = 10 -- what went out so shortly before that is kept again
Line.HERE, Line.LOCKED = 60, 900 -- how long a sign of life, and "I am in a boss fight", hold
Line.LANES = 200

local NEAR = 1e-6 -- a tenth of a second ten times is not quite one

-- opts: now(), post(text, chatType, target) -> the client's result, locked() (messages are locked now),
-- inInstance(), group() -> chatType or nil, { [name] = true } (the others in it), state(name, s) (told when a
-- receiver becomes "here", "maybe", "locked", "offline"). Only now and post are needed.
function Line.New(opts)
  local function no() end
  return setmetatable({ now = opts.now, post = opts.post, locked = opts.locked or no, inInstance = opts.inInstance or no,
    group = opts.group or no, told = opts.state or no, lanes = {}, order = {}, turn = 0, tokens = Line.BURST, rate = Line.RATE }, Line)
end

-- Lanes ----------------------------------------------------------------------------------------

local CLASSES = { "urgent", "normal", "quiet" }

local function idle(lane) return not (lane.urgent[1] or lane.normal[1] or lane.quiet[1]) end

-- A lane: urgent, normal, quiet (what waits: { text } or { key, make, ttl, till, names }), turn (when it was
-- served last), restAt (nothing before), heardAt, seenAt, said (locked), offline, tryAt, probes, gone (the casts
-- that went out just now).
local function laneOf(self, name)
  local key = name:lower()
  local lane = self.lanes[key]
  if lane then return lane end
  if #self.order >= Line.LANES then
    local now, keep = self.now(), {}
    for _, l in ipairs(self.order) do
      if idle(l) and now - (l.heardAt or -huge) > Line.HERE then self.lanes[l.key] = nil else keep[#keep + 1] = l end
    end
    self.order = keep
  end
  lane = { key = key, name = name, urgent = {}, normal = {}, quiet = {}, turn = 0, probes = 0, gone = {} }
  self.lanes[key], self.order[#self.order + 1] = lane, lane
  return lane
end

-- Drops the casts test(key, item) is true for.
local function drop(lane, test)
  for _, class in ipairs(CLASSES) do
    local list = lane[class]
    for i = #list, 1, -1 do if list[i].key and test(list[i].key, list[i]) then table.remove(list, i) end end
  end
end

local function put(lane, class, item)
  for _, c in ipairs(CLASSES) do
    for i, m in ipairs(lane[c]) do
      if m.key == item.key then
        if c == class then lane[c][i] = item return end -- keeps its place
        table.remove(lane[c], i)
        break
      end
    end
  end
  table.insert(lane[class], item)
end

-- Going out --------------------------------------------------------------------------------------

-- Whether anything may go out: not while messages are locked. asking: now, else once a second.
local function isOpen(self, asking)
  local now = self.now()
  if self.closedAt and not asking and now - self.askedAt < 1 then return false end
  self.askedAt = now
  if self.locked() then self.closedAt = self.closedAt or now else self.closedAt = nil end
  return self.closedAt == nil
end

local function refill(self)
  local now = self.now()
  if self.refusedAt and now - self.refusedAt >= Line.EASE then
    self.rate = min(Line.RATE, self.rate * 2)
    self.refusedAt = self.rate < Line.RATE and now or nil
  end
  self.tokens = min(Line.BURST, self.tokens + max(0, now - (self.tokensAt or now)) * self.rate)
  self.tokensAt = now
  return self.tokens + NEAR
end

-- The next one of a lane. Casts wait while the receiver is offline; what goes out once, and what is quiet
-- (somebody has just asked for it), is tried anyway.
local function due(lane, class, now)
  if now < (lane.restAt or 0) then return nil end
  for i, m in ipairs(lane[class]) do
    if not lane.offline or m.text or class == "quiet" or now >= lane.tryAt then return i end
  end
end

-- The lane whose turn it is: the one served the longest ago.
local function pick(self, class, now)
  local best, at
  for _, lane in ipairs(self.order) do
    if not best or lane.turn < best.turn then
      local i = due(lane, class, now)
      if i then best, at = lane, i end
    end
  end
  return best, at
end

-- One to the group becomes a whisper to each.
local function spread(self, class, m)
  for _, name in ipairs(m.names or {}) do put(laneOf(self, name), class, { key = m.key, make = m.make, ttl = m.ttl, till = m.till }) end
end

-- A cast that is gone, but may be lost: the client says only a moment later that somebody is offline.
local function remember(lane, class, m, now)
  local keep = {}
  for _, g in ipairs(lane.gone) do if g.m.key ~= m.key and now - g.at <= Line.LOST then keep[#keep + 1] = g end end
  keep[#keep + 1] = { at = now, class = class, m = m }
  lane.gone = keep
end

local function try(self, lane, class, i)
  local list, now = lane[class], self.now()
  local m, channel, target = list[i], "WHISPER", lane.name
  if lane.key == Line.GROUP then
    channel, target = self.group(), nil
    if not channel then
      table.remove(list, i)
      return spread(self, class, m)
    end
  end
  local text = m.text
  if not text then
    local ok, made = pcall(m.make, target)
    text = ok and made or nil
    if not ok then self.fault = tostring(made) end
    if not text then return table.remove(list, i) end -- there is nothing to say any more
  end
  self.turn = self.turn + 1
  lane.turn = self.turn
  local result = self.post(text, channel, target)
  if result == 3 or result == 8 then
    self.tokens, self.rate, self.refusedAt = 0, max(Line.RATE_MIN, self.rate / 2), now
    return
  elseif result == 11 then
    self.closedAt, self.askedAt = now, now
    return
  end
  self.tokens = max(0, self.tokens - 1)
  if result == 9 or result == false or result == "error" then
    m.tries = (m.tries or 0) + 1
    lane.restAt = Line.RETRY[m.tries] and now + Line.RETRY[m.tries]
    if not lane.restAt then table.remove(list, i) end
    return
  end
  if result == 12 then
    if m.text or class == "quiet" then table.remove(list, i) end
    return self:Offline(lane.name)
  end
  table.remove(list, i)
  if result == 5 then return spread(self, class, m) end
  if result ~= nil and result ~= true and result ~= 0 then return end
  if target and m.make and class ~= "quiet" then remember(lane, class, m, now) end
  if lane.offline and now >= lane.tryAt then lane.tryAt = now + Line.PATIENCE end -- one at a time until there is a sign of them
end

local function pump(self, urgentOnly)
  if not isOpen(self) then return end
  local quieted = false
  while not self.closedAt do
    local now, room, class = self.now(), refill(self), "urgent"
    local lane, i = pick(self, class, now)
    if lane then
      if room < 1 then return end
    elseif urgentOnly then return
    else
      class = "normal"
      lane, i = pick(self, class, now)
      if lane then
        if room < Line.RESERVE + 1 then return end
      else -- one at a time, when nothing else has anything to say
        if quieted or room < Line.SPARE + 1 then return end
        quieted, class = true, "quiet"
        lane, i = pick(self, class, now)
        if not lane then return end
      end
    end
    try(self, lane, class, i)
  end
end

-- Interface --------------------------------------------------------------------------------------

-- A text that goes out once, at once if it can. A text that still waits for the same receiver is not said
-- twice. false: to the group, and there is none.
function Line:Send(to, text)
  if to == Line.GROUP and not self.group() then return false end
  local lane = laneOf(self, to)
  for _, m in ipairs(lane.urgent) do if m.text == text then return true end end
  table.insert(lane.urgent, { text = text })
  pump(self, true)
  return true
end

-- The newest state under key for names (a list, or Line.GROUP); goes out with the next Tick. make(name) gives the
-- text (nil: nothing to say any more). opts: urgent or quiet; ttl (seconds after which it is not worth saying);
-- route ("group": one message for those of the names who are in my group, whispers for the rest; see Route).
function Line:Cast(names, key, make, opts)
  opts = opts or {}
  local class = opts.urgent and "urgent" or opts.quiet and "quiet" or "normal"
  local function item(more) return { key = key, make = make, ttl = opts.ttl, till = opts.ttl and self.now() + opts.ttl, names = more } end
  local function mine(k) return k == key end
  if names == Line.GROUP then return put(laneOf(self, Line.GROUP), class, item()) end
  local channel, members, inside = nil, nil, {}
  if opts.route == "group" then channel, members = self.group() end
  local grouped = {}
  for name in pairs(channel and members or {}) do grouped[name:lower()] = true end
  for _, name in ipairs(names) do
    if grouped[name:lower()] then
      inside[#inside + 1] = name
      if self.lanes[name:lower()] then drop(self.lanes[name:lower()], mine) end
    else put(laneOf(self, name), class, item()) end
  end
  if inside[1] then put(laneOf(self, Line.GROUP), class, item(inside))
  elseif self.lanes[Line.GROUP] then drop(self.lanes[Line.GROUP], function(k, m) return k == key and m.names ~= nil end) end
end

-- How states for names had better go: "group" when one message saves whispers and nobody hears it whom it does
-- not concern (public: that does not matter), else "whisper". Ask once per round, not per message: the
-- group's messages and whispers may overtake each other.
function Line:Route(names, public)
  local channel, members = self.group()
  if not channel or not members or (Line.WHISPERS_FREE and not self.inInstance()) then return "whisper" end
  local wanted, inside, all = {}, 0, true
  for _, name in ipairs(names) do wanted[name:lower()] = true end
  for name in pairs(members) do if wanted[name:lower()] then inside = inside + 1 else all = false end end
  return inside >= 2 and (public or all) and "group" or "whisper"
end

-- Drops the casts that wait for names (nil: for everybody), those whose key begins with prefix (nil: all).
function Line:Forget(names, prefix)
  local function test(key) return not prefix or key:sub(1, #prefix) == prefix end
  local function forget(lane)
    if not lane then return end
    drop(lane, test)
    for i = #lane.gone, 1, -1 do if test(lane.gone[i].m.key) then table.remove(lane.gone, i) end end
  end
  if not names then for _, lane in ipairs(self.order) do forget(lane) end return end
  if names == Line.GROUP then return forget(self.lanes[Line.GROUP]) end
  for _, name in ipairs(names) do forget(self.lanes[name:lower()]) end
end

-- How many casts to n receivers (1; the group is one) may go out at once now.
function Line:Room(n) return max(0, refill(self) - NEAR - Line.RESERVE) / max(1, n or 1) end

local function tell(self, lane, change)
  local before = self:State(lane.name)
  change(self.now())
  local after = self:State(lane.name)
  if after ~= before then self.told(lane.name, after) end
end

local function back(lane) lane.offline, lane.tryAt, lane.probes = nil, nil, 0 end

-- A message of name has arrived; locked: it says that they are in a boss fight.
function Line:Heard(name, locked)
  local lane = laneOf(self, name)
  tell(self, lane, function(now)
    back(lane)
    lane.heardAt, lane.said = now, locked and true or nil
  end)
end

-- A list of the game shows name online.
function Line:Seen(name)
  local lane = laneOf(self, name)
  tell(self, lane, function(now)
    back(lane)
    lane.seenAt = now
  end)
end

-- The client says that there is no such player (result 12, or its line in the chat). What went out a moment ago waits again.
function Line:Offline(name)
  local lane = laneOf(self, name)
  tell(self, lane, function(now)
    for _, g in ipairs(lane.gone) do
      local newer = false
      for _, class in ipairs(CLASSES) do for _, m in ipairs(lane[class]) do newer = newer or m.key == g.m.key end end
      if not newer and now - g.at <= Line.LOST then table.insert(lane[g.class], g.m) end
    end
    lane.gone, lane.heardAt, lane.seenAt, lane.said = {}, nil, nil, nil
    if lane.offline and lane.tryAt - now > Line.PATIENCE then return end -- both ways of saying so count once
    lane.probes = lane.offline and lane.probes + 1 or 0
    lane.offline, lane.tryAt = true, lane.probes < Line.PROBES and now + Line.PROBE or huge
  end)
end

-- "offline"; "locked" (said so); "here" (heard within a minute); "maybe" (a list shows them online, not heard);
-- "unknown".
function Line:State(name)
  local lane, now = self.lanes[name:lower()], self.now()
  if not lane then return "unknown" end
  if lane.offline then return "offline" end
  local since = now - (lane.heardAt or -huge)
  if lane.said and since < Line.LOCKED then return "locked" end
  if since < Line.HERE then return "here" end
  return now - (lane.seenAt or -huge) < Line.HERE and "maybe" or "unknown"
end

-- Asks at once whether messages are locked (the game says that this has changed). true: they go out.
function Line:Gate() return isOpen(self, true) end

-- Sends what may go out now: call it often.
function Line:Tick()
  local now = self.now()
  for _, lane in ipairs(self.order) do
    if not idle(lane) then drop(lane, function(_, m) return m.till ~= nil and now >= m.till end) end
  end
  pump(self)
end

-- What goes out once goes out now, whatever the budget says: the last chance before a logout.
function Line:Flush()
  self.tokens = Line.BURST
  pump(self, true)
end

-- How many wait, for /oa debug.
function Line:Waiting()
  local n = 0
  for _, lane in ipairs(self.order) do for _, class in ipairs(CLASSES) do n = n + #lane[class] end end
  return n
end
