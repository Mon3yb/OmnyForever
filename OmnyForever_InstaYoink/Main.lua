-- InstaYoink: wiring. InstaYoinkDB, the Yoink of each loot window (from
-- LOOT_READY to LOOT_CLOSED), the Feed (chat messages in, Toasts out with
-- their vendor and auction price and DustBuster's Verdict; a BoP hint for a
-- BoP Left Behind), Always Yoink (the list, the BoP items recently Left
-- Behind, the bags for the tab's picker), /yoink.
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
  status = "Auto-loot and notifications   /yoink",
  action = { label = "Test feed", onClick = function() App.Test() end },
  key = "InstaYoink", name = "InstaYoink", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
})

local Game, Rules, Pass, LootWindow, Auction, Dust = ns.Game, ns.Rules, ns.Pass, ns.LootWindow, ns.Auction, ns.Dust
local feed = ns.Feed.New()
local recent = ns.Always.Recent.New() -- the BoP items recently Left Behind (this session)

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

-- Always Yoink ----------------------------------------------------------------------------

-- An item as chat names it: its link, else its name, else the link it was
-- given (`given`, a text holding one), else "item <id>".
local function itemText(id, given)
  local name, _, link = Game.ItemDisplay(id)
  local typed = type(given) == "string" and given:match("|c%x+|Hitem:.-|h|r") or nil
  return link or name or typed or ("item " .. tostring(id))
end

-- The item ID a text names: an item link (shift-click), an item ID, or the
-- name of an item the client has cached; nil for none.
local function idOf(text)
  if type(text) == "number" then return text end
  local id = ns.Always.ParseID(text)
  if not id and type(text) == "string" and text:match("%S") then id = Game.ItemByName(text:match("^%s*(.-)%s*$")) end
  return id
end

local function notFound(text)
  App.Print("No item found for '" .. tostring(text) .. "'. Shift-click it into /yoink always, type its item ID, "
    .. "or pick it in the tab (/yoink tab).")
end

-- The Always Yoink list (item IDs) and the BoP items recently Left Behind
-- ({ id, link }, newest first).
function App.AlwaysList() return App.settings and App.settings:Always() or {} end
function App.IsAlways(id) return App.settings ~= nil and App.settings:IsAlways(id) end
function App.Recent() return recent:List() end

-- What the tab's picker offers: the recent ones not on the list yet, and
-- the items in the bags that are not on it (item IDs, BoP first; `bopOnly`:
-- only those).
function App.RecentOffered() return recent:Offered(App.settings and App.settings:AlwaysSet()) end
function App.BagCandidates(bopOnly)
  return ns.Always.Candidates(Game.BagItems(), App.settings and App.settings:AlwaysSet(), bopOnly)
end

-- Adds the item `text` names (a link, an item ID, a cached name, or an item
-- ID as a number) to the Always Yoink list; its item ID, nil when none.
function App.AddAlways(text)
  if not App.settings then return nil end
  local id = idOf(text)
  if not id then return notFound(text) end
  if App.settings:AddAlways(id) then
    App.Print("Always yoink: " .. itemText(id, text) .. " is looted from now on, also when BoP.")
  else
    App.Print(itemText(id, text) .. " is already on the Always yoink list.")
  end
  ns.Tab.Refresh()
  return id
end

-- Removes the item `text` names; whether it was on the list.
function App.RemoveAlways(text)
  if not App.settings then return false end
  local id = idOf(text)
  if not id then
    notFound(text)
    return false
  end
  local removed = App.settings:RemoveAlways(id)
  App.Print(itemText(id, text) .. (removed and " is off the Always yoink list." or " is not on the Always yoink list."))
  ns.Tab.Refresh()
  return removed
end

-- The item dragged onto the Always yoink sub-tab, if any: added.
function App.DropAlways()
  local id = Game.CursorItem()
  if not id then return end
  Game.ClearCursor()
  App.AddAlways(id)
end

