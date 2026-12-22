-- The Dungeon Reset: what follows when the character leaves a dungeon
-- during a running Session. Times are seconds since 1970.
local H = require("harness")
local ns = H.loadCore()
local DungeonReset = ns.DungeonReset

io.write("Dungeon Reset\n")

-- What the client says: alive, alone or leading, the Session running.
local function world(over)
  local w = { kind = "none", ghost = false, may = true, session = "running" }
  for k, v in pairs(over or {}) do w[k] = v end
  return w
end
local ZF = world({ kind = "party", name = "Zul'Farrak" })

-- A character that was in Zul'Farrak and stands outside at 1000.
local function left(mode, outside)
  local r = DungeonReset.New(mode)
  r:Look(ZF, 900)
  r:Look(world(outside), 1000)
  return r
end
local function text(r, now)
  local v = r:View(now or 1000)
  return v and v.text
end

H.test("Ask: leaving a dungeon alive asks, and stays until answered", function()
  local r = left("ask")
  local v = r:View(1000)
  H.eq({ v.text, v.reset, v.keep, v.filled }, { "Reset Zul'Farrak?", "Reset", "Keep", "reset" })
  H.eq(r:Tick(world(), 5000), false)
  H.eq(text(r, 5000), "Reset Zul'Farrak?")
  r:Keep()
  H.eq(r:View(5000), nil)
end)

H.test("nothing is asked when it is off, as a ghost, in someone else's group, without a running Session or after a raid", function()
  H.eq(text(left("off")), nil)
  H.eq(text(left("ask", { ghost = true })), nil)
  H.eq(text(left("ask", { may = false })), nil)
  H.eq(text(left("ask", { session = "paused" })), nil)
  H.eq(text(left("ask", { session = false })), nil)
  local r = DungeonReset.New("ask")
  r:Look(world({ kind = "raid", name = "Molten Core" }), 900)
  r:Look(world(), 1000)
  H.eq(text(r), nil)
end)

H.test("a client that hides whether the character is a ghost counts as a ghost", function()
  local r = DungeonReset.New("auto")
  r:Look(ZF, 900)
  local w = world()
  w.ghost = nil
  r:Look(w, 1000)
  H.eq(text(r), nil)
end)

H.test("a corpse run asks nothing, leaving alive after it does", function()
  local r = left("ask", { ghost = true })
  r:Look(ZF, 1100)
  r:Look(world(), 1200)
  H.eq(text(r, 1200), "Reset Zul'Farrak?")
end)

H.test("an unreadable place changes nothing", function()
  local r = DungeonReset.New("ask")
  r:Look(ZF, 900)
  r:Look({ ghost = false, may = true, session = "running" }, 950)
  r:Look(world(), 1000)
  H.eq(text(r), "Reset Zul'Farrak?")
end)

H.test("the Free Slots belong to the question, the countdown and the yes, not to what went wrong", function()
  local r = left("auto")
  H.eq(r:View(1000).slots, true)
  r:Click(world(), 1001)
  r:Answer("offline", "Zul'Farrak", 1001)
  r:Tick(world(), 1004)
  H.eq(r:View(1004).slots, nil)
  r:Answer("success", "Zul'Farrak", 1005)
  H.eq(r:View(1005).slots, true)
end)

H.test("walking back in takes the question back", function()
  local r = left("ask")
  r:Look(ZF, 1003)
  H.eq(r:View(1003), nil)
end)

H.test("Auto: counts 8 seconds down, then says to reset, once", function()
  local r = left("auto")
  local v = r:View(1000)
  H.eq({ v.text, v.reset, v.keep, v.filled, v.share }, { "Reset in 8 s: Zul'Farrak", "Reset now", "Keep", "keep", 1 })
  H.eq({ r:Tick(world(), 1006), text(r, 1006), r:View(1006).share }, { false, "Reset in 2 s: Zul'Farrak", 0.25 })
  H.eq(r:Tick(world(), 1008), true)
  H.eq(text(r, 1008), "Resetting...")
  H.eq(r:Tick(world(), 1009), false)
end)

