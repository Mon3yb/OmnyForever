-- InstaYoink: looted currency for the Feed (pure), the Reals among it. The
-- client tells one arrival twice (LootBoss's Exports, SPEC ## Findings: a
-- Real gives CHAT_MSG_CURRENCY, then CURRENCY_DISPLAY_UPDATE with the
-- currency ID and its change, while the loot window is still open, 0-1 s
-- apart; Baron Rivendare's two Reals are one "x2" message and one change of
-- 2). Both are read, so a client that sends only one of them (or writes the
-- message in a way not read) still shows it; the Arrivals keep the second
-- telling of the same arrival from becoming a second Toast.
local _, ns = ...

local Currency = {}
ns.Currency = Currency

-- Seconds within which the other telling of an arrival is the same arrival.
Currency.SAME = 2
-- Seconds after a loot window closed in which a change of a currency still
-- counts as looted (LootBoss's REAL_GRACE; the Exports never needed it).
Currency.GRACE = 5

local CAPTURES = { s = "(.+)", d = "(%d+)" }

-- A currency link ("|cnIQ2:|Hcurrency:3469|h[Tarnished Undermine Real]|h|r",
-- also with a |cffRRGGBB colour or none) and what follows it.
local LINK = "(|c[^|]*|Hcurrency:%d+[^|]*|h.-|h|r)"
local BARE = "(|Hcurrency:%d+[^|]*|h.-|h)"

-- What the player's own currency message `text` says: { id, link, count }
-- (count 1 when the text names none); nil for any other message. `formats`:
-- the client's texts ("You receive currency: %s x%d.", "...: %s."), the
-- longest tried first so the shorter one does not swallow the count. A
-- message none of them reads (Forever's "You receive currency: [Tarnished
-- Undermine Real]x1", LootBoss's Log) is read by its link and an "x<count>"
-- right after it (CHAT_MSG_CURRENCY only tells the player's own).
function Currency.Read(text, formats)
  if type(text) ~= "string" then return nil end
  formats = type(formats) == "table" and formats or {}
  local sorted = {}
  for _, f in ipairs(formats) do if type(f) == "string" then sorted[#sorted + 1] = f end end
  table.sort(sorted, function(a, b) return #a > #b end)
  for _, format in ipairs(sorted) do
    local pattern, letters = ns.ClientText.Pattern(format, CAPTURES)
    local found = { text:match("^" .. pattern .. "$") }
    if found[1] then
      local read = { count = 1 }
      for i, letter in ipairs(letters) do
        if letter == "s" then read.link = found[i] else read.count = tonumber(found[i]) or 1 end
      end
      -- Only a whole link: "%s." also matches "<link>x2." with the "x2" in
      -- the link (greedy), which the reader below gets right.
      local whole = read.link and (read.link:match("^" .. LINK .. "$") or read.link:match("^" .. BARE .. "$"))
      read.id = whole and tonumber(whole:match("|Hcurrency:(%d+)"))
      if read.id then return read end
    end
  end
  local link, rest = text:match(LINK .. "(.*)$")
  if not link then link, rest = text:match(BARE .. "(.*)$") end
  local id = link and tonumber(link:match("|Hcurrency:(%d+)"))
  if not id then return nil end
  return { id = id, link = link, count = tonumber(rest:match("^%s*[xX]%s*(%d+)")) or 1 }
end

-- Whether a currency change now counts as looted: a loot window is open
-- (`open`), or one closed at `closedAt` less than GRACE seconds before `now`.
function Currency.Looting(open, closedAt, now)
  if open then return true end
  return type(closedAt) == "number" and type(now) == "number" and now - closedAt <= Currency.GRACE
end

-- The arrivals of the last SAME seconds, each told by "chat" or "update".
local Arrivals = {}
Currency.Arrivals = Arrivals
local Methods = {}
Methods.__index = Methods

function Arrivals.New() return setmetatable({ told = {} }, Methods) end

-- `count` of currency `id` arrived at `now`, told by `source` ("chat" or
-- "update"): true for a new arrival (a Toast), false when it is one the
-- other source told already in the last SAME seconds (the same ID and count,
-- else the same ID: a count read wrong is still the same arrival). Each
-- telling is matched once: two Reals in a row are two arrivals.
function Methods:Arrive(source, id, count, now)
  now = type(now) == "number" and now or 0
  for i = #self.told, 1, -1 do
    if now - self.told[i].at > Currency.SAME then table.remove(self.told, i) end
  end
  local match
  for pass = 1, 2 do
    for i, t in ipairs(self.told) do
      if not match and t.source ~= source and t.id == id and (pass == 2 or t.count == count) then match = i end
    end
  end
  if match then
    table.remove(self.told, match)
    return false
  end
  self.told[#self.told + 1] = { source = source, id = id, count = count, at = now }
  return true
end
