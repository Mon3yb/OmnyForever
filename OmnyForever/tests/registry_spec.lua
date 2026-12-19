local H = require("harness")

print("Module registration")

local ORANGE = { 1.0, 0.541, 0.165 }

H.test("a Loaded Module that registers is listed with its key, name and accent", function()
  local Core = H.loadCore()
  Core.RegisterModule({ key = "BetaCarrot", name = "BetaCarrot", accent = ORANGE })
  local modules = Core.Modules()
  H.eq(#modules, 1)
  H.eq({ modules[1].key, modules[1].name, modules[1].accent }, { "BetaCarrot", "BetaCarrot", ORANGE })
end)

H.test("Modules are listed in the order they registered", function()
  local Core = H.loadCore()
  Core.RegisterModule({ key = "BetaCarrot", name = "BetaCarrot", accent = ORANGE })
  Core.RegisterModule({ key = "UwUnravelator", name = "UwUnravelator", accent = { 1, 0.4, 0.8 } })
  H.eq({ Core.Modules()[1].key, Core.Modules()[2].key }, { "BetaCarrot", "UwUnravelator" })
end)

H.test("a key registered twice is an error naming the key", function()
  local Core = H.loadCore()
  Core.RegisterModule({ key = "BetaCarrot", name = "BetaCarrot", accent = ORANGE })
  local ok, err = pcall(Core.RegisterModule, { key = "BetaCarrot", name = "Again", accent = ORANGE })
  H.eq(ok, false)
  H.eq(tostring(err):find("BetaCarrot", 1, true) ~= nil, true, "error names the key: " .. tostring(err))
  H.eq(#Core.Modules(), 1)
end)

H.test("a window anchor reads the current DB lazily and applies a saved draft even before first show", function()
  local Core = H.loadCore()
  local db, window
  local restore = Core.RegisterWindowAnchor("Test", "hint", "Hint", ORANGE,
    function() return db end, function() return window end, 150, 30, "TOP", -60)
  local a = Core.GetAnchors()[1]
  H.eq(a.id, "Test.hint")
  H.eq(a.read(), nil)
  H.eq({ a.size() }, { 150, 30 })
  H.eq(a.default(), { point = "TOP", relPoint = "TOP", x = 0, y = -60 })
  db = {}
  a.save({ point = "LEFT", relPoint = "LEFT", x = 14, y = 22 })
  H.eq(db.hint.x, 14)
  window = { ClearAllPoints = function() end, SetClampedToScreen = function() end,
    SetPoint = function(self, point, _, rel, x, y) self.position = {point, rel, x, y} end }
  restore()
  H.eq(window.position, { "LEFT", "LEFT", 14, 22 })
  a.save(a.default())
  H.eq(window.position, { "TOP", "TOP", 0, -60 })
  table.remove(Core.GetAnchors(), 1)
  H.eq(#Core.GetAnchors(), 1)
  H.eq(pcall(Core.RegisterAnchor, a.id, a), false)
end)

H.test("a registration without key, name or accent is an error", function()
  local Core = H.loadCore()
  H.eq(pcall(Core.RegisterModule, { name = "X", accent = ORANGE }), false, "no key")
  H.eq(pcall(Core.RegisterModule, { key = "X", accent = ORANGE }), false, "no name")
  H.eq(pcall(Core.RegisterModule, { key = "X", name = "X" }), false, "no accent")
  H.eq(#Core.Modules(), 0)
end)

H.test("changing the returned list does not change the registered Modules", function()
  local Core = H.loadCore()
  Core.RegisterModule({ key = "BetaCarrot", name = "BetaCarrot", accent = ORANGE })
  table.remove(Core.Modules(), 1)
  H.eq(#Core.Modules(), 1)
end)
