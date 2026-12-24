-- NeedyGreedy: a Roll Session (pure): the Chat Rolls made for one item from
-- its start to its end, which of them count, which do not and why. Rules:
-- 1-100 is Main, 1-99 (or 1-50, or none) is Off, any Main beats any Off; a
-- player's first valid Chat Roll counts and no later one does; nothing after
-- the end counts. What does not count stays with its Issue. The player may
-- decide otherwise by hand (Session:Toggle), but never for a wrong range: its
-- number cannot be compared. The best number shared by several is a tie,
-- settled by a Tie-break only they may roll in. Plain data only, so that a
-- session is kept over a /reload as it is.
local _, ns = ...

local RollSession = {}
ns.RollSession = RollSession

RollSession.MAIN = 100
RollSession.OFFS = { false, 99, 50 }
RollSession.TIMES = { 0, 15, 30, 60 }
RollSession.TIE_SECONDS = 15 -- a Tie-break's time, when the session has one
RollSession.COUNT = 3 -- the last seconds, counted down (3, 2, 1)
RollSession.EARLY = 15 -- seconds before the start whose rolls are shown as made too early
RollSession.KEEP = 900 -- seconds a session is taken up again after a /reload

local Session = {}
Session.__index = Session

local function valid(list, value, default)
  for _, v in ipairs(list) do if v == value then return v end end
  return default
end

-- The rules kept in db (NeedyGreedyDB.chatRolls), junk dropped: { off = 99, 50 or false, seconds,
-- countdown (3, 2, 1 in chat too) }.
function RollSession.Rules(stored)
  stored = type(stored) == "table" and stored or {}
  return { off = valid(RollSession.OFFS, stored.off, 99), seconds = valid(RollSession.TIMES, stored.seconds, 30),
    countdown = stored.countdown ~= false }
end

-- opts: { item (link or nil), off (99, 50 or false), seconds (0: until stopped), announce }.
function RollSession.New(opts, now)
  local seconds = opts.seconds or 0
  return setmetatable({
    item = opts.item, off = opts.off or false, seconds = seconds, announce = opts.announce == true,
    startedAt = now, endsAt = seconds > 0 and now + seconds or nil, open = true, round = 1, rolls = {},
  }, Session)
end

-- A session from the saved variables; nil when it is none, or too old.
function RollSession.Restore(data, now)
  if type(data) ~= "table" or type(data.rolls) ~= "table" or type(data.startedAt) ~= "number" then return nil end
  if data.startedAt > now or now - data.startedAt > RollSession.KEEP then return nil end
  return setmetatable(data, Session)
end

-- The roll of `key` that counts in this round, or nil.
function Session:Counting(key)
  for _, r in ipairs(self.rolls) do if r.key == key and not r.issue then return r end end
end

local function kindOf(self, chatRoll)
  if chatRoll.low ~= 1 then return nil end
  if chatRoll.high == RollSession.MAIN then return "Main" end
  if self.off and chatRoll.high == self.off then return "Off" end
end

