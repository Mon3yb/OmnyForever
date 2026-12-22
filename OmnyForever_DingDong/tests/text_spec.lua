local H = require("harness")
local ns = H.loadCore()
local Book, Text = ns.Book, ns.Text
local CITY = { mapID = 1453, names = { "Stormwind City" } }
local opt = { reset = 0, tz = 0, later = 900, holdCombat = true }
local function clock(t) return "@" .. t end
local world = { instance = "Open world", group = "Solo", character = "A", At = function(p) return p.mapID == 1453 end }

print("Text")
H.test("the sentence", function()
  local db = Book.Open({ reminders = {} })
  local r = Book.New(db, Book.Templates(CITY, { CITY })[1])
  H.eq(Text.Sentence(r), "Every day, in Stormwind City, until the auction house is scanned.")
  Book.SetState(r, "Time", "isnot")
  Book.SetState(r, "Group", "is")
  Book.Set(db, r, "every", "days", 1)
  Book.Set(db, r, "done", "hand", 1)
  H.eq(Text.Sentence(r), "On no weekday yet, in Stormwind City, as (nothing chosen), not from 18:00 to 23:00, until you click Done.")
  Book.ToggleDay(db, r, 5, 1)
  Book.ToggleDay(db, r, 3, 1)
  Book.Set(db, r, "keep", true, 1)
  H.eq(Text.Rhythm(r), "Every Wed, Fri (stays due)")
end)
H.test("why it shows or not", function()
  local db = Book.Open({ reminders = {} })
  local r = Book.New(db, Book.Templates(CITY, { CITY })[1])
  local s = Book.Progress(db, r, "A", 0)
  local function why(w)
    local a, b = Text.Why(r, s, w or world, 1000, opt, clock)
    return a .. " | " .. b
  end
  H.eq(why(), "Due here | Due here now.")
  H.eq(why({ At = function() return false end }), "Waiting | Due, but the place does not match.")
  ns.Due.Later(s, 1000, opt)
  H.eq(why(), "Later | Shows again @1900.")
  ns.Due.Done(s, 1000)
  H.eq(why(), "Done | Done. Due again @86400.")
  Book.Set(db, r, "every", "once", 0)
  H.eq(why(), "Done | Done @1000.")
  Book.Set(db, r, "every", "days", 0)
  H.eq(why(), "Never | Pick at least one weekday.")
  Book.Set(db, r, "on", false)
  H.eq(why(), "Off | Switched off.")
end)
H.test("a weekday that was missed is not done", function()
  local db = Book.Open({ reminders = {} })
  local r = Book.New(db, { name = "X", every = "days", days = { 4 } }) -- epoch day 0 is a Thursday
  local s = Book.Progress(db, r, "A", 0)
  ns.Due.Done(s, 1000)
  H.eq((Text.Why(r, s, world, 2000, opt, clock)), "Done")
  H.eq((Text.Why(r, s, world, 8 * 86400, opt, clock)), "Not today")
end)
H.test("every choice has its words", function()
  for list, names in pairs({ EVERY = Text.EVERY, DONE = Text.DONE, SHOW = Text.SHOW, SOUND = Text.SOUND, SCOPE = Text.SCOPE }) do
    for _, key in ipairs(Book[list]) do H.eq(type(names[key]), "string", list .. " " .. key) end
  end
  for _, block in ipairs(ns.Due.BLOCKS) do H.eq(type(Text.BLOCK[block]), "string", block) end
end)
