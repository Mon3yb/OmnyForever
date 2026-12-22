-- DingDong: the icon picker's icons and their search. Pure.
-- An icon: { name = its file name, label = "Misc Bell 01", uses = "Shay's Bell; ..." }.
local _, ns = ...

local Icons = {}
ns.Icons = Icons

-- What a player would type for these and the client's names do not say.
local TAGS = {
  INV_Misc_Coin_02 = "auction house ah money scan sell", INV_Letter_15 = "mail mailbox post", INV_Misc_Bell_01 = "alarm reminder ding",
  INV_Misc_PocketWatch_01 = "clock time timer cooldown watch", INV_Misc_Bag_08 = "bank bags inventory", INV_Misc_Rune_01 = "hearthstone home inn",
  INV_Misc_Note_01 = "quest list todo", INV_Misc_Book_09 = "trainer skill", INV_Misc_Key_04 = "dungeon attunement",
  INV_Misc_Head_Dragon_01 = "raid boss onyxia reset", INV_BannerPVP_02 = "battleground pvp honor", Trade_BlackSmithing = "repair",
  Trade_Alchemy = "transmute cooldown", INV_Fabric_MoonRag_01 = "mooncloth cooldown", INV_Potion_54 = "consumables",
  Spell_Nature_TimeStop = "time cooldown", Ability_Mount_RidingHorse = "mount travel",
}

local all, byName -- read once, when first asked for

local function add(name, uses, words)
  local spaced = name:gsub("[_%-]+", " ")
  local label = spaced:gsub("(%l)(%u)", "%1 %2")
  local icon = { name = name, label = (label:gsub("^INV ", "")), uses = uses }
  -- Both spellings of "RidingHorse"; the blank in front starts the first word.
  icon.own = (" " .. table.concat({ label, spaced, TAGS[name] or "" }, " ")):lower()
  icon.text = (" " .. uses .. " " .. words):lower()
  all[#all + 1] = icon
  byName[name:lower()] = icon
end

local function read()
  all, byName = {}, {}
  local data, line = {}, 0
  for name, uses, words in (ns.IconData or ""):gmatch("([^|\n]+)|([^|\n]*)|([^\n]*)") do
    line = line + 1
    data[name:lower()] = { name, uses, words, line }
  end
  ns.IconData = nil -- half a megabyte the picker no longer needs
  -- The suggested ones first, under the names saved Reminders know.
  for _, name in ipairs(ns.Book.ICONS) do
    local d = data[name:lower()]
    add(name, d and d[2] or "", d and d[3] or "")
    data[name:lower()] = nil
  end
  local rest = {}
  for _, d in pairs(data) do rest[#rest + 1] = d end
  table.sort(rest, function(a, b) return a[4] < b[4] end)
  for _, d in ipairs(rest) do add(d[1], d[2], d[3]) end
end

function Icons.Get(name)
  if not all then read() end
  return byName[tostring(name):lower()]
end

-- How well `text` holds `term`: 1 a whole word, 2 the start of one, 3 inside one, nil not.
local function rank(text, term)
  local best, from = nil, 1
  while true do
    local a, b = text:find(term, from, true)
    if not a then return best end
    local starts, ends = not text:sub(a - 1, a - 1):find("%w"), not text:sub(b + 1, b + 1):find("%w")
    if starts and ends then return 1 end
    best = math.min(best or 3, starts and 2 or 3)
    from = a + 1
  end
end

-- The icons that hold every word of `query`, the best matches first; without a
-- word all of them, the suggested ones first.
function Icons.Search(query)
  if not all then read() end
  local terms = {}
  for term in (query or ""):lower():gmatch("[^%s_%-:;,|]+") do terms[#terms + 1] = term end
  if #terms == 0 then return all end
  local found = {}
  for i, icon in ipairs(all) do
    local sum = 0
    for _, term in ipairs(terms) do
      local n = rank(icon.own, term) -- what it shows counts more than who uses it
      if not n then
        n = rank(icon.text, term)
        n = n and n + 3
      end
      if not n then sum = nil break end
      sum = sum + n
    end
    if sum then found[#found + 1] = { icon, sum * 100000 + i } end
  end
  table.sort(found, function(a, b) return a[2] < b[2] end)
  for i, f in ipairs(found) do found[i] = f[1] end
  return found
end
