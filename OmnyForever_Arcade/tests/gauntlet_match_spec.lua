local H = require("harness")
local ns = H.loadCore()
local G, Games, Setup, Session, Protocol = ns.Gauntlet, ns.Games, ns.Setup, ns.Session, ns.Protocol
local N = G.N
local game = Games.Get("gauntlet")

print("Gadget Gauntlet: the match")

-- A state in Round round with gold to spare (nil: as it is) and towers[seat][spot] = "a2" (kind, level; old gold).
local function state(round, gold, lanes)
  local st = game.Start("1", "2")
  st.round = round or 1
  for seat = 1, 2 do
    st.p[seat].gold = gold or st.p[seat].gold
    for spot, text in pairs(lanes and lanes[seat] or {}) do
      local plan = G.Decode(spot .. text:sub(1, 1) .. "/")
      st.p[seat].towers[spot] = { type = plan.acts[1].build, level = tonumber(text:sub(2, 2)), old = 100, fresh = 0 }
    end
  end
  return st
end

local function why(st, seat, text) return select(2, game.CanPlay(st, seat, text)) end

H.test("the game: a key, a name, experimental, for a Duel and offered as one", function()
  H.eq({ game.key, game.name, game.experimental, game.board, game.side, game.PICK_TIME, game.genre },
    { "gauntlet", "Gadget Gauntlet", true, true, nil, 60, "Tower Defence" })
  H.ok(#game.blurb > 0 and #game.RULES == 9)
  H.ok(Games.ForDuel("gauntlet") == game)
  H.eq(Games.Offered({ "five", "gauntlet", "tictactoe", "hockey" }), { "gauntlet", "hockey" })
  local listed = 0
  for _, key in ipairs(Games.ORDER) do listed = listed + (key == "gauntlet" and 1 or 0) end
  H.eq(listed, 1)
end)

H.test("Round 0 is a random number each; both start with 20 Lives, 120 gold and an empty Lane", function()
  local rnd = H.rng(5)
  local a, b = game.StartChoice(rnd), game.StartChoice(rnd)
  H.ok(game.ValidStart(a) and game.ValidStart(b) and not game.ValidStart("mage"))
  local st = game.Start(a, b)
  H.eq(st, { round = 1, speed = 2, p = {
    { lives = 20, gold = 120, income = 0, reach = 0, towers = {}, sent = {} },
    { lives = 20, gold = 120, income = 0, reach = 0, towers = {}, sent = {} } } })
  H.eq(game.Serialize(st), "1;20,120,0,0;-,-,-,-,-,-,-,-,-;20,120,0,0;-,-,-,-,-,-,-,-,-")
  H.eq(game.Serialize(game.Start("7", "8")), game.Serialize(st)) -- nothing is rolled
end)

H.test("a Pick is text: the actions in order, then the Creeps; the longest stays under 100 bytes", function()
  local plan = G.Decode("1a1u4s9x/rsby")
  H.eq(plan, { acts = { { spot = 1, build = "arrow" }, { spot = 1, up = true }, { spot = 4, sell = true }, { spot = 9, build = "arcane" } },
    queue = { "runner", "swarm", "brute", "flyer" } })
  H.eq(G.Encode(plan), "1a1u4s9x/rsby")
  H.eq({ G.Encode({ acts = {}, queue = {} }), G.Decode("/") }, { "/", { acts = {}, queue = {} } })
  -- Every Spot: the old Tower sold, another built and raised twice; and as many Creeps as may ever be sent.
  local longest = { acts = {}, queue = {} }
  for spot = 1, #N.SPOTS do
    for _, a in ipairs({ { sell = true }, { build = "arcane" }, { up = true }, { up = true } }) do
      a.spot = spot
      longest.acts[#longest.acts + 1] = a
    end
  end
  for i = 1, N.MAX_SEND do longest.queue[i] = "brute" end
  local text = G.Encode(longest)
  H.eq({ #longest.acts, #text }, { N.MAX_ACTS, 93 })
  H.ok(#text < 100 and #Protocol.Encode("SHOW", "12345678", 10, text, "12345678", "0") <= 255)
  local lanes = {}
  for spot = 1, #N.SPOTS do lanes[spot] = "a1" end
  H.eq({ game.CanPlay(state(N.ROUNDS, 9999, { lanes }), 1, text) }, { true })
end)

H.test("CanPlay refuses what is no Pick", function()
  local st = state(1)
  for _, bad in ipairs({ "", "x", "-", "1a", "1a/q", "0a/", "1z/", "1/", "a1/", "1a/r/", "//", "1a /", "1A/", "/R", "10a/", "1a,2a/", "/r,r" }) do
    H.eq({ game.CanPlay(st, 1, bad) }, { false, "malformed" }, "accepted " .. bad)
  end
  H.eq({ game.CanPlay(st, 1, nil) }, { false, "malformed" })
  H.eq({ game.CanPlay(st, 1, 5) }, { false, "malformed" })
end)

H.test("CanPlay refuses, with a reason, what the rules do not allow", function()
  local st = state(1)
  H.eq({ game.CanPlay(st, 1, "1a2a3a/") }, { true })              -- 120 gold
  H.eq(why(st, 1, "1a2a3a/r"), "not enough gold")                 -- 128
  H.eq(why(st, 1, "1x2x/"), "not enough gold")                    -- 170
  H.eq(why(st, 1, "/bbbbb"), "not enough gold")                   -- 125
  H.eq(why(st, 1, "1a1a/"), "Spot taken")
  H.eq(why(st, 1, "1u/"), "no Tower there")
  H.eq(why(st, 1, "1s/"), "no Tower there")
  H.eq(why(st, 1, "1a1s1s/"), "no Tower there")
  local rich = state(1, 1000)
  H.eq({ game.CanPlay(rich, 1, "1a1u1u/") }, { true })
  H.eq(why(rich, 1, "1a1u1u1u/"), "no level above 3")
  H.eq(why(state(1, 1000, { { [3] = "c3" } }), 1, "3u/"), "no level above 3")
  -- The Lane is the seat's own.
  local mine = state(1, nil, { { [2] = "a1" } })
  H.eq({ game.CanPlay(mine, 1, "2u/"), why(mine, 2, "2u/"), why(mine, 1, "2c/"), game.CanPlay(mine, 2, "2c/") }, { true, "no Tower there", "Spot taken", true })
  -- A Spot sold may be built on again, and what the sale gave may be spent.
  H.eq({ game.CanPlay(state(1, 0, { { [2] = "a1" } }), 1, "2s2f/r") }, { true })
  H.eq(why(state(1, 0, { { [2] = "a1" } }), 1, "2f2s/"), "Spot taken")
  -- Selling and building over and over is cut off.
  H.eq({ game.CanPlay(rich, 1, ("1a1s"):rep(18) .. "/") }, { true })
  H.eq(why(rich, 1, ("1a1s"):rep(18) .. "1a/"), "too many actions")
end)

H.test("the Send limit: 6 Creeps in Round 1, one more each Round, 20 in the last", function()
  for round, limit in pairs({ 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 }) do
    local st = state(round, 1000)
    H.eq({ game.CanPlay(st, 2, "/" .. ("s"):rep(limit)) }, { true })
    H.eq({ game.CanPlay(st, 2, "/" .. ("s"):rep(limit + 1)) }, { false, "too many Creeps" })
  end
end)

H.test("selling gives half of what was spent in earlier Rounds and all of what was spent this Round", function()
  local st = state(1, 1000)
  H.eq(G.Apply(st.p[1], G.Decode("1a1u1s/"), 1).gold, 1000) -- a misclick costs nothing
  H.eq(G.Apply(st.p[1], G.Decode("1x1u1u/"), 1).gold, 1000 - 85 - 85 - 128)
  st = game.Resolve(st, { "1a1u/", "5x/" })
  H.eq({ st.p[1].towers[1], st.p[2].towers[5] }, { { type = "arrow", level = 2, old = 80, fresh = 0 }, { type = "arcane", level = 1, old = 85, fresh = 0 } })
  local gold = st.p[1].gold
  H.eq(G.Apply(st.p[1], G.Decode("1s/"), 2).gold, gold + 40)
  H.eq(G.Apply(st.p[1], G.Decode("1u1s/"), 2).gold, gold + 40)   -- 60 for level 3, all of it back
  H.eq(G.Apply(st.p[2], G.Decode("5s/"), 2).gold, st.p[2].gold + 42) -- half of 85, rounded down
  H.eq({ G.SellValue({ old = 85, fresh = 85 }), G.UpCost({ type = "arcane", level = 1 }), G.UpCost({ type = "arcane", level = 2 }) }, { 127, 85, 128 })
end)

H.test("Resolve runs both Waves and settles Lives, Income and gold; unspent gold is kept", function()
  local st = game.Start("1", "2")
  local after, last = game.Resolve(st, { "1a/rr", "/" })
  -- Seat 2 has no Tower: both Runners get through. Seat 1 keeps 64 and gets 60 + 12 x 1 + 3.
  H.eq({ after.round, after.winner, after.p[1].lives, after.p[2].lives }, { 2, nil, 20, 18 })
  H.eq({ after.p[1].gold, after.p[1].income, after.p[1].sent, after.p[1].reach }, { 64 + 75, 3, { "runner", "runner" }, 2 })
  H.eq({ after.p[2].gold, after.p[2].income, after.p[2].sent, after.p[2].reach }, { 120 + 72, 0, {}, 0 })
  H.eq({ last.waves[2].lives, last.waves[1].lives, last.waves[1].steps, last.steps == last.waves[2].steps, last.speed }, { 2, 0, 0, true, 2 })
  H.eq({ last.planned[1].gold, last.planned[1].queue, last.planned[1].towers[1].fresh, last.after == after }, { 64, { "runner", "runner" }, 40, true })
  H.eq({ st.p[1].gold, next(st.p[1].towers) }, { 120 }) -- the state before is left as it was
  -- Income stays for the rest of the match, and grows with every Creep sent: Brute 4.5, Flyer 3, Swarm 1.5.
  -- It counts in halves; half a gold is not paid out.
  after = game.Resolve(after, { "/", "/" })
  H.eq({ after.p[1].gold, after.p[1].income, after.p[2].gold }, { 139 + 60 + 24 + 3, 3, 192 + 84 })
  after = game.Resolve(after, { "/bys", "/" })
  H.eq({ after.p[1].income, after.p[1].gold }, { 12, 226 - 57 + 60 + 36 + 12 })
  after = game.Resolve(after, { "/r", "/" })
  H.eq({ after.p[1].income, after.p[1].gold }, { 13.5, 277 - 8 + 60 + 48 + 13 })
  -- The same Picks give the same state.
  H.eq(game.Serialize(game.Resolve(st, { "1a/rr", "/" })), "2;20,139,6,2048;a1.40.0,-,-,-,-,-,-,-,-;18,192,0,0;-,-,-,-,-,-,-,-,-")
end)

H.test("a Pick that is none counts as an empty one", function()
  local st = game.Start("1", "2")
  H.eq(game.Serialize(game.Resolve(st, { "1x2x/", "nonsense" })), game.Serialize(game.Resolve(st, { "/", "/" })))
end)

H.test("a whole match from Picks alone: Lives run out, the other one wins", function()
  local st, n = game.Start("1", "2"), 0
  while not st.winner do
    n = n + 1
    local picks = { "/", "/" .. ("r"):rep(G.SendLimit(st.round)) }
    for seat = 1, 2 do H.eq({ game.CanPlay(st, seat, picks[seat]) }, { true }) end
    st = game.Resolve(st, picks)
    H.eq(st.round, n + 1)
  end
  -- 6, 7 and 8 Runners against no Tower.
  H.eq({ n, st.winner, st.p[1].lives, st.p[2].lives, st.p[2].reach }, { 3, 2, -1, 20, 21 })
  H.eq({ game.Detail(st, 2, {}), game.Detail(st, 1, {}), game.Detail(st, 2, { gaveUp = true }) }, { { rounds = 3, lives = 20 }, {}, {} })
end)

H.test("a whole match of fifteen Rounds: built, raised, sold and sent, the same on both sides twice over", function()
  local script = {
    { "1a2a/sr", "2c/rrrr" }, { "3f/rrb", "1a/ssss" }, { "1u/yy", "6a/bb" }, { "7c/bb", "3x/yy" }, { "2u/ssss", "1u5f/rrrrrr" },
    { "3s3c/bbyy", "7c/bbb" }, { "9a/", "3u/yyyy" }, { "7u/rrrr", "/" }, { "8a8u/bbb", "8a8u/ssssssssssss" }, { "/yyyy", "9x/bbbb" },
  }
  local st, copy = game.Start("1", "2"), game.Start("3", "4")
  for round, picks in ipairs(script) do
    H.eq({ st.round, st.winner }, { round })
    for seat = 1, 2 do H.eq({ game.CanPlay(st, seat, picks[seat]) }, { true }, "Round " .. round .. " seat " .. seat) end
    local last
    st, last = game.Resolve(st, picks)
    copy = game.Resolve(copy, picks)
    H.eq(game.Serialize(copy), game.Serialize(st))
    H.ok(game.RevealTime(last) > N.SHOW_AFTER and game.RevealTime(last) < 32)
    H.ok(not game.Serialize(st):find("nan") and not game.Serialize(st):find("%.%d+e"))
  end
  H.eq({ st.round, st.winner }, { 11 }) -- Round 10 does not end it
  while not st.winner do st = game.Resolve(st, { "/", "/" }) end
  H.eq(st.round, N.ROUNDS + 1, "over after the last Round")
  H.ok(st.p[1].lives > 0 and st.p[2].lives > 0, "nobody fell: " .. game.Serialize(st))
  local more = st.p[1].lives == st.p[2].lives and (st.p[1].reach > st.p[2].reach and 1 or 2) or (st.p[1].lives > st.p[2].lives and 1 or 2)
  H.eq(st.winner, more)
end)

H.test("after the last Round more Lives win; equal Lives: whose Creeps got further; equal there: a Draw", function()
  local st = state(N.ROUNDS)
  st.p[2].lives = 19
  H.eq(game.Resolve(st, { "/", "/" }).winner, 1)
  st.p[2].lives = 20
  H.eq(game.Resolve(st, { "/", "/" }).winner, "draw")
  H.eq({ game.Resolve(state(10), { "/", "/" }).winner, game.Resolve(state(N.ROUNDS - 1), { "/", "/" }).winner }, {})
  -- A Runner that is shot on its way still got somewhere.
  st = state(N.ROUNDS, nil, { {}, { [1] = "x3" } })
  local after, last = game.Resolve(st, { "/r", "/" })
  H.eq({ after.p[1].lives, after.p[2].lives, last.waves[2].lives, after.winner }, { 20, 20, 0, 1 })
  H.ok(after.p[1].reach > 0 and after.p[1].reach < 1 and after.p[2].reach == 0)
  -- Reach is counted over the whole match, and the smallest lead decides.
  st = state(N.ROUNDS)
  st.p[1].reach, st.p[2].reach = 3.5, 3.5 + 1 / 1024
  H.eq(game.Resolve(st, { "/", "/" }).winner, 2)
  -- One that got through counts the Lives it costs: a Brute (2) more than a Runner (1); Lives lost decide first.
  st = state(N.ROUNDS)
  -- In Round 15 Enrage adds 8: the Brute costs 10, the Runner 9.
  st.p[1].lives, st.p[2].lives = 12, 11
  after = game.Resolve(st, { "/r", "/b" })
  H.eq({ after.p[1].lives, after.p[2].lives, after.p[1].reach, after.p[2].reach, after.winner }, { 2, 2, 1, 2, 2 })
end)

H.test("both fall in the same Round: more Lives win, also below nothing", function()
  local st = state(4)
  st.p[1].lives, st.p[2].lives = 1, 1
  local after = game.Resolve(st, { "/rrr", "/rr" })
  H.eq({ after.p[1].lives, after.p[2].lives, after.winner, after.round }, { -1, -2, 1, 5 })
  after = game.Resolve(st, { "/rr", "/rr" })
  H.eq({ after.p[1].lives, after.p[2].lives, after.winner }, { -1, -1, "draw" })
  -- Equal Lives, but one's Creeps got further.
  after = game.Resolve(st, { "/bs", "/rr" })
  H.eq({ after.p[1].lives, after.p[2].lives, after.p[1].reach, after.p[2].reach, after.winner }, { -1, -3, 4, 2, 1 })
  -- One at exactly 0 has lost.
  st.p[1].lives, st.p[2].lives = 2, 20
  H.eq(game.Resolve(st, { "/", "/rr" }).winner, 2)
end)

H.test("Concede, Open, Auto and the plan as it stands", function()
  local st = game.Start("1", "2")
  H.eq({ game.Concede(st, 1).winner, game.Concede(st, 2).winner, st.winner }, { 2, 1 })
  H.eq({ game.Open(st, 1), game.Open(st, 2) }, { false, false })
  H.eq({ game.Auto(st, 1), game.CanPlay(st, 2, game.Auto(st, 2)) }, { "/", true })
  H.eq({ G.Draft({ acts = {}, queue = {} }), G.Draft({ acts = {}, queue = { "runner" } }), G.Draft({ acts = { { spot = 2, build = "frost" } }, queue = {} }) },
    { nil, "/r", "2f/" })
end)

H.test("the options: Pick time and wave speed, on the wire and in the game", function()
  H.eq({ Setup.Usual("gauntlet"), N.WAVE_SPEED, N.PICK_TIME }, { { speed = 2, time = 60 }, 2, 60 })
  H.eq(Setup.Text("gauntlet", { speed = 2, time = 60 }), "gauntlet")
  H.eq(Setup.Text("gauntlet", { speed = 4, time = 90 }), "gauntlet;w4;t90")
  H.eq({ Setup.Read("gauntlet;w1;t45") }, { "gauntlet", { speed = 1, time = 45 } })
  H.eq(Setup.Words("gauntlet;w1;t45"), "Waves at x1 speed, 45 s to plan")
  for _, bad in ipairs({ "gauntlet;w3", "gauntlet;t90;w4", "gauntlet;w2", "gauntlet;t30", "gauntlet;x1" }) do H.eq(Games.ForDuel(bad), nil) end
  local quick = Games.ForDuel("gauntlet;w4;t45")
  H.eq({ quick.key, quick.name, quick.PICK_TIME, quick.Start("1", "2").speed, game.Start("1", "2").speed }, { "gauntlet", "Gadget Gauntlet", 45, 4, 2 })
  H.eq(quick.RULES[9], "You have 45 seconds to plan. When they run out, your plan as it stands counts. Waves are shown at x4 speed.")
  H.eq(game.RULES[9], "You have 60 seconds to plan. When they run out, your plan as it stands counts. Waves are shown at x2 speed.")
  -- The speed is the state's and changes nothing but how long a Wave is shown.
  local slow, fast = Games.Get("gauntlet;w1").Start("1", "2"), quick.Start("1", "2")
  local a, lastA = game.Resolve(slow, { "/", "/r" })
  local b, lastB = game.Resolve(fast, { "/", "/r" })
  H.eq({ a.speed, b.speed, game.Serialize(a) }, { 1, 4, game.Serialize(b) })
  H.eq({ lastA.steps, G.ShowTime(lastA.steps, lastA.speed) }, { lastB.steps, G.ShowTime(lastB.steps, lastB.speed) * 4 })
end)

H.test("RevealTime: the longer Wave at the agreed speed; after 12 s shown the rest four times as fast", function()
  H.eq({ G.ShowTime(0, 2), G.ShowTime(600, 1), G.ShowTime(600, 2), G.ShowTime(720, 1), G.ShowTime(1440, 2) }, { 0, 10, 5, 12, 12 })
  H.eq({ G.ShowTime(720 + 240, 1), G.ShowTime(1440 + 480, 2), G.ShowTime(2880 + 960, 4) }, { 13, 13, 13 })
  local _, last = game.Resolve(state(3, nil, { { [1] = "f3" }, {} }), { "/r", "/bbbb" })
  H.ok(last.waves[1].steps > last.waves[2].steps)
  H.eq({ last.steps, game.RevealTime(last) }, { last.waves[1].steps, G.ShowTime(last.waves[1].steps, 2) + N.SHOW_AFTER })
  -- The longest Wave there can be (ticket 02).
  local x1, x2, x4 = G.ShowTime(G.MAX_STEPS, 1), G.ShowTime(G.MAX_STEPS, 2), G.ShowTime(G.MAX_STEPS, 4)
  H.ok(x1 > 31 and x1 < 32, "x1: " .. x1)
  H.ok(x2 < 21 and x4 < 15 and x4 > 12, "x2: " .. x2 .. ", x4: " .. x4)
end)

H.test("a Round in which nobody sends a Creep is shown for a moment all the same", function()
  local _, last = game.Resolve(game.Start("1", "2"), { "1a/", "/" })
  H.eq({ last.steps, last.round, N.SHOW_AFTER, game.RevealTime(last) }, { 0, 1, 1.5, 1.5 })
  local show = G.Show(last)
  H.eq({ show.over, show.done, show.ends }, { true, false, 1.5 })
  G.Advance(show, 1.4)
  H.eq({ show.over, show.done, show.fast }, { true, false, false })
  G.Advance(show, 0.1)
  H.eq(show.done, true)
end)

-- Shows last in frames of dt seconds; returns the show, when its Waves were over and when it was done.
local function watch(last, dt, speedAt)
  local show, over = G.Show(last), nil
  local frames = 0
  while not show.done do
    frames = frames + 1
    H.ok(frames < 100000, "no end")
    G.Advance(show, dt, speedAt and speedAt(show))
    if show.over and not over then over = show.shown end
    H.eq(show.fast, show.shown >= N.FAST_AFTER and not show.over)
  end
  return show, over, show.shown
end

local function sameAsResolved(show, last)
  for seat = 1, 2 do H.eq(G.Result(show.lanes[seat]), last.waves[seat], "the Wave on Lane " .. seat) end
end

H.test("a Round shown step by step ends as Resolve had it, at every speed and in frames of any length", function()
  -- Every Tower on one Lane, every Creep on both.
  local st = state(6, 400, { { [1] = "a2", [2] = "c1", [6] = "f3", [7] = "x1" }, { [3] = "a1" } })
  for _, speed in ipairs({ 1, 2, 4 }) do
    st.speed = speed
    local after, last = game.Resolve(st, { "8c/rsby", "2f/yybsrrs" })
    H.ok(last.waves[1].lives + last.waves[2].lives > 0 and last.steps > 600, "something gets through")
    for _, dt in ipairs({ 1 / 60, 0.0163, 0.1, 0.37, 5 }) do
      local show, over, done = watch(last, dt)
      sameAsResolved(show, last)
      H.eq(show.steps, last.steps)
      local wave = G.ShowTime(last.steps, speed)
      H.ok(over >= wave - 0.000001 and over < wave + dt, "x" .. speed .. ", frames of " .. dt .. ": Waves over after " .. over .. " s, not " .. wave)
      H.ok(done >= game.RevealTime(last) and done < game.RevealTime(last) + dt, "done after " .. done .. " s")
    end
    H.eq(after.p[1].lives, 20 - last.waves[1].lives)
  end
end)

H.test("a Wave shown for 12 s plays the rest four times as fast, and ends the same", function()
  -- Ten Brutes against three Frosts of level 3: a long walk.
  local st = state(5, 400, { { [1] = "f3", [6] = "f3", [9] = "f3" }, {} })
  local _, last = game.Resolve(st, { "/", "/bbbbbbbbbb" })
  H.ok(last.steps / 60 / 2 > 20, "long enough: " .. last.steps .. " steps")
  local show = G.Show(last)
  for _ = 1, 119 do G.Advance(show, 0.1) end
  H.eq({ show.fast, show.steps }, { false, 119 * 12 })
  G.Advance(show, 0.2) -- over the 12 s inside one frame
  H.eq({ show.fast, show.steps }, { true, 120 * 12 + 4 * 12 })
  G.Advance(show, 0.1)
  H.eq(show.steps, 120 * 12 + 8 * 12)
  local whole, over, done = watch(last, 1 / 60)
  sameAsResolved(whole, last)
  local wave = G.ShowTime(last.steps, 2)
  H.ok(wave > 12 and wave < last.steps / 120 and math.abs(over - wave) < 1 / 60 + 0.000001, "over after " .. over .. " s, not " .. wave)
  H.ok(math.abs(done - game.RevealTime(last)) < 1 / 60 + 0.000001)
end)

H.test("against the Training Dummy the speed may change while the Wave is shown: the end moves, the result does not", function()
  local st = state(6, 400, { { [1] = "a2", [6] = "f3" }, { [3] = "a1" } })
  local _, last = game.Resolve(st, { "/rsby", "/yybsrrs" })
  local same = watch(last, 0.02, function() return 2 end)
  H.eq(same.ends, game.RevealTime(last))
  -- x1 for the first 3 s, then x4.
  local show, over, done = watch(last, 0.02, function(sh) return sh.shown < 3 and 1 or 4 end)
  sameAsResolved(show, last)
  local wave = 3 + (last.steps / 60 - 3) / 4
  H.ok(math.abs(over - wave) < 0.03 and math.abs(done - wave - N.SHOW_AFTER) < 0.03, "over after " .. over .. " s, not " .. wave)
  -- Slower again after the fast-forward has begun: it stays on.
  local slow = G.Show(last)
  slow.shown = 13
  G.Advance(slow, 0.1, 1)
  H.eq({ slow.fast, slow.steps, slow.ends }, { true, 24, 13 + last.steps / 60 / 4 + N.SHOW_AFTER })
  -- Once the Waves are over a change does nothing.
  local ends = show.ends
  G.Advance(show, 0.1, 1)
  H.eq(show.ends, ends)
end)

-- Two Sessions and what goes between them.
local function table2(key, loadB)
  local t = { clock = 100, queue = {}, ended = {}, declined = {}, longest = 0 }
  local cores = { Ann = ns, Bob = loadB or ns }
  for i, me in ipairs({ "Ann", "Bob" }) do
    t[me] = cores[me].Session.New({ me = me, random = H.rng(i * 7), now = function() return t.clock end,
      send = function(to, text) t.queue[#t.queue + 1] = { me, to, text } end,
      notify = function(kind, data)
        if kind == "ended" then t.ended[me] = data elseif kind == "declined" then t.declined[me] = data.reason end
      end })
  end
  function t.flush()
    while t.queue[1] do
      local m = table.remove(t.queue, 1)
      if #m[3] > t.longest then t.longest = #m[3] end
      t[m[2]]:Receive(m[1], m[3])
    end
  end
  function t.tick(seconds)
    t.clock = t.clock + seconds
    t.Ann:Tick(); t.Bob:Tick(); t.flush()
  end
  if key then
    H.ok(t.Ann:Challenge("Bob", key)); t.flush()
    t.Bob:AcceptChallenge(); t.flush()
  end
  return t
end

H.test("two Sessions play it with other options: the same match on both sides, no board needed", function()
  local t = table2("gauntlet;w4;t45")
  local Ann, Bob = t.Ann, t.Bob
  H.eq({ Ann.phase, Bob.phase, Bob.game, Ann.round, Ann:Game().PICK_TIME, Ann.duel.speed, Bob.duel.speed }, { "round", "round", "gauntlet;w4;t45", 1, 45, 4, 4 })
  local rounds = 0
  while Ann.phase ~= "over" do
    rounds = rounds + 1
    H.ok(rounds <= 10, "no end")
    H.eq({ Ann.phase, Bob.phase, Ann.duel.round }, { "round", "round", rounds })
    -- The challenger (seat 1) builds an Arrow once and saves; the other one sends all the Runners allowed.
    H.eq({ Ann:Pick(rounds == 1 and "1a/" or "/") }, { true })
    H.eq({ (Bob:Pick("1a1a/")) }, { false })
    H.eq({ Bob:Pick("/" .. ("r"):rep(G.SendLimit(rounds))) }, { true })
    t.flush()
    H.eq({ Ann.phase, Bob.phase }, { "reveal", "reveal" })
    H.eq(Ann.revealUntil - t.clock, G.ShowTime(Ann.last.steps, 4) + N.SHOW_AFTER)
    t.tick(40)
  end
  H.eq({ Ann.phase, Bob.phase, Ann.endReason, Bob.endReason, Ann.result, Bob.result }, { "over", "over", nil, nil, "loss", "win" })
  H.eq(game.Serialize(Ann.duel), game.Serialize(Bob.duel))
  H.eq({ t.ended.Bob.game, t.ended.Bob.rounds, t.ended.Bob.detail, t.ended.Ann.detail }, { "gauntlet", rounds, { rounds = rounds, lives = 20 }, {} })
  H.ok(t.longest <= 255, "a message of " .. t.longest .. " bytes")
  H.ok(Ann:Rematch()); t.flush()
  H.eq({ Bob.incoming.game, Bob.incoming.rematch }, { "gauntlet;w4;t45", true })
end)

H.test("when the Pick time runs out the plan as it stands is the Pick; an empty one counts as missed", function()
  local t = table2("gauntlet")
  local Ann, Bob = t.Ann, t.Bob
  Ann:SetDraft(G.Draft({ acts = { { spot = 3, build = "cannon" } }, queue = { "swarm" } }))
  Bob:SetDraft(G.Draft({ acts = {}, queue = {} }))
  t.tick(59)
  H.eq({ Ann.phase, Bob.phase }, { "round", "round" })
  t.tick(1)
  H.eq({ Ann.phase, Bob.phase, Ann.last.picks, Ann.last.auto, Ann.missed, Bob.missed }, { "reveal", "reveal", { "3c/s", "/" }, { false, true }, 0, 1 })
  H.eq({ Ann.duel.p[1].gold, Ann.duel.p[1].towers[3].type, Ann.duel.p[2].gold }, { 120 - 72 + 73, "cannon", 120 + 72 }) -- unspent gold is kept
  t.tick(40)
  H.eq({ Ann.phase, Ann.round, Ann.draft }, { "round", 2, nil })
  -- Giving up: the other one wins, and it is no win to keep a record of.
  Ann:Surrender("surrender"); t.flush()
  H.eq({ Ann.result, Bob.result, t.ended.Bob.detail }, { "loss", "win", {} })
end)

H.test("a client that does not know the game declines with version; the other games go on with it", function()
  -- Bob's Arcade is one from before the game: its Games know nothing of it.
  local old = H.loadCore(function(core, file)
    if file ~= "Games" then return end
    local games = core.Games
    local function without(find) return function(text) return type(text) == "string" and not text:find("^gauntlet") and find(text) or nil end end
    core.Games = setmetatable({ Get = without(games.Get), ForDuel = without(games.ForDuel) }, { __index = games })
  end)
  local t = table2(nil, old)
  H.ok(t.Ann:Challenge("Bob", "gauntlet;w1")); t.flush()
  H.eq({ t.declined.Ann, t.Ann.phase, t.Bob.phase, t.Bob.incoming }, { "version", "idle", "idle" })
  H.eq((t.Bob:Challenge("Ann", "gauntlet")), false)
  H.ok(t.Ann:Challenge("Bob", "hockey")); t.flush()
  t.Bob:AcceptChallenge(); t.flush()
  H.eq({ t.Ann.phase, t.Bob.phase, t.Bob.game }, { "round", "round", "hockey" })
end)
