-- YardSale: its texts: money, the button at the vendor, the line in chat. Pure.
local _, ns = ...

local Text = {}
ns.Text = Text

-- Copper as "1g 9s 50c", zero units left out.
function Text.Money(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

function Text.Items(n) return n .. (n == 1 and " item" or " items") end

-- The button's label with `n` items for sale. again: a Batch was already sold
-- at this visit, so a press continues with the next one.
function Text.Button(n, selling, again)
  if selling then return "Selling..." end
  if n == 0 then return "Nothing to sell" end
  local limit = ns.Batch.LIMIT
  local verb = again and "Continue: " or "Sell "
  if n > limit then return verb .. limit .. " of " .. n end
  return verb .. Text.Items(n)
end

Text.WHY = { mark = "marked", verdict = "DustBuster: vendor" }

-- The line in chat after a Batch; nil when there is nothing to say.
-- stopped: why it ended early ("combat", "cursor"), else nil.
function Text.Result(sold, worth, unsold, left, stopped)
  local parts = {}
  if sold > 0 then parts[1] = "sold " .. Text.Items(sold) .. " for " .. Text.Money(worth) .. "." end
  if stopped == "combat" then parts[#parts + 1] = "Stopped: you are in combat."
  elseif stopped == "cursor" then parts[#parts + 1] = "Stopped: your cursor holds an item, a spell or the repair hammer, or the game asks you about an item."
  elseif unsold > 0 then parts[#parts + 1] = Text.Items(unsold) .. " could not be sold." end
  if sold > 0 and left > unsold then
    parts[#parts + 1] = (left - unsold) .. " more to sell: check Buyback, then press Continue."
  end
  return parts[1] and table.concat(parts, " ") or nil
end