-- /yoink always: the list in chat.
local function listAlways()
  local list = App.AlwaysList()
  if #list == 0 then
    App.Print("Always yoink: the list is empty. /yoink always <link|id|name> adds an item.")
    return
  end
  App.Print("Always yoink (" .. #list .. "):")
  for _, id in ipairs(list) do print("  " .. itemText(id) .. " (" .. id .. ")") end
end

-- The BoP items a Yoink round Left Behind are remembered (whatever the Feed).
local function remember(slots, plan)
  for _, l in ipairs(plan.left) do
    if l.reason == "bop" then
      for _, s in ipairs(slots) do
        if s.slot == l.slot and s.id then recent:Add({ id = s.id, link = s.link }) end
      end
    end
  end
end

-- The Feed --------------------------------------------------------------------------------

local function feedOn() return App.settings ~= nil and App.settings:Feed() end

local function itemID(link)
  return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- What item Toast t is worth at the auction house and DustBuster's Verdict,
-- as they are now: { ah (Auctionator's price for one, only for an item that
-- can be sold there), verdict }. Both read from the other AddOns at the time
-- of asking: they may be missing or load later.
local function appraise(t)
  local ah = Rules.CanSell(Game.BindType(t.link)) and Auction.Price(t.id) or nil
  return { ah = ah, verdict = Dust.Verdict(t.link or t.id, t.count) }
end

-- Every item Toast asks again (a scan, an item loaded); whether any changed.
local function reappraise(id)
  local changed, done = false, {}
  for _, t in ipairs(feed:Toasts()) do
    if t.kind == "item" and t.id and not done[t.id] and (id == nil or t.id == id) then
      done[t.id] = true
      if feed:Appraised(t.id, appraise(t)) then changed = true end
    end
  end
  return changed
end

-- An error of the Feed's (never the loot window's): kept for /yoink debug,
-- said in chat once.
local feedWarned
local function feedFailed(err)
  App.feedError = tostring(err)
  if not feedWarned then
    feedWarned = true
    App.Print("the Feed stumbled (/yoink debug): " .. App.feedError)
  end
end

-- Auctionator's scans: the Toasts' auction prices and Verdicts anew. Hooked
-- at login or, when Auctionator was not there yet, at the next Toast.
local scansHooked
local function hookScans()
  if scansHooked then return end
  scansHooked = Auction.OnUpdate(function()
    local ok, err = pcall(function() if reappraise() then ns.FeedUI.Render() end end)
    if not ok then feedFailed(err) end
  end)
end

-- A Toast for a looted item { link, id, count } (or a sample: shown whatever
-- the settings say).
local function toastItem(item, sample)
  local quality, vendor = Game.ItemInfo(item.link or item.id)
  quality = quality or ns.Feed.LinkQuality(item.link)
  if not sample and not ns.Feed.Shows(quality, App.settings:MinQuality()) then return end
  local t = feed:Item({ link = item.link, id = item.id or itemID(item.link), quality = quality, count = item.count,
    vendor = vendor })
  hookScans()
  if t.id then feed:Appraised(t.id, appraise(t)) end
  ns.FeedUI.Render()
end

-- The BoP hints of a Yoink round: one per BoP slot Left Behind (whatever its
-- quality: it is about not losing it).
local function hints(slots, plan)
  if not feedOn() then return end
  local changed = false
  for _, l in ipairs(plan.left) do
    if l.reason == "bop" then
      for _, s in ipairs(slots) do
        if s.slot == l.slot and s.kind == "item" then
          feed:Hint({ slot = s.slot, link = s.link, id = itemID(s.link),
            quality = s.quality or ns.Feed.LinkQuality(s.link) })
          changed = true
        end
      end
    end
  end
  if changed then ns.FeedUI.Render() end
end

local function chatLoot(message)
  if not feedOn() then return end
  local item = Game.LootedItem(message)
  if item then toastItem(item) end
end

local function chatMoney(message)
  if not (feedOn() and App.settings:ShowMoney()) then return end
  local copper = Game.LootedMoney(message)
  if copper and copper > 0 then
    feed:Money(copper)
    ns.FeedUI.Render()
  end
