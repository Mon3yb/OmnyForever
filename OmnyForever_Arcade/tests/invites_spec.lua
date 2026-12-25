local H = require("harness")
local ns = H.loadAll()
local Invites, Tables, Protocol = ns.Invites, ns.Tables, ns.Protocol

print("Invitations (two clients, whispers that may get lost)")

local ID = "12345678"
local function world()
  local w = { t = 1000, lost = false, said = {} }
  function w.add(name, may)
    local c = { name = name, told = {} }
    c.I = Invites.New({ me = name, now = function() return w.t end, may = may, notify = function(kind, i) c.told[#c.told + 1] = kind .. " " .. (i and (i.from or i.name) or "-") end,
      send = function(to, _, text)
        w.said[#w.said + 1] = text
        if w.lost then return end
        local msg = Protocol.Decode(text)
        if w[to] then w[to].I:Receive(name, msg.type, msg.fields) end
      end })
    w[name] = c
    return c
  end
  return w
end
local function night(...)
  local seats = {}
  for i, name in ipairs({ ... }) do seats[i] = { name = name, num = "1", wins = 0 } end
  return { id = ID, game = "murlocs;h5", seats = seats }
end

H.test("invited, there, answered with a seat", function()
  local w = world()
  local a, b = w.add("Omny Bonk"), w.add("Bob Stone")
  local T = night("Omny Bonk")
  a.I:Invite("Bob Stone", T)
  H.eq({ a.I:To("bob stone").state, b.told, b.I.mine[1].game, b.I.mine[1].seated }, { "there", { "invited Omny Bonk" }, "murlocs;h5", 1 })
  H.eq({ a.I:Waiting() }, { Invites.HOLD, "Bob Stone" })
  w.t = w.t + 21
  H.eq(a.I:Waiting(), nil)
  T.seats[2] = { name = "Bob Stone", num = "2", wins = 0 }
  a.I:Tick(T)
  b.I:Done(ID)
  H.eq({ #a.I.sent, #b.I.mine }, { 0, 0 })
end)

H.test("a no is told, and mutes the same host; an invitation from somebody else still shows", function()
  local w = world()
  local a, b, c = w.add("Omny Bonk"), w.add("Bob Stone"), w.add("Cid Moss")
  a.I:Invite("Bob Stone", night("Omny Bonk"))
  b.I:Decline(ID)
  H.eq({ a.I:To("Bob Stone").state, a.told[#a.told], a.I:Waiting() }, { "no", "refused Bob Stone", nil })
  w.t = w.t + 100
  a.I:Invite("Bob Stone", night("Omny Bonk"))
  H.eq({ a.I:To("Bob Stone").state, #b.I.mine, #b.told }, { "no", 0, 2 })
  c.I:Invite("Bob Stone", night("Cid Moss"))
  H.eq(#b.I.mine, 1)
  w.t = w.t + Invites.MUTE
  a.I:Invite("Bob Stone", night("Omny Bonk"))
  H.eq(b.I.mine[1].from, "Omny Bonk")
end)

H.test("said again until there is a word, then given up; taken back", function()
  local w = world()
  local a, b = w.add("Omny Bonk"), w.add("Bob Stone")
  local T = night("Omny Bonk")
  w.lost = true
  a.I:Invite("Bob Stone", T)
  for _ = 1, 300 do w.t = w.t + 0.1 a.I:Tick(T) end
  H.eq({ #w.said, a.I:To("Bob Stone").state, w.said[3] }, { 3, "quiet", "2|INV|" .. ID .. "|murlocs;h5|1|1" })
  w.lost = false
  a.I:Invite("Bob Stone", T)
  H.eq({ a.I:To("Bob Stone").state, #b.I.mine }, { "there", 1 })
  a.I:Cancel("Bob Stone")
  H.eq({ #a.I.sent, #b.I.mine }, { 0, 0 })
  a.I:Invite("Bob Stone", T)
  H.eq(#b.I.mine, 1, "a changed mind is no flood")
  a.I:Tick(nil) -- the night is over
  H.eq({ #a.I.sent, #b.I.mine }, { 0, 0 })
end)

H.test("strangers: one a minute each, five in all, ignored ones get no word, no text of theirs is kept", function()
  local w, why = world(), {}
  local b = w.add("Bob Stone", function(name) return why[name] end)
  local function inv(from, id, game, seated) b.I:Receive(from, "INV", { id, game or "-", seated or "1", "0" }) end
  inv("Ann Oak", "10000001") inv("Ann Oak", "10000002")
  H.eq({ #b.I.mine, b.I.mine[1].id }, { 1, "10000001" })
  for i = 1, 9 do inv("Zed " .. string.char(96 + i) .. "x", "2000000" .. i) end
  H.eq(#b.I.mine, Invites.KEPT)
  b.I.mine, w.said = {}, {}
  why["Bad Guy"], why["Dee Nd"] = "ignored", "dnd"
  inv("Bad Guy", "30000001") inv("Dee Nd", "30000002")
  H.eq({ #b.I.mine, w.said }, { 0, { "2|INR|30000002|dnd" } })
  inv("Eve Ox", "1234") inv("Eve Ox", "30000003", "-", "9") inv("BUY at www.gold", "30000004")
  H.eq(#b.I.mine, 0)
  inv("Eve Ox", "30000003", "BUY GOLD")
  H.eq(b.I.mine[1].game, nil)
  b.I:Receive("Ann Oak", "INC", { "30000003" })
  H.eq(#b.I.mine, 1, "only the sender takes it back")
  w.t = w.t + Invites.LIFE
  b.I:Tick(nil)
  H.eq(#b.I.mine, 0)
end)

H.test("over a reload: mine stay", function()
  local w = world()
  local a, b = w.add("Omny Bonk"), w.add("Bob Stone")
  a.I:Invite("Bob Stone", night("Omny Bonk"))
  local saved = b.I:Export()
  local new = w.add("Bob Stone")
  new.I:Restore(saved)
  H.eq(new.I:Mine(ID).from, "Omny Bonk")
  local other = w.add("Cid Moss")
  other.I:Restore(saved) other.I:Restore(nil) other.I:Restore({ me = "Cid Moss" })
  H.eq(#other.I.mine, 0)
end)
