local H = require("harness")
local ns = H.loadCore()
local G, Games, Session, Practice = ns.Gauntlet, ns.Games, ns.Session, ns.Practice
local Bot, N = G.Bot, G.N
local game = Games.Get("gauntlet")

print("Gadget Gauntlet: the bot")

-- What a Pick has to keep to, checked by hand and not only through CanPlay.
local function legal(st, seat, text)
  local ok, why = game.CanPlay(st, seat, text)
  H.ok(ok, "Round " .. st.round .. ": " .. text .. " is no Pick: " .. tostring(why))
  local plan = G.Decode(text)
  H.ok(#plan.acts <= N.MAX_ACTS and #plan.queue <= G.SendLimit(st.round), text .. " is too long")
  local gold = st.p[seat].gold
  local towers = {}
  for spot, t in pairs(st.p[seat].towers) do towers[spot] = { type = t.type, level = t.level } end
  for _, a in ipairs(plan.acts) do
    H.ok(a.spot >= 1 and a.spot <= #N.SPOTS and not a.sell, text .. ": Spot " .. a.spot)
    if a.build then
      H.ok(not towers[a.spot], text .. ": built on a taken Spot")
      gold, towers[a.spot] = gold - N.TOWERS[a.build].cost, { type = a.build, level = 1 }
    else
      H.ok(towers[a.spot] and towers[a.spot].level < #N.UP_DMG, text .. ": nothing to upgrade")
      gold = gold - G.UpCost(towers[a.spot])
      towers[a.spot].level = towers[a.spot].level + 1
    end
    H.ok(gold >= 0, text .. " costs more gold than there is")
  end
  for _, kind in ipairs(plan.queue) do gold = gold - N.CREEPS[kind].cost end
  H.ok(gold >= 0, text .. " costs more gold than there is")
end

-- Bot against bot to the end. keep[seat]: { difficulty, tactic, ban }. Returns the last state, every Pick
-- as one text and the steps of a Wave the Picks took by Round ({ [round] = { n, steps } }).
local function match(seed, keep, each)
  local rnd, st, picks, cost = H.rng(seed), game.Start("1", "2"), {}, {}
  while not st.winner do
    H.ok(st.round <= N.ROUNDS, "a Round after the last")
    local pair = {}
    for seat = 1, 2 do
      local info
      pair[seat], info = Bot.Pick(st, seat, rnd, keep[seat])
      legal(st, seat, pair[seat])
      local c = cost[st.round] or { n = 0, steps = 0 }
      c.n, c.steps = c.n + 1, c.steps + info.steps
      cost[st.round] = c
      if each then each(st, seat, pair[seat]) end
    end
    picks[#picks + 1] = pair[1] .. " " .. pair[2]
    st = game.Resolve(st, pair)
  end
  return st, table.concat(picks, " | "), cost
end

H.test("three difficulties and seven Tactics; Hard never draws Turtle", function()
  H.eq(Bot.DIFF_ORDER, { "easy", "normal", "hard" })
  H.eq({ Bot.USUAL, #Bot.TACTIC_ORDER }, { "normal", 7 })
  for _, key in ipairs(Bot.TACTIC_ORDER) do H.ok(Bot.TACTICS[key].name) end
  local seen = { easy = {}, normal = {}, hard = {} }
  for i = 0, 699 do
    for _, d in ipairs(Bot.DIFF_ORDER) do seen[d][Bot.DrawTactic(d, i / 700)] = true end
  end
  for _, key in ipairs(Bot.TACTIC_ORDER) do
    H.ok(seen.easy[key] and seen.normal[key], key .. " is never drawn")
    H.eq(seen.hard[key], key ~= "turtle" or nil, "Hard and " .. key)
  end
  H.eq({ Bot.DrawTactic("normal", 0), Bot.DrawTactic("normal", 0.999999), Bot.DrawTactic("hard", 0.999999) }, { "balanced", "flood", "flood" })
end)

H.test("every Pick is legal, in every Round, at every difficulty; every match ends", function()
  -- Turtles on both sides: the match that goes the full ten Rounds.
  for i, pair in ipairs({ { "easy", "easy" }, { "normal", "hard" }, { "hard", "easy" }, { "easy", "normal" } }) do
    local tactic = i == 2 and "turtle" or nil
    local st = match(i * 31, { { difficulty = pair[1], tactic = tactic }, { difficulty = pair[2], tactic = i == 2 and "banker" or nil } })
    H.ok(st.winner == 1 or st.winner == 2 or st.winner == "draw", pair[1] .. " against " .. pair[2])
  end
end)

H.test("every Tactic plays a whole match, and the bot keeps the one it drew", function()
  for i, key in ipairs(Bot.TACTIC_ORDER) do
    local keep = { { difficulty = i % 2 == 0 and "normal" or "easy", tactic = key }, { difficulty = "easy" } }
    local st = match(400 + i, keep)
    H.ok(st.winner)
    H.eq(keep[1].tactic, key)
    H.ok(Bot.TACTICS[keep[2].tactic], "the Tactic drawn is kept for the match")
  end
  local keep = {}
  Bot.Pick(game.Start("1", "2"), 1, H.rng(3), keep)
  H.eq({ keep.difficulty, Bot.TACTICS[keep.tactic] ~= nil }, { "normal", true }, "nothing set: Normal, and a Tactic drawn")
end)

H.test("a fixed seed gives the same match, another seed another one", function()
  local function keep() return { { difficulty = "normal" }, { difficulty = "easy" } } end
  local a, picksA = match(77, keep())
  local b, picksB = match(77, keep())
  local _, picksC = match(78, keep())
  H.eq(picksA, picksB)
  H.eq(G.Serialize(a), G.Serialize(b))
  H.ok(picksA ~= picksC)
end)

H.test("the bot only reads the state: nothing in it changes, and the other's Pick is nowhere in it", function()
  local st = game.Start("1", "2")
  st = game.Resolve(st, { "1a/rrs", "3c/yb" })
  st = game.Resolve(st, { "1u/bb", "5f/rrrr" })
  local before, sent = H.show(st), H.show(st.p[2].sent)
  for _, d in ipairs(Bot.DIFF_ORDER) do
    for seat = 1, 2 do legal(st, seat, (Bot.Pick(st, seat, H.rng(9), { difficulty = d }))) end
  end
  H.eq(H.show(st), before)
  H.eq(H.show(st.p[2].sent), sent)
  -- The same state and seed give the same Pick, whatever the other is about to play: there is nothing else to see.
  H.eq((Bot.Pick(st, 1, H.rng(5), { difficulty = "hard", tactic = "balanced" })), (Bot.Pick(st, 1, H.rng(5), { difficulty = "hard", tactic = "balanced" })))
end)

H.test("a Tower the bot may not build is never built (for the ban test)", function()
  local ban = { "arrow", "arcane" }
  match(55, { { difficulty = "normal", ban = ban[1] }, { difficulty = "easy", ban = ban[2] } }, function(_, seat, text)
    for _, a in ipairs(G.Decode(text).acts) do H.ok(a.build ~= ban[seat], text .. " builds " .. ban[seat]) end
  end)
end)

H.test("NewBot plans in small steps and ends with the Pick the planner makes at once", function()
  local st = game.Start("1", "2")
  st = game.Resolve(st, { "1a/rrs", "3c/yb" })
  for _, d in ipairs(Bot.DIFF_ORDER) do
    local keep = { difficulty = d, tactic = "balanced" }
    local bot, steps = game.NewBot(st, 2, H.rng(11), keep), 0
    while not bot:Done() do
      bot:Step()
      steps = steps + 1
      H.ok(steps < 1e6, "the planning does not end")
    end
    local text, info = Bot.Pick(st, 2, H.rng(11), { difficulty = d, tactic = "balanced" })
    H.eq(bot:Choice(), text)
    legal(st, 2, text)
    H.ok(steps >= info.steps / Bot.CHUNK - info.runs and steps <= info.steps / Bot.CHUNK + 1, d .. ": " .. steps .. " steps for " .. info.steps)
    -- Asked before it is through (the Dummy's time to think ran out), it picks from what it has so far.
    local early = game.NewBot(st, 2, H.rng(11), keep)
    legal(st, 2, early:Choice())
    for _ = 1, 50 do early:Step() end
    H.ok(not early:Done())
    legal(st, 2, early:Choice())
    bot:Step() -- one more does nothing
    H.ok(bot:Done())
  end
end)

H.test("Practice: two Training Dummies play a whole match over the protocol, each with one Tactic", function()
  local chunk = Bot.CHUNK
  Bot.CHUNK = 1e9 -- a Dummy thinks one step a tick here; let that step be the whole planning
  local ok, err = pcall(function()
    local clock, queue, sessions = 100, {}, {}
    local rnd = H.rng(12)
    for _, me in ipairs({ "Ann", "Bob" }) do
      sessions[me] = Session.New({ me = me, random = rnd, now = function() return clock end,
        send = function(to, text) queue[#queue + 1] = { me, to, text } end })
    end
    local function flush()
      while queue[1] do
        local m = table.remove(queue, 1)
        H.ok(#m[3] <= 255)
        sessions[m[2]]:Receive(m[1], m[3])
      end
    end
    local Ann, Bob = sessions.Ann, sessions.Bob
    H.ok(Ann:Challenge("Bob", "gauntlet")); flush()
    Bob:AcceptChallenge(); flush()
    H.eq({ Ann.phase, Bob.phase, Bob.game }, { "round", "round", "gauntlet" })
    local dummies = { Practice.New(Ann, H.rng(4)), Practice.New(Bob, H.rng(5)) }
    local tactics, sends = {}, 0
    for _ = 1, 40000 do
      clock = clock + 0.2
      dummies[1]:Tick(clock); dummies[2]:Tick(clock)
      Ann:Tick(); Bob:Tick(); flush()
      for i = 1, 2 do
        local t = dummies[i].keep and dummies[i].keep.tactic
        if t then
          H.ok(tactics[i] == nil or tactics[i] == t, "the Tactic changed during the match")
          tactics[i] = t
        end
      end
      if Ann.last and Ann.last.picks and Ann.last.picks[1] ~= "/" then sends = sends + 1 end
      if Ann.phase == "over" then break end
    end
    H.eq({ Ann.phase, Bob.phase, Ann.endReason }, { "over", "over", nil })
    H.ok((Ann.result == "win") == (Bob.result == "loss"))
    H.ok(tactics[1] and tactics[2] and sends > 0, "the Dummies planned")
  end)
  Bot.CHUNK = chunk
  if not ok then error(err, 0) end
end)

-- The measure for the frame budget: how many steps of a Wave a Pick takes (the client gives the Dummy 3 ms a
-- frame, Bot.CHUNK steps a time), each difficulty planning the same Rounds of one long match.
H.test("the steps of a Wave a Pick takes in Round 1, 5 and 10", function()
  local cost = { easy = {}, normal = {}, hard = {} }
  local st = match(61, { { difficulty = "normal", tactic = "turtle" }, { difficulty = "normal", tactic = "turtle" } }, function(at, seat)
    if seat == 1 and (at.round == 1 or at.round == 5 or at.round == 10) then
      for _, d in ipairs(Bot.DIFF_ORDER) do
        local _, info = Bot.Pick(at, 1, H.rng(at.round), { difficulty = d, tactic = "balanced" })
        cost[d][at.round] = info
      end
    end
  end)
  H.eq(st.round, N.ROUNDS + 1, "two Turtles go the whole length")
  for _, d in ipairs(Bot.DIFF_ORDER) do
    local line = {}
    for _, round in ipairs({ 1, 5, 10 }) do
      local c = cost[d][round]
      H.ok(c.steps > 0 and c.runs > 0)
      line[#line + 1] = string.format("Round %d: %d in %d Waves", round, c.steps, c.runs)
    end
    print(string.format("       %-6s %s", Bot.DIFFS[d].label, table.concat(line, ", ")))
  end
  H.ok(cost.easy[5].steps < cost.normal[5].steps and cost.normal[5].steps < cost.hard[5].steps)
end)

-- A small check of the difficulty steps; the balance spec with the numbers of the prototype is ticket 09.
H.test("Normal beats Easy more often than not", function()
  local wins = 0
  for i = 1, 6 do
    local normal = i % 2 + 1 -- the seats in turns
    local keep = { { difficulty = "easy" }, { difficulty = "easy" } }
    keep[normal].difficulty = "normal"
    if match(900 + i, keep).winner == normal then wins = wins + 1 end
  end
  H.ok(wins >= 4, "Normal won " .. wins .. " of 6 against Easy")
end)
