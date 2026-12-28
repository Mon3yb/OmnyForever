local H = require("harness")
local ns = H.loadAll()
local G, Games, Setup, Session, Practice = ns.Gauntlet, ns.Games, ns.Setup, ns.Session, ns.Practice
local Level, Stats, Others, Tables, Duels = ns.Level, ns.Stats, ns.Others, ns.Tables, ns.Duels
local game = Games.Get("gauntlet")

print("Gadget Gauntlet: a game of the Arcade like the others")

local function has(list, key)
  for _, k in ipairs(list) do if k == key then return true end end
  return false
end

H.test("it is in the lists: the games for two, the offered ones and a Game night's pairs", function()
  H.ok(has(Games.ORDER, "gauntlet") and not has(Games.SIDE, "gauntlet"))
  H.ok(has(Games.Offered(Games.ORDER), "gauntlet") and has(Games.Offered(Tables.PAIRS), "gauntlet"))
  H.ok(Games.ForDuel("gauntlet") == game and Tables.GameOf("gauntlet") == Duels)
  H.eq({ Tables.GameName("gauntlet"), Stats.Name("gauntlet") }, { "Gadget Gauntlet", "Gadget Gauntlet" })
end)

H.test("the score of a pair in a Game night is both players' Lives", function()
  local st = game.Start("1", "2")
  H.eq({ Duels.Score("gauntlet", st) }, { G.N.LIVES, G.N.LIVES })
  st.p[1].lives, st.p[2].lives = 7, -2
  H.eq({ Duels.Score("gauntlet", st) }, { 7, -2 })
end)

H.test("XP: 25 lost or drawn, 30 won; no part of the All-Rounder", function()
  H.eq({ Level.Worth("gauntlet", "win"), Level.Worth("gauntlet", "loss"), Level.Worth("gauntlet", "draw") }, { 30, 25, 25 })
  H.eq(Level.WORTH.gauntlet, Level.WORTH.shove)
  local feat
  for _, f in ipairs(Level.FEATS) do if f.key == "allround" then feat = f end end
  local scores = { games = { gauntlet = { w = 5, l = 0, d = 0 } }, solo = {} }
  H.eq({ feat.need, feat.have(scores), Level.Feats(scores).allround }, { 7, 0 })
  H.ok(not feat.text:find("Gauntlet"))
end)