-- Takes in a Chat Roll. member: { name, class } of who made it, nil when it
-- is nobody of the group; unclear: true when several share the name in chat;
-- unsure: true when the group could not be read whole (then nobody is an
-- outsider); early: true for one made just before the start. Returns the entry { key, name, class, roll, low, high, kind, issue }.
function Session:Add(chatRoll, member, now, unclear, unsure, early)
  self:Tick(now)
  local name = member and member.name or chatRoll.name
  local r = { key = name:lower(), name = name, class = member and member.class, roll = chatRoll.roll, low = chatRoll.low,
    high = chatRoll.high, kind = kindOf(self, chatRoll) }
  local before = self:Counting(r.key)
  if not r.kind then r.issue = "range"
  elseif early then r.issue = "early"
  elseif not self.open then r.issue = "late"
  elseif unclear then r.issue = "unclear"
  elseif not member and not unsure then r.issue = "outsider"
  elseif self.tied and not self.tied[r.key] then r.issue = "notied"
  elseif before then r.issue = before.kind == r.kind and "again" or "both"
  else
    -- Taken out by hand: a new try stays out as well, until counted by hand.
    for _, other in ipairs(self.rolls) do if other.key == r.key and other.issue == "removed" then r.issue = "again" end end
  end
  self.rolls[#self.rolls + 1] = r
  return r
end

-- Whether Toggle does something for a roll: "out" (it counts), "in", or nil.
function Session:CanToggle(r)
  if not r.issue then return "out" end
  return r.issue ~= "range" and "in" or nil
end

-- By hand: a counting roll no longer counts; one that did not does, in place
-- of the player's other one.
function Session:Toggle(r)
  local can = self:CanToggle(r)
  if can == "out" then r.issue = "removed"
  elseif can == "in" then
    local before = self:Counting(r.key)
    if before then before.issue = "replaced" end
    r.issue = nil
  end
  return can ~= nil
end

function Session:Close() self.open = false end

-- Stops with a countdown; the second time, or with less time left, at once.
function Session:CountDown(now)
  if not self.open then return end
  if self.endsAt and self.endsAt - now <= RollSession.COUNT then return self:Close() end
  self.endsAt = now + RollSession.COUNT
end

-- The seconds left while it counts down (3, 2, 1), else nil.
function Session:Counted(now)
  local left = self.open and self.endsAt and math.ceil(self.endsAt - now)
  if left and left >= 1 and left <= RollSession.COUNT then return left end
end

-- The same, but each number only once: the moment to say it.
function Session:NextCount(now)
  local n = self:Counted(now)
  if not n or n == self.said then return nil end
  self.said = n
  return n
end

-- Ends a session whose time is up; true when it did just now.
function Session:Tick(now)
  if self.open and self.endsAt and now >= self.endsAt then
    self:Close()
    return true
  end
  return false
end

-- The counting rolls of a kind ("Main", "Off"), highest first, equal ones as they came.
function Session:Standing(kind)
  local list = {}
  for i, r in ipairs(self.rolls) do
    if not r.issue and r.kind == kind then list[#list + 1] = { r = r, i = i } end
  end
  table.sort(list, function(a, b)
    if a.r.roll ~= b.r.roll then return a.r.roll > b.r.roll end
    return a.i < b.i
  end)
  for i, e in ipairs(list) do list[i] = e.r end
  return list
end

-- The rolls that do not count, in the order they came.
function Session:Issues()
  local list = {}
  for _, r in ipairs(self.rolls) do if r.issue then list[#list + 1] = r end end
  return list
end

-- The rolls in front: one, several (a tie) or none.
function Session:Leaders()
  local list = self:Standing("Main")
  if #list == 0 then list = self:Standing("Off") end
  local best = {}
  for _, r in ipairs(list) do if r.roll == list[1].roll then best[#best + 1] = r end end
  return best
end

-- Starts the next round for those in front only, all with 1-100. False without a tie.
function Session:TieBreak(now)
  local leaders = self:Leaders()
  if self.open or #leaders < 2 then return false end
  self.tied, self.tiedNames, self.tiedWith = {}, {}, leaders[1].roll
  for i, r in ipairs(leaders) do
    self.tied[r.key] = true
    self.tiedNames[i] = { key = r.key, name = r.name, class = r.class }
  end
  self.off, self.rolls, self.round, self.open, self.said = false, {}, self.round + 1, true, nil
  if self.seconds > 0 then self.seconds = RollSession.TIE_SECONDS end
  self.startedAt, self.endsAt = now, self.seconds > 0 and now + self.seconds or nil
  return true
end

-- Who of the roster (in a Tie-break: of the tied) has not rolled yet (a wrong
-- range or a roll before the start is none): { missing = { member }, rolled, total }.
function Session:Turnout(roster)
  local rolled = {}
  for _, r in ipairs(self.rolls) do if r.issue ~= "range" and r.issue ~= "early" then rolled[r.key] = true end end
  local out = { missing = {}, rolled = 0, total = 0 }
  for _, m in ipairs(self.tiedNames or roster) do
    out.total = out.total + 1
    if rolled[m.name:lower()] then out.rolled = out.rolled + 1 else out.missing[#out.missing + 1] = m end
  end
  return out
end

-- Texts -----------------------------------------------------------------------------------

local ISSUE = { early = "before the start", late = "too late", outsider = "not in your group", unclear = "name fits several", notied = "not in the tie-break",
  again = "rolled again", both = "rolled main and off", removed = "taken out", replaced = "replaced" }

function RollSession.IssueText(r)
  if r.issue == "range" then return "wrong range " .. r.low .. "-" .. r.high end
  return ISSUE[r.issue]
end

-- "/roll 100 main, /roll 99 off".
function Session:RulesText()
  if self.off then return "/roll " .. RollSession.MAIN .. " main, /roll " .. self.off .. " off" end
  return "/roll " .. RollSession.MAIN
end

local CHAT_MAX = 255 -- bytes of one chat line

local function names(list, max)
  local parts = {}
  for i, r in ipairs(list) do
    if i > max then parts[#parts + 1] = "+" .. (#list - max) break end
    parts[#parts + 1] = r.name
  end
  return table.concat(parts, ", ")
end

-- A line for chat with the item's link, without the item when it gets too long.
local function line(with, without, item)
  local text = item and with:gsub("ITEM", function() return item end) or without
  return #text <= CHAT_MAX and text or without
end

function Session:StartLine()
  local time = self.seconds > 0 and (" - " .. self.seconds .. " s") or ""
  if self.tied then
    local who = names(self.tiedNames, 6) .. ": tied with " .. self.tiedWith .. ", please /roll " .. RollSession.MAIN .. " again" .. time
    return line("ITEM - " .. who, who, self.item)
  end
  local rules = self:RulesText() .. time
  return line("Roll for ITEM: " .. rules, "Roll now: " .. rules, self.item)
end

-- nil without a single Winner.
function Session:WinnerLine()
  local best = self:Leaders()
  if #best ~= 1 then return nil end
  local r = best[1]
  local with = r.roll .. (self.off and (r.kind == "Main" and " (main)" or " (off)") or "")
  return line(r.name .. " wins ITEM with " .. with, r.name .. " wins with " .. with, self.item)
end
