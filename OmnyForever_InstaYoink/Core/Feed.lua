-- InstaYoink: the Feed (pure), its Toasts newest on top.
local _, ns = ...

local Feed = {}
ns.Feed = Feed

Feed.LIFE = 10 -- seconds a Toast shows at full strength, by default (the Toast time of the Feed look)
Feed.FADE = 0.5 -- seconds it then fades
Feed.FLASH = 0.4 -- seconds of the accent flash of a Merge
Feed.MAX = 6 -- Toasts at most, by default (Max Toasts of the Feed look)

-- Whether an item of `quality` shows with the minimum quality `min` (an
-- item whose quality is not known shows).
function Feed.Shows(quality, min)
  return type(quality) ~= "number" or quality >= (min or 0)
end

-- The item qualities by their link colours (poor ... legendary).
local LINK_COLORS = { ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5 }

-- An item's (or a currency's) quality from its link's colour, nil when it
-- has none we know: |cffRRGGBB, or the newer |cnIQ<quality>: (Forever's
-- currency links).
function Feed.LinkQuality(link)
  if type(link) ~= "string" then return nil end
  local q = tonumber(link:match("^|cnIQ(%d+):"))
  if q then return q end
  local hex = link:match("^|c%x%x(%x%x%x%x%x%x)")
  return hex and LINK_COLORS[hex:lower()] or nil
end

-- Pushed items ("You receive item"): the client says this of what comes out
-- of an opened box, but also of a bought item, a quest reward, a trade and
-- mail. A Handover knows whether a window that hands items over is open or
-- closed less than GRACE seconds ago (the message can come after it): only
-- then a pushed item is not the Feed's.
local Handover = {}
Handover.__index = Handover
Feed.Handover = Handover
Handover.GRACE = 2

-- The windows by the events that open (true) and close (false) them.
-- QUEST_COMPLETE is the quest window with the reward to take.
Handover.EVENTS = {
  MERCHANT_SHOW = { "merchant", true }, MERCHANT_CLOSED = { "merchant", false },
  TRADE_SHOW = { "trade", true }, TRADE_CLOSED = { "trade", false },
  MAIL_SHOW = { "mail", true }, MAIL_CLOSED = { "mail", false },
  QUEST_COMPLETE = { "quest", true }, QUEST_FINISHED = { "quest", false }, QUEST_TURNED_IN = { "quest", false },
}

function Handover.New() return setmetatable({ open = {} }, Handover) end

-- One of EVENTS happened at `now` (seconds, nil when not known). A close
-- without its open counts for nothing (QUEST_FINISHED closes every quest
-- window), but a turned-in quest always does.
function Handover:Event(event, now)
  local e = Handover.EVENTS[event]
  if not e then return end
  local window, opens = e[1], e[2]
  if not opens and (self.open[window] or event == "QUEST_TURNED_IN") then self.closedAt = now end
  self.open[window] = opens or nil
end

-- What hands items over at `now`: the open window's name, "closed" just
-- after one closed, nil for none (a pushed item came out of a box).
function Handover:Source(now)
  local window = next(self.open)
  if window then return window end
  if now and self.closedAt and now - self.closedAt < Handover.GRACE then return "closed" end
end

local Methods = {}
Methods.__index = Methods

-- A Feed with the Toast time `opts.life` (seconds) and Max Toasts `opts.max`
-- (both optional: Feed.LIFE, Feed.MAX).
function Feed.New(opts)
  opts = opts or {}
  return setmetatable({ toasts = {}, life = opts.life or Feed.LIFE, max = opts.max or Feed.MAX }, Methods)
end

-- The key two looted items Merge by: the item part of the link (the same
-- item with another random suffix is another item), else the link.
local function keyOf(link, id)
  return type(link) == "string" and link:match("item:[%-%d:]+") or link or id
end

local function find(self, kind, key)
  for _, t in ipairs(self.toasts) do
    if t.kind == kind and t.key == key then return t end
  end
end

local function restart(self, t)
  t.age, t.flash, t.life = 0, Feed.FLASH, self.life
end

-- Seconds left until a Toast is gone (a BoP hint: never, while it lasts).
local function left(t)
  if not t.life then return math.huge end
  return t.life + Feed.FADE - t.age
