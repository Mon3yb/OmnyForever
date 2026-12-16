-- A Session's Away time: while the character is flagged AFK the clock
-- stands. Times are seconds since 1970.
local H = require("harness")
local ns = H.loadCore()
local Session, Sessions = ns.Session, ns.Sessions

io.write("Session: Away\n")

local function started(now)
  return Session.Start(now or 1000, { character = "Omny Bonk", zone = "Felwood" })
end

H.test("Away time is left out of the running time and counted on its own", function()
  local s = started(1000)
  H.eq(Session.Away(s, 1100), true)
  H.eq(Session.Away(s, 1150), false)
  H.eq({ Session.RunningTime(s, 1400), Session.AwayTime(s, 1400) }, { 100, 300 })
  H.eq(Session.Back(s, 1400), true)
  H.eq(Session.Back(s, 1450), false)
  H.eq({ Session.RunningTime(s, 1450), Session.AwayTime(s, 1450), s.state }, { 150, 300, "running" })
end)

H.test("pausing or stopping while Away ends the Away time there", function()
  local s = started(1000)
  Session.Away(s, 1100)
  Session.Pause(s, 1200)
  H.eq({ Session.RunningTime(s, 5000), Session.AwayTime(s, 5000), s.awayAt }, { 100, 100, nil })
  Session.Resume(s, 6000)
  Session.Away(s, 6050)
  Session.Stop(s, 6100)
  H.eq({ Session.RunningTime(s, 9999), Session.AwayTime(s, 9999) }, { 150, 150 })
end)

H.test("a paused Session cannot go Away", function()
  local s = started(1000)
  Session.Pause(s, 1100)
  H.eq({ Session.Away(s, 1200), Session.Back(s, 1300) }, { false, false })
end)

H.test("a logout while Away: the Away time ends at the leaving", function()
  local s = started(1000)
  Session.Away(s, 1100)
  Session.Leave(s, 1200)
  Session.Return(s, true)
  H.eq({ s.state, Session.RunningTime(s, 9999), Session.AwayTime(s, 9999) }, { "paused", 100, 100 })
end)

H.test("Sessions stored before 0.12.0 get Away time 0 and can go Away", function()
  local db = { current = { ["Omny Bonk"] = { state = "running", banked = 0, money = 0, resumedAt = 1000, awayAt = "x" } },
    saved = { { state = "stopped", banked = 60, money = 5 } } }
  local sessions = Sessions.Open(db)
  local s = sessions:Current("Omny Bonk")
  H.eq({ s.away, s.awayAt, db.saved[1].away }, { 0, nil, 0 })
  H.eq(sessions:Away("Omny Bonk", 1100), true)
  H.eq(sessions:Back("Omny Bonk", 1130), true)
  H.eq({ Session.RunningTime(s, 1200), Session.AwayTime(s, 1200) }, { 170, 30 })
  H.eq(sessions:Back("Nobody", 1200), false)
end)