H.test("Auto: Keep and walking back in stop the countdown", function()
  local r = left("auto")
  r:Keep()
  H.eq({ r:Tick(world(), 1010), r:View(1010) }, { false, nil })
  r = left("auto")
  r:Look(ZF, 1005)
  H.eq({ r:Tick(ZF, 1010), r:View(1010) }, { false, nil })
end)

H.test("Auto: a paused Session leaves only the question", function()
  local r = left("auto")
  H.eq(r:Tick(world({ session = "paused" }), 1003), false)
  H.eq(text(r, 1003), "Reset Zul'Farrak?")
  H.eq({ r:Tick(world(), 1020), text(r, 1020) }, { false, "Reset Zul'Farrak?" })
end)

H.test("a stopped Session, a death or a lost lead takes it back", function()
  for _, over in ipairs({ { session = false }, { ghost = true }, { may = false } }) do
    local r = left("auto")
    H.eq({ r:Tick(world(over), 1008), r:View(1008) }, { false, nil })
    r = left("ask")
    H.eq({ r:Click(world(over), 1008), r:View(1008) }, { false, nil })
  end
end)

H.test("a click resets at once, only one is on its way", function()
  local r = left("auto")
  H.eq({ r:Click(world(), 1002), text(r, 1002) }, { true, "Resetting..." })
  H.eq(r:Click(world(), 1002), false)
end)

H.test("the game's yes shows for 5 seconds, under the name it gives", function()
  local r = left("ask")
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
    local r = left("ask")
    r:Click(world(), 1001)
    for _, name in ipairs(order) do r:Answer("success", name, 1001) end
    H.eq(text(r, 1001), "Zul'Farrak has been reset")
  end
end)

H.test("another dungeon's yes does not hide that this one was refused", function()
  for _, order in ipairs({ { "success", "offline" }, { "offline", "success" } }) do
    local r = left("ask")
    r:Click(world(), 1001)
    for _, kind in ipairs(order) do r:Answer(kind, kind == "success" and "Blackrock Spire" or "Zul'Farrak", 1001) end
    r:Tick(world(), 1004)
    H.eq(text(r, 1004), "Not reset: someone is offline")
  end
end)

H.test("a reset by the game's own menu answers the question too", function()
  local r = left("auto")
  r:Answer("success", "Zul'Farrak", 1004)
  H.eq({ r:Tick(world(), 1008), text(r, 1008) }, { false, "Zul'Farrak has been reset" })
end)

H.test("'someone is inside' is most likely reset all the same: said so, not tried again", function()
  local r = left("auto")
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
  local r = left("ask")
  r:Click(world(), 1001)
  r:Answer("inside", "Zul'Farrak", 1001)
  r:Answer("success", "Zul'Farrak", 1002)
  H.eq(text(r, 1002), "Zul'Farrak has been reset")
end)

H.test("Ask: a refusal names its reason and offers Retry", function()
  for kind, said in pairs({ offline = "Not reset: someone is offline", zoning = "Not reset: someone is zoning" }) do
    local r = left("ask")
    r:Click(world(), 1001)
    r:Answer(kind, "Zul'Farrak", 1001)
    H.eq(r:Tick(world(), 1004), false)
    local v = r:View(1004)
    H.eq({ v.text, v.reset, v.keep, v.tone, v.seconds }, { said, "Retry", "Keep", "away", nil })
    H.eq({ r:Tick(world(), 2000), text(r, 2000) }, { false, said })
    H.eq(r:Click(world(), 2000), true)
  end
end)

H.test("Auto: a refusal is tried again 10 s later, three tries in all", function()
  local r = left("auto")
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
  local r = left("auto")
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
  local r = DungeonReset.New("ask")
  r:Answer("success", "Zul'Farrak", 1000)
  H.eq(r:View(1000), nil)
  r = left("ask")
  r:Answer("inside", "Zul'Farrak", 1000)
  H.eq(text(r), "Reset Zul'Farrak?")
end)

H.test("changing the setting: Off takes the question back, Ask stops the countdown", function()
  local r = left("auto")
  r:SetMode("ask")
  H.eq({ r:Tick(world(), 1010), text(r, 1010) }, { false, "Reset Zul'Farrak?" })
  r:SetMode("off")
  H.eq(r:View(1010), nil)
  r = DungeonReset.New("nonsense")
  H.eq(r.mode, "off")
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
