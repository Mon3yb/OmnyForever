-- Core/Currency.lua: looted currency read from chat, one arrival told twice
-- (CHAT_MSG_CURRENCY and CURRENCY_DISPLAY_UPDATE) is one Toast; the Feed's
-- currency Toasts.
local H = require("harness")
local ns = H.loadCore()
local Currency, Feed = ns.Currency, ns.Feed

print("Currency")

-- Forever's link of the Real (LootBoss's Log: "/cnIQ2:[Tarnished Undermine Real]{currency:3469}").
local REAL = "|cnIQ2:|Hcurrency:3469:0|h[Tarnished Undermine Real]|h|r"
local OLD = "|cff1eff00|Hcurrency:3469|h[Tarnished Undermine Real]|h|r"
local EN = { "You receive currency: %s.", "You receive currency: %s x%d." }

H.test("the client's texts: one, and a stack with its count", function()
  H.eq(Currency.Read("You receive currency: " .. OLD .. ".", EN), { id = 3469, link = OLD, count = 1 })
  H.eq(Currency.Read("You receive currency: " .. OLD .. " x2.", EN), { id = 3469, link = OLD, count = 2 })
end)

H.test("Forever's message: the |cnIQ2: link with x1 right after it", function()
  H.eq(Currency.Read("You receive currency: " .. REAL .. "x1", EN), { id = 3469, link = REAL, count = 1 })
  H.eq(Currency.Read("You receive currency: " .. REAL .. "x2", EN), { id = 3469, link = REAL, count = 2 })
end)

H.test("'%s.' does not swallow an x2 into the link (greedy %s): the count is 2", function()
  H.eq(Currency.Read("You receive currency: " .. REAL .. "x2.", EN), { id = 3469, link = REAL, count = 2 })
  H.eq(Currency.Read("You receive currency: " .. OLD .. "x2.", EN), { id = 3469, link = OLD, count = 2 })
  H.eq(Currency.Read("You receive currency: " .. REAL .. ".", EN), { id = 3469, link = REAL, count = 1 })
end)

H.test("another language's texts; no texts at all still read the link", function()
  local DE = { "Ihr erhaltet Währung: %s.", "Ihr erhaltet Währung: %s x%d." }
  H.eq(Currency.Read("Ihr erhaltet Währung: " .. OLD .. " x3.", DE).count, 3)
  H.eq(Currency.Read("You receive currency: " .. REAL .. "x1", nil), { id = 3469, link = REAL, count = 1 })
end)

H.test("no currency link: nothing (an item, money, junk)", function()
  H.eq(Currency.Read("You receive loot: |cffffffff|Hitem:2589|h[Linen Cloth]|h|r.", EN), nil)
  H.eq(Currency.Read("You loot 3 Silver", EN), nil)
  H.eq(Currency.Read(nil, EN), nil)
  H.eq(Currency.Read(42, EN), nil)
end)

H.test("looting: a window open, or closed less than GRACE seconds ago", function()
  H.eq(Currency.Looting(true, nil, 10), true)
  H.eq(Currency.Looting(false, 10, 14), true)
  H.eq(Currency.Looting(false, 10, 16), false)
  H.eq(Currency.Looting(false, nil, 10), false)
end)

H.test("chat, then the update of the same Real: one arrival (LootBoss's order)", function()
  local a = Currency.Arrivals.New()
  H.eq(a:Arrive("chat", 3469, 1, 100), true)
  H.eq(a:Arrive("update", 3469, 1, 100.2), false)
end)

H.test("the update first, then the chat: one arrival too", function()
  local a = Currency.Arrivals.New()
  H.eq(a:Arrive("update", 3469, 2, 100), true)
  H.eq(a:Arrive("chat", 3469, 2, 100.5), false)
end)

H.test("two Reals in a row: each telling is matched once, two arrivals", function()
  local a = Currency.Arrivals.New()
  H.eq({ a:Arrive("chat", 3469, 1, 100), a:Arrive("update", 3469, 1, 100), a:Arrive("chat", 3469, 1, 101),
    a:Arrive("update", 3469, 1, 101) }, { true, false, true, false })
end)

H.test("only one source: every telling is an arrival", function()
  local a = Currency.Arrivals.New()
  H.eq({ a:Arrive("update", 3469, 1, 100), a:Arrive("update", 3469, 1, 100.1) }, { true, true })
end)

H.test("a count read wrong is still the same arrival; another currency is not", function()
  local a = Currency.Arrivals.New()
  H.eq(a:Arrive("chat", 3469, 1, 100), true)
  H.eq(a:Arrive("update", 1901, 1, 100), true)
  H.eq(a:Arrive("update", 3469, 2, 100), false)
end)

H.test("the other telling after SAME seconds is a new arrival", function()
  local a = Currency.Arrivals.New()
  H.eq(a:Arrive("chat", 3469, 1, 100), true)
  H.eq(a:Arrive("update", 3469, 1, 103), true)
end)

H.test("a currency Toast Merges while it shows and keeps the newest total", function()
  local feed = Feed.New()
  local t = feed:Currency({ id = 3469, link = REAL, quality = 2, count = 1, total = 92 })
  feed:Item({ link = "|cffffffff|Hitem:2589|h[Linen Cloth]|h|r", id = 2589, quality = 1, count = 1 })
  H.eq(feed:CurrencyTotal(3469, 93), true)
  H.eq(feed:CurrencyTotal(3469, 93), false, "the same total: nothing changed")
  local merged = feed:Currency({ id = 3469, link = REAL, count = 2 })
  H.eq({ merged == t, t.count, t.total, t.kind }, { true, 3, 93, "currency" })
  H.eq(feed:CurrencyTotal(1901, 5), false, "no Toast of that currency")
end)

H.test("a link's quality from |cnIQ<n>: as well as |cffRRGGBB", function()
  H.eq({ Feed.LinkQuality(REAL), Feed.LinkQuality(OLD), Feed.LinkQuality("|cnIQ4:|Hitem:1|h[x]|h|r") }, { 2, 2, 4 })
end)
