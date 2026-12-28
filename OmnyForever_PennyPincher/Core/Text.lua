-- PennyPincher: the lines under the Create Auction button. Pure.
local _, ns = ...

local Text = {}
ns.Text = Text

-- The Mark of each rating but "good", as a texture.
Text.ICONS = {
  loss = "Interface\\RaidFrame\\ReadyCheck-NotReady",
  thin = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
}

local COINS = { "Gold", "Silver", "Copper" }

-- Copper with the game's coin icons, zero units left out: "1 (gold) 5 (copper)".
function Text.Money(copper)
  copper = math.floor(math.abs(copper) + 0.5)
  local units, out = { math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100 }, {}
  for i, n in ipairs(units) do
    if n > 0 or (i == 3 and #out == 0) then
      out[#out + 1] = n .. "|TInterface\\MoneyFrame\\UI-" .. COINS[i] .. "Icon:0:0:2:0|t"
    end
  end
  return table.concat(out, " ")
end

function Text.Signed(copper)
  return (copper > 0 and "+" or copper < 0 and "-" or "") .. Text.Money(copper)
end

-- The three rows { label, value, note? } for a result of Margin.Of; the last
-- one is the Margin, with what one of them brings as its note.
function Text.Rows(r, count)
  local rows = {
    { "After 5% cut", Text.Money(r.net) }, { "Vendor pays", Text.Money(r.vendor) }, { "Margin", Text.Signed(r.margin) },
  }
  if count > 1 then rows[3][3] = "(" .. Text.Signed(r.each) .. " each)" end
  return rows
end

-- "Fine from 5s 27c each." when the price is not good; nil when it is.
function Text.Fix(r, from)
  if r.rating == "good" or not from then return nil end
  return "Fine from " .. Text.Money(from) .. " each."
end

-- The Usual Price when the price is far from it (Usual.Compare), else nil.
function Text.Hint(compare, usual)
  if not compare then return nil end
  return (compare == "low" and "Price dip: usually " or "Usually only ") .. Text.Money(usual)
end

-- How the rows share `height`: how many show (3, or 1: the Margin), whether the
-- line below them does, and how far apart they stand. They spread out as far as
-- there is room, between 14 (just readable) and 20 (as airy as the game's own).
function Text.Fit(height, hasLine)
  local line = hasLine and 1 or 0
  local function apart(lines) return math.min(20, math.floor(height / lines)) end
  if apart(3 + line) >= 14 then return 3, hasLine, apart(3 + line) end
  if apart(1 + line) >= 14 then return 1, hasLine, apart(1 + line) end
  return 1, false, 14
end
