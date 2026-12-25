-- Arcade: the scores of other players: how mine are packed for them, who is asked for theirs and
-- when, what they answer, and the lists the Scores view shows (everybody, a daily's results). Pure:
-- the client is injected, so several of them can ask each other in a test.
--
-- Scores, mine or somebody else's:
--   class     "MAGE", nil when unknown
--   games     { [game] = a record of Stats.lua: w, l, d, games, run, best, last and the game's FIELDS }
--   solo      { [Solitaire variant] = { played, won, bestMoves, bestTime } } (Book.Record)
--   daily     { solved, moves, par (sums), best (moves against par), secs (the best time), all (ever solved, where
--             that is more than the results kept) }, nil: none solved
--   dailies   { [number] = { moves, secs } }
--   pro       the profile as its text (Profile.lua), nil when none is known
-- What others say is kept in db.others, by their names in small letters: the same with name, at (the
-- server's time they were heard, or known to have nothing new) and rev (0: only a daily is known).
--
-- On the wire (Protocol.lua): a client that answers a PING adds VER with its rev, a number that grows
-- with every change of its scores ("-": it does not share them). Whoever looks at scores asks those with
-- a newer rev than known (ASK) and gets STA, in parts, and DYS. A list of STA: "shove:3.2.0.1.2,k1:..."
-- with the numbers in the order of columns() below, to the base 36; what is missing is empty. A game
-- this version does not know and additional numbers are skipped, so later versions can add both.
local _, ns = ...

local Book, Deals, Hash, Protocol, Stats = ns.Book, ns.Deals, ns.Hash, ns.Protocol, ns.Stats
local Level = ns.Level
local floor, max, min = math.floor, math.max, math.min

local Others = {}
Others.__index = Others
ns.Others = Others

Others.KEEP = 60 -- players
Others.ASK_EVERY = 2 -- seconds between two asks
Others.ASK_AGAIN = 60 -- and before the same player is asked again
Others.PATIENCE = 10 -- so long an ask waits for its answer before the next player's turn
Others.FRESH = 120 -- a VER older than this no longer tells that somebody is there
Others.ANSWER_EVERY = 20 -- the same player gets an answer at most every so many seconds
local LIST = 228 -- bytes of a list in STA, DYS: the message stays below 255
local PARTS = 9

-- Packing -------------------------------------------------------------------------------------

local GAME = { "w", "l", "d", "run", "best", "last" }
local SOLO = { "played", "won", "bestMoves", "bestTime" }
local DAILY = { "solved", "moves", "par", "best", "secs", "all" }

local solo = {}
for _, v in ipairs(Book.VARIANTS) do solo[v.key] = true end

-- The numbers of an entry in their order, nil for an unknown one; which part of the scores it belongs to.
local function columns(key)
  if key == "daily" then return DAILY, "daily" elseif solo[key] then return SOLO, "solo" end
  local fields = Stats.FIELDS[key]
  if not fields then return nil end
  local list = { unpack(GAME) }
  for _, f in ipairs(fields) do list[#list + 1] = f.key end
  return list, "games"
end

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function encode(n)
  n = floor(n)
  if n < 0 then return "-" .. encode(-n) end
  local text = ""
  repeat
    text, n = DIGITS:sub(n % 36 + 1, n % 36 + 1) .. text, floor(n / 36)
  until n == 0
  return text
end

local function decode(text)
  local sign, digits = text:match("^(%-?)(%w+)$")
  if not digits or #digits > 6 then return nil end
  local n = tonumber(digits, 36)
  return n and (sign == "-" and -n or n)
end

local function entry(key, r)
  local out = {}
  for i, name in ipairs((columns(key))) do out[i] = r[name] and encode(r[name]) or "" end
  while out[#out] == "" do out[#out] = nil end
  return key .. ":" .. table.concat(out, ".")
end

-- texts joined by commas into as few lists as it takes.
local function lists(texts)
  local out = {}
  for _, text in ipairs(texts) do
    local last = out[#out]
    if last and #last + 1 + #text <= LIST then out[#out] = last .. "," .. text else out[#out + 1] = text end
  end
  return out
end

-- Scores as the lists of STA (without the dailies one by one), at least one.
function Others.Pack(scores)
  local texts = { "me:" .. (scores.class or "") }
  if scores.pro then texts[2] = "pro:" .. scores.pro end
  for _, part in ipairs({ scores.games, scores.solo, { daily = scores.daily } }) do
    local keys = {}
    for key in pairs(part) do if columns(key) then keys[#keys + 1] = key end end
    table.sort(keys)
    for _, key in ipairs(keys) do texts[#texts + 1] = entry(key, part[key]) end
  end
  return lists(texts)
end

-- { [number] = { moves, secs } } as the lists of DYS, the newest first.
function Others.PackDailies(dailies)
  local numbers, texts = {}, {}
  for number in pairs(dailies) do numbers[#numbers + 1] = number end
  table.sort(numbers, function(a, b) return a > b end)
  for i, number in ipairs(numbers) do texts[i] = string.format("%d~%d~%d", number, dailies[number].moves, dailies[number].secs) end
  return lists(texts)
end

-- Whether the numbers read can belong together; puts in what follows from them, and caps what cannot be.
local function sound(r, kind, time, key)
  for name, n in pairs(r) do if n < 0 and not (kind == "daily" and name == "best") then return false end end
  if kind == "solo" then
    r.played, r.won = r.played or 0, r.won or 0
    return r.played > 0 and r.won <= r.played
  elseif kind == "daily" then
    if r.all then r.all = max(r.solved or 0, min(r.all, ns.Daily.Number(time))) end -- one a day
    return (r.solved or 0) > 0 and r.moves ~= nil and r.par ~= nil and r.best ~= nil and r.secs ~= nil
  end
  r.w, r.l, r.d, r.run, r.best = r.w or 0, r.l or 0, r.d or 0, r.run or 0, r.best or 0
  r.games = r.w + r.l + r.d
  r.last = r.last and min(r.last, time)
  r.xp = r.xp and min(r.xp, Level.Credit(key, r))
  return r.games > 0
end

-- The scores out of all lists of an answer; what cannot be is left out. time: now.
function Others.Unpack(parts, time)
  local scores = { games = {}, solo = {} }
  for text in (table.concat(parts, ",") .. ","):gmatch("([^,]*),") do
    local key, rest = text:match("^(%w+):(.*)$")
    local names, kind = nil, nil
    if key == "me" then scores.class = rest:match("^%u+$") and #rest <= 12 and rest or nil
    elseif key == "pro" then scores.pro = ns.Profile.Read(rest) and rest or nil
    elseif key then names, kind = columns(key) end
    if names then
      local r, i, whole = {}, 0, true
      for digits in (rest .. "."):gmatch("([^%.]*)%.") do
        i = i + 1
        if names[i] and digits ~= "" then
          r[names[i]] = decode(digits)
          whole = whole and r[names[i]] ~= nil
        end
      end
      if whole and sound(r, kind, time, key) then
        if kind == "daily" then scores.daily = r else scores[kind][key] = r end
      end
    end
  end
  return scores
end

-- A result in a daily when it is one; today: the newest number there can be.
local function result(today, number, moves, secs)
  number, moves, secs = tonumber(number), tonumber(moves), tonumber(secs)
  if not number or not moves or not secs or number < 1 or number > today or number % 1 ~= 0 or moves < 1 or moves > 99999 or secs < 0 or secs > 999999 then return nil end
  return number, { moves = floor(moves), secs = floor(secs) }
end

-- { [number] = { moves, secs } } out of a list of DYS.
function Others.UnpackDailies(list, today)
  local dailies = {}
  for text in (list .. ","):gmatch("([^,]*),") do
    local number, r = result(today, text:match("^(%d+)~(%d+)~(%d+)"))
    if number then dailies[number] = r end
  end
  return dailies
end

-- Mine -------------------------------------------------------------------------------------------

-- What all dailies come to, nil when there are none.
function Others.DailyTotals(dailies)
  local t = { solved = 0, moves = 0, par = 0 }
  for number, r in pairs(dailies) do
    local _, par = Deals.Daily(number)
    t.solved, t.moves, t.par = t.solved + 1, t.moves + r.moves, t.par + par
    t.best, t.secs = min(t.best or r.moves - par, r.moves - par), min(t.secs or r.secs, r.secs)
  end
  return t.solved > 0 and t or nil
end

-- My scores: the Stats, and Solitaire's results out of the Book. pro: my profile as its text (optional).
function Others.Mine(stats, class, pro)
  local s = { class = class, pro = pro, games = {}, solo = {}, dailies = Book.Dailies() }
  for _, key in ipairs(stats:Keys()) do
    local r = stats:Of(key)
    if r.games > 0 then s.games[key] = r end
  end
  for _, v in ipairs(Book.VARIANTS) do
    local r = Book.Record(v.key)
    if r.played > 0 then s.solo[v.key] = r end
  end
  s.daily = Others.DailyTotals(s.dailies)
  local all = Book.DailiesSolved()
  if s.daily and all > s.daily.solved then s.daily.all = all end
  return s
end

-- Asking and answering --------------------------------------------------------------------------

local function kept(db)
  if type(db.others) ~= "table" then db.others = {} end
  for key, e in pairs(db.others) do
    if type(e) ~= "table" or type(e.name) ~= "string" or type(e.at) ~= "number" or type(e.rev) ~= "number"
      or type(e.games) ~= "table" or type(e.solo) ~= "table" or type(e.dailies) ~= "table" then
      db.others[key] = nil
    else
      if e.pro ~= nil and (type(e.pro) ~= "string" or not ns.Profile.Read(e.pro)) then e.pro = nil end
      for game, r in pairs(e.games) do if type(r) ~= "table" or not r.w or not r.games then e.games[game] = nil end end
    end
  end
  return db.others
end

-- opts: db (OmnyArcadeDB; kept in it: others, and share = { hash, rev } of mine), now() (seconds),
-- time() (the server's), today() (the daily's number), mine() (my scores), share() (whether others may
-- have them), send(target, key, text) (a whisper that can wait; an unsent one of the same key is replaced).
function Others.New(opts)
  local self = setmetatable({ db = opts.db, players = kept(opts.db), now = opts.now, time = opts.time, today = opts.today, mine = opts.mine,
    share = opts.share, out = opts.send, asked = {}, answered = {}, parts = {}, looked = {} }, Others)
  self.heard = {} -- by name: { pong (when it came), rev ("-" or a number), at (when that came), name }
  return self
end

function Others:_send(target, key, ...) self.out(target, key .. ":" .. target:lower(), Protocol.Encode(...)) end

function Others:_heard(name)
  local h = self.heard[name:lower()] or {}
  self.heard[name:lower()], h.name = h, name
  return h
end

-- The number of my scores as they are now. It is the time of the change, so it also grows when the
-- saved data were lost in between.
function Others:Rev(scores)
  scores = scores or self.mine()
  local hash = Hash.Of(table.concat(Others.Pack(scores), ",") .. "|" .. table.concat(Others.PackDailies(scores.dailies), ","))
  local share = type(self.db.share) == "table" and self.db.share or {}
  if share.hash ~= hash then
    share.hash, share.rev = hash, max((tonumber(share.rev) or 0) + 1, floor(self.time()))
    self.db.share = share
  end
  return share.rev
end

-- After a PONG: my version and the number of my scores.
function Others:SendVersion(target, version)
  self:_send(target, "VER", "VER", version, self.share() and string.format("%d", self:Rev()) or "-")
end

local function whole(text, limit)
  local n = text:match("^%d+$") and #text <= 10 and tonumber(text)
  return n and n <= limit and n or nil
end
local REV_MAX = 9999999999

-- name answered a PING; a VER follows when it is 0.6.0 or newer.
function Others:HeardPong(name) self:_heard(name).pong = self.now() end

function Others:HeardVersion(name, rev)
  local h, key = self:_heard(name), name:lower()
  local n = whole(rev, REV_MAX)
  if rev ~= "-" and not n then return end
  h.rev, h.at = n or "-", self.now()
  if not n then self.players[key] = nil -- they do not want to be seen any more
  elseif self.players[key] and self.players[key].rev == n then self.players[key].at = self.time() end
end

local function newest(a, b) return a.at > b.at end

-- Everybody kept, the one heard last first.
function Others:List()
  local list = {}
  for _, e in pairs(self.players) do list[#list + 1] = e end
  table.sort(list, newest)
  return list
end

function Others:_entry(name)
  local e = self.players[name:lower()]
  if not e then
    e = { name = name, at = self.time(), rev = 0, games = {}, solo = {}, dailies = {} }
    self.players[name:lower()] = e
    local list = self:List()
    for i = Others.KEEP + 1, #list do self.players[list[i].name:lower()] = nil end
  end
  return e
end

-- What is known of name's scores, nil: nothing.
function Others:Get(name) return self.players[name:lower()] end

-- The next question, if it is time for one. Call it often while somebody looks at scores.
function Others:Ask()
  local now = self.now()
  if now - (self.askAt or -100) < Others.ASK_EVERY then return end
  local waits = self.waiting and self.asked[self.waiting]
  if waits and not waits.done and now - waits.at < Others.PATIENCE then return end
  local best, who
  for key, h in pairs(self.heard) do
    local known, asked = self.players[key], self.asked[key]
    if type(h.rev) == "number" and h.rev > (known and known.rev or 0) and now - h.at < Others.FRESH
      and (not asked or now - asked.at >= (asked.done and Others.ANSWER_EVERY or Others.ASK_AGAIN)) then
      local since = self.looked[key] and math.huge or asked and -asked.at or 0 -- looked up first, then who was never asked
      if not best or since > best or (since == best and key < who) then best, who = since, key end
    end
  end
  if not who then return end
  self.askAt, self.waiting, self.asked[who], self.parts[who] = now, who, { at = now }, nil
  local known = self.players[who]
  self:_send(self.heard[who].name, "ASK", "ASK", string.format("%d", known and known.rev or 0))
end

local receive = {}

-- A whisper ASK, STA or DYS.
function Others:Receive(from, msgType, f)
  if receive[msgType] then receive[msgType](self, from, f) end
end

function receive.ASK(self, from, f)
  local rev, key, now = whole(f[1], REV_MAX), from:lower(), self.now()
  if not rev or not self.share() or now - (self.answered[key] or -100) < Others.ANSWER_EVERY then return end
  local scores = self.mine()
  local mine = self:Rev(scores)
  if rev == mine then return end
  self.answered[key] = now
  local parts, dailies = Others.Pack(scores), Others.PackDailies(scores.dailies)
  for i, part in ipairs(parts) do self:_send(from, "STA" .. i, "STA", string.format("%d", mine), i, #parts, part) end
  for i = 1, rev > 0 and min(1, #dailies) or #dailies do self:_send(from, "DYS" .. i, "DYS", dailies[i]) end -- the newest are enough for who has the rest
end

function receive.STA(self, from, f)
  local key = from:lower()
  local rev, part, parts = whole(f[1], REV_MAX), whole(f[2], PARTS), whole(f[3], PARTS)
  if not self.asked[key] or not rev or not part or not parts or part < 1 or part > parts then return end
  local got = self.parts[key]
  if not got or got.rev ~= rev or got.parts ~= parts then
    got = { rev = rev, parts = parts, lists = {} }
    self.parts[key] = got
  end
  got.lists[part] = f[4]
  for i = 1, parts do if not got.lists[i] then return end end
  local e, scores = self:_entry(from), Others.Unpack(got.lists, self.time())
  e.name, e.rev, e.at, e.class, e.games, e.solo, e.daily, e.pro = from, rev, self.time(), scores.class or e.class, scores.games, scores.solo, scores.daily, scores.pro
  self.asked[key].done, self.parts[key] = true, nil
end

function receive.DYS(self, from, f)
  if not self.asked[from:lower()] then return end
  local e = self:_entry(from)
  for number, r in pairs(Others.UnpackDailies(f[1], self.today())) do e.dailies[number] = r end
end

-- name solved the daily number (DAY after a PONG).
function Others:HeardDaily(name, number, moves, secs)
  local n, r = result(self.today(), number, moves, secs)
  if n then self:_entry(name).dailies[n] = r end
end

-- Asks a player anywhere whether there is an Omny Arcade; the rest comes with Ask.
function Others:LookUp(name)
  self.looked[name:lower()] = self.now()
  self:_send(name, "PING", "PING")
end

local ANSWER, VERSION = 10, 8 -- seconds a PONG may take, and the VER after it (it goes out when the line is free)

-- What there is to say about a player: "known", "asking", "hidden" (does not share), "old" (a version
-- before 0.6.0), "silent" (was looked up, no answer) or "none" (never asked).
function Others:State(name)
  local key, now = name:lower(), self.now()
  local h, known, looked = self.heard[key], self.players[key], self.looked[key]
  if known and known.rev > 0 then return "known" end
  if h and h.rev then return h.rev == "-" and "hidden" or now - h.at < Others.FRESH and "asking" or "silent" end
  if h and h.pong then return now - h.pong < VERSION and "asking" or "old" end
  if looked then return now - looked < ANSWER and "asking" or "silent" end
  return "none"
end

-- Lists for the view ------------------------------------------------------------------------------

-- Everybody there is to compare with: me, then the group's members with Omny Arcade ({ name, class }),
-- then whoever was heard before. Each { me, name, class, group (in it), scores (nil: none known), at, state }.
function Others:Everybody(members)
  local mine = self.mine()
  local list, has = { { me = true, class = mine.class, scores = mine } }, {}
  for _, member in ipairs(members) do
    local e = self:Get(member.name)
    has[member.name:lower()] = true
    list[#list + 1] = { name = member.name, class = member.class, group = true, scores = e, at = e and e.at, state = self:State(member.name) }
  end
  for _, e in ipairs(self:List()) do
    if not has[e.name:lower()] then list[#list + 1] = { name = e.name, class = e.class, scores = e, at = e.at, state = self:State(e.name) } end
  end
  return list
end

-- Sorts rows by get(row), the largest first when down; rows without a value come last, alike ones by name(row).
function Others.Sort(rows, get, down, name)
  table.sort(rows, function(a, b)
    local x, y = get(a), get(b)
    if x ~= y then
      if x == nil or y == nil then return y == nil end
      if down then return x > y end
      return x < y
    end
    local m, n = name(a):lower(), name(b):lower()
    return m < n
  end)
end

-- The results of a daily, the best first: { player (of Everybody), place, moves, secs }. Until I have solved
-- it there are none, only the number of those who have.
function Others.DailyRows(list, number)
  local rows, solved, others = {}, false, 0
  for _, player in ipairs(list) do
    local r = player.scores and player.scores.dailies[number]
    if r then
      rows[#rows + 1] = { player = player, moves = r.moves, secs = r.secs }
      if player.me then solved = true else others = others + 1 end
    end
  end
  if not solved then return {}, others end
  table.sort(rows, function(a, b)
    if a.moves ~= b.moves then return a.moves < b.moves end
    if a.secs ~= b.secs then return a.secs < b.secs end
    return (a.player.name or "") < (b.player.name or "")
  end)
  for i, r in ipairs(rows) do
    local before = rows[i - 1]
    r.place = before and before.moves == r.moves and before.secs == r.secs and before.place or i
  end
  return rows, others
end

-- My scores beside somebody's, line by line: { key (of the game), head (the first line of it), name, mine,
-- theirs, kind, better ("mine" or "theirs") }. kind: "of" (the numbers are { part, whole }), "clock" (seconds), "par"
-- (moves against par), "average" (the same), nil: a plain number. keys: the games in their order.
function Others.Versus(mine, theirs, keys)
  local rows = {}
  local function line(key, name, a, b, kind, keep)
    if a == nil and b == nil then return end
    local x, y, better = a, b, nil
    if kind == "of" then x, y = a and a.whole > 0 and a.part / a.whole, b and b.whole > 0 and b.part / b.whole end
    if x and y and x ~= y and (keep == "min" or keep == "max") then better = (x < y) == (keep == "min") and "mine" or "theirs" end
    rows[#rows + 1] = { key = key, head = (not rows[1] or rows[#rows].key ~= key) or nil, name = name, mine = a, theirs = b, kind = kind, better = better }
  end
  local function both(key, name, a, b, get, kind, keep) line(key, name, a and get(a), b and get(b), kind, keep) end
  local function number(field) return function(r) return r[field] end end
  local function share(part, whole) return function(r) return { part = r[part], whole = r[whole] } end end
  for _, key in ipairs(keys) do
    local a, b = mine.games[key], theirs.games[key]
    both(key, "Won", a, b, share("w", "games"), "of", "max")
    both(key, "Most wins in a row", a, b, number("best"), nil, "max")
    for _, f in ipairs(Stats.Shown(key)) do both(key, f.name, a, b, number(f.key), f.clock and "clock" or nil, f.keep) end
  end
  for _, v in ipairs(Book.VARIANTS) do
    local a, b = mine.solo[v.key], theirs.solo[v.key]
    both(v.key, "Solved", a, b, share("won", "played"), "of", "max")
    both(v.key, "Fewest moves", a, b, number("bestMoves"), nil, "min")
    both(v.key, "Best time", a, b, number("bestTime"), "clock", "min")
  end
  local a, b = mine.daily, theirs.daily or Others.DailyTotals(theirs.dailies or {})
  both("daily", "Solved", a, b, number("solved"))
  both("daily", "Average to par", a, b, function(t) return (t.moves - t.par) / t.solved end, "average", "min")
  both("daily", "Best to par", a, b, number("best"), "par", "min")
  both("daily", "Best time", a, b, number("secs"), "clock", "min")
  return rows
end

-- "2 h ago".
function Others.Ago(secs)
  if secs < 60 then return "now" elseif secs < 3600 then return floor(secs / 60) .. " m ago"
  elseif secs < 86400 then return floor(secs / 3600) .. " h ago" end
  return floor(secs / 86400) .. " d ago"
end
