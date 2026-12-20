-- LootWatch: wiring. LootWatchDB, the group events, the Popup, /lw.
local _, ns = ...

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("LootWatch", "e0a458")

-- A Loaded Module of Omny Forever with its Module Tab and its section in the
-- Minimap Button tooltip (UI/Tab.lua).
OmnyForever.RegisterModule({
  key = "LootWatch", name = "LootWatch", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build, tooltip = ns.Tab.Tooltip,
})

local Rules, Watch, Settings, Game, Popup = ns.Rules, ns.Watch, ns.Settings, ns.Game, ns.Popup

Rules.SetQuality(Game.Quality)

local watch = Watch.New()
-- True while the stand-alone LootWatch is loaded too: this Module then shows
-- nothing, so no Popup comes twice.
local quiet = false

-- Whether LootWatch watches the Loot Rules now.
function App.Enabled()
  return App.db ~= nil and App.db.enabled and not quiet
end

function App.StandAlone()
  return quiet
end

-- The Popup was dragged: keep its place.
function App.SavePlace(point, relPoint, x, y)
  if not App.db then return end
  App.db.point, App.db.relPoint, App.db.x, App.db.y = point, relPoint, x, y
end

function App.ResetPlace()
  if not App.db then return end
  Settings.ResetPlace(App.db)
  Popup.Place(App.db)
end

-- The group's Loot Rules as text: the rules, "Not in a group" or why none can be read.
function App.CurrentText()
  if not Game.InGroup() then return "Not in a group" end
  local rules = Game.LootRules()
  if not rules then return "The client gives no loot method (/lw debug)" end
  return Rules.Text(rules)
end

local apiWarned = false

local function check()
  if not App.Enabled() then return end
  local inGroup = Game.InGroup()
  local rules = inGroup and Game.LootRules() or nil
  if inGroup and not Game.MethodAPI() and not apiWarned then
    apiWarned = true
    App.Print("|cffff5555this client has no loot method API (neither C_PartyInfo.GetLootMethod nor GetLootMethod). "
      .. "Please report this with /lw debug.|r")
  end
  local what = watch:Update(inGroup, rules)
  if what and what.kind == "wait" then
    Game.After(1, check)
  elseif what and what.kind == "joined" then
    local db = App.db
    if db.joinPopup then Popup.Show(false, "Group loot rules", what.text, not db.sound) end
    if db.chat then App.Print(Rules.Line(what.text)) end
  elseif what and what.kind == "changed" then
    local db = App.db
    local reaction = Rules.Reaction(what.old, what.new, db.react)
    local alarm = reaction == "alarm"
    if reaction ~= "off" then
      Popup.Show(alarm, alarm and "Loot rules changed!" or "Loot rules changed", what.text, not db.sound)
      if db.chat then
        App.Print((alarm and "|cffff5555Loot rules changed:|r " or "Loot rules changed: ") .. Rules.Line(what.text))
      end
    end
  end
  ns.Tab.Refresh()
end

-- Several events come together; one check 0.3 s after the first.
local pending = false
local function queueCheck()
  if pending then return end
  pending = true
  Game.After(0.3, function()
    pending = false
    check()
  end)
end

-- On / off (the switch in the tab, /lw toggle). Switching on shows the rules
-- of the group the player is in as for a new group.
function App.SetEnabled(on)
  if not App.db then return end
  App.db.enabled = on and true or false
  watch = Watch.New()
  if App.db.enabled then queueCheck() end
  ns.Tab.Refresh()
end

-- One of the switches in the tab: "joinPopup", "sound" or "chat".
function App.SetOption(key, on)
  if not App.db then return end
  App.db[key] = on and true or false
  ns.Tab.Refresh()
end

-- A Reaction in the tab: `part` is a method key, "looter", "thresholdUp" or
-- "thresholdDown"; `reaction` one of Rules.REACTIONS.
function App.SetReaction(part, reaction)
  if not App.db then return end
  if App.db.react.method[part] ~= nil then App.db.react.method[part] = reaction
  else App.db.react[part] = reaction end
  ns.Tab.Refresh()
end

