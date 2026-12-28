-- InstaYoink: wiring. InstaYoinkDB, the Yoink of each loot window (from
-- LOOT_READY to LOOT_CLOSED), the Feed (chat messages in, Toasts out with
-- their vendor and auction price and DustBuster's Verdict; a BoP hint for a
-- BoP Left Behind; looted currency, the Reals too), the item lists (Always
-- Yoink and Never Yoink, the BoP items recently Left Behind and the items
-- recently Yoinked, the bags for the tab's picker), /yoink.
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
  status = function()
    local state, yoinking = ns.Tab.State()
    return state, yoinking and ns.Style.COLOR.accent or nil
  end,
  action = { label = "Test feed", onClick = function() App.Test() end },
  key = "InstaYoink", name = "InstaYoink", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
})

local Game, Rules, Pass, LootWindow, Auction, Dust = ns.Game, ns.Rules, ns.Pass, ns.LootWindow, ns.Auction, ns.Dust
local Mail = ns.Mail
local mail -- Boss mail: the dungeons that are on and the Receipts (Mail.Open), from login on
local feed = ns.Feed.New()
local recent = ns.Always.Recent.New() -- the BoP items recently Left Behind (this session)
local yoinked = ns.Always.Recent.New() -- the items recently looted (this session), for Never Yoink's picker
local handover = ns.Feed.Handover.New() -- whether a pushed item was bought, a reward... or came out of a box
local arrivals = ns.Currency.Arrivals.New() -- currency told by chat and by its update: one Toast
local closedAt -- when the last loot window closed (a currency change just after still counts as looted)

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
local leftBehind = {} -- what the newest loot window Left Behind (Pass.Left), kept after it closed
local warned -- an error was said in chat (once per session)

-- Settings ------------------------------------------------------------------------------

function App.Settings() return App.settings end

-- Turns the game's auto-loot off while Fast Loot and Own auto-loot are both
-- on, and back as it was when either goes off (Rules.AutoLootPlan).
function App.ApplyAutoLoot()
  local settings = App.settings
  if not settings then return end
  local set, save = Rules.AutoLootPlan(settings:FastLoot(), settings:OwnLoot(), Game.AutoLootDefault(),
    settings:SavedAutoLoot())
  if set ~= nil and not Game.SetAutoLootDefault(set) then
    App.Print("could not change the game's auto-loot setting")
    return
  end
  settings:SetSavedAutoLoot(save)
end

function App.SetFastLoot(on)
  if App.settings then App.settings:SetFastLoot(on) end
  App.ApplyAutoLoot()
  ns.Tab.Refresh()
end

function App.SetOwnLoot(on)
  if App.settings then App.settings:SetOwnLoot(on) end
  App.ApplyAutoLoot()
  ns.Tab.Refresh()
end

function App.SetBoP(mode)
  if App.settings then App.settings:SetBoP(mode) end
  ns.Tab.Refresh()
end

-- The item lists --------------------------------------------------------------------------
-- "always" (Always Yoink: BoP items looted anyway) and "never" (Never Yoink:
-- never auto-looted; it wins over Always Yoink). An item is on one at most.

local LIST_NAMES = { always = "Always yoink", never = "Never yoink" }
App.LIST_NAMES = LIST_NAMES
local function listKind(kind) return kind == "never" and "never" or "always" end

-- An item as chat names it: its link, else its name, else the link it was
-- given (`given`, a text holding one), else "item <id>".
local function itemText(id, given)
  local name, _, link = Game.ItemDisplay(id)
  local typed = type(given) == "string" and given:match("|c[^|]*|Hitem:.-|h|r") or nil
  return link or name or typed or ("item " .. tostring(id))
end

-- What `text` names, checked (Always.Read; a name looked up in the client):
-- { id, how, known (the client knows the item) } or { error, typed }.
local function resolve(text)
  local read = ns.Always.Read(text)
  if read.name then
    local id = Game.ItemByName(read.name)
    if not id then return { error = "notfound", typed = read.name } end
    return { id = id, how = "name", known = true }
  end
  if read.id then read.known = Game.ItemDisplay(read.id) ~= nil end
  read.typed = type(text) == "string" and text:match("^%s*(.-)%s*$") or tostring(text)
  return read
end

