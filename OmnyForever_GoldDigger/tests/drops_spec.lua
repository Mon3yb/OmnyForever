-- Drop Rates: what a mob's corpses held, per 100 corpses looted alone.
local H = require("harness")
local ns = H.loadCore()
local Drops, Session, Source = ns.Drops, ns.Session, ns.Source

io.write("Drops\n")

local MOB, CLOTH, RING, LEATHER = 7246, 4338, 1520, 8170
local function isLeather(id) return id == LEATHER end
local function of(sessions, chosen) return Drops.Of(sessions, MOB, chosen, isLeather) end
local function session(sources) return { items = { { id = CLOTH, link = "[Cloth]", count = 1 } }, sources = sources } end
local function corpses(n, items, more)
  local e = { kind = "mob", id = MOB, looted = n, money = 0, items = items or {} }
  for k, v in pairs(more or {}) do e[k] = v end
  return e
end

H.test("all Sessions, zones and items of the mob add up; other Sources stay out", function()
  local a = session({ corpses(20, { [CLOTH] = 30 }, { zone = "A" }), corpses(10, { [CLOTH] = 10 }, { zone = "B", money = 50 }),
    { kind = "gather", id = MOB, looted = 9, money = 0, items = { [CLOTH] = 9 } }, { kind = "mob", id = 1, looted = 9, money = 0, items = { [CLOTH] = 9 } },
    { kind = "hidden", looted = 5, money = 0, items = { [CLOTH] = 9 } }, { kind = "roll", looted = 0, money = 0, items = { [CLOTH] = 9 } } })
  local d = of({ a, session({ corpses(20, { [CLOTH] = 5, [RING] = 1 }) }), { items = {} } }, a)
  H.eq({ d.alone.corpses, d.alone.here, d.alone.money, d.alone.rated, d.group }, { 50, 30, 50, true })
  local cloth, ring = d.alone.items[1], d.alone.items[2]
  H.eq({ cloth.id, cloth.link, cloth.count, cloth.per100, cloth.unsure }, { CLOTH, "[Cloth]", 45, 90, false })
  H.eq({ ring.count, ring.per100, ring.unsure }, { 1, 2, true }, "found only once: unsure")
  H.eq(of({}), {})
end)

H.test("few corpses: no rate under 10, an unsure one under 30", function()
  local few = of({ session({ corpses(9, { [CLOTH] = 9 }) }) }).alone
  H.eq({ few.rated, few.items[1].per100 }, { false })
  local some = of({ session({ corpses(29, { [CLOTH] = 29 }) }) }).alone
  H.eq({ some.rated, some.items[1].unsure }, { true, true })
end)

H.test("a group's corpses have counts of their own and no rate", function()
  local d = of({ session({ corpses(40, { [CLOTH] = 10 }), corpses(80, { [CLOTH] = 5 }, { group = true }) }) })
  H.eq({ d.alone.corpses, d.alone.items[1].count }, { 40, 10 })
  H.eq({ d.group.corpses, d.group.rated, d.group.items[1].count, d.group.items[1].per100 }, { 80, false, 5 })
end)

