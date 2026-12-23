-- The Dungeon Reset: what follows when the character leaves a dungeon
-- during a running Session. Times are seconds since 1970.
local H = require("harness")
local ns = H.loadCore()
local DungeonReset = ns.DungeonReset

io.write("Dungeon Reset\n")

-- What the client says: outside, alive, alone, the Session running.
local function world(over)
  local w = { kind = "none", ghost = false, may = true, grouped = false, session = "running" }
  for k, v in pairs(over or {}) do w[k] = v end
  return w
end
local function inside(over)
  local w = world(over)
  w.kind, w.name = "party", w.name or "Zul'Farrak"
  return w
end

-- A character that was in Zul'Farrak alone and stands outside at 1000, the
-- switch on.
local function left(outside, settings)
  local r = DungeonReset.New(settings or { solo = true })
  r:Look(inside(), 900)
  r:Look(world(outside), 1000)
  return r
end
local function text(r, now)
  local v = r:View(now or 1000)
  return v and v.text
end
local ASK = "Reset Zul'Farrak?"

-- The switch ---------------------------------------------------------------------

H.test("off at first: leaving a dungeon does nothing", function()
  local r = left(nil, {})
  H.eq({ r:On(world()), r:View(1000) }, { false, nil })
end)

H.test("alone the switch keeps its choice", function()
  local r = DungeonReset.New({})
  r:Look(inside(), 900)
  r:Switch(inside(), true)
  H.eq({ r:On(inside()), r.solo }, { true, true })
  r:Look(world(), 1000)
  H.eq(text(r), "Reset in 8 s: Zul'Farrak")
end)

H.test("in a group it is off, whatever it is alone; switched on it holds until the group is left", function()
  local r = DungeonReset.New({ solo = true })
  local group = { grouped = true }
  r:Look(inside(group), 900)
  H.eq(r:On(inside(group)), false)
  r:Look(world(group), 1000)
  H.eq(r:View(1000), nil)
  r:Look(inside(group), 1100)
  r:Switch(inside(group), true)
  r:Look(world(group), 1200)
  H.eq(text(r, 1200), "Reset in 8 s: Zul'Farrak")
  r:Look(inside(group), 1300)
  r:Look(world(group), 1400)
  H.eq(text(r, 1400), "Reset in 8 s: Zul'Farrak")
  r:Sync(world())
  H.eq({ r:On(world()), r:On(world(group)) }, { true, false })
end)

H.test("switched off in a group, the choice alone stays", function()
  local r = DungeonReset.New({ solo = true, group = true })
  r:Switch(inside({ grouped = true }), false)
  H.eq({ r.solo, r.group }, { true, false })
end)

H.test("a group that breaks up in the dungeon: the run stays what it was in the group", function()
  local r = DungeonReset.New({ solo = true })
  r:Look(inside({ grouped = true }), 900)
  r:Sync(inside())
  H.eq(r:On(inside()), false)
  r:Look(world(), 1000)
  H.eq(r:View(1000), nil)
  r:Look(inside(), 1100) -- the next run, alone
  H.eq(r:On(inside()), true)
  -- Farming together with the switch on: it still resets.
  r = DungeonReset.New({ solo = false })
  r:Look(inside({ grouped = true }), 900)
  r:Switch(inside({ grouped = true }), true)
  r:Sync(inside())
  r:Look(world(), 1000)
  H.eq(text(r), "Reset in 8 s: Zul'Farrak")
end)

H.test("after the break-up the switch can still be thrown by hand", function()
  local r = DungeonReset.New({})
  r:Look(inside({ grouped = true }), 900)
  r:Sync(inside())
  r:Switch(inside(), true)
  H.eq({ r:On(inside()), r.solo }, { true, true })
end)

H.test("inside: whether the character is in a dungeon the switch is about", function()
  local r = DungeonReset.New({})
  H.eq(r:Inside(), false)
  r:Look(inside(), 900)
  H.eq(r:Inside(), true)
  r:Look(world(), 1000)
  H.eq(r:Inside(), false)
end)

-- Leaving ------------------------------------------------------------------------

H.test("nothing in someone else's group, without a running Session or after a raid", function()
  H.eq(text(left({ may = false })), nil)
  H.eq(text(left({ session = "paused" })), nil)
  H.eq(text(left({ session = false })), nil)
  local r = DungeonReset.New({ solo = true })
  r:Look(world({ kind = "raid", name = "Molten Core" }), 900)
  r:Look(world(), 1000)
  H.eq(text(r), nil)
end)

