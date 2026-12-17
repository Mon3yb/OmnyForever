-- BetaCarrot: what the read-only Baseline view shows per Equipment Slot
-- (pure Lua, no WoW API).
--
-- BaselineView.Card(slot, baseline, result, equipped, settings) -> card
--   baseline  the Baseline (see Engine)
--   result    the last Engine result (decidedBy, restoring, missing)
--   equipped  { [slot] = itemID? } what is worn now
--   settings  the per-character settings (the Situations' names)
-- card = { kind, itemID?, text, situation? }, kind one of
--   "unknown"   no entry yet
--   "empty"     the Baseline is empty: nothing comes back
--   "situation" a Situation decides the slot: the item comes back when it ends
--   "missing"   in neither bags nor equipment (kept in the Baseline)
--   "coming"    on its way back
--   "worn"      worn in its slot now
--   "waiting"   anything else (worn in the partner slot, Off Hand next to a two-handed weapon)
local _, ns = ...

local BaselineView = {}
ns.BaselineView = BaselineView

function BaselineView.Card(slot, baseline, result, equipped, settings)
  local itemID = baseline[slot]
  if itemID == nil then
    return { kind = "unknown", text = "Not known yet: learned when no Situation decides the slot" }
  end
  if itemID == false then return { kind = "empty", text = "Empty: nothing comes back here" } end
  local situation = result.decidedBy and result.decidedBy[slot]
  if situation then
    local name = ns.Situations.Labels({ situation }, settings)[1]
    return { kind = "situation", itemID = itemID, situation = situation, text = "Comes back when " .. name .. " ends" }
  end
  if result.missing and result.missing[slot] then
    return { kind = "missing", itemID = itemID, text = "Missing: not in your bags. Comes back once it is." }
  end
  if result.restoring and result.restoring[slot] then
    return { kind = "coming", itemID = itemID, text = "Coming back" }
  end
  if equipped[slot] == itemID then return { kind = "worn", itemID = itemID, text = "Worn now" } end
  return { kind = "waiting", itemID = itemID, text = "Waiting" }
end
