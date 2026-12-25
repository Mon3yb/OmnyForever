-- What a Setup is worth: the Gains of its Snacks and the Wipe Cost.
local H = require("harness")
local ns = H.loadCore()
local Gains, Overlap = ns.Gains, ns.Overlap

print("Gains")

local TITANS, SUPREME, MONGOOSE, GREATER_AGI, GIANTS, JUJU_POWER = 13510, 13512, 13452, 9187, 9206, 12451
local SQUID, FLANK, WIZARD_OIL, MANA_OIL, STONE, MANA_POTION, JUJU_MIGHT, FIREWATER = 13928, 250069, 20749, 20748, 12404, 13444, 12460, 12820

local function work(...)
  local rows = {}
  for i, r in ipairs({ ... }) do rows[i] = type(r) == "table" and r or { itemID = r } end
  return Gains.Work(rows)
end

local function parts(result)
  local list = {}
  for i, line in ipairs(result.lines) do list[i] = line.part end
  return list
end

H.test("a Buff's stats are named in a fixed order", function()
  H.eq(Gains.Of(MONGOOSE), { Agi = 25, crit = 2 })
  H.eq(Gains.Text(Gains.Of(MONGOOSE)), "+25 Agility, +2% crit")
  H.eq(Gains.Text({ sp = 150, Int = 4 }), "+4 Intellect, +150 spell damage")
  H.eq(Gains.Text({ sp = 150, Int = 4, crit = 2, mp5 = 12, armor = 450 }, true), "+4 Int, +2% crit, +150 SP, +12 MP5, +450 armor")
  H.eq({ Gains.Of(MANA_POTION), Gains.Text(nil) }, { nil, "" })
end)

H.test("the shipped amounts agree with the stacking list", function()
  for id, own in pairs(Overlap.STATS) do
    for _, stat in ipairs({ "Str", "Agi", "Sta", "Int", "Spi", "crit" }) do
      if type(own[stat]) == "number" then H.eq((Gains.Of(id) or {})[stat], own[stat], "item " .. id .. " " .. stat) end
    end
  end
end)

H.test("flasks and Well Fed stay through death, elixirs do not", function()
  H.eq({ Gains.Keeps(TITANS), Gains.Keeps(SQUID), Gains.Keeps(FLANK), Gains.Keeps(MONGOOSE), Gains.Keeps(JUJU_POWER), Gains.Keeps(1) },
    { true, true, true, false, false, false })
end)

H.test("a wipe costs one of each Snack whose Buff ends with a death", function()
  local r = work({ itemID = TITANS, price = 900000 }, { itemID = MONGOOSE, price = 30000 }, { itemID = GIANTS, price = 12000 },
    { itemID = SQUID, price = 500 }, { itemID = MANA_POTION, price = 20000 }, { itemID = JUJU_POWER })
  H.eq(parts(r), { "kept", "wipe", "wipe", "kept", "none", "wipe" })
  H.eq(r.wipe, { cost = 42000, count = 3, unpriced = 1 })
  H.eq(r.full, { cost = 942500, count = 5, unpriced = 1 })
end)

H.test("a Snack only known to give a Buff counts for the wipe, without stats", function()
  local r = work({ itemID = 999001, price = 100, buff = true }, { itemID = 999002, price = 100 })
  H.eq(parts(r), { "wipe", "none" })
  H.eq({ r.wipe.cost, r.full.count, next(r.stats) }, { 100, 1, nil })
end)

H.test("the Gains add up; of two elixirs of one stat the stronger counts", function()
  local r = work(MONGOOSE, GREATER_AGI, GIANTS, JUJU_POWER, TITANS, SQUID)
  H.eq(r.stats, { Agi = 25, Str = 30, crit = 3, hp = 1200 })
  H.eq(Gains.Text(r.stats), "+30 Strength, +25 Agility, +3% crit, +1200 health")
end)

H.test("only the first flask, Well Fed and oil of a Setup count", function()
  local r = work({ itemID = SUPREME, price = 100 }, { itemID = TITANS, price = 100 }, FLANK, SQUID, WIZARD_OIL, MANA_OIL)
  H.eq(parts(r), { "kept", "off", "kept", "off", "kept", "off" })
  H.eq({ r.lines[2].why, r.lines[4].why, r.lines[6].why },
    { "one flask at a time", "one Well Fed at a time", "one oil or stone on a weapon" })
  H.eq(r.stats, { sp = 186, heal = 36, spcrit = 1, Agi = 20 })
  H.eq(r.full, { cost = 100, count = 3, unpriced = 2 })
end)

H.test("Snacks that don't stack whatever their stat count once", function()
  local r = work(JUJU_MIGHT, FIREWATER)
  H.eq({ parts(r), r.lines[2].why, r.stats }, { { "wipe", "off" }, "one attack power at a time", { ap = 40 } })
end)

H.test("an oil costs one charge, a stone the whole item; neither is lost to a wipe", function()
  local r = work({ itemID = WIZARD_OIL, price = 50000 }, { itemID = MONGOOSE, price = 30000 })
  H.eq({ r.lines[1].price, r.lines[1].part, r.wipe.cost, r.full.cost }, { 10000, "kept", 30000, 40000 })
  H.eq(work({ itemID = STONE, price = 800 }).lines[1], { itemID = STONE, part = "kept", price = 800, stats = { wdmg = 8 } })
end)

H.test("weapon Snacks count one for each weapon held that takes them", function()
  local INSTANT, DEADLY, CRIPPLING = 8928, 8985, 3776
  local r = work({ itemID = INSTANT, price = 100, hands = 2 }, { itemID = DEADLY, price = 60, hands = 2 }, { itemID = CRIPPLING, hands = 2 },
    { itemID = STONE, hands = 2 })
  H.eq({ parts(r), r.lines[3].why, r.full.cost, r.wipe.count }, { { "kept", "kept", "off", "kept" }, "one imbue on a weapon", 160, 0 })
  H.eq(parts(work({ itemID = INSTANT, hands = 1 }, { itemID = DEADLY, hands = 1 })), { "kept", "off" })
  H.eq(parts(work({ itemID = INSTANT, hands = 0 }, DEADLY)), { "kept", "off" })
end)

H.test("a potion with a Buff of a few minutes counts for neither", function()
  local STONESHIELD = 13455
  local r = work({ itemID = STONESHIELD, price = 500, buff = true }, { itemID = MONGOOSE, price = 300 })
  H.eq({ parts(r), r.wipe.cost, r.full.cost, r.stats }, { { "none", "wipe" }, 300, 300, { Agi = 25, crit = 2 } })
  H.eq(r.lines[1].stats, { armor = 2000 })
end)

H.test("an empty Setup is worth nothing", function()
  local r = work()
  H.eq({ r.wipe.count, r.full.count, Gains.Text(r.stats) }, { 0, 0, "" })
end)
