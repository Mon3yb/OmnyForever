local H = require("harness")
local ns = H.loadCore()
local CD, Due, Book, Text = ns.Cooldowns, ns.Due, ns.Book, ns.Text
local T, HOUR = 1000000, 3600

local function has(left, duration) return { has = true, sure = true, left = left, duration = duration or (left > 0 and 71 * HOUR or 0) } end
local GONE = { has = false }
local function clock(t) return "@" .. t end
local world = { instance = "Open world", group = "Solo", character = "A", At = function() return false end }
-- An account with a Reminder on `timer`.
local function setup(timer, scope)
  local db = Book.Open({})
  local r = Book.New(db, { name = "X", every = "after", timer = timer, scope = scope })
  return db.cooldowns, r, { since = 0 }, { reset = 0, tz = 0, later = 900, holdCombat = true, cooldowns = db.cooldowns, character = "A" }, db
end

print("Cooldowns")
H.test("a running cooldown is ready when the client says, not hours after Done", function()
  local store, r, s, opt = setup("saltshaker")
  CD.Learn(store, "A", "saltshaker", has(71 * HOUR), T, true)
  H.eq(Due.IsDue(r, s, T + 71 * HOUR - 1, opt), false)
  H.eq(Due.Next(r, s, T, opt), T + 71 * HOUR)
  H.eq(Due.IsDue(r, s, T + 71 * HOUR, opt), true)
end)
H.test("using it is Done, by itself", function()
  local store, r, s, opt = setup("any")
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  H.eq(Due.IsDue(r, s, T, opt), true)
  CD.Learn(store, "A", "saltshaker", has(71 * HOUR), T + 10, true)
  H.eq(Due.IsDue(r, s, T + 10, opt), false)
  H.eq(s.doneAt, nil)
end)
H.test("only using it is Done: a Done from before does not count", function()
  local store, r, s, opt = setup("any")
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  Due.Done(s, T + 5)
  CD.Learn(store, "A", "saltshaker", has(0), T + 500, true)
  H.eq(Due.IsDue(r, s, T + 500, opt), true)
  H.eq((Text.Why(r, s, world, T + 500, opt, clock)), "Due here")
  CD.Learn(store, "B", "transmute", has(0), T + 600, true)
  H.eq(#Text.Ready(r, T + 600, opt, 2), 2)
end)
H.test("right after the login 0 and 'not there' are not believed", function()
  local store = {}
  CD.Learn(store, "A", "saltshaker", has(0), T, false)
  H.eq(store.A.saltshaker, nil)
  CD.Learn(store, "A", "saltshaker", has(5 * HOUR), T, false)
  H.eq(store.A.saltshaker.readyAt, T + 5 * HOUR, "a running one is")
  CD.Learn(store, "A", "saltshaker", GONE, T, false)
  H.eq(store.A.saltshaker.gone, nil)
end)
H.test("the saved time stands: unreadable, 0, or a few seconds off", function()
  local store = {}
  CD.Learn(store, "A", "saltshaker", has(5 * HOUR), T, true)
  local want = T + 5 * HOUR
  CD.Learn(store, "A", "saltshaker", nil, T, true)
  CD.Learn(store, "A", "saltshaker", { has = true }, T, true)
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  CD.Learn(store, "A", "saltshaker", has(5 * HOUR + 3), T, true)
  H.eq(store.A.saltshaker.readyAt, want)
  CD.Learn(store, "A", "saltshaker", has(900 * HOUR), T, true)
  H.eq(store.A.saltshaker.readyAt, want, "junk")
end)
H.test("a ten minute transmute announces nothing", function()
  local store = {}
  CD.Learn(store, "A", "transmute", has(0), T, true)
  CD.Learn(store, "A", "transmute", has(600, 600), T + 50, true)
  H.eq(store.A.transmute.readyAt, T)
end)
H.test("unlearned or sold: gone, and back with its time", function()
  local store, r, s, opt = setup("any")
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  CD.Learn(store, "A", "saltshaker", GONE, T + 1, true)
  H.eq({ Due.IsDue(r, s, T + 1, opt), CD.Found(store) }, { false, {} })
  CD.Learn(store, "A", "saltshaker", has(0), T + 2, true)
  H.eq({ Due.IsDue(r, s, T + 2, opt), store.A.saltshaker.readyAt }, { true, T })
end)
H.test("a recipe only its window knew is not gone when the window is closed", function()
  local store = {}
  CD.Learn(store, "A", "mooncloth", { has = true, left = 5 * HOUR }, T, true)
  CD.Learn(store, "A", "mooncloth", GONE, T, true)
  H.eq(store.A.mooncloth.gone, nil)
end)
H.test("a short cooldown seen first is not saved as ready; once it is over the real one is", function()
  local store = {}
  CD.Learn(store, "A", "transmute", has(600, 600), T, true)
  H.eq(store.A.transmute, nil)
  CD.Learn(store, "A", "transmute", has(0), T + 600, true)
  H.eq(store.A.transmute.readyAt, T + 600)
end)

H.test("any leaves out the short ones; per character only one's own", function()
  local store, r, s, opt = setup("any")
  CD.Learn(store, "A", "irongold", has(0), T, true)
  CD.Learn(store, "A", "study", has(0), T, true)
  H.eq(Due.IsDue(r, s, T, opt), false)
  r.timer = "study"
  H.eq(Due.IsDue(r, s, T, opt), true)
  r.scope, opt.character = "character", "B"
  H.eq(Due.IsDue(r, s, T, opt), false)
  H.eq(CD.Found(store), { "study", "irongold" })
end)
H.test("put away, then another one gets ready: announced again", function()
  local store, r, s, opt = setup("any")
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  CD.Learn(store, "B", "mooncloth", has(HOUR), T, true)
  Due.Away(s, T + 1)
  H.eq((Due.Read(r, s, world, T + 2, opt)), "list")
  H.eq((Due.Read(r, s, world, T + HOUR, opt)), "announce")
  Due.Away(s, T + HOUR + 9)
  H.eq((Due.Read(r, s, world, T + HOUR + 10, opt)), "list")
end)
H.test("the words", function()
  local store, r, s, opt = setup("any")
  H.eq(Text.Sentence(r), "When a profession cooldown is ready on any character.")
  local word, why = Text.Why(r, s, world, T, opt, clock)
  H.eq({ word, why }, { "None found", "No cooldown found yet." })
  H.eq(Text.Next(r, T, opt), "None found yet. Log in on the character that has it.")
  CD.Learn(store, "Tobin", "saltshaker", has(67 * HOUR), T, true)
  word, why = Text.Why(r, s, world, T, opt, clock)
  H.eq({ word, why }, { "in 2 d 19 h", "Salt Shaker on Tobin: @" .. T + 67 * HOUR .. "." })
  H.eq(Text.Next(r, T, opt), "Next: Salt Shaker on Tobin, in 2 d 19 h")
  for _, who in ipairs({ "B", "C", "D" }) do CD.Learn(store, who, "mooncloth", has(0), T, true) end
  H.eq(Text.Ready(r, T, opt, 2), { "Mooncloth: B", "Mooncloth: C and 1 more" })
  H.eq(Text.Next(r, T, opt), "Ready: Mooncloth on B")
  r.timer, r.scope = "saltshaker", "character"
  H.eq(Text.Sentence(r), "When Salt Shaker is ready on the character you play.")
  H.eq({ Text.Span(1), Text.Span(5 * HOUR + 700), Text.Span(23 * HOUR) }, { "1 min", "5 h 12 min", "23 h 0 min" })
end)
H.test("the name and icon go with the Timer; the player's own are asked about", function()
  local _, r = setup("saltshaker")
  local function look() local l = Book.Look(r); return l and { l.name, l.icon, l.ask } end
  r.name = "Profession cooldown ready (2)"
  H.eq(look(), { "Salt Shaker ready", "INV_Misc_Dust_01", false })
  r.name, r.icon = "Salt Shaker ready", "INV_Misc_Dust_01"
  H.eq(look(), nil, "nothing to change")
  r.timer = "mooncloth"
  H.eq(look(), { "Mooncloth ready", "INV_Fabric_MoonRag_01", false })
  r.name = "My salt"
  H.eq(look()[3], true)
  r.name, r.icon = "Salt Shaker ready", "INV_Sword_04"
  H.eq(look()[3], true, "an icon of one's own")
  r.timer = nil
  H.eq(look(), nil, "hours after Done keep what is there")
  for _, def in ipairs(CD.LIST) do
    local name, icon = CD.Look(def.key)
    H.eq({ #name <= Book.NAME_MAX, ns.Icons.Get(icon) ~= nil }, { true, true }, def.key)
  end
end)
H.test("hours after Done keep working, and the Timer is saved beside them", function()
  local store, r, s, opt, db = setup(nil)
  r.hours = 72
  CD.Learn(store, "A", "saltshaker", has(0), T, true)
  Due.Done(s, T)
  H.eq({ Due.IsDue(r, s, T + 71 * HOUR, opt), Due.IsDue(r, s, T + 72 * HOUR, opt) }, { false, true })
  H.eq(Book.Set(db, r, "timer", "nonsense", T), false)
  H.eq(Book.Set(db, r, "timer", "saltshaker", T), true)
  db = Book.Open(db)
  H.eq({ db.reminders[1].every, db.reminders[1].timer, db.reminders[1].hours }, { "after", "saltshaker", 72 })
  H.eq(db.cooldowns.A.saltshaker.readyAt, T)
  H.eq(Book.Set(db, db.reminders[1], "timer", "hours", T), true)
  H.eq(db.reminders[1].timer, nil)
  H.eq(Book.Open({ reminders = { { id = 1, every = "after", timer = 5 } }, cooldowns = { A = { x = 1, mooncloth = {} } } }).cooldowns, { A = {} })
end)