-- The words for what is wrong with what was typed (Always.Read's error).
local function readError(err, typed)
  if err == "empty" then return "Type an item name or item ID, paste an item link, or drag an item here." end
  if err == "currency" then return "That is a currency, not an item: only items go on a list." end
  if err == "link" then return "That link is not an item: only items go on a list." end
  if err == "number" then return "'" .. tostring(typed) .. "' is no item ID: item IDs are whole numbers from 1 up." end
  return "No item found for '" .. tostring(typed) .. "': a name only works for an item the client has seen (your "
    .. "bags, this session). Type its item ID, drag it here, or shift-click it into /yoink always in chat."
end

-- List `kind`'s item IDs, and which list an item is on ("always", "never", nil).
function App.List(kind) return App.settings and App.settings:List(listKind(kind)) or {} end
function App.ListOf(id) return App.settings and App.settings:ListOf(id) or nil end

-- The Always Yoink list (item IDs) and the BoP items recently Left Behind
-- ({ id, link }, newest first); the items recently looted.
function App.AlwaysList() return App.List("always") end
function App.NeverList() return App.List("never") end
function App.IsAlways(id) return App.settings ~= nil and App.settings:IsAlways(id) end
function App.Recent() return recent:List() end
function App.Yoinked() return yoinked:List() end

-- Both lists as one set: an item on either is not offered by a picker.
local function onAny()
  local set = {}
  if not App.settings then return set end
  for _, kind in ipairs(ns.Settings.LISTS) do
    for id in pairs(App.settings:Set(kind)) do set[id] = true end
  end
  return set
end

-- What the tab's picker of list `kind` offers: for Always Yoink the BoP
-- items recently Left Behind, for Never Yoink the items recently looted,
-- each without those on a list; the items in the bags that are on no list
-- (item IDs, BoP first; `bopOnly`: only those).
function App.RecentOffered(kind)
  return (listKind(kind) == "never" and yoinked or recent):Offered(onAny())
end
function App.BagCandidates(bopOnly) return ns.Always.Candidates(Game.BagItems(), onAny(), bopOnly) end

-- Puts the item `text` names (a link, an item ID, a cached name, or an item
-- ID as a number) on list `kind`. Returns { ok, id, text (what is said in
-- chat and on the tab), level ("ok", "warn": added but the client does not
-- know the item yet, "same": already on it, "error") }.
function App.Add(kind, text)
  kind = listKind(kind)
  if not App.settings then return { ok = false, level = "error", text = "Not ready yet: log in first." } end
  local r = resolve(text)
  if r.error then
    local result = { ok = false, level = "error", text = readError(r.error, r.typed) }
    App.Print(result.text)
    return result
  end
  local id = r.id
  local added, from = App.settings:Add(kind, id)
  local result = { ok = added, id = id, level = added and "ok" or "same" }
  if not added then
    result.text = itemText(id, text) .. " is already on the " .. LIST_NAMES[kind] .. " list."
  elseif kind == "always" then
    result.text = "Always yoink: " .. itemText(id, text) .. " is looted from now on, also when BoP."
  else
    result.text = "Never yoink: " .. itemText(id, text) .. " is never looted automatically from now on: it stays "
      .. "in the loot window for you to loot by hand."
  end
  if from then result.text = result.text .. " (taken off " .. LIST_NAMES[from] .. ".)" end
  if added and not r.known then
    result.level = "warn"
    result.text = result.text .. " The client does not know item " .. id .. " yet: check the ID."
  end
  App.Print(result.text)
  ns.Tab.Refresh()
  return result
end

-- Takes the item `text` names off list `kind`; whether it was on it.
function App.Remove(kind, text)
  kind = listKind(kind)
  if not App.settings then return false end
  local r = resolve(text)
  if r.error then
    App.Print(readError(r.error, r.typed))
    return false
  end
  local removed = App.settings:Remove(kind, r.id)
  App.Print(itemText(r.id, text) .. (removed and " is off the " or " is not on the ") .. LIST_NAMES[kind] .. " list.")
  ns.Tab.Refresh()
  return removed
end

-- Always Yoink as before: its item ID (nil when none was added or found).
function App.AddAlways(text)
  local r = App.Add("always", text)
  return r.id
end
function App.RemoveAlways(text) return App.Remove("always", text) end

-- The item dragged onto the tab's list editor, if any: put on list `kind`.
-- Returns the result (App.Add), nil when nothing was on the cursor.
function App.Drop(kind)
  local id = Game.CursorItem()
  if not id then return nil end
  Game.ClearCursor()
  return App.Add(kind, id)
end
function App.DropAlways() return App.Drop("always") end

-- /yoink always, /yoink never: list `kind` in chat.
local function listItems(kind)
  local list = App.List(kind)
  local name = LIST_NAMES[kind]
  if #list == 0 then
    App.Print(name .. ": the list is empty. /yoink " .. kind .. " <link|id|name> adds an item.")
    return
  end
  App.Print(name .. " (" .. #list .. "):")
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
    if ns.Feed.HasWorth(t) and t.id and not done[t.id] and (id == nil or t.id == id) then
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

-- An item that was left for the mail is taken by hand: no Receipt. By its slot
-- in window w or, `id`, by the loot message. Taking the last item closes the
-- window first, so the window just closed counts too.
local TAKEN_AFTER = 3 -- seconds
local mailedWindow -- the last window closed with something for the mail in it: { mailed, closedAt }
local function takenByHand(slot, id)
  local w, now = window, Game.Now()
  if not w and mailedWindow and now and mailedWindow.closedAt and now - mailedWindow.closedAt <= TAKEN_AFTER then w = mailedWindow end
  if not (w and w.mailed) then return end
  if not slot then
    for i, kept in pairs(w.mailed) do if kept.id == id then slot = i; break end end
  end
  local kept = slot and w.mailed[slot]
  if not kept then return end
  w.mailed[slot] = nil
  mail:Taken(kept.guid, kept.id)
  feed:MailTaken(kept.guid, kept.id)
  ns.Tab.Refresh()
end

local function chatLoot(message)
  local item = Game.LootedItem(message)
  if not item then return end
  if item.kind == "pushed" then
    -- Out of an opened box: a Toast. Never Yoink's picker does not offer it,
    -- it was in no loot window.
    local source = handover:Source(Game.Now())
    App.lastPushed = Game.Text(item.link) .. " -> " .. (source and ("handed over (" .. source .. ")") or "shown")
    if not source and feedOn() then toastItem(item) end
    return
  end
  local id = item.id or itemID(item.link)
  if id then
    takenByHand(nil, id)
    yoinked:Add({ id = id, link = item.link })
    ns.Tab.ItemsChanged()
  end
  if feedOn() then toastItem(item) end
end

-- Looted currency: a Toast (Merged while it shows), with how much the
-- player has now. `link`: the one the chat message carried.
local function toastCurrency(id, count, link)
  if not (feedOn() and App.settings:ShowCurrency()) then return end
  local info = Game.CurrencyInfo(id) or {}
  link = link or info.link
  feed:Currency({ id = id, count = count, link = link, name = info.name, icon = info.icon, total = info.quantity,
    quality = info.quality or ns.Feed.LinkQuality(link) })
  ns.FeedUI.Render()
end

-- CHAT_MSG_CURRENCY: the player got currency (Forever: "You receive
-- currency: [Tarnished Undermine Real]x1").
local function chatCurrency(message)
  local c = Game.LootedCurrency(message)
  if c and arrivals:Arrive("chat", c.id, c.count, Game.Now()) then toastCurrency(c.id, c.count, c.link) end
end

-- CURRENCY_DISPLAY_UPDATE: how much the player has (its Toast shows it);
-- a gain while looting that the chat did not tell is a Toast too.
local function currencyUpdate(id, quantity, change)
  if Game.IsSecret(id) or type(id) ~= "number" then return end
  if not Game.IsSecret(quantity) and feed:CurrencyTotal(id, quantity) then ns.FeedUI.Render() end
  if Game.IsSecret(change) or type(change) ~= "number" or change <= 0 then return end
  if not ns.Currency.Looting(window ~= nil, closedAt, Game.Now()) then return end
  if arrivals:Arrive("update", id, change, Game.Now()) then toastCurrency(id, change) end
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
    if t.id == id and ns.Feed.HasWorth(t) and t.vendor == nil then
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
  takenByHand(slot)
  if window and window.cleared then window.cleared[slot] = true end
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

function App.SetShowCurrency(on)
  if App.settings then App.settings:SetShowCurrency(on) end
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
-- at once. No samples by themselves: Preview (or Test) shows them.
local function applyLook()
  local look = App.Look()
  feed:SetLife(look.life)
  feed:SetMax(look.maxToasts)
  ns.FeedUI.ApplyLook(look)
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

-- Boss mail --------------------------------------------------------------------------------
-- In the dungeons that are on (Core/Mail.lua) the blue items of a boss stay in
-- its corpse, the game mails them. Where the mail was seen to arrive the loot
-- window closes by itself; elsewhere it shows, so they can still be taken.

function App.Mail() return mail end

-- A Receipt that is no longer waited for (the player took the item, or knows better).
function App.ForgetReceipt(e)
  if mail and mail:Forget(e) then ns.Tab.Refresh() end
end

-- Whether InstaYoink loots every window by itself: else the game's auto-loot
-- takes the items before they can be left.
function App.MailReady()
  return App.settings ~= nil and App.settings:FastLoot() and App.settings:OwnLoot()
end

-- Where the character is and the dungeon it is in (its map ID, nil outside).
function App.Place()
  local place = Game.Place()
  return place, place and place.kind == "party" and place.map or nil
end

local finder -- the group finder's dungeons, kept once the client gave them
function App.Dungeons()
  if not mail then return {} end
  if not finder or #finder == 0 then finder = Game.FinderDungeons() end
  return mail:Dungeons(finder, Game.MapName)
end
function App.DungeonName(map)
  return Game.MapName(map) or mail and mail.db.places[map] or ns.Bosses[map] and ns.Bosses[map].name
    or ("dungeon " .. tostring(map))
end

-- Turns the dungeons of `choice` ({ [mapID] = true or false }) on or off.
function App.SetMail(choice)
  if not mail then return end
  for map, on in pairs(choice) do mail:Set(map, on) end
  ns.Tab.Refresh()
end

-- /yoink mail: the dungeon the character stands in on or off; outside: the tab.
function App.ToggleMail()
  local _, map = App.Place()
  if not mail or not map then return false end
  local name = App.DungeonName(map)
  if not Mail.Known(map) then
    App.Print("Boss mail: InstaYoink knows no boss of " .. name .. " yet, so everything is looted there.")
    return true
  end
  local on = not mail:On(map)
  App.SetMail({ [map] = on })
  if not on then App.Print("Boss mail is off in " .. name .. ": everything is looted again.")
  else
    App.Print("Boss mail is on in " .. name .. ": blue boss items stay in the corpse for the mail while you are alone."
      .. (mail:Proof(map) == "ok" and "" or " Not tested there yet: the loot window stays open, so you can still take them.")
      .. (App.MailReady() and "" or " It needs Fast Loot and Own auto-loot (/yoink)."))
  end
  return true
end

-- One Toast (when the Feed is on) and the same in chat when it is off or `chat`.
local function note(n, chat)
  if feedOn() then
    feed:Note(n)
    ns.FeedUI.Render()
  end
  if chat or not feedOn() then App.Print(n.title .. " - " .. n.text) end
end

local function items(n) return n == 1 and "1 item" or n .. " items" end

-- What the last windows with boss mail did, for a report of a window that
-- does not close (InstaYoinkDB.mail.log, the newest MAIL_LOG).
local MAIL_LOG = 20
local function mailLog(w, what)
  if not (mail and w and w.mailMap) then return end
  if not w.log then
    w.log = { at = Game.Time(), map = w.mailMap, event = w.event, again = w.again, hidden = w.hidden, steps = {} }
  end
  if not w.logged and next(w.mailed) then
    w.logged = true
    local log = mail.db.log
    log[#log + 1] = w.log
    while #log > MAIL_LOG do table.remove(log, 1) end
  end
  local left = {}
  for _, l in ipairs(w.plan and w.plan.left or {}) do left[#left + 1] = l.slot .. l.reason end
  local now = Game.Now()
  w.log.steps[#w.log.steps + 1] = string.format("%.2f %s left=%s take=%d wait=%d", now and w.at and now - w.at or -1, what,
    table.concat(left, ","), w.plan and #w.plan.take or 0, w.plan and #w.plan.wait or 0)
end

-- The slots of an opening window that hold what was left for the mail before
-- (the corpse is opened again), as w.mailed: { [slot] = { guid, id } }.
local function knownMail(w)
  w.mailed, w.leaves = {}, {}
  if not mail then return end
  local _, map = App.Place()
  if not map then return end
  w.mailMap = mail:Here(Game.Place(), Game.InGroup(), App.MailReady())
  for _, s in ipairs(Game.Slots()) do
    local guids = s.id and Game.LootSources(s.slot)
    if guids then
      if mail:Opened(guids[1]) then w.again = true end
      local e = mail:Find(guids[1], s.id)
      if e and e.state == "left" then w.mailed[s.slot] = { guid = e.guid, id = e.id } end
    end
  end
end

-- Marks the slots that stay for the mail (slot.mail, Rules.LeftBehind).
local function markMail(w, slots)
  if not w.mailMap then return end
  for _, s in ipairs(slots) do
    s.mail = Mail.Keeps(s, s.id and Game.LootSources(s.slot), w.mailMap)
  end
end

-- What a round left for the mail gets its Receipt at once (a crash loses nothing).
local function keepMail(w, slots, plan)
  if not w.mailMap then return end
  local bySlot = {}
  for _, s in ipairs(slots) do bySlot[s.slot] = s end
  for _, l in ipairs(plan.left) do
    local s = l.reason == "mail" and bySlot[l.slot]
    if s and not w.mailed[s.slot] then
      w.mailed[s.slot] = { guid = s.mail.guid, id = s.id }
      if mail:Leave({ guid = s.mail.guid, id = s.id, link = s.link, count = s.count, npc = s.mail.npc, boss = s.mail.boss,
        map = w.mailMap, who = Game.Character() }, Game.Time()) then
        w.leaves[#w.leaves + 1] = { slot = s.slot, guid = s.mail.guid, link = s.link, id = s.id, quality = s.quality,
          count = s.count, boss = s.mail.boss }
      end
    end
  end
end

-- Whether window w holds nothing but items for a mail that is known to come:
-- it need not show. A corpse opened again shows: the player may want them.
local function quietMail(w, plan)
  return plan.mail and not w.again and mail:Proof(w.mailMap) == "ok"
end

-- One item in the Feed as left for the mail or, `arrived`, in the mailbox: a
-- Receipt or a leave ({ guid, link, id, quality, count, boss }).
local function toastMail(e, arrived)
  local quality, vendor = Game.ItemInfo(e.link or e.id)
  feed:Mail({ guid = e.guid, link = e.link, id = e.id, quality = e.quality or quality or Mail.RARE, count = e.count,
    boss = e.boss, vendor = vendor, arrived = arrived })
  feed:Appraised(e.id, appraise(e))
  hookScans()
end

-- A Toast for every item a round just left for the mail, whatever the
-- minimum quality: it is about where the item went.
local function mailToasts(w)
  if not feedOn() then return end
  local changed = false
  for _, l in ipairs(w.leaves) do
    if not l.shown then
      l.shown, changed = true, true
      toastMail(l)
    end
  end
  if changed then ns.FeedUI.Render() end
end

-- The window closed: with the Feed off, chat says what it left for the mail.
local function mailLeft(w)
  local n, first, bosses, named = 0, nil, {}, {}
  for _, l in ipairs(w.leaves) do
    if w.mailed[l.slot] then
      n, first = n + 1, first or l
      if not named[l.boss] then named[l.boss] = true; bosses[#bosses + 1] = l.boss end
    end
  end
  if n == 0 then return end
  if not feedOn() then
    App.Print("Left for mail: " .. (n == 1 and ns.Format.LinkName(first.link) or items(n)) .. " - " .. table.concat(bosses, ", "))
  end
  ns.Tab.Refresh()
end

-- The character moved between the world and a dungeon.
local function moved()
  if not mail then return end
  local place, map = App.Place()
  if map then mail:Entered(map, place.name) end
  local now = Game.Time()
  if place and now then mail:Moved(Game.Character(), map, now) end
  ns.Tab.Refresh()
end

local mailbox -- the open mailbox: { read (its whole content was seen) }

local function readMailbox()
  if not mail then return end
  mailbox = mailbox or {}
  local now, who = Game.Time(), Game.Character()
  if not (now and who) then return end
  local mails, whole = Game.Inbox()
  if whole then mailbox.read = true end
  local news = mail:Read(who, now, mails)
  for _, r in ipairs(news) do
    local name = App.DungeonName(r.map)
    if feedOn() then
      -- A Toast per item; more than the Feed holds: the rest in one.
      local room = feed:Max() - (r.first and 1 or 0)
      local shown = r.arrived <= room and r.arrived or math.max(room - 1, 0)
      if shown < r.arrived then
        feed:Note({ title = (shown > 0 and "+ " .. (r.arrived - shown) .. " more" or items(r.arrived)) .. " arrived", text = name, arrived = true })
      end
      for i = 1, shown do toastMail(r.items[i], true) end
      ns.FeedUI.Render()
    else
      App.Print("Boss mail: " .. items(r.arrived) .. " arrived - " .. name)
    end
    if r.first then note({ title = name .. " confirmed", text = "The loot window now closes by itself.", arrived = true }, true) end
  end
  if #news > 0 then ns.Tab.Refresh() end
end

local function mailboxClosed()
  local box = mailbox
  mailbox = nil
  local now, who = Game.Time(), Game.Character()
  if not (mail and box and box.read and now and who) then return end
  local lost = mail:Closed(who, now)
  for _, r in ipairs(lost) do
    note({ title = "Boss mail: " .. items(r.missing) .. " missing", bad = true,
      text = r.off and "Boss mail is off in " .. App.DungeonName(r.map) .. " again"
        or App.DungeonName(r.map) .. ": the rest of that run arrived" }, true)
  end
  if #lost > 0 then ns.Tab.Refresh() end
end

-- Sample Toasts (/yoink test, the tab's Test button): items, a Merge, money
-- and a BoP hint that goes by itself.
local REAL = "|cnIQ2:|Hcurrency:3469:0|h[Tarnished Undermine Real]|h|r"
local SAMPLES = {
  { link = "|cffffffff|Hitem:2589::::::::::::|h[Linen Cloth]|h|r", count = 2 },
  { link = "|cff9d9d9d|Hitem:3300::::::::::::|h[Rabbit's Foot]|h|r", count = 1 },
  { link = "|cff1eff00|Hitem:7909::::::::::::|h[Aquamarine]|h|r", count = 1 },
  { link = "|cffffffff|Hitem:2589::::::::::::|h[Linen Cloth]|h|r", count = 3 },
}
function App.Test()
  if not App.settings then return end
  local real = Game.CurrencyInfo(3469) or {} -- the oldest: with few Max Toasts it goes first
  feed:Currency({ id = 3469, link = REAL, name = "Tarnished Undermine Real", quality = 2, count = 1, icon = real.icon })
  for _, item in ipairs(SAMPLES) do toastItem(item, true) end
  feed:Money(12345)
  local hoj = "|cff0070dd|Hitem:11815::::::::::::|h[Hand of Justice]|h|r"
  feed:Hint({ link = hoj, id = 11815, quality = 3, life = feed:Life() }) -- goes by itself after the Toast time
  ns.FeedUI.Render()
end

-- The samples, on the Feed look sub-tab's Preview: only on a click, never
-- by themselves.
function App.Preview() App.Test() end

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
    never = settings:NeverSet(),
  }
end

-- Closes window w, which holds only what is mailed: tried CLOSES times; still
-- open after that it shows.
local CLOSES = 3
local function closeQuietly(w, try)
  after(RECHECK, function()
    if window ~= w then return end
    if try < CLOSES then return closeQuietly(w, try + 1) end
    mailLog(w, "still open: shown")
    reveal(w)
  end)
  mailLog(w, "close " .. try)
  Game.CloseLoot()
end

local function round()
  local w = window
  if not (w and w.yoink) then return end
  w.rounds = w.rounds + 1
  local ok, err = pcall(function()
    local slots = Game.Slots()
    if w.mailMap then -- a slot the game said is empty is, whatever it still tells of it: only the mail's are left
      for i = #slots, 1, -1 do
        if w.cleared[slots[i].slot] then table.remove(slots, i) end
      end
    end
    local okMail, errMail = pcall(markMail, w, slots) -- Boss mail never stops a Yoink: then all is looted
    if not okMail then w.feedError = tostring(errMail) end
    local ctx = context(w)
    local plan = w.pass:Round(slots, ctx)
    w.slots, w.plan, w.ctx = slots, plan, ctx
    leftBehind = Pass.Left(slots, plan)
    keepMail(w, slots, plan)
    for _, i in ipairs(plan.take) do Game.LootSlot(i) end
    w.quiet = quietMail(w, plan)
    if plan.reveal and not w.quiet then reveal(w) end
    pcall(mailLog, w, w.quiet and "quiet" or plan.reveal and "shown" or "round")
    local okHints, errHints = pcall(hints, slots, plan) -- the Feed never stops a Yoink
    if not okHints then w.feedError = tostring(errHints) end
    local okToasts, errToasts = pcall(mailToasts, w)
    if not okToasts then w.feedError = tostring(errToasts) end
    local okRecent, errRecent = pcall(remember, slots, plan) -- nor does Always Yoink
    if okRecent then
      if plan.reveal then pcall(ns.Tab.Refresh) end
    else
      w.feedError = tostring(errRecent)
    end
  end)
  if not ok then return failed(w, err) end
  if window ~= w then return end -- the window closed while looting
  if w.quiet and w.plan.done and w.rounds > 1 then -- not in the first read: the client is still opening the window
    w.finished, w.closing = true, true
    closeQuietly(w, 1)
    return
  end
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
  local w = { event = event, autoLoot = autoLoot, pass = Pass.New(), rounds = 0, bagsFull = false, at = now, cleared = {} }
  window, last = w, w
  leftBehind = {} -- a window that is not Yoinked leaves nothing behind
  local okMail, errMail = pcall(knownMail, w)
  if not okMail then w.feedError, w.mailMap = tostring(errMail), nil end
  w.autoLootDefault, w.modifierDown = Game.AutoLootDefault(), Game.ModifierDown()
  w.ownLoot = App.settings:OwnLoot()
  w.yoink = Rules.Gate(App.settings:FastLoot(), w.autoLootDefault, w.modifierDown, w.ownLoot)
  if not w.yoink then
    w.finished = true
    return
  end
  w.hidden = LootWindow.Hide()
  round()
end

local function closed()
  local w = window
  window = nil
  if w then
    local ok, err = pcall(mailLeft, w)
    if not ok then feedFailed(err) end
    pcall(mailLog, w, "closed")
  end
  closedAt = Game.Now()
  if w and w.mailed and next(w.mailed) then mailedWindow = w; w.closedAt = closedAt end
  cancel()
  LootWindow.Show()
  -- The game's window fades out, then goes; hidden meanwhile it may miss that.
  if w and w.closing then
    after(RECHECK * 2, function()
      if not window and LootWindow.Dismiss() then pcall(mailLog, w, "left on screen: hidden") end
    end)
  end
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
  CHAT_MSG_CURRENCY = chatCurrency, CURRENCY_DISPLAY_UPDATE = currencyUpdate,
  PLAYER_ENTERING_WORLD = moved, MAIL_INBOX_UPDATE = readMailbox,
  LFG_LIST_AVAILABILITY_UPDATE = function()
    finder = nil -- the client has the dungeons now
    if ns.Tab.View() == "mail" then ns.Tab.Refresh() end
  end,
}
for event in pairs(ns.Feed.Handover.EVENTS) do
  FEED_EVENTS[event] = function()
    handover:Event(event, Game.Now())
    if event == "MAIL_SHOW" then mailbox = mailbox or {} elseif event == "MAIL_CLOSED" then mailboxClosed() end
  end
end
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
      mail = Mail.Open(InstaYoinkDB.mail)
      local look = App.settings:Look()
      feed:SetLife(look.life)
      feed:SetMax(look.maxToasts)
      ns.FeedUI.ApplyLook(look) -- before Create: it builds the frame by the look
      ns.FeedUI.Create(feed)
      hookScans()
      App.ApplyAutoLoot()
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

-- InstaYoink's public face for other Modules (GoldDigger counts the loot
-- that stays in the corpse). Changes nothing and never errors.
OmnyForever_InstaYoink = {
  -- LeftBehind(): the items the newest loot window Left Behind, as
  -- { { slot, id, reason }, ... } (reason: "never", "mail" (Boss mail: the
  -- game mails it), "bop", "master", "full", "stuck"), also after that window closed, until the next one opens.
  -- Empty when it was not Yoinked or left nothing.
  LeftBehind = function()
    local copy = {}
    for i, l in ipairs(leftBehind) do copy[i] = { slot = l.slot, id = l.id, reason = l.reason } end
    return copy
  end,
}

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

local function debugLines(print)
  local settings = App.settings
  local key = Game.ModifierKey()
  print("  auto-loot (autoLootDefault) = " .. Game.Text(Game.AutoLootDefault()) .. ", modifier = " .. Game.Text(key)
    .. " (" .. ns.Text.Modifier(key) .. "), held now = " .. tostring(Game.ModifierDown()))
  if settings then
    print("  Fast Loot = " .. tostring(settings:FastLoot()) .. ", own auto-loot = " .. tostring(settings:OwnLoot())
      .. " (game's setting before: " .. Game.Text(settings:SavedAutoLoot()) .. "), BoP = " .. settings:BoP())
    local p = settings:Position()
    print("  Feed = " .. tostring(settings:Feed()) .. ", minimum quality = " .. settings:MinQuality() .. ", money = "
      .. tostring(settings:ShowMoney()) .. ", Toasts = " .. #feed:Toasts() .. ", unlocked = " .. tostring(App.Unlocked())
      .. ", place = " .. (p and string.format("%s %s %.0f %.0f", p.point, p.relPoint, p.x, p.y) or "default")
      .. (App.feedError and (", error: " .. App.feedError) or ""))
    print("  prices = " .. settings:Prices() .. ", Verdict chip = " .. tostring(settings:Chip()) .. ", currency = "
      .. tostring(settings:ShowCurrency()))
    print("  last received item = " .. (App.lastPushed or "none") .. ", handing over now = "
      .. (handover:Source(Game.Now()) or "nothing"))
    local look = settings:Look()
    print(string.format("  look: scale %.2f, background %.2f, width %d, Toast time %d s, max %d, grow %s, icons %s, "
      .. "price line %s, strata %s", look.scale, look.opacity, look.width, look.life, look.maxToasts, look.grow,
      tostring(look.icons), tostring(look.priceLine), tostring(look.strata)))
    local w, h = ns.Tab.Size()
    print("  sub-tab = " .. ns.Tab.View() .. " (list " .. ns.Tab.List() .. ", page " .. w .. "x" .. h
      .. "), items in the bags = " .. #Game.BagItems())
    print("  Always yoink = " .. #settings:Always() .. " items, recently left behind = " .. #recent:List()
      .. ", Never yoink = " .. #settings:Never() .. " items, recently looted = " .. #yoinked:List())
  end
  if mail then
    local place, map = App.Place()
    local _, counts = mail:Receipts()
    print("  Boss mail: on in " .. mail:CountOn() .. " dungeons, here = " .. (map and (App.DungeonName(map) .. " (" .. map .. ", "
      .. (mail:On(map) and "on" or "off") .. ", " .. (mail:Proof(map) or "not tested") .. ")") or "no dungeon ("
      .. (place and place.kind or "not readable") .. ")") .. ", expected " .. counts.left .. ", arrived " .. counts.arrived
      .. ", missing " .. counts.missing .. ", group finder dungeons = " .. #(finder or {}))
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
  print(string.format("  last window: %s (autoLoot %s), auto-loot %s, own %s, modifier %s -> %s", last.event,
    Game.Text(last.autoLoot), Game.Text(last.autoLootDefault), tostring(last.ownLoot), tostring(last.modifierDown),
    last.yoink and "Yoinked" or "not Yoinked"))
  if last.yoink then
    print(string.format("  reads %d, hidden %s, shown %s, bags full %s%s", last.rounds, tostring(last.hidden),
      tostring(last.revealed == true) .. (last.closing and " (closed for the mail)" or ""), tostring(last.bagsFull), last.error and (", error: " .. last.error) or "")
      .. (last.feedError and (", hint error: " .. last.feedError) or ""))
    for _, s in ipairs(last.slots or {}) do print(slotText(s, last.plan, last.ctx)) end
  end
end

local function debugDump(...) OmnyForever.Debug("InstaYoink", "OmnyForever_InstaYoink", App.Print, debugLines, ...) end

-- Slash command -------------------------------------------------------------------------

SLASH_INSTAYOINK1, SLASH_INSTAYOINK2 = "/yoink", "/iy"
-- /yoink always|never [remove] <link|id|name>: the rest keeps its case
-- (names, links).
local function editList(kind, rest)
  if rest == "" then return listItems(kind) end
  local sub, arg = rest:match("^(%S+)%s*(.-)$")
  if sub:lower() == "remove" then
    if arg == "" then return App.Print("/yoink " .. kind .. " remove <link|id|name>") end
    return App.Remove(kind, arg)
  end
  App.Add(kind, rest)
end

-- Opens the Hub on InstaYoink's tab, on its sub-tab `view` ("loot", "feed",
-- "look", "mail", "always": the item lists, on list `list`).
local function openTab(view, list)
  if list then ns.Tab.ShowList(list) end
  ns.Tab.Show(view)
  OmnyForever.OpenHub("InstaYoink")
  ns.Tab.Refresh()
end

SlashCmdList.INSTAYOINK = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then openTab("loot")
  elseif cmd == "tab" or cmd == "lists" then openTab("always", rest:lower() == "never" and "never" or nil)
  elseif cmd == "always" then editList("always", rest)
  elseif cmd == "never" then editList("never", rest)
  elseif cmd == "debug" then debugDump()
  elseif cmd == "test" then App.Test()
  elseif cmd == "look" then openTab("look")
  elseif cmd == "feed" then openTab("feed")
  elseif cmd == "mail" then
    if rest:lower() == "list" or not App.ToggleMail() then openTab("mail") end
  -- Moving the Feed: the layout editor (or, without one, the Feed's own mover), as /snack lock|unlock|reset.
  elseif cmd == "unlock" or cmd == "lock" then App.SetUnlocked(cmd == "unlock")
  elseif cmd == "reset" then
    App.ResetPosition()
    App.Print("The Feed is back at the bottom right, above the bags.")
  else
    App.Print("/yoink - open the InstaYoink tab, /yoink mail - Boss mail on or off in the dungeon you are in (outside, or "
      .. "/yoink mail list: its sub-tab), /yoink feed - its Feed settings, /yoink look - the Feed's look "
      .. "(scale, width, time, strata...), /yoink tab - the item lists and their picker, /yoink always [remove] "
      .. "<link|id|name> - BoP items looted anyway (no name: the list), /yoink never [remove] <link|id|name> - items "
      .. "never looted automatically (wins over always; no name: the list), /yoink test - sample Toasts in the Feed, "
      .. "/yoink unlock|lock - move the Feed (the layout editor), /yoink reset - the Feed back at the bottom right, "
      .. "/yoink debug - what the client says about looting")
  end
end
