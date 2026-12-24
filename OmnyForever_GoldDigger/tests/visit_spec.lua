-- Auto-start at a dungeon: the Visit (Core/Visit.lua) and how it holds an
-- Auto-start Session (Session.Hold). Times are seconds since 1970.
local H = require("harness")
local ns = H.loadCore()
local Visit, Session, Sessions = ns.Visit, ns.Session, ns.Sessions

io.write("Visit: Auto-start at a dungeon\n")

local function world(kind, name, ghost, session)
  return { kind = kind, name = name, ghost = ghost or false, session = session or false }
end
local ZF, OUTSIDE = world("party", "Zul'Farrak"), world("none", "Kalimdor")

H.test("entering a dungeon alive without a Session asks for one; a raid, a battleground and outside do not", function()
  for kind, starts in pairs({ party = true, raid = false, pvp = false, none = false }) do
    local v = Visit.New()
    v:Enter(world(kind, "X"))
    H.eq({ v:Starts(world(kind, "X")), v:Holds() }, { starts, starts }, kind)
  end
end)

H.test("what the client cannot say changes nothing", function()
  local v = Visit.New()
  v:Enter({ session = false })
  H.eq(v:Holds(), false)
  v:Enter(ZF)
  v:Enter({ session = false })
  v:Tick({ session = false })
  H.eq(v:Holds(), true)
  H.eq(v:Starts({ kind = "party", name = "Zul'Farrak", session = false }), false) -- alive or not is unknown
end)

H.test("with a Session, running or paused, none is started", function()
  local v = Visit.New()
  v:Enter(ZF)
  H.eq({ v:Starts(world("party", "Zul'Farrak", false, "running")), v:Starts(world("party", "Zul'Farrak", false, "paused")) },
    { false, false })
end)

H.test("a Stop inside holds for the visit, also over the ghost run; the next visit starts one again", function()
  local v = Visit.New()
  v:Enter(ZF)
  v:Decline()
  H.eq({ v:Starts(ZF), v:Declined() }, { false, true })
  v:Enter(world("none", "Kalimdor", true)); v:Tick(world("none", "Kalimdor", true))
  v:Enter(ZF)
  H.eq(v:Starts(ZF), false)
  v:Enter(OUTSIDE); v:Tick(OUTSIDE)
  H.eq({ v:Holds(), v:Declined() }, { false, false })
  v:Enter(ZF)
  H.eq(v:Starts(ZF), true)
end)

H.test("switched on inside after a Stop it starts again", function()
  local v = Visit.New()
  v:Enter(ZF)
  v:Decline()
  v:Want()
  H.eq(v:Starts(ZF), true)
end)

H.test("dead inside nothing starts, alive again it does", function()
  local v = Visit.New()
  v:Enter(world("party", "Zul'Farrak", true))
  H.eq({ v:Starts(world("party", "Zul'Farrak", true)), v:Starts(ZF) }, { false, true })
end)

H.test("a ghost outside is still visiting, however long; alive outside the visit ends at the next look, not at the loading screen", function()
  local v = Visit.New()
  v:Enter(ZF)
  v:Enter(world("none", "Kalimdor", true))
  for _ = 1, 500 do v:Tick(world("none", "Kalimdor", true)) end
  H.eq(v:Holds(), true)
  v:Enter(OUTSIDE)
  H.eq(v:Holds(), true)
  v:Tick(OUTSIDE)
  H.eq(v:Holds(), false)
end)

H.test("a reload inside: with a Session the visit goes on, without one (stopped before) none starts", function()
  local v = Visit.New()
  v:Enter(ZF, true)
  H.eq({ v:Holds(), v:Starts(ZF) }, { true, false })
  v = Visit.New()
  v:Enter(world("party", "Zul'Farrak", false, "running"), true)
  H.eq({ v:Holds(), v:Declined() }, { true, false })
end)

