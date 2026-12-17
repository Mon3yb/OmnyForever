-- InstaYoink: DustBuster's Verdict of an item, from its public
-- OmnyForever_DustBuster.VerdictFor (an optional dependency). InstaYoink
-- never works out a Verdict itself. Read at the time of asking (DustBuster
-- may load later or not at all); guarded: it may be missing, error or give
-- something else.
local _, ns = ...

local Dust = {}
ns.Dust = Dust

local VERDICTS = { AH = true, vendor = true, DE = true }

local function verdictFor()
  local d = rawget(_G, "OmnyForever_DustBuster")
  local fn = type(d) == "table" and d.VerdictFor
  return type(fn) == "function" and fn or nil
end

-- Whether DustBuster's VerdictFor is there.
function Dust.Available()
  return verdictFor() ~= nil
end

-- DustBuster's Verdict of `count` of item `link` for the player's character:
-- "AH", "vendor" or "DE"; nil when there is none (not disenchantable, not
-- known yet, Unknown, no DustBuster).
function Dust.Verdict(link, count)
  local fn = verdictFor()
  if not fn then return nil end
  local ok, verdict = pcall(fn, link, count)
  if not ok or ns.Game.IsSecret(verdict) or not VERDICTS[verdict] then return nil end
  return verdict
end
