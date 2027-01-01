-- YardSale: wiring. YardSaleDB, the vendor, the Batches, what a character has
-- worn, /yard.
local _, ns = ...

local App = {}
ns.App = App

local Settings, Pick, Batch, Text, Game, Others = ns.Settings, ns.Pick, ns.Batch, ns.Text, ns.Game, ns.Others

App.Print = OmnyForever.Printer("YardSale", "a9b665")

OmnyForever.RegisterModule({
  key = "YardSale", name = "YardSale", group = "Economy", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
  status = function()
    local C = ns.Style.COLOR
    if App.db and #App.Clashes() > 0 then return "Waits: who sells?", C.text end
    if App.db and App.db.auto then return "Sells when a vendor opens", C.text end
    return "Sells on the button", C.dim
  end,
})

local STEP = 0.15   -- seconds between two sales
local LATE = 14    -- looks, STEP apart, for sales the server takes after a Batch was stopped
local QUIET = 1     -- the bags must rest this long before a Batch starts by itself
local RECENT = 600  -- seconds a sale counts as one the player may still want back

local vendor = false -- a vendor is open (MERCHANT_SHOW to MERCHANT_CLOSED)
local batch          -- the Batch being sold
local late           -- tells the outcome of a stopped Batch that still waits for the server
local visits = 0     -- counts the visits, so that a late report knows its own
local again = false  -- a Batch was sold at this visit: the button continues
local waiting        -- the token of the wait before the automatic Batch
local held = false   -- this visit's automatic Batch waits for the player's choice (App.ResolveClash)
local sold = {}      -- item IDs YardSale offered the vendor since the last reload
local recent, recentAt = 0, 0 -- how many items it sold lately, and when the last Batch ended
local bagsReady = false -- the bags can be trusted to be there (some seconds after the loading screen)
local banked         -- bound gear in the bags when the bank opened

-- What the character has worn ---------------------------------------------------------------

-- This character's worn items, { [id] = true }; nil while it is not known. The
-- first time all bound gear in its bags counts as worn: which of it is its
-- second set and which is loot cannot be told apart.
local function worn()
  local character = Game.Character()
  if not (App.db and character) then return nil end
  -- Too early the bags are empty, and the second set would count as loot for good.
  if not App.db.worn[character] and bagsReady then App.db.worn[character] = Game.BoundGear() end
  return App.db.worn[character]
end

local function noteWorn(ids)
  local mine = worn()
  if not mine then return end
  for id in pairs(ids) do mine[id] = true end
end

-- For sale ------------------------------------------------------------------------------------

-- alone: for a sale without a press (Pick.Of).
local function context(alone)
  local mine = worn()
  return { marks = App.db.marks, rarity = App.db.rarity, boe = App.db.boe, worn = mine, best = Others.VendorIsBest, alone = alone }
end

function App.ForSale(alone)
  if not App.db then return {} end
  return Pick.List(Game.Items(), context(alone))
end

-- The sign for the item `id` in a bag slot, as in the Tab; only its Mark when
-- another item lies there by now.
function App.Sign(id, bag, slot)
  local item = Game.Item(bag, slot)
  local mark = App.db.marks[id]
  if not item or item.id ~= id then return mark end
  return ns.Style.SignOf(mark, Pick.Of(item, context()))
end

-- Every item in the bags with `why` it goes or `stays` (Pick.Of), `waits` when
-- only the button sells it, and `bare`: what it would be without a Mark.
function App.Look()
  local items = App.db and Game.Items() or {}
  local ctx, alone = App.db and context(), App.db and context(true)
  local bare = ctx and { marks = {}, rarity = ctx.rarity, boe = ctx.boe, worn = ctx.worn, best = ctx.best }
  for _, item in ipairs(items) do
    item.why, item.stays = Pick.Of(item, ctx)
    item.waits = item.why ~= nil and not Pick.Of(item, alone)
    local why, stays = Pick.Of(item, bare)
    item.bare = why or stays
  end
  return items
