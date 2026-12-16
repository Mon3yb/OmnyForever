-- BetaCarrot: the lines of its section in the Omny Forever Minimap Button
-- tooltip (pure Lua, no WoW API; the Omny Forever Core AddOn writes the
-- "BetaCarrot" heading above them).
--
-- TooltipSection.Lines(paused, result, itemName, settings) -> list of lines
--   paused    true while BetaCarrot is Paused
--   result    the last Engine result, or nil before the first evaluation
--             (a Hand Override slot ends in " (by hand)", a Remembered Item
--             on its way back in " (back)")
--   itemName  function(itemID) -> display name
--   settings  the per-character settings (the Situations' names)
-- Each line is { kind, text } (kind "running", "paused", "active", "pending", "handOverride")
-- or { kind = "slot", left = Equipment Slot, right = item name }.
local _, ns = ...

local TooltipSection = {}
ns.TooltipSection = TooltipSection

function TooltipSection.Lines(paused, result, itemName, settings)
  local lines = {}
  if paused then
    lines[1] = { kind = "paused", text = "Paused - nothing is swapped (/carrot on resumes)" }
  else
    lines[1] = { kind = "running", text = "Running" }
  end
  if not result then return lines end
  local labels = ns.Situations.Labels(result.active, settings)
  lines[#lines + 1] = { kind = "active",
    text = "Active Situations: " .. (#labels > 0 and table.concat(labels, ", ") or "none") }
  if not paused then
    for _, slot in ipairs(ns.Slots.ORDER) do
      local itemID = result.resolved[slot]
      if itemID then
        local mark = result.handOverrides and result.handOverrides[slot] and " (by hand)"
          or result.restoring and result.restoring[slot] and " (back)" or ""
        lines[#lines + 1] = { kind = "slot", left = ns.Slots.LABEL[slot], right = itemName(itemID) .. mark }
      end
    end
  end
  if result.pending then lines[#lines + 1] = { kind = "pending", text = "Pending Swap after combat" } end
  if not paused and result.handOverrides and next(result.handOverrides) then
    lines[#lines + 1] = { kind = "handOverride", text = "Kept by hand - /carrot reset undoes it" }
  end
  return lines
end
