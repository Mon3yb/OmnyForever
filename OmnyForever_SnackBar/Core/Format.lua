-- SnackBar: texts of counts and times (pure).
local _, ns = ...

local Format = {}
ns.Format = Format

-- A count on an icon: "7", "999", "1.2k", "12k".
function Format.Count(n)
  n = math.max(0, math.floor(tonumber(n) or 0))
  if n < 1000 then return tostring(n) end
  if n < 10000 then
    local text = string.format("%.1fk", math.floor(n / 100) / 10)
    return (text:gsub("%.0k$", "k"))
  end
  return math.floor(n / 1000) .. "k"
end

-- A Buff's time left on the Bar, short: "1h59", "45m", "9:05", "0:42".
function Format.Time(seconds)
  seconds = math.max(0, math.floor(tonumber(seconds) or 0))
  if seconds >= 3600 then return string.format("%dh%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)) end
  if seconds >= 600 then return math.floor(seconds / 60) .. "m" end
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- A Buff's time left in the tab and the tooltip: "1 h 59 min", "45 min", "0:42".
function Format.LongTime(seconds)
  seconds = math.max(0, math.floor(tonumber(seconds) or 0))
  if seconds >= 3600 then
    local m = math.floor(seconds % 3600 / 60)
    return math.floor(seconds / 3600) .. " h" .. (m > 0 and (" " .. m .. " min") or "")
  end
  if seconds >= 600 then return math.floor(seconds / 60) .. " min" end
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- A setting's value as the tab shows it.
function Format.Setting(key, value)
  if key == "scale" then return value .. "%" end
  if key == "size" or key == "gap" then return value .. " px" end
  if key == "warnSeconds" then return value == 0 and "never" or Format.LongTime(value) end
  if key == "lowCount" then return value == 0 and "never" or ("at " .. value) end
  return tostring(value)
end