H.test("an unreadable place changes nothing", function()
  local r = DungeonReset.New({ solo = true })
  r:Look(inside(), 900)
  local w = world()
  w.kind = nil
  r:Look(w, 950)
  r:Look(world(), 1000)
  H.eq(text(r), "Reset in 8 s: Zul'Farrak")
end)

H.test("counts 8 seconds down, then says to reset, once", function()
  local r = left()
  local v = r:View(1000)
  H.eq({ v.text, v.reset, v.keep, v.filled, v.share }, { "Reset in 8 s: Zul'Farrak", "Reset now", "Keep", "keep", 1 })
  H.eq({ r:Tick(world(), 1006), text(r, 1006), r:View(1006).share }, { false, "Reset in 2 s: Zul'Farrak", 0.25 })
  H.eq(r:Tick(world(), 1008), true)
  H.eq(text(r, 1008), "Resetting...")
  H.eq(r:Tick(world(), 1009), false)
end)

H.test("the countdown can be set from 0 to 60 seconds", function()
  local r = left(nil, { solo = true, delay = 3 })
  H.eq({ text(r), r:Tick(world(), 1002), r:Tick(world(), 1003) }, { "Reset in 3 s: Zul'Farrak", false, true })
  r = left(nil, { solo = true, delay = 0 })
  H.eq({ r:View(1000).share, r:Tick(world(), 1000) }, { 0, true })
  for given, kept in pairs({ [-5] = 0, [99] = 60, [4.7] = 4, x = 8 }) do
    H.eq(DungeonReset.New({ delay = given }).delay, kept)
  end
end)

