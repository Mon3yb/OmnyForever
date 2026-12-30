-- BetaCarrot: Conditions (pure Lua, no WoW API).
--
-- The Building Blocks a Situation can use: the ones shared with SnackBar (the
-- Core's Logic/Conditions.lua, which also has the rules: AND, OR, negated)
-- and BetaCarrot's own:
--   FishingPole   a fishing pole in the Main Hand                (no values)
--   Gathering     values "Mining" | "Herbalism" | "Skinning" (mouseover, Gathering Hold)
-- SnackBar's Equipment Set is left out on purpose: a Situation that depends on
-- the gear worn would switch itself off by putting its own gear on, and back on
-- by taking it off again, without end.
-- Place values are Place entries (the Place rule: inside an instance only
-- instance entries match, outside only zone entries):
--   { kind = "zone", mapID, names }          a zone (uiMapID, enUS / deDE names)
--   { kind = "instance", instanceID, names } an instance (instance ID, names)
--   { kind = "current", mapID, instanceID, name }  "Add current zone" for a zone
--       the Zone List does not know: an instance entry when taken inside an
--       instance (instanceID set), a zone entry otherwise
--   { kind = "name", text }    typed: zone or subzone name outside, the instance
--                              name inside; any case, any language
--   { kind = "id", id }        typed: uiMapID outside, instance ID inside
-- IDs match first; names (the zone text, case-insensitive) are the fallback.
--
-- Conditions.Active(conditions, world, now) -> bool
-- Conditions.EntryFromText(text, places) -> entry | nil
-- Conditions.EntryFromWorld(world, places) -> entry | nil
--   `places` is a list of zone / instance entries (the Zone List): a typed name
--   or number, or the zone the player stands in, that is in it becomes that
--   entry (EntryFromWorld: an entry whose ID matches before one matching by
--   name); otherwise a "name" / "id" / "current" entry.
-- Conditions.SameValue(a, b) -> bool   the same value / Place entry (kind and ID)
-- Conditions.Fold(text) -> text for case-insensitive comparison (umlauts too)
local _, ns = ...

-- Seconds a Gathering Condition holds after the last mouseover.
local GATHERING_HOLD = 10

local OWN = {
  FishingPole = { name = "Fishing Pole", desc = "In your Main Hand",
    note = "You hold a fishing pole in your Main Hand.",
    holds = function(_, world) return world.fishingPole or false end },
  Gathering = { name = "Gathering", desc = "On mouseover", options = { "Mining", "Herbalism", "Skinning" },
    note = "The mouse was over an ore vein, a herb or a skinnable corpse, out of combat. Holds for "
      .. GATHERING_HOLD .. " s.",
    holds = function(values, world, now)
      local gathering = world.gathering
      if not gathering or (now or 0) - gathering.at >= GATHERING_HOLD then return false end
      for _, kind in ipairs(values) do if kind == gathering.kind then return true end end
      return false
    end },
}

local Conditions = (ns.SharedConditions or OmnyForever.SharedConditions).New({ "Talents", "InstanceType", "Group",
  "Resting", "Mounted", "FishingPole", "Gathering", "Place" }, OWN)
ns.Conditions = Conditions

Conditions.GATHERING_HOLD = GATHERING_HOLD

local places = ns.Places or OmnyForever.Places
for _, name in ipairs({ "Fold", "SameValue", "EntryFromText", "EntryFromWorld" }) do
  Conditions[name] = places[name]
end