H.test("skins in an old entry are no drops; what was used up later is", function()
  local d = of({ session({ corpses(40, { [LEATHER] = 40 }, { used = { [RING] = 2 } }) }) })
  H.eq({ #d.alone.items, d.alone.items[1].id, d.alone.items[1].count }, { 1, RING, 2 })
end)

H.test("leather in an entry that kept its drops is a real one, its rate from those corpses alone", function()
  local old = session({ corpses(60, { [LEATHER] = 40, [CLOTH] = 30 }) })
  local d = of({ old, session({ corpses(40, { [LEATHER] = 20, [CLOTH] = 20 }, { drops = { [LEATHER] = 20, [CLOTH] = 20 } }) }) }).alone
  H.eq({ d.corpses, d.items[1].id, d.items[1].per100, d.items[2].id, d.items[2].per100, d.items[2].unsure, d.items[2].on, d.items[2].of },
    { 100, CLOTH, 50, LEATHER, 50, false, 20, 40 })
  d = of({ old, session({ corpses(9, { [LEATHER] = 9 }, { drops = { [LEATHER] = 9 } }) }) }).alone
  H.eq({ d.rated, d.items[2].count, d.items[2].per100 }, { true, 9 }, "too few of those corpses: no rate")
end)

H.test("on how many corpses an item was is told only where it was kept", function()
  local d = of({ session({ corpses(40, { [CLOTH] = 60, [RING] = 6 }), corpses(20, { [CLOTH] = 15 }, { drops = { [CLOTH] = 8 } }) }) }).alone
  H.eq({ d.items[1].on, d.items[1].of }, { 8, 20 })
  H.eq({ d.items[2].on, d.items[2].of }, {})
end)

H.test("who dropped an item: every mob whose corpses held it, the most found first", function()
  local function mob(id, n, items, more)
    local e = { kind = "mob", id = id, looted = n, money = 0, items = items }
    for k, v in pairs(more or {}) do e[k] = v end
    return e
  end
  local sessions = {
    { sources = { mob(MOB, 20, { [RING] = 1 }, { name = "Troll", zone = "Zul'Farrak" }), mob(MOB, 20, { [CLOTH] = 30 }),
      mob(9, 4, { [RING] = 3 }, { zone = "Tanaris" }), mob(9, 2, { [RING] = 1 }, { zone = "Zul'Farrak", group = true }),
      mob(5, 50, { [CLOTH] = 5 }), { kind = "object", id = 3, looted = 1, items = { [RING] = 9 } },
      { kind = "gather", id = MOB, looted = 5, items = { [RING] = 9 } }, { kind = "hidden", looted = 5, items = { [RING] = 9 } } } },
    { sources = { mob(MOB, 10, {}, { used = { [RING] = 4 }, zone = "Zul'Farrak" }) } }, { sources = "odd" }, {},
  }
  local asked = {}
  local by = Drops.By(sessions, RING, function(kind, id) asked[#asked + 1] = kind .. id; return id == 9 and "Basilisk" or nil end, isLeather)
  H.eq(#by, 2, "objects, gathered corpses, hidden windows and mobs without it are none")
  H.eq({ by[1].npc, by[1].name, by[1].zone, by[1].count, by[1].per100, by[1].unsure }, { MOB, "Troll", "Zul'Farrak", 5, 10, false },
    "its rate counts every corpse of the mob looted alone, also those without the item")
  H.eq({ by[2].npc, by[2].name, by[2].zone, by[2].count, by[2].per100 }, { 9, "Basilisk", "Tanaris", 4 },
    "too few corpses alone: a count, no rate; the zone most were found in")
  H.eq(asked, { "mob9" }, "only a mob the Sessions do not name is asked for")
  H.eq(by[1].zones, nil)
end)

H.test("who dropped an item: nobody for a skin, an item never found or anything odd", function()
  local sessions = { { sources = { { kind = "mob", id = MOB, looted = 40, items = { [LEATHER] = 40 } } } } }
  H.eq(Drops.By(sessions, LEATHER, nil, isLeather), {})
  H.eq(Drops.By(sessions, RING, nil, isLeather), {})
  H.eq(#Drops.By(sessions, LEATHER), 1, "without a word on leather it counts")
  H.eq({ Drops.By(sessions, "ring"), Drops.By(nil, RING), Drops.By({}, nil) }, { {}, {}, {} })
  local group = Drops.By({ { sources = { { kind = "mob", id = MOB, looted = 40, group = true, items = { [RING] = 2 } } } } }, RING)
  H.eq({ group[1].count, group[1].per100, group[1].name, group[1].zone }, { 2 }, "found only in a group: no rate")
end)

H.test("a rate as it is written", function()
  H.eq(Drops.RateText({ per100 = 41.5 }), "42%")
  H.eq(Drops.RateText({ per100 = 0.84, unsure = true }), "~0.8%")
  H.eq(Drops.RateText({ per100 = 0.01 }), "0.1%")
  H.eq(Drops.RateText({ per100 = 105.7 }), "106%")
end)

H.test("from the loot windows: two corpses in one, an item in two slots or two messages is on one corpse", function()
  local s, pending = Session.Start(0, {}), {}
  local src = { kind = "mob", id = MOB }
  Source.Window(pending, {
    { item = CLOTH, index = 1, from = { { source = src, guid = "a", quantity = 2 }, { source = src, guid = "b", quantity = 1 } } },
    { item = CLOTH, index = 2, from = { { source = src, guid = "a", quantity = 2 } } },
  }, 0)
  Session.Credit(s, src, false, { looted = 2 })
  for _, count in ipairs({ 1, 4 }) do
    for _, p in ipairs(Source.TakeItem(pending, CLOTH, count, 1)) do
      Session.Credit(s, p.source, false, { item = CLOTH, count = p.count, drops = p.drops })
    end
  end
  H.eq({ s.sources[1].items, s.sources[1].drops }, { { [CLOTH] = 5 }, { [CLOTH] = 2 } })
end)

H.test("a corpse closed with one of two stacks left and opened again is still one corpse with the item", function()
  local pending, memory = {}, Source.Memory()
  local src = { kind = "mob", id = MOB, guid = "Creature-0-1-2-3-40-a" }
  local function slot(index) return { item = CLOTH, index = index, from = { { source = src, guid = src.guid, quantity = 2 } } } end
  local function take(now) return Source.TakeItem(pending, CLOTH, 2, now, nil, memory)[1].drops end
  Source.Window(pending, { slot(1), slot(2) }, 0)
  Source.Cleared(pending, 1)
  H.eq(take(1), 1)
  Source.Closed(pending, memory, 1)
  Source.Window(pending, { slot(1) }, 2)
  H.eq(take(3), nil)
end)

H.test("an item used up stays with its mob as used", function()
  local s = Session.Start(0, {})
  Session.AddItem(s, { id = RING, count = 1 }, { vendor = 5 }, 1)
  Session.Credit(s, { kind = "mob", id = MOB }, false, { looted = 1, item = RING, count = 1, drops = 1 })
  Session.Consume(s, RING, "disenchanted")
  H.eq({ s.sources[1].items, s.sources[1].used }, { {}, { [RING] = 1 } })
  H.eq(of({ s }).alone.items[1].count, 1)
end)

H.test("nothing but leather in a window", function()
  H.eq(Source.OnlyLeather({ { item = LEATHER } }, isLeather), true)
  H.eq(Source.OnlyLeather({ { item = LEATHER }, { money = true } }, isLeather), false)
  H.eq(Source.OnlyLeather({ { item = LEATHER }, { item = CLOTH } }, isLeather), false)
  H.eq(Source.OnlyLeather({}, isLeather), false)
end)

H.test("a window is skinning after a Skinning cast, whatever it holds; not for leather alone", function()
  local cast, hidden = { at = 10, skinning = true }, { at = 10 }
  H.eq(Source.Skinned(nil, 11, true, true), false, "a murloc with nothing but a scale")
  H.eq(Source.Skinned(cast, 11, true, false), true, "a scale the client does not call leather")
  H.eq(Source.Skinned(cast, 10 + Source.SKIN_AGE + 1, true, true), false, "long ago")
  H.eq({ Source.Skinned(cast, 11, false, false), Source.Skinned(cast, 11, false, true) }, { false, true }, "several corpses")
  H.eq({ Source.Skinned(hidden, 11, true, false), Source.Skinned(hidden, 11, true, true) }, { false, true }, "a hidden spell: by the leather")
end)

H.test("a corpse being skinned is gathered, also when its window opens again", function()
  local GUID, memory = "Creature-0-1-2-3-7246-AA", Source.Memory()
  local src, counts = Source.Open(memory, GUID, false, true)
  H.eq({ src.kind, src.id, counts }, { "gather", 7246, true })
  src, counts = Source.Open(memory, GUID, false, false)
  H.eq({ src.kind, counts }, { "gather", false })
end)
