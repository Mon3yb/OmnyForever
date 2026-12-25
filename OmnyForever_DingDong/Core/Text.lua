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
function Text.Ticks(r)
  if ns.Due.OnTimer(r) then return "Ticks itself off when you use it." end
  return TICKS[r.done]
end

-- "2 d 19 h", "5 h 12 min", "3 min".
function Text.Span(seconds)
  local min = math.max(1, math.ceil(seconds / 60))
  if min >= 1440 then return math.floor(min / 1440) .. " d " .. math.floor(min % 1440 / 60) .. " h" end
  if min >= 60 then return math.floor(min / 60) .. " h " .. min % 60 .. " min" end
  return min .. " min"
end

-- A Timer in the editor's menu ("any" or a cooldown).
function Text.Timer(timer)
  if timer == ns.Cooldowns.ANY then return "Any profession cooldown" end
  return ns.Cooldowns.Get(timer).name
end

-- What is ready, one line each ("Salt Shaker: Omny Bonk"), at most `max`, the
-- last one counting the rest. A Preview without anything ready names them all.
function Text.Ready(r, now, opt, max)
  if not ns.Due.OnTimer(r) then return {} end
  local list = ns.Due.Cooldowns(r, now, opt)
  if #list == 0 then list = ns.Cooldowns.Of(opt.cooldowns, r, opt.character) end
  local lines = {}
  for i, c in ipairs(list) do
    if i > max then
      lines[max] = lines[max] .. " and " .. #list - max .. " more"
      break
    end
    lines[i] = c.name .. ": " .. c.character
  end
  return lines
end

-- The line below the Timer in the editor.
function Text.Next(r, now, opt)
  local ready, running = ns.Due.Cooldowns(r, now, opt)
  if ready[1] then return "Ready: " .. ready[1].name .. " on " .. ready[1].character end
  local c = running[1]
  if c then return "Next: " .. c.name .. " on " .. c.character .. ", in " .. Text.Span(c.readyAt - now) end
  return "None found yet. Log in on the character that has it."
end

function Text.Hour(h) return string.format("%02d:00", h) end

function Text.Rhythm(r)
  if r.every == "days" then
    if #r.days == 0 then return "On no weekday yet" end
    local names = {}
    for _, day in ipairs(r.days) do names[#names + 1] = Text.DAYS[day] end
    return "Every " .. table.concat(names, ", ") .. (r.keep and " (stays due)" or "")
  elseif ns.Due.OnTimer(r) then
    return "When " .. (r.timer == ns.Cooldowns.ANY and "a profession cooldown" or ns.Cooldowns.Get(r.timer).name)
      .. " is ready on " .. (r.scope == "character" and "the character you play" or "any character")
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
  if not ns.Due.OnTimer(r) then parts[#parts + 1] = UNTIL[r.done] end
  return table.concat(parts, ", ") .. "."
end

local FAILING = { Place = "the place", Instance = "the instance type", Group = "the group", Character = "the character",
  Time = "the time of day" }

-- The same for a profession cooldown that is not Due.
local function whyTimer(r, now, opt, clock)
  local _, running = ns.Due.Cooldowns(r, now, opt)
  local c = running[1]
  if c then return "in " .. Text.Span(c.readyAt - now), c.name .. " on " .. c.character .. ": " .. clock(c.readyAt) .. "." end
  return "None found", "No cooldown found yet."
end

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
  if ns.Due.OnTimer(r) then
    local word, why = whyTimer(r, now, opt, clock)
    return word, why, state
  end
  if r.every == "days" and #r.days == 0 then return "Never", "Pick at least one weekday.", state end
  local next = ns.Due.Next(r, s, now, opt)
  -- A weekday that was missed and is over is not done.
  local missed = r.every == "days" and not r.keep and s.doneAt and ns.Due.DayOf(s.doneAt, opt) < ns.Due.DayOf(now, opt)
  if not s.doneAt or missed then return "Not today", next and "Due " .. clock(next) .. "." or "Not due.", state end
  if r.every == "visit" then return "Done", "Done for this visit.", state end
  return "Done", next and "Done. Due again " .. clock(next) .. "." or "Done " .. clock(s.doneAt) .. ".", state
end
