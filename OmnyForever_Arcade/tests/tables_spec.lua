local H = require("harness")
local ns = H.loadAll()
local Tables, Protocol, Solitaire, Demon, Middle, GroupRace, Dummies = ns.Tables, ns.Protocol, ns.Solitaire, ns.Demon, ns.Middle, ns.GroupRace, ns.Dummies

print("The game night (up to five clients on a fake channel)")
local Duels = ns.Duels
local CALL = Tables.CALL

local NAMES = { "Omny Bonk", "Bob Stone", "Marigold Quickfoot", "Un Ravell", "Thunderhoof Longstrider" }

-- Whispers and a group channel with latency, lost messages and a throttle (the channel: ten at once, then one a second;
-- whispers: thirty, then five): opts { loss, lat, seed, groups ({ [name] = a group's number, false: none }; nobody
-- named there is in 1), inside (all in dungeons: one throttle for both), mix (whispers overtake each other) }.
-- w.add(name) -> a client { T = Tables, line (Line.lua, as on the client), online, tokens
-- (what the server lets through), ... }.
local function world(opts)
  opts = opts or {}
  local w = { t = 1000, clients = {}, wire = {}, sent = 0, longest = 0, waited = 0, rnd = H.rng(opts.seed or 5) }
  local lat, loss = opts.lat or 0.15, opts.loss or 0
  w.groups = opts.groups or {}
  local function groupOf(name) if w.groups[name] == nil then return 1 end return w.groups[name] end
  function w.together(a, b) return groupOf(a) ~= false and groupOf(a) == groupOf(b) end
  function w.add(name)
    local c = { name = name, online = true, tokens = 10, whispers = 30, lastFrom = {}, notes = {}, events = {}, late = 0 }
    c.line = ns.Line.New({ now = function() return w.t end, inInstance = function() return opts.inside end, group = function()
      local members = {}
      for _, o in ipairs(w.clients) do if o ~= c and w.together(o.name, name) then members[o.name] = true end end
      if next(members) then return "PARTY", members end
    end, post = function(text, channel, target) return w.post(c, text, target) end })
    c.T = Tables.New({ me = name, now = function() return w.t end, random = w.rnd, room = function(names, public) return c.line:RoomFor(names, public) end,
      say = function(key, text, names, public, all)
        local at = w.t
        c.line:Reach(names, key, function()
          w.waited = math.max(w.waited, w.t - at)
          return text
        end, public, all)
      end,
      status = function() return c.why end, member = function(who) return w.together(name, who) end,
      friend = function(who) return c.friends ~= nil and c.friends[who] or false end, locked = function() return c.locked end,
      notify = function(kind, data)
        c.events[kind] = (c.events[kind] or 0) + 1
        if kind == "note" then c.notes[#c.notes + 1] = data.text elseif kind == "late" then c.late = c.late + 1
        elseif kind == "duel" then c.duel = data elseif kind == "giveup" then Duels.Ended(c.T, "loss") end
      end })
    w.clients[#w.clients + 1] = c
    return c
  end
  function w.post(c, text, target)
    if c.locked then return 11 end
    local bucket = target and not opts.inside and "whispers" or "tokens"
    if c[bucket] < 1 - 1e-6 then
      w.refused = (w.refused or 0) + 1
      return 3
    end
    c[bucket] = c[bucket] - 1
    w[target and "whispered" or "said"] = (w[target and "whispered" or "said"] or 0) + 1
    w.sent, w.longest = w.sent + 1, math.max(w.longest, #text)
    for _, o in ipairs(w.clients) do
      if o ~= c and o.online and (target and o.name == target or not target and w.together(c.name, o.name)) and w.rnd() >= loss then
        local at = math.max(not opts.mix and o.lastFrom[c.name] or 0, w.t + lat * (0.6 + w.rnd() * 0.8))
        o.lastFrom[c.name] = at
        w.wire[#w.wire + 1] = { at = at, to = o, from = c.name, text = text, private = target ~= nil }
      end
    end
    return 0
  end
  function w.step(dt)
    w.t = w.t + dt
    local rest = {}
    table.sort(w.wire, function(a, b) return a.at < b.at end)
    for _, m in ipairs(w.wire) do
      if m.at > w.t then rest[#rest + 1] = m
      elseif m.to.online then
        local msg = Protocol.Decode(m.text)
        H.ok(msg, "no message: " .. m.text)
        if m.to.T:Table() == nil then w.outside = (w.outside or 0) + 1 end
        m.to.T:Receive(m.from, msg.type, msg.fields)
      end
    end
    w.wire = rest
    for _, c in ipairs(w.clients) do
      c.tokens, c.whispers = math.min(10, c.tokens + dt), math.min(30, c.whispers + 5 * dt)
      if c.online then
        c.T:Tick()
        for _ = 1, 3 do Dummies.Think(c.T) end
        if w.drive then w.drive(c) end
        c.line:Tick()
      end
    end
  end
  function w.run(seconds) local stop = w.t + seconds while w.t < stop do w.step(0.1) end end
  -- As over a reload: the state goes through plain data, the client is gone for a while.
  function w.reload(c, away)
    local saved = c.T:Export(w.t)
    c.online, c.back, c.saved = false, w.t + away, saved
    c.line:Forget() -- what waits is gone with it
  end
  return w
end

local function copy(t)
  if type(t) ~= "table" then
    H.ok(type(t) == "string" or type(t) == "number" or type(t) == "boolean" or t == nil, "no plain data: " .. type(t))
    return t
  end
  H.ok(getmetatable(t) == nil, "no plain data")
  local c = {}
  for k, v in pairs(t) do c[copy(k)] = copy(v) end
  return c
end

-- The player's own seat, played by the dummies' rules.
local function playOwn(w, c)
  local m = c.T:Match()
  if not m or m.over or c.idle or w.t < m.startAt then return end
  if w.t < (c.nextAt or 0) then return end
  c.nextAt = w.t + 1 + w.rnd()
  if m.key == "group" then
    if m.known[m.me].how then return end
    local h, k = m.hands[m.me], m.known[m.me]
    local before = k.home * 100 - k.down
    c.stuck = c.last == before and (c.stuck or 0) + 1 or 0
    c.last = before
    local hint = c.stuck < 60 and Solitaire.Hint(h.st)
    if hint and #h.st.stock > 0 and w.rnd() < 0.3 then hint = { draw = true } end
    if not hint then return c.T:Act("stop") end
    if hint.from then Solitaire.Move(h.st, hint.from, hint.n, hint.to) else Solitaire.Draw(h.st) end
    c.T:Act("board", h.st)
  else
    Dummies.Move(c.T, m, m.me)
    m.acted = true
  end
end

-- One whole round of n players; trouble: what happens to somebody after 40 seconds.
local function round(game, n, loss, lat, seed, trouble, groups, inside)
  Tables.CALL = 0
  local w = world({ loss = loss, lat = lat, seed = seed, groups = groups, inside = inside, mix = groups ~= nil })
  local cs = {}
  for i = 1, n do cs[i] = w.add(NAMES[i]) end
  H.ok(cs[1].T:Open(game))
  for i = 2, n do cs[1].T:Admit(NAMES[i], true) end
  local id = cs[1].T.s.at
  local want = n
  if trouble == "dummies" then
    for _ = n + 1, 5 do cs[1].T:AddDummy() end
    want = 5
  end
  local startedAt, doneAt
  w.drive = function(c)
    local T = c.T:Table()
    if not c.T:Match() then
      if not T and c ~= cs[1] then
        if groups then c.T:Await(id, NAMES[1], game) elseif c.T:List()[1] then c.T:Sit(c.T:List()[1].id) end
      elseif c == cs[1] and Tables.Ready(T) == want then c.T:Start() end
    end
    playOwn(w, c)
  end
  while w.t < 2600 do
    w.step(0.1)
    for _, c in ipairs(cs) do
      if c.back and w.t >= c.back then
        c.back, c.online = nil, true
        c.T = Tables.New({ me = c.T.me, now = c.T.now, random = c.T.random, room = c.T.room, say = c.T.send, notify = c.T.notify, status = c.T.status, member = c.T.member, friend = c.T.friend })
        H.ok(c.T:Restore(copy(c.saved), w.t), "restored")
      end
    end
    if not startedAt and cs[1].T:Match() then startedAt = w.t end
    if startedAt and trouble and not w.done and w.t > startedAt + 40 then
      w.done = true
      if trouble == "hostgone" then cs[1].online = false
      elseif trouble == "gone" then cs[2].online = false
      elseif trouble == "quit" then cs[2].idle = true; cs[2].T:Quit()
      elseif trouble == "leave" then cs[2].idle = true; cs[2].T:Leave()
      elseif trouble == "reload" then w.reload(cs[2], 7)
      elseif trouble == "hostreload" then w.reload(cs[1], 7) end
    end
    local all = startedAt ~= nil
    for _, c in ipairs(cs) do if (c.online or c.back) and not (c.T:Match() and c.T:Match().over) then all = false end end
    if all then
      doneAt = doneAt or w.t
      if w.t > doneAt + 15 then break end
    end
  end
  local where = string.format("%s, %d players, loss %s, %s, seed %d", game, n, loss, trouble or "no trouble", seed)
  H.ok(doneAt, "never over: " .. where)
  local views = {}
  for _, c in ipairs(cs) do
    if c.online then
      local list = {}
      for i, x in ipairs(c.T:Standings()) do list[i] = { x.place, x.name, x.gone and "gone" or x.home or x.points, x.gone and "" or x.how or x.demon } end
      views[#views + 1] = H.show(list)
      H.eq(views[#views], views[1], "they disagree: " .. where)
      local m = c.T:Match()
      if m.key == "demon" then
        local laid, counted = 0, 0
        for _, p in ipairs(m.mid.piles) do laid = laid + p.r end
        for _, x in ipairs(m.mid.cnt) do counted = counted + x end
        H.eq(laid, counted, "the middle: " .. where)
        for seat, h in pairs(m.hands) do
          local have = #h.demon + #h.stock + #h.waste
          for _, pile in ipairs(h.cols) do have = have + #pile end
          for _, p in ipairs(h.pending) do if p.src == "w" then have = have + 1 end end
          H.eq(52 - have, m.mid.cnt[seat], "cards of seat " .. seat .. ": " .. where)
        end
      end
    end
  end
  return { w = w, cs = cs, secs = doneAt - startedAt, rate = w.sent / n / (w.t - 1000) }
end

-- n clients in one night, all with a seat; game: picked already.
local function night(n, opts, game)
  local w, cs = world(opts), {}
  for i = 1, n do cs[i] = w.add(NAMES[i]) end
  H.ok(cs[1].T:Open(game))
  w.run(1)
  for i = 2, n do
    while not cs[i].T:Sit(cs[1].T.s.at) do w.step(0.1) end
    while not Tables.SeatOf(cs[1].T:Table(), NAMES[i]) do w.step(0.1) end
  end
  w.run(opts and opts.loss and 8 or 3)
  H.eq(Tables.Ready(cs[1].T:Table()), n)
  return w, cs
end
local function nums(c) local out = {} for i, seat in ipairs(c.T:Table().seats) do out[i] = seat.num:match("^%d") and "in" or seat.num end return table.concat(out, " ") end

H.test("coming together before any game; a full night, leaving, ending it", function()
  Tables.CALL = CALL
  Tables.SEATS = 5
  local w, cs = night(5)
  local extra = w.add("Zed Late")
  local id = cs[1].T.s.at
  H.eq({ cs[1].T:Open(), cs[1].T:Table().game, cs[1].T:Start(), cs[2].events.opened, #cs[5].T:Table().seats }, { false, nil, false, 1, 5 })
  w.run(11)
  H.eq({ extra.T:Sit(id) }, { false, "full" })
  H.eq({ cs[2].T:Pick("group"), cs[2].T:Start(), cs[2].T:AddDummy(), cs[2].T:MakeHost(NAMES[3]) }, { false, false, false, false })
  cs[3].T:Leave()
  w.run(1)
  H.eq({ #cs[1].T:Table().seats, cs[3].T:Table() == nil }, { 4, true })
  H.ok(extra.T:Sit(id))
  w.run(1)
  H.eq(cs[4].T:Table().seats[5].name, "Zed Late")
  cs[1].T:Remove("Zed Late")
  w.run(2)
  H.eq({ extra.T:Table() == nil, extra.notes[1] }, { true, "You no longer have a seat in that game night." })
  for _, i in ipairs({ 2, 4, 5 }) do cs[i].T:Leave() end
  w.run(1)
  cs[1].T:Leave()
  w.run(6)
  H.eq({ #cs[2].T:List(), #cs[1].T:List(), cs[1].T:Table() == nil }, { 0, 0, true })
  Tables.SEATS = 10
end)

H.test("the host picks, the others suggest; nobody has to agree again", function()
  Tables.CALL = CALL
  local w, cs = night(3)
  H.eq({ cs[1].T:Pick("race"), cs[1].T:Pick("group;z9"), cs[1].T:Pick("demon;d1") }, { false, false, true })
  cs[2].T:Wish("boom")
  cs[3].T:Wish("boom")
  w.run(1)
  H.eq({ cs[1].T:Wishes("boom"), cs[3].T:Wishes("boom"), cs[2].T:Table().game }, { { NAMES[2], NAMES[3] }, { NAMES[2], NAMES[3] }, "demon;d1" })
  cs[2].T:Wish("boom") -- taken back
  w.run(1)
  H.eq(cs[1].T:Wishes("boom"), { NAMES[3] })
  H.ok(cs[1].T:Start())
  w.run(1)
  H.eq({ cs[2].T:Table().state, cs[2].events.call, cs[2].T:Match() }, { "call", 1, nil })
  H.ok(math.abs(cs[2].T:Table().callAt - cs[1].T:Table().callAt) < 1.1)
  w.run(5)
  local a, b = cs[1].T:Match(), cs[2].T:Match()
  H.eq({ b.key, b.set.draw, b.seed, #b.names }, { "demon", 1, a.seed, 3 })
  H.eq(cs[1].T:Wishes("boom"), {})
end)

H.test("sitting out before a round, watching it, being back for the next one", function()
  Tables.CALL = CALL
  local w, cs = night(3, nil, "demon;c7;l240")
  w.drive = function(c) if c.T:Match() and c.T:Match().me then playOwn(w, c) end end
  cs[1].T:Start()
  w.run(1)
  cs[3].T:SitOut(true)
  w.run(6)
  H.eq({ nums(cs[1]), #cs[1].T:Match().names, cs[3].T:Match().me, cs[3].T:Playing(), cs[2].T:Playing() }, { "in in x", 2, nil, false, true })
  H.eq(cs[3].T:Act("draw"), false)
  while not cs[1].T:Match().over do w.step(0.1) end
  w.run(3)
  H.ok(cs[3].T:Match().over, "whoever watches knows the end")
  H.eq(H.show(cs[3].T:Standings()), H.show(cs[1].T:Standings()))
  H.eq({ cs[3].T:Table().round, nums(cs[2]) }, { 2, "in in x" })
  H.eq(cs[3].T.s.tally, cs[1].T.s.tally)
  cs[3].T:SitOut(false)
  w.run(1)
  H.eq(nums(cs[1]), "in in in")
  cs[2].why = "c" -- a fight starts
  w.run(1)
  H.eq(nums(cs[1]), "in c in")
  cs[1].T:Start()
  w.run(6)
  H.eq(cs[1].T:Match().names, { NAMES[1], NAMES[3] })
end)

H.test("the host sits out: the round needs no host, a player's client plays the dummies", function()
  Tables.CALL = CALL
  local w, cs = night(3, nil, "demon;c7;l240")
  cs[1].T:AddDummy()
  w.drive = function(c) if c.T:Match() and c.T:Match().me then playOwn(w, c) end end
  cs[1].T:SitOut(true)
  cs[1].T:Start()
  w.run(8)
  local m = cs[2].T:Match()
  H.eq({ m.names, m.host0, m.hands[3] ~= nil, cs[3].T:Match().hands[3], cs[1].T:Match().me }, { { NAMES[2], NAMES[3], "<Dummy 1>" }, 1, true, nil, nil })
  w.run(260)
  H.eq({ cs[1].T:Match().over, cs[1].T:Table().round, cs[1].T:Table().state, cs[2].T:Table().round }, { true, 2, "open", 2 })
end)

H.test("dummies alone do not play: neither when I sit out before the call nor during it", function()
  Tables.CALL = CALL
  local w = world()
  local c = w.add(NAMES[1])
  c.T:Open("tictactoe")
  c.T:AddDummy()
  c.T:AddDummy()
  c.T:SitOut(true)
  H.eq({ Tables.CanStart(c.T:Table()), c.T:Start() }, { false, false })
  c.T:SitOut(false)
  local b = w.add(NAMES[2])
  w.run(7)
  b.T:Sit(c.T.s.at)
  w.run(3)
  H.ok(c.T:Start())
  c.T:SitOut(true)
  b.T:SitOut(true)
  w.run(8)
  H.eq({ c.T:Table().state, c.T:Match(), c.notes[#c.notes] }, { "open", nil, "Not enough players for this round." })
end)

H.test("somebody comes during a round: a seat at once, plays from the next one on", function()
  Tables.CALL = CALL
  local w, cs = night(2, nil, "demon;c7;l240")
  w.drive = function(c) if c.T:Match() and c.T:Match().me then playOwn(w, c) end end
  cs[1].T:Start()
  w.run(8)
  local late = w.add("Zed Late")
  w.run(11)
  H.eq({ late.T:Sit(cs[1].T.s.at) }, { true })
  w.run(2)
  H.eq({ nums(cs[2]), late.T:Match().me, late.T:Match().over, #late.T:Match().names }, { "in in -", nil, false, 2 })
  w.run(250)
  H.eq({ late.T:Match().over, nums(cs[2]) }, { true, "in in in" })
end)

H.test("the host leaves: the next seat is host, seats and wins stay", function()
  Tables.CALL = CALL
  for _, loss in ipairs({ 0, 0.3 }) do
    local w, cs = night(4, { loss = loss, seed = 8 }, "group")
    cs[1].T:Table().seats[3].wins = 2
    w.run(7)
    cs[1].T:Leave()
    w.run(15)
    H.eq({ cs[1].T:Table() == nil, cs[2].T:Table().mine, cs[3].T:Table().host, #cs[4].T:Table().seats, cs[4].T:Table().seats[2].wins }, { true, true, NAMES[2], 3, 2 })
    H.eq(nums(cs[3]), "in in in")
    H.eq(cs[2].T:Table().game, "group")
    H.ok(cs[2].T:MakeHost(NAMES[4]))
    w.run(15)
    H.eq({ cs[4].T:Table().mine, not cs[2].T:Table().mine, cs[3].T:Table().host, nums(cs[4]) }, { true, true, NAMES[4], "in in in" })
    H.ok(cs[4].T:Start())
    w.run(7)
    H.eq(#cs[3].T:Match().names, 3)
  end
end)

H.test("the host is silent: the next seat takes over; the old host comes back as a guest", function()
  Tables.CALL = CALL
  local w, cs = night(4, { loss = 0.1 }, "group")
  cs[1].online = false
  w.run(17)
  H.eq(cs[2].T:Table().host, NAMES[1])
  w.run(30)
  for i = 2, 4 do H.eq(cs[i].T:Table().host, NAMES[2]) end
  cs[1].online = true
  w.run(20)
  H.eq({ cs[1].T:Table().host, cs[1].T:Table().mine, nums(cs[2]), cs[1].T:Table().epoch }, { NAMES[2], nil, "in in in in", 2 })
  -- Two are gone at once: the one after them.
  cs[2].online, cs[1].online = false, false
  w.run(70)
  local three, four = cs[3].T:Table(), cs[4].T:Table() -- which of them depends on who heard the last one longer
  H.eq({ three.host == four.host, (three.mine or four.mine) and not (three.mine and four.mine) }, { true, true })
  w.run(200)
  H.eq(#cs[4].T:Table().seats, 2)
end)

H.test("the host leaves in the middle of a round: it goes on, and the next one too", function()
  Tables.CALL = CALL
  local w, cs = night(3, { loss = 0.1, seed = 3 }, "demon;c7;l240")
  w.drive = function(c) if c.T:Match() and c.T:Match().me and c.T:Playing() then playOwn(w, c) end end
  cs[1].T:Start()
  w.run(20)
  cs[1].T:Leave()
  w.run(3)
  H.eq({ cs[2].T:Table().mine, #cs[3].T:Table().seats, cs[2].T:Match().over }, { true, 3, false })
  w.run(270)
  H.eq({ cs[3].T:Match().over, #cs[3].T:Table().seats, cs[3].T:Table().round }, { true, 2, 2 })
  H.ok(cs[2].T:Start())
  w.run(9)
  H.eq(cs[3].T:Match().names, { NAMES[2], NAMES[3] })
end)

H.test("alone with dummies, no waiting; crowns stay when the game changes", function()
  Tables.CALL = CALL
  local w = world()
  local a = w.add(NAMES[1])
  a.T:Open("demon;c7;l240")
  H.eq(a.T:Start(), false)
  a.T:AddDummy(); a.T:AddDummy()
  H.ok(a.T:Start())
  local first = a.T:Match().id
  w.drive = function(c) playOwn(w, c) end
  w.run(250)
  H.ok(a.T:Match().over)
  H.eq({ a.T:Table().state, a.T:Table().round, Tables.Ready(a.T:Table()), a.T:Out() }, { "open", 2, 3, nil })
  local wins = 0
  for _, seat in ipairs(a.T:Table().seats) do wins = wins + seat.wins end
  H.ok(wins >= 1)
  a.T:Pick("group")
  H.ok(a.T:Start())
  H.eq({ a.T:Match().id ~= first, a.T:Match().key, a.T:Match().over }, { true, "group", false })
end)

H.test("who does nothing for a whole round sits out until back", function()
  Tables.CALL = CALL
  local w, cs = night(2, nil, "demon;c7;l240")
  w.drive = function(c) if c ~= cs[2] then playOwn(w, c) end end
  cs[1].T:Start()
  w.run(260)
  H.eq({ cs[2].T:Out(), nums(cs[1]), cs[1].T:Start() }, { "idle", "in x", false })
  cs[2].T:SitOut(false)
  w.run(1)
  H.eq({ nums(cs[1]), cs[1].T:Start() }, { "in in", true })
end)

H.test("whoever says nothing any more loses the seat, later when a fight was on; who leaves the group keeps it", function()
  Tables.CALL = CALL
  local w, cs = night(5)
  cs[2].why = "c"
  w.run(1)
  cs[2].online, cs[3].online = false, false
  w.groups[NAMES[4]] = false
  cs[4].T:GroupLeft()
  w.run(52)
  H.eq({ nums(cs[1]), cs[4].T:Table() ~= nil }, { "in c - in in", true })
  w.run(150)
  H.eq({ nums(cs[4]), w.whispered > 10 }, { "in c in in", true })
  cs[4].T:Leave()
  cs[5].T:Leave()
  cs[4].T:GroupLeft()
  H.eq({ #cs[4].T:List(), #cs[5].T:List() }, { 0, 1 })
end)

H.test("a deal changed after the start is refused; a night of the same number and strange messages change nothing", function()
  local w = world()
  local b = w.add(NAMES[2])
  local hash = ns.Hash.Of("12345678")
  local function nit(from, state, secret, seats, game, more)
    more = more or {}
    b.T:Receive(from, "NIT", { "12345678", more.epoch or "1", more.host or "1", "1", game or "group", "-", state, state == "r" and "-" or hash, secret, more.secs or "0", more.pairs or "-", seats, more.rev or "1", "g", "1.1" })
  end
  nit("Omny Bonk", "o", "-", "Omny Bonk~1~0", "group;z9")
  nit("Omny Bonk", "o", "-", "Omny Bonk")
  nit("Omny Bonk", "o", "-", "Omny Bonk~1~0", nil, { host = "2" })
  nit("Omny Bonk", "o", "-", "Un Ravell~1~0") -- without its host
  nit("Omny Bonk", "o", "-", "A~1~0,B~1~0,C~1~0,D~1~0,E~1~0,F~1~0")
  nit("Omny Bonk", "o", "-", "Omny Bonk~z~0")
  H.eq(#b.T:List(), 0)
  nit("Omny Bonk", "o", "-", "Omny Bonk~1~0")
  nit("Un Ravell", "g", "-", "Un Ravell~1~0")
  nit("Un Ravell", "g", "-", "Un Ravell~1~0", nil, { epoch = "5" })
  nit("Un Ravell", "o", "-", "Un Ravell~1~0", nil, { epoch = "5" }) -- not one of them
  b.T:Receive("Omny Bonk", "NIT", { "12345678", "1", "1", "1", "-", "-", "c", hash, "-", "5", "-", "Omny Bonk~1~0", "1", "g", "1.1" }) -- a call without a game
  H.eq({ #b.T:List(), b.T:List()[1].host, b.T:List()[1].state }, { 1, "Omny Bonk", "open" })
  b.T:Sit("12345678")
  local num = b.T.s.num.num
  nit("Omny Bonk", "r", "87654321", "Omny Bonk~1~0,Bob Stone~" .. num .. "~0")
  H.eq({ b.T:Match(), b.T.note.bad }, { nil, true })
  nit("Omny Bonk", "o", "-", "Omny Bonk~1~0")
  b.T:Sit("12345678")
  num = b.T.s.num.num
  nit("Omny Bonk", "r", "12345678", "Omny Bonk~1~0,Bob Stone~" .. (num + 1) % 10000 .. "~0")
  H.eq({ b.T:Match(), b.T:Table() }, { nil, nil })
  b.T:Sit("12345678")
  nit("Omny Bonk", "r", "12345678", "Omny Bonk~1~0,Bob Stone~" .. num .. "~0", nil, { secs = "3" })
  local m = b.T:Match()
  H.eq({ m.me, m.host0, m.seed, m.startAt - w.t }, { 2, 1, 12345679 + num, 3 })
  local before = H.show(m.known)
  for _, bad in ipairs({ { "9", "1", "1", "-", "0", "00" }, { "1", "53", "1", "-", "0", "00" }, { "1", "52", "0", "-", "0", "00" }, { "2", "5", "5", "s", "0", "00" }, { "x", "", "", "", "", "" } }) do
    b.T:Receive("Omny Bonk", "TRN", { m.id, unpack(bad) })
  end
  b.T:Receive("Un Ravell", "TRN", { m.id, "1", "5", "5", "-", "0", "00" })
  H.eq(H.show(m.known), before)
  for _, t in ipairs({ "MID", "PUT", "RES", "WAT", "WNT" }) do b.T:Receive("Omny Bonk", t, { m.id, "1", "1", "1", "1", "1", "1", "1", "1", "1", "1" }) end
end)

-- What a client says that is not played by the rules.
local HASH = ns.Hash.Of("12345678")
local function nit(o)
  return { o.id or "12345678", o.epoch or "1", o.host or "1", o.round or "1", "-", "-", o.state or "o", HASH, "-", "0", "-", o.seats, o.rev or "1", "g", "1.1" }
end

H.test("somebody without a seat never takes over a night, however long its host was not heard", function()
  Tables.CALL = CALL
  local w, cs = night(2)
  w.run(30)
  local a, b, id = cs[1].T, cs[2].T, cs[1].T.s.at
  for _, state in ipairs({ "o", "g" }) do
    a:Receive("Un Ravell", "NIT", nit({ id = id, epoch = "9", state = state, seats = "Un Ravell~1~0,Bob Stone~1~0" }))
  end
  H.eq({ a:Table() and a:Table().host, a:Table() and a:Table().mine, a:Table() and a:Table().epoch }, { NAMES[1], true, 1 }, "the host's own")
  cs[1].online = false
  w.run(1)
  b.s.tables[id].at = w.t - Tables.TAKE_OVER - 1
  b:Receive("Un Ravell", "NIT", nit({ id = id, epoch = "9", seats = "Un Ravell~1~0,Bob Stone~1~0" }))
  H.eq({ b:Table().host, b:Table().epoch }, { NAMES[1], 1 }, "a guest's")
  -- Who has a seat may: my client was away, and the next seat has become host.
  a:Receive(NAMES[2], "NIT", nit({ id = id, epoch = "2", seats = "Bob Stone~1~0,Omny Bonk~1~0" }))
  H.eq({ a:Table().host, a:Table().mine }, { NAMES[2], nil })
end)

H.test("names out of messages: only what can be one, each once, dummies as they are made", function()
  local w = world()
  local b = w.add(NAMES[2])
  local function takes(seats)
    b.T.s.tables = {}
    b.T:Receive("Omny Bonk", "NIT", nit({ seats = "Omny Bonk~1~0," .. seats }))
    return #b.T:List() == 1
  end
  for _, name in ipairs({ "Un Ravell", "D'arc Oak", "Ändrä Öl", "Zed", "<Dummy 1>", "<Dummy 5>", string.rep("a", 24) .. " " .. string.rep("b", 25) }) do
    H.ok(takes(name .. "~1~0"), name)
  end
  for _, name in ipairs({ "BUY GOLD at www.spam.example", "Gold.example", "A  B", " Ab", "Ab ", "A b c", "Ab1", "<Dummy 0>", "<Dummy 12>", "<Dummy>", "<Training Dummy>", "<b>",
    "Omny Bonk", "omny bonk", "A\nB", "'", string.rep("a", 51) }) do
    H.ok(not takes(name .. "~1~0"), "refused: " .. name)
  end
  H.ok(not takes("<Dummy 1>~1~0,<Dummy 1>~1~0"))
  b.T.s.tables = {}
  b.T:Receive("Omny Bonk", "NIT", nit({ seats = "Omny Bonk~1~0,<Dummy 1>~1~0" }))
  b.T:Receive("Omny Bonk", "NIT", nit({ epoch = "2", host = "2", seats = "Omny Bonk~1~0,<Dummy 1>~1~0" }))
  H.eq(b.T:List()[1].host, "Omny Bonk", "a dummy is no host")
end)

H.test("the nights of others: one for each host, and not more than a list can hold", function()
  local w = world()
  local b = w.add(NAMES[2])
  for i = 10001000, 10003999 do b.T:Receive("Omny Bonk", "NIT", nit({ id = tostring(i), seats = "Omny Bonk~1~0" })) end
  H.eq({ #b.T:List(), b.T:List()[1].id, b.events.opened }, { 1, "10003999", 1 })
  H.ok(b.T:Sit("10003999"))
  -- Handed on to names that come from nowhere, a new one each time.
  for i = 1, 200 do
    w.t = w.t + 0.01
    local name = "Fake " .. string.char(97 + i % 26) .. string.char(97 + math.floor(i / 26))
    b.T:Receive(name, "NIT", nit({ id = tostring(10004000 + i), seats = name .. "~1~0" }))
  end
  H.eq(#b.T:List(), Tables.KEPT + 1)
  H.eq({ b.T:Table().id, b.T.s.tables["10004200"] ~= nil, b.T.s.tables["10004001"] }, { "10003999", true, nil })
end)

-- Without a common group ------------------------------------------------------------------------

local NOBODY = {}
for _, name in ipairs(NAMES) do NOBODY[name] = false end

H.test("invited to a night of somebody elsewhere: a seat, a round, out again; all by whisper", function()
  Tables.CALL = CALL
  local w = world({ groups = NOBODY, mix = true, lat = 0.3 })
  local a, b, c = w.add(NAMES[1]), w.add(NAMES[2]), w.add(NAMES[3])
  a.T:Open("murlocs")
  w.run(12)
  local id = a.T.s.at
  H.eq({ #id, #b.T:List(), (b.T:Sit(id)) }, { 8, 0, false })
  H.eq({ a.T:Admits(NAMES[2]), a.T:Admit(NAMES[2], true), a.T:Admits(NAMES[2]) }, { false, true, true })
  H.eq({ b.T:Await(id, NAMES[1], "murlocs"), b.T:Table().key, #b.T:List() }, { true, "murlocs", 0 })
  c.T:Await(id, NAMES[1]) -- not invited
  w.run(3)
  H.eq({ nums(b), b.events.opened, c.T:Table(), c.notes[1] }, { "in in", nil, nil, "Omny Bonk's game night is only for players who are invited." })
  a.T:Start()
  w.run(9)
  H.eq({ b.T:Match().names, b.T:Match().seed == a.T:Match().seed }, { { NAMES[1], NAMES[2] }, true })
  H.ok(a.T:Match().agreed[2] ~= nil and b.T:Match().agreed[1] ~= nil, "they hear each other")
  H.eq({ w.said, a.T:Match().id }, { nil, id .. ".1" })
  b.T:Leave()
  w.run(3)
  H.eq(#b.T:List(), 1)
  H.ok(b.T:Sit(id), "who had a seat may come back")
  w.run(2)
  a.T:Remove(NAMES[2])
  w.run(4)
  H.eq(b.T:Table(), nil)
  b.T:Sit(id)
  w.run(3)
  H.eq({ b.T:Table(), #a.T:Table().seats, a.T:Table().seats[2].left }, { nil, 2, true }) -- taken out is taken out, when the round is over also there
end)

H.test("who left before the host's first answer came is told once more to be out", function()
  local w = world({ groups = NOBODY })
  local a, b = w.add(NAMES[1]), w.add(NAMES[2])
  a.T:Open("murlocs")
  a.T:Admit(NAMES[2], true)
  b.T:Await(a.T.s.at, NAMES[1], "murlocs")
  while #a.T:Table().seats < 2 do w.step(0.1) end
  H.eq(b.T:Table().blank, true)
  b.T:Leave()
  b.line:Forget() -- the goodbye is lost
  w.run(4)
  H.eq({ #a.T:Table().seats, #b.T:List() }, { 1, 0 })
end)

H.test("the door: my group and my friends walk in, only the invited when it is closed", function()
  Tables.CALL = CALL
  local w = world({ groups = { [NAMES[3]] = false, [NAMES[4]] = false } })
  local a, member, friend, stranger = w.add(NAMES[1]), w.add(NAMES[2]), w.add(NAMES[3]), w.add(NAMES[4])
  a.friends, friend.friends = { [NAMES[3]] = true }, { [NAMES[1]] = true }
  a.T:Open(nil, "i")
  w.run(11)
  H.eq({ #member.T:List(), a.T:Admits(NAMES[2]), a.T:Admits(NAMES[3]) }, { 0, false, false })
  a.T:SetAccess("g")
  a.T:ShowTo(NAMES[3]); a.T:ShowTo(NAMES[4])
  w.run(1)
  H.eq({ #member.T:List(), #friend.T:List(), #stranger.T:List(), friend.events.opened }, { 1, 1, 0, nil })
  friend.T:Sit(a.T.s.at); member.T:Sit(a.T.s.at)
  w.run(1)
  H.eq(#a.T:Table().seats, 3)
  a.T:SetAccess("i") -- who sits stays
  member.T:Leave()
  w.run(1)
  w.outside = 0
  w.run(30)
  H.eq({ w.outside, friend.T:Table().access }, { 0, "i" }) -- nobody else in the group hears a word
  member.T:Sit(a.T.s.at)
  w.run(1)
  H.eq(nums(friend), "in in in")
end)

H.test("a night that two groups and somebody alone sit in, with whispers that overtake each other", function()
  Tables.CALL = CALL
  local w = world({ groups = { [NAMES[3]] = 2, [NAMES[4]] = 2, [NAMES[5]] = false }, mix = true, lat = 0.5, loss = 0.1, seed = 4 })
  local cs = {}
  for i = 1, 5 do cs[i] = w.add(NAMES[i]) end
  cs[1].T:Open("boom")
  for i = 2, 5 do cs[1].T:Admit(NAMES[i], true) cs[i].T:Await(cs[1].T.s.at, NAMES[1]) end
  w.run(12)
  for i = 1, 5 do H.eq(nums(cs[i]), "in in in in in") end
  for step = 1, 40 do -- a restless host: what was picked last is what everybody has
    cs[1].T:Pick(step % 2 == 0 and "boom" or "murlocs")
    w.run(0.3)
  end
  w.run(12)
  for i = 2, 5 do H.eq({ cs[i].T:Table().game, cs[i].T:Table().rev }, { "boom", cs[1].T:Table().rev }) end
  -- The host is gone; somebody else takes over, and all agree on whom.
  cs[1].online = false
  w.run(75)
  for i = 3, 5 do H.eq(cs[i].T:Table().host, cs[2].T:Table().host) end
  H.eq(w.refused, nil)
end)

H.test("my own line is dead: I do not make myself the host of the others", function()
  Tables.CALL = CALL
  local w, cs = night(3)
  cs[3].online = false
  w.run(1)
  local T, at = cs[3].T:Table(), w.t
  for _ = 1, 800 do -- the client goes on, nothing comes in
    w.step(0.1)
    cs[3].T:Tick()
    if w.t - at < Tables.TAKE_OVER + Tables.PATIENCE - 1 then H.ok(not cs[3].T:Table().mine, "after " .. w.t - at) end
  end
  H.eq(T.id, cs[3].T.s.at)
end)

H.test("a boss fight locks my line: nobody counts as silent for that", function()
  Tables.CALL = CALL
  local w, cs = night(3)
  cs[1].locked, cs[1].why = true, "c"
  cs[2].T:Table().seats[1].num = "c" -- said when the fight began
  cs[3].T:Table().seats[1].num = "c"
  w.run(80)
  cs[1].locked, cs[1].why = nil, nil
  w.run(4)
  H.eq({ cs[1].T:Table().mine, cs[2].T:Table().host, cs[3].T:Table().host, nums(cs[1]) }, { true, NAMES[1], NAMES[1], "in in in" })
end)

-- The games for two ---------------------------------------------------------------------------

H.test("pairs: everybody meets everybody, breaks go round, players before dummies", function()
  local function T(...) local seats = {} for i, name in ipairs({ ... }) do seats[i] = { name = name, num = "1", wins = 0 } end return { seats = seats, who = "p" } end
  local function play(t, rounds)
    local hist, breaks, meets = {}, {}, {}
    for _ = 1, rounds do
      local text, names = Duels.Pairs(t, hist)
      local list, seen, res = Duels.Read(text, #names), {}, {}
      for i, p in ipairs(list) do
        seen[p[1]], seen[p[2]], res[i] = true, true, "1"
        local k = names[p[1]] .. names[p[2]]
        meets[k] = (meets[k] or 0) + 1
      end
      for i, name in ipairs(names) do if not seen[i] then breaks[name] = (breaks[name] or 0) + 1 end end
      Duels.Remember(hist, { pairs = text, names = names, res = res, who = "p" })
    end
    return breaks, meets
  end
  local breaks, meets = play(T("A", "B", "C", "D", "E"), 5)
  H.eq(breaks, { A = 1, B = 1, C = 1, D = 1, E = 1 })
  for k, n in pairs(meets) do H.eq(n, 1, k) end
  breaks, meets = play(T("A", "B", "C", "D"), 3)
  H.eq({ breaks, meets }, { {}, { AB = 1, AC = 1, AD = 1, BC = 1, BD = 1, CD = 1 } })
  H.eq((Duels.Pairs(T("A", "<Dummy 1>", "B", "<Dummy 2>"), {})), "13")
  H.eq((Duels.Pairs(T("A", "<Dummy 1>", "B", "C"), {})), "12.34")
  H.eq({ Duels.Read("12.23", 3), Duels.Read("15", 4), Duels.Read("11", 2), Duels.Read("", 2), Duels.Read("12.", 2) }, {})
end)

H.test("the winner stays, the one who has waited longest is next, after three wins somebody else", function()
  local seats = {}
  for i, name in ipairs({ "A", "B", "C", "D" }) do seats[i] = { name = name, num = "1", wins = 0 } end
  local t, hist, seen = { seats = seats, who = "s" }, {}, {}
  for i = 1, 6 do
    local text, names = Duels.Pairs(t, hist)
    local p = Duels.Read(text, 4)[1]
    seen[i] = names[p[1]] .. names[p[2]]
    local winner = names[p[1]] == "A" and "1" or "2" -- A always wins
    Duels.Remember(hist, { pairs = text, names = names, res = { winner }, who = "s" })
  end
  H.eq(seen, { "AB", "AC", "AD", "BC", "CD", "AD" })
end)

H.test("a game an older Arcade does not know cannot be picked while one sits there, and makes way when one comes", function()
  local w, cs = night(3, nil, "boom")
  local host = cs[1].T
  H.eq({ host:Lacking("hooligans") }, { {}, {} })
  -- Bob's client is one of 0.11: it says so with every NIS, and takes no NIT with that game.
  local function age(c)
    local send = c.T.send
    c.T.send = function(key, text, ...) return send(key, text:find("|NIS|", 1, true) and text:gsub("|%d+$", "|11") or text, ...) end
  end
  age(cs[2])
  cs[2].T:Wish("shove") -- says something
  w.run(3)
  H.eq({ host:Lacking("hooligans") }, { { NAMES[2] }, {} })
  H.eq({ host:Lacking("shove") }, { {}, {} })
  H.eq({ host:Pick("hooligans"), host:Table().key, cs[1].notes[#cs[1].notes] }, { false, "boom", "Bob Stone has an older Arcade, without Hogger's Hooligans." })
  H.eq((cs[3].T:Lacking("hooligans")), { NAMES[2] }) -- the others know it too: one of them may be the next host
  cs[2].T:Leave()
  w.run(3)
  H.eq({ host:Pick("hooligans;l12"), host:Table().key }, { true, "hooligans" })
  w.run(3)
  cs[2].T:Await(host:Table().id, NAMES[1])
  w.run(4)
  H.eq({ Tables.SeatOf(host:Table(), NAMES[2]) ~= nil, host:Table().key, cs[1].notes[#cs[1].notes] }, { true, nil, "Bob Stone has an older Arcade, without Hogger's Hooligans." })
  -- Somebody nobody has heard yet.
  host.s.levels[NAMES[3]:lower()] = nil
  host.s.levels[NAMES[2]:lower()] = 12
  H.eq({ host:Lacking("hooligans") }, { {}, { NAMES[3] } })
  H.eq(host:Pick("hooligans"), false)
end)

H.test("Gadget Gauntlet needs 0.17: an Arcade of upstream's 0.16 keeps it out of the night, else it goes out with its level", function()
  local w, cs = night(3, nil, "boom")
  local host, sent = cs[1].T, {}
  local say, answer = host.send, cs[2].T.send
  host.send = function(key, text, ...)
    if text:find("|NIT|", 1, true) then sent[#sent + 1] = text end
    return say(key, text, ...)
  end
  cs[2].T.send = function(key, text, ...) return answer(key, text:find("|NIS|", 1, true) and text:gsub("|%d+$", "|15") or text, ...) end
  cs[2].T:Wish("shove") -- says something
  w.run(3)
  H.eq({ host:Lacking("gauntlet") }, { { NAMES[2] }, {} })
  H.eq({ host:Lacking("murlocs") }, { {}, {} })
  H.eq({ host:Pick("gauntlet;w4"), host:Table().key, cs[1].notes[#cs[1].notes] }, { false, "boom", "Bob Stone has an older Arcade, without Gadget Gauntlet." })
  cs[2].T:Leave()
  w.run(3)
  H.eq(host:Pick("gauntlet;w4"), true)
  w.run(4)
  H.ok(sent[#sent]:find("|gauntlet;w4;v17|", 1, true), sent[#sent])
  local T = cs[3].T:Table()
  H.eq({ T.key, T.set.speed, T.stale, nums(cs[3]) }, { "gauntlet", 4, nil, "in in" })
end)

H.test("Crazy Murlocs of a host with an older Arcade: I sit out, and play the next game", function()
  local w, cs = night(3, nil, "boom")
  local host, guest = cs[1].T, cs[3].T
  local send, bare = host.send, true
  host.send = function(key, text, ...) return send(key, bare and text:find("|NIT|", 1, true) and text:gsub(";v15", "") or text, ...) end
  host:AddDummy()
  H.eq(host:Pick("murlocs;p100"), true)
  w.run(4)
  local T = guest:Table()
  H.eq({ T.game, T.stale, nums(cs[1]), nums(cs[3]) }, { "murlocs;p100", true, "in x x in", "in x x in" })
  H.eq({ #cs[3].notes, cs[3].notes[1] }, { 1, "Omny Bonk has an older Arcade: you sit out while Crazy Murlocs is on." })
  H.eq(host:Start(), true)
  w.run(20)
  H.eq({ guest:Table().state, guest:Match(), #host:Match().names, guest:Playing(), cs[3].T.s.at == host.s.at }, { "run", nil, 2, false, true })
  host:Quit()
  w.run(5)
  H.eq({ host:Table().state, host:Pick("boom") }, { "open", true })
  w.run(4)
  H.eq({ guest:Table().stale, nums(cs[1]), #cs[3].notes }, { nil, "in in in in", 1 })
  -- With an Arcade like mine the game goes out with its level, and nobody sits out.
  bare = false
  host:Pick("murlocs")
  w.run(4)
  H.eq({ guest:Table().game, guest:Table().stale, nums(cs[3]) }, { "murlocs", nil, "in in in in" })
end)

H.test("the game of a host with an older Arcade does not outlast them: the next host asks everybody's Arcade first", function()
  local w, cs = night(3, nil, "murlocs")
  local host, heir = cs[1].T, cs[2].T
  local send = cs[3].T.send
  cs[3].T.send = function(key, text, ...) return send(key, text:find("|NIS|", 1, true) and text:gsub("|%d+$", "|13") or text, ...) end
  cs[3].T:Wish("shove")
  w.run(3)
  -- Such a host has picked it and starts it, whoever is there; this one does not.
  H.eq({ host:Table().game, host:Start(), cs[1].notes[#cs[1].notes] }, { "murlocs", false, "Marigold Quickfoot has an older Arcade, without Crazy Murlocs." })
  host.s.levels[NAMES[3]:lower()] = nil
  H.eq({ host:Start(), cs[1].notes[#cs[1].notes] }, { false, "No answer from Marigold Quickfoot yet. Try again in a moment." })
  host:MakeHost(NAMES[2])
  w.run(4)
  H.eq({ heir:Table().mine, heir:Table().game, cs[2].notes[#cs[2].notes] }, { true, nil, "Marigold Quickfoot has an older Arcade, without Crazy Murlocs." })
  H.eq({ cs[3].T:Table().host, cs[3].T:Table().game }, { NAMES[2] })
end)

H.test("Drag only: in a night with an older Arcade clicks stay on, and it says so", function()
  local Setup = ns.Setup
  H.eq({ Tables.Needs("race"), Tables.Needs("race;m1"), Tables.Needs("group;d3;m1"), Tables.Needs("hooligans"), Tables.Needs("demon"), Tables.Needs("gauntlet"), Tables.Needs("gauntlet;w4"), Tables.LEVEL }, { 0, 13, 13, 12, 0, 17, 17, 17 })
  local w, cs = night(3, nil, "boom")
  local host = cs[1].T
  H.eq({ host:Pick("group;m1"), host:Table().game }, { true, "group;m1" })
  w.run(3)
  H.eq({ cs[2].T:Table().game, cs[2].T:Table().set.move }, { "group;m1", 1 })
  cs[2].T:Leave()
  w.run(3)
  local send = cs[2].T.send
  cs[2].T.send = function(key, text, ...) return send(key, text:find("|NIS|", 1, true) and text:gsub("|%d+$", "|12") or text, ...) end
  OmnyArcadeDB = { setups = { group = { move = 1 } } }
  cs[2].T:Await(host:Table().id, NAMES[1])
  w.run(4)
  local told = "Bob Stone has an older Arcade, without \"Drag only\": clicks move cards too."
  H.eq({ Tables.SeatOf(host:Table(), NAMES[2]) ~= nil, host:Table().game, cs[1].notes[#cs[1].notes], Setup.Next("group") }, { true, "group", told, "group" })
  H.eq({ host:Pick("group;d3;m1"), host:Table().game, cs[1].notes[#cs[1].notes], Setup.Next("group") }, { true, "group;d3", told, "group" })
  w.run(3)
  H.eq(cs[2].T:Table().game, "group;d3")
  OmnyArcadeDB = nil
end)

-- Plays the matches of a round in pairs: the first of every pair wins after secs seconds.
local function fight(w, secs)
  return function(c)
    local d = c.duel
    if not d then return end
    c.until_ = c.until_ or w.t + secs
    if w.t >= c.until_ then
      c.duel, c.until_ = nil, nil
      Duels.Acted(c.T)
      Duels.Turn(c.T, 1, "5", "-", { wins = { 1, 0 } })
      Duels.Ended(c.T, d.side == 1 and "win" or "loss")
    end
  end
end

H.test("a round in pairs: everybody knows how each match ended, the winners get a crown, one has a break", function()
  Tables.CALL = CALL
  for _, loss in ipairs({ 0, 0.3 }) do
    local w, cs = night(5, { loss = loss, seed = 12 }, "tictactoe;w3")
    w.drive = fight(w, 25)
    cs[1].T:Start()
    w.run(10)
    local m = cs[1].T:Match()
    H.eq({ m.pairs, cs[5].T:Playing(), cs[1].T:Playing(), cs[2].duel.id, cs[2].duel.opponent, cs[2].duel.side }, { "23.45", true, false, "n" .. m.id .. ".1", NAMES[3], 1 })
    w.run(75)
    for _, c in ipairs(cs) do
      H.eq({ c.T:Match().over, table.concat(c.T:Match().res), c.T:Match().info[2], c.T:Table().round - c.T:Table().epoch, c.T:Table().state }, { true, "11", { 1, 1, 0 }, 1, "open" })
      H.eq(c.T.s.tally, { [NAMES[2]] = 1, [NAMES[4]] = 1 })
    end
  end
end)

H.test("three players: the winner stays, and every match waits for the host", function()
  Tables.CALL = CALL
  local w, cs = night(3, nil, "boom")
  w.drive = function(c)
    local d = c.duel
    if d and w.t > (c.doneAt or 0) + 30 then
      c.duel, c.doneAt = nil, w.t
      Duels.Turn(c.T, 1, "a", "b")
      Duels.Ended(c.T, c.name == NAMES[1] and "win" or d.opponent == NAMES[1] and "loss" or d.side == 1 and "win" or "loss")
    end
  end
  cs[1].T:Start()
  w.run(8)
  H.eq(cs[3].T:Match().pairs, "12")
  while not cs[3].T:Match().over do w.step(0.1) end
  w.run(2)
  H.eq({ cs[3].T:Table().state, cs[3].T:Table().round, cs[3].T:Out() }, { "open", 2, nil })
  w.run(20)
  H.eq(cs[3].T:Table().round, 2)
  cs[1].T:Start()
  w.run(8)
  H.eq(cs[3].T:Match().pairs, "13")
  while not cs[1].T:Match().over do w.step(0.1) end
  w.run(20)
  for _, c in ipairs(cs) do H.eq(c.T.s.rounds, { { round = 2, key = "boom", winners = { NAMES[1] } }, { round = 1, key = "boom", winners = { NAMES[1] } } }) end
  H.eq({ cs[2].T:Table().state, cs[2].T:Table().round }, { "open", 3 })
end)

local MANY = { NAMES[1], NAMES[2], NAMES[3], NAMES[4], NAMES[5], "Cid Moss", "Tessa Brightwell", "Gorm Ashfell", "Rixa Coil", "Wilhelmina Copperkettle" }

H.test("ten in a night: five play Racing Demon, the others look on and are first next time", function()
  Tables.CALL = CALL
  for _, loss in ipairs({ 0, 0.2 }) do
    local w, cs = world({ loss = loss, seed = 5 }), {}
    for i, name in ipairs(MANY) do cs[i] = w.add(name) end
    cs[1].T:Open("tictactoe")
    w.run(2)
    for i = 2, #MANY do
      cs[i].T:Sit(cs[1].T:Table().id)
      w.run(1)
    end
    w.run(10)
    for _, c in ipairs(cs) do H.eq({ #c.T:Table().seats, Tables.Ready(c.T:Table()) }, { 10, 10 }) end
    cs[1].T:Pick("demon")
    local played = {}
    for round = 1, 3 do
      w.run(8)
      cs[1].T:Start()
      w.run(16)
      local m = cs[1].T:Match()
      H.eq({ #m.names, m.round, m.key }, { 5, round, "demon" })
      for _, name in ipairs(m.names) do played[name] = (played[name] or 0) + 1 end
      for i, c in ipairs(cs) do
        H.eq({ c.T:Match().names, c.T:Match().seed, c.T:Playing() }, { m.names, m.seed, Tables.SeatOf({ seats = { { name = m.names[1] }, { name = m.names[2] }, { name = m.names[3] }, { name = m.names[4] }, { name = m.names[5] } } }, MANY[i]) ~= nil })
      end
      for _, c in ipairs(cs) do c.T:Finished() end
    end
    for _, name in ipairs(MANY) do H.ok(played[name] == 1 or played[name] == 2, name .. " " .. tostring(played[name])) end
    cs[1].T:Pick("murlocs;p200;h5;x215") -- all ten
    w.run(8)
    cs[1].T:Start()
    w.run(16)
    for _, c in ipairs(cs) do
      local m = c.T:Match()
      H.eq({ #m.names, m.key, c.T:Playing(), #m.st.order, m.st.order }, { 10, "murlocs", true, 10, cs[1].T:Match().st.order })
    end
    H.ok(w.longest <= 255, w.longest)
  end
end)

H.test("a dummy makes room: at the table when all seats are taken, and in the round", function()
  Tables.CALL = CALL
  local w, cs = night(2, nil, "murlocs")
  local a = cs[1].T
  for _ = 1, 8 do H.ok(a:AddDummy()) end
  H.eq({ a:AddDummy(), #a:Table().seats }, { false, 10 })
  local late = w.add(NAMES[3])
  w.run(11)
  H.ok(late.T:Sit(a:Table().id))
  w.run(3)
  H.eq({ #a:Table().seats, Tables.SeatOf(a:Table(), NAMES[3]), Tables.SeatOf(a:Table(), "<Dummy 8>") }, { 10, 10, nil })
  H.ok(a:Pick("demon"))
  w.run(1)
  a:Start()
  w.run(8)
  H.eq(late.T:Match().names, { NAMES[1], NAMES[2], "<Dummy 1>", "<Dummy 2>", NAMES[3] })
end)

H.test("a called round keeps its game, its options and its players; who comes then plays the next one", function()
  Tables.CALL = CALL
  local w, cs = night(2, nil, "murlocs")
  local late, T = w.add(NAMES[3]), cs[1].T:Table()
  cs[1].T:Start()
  w.run(0.5)
  H.eq({ cs[1].T:Pick("demon"), cs[1].T:AddDummy() }, { false, false })
  cs[1].T:Remove(NAMES[2])
  w.run(1)
  late.T:Sit(T.id)
  w.run(8)
  H.eq({ cs[1].T:Match().key, cs[1].T:Match().names, late.T:Match().me }, { "murlocs", { NAMES[1], NAMES[2] }, nil })
  H.eq({ #cs[1].T:Table().seats, late.T:Table().id }, { 3, T.id })
end)

H.test("the host ends the night for everybody, or leaves it to the next one", function()
  local w, cs = night(3, nil, "murlocs")
  H.eq({ cs[1].T:Heir(), cs[2].T:Heir() }, { NAMES[2], nil })
  cs[2].T:End() -- not theirs
  w.run(2)
  H.ok(cs[1].T:Table())
  cs[1].T:End()
  w.run(5)
  for _, c in ipairs(cs) do H.eq({ c.T:Table(), #c.T:List() }, { nil, 0 }) end
end)

H.test("who has a break is not away; who did nothing in a match is", function()
  Tables.CALL = CALL
  local w, cs = night(3, nil, "boom")
  w.drive = function(c)
    local d = c.duel
    if not d then return end
    c.at = c.at or w.t + 30
    if c.name == NAMES[2] then Duels.Acted(c.T) end
    if w.t >= c.at then
      c.duel, c.at = nil, nil
      Duels.Ended(c.T, d.side == 1 and "loss" or "win")
    end
  end
  cs[1].T:Start()
  w.run(8)
  while not cs[1].T:Match().over or not cs[3].T:Match().over do w.step(0.1) end
  H.eq({ cs[1].T:Out(), cs[2].T:Out(), cs[3].T:Out() }, { "idle", nil, nil })
end)

H.test("a client that hung for a while thinks nobody else silent", function()
  Tables.CALL = CALL
  local w, cs = night(5, nil, "shove")
  w.drive = fight(w, 90)
  cs[1].T:Start()
  w.run(8)
  local epoch = cs[1].T:Table().epoch
  cs[5].online = false -- what is sent meanwhile is lost
  w.run(33)
  cs[5].online = true
  w.run(20)
  H.eq({ cs[2].T:Match().res[1], cs[5].T:Match().res[1], cs[1].T:Table().epoch, cs[5].T:Table().host }, { "-", "-", epoch, NAMES[1] })
end)

H.test("how a match ended only its players say", function()
  Tables.CALL = CALL
  local w, cs = night(4, nil, "tictactoe")
  cs[1].T:Start()
  w.run(8)
  local m = cs[1].T:Match()
  local mine, stranger = Duels.List(m)[m.pair], nil
  for i in ipairs(m.names) do if i ~= mine[1] and i ~= mine[2] then stranger = i end end
  local other = 3 - m.pair
  local own = m.pair == 1 and "1-" or "-1"
  cs[1].T:Receive(m.names[stranger], "RES", { m.id, own, tostring(other), "0", "0", "0" })
  H.eq(table.concat(m.res), "--")
  cs[1].T:Receive(m.names[stranger], "RES", { m.id, other == 1 and "2-" or "-2", tostring(other), "0", "0", "0" })
  H.eq(m.res[other], "2")
end)

H.test("a player is gone in the middle of a match: the round still ends", function()
  Tables.CALL = CALL
  local w, cs = night(4, nil, "shove")
  for i = 1, 4 do cs[i].T.notify = (function(old, c) return function(kind, data)
    if kind == "alone" then c.duel = nil Duels.Ended(c.T, "off") end
    old(kind, data)
  end end)(cs[i].T.notify, cs[i]) end
  w.drive = function(c) if c.T:Match() and (c.T:Match().pair == 2) then fight(w, 20)(c) end end
  cs[1].T:Start()
  w.run(8)
  cs[2].online = false
  w.run(70)
  H.eq({ table.concat(cs[1].T:Match().res), cs[1].T:Match().over, cs[4].T:Match().over, cs[3].T:Table().round }, { "x1", true, true, 2 })
end)

H.test("watching a match of others: the same turns, also for whoever comes late", function()
  Tables.CALL = CALL
  local w, cs = night(3, { loss = 0.25, seed = 6 }, "tictactoe;w2")
  cs[1].T:Start()
  w.run(8)
  local game = ns.Games.Get("tictactoe;w2")
  local st, picks = game.Start("77", "12"), {}
  local function both(turn, a, b, state) for i = 1, 2 do Duels.Turn(cs[i].T, turn, a, b, state) end end
  both(0, "77", "12")
  while not st.winner do
    local turn, two = st.round, { game.Auto(st, 1), game.Auto(st, 2) }
    st = game.Resolve(st, two)
    both(turn, two[1], two[2], st)
    picks[turn] = two
    w.run(1)
  end
  H.ok(cs[3].T:Match().pair == nil and Duels.Watch(cs[3].T, 1))
  H.eq({ Duels.Watch(cs[1].T, 1), Duels.Watch(cs[3].T, 2) }, { false, false })
  local m = cs[3].T:Match()
  local watch = ns.Watch.New({ id = "x", game = m.game, names = { "A", "B" }, film = m.film[1], now = cs[3].T.now })
  for _ = 1, 1500 do w.step(0.1) watch:Tick() end
  H.eq({ watch.phase, game.Serialize(watch.duel), watch.duel.winner }, { "over", game.Serialize(st), st.winner })
end)

Tables.CALL = 0
H.test("strange words about the middle change nothing", function()
  local w = world()
  local a, b = w.add(NAMES[1]), w.add(NAMES[2])
  a.T:Open("demon"); w.run(1); b.T:Sit(a.T.s.at); w.run(1); a.T:Start(); w.run(4)
  local ma, mb = a.T:Match(), b.T:Match()
  local one, two = H.show(ma.mid), H.show(mb.mid)
  for _, f in ipairs({ { "9", "1", "1", "1", "hA", "-" }, { "2", "1", "14", "1", "hA", "-" }, { "2", "1", "13", "1", "xx", "-" }, { "2", "1", "13", "1", "hAhAhAhAhAhAhA", "-" }, { "1", "1", "3", "1", "hA", "-" } }) do
    a.T:Receive("Bob Stone", "PUT", { ma.id, unpack(f) })
  end
  for _, f in ipairs({ { "5", "9", "1", "00000000", "00000000", "0.0", "1.1", "0:,0:", "00", "-" }, { "5", "1", "1", "0000000", "00000000", "0.0", "1.1", "0:,0:", "00", "-" },
    { "5", "1", "1", "0000000x", "00000000", "0.0", "1.1", "0:,0:", "00", "-" }, { "5", "1", "1", "00000000", "00000000", "0.0", "1.1", "0:", "00", "-" },
    { "5", "1", "1", "00000000", "00000000", "0.0", "1.1", "0:,0:", "00", "e3" } }) do
    b.T:Receive("Omny Bonk", "MID", { mb.id, unpack(f) })
  end
  H.eq({ H.show(ma.mid), H.show(mb.mid) }, { one, two })
end)

H.test("two want the same card: the first one has it, the other gets it back", function()
  local w = world({ lat = 0.3 })
  local cs = {}
  for i = 1, 3 do cs[i] = w.add(NAMES[i]) end
  cs[1].T:Open("demon"); w.run(1)
  cs[2].T:Sit(cs[1].T.s.at); w.run(1); cs[3].T:Sit(cs[1].T.s.at); w.run(2)
  cs[1].T:Start(); w.run(5)
  for i = 2, 3 do -- both have the Ace of hearts on the waste; two piles of hearts are taken already
    local h = cs[i].T:Match().hands[i]
    h.waste[#h.waste + 1] = { s = 1, r = 1, up = true }
  end
  for _, c in ipairs(cs) do for i = 2, 3 do c.T:Match().mid.piles[i] = { r = 13, o = 1 } end end
  local wasteTwo, wasteThree = #cs[2].T:Match().hands[2].waste, #cs[3].T:Match().hands[3].waste
  H.ok(cs[2].T:Act("middle", "w"))
  w.run(0.2)
  H.ok(cs[3].T:Act("middle", "w"))
  H.eq({ #cs[3].T:Match().hands[3].waste, Middle.View(cs[3].T:Match(), 3)[1].pending }, { wasteThree - 1, true })
  w.run(2)
  H.eq({ #cs[2].T:Match().hands[2].waste, #cs[3].T:Match().hands[3].waste }, { wasteTwo - 1, wasteThree })
  H.eq({ cs[3].late, cs[2].late, cs[3].notes[1] }, { 1, 0, "Too late: Bob Stone was faster." })
  H.eq(cs[1].T:Match().mid.piles[1], { r = 1, o = 2 })
end)

H.test("Racing Demon: the stock, empty columns, what may go where", function()
  local h = Demon.Deal(5, 1, 13, 3)
  H.eq({ #h.demon, #h.cols, #h.stock, #h.waste }, { 13, 4, 35, 0 })
  H.ok(H.show(h) ~= H.show(Demon.Deal(5, 2, 13, 3)))
  local order = H.show(h.stock)
  h.useful = true
  for _ = 1, 12 do Demon.Draw(h) end
  H.eq({ #h.stock, #h.waste }, { 0, 35 })
  Demon.Draw(h)
  H.eq(H.show(h.stock), order)
  local first = h.stock[#h.stock]
  for _ = 1, 13 do Demon.Draw(h) end
  H.eq(h.stock[1], first) -- nothing played in a whole pass: it lies at the bottom
  local w = world()
  local a = w.add(NAMES[1])
  a.T:Open("demon"); a.T:AddDummy(); a.T:Start(); w.run(3.2)
  local m = a.T:Match()
  h = m.hands[1]
  h.cols = { { { s = 1, r = 5, up = true } }, { { s = 3, r = 6, up = true } }, { { s = 4, r = 9, up = true } }, { { s = 2, r = 11, up = true } } }
  h.demon = { { s = 1, r = 8, up = true }, { s = 1, r = 12, up = true } }
  H.eq({ a.T:Act("move", "t2", 1, 1), a.T:Act("middle", "t1"), a.T:Act("move", "d", 1, 1), a.T:Act("move", "t9", 1, 1) }, { false, false, false, false })
  H.ok(a.T:Act("move", "t1", 1, 2))
  H.eq({ #h.cols[2], #h.cols[1], h.cols[1][1].r, #h.demon }, { 2, 1, 12, 1 }) -- the empty column is filled from the demon
  H.ok(a.T:Act("auto", "d", 1))
  H.eq({ h.cols[3][2].r, #h.demon }, { 8, 0 })
end)

H.test("one player has solved it: the rest goes on for a minute, or not, as it was set", function()
  for call, secs in pairs({ [0] = 0, [60] = 60, [120] = 120 }) do
    local w = world()
    local cs = {}
    for i = 1, 3 do cs[i] = w.add(NAMES[i]) end
    cs[1].T:Open(ns.Setup.Text("group", { call = call })); w.run(1)
    cs[2].T:Sit(cs[1].T.s.at); cs[3].T:Sit(cs[1].T.s.at); w.run(2)
    cs[1].T:Start(); w.run(10)
    local won = { found = { {}, {}, {}, {} }, tab = { {}, {}, {}, {}, {}, {}, {} }, stock = {}, waste = {} }
    for s = 1, 4 do for r = 1, 13 do won.found[s][r] = { s = s, r = r, up = true } end end
    cs[2].T:Act("board", won)
    local from = w.t
    while not cs[3].T:Match().over and w.t < from + 200 do w.step(0.1) end
    H.ok(math.abs(w.t - from - secs) < 3, call .. ": " .. w.t - from)
    w.run(3)
    for _, c in ipairs(cs) do
      H.eq({ c.T:Standings()[1].name, c.T:Standings()[2].place, c.T:Standings()[3].place }, { "Bob Stone", 2, 2 })
      H.eq(c.T.s.tally["Bob Stone"], 1)
    end
  end
end)

H.test("nothing too old, too new or of another character comes back after a reload", function()
  local w = world()
  local a = w.add(NAMES[1])
  H.eq(a.T:Export(w.t), nil)
  a.T:Open("demon"); a.T:AddDummy(); a.T:Start(); w.run(10)
  local saved = copy(a.T:Export(w.t))
  local function try(change, at)
    local s = copy(saved)
    for k, v in pairs(change or {}) do s[k] = v end
    return w.add(NAMES[1]).T:Restore(s, at or w.t + 5)
  end
  H.eq({ try(), try(nil, w.t + 61), try({ me = "Bob Stone" }), try({ clock = w.t + 100 }), try({ v = 9 }), try({ s = 3 }) }, { true, false, false, false, false, false })
end)

H.test("a night of five long names fits into a message, and so do the fullest middles", function()
  local names = {}
  for i = 1, 5 do names[i] = string.rep("Ä", 11) .. ("abcde"):sub(i, i) .. " " .. string.rep("ö", 11) .. "x" end
  local w = world()
  local cs = {}
  for i = 1, 5 do cs[i] = w.add(names[i]) end
  cs[1].T:Open("demon;c10;d1;l600")
  w.run(1)
  for i = 2, 5 do cs[i].T:Sit(cs[1].T.s.at) end
  w.run(3)
  cs[1].T:Start()
  w.run(2)
  H.ok(w.longest <= 255, w.longest)
  H.ok(#cs[1].T:Match().names >= 3)
  local m = cs[1].T:Match()
  for i in ipairs(m.names) do m.mid.cnt[i], m.mid.ack[i] = 52, { k = 52, bits = "101010" } end
  m.mid.n = 9999
  m.midDirty = true
  w.run(1)
  H.ok(w.longest <= 255, w.longest)
end)

for _, how in ipairs({ { "nobody in a group", NOBODY }, { "two and three", { [NAMES[3]] = 2, [NAMES[4]] = 2, [NAMES[5]] = 2 } }, { "elsewhere, all in dungeons", NOBODY, true } }) do
  for _, game in ipairs({ "group", "demon" }) do
    if not (how[3] and game == "demon") then
      for _, trouble in ipairs({ "none", "hostgone", "reload" }) do
        H.test(string.format("%s, %s, %s: all agree", how[1], game, trouble), function()
          for n = 3, 5, 2 do
            local r = round(game, n, 0.03, 0.3, 40 + n, trouble ~= "none" and trouble or nil, how[2], how[3])
            print(string.format("       %d players: %.0f s, %.2f a second each, waited %.1f s, %d refused", n, r.secs, r.rate, r.w.waited, r.w.refused or 0))
          end
        end)
      end
    end
  end
end

local RUNS = tonumber(os.getenv("ARCADE_RUNS")) or 2
for _, game in ipairs({ "group", "demon" }) do
  for _, t in ipairs({ { 0, 0.15 }, { 0.1, 0.3 }, { 0.3, 0.7 }, { 0, 0.15, "gone" }, { 0.1, 0.3, "hostgone" }, { 0.1, 0.3, "reload" }, { 0.1, 0.3, "hostreload" },
    { 0.1, 0.3, "dummies" }, { 0.1, 0.3, "quit" }, { 0.1, 0.3, "leave" } }) do
    H.test(string.format("%s: whole rounds, %d %% lost, %.2f s%s: all agree", game, t[1] * 100, t[2], t[3] and ", " .. t[3] or ""), function()
      local secs, longest, rate, waited, late = 0, 0, 0, 0, 0
      for i = 1, RUNS do
        local n = (i + (t[3] and 0 or 1)) % 4 + 2
        local r = round(i % 3 == 0 and (game == "group" and "group;d3;c0;a1" or "demon;c7;d1") or game, n, t[1], t[2], 1000 + i * 77, t[3])
        secs, longest, rate, waited = secs + r.secs, math.max(longest, r.w.longest), math.max(rate, r.rate), math.max(waited, r.w.waited)
        for _, c in ipairs(r.cs) do late = late + c.late end
      end
      print(string.format("       %.0f s, longest message %d, at most %.2f a second each, waited %.1f s, %d too late", secs / RUNS, longest, rate, waited, late))
    end)
  end
end
