-- InstaYoink: wiring. InstaYoinkDB, the Yoink of each loot window (from
-- LOOT_READY to LOOT_CLOSED), /yoink.
--
-- A Yoink: the loot window is hidden, every slot that is not Left Behind is
-- looted, last to first, and the window is read again every RECHECK seconds
-- (ROUNDS reads in all) for slots that lag. The window shows as soon as
-- anything is Left Behind, after the last read when it is still open, and
-- whenever something goes wrong: it is never left hidden.
local _, ns = ...

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("InstaYoink", "7c8cff")

OmnyForever.RegisterModule({
  key = "InstaYoink", name = "InstaYoink", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
})

local Game, Rules, Pass, LootWindow = ns.Game, ns.Rules, ns.Pass, ns.LootWindow

local RECHECK = 0.25 -- seconds between two reads of the open window
local ROUNDS = 5 -- reads per window, the first at once
local SAME_WINDOW = 1 -- seconds: LOOT_READY / LOOT_OPENED within this of a window's start are that window

-- The open loot window: { event, yoink, pass, rounds, bagsFull, slots, plan,
-- revealed, finished, at, error }. While it is not finished, or for
-- SAME_WINDOW seconds after it started, another LOOT_READY or LOOT_OPENED is
-- the same window; after that (its reads are over, or it was not Yoinked) a
-- new one may start even if LOOT_CLOSED never came.
local window
local last -- the last window, for /yoink debug
local warned -- an error was said in chat (once per session)

-- Settings ------------------------------------------------------------------------------

function App.Settings() return App.settings end

function App.SetFastLoot(on)
  if App.settings then App.settings:SetFastLoot(on) end
  ns.Tab.Refresh()
end

function App.SetBoP(mode)
  if App.settings then App.settings:SetBoP(mode) end
  ns.Tab.Refresh()
end

-- The Re-check timer: our own OnUpdate, one step waiting at a time (Forever
-- may run C_Timer callbacks of the same delay out of order).
local ticker = CreateFrame("Frame")
local due, step
ticker:Hide()
ticker:SetScript("OnUpdate", function(self, elapsed)
  due = due - elapsed
  if due > 0 then return end
  local fn = step
  step = nil
  self:Hide()
  if fn then fn() end
end)
local function after(seconds, fn)
  due, step = seconds, fn
  ticker:Show()
end
local function cancel()
  step = nil
  ticker:Hide()
end

-- Yoink ---------------------------------------------------------------------------------

local function reveal(w)
  w.revealed = true
  LootWindow.Show()
end

-- Something failed: the window shows, the error is kept for /yoink debug
-- and said in chat once.
local function failed(w, err)
  if w then w.error, w.finished = tostring(err), true end
  pcall(LootWindow.Show)
  if not warned then
    warned = true
    App.Print("something went wrong, the loot window is shown as usual (/yoink debug): " .. tostring(err))
  end
end

local function context(w)
  local settings = App.settings
  return {
    bop = settings:BoP(), inGroup = Game.InGroup(), master = Game.MasterLoot(),
    threshold = Game.LootThreshold(), bagsFull = w.bagsFull,
  }
end

local function round()
  local w = window
  if not (w and w.yoink) then return end
  w.rounds = w.rounds + 1
  local ok, err = pcall(function()
    local slots = Game.Slots()
    local plan = w.pass:Round(slots, context(w))
    w.slots, w.plan = slots, plan
    for _, i in ipairs(plan.take) do Game.LootSlot(i) end
    if plan.reveal then reveal(w) end
  end)
  if not ok then return failed(w, err) end
  if window ~= w then return end -- the window closed while looting
  if w.rounds >= ROUNDS then
    w.finished = true
    reveal(w)
  else
    after(RECHECK, round)
  end
end

-- A loot window opened (LOOT_READY or LOOT_OPENED, whichever comes first).
local function opened(event, autoLoot)
  local now = Game.Now()
  if not App.settings then return end
  if window and (not window.finished or (now and window.at and now - window.at < SAME_WINDOW)) then return end
  cancel()
  local w = { event = event, autoLoot = autoLoot, pass = Pass.New(), rounds = 0, bagsFull = false, at = now }
  window, last = w, w
  w.autoLootDefault, w.modifierDown = Game.AutoLootDefault(), Game.ModifierDown()
  w.yoink = Rules.Gate(App.settings:FastLoot(), w.autoLootDefault, w.modifierDown)
  if not w.yoink then
    w.finished = true
    return
  end
  w.hidden = LootWindow.Hide()
  round()
