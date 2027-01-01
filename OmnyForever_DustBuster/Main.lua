-- DustBuster: wiring. DustBusterDB, the character's enchanting skill and the
-- account's Enchanters, the Verdict of an item for the tooltip and the
-- Badges, the Disenchants seen and their Gain, /dust.
local _, ns = ...

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("DustBuster", "a335ee")

local Game, Auction = ns.Game, ns.Auction

-- A Loaded Module of Omny Forever with its Module Tab.
OmnyForever.RegisterModule({
  status = "Disenchant values and auction prices   /dust",
  key = "DustBuster", name = "DustBuster", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build, tooltip = ns.Tab.Tooltip,
})

-- The character's enchanting skill (nil = none), read at login and when the
-- skills change, and how it was read (for /dust debug).
App.skill, App.skillHow = nil, "not read yet"

-- What the last skill reads gave ("PLAYER_LOGIN 63", "... none", "... not
-- readable"), newest last, for /dust debug.
local skillReads = {}
local SKILL_READS_KEPT = 5

-- The item of the last tooltip DustBuster saw, whether it was bound and
-- where that came from (UI/Tooltip.lua), for /dust debug.
App.lastTooltip = nil

-- The store, from login on.
local db

-- Reads the character's skill (on `event`) and remembers it among the
-- account's Enchanters. A skill the client could not read changes nothing
-- stored: a remembered Enchanter is forgotten only when the client says it
-- has no enchanting, and until then its remembered skill counts. At login
-- "no enchanting" is not believed for a remembered Enchanter (the skills may
-- not be loaded yet; not verified on WoW Forever): a change of the skills says.
local function readSkill(event)
  local skill, how, answered = Game.EnchantingSkill()
  skillReads[#skillReads + 1] = tostring(event) .. " " .. (not answered and "not readable" or tostring(skill or "none"))
  if #skillReads > SKILL_READS_KEPT then table.remove(skillReads, 1) end
  local character = Game.Character()
  local remembered = db and character and db.enchanters[character]
  if remembered and skill == nil and event == "PLAYER_LOGIN" then answered = false end
  if not answered and remembered then skill, how = remembered.skill, "remembered; " .. how end
  App.skill, App.skillHow = skill, how
  if db and character and answered then ns.Enchanters.Note(db.enchanters, character, skill, Game.Now()) end
  ns.Tab.Refresh()
  ns.Badges.Repaint()
end

-- The account's Enchanters, highest skill first (Core/Enchanters.lua).
function App.Enchanters()
  return ns.Enchanters.List(db and db.enchanters)
end

-- Own Rates ------------------------------------------------------------------------------

-- The Own Rates of every Bucket (Core/Rates.lua), worked out from the
-- Disenchants when first needed and again after each new one.
local rateIndex

function App.RateIndex()
  rateIndex = rateIndex or ns.Rates.Index(db and db.disenchants)
  return rateIndex
end

-- The settings (Core/Settings.lua).
function App.Settings()
  return db and db.settings or ns.Settings.From(nil)
end

-- Changes one setting; a value that is none becomes the default.
function App.Set(key, value)
  if not db then return end
  db.settings[key] = value
  db.settings = ns.Settings.From(db.settings)
  ns.Tab.Refresh()
  ns.Badges.Repaint()
end

local function pick(bucket)
  return ns.Rates.Pick(App.RateIndex(), bucket, App.Settings())
end

-- What Core/Appraise.lua makes of item `id` (bound: true/false from the
-- tooltip or the bag slot, nil = not known); nil and why ("not loaded",
-- "no Verdict", ...) when it gets no Verdict or the client does not know
-- the item yet.
function App.Appraise(id, bound)
  local item, why = Game.Item(id)
  if not item then return nil, "item info " .. tostring(why) end
  item.id = item.id or id
  local others = ns.Enchanters.Others(db and db.enchanters, Game.Character())
  local a = ns.Appraise.Of(item, { bound = bound, skill = App.skill, enchanters = others, pick = pick, price = Auction.Price,
    age = Auction.Age, noPrices = not Auction.Available(), settings = App.Settings() })
  if not a then return nil, "no Verdict" end
  return a
end

-- White or legendary armor or weapon: vendor or auction house (Appraise.Plain); else nil.
function App.Plain(id, bound)
  local item = Game.Item(id)
  if not item then return nil end
  item.id = item.id or id
  return ns.Appraise.Plain(item, { bound = bound, price = Auction.Price, settings = App.Settings() })
end

-- The tooltip lines of item `id` (Core/Lines.lua), with `details` also what
-- they are based on; nil and why when it has no Verdict.
function App.TooltipLines(id, bound, details)
  local a, why = App.Appraise(id, bound)
  if a then return ns.Lines.For(a.result, a.context, details), a.result.verdict end
  return nil, why
end

-- The Verdict of an item (link or ID) for the player's character, as other
-- Modules get it: "AH", "vendor" or "DE" (Verdict.Public); nil when it gets
-- none (not disenchantable, not loaded yet, Unknown). Its bound state is its
-- bind type (an item just looted: BoP is bound). The same for any count.
function App.VerdictFor(item)
  if Game.IsSecret(item) then return nil end
  local id = type(item) == "number" and item or (type(item) == "string" and tonumber(item:match("item:(%d+)"))) or nil
  if not id then return nil end
  local a = App.Appraise(id, nil)
  return a and ns.Verdict.Public(a.result.verdict) or nil
end

-- DustBuster's public face for other Modules (InstaYoink's Verdict chip).
-- Side-effect free (it may make the client load the item) and never errors.
OmnyForever_DustBuster = {
  -- VerdictFor(link, count): "AH", "vendor", "DE" or nil (App.VerdictFor);
  -- `count` does not change the Verdict.
  VerdictFor = function(link, count)
    local ok, verdict = pcall(App.VerdictFor, link, count)
    if ok then return verdict end
    return nil
  end,
  -- VendorIsBest(id, bound): whether a vendor is the best place for this very
  -- item, for a Module that sells without asking. Unlike VerdictFor it knows
  -- whether the item is bound, and an unbound one without an auction price is
  -- not: nobody knows what it would bring there. Like the Verdict it is the vendor
  -- too where the auction house pays more, but not enough for the deposit (risky).
  VendorIsBest = function(id, bound)
    local ok, a = pcall(App.Appraise, id, bound)
    if not ok then return false end
    local result = a and a.result
    if not a then
      ok, result = pcall(App.Plain, id, bound)
      if not ok then return false end
    end
    if not result or result.verdict ~= "vendor" then return false end
    return bound == true or result.auction ~= nil
  end,
}

-- Disenchants ---------------------------------------------------------------------------

local watch = ns.Watch.New()
-- What /dust debug shows of the detection: the last Disenchant cast seen
-- (spell, item found, outcome) and the last loot window read.
local seen = {}

-- The Gain totals { session, today, total } of the player's character (Core/Log.lua).
function App.Totals()
  local character = Game.Character()
  local since = db and character and db.sessions[character] or 0
  return ns.Log.Totals(db and db.disenchants, { character = character, since = since, today = Game.Today() })
end

-- Every Disenchant, oldest first.
function App.Disenchants()
  return db and db.disenchants or {}
end

-- The Disenchants of a `period` or one `day`, newest first (Log.Select).
function App.Select(period, day)
  local character = Game.Character()
  return ns.Log.Select(App.Disenchants(), { period = period, day = day, today = Game.Today(), character = character,
    since = db and character and db.sessions[character] or 0 })
end

local function outcome(text)
  if seen.cast then seen.cast.outcome = text end
end

-- The bag item clicked last that a Disenchant can be on, { id, at }, and how
-- long (seconds) before the cast's start that click may be (the server's answer).
local clicked
local CLICK_AGE = 2

