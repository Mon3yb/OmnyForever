-- DingDong: a Reminder in words: its sentence and why it shows or not. Pure.
-- ns.PlaceLabel(place) names a Place entry (Adapter/Game.lua).
local _, ns = ...

local Text = {}
ns.Text = Text

Text.DAYS = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
Text.EVERY = { day = "Every day", days = "Weekdays", after = "Cooldown", visit = "Every visit", once = "Once" }
Text.DONE = { hand = "By hand", ahscan = "Auction house scanned", ahopen = "Auction house opened", mail = "Mailbox opened",
  bank = "Bank opened" }
Text.SCOPE = { account = "Account", character = "Character" }
Text.SHOW = { note = "Note", toast = "Toast", banner = "Banner", list = "List only" }
Text.SOUND = { off = "No sound", soft = "Soft", alarm = "Alarm" }
Text.BLOCK = { Place = "Place", Instance = "Instance", Group = "Group", Character = "Character", Time = "Time of day" }

local UNTIL = { hand = "until you click Done", ahscan = "until the auction house is scanned",
  ahopen = "until the auction house is opened", mail = "until a mailbox is opened", bank = "until the bank is opened" }
local TICKS = { ahscan = "Ticks itself off after a full scan.", ahopen = "Ticks itself off at the auction house.",
  mail = "Ticks itself off at a mailbox.", bank = "Ticks itself off at the bank." }

-- What a Note says about ticking itself off, nil when only a click does.
function Text.Ticks(r) return TICKS[r.done] end

function Text.Hour(h) return string.format("%02d:00", h) end

function Text.Rhythm(r)
  if r.every == "days" then
    if #r.days == 0 then return "On no weekday yet" end
    local names = {}
    for _, day in ipairs(r.days) do names[#names + 1] = Text.DAYS[day] end
    return "Every " .. table.concat(names, ", ") .. (r.keep and " (stays due)" or "")
  elseif r.every == "after" then
    return r.hours .. " h after it was done"
  end
  return Text.EVERY[r.every]
end

local IS = { Place = "in ", Instance = "in: ", Group = "as ", Character = "on " }
local IS_NOT = { Place = "not in ", Instance = "not in: ", Group = "not as ", Character = "not on " }

function Text.Condition(block, c)
  if block == "Time" then
    return (c.negated and "not " or "") .. "from " .. Text.Hour(c.from) .. " to " .. Text.Hour(c.to)
  end
  local names = {}
  for _, v in ipairs(c.values) do names[#names + 1] = block == "Place" and ns.PlaceLabel(v) or v end
  return (c.negated and IS_NOT or IS)[block] .. (#names > 0 and table.concat(names, " or ") or "(nothing chosen)")
end

-- "Every day, in Stormwind City, until the auction house is scanned."
function Text.Sentence(r)
  local parts = { Text.Rhythm(r) }
  for _, block in ipairs(ns.Due.BLOCKS) do
    local c = r.conditions[block]
    if c then parts[#parts + 1] = Text.Condition(block, c) end
  end
  parts[#parts + 1] = UNTIL[r.done]
  return table.concat(parts, ", ") .. "."
end

local FAILING = { Place = "the place", Instance = "the instance type", Group = "the group", Character = "the character",
  Time = "the time of day" }

-- Its state in one or two words (for the list), why (for the editor) and the
-- state of Due.Read. clock(t) writes a time ("Wed 08:00").
function Text.Why(r, s, w, now, opt, clock)
  local state, failing = ns.Due.Read(r, s, w, now, opt)
  if state == "off" then return "Off", "Switched off.", state end
  if state == "wait" then return "Waiting", "Due, but " .. FAILING[failing] .. " does not match.", state end
  if state == "later" then return "Later", "Shows again " .. clock(s.untilAt) .. ".", state end
  if state == "list" then return "Put away", "Still due here. Shows again on the next visit.", state end
  if state == "combat" then return "Held", "Shows when combat ends.", state end
  if state == "announce" then return "Due here", "Due here now.", state end
  if r.every == "days" and #r.days == 0 then return "Never", "Pick at least one weekday.", state end
  local next = ns.Due.Next(r, s, now, opt)
  -- A weekday that was missed and is over is not done.
  local missed = r.every == "days" and not r.keep and s.doneAt and ns.Due.DayOf(s.doneAt, opt) < ns.Due.DayOf(now, opt)
  if not s.doneAt or missed then return "Not today", next and "Due " .. clock(next) .. "." or "Not due.", state end
  if r.every == "visit" then return "Done", "Done for this visit.", state end
  return "Done", next and "Done. Due again " .. clock(next) .. "." or "Done " .. clock(s.doneAt) .. ".", state
end