end

local function closed()
  window = nil
  cancel()
  LootWindow.Show()
end

local frame = CreateFrame("Frame")
local registered = Game.Watch(frame)
frame:SetScript("OnEvent", function(_, event, ...)
  local ok, err = pcall(function(...)
    if event == "PLAYER_LOGIN" then
      if type(InstaYoinkDB) ~= "table" then InstaYoinkDB = {} end
      App.settings = ns.Settings.Open(InstaYoinkDB)
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
      opened(event, ...)
    elseif event == "LOOT_CLOSED" then
      closed()
    elseif event == "UI_ERROR_MESSAGE" then
      if window and window.yoink and Rules.BagFull(Game.MessageText(...), Game.BagTexts()) then window.bagsFull = true end
    end
  end, ...)
  if not ok then failed(window, err) end
end)

-- /yoink debug --------------------------------------------------------------------------

local function slotText(s, plan)
  local reason
  for _, l in ipairs(plan and plan.left or {}) do if l.slot == s.slot then reason = l.reason end end
  for _, i in ipairs(plan and plan.wait or {}) do if i == s.slot then reason = "locked" end end
  return string.format("    slot %d: %s %s, quality %s, bind %s, quest %s, locked %s -> %s", s.slot, s.kind,
    s.link or s.name or "?", Game.Text(s.quality), Game.Text(s.bind), tostring(s.quest), tostring(s.locked),
    ns.Text.Reason(reason))
end

local function debugDump()
  App.Print("debug")
  local settings = App.settings
  local key = Game.ModifierKey()
  print("  auto-loot (autoLootDefault) = " .. Game.Text(Game.AutoLootDefault()) .. ", modifier = " .. Game.Text(key)
    .. " (" .. ns.Text.Modifier(key) .. "), held now = " .. tostring(Game.ModifierDown()))
  if settings then
    print("  Fast Loot = " .. tostring(settings:FastLoot()) .. ", BoP = " .. settings:BoP())
  end
  print("  in a group = " .. tostring(Game.InGroup()) .. ", loot method = " .. Game.Text(Game.LootMethod())
    .. " (master loot " .. tostring(Game.MasterLoot()) .. "), threshold = " .. Game.Text(Game.LootThreshold()))
  print("  " .. ns.Text.Detected("Auctionator", Game.Loaded("Auctionator")) .. ", "
    .. ns.Text.Detected("DustBuster", Game.Loaded("OmnyForever_DustBuster")))
  print("  LootFrame = " .. (type(_G.LootFrame) == "table" and "there" or "missing")
    .. ", hidden by InstaYoink = " .. tostring(LootWindow.Hidden()))
  local missing = {}
  for _, event in ipairs(Game.EVENTS) do
    if not registered[event] then missing[#missing + 1] = event end
  end
  print("  events the client does not know = " .. (#missing > 0 and table.concat(missing, ", ") or "none"))
  if not last then
    print("  no loot window since the last reload")
    return
  end
  print(string.format("  last window: %s (autoLoot %s), auto-loot %s, modifier %s -> %s", last.event,
    Game.Text(last.autoLoot), Game.Text(last.autoLootDefault), tostring(last.modifierDown),
    last.yoink and "Yoinked" or "not Yoinked"))
  if last.yoink then
    print(string.format("  reads %d, hidden %s, shown %s, bags full %s%s", last.rounds, tostring(last.hidden),
      tostring(last.revealed == true), tostring(last.bagsFull), last.error and (", error: " .. last.error) or ""))
    for _, s in ipairs(last.slots or {}) do print(slotText(s, last.plan)) end
  end
end

-- Slash command -------------------------------------------------------------------------

SLASH_INSTAYOINK1, SLASH_INSTAYOINK2 = "/yoink", "/iy"
SlashCmdList.INSTAYOINK = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then OmnyForever.OpenHub("InstaYoink")
  elseif cmd == "debug" then debugDump()
  else App.Print("/yoink - open the InstaYoink tab, /yoink debug - what the client says about looting") end
end
