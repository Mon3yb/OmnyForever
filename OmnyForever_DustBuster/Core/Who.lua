-- DustBuster: who can disenchant an item, and so whether disenchanting is
-- one of its options. The player's character when its skill is enough;
-- otherwise, for an item that is not bound, an Enchanter of the account the
-- player can send it to. A bound item stays with the player's character: on
-- an Enchanter whose skill is too low it keeps disenchanting as an option
-- (naming the skill it needs), on a character without enchanting it goes to
-- the vendor. Every Disenchantable Item gets a Verdict.
local _, ns = ...

local Who = {}
ns.Who = Who

-- args = { skill (the character's enchanting skill, nil = none), required
-- (the item's Required Skill), bound, enchanters (the account's other
-- Enchanters { { name, skill }, ... }) }. Returns { show, disenchant, by,
-- need, bound, have }: show = whether the item gets a Verdict (always);
-- bound = the item is bound, so only the player's own skill counts; have =
-- that skill, when too low; disenchant = whether
-- disenchanting is one of its options; by = "you" or the Enchanter to send it
-- to (the one with the lowest skill that suffices: a higher one may be
-- needed for other items); need = the Required Skill no Enchanter has yet
-- (with an Enchanter known, the player's own character too); neither = no
-- Enchanter known.
function Who.Can(args)
  if type(args.skill) == "number" and args.skill >= args.required then
    return { show = true, disenchant = true, by = "you" }
  end
  if args.bound then
    -- Bound to the player's character: no other Enchanter can take it.
    if type(args.skill) == "number" then
      return { show = true, disenchant = true, bound = true, need = args.required, have = args.skill }
    end
    return { show = true, disenchant = false, bound = true }
  end
  local best
  for _, e in ipairs(args.enchanters or {}) do
    if e.skill >= args.required and (not best or e.skill < best.skill) then best = e end
  end
  if best then return { show = true, disenchant = true, by = best.name } end
  -- An Enchanter is known (the player's own character, or another one), only its skill is too low.
  if type(args.skill) == "number" or (args.enchanters and #args.enchanters > 0) then
    return { show = true, disenchant = true, need = args.required }
  end
  return { show = true, disenchant = true }
end
