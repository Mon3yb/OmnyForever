-- Auto-start: when a Session it began stops by itself. Times are seconds
-- since 1970.
local H = require("harness")
local ns = H.loadCore()
local Session, Sessions = ns.Session, ns.Sessions

io.write("Session: Auto-start\n")

H.test("an Auto-start Session stops at its last loot once idle long enough", function()
  local s = Session.Start(1000, { character = "Omny Bonk", zone = "Felwood", auto = true })
  H.eq({ s.auto, Session.IdleSince(s), Session.AutoStopAt(s, 1599, 600) }, { true, 1000, nil })
  Session.AddMoney(s, 50, 1100)
  H.eq({ Session.IdleSince(s), Session.AutoStopAt(s, 1699, 600), Session.AutoStopAt(s, 1700, 600) }, { 1100, nil, 1100 })
  Session.Stop(s, Session.AutoStopAt(s, 1700, 600))
  H.eq({ s.state, s.stoppedAt, Session.RunningTime(s, 9999) }, { "stopped", 1100, 100 })
end)

H.test("idle counts from a resume when that came after the last loot", function()
  local s = Session.Start(1000, { auto = true })
  Session.AddMoney(s, 50, 1100)
  Session.Pause(s, 1200)
  H.eq(Session.AutoStopAt(s, 5000, 600), nil)
  Session.Resume(s, 5000)
  H.eq({ Session.IdleSince(s), Session.AutoStopAt(s, 5599, 600), Session.AutoStopAt(s, 5600, 600) }, { 5000, nil, 5000 })
end)

H.test("a Session started by hand never stops by itself", function()
  local s = Session.Start(1000, { character = "Omny Bonk" })
  H.eq({ s.auto, Session.AutoStopAt(s, 99999, 600) }, { nil, nil })
end)

H.test("Sessions:Start marks an Auto-start Session; a stored auto flag that is not true is dropped", function()
  local sessions = Sessions.Open({ current = { ["Hunty Bonk"] = { state = "running", banked = 0, money = 0, resumedAt = 1, auto = "yes" } } })
  H.eq(sessions:Current("Hunty Bonk").auto, nil)
  H.eq(sessions:Start("Omny Bonk", "Felwood", 1000, nil, true).auto, true)
end)

H.test("after a logout every character's running Auto-start Session is saved at its last loot", function()
  local db = { current = {}, saved = {} }
  local sessions = Sessions.Open(db)
  sessions:Start("Omny Bonk", "Felwood", 1000, nil, true)
  sessions:AddMoney("Omny Bonk", 50, 1100)
  sessions:Start("Hunty Bonk", "Tanaris", 1000)
  local saved = sessions:SaveAuto()
  H.eq({ #saved, saved[1].character, saved[1].stoppedAt, Session.RunningTime(saved[1], 9999) }, { 1, "Omny Bonk", 1100, 100 })
  H.eq({ sessions:Current("Omny Bonk"), sessions:Current("Hunty Bonk").state, #db.saved }, { nil, "running", 1 })
end)
