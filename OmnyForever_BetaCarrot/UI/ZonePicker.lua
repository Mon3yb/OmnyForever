-- Bind the shared picker to the current Situation.
local _, ns = ...
local UI = ns.UI
local picker = OmnyForever.NewZonePicker(UI.Style, {
  frameName = "BetaCarrotZonePicker",
  condition = function(key)
    local db = ns.App.db
    local situation = db and db.situations[key]
    return situation and situation.conditions.Place
  end,
  title = function(key) return ns.App.db.situations[key].name end,
  world = function() return ns.WoW.World() end,
  toggle = function(key, entry) ns.Settings.ToggleValue(ns.App.db, key, "Place", entry) end,
  add = function(key, entry) return ns.Settings.AddPlace(ns.App.db, key, entry) end,
  edited = function() UI.Edited() end,
})
for name, fn in pairs(picker) do UI[name] = fn end
