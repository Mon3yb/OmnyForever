local H = require("harness")

print("News")

local function news() local _, ns = H.loadCore(); return ns.News end
local function sign(n) return n > 0 and 1 or n < 0 and -1 or 0 end

local ENTRIES = { { "0.3.10", "c" }, { "0.3.9", quiet = true }, { "0.3.2", "b" }, { "0.3.0", "a" } }
local function snack(version) return { key = "Snack", name = "Snack", version = version, entries = ENTRIES } end
local function versions(sections)
  local list = {}
  for _, s in ipairs(sections) do for _, e in ipairs(s.entries) do list[#list + 1] = s.key .. " " .. e[1] end end
  return list
end

H.test("versions compare by number, not by text", function()
  local News = news()
  H.eq({ sign(News.Compare("0.3.10", "0.3.9")), sign(News.Compare("0.3", "0.3.0")), sign(News.Compare("0.9.9", "1.0")) },
    { 1, 0, -1 })
end)

H.test("a first install has no news", function()
  local News = news()
  H.eq(News.Start({ snack("0.3.10") }, nil, true), { Snack = "0.3.10" })
end)

H.test("the first update that brings What's New shows each Module's newest entry", function()
  local News = news()
  local modules = { snack("0.3.10"), { key = "Plain", version = "1.0" } }
  local seen = News.Start(modules, nil, false)
  H.eq(seen, { Snack = "0.3.9", Plain = "1.0" })
  H.eq(versions(News.Sections(modules, seen)), { "Snack 0.3.10" })
end)

H.test("a quiet version on top does not hide the newest news from that first update", function()
  local News = news()
  local modules = { { key = "Core", version = "0.5.1", entries = { { "0.5.1", quiet = true }, { "0.5.0", "new" }, { "0.4.4", "old" } } } }
  local seen = News.Start(modules, nil, false)
  H.eq(seen, { Core = "0.4.4" })
  H.eq(versions(News.Sections(modules, seen)), { "Core 0.5.0" })
end)

H.test("a Module ticked for the first time later starts quietly; one not loaded keeps its place", function()
  local News = news()
  H.eq(News.Start({ snack("0.3.10") }, { Gone = "0.1.0" }, false), { Snack = "0.3.10", Gone = "0.1.0" })
end)

H.test("skipped versions are all shown, newest first, without the quiet ones", function()
  local News = news()
  H.eq(versions(News.Sections({ snack("0.3.10") }, { Snack = "0.3.0" })), { "Snack 0.3.10", "Snack 0.3.2" })
  H.eq(versions(News.Sections({ snack("0.3.10") }, { Snack = "0.3.10" })), {})
  H.eq(versions(News.Sections({ snack("0.3.10") }, { Snack = "0.3.2" })), { "Snack 0.3.10" })
end)

H.test("an entry above the installed version stays hidden, also among all news", function()
  local News = news()
  H.eq(versions(News.Sections({ snack("0.3.2") })), { "Snack 0.3.2", "Snack 0.3.0" })
end)

H.test("an older version put over a newer one is quiet, and the newer one is news again", function()
  local News = news()
  local back = News.Start({ snack("0.3.0") }, { Snack = "0.3.10" }, false)
  H.eq(back, { Snack = "0.3.0" })
  local again = News.Start({ snack("0.3.10") }, back, false)
  H.eq(versions(News.Sections({ snack("0.3.10") }, again)), { "Snack 0.3.10", "Snack 0.3.2" })
end)

H.test("reading marks the loaded Modules only", function()
  local News = news()
  local seen = { Snack = "0.3.0", Gone = "0.1.0" }
  News.Read({ snack("0.3.10") }, seen)
  H.eq(seen, { Snack = "0.3.10", Gone = "0.1.0" })
end)

H.test("a known target becomes a link that reads back, an unknown one plain text", function()
  local News = news()
  local text = News.Text("See [Shopping](shop) or [Nothing](gone).", "Snack", "2ec4b6", function(t) return t == "shop" end)
  H.eq(text, "See |cff2ec4b6|Haddon:OmnyForever:Snack:shop|hShopping|h|r or Nothing.")
  H.eq({ News.Link(text:match("|H(.-)|h")) }, { "Snack", "shop" })
  H.eq(News.Link("addon:OmnyArcade:join:1"), nil)
  H.eq(News.Link("item:2589"), nil)
end)
