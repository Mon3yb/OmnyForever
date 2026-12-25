-- GoldDigger: the Hoard (pure): what the characters hold in their bags,
-- banks and mail and what it is worth at today's prices. A holder is one
-- character:
--   { character, bags = { stack, ... }, bank = { ... }, mail = { ... } }
-- with stack = { id, link, count, bound (soulbound) }; `bank` nil when its
-- bank was never seen.
local _, ns = ...

local Hoard = {}
ns.Hoard = Hoard

-- The places a Hoard is kept in, in the order they are shown.
Hoard.PLACES = { "bags", "bank", "mail" }

local WORTHLESS, WAITING, IGNORED = "worthless", "waiting", "ignored"

-- What `holders` hold, valued with `pricesOf(id)` (the prices of one item for
-- ItemValue.Of, nil while the client does not know it; asked once per item).
-- `only` narrows the items: `character` (that one alone), `place` (one of
-- Hoard.PLACES). Returns
--   bags, bank, mail,   the worth of each place and of all, in copper; all
--   total               characters, whatever `only` says
--   characters          every holder: { character, bags, bank (nil: never
--                       seen), mail, total }, the richest first, whatever
--                       `only` says
--   items               { id, link, bags, bank, mail (how many lie there), count,
--                       each, value, source }, the most
--                       valuable first; one row per item, name and price source
--   shown               the worth of `items` together
--   worthless, waiting  how many items have no price at all, and how many
--                       the client does not know yet (both in no row)
--   ignored             how many an Item Exception leaves out (in no row)
--   ignoredItems        those as { id, link, name, bags, bank, mail, count },
--                       one row per item, by name
--   loading             the client does not know every item yet: the totals
--                       still miss some
-- A soulbound stack cannot be traded: it is worth its vendor price.
function Hoard.View(holders, pricesOf, only)
  only = only or {}
  local view = { bags = 0, bank = 0, mail = 0, total = 0, characters = {}, items = {}, ignoredItems = {}, shown = 0, worthless = 0, waiting = 0, ignored = 0, loading = false }
  local prices, rows, noted, ignored = {}, {}, {}, {}

  local function price(id)
    if prices[id] == nil then prices[id] = pricesOf(id) or false end
    return prices[id]
  end
  -- Counts the item `id` once among the worthless or the waiting.
  local function noteOnce(what, id)
    local key = what .. id
    if noted[key] then return end
    noted[key] = true
    view[what] = view[what] + 1
  end
  local function addRow(stack, place, value, source)
    local name = ns.Format.LinkName(stack.link) or ""
    local key = stack.id .. "\0" .. name .. "\0" .. source
    local row = rows[key]
    if not row then
      row = { id = stack.id, link = stack.link, bags = 0, bank = 0, mail = 0, count = 0, value = 0, source = source, name = name }
      rows[key] = row
      view.items[#view.items + 1] = row
    end
    row[place] = row[place] + stack.count
    row.count, row.value = row.count + stack.count, row.value + value
    view.shown = view.shown + value
  end

  local function addIgnored(stack, place)
    local row = ignored[stack.id]
    if not row then
      row = { id = stack.id, link = stack.link, name = ns.Format.LinkName(stack.link) or "", bags = 0, bank = 0, mail = 0, count = 0 }
      ignored[stack.id] = row
      view.ignoredItems[#view.ignoredItems + 1] = row
    end
    row[place], row.count = row[place] + stack.count, row.count + stack.count
  end

  for _, holder in ipairs(holders) do
    local sums = { character = holder.character, bags = 0, bank = holder.bank and 0 or nil, mail = 0, total = 0 }
    view.characters[#view.characters + 1] = sums
    local isShown = only.character == nil or only.character == holder.character
    for _, place in ipairs(Hoard.PLACES) do
      for _, stack in ipairs(holder[place] or {}) do
        local known = price(stack.id)
        local value, source = 0, nil
        if known then
          value, source = ns.ItemValue.Of(stack.bound and { vendor = known.vendor, exception = known.exception } or known, stack.count)
        end
        view.loading = view.loading or not known
        sums[place], sums.total = sums[place] + value, sums.total + value
        if isShown and (only.place == nil or only.place == place) then
          if not known then noteOnce(WAITING, stack.id)
          elseif source == IGNORED then addIgnored(stack, place)
          elseif value == 0 then noteOnce(WORTHLESS, stack.id)
          else addRow(stack, place, value, source) end
        end
      end
      view[place] = view[place] + (sums[place] or 0)
    end
  end
  view.total = view.bags + view.bank + view.mail
  view.ignored = #view.ignoredItems

  for _, row in ipairs(view.items) do
    row.each = row.value / row.count
  end
  table.sort(view.items, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    if a.name ~= b.name then return a.name < b.name end
    if a.id ~= b.id then return a.id < b.id end
    return a.source < b.source
  end)
  table.sort(view.ignoredItems, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  table.sort(view.characters, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return a.character < b.character
  end)
  return view
end

-- `items` (rows of Hoard.View) in the order `by`, a new list: "rarity" the
-- highest quality first (Format.LinkQuality; a link that names none after the
-- poor ones), within one quality and for any other `by` as they were.
function Hoard.Sorted(items, by)
  local list, order, quality = {}, {}, {}
  for i, item in ipairs(items) do
    list[i], order[item] = item, i
    quality[item] = by == "rarity" and ns.Format.LinkQuality(item.link) or -1
  end
  table.sort(list, function(a, b)
    if quality[a] ~= quality[b] then return quality[a] > quality[b] end
    return order[a] < order[b]
  end)
  return list
end

-- Lower case, the accented letters of Latin-1 in UTF-8 too ("Ü" is "\195\156", "ü" "\195\188").
local function folded(text)
  return (text:lower():gsub("\195([\128-\158])", function(c) return "\195" .. string.char(c:byte() + 32) end))
end

-- Those of `items` (rows of Hoard.View) a typed `text` finds, in their order:
-- every word of it is part of the item's name, whatever the order and case.
-- The name is the stored link's, so an item the client has not loaded is
-- found, too. Second result: their worth together, in copper. A text without
-- a word finds them all.
function Hoard.Search(items, text)
  local words, found, worth = {}, {}, 0
  for word in folded(text or ""):gmatch("%S+") do words[#words + 1] = word end
  for _, item in ipairs(items) do
    local name, matches = folded(item.name), true
    for _, word in ipairs(words) do matches = matches and name:find(word, 1, true) ~= nil end
    if matches then
      found[#found + 1] = item
      worth = worth + (item.value or 0)
    end
  end
  return found, worth
end