end

-- Past Max Toasts the Toast closest to its end goes, one after the other
-- (of equals the lowest; a BoP hint only when there are nothing but hints).
local function trim(self)
  while #self.toasts > self.max do
    local worst
    for i, other in ipairs(self.toasts) do
      if not worst or left(other) <= left(self.toasts[worst]) then worst = i end
    end
    if self.toasts[worst] == self.hovered then self.hovered = nil end
    table.remove(self.toasts, worst)
  end
end

-- Puts t on top (and trims).
local function add(self, t)
  table.insert(self.toasts, 1, t)
  trim(self)
  return t
end

-- The Toast time (seconds a new Toast shows at full strength; one already
-- shown keeps its own until it Merges) and Max Toasts (a lower one pushes
-- out the Toasts closest to their end at once).
function Methods:Life() return self.life end
function Methods:SetLife(seconds) if type(seconds) == "number" and seconds > 0 then self.life = seconds end end
function Methods:Max() return self.max end
function Methods:SetMax(n)
  if type(n) ~= "number" or n < 1 then return end
  self.max = math.floor(n)
  trim(self)
end

-- The oldest BoP hint that still lasts whose `field` is `value` (nil: none).
local function lastingHint(self, field, value)
  if value == nil then return nil end
  for i = #self.toasts, 1, -1 do
    local t = self.toasts[i]
    if t.kind == "hint" and not t.life and t[field] == value then return t end
  end
end

-- The hint fades from now on.
local function finish(t)
  if t and not t.life then t.life = t.age end
end

