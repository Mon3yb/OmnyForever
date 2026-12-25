-- Omny Forever: what the What's New window shows (pure Lua, no client calls).
-- A Module's news is a list of entries, newest first, as its News.lua gives
-- it to OmnyForever.RegisterNews:
--   { "0.3.5", "one line of text", "another with a [link](target)" }
--   { "0.3.4", quiet = true }   a version with nothing to tell
-- "Seen" is the version whose news the player has had, per Module key
-- (OmnyForeverDB.whatsNew.seen).
local _, ns = ...

local News = {}
ns.News = News

-- Compares two version texts number by number ("0.10.0" > "0.9.1"):
-- negative, 0 or positive.
function News.Compare(a, b)
  local x, y = {}, {}
  for n in tostring(a):gmatch("%d+") do x[#x + 1] = tonumber(n) end
  for n in tostring(b):gmatch("%d+") do y[#y + 1] = tonumber(n) end
  for i = 1, math.max(#x, #y) do
    local d = (x[i] or 0) - (y[i] or 0)
    if d ~= 0 then return d end
  end
  return 0
end

-- The versions seen as this session starts. modules = { { key, version,
-- entries } }; seen = what was saved, or nil when this AddOn saves it for the
-- first time; fresh = the Core itself is new to this account.
-- * A Module never met before starts at its version: no news on a first install.
-- * The first time after an update from a Core without What's New, each
--   Module's newest entry with something to tell counts as new.
-- * A Module put back to an older version starts there again, so its newer
--   entries come back with the newer version.
function News.Start(modules, seen, fresh)
  local result = {}
  for key, version in pairs(seen or {}) do result[key] = version end -- Modules not loaded now keep theirs
  for _, m in ipairs(modules) do
    local known = result[m.key]
    if known == nil and not seen and not fresh then
      for i, e in ipairs(m.entries or {}) do
        if not e.quiet then
          known = m.entries[i + 1] and m.entries[i + 1][1] or "0"
          break
        end
      end
    end
    if known == nil or News.Compare(known, m.version) > 0 then known = m.version end
    result[m.key] = known
  end
  return result
end

-- What to show: one section per Module that has something, in the order of
-- `modules`: { key, name, accent, entries = { the entries } }. Without `seen`
-- every entry up to the installed version, else only those after the seen one.
function News.Sections(modules, seen)
  local sections = {}
  for _, m in ipairs(modules) do
    local entries = {}
    for _, e in ipairs(m.entries or {}) do
      if not e.quiet and News.Compare(e[1], m.version) <= 0
        and (not seen or News.Compare(e[1], seen[m.key] or m.version) > 0) then
        entries[#entries + 1] = e
      end
    end
    if #entries > 0 then
      sections[#sections + 1] = { key = m.key, name = m.name, accent = m.accent, entries = entries }
    end
  end
  return sections
end

-- The seen versions once the player has had all news of `modules`.
function News.Read(modules, seen)
  for _, m in ipairs(modules) do seen[m.key] = m.version end
end

-- A line as the client draws it: each [label](target) that `has(target)`
-- becomes a clickable link of Module `key` in `hex`, any other its plain label.
function News.Text(line, key, hex, has)
  return (line:gsub("%[([^%]]+)%]%(([%w_]+)%)", function(label, target)
    if not has(target) then return label end
    return "|cff" .. hex .. "|Haddon:OmnyForever:" .. key .. ":" .. target .. "|h" .. label .. "|h|r"
  end))
end

-- The Module key and target of a clicked link, or nil for a foreign one.
function News.Link(link)
  return tostring(link):match("^addon:OmnyForever:([%w_]+):([%w_]+)$")
end