H.test("the Scores keep the fewest Rounds and the most Lives of a win, and the XP last and hidden", function()
  local fields = Stats.FIELDS.gauntlet
  H.eq({ fields[1].key, fields[1].keep, fields[2].key, fields[2].keep, fields[#fields].key, fields[#fields].hidden, #fields }, { "rounds", "min", "lives", "max", "xp", true, 3 })
  H.eq({ #Stats.Shown("gauntlet"), Stats.Shown("gauntlet")[1].head, Stats.Shown("gauntlet")[2].head }, { 2, "Rounds", "Lives" })
  local s = Stats.Open({})
  local function duel(result, detail, early)
    return select(2, s:Record({ result = result, game = "gauntlet", opponent = "Bob Stone", rounds = 6, time = 1, detail = detail, early = early }))
  end
  H.eq({ duel("win", { rounds = 8, lives = 11 }), duel("win", { rounds = 6, lives = 4 }), duel("loss", {}), duel("draw", {}), duel("loss", {}, true) }, { 30, 30, 25, 25, 0 })
  local r = s:Of("gauntlet")
  H.eq({ r.w, r.l, r.d, r.rounds, r.lives, r.xp, r.best }, { 2, 2, 1, 6, 11, 110, 2 })
  H.ok(has(s:Keys(), "gauntlet"))
  local row
  for _, g in ipairs(s:Games()) do if g.game == "gauntlet" then row = g end end
  H.eq({ row.w, row.l, row.d, row.games }, { 2, 2, 1, 5 })
  -- They travel to others as every game's do, and count for the level there.
  local mine = Others.Mine(s, "MAGE")
  local theirs = Others.Unpack(Others.Pack(mine), 100)
  H.eq(theirs.games.gauntlet, mine.games.gauntlet)
  H.eq({ Level.Total(mine), Level.Total(theirs) }, { 110, 110 })
end)

H.test("Detail: Rounds and Lives of a win that was played out, nothing of any other end", function()
  local st = game.Start("1", "2")
  st.round, st.winner, st.p[1].lives, st.p[2].lives = 9, 1, 13, 0
  H.eq(game.Detail(st, 1, {}), { rounds = 8, lives = 13 })
  H.eq(game.Detail(st, 1, { usual = false }), { rounds = 8, lives = 13 }) -- other options only set times
  H.eq({ game.Detail(st, 2, {}), game.Detail(st, 1, { gaveUp = true }) }, { {}, {} })
  st.winner = "draw"
  H.eq({ game.Detail(st, 1, {}), game.Detail(st, 2, {}) }, { {}, {} })
end)

H.test("the Training Dummy's difficulty: set before a Practice, kept, never on the wire", function()
  OmnyArcadeDB = {}
  local o = Setup.DUMMY.gauntlet[1]
  H.eq({ #Setup.DUMMY.gauntlet, o.field, o.name, o.usual, o.values }, { 1, "difficulty", "Difficulty", 2, { 1, 2, 3 } })
  for i, key in ipairs(G.Bot.DIFF_ORDER) do H.eq(o.label(i), G.Bot.DIFFS[key].label) end
  H.eq({ G.Bot.DIFF_ORDER[o.usual], G.Bot.USUAL, #G.Bot.DIFF_ORDER }, { "normal", "normal", #o.values })
  H.ok(#o.tip > 0 and #o.words(3) > 0)
  for _, w in ipairs(Setup.OPTIONS.gauntlet) do H.ok(w.key ~= o.key and w.field ~= o.field) end
  H.eq({ Setup.Dummy("gauntlet"), Setup.Dummy("shove"), Games.DummyKeep("gauntlet"), Games.DummyKeep("shove"), Games.DummyKeep("chess") },
    { { difficulty = 2 }, nil, { difficulty = "normal" } })
  Setup.Choose("gauntlet", "difficulty", 3)
  Setup.Choose("gauntlet", "difficulty", 4) -- no such one
  Setup.Choose("gauntlet", "speed", 4)
  H.eq({ Setup.Dummy("gauntlet"), Games.DummyKeep("gauntlet;w4"), Games.DummyKeep("gauntlet") }, { { difficulty = 3 }, { difficulty = "hard" }, { difficulty = "hard" } })
  -- The game as it is sent, its values and its words know nothing of it.
  H.eq({ Setup.Next("gauntlet"), Setup.Chosen("gauntlet"), Setup.Words(Setup.Next("gauntlet")) }, { "gauntlet;w4", { speed = 4, time = 60 }, "Waves at x4 speed" })
  H.eq({ Setup.Read("gauntlet;d3"), Games.Get("gauntlet;w4;d1"), Games.Get("gauntlet;w4").set }, { nil, nil, { speed = 4, time = 60 } })
  Setup.Choose("gauntlet", "difficulty", 1)
  H.eq(Games.DummyKeep("gauntlet"), { difficulty = "easy" })
  OmnyArcadeDB = { setups = { gauntlet = { difficulty = "x" } } }
  H.eq(Games.DummyKeep("gauntlet"), { difficulty = "normal" })
  OmnyArcadeDB = nil
  H.eq(Games.DummyKeep("gauntlet"), { difficulty = "normal" })
end)

H.test("the result of a Practice names the bot's Tactic, and only a drawn one", function()
  for _, key in ipairs(G.Bot.TACTIC_ORDER) do
    H.eq(Games.DummyNote("gauntlet", { difficulty = "hard", tactic = key }), "The Training Dummy's Tactic: " .. G.Bot.TACTICS[key].name .. ".")
  end
  H.eq({ Games.DummyNote("gauntlet;w4", { tactic = "airraid" }), Games.DummyNote("gauntlet", { difficulty = "easy" }), Games.DummyNote("gauntlet", nil),
    Games.DummyNote("gauntlet", { tactic = "x" }), Games.DummyNote("shove", { tactic = "rusher" }), Games.DummyNote("chess", {}) },
    { "The Training Dummy's Tactic: Air Raid." })
end)

H.test("a Practice hands the bot what was set for it, the same table in every Round", function()
  local clock, queue, sessions = 100, {}, {}
  local rnd = H.rng(3)
  for _, me in ipairs({ "Ann", Practice.BOT }) do
    sessions[me] = Session.New({ me = me, random = rnd, now = function() return clock end,
      send = function(to, text) queue[#queue + 1] = { me, to, text } end, notify = function() end })
  end
  local function flush()
    while queue[1] do
      local m = table.remove(queue, 1)
      sessions[m[2]]:Receive(m[1], m[3])
    end
  end
  local Ann, bot = sessions.Ann, sessions[Practice.BOT]
  local dummy = Practice.New(bot, H.rng(8))
  dummy.keep = { difficulty = "easy" }
  local real, seen = G.NewBot, {}
  G.NewBot = function(st, seat, random, keep)
    seen[#seen + 1] = keep
    return real(st, seat, random, keep)
  end
  H.ok(Ann:Challenge(Practice.BOT, "gauntlet")); flush()
  for _ = 1, 4000 do
    clock = clock + 0.2
    dummy:Tick(clock)
    if Ann.phase == "round" and Ann:CanPick() then Ann:Pick("/") end
    Ann:Tick(); bot:Tick(); flush()
    if Ann.phase == "round" and Ann.duel.round >= 3 or Ann.phase == "over" then break end
  end
  G.NewBot = real
  H.ok(#seen >= 2, "the Dummy planned " .. #seen .. " Rounds")
  for _, keep in ipairs(seen) do H.ok(keep == dummy.keep) end
  H.eq({ dummy.keep.difficulty, G.Bot.TACTICS[dummy.keep.tactic] ~= nil }, { "easy", true })
end)
