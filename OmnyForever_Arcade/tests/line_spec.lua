local H = require("harness")
local ns = H.loadAll()
local Line = ns.Line
Line.WHISPERS_FREE = false -- one bucket for everything, as in an instance; two of them have tests of their own below

print("The Line (against a fake server)")

-- A server and one client's Line: the bucket the server really has, who is offline, who is refused, when
-- messages are locked, who is in the group. w.got: what has arrived, { to, text, at }.
local function world(o)
  o = o or {}
  local w = { t = 500, got = {}, posted = 0, tokens = o.burst or 10, burst = o.burst or 10, rate = o.rate or 1, offline = {}, bad = {}, states = {}, rnd = H.rng(o.seed or 3), chat = o.chat }
  local function post(text, channel, target)
    w.posted = w.posted + 1
    if w.lock then return 11 end
    if w.answer then return w.answer end
    if w.tokens < 1 - 1e-9 then return 3 end
    w.tokens = w.tokens - 1
    if target and w.bad[target] ~= nil then return w.bad[target] end
    if channel ~= "WHISPER" and (w.noParty or not w.group) then return 5 end
    if target and w.offline[target] then
      if not w.chat then return 12 end
      w.line = { at = w.t + 0.3, name = target } -- the chat says it a moment later
      return 0
    end
    if w.rnd() >= (o.loss or 0) then w.got[#w.got + 1] = { to = target or channel, text = text, at = w.t } end
    return 0
  end
  w.L = Line.New({ now = function() return w.t end, post = post, locked = function() return o.asks ~= false and w.lock == true end,
    inInstance = function() return w.inside == true end, group = function() if w.group then return "PARTY", w.group end end,
    state = function(name, s) w.states[#w.states + 1] = name .. " " .. s end })
  function w.run(seconds, each)
    local stop = w.t + seconds
    while w.t < stop - 1e-6 do
      w.t = w.t + 0.1
      w.tokens = math.min(w.burst, w.tokens + 0.1 * w.rate)
      if w.line and w.t >= w.line.at then
        local name = w.line.name
        w.line = nil
        w.L:Offline(name)
      end
      if each then each() end
      w.L:Tick()
    end
  end
  function w.texts(to)
    local out = {}
    for _, m in ipairs(w.got) do if not to or m.to == to then out[#out + 1] = m.text end end
    return out
  end
  function w.last(to) local list = w.texts(to) return list[#list] end
  return w
end
local function say(text) return function() return text end end

H.test("a one-shot goes out at once, in order per receiver, and the budget holds the rest back", function()
  local w = world()
  for i = 1, 14 do w.L:Send(i % 2 == 0 and "Ann" or "Bob", "m" .. i) end
  H.eq(#w.got, 10)
  w.run(5)
  H.eq({ w.texts("Ann"), w.texts("Bob") }, { { "m2", "m4", "m6", "m8", "m10", "m12", "m14" }, { "m1", "m3", "m5", "m7", "m9", "m11", "m13" } })
  H.eq(w.posted, 14, "nothing was refused")
end)

H.test("the same text is not said twice while it waits", function()
  local w = world()
  w.lock = true
  for _ = 1, 20 do w.L:Send("Ann", "LOCK 1") end
  w.L:Send("Ann", "SHOW 1")
  w.lock = false
  w.run(2)
  w.L:Send("Ann", "LOCK 1")
  H.eq(w.texts(), { "LOCK 1", "SHOW 1", "LOCK 1" })
end)

H.test("a cast is the newest state, made when it goes out", function()
  local w = world()
  w.L:Cast({ "Ann", "Bob" }, "a", say("old"))
  w.L:Cast({ "Ann" }, "a", function(name) return name .. " " .. string.format("%.1f", w.t) end)
  H.eq(#w.got, 0)
  w.run(0.1)
  H.eq({ w.texts("Ann"), w.texts("Bob") }, { { "Ann 500.1" }, { "old" } })
  w.L:Cast({ "Ann" }, "a", function() return nil end)
  w.L:Cast({ "Ann" }, "b", function() error("oops") end)
  w.run(1)
  H.eq({ #w.got, w.L:Waiting(), w.L.fault:find("oops") ~= nil }, { 2, 0, true })
end)

H.test("urgent, then normal, then quiet; everybody in turn; two messages stay for what is urgent", function()
  local w = world()
  w.lock = true
  for i = 1, 3 do for _, name in ipairs({ "Ann", "Bob" }) do w.L:Cast({ name }, "k" .. i, say(name .. i)) end end
  w.L:Cast({ "Cid" }, "q1", say("q1"), { quiet = true })
  w.L:Cast({ "Cid" }, "q2", say("q2"), { quiet = true })
  w.L:Cast({ "Cid" }, "k", say("Cid"))
  w.L:Cast({ "Cid" }, "u", say("urgent"), { urgent = true })
  w.L:Send("Dee", "one-shot")
  w.lock = false
  w.L:Gate()
  w.L:Tick()
  H.eq(w.texts(), { "urgent", "one-shot", "Ann1", "Bob1", "Cid", "Ann2", "Bob2", "Ann3" })
  w.L:Send("Dee", "now") -- although a cast waits
  H.eq(w.last(), "now")
  w.run(2)
  H.eq(w.last(), "Bob3")
  w.run(3)
  H.eq(w.last(), "Bob3", "quiet ones wait for room")
  w.run(6)
  H.eq(w.last(), "q2")
end)

H.test("Room is what a cast to so many may use; ten at once, then one a second", function()
  local w = world()
  H.eq({ w.L:Room(), w.L:Room(4) }, { 8, 2 })
  local n = 0
  w.run(60, function() n = n + 1 w.L:Cast({ "Ann", "Bob", "Cid", "Dee" }, "s", say("s" .. n)) end)
  H.ok(#w.got >= 66 and #w.got <= 69, #w.got)
  H.eq(w.posted, #w.got, "never too fast for the server")
  for _, name in ipairs({ "Ann", "Bob", "Cid", "Dee" }) do H.ok(#w.texts(name) >= 16, name) end
end)

H.test("throttled (3, 8): nothing is lost, the rate halves and comes back", function()
  local w = world({ burst = 3, rate = 1 / 3 })
  for i = 1, 9 do w.L:Send("Ann", "m" .. i) end
  H.eq({ #w.got, w.posted, w.L.shared.rate }, { 3, 4, 0.5 })
  w.run(60)
  H.eq(w.texts(), { "m1", "m2", "m3", "m4", "m5", "m6", "m7", "m8", "m9" })
  H.ok(w.posted <= 9 + 5, "few refusals: " .. w.posted - 9)
  w.burst, w.rate = 10, 1
  w.run(70)
  H.eq(w.L.shared.rate, 1)
  w.answer = 8
  w.L:Send("Ann", "x")
  H.eq({ w.L.shared.rate, w.L:Waiting() }, { 0.5, 1 })
end)

H.test("an error: again after 1, 2 and 4 seconds, then dropped; the others do not wait for it", function()
  for _, bad in ipairs({ 9, false, "error" }) do
    local w = world()
    w.bad.Ann = bad
    w.L:Send("Ann", "a1")
    w.L:Send("Ann", "a2")
    w.L:Send("Bob", "b1")
    w.L:Cast({ "Ann", "Bob" }, "k", say("state"))
    w.run(0.2)
    H.eq({ w.texts(), w.posted }, { { "b1", "state" }, 3 })
    w.run(6.5)
    H.eq(w.posted, 5)
    w.run(0.6)
    w.bad.Ann = nil
    w.run(1.2)
    H.eq(w.texts("Ann"), { "a2", "state" })
  end
end)

H.test("locked: everything is kept, no try counts, and it goes on by the event or a second later", function()
  for _, asks in ipairs({ true, false }) do -- false: only result 11 tells
    local w = world({ asks = asks })
    w.lock = true
    w.L:Send("Ann", "one")
    w.L:Send("Bob", "two")
    for i = 1, 30 do
      w.L:Cast({ "Ann" }, "k", say("s" .. i))
      w.run(10)
    end
    H.eq({ #w.got, w.L:Waiting(), w.L.shared.rate }, { 0, 3, 1 })
    H.ok(asks and w.posted == 0 or w.posted <= 302, w.posted)
    w.lock = false
    w.run(1.1)
    H.eq({ w.texts("Ann"), w.texts("Bob") }, { { "one", "s30" }, { "two" } })
  end
  local w = world()
  w.lock = true
  w.L:Send("Ann", "one")
  H.eq({ w.L:Gate(), #w.got }, { false, 0 })
  w.lock = false
  H.ok(w.L:Gate())
  w.L:Tick()
  H.eq(w.texts(), { "one" })
end)

H.test("offline by result or by the chat line: casts wait, one-shots do not, the others go on", function()
  for _, chat in ipairs({ false, true }) do
    local w = world({ chat = chat })
    w.offline.Ann = true
    w.L:Send("Ann", "once")
    w.L:Cast({ "Ann", "Bob" }, "k", say("s1"))
    w.run(1)
    H.eq({ w.L:State("ann"), w.L:Waiting(), w.texts("Bob"), w.states }, { "offline", 1, { "s1" }, { "Ann offline" } })
    local before = w.posted
    w.L:Cast({ "Ann", "Bob" }, "k", say("s2"))
    w.run(50)
    H.eq({ w.texts("Bob"), w.posted - before }, { { "s1", "s2" }, 1 })
    w.offline.Ann = nil
    w.L:Heard("Ann")
    w.run(0.1)
    H.eq({ w.texts("Ann"), w.L:State("Ann") }, { { "s2" }, "here" })
  end
end)

H.test("somebody offline is tried once a minute, five times; being seen online starts again", function()
  for _, chat in ipairs({ false, true }) do
    local w = world({ chat = chat })
    w.offline.Ann = true
    w.L:Cast({ "Ann" }, "k", say("s"))
    w.L:Cast({ "Ann" }, "l", say("t"))
    w.run(chat and 1 or 0.1)
    local first = w.posted
    w.run(1000)
    H.eq({ first, w.posted - first, w.L:Waiting() }, { chat and 2 or 1, 5, 2 })
    w.offline.Ann = nil
    w.L:Seen("Ann")
    H.eq(w.L:State("Ann"), "maybe")
    w.run(1)
    table.sort(w.got, function(a, b) return a.text < b.text end)
    H.eq({ w.texts("Ann"), w.L:Waiting() }, { { "s", "t" }, 0 })
  end
  -- Back without a word: the try gets through, and the rest follows.
  local w = world({ chat = true })
  w.offline.Ann = true
  w.L:Cast({ "Ann" }, "k", say("s"))
  w.L:Cast({ "Ann" }, "l", say("t"))
  w.run(5)
  w.offline.Ann = nil
  w.run(70)
  H.eq(#w.texts("Ann"), 2)
end)

H.test("quiet ones are not kept for somebody offline", function()
  local w = world()
  w.offline.Ann = true
  w.L:Cast({ "Ann" }, "q", say("q"), { quiet = true })
  w.run(1)
  H.eq({ w.posted, w.L:Waiting() }, { 1, 0 })
end)

H.test("ttl: too old is not worth saying, also while it is locked", function()
  local w = world()
  w.lock = true
  w.L:Cast({ "Ann" }, "a", say("a"), { ttl = 5 })
  w.L:Cast({ "Ann" }, "b", say("b"), { ttl = 20 })
  w.run(10)
  w.lock = false
  w.run(2)
  H.eq(w.texts(), { "b" })
end)

H.test("Forget drops what waits, for some or for all; one-shots stay", function()
  local w = world()
  w.lock = true
  for _, key in ipairs({ "r1.a", "r1.b", "r2" }) do w.L:Cast({ "Ann", "Bob" }, key, say(key)) end
  w.L:Send("Bob", "bye")
  w.L:Forget({ "ann" }, "r1.")
  w.L:Forget(nil, "r2")
  w.L:Forget({ "Nobody" })
  w.lock = false
  w.run(2)
  H.eq({ w.texts("Ann"), w.texts("Bob") }, { {}, { "bye", "r1.a", "r1.b" } })
end)

H.test("states: here, maybe, locked, offline, unknown", function()
  local w = world()
  H.eq(w.L:State("Ann"), "unknown")
  w.L:Seen("Ann")
  w.L:Heard("Ann")
  w.run(61)
  H.eq(w.L:State("Ann"), "unknown")
  w.L:Heard("Ann", true)
  w.run(300)
  H.eq(w.L:State("ANN"), "locked")
  w.L:Heard("Ann")
  w.L:Offline("Ann")
  H.eq(w.states, { "Ann maybe", "Ann here", "Ann locked", "Ann here", "Ann offline" })
  for i = 1, 1000 do w.L:Heard("Player " .. i) w.t = w.t + 1 end
  H.ok(#w.L.order <= Line.LANES, #w.L.order)
end)

H.test("the group: one message; none without a group; whispers where that fails", function()
  local w = world()
  H.eq(w.L:Send(Line.GROUP, "PING"), false)
  w.L:Cast(Line.GROUP, "k", say("lost"))
  w.run(1)
  H.eq({ w.posted, w.L:Waiting() }, { 0, 0 })
  w.group = { ["Ann"] = true, ["Bob"] = true, ["Cid"] = true }
  H.eq(w.L:Send(Line.GROUP, "PING"), true)
  w.L:Cast(Line.GROUP, "k", say("state"))
  w.run(1)
  H.eq(w.texts("PARTY"), { "PING", "state" })
  -- Seats of a night: two in my group, one elsewhere.
  local seats = { "Ann", "Bob", "Zed" }
  H.eq({ w.L:Route(seats), w.L:Route(seats, true), w.L:Route({ "Ann", "Zed" }, true), w.L:Route({ "ann", "bob", "cid", "Zed" }) }, { "whisper", "group", "whisper", "group" })
  w.got = {}
  w.L:Cast(seats, "n", say("n1"))
  w.L:Cast(seats, "n", say("n2"), { route = "group" })
  w.run(1)
  H.eq({ w.texts("PARTY"), w.texts("Zed"), #w.got }, { { "n2" }, { "n2" }, 2 })
  w.L:Cast(seats, "n", say("n3"), { route = "group" })
  w.L:Cast(seats, "n", say("n4"))
  w.run(3)
  H.eq({ w.texts("PARTY"), w.texts("Ann"), #w.got }, { { "n2" }, { "n4" }, 5 })
  -- The group is gone, or an instance group that takes no PARTY.
  w.L:Cast(seats, "n", say("n5"), { route = "group" })
  w.group = nil
  w.run(10)
  H.eq({ w.last("Ann"), w.last("Bob"), w.last("Zed") }, { "n5", "n5", "n5" })
  w.group = { Ann = true, Bob = true }
  w.bad = {}
  w.L:Cast(seats, "n", say("n6"), { route = "group" })
  w.noParty = true
  w.run(3)
  H.eq({ w.last("Ann"), w.last("Bob"), w.last("PARTY") }, { "n6", "n6", "n2" })
  H.eq(w.L:Route(seats, true), "group")
  Line.WHISPERS_FREE = true
  H.eq(w.L:Route(seats, true), "whisper")
  w.group.Cid = true
  H.eq({ w.L:Route({ "Ann", "Bob", "Cid" }), w.L:Route({ "Ann", "Bob", "Cid", "Zed" }) }, { "group", "group" }) -- three whispers for one
  w.group.Cid = nil
  -- What the whole group shall hear goes there once, and to everybody else by name.
  w.got, w.noParty = {}, nil
  w.L:Reach(seats, "n", say("n7"), true, true)
  w.run(1)
  H.eq({ w.texts("PARTY"), w.texts("Zed"), w.texts("Ann"), w.L:RoomFor(seats, true) > 5 }, { { "n7" }, { "n7" }, {}, true })
  w.noParty = true
  w.L:Reach(seats, "n", say("n8"), true, true)
  w.run(1)
  H.eq({ w.last("Ann"), w.last("Zed") }, { "n8", "n8" })
  w.inside = true
  H.eq(w.L:Route(seats, true), "group")
  Line.WHISPERS_FREE = false
end)

H.test("outside of instances whispers have a bucket of their own, inside they share the party's", function()
  Line.WHISPERS_FREE = true
  local w = world({ burst = 1000 })
  w.group = { Ann = true, Bob = true }
  local n = 0
  w.run(60, function()
    n = n + 1
    w.L:Cast(Line.GROUP, "g", say("g" .. n))
    w.L:Cast({ "Ann", "Bob" }, "w", say("w" .. n))
  end)
  local party, whispers = #w.texts("PARTY"), #w.texts("Ann") + #w.texts("Bob")
  H.ok(party >= 66 and party <= 69, party)
  H.ok(whispers >= 190 and whispers <= 200, whispers)
  H.ok(w.L:Room() < 1.2 and w.L:Room(1) < 1.2, "both are used up")
  w.inside = true
  w.run(30)
  w.got = {}
  w.run(60, function()
    n = n + 1
    w.L:Cast(Line.GROUP, "g", say("g" .. n))
    w.L:Cast({ "Ann", "Bob" }, "w", say("w" .. n))
  end)
  H.ok(#w.got >= 66 and #w.got <= 69, #w.got)
  -- A refusal slows only the bucket it was for.
  w.inside, w.answer = false, 3
  w.L:Send("Ann", "x")
  H.eq({ w.L.free.rate, w.L.shared.rate }, { 1.5, 1 })
  Line.WHISPERS_FREE = false
end)

H.test("a mistake of ours is dropped and holds nothing up", function()
  for _, result in ipairs({ 1, 2, 4, 6, 7, 10 }) do
    local w = world()
    w.bad.Ann = result
    w.L:Send("Ann", "x")
    w.L:Cast({ "Ann", "Bob" }, "k", say("s"))
    w.run(1)
    H.eq({ w.texts(), w.L:Waiting(), w.posted }, { { "s" }, 0, 3 }, result)
  end
end)

H.test("before a logout what goes out once does so whatever the budget says", function()
  local w = world()
  for i = 1, 11 do w.L:Send("Ann", "m" .. i) end
  H.eq(#w.got, 10)
  w.tokens = 10
  w.L:Flush()
  H.eq(w.last(), "m11")
end)

H.test("states said until they are confirmed get through loss, a throttle and a lockdown", function()
  local w = world({ loss = 0.4, burst = 4, rate = 0.5, asks = false, seed = 9 })
  local names, n = { "Ann", "Bob", "Cid" }, 0
  w.offline.Cid = true
  w.run(200, function()
    n = n + 1
    if w.t > 540 and w.t < 600 then w.lock = true else w.lock = nil end
    if w.t > 620 then w.offline.Cid = nil end
    if n % 20 == 0 and w.t < 650 then w.L:Cast(names, "s", say("s" .. n)) end
    if n % 50 == 0 and w.t >= 650 then w.L:Cast(names, "s", say("last")) end
  end)
  for _, name in ipairs(names) do
    H.eq(w.last(name), "last", name)
    local before = 0
    for _, text in ipairs(w.texts(name)) do
      local at = tonumber(text:match("%d+")) or 99999
      H.ok(at >= before, "in order")
      before = at
    end
  end
end)