end

-- The client now knows item `id`: a Toast waiting for its vendor price gets
-- it, and its auction price and Verdict are asked again (DustBuster needs
-- the item loaded; it may also have loaded since).
local function itemInfo(id, success)
  if type(id) ~= "number" or Game.IsSecret(id) then return end
  local changed = false
  for _, t in ipairs(feed:Toasts()) do
    if t.id == id and t.kind == "item" and t.vendor == nil then
      local _, vendor = Game.ItemInfo(t.link or id)
      changed = feed:Price(id, vendor)
      break
    end
  end
  if reappraise(id) then changed = true end
  if changed then ns.FeedUI.Render() end
  -- Its name on the list, its bind type in the picker. Not for an item the
  -- client could not load: showing it would ask again, frame after frame.
  if success ~= false then ns.Tab.ItemsChanged() end
end

local function slotTaken(slot)
  if type(slot) ~= "number" or Game.IsSecret(slot) then return end
  feed:Taken(slot)
  ns.FeedUI.Render()
end

function App.SetFeed(on)
  if App.settings then App.settings:SetFeed(on) end
  if not on then
    feed:Clear()
    ns.FeedUI.Render()
  end
  ns.Tab.Refresh()
end

function App.SetShowMoney(on)
  if App.settings then App.settings:SetShowMoney(on) end
  ns.Tab.Refresh()
end

-- The prices a Toast shows ("vendor", "ah", "both") and the Verdict chip.
function App.SetPrices(mode)
  if App.settings then App.settings:SetPrices(mode) end
  ns.FeedUI.Render()
  ns.Tab.Refresh()
end

function App.SetChip(on)
  if App.settings then App.settings:SetChip(on) end
  ns.FeedUI.Render()
  ns.Tab.Refresh()
end

function App.SetMinQuality(q)
  if App.settings then App.settings:SetMinQuality(q) end
  ns.Tab.Refresh()
end

-- The Core's layout editor (Edit layout), when this Core has one.
local function editor()
  local core = OmnyForever
  if core and core.OpenEditor and core.CloseEditor and core.IsEditing then return core end
end

-- Unlock opens the Core's layout editor with the Feed selected (the same
-- editor as Move... and /omny edit); Lock saves it. A Core without the
-- editor: the Feed's own mover.
function App.SetUnlocked(on)
  local core = editor()
  if core then
    if on then core.OpenEditor(ns.FeedUI.ANCHOR)
    elseif core.IsEditing() then core.CloseEditor(true) end
  else
    ns.FeedUI.SetUnlocked(on)
  end
  ns.Tab.Refresh()
end
function App.Unlocked()
  local core = editor()
  if core then return core.IsEditing() == true end
  return ns.FeedUI.Unlocked()
end

function App.SavePosition(point, relPoint, x, y)
  if App.settings then App.settings:SetPosition(point, relPoint, x, y) end
end

function App.ResetPosition()
  if App.settings then App.settings:ResetPosition() end
  ns.FeedUI.Place()
end

-- The Feed look ----------------------------------------------------------------------------

-- The look now (Settings.Look; the defaults before login).
function App.Look() return App.settings and App.settings:Look() or ns.Settings.LOOK_DEFAULTS end

-- The look goes to the Feed (its Toast time and Max Toasts) and its frame,
-- at once; while the tab's Feed look sub-tab is open an empty Feed shows
-- the samples again, to see it.
local function applyLook()
  local look = App.Look()
  feed:SetLife(look.life)
  feed:SetMax(look.maxToasts)
  ns.FeedUI.ApplyLook(look)
  if ns.Tab.LookShown() then App.Preview() end
  ns.Tab.Refresh()
end

function App.SetLook(key, value)
  if App.settings and App.settings:SetLook(key, value) then applyLook() end
end

function App.StepLook(key, dir)
  if App.settings and App.settings:StepLook(key, dir) then applyLook() end
end

function App.ResetLook()
  if not App.settings then return end
  App.settings:ResetLook()
  applyLook()
