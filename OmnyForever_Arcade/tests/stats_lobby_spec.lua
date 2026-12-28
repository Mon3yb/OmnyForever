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
  H.eq(by, { shove = { 1, 0 }, boom = { 0, 0 }, hockey = { 0, 0 }, hooligans = { 0, 0 }, gauntlet = { 0, 0 }, tictactoe = { 0, 0 }, cards = { 3, 1 } })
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

H.test("Lobby: one list of everybody, each once, those with Omny Arcade first", function()
  local l = Lobby.New()
  l:Heard("Bob Stone", "ready", ns.Protocol.VERSION, 100)
  l:HeardVersion("Bob Stone", "0.7.0", 5000)
  l:HeardVersion("Old Pal", "0.6.0", 5000)
  local list = l:People({
    { from = "group", list = { { name = "Cid Moss", class = "ROGUE" }, { name = "Me Self" } } },
    { from = "friend", list = { { name = "Zoe Flint", online = true }, { name = "bob stone", class = "MAGE", online = true }, { name = "Old Pal", online = false },
      { name = "Never Seen", online = false }, { name = "Halfname", online = true, unreachable = true } } },
    { from = "recent", list = { { name = "Yan Last" }, { name = "Abe First" }, { name = "Zoe Flint", class = "WARRIOR" } } },
    { from = "guild", list = { { name = "Gus Guild", online = true }, { name = "Gone Guild", online = false } } },
  }, 110, "Me Self")
  local names = {}
  for i, p in ipairs(list) do names[i] = p.name .. " " .. p.from end
  H.eq(names, { "bob stone friend", "Cid Moss group", "Old Pal friend", "Zoe Flint friend", "Yan Last recent", "Abe First recent", "Gus Guild guild", "Halfname friend" })
  H.eq({ list[1].class, list[1].status, list[1].version, list[3].online, list[4].class, list[6].online }, { "MAGE", "ready", "0.7.0", false, "WARRIOR", nil })
end)

H.test("Lobby: friends who are online are asked by themselves, one after another, nobody else", function()
  local l = Lobby.New()
  local function people(now) return l:People({ { from = "friend", list = { { name = "A One", online = true }, { name = "B Two", online = true }, { name = "C Off", online = false }, { name = "D", online = true, unreachable = true } } },
    { from = "recent", list = { { name = "R Cent" } } }, { from = "guild", list = { { name = "G Uild", online = true } } } }, now) end
  local asked = {}
  for now = 100, 130 do
    local name = l:NextFriend(people(now), now)
    if name then asked[#asked + 1] = now .. " " .. name l:AskedOne(name, now) end
    if now == 101 then l:Heard("A One", "ready", ns.Protocol.VERSION, now) end
  end
  H.eq(asked, { "100 A One", "102 B Two" })
  H.eq({ l:StatusOf("A One", 130), l:StatusOf("B Two", 104), l:StatusOf("B Two", 130), l:StatusOf("R Cent", 130) }, { "ready", "asking", "silent", "none" })
  H.eq(l:NextFriend(people(705), 705), "A One", "again after ten minutes")
  l:AskedOne("A One", 705)
  l:AskedOne("B Two", 705)
  l:HeardVersion("B Two", "0.8.0")
  H.eq({ l:NextFriend(people(760), 760), l:NextFriend(people(766), 766) }, { nil, "B Two" }, "who has it is asked every minute")
end)

H.test("Lobby: versions are remembered over a logout, not without end", function()
  local l, saved = Lobby.New(), { broken = 5, ["x y"] = { name = "X Y", version = "0.7.0", at = 3 } }
  l:Keep(saved)
  H.eq({ l:Known("X Y"), saved.broken, l:Version("X Y") }, { "0.7.0", nil, nil })
  for i = 1, 150 do l:HeardVersion("Na" .. ("a"):rep(i % 20) .. string.char(97 + i % 26) .. " Me" .. ("b"):rep(math.floor(i / 20)), "0.7.0", 10 + i) end
  l:HeardVersion("|cffff0000Bad", "0.7.0", 999)
  local n = 0
  for _ in pairs(saved) do n = n + 1 end
  H.eq({ n <= Lobby.KEPT, saved["x y"], l:Known("|cffff0000Bad") }, { true, nil, "0.7.0" })
end)
