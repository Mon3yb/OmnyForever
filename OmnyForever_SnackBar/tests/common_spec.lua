-- The Common Snacks and reading an item ID from typed text.
local H = require("harness")
local ns = H.loadCore()
local Common = ns.Common

print("Common")

H.test("the offer puts the other characters' Snacks first and leaves out tracked ones", function()
  local offer = Common.Offer({ 999, 13510 }, { [13452] = true })
  H.eq({ offer[1], offer[2] }, { 999, 13510 })
  local seen = {}
  for _, id in ipairs(offer) do
    H.eq(seen[id], nil, "offered twice: " .. id)
    seen[id] = true
  end
  H.eq(seen[13452], nil)
  H.eq(seen[13444], true)
end)

H.test("every Common Snack is a positive item ID, listed once", function()
  local seen = {}
  for _, group in ipairs(Common.GROUPS) do
    for _, id in ipairs(group.ids) do
      H.eq(type(id) == "number" and id > 0 and not seen[id], true, "bad or repeated: " .. tostring(id))
      seen[id] = true
    end
  end
end)

H.test("the Weapon group offers every weapon Snack of the original game and Forever's imbue scrolls", function()
  -- Left out: Forever's copies of Classic items (the same name twice in the
  -- tab) and items of the Season of Discovery in the client data.
  local leftOut = { [287978] = true, [287979] = true, [287980] = true, [211845] = true, [217345] = true,
    [217346] = true, [217347] = true, [226374] = true, [234444] = true, [228980] = true, [232611] = true }
  local offered = {}
  for _, group in ipairs(Common.GROUPS) do
    if group.name == "Weapon" then for _, id in ipairs(group.ids) do offered[id] = true end end
  end
  H.eq(offered[20746], true, "Lesser Wizard Oil")
  for id in pairs(ns.Weapons.ITEMS) do
    if not leftOut[id] then H.eq(offered[id], true, "not offered: " .. id .. " " .. ns.Weapons.ITEMS[id].name) end
  end
end)

H.test("an item ID from a link, item:123 or a number", function()
  H.eq(Common.ParseID("|cffffffff|Hitem:13510::::::::60:::::|h[Flask of the Titans]|h|r"), 13510)
  H.eq(Common.ParseID("item:13444"), 13444)
  H.eq(Common.ParseID(" 8932 "), 8932)
  H.eq(Common.ParseID("Roast Raptor"), nil)
  H.eq(Common.ParseID("0"), nil)
  H.eq(Common.ParseID(nil), nil)
end)

H.test("a search takes every word, in any order and case, from the name and the kind", function()
  local words = { [1] = "Elixir of the Mongoose Elixirs", [2] = "Elixir of Greater Agility Elixirs", [3] = "Flask of the Titans Flasks", [4] = " Food Food, drink" }
  local function search(text) return Common.Search({ 3, 2, 1, 4 }, text, function(id) return words[id] end) end
  H.eq(search("ELIXIR"), { 2, 1 })
  H.eq(search(" agility  greater "), { 2 })
  H.eq(search("the"), { 3, 1 })
  H.eq(search("food"), { 4 }) -- its name is not loaded yet
  H.eq(search("%a"), {}) -- no pattern
  H.eq(search("3"), { 3 }) -- an item ID is that item only
end)

H.test("mana every 5 seconds is found however the game words it", function()
  for _, text in ipairs({ "Regenerate 12 mana per 5 sec for 1 hour.", "Drink to regenerate 20 mana every 5 sec.",
    "it restores 15 mana to the caster every 5 seconds and increases" }) do
    local function search(typed) return Common.Search({ 1 }, typed, function() return Common.EffectWords(text) end) end
    H.eq(search("mp5"), { 1 })
    H.eq(search("mana per 5"), { 1 })
    H.eq(search("mana every 5"), { 1 })
  end
  H.eq(Common.EffectWords("Restores 1800 mana."), "Restores 1800 mana.")
end)