end

function App.Refresh()
  ns.Tab.Refresh()
  if vendor then ns.Button.Show(App.ForSale(), batch ~= nil, again) end
end

local function peek(item)
  local now = Game.Slot(item.bag, item.slot)
  if not now or now.id ~= item.id or now.link ~= item.link then return "gone" end
  if now.locked then return "locked" end
  local full = Game.Item(item.bag, item.slot)
  return full and Pick.Of(full, context(batch and batch.alone)) and "there" or "kept"
end

-- For a last look with Batch:Next: sells nothing.
local function stillThere(item) return peek(item) == "gone" and "gone" or "locked" end

-- `n` more items went into the vendor's Buyback.
local function noteSales(n)
  local now = Game.Now()
  if now - recentAt > RECENT then recent = 0 end
  if n > 0 then recent, recentAt = recent + n, now end
end

-- The line in chat and the button's label, once it is known what was sold.
local function report(done, stopped, visit)
  done:Next(stillThere)
  local n, worth, unsold = done:Result()
  if not stopped then noteSales(n) end
  if n > 0 and visit == visits then again = true end
  local line = Text.Result(n, worth, unsold, #App.ForSale(), stopped)
  if line then App.Print(line) end
  App.Refresh()
end

-- Ends the Batch. Stopped in the middle, the server may still take the sales it was
-- asked for (seen in game 2027-01-01: up to two after the vendor had closed), so
-- the report waits for them, but not forever.
local function finish(stopped)
  local done, visit, looks = batch, visits, 0
  batch = nil
  if not stopped then return report(done, nil, visit) end
  noteSales(done:Tried()) -- the server may still take them
  App.Refresh()
  local function tell() late = nil; report(done, stopped, visit) end
  local function look()
    if late ~= tell then return end -- told already: the next Batch began
    done:Next(stillThere)
    if not done:Pending() or looks >= LATE then return tell() end
    looks = looks + 1
    Game.After(STEP, look)
  end
  late = tell
  look()
end

local function step(mine)
  if batch ~= mine then return end -- it ended meanwhile
  if not vendor or not Game.VendorOpen() then return finish("closed") end
  if Game.InCombat() then return finish("combat") end
  if Game.CursorBusy() then return finish("cursor") end
  local action, item = batch:Next(peek)
  if action == "done" then return finish() end
  if action == "sell" then
    sold[item.id] = true -- at once: it can be bought back while the Batch runs
    Game.Sell(item)
  end
  Game.After(STEP, function() step(mine) end)
end

-- Sells one Batch: the button, or by itself (alone). That one never pushes what
-- YardSale sold a moment ago out of Buyback, as with a vendor closed and opened again.
function App.Sell(alone)
  waiting = nil
  if batch or not vendor or Game.InCombat() or Game.CursorBusy() then return end
  local list = App.ForSale(alone)
  if #list == 0 then return end
  noteSales(0)
  if alone and recent + math.min(#list, Batch.LIMIT) > Batch.BUYBACK then
    again = true
    App.Print(Text.Full(#list))
    return App.Refresh()
  end
  if late then late() end
  batch = Batch.New(list)
  batch.alone = alone
  ns.Button.Show(list, true)
  step(batch)
end

-- The automatic Batch comes last: other AddOns sell grey items when a vendor
-- opens, and each of those sales would push one of ours out of Buyback.
local function sellWhenQuiet()
  local token = {}
  waiting = token
  Game.After(QUIET, function()
    if waiting ~= token then return end
    waiting = nil -- also when it does not start: nothing may start it later in this visit
    if not Game.BuybackShown() then App.Sell(true) end
  end)
end

-- Another AddOn sells by itself too ---------------------------------------------------------------

-- Who else sells when a vendor opens (Others.AutoSellers), while YardSale is set
-- to. It knows neither the Marks nor the limit of a Batch: a grey item marked Keep
-- goes, and its sales can push a Batch out of Buyback. So YardSale holds back
-- until the player has chosen.
function App.Clashes()
  local out = {}
  if not (App.db and App.db.auto) then return out end
  for _, s in ipairs(Others.AutoSellers()) do
    if not App.db.agreed[s.key] then out[#out + 1] = s end
  end
  return out
end

-- The player's choice: "yardsale" switches the others off, "other" YardSale's own
-- sale without a press. False when one of them did not take it.
function App.ResolveClash(who)
  if who == "other" then
    App.SetAuto(false)
    return true
  end
  local done = true
  for _, s in ipairs(App.Clashes()) do
    if not s.off then
      App.db.agreed[s.key] = true
      App.Print("Please switch off selling by itself in " .. s.name .. "'s own settings: YardSale cannot do that.")
    elseif not s.off() then
      done = false
      App.Print(s.name .. " did not take the change. Please switch it off in its settings.")
    end
  end
  App.Refresh()
  if done and held and vendor then
    held = false
    sellWhenQuiet()
  end
  return done
end

-- Marks and settings ----------------------------------------------------------------------------

-- Marks item `id` "sell" or "keep"; nil: no Mark.
function App.Mark(id, mark)
  if not App.db then return end
  App.db.marks[id] = mark
  ns.Bags.Repaint()
  App.Refresh()
end

function App.CycleMark(id, blocked)
  if App.db then App.Mark(id, Settings.NextMark(App.db.marks[id], blocked)) end
end

function App.Set(key, value)
  if not App.db then return end
  App.db[key] = value
  App.Refresh()
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
end

-- What shows in the bags (Settings.SIGNS).
function App.SetSigns(what)
  App.Set("signs", what)
  ns.Bags.Repaint()
end

-- Selling when a vendor opens. Switched on beside another AddOn that does: asks.
function App.SetAuto(on)
  App.Set("auto", on)
  if on then ns.Clash.Open() else
    waiting, held = nil, false
    ns.Clash.Hide()
  end
end

-- Switches the sale without a Mark on or off for one rarity (0 to 5).
function App.SetRarity(quality, on)
  if not App.db then return end
  App.db.rarity[quality] = on and true or nil
  ns.Bags.Repaint()
  App.Refresh()
end

-- Whether gear that is not bound yet goes without a Mark too.
function App.SetBoe(on)
  App.Set("boe", on)
  ns.Bags.Repaint()
end

-- Bought back: it was not meant to go, so it is not sold again.
local function boughtBack(id)
  if not sold[id] or App.db.marks[id] == "keep" then return end
  App.Mark(id, "keep")
  App.Print((Game.Describe(id) or "The item") .. " is marked Keep now, because you bought it back. /yard changes that.")
end

-- Events --------------------------------------------------------------------------------------------

local queued = false
local function refreshSoon()
  if queued or not (vendor or ns.Tab.Visible()) then return end
  queued = true
  Game.After(0.1, function() queued = false; App.Refresh() end)
end

local EVENTS = {
  PLAYER_LOGIN = function()
    YardSaleDB = Settings.Open(YardSaleDB)
    App.db = YardSaleDB
    ns.Bags.Hook()
    App.buyback = Game.OnBuyback(boughtBack)
  end,
  PLAYER_ENTERING_WORLD = function()
    Game.After(3, function() bagsReady = true; noteWorn(Game.Worn()); ns.Bags.Repaint() end) -- the bags may not be there yet
  end,
  PLAYER_EQUIPMENT_CHANGED = function() noteWorn(Game.Worn()) end,
  -- Bound gear out of the bank is the character's own, not loot.
  BANKFRAME_OPENED = function() banked = Game.BoundGear() end,
  BANKFRAME_CLOSED = function()
    local now = banked and Game.BoundGear()
    if not now then return end
    for id in pairs(banked) do now[id] = nil end
    banked = nil
    noteWorn(now)
  end,
  MERCHANT_SHOW = function()
    vendor, again, visits = true, false, visits + 1
    noteWorn(Game.Worn())
    App.Refresh()
    if not App.db.auto then return end
    held = ns.Clash.Open()
    if not held then sellWhenQuiet() end
  end,
  MERCHANT_CLOSED = function()
    vendor, waiting, held = false, nil, false
    if batch then finish("closed") end
  end,
  -- The game asks before it sells loot that can still be traded in the group.
  MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL = function() if batch then finish("cursor") end end,
  BAG_UPDATE_DELAYED = function()
    if waiting then sellWhenQuiet() end
    refreshSoon()
  end,
  GET_ITEM_INFO_RECEIVED = refreshSoon,
}

local frame = CreateFrame("Frame")
for event in pairs(EVENTS) do Game.Register(frame, event) end
frame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" or App.db then EVENTS[event]() end
end)

-- /yard ----------------------------------------------------------------------------------------------

local function debugLines(print)
  local db = App.db or {}
  local on = {}
  for q = Settings.FIRST, Settings.LAST do if db.rarity and db.rarity[q] then on[#on + 1] = Text.RARITY[q] end end
  print("  auto = " .. tostring(db.auto) .. ", without a Mark = " .. (on[1] and table.concat(on, ", ") or "nothing") .. ", unbound gear = " .. tostring(db.boe))
  print("  DustBuster = " .. tostring(Others.HasVerdicts()) .. ", vendor open = " .. tostring(vendor) .. " / " .. tostring(Game.VendorOpen())
    .. ", buyback seen = " .. tostring(App.buyback))
  local hooks = ns.Bags.hooked or {}
  print("  Marks on: EllesmereUIBags = " .. tostring(hooks.ellesmere) .. ", Blizzard bags = " .. tostring(hooks.blizzard)
    .. ", Baganator = " .. tostring(hooks.baganator))
  local others = {}
  for _, s in ipairs(Others.AutoSellers()) do others[#others + 1] = s.name .. (db.agreed and db.agreed[s.key] and " (agreed)" or "") end
  print("  sell by themselves too = " .. (others[1] and table.concat(others, ", ") or "nobody"))
  if not App.db then return end
  local n = 0
  for _ in pairs(worn() or {}) do n = n + 1 end
  print("  worn by " .. tostring(Game.Character()) .. " = " .. n .. " items")
  local ctx = context()
  for _, item in ipairs(Game.Items()) do
    local why, stays = Pick.Of(item, ctx)
    print(string.format("  %d/%d %s: %s", item.bag, item.slot, item.name or item.id, why and ("SELL (" .. why .. ")") or ("stays (" .. stays .. ")")))
  end
end

SLASH_OMNYYARDSALE1 = "/yard"
SLASH_OMNYYARDSALE2 = "/yardsale"
SlashCmdList.OMNYYARDSALE = function(msg)
  msg = msg or ""
  local cmd = msg:lower():match("^%s*(%S*)")
  local id = tonumber(msg:match("item:(%d+)") or msg:match("^%s*%S+%s+(%d+)%s*$"))
  if cmd == "" then OmnyForever.OpenHub("YardSale")
  elseif (cmd == "sell" or cmd == "keep" or cmd == "clear") and id then
    App.Mark(id, cmd ~= "clear" and cmd or nil)
    App.Print((Game.Describe(id) or ("item " .. id)) .. ": " .. (cmd == "clear" and "no mark" or cmd) .. ".")
  elseif cmd == "debug" then OmnyForever.Debug("YardSale", "OmnyForever_YardSale", App.Print, debugLines)
  else App.Print("/yard - open the YardSale tab, /yard sell|keep|clear <item link or ID> - mark an item, /yard debug - what it would sell and why") end
end
