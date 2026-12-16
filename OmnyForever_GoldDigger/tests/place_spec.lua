-- A Session's running time per Place, its Away time and the Sources of its
-- loot. Times are seconds since 1970, money is copper.
local H = require("harness")
local ns = H.loadCore()
local Session, Sessions = ns.Session, ns.Sessions

io.write("Session: Places, Away, Sources\n")

local FELWOOD = { mapID = 1448, zone = "Felwood", subzone = "Irontree Woods" }
local GLEN = { mapID = 1448, zone = "Felwood", subzone = "Jadefire Glen" }

local function started(now, place)
  return Session.Start(now or 1000, { character = "Omny Bonk", zone = "Felwood", place = place or FELWOOD })
end

local function seconds(s, now)
  local t = {}
  for _, p in ipairs(Session.Places(s, now)) do t[#t + 1] = (p.subzone or "-") .. "=" .. p.seconds end
  return t
end

H.test("the running time goes to the Place the character is at", function()
  local s = started(1000)
  H.eq(seconds(s, 1100), { "Irontree Woods=100" })
  H.eq(Session.Move(s, GLEN, 1100), true)
  H.eq(seconds(s, 1160), { "Irontree Woods=100", "Jadefire Glen=60" })
  H.eq(Session.Move(s, FELWOOD, 1160), true)
  H.eq(seconds(s, 1200), { "Irontree Woods=140", "Jadefire Glen=60" })
end)

H.test("moving to the same Place changes nothing; a Place without map and zone is ignored", function()
  local s = started(1000)
  H.eq(Session.Move(s, { mapID = 1448, zone = "Felwood", subzone = "Irontree Woods" }, 1050), false)
  H.eq(Session.Move(s, { subzone = "Somewhere" }, 1050), false)
  H.eq(seconds(s, 1100), { "Irontree Woods=100" })
end)

H.test("a Session started without a Place gets one from the first move", function()
  local s = Session.Start(1000, { character = "Omny Bonk", zone = "Felwood" })
  H.eq(seconds(s, 1050), {})
  Session.Move(s, GLEN, 1050)
  H.eq(seconds(s, 1100), { "Jadefire Glen=50" })
end)

H.test("paused time goes to no Place; moving while paused counts from the resume on", function()
  local s = started(1000)
  Session.Pause(s, 1100)
  Session.Move(s, GLEN, 1500)
  H.eq(seconds(s, 1900), { "Irontree Woods=100" })
  Session.Resume(s, 2000)
  H.eq(seconds(s, 2030), { "Irontree Woods=100", "Jadefire Glen=30" })
end)

H.test("a stopped Session keeps its Places, which add up to its running time", function()
  local s = started(1000)
  Session.Move(s, GLEN, 1100)
  Session.Stop(s, 1250)
  H.eq(seconds(s, 9999), { "Irontree Woods=100", "Jadefire Glen=150" })
  H.eq(Session.RunningTime(s, 9999), 250)
  H.eq(Session.Move(s, FELWOOD, 9999), false)
end)

H.test("Away time is left out of the running time and of the Places, and counted on its own", function()
  local s = started(1000)
  H.eq(Session.Away(s, 1100), true)
  H.eq(Session.Away(s, 1150), false)
  H.eq({ Session.RunningTime(s, 1400), Session.AwayTime(s, 1400) }, { 100, 300 })
  H.eq(Session.Back(s, 1400), true)
  H.eq(Session.Back(s, 1450), false)
  H.eq({ Session.RunningTime(s, 1450), Session.AwayTime(s, 1450), s.state }, { 150, 300, "running" })
  H.eq(seconds(s, 1450), { "Irontree Woods=150" })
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

H.test("loot is credited to its Source at the current Place, solo or in a group", function()
  local s = started(1000)
  local satyr = { kind = "mob", id = 7105, name = "Jadefire Satyr" }
  H.eq(Session.Credit(s, satyr, false, { looted = 1 }), true)
  Session.Credit(s, satyr, false, { money = 120 })
  Session.Credit(s, satyr, false, { item = 14047, count = 2 })
  Session.Credit(s, satyr, false, { item = 14047, count = 1 })
  Session.Credit(s, satyr, true, { looted = 1 })
  Session.Move(s, GLEN, 1100)
  Session.Credit(s, { kind = "mob", id = 7105 }, false, { looted = 1 })
  H.eq(#s.sources, 3)
  local e = s.sources[1]
  H.eq({ e.kind, e.id, e.name, e.subzone, e.group, e.looted, e.money, e.items[14047] },
    { "mob", 7105, "Jadefire Satyr", "Irontree Woods", false, 1, 120, 3 })
  H.eq({ s.sources[2].group, s.sources[3].subzone, s.sources[3].looted }, { true, "Jadefire Glen", 1 })
end)

H.test("loot is credited only while the Session runs", function()
  local s = started(1000)
  Session.Pause(s, 1100)
  H.eq(Session.Credit(s, { kind = "mob", id = 1 }, false, { looted = 1 }), false)
  H.eq(#s.sources, 0)
end)

H.test("Sessions stored before 0.14.0 get empty Places and Sources", function()
  local db = { current = { ["Omny Bonk"] = { state = "running", banked = 0, money = 0, resumedAt = 1000 } },
    saved = { { state = "stopped", banked = 60, money = 5, places = { { seconds = 3 }, "x" },
      sources = { { kind = "mob", items = {}, money = 0, looted = 1 }, { kind = 3 } } } } }
  local sessions = Sessions.Open(db)
  local s = sessions:Current("Omny Bonk")
  H.eq({ #s.places, #s.sources, s.away, s.place }, { 0, 0, 0, nil })
  H.eq({ #db.saved[1].places, #db.saved[1].sources }, { 0, 1 })
  H.eq(sessions:Move("Omny Bonk", FELWOOD, 1100), true)
  H.eq(seconds(s, 1150), { "Irontree Woods=50" })
end)

H.test("loot that came after a move is credited at the Place given (its loot window's)", function()
  local s = started(1000)
  local satyr = { kind = "mob", id = 7105 }
  Session.Credit(s, satyr, false, { looted = 1 })
  Session.Move(s, GLEN, 1001)
  Session.Credit(s, satyr, false, { item = 14047, count = 2 }, FELWOOD)
  H.eq({ #s.sources, s.sources[1].subzone, s.sources[1].items[14047] }, { 1, "Irontree Woods", 2 })
end)

H.test("a Place without a map ID is the same Place as one with it (instances often give none)", function()
  local s = started(1000, { zone = "Hyjal Summit", subzone = "Southern Peaks" })
  H.eq(Session.Move(s, { mapID = 2481, zone = "Hyjal Summit", subzone = "Southern Peaks" }, 1100), false)
  H.eq(s.place.mapID, 2481)
  Session.Move(s, GLEN, 1100)
  Session.Move(s, { zone = "Hyjal Summit", subzone = "Southern Peaks" }, 1200)
  local rows = Session.Places(s, 1300)
  H.eq({ #rows, rows[1].mapID, rows[1].seconds, rows[2].seconds }, { 2, 2481, 200, 100 })
end)

H.test("Places of the same names on different maps stay apart", function()
  local s = started(1000, { mapID = 1, zone = "Z", subzone = "S" })
  H.eq(Session.Move(s, { mapID = 2, zone = "Z", subzone = "S" }, 1100), true)
  H.eq(#Session.Places(s, 1200), 2)
end)

H.test("a Source at a Place without a map ID stays one entry once the map ID is known", function()
  local s = started(1000, { zone = "Hyjal Summit", subzone = "Southern Peaks" })
  local mob = { kind = "mob", id = 256506 }
  Session.Credit(s, mob, true, { looted = 1 })
  Session.Move(s, { mapID = 2481, zone = "Hyjal Summit", subzone = "Southern Peaks" }, 1100)
  Session.Credit(s, mob, true, { money = 50 })
  H.eq({ #s.sources, s.sources[1].mapID, s.sources[1].looted, s.sources[1].money }, { 1, 2481, 1, 50 })
end)
