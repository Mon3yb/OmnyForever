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

H.test("the asked-for scale is kept within 70..130 % on 5 % steps", function()
  local T = tabs()
  H.eq({ T.ClampScale(nil), T.ClampScale("x"), T.ClampScale(0.2), T.ClampScale(3), T.ClampScale(0.93) },
    { 1, 1, 0.7, 1.3, 0.95 })
  H.eq({ T.StepScale(1, 1), T.StepScale(1, -1), T.StepScale(1.3, 1), T.StepScale(0.7, -1) }, { 1.05, 0.95, 1.3, 0.7 })
end)

H.test("a big screen: the full Hub at the asked-for scale", function()
  H.eq(tabs().Layout(1920, 1080, 1), { compact = false, width = 1016, height = 560, scale = 1 })
  H.eq(tabs().Layout(1920, 1080, 1.3), { compact = false, width = 1016, height = 560, scale = 1.3 })
end)

H.test("too narrow for the sidebar: compact, same scale", function()
  H.eq(tabs().Layout(1000, 768, 1), { compact = true, width = 840, height = 560, scale = 1 })
  H.eq(tabs().Layout(1200, 1080, 1.3), { compact = true, width = 840, height = 560, scale = 1.3 })
end)

H.test("too narrow even for 840: compact and smaller", function()
  local L = tabs().Layout(800, 600, 1)
  H.eq({ L.compact, L.scale }, { true, 0.95 })
  H.eq(L.width * L.scale <= 800, true)
end)

H.test("too low: smaller, and the full Hub when the width then fits", function()
  local L = tabs().Layout(1920, 500, 1)
  H.eq({ L.compact, L.scale }, { false, 0.89 })
  H.eq(L.height * L.scale <= 500, true)
end)

H.test("a tiny or unknown screen never makes the scale absurd", function()
  H.eq(tabs().Layout(100, 100, 1).scale, tabs().FLOOR_SCALE)
  H.eq(tabs().Layout(nil, nil, 1), { compact = false, width = 1016, height = 560, scale = 1 })
end)
