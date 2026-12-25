-- What the account owned per day, what changed, the chart's scale.
local H = require("harness")
local ns = H.loadCore()
local Wealth, Ledger, Format = ns.Wealth, ns.Ledger, ns.Format

io.write("Wealth\n")

local function ledger(entries)
  local l = Ledger.Open({}, "x")
  for _, e in ipairs(entries) do l:Record(e[1], e[2], e[3]) end
  return l
end
local function session(day, money, value)
  return { startedAt = day, money = money, items = value and { { id = 1, count = 1, value = value, source = "vendor" } } or {} }
end
local function same(t) return t end

H.test("a day keeps what was there before; the Stock is not known before it was first noted", function()
  local gold = ledger({ { "A", 10, 500 }, { "B", 11, 50 }, { "A", 12, 300 } })
  local stock = ledger({ { "A", 12, 1000 }, { "A", 13, 1200 } })
  local days = Wealth.Days(gold, stock, { session(11, 20, 100), session(11, 5), session(99, 1), session(nil, 1) }, 13, same)
  H.eq(#days, 4)
  H.eq({ days[1].gold, days[1].change, days[1].stock, days[1].net }, { 550, 0, nil, nil }) -- B counts from its first value
  H.eq({ days[2].gold, days[2].farmed, days[2].looted, days[2].sessions }, { 550, 125, 25, 2 })
  H.eq({ days[3].gold, days[3].change, days[3].stock, days[3].net, days[3].stockChange }, { 350, -200, 1000, 1350, nil })
  H.eq({ days[4].gold, days[4].change, days[4].stockChange, days[4].net, days[4].who }, { 350, 0, 200, 1550, { A = 300, B = 50 } })
  H.eq({ Wealth.Since(days, "gold", 1) }, { 0, 1 })
  H.eq({ Wealth.Since(days, "gold", 7) }, { -200, 3 })
  H.eq({ Wealth.Since(days, "net", 7) }, { 200, 1 })
  H.eq(Wealth.Since({ days[1] }, "gold", 7), nil)
end)

H.test("nothing recorded or no date: no days", function()
  H.eq(Wealth.Days(ledger({}), ledger({}), {}, 13, same), {})
  H.eq(Wealth.Days(ledger({ { "A", 10, 5 } }), ledger({}), {}, nil, same), {})
end)

H.test("gold and Stock as shown add up to the Net Worth", function()
  H.eq({ Wealth.Parts({ gold = 19999, net = 39998 }, 10000) }, { 10000, 20000 })
  H.eq({ Wealth.Parts({ gold = 199, net = 398 }, 100) }, { 100, 200 })
end)

H.test("the chart's lines: at most four steps, the top one above everything", function()
  H.eq({ Wealth.Scale(13770000) }, { 5000000, 15000000 })
  H.eq({ Wealth.Scale(0) }, { 10000, 10000 })
  H.eq({ Wealth.Scale(8020000) }, { 2500000, 10000000 })
end)

H.test("short amounts", function()
  H.eq({ Format.Short(8024455), Format.Short(364099), Format.Short(4199), Format.Short(7), Format.Short(0) },
    { "802g", "36g 40s", "41s", "7c", "0c" })
  H.eq({ Format.Coarse(319999), Format.Coarse(2999), Format.Coarse(7) }, { "31g", "29s", "7c" })
  H.eq({ Format.ShortChange(123799), Format.ShortChange(-10000), Format.ShortChange(0) }, { "+12g 37s", "-1g", "0c" })
  H.eq(Format.Day(2026, 12, 1), "01.12.")
  H.eq(Format.LinkColor("|cnIQ3:|Hitem"), 3)
  H.eq({ Format.LinkColor("|cff0070dd|H") }, { 0, 112 / 255, 221 / 255 })
  H.eq(Format.LinkColor("x"), nil)
  H.eq({ Format.LinkQuality("|cnIQ0:|Hitem"), Format.LinkQuality("|cnIQ4:|Hitem") }, { 0, 4 })
  H.eq({ Format.LinkQuality("|cff0070dd|H") }, {}, "a plain colour names no quality")
  H.eq({ Format.LinkQuality(nil) }, {})
end)