local function bagItemClicked(id)
  if Game.MayDisenchant(id) then clicked = { id = id, at = Game.Clock() } end
end

-- The cast started: the item it is on is the one just clicked, else the one
-- the client locked, else the loot window tells (lootOpened). Its info is
-- read when the Disenchant is logged (it may not be loaded yet now).
local function castStarted()
  local id, how
  if clicked and Game.Clock() - clicked.at <= CLICK_AGE then id, how = clicked.id, "clicked" end
  clicked = nil
  if not id then id, how = Game.LockedItem(), "locked" end
  seen.cast = { item = id, how = id and how, outcome = "started" }
  watch:Start(Game.Clock(), id and { id = id } or nil)
end

-- Logs a finished Disenchant ({ item = { id }, materials }) with its
-- Materials priced now.
local function logDisenchant(done)
  if not db then return end
  local item = Game.Item(done.item.id) or {}
  item.id = done.item.id
  local materials = {}
  for i, m in ipairs(done.materials) do materials[i] = { id = m.id, count = m.count, price = Auction.Price(m.id) } end
  local d = ns.Log.Disenchant({ at = Game.Now(), day = Game.Today(), character = Game.Character(), item = item,
    materials = materials })
  ns.Log.Add(db.disenchants, d)
  rateIndex = nil
  -- A Material the Default Table does not list for the Bucket: said at once, as the table may be wrong.
  local surprising = ns.Rates.Surprising(d.bucket, d.materials)
  if #surprising > 0 then
    local names = {}
    for i, id in ipairs(surprising) do names[i] = ns.Table.MaterialName(id) or ("item " .. id) end
    App.Print(table.concat(names, ", ") .. " from " .. ns.Table.BucketName(d.bucket)
      .. " is not in the Default Table: the table may be wrong (see Own Rates in /dust).")
  end
  outcome("logged, Gain " .. ns.Money.Signed(d.gain))
  ns.Tab.Refresh()
  ns.Badges.Repaint()