-- A looted item: { link, id, quality, count, vendor (what a vendor pays for
-- one, nil when not known), ah (its auction price for one, nil: none),
-- verdict (DustBuster's: "AH", "vendor", "DE"; nil: none) }. Merges into its Toast while that shows; a
-- BoP hint of the same item (the oldest) fades: it was taken. Returns the Toast.
function Methods:Item(item)
  local key = keyOf(item.link, item.id)
  finish(lastingHint(self, "key", key))
  local t = find(self, "item", key)
  if t then
    t.count = t.count + (item.count or 1)
    restart(self, t)
    return t
  end
  t = { kind = "item", key = key, link = item.link, id = item.id, quality = item.quality, count = item.count or 1,
    vendor = item.vendor, ah = item.ah, verdict = item.verdict, age = 0, flash = 0, life = self.life }
  return add(self, t)
end

-- Looted money (copper): one Toast, Merged into while it shows.
function Methods:Money(copper)
  local t = find(self, "money", "money")
  if t then
    t.copper = t.copper + copper
    restart(self, t)
    return t
  end
  return add(self, { kind = "money", key = "money", copper = copper, age = 0, flash = 0, life = self.life })
end

-- Looted currency: { id, link, name, quality, icon, count, total (how much
-- the player has now, nil: not known) }. Merges into its Toast while that
-- shows (the count adds up, the newest total). Returns the Toast.
function Methods:Currency(c)
  local key = "currency:" .. tostring(c.id)
  local t = find(self, "currency", key)
  if t then
    t.count = t.count + (c.count or 1)
    if c.total ~= nil then t.total = c.total end
    restart(self, t)
    return t
  end
  return add(self, { kind = "currency", key = key, id = c.id, link = c.link, name = c.name, quality = c.quality,
    icon = c.icon, count = c.count or 1, total = c.total, age = 0, flash = 0, life = self.life })
end

-- How much of currency `id` the player has now (CURRENCY_DISPLAY_UPDATE):
-- its Toast shows it. Whether any changed.
function Methods:CurrencyTotal(id, total)
  if type(total) ~= "number" then return false end
  local t = find(self, "currency", "currency:" .. tostring(id))
  if not t or t.total == total then return false end
  t.total = total
  return true
end

-- A BoP item Left Behind in the open loot window: { slot, link, id, quality,
-- life }. Its hint never fades and never Merges (one per slot) until the
-- item is taken (Taken, Item) or the window closes (Closed). A sample hint
-- (/yoink test) has no slot and a `life` in seconds: it fades by itself.
function Methods:Hint(item)
  local t = lastingHint(self, "slot", item.slot)
  if t then return t end
  return add(self, { kind = "hint", key = keyOf(item.link, item.id), slot = item.slot, link = item.link, id = item.id,
    quality = item.quality, age = 0, flash = 0, life = item.life })
end

-- An item Boss mail leaves in its corpse: { guid (the corpse), link, id,
-- quality, count, boss, vendor, ah, verdict (as in Item), arrived (it is in
-- the mailbox now) }. A Toast of its
-- own that fades as an item's does and never Merges.
function Methods:Mail(item)
  return add(self, { kind = "mail", key = item.guid, link = item.link, id = item.id, quality = item.quality,
    count = item.count or 1, boss = item.boss, vendor = item.vendor, ah = item.ah, verdict = item.verdict,
    arrived = item.arrived == true, age = 0, flash = 0, life = self.life })
end

-- Item `id` was taken out of corpse `guid` by hand: it is not mailed, its Toast fades.
function Methods:MailTaken(guid, id)
  for _, t in ipairs(self.toasts) do
    if t.kind == "mail" and t.key == guid and t.id == id then t.life = math.min(t.life, t.age) end
  end
end

-- Whether Toast t shows what an item is worth.
function Feed.HasWorth(t) return t.kind == "item" or t.kind == "mail" end

-- What Boss mail has to say of the mailbox (arrived, missing): { title,
-- text, link, id, quality (of the item whose icon and tooltip it has), bad
-- (something is missing) }. It fades as an item does and never Merges.
function Methods:Note(note)
  return add(self, { kind = "note", key = {}, title = note.title, text = note.text, link = note.link, id = note.id,
    quality = note.quality, bad = note.bad == true, arrived = note.arrived == true, age = 0, flash = 0, life = self.life })
end

-- Slot `slot` of the loot window was taken: its hint fades.
function Methods:Taken(slot)
  finish(lastingHint(self, "slot", slot))
end

-- The loot window closed: every hint fades.
function Methods:Closed()
  for _, t in ipairs(self.toasts) do
    if t.kind == "hint" then finish(t) end
  end
end

-- Every Toast goes at once.
function Methods:Clear()
  self.toasts, self.hovered = {}, nil
end

-- `seconds` pass: every Toast ages, those faded out are gone.
function Methods:Tick(seconds)
  for i = #self.toasts, 1, -1 do
    local t = self.toasts[i]
    if t ~= self.hovered then t.age = t.age + seconds end
    t.flash = math.max(0, t.flash - seconds)
    if t.life and t.age >= t.life + Feed.FADE then table.remove(self.toasts, i) end
  end
end

-- The vendor price of item `id` arrived (GET_ITEM_INFO_RECEIVED): the Toasts
-- of that item without one get it. Whether any changed.
function Methods:Price(id, vendor)
  if type(vendor) ~= "number" then return false end
  local changed = false
  for _, t in ipairs(self.toasts) do
    if Feed.HasWorth(t) and t.id == id and t.vendor == nil then t.vendor, changed = vendor, true end
  end
  return changed
end

-- Item `id`'s auction price and Verdict as they are now ({ ah, verdict },
-- each nil for none): its item Toasts get them, also when they change (a
-- new scan) or go. Whether any changed.
function Methods:Appraised(id, values)
  local changed = false
  for _, t in ipairs(self.toasts) do
    if Feed.HasWorth(t) and t.id == id and (t.ah ~= values.ah or t.verdict ~= values.verdict) then
      t.ah, t.verdict, changed = values.ah, values.verdict, true
    end
  end
  return changed
end

-- How strong Toast t shows now: 1, fading towards 0 in its last FADE seconds.
function Methods:Alpha(t)
  if not t.life or t.age <= t.life then return 1 end
  return math.max(0, 1 - (t.age - t.life) / Feed.FADE)
end

-- The mouse is over Toast t (nil: over none). A hovered Toast does not age;
-- a fading one shows at full strength again.
function Methods:Hover(t)
  self.hovered = t
  if t and t.life and t.age > t.life then t.age = t.life end
end

function Methods:Toasts() return self.toasts end
