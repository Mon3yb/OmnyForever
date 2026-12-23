-- History store: Drops stored up to 0.3.2 name their character by the first
-- name alone ("Omny" for both Omny Bonk and Omny Snack). The full name is
-- among the players of the kill's Drops.
local H = require("harness")
local ns = H.loadCore()
local History = ns.History

-- A stored Drop of boss kill `start` (nil: the game gave none), seen by character, with these players.
local function drop(start, character, names, more)
  local d = { key = "k", boss = "Garr", zone = "Molten Core", encounterID = 672, encounterStart = start,
    character = character, time = 1000, players = {} }
  for i, name in ipairs(names) do d.players[i] = { name = name, class = "MAGE", pick = "Greed" } end
  for k, v in pairs(more or {}) do d[k] = v end
  return d
end

-- The characters of the stored Drops after the repair, and how many it named.
local function repaired(drops)
  local h = History.Open({ version = 1, history = drops })
  local count = h:NameCharacters()
  local characters = {}
  for i, d in ipairs(h:Drops()) do characters[i] = d.character or "none" end
  return characters, count
end

io.write("History characters\n")

H.test("a Drop stored under a first name gets the full name of its player with that first name", function()
  local characters, count = repaired({
    drop(1, "Omny", { "Ann Lee", "Omny Bonk" }), drop(2, "Omny", { "Omny Snack", "Un Ravell" }),
  })
  H.eq(characters, { "Omny Bonk", "Omny Snack" })
  H.eq(count, 2)
end)

H.test("a Drop the character was not in on takes the name from the other Drops of its boss kill", function()
  H.eq(repaired({ drop(1, "Omny", { "Ann Lee" }), drop(1, "Omny", { "Omny Bonk" }), drop(2, "Omny", { "Ann Lee" }) }),
    { "Omny Bonk", "Omny Bonk", "Omny" })
end)

H.test("two players with that first name in one boss kill: its Drops stay as they are", function()
  local characters, count = repaired({ drop(1, "Omny", { "Omny Bonk" }), drop(1, "Omny", { "Omny Bonk", "Omny Snack" }) })
  H.eq(characters, { "Omny", "Omny" })
  H.eq(count, 0)
end)

H.test("a player of just that name is the character: its Drops stay as they are", function()
  H.eq(repaired({ drop(1, "Omny", { "Omny", "Omny Bonk" }) }), { "Omny" })
end)

H.test("only a whole first name counts, taken as plain text", function()
  H.eq(repaired({ drop(1, "Omny", { "Omnyx Bonk", "Omny", "Bonk Omny" }), drop(2, "Om.y", { "Omny Bonk" }) }), { "Omny", "Om.y" })
end)

H.test("a full name, a name with a realm and a Drop without a character stay as they are", function()
  H.eq(repaired({ drop(1, "Omny Bonk", { "Omny Bonk Lee" }), drop(2, "Omny-DieAldor", { "Omny Bonk" }), drop(3, nil, { "Omny Bonk" }) }),
    { "Omny Bonk", "Omny-DieAldor", "none" })
end)

H.test("hidden players and Drops without players are no trouble", function()
  local hidden = drop(1, "Omny", {})
  hidden.players = { { class = "ROGUE" }, { name = "Omny Bonk" } }
  local bare = drop(2, "Omny", {})
  bare.players = nil
  H.eq(repaired({ hidden, bare }), { "Omny Bonk", "Omny" })
end)

H.test("the Drops of a named boss kill stay one kill", function()
  local h = History.Open({ history = {
    drop(nil, "Omny", { "Ann Lee" }, { time = 1000 }), drop(nil, "Omny", { "Omny Bonk" }, { time = 1030 }),
  } })
  h:NameCharacters()
  local kills = History.Kills(h:Drops())
  H.eq({ #kills, kills[1].character }, { 1, "Omny Bonk" })
end)
