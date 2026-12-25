local H = require("harness")
local ns = H.loadCore()
local Stats, Lobby = ns.Stats, ns.Lobby

print("Stats and Lobby")

H.test("Stats count wins, losses and draws, per class and per opponent", function()
  local db = {}
  local s = Stats.Open(db)
  s:Record({ result = "win", opponent = "Bob", myClass = "PALADIN", theirClass = "MAGE", rounds = 9, time = 1 })
  s:Record({ result = "loss", opponent = "Bob", myClass = "PALADIN", theirClass = "MAGE", rounds = 11, time = 2 })
  s:Record({ result = "win", opponent = "Cid", myClass = "ROGUE", theirClass = "WARRIOR", rounds = 7, time = 3 })
  H.eq(s:Record({ result = "aborted", opponent = "Bob" }), false)
  H.eq(s:Totals(), { w = 2, l = 1, d = 0, games = 3 })
  H.eq(s:Classes()[4], { class = "PALADIN", w = 1, l = 1, d = 0, games = 2 })
  H.eq(s:Opponents()[1].name, "Bob")
  H.eq(s:Recent()[1].opponent, "Cid")
  H.eq(s:Streak(), "W1")
  H.eq(Stats.Open(db):Totals().games, 3) -- kept in db
end)

H.test("Recent keeps the last 20", function()
  local s = Stats.Open({})
  for i = 1, 25 do s:Record({ result = "loss", opponent = "Bob", myClass = "MAGE", time = i }) end
  H.eq(#s:Recent(), Stats.RECENT)
  H.eq(s:Recent()[1].time, 25)
  H.eq(s:Streak(), "L20")
end)

H.test("broken saved Stats are repaired", function()
  local db = { stats = { w = "x", byClass = 5 } }
  H.eq(Stats.Open(db):Totals(), { w = 0, l = 0, d = 0, games = 0 })
end)

H.test("Lobby: a flood of questions gets few answers", function()
  local l = Lobby.New()
  local function asks(name, from, to, member)
    local n = 0
    for t = from, to - 0.05, 0.1 do if l:MayAnswer(name, t, member) then n = n + 1 end end
    return n
  end
  H.eq(asks("Bob", 0, 100, true), 10) -- once in ten seconds
  H.eq({ asks("Ann", 200, 201, true), asks("Cid", 200, 201, true) }, { 1, 1 }) -- the group does not wait for each other
  local n = 0
  for i = 0, 199 do if l:MayAnswer("Stranger " .. i, 300 + i * 0.1, false) then n = n + 1 end end
  H.eq(n, 10) -- strangers in all: one in two seconds
  H.eq({ l:MayAnswer("Bob", 319.95, true), l:MayAnswer("bob", 320, true) }, { true, false })
  local kept = 0
  for _ in pairs(l.answered) do kept = kept + 1 end
  H.ok(kept <= 7, kept)
end)

H.test("Lobby: asking, answers, other versions, forgetting", function()
  local l = Lobby.New()
  H.eq(l:Status("Bob", 100), "none")
  l:Asked(100)
  H.eq(l:Status("Bob", 101), "asking")
  H.eq(l:Status("Bob", 100 + Lobby.ANSWER_TIME), "none")
  l:Heard("Bob", "ready", "2", 101)
  l:Heard("Cid", "dnd", "2", 101)
  l:Heard("Zed", "ready", "3", 101)
  H.eq({ l:Status("Bob", 110), l:Status("Cid", 110), l:Status("Zed", 110) }, { "ready", "dnd", "version" })
  H.eq(l:Status("Bob", 101 + Lobby.FORGET_AFTER + 1), "none")
end)

H.test("Stats per game; results from before there were several count as Class Duels", function()
  local s = Stats.Open({ stats = { w = 3, l = 1, d = 0 } })
  s:Record({ result = "win", game = "shove", opponent = "Bob", rounds = 9, time = 1 })
  local by = {}
  for _, r in ipairs(s:Games()) do by[r.game] = { r.w, r.l } end
  H.eq(by, { shove = { 1, 0 }, boom = { 0, 0 }, hockey = { 0, 0 }, tictactoe = { 0, 0 }, cards = { 3, 1 } })
  H.eq({ s:Totals().w, s:Recent()[1].game }, { 4, "shove" })
end)

H.test("Lobby: a result in the daily deal, only for its number", function()
  local l = Lobby.New()
  l:HeardDaily("Bob", "3", "141", "372")
  H.eq(l:Daily("bob", 3), { name = "Bob", number = 3, moves = 141, secs = 372 })
  H.eq({ l:Daily("Bob", 4), l:Daily("Cid", 3) }, {})
  l:HeardDaily("Bob", "4", "x", "372")
  l:HeardDaily("Bob", "4", "0", "372")
  H.eq(l:Daily("Bob", 4), nil)
end)

H.test("the daily result travels beside the PONG: a PONG with more fields would be dropped", function()
  local P = ns.Protocol
  H.eq(P.Decode("2|PONG|ready|3|141|372"), nil) -- so do 0.2 and 0.3, and show "No Omny Arcade"
  H.eq(P.Decode(P.Encode("PONG", "ready")).fields, { "ready" })
  H.eq(P.Decode(P.Encode("DAY", 3, 141, 372)).fields, { "3", "141", "372" })
end)
