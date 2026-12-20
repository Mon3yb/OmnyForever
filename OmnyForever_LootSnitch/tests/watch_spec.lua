local H = require("harness")
local ns = H.loadCore()
local Watch = ns.Watch
print("Watch")

local GROUP = { method = "group", threshold = 2 }
local NBG = { method = "needbeforegreed", threshold = 2 }

H.test("outside a group nothing shows", function()
  local w = Watch.New()
  H.eq(w:Update(false, nil), nil)
  H.eq(w:Current(), nil)
end)

H.test("joining a group shows its rules once", function()
  local w = Watch.New()
  local what = w:Update(true, GROUP)
  H.eq(what.kind, "joined")
  H.eq(w:Update(true, GROUP), nil)
end)

H.test("no loot method read: nothing, and the next read still counts as joining", function()
  local w = Watch.New()
  H.eq(w:Update(true, nil), nil)
  H.eq(w:Update(true, { method = nil }), nil)
  H.eq(w:Update(true, GROUP).kind, "joined")
end)

H.test("a change gives the old and the new rules", function()
  local w = Watch.New()
  w:Update(true, GROUP)
  local what = w:Update(true, NBG)
  H.eq({ what.kind, what.old.method, what.new.method }, { "changed", "group", "needbeforegreed" })
end)

H.test("leaving forgets the group: the next group is joined anew", function()
  local w = Watch.New()
  w:Update(true, NBG)
  w:Update(false, nil)
  H.eq(w:Update(true, GROUP).kind, "joined")
end)

H.test("master loot waits for the master looter's name, then shows it", function()
  local w = Watch.New()
  w:Update(true, GROUP)
  H.eq(w:Update(true, { method = "masterlooter", threshold = 2 }).kind, "wait")
  local what = w:Update(true, { method = "masterlooter", master = "Bonk", threshold = 2 })
  H.eq({ what.kind, what.new.master }, { "changed", "Bonk" })
end)

H.test("a master looter that stays unknown is shown as ? after the tries", function()
  local w = Watch.New()
  for _ = 1, Watch.MASTER_TRIES do H.eq(w:Update(true, { method = "masterlooter" }).kind, "wait") end
  local what = w:Update(true, { method = "masterlooter" })
  H.eq(what.kind, "joined")
  H.eq(what.text:find("?", 1, true) ~= nil, true)
end)

H.test("a new master looter is a change", function()
  local w = Watch.New()
  w:Update(true, { method = "masterlooter", master = "Omny" })
  local what = w:Update(true, { method = "masterlooter", master = "Bonk" })
  H.eq(what.kind, "changed")
end)
