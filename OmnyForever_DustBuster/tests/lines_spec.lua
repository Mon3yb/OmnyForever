-- Who can disenchant an item (whether it gets a Verdict), and the tooltip lines.
local H = require("harness")
local ns = H.loadCore()
local W, L = ns.Who, ns.Lines

print("Who")

H.test("with enough skill every item gets a Verdict, disenchanted by the player", function()
  H.eq(W.Can({ skill = 150, required = 125, bound = true }), { show = true, disenchant = true, by = "you" })
end)

H.test("without enough skill an unbound item still gets one", function()
  H.eq(W.Can({ skill = 100, required = 125, bound = false }), { show = true, disenchant = true, need = 125 }, "too low")
  H.eq(W.Can({ required = 125, bound = false }), { show = true, disenchant = true }, "no enchanting at all: none known")
end)

H.test("an Enchanter whose skill is too low still values its bound item, naming the skill it needs", function()
  H.eq(W.Can({ skill = 63, required = 75, bound = true }),
    { show = true, disenchant = true, bound = true, need = 75, have = 63 })
end)

H.test("a bound item on a character without enchanting goes to the vendor", function()
  H.eq(W.Can({ required = 1, bound = true }), { show = true, disenchant = false, bound = true })
  H.eq(W.Can({ required = 75, bound = true, enchanters = { { name = "Omny Snack", skill = 300 } } }),
    { show = true, disenchant = false, bound = true }, "another Enchanter cannot take a bound item")
end)

print("Lines")

-- Each line as "left | right <what it is about, * for the Verdict's own>".
local function texts(lines)
  local out = {}
  for i, l in ipairs(lines) do
    out[i] = l.left .. (l.right and (" | " .. l.right) or "") .. " <" .. l.color .. (l.win and "*" or "") .. ">"
  end
  return out
end
local function verdict(t)
  t.missing, t.ignored = t.missing or {}, t.ignored or {}
  return t
end

H.test("a Disenchant Verdict: its values only, no basis", function()
  local r = verdict({ verdict = "disenchant", disenchant = 4524, vendor = 3464, margin = 1060 })
  H.eq(texts(L.For(r, { verified = true, age = 2, by = "you" })), {
    "DustBuster: Disenchant | +10s 60c <disenchant>",
    "Disenchant | 45s 24c <disenchant*>",
    "Vendor | 34s 64c <vendor>",
  })
end)

