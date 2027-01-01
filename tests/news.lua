-- Checks every News.lua (the What's New window's texts): the newest entry is
-- the version in the TOC, so no release goes out without one; every link has
-- its target; headlines and lines are short; the client has the icon (DingDong's
-- list of them); the CHANGELOG knows each version. A Module
-- without a News.lua is only listed. Run from the repo root: luajit tests/news.lua
local MAX_HEAD, MAX_LINE, MAX_LINES, MAX_ENTRIES = 28, 180, 5, 8

local failed = 0
local function check(cond, msg)
  if cond then io.write("  ok   ", msg, "\n") else failed = failed + 1; io.write("  FAIL ", msg, "\n") end
end

local function read(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

io.write("News\n")
local ns = {}
assert(loadfile("OmnyForever/Core.lua"))("OmnyForever", ns)
assert(loadfile("OmnyForever/Logic/News.lua"))("OmnyForever", ns)
local Compare = ns.News.Compare
local iconData = assert(read("OmnyForever_DingDong/Core/IconData.lua")):lower()
local changelog = assert(read("CHANGELOG.md"))

local folders = {}
for folder in assert(read(".pkgmeta")):gmatch("OmnyForever/(OmnyForever[%w_]*):") do folders[#folders + 1] = folder end
check(#folders > 1, "the AddOn folders are read from .pkgmeta")
local without = {}
for _, folder in ipairs(folders) do
  local key = folder:match("^OmnyForever_(.+)$") or folder
  local toc = assert(read(folder .. "/" .. folder .. ".toc"))
  local version = toc:match("## Version:%s*(%S+)")
  if not read(folder .. "/News.lua") then
    without[#without + 1] = key
  else
    check(toc:find("\nNews%.lua%s") ~= nil, key .. ": the TOC lists News.lua")
    assert(loadfile(folder .. "/News.lua"))(folder, {})
    local news = OmnyForever.News(key)
    check(news ~= nil, key .. ": News.lua registers under its key")
    local entries, targets = news.entries, news.targets
    local icon = news.icon:match("^Interface\\Icons\\(.+)$")
    check(news.icon == OmnyForever.ICON or icon and iconData:find("\n" .. icon:lower() .. "|", 1, true) ~= nil,
      key .. ": the client has its icon " .. news.icon)
    check(entries[1] and entries[1][1] == version, string.format("%s: the newest entry (%s) is the TOC's version (%s)",
      key, tostring(entries[1] and entries[1][1]), version))
    check(#entries <= MAX_ENTRIES, key .. ": at most " .. MAX_ENTRIES .. " versions, drop the oldest")
    for i, e in ipairs(entries) do
      local at = key .. " " .. e[1]
      if entries[i + 1] then check(Compare(e[1], entries[i + 1][1]) > 0, at .. " stands above an older version") end
      check(e.quiet and #e == 1 or not e.quiet and #e >= 2 and #e <= MAX_LINES + 1,
        at .. ": 1 to " .. MAX_LINES .. " lines, or quiet = true")
      check(changelog:find((key == "OmnyForever" and "Core" or key) .. " " .. e[1], 1, true) ~= nil,
        at .. " is in CHANGELOG.md")
      for n = 2, #e do
        local head, text = e[n][1], e[n][2]
        check(#e[n] == 2 and #head <= MAX_HEAD, at .. " line " .. (n - 1) .. ": a headline of at most " .. MAX_HEAD .. " letters and a text")
        local notice = e[n].notice
        if notice then
          check(n > 2 and type(notice.label) == "string" and type(notice.get) == "function" and type(notice.set) == "function",
            at .. " line " .. (n - 1) .. ": a notice has its switch and is not the first line")
        end
        local bad
        ns.News.Links(text, function(target)
          if type(targets[target]) ~= "function" then bad = target end
          return true
        end)
        local plain = ns.News.Plain(text)
        check(not bad, at .. " line " .. (n - 1) .. ": every link has its target" .. (bad and " (missing: " .. bad .. ")" or ""))
        check(#plain <= MAX_LINE and not plain:find("[%[%]]"), at .. " line " .. (n - 1) .. ": short, no broken link")
      end
    end
  end
end
io.write("  no News.lua yet: ", table.concat(without, ", "), "\n")

io.write(string.format("\n%s\n", failed == 0 and "news passed" or (failed .. " failed")))
os.exit(failed == 0 and 0 or 1)
