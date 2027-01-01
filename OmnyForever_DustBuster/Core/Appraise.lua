-- DustBuster: one item from what the client says about it to its Verdict
-- and the context of its tooltip lines. The one place the tooltip and the
-- Badge get a Verdict from.
local _, ns = ...

local Appraise = {}
ns.Appraise = Appraise

local Table, Verdict, Who = ns.Table, ns.Verdict, ns.Who

-- Bind types that mean the item is bound to whoever has it: when picked up, quest.
local BOUND_TYPES = { [1] = true, [4] = true }

-- item = { id, class, quality, level, vendor, bind } (the client's item
-- info); ctx = { bound (nil = not known: the bind type decides), skill (the
-- character's enchanting skill), enchanters (the account's other
-- Enchanters, Core/Enchanters.lua), price(id) → copper or nil, age(id) → days,
-- false (Auctionator keeps no age: older than 21 days) or nil (not known),
-- noPrices (Auctionator is missing), settings (Core/Settings.lua; nil: the
-- Verdict's defaults), pick(bucket) → the Yield to use and
-- the n of its Own Rates (Core/Rates.lua; nil: the Default Table) }.
-- Returns { result (Core/Verdict.lua), context (Core/Lines.lua), bucket };
-- nil when the item gets no Verdict.
function Appraise.Of(item, ctx)
  local bucket = Table.Bucket(item)
  if not bucket then return nil end
  local bound = ctx.bound
  if bound == nil then bound = BOUND_TYPES[item.bind] == true end
  local who = Who.Can({ skill = ctx.skill, required = Table.RequiredSkill(item.level), bound = bound,
    enchanters = ctx.enchanters })
  if not who.show then return nil end
  local settings = ctx.settings or {}
  local yield, own = Table.Yield(bucket), nil
  if ctx.pick then yield, own = ctx.pick(bucket) end
  local auction = not bound and ctx.price(item.id) or nil
  local result = Verdict.Of({ yield = yield, price = ctx.price, vendor = item.vendor, auction = auction,
    disenchant = who.disenchant, hours = settings.hours, caution = settings.caution })
  -- What disenchanting would give where it is no option, when the settings
  -- ask for it; false: a price is missing.
  local wouldGive
  if not who.disenchant and settings.showDisenchant == "always" then
    wouldGive = Verdict.DisenchantValue(yield, ctx.price) or false
  end

  -- The oldest price the values use.
  local maxAge, over = nil, false
  local function seen(id)
    if not ctx.price(id) then return end
    local a = ctx.age(id)
    if a == false then over = true
    elseif type(a) == "number" and (not maxAge or a > maxAge) then maxAge = a end
  end
  if who.disenchant or wouldGive then for _, m in ipairs(yield.materials) do seen(m.id) end end
  if auction then seen(item.id) end

  return {
    result = result, bucket = bucket,
    context = { verified = yield.verified, own = own, age = maxAge, ageOver = over or nil, by = who.by, need = who.need,
      have = who.have, bound = bound or nil, noPrices = ctx.noPrices, sellable = not bound or nil, wouldGive = wouldGive,
      hours = settings.hours or Verdict.DEFAULT_HOURS },
  }
end

local GEAR, NEVER_DISENCHANTED = { [2] = true, [4] = true }, { [1] = true, [5] = true }

-- White and legendary armor and weapons cannot be disenchanted, so they get no
-- Verdict of their own. Which is better for one, the vendor or the auction
-- house (Core/Verdict.lua's result), for a Module that sells; nil for anything
-- else. ctx as in Appraise.Of: bound, price, settings.
function Appraise.Plain(item, ctx)
  if not (GEAR[item.class] and NEVER_DISENCHANTED[item.quality]) then return nil end
  if type(item.vendor) ~= "number" or item.vendor <= 0 then return nil end
  local bound = ctx.bound
  if bound == nil then bound = BOUND_TYPES[item.bind] == true end
  local settings = ctx.settings or {}
  return Verdict.Of({ price = ctx.price, vendor = item.vendor, auction = not bound and ctx.price(item.id) or nil,
    disenchant = false, hours = settings.hours, caution = settings.caution })
end
