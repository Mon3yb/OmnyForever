-- Omny Forever: wiring. OmnyForeverDB, the Minimap Button at login, /omny.
local _, ns = ...

local Core = OmnyForever
local Print = Core.Printer("Omny Forever", "8cd3f5")

local DEFAULT_ANGLE = 225 -- lower left

-- OmnyForeverDB (per account): { minimap = { angle }, hub = { point, relPoint, x, y },
--   whatsNew = { auto, seen = { [Module key] = version } } }
local function loadDB(db)
  if type(db) ~= "table" then db = {} end
  if type(db.minimap) ~= "table" then db.minimap = {} end
  db.minimap.angle = tonumber(db.minimap.angle) or DEFAULT_ANGLE
  if type(db.whatsNew) ~= "table" then db.whatsNew = {} end
  if type(db.whatsNew.auto) ~= "boolean" then db.whatsNew.auto = true end
  if type(db.whatsNew.seen) ~= "table" then db.whatsNew.seen = nil end
  return db
end

-- SavedVariables are in place by PLAYER_LOGIN; the Hub cannot open before.
-- ns.WhatsNew is a new file: missing after an update until the client restarts
-- (as with Core.Debug), so this file and the Overview do without it until then.
local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function()
  local fresh = type(OmnyForeverDB) ~= "table"
  OmnyForeverDB = loadDB(OmnyForeverDB)
  ns.MinimapButton.Init()
  if ns.WhatsNew then ns.WhatsNew.Init(OmnyForeverDB.whatsNew, fresh) end
end)
frame:RegisterEvent("PLAYER_LOGIN")

-- /omny debug: what the client's AddOn API offers and answers for the group.
local function debugLines(print)
  local installed = ns.AddOns.Installed()
  local rows = ns.Status.Overview(installed, Core.Modules())
  -- The Modules and every requirement they name, in full.
  local names, seen = {}, {}
  local function add(name)
    if not seen[name:lower()] then seen[name:lower()] = true; names[#names + 1] = name end
  end
  for _, row in ipairs(rows) do add(row.name) end
  for _, addOn in ipairs(installed) do
    if seen[addOn.name:lower()] then
      for _, dep in ipairs(addOn.deps) do add(dep) end
    end
  end
  for _, row in ipairs(ns.AddOns.DebugRows(names)) do print("  " .. row[1] .. " = " .. row[2]) end
  for _, row in ipairs(rows) do
    print(string.format("  Overview: %s = %s%s, tick %s", row.label, row.status,
      row.detail and (" (" .. row.detail .. ")") or "", row.ticked and "on" or "off"))
  end
  local registered = {}
  for _, m in ipairs(Core.Modules()) do
    registered[#registered + 1] = string.format("%s (tab %s, tooltip %s)", m.key, m.tab and "yes" or "no",
      m.tooltip and "yes" or "no")
  end
  print("  Registered Modules = " .. (#registered > 0 and table.concat(registered, ", ") or "none"))
  if ns.WhatsNew then ns.WhatsNew.DebugLines(print) else print("  What's New = not loaded, restart the client") end
end

local function openNews()
  if ns.WhatsNew then ns.WhatsNew.Open() else Print("What's New needs a full restart of the client first.") end
end

local function debugDump() Core.Debug("Omny Forever", "OmnyForever", Print, debugLines) end

SLASH_OMNYFOREVER1 = "/omny"
SlashCmdList.OMNYFOREVER = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then Core.OpenHub()
  elseif cmd == "edit" or cmd == "unlock" then Core.OpenEditor()
  elseif cmd == "lock" then Core.CloseEditor(true)
  elseif cmd == "news" then openNews()
  elseif cmd == "debug" then debugDump()
  else Print("/omny - Hub, /omny edit - move windows, /omny lock - save layout, /omny news - what's new, /omny debug - API checks") end
end