-- The previews (/lw test, /lw testwarn, the tab's buttons), with the Sound setting.
function App.PreviewJoin()
  Popup.Show(false, "Group loot rules", Rules.Text({ method = "group", threshold = 2 }), App.db and not App.db.sound)
end

function App.PreviewChange()
  Popup.Show(true, "Loot rules changed!", Rules.ChangeText({ method = "group", threshold = 2 },
    { method = "masterlooter", master = Game.PlayerName(), threshold = 2 }), App.db and not App.db.sound)
end

local frame = CreateFrame("Frame")
local registered = Game.Watch(frame)
frame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    LootWatchDB = Settings.Open(LootWatchDB)
    App.db = LootWatchDB
    Popup.Place(App.db)
    if Game.StandAloneLoaded() then
      quiet = true
      App.Print("the stand-alone LootWatch AddOn is loaded too, so this Module stays quiet. "
        .. "Disable LootWatch in the AddOn list to use this one.")
    end
    return
  end
  queueCheck()
end)

-- /lw debug -----------------------------------------------------------------------------

local function debugLines(print)
  print("  enabled = " .. tostring(App.db and App.db.enabled) .. ", stand-alone LootWatch loaded = " .. tostring(quiet))
  if App.db then
    local r = App.db.react
    local methods = {}
    for _, key in ipairs(Rules.METHODS) do methods[#methods + 1] = key .. "=" .. r.method[key] end
    print("  joinPopup = " .. tostring(App.db.joinPopup) .. ", sound = " .. tostring(App.db.sound)
      .. ", chat = " .. tostring(App.db.chat))
    print("  react: " .. table.concat(methods, ", ") .. ", looter=" .. r.looter
      .. ", thresholdUp=" .. r.thresholdUp .. ", thresholdDown=" .. r.thresholdDown)
  end
  print("  C_PartyInfo.GetLootMethod = " .. tostring(_G.C_PartyInfo ~= nil and _G.C_PartyInfo.GetLootMethod ~= nil)
    .. ", GetLootMethod = " .. tostring(_G.GetLootMethod ~= nil)
    .. ", GetLootThreshold = " .. tostring(_G.GetLootThreshold ~= nil)
    .. ", Enum.LootMethod = " .. tostring(_G.Enum ~= nil and _G.Enum.LootMethod ~= nil))
  print("  in a group = " .. tostring(Game.InGroup()))
  if Game.InGroup() then
    local ok, m, p, r = Game.RawMethod()
    print("  raw: " .. (ok and (Game.Text(m) .. ", " .. Game.Text(p) .. ", " .. Game.Text(r)) or "no answer"))
    print("  read: " .. Rules.Line(App.CurrentText()))
  end
  local last = watch:Current()
  print("  last shown: " .. (last and Rules.Line(Rules.Text(last)) or "none"))
  local missing = {}
  for _, event in ipairs(Game.EVENTS) do
    if not registered[event] then missing[#missing + 1] = event end
  end
  print("  events the client does not know = " .. (#missing > 0 and table.concat(missing, ", ") or "none"))
end

-- In the Core's Debug Window; a Core without one (before 0.4.1, fork) gets chat lines.
local function debugDump()
  if OmnyForever.Debug then return OmnyForever.Debug("LootWatch", "OmnyForever_LootWatch", App.Print, debugLines) end
  App.Print("debug")
  debugLines(print)
end

-- Slash command -------------------------------------------------------------------------

local HELP = "/lw - open the LootWatch tab, /lw test, /lw testwarn - preview the Popups, /lw status - the loot rules "
  .. "in chat, /lw reset - the Popup back to its place, /lw toggle - on or off, /lw debug - what the client says"

SLASH_OMNYLOOTWATCH1 = "/lw"
SLASH_OMNYLOOTWATCH2 = "/lootwatch"
SlashCmdList.OMNYLOOTWATCH = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then OmnyForever.OpenHub("LootWatch")
  elseif cmd == "test" then App.PreviewJoin()
  elseif cmd == "testwarn" then App.PreviewChange()
  elseif cmd == "status" then App.Print(Rules.Line(App.CurrentText()))
  elseif cmd == "debug" then debugDump()
  elseif cmd == "reset" then
    App.ResetPlace()
    App.Print("Popup position reset.")
  elseif cmd == "toggle" then
    App.SetEnabled(not (App.db and App.db.enabled))
    App.Print(App.db and App.db.enabled and "enabled." or "disabled.")
  else App.Print(HELP) end
end
