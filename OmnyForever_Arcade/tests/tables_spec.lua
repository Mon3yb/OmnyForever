local H = require("harness")
local ns = H.loadAll()
local Tables, Protocol, Solitaire, Demon, Middle, GroupRace, Dummies = ns.Tables, ns.Protocol, ns.Solitaire, ns.Demon, ns.Middle, ns.GroupRace, ns.Dummies

print("Tables in the group (up to five clients on a fake channel)")

local NAMES = { "Omny Bonk", "Bob Stone", "Marigold Quickfoot", "Un Ravell", "Thunderhoof Longstrider" }

-- A group channel with latency, lost messages and a throttle (ten at once, then one a second): opts
-- { loss, lat, seed }. w.add(name) -> a client { T = Tables, online, tokens, ... }.
local function world(opts)
  opts = opts or {}
  local w = { t = 1000, clients = {}, wire = {}, sent = 0, longest = 0, waited = 0, rnd = H.rng(opts.seed or 5) }
  local lat, loss = opts.lat or 0.15, opts.loss or 0
  function w.add(name)
    local c = { name = name, online = true, tokens = 10, out = {}, lastFrom = {}, notes = {}, events = {}, late = 0 }
    c.T = Tables.New({ me = name, now = function() return w.t end, random = w.rnd, room = function() return c.tokens end,
      say = function(key, text)
        for _, m in ipairs(c.out) do if m.key == key then m.text = text return end end
        c.out[#c.out + 1] = { key = key, text = text, at = w.t }
      end,
      notify = function(kind, data)
        c.events[kind] = (c.events[kind] or 0) + 1
        if kind == "note" then c.notes[#c.notes + 1] = data.text elseif kind == "late" then c.late = c.late + 1 end
      end })
    w.clients[#w.clients + 1] = c
    return c
  end
  local function pump(c)
    while c.out[1] and c.tokens >= 1 do
      local m = table.remove(c.out, 1)
      c.tokens = c.tokens - 1
      w.sent, w.longest, w.waited = w.sent + 1, math.max(w.longest, #m.text), math.max(w.waited, w.t - m.at)
      for _, o in ipairs(w.clients) do
        if o ~= c and o.online and w.rnd() >= loss then
          local at = math.max(o.lastFrom[c.name] or 0, w.t + lat * (0.6 + w.rnd() * 0.8))
          o.lastFrom[c.name] = at
          w.wire[#w.wire + 1] = { at = at, to = o, from = c.name, text = m.text }
        end
      end
    end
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
        m.to.T:Receive(m.from, msg.type, msg.fields)
      end
    end
    w.wire = rest
    for _, c in ipairs(w.clients) do
      c.tokens = math.min(10, c.tokens + dt)
      if c.online then
        c.T:Tick()
        for _ = 1, 3 do Dummies.Think(c.T) end
        if w.drive then w.drive(c) end
        pump(c)
      end
    end
  end
  function w.run(seconds) local stop = w.t + seconds while w.t < stop do w.step(0.1) end end
  -- As over a reload: the state goes through plain data, the client is gone for a while.
  function w.reload(c, away)
    local saved = c.T:Export(w.t)
    c.online, c.back, c.saved = false, w.t + away, saved
    c.out = {}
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
  end
end

-- One whole round of n players; trouble: what happens to somebody after 40 seconds.
local function round(game, n, loss, lat, seed, trouble)
  local w = world({ loss = loss, lat = lat, seed = seed })
  local cs = {}
  for i = 1, n do cs[i] = w.add(NAMES[i]) end
  H.ok(cs[1].T:Open(game))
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
        local list = c.T:List()
        if list[1] and list[1].state == "open" then c.T:Sit(list[1].id) end
      elseif c == cs[1] and Tables.Ready(T) == want then c.T:Start() end
    end
    playOwn(w, c)
  end
  while w.t < 2600 do
    w.step(0.1)
    for _, c in ipairs(cs) do
      if c.back and w.t >= c.back then
        c.back, c.online = nil, true
        c.T = Tables.New({ me = c.T.me, now = c.T.now, random = c.T.random, room = c.T.room, say = c.T.send, notify = c.T.notify })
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

H.test("sitting down, a full table, leaving, closing", function()
  local w = world()
  local cs = {}
  for i = 1, 5 do cs[i] = w.add(NAMES[i]) end
  local extra = w.add("Zed Late")
  H.ok(cs[1].T:Open("demon;c7"))
  H.eq({ cs[1].T:Open("group"), cs[1].T:Open("shove") }, { false, false })
  w.run(1)
  local id = cs[1].T.s.at
  H.eq({ cs[2].events.opened, #cs[2].T:List(), cs[2].T:List()[1].set.cards }, { 1, 1, 7 })
  for i = 2, 5 do H.ok(cs[i].T:Sit(id)) end
  w.run(2)
  H.eq({ Tables.Ready(cs[1].T:Table()), #cs[5].T:Table().seats, cs[2].events.opened }, { 5, 5, 1 })
  H.eq({ extra.T:Sit(id) }, { false, "full" })
  H.eq({ cs[2].T:Start(), cs[2].T:AddDummy() }, { false, false })
  cs[3].T:Leave()
  w.run(1)
  H.eq({ #cs[1].T:Table().seats, cs[3].T:Table() == nil }, { 4, true })
  H.ok(extra.T:Sit(id))
  w.run(1)
  cs[1].T:Remove("Zed Late")
  w.run(1)
  H.eq({ extra.T:Table() == nil, extra.notes[1] }, { true, "You no longer have a seat at that table." })
  cs[1].T:Leave()
  w.run(5)
  H.eq({ #cs[2].T:List(), #cs[1].T:List(), cs[2].T:Table() == nil, cs[2].notes[1] }, { 0, 0, true, "Omny Bonk closed the table." })
end)

H.test("other options at an open table: everybody has to agree again", function()
  local w = world()
  local a, b = w.add(NAMES[1]), w.add(NAMES[2])
  a.T:Open("group")
  w.run(1)
  b.T:Sit(a.T.s.at)
  w.run(1)
  H.eq(Tables.Ready(a.T:Table()), 2)
  H.ok(a.T:Change("demon;d1"))
  w.run(1)
  H.eq({ Tables.Ready(a.T:Table()), b.T:Table().key, b.T:Table().round, a.T:Start() }, { 1, "demon", 2, false })
  b.T:Sit(b.T.s.at)
  w.run(1)
  H.ok(a.T:Start())
  w.run(1)
  H.eq({ b.T:Match().key, b.T:Match().set.draw, b.T:Match().seed == a.T:Match().seed }, { "demon", 1, true })
end)

H.test("alone with dummies; the next round at the same table", function()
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
  H.eq({ a.T:Table().state, a.T:Table().round, Tables.Ready(a.T:Table()) }, { "open", 2, 3 })
  local wins = 0
  for _, n in pairs(a.T.s.tally) do wins = wins + n end
  H.ok(wins >= 1)
  H.ok(a.T:Start())
  H.ok(a.T:Match().id ~= first and not a.T:Match().over)
end)

H.test("a deal changed after the start is refused; a table of the same number and strange messages change nothing", function()
  local w = world()
  local b = w.add(NAMES[2])
  local hash = ns.Hash.Of("12345678")
  local function tbl(from, state, secret, seats, game) b.T:Receive(from, "TBL", { "1234", "1", game or "group", state, hash, secret, seats }) end
  tbl("Omny Bonk", "o", "-", "Omny Bonk~1", "group;z9")
  tbl("Omny Bonk", "o", "-", "Omny Bonk")
  tbl("Omny Bonk", "o", "-", "Un Ravell~1") -- without its host
  tbl("Omny Bonk", "o", "-", "A~1,B~1,C~1,D~1,E~1,F~1")
  H.eq(#b.T:List(), 0)
  tbl("Omny Bonk", "o", "-", "Omny Bonk~1")
  tbl("Un Ravell", "g", "-", "Un Ravell~1")
  H.eq(#b.T:List(), 1)
  b.T:Sit("1234")
  tbl("Omny Bonk", "r", "87654321", "Omny Bonk~1,Bob Stone~2")
  H.eq({ b.T:Match(), b.T.note.bad }, { nil, true })
  tbl("Omny Bonk", "o", "-", "Omny Bonk~1")
  b.T:Sit("1234")
  tbl("Omny Bonk", "r", "12345678", "Omny Bonk~1,Bob Stone~2")
  local m = b.T:Match()
  H.eq({ m.me, m.host0, m.seed }, { 2, 1, 12345681 })
  local before = H.show(m.known)
  for _, bad in ipairs({ { "9", "1", "1", "-", "0", "00" }, { "1", "53", "1", "-", "0", "00" }, { "1", "52", "0", "-", "0", "00" }, { "2", "5", "5", "s", "0", "00" }, { "x", "", "", "", "", "" } }) do
    b.T:Receive("Omny Bonk", "TRN", { m.id, unpack(bad) })
  end
  b.T:Receive("Un Ravell", "TRN", { m.id, "1", "5", "5", "-", "0", "00" })
  H.eq(H.show(m.known), before)
  for _, t in ipairs({ "MID", "PUT" }) do b.T:Receive("Omny Bonk", t, { m.id, "1", "1", "1", "1", "1", "1", "1", "1", "1", "1" }) end
end)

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
  cs[2].T:Sit(cs[1].T.s.at); cs[3].T:Sit(cs[1].T.s.at); w.run(2)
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

H.test("a table of five long names fits into a message, and so do the fullest middles", function()
  local names = {}
  for i = 1, 5 do names[i] = string.rep("Ä", 11) .. i .. " " .. string.rep("ö", 11) .. i end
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