H.test("an abbreviation goes by its meaning, not by its letters", function()
  local words = {
    [1] = "Major Troll's Blood Elixir Regenerate 20 health every 5 sec for 1 hour.",
    [2] = "Elixir of Wicked Regeneration Drink to restore 10 health and 8 mana every 5 sec. Lasts for 30 min.",
    [3] = "Raptor Rouladen gain 10 Attack Power for 15 min.",
    [4] = "Wizard Oil While applied to target weapon it increases spell damage and healing by up to 24.",
    [5] = "Elixir of Fire Power Increases spell fire damage by up to 40 for 30 min.",
    [6] = "Very Berry Cream Increases damage done from spells by up to 23 for 1 hour.",
    [7] = "Elixir of the Mongoose Increases Agility by 25.",
    [5634] = "Free Action Potion Makes you immune to Stun.",
    [9] = "Restorative Potion Removes 1 magic effect on you every 5 seconds for 30 seconds.",
    [10] = "Smoked Desert Dumplings Restores 2,148 health over 30 sec. gain 20 Strength",
    [11] = "Mageblood Elixir Regenerate 12 mana per 5 sec for 1 hour.",
    [12] = "Dreamless Sleep Potion heals 2100 Health and 2100 Mana.",
  }
  local ids = { 1, 2, 3, 4, 5, 6, 7, 5634, 9, 10, 11, 12 }
  local function search(text) return Common.Search(ids, text, function(id) return words[id] end) end
  H.eq(search("hp5"), { 1, 2 })
  H.eq(search("MP5"), { 2, 11 })
  H.eq(search("ap"), { 3 })
  H.eq(search("sp"), { 4, 5, 6 })
  H.eq(search("sd fire"), { 5 })
  H.eq(search("hp"), { 1, 2, 10, 12 })
  H.eq(search("mp"), { 2, 11, 12 })
  H.eq(search("agi"), { 7 })
  H.eq(search("fap"), { 5634 })
end)

H.test("the stats by their abbreviations, only where an item gives them", function()
  local words = {
    [1] = "Elixir of Brute Force Increases Strength and Stamina by 18 for 1 hour.",
    [2] = "Kreeg's Stout Beatdown Increases Spirit by 25, but decreases Intelligence by 5 for 15 min.",
    [3] = "Raptor Punch Increases your Intellect by 5 and decreases your Stamina by 5 for 15 min.",
    [4] = "Wound Poison Each strike has a 30% chance of poisoning, stacks up to 5 times, into the wound, spider",
    [5] = "Fire-toasted Bun Improves your chance to hit with attacks by 2% for 1 hour.",
    [6] = "Flask of Natural Accuracy Increases your Stamina by 40. you also gain 2% Hit Chance.",
    [7] = "Grilled Squid chance to get a critical hit by 1%, critical hit chance by 1%",
  }
  local function search(text) return Common.Search({ 1, 2, 3, 4, 5, 6, 7 }, text, function(id) return words[id] end) end
  H.eq(search("str"), { 1 })
  H.eq(search("sta"), { 1, 6 })
  H.eq(search("stam"), { 1, 6 })
  H.eq(search("int"), { 3 })
  H.eq(search("spi"), { 2 })
  H.eq(search("hit"), { 5, 6 })
  H.eq(search("str sta"), { 1 })
  H.eq(search("str, sta"), { 1 })
  H.eq(search("sta,hit"), { 6 })
  H.eq(search("str,"), { 1 }) -- while the next one is typed
end)

H.test("res finds what protects from magic, with a school only from that or from all", function()
  local words = {
    [1] = "Magic Resistance Potion Increases your resistance to all schools of magic by 50 for 3 min.",
    [2] = "Greater Fire Protection Potion Absorbs 1,950 to 3,250 fire damage.  Lasts 1 hour.",
    [3] = "Frost Protection Potion Absorbs 1625 frost damage.  Lasts 1 hour.",
    [4] = "Gift of Arthas Increases resistance to shadow by 10.",
    [5] = "Scroll of Imbue Baleflame reducing your spell targets' Fire resistance by 10.",
    [6] = "Restorative Potion Removes 1 magic, curse, poison or disease effect",
    [7] = "Elixir of Fire Power Increases spell fire damage by up to 40.",
    [8] = "Stone Shell Absorbs 500 physical damage.",
    [9] = "Juju Ember Increases Fire resistance by 15 for 10 min.",
  }
  local function search(text) return Common.Search({ 1, 2, 3, 4, 5, 6, 7, 8, 9 }, text, function(id) return words[id] end) end
  H.eq(search("res"), { 1, 2, 3, 4, 9 })
  H.eq(search("resistance"), search("res"))
  H.eq(search("fire res"), { 1, 2, 9 })
  H.eq(search("resist shadow"), { 1, 4 })
  H.eq(search("fire"), { 2, 5, 7, 9 }) -- on its own as before
end)