end

-- Sample Toasts (/yoink test, the tab's Test button): items, a Merge, money
-- and a BoP hint that goes by itself.
local SAMPLES = {
  { link = "|cffffffff|Hitem:2589::::::::::::|h[Linen Cloth]|h|r", count = 2 },
  { link = "|cff9d9d9d|Hitem:3300::::::::::::|h[Rabbit's Foot]|h|r", count = 1 },
  { link = "|cff1eff00|Hitem:7909::::::::::::|h[Aquamarine]|h|r", count = 1 },
  { link = "|cffffffff|Hitem:2589::::::::::::|h[Linen Cloth]|h|r", count = 3 },
}
function App.Test()
  if not App.settings then return end
  for _, item in ipairs(SAMPLES) do toastItem(item, true) end
  feed:Money(12345)
  local hoj = "|cff0070dd|Hitem:11815::::::::::::|h[Hand of Justice]|h|r"
  feed:Hint({ link = hoj, id = 11815, quality = 3, life = feed:Life() }) -- goes by itself after the Toast time
  ns.FeedUI.Render()
end

-- The samples, when the Feed shows nothing (the Feed look sub-tab: to see it).
function App.Preview()
  if #feed:Toasts() == 0 then App.Test() end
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
    threshold = Game.LootThreshold(), bagsFull = w.bagsFull, always = settings:AlwaysSet(),
  }
end

