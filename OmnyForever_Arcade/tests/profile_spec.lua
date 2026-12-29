local H = require("harness")
local ns = H.loadAll()
local Profile, Level, Stats, Others, Protocol, Murloc = ns.Profile, ns.Level, ns.Stats, ns.Others, ns.Protocol, ns.Murloc
local ANN = Murloc.Text(Murloc.For("Ann")) -- the murloc Ann has until she dresses it

print("Profiles")

-- A few clients that whisper each other's PRO, ASK and STA; w.t: the time.
local function world(names)
  local w = { t = 1000, log = {}, there = {}, playing = {} }
  for name, class in pairs(names) do
    local c = { name = name, class = class, db = {}, share = true }
    w[name] = c
    w.there[name] = true
    c.stats = Stats.Open(c.db)
    local function send(target, key, make)
      local text = type(make) == "function" and make() or make
      if text then w.log[#w.log + 1] = { from = name, to = target, text = text } end
    end
    c.others = Others.New({ db = c.db, now = function() return w.t end, time = function() return w.t + 1700000000 end, today = function() return 20 end,
      mine = function() return Others.Mine(c.stats, class, c.p and c.p:Text()) end, share = function() return c.share end, send = send })
    c.p = Profile.New({ db = c.db, me = name, class = class, scores = function() return Others.Mine(c.stats, class) end, others = c.others,
      now = function() return w.t end, time = function() return w.t + 1700000000 end, share = function() return c.share end,
      playing = function() return w.playing[name] == true end, here = function(n) return w.there[n] == true end, send = send })
  end
  function w.deliver()
    local log = w.log
    w.log = {}
    for _, m in ipairs(log) do
      local msg = Protocol.Decode(m.text)
      assert(#m.text < 255)
      if msg.type == "PRO" then w[m.to].p:Hear(m.from, msg.fields)
      else w[m.to].others:Receive(m.from, msg.type, msg.fields) end
    end
    return #log
  end
  return w
end
local function win(c, game, n) for _ = 1, n or 1 do c.stats:Record({ result = "win", game = game, opponent = "X", rounds = 5, time = 1 }) end end

H.test("icons and titles: unique keys, a name that travels, every feat has both", function()
  local seen, count = {}, {}
  for _, i in ipairs(Profile.ICONS) do
    H.ok(not seen[i.key] and i.key:match("^%a_%w+$") and #i.key <= 14, i.key)
    H.ok(i.art or i.class or i.file, i.key)
    seen[i.key], count[i.group] = true, (count[i.group] or 0) + 1
  end
  H.eq(count, { arcade = 14, class = 9, client = 28, feat = #Level.FEATS })
  for _, t in ipairs(Profile.TITLES) do H.ok(not seen["t" .. t.key] and t.key:match("^[%w_]+$")) seen["t" .. t.key] = true end
  for _, feat in ipairs(Level.FEATS) do H.ok(Profile.ICONS["f_" .. feat.key] and Profile.TITLES["f_" .. feat.key]) end
end)

H.test("at first: the murloc of the name, no title, the best frame, the level shown", function()
  local w = world({ Ann = "MAGE" })
  local own = w.Ann.p:Own()
  H.eq({ own.icon, own.title, own.frame, own.level, own.me }, { "m-" .. ANN, nil, 0, 1, true })
  win(w.Ann, "race", 11) -- 396 XP
  w.Ann.p:Update()
  H.eq({ w.Ann.p:Own().frame, w.Ann.p:Own().level, w.Ann.p:Text() }, { 1, 5, "m-" .. ANN .. ".-.1" })
end)

H.test("only what is open can be chosen; what is saved broken is put right", function()
  local w = world({ Ann = "MAGE" })
  local p = w.Ann.p
  H.eq({ p:Set("icon", "a_boom"), p:Set("icon", "f_king"), p:Set("icon", "Interface\\Icons\\x"), p:Set("title", "luck"), p:Set("title", "f_king"), p:Set("frame", 1), p:Set("frame", 0) },
    { true, false, false, true, false, false, true })
  p:Set("hideLevel", true)
  H.eq({ p:Own().icon, p:Own().title, p:Own().level, p:Text() }, { "a_boom", "luck", nil, "a_boom.luck.0.h" })
  p:Set("icon", nil)
  H.eq(p:Own().icon, "m-" .. ANN)
  for _ = 1, 10 do w.Ann.stats:RecordTable("murlocs", "win") end
  p:Update()
  H.ok(p:Set("icon", "f_king") and p:Set("title", "f_king"))
  w.Ann.db.profile = { icon = 5, title = {}, frame = "x", hideLevel = 1, feats = 7 }
  w.Ann.db.faces = { a = 1, b = { name = "B", at = 1, pro = "?" }, c = { name = "C", at = 2, pro = "a_boom.-.0", level = 3 } }
  local q = Profile.New({ db = w.Ann.db, me = "Ann", class = "MAGE", scores = p.scores, others = p.others })
  H.eq({ q:Text(), q.db.faces.a, q.db.faces.b, q.db.faces.c.level }, { "m-" .. ANN .. ".-.0", nil, nil, 3 })
end)

H.test("the murloc: dressed in what is open, shown instead of an icon again, broken ones put right", function()
  local w = world({ Ann = "MAGE" })
  local p = w.Ann.p
  p:Set("icon", "a_boom")
  H.eq(p:Text(), "a_boom.-.0") -- nobody has to be told what the name says
  local before = p:Look()
  H.ok(p:Wear({ color = "red", hat = "crown", eyes = "scar", chin = "gum", coat = "fur", extra = "ale" }))
  local look = { color = "red", hat = before.hat, eyes = "scar", chin = before.chin, coat = "fur", extra = "ale" }
  H.eq(p:Look(), look)
  H.eq({ p:Text(), p:Own().look }, { "m-" .. Murloc.Text(look) .. ".-.0", Murloc.Text(look) })
  H.eq(p:Wear(look), false)
  p:Set("icon", "a_boom")
  H.eq({ p:Text(), p:Own().icon }, { "a_boom-" .. Murloc.Text(look) .. ".-.0", "a_boom" })
  H.ok(p:Wear(look)) -- the same, but it is my icon again
  H.eq(p:Own().icon, "m-" .. Murloc.Text(look))
  local n = 0
  for i = 1, 60 do
    local any = p:Surprise(H.rng(i * 7919))
    for _, slot in ipairs(Murloc.SLOTS) do H.ok(p:HasPart(slot.id, any[slot.id]), any[slot.id]) end
    if not Murloc.Same(any, look) then n = n + 1 end
  end
  H.ok(n > 50)
  w.Ann.db.profile.look = Murloc.Text({ color = "blue", hat = "crown", eyes = "scar", chin = "none", coat = "fur", extra = "ale" })
  local q = Profile.New({ db = w.Ann.db, me = "Ann", class = "MAGE", scores = p.scores, others = p.others })
  H.eq({ q:Look().hat, q:Look().color, q:Look().eyes }, { "none", "blue", "scar" }) -- a crown nobody has earned
  w.Ann.db.profile.look = "?"
  q = Profile.New({ db = w.Ann.db, me = "Ann", class = "MAGE", scores = p.scores, others = p.others })
  H.eq({ q:Look(), w.Ann.db.profile.look }, { Murloc.For("Ann") })
end)

H.test("the murloc of others: what they say, with or without another icon, else the one of the name", function()
  local w = world({ Ann = "MAGE" })
  local p = w.Ann.p
  H.eq(p:LookOf("Bob Stone"), Murloc.For("bob stone"))
  local text = Murloc.Text(Murloc.COSTUMES[3].look)
  p:Hear("Bob Stone", { "5", "m-" .. text, "luck", "1" })
  H.eq({ p:Of("Bob Stone").icon, p:LookOf("bob stone") }, { "m-" .. text, Murloc.COSTUMES[3].look })
  p:Hear("Bob Stone", { "5", "i_owl-" .. text, "luck", "1" })
  H.eq({ p:Of("Bob Stone").icon, p:LookOf("Bob Stone") }, { "i_owl", Murloc.COSTUMES[3].look })
  p:Hear("Bob Stone", { "5", "i_owl", "luck", "1" })
  H.eq({ p:Of("Bob Stone").icon, p:LookOf("Bob Stone") }, { "i_owl", Murloc.For("Bob Stone") })
  p:Hear("Bob Stone", { "5", "m-aZaaaa", "luck", "1" }) -- a later version has more hats
  H.eq(p:Of("Bob Stone").icon, "m-aaaaaa")
  H.eq(p:LookOf("ANN"), p:Look())
end)

H.test("a feat once earned stays, though its number may go", function()
  local w = world({ Ann = "MAGE" })
  w.Ann.db.profile.feats.par = true
  H.ok(w.Ann.p:Set("icon", "f_par"))
  w.Ann.p:Update()
  H.eq(w.Ann.p:Own().icon, "f_par")
end)

H.test("what others say is only ever a known key: anything else is left out or refused", function()
  local w = world({ Ann = "MAGE" })
  local p = w.Ann.p
  local function hear(...) return p:Hear("Bob Stone", { ... }) end
  H.eq({ hear("5", "a_boom", "luck", "1"), hear("5", "a_boom", "luck", "1"), hear("6", "a_boom", "luck", "1") }, { true, false, true })
  local bob = p:Of("bob stone", "ROGUE")
  H.eq({ bob.icon, bob.title, bob.frame, bob.level, bob.class }, { "a_boom", "luck", 1, 6, "ROGUE" })
  for _, bad in ipairs({ { "0", "a_boom", "luck", "1" }, { "1000", "a_boom", "luck", "1" }, { "5", "", "luck", "1" }, { "5", "a_boom", "|cff", "1" }, { "x", "a_boom", "luck", "1" },
    { "5", "Interface\\Icons\\X", "luck", "1" }, { "5", "a_boom", "luck", "-1" }, { "5", "a_boom", "luck", "1.h" }, { "5", "a_boom", "luck", "" }, { "", "a_boom", "luck", "1" } }) do
    H.eq({ hear(unpack(bad)) }, { false }, table.concat(bad, "/"))
  end
  hear("5", "z_later", "z_too", "77")
  bob = p:Of("Bob Stone", "ROGUE")
  H.eq({ bob.icon, bob.title, bob.frame, bob.level }, { nil, nil, 1, 5 }) -- the class; a frame no higher than the level opens
  hear("-", "a_boom", "-", "4")
  bob = p:Of("Bob Stone")
  H.eq({ bob.level, bob.frame, bob.guess }, { nil, 4, nil })
end)

H.test("no more than a hundred faces, the oldest goes", function()
  local w = world({ Ann = "MAGE" })
  for i = 1, 130 do
    w.t = w.t + 1
    w.Ann.p:Hear("Player" .. string.char(96 + i % 26 + 1) .. i, { "2", "a_boom", "-", "0" })
  end
  local n = 0
  for _ in pairs(w.Ann.db.faces) do n = n + 1 end
  H.eq({ n, w.Ann.p:Of("Playerf5").icon, w.Ann.p:Of("Playera130").icon }, { 100, nil, "a_boom" })
end)

H.test("the level of others is reckoned from their scores once those are here", function()
  local w = world({ Ann = "MAGE", Bob = "ROGUE" })
  win(w.Bob, "race", 11)
  w.Bob.p:Update()
  w.Ann.p:Hear("Bob", { "50", "a_boom", "-", "4" })
  H.eq({ w.Ann.p:Of("Bob").level, w.Ann.p:Of("Bob").frame }, { 50, 4 }) -- nothing else is known yet
  w.Bob.p:Set("icon", "i_owl")
  w.t = w.t + 5
  w.Ann.others:HeardVersion("Bob", tostring(w.Bob.others:Rev()))
  w.Ann.others:Ask()
  w.deliver() w.deliver()
  local bob = w.Ann.p:Of("Bob")
  H.eq({ bob.level, bob.frame, bob.icon, bob.guess, bob.class }, { 5, 1, "i_owl", nil, "ROGUE" })
  w.t = w.t + 700 -- much later they say something newer
  w.Ann.p:Hear("Bob", { "7", "a_boom", "-", "1" })
  H.eq({ w.Ann.p:Of("Bob").level, w.Ann.p:Of("Bob").icon }, { 7, "a_boom" })
end)

H.test("impossible numbers of others are capped", function()
  local scores = Others.Unpack({ "me:MAGE,shove:2.1.0.1.1..5.zzzzz,race:1.0.0.1.1.....,daily:1.9.9.0.5.zzzz" }, 1766000000)
  H.eq({ scores.games.shove.xp, scores.daily.all }, { 85, ns.Daily.Number(1766000000) })
  H.eq(Level.Total(scores), 85 + 36 + 5 * ns.Daily.Number(1766000000))
end)

H.test("mine goes to who is there, when no game runs, and not twice", function()
  local w = world({ Ann = "MAGE", Bob = "ROGUE" })
  local p = w.Ann.p
  w.there.Bob = false
  p:Owe("Bob") p:Owe("Ann")
  p:Tick()
  H.eq(#w.log, 0)
  w.there.Bob, w.playing.Ann = true, true
  p:Tick()
  H.eq(#w.log, 0)
  w.playing.Ann = false
  p:Tick()
  H.eq({ #w.log, w.log[1].text }, { 1, "2|PRO|1|m-" .. ANN .. "|-|0" })
  H.eq({ p:Told("Bob"), p:Told("Cid") }, { true, false })
  w.deliver()
  H.eq(w.Bob.p:Of("Ann").icon, "m-" .. ANN)
  p:Owe("Bob") p:Tick()
  H.eq(#w.log, 0) -- they have it
  p:Set("icon", "a_boom")
  H.eq(p:Told("Bob"), false)
  p:Owe("Bob") p:Tick()
  H.eq(w.deliver(), 1)
  w.t = w.t + 601
  p:Owe("Bob") p:Tick()
  H.eq(w.deliver(), 1)
  w.t = w.t + 601
  w.Ann.share = false
  H.eq(p:Told("Cid"), true) -- not to be told at all
  p:Owe("Bob") p:Tick()
  H.eq({ #w.log, next(p.owed) }, { 0 })
  w.Ann.share, w.there.Bob = true, false
  p:Owe("Bob")
  w.t = w.t + 61
  p:Tick()
  w.there.Bob = true
  p:Tick()
  H.eq(#w.log, 0) -- no longer worth it
end)

H.test("what a result has brought: XP, a level, a frame, feats", function()
  local w = world({ Ann = "MAGE" })
  win(w.Ann, "race", 1)
  local gain = w.Ann.p:Gain()
  H.eq({ gain.xp, gain.level, gain.have, gain.need, gain.up, #gain.feats }, { 36, 1, 36, 50, nil, 0 })
  w.Ann.stats:Record({ result = "win", game = "shove", opponent = "X", rounds = 5, time = 1, detail = { turns = 6 } })
  gain = w.Ann.p:Gain()
  H.eq({ gain.xp, gain.level, gain.up, gain.frame, gain.feats[1].key }, { 30, 2, true, nil, "lava" })
  win(w.Ann, "race", 9)
  gain = w.Ann.p:Gain()
  H.eq({ gain.level, gain.frame, #gain.feats, w.Ann.p:Gain().xp }, { 5, "Bronze", 0, 0 })
end)

-- Against the real Core of 0.6.0 ---------------------------------------------------------------------------------

H.test("0.6.0 reads my scores as before and drops a PRO; its own read here, with a level reckoned", function()
  local olden = {}
  for line in io.lines("OmnyForever_Arcade.toc") do
    local file = line:match("^Core\\(%w+%.lua)%s*$")
    if file then
      local pipe = io.popen("git show 949794f:OmnyForever_Arcade/Core/" .. file .. " 2>&1")
      local text = pipe and pipe:read("*a") or ""
      if pipe then pipe:close() end
      if file == "Rules.lua" and #text < 1000 then return print("       (skipped: no git history here)") end
      if #text > 300 then assert(loadstring(text, file))("OmnyForever_Arcade", olden) end
    end
  end
  H.ok(not olden.Level and not olden.Line)
  local w = world({ Ann = "MAGE" })
  win(w.Ann, "shove", 12) win(w.Ann, "race", 5)
  w.Ann.stats:RecordTable("murlocs", "win", { points = 11, forgot = 2 })
  for i = 1, 11 do w.Ann.stats:Record({ result = "win", game = "five", opponent = "X", detail = { stones = 20 - i }, time = 1 }) end
  w.Ann.p:Update()
  w.Ann.p:Set("icon", "a_boom")
  H.eq(olden.Protocol.Decode(w.Ann.p:_message()), nil)
  local mine = Others.Mine(w.Ann.stats, "MAGE", w.Ann.p:Text())
  local read = olden.Others.Unpack(Others.Pack(mine), 1766000000)
  H.eq({ read.class, read.games.shove, read.games.murlocs.forgot, read.games.murlocs.points, read.games.five },
    { "MAGE", { w = 12, l = 0, d = 0, games = 12, run = 12, best = 12, last = 1 }, 2, 11 })
  local theirs = olden.Others.Mine(olden.Stats.Open({ stats = { v = 2, byGame = { shove = { w = 9, l = 6, d = 0 } } } }), "ROGUE")
  local back = Others.Unpack(olden.Others.Pack(theirs), 1766000000)
  H.eq({ back.pro, Level.Total(back) }, { nil, 420 })
  w.Ann.others:_entry("Cid Moss").rev = 5
  w.Ann.others:Get("Cid Moss").games = back.games
  local cid = w.Ann.p:Of("Cid Moss", "ROGUE")
  H.eq({ cid.level, cid.guess, cid.icon, cid.frame }, { 5, true, nil, 0 })
end)

H.test("a very full account: the messages stay few and short", function()
  local w = world({ Ann = "MAGE" })
  for game in pairs(Stats.FIELDS) do
    w.Ann.db.stats[ns.Games.Get(game) and "byGame" or "tables"][game] = { w = 900, l = 800, d = 70, run = 3, best = 41, last = 1766000000, turns = 4, points = 9000, xp = 40000, emptied = 90, forgot = 88 }
  end
  local parts = Others.Pack(Others.Mine(w.Ann.stats, "MAGE", w.Ann.p:Text()))
  local bytes = 0
  for _, part in ipairs(parts) do bytes = bytes + #part end
  H.ok(#parts <= 3, bytes)
end)