H.test("the steps of the setting", function()
  local steps, s = {}, 0
  repeat steps[#steps + 1] = s; local n = DungeonReset.Step(s, 1); if n == s then break end; s = n until false
  H.eq(steps, { 0, 1, 2, 3, 5, 8, 10, 15, 20, 30, 45, 60 })
  H.eq({ DungeonReset.Step(7, 1), DungeonReset.Step(7, -1), DungeonReset.Step(0, -1) }, { 8, 5, 0 })
end)

H.test("Keep and walking back in stop the countdown", function()
  local r = left()
  r:Keep()
  H.eq({ r:Tick(world(), 1010), r:View(1010) }, { false, nil })
  r = left()
  r:Look(inside(), 1005)
  H.eq({ r:Tick(inside(), 1010), r:View(1010) }, { false, nil })
end)

H.test("a paused Session leaves only the question, until it is answered", function()
  local r = left()
  H.eq(r:Tick(world({ session = "paused" }), 1003), false)
  local v = r:View(1003)
  H.eq({ v.text, v.reset, v.keep, v.filled }, { ASK, "Reset", "Keep", "reset" })
  H.eq({ r:Tick(world(), 5000), text(r, 5000) }, { false, ASK })
  H.eq(r:Click(world(), 5001), true)
end)

H.test("a stopped Session, a lost lead or joining a group takes it back", function()
  for _, over in ipairs({ { session = false }, { may = false }, { grouped = true } }) do
    local r = left()
    H.eq({ r:Tick(world(over), 1008), r:View(1008) }, { false, nil })
  end
  for _, over in ipairs({ { session = false }, { may = false } }) do
    local r = left()
    H.eq({ r:Click(world(over), 1004), r:View(1004) }, { false, nil })
  end
end)

-- Death --------------------------------------------------------------------------

H.test("released as a ghost: nothing, and walking back in neither; leaving alive later counts down", function()
  local r = left({ ghost = true })
  H.eq({ r:Tick(world({ ghost = true }), 1100), r:View(1100) }, { false, nil })
  r:Look(inside({ ghost = true }), 1200)
  H.eq({ r:Tick(inside(), 1210), r:View(1210) }, { false, nil })
  r:Look(world(), 1300)
  H.eq(text(r, 1300), "Reset in 8 s: Zul'Farrak")
end)

H.test("alive again outside (the spirit healer): asked, never reset by itself", function()
  local r = left({ ghost = true })
  H.eq(r:Tick(world(), 1100), false)
  H.eq(text(r, 1100), ASK)
  H.eq({ r:Tick(world(), 9000), text(r, 9000) }, { false, ASK })
  H.eq(r:Click(world(), 9001), true)
end)

H.test("after a death the switch being off means no question", function()
  local r = left({ ghost = true }, {})
  H.eq({ r:Tick(world(), 1100), r:View(1100) }, { false, nil })
end)

H.test("a client that hides whether the character is a ghost counts as a ghost", function()
  local w = world()
  w.ghost = nil
  local r = DungeonReset.New({ solo = true })
  r:Look(inside(), 900)
  r:Look(w, 1000)
  H.eq({ r:Tick(w, 1010), r:View(1010) }, { false, nil })
end)

H.test("dying outside during the countdown stops it; alive again it asks", function()
  local r = left()
  H.eq({ r:Tick(world({ ghost = true }), 1008), r:View(1008) }, { false, nil })
  H.eq({ r:Tick(world(), 1200), text(r, 1200) }, { false, ASK })
end)

H.test("a question from a death goes with the Session, and into a raid", function()
  local r = left({ ghost = true })
  r:Tick(world({ session = false }), 1100)
  H.eq({ r:Tick(world(), 1200), r:View(1200) }, { false, nil })
  r = left({ ghost = true })
  r:Look(world({ kind = "raid", name = "Molten Core" }), 1100)
  r:Look(world(), 1200)
  H.eq({ r:Tick(world(), 1200), r:View(1200) }, { false, nil })
end)

-- The game's answer --------------------------------------------------------------

H.test("the Free Slots belong to the question, the countdown and the yes, not to what went wrong", function()
  local r = left()
  H.eq(r:View(1000).slots, true)
  r:Click(world(), 1001)
  r:Answer("offline", "Zul'Farrak", 1001)
  r:Tick(world(), 1004)
  H.eq(r:View(1004).slots, nil)
  r:Answer("success", "Zul'Farrak", 1005)
  H.eq(r:View(1005).slots, true)
end)

H.test("a click resets at once, only one is on its way", function()
  local r = left()
  H.eq({ r:Click(world(), 1002), text(r, 1002) }, { true, "Resetting..." })
  H.eq(r:Click(world(), 1002), false)
end)

H.test("the game's yes shows for 5 seconds", function()
  local r = left()
  r:Click(world(), 1001)
  r:Answer("success", "Zul'Farrak", 1001)
  local v = r:View(1001)
  H.eq({ v.text, v.reset, v.tone }, { "Zul'Farrak has been reset", nil, "accent" })
  r:Tick(world(), 1005)
  H.eq(text(r, 1005), "Zul'Farrak has been reset")
  r:Tick(world(), 1006)
  H.eq(r:View(1006), nil)
end)

H.test("all instances are reset: the dungeon just left is the one named", function()
  for _, order in ipairs({ { "Blackrock Spire", "Zul'Farrak" }, { "Zul'Farrak", "Blackrock Spire" } }) do
    local r = left()
    r:Click(world(), 1001)
    for _, name in ipairs(order) do r:Answer("success", name, 1001) end
    H.eq(text(r, 1001), "Zul'Farrak has been reset")
  end
end)

H.test("another dungeon's yes does not hide that this one was refused", function()
  for _, order in ipairs({ { "success", "offline" }, { "offline", "success" } }) do
    local r = left()
    r:Click(world(), 1001)
    for _, kind in ipairs(order) do r:Answer(kind, kind == "success" and "Blackrock Spire" or "Zul'Farrak", 1001) end
    r:Tick(world(), 1004)
    H.eq(text(r, 1004), "Not reset: someone is offline")
  end
end)

H.test("a reset by the game's own menu answers the question too", function()
  local r = left()
  r:Answer("success", "Zul'Farrak", 1004)
  H.eq({ r:Tick(world(), 1008), text(r, 1008) }, { false, "Zul'Farrak has been reset" })
end)

H.test("'someone is inside' is most likely reset all the same: said so, not tried again", function()
  local r = left()
  r:Tick(world(), 1008)
  r:Answer("inside", "Zul'Farrak", 1008)
  H.eq(r:Tick(world(), 1011), false)
  local v = r:View(1011)
  H.eq({ v.text, v.reset, v.keep, v.tone, v.filled }, { "Someone inside, likely reset", "Reset again", "OK", "away", "keep" })
  H.eq({ r:Tick(world(), 1025), text(r, 1025) }, { false, "Someone inside, likely reset" })
  r:Tick(world(), 1026)
  H.eq(r:View(1026), nil)
end)

H.test("a yes after 'someone is inside' wins", function()
  local r = left()
  r:Click(world(), 1001)
  r:Answer("inside", "Zul'Farrak", 1001)
  r:Answer("success", "Zul'Farrak", 1002)
  H.eq(text(r, 1002), "Zul'Farrak has been reset")
end)

H.test("a refusal after a click names its reason and offers Retry", function()
  for kind, said in pairs({ offline = "Not reset: someone is offline", zoning = "Not reset: someone is zoning" }) do
    local r = left()
    r:Click(world(), 1001)
    r:Answer(kind, "Zul'Farrak", 1001)
    H.eq(r:Tick(world(), 1004), false)
    local v = r:View(1004)
    H.eq({ v.text, v.reset, v.keep, v.tone, v.seconds }, { said, "Retry", "Keep", "away", nil })
    H.eq({ r:Tick(world(), 2000), text(r, 2000) }, { false, said })
    H.eq(r:Click(world(), 2000), true)
  end
end)

H.test("a refusal after the countdown is tried again 10 s later, three tries in all", function()
  local r = left()
  H.eq(r:Tick(world(), 1008), true)
  r:Answer("offline", "Zul'Farrak", 1008)
  r:Tick(world(), 1011)
  H.eq({ text(r, 1011), r:View(1011).seconds }, { "Not reset: someone is offline", 10 })
  H.eq({ r:Tick(world(), 1020), r:Tick(world(), 1021) }, { false, true })
  r:Answer("offline", "Zul'Farrak", 1021)
  r:Tick(world(), 1024)
  H.eq(r:Tick(world(), 1034), true)
  r:Answer("offline", "Zul'Farrak", 1034)
  r:Tick(world(), 1037)
  H.eq({ r:View(1037).seconds, r:Tick(world(), 1100), text(r, 1100) }, { nil, false, "Not reset: someone is offline" })
end)

H.test("no answer within 3 seconds is said, then forgotten", function()
  local r = left()
  r:Tick(world(), 1008)
  r:Tick(world(), 1010)
  H.eq(text(r, 1010), "Resetting...")
  H.eq(r:Tick(world(), 1011), false)
  local v = r:View(1011)
  H.eq({ v.text, v.reset, v.keep }, { "No answer from the game", "Retry", "OK" })
  r:Tick(world(), 1026)
  H.eq(r:View(1026), nil)
end)

H.test("an answer nobody waits for changes nothing", function()
  local r = DungeonReset.New({ solo = true })
  r:Answer("success", "Zul'Farrak", 1000)
  H.eq(r:View(1000), nil)
  r = left()
  r:Answer("inside", "Zul'Farrak", 1000)
  H.eq(text(r), "Reset in 8 s: Zul'Farrak")
end)

H.test("what the game's messages say, in the client's language", function()
  local german = { success = "%s wurde zur\195\188ckgesetzt.", inside = "%s kann nicht zur\195\188ckgesetzt werden. Es befinden sich noch Spieler darin." }
  local read = DungeonReset.Read
  H.eq({ read("Zul'Farrak wurde zur\195\188ckgesetzt.", german) }, { "success", "Zul'Farrak" })
  H.eq({ read("Zul'Farrak kann nicht zur\195\188ckgesetzt werden. Es befinden sich noch Spieler darin.", german) }, { "inside", "Zul'Farrak" })
  -- English where the client gives no text (the Forever client's own wording).
  H.eq({ read("Stormwind Stockade has been reset.", {}) }, { "success", "Stormwind Stockade" })
  H.eq({ read("Cannot reset Zul'Farrak.  There are players still inside the instance.", {}) }, { "inside", "Zul'Farrak" })
  H.eq({ read("Cannot reset Zul'Farrak.  There are players offline in your party.", {}) }, { "offline", "Zul'Farrak" })
  H.eq({ read("Cannot reset Zul'Farrak.  There are players in your party attempting to zone into an instance.", {}) }, { "zoning", "Zul'Farrak" })
  H.eq(read("Rem Mycroft has gone offline.", {}), nil)
  H.eq(read(nil, {}), nil)
end)
