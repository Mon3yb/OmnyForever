-- DustBuster: the tooltip lines of one Verdict. Each line is { left, right?,
-- color, rightColor?, win?, bar? }; the color is a key the UI turns into a
-- colour ("disenchant", "vendor", "auction", "unknown", "risk", "dim",
-- "old"). A value's line has its bar { from, fill, risk } (shares of the
-- highest value shown: where it starts, the value, the Deposit at stake);
-- win: it is the Verdict's own.
local _, ns = ...

local Lines = {}
ns.Lines = Lines

local Money, Table, Verdict = ns.Money, ns.Table, ns.Verdict

-- Prices older than this many days are marked old.
Lines.OLD_DAYS = 7

local NAMES = { disenchant = "Disenchant", vendor = "Vendor", auction = "Auction", unknown = "?" }

local function names(ids)
  local out = {}
  for i, id in ipairs(ids) do out[i] = Table.MaterialName(id) or ("item " .. id) end
  return table.concat(out, ", ")
end

-- "old prices: 9 days"; nil when no price used is old.
local function oldPrices(ctx)
  if ctx.ageOver then return "old prices: over 21 days" end
  if type(ctx.age) == "number" and ctx.age > Lines.OLD_DAYS then return "old prices: " .. ctx.age .. " days" end
end

-- The basis and price age line: "default table, verified · prices up to 2
-- days old", and whether it is about old prices.
local function basis(ctx)
  local text = ctx.own and ("own rates, n=" .. ctx.own) or ("default table, " .. (ctx.verified and "verified" or "unverified"))
  local old = oldPrices(ctx)
  if old then
    text = text .. " · " .. old
  elseif ctx.age == 0 then
    text = text .. " · prices from today"
  elseif type(ctx.age) == "number" then
    text = text .. " · prices up to " .. ctx.age .. (ctx.age == 1 and " day old" or " days old")
  end
  return { left = text, color = old and "old" or "dim" }
end

-- The values' lines with their bars, in a fixed order: Disenchant when it is
-- an option (or asked for), Vendor always, Auction when the item can be sold
-- there, and what is lost when it does not sell.
local function values(r, ctx, out)
  local disenchant = r.disenchant or ctx.wouldGive or nil
  local highest = math.max(r.vendor, disenchant or 0, r.auction or 0)
  local function share(copper) return highest > 0 and copper / highest or 0 end
  local function add(key, value, none)
    local risk = key == "auction" and r.deposit or 0
    out[#out + 1] = { left = NAMES[key], right = value and Money.Short(value) or none, color = key, win = r.verdict == key,
      bar = { from = 0, fill = share((value or 0) - risk), risk = share(risk) } }
  end
  if disenchant or r.verdict == "unknown" or ctx.wouldGive == false then add("disenchant", disenchant, "?") end
  add("vendor", r.vendor)
  if r.auction or (ctx.sellable and not ctx.noPrices) then add("auction", r.auction, "no price") end
  if r.deposit then
    out[#out + 1] = { left = "if unsold", right = "-" .. Money.Short(r.deposit), color = "risk",
      bar = { from = share(r.auction - r.deposit), fill = 0, risk = share(r.deposit) } }
  end
end

-- A bar's segments in whole pixels of `width`: from (empty), fill, risk,
-- rest (empty). Together always `width`; what is not nothing gets a pixel.
function Lines.Segments(bar, width)
  local function px(share) return math.floor(share * width + 0.5) end
  local start = bar.from + bar.fill
  local risk = bar.risk > 0 and math.max(1, px(start + bar.risk) - px(start)) or 0
  local at = math.min(px(start), width - risk)
  if bar.fill > 0 then at = math.max(1, at) end
  return { from = bar.fill > 0 and 0 or at, fill = bar.fill > 0 and at or 0, risk = risk, rest = width - at - risk }
end

-- The lines for Verdict r (Core/Verdict.lua) with ctx = { verified, own (n
-- of the Own Rates in use, nil = the Default Table), age (days of the oldest
-- price used), ageOver (a price used is older than Auctionator says),
-- by ("you", an Enchanter's name, nil = none known), need (the skill no
-- Enchanter has yet), bound (the item is bound to the player's character:
-- only its own skill counts), have (that skill, when too low), noPrices
-- (Auctionator is missing), sellable (the auction house takes it), wouldGive
-- (the Disenchant Value though it is no option, false = not known, nil = not
-- asked for), hours (the auction's length) }. details: also what the values
-- are based on.
function Lines.For(r, ctx, details)
  local out = {}
  local head = { left = "DustBuster: " .. NAMES[r.verdict], color = r.verdict }
  if r.risky then head.right, head.rightColor = "AH too risky", "dim"
  elseif r.margin then head.right = (r.margin > 0 and "+" or "") .. Money.Short(r.margin) end
  out[#out + 1] = head
  values(r, ctx, out)
  -- Whether disenchanting is one of its options (Unknown: it is, its value is not known).
  local canDisenchant = r.disenchant ~= nil or r.verdict == "unknown"
  if ctx.noPrices and (canDisenchant or ctx.sellable or ctx.wouldGive ~= nil) then
    out[#out + 1] = { left = "no prices (Auctionator missing)", color = "unknown" }
  elseif #r.missing > 0 then
    out[#out + 1] = { left = "no price: " .. names(r.missing), color = "unknown" }
  end
  if details then
    if #r.ignored > 0 and not ctx.noPrices then
      out[#out + 1] = { left = "left out (no price): " .. names(r.ignored), color = "dim" }
    end
    if r.deposit then
      out[#out + 1] = { left = "deposit for " .. ctx.hours .. " h: " .. Verdict.DEPOSIT[ctx.hours] .. "% of the vendor price",
        color = "dim" }
    end
  end
  -- The basis and price age, when a price or the Default Table went into the values.
  if canDisenchant or r.auction or ctx.wouldGive then
    local old = oldPrices(ctx)
    if details then out[#out + 1] = basis(ctx)
    elseif old then out[#out + 1] = { left = old, color = "old" } end
  end
  if ctx.bound and not canDisenchant then
    out[#out + 1] = { left = "bound: only the vendor (no enchanting on this character)", color = "dim" }
  elseif ctx.bound and ctx.need then
    out[#out + 1] = { left = "bound: needs skill " .. ctx.need .. " (you have " .. tostring(ctx.have) .. ")", color = "dim" }
  -- Who disenchants it, when disenchanting is an option and not the player's own character.
  elseif ctx.by ~= "you" and canDisenchant then
    local who = ctx.by and (ctx.by .. " can disenchant it")
      or ctx.need and ("no enchanter has skill " .. ctx.need .. " yet") or "no enchanter known"
    out[#out + 1] = { left = who, color = "dim" }
  end
  return out
end
