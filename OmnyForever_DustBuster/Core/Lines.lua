-- DustBuster: the tooltip lines of one Verdict. Each line is { left, right?,
-- color? }; the color is a key the UI turns into a colour ("disenchant",
-- "vendor", "auction", "unknown", "dim", "old").
local _, ns = ...

local Lines = {}
ns.Lines = Lines

local Money, Table = ns.Money, ns.Table

-- Prices older than this many days are marked old.
Lines.OLD_DAYS = 7

local NAMES = { disenchant = "Disenchant", vendor = "Vendor", auction = "Auction", unknown = "?" }

local function names(ids)
  local out = {}
  for i, id in ipairs(ids) do out[i] = Table.MaterialName(id) or ("item " .. id) end
  return table.concat(out, ", ")
end

-- The basis and price age line: "default table, verified · prices up to 2
-- days old", and whether it is about old prices.
local function basis(ctx)
  local text = ctx.own and ("own rates, n=" .. ctx.own) or ("default table, " .. (ctx.verified and "verified" or "unverified"))
  local old = false
  if ctx.ageOver then
    text, old = text .. " · old prices: over 21 days", true
  elseif type(ctx.age) == "number" then
    if ctx.age > Lines.OLD_DAYS then
      text, old = text .. " · old prices: " .. ctx.age .. " days", true
    elseif ctx.age == 0 then
      text = text .. " · prices from today"
    else
      text = text .. " · prices up to " .. ctx.age .. (ctx.age == 1 and " day old" or " days old")
    end
  end
  return { left = text, color = old and "old" or "dim" }
end

-- The lines for Verdict r (Core/Verdict.lua) with ctx = { verified, own (n
-- of the Own Rates in use, nil = the Default Table), age (days of the oldest
-- price used), ageOver (a price used is older than Auctionator says),
-- by ("you", an Enchanter's name, nil = none known), need (the skill no
-- Enchanter has yet), bound (the item is bound to the player's character:
-- only its own skill counts), have (that skill, when too low), noPrices
-- (Auctionator is missing) }.
function Lines.For(r, ctx)
  local out = {}
  local head = { left = "DustBuster: " .. NAMES[r.verdict], color = r.verdict }
  if r.margin then head.right = Money.Signed(r.margin) end
  out[#out + 1] = head
  if r.disenchant then
    out[#out + 1] = { left = "Disenchant", right = Money.Text(r.disenchant) }
  elseif r.verdict == "unknown" then
    out[#out + 1] = { left = "Disenchant", right = "?" }
  end
  out[#out + 1] = { left = "Vendor", right = Money.Text(r.vendor) }
  if r.auction then out[#out + 1] = { left = "Auction", right = Money.Text(r.auction) } end
  -- Whether disenchanting is one of its options (Unknown: it is, its value is not known).
  local canDisenchant = r.disenchant ~= nil or r.verdict == "unknown"
  if ctx.noPrices and canDisenchant then
    out[#out + 1] = { left = "no prices (Auctionator missing)", color = "unknown" }
  elseif #r.missing > 0 then
    out[#out + 1] = { left = "no price: " .. names(r.missing), color = "unknown" }
  end
  if #r.ignored > 0 and not ctx.noPrices then out[#out + 1] = { left = "left out (no price): " .. names(r.ignored), color = "dim" } end
  -- The basis and price age, when a price or the Default Table went into the values.
  if canDisenchant or r.auction then out[#out + 1] = basis(ctx) end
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
