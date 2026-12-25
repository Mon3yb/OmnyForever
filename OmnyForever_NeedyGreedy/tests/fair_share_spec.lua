-- Fair share and Difference: Wins measured against pure luck, from the
-- History's stored Drops.
local H = require("harness")
local Stats = H.loadCore().Stats

local function drop(...) return { key = "k", players = { ... } } end
local function p(name, pick, roll, isWinner)
  return { name = name, class = "MAGE", pick = pick, roll = roll, isWinner = isWinner or nil }
end
-- One player's { fairDrops, fairShare, difference }.
local function fair(drops, name)
  for _, s in ipairs(Stats.Players(drops)) do
    if s.name == name then return { s.fairDrops, s.fairShare, s.difference } end
  end
end

io.write("Fair share\n")

H.test("each Drop adds 1 / (players who rolled for it) to their Fair share; the Difference is Wins minus that", function()
  local drops = {
    drop(p("Ann", "Greed", 90, true), p("Bob", "Greed", 20)),
    drop(p("Ann", "Greed", 80, true), p("Bob", "Greed", 20), p("Cid", "Greed", 3), p("Dee", "Greed", 7)),
    drop(p("Ann", "Pass"), p("Bob", "Greed", 5, true)),
  }
  H.eq(fair(drops, "Ann"), { 2, 0.75, 1.25 })
  H.eq(fair(drops, "Bob"), { 3, 1.75, -0.75 })
end)

H.test("Need beats Greed: a Greed Pick on a Drop somebody needed does not count", function()
  local drops = { drop(p("Ann", "Need", 10, true), p("Bob", "Need", 5), p("Cid", "Greed", 99)) }
  H.eq(fair(drops, "Ann"), { 1, 0.5, 0.5 })
  H.eq(fair(drops, "Bob"), { 1, 0.5, -0.5 })
  H.eq(fair(drops, "Cid"), { 0, 0 }, "no Drop that counts: no Difference")
end)

H.test("a Drop without a Winner does not count", function()
  H.eq(fair({ drop(p("Ann", "Greed", 10), p("Bob", "Pass")) }, "Ann"), { 0, 0 })
end)

H.test("a player whose Roll the game hid is not among the rollers", function()
  local drops = { drop(p("Ann", "Greed", 90, true), p("Bob", "Greed"), p("Cid", "Greed", 4)) }
  H.eq(fair(drops, "Ann"), { 1, 0.5, 0.5 })
  H.eq(fair(drops, "Bob"), { 0, 0 })
end)

H.test("a roller whose name the game hid still takes their share of the luck", function()
  H.eq(fair({ drop(p("Ann", "Greed", 90, true), p(nil, "Greed", 4)) }, "Ann"), { 1, 0.5, 0.5 })
end)

H.test("a Drop whose Winner is not among the rollers is left out for everybody; the Win still counts as a Win", function()
  local drops = {
    drop(p("Ann", "Greed", nil, true), p("Bob", "Greed", 20)), -- the Winner's Roll hidden
    drop(p("Ann", "Pass", nil, true), p("Bob", "Greed", 20)), -- the Winner passed
    drop(p("Ann", "Need", nil), p("Bob", "Greed", 20, true)), -- a Greed Win although somebody needed
    { key = "k", winner = { name = "Zed" }, players = { p("Bob", "Greed", 20) } }, -- the Winner not listed
  }
  H.eq({ fair(drops, "Ann"), fair(drops, "Bob") }, { { 0, 0 }, { 0, 0 } })
  H.eq(Stats.Players(drops)[1].wins, 2)
end)

H.test("over all players the Differences add up to nothing", function()
  local drops = {
    drop(p("Ann", "Need", 90, true), p("Bob", "Need", 20), p("Cid", "Need", 2)),
    drop(p("Bob", "Greed", 90, true), p("Ann", "Greed", 20)),
    drop(p("Cid", "Greed", 90, true)),
  }
  local sum = 0
  for _, s in ipairs(Stats.Players(drops)) do sum = sum + s.difference end
  H.eq(math.abs(sum) < 1e-9, true)
end)

H.test("a Fair share reads with one decimal, a Difference with its sign; none reads as \"–\"", function()
  H.eq({ Stats.RollText(79.51), Stats.DifferenceText(16.5), Stats.DifferenceText(-2.24), Stats.DifferenceText(nil) },
    { "79.5", "+16.5", "-2.2", "–" })
  H.eq({ Stats.DifferenceText(0), Stats.DifferenceText(-0.04), Stats.DifferenceText(0.04) }, { "0.0", "0.0", "0.0" },
    "nothing after rounding has no sign")
end)

H.test("below 20 Drops rolled for a Difference says little", function()
  H.eq({ Stats.IsFewRolls(19), Stats.IsFewRolls(20), Stats.IsFewRolls(0) }, { true, false, true })
end)
