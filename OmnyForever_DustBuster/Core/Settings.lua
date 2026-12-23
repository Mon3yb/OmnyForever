-- DustBuster: the account's settings, made valid from what was saved: the
-- Own Rates' (Core/Rates.lua), the ones the Verdict uses and the tooltip's.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

local Verdict = ns.Verdict

-- When the tooltip shows the Disenchant Value: "possible" (disenchanting is
-- one of the item's options) or "always" (also a bound item this character
-- cannot disenchant).
Settings.SHOW_DISENCHANT = { possible = true, always = true }

-- { useOwn, sampleSize, hours (the auction's length), caution, showDisenchant,
-- bars (whether the tooltip draws them) }; what is missing or junk is the default.
function Settings.From(saved)
  saved = type(saved) == "table" and saved or {}
  local s = ns.Rates.Settings(saved)
  s.hours = Verdict.DEPOSIT[saved.hours] and saved.hours or Verdict.DEFAULT_HOURS
  s.caution = Verdict.CAUTION[saved.caution] and saved.caution or Verdict.DEFAULT_CAUTION
  s.showDisenchant = Settings.SHOW_DISENCHANT[saved.showDisenchant] and saved.showDisenchant or "possible"
  s.bars = saved.bars ~= false
  return s
end
