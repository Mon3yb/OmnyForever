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

-- The same for a column of prices: the smaller units are always there, with two
-- digits, so that they stand below each other: "1g 09s 00c".
function Text.Column(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  if g > 0 then return string.format("%dg %02ds %02dc", g, s, c) end
  if s > 0 then return string.format("%ds %02dc", s, c) end
  return c .. "c"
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

Text.WHY = { mark = "marked", grey = "grey", verdict = "vendor pays best" }

-- Names of the rarities, by quality.
Text.RARITY = { [0] = "Grey", "White", "Green", "Blue", "Epic", "Legendary" }

local GOES = {
  mark = "You marked it Sell.",
  grey = "Grey is on.",
  verdict = "DustBuster rates the vendor best for it.",
}
local STAYS = {
  keep = "You marked it Keep.",
  ["no price"] = "The game has not said its selling price yet.",
  refundable = "You can still return it for a refund.",
  set = "It is in an equipment set.",
  protected = "It is pinned or protected in EllesmereUI's bags.",
  quest = "It is a quest item. Mark it Sell if you don't need it.",
  ["no gear"] = "Without a mark only armor and weapons go, no tools.",
  worn = "You have worn it, or it was in your bags before YardSale.",
  boe = "It isn't bound yet, and a vendor would give it back soulbound. That switch is off.",
  ["worth more"] = "The vendor is not its best place, or its auction price is unknown.",
  unknown = "The game does not say enough about it.",
}

local function join(list)
  if #list < 2 then return list[1] or "" end
  return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

-- Why an item stays that is part of a BetaCarrot Situation (Others.Setup).
local function inSetup(setup)
  if setup[1] then return "BetaCarrot puts it on for " .. join(setup) .. "." end
  return setup.baseline and "BetaCarrot puts it back on when no Situation needs the slot." or "BetaCarrot does not say whether it needs it."
end

-- Why an item of the bags goes or stays: the line below them in /yard.
-- worthless: the vendor pays nothing for it, for certain.
function Text.Fate(name, quality, why, stays, worthless, setup)
  if worthless then return name .. ": stays. It has no selling price." end
  if why then return name .. ": goes to the vendor. " .. GOES[why] end
  if stays == "setup" then return name .. ": stays. " .. inSetup(setup or {}) end
  if stays == "rarity off" then return name .. ": stays. " .. (Text.RARITY[quality] or "Its rarity") .. " is off." end
  return name .. ": stays. " .. (STAYS[stays] or "")
end

-- The menu's entry Sell. blocked: why it cannot be chosen (Pick.Blocked).
local BLOCKED = { refundable = "can be refunded", set = "in an equipment set", setup = "BetaCarrot needs it", protected = "protected in your bags" }
function Text.SellEntry(blocked) return blocked and "Sell (" .. BLOCKED[blocked] .. ")" or "Sell" end

-- Added to a grey item that stays while EllesmereUI sells grey items by itself:
-- it does not know YardSale's Marks. What its own bags protect it keeps.
function Text.Ellesmere(quality, stays)
  if quality ~= 0 or stays == "protected" or stays == "refundable" or stays == "no price" then return "" end
  return " But EllesmereUI's Auto Sell Junk may sell it."
end

-- What choosing YardSale means for the AddOns in `list` (Others.AutoSellers).
function Text.ClashNote(list, grey)
  local parts = { "The other one is switched off. You can change that in its settings." }
  for _, s in ipairs(list) do
    if not s.off then parts[1] = "YardSale cannot switch off " .. s.name .. ": do that in its own settings." end
  end
  if not grey then parts[2] = "Grey is off in YardSale: switch it on in /yard, or grey items stay." end
  return table.concat(parts, " ")
end

-- What goes without a Mark with these switches. gear: whether anybody can say
-- what the vendor pays best for (DustBuster is there). boe: unbound gear too.
function Text.Rule(rarity, gear, boe)
  local names, parts = {}, {}
  for q = 1, 5 do if gear and rarity[q] then names[#names + 1] = Text.RARITY[q]:lower() end end
  if rarity[0] then parts[1] = "grey items" end
  if #names > 0 then parts[#parts + 1] = (boe and "" or "bound ") .. join(names) .. " armor and weapons the vendor pays best for" end
  if #parts == 0 then return "Nothing is sold without a mark." end
  return "Without a mark: " .. table.concat(parts, ", and ") .. "."
end

-- What would go now: `n` slots of the bags for `worth` copper. worn: some of it
-- is gear this character has worn, which waits for the button.
function Text.Now(n, worth, auto, worn)
  if n == 0 then return "Nothing in your bags would go now." end
  return Text.Items(n) .. " in your bags would go now, for " .. Text.Money(worth) .. ". "
    .. (auto and worn and "Ten at a time when a vendor opens, worn gear only by the button." or auto and "They go when a vendor opens, ten at a time." or "They go when you press the button at the vendor.")
end

-- The line in chat when a Batch does not start by itself (App.Sell).
function Text.Full(n)
  return Text.Items(n) .. " to sell. Not by itself this time: they would push the last ones out of Buyback. Look there, then press Continue."
end

-- The line in chat after a Batch; nil when there is nothing to say.
-- stopped: why it ended early ("combat", "cursor", "closed"), else nil.
function Text.Result(sold, worth, unsold, left, stopped)
  local parts = {}
  if sold > 0 then parts[1] = "sold " .. Text.Items(sold) .. " for " .. Text.Money(worth) .. "." end
  if stopped == "closed" then
    if left > 0 then parts[#parts + 1] = "Stopped: the vendor was closed. " .. Text.Items(left) .. " still to sell." end
    return parts[1] and table.concat(parts, " ") or nil
  end
  if stopped == "combat" then parts[#parts + 1] = "Stopped: you are in combat."
  elseif stopped == "cursor" then parts[#parts + 1] = "Stopped: your cursor holds an item, a spell or the repair hammer, or the game asks you about an item."
  elseif unsold > 0 then parts[#parts + 1] = Text.Items(unsold) .. " could not be sold." end
  if sold > 0 and left > unsold then
    parts[#parts + 1] = (left - unsold) .. " more to sell: check Buyback, then press Continue."
  end
  return parts[1] and table.concat(parts, " ") or nil
end