H.test("another dungeon is another visit, the same one is not", function()
  local v = Visit.New()
  v:Enter(ZF)
  v:Decline()
  v:Enter(ZF)
  H.eq(v:Declined(), true)
  v:Enter(world("party", "Maraudon"))
  H.eq(v:Starts(world("party", "Maraudon")), true)
end)

H.test("a held Session is idle only from the last hold on, and stops there", function()
  local inside, road = { zone = "Zul'Farrak" }, { zone = "Tanaris" }
  local s = Session.Start(1000, { auto = true, place = inside })
  Session.AddMoney(s, 50, 1100)
  H.eq(Session.Hold(s, 1800), true)
  H.eq({ Session.IdleSince(s), Session.AutoStopAt(s, 2399, 600), Session.AutoStopAt(s, 2400, 600) }, { 1800, nil, 1800 })
  Session.Move(s, road, 1810)
  Session.Away(s, 1900)
  Session.StopAtLastHaul(s)
  local places = Session.Places(s, 9999)
  H.eq({ s.stoppedAt, Session.RunningTime(s, 9999), #places, places[1].seconds, Session.AwayTime(s, 9999), s.heldAt },
    { 1800, 800, 1, 800, 0, nil })
end)

H.test("loot after the last hold moves the end on", function()
  local s = Session.Start(1000, { auto = true })
  Session.Hold(s, 1800)
  Session.AddMoney(s, 50, 1900)
  H.eq(Session.AutoStopAt(s, 2500, 600), 1900)
  Session.StopAtLastHaul(s)
  H.eq({ s.stoppedAt, Session.RunningTime(s) }, { 1900, 900 })
end)

H.test("only a running Auto-start Session is held", function()
  local byHand, paused = Session.Start(1000), Session.Start(1000, { auto = true })
  Session.Pause(paused, 1100)
  H.eq({ Session.Hold(byHand, 1200), byHand.heldAt, byHand.mark, Session.Hold(paused, 1200), paused.heldAt }, { false, nil, nil, false, nil })
end)

H.test("a held Session without any loot is dropped, with loot the 60 s count", function()
  local sessions = Sessions.Open({})
  local function visit(lootAt, untilAt)
    sessions:Start("Omny Bonk", "Zul'Farrak", 1000, nil, true)
    if lootAt then sessions:AddMoney("Omny Bonk", 50, lootAt) end
    sessions:Hold("Omny Bonk", untilAt)
    local s, kept = sessions:StopAuto("Omny Bonk")
    return { Session.HasLoot(s), kept }
  end
  H.eq({ visit(nil, 2200), visit(1010, 1040), visit(1010, 1090) }, { { false, false }, { true, false }, { true, true } })
end)

H.test("SaveAuto leaves out the character whose dungeon goes on", function()
  local sessions = Sessions.Open({})
  for _, who in ipairs({ "Omny Bonk", "Hunty Bonk" }) do
    sessions:Start(who, "Zul'Farrak", 1000, nil, true)
    sessions:AddMoney(who, 50, 1200)
  end
  local saved = sessions:SaveAuto("Omny Bonk")
  H.eq({ #saved, saved[1].character, sessions:Current("Omny Bonk").state }, { 1, "Hunty Bonk", "running" })
end)

H.test("a broken heldAt is dropped when the Sessions are opened", function()
  local sessions = Sessions.Open({ current = { A = { state = "running", banked = 0, money = 0, resumedAt = 1, auto = true, heldAt = "x" } } })
  H.eq(sessions:Current("A").heldAt, nil)
end)

H.test("the minutes step up and down, from any value, and stay in their range", function()
  H.eq({ Visit.StepIdle(10, 1), Visit.StepIdle(10, -1), Visit.StepIdle(12, 1), Visit.StepIdle(12, -1), Visit.StepIdle(1, -1), Visit.StepIdle(120, 1) },
    { 15, 5, 15, 10, 1, 120 })
end)
