-- Core/Mail.lua and Core/Bosses.lua: the dungeons whose bosses' blue items
-- stay for the mail, what a window leaves, the Receipts and the mailbox.
local H = require("harness")
local ns = H.loadCore()
local Mail = ns.Mail

print("Mail")

local ZF, STRAT = 209, 329
local DAY = 86400
local function corpse(npc, n) return "Creature-0-27355-209-8021626-" .. npc .. "-00000000" .. (n or "A") end
local function left(mail, guid, id, at, map, who)
  return mail:Leave({ guid = guid, id = id, map = map or ZF, who = who or "me", boss = "B", npc = 7272, count = 1 }, at)
end
-- A mail sent at `sent`, seen at `now`, holding the items.
local function mailAt(sent, now, ...)
  local items = {}
  for i, id in ipairs({ ... }) do items[i] = { id = id, count = 1 } end
  return { daysLeft = 30 - (now - sent) / DAY, items = items }
end
local function states(mail)
  local t = {}
  for i, e in ipairs(mail.db.items) do t[i] = e.id .. " " .. e.state end
  return t
end

H.test("nothing is on at first; a dungeon goes on and off by itself", function()
  local mail = Mail.Open({})
  H.eq({ mail:On(ZF), mail:CountOn(), mail:Set(ZF, true), mail:Set(ZF, true), mail:On(ZF), mail:On(STRAT), mail:CountOn() },
    { false, 0, true, false, true, false, 1 })
  H.eq({ mail:Set(ZF, false), mail:On(ZF), mail:Set(4711, true), mail:On(nil) }, { true, false, false, false })
end)

H.test("only alone, in a dungeon that is on, while InstaYoink loots by itself", function()
  local mail = Mail.Open({ on = { [ZF] = true } })
  local place = { kind = "party", map = ZF }
  H.eq(mail:Here(place, false, true), ZF)
  H.eq(mail:Here(place, true, true), nil, "in a group")
  H.eq(mail:Here(place, false, false), nil, "the game auto-loots")
  H.eq(mail:Here({ kind = "party", map = STRAT }, false, true), nil, "off there")
  H.eq(mail:Here({ kind = "raid", map = ZF }, false, true), nil)
  H.eq(mail:Here({ kind = "none" }, false, true), nil)
  H.eq(mail:Here(nil, false, true), nil)
end)

H.test("a boss' blue item stays; other colours, quest items, rares, other mobs and hidden corpses do not", function()
  local function keeps(change, guids, map)
    local s = { kind = "item", id = 1, quality = 3, bind = 1 }
    for k, v in pairs(change or {}) do s[k] = v end
    return Mail.Keeps(s, guids or { corpse(7272) }, map or ZF) ~= nil
  end
  H.eq(Mail.Keeps({ kind = "item", id = 1, quality = 3 }, { corpse(7272) }, ZF),
    { guid = corpse(7272), npc = 7272, boss = "Theka the Martyr" })
  H.eq({ keeps({ bind = 0 }), keeps({ quality = 2 }), keeps({ quality = 4 }), keeps({ quest = true }), keeps({ bind = 4 }) },
    { true, false, false, false, false })
  H.eq({ keeps({ kind = "money" }), keeps(nil, { corpse(10081) }), keeps(nil, { corpse(7604) }), keeps(nil, {}),
    keeps(nil, { corpse(7272), corpse(7273) }), keeps(nil, { "GameObject-0-1-209-5-7272-00" }), keeps(nil, nil, STRAT) },
    { false, false, false, false, false, false, false })
  H.eq(Mail.Keeps({ kind = "item", id = 1, quality = 3 }, nil, ZF), nil, "a hidden corpse")
end)