local function round()
  local w = window
  if not (w and w.yoink) then return end
  w.rounds = w.rounds + 1
  local ok, err = pcall(function()
    local slots = Game.Slots()
    local ctx = context(w)
    local plan = w.pass:Round(slots, ctx)
    w.slots, w.plan, w.ctx = slots, plan, ctx
    for _, i in ipairs(plan.take) do Game.LootSlot(i) end
    if plan.reveal then reveal(w) end
    local okHints, errHints = pcall(hints, slots, plan) -- the Feed never stops a Yoink
    if not okHints then w.feedError = tostring(errHints) end
    local okRecent, errRecent = pcall(remember, slots, plan) -- nor does Always Yoink
    if okRecent then
      if plan.reveal then pcall(ns.Tab.Refresh) end
    else
      w.feedError = tostring(errRecent)
    end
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
  feed:Closed() -- hints of a window whose LOOT_CLOSED never came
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
  feed:Closed()
  ns.FeedUI.Render()
end

local frame = CreateFrame("Frame")
local registered = Game.Watch(frame)
-- The Feed's events: an error there is the Feed's alone (never the loot window's).
local FEED_EVENTS = {
  CHAT_MSG_LOOT = chatLoot, CHAT_MSG_MONEY = chatMoney, LOOT_SLOT_CLEARED = slotTaken,
  GET_ITEM_INFO_RECEIVED = itemInfo,
  BAG_UPDATE_DELAYED = function() ns.Tab.ItemsChanged() end, -- the picker shows the bags
}
frame:SetScript("OnEvent", function(_, event, ...)
  if FEED_EVENTS[event] then
    local ok, err = pcall(FEED_EVENTS[event], ...)
    if not ok then feedFailed(err) end
    return
  end
  local ok, err = pcall(function(...)
    if event == "PLAYER_LOGIN" then
      if type(InstaYoinkDB) ~= "table" then InstaYoinkDB = {} end
      App.settings = ns.Settings.Open(InstaYoinkDB)
      local look = App.settings:Look()
      feed:SetLife(look.life)
      feed:SetMax(look.maxToasts)
      ns.FeedUI.ApplyLook(look) -- before Create: it builds the frame by the look
      ns.FeedUI.Create(feed)
      hookScans()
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

local function slotText(s, plan, ctx)
  local reason
  for _, l in ipairs(plan and plan.left or {}) do if l.slot == s.slot then reason = l.reason end end
  for _, i in ipairs(plan and plan.wait or {}) do if i == s.slot then reason = "locked" end end
  if not reason and ctx and Rules.AlwaysYoinked(s, ctx) then reason = "always" end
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
    local p = settings:Position()
    print("  Feed = " .. tostring(settings:Feed()) .. ", minimum quality = " .. settings:MinQuality() .. ", money = "
      .. tostring(settings:ShowMoney()) .. ", Toasts = " .. #feed:Toasts() .. ", unlocked = " .. tostring(App.Unlocked())
      .. ", place = " .. (p and string.format("%s %s %.0f %.0f", p.point, p.relPoint, p.x, p.y) or "default")
      .. (App.feedError and (", error: " .. App.feedError) or ""))
    print("  prices = " .. settings:Prices() .. ", Verdict chip = " .. tostring(settings:Chip()))
    local look = settings:Look()
    print(string.format("  look: scale %.2f, background %.2f, width %d, Toast time %d s, max %d, grow %s, icons %s, "
      .. "price line %s, strata %s", look.scale, look.opacity, look.width, look.life, look.maxToasts, look.grow,
      tostring(look.icons), tostring(look.priceLine), tostring(look.strata)))
    print("  sub-tab = " .. ns.Tab.View() .. ", items in the bags = " .. #Game.BagItems())
    print("  Always yoink = " .. #settings:Always() .. " items, recently left behind = " .. #recent:List())
  end
  print("  in a group = " .. tostring(Game.InGroup()) .. ", loot method = " .. Game.Text(Game.LootMethod())
    .. " (master loot " .. tostring(Game.MasterLoot()) .. "), threshold = " .. Game.Text(Game.LootThreshold()))
  print("  " .. ns.Text.Detected("Auctionator", Game.Loaded("Auctionator")) .. ", "
    .. ns.Text.Detected("DustBuster", Game.Loaded("OmnyForever_DustBuster")))
  print("  Auctionator.API.v1 = " .. (Auction.Available() and "present" or "missing") .. " (scans heard: "
    .. tostring(scansHooked == true) .. "), OmnyForever_DustBuster.VerdictFor = "
    .. (Dust.Available() and "present" or "missing"))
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
      tostring(last.revealed == true), tostring(last.bagsFull), last.error and (", error: " .. last.error) or "")
      .. (last.feedError and (", hint error: " .. last.feedError) or ""))
    for _, s in ipairs(last.slots or {}) do print(slotText(s, last.plan, last.ctx)) end
  end
end

-- Slash command -------------------------------------------------------------------------

SLASH_INSTAYOINK1, SLASH_INSTAYOINK2 = "/yoink", "/iy"
-- /yoink always [remove] <link|id|name>: the rest keeps its case (names, links).
local function always(rest)
  if rest == "" then return listAlways() end
  local sub, arg = rest:match("^(%S+)%s*(.-)$")
  if sub:lower() == "remove" then
    if arg == "" then return App.Print("/yoink always remove <link|id|name>") end
    return App.RemoveAlways(arg)
  end
  App.AddAlways(rest)
end

-- Opens the Hub on InstaYoink's tab, on its sub-tab `view` ("loot", "feed",
-- "look", "always").
local function openTab(view)
  ns.Tab.Show(view) -- before the Hub opens: the Feed look's samples only show when it is the one
  OmnyForever.OpenHub("InstaYoink")
  ns.Tab.Refresh()
end

SlashCmdList.INSTAYOINK = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then openTab("loot")
  elseif cmd == "tab" then openTab("always")
  elseif cmd == "always" then always(rest)
  elseif cmd == "debug" then debugDump()
  elseif cmd == "test" then App.Test()
  elseif cmd == "look" then openTab("look")
  elseif cmd == "feed" then openTab("feed")
  else
    App.Print("/yoink - open the InstaYoink tab, /yoink feed - its Feed settings, /yoink look - the Feed's look "
      .. "(scale, width, time, strata...), /yoink tab - the Always yoink list and its picker, /yoink always [remove] "
      .. "<link|id|name> - BoP items looted anyway (no name: the list), /yoink test - sample Toasts in the Feed, "
      .. "/yoink debug - what the client says about looting")
  end
end
