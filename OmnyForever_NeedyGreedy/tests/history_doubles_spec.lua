-- History store: up to 0.5.0 a Drop the game reported twice was stored twice,
-- the second time as a further copy ("#2") with the very same Rolls.
local H = require("harness")
local ns = H.loadCore()
local History = ns.History

-- A stored Drop: key, encounter start, Ann's Roll (she won it over Bob's 5).
local function drop(key, start, roll, more)
  local d = { key = key, itemLink = "|Hitem:10373|h[Imbued Plate Leggings]|h", itemID = 10373, encounterID = 0,
    encounterStart = start, character = "Omny Bonk", time = 1000,
    players = { { name = "Ann", pick = "Greed", roll = roll, isWinner = true }, { name = "Bob", pick = "Greed", roll = 5 } },
    winner = { name = "Ann" } }
  for k, v in pairs(more or {}) do d[k] = v end
  return d
end

-- "key roll" of each Drop left after the repair, and how many it took out.
local function repaired(drops)
  local h = History.Open({ version = 1, history = drops })
  local count = h:DropDoubles()
  local left = {}
  for i, d in ipairs(h:Drops()) do left[i] = d.key .. " " .. d.players[1].roll end
  return left, count
end

io.write("History doubles\n")

H.test("a Drop stored twice with the same Rolls is kept once, the others stay in order", function()
  local left, count = repaired({ drop("0:7:1", 1, 50), drop("0:8:10373", 1, 93), drop("0:8:10373#2", 1, 93),
    drop("0:8:10373#3", 1, 93), drop("0:9:10373", 1, 93) })
  H.eq(left, { "0:7:1 50", "0:8:10373 93", "0:9:10373 93" })
  H.eq(count, 2)
end)

H.test("a second copy with its own Rolls stays; so does one of another boss kill, character or link", function()
  local drops = { drop("0:8:10373", 1, 93), drop("0:8:10373#2", 1, 40), drop("0:8:10373#2", 2, 93),
    drop("0:8:10373#2", 1, 93, { character = "Un Ravell" }), drop("0:8:10373#2", 1, 93, { itemLink = "|Hitem:10373:1|h[x]|h" }) }
  local left, count = repaired(drops)
  H.eq(#left, 5)
  H.eq(count, 0)
end)

H.test("a second copy whose first is no longer stored (Clear History) stays", function()
  H.eq((repaired({ drop("0:8:10373#2", 1, 93) })), { "0:8:10373#2 93" })
end)
