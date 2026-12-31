-- YardSale: which items in the bags are for sale, and why. Pure. In doubt an
-- item stays: what the client has not loaded or hides is never sold.
local _, ns = ...

local Pick = {}
ns.Pick = Pick

-- Whether the item in a bag slot is for sale: "mark" (the player's Mark) or
-- "verdict" (DustBuster), else nil and why it stays.
-- item = { id, link, quality, bound, gear (armor or a weapon), equipBind (binds
--   when equipped), vendor (copper each), refundable, inSet (an equipment set),
--   protected (pinned or protected in EllesmereUI's bags) }
-- ctx = { marks, worn ({ [id] = true } of this character), verdict, quality
--   (settings), best = function(id, bound) }
function Pick.Of(item, ctx)
  local mark = ctx.marks[item.id]
  if mark == "keep" then return nil, "keep" end
  if not item.vendor or item.vendor <= 0 then return nil, "no price" end
  if item.refundable then return nil, "refundable" end
  if item.inSet then return nil, "set" end
  if item.protected then return nil, "protected" end
  if mark == "sell" then return "mark" end
  if not ctx.verdict or not item.gear then return nil, "not marked" end
  if not item.quality or item.quality < 2 or item.quality > ctx.quality then return nil, "quality" end
  if type(item.bound) ~= "boolean" then return nil, "unknown" end
  -- Bound although it binds when equipped: someone wore it.
  if ctx.worn[item.id] or (item.bound and item.equipBind) then return nil, "worn" end
  if ctx.best(item.id, item.bound) then return "verdict" end
  return nil, "worth more"
end

-- The items for sale in bag order, each with its `why` ("mark", "verdict").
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