end

-- A loot window opened: it may end a Disenchant.
local function lootOpened()
  local materials = Game.LootMaterials()
  seen.loot = materials
  if watch:State() ~= "idle" and #materials > 0 then
    -- The item the loot came out of, when the client says; else, when none
    -- was found at the cast's start, the one locked now.
    local id, how = Game.LootedFrom(), "loot source"
    if not id and not watch.item then id, how = Game.LockedItem(), "locked at the loot" end
    if id then
      watch:Item({ id = id })
      if seen.cast then seen.cast.item, seen.cast.how = id, how end
    end
  end
  local done, why = watch:Loot(Game.Clock(), materials)
  if done then logDisenchant(done) elseif why ~= "no cast" then outcome(why) end
end

local SPELL_EVENTS = {
  UNIT_SPELLCAST_START = castStarted,
  UNIT_SPELLCAST_SUCCEEDED = function()
    local done = watch:Succeeded(Game.Clock())
    if done then logDisenchant(done) else outcome("succeeded, waiting for loot") end
  end,
  UNIT_SPELLCAST_FAILED = function() watch:Failed(); outcome("failed") end,
  UNIT_SPELLCAST_INTERRUPTED = function() watch:Failed(); outcome("interrupted") end,
}

-- Events ---------------------------------------------------------------------------------

local frame = CreateFrame("Frame")
Game.Register(frame, "PLAYER_LOGIN")
Game.Register(frame, "SKILL_LINES_CHANGED")
Game.Register(frame, "GET_ITEM_INFO_RECEIVED")
Game.Register(frame, "PLAYER_ENTERING_WORLD")
Game.Register(frame, "LOOT_READY")
Game.Register(frame, "LOOT_OPENED")
for event in pairs(SPELL_EVENTS) do Game.Register(frame, event) end
frame:SetScript("OnEvent", function(_, event, ...)
  if SPELL_EVENTS[event] then
    local unit, _, spellID = ...
    if Game.IsSecret(unit) or Game.IsSecret(spellID) then return end
    if unit == "player" and spellID == Game.DISENCHANT_SPELL then SPELL_EVENTS[event]() end
    return
  end
  if event == "LOOT_READY" or event == "LOOT_OPENED" then
    lootOpened()
    return
  end
  if event == "PLAYER_ENTERING_WORLD" then
    -- The Session starts at the character's login; a reload keeps it.
    local isInitialLogin = ...
    local character = Game.Character()
    if db and character then ns.Log.StartSession(db.sessions, character, Game.Now(), isInitialLogin) end
    ns.Tab.Refresh()
    return
  end
  if event == "GET_ITEM_INFO_RECEIVED" then
    local id = ...
    if type(id) == "number" and not Game.IsSecret(id) then ns.Badges.Repaint(id) end
    return
  end
  if event == "PLAYER_LOGIN" then
    -- Every AddOn is loaded now: the bags to put Badges on, Auctionator's scans.
    ns.Badges.Hook()
    App.clicksSeen = Game.OnBagItemClicked(bagItemClicked)
    Auction.OnUpdate(function() ns.Badges.Repaint(); ns.Tab.Refresh() end)
    DustBusterDB = type(DustBusterDB) == "table" and DustBusterDB or {}
    db = DustBusterDB
    db.version = 1
    for _, key in ipairs({ "enchanters", "disenchants", "sessions", "settings" }) do
      if type(db[key]) ~= "table" then db[key] = {} end
    end
    db.settings = ns.Settings.From(db.settings)
    rateIndex = nil
  end
  readSkill(event)
end)

