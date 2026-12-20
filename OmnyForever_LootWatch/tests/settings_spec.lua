local H = require("harness")
local ns = H.loadCore()
local Settings = ns.Settings
print("Settings")

local function place(db) return { db.enabled, db.point, db.relPoint, db.x, db.y } end

H.test("a new account gets the defaults: off, the Popup at the top, everything shown", function()
  local db = Settings.Open(nil)
  H.eq(place(db), { false, "TOP", "TOP", 0, -160 })
  H.eq({ db.joinPopup, db.sound, db.chat }, { true, true, true })
  H.eq(db.react, {
    method = {
      masterlooter = "alarm", needbeforegreed = "alarm", freeforall = "alarm",
      roundrobin = "alarm", personal = "popup", group = "popup",
    },
    looter = "popup", thresholdUp = "alarm", thresholdDown = "popup",
  })
end)

H.test("an update keeps what was saved and adds the new fields", function()
  local db = Settings.Open({ enabled = true, point = "CENTER", relPoint = "CENTER", x = 12.5, y = 40 })
  H.eq(place(db), { true, "CENTER", "CENTER", 12.5, 40 })
  H.eq({ db.joinPopup, db.sound, db.chat, db.react.looter }, { true, true, true, "popup" })
end)

H.test("saved options and Reactions stay", function()
  local db = Settings.Open({ enabled = true, joinPopup = false, sound = false, chat = false,
    react = { method = { group = "off", personal = "popup" }, looter = "off", thresholdUp = "popup" } })
  H.eq({ db.joinPopup, db.sound, db.chat }, { false, false, false })
  H.eq({ db.react.method.group, db.react.method.personal, db.react.method.masterlooter },
    { "off", "popup", "alarm" })
  H.eq({ db.react.looter, db.react.thresholdUp, db.react.thresholdDown }, { "off", "popup", "popup" })
end)

H.test("junk gets the default", function()
  local db = Settings.Open({ enabled = "yes", sound = 1, point = "NOWHERE", relPoint = "TOP", x = 0, y = 0,
    react = { method = { group = "loud" }, looter = 7 } })
  H.eq(place(db), { false, "TOP", "TOP", 0, -160 })
  H.eq({ db.sound, db.react.method.group, db.react.looter }, { true, "popup", "popup" })
  H.eq(Settings.Open({ react = "x" }).react.thresholdDown, "popup")
end)

H.test("Reset position keeps everything else", function()
  local db = Settings.Open({ enabled = true, chat = false, point = "LEFT", relPoint = "LEFT", x = 5, y = 5 })
  Settings.ResetPlace(db)
  H.eq(place(db), { true, "TOP", "TOP", 0, -160 })
  H.eq(db.chat, false)
end)
