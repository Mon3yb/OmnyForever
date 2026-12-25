-- The Hoard: what the account's characters hold in their bags, banks and mail and
-- what it is worth now, the places kept apart.
local H = require("harness")
local ns = H.loadCore()
local Hoard = ns.Hoard

io.write("Hoard\n")

local CLOTH, CLAW, SWORD, KEY = 14047, 7074, 1482, 11078
local PRICES = {
  [CLOTH] = { vendor = 400, auction = 1500, bind = 0 },
  [CLAW] = { vendor = 7, bind = 0 },
  [SWORD] = { vendor = 5000, auction = 90000, bind = 2 },
  [KEY] = { vendor = 0, bind = 4 },
}
local function pricesOf(id) return PRICES[id] end
local function link(id, name) return "|cffffffff|Hitem:" .. id .. "::::|h[" .. name .. "]|h|r" end
local function stack(id, count, bound, name) return { id = id, count = count, bound = bound, link = link(id, name or ("Item " .. id)) } end

local function holders()
  return {
    { character = "Omny Snack", bags = { stack(CLAW, 10) }, bank = {} },
    { character = "Omny Bonk", bags = { stack(CLOTH, 20), stack(CLOTH, 5), stack(CLAW, 3) }, bank = { stack(CLOTH, 40), stack(SWORD, 1) } },
  }
end
-- An item row in short: "id source bags/bank value".
local function rows(view)
  local list = {}
  for i, r in ipairs(view.items) do
    list[i] = string.format("%d %s %d/%d %s", r.id, tostring(r.source), r.bags, r.bank, tostring(r.value))
  end
  return list
end

H.test("bags and bank are valued apart and add up to the total", function()
  local v = Hoard.View(holders(), pricesOf)
  H.eq({ v.bags, v.bank, v.total }, { 25 * 1500 + 13 * 7, 40 * 1500 + 90000, 25 * 1500 + 13 * 7 + 40 * 1500 + 90000 })
end)

H.test("per character its bags and its bank, the richest first", function()
  H.eq(Hoard.View(holders(), pricesOf).characters, {
    { character = "Omny Bonk", bags = 37521, bank = 150000, mail = 0, total = 187521 },
    { character = "Omny Snack", bags = 70, bank = 0, mail = 0, total = 70 },
  })
end)

H.test("an item is one row whatever stack, place or character holds it, the most valuable first", function()
  H.eq(rows(Hoard.View(holders(), pricesOf)), {
    "14047 auction 25/40 97500", "1482 auction 0/1 90000", "7074 vendor 13/0 91",
  })
end)

H.test("a row knows what one is worth", function()
  local v = Hoard.View(holders(), pricesOf, { place = "bags", character = "Omny Bonk" })
  H.eq(v.items[1].each, 1500)
end)