-- /dust ---------------------------------------------------------------------------------

local function debugLines(print, link)
  print("  character = " .. tostring(Game.Character()))
  print("  enchanting skill = " .. tostring(App.skill) .. " (" .. App.skillHow .. ")")
  print("  skill reads: " .. (#skillReads > 0 and table.concat(skillReads, ", ") or "none"))
  local list = {}
  for _, e in ipairs(App.Enchanters()) do list[#list + 1] = e.name .. " " .. e.skill end
  print("  Enchanters = " .. (#list > 0 and table.concat(list, ", ") or "none"))
  local hooked = ns.Badges.hooked or {}
  print("  Badges on: EllesmereUIBags = " .. tostring(hooked.ellesmere) .. ", Blizzard bags = " .. tostring(hooked.blizzard))
  print("  Auctionator.API.v1 = " .. (Auction.Available() and "present" or "MISSING"))
  local price, why = Auction.Price(11137)
  print("  Vision Dust (11137) price = " .. (price and ns.Money.Text(price) or why) .. ", age = " .. tostring(Auction.Age(11137)) .. " days")
  local tip = App.lastTooltip
  print("  last tooltip = " .. (tip and ("item " .. tip.id .. ", bound = " .. tostring(tip.bound) .. " (" .. tip.source .. "), "
    .. tostring(tip.outcome)) or "none seen"))
  local cast = seen.cast
  print("  Disenchant: " .. watch:State() .. "; last cast "
    .. (cast and ("on item " .. tostring(cast.item) .. (cast.how and (" (" .. cast.how .. ")") or "") .. ", " .. cast.outcome) or "none seen")
    .. "; bag clicks " .. (App.clicksSeen and "seen" or "NOT seen"))
  local loot = {}
  for _, m in ipairs(seen.loot or {}) do loot[#loot + 1] = m.count .. "x " .. m.id end
  print("  last loot window = " .. (seen.loot and (#loot > 0 and table.concat(loot, ", ") or "empty") or "none seen"))
  local settings = App.Settings()
  local buckets = ns.Rates.Buckets(App.RateIndex())
  print(string.format("  Own Rates: %s, Sample Size %d, %d Buckets with Disenchants", settings.useOwn and "on" or "off",
    settings.sampleSize, #buckets))
  print(string.format("  Verdict: auctions for %d h, caution %s; tooltip: Disenchant %s, bars %s", settings.hours, settings.caution,
    settings.showDisenchant, settings.bars and "on" or "off"))
  local t = App.Totals()
  print(string.format("  Gain: Session %s (%d), today %s (%d), total %s (%d)", ns.Money.Signed(t.session.gain),
    t.session.count, ns.Money.Signed(t.today.gain), t.today.count, ns.Money.Signed(t.total.gain), t.total.count))
  if link then
    local id = tonumber(link:match("item:(%d+)"))
    if not id then print("  item = no item link"); return end
    local item, whyItem = Game.Item(id)
    if not item then print("  item = " .. tostring(whyItem) .. " (try again)"); return end
    print(string.format("  item %d: class %s, quality %s, item level %s, vendor %s, bind type %s", id, tostring(item.class),
      tostring(item.quality), tostring(item.level), tostring(item.vendor), tostring(item.bind)))
    local lines = App.TooltipLines(id, nil, true)
    if not lines then print("  no Verdict (cannot be disenchanted)"); return end
    for _, l in ipairs(lines) do print("  " .. l.left .. (l.right and ("  " .. l.right) or "")) end
  end
end

local function debugDump(...) OmnyForever.Debug("DustBuster", "OmnyForever_DustBuster", App.Print, debugLines, ...) end

SLASH_DUSTBUSTER1 = "/dust"
SlashCmdList.DUSTBUSTER = function(msg)
  msg = msg or ""
  local cmd = msg:lower():match("^%s*(%S*)")
  if cmd == "" then OmnyForever.OpenHub("DustBuster")
  elseif cmd == "debug" then debugDump()
  elseif msg:find("|Hitem:", 1, true) or msg:find("item:", 1, true) then debugDump(msg)
  else App.Print("/dust - open the DustBuster tab, /dust debug - what the client gives, /dust <item link> - one item's Verdict") end
end
