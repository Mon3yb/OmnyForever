local H = require("harness")

print("Hub navigation and size")

local function tabs() local _, ns = H.loadCore(); return ns.Tabs end
local function tab() end
local function mod(key, extra)
  local m = { key = key, name = key, accent = { 1, 1, 1 }, tab = tab }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local function shape(groups)
  local out = {}
  for _, g in ipairs(groups) do
    local keys = {}
    for i, m in ipairs(g.modules) do keys[i] = m.key end
    out[#out + 1] = g.label .. ": " .. table.concat(keys, ", ")
  end
  return out
end

H.test("the page stays 838 x 489 in a 1016 x 560 Hub with a 176 sidebar; compact is 840 wide", function()
  local T = tabs()
  H.eq({ T.PAGE_W, T.PAGE_H, T.FULL_W, T.COMPACT_W, T.HEIGHT, T.NAV_W }, { 838, 489, 1016, 840, 560, 176 })
end)

H.test("known Modules sit in their groups in a fixed order, whatever the registration order", function()
  local groups = tabs().Groups({
    mod("Arcade"), mod("LockedOut"), mod("SnackBar"), mod("BetaCarrot"), mod("UwUnravelator"),
    mod("DustBuster"), mod("GoldDigger"), mod("LootBoss"), mod("NeedyGreedy"), mod("InstaYoink"),
  })
  H.eq(shape(groups), {
    "Loot: InstaYoink, NeedyGreedy, LootBoss",
    "Economy: GoldDigger, DustBuster, UwUnravelator",
    "Character: BetaCarrot, SnackBar, LockedOut",
    "Play: Arcade",
  })
end)

H.test("unknown Modules go to Other, last, by name; empty groups are left out", function()
  local groups = tabs().Groups({ mod("Zeta"), mod("GoldDigger"), mod("alpha") })
  H.eq(shape(groups), { "Economy: GoldDigger", "Other: alpha, Zeta" })
end)

H.test("a Module may name its own group (after the fixed ones, before Other); one without a tab is not listed", function()
  local groups = tabs().Groups({
    mod("Fish", { group = "Hobbies" }), mod("Snow"), mod("Arcade"), mod("NoPage", { tab = false }),
    mod("SnackBar", { group = "Loot" }),
  })
  H.eq(shape(groups), { "Loot: SnackBar", "Play: Arcade", "Hobbies: Fish", "Other: Snow" })
end)

H.test("no Modules: no groups", function()
  H.eq(tabs().Groups({}), {})
  H.eq(tabs().Groups(nil), {})
end)

H.test("drag dimensions survive and fold the sidebar below 1016", function()
  local T = tabs()
  H.eq(T.Layout(1920, 1080), { compact = false, width = 1016, height = 560, scale = 1 })
  H.eq(T.Layout(1920, 1080, {width=1120,height=748}), { compact=false,width=1120,height=748,scale=1 })
  H.eq(T.Layout(1000, 768, {width=1200,height=400}), { compact=true,width=1000,height=560,scale=1 })
  H.eq(T.Layout(900, 768), { compact=true,width=840,height=560,scale=1 })
end)

H.test("fit only scales below minimum window size", function()
  local T = tabs()
  H.eq(T.Layout(800, 600).scale, 0.95)
  H.eq(T.Layout(1920, 500).scale, 0.89)
  H.eq(T.Layout(100, 100).scale, T.FLOOR_SCALE)
end)