H.test("an item is a Receipt once per corpse, and none when taken by hand", function()
  local mail = Mail.Open({})
  H.eq({ left(mail, corpse(7272), 1, 100), left(mail, corpse(7272), 1, 120), left(mail, corpse(7272, "B"), 1, 130) }, { true, false, true })
  H.eq({ mail:Opened(corpse(7272)), mail:Opened(corpse(7273)) }, { true, false })
  H.eq({ mail:Taken(corpse(7272), 1), mail:Taken(corpse(7272), 1), #mail.db.items }, { true, false, 1 })
end)

H.test("one mail with the items of several bosses: each arrives, the dungeon is proven", function()
  local mail = Mail.Open({ on = { [STRAT] = true } })
  left(mail, corpse(1), 11, 1000, STRAT)
  left(mail, corpse(2), 12, 1100, STRAT)
  mail:Moved("me", nil, 1200)
  H.eq(mail:Proof(STRAT), nil)
  local news = mail:Read("me", 1300, { mailAt(1200, 1300, 11, 12, 99) })
  H.eq({ #news, news[1].map, news[1].arrived, news[1].first }, { 1, STRAT, 2, true })
  H.eq({ news[1].items[1].id, news[1].items[2].id }, { 11, 12 })
  H.eq(states(mail), { "11 arrived", "12 arrived" })
  H.eq({ mail:Proof(STRAT), mail:On(STRAT) }, { "ok", true })
  H.eq(mail:Read("me", 1310, { mailAt(1200, 1310, 11, 12) }), {}, "still in the mailbox: no news")
end)

H.test("the same item of an earlier run, still in the mailbox, is not taken for the new one", function()
  local mail = Mail.Open({})
  left(mail, corpse(1), 11, 1000)
  mail:Read("me", 1300, { mailAt(1200, 1300, 11) })
  left(mail, corpse(1, "B"), 11, 5000)
  H.eq(mail:Read("me", 5100, { mailAt(1200, 5100, 11) }), {})
  H.eq(states(mail), { "11 arrived", "11 left" })
  H.eq(#mail:Read("me", 5300, { mailAt(1200, 5300, 11), mailAt(5200, 5300, 11) }), 1)
  H.eq(states(mail), { "11 arrived", "11 arrived" })
end)

H.test("an old mail with the item is no proof for one left later", function()
  local mail = Mail.Open({})
  left(mail, corpse(1), 11, 50000)
  H.eq(mail:Read("me", 50100, { mailAt(1000, 50100, 11) }), {})
end)

H.test("not in the mail at two visits after leaving: missing, and the dungeon goes off", function()
  local mail = Mail.Open({ on = { [ZF] = true } })
  left(mail, corpse(1), 11, 1000)
  H.eq(mail:Closed("me", 99999), {}, "still in the dungeon")
  mail:Moved("me", ZF, 1100)
  H.eq(mail.db.items[1].out, nil)
  mail:Moved("me", nil, 1200)
  H.eq(mail:Closed("me", 1300), {}, "too soon after leaving")
  H.eq(mail:Closed("me", 1200 + Mail.OUT_MIN), {})
  H.eq(mail:Closed("other", 9000), {}, "another character's mailbox")
  H.eq(mail:On(ZF), true)
  H.eq(mail:Closed("me", 9000), { { map = ZF, missing = 1, off = true } })
  H.eq({ states(mail)[1], mail:On(ZF), mail:Proof(ZF) }, { "11 missing", false, "bad" })
  H.eq({ mail:Set(ZF, true), mail:Proof(ZF) }, { true, nil }, "on again: it has to prove itself anew")
  H.eq(#mail:Read("me", 9500, { mailAt(9400, 9500, 11) }), 1, "it came late after all")
  H.eq({ states(mail)[1], mail:Proof(ZF) }, { "11 arrived", "ok" })
end)

H.test("another character's Receipts are not matched", function()
  local mail = Mail.Open({})
  left(mail, corpse(1), 11, 1000, ZF, "alt")
  mail:Moved("me", nil, 1200)
  H.eq(mail:Read("me", 1300, { mailAt(1200, 1300, 11) }), {})
  H.eq(mail.db.items[1].out, nil)
end)

H.test("the Receipts to show: missing, expected, arrived, the newest first, with their counts", function()
  local mail = Mail.Open({})
  for i = 1, 5 do left(mail, corpse(1, "N" .. i), i, i) end
  mail.db.items[1].state, mail.db.items[2].state, mail.db.items[4].state = "arrived", "missing", "arrived"
  local list, counts = mail:Receipts()
  local ids = {}
  for i, e in ipairs(list) do ids[i] = e.id end
  H.eq(ids, { 2, 5, 3, 4, 1 })
  H.eq(counts, { all = 5, left = 2, arrived = 2, missing = 1 })
  H.eq(#mail:Receipts("arrived"), 2)
end)

H.test("at most MAX Receipts: the oldest that is settled goes, not one still expected", function()
  local mail = Mail.Open({})
  for i = 1, Mail.MAX do left(mail, corpse(1, "N" .. i), i, i) end
  mail.db.items[3].state = "arrived"
  left(mail, corpse(1, "new"), 9999, 9999)
  H.eq({ #mail.db.items, mail.db.items[1].id, mail.db.items[3].id }, { Mail.MAX, 1, 4 })
end)

H.test("the dungeons: the group finder's wings as one, the client's names, those entered, by name", function()
  local mail = Mail.Open({ places = { [777] = "New Dungeon" } })
  local list = mail:Dungeons({ { map = STRAT, name = "Stratholme (Main Gate)" }, { map = STRAT, name = "Stratholme (Service Gate)" },
    { map = 189, name = "Scarlet Monastery - Library" }, { map = ZF, name = "Zul'Farrak" } },
    function(map) return map == 36 and "Die Todesminen" or nil end)
  local by, seen = {}, {}
  for i, d in ipairs(list) do by[d.map] = d; seen[i] = d.map end
  H.eq(#list, 29) -- the 28 dungeons with known bosses and the new one
  H.eq({ by[STRAT].name, by[189].name, by[36].name, by[777].name }, { "Stratholme", "Scarlet Monastery", "Die Todesminen", "New Dungeon" })
  H.eq({ by[STRAT].known, by[777].known }, { true, false })
  H.eq(seen[#seen], ZF)
end)

H.test("a broken save: junk is left out", function()
  local mail = Mail.Open({ on = { [ZF] = true, x = true, [5] = 1 }, proof = { [ZF] = "maybe" }, places = 3,
    items = { 1, { guid = "a" }, { guid = "a", id = 1, map = 2, at = 3, state = "left" } } })
  H.eq({ mail:CountOn(), mail:Proof(ZF), #mail.db.items }, { 1, "ok", 1 })
end)

H.test("every dungeon of the boss list has a name and bosses", function()
  local n = 0
  for map, d in pairs(ns.Bosses) do
    n = n + 1
    assert(type(map) == "number" and type(d.name) == "string" and next(d.npcs), tostring(map))
  end
  H.eq(n, 28)
end)

H.test("one missing while the rest of its run arrived: the dungeon stays on; it can be forgotten", function()
  local mail = Mail.Open({})
  mail:Set(ZF, true)
  left(mail, corpse(1), 11, 1000)
  left(mail, corpse(2), 12, 1000)
  mail:Moved("me", nil, 1200)
  mail:Read("me", 1300, { mailAt(1200, 1300, 11) })
  mail:Closed("me", 5000)
  H.eq(mail:Closed("me", 9000), { { map = ZF, missing = 1 } })
  H.eq({ mail:On(ZF), mail:Proof(ZF) }, { true, "ok" })
  local list = mail:Receipts()
  H.eq({ mail:Forget(list[2]), mail:Forget(list[1]), #mail.db.items }, { false, true, 1 })
end)
