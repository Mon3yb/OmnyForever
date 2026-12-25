-- GoldDigger: how a running time and an amount of money are written (pure).
local _, ns = ...

local Format = {}
ns.Format = Format

-- Seconds as "2:05", from an hour on "1:00:00".
function Format.Duration(seconds)
  local s = math.max(0, math.floor(seconds))
  local h, m = math.floor(s / 3600), math.floor(s % 3600 / 60)
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s % 60) end
  return string.format("%d:%02d", m, s % 60)
end

-- Copper as "1g 2s 3c" (rounded to whole copper, empty coins left out, "0c" for none).
function Format.Money(copper)
  local c = math.max(0, math.floor(copper + 0.5))
  local parts = {}
  if c >= 10000 then parts[#parts + 1] = math.floor(c / 10000) .. "g" end
  if c % 10000 >= 100 then parts[#parts + 1] = math.floor(c % 10000 / 100) .. "s" end
  if c % 100 > 0 or #parts == 0 then parts[#parts + 1] = (c % 100) .. "c" end
  return table.concat(parts, " ")
end

-- Copper short, as a figure to look at: "802g" from 100g on (the rest cut
-- off), "36g 40s", "41s", "7c".
function Format.Short(copper)
  local c = math.max(0, math.floor(copper + 0.5))
  if c >= 1000000 then return math.floor(c / 10000) .. "g" end
  if c >= 100 then return Format.Money(math.floor(c / 100) * 100) end
  return Format.Money(c)
end

-- One figure and one coin: "31g", "29s", "7c".
function Format.Coarse(copper)
  local c = math.max(0, math.floor(copper + 0.5))
  if c >= 10000 then return math.floor(c / 10000) .. "g" end
  if c >= 100 then return math.floor(c / 100) .. "s" end
  return c .. "c"
end

-- A change short, "+12g 37s" or "-1g"; "0c" for none.
function Format.ShortChange(copper)
  local text = Format.Short(math.abs(copper))
  if text == "0c" then return text end
  return (copper < 0 and "-" or "+") .. text
end

-- A saved Session's date and time as "09.12. 21:14" (day.month. hour:minute);
-- of another year than `thisYear` (or when that is not known) with the year
-- in two digits, "09.12.25 21:14". `at` is { year, month, day, hour, min }
-- (as date("*t") gives it); nil when there is none.
function Format.ShortDate(at, thisYear)
  if not at then return nil end
  local year = at.year == thisYear and "" or string.format("%02d", at.year % 100)
  return string.format("%02d.%02d.%s %02d:%02d", at.day, at.month, year, at.hour, at.min)
end

-- The day "21.12.", from the year, month and day of the calendar.
function Format.Day(_, month, day)
  return string.format("%02d.%02d.", day, month)
end

-- An item's quality as its link's colour says it: 0 to 5 ("|cnIQ3:"), or red,
-- green, blue ("|cff0070dd"); nil when it has none.
function Format.LinkColor(link)
  if type(link) ~= "string" then return nil end
  local quality = link:match("^|cnIQ(%d)")
  if quality then return tonumber(quality) end
  local r, g, b = link:match("^|c%x%x(%x%x)(%x%x)(%x%x)")
  if r then return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 end
end

-- An item's quality (0 poor to 5 legendary) as its link names it ("|cnIQ3:"),
-- so also for an item the client has not loaded; nil when the link names none.
function Format.LinkQuality(link)
  return type(link) == "string" and tonumber(link:match("^|cnIQ(%d)")) or nil
end

-- An item link ("|cff1eff00|Hitem:...|h[Living Essence]|h|r") as its name
-- without brackets and its colour code ("|cff1eff00", nil when it has none):
-- the Session window's loot ticker. A text that is no link is its own name
-- (brackets taken off); nil when it is no text.
function Format.LinkName(link)
  if type(link) ~= "string" then return nil end
  local name = link:match("|h%[(.-)%]|h") or link:match("^%[(.*)%]$") or link
  return name, link:match("^(|c%x%x%x%x%x%x%x%x)")
end
