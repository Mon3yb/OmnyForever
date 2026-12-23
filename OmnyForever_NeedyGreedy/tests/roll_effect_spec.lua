-- Core/RollEffect.lua: which Drops get a Roll Effect, when, and the settings.
local H = require("harness")
local ns = H.loadCore()
local RollEffect = ns.RollEffect

print("RollEffect")

local ME = "Omny Bonk"
-- A finished Drop; players: { name, roll, winner? } of one Pick.
local function drop(pick, ...)
  local players, winner = {}, nil
  for _, p in ipairs({ ... }) do
    players[#players + 1] = { name = p[1], roll = p[2], isWinner = p[3] == true }
    if p[3] then winner = { name = p[1] } end
  end
  return { key = "1:1:5", itemID = 5, finished = true, winner = winner, groups = { { pick = pick, players = players } } }
end
local function of(d, quality)
  local e = RollEffect.Of(d, ME, quality)
  return e and (e.kind .. ": " .. e.head .. " / " .. e.sub) or "none"
end

H.test("won: Need, an epic or a 100 is a jackpot, a plain Greed win is nothing", function()
  H.eq(of(drop("Need", { ME, 80, true }, { "Ann Oak", 79 }, { "Cid", 3 })), "win: Jackpot! / 80 beats 79")
  H.eq(of(drop("Greed", { ME, 80, true }, { "Ann Oak", 79 })), "none")
  H.eq(of(drop("Greed", { ME, 80, true }, { "Ann Oak", 79 }), 4), "win: Jackpot! / 80 beats 79")
  H.eq(of(drop("Greed", { ME, 80, true }, { "Ann Oak", 79 }), 3), "none")
  H.eq(of(drop("Greed", { ME, 100, true }, { "Ann Oak", 100 })), "win: Jackpot! / 100 ties 100")
end)

H.test("won with less than 40, whatever the item", function()
  H.eq(of(drop("Greed", { ME, 39, true }, { "Ann Oak", 14 })), "luck: With a 39?! / Everyone else was worse")
  H.eq(of(drop("Greed", { ME, 40, true }, { "Ann Oak", 14 })), "none")
end)

H.test("lost: by 3 or less, with the same number, with a 1", function()
  H.eq(of(drop("Greed", { "Ann Oak", 100, true }, { ME, 99 })), "close: So close / 99 to Ann's 100")
  H.eq(of(drop("Greed", { "Ann Oak", 100, true }, { ME, 97 })), "close: So close / 97 to Ann's 100")
  H.eq(of(drop("Greed", { "Ann Oak", 100, true }, { ME, 96 })), "none")
  H.eq(of(drop("Need", { "Ann Oak", 77, true }, { ME, 77 })), "tie: Tied at 77 / The game picked Ann")
  H.eq(of(drop("Greed", { "Ann Oak", 92, true }, { ME, 1 })), "one: You rolled a 1 / Ann did better")
  H.eq(of(drop("Greed", { "Ann Oak", 3, true }, { ME, 1 })), "one: You rolled a 1 / Ann did better", "a 1 beats close")
end)

H.test("a Winner whose name the game hides", function()
  H.eq(of(drop("Greed", { "?", 100, true }, { ME, 99 })), "close: So close / 99 to 100")
  H.eq(of(drop("Greed", { "?", 9, true }, { ME, 9 })), "tie: Tied at 9 / The game picked the other one")
end)

H.test("nothing without a contest of my own", function()
  H.eq(of(drop("Need", { ME, 80, true })), "none", "nobody else rolled")
  H.eq(of(drop("Need", { "Ann Oak", 80, true }, { "Cid", 79 })), "none", "not my Roll")
  H.eq(of(drop("Need", { "Ann Oak", 80, true }, { ME, "?" })), "none", "my Roll is hidden")
  H.eq(of({ finished = false, groups = {} }), "none")
  H.eq(of({ finished = true, allPassed = true, groups = {} }), "none")
  H.eq(RollEffect.Of(drop("Need", { ME, 80, true }, { "Ann", 2 }), nil), nil, "my name is not known")
  local d = drop("Need", { "Ann Oak", 80, true })
  d.groups[2] = { pick = "Greed", players = { { name = ME, roll = 79, isWinner = false }, { name = "Cid", roll = 3, isWinner = false } } }
  H.eq(of(d), "none", "a Greed Roll does not compete with a Need Roll")
end)

local function state(key, finished, start) return { key = key, itemID = 5, finished = finished, encounterStart = start } end
local function keys(list) local k = {}; for i, d in ipairs(list) do k[i] = d.key end; return table.concat(k, " ") end

H.test("a Drop counts once, when it finishes; one over at the first look is old news", function()
  local watch = RollEffect.NewWatch()
  H.eq(keys(watch:Read({ state("a", true), state("b", false) })), "")
  H.eq(keys(watch:Read({})), "")
  H.eq(keys(watch:Read({ state("a", true), state("b", true) })), "b")
  H.eq(keys(watch:Read({ state("a", true), state("b", true) })), "")
  H.eq(keys(watch:Read({ state("c", true) })), "", "a loot history that comes in late after a reload")
end)

H.test("a Drop first reported when it is over counts when I was offered it", function()
  local watch = RollEffect.NewWatch()
  watch:Read({})
  watch:Offer(5); watch:Offer(nil)
  H.eq(keys(watch:Read({ state("a", true) })), "a")
  H.eq(keys(watch:Read({ state("a", true), state("b", true) })), "", "one offer, one Drop")
end)

H.test("the next kill of a boss may reuse a key", function()
  local watch = RollEffect.NewWatch()
  watch:Read({ state("a", false, 100) })
  H.eq(keys(watch:Read({ state("a", true, 100) })), "a")
  watch:Read({ state("a", false, 200) })
  H.eq(keys(watch:Read({ state("a", true, 200) })), "a")
  watch:Read({ state("x", false) }); watch:Read({ state("x", true) }); watch:Read({ state("x", false) })
  H.eq(keys(watch:Read({ state("x", true) })), "x", "without a start time")
end)

H.test("settings: off at first, kept per account, junk dropped", function()
  local db = {}
  local s = RollEffect.Open(db)
  H.eq({ s:Get("on"), s:Get("mode"), s:Get("size"), s:Get("sound"), s:Wants("close") }, { false, "both", "medium", true, true })
  H.eq({ s:Set("on", true), s:Set("mode", "candle"), s:Set("size", "large"), s:Set("sound", false) }, { true, true, true, true })
  H.eq({ s:Set("mode", "loud"), s:Set("size", 2), s:Set("on", "yes"), s:Set("other", true) }, { false, false, false, false })
  s:SetWants("close", false)
  s:SetCandlePlace({ point = "BOTTOM", x = 5 })
  s = RollEffect.Open(db)
  H.eq({ s:Get("on"), s:Get("mode"), s:Get("size"), s:Get("sound"), s:Wants("close"), s:Wants("win") },
    { true, "candle", "large", false, false, true })
  H.eq(s:CandlePlace(), { point = "BOTTOM", relPoint = "BOTTOM", x = 5, y = 0 })
  s:SetWants("close", true); s:SetCandlePlace(nil)
  H.eq({ s:Wants("close"), s:CandlePlace() == nil }, { true, true })
  s = RollEffect.Open({ effects = { on = 1, mode = "x", size = {}, skip = "all", candle = { x = 1 }, junk = 1 } })
  H.eq({ s:Get("on"), s:Get("mode"), s:Get("size"), s:Wants("win"), s:CandlePlace() == nil }, { false, "both", "medium", true, true })
end)
