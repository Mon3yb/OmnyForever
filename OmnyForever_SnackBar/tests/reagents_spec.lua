-- Reagents: the shipped list, what a character saved, and which ones show.
local H = require("harness")
local ns = H.loadCore()
local Reagents, Snacks = ns.Reagents, ns.Snacks

print("Reagents")

local ANKH, KINGS, DIVINITY, POWDER, RUNE_T, RUNE_P, FEATHER, SHARD = 17030, 21177, 17033, 17020, 17031, 17032, 17056, 6265
local HOLY, SACRED, MAPLE, IRONWOOD, FLASH, VIAL = 17028, 17029, 17034, 17038, 5140, 8925

local function ids(rows)
  local list = {}
  for i, r in ipairs(rows) do list[i] = r.id end
  return list
end

local function known(...)
  local set = {}
  for _, id in ipairs({ ... }) do set[id] = true end
  return function(id) return set[id] == true end
end

local function row(rows, id)
  for _, r in ipairs(rows) do
    if r.id == id then return r end
  end
end

H.test("each class has its Reagents, a warrior none", function()
  H.eq(ids(Reagents.For("SHAMAN")), { ANKH, 17057, 17058 })
  H.eq(ids(Reagents.For("PALADIN")), { DIVINITY, KINGS })
  H.eq(ids(Reagents.For("MAGE")), { POWDER, RUNE_T, RUNE_P, FEATHER })
  H.eq({ #Reagents.For("WARRIOR"), #Reagents.For("HUNTER"), #Reagents.For(nil) }, { 0, 0, 0 })
  H.eq(Reagents.Entry("WARLOCK", SHARD).stack, 1)
  H.eq(Reagents.Entry("WARLOCK", ANKH), nil)
end)

H.test("every shipped entry is whole", function()
  for class, list in pairs(Reagents.LIST) do
    local seen = {}
    for _, e in ipairs(list) do
      H.eq({ type(e.id), type(e.stack), e.stack >= 1, #e.uses >= 1, seen[e.id] }, { "number", "number", true, true, nil }, class .. " " .. tostring(e.id))
      seen[e.id] = true
      for _, use in ipairs(e.uses) do
        H.eq({ type(use[1]), type(use[2]), use[3] >= 1, use[4] >= 1 }, { "number", "string", true, true }, class .. " " .. e.id)
      end
    end
  end
end)

H.test("Show at starts at a fifth of a stack, at least 1", function()
  H.eq(Reagents.DefaultShowAt(Reagents.Entry("PALADIN", KINGS)), 20)
  H.eq(Reagents.DefaultShowAt(Reagents.Entry("SHAMAN", ANKH)), 1)
  H.eq(Reagents.DefaultShowAt(Reagents.Entry("PRIEST", SACRED)), 4)
  H.eq(Reagents.DefaultShowAt(Reagents.Entry("WARLOCK", SHARD)), 2)
end)

H.test("on by default: the Reagents of the highest rank the character knows", function()
  -- Rebirth rank 1 (20484) and rank 5 (20748) known: only the Ironwood Seed.
  H.eq(Reagents.DefaultOn("DRUID", known(20484, 20748)), { [IRONWOOD] = true })
  H.eq(Reagents.DefaultOn("DRUID", known(20484)), { [MAPLE] = true })
  -- Prayer of Fortitude rank 1 only: the Holy Candle; with rank 2 the Sacred one.
  H.eq(Reagents.DefaultOn("PRIEST", known(21562)), { [HOLY] = true })
  H.eq(Reagents.DefaultOn("PRIEST", known(21562, 21564)), { [SACRED] = true })
  H.eq(Reagents.DefaultOn("PRIEST", known()), {})
end)

H.test("poison materials and utility Reagents start off", function()
  local all = function() return true end
  local rogue = Reagents.DefaultOn("ROGUE", all)
  H.eq({ rogue[FLASH], rogue[5530], rogue[VIAL] }, { true, true, nil })
  H.eq(Reagents.DefaultOn("MAGE", all)[FEATHER], nil)
  H.eq(Reagents.DefaultOn("SHAMAN", all), { [ANKH] = true })
end)

H.test("a Reagent is low at or below Show at, also at 0", function()
  local on = { [KINGS] = true }
  local function low(count) return row(Reagents.Rows("PALADIN", {}, { [KINGS] = count }, on), KINGS).low end
  H.eq({ low(21), low(20), low(19), low(0), low(nil) }, { false, true, true, true, true })
end)

H.test("the player's switch and numbers win over the shipped ones", function()
  local saved = {}
  H.eq({ Reagents.SetOn(saved, DIVINITY, true), Reagents.SetOn(saved, KINGS, false), Reagents.SetOn(saved, KINGS, "no") }, { true, true, false })
  H.eq({ Reagents.SetShowAt(saved, KINGS, 40), Reagents.SetWant(saved, KINGS, "100"), Reagents.SetShowAt(saved, DIVINITY, 0) }, { true, true, true })
  local rows = Reagents.Rows("PALADIN", saved, { [KINGS] = 30, [DIVINITY] = 1 }, { [KINGS] = true })
  local k, d = row(rows, KINGS), row(rows, DIVINITY)
  H.eq({ k.on, k.showAt, k.shipped, k.want, k.low, k.count }, { false, 40, 20, 100, true, 30 })
  H.eq({ d.on, d.showAt, d.low, d.want }, { true, 0, false, nil })
  -- clearing goes back to the shipped number
  H.eq({ Reagents.SetShowAt(saved, KINGS, ""), Reagents.SetWant(saved, KINGS, 0) }, { true, true })
  k = row(Reagents.Rows("PALADIN", saved, {}, {}), KINGS)
  H.eq({ k.showAt, k.want }, { 20, nil })
end)

H.test("numbers out of range are refused or fitted", function()
  local saved = {}
  H.eq({ Reagents.SetShowAt(saved, ANKH, -1), Reagents.SetShowAt(saved, ANKH, "x"), Reagents.SetWant(saved, ANKH, -3) }, { false, false, false })
  H.eq({ Reagents.SetShowAt(saved, ANKH, 2.9), Reagents.SetWant(saved, ANKH, 123456) }, { true, true })
  H.eq(saved[ANKH], { showAt = 2, want = Reagents.MAX })
end)

H.test("Soul Shards take no Want", function()
  local saved = {}
  H.eq(Reagents.SetWant(saved, SHARD, 10), false)
  local r = row(Reagents.Rows("WARLOCK", saved, { [SHARD] = 2 }, { [SHARD] = true }), SHARD)
  H.eq({ r.canWant, r.want, r.low, r.showAt }, { false, nil, true, 2 })
end)

H.test("broken saved values are repaired", function()
  local saved = { [ANKH] = { on = "yes", showAt = -2, want = "5" }, [KINGS] = "x", bad = { on = true }, [SHARD] = { want = 9, on = true }, [FLASH] = {} }
  H.eq(Reagents.Clean(saved), { [ANKH] = { want = 5 }, [SHARD] = { on = true } })
  H.eq(Reagents.Clean(nil), {})
end)

H.test("the Strip shows what is on, low and not Dismissed", function()
  local rows = Reagents.Rows("MAGE", {}, { [POWDER] = 2, [RUNE_T] = 9, [RUNE_P] = 0, [FEATHER] = 0 }, { [POWDER] = true, [RUNE_T] = true, [RUNE_P] = true })
  H.eq(ids(Reagents.Shown(rows)), { POWDER, RUNE_P })
  H.eq(ids(Reagents.Shown(rows, { [POWDER] = true })), { RUNE_P })
  H.eq(ids(Reagents.Shown(rows, {})), { POWDER, RUNE_P })
end)

H.test("a Reagent names the spells that use it, each once", function()
  H.eq(Reagents.SpellNames(row(Reagents.Rows("PRIEST"), SACRED)), { "Prayer of Fortitude", "Prayer of Shadow Protection", "Prayer of Spirit" })
  H.eq(Reagents.SpellNames(row(Reagents.Rows("SHAMAN"), ANKH)), { "Reincarnation" })
end)

H.test("the store keeps a character's Reagents apart from its Setups", function()
  local store = Snacks.Open({})
  H.eq(store:Reagents("Ann Bee"), nil)
  local saved = store:Reagents("Ann Bee", true)
  Reagents.SetOn(saved, ANKH, true)
  H.eq(store:Reagents("Ann Bee"), { [ANKH] = { on = true } })
  H.eq(#store:Setups("Ann Bee"), 1)
  H.eq(store:Reagents("Someone Else"), nil)
end)

H.test("the Strip's own place is kept and repaired, and it starts beside the Bar", function()
  local db = {}
  local store = Snacks.Open(db)
  H.eq({ store:Settings().reagentsDocked, store:StripPosition() }, { true })
  store:SetStripPosition({ point = "LEFT", x = 5 })
  H.eq(store:StripPosition(), { point = "LEFT", relPoint = "LEFT", x = 5, y = 0 })
  db.reagentsPosition = { point = 3 }
  H.eq(store:StripPosition(), nil)
  store:SetStripPosition(nil)
  H.eq(db.reagentsPosition, nil)
end)

H.test("ammunition: the row of the item in the slot, followed by a hunter, its numbers kept for any arrow", function()
  local function first(class, saved, ammo) return Reagents.Rows(class, saved, {}, {}, ammo)[1] end
  local r = first("HUNTER", nil, { itemID = 2512, count = 200 })
  H.eq({ r.id, r.itemID, r.on, r.low, r.showAt, r.canWant }, { 0, 2512, true, true, 200, true })
  r = first("ROGUE", nil, { itemID = 2512, count = 5 })
  H.eq({ r.id, r.on }, { 0, false })
  H.eq(#Reagents.Rows("HUNTER", nil, {}, {}), 0)
  local saved = {}
  Reagents.SetShowAt(saved, Reagents.AMMO, 400)
  H.eq(Reagents.Clean(saved), { [0] = { showAt = 400 } })
  H.eq(first("HUNTER", saved, { itemID = 2515, count = 300 }).low, true)
  r = first("HUNTER", saved, {})
  H.eq({ r.itemID, r.count, r.low }, { nil, 0, true })
end)
