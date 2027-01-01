-- YardSale: which items in the bags are for sale, and why. Pure. In doubt an
-- item stays: what the client has not loaded or hides is never sold.
local _, ns = ...

local Pick = {}
ns.Pick = Pick

-- Whether the item in a bag slot is for sale: "mark" (the player's Mark),
-- "grey" or "verdict" (its rarity is switched on; DustBuster rates it best for
-- the vendor), else nil and why it stays (Text.STAYS).
-- item = { id, link, quality, bound, gear (armor or a weapon, no tool), equipBind (binds
--   when equipped), vendor (copper each), refundable, inSet (an equipment set),
--   protected (pinned or protected in EllesmereUI's bags), kept (Polestar keeps it
--   for a guide or quest) }
-- ctx = { marks, rarity (settings), worn ({ [id] = true } of this character; nil
--   while it is not known), best = function(id, bound) }
function Pick.Of(item, ctx)
  local mark = ctx.marks[item.id]
  if mark == "keep" then return nil, "keep" end
  if not item.vendor or item.vendor <= 0 then return nil, "no price" end
  if item.refundable then return nil, "refundable" end
  if item.inSet then return nil, "set" end
  if item.protected then return nil, "protected" end
  if mark == "sell" then return "mark" end
  if not item.quality then return nil, "unknown" end
  if not ctx.rarity[item.quality] then return nil, "rarity off" end
  if item.kept then return nil, "kept" end
  if item.quality == 0 then return "grey" end
  if not item.gear then return nil, "no gear" end
  if type(item.bound) ~= "boolean" or not ctx.worn then return nil, "unknown" end
  -- Bound although it binds when equipped: someone wore it.
  if ctx.worn[item.id] or (item.bound and item.equipBind) then return nil, "worn" end
  if ctx.best(item.id, item.bound) then return "verdict" end
  return nil, "worth more"
end

-- The items for sale in bag order, each with its `why` (Pick.Of).
function Pick.List(items, ctx)
  local out = {}
  for _, item in ipairs(items) do
    local why = Pick.Of(item, ctx)
    if why then
      item.why = why
      out[#out + 1] = item
    end
  end
  return out
end
