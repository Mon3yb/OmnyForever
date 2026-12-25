-- DingDong: DingDongDB (per account): the Reminders, their Progress, the
-- characters seen, the settings and the frames' places. Pure.
--   db.reminders  { { id, name, text, icon, on, every, hours, timer, days, keep,
--                     conditions = { [block] = { negated, values } |
--                                    Time = { negated, from, to } },
--                     done, scope, show, sound }, ... } in list order
--   db.progress   { [owner] = { [id] = Progress } }, owner "account" or a character
--   db.cooldowns  the profession cooldowns of every character (Core/Cooldowns.lua)
--   db.settings   { dayStart, later (minutes), holdCombat, list, layer }
-- Junk and missing fields get the default; a saved value is kept on updates.
-- ns.SamePlace(a, b) compares two Place entries (Adapter/Game.lua).
local _, ns = ...

local Book = {}
ns.Book = Book

Book.NAME_MAX, Book.TEXT_MAX = 40, 90
Book.ACCOUNT = "account"

-- The choices, in display order.
Book.EVERY = { "day", "days", "after", "visit", "once" }
Book.DONE = { "hand", "ahscan", "ahopen", "mail", "bank" }
Book.SCOPE = { "account", "character" }
Book.SHOW = { "note", "toast", "banner", "list" }
Book.SOUND = { "off", "soft", "alarm" }
Book.INSTANCES = { "Open world", "Dungeon", "Raid", "Battleground" }
Book.GROUPS = { "Solo", "Party", "Raid" }

Book.SETTINGS = { dayStart = "reset", later = 15, holdCombat = true, list = true, layer = "HIGH" }
local SETTING_CHOICES = { dayStart = { "reset", "midnight" }, later = { 5, 15, 60 }, layer = { "MEDIUM", "HIGH", "DIALOG" } }

Book.DEFAULT_ICON = "INV_Misc_Bell_01"
-- What the icon picker suggests first (Interface\Icons); Core/Icons.lua has the rest.
Book.ICONS = {
  "INV_Misc_Bell_01", "INV_Misc_Coin_02", "INV_Letter_15", "INV_Misc_Note_01", "INV_Misc_Book_09", "INV_Scroll_03",
  "INV_Misc_PocketWatch_01", "INV_Misc_Key_04", "INV_Misc_Bag_08", "INV_Misc_Gem_01", "INV_Misc_Rune_01", "INV_Misc_Food_15",
  "INV_Potion_54", "INV_Potion_24", "Trade_Alchemy", "Trade_BlackSmithing", "Trade_Engineering", "Trade_Engraving",
  "Trade_Tailoring", "Trade_Herbalism", "Trade_Mining", "Trade_Fishing", "INV_Fabric_MoonRag_01", "INV_Misc_Pelt_Wolf_01",
  "INV_Sword_04", "INV_Shield_06", "INV_Hammer_20", "INV_Ammo_Arrow_02", "INV_Misc_Head_Dragon_01", "INV_BannerPVP_02",
  "Ability_Mount_RidingHorse", "Ability_Warrior_BattleShout", "Spell_Fire_Fire", "Spell_Frost_FrostBolt02",
  "Spell_Nature_TimeStop", "Spell_Holy_Heal",
}

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

local function index(list, v)
  for i, x in ipairs(list) do if x == v then return i end end
end

local function pick(value, choices, default)
  return index(choices, value) and value or default
end

local function trim(text, max)
  text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
  if #text <= max then return text end
  -- Never cut a UTF-8 letter in half.
  local cut = max
  while cut > 0 and text:byte(cut + 1) >= 128 and text:byte(cut + 1) < 192 do cut = cut - 1 end
  return text:sub(1, cut)
end

-- Templates ---------------------------------------------------------------------