H.test("the mail is a place of its own", function()
  local list = holders()
  list[1].mail = { stack(CLOTH, 2) }
  local v = Hoard.View(list, pricesOf, { place = "mail" })
  H.eq({ v.mail, v.total, v.shown, v.characters[2].mail, v.items[1].mail, v.items[1].bags, #v.items },
    { 3000, 190591, 3000, 3000, 2, 0, 1 })
end)

H.test("a place shows only what lies there; the totals stay", function()
  local v = Hoard.View(holders(), pricesOf, { place = "bank" })
  H.eq(rows(v), { "1482 auction 0/1 90000", "14047 auction 0/40 60000" })
  H.eq({ v.total, v.shown }, { 187591, 150000 })
end)

H.test("a character shows only what it holds; the totals and the characters stay", function()
  local v = Hoard.View(holders(), pricesOf, { character = "Omny Snack" })
  H.eq(rows(v), { "7074 vendor 10/0 70" })
  H.eq({ v.shown, v.bags, v.bank, v.total, #v.characters }, { 70, 37591, 150000, 187591, 2 })
end)

H.test("a soulbound stack is worth its vendor price and has a row of its own", function()
  local v = Hoard.View({ { character = "A", bags = { stack(SWORD, 1), stack(SWORD, 1, true) }, bank = {} } }, pricesOf)
  H.eq(rows(v), { "1482 auction 1/0 90000", "1482 vendor 1/0 5000" })
end)

H.test("the same item ID under two names (a random suffix) is two rows", function()
  local v = Hoard.View({ { character = "A", bags = { stack(SWORD, 1, nil, "Blade of the Bear"), stack(SWORD, 1, nil, "Blade of the Owl") }, bank = {} } }, pricesOf)
  H.eq(#v.items, 2)
end)

H.test("what no one pays for is no row but counted", function()
  local v = Hoard.View({ { character = "A", bags = { stack(KEY, 1), stack(CLAW, 1) }, bank = {} } }, pricesOf)
  H.eq({ rows(v), v.worthless, v.waiting }, { { "7074 vendor 1/0 7" }, 1, 0 })
end)

H.test("an item the client does not know yet waits: in no total, counted", function()
  local v = Hoard.View({ { character = "A", bags = { stack(999, 4), stack(CLAW, 1) }, bank = { stack(999, 1) } } }, pricesOf)
  H.eq({ v.total, #v.items, v.waiting, v.loading }, { 7, 1, 1, true })
end)

H.test("an item unknown where nothing is shown: the totals are loading, though nothing shown waits", function()
  local v = Hoard.View({ { character = "A", bags = { stack(CLAW, 1) }, bank = { stack(999, 1) } } }, pricesOf, { place = "bags" })
  H.eq({ v.waiting, v.loading, Hoard.View(holders(), pricesOf).loading }, { 0, true, false })
end)

H.test("each item is priced once", function()
  local asked = 0
  Hoard.View(holders(), function(id) asked = asked + 1; return PRICES[id] end)
  H.eq(asked, 3)
end)

H.test("a character without a bank seen says so", function()
  local v = Hoard.View({ { character = "A", bags = { stack(CLAW, 1) } } }, pricesOf)
  H.eq({ v.characters[1].bank == nil, v.bank, v.total }, { true, 0, 7 })
end)

H.test("nobody holds anything: all zero", function()
  local v = Hoard.View({}, pricesOf)
  H.eq({ v.total, v.bags, v.bank, #v.items, #v.characters }, { 0, 0, 0, 0, 0 })
end)

H.test("a search finds items by any part of their name, every word of it, in any order and case", function()
  local items = { { name = "Bolt of Runecloth", value = 300 }, { name = "Runecloth", value = 200 }, { name = "Überwurf (rot)", value = 50 }, { name = "" } }
  local function names(text)
    local found, worth = Hoard.Search(items, text)
    local list = {}
    for i, item in ipairs(found) do list[i] = item.name end
    return { list, worth }
  end
  H.eq(names("rune"), { { "Bolt of Runecloth", "Runecloth" }, 500 })
  H.eq(names("  CLOTH bolt "), { { "Bolt of Runecloth" }, 300 })
  H.eq(names("über"), { { "Überwurf (rot)" }, 50 }, "accented letters in either case")
  H.eq(names("ÜBER"), { { "Überwurf (rot)" }, 50 })
  H.eq(names("(r"), { { "Überwurf (rot)" }, 50 }, "no pattern")
  H.eq(names("linen"), { {}, 0 })
  H.eq({ #Hoard.Search(items, " "), #Hoard.Search(items, nil) }, { 4, 4 }, "nothing typed: all of them")
end)

H.test("sorted by rarity: the highest quality first, within one as they were; no quality comes last", function()
  local function item(name, link) return { name = name, link = link } end
  local items = { item("a", "|cnIQ1:|H"), item("b", "[plain]"), item("c", "|cnIQ3:|H"), item("d", "|cnIQ0:|H"), item("e", "|cnIQ3:|H"), item("f") }
  local function names(by)
    local list = {}
    for i, row in ipairs(Hoard.Sorted(items, by)) do list[i] = row.name end
    return table.concat(list)
  end
  H.eq({ names("rarity"), names("value"), names() }, { "ceadbf", "abcdef", "abcdef" })
  H.eq(items[1].name, "a", "the list itself stays")
end)
