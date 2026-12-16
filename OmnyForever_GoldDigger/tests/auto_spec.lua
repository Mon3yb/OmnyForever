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

H.test("an auto-stop takes back the idle tail from the Places and the Away time too", function()
  local farm, road = { zone = "Felwood", subzone = "Irontree Woods" }, { zone = "Felwood", subzone = "Road" }
  local s = Session.Start(1000, { auto = true, place = farm })
  Session.AddMoney(s, 50, 1100)
  Session.Move(s, road, 1400)
  Session.Away(s, 1500)
  Session.Back(s, 1600)
  Session.Move(s, farm, 1650)
  local at = Session.AutoStopAt(s, 1700, 600)
  H.eq(at, 1100) -- coming back from Away is no new start of the idle time
  Session.StopAtLastHaul(s)
  local sum = 0
  for _, p in ipairs(Session.Places(s, 9999)) do sum = sum + p.seconds end
  H.eq({ s.state, s.stoppedAt, Session.RunningTime(s, 9999), sum, Session.AwayTime(s, 9999) }, { "stopped", 1100, 100, 100, 0 })
end)

H.test("after a logout an Auto-start Session with a move after its last loot is saved at that loot", function()
  local sessions = Sessions.Open({ current = {}, saved = {} })
  sessions:Start("Omny Bonk", "Felwood", 1000, { zone = "Felwood", subzone = "A" }, true)
  sessions:AddMoney("Omny Bonk", 50, 1100)
  sessions:Move("Omny Bonk", { zone = "Felwood", subzone = "B" }, 1300)
  sessions:Leave("Omny Bonk", 1500)
  local s = sessions:SaveAuto()[1]
  local places = Session.Places(s, 9999)
  H.eq({ Session.RunningTime(s, 9999), #places, places[1].seconds }, { 100, 1, 100 })
end)

H.test("an Auto-start Session with less than a minute up to its last loot is dropped, not saved", function()
  local db = { current = {}, saved = {} }
  local sessions = Sessions.Open(db)
  sessions:Start("Omny Bonk", "Stormwind City", 1000, nil, true)
  sessions:AddMoney("Omny Bonk", 1333, 1000) -- a pouch opened at the mailbox
  local s, kept = sessions:StopAuto("Omny Bonk")
  H.eq({ s.state, kept, sessions:Current("Omny Bonk"), #db.saved }, { "stopped", false, nil, 0 })
  sessions:Start("Omny Bonk", "Felwood", 2000, nil, true)
  sessions:AddMoney("Omny Bonk", 50, 2000 + Session.AUTO_MIN_TIME)
  s, kept = sessions:StopAuto("Omny Bonk")
  H.eq({ kept, #db.saved }, { true, 1 })
end)

H.test("after a logout a too short Auto-start Session is dropped too", function()
  local db = { current = {}, saved = {} }
  local sessions = Sessions.Open(db)
  sessions:Start("Omny Bonk", "Felwood", 1000, nil, true)
  sessions:AddMoney("Omny Bonk", 50, 1010)
  local saved, dropped = sessions:SaveAuto()
  H.eq({ #saved, #dropped, #db.saved, sessions:Current("Omny Bonk") }, { 0, 1, 0, nil })
end)