H.test("with the details: the basis and the price age", function()
  local r = verdict({ verdict = "disenchant", disenchant = 4524, vendor = 3464, margin = 1060 })
  local function last(ctx)
    ctx.by = "you"
    local lines = texts(L.For(r, ctx, true))
    return lines[#lines]
  end
  H.eq(last({ verified = true, age = 2 }), "default table, verified · prices up to 2 days old <dim>")
  H.eq(last({ verified = false, age = 0 }), "default table, unverified · prices from today <dim>")
  H.eq(last({ own = 47, age = 1 }), "own rates, n=47 · prices up to 1 day old <dim>")
  H.eq(last({ verified = true, age = 9 }), "default table, verified · old prices: 9 days <old>")
end)

H.test("an Auction Verdict says what is lost when it does not sell", function()
  local r = verdict({ verdict = "auction", disenchant = 12156, vendor = 10295, auction = 15484, deposit = 2059, margin = 3328 })
  local ctx = { verified = true, age = 0, by = "you", sellable = true, hours = 8 }
  H.eq(texts(L.For(r, ctx)), {
    "DustBuster: Auction | +33s 28c <auction>",
    "Disenchant | 1g 22s <disenchant>",
    "Vendor | 1g 03s <vendor>",
    "Auction | 1g 55s <auction*>",
    "if unsold | -20s 59c <risk>",
  })
  H.eq(texts(L.For(r, ctx, true))[6], "deposit for 8 h: 20% of the vendor price <dim>")
end)

H.test("an auction that is too risky: the Vendor Verdict says so", function()
  local r = verdict({ verdict = "vendor", vendor = 70000, auction = 76000, deposit = 14000, risky = true })
  H.eq(texts(L.For(r, { verified = true, age = 0, sellable = true, hours = 8 })), {
    "DustBuster: Vendor | AH too risky <vendor>",
    "Vendor | 7g <vendor*>",
    "Auction | 7g 60s <auction>",
    "if unsold | -1g 40s <risk>",
  })
end)

H.test("an item that can be sold at the auction house but has no price there says so", function()
  local r = verdict({ verdict = "vendor", vendor = 3464, disenchant = 100, margin = 3364 })
  H.eq(texts(L.For(r, { verified = true, by = "you", sellable = true }))[4], "Auction | no price <auction>")
end)

H.test("old prices are always said", function()
  local r = verdict({ verdict = "vendor", disenchant = 100, vendor = 3000, margin = 2900 })
  H.eq(texts(L.For(r, { verified = true, age = 9, by = "you" }))[4], "old prices: 9 days <old>")
  H.eq(texts(L.For(r, { verified = true, ageOver = true, by = "you" }))[4], "old prices: over 21 days <old>")
end)

H.test("Unknown names the Materials without a price", function()
  local r = verdict({ verdict = "unknown", vendor = 3000, missing = { 11137, 11135 } })
  H.eq(texts(L.For(r, { verified = true, by = "you" })), {
    "DustBuster: ? <unknown>",
    "Disenchant | ? <disenchant>",
    "Vendor | 30s <vendor>",
    "no price: Vision Dust, Greater Mystic Essence <unknown>",
  })
end)

H.test("without Auctionator it says so once, instead of naming what has no price", function()
  local r = verdict({ verdict = "unknown", vendor = 3000, missing = { 11137, 11135 } })
  H.eq(texts(L.For(r, { verified = true, by = "you", noPrices = true, sellable = true })), {
    "DustBuster: ? <unknown>",
    "Disenchant | ? <disenchant>",
    "Vendor | 30s <vendor>",
    "no prices (Auctionator missing) <unknown>",
  })
end)

H.test("an unpriced unlikely Material is named as left out in the details", function()
  local r = verdict({ verdict = "disenchant", disenchant = 2992, vendor = 1000, margin = 1992, ignored = { 11139 } })
  local ctx = { verified = true, age = 1, by = "you" }
  H.eq(#L.For(r, ctx), 3)
  H.eq(texts(L.For(r, ctx, true))[4], "left out (no price): Large Glowing Shard <dim>")
end)

H.test("who disenchants it, when not the player", function()
  local r = verdict({ verdict = "disenchant", disenchant = 4524, vendor = 3464, margin = 1060 })
  H.eq(texts(L.For(r, { verified = true, age = 1 }))[4], "no enchanter known <dim>")
  H.eq(texts(L.For(r, { verified = true, age = 1, by = "Omny Smith" }))[4], "Omny Smith can disenchant it <dim>")
  H.eq(texts(L.For(r, { verified = true, age = 1, need = 200 }))[4], "no enchanter has skill 200 yet <dim>")
end)

H.test("a bound item on an Enchanter whose skill is too low: values, and the skill it needs", function()
  local r = verdict({ verdict = "disenchant", disenchant = 4524, vendor = 3464, margin = 1060 })
  H.eq(texts(L.For(r, { verified = true, age = 1, bound = true, need = 75, have = 63 })), {
    "DustBuster: Disenchant | +10s 60c <disenchant>",
    "Disenchant | 45s 24c <disenchant*>",
    "Vendor | 34s 64c <vendor>",
    "bound: needs skill 75 (you have 63) <dim>",
  })
end)

local BOUND = "bound: only the vendor (no enchanting on this character) <dim>"

H.test("a bound item on a character without enchanting: the vendor price and why, nothing about prices", function()
  local r = verdict({ verdict = "vendor", vendor = 3464 })
  local expected = { "DustBuster: Vendor <vendor>", "Vendor | 34s 64c <vendor*>", BOUND }
  H.eq(texts(L.For(r, { verified = true, bound = true })), expected)
  H.eq(texts(L.For(r, { verified = true, bound = true, noPrices = true }, true)), expected, "without Auctionator, with details")
end)

H.test("the same with Show Disenchant always: also what disenchanting would give", function()
  local r = verdict({ verdict = "vendor", vendor = 3464 })
  H.eq(texts(L.For(r, { verified = true, bound = true, wouldGive = 4524, age = 9 })), {
    "DustBuster: Vendor <vendor>",
    "Disenchant | 45s 24c <disenchant>",
    "Vendor | 34s 64c <vendor*>",
    "old prices: 9 days <old>",
    BOUND,
  })
  H.eq(texts(L.For(r, { verified = true, bound = true, wouldGive = false }))[2], "Disenchant | ? <disenchant>")
end)

-- The bars: { fill, risk, from } as shares of the highest value.

local function bars(lines)
  local out = {}
  for _, l in ipairs(lines) do if l.bar then out[#out + 1] = { l.bar.from, l.bar.fill, l.bar.risk } end end
  return out
end

H.test("every value's bar is its share of the highest one; the Deposit is the end of the Auction bar", function()
  local r = verdict({ verdict = "vendor", vendor = 5000, disenchant = 2000, auction = 10000, deposit = 1000, risky = true })
  H.eq(bars(L.For(r, { by = "you", sellable = true, hours = 8 })),
    { { 0, 0.2, 0 }, { 0, 0.5, 0 }, { 0, 0.9, 0.1 }, { 0.9, 0, 0.1 } })
end)

H.test("a value not known and items worth nothing have an empty bar", function()
  local r = verdict({ verdict = "unknown", vendor = 0, missing = { 11137 } })
  H.eq(bars(L.For(r, { by = "you", sellable = true })), { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } })
end)

-- The bar's segments in pixels.
H.test("a bar is always as wide, and what is not nothing shows", function()
  H.eq(L.Segments({ from = 0, fill = 0.9, risk = 0.1 }, 60), { fill = 54, risk = 6, from = 0, rest = 0 })
  H.eq(L.Segments({ from = 0.9, fill = 0, risk = 0.1 }, 60), { fill = 0, risk = 6, from = 54, rest = 0 })
  H.eq(L.Segments({ from = 0, fill = 0.001, risk = 0 }, 60), { fill = 1, risk = 0, from = 0, rest = 59 })
  H.eq(L.Segments({ from = 0, fill = 0.999, risk = 0.001 }, 60), { fill = 59, risk = 1, from = 0, rest = 0 })
  H.eq(L.Segments({ from = 0, fill = 0, risk = 0 }, 60), { fill = 0, risk = 0, from = 0, rest = 60 })
end)