-- What "+ New Reminder" offers. `capital` and `cities` are Place entries for
-- the player's faction (Main gives them).
function Book.Templates(capital, cities)
  return {
    { name = "Scan the auction house", text = "Full scan with Auctionator, prices for the day.", icon = "INV_Misc_Coin_02",
      every = "day", conditions = { Place = { values = { capital } } }, done = "ahscan", show = "note" },
    { name = "Empty the mailbox", text = "Something may be waiting for you.", icon = "INV_Letter_15",
      every = "day", conditions = { Place = { values = cities } }, done = "mail", scope = "character", show = "toast" },
    { name = "Raid reset", text = "New lockouts. Who comes along?", icon = "INV_Misc_Head_Dragon_01",
      every = "days", days = { 3 }, keep = true, conditions = { Instance = { values = { "Open world" } } }, show = "toast" },
    { name = "Profession cooldown ready", icon = "Trade_Alchemy", -- as Cooldowns.Look
      every = "after", hours = 72, timer = "any", conditions = { Instance = { values = { "Open world" } } }, show = "toast" },
    { name = "Own timer", icon = "INV_Misc_PocketWatch_01", every = "after", hours = 24, show = "toast" },
    { name = "Ready for the dungeon?", text = "Repaired, ammo, potions.", icon = "INV_Potion_54",
      every = "visit", conditions = { Instance = { values = { "Dungeon", "Raid" } } }, scope = "character", show = "banner",
      sound = "alarm" },
  }
end

-- Opening -----------------------------------------------------------------------

local function hour(v, default)
  if type(v) == "number" and v >= 0 and v <= 23 then return math.floor(v) end
  return default
end

