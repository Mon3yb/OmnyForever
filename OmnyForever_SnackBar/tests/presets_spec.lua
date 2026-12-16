-- Presets: ready lists per class and spec.
local H = require("harness")
local ns = H.loadCore()
local Presets, Snacks = ns.Presets, ns.Snacks

print("Presets")

H.test("every Preset has a known class, a spec, at most MAX item IDs, each once", function()
  for _, p in ipairs(Presets.LIST) do
    H.eq(Presets.CLASS_NAMES[p.class] ~= nil and type(p.spec) == "string", true, tostring(p.spec))
    for _, list in ipairs({ p.raid, p.dungeon or {} }) do
      local seen = {}
      H.eq(#list <= Snacks.MAX, true, p.spec .. " too long")
      for _, id in ipairs(list) do
        H.eq(type(id) == "number" and id > 0 and not seen[id], true, p.spec .. ": " .. tostring(id))
        seen[id] = true
      end
    end
  end
end)

H.test("every class has Presets; the player's class comes first in the menu", function()
  for _, c in ipairs(Presets.CLASS_ORDER) do H.eq(#Presets.ForClass(c) > 0, true, c) end
  H.eq(Presets.Classes("SHAMAN")[1], "SHAMAN")
  H.eq(#Presets.Classes("SHAMAN"), 9)
  H.eq(Presets.Classes(nil)[1], "WARRIOR")
end)

H.test("finding a Preset and its lists", function()
  local p = Presets.Find("shaman", "enhancement")
  H.eq(p.spec, "Enhancement")
  H.eq(Presets.Find("HUNTER", "beastmastery").spec, "Beast Mastery")
  H.eq(Presets.Find("druid", "feral dps").spec, "Feral DPS")
  H.eq(Presets.Find("mage", "nope"), nil)
  local ids, title = Presets.Items(p, "dungeon")
  H.eq({ #ids, title }, { 5, "Enhancement Dungeon" })
  H.eq(select(2, Presets.Items(p, "raid")), "Enhancement Raid")
  H.eq(#Presets.Items(Presets.Find("mage", "frost"), "dungeon"), 6)
end)

H.test("a Setup from a Preset: on top, unique name, Default's Layout, no Conditions", function()
  local store = Snacks.Open({})
  store:Add("Omny", 13510)
  store:SetSetupSetting("Omny", 1, "layout", "stacked")
  local p = Presets.Find("shaman", "enhancement")
  local ids, title = Presets.Items(p, "raid")
  H.eq(store:NewSetupWith("Omny", title, ids), 1)
  local s = store:Setups("Omny")[1]
  H.eq({ s.name, #s.snacks, s.layout, next(s.conditions) }, { "Enhancement Raid", 12, "stacked", nil })
  store:NewSetupWith("Omny", title, { 1, 1, 2 })
  H.eq({ store:Setups("Omny")[1].name, #store:Setups("Omny")[1].snacks }, { "Enhancement Raid 2", 2 })
end)

H.test("every Preset has a Raid and a Dungeon list", function()
  for _, p in ipairs(Presets.LIST) do
    H.eq(#p.raid > 0 and p.dungeon ~= nil and #p.dungeon > 0, true, p.class .. " " .. p.spec)
  end
end)