local function conditions(saved)
  local out = {}
  for _, block in ipairs(ns.Due.BLOCKS) do
    local c = type(saved) == "table" and saved[block]
    if type(c) == "table" then
      local new = { negated = c.negated == true }
      if block == "Time" then
        new.from, new.to = hour(c.from, 18), hour(c.to, 23)
      else
        new.values = {}
        local want = block == "Place" and "table" or "string"
        for _, v in ipairs(type(c.values) == "table" and c.values or {}) do
          if type(v) == want then new.values[#new.values + 1] = v end
        end
      end
      out[block] = new
    end
  end
  return out
end

-- A whole Reminder from `r`, with the default for what is missing or junk.
local function reminder(r)
  local days = {}
  for day = 1, 7 do
    if type(r.days) == "table" and index(r.days, day) then days[#days + 1] = day end
  end
  local name = trim(r.name, Book.NAME_MAX)
  return {
    id = r.id, name = name ~= "" and name or "Reminder", text = trim(r.text, Book.TEXT_MAX),
    icon = type(r.icon) == "string" and r.icon ~= "" and r.icon or Book.DEFAULT_ICON,
    on = r.on ~= false,
    every = pick(r.every, Book.EVERY, "day"), days = days, keep = r.keep == true,
    hours = type(r.hours) == "number" and math.max(1, math.min(999, math.floor(r.hours))) or 24,
    timer = ns.Cooldowns.Valid(r.timer) and r.timer or nil, -- nil: the hours after Done
    conditions = conditions(r.conditions),
    done = pick(r.done, Book.DONE, "hand"), scope = pick(r.scope, Book.SCOPE, "account"),
    show = pick(r.show, Book.SHOW, "note"), sound = pick(r.sound, Book.SOUND, "soft"),
  }
end

-- The saved table, made whole. A new account starts without Reminders.
function Book.Open(db)
  if type(db) ~= "table" then db = {} end
  local list, seen, top = {}, {}, 0
  for _, r in ipairs(type(db.reminders) == "table" and db.reminders or {}) do
    if type(r) == "table" and type(r.id) == "number" and not seen[r.id] then
      seen[r.id] = true
      top = math.max(top, r.id)
      list[#list + 1] = reminder(r)
    end
  end
  db.reminders = list
  db.lastID = math.max(type(db.lastID) == "number" and db.lastID or 0, top)
  if type(db.progress) ~= "table" then db.progress = {} end
  if type(db.characters) ~= "table" then db.characters = {} end
  db.cooldowns = ns.Cooldowns.Open(db.cooldowns)
  if type(db.settings) ~= "table" then db.settings = {} end
  for key, default in pairs(Book.SETTINGS) do
    local v, choices = db.settings[key], SETTING_CHOICES[key]
    if type(v) ~= type(default) or choices and not index(choices, v) then db.settings[key] = default end
  end
  return db
end

-- The player's character becomes one to choose in the Character Condition.
function Book.Meet(db, character)
  if index(db.characters, character) then return end
  db.characters[#db.characters + 1] = character
  table.sort(db.characters)
end

-- Reminders ---------------------------------------------------------------------

function Book.Get(db, id)
  for i, r in ipairs(db.reminders) do if r.id == id then return r, i end end
end

-- A new Reminder at the end of the list, from a template (or empty).
function Book.New(db, template)
  local r = reminder(copy(template or { name = "New Reminder" }))
  db.lastID = db.lastID + 1
  r.id = db.lastID
  db.reminders[#db.reminders + 1] = r
  return r
end

-- "Mail" gives "Mail (2)", "Mail (2)" gives "Mail (3)": the next number no
-- Reminder has. A long name is cut so that the number fits.
local function copyName(db, name)
  local taken = {}
  for _, r in ipairs(db.reminders) do taken[r.name] = true end
  local base, n = name:match("^(.+) %((%d%d?%d?)%)$")
  base, n = base or name, tonumber(n) or 1
  local new
  repeat
    n = n + 1
    local suffix = " (" .. n .. ")"
    new = trim(base, Book.NAME_MAX - #suffix):gsub("%s+$", "") .. suffix
  until not taken[new]
  return new
end

-- A copy of it right below it: with its own ID, switched off, and without the
-- original's Progress. They share nothing. nil when there is no such Reminder.
function Book.Duplicate(db, id)
  local r, i = Book.Get(db, id)
  if not r then return nil end
  local new = reminder(copy(r))
  db.lastID = db.lastID + 1
  new.id, new.name, new.on = db.lastID, copyName(db, r.name), false
  table.insert(db.reminders, i + 1, new)
  return new
end

-- Moves it into the gap below the first `gap` Reminders (0: to the top), counted
-- as the list is now. Returns whether that changes the order.
function Book.Move(db, id, gap)
  local r, i = Book.Get(db, id)
  if not r or gap == i or gap == i - 1 or gap < 0 or gap > #db.reminders then return false end
  table.remove(db.reminders, i)
  table.insert(db.reminders, gap < i and gap + 1 or gap, r)
  return true
end

-- Deletes it and its Progress; returns the Reminder now in its place (or before it).
function Book.Delete(db, id)
  local _, i = Book.Get(db, id)
  if not i then return nil end
  table.remove(db.reminders, i)
  for _, byID in pairs(db.progress) do
    if type(byID) == "table" then byID[id] = nil end
  end
  return db.reminders[i] or db.reminders[i - 1]
end

-- The Progress of r for `character` (its own or the account's).
function Book.Progress(db, r, character, now)
  local owner = r.scope == "character" and character or Book.ACCOUNT
  local byID = db.progress[owner]
  if type(byID) ~= "table" then byID = {}; db.progress[owner] = byID end
  local s = byID[r.id]
  if type(s) ~= "table" or type(s.since) ~= "number" then s = { since = now }; byID[r.id] = s end
  return s
end

local CHOICES = { every = Book.EVERY, done = Book.DONE, scope = Book.SCOPE, show = Book.SHOW, sound = Book.SOUND }

-- Whether name or icon were never chosen by the player: those of a new Reminder,
-- of the template or of a Timer, also numbered by Duplicate ("... (2)").
local function untouched(name, icon)
  local names, icons = { ["New Reminder"] = true, ["Cooldown ready"] = true, ["Own timer"] = true },
    { [Book.DEFAULT_ICON] = true, INV_Misc_PocketWatch_01 = true }
  local function add(timer)
    local n, i = ns.Cooldowns.Look(timer)
    names[n], icons[i] = true, true
  end
  add(ns.Cooldowns.ANY)
  for _, def in ipairs(ns.Cooldowns.LIST) do add(def.key) end
  return names[name:gsub(" %(%d+%)$", "")] == true, icons[icon] == true
end

-- The name and icon that go with r's Timer, and whether to ask first because
-- the player chose the ones it has; nil when there is nothing to change.
function Book.Look(r)
  if not ns.Due.OnTimer(r) then return nil end
  local name, icon = ns.Cooldowns.Look(r.timer)
  if r.name == name and r.icon == icon then return nil end
  local plainName, plainIcon = untouched(r.name, r.icon)
  return { name = name, icon = icon, ask = not (plainName and plainIcon) }
end

-- A changed Rhythm starts now: a weekday already over is not missed.
local function restart(db, r, now)
  for _, byID in pairs(db.progress) do
    if type(byID) == "table" and byID[r.id] then byID[r.id].since = now end
  end
end

-- Sets one field ("name", "text", "icon", "on", "keep", "hours", "timer" (a
-- cooldown, "any" or "hours") or one of CHOICES). A name of only spaces keeps the old one. Returns whether it is set.
function Book.Set(db, r, field, value, now)
  if CHOICES[field] then
    if not index(CHOICES[field], value) then return false end
  elseif field == "name" then
    value = trim(value, Book.NAME_MAX)
    if value == "" then return false end
  elseif field == "text" then value = trim(value, Book.TEXT_MAX)
  elseif field == "hours" then
    value = tonumber(value)
    if not value or value < 1 then return false end
    value = math.min(999, math.floor(value))
  elseif field == "timer" then
    if value == "hours" then value = nil elseif not ns.Cooldowns.Valid(value) then return false end
  elseif field == "on" or field == "keep" then value = value and true or false
  elseif field ~= "icon" then return false end
  r[field] = value
  if field == "every" or field == "keep" then restart(db, r, now) end
  return true
end

-- Takes weekday `day` (1 = Monday) in or out.
function Book.ToggleDay(db, r, day, now)
  local i = index(r.days, day)
  if i then table.remove(r.days, i) else r.days[#r.days + 1] = day; table.sort(r.days) end
  restart(db, r, now)
end

-- Conditions --------------------------------------------------------------------

-- "ignore", "is" or "isnot".
function Book.State(r, block)
  local c = r.conditions[block]
  if not c then return "ignore" end
  return c.negated and "isnot" or "is"
end

function Book.SetState(r, block, state)
  if state == "ignore" then r.conditions[block] = nil return end
  local c = r.conditions[block]
  if not c then
    c = block == "Time" and { from = 18, to = 23 } or { values = {} }
    r.conditions[block] = c
  end
  c.negated = state == "isnot"
end

local function find(c, value)
  for i, v in ipairs(c.values) do
    if v == value or type(v) == "table" and ns.SamePlace(v, value) then return i end
  end
end

-- Takes a value in or out. add = true only puts it in: false when it is there
-- already; nil without the Condition.
function Book.Toggle(r, block, value, add)
  local c = r.conditions[block]
  if not (c and c.values) then return nil end
  local i = find(c, value)
  if i then
    if add then return false end
    table.remove(c.values, i)
  else
    c.values[#c.values + 1] = copy(value)
  end
  return true
end

-- Moves the Time Condition's "from" or "to" by `by` hours, round the clock.
function Book.Shift(r, edge, by)
  local c = r.conditions.Time
  if c then c[edge] = (c[edge] + by) % 24 end
end

function Book.SetSetting(db, key, value)
  local choices = SETTING_CHOICES[key]
  if type(value) ~= type(Book.SETTINGS[key]) or choices and not index(choices, value) then return false end
  db.settings[key] = value
  return true
end
