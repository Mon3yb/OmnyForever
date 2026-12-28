-- Which Buff belongs to which Snack, learning a Buff, the timers and the Estimate.
local H = require("harness")
local ns = H.loadCore()
local Buffs = ns.Buffs

print("Buffs")

-- Flask of the Titans: the item casts the spell that is its Buff.
local FLASK = { itemID = 13510, spellID = 17626, spellName = "Flask of the Titans" }
-- Roast Raptor: the item casts "Food"; its Buff "Well Fed" comes from another spell.
local FOOD = { itemID = 12210, spellID = 24800, spellName = "Food" }
local function none() return nil end

local function aura(id, spellId, name, duration, expires, fromPlayer)
  return { id = id, spellId = spellId, name = name, duration = duration, expires = expires, fromPlayer = fromPlayer }
end

H.test("an Aura of the item's own spell is its Buff", function()
  H.eq(Buffs.Match(FLASK, aura(1, 17626, "Flask of the Titans", 7200, 7300), nil), true)
  H.eq(Buffs.Match(FLASK, aura(1, 99, "Something", 10, 20), nil), false)
end)

H.test("an Aura with the spell's name is its Buff (another rank of the spell)", function()
  H.eq(Buffs.Match(FLASK, aura(1, 1, "Flask of the Titans", 7200, 7300), nil), true)
end)

H.test("a Learned Buff matches by its spell", function()
  H.eq(Buffs.Match(FOOD, aura(1, 24799, "Well Fed", 900, 1000), { spells = { [24799] = "Well Fed" } }), true)
end)

H.test("Read sets the timer of each Snack from its Aura", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 7200, 7100) }, 100, none)
  H.eq(t:Timer(13510, 100), { duration = 7200, estimated = false, name = "Flask of the Titans", remaining = 7000 })
  H.eq(t:Timer(12210, 100), nil)
end)

H.test("a timer ends when its time is up", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 7200, 7100) }, 100, none)
  H.eq(t:Timer(13510, 7100), nil)
end)

H.test("an Aura without duration is a permanent Buff", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 0, 0) }, 100, none)
  H.eq(t:Timer(13510, 5000), { name = "Flask of the Titans", permanent = true })
end)

H.test("of two matching Auras the later one counts", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 7200, 500), aura(2, 17626, "Flask of the Titans", 7200, 900) },
    100, none)
  H.eq(t:Timer(13510, 100).remaining, 800)
end)

H.test("Read returns the full time of each running Buff, short ones too, for the Estimate", function()
  local t = Buffs.Tracker()
  local learned, durations = t:Read({ FLASK, FOOD }, { aura(1, 17626, "Flask of the Titans", 7200, 7100),
    aura(2, 24800, "Food", 30, 130) }, 100, none)
  H.eq(learned, {})
  H.eq(durations, { { itemID = 12210, duration = 30 }, { itemID = 13510, duration = 7200 } })
end)

H.test("food: the new Aura after eating is learned as its Buff", function()
  local t = Buffs.Tracker()
  t:Read({ FOOD }, {}, 100, none)
  t:Used(12210, 100)
  t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130, true) }, 101, none)
  H.eq(t:Timer(12210, 101).remaining, 29)
  local learned = t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130, true), aura(2, 24799, "Well Fed", 900, 1012, true) },
    112, none)
  H.eq(learned, { { itemID = 12210, name = "Well Fed", spellId = 24799 } })
  H.eq(t:Timer(12210, 112).remaining, 900)
end)

H.test("nothing is learned without a use, after the window, or from another player's buff", function()
  local t = Buffs.Tracker()
  t:Read({ FOOD }, {}, 100, none)
  H.eq(t:Read({ FOOD }, { aura(1, 24799, "Well Fed", 900, 1000) }, 100, none), {})
  t:Used(12210, 100)
  H.eq(t:Read({ FOOD }, { aura(1, 24799, "Well Fed", 900, 1000), aura(2, 1243, "Fortitude", 1800, 1900, false) },
    110, none), {})
  H.eq(t:Read({ FOOD }, { aura(1, 24799, "Well Fed", 900, 1000), aura(3, 24799, "Well Fed", 900, 1000) },
    100 + Buffs.LEARN_WINDOW + 1, none), {})
end)

H.test("the first read after login learns nothing", function()
  local t = Buffs.Tracker()
  t:Used(12210, 100)
  H.eq(t:Read({ FOOD }, { aura(1, 24799, "Well Fed", 900, 1000) }, 101, none), {})
end)

H.test("a Snack whose Buff runs learns nothing new (a flask, then the player's own buff)", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK }, {}, 100, none)
  t:Used(13510, 100)
  t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 7200, 7300, true) }, 101, none)
  H.eq(t:Read({ FLASK }, { aura(1, 17626, "Flask of the Titans", 7200, 7300, true),
    aura(2, 6673, "Battle Shout", 120, 230, true) }, 110, none), {})
end)

H.test("one use learns one Buff", function()
  local t = Buffs.Tracker()
  t:Read({ FOOD }, {}, 100, none)
  t:Used(12210, 100)
  local learned = t:Read({ FOOD }, { aura(3, 24800, "Food", 30, 130), aura(1, 24799, "Well Fed", 900, 1000),
    aura(2, 6673, "Battle Shout", 120, 230) }, 110, none)
  H.eq(#learned, 1)
end)

-- Major Healing Potion: no Buff of its own.
local POTION = { itemID = 13446, spellID = 17534, spellName = "Healing Potion" }
-- Morning Glory Dew: the item casts "Drink".
local DRINK = { itemID = 8766, spellID = 1137, spellName = "Drink" }
-- Smoked Desert Dumplings: another food, its own eating spell, also "Food".
local FOOD2 = { itemID = 20452, spellID = 24869, spellName = "Food" }

H.test("a potion learns no Buff: the player's next own buff is not its Buff", function()
  local t = Buffs.Tracker()
  t:Read({ POTION }, {}, 100, none)
  t:Used(13446, 100)
  H.eq(t:Read({ POTION }, { aura(1, 20154, "Seal of Righteousness", 1800, 1905, true) }, 105, none), {})
  H.eq(t:Timer(13446, 105), nil)
end)

H.test("after combat the Auras gained meanwhile are not learned by a Snack used then", function()
  local t = Buffs.Tracker()
  t:Read({ POTION, FOOD }, {}, 100, none)
  t:Used(13446, 130) -- in combat: the Auras were hidden, no Read
  H.eq(t:Read({ POTION, FOOD }, { aura(1, 25289, "Battle Shout", 120, 250, true),
    aura(2, 20217, "Blessing of Kings", 300, 420, false) }, 140, none), {})
end)

H.test("a short Aura is no food's Buff (a proc while eating)", function()
  local t = Buffs.Tracker()
  t:Read({ FOOD }, {}, 100, none)
  t:Used(12210, 100)
  H.eq(t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130), aura(2, 7384, "Overpower", 5, 117) }, 112, none), {})
end)

-- Baked Salmon on Forever: the item casts "Nutritious Food" (1249516); the
-- eating Aura on the player has another spell (and maybe another name).
local SALMON = { itemID = 13935, spellID = 1249516, spellName = "Nutritious Food" }

H.test("Forever food: a short Aura that began with the use is its eating, whatever its spell", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, {}, 100, none)
  t:Used(13935, 100.4) -- the count dropped a moment after the eating began
  t:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true) }, 101, none)
  H.eq(t:Timer(13935, 101).remaining, 29)
  local learned = t:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true),
    aura(2, 1249520, "Well Fed", 900, 1012, true) }, 112, none)
  H.eq(learned, { { itemID = 13935, name = "Well Fed", spellId = 1249520 } })
end)

H.test("Well Fed after a few seconds of eating is learned; an Aura at the very start is not", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, {}, 100, none)
  t:Used(13935, 100)
  H.eq(t:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true),
    aura(2, 25289, "Battle Shout", 120, 220.5, true) }, 100.5, none), {})
  local learned = t:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true),
    aura(2, 25289, "Battle Shout", 120, 220.5, true), aura(3, 1249520, "Well Fed", 900, 1003, true) }, 103, none)
  H.eq(learned, { { itemID = 13935, name = "Well Fed", spellId = 1249520 } })
end)

H.test("Forever food: Well Fed that comes as the eating ends (same update) is still learned", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, {}, 100, none)
  t:Used(13935, 100)
  t:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true) }, 101, none)
  local learned = t:Read({ SALMON }, { aura(2, 1249520, "Well Fed", 1800, 1906) }, 106, none)
  H.eq(learned, { { itemID = 13935, name = "Well Fed", spellId = 1249520 } })
  -- but only right after: a later new Aura is not the food's
  local t2 = Buffs.Tracker()
  t2:Read({ SALMON }, {}, 100, none)
  t2:Used(13935, 100)
  t2:Read({ SALMON }, { aura(1, 1249517, "Food", 30, 130, true) }, 101, none)
  t2:Read({ SALMON }, {}, 104, none) -- stood up
  H.eq(t2:Read({ SALMON }, { aura(2, 25289, "Battle Shout", 120, 226, true) }, 106, none), {})
end)

H.test("eating again while Well Fed runs: the refreshed Buff (same Aura, new start) is learned", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, { aura(9, 1249520, "Well Fed", 1800, 1000, true) }, 100, none) -- from earlier, not learned
  t:Used(13935, 100)
  t:Read({ SALMON }, { aura(9, 1249520, "Well Fed", 1800, 1000, true), aura(1, 1249517, "Food", 30, 130, true) }, 101, none)
  local learned = t:Read({ SALMON }, { aura(9, 1249520, "Well Fed", 1800, 1906, true),
    aura(1, 1249517, "Food", 30, 130, true) }, 106, none)
  H.eq(learned, { { itemID = 13935, name = "Well Fed", spellId = 1249520 } })
end)

H.test("a Buff that only runs on (same start) is not new", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, { aura(9, 25289, "Battle Shout", 120, 200, true) }, 100, none)
  t:Used(13935, 100)
  t:Read({ SALMON }, { aura(9, 25289, "Battle Shout", 120, 200, true), aura(1, 1249517, "Food", 30, 130, true) }, 101, none)
  H.eq(t:Read({ SALMON }, { aura(9, 25289, "Battle Shout", 120, 200, true), aura(1, 1249517, "Food", 30, 130, true) },
    106, none), {})
end)

H.test("a short Aura that began long before the use is not its eating", function()
  local t = Buffs.Tracker()
  t:Read({ SALMON }, { aura(1, 2645, "Ghost Wolf", 30, 120, true) }, 95, none)
  t:Used(13935, 100)
  H.eq(t:Read({ SALMON }, { aura(1, 2645, "Ghost Wolf", 30, 120, true), aura(2, 25289, "Battle Shout", 120, 221, true) },
    101, none), {})
  H.eq(t:Timer(13935, 101), nil)
end)

H.test("food and drink together: the Buff is learned by neither (which one gave it?)", function()
  local t = Buffs.Tracker()
  t:Read({ FOOD, DRINK }, {}, 100, none)
  t:Used(12210, 100)
  t:Used(8766, 100)
  H.eq(t:Read({ FOOD, DRINK }, { aura(1, 24800, "Food", 30, 130), aura(2, 1137, "Drink", 30, 130),
    aura(3, 24799, "Well Fed", 900, 1012, true) }, 112, none), {})
end)

H.test("eating one food gives no other food a timer or a countdown (both cast 'Food')", function()
  local t = Buffs.Tracker()
  local function of(id) return { spells = { [id == 12210 and 24799 or 24870] = "Well Fed" } } end
  local _, durations = t:Read({ FOOD, FOOD2 }, { aura(1, 24800, "Food", 30, 130) }, 100, of)
  H.eq(t:Timer(20452, 100), nil)
  H.eq(t:EatLeft(20452, 100), nil)
  H.eq(t:EatLeft(12210, 100), 10)
  H.eq(durations, { { itemID = 12210, duration = 30 } })
end)

H.test("a short Aura with the spell's name but another spell is not the Snack's", function()
  H.eq(Buffs.Match(DRINK, aura(1, 22734, "Drink", 30, 130), nil), false)
  H.eq(Buffs.Match(DRINK, aura(1, 1137, "Drink", 30, 130), nil), true)
end)

H.test("while the Auras are hidden a used Snack gets an Estimate", function()
  local t = Buffs.Tracker()
  H.eq(t:Estimate(13510, 100, 7200), true)
  H.eq(t:Timer(13510, 160), { duration = 7200, estimated = true, remaining = 7140 })
  H.eq(t:Estimate(12210, 100, nil), false)
end)

H.test("the next readable Read replaces an Estimate", function()
  local t = Buffs.Tracker()
  t:Estimate(13510, 100, 7200)
  t:Read({ FLASK }, {}, 200, none)
  H.eq(t:Timer(13510, 200), nil)
end)

H.test("a food is eaten for its Buff, a flask is not", function()
  H.eq(Buffs.Eaten(FOOD, { spells = { [24799] = "Well Fed" } }), true)
  H.eq(Buffs.Eaten(FOOD, nil), false)
  H.eq(Buffs.Eaten(FLASK, { spells = { [17626] = "Flask of the Titans" } }), false)
  H.eq(Buffs.Eaten(FLASK, { spells = {} }), false)
end)

H.test("the Estimate of an eaten food counts down the eating, then runs its full time", function()
  local t = Buffs.Tracker()
  t:Estimate(12210, 100, 1800, true)
  H.eq(t:EatLeft(12210, 103), 7)
  H.eq(t:EatLeft(12210, 110), nil)
  H.eq(t:Timer(12210, 110), { duration = 1800, estimated = true, remaining = 1800 })
end)

H.test("a partial Read keeps what it cannot see and reads what it can", function()
  local t = Buffs.Tracker()
  t:Read({ FLASK, FOOD }, { aura(1, 17626, "Flask of the Titans", 7200, 7100) }, 100, none)
  t:Estimate(12210, 100, 1800, true)
  -- the flask's Aura is hidden now, another flask Aura is not learned
  local learned = t:Read({ FLASK, FOOD }, { aura(9, 555, "Something", 600, 800) }, 200, none, true)
  H.eq(learned, {})
  H.eq(t:Timer(13510, 200).remaining, 6900)
  H.eq(t:Timer(12210, 200), { duration = 1800, estimated = true, remaining = 1710 })
  -- readable again: the real Aura replaces the Estimate
  t:Read({ FLASK, FOOD }, { aura(2, 24799, "Well Fed", 1800, 1905) }, 205, function(id)
    if id == 12210 then return { spells = { [24799] = "Well Fed" } } end
  end, true)
  H.eq(t:Timer(12210, 205), { duration = 1800, estimated = false, name = "Well Fed", remaining = 1700 })
end)

H.test("eating a food with a Learned Buff counts down the 10 s until its Buff", function()
  local t = Buffs.Tracker()
  local learned = { spells = { [24799] = "Well Fed" } }
  local function of() return learned end
  t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130) }, 100, of)
  H.eq(t:EatLeft(12210, 100), 10)
  H.eq(t:EatLeft(12210, 107), 3)
  H.eq(t:EatLeft(12210, 110), nil)
end)

H.test("no countdown when eating stops, for a food not learned yet, or for a flask", function()
  local t = Buffs.Tracker()
  local function of() return { spells = { [24799] = "Well Fed" } } end
  t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130) }, 100, of)
  t:Read({ FOOD }, {}, 104, of) -- stood up
  H.eq(t:EatLeft(12210, 104), nil)
  t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130) }, 100, none)
  H.eq(t:EatLeft(12210, 100), nil)
  t:Read({ FLASK }, { aura(2, 17626, "Flask of the Titans", 7200, 7300) }, 100, of)
  H.eq(t:EatLeft(13510, 100), nil)
end)

-- Dragonbreath Chili eaten with a food: two Snacks eaten, two new Buffs.
local SQUID = { itemID = 13928, name = "Grilled Squid", spellID = 18230, spellName = "Food" }
local CHILI = { itemID = 12217, name = "Dragonbreath Chili", spellID = 15851, spellName = "Food" }

H.test("food and Dragonbreath Chili eaten together: each learns its own Buff", function()
  local t = Buffs.Tracker()
  t:Read({ SQUID, CHILI }, {}, 100, none)
  t:Used(13928, 100)
  t:Used(12217, 101)
  local learned = t:Read({ SQUID, CHILI }, { aura(1, 18230, "Food", 30, 130), aura(2, 15851, "Food", 30, 131),
    aura(3, 15852, "Dragonbreath Chili", 600, 712, true), aura(4, 1249523, "Well Fed", 900, 1012, true) }, 112, none)
  table.sort(learned, function(a, b) return a.itemID < b.itemID end)
  H.eq(learned, { { itemID = 12217, spellId = 15852, name = "Dragonbreath Chili" },
    { itemID = 13928, spellId = 1249523, name = "Well Fed" } })
end)

H.test("a Snack that is not eaten learns an Aura with its item's name (a rum)", function()
  local RUM = { itemID = 21151, name = "Rumsey Rum Black Label", spellID = 25804, spellName = "Drink" }
  local t = Buffs.Tracker()
  t:Read({ RUM }, {}, 100, none)
  t:Used(21151, 100)
  H.eq(t:Read({ RUM }, { aura(1, 25805, "Rumsey Rum Black Label", 900, 1001, true) }, 101, none),
    { { itemID = 21151, spellId = 25805, name = "Rumsey Rum Black Label" } })
end)

H.test("a potion with a short Buff of its own is not eaten: a totem dropped meanwhile is not learned", function()
  local FAP = { itemID = 5634, name = "Free Action Potion", spellID = 6615, spellName = "Free Action", food = false }
  local t = Buffs.Tracker()
  t:Read({ FAP }, {}, 100, none)
  t:Used(5634, 100)
  t:Read({ FAP }, { aura(1, 6615, "Free Action", 30, 130, true) }, 101, none)
  H.eq(t:Timer(5634, 101).remaining, 29, "its own short Buff is shown")
  H.eq(t:Read({ FAP }, { aura(1, 6615, "Free Action", 30, 130, true), aura(2, 10612, "Windfury Totem", 120, 225) }, 105, none), {})
  H.eq(t:EatLeft(5634, 105), nil)
  -- Forever style: a short Aura of another spell that began with the use is no potion's eating either
  t = Buffs.Tracker()
  t:Read({ FAP }, {}, 100, none)
  t:Used(5634, 100)
  H.eq(t:Read({ FAP }, { aura(1, 99, "Something", 30, 130, true), aura(2, 10612, "Windfury Totem", 120, 225) }, 105, none), {})
  -- when the client can't say what the item is, it may still be eaten
  local UNKNOWN = { itemID = 5634, name = "Free Action Potion", spellID = 6615, spellName = "Free Action" }
  t = Buffs.Tracker()
  t:Read({ UNKNOWN }, {}, 100, none)
  t:Used(5634, 100)
  t:Read({ UNKNOWN }, { aura(1, 6615, "Free Action", 30, 130, true) }, 101, none)
  H.eq(#t:Read({ UNKNOWN }, { aura(1, 6615, "Free Action", 30, 130, true), aura(2, 10612, "Windfury Totem", 120, 225) }, 105, none), 1)
end)

H.test("with the client's name of Well Fed a food learns only that, and any Snack one named after its item", function()
  local t = Buffs.Tracker()
  t.wellFed = "Well Fed"
  t:Read({ FOOD }, {}, 100, none)
  t:Used(12210, 100)
  t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130, true) }, 101, none)
  H.eq(t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130, true), aura(2, 10612, "Windfury Totem", 120, 225) }, 105, none), {},
    "a totem while eating is not the food's Buff")
  H.eq(t:Read({ FOOD }, { aura(1, 24800, "Food", 30, 130, true), aura(2, 10612, "Windfury Totem", 120, 225),
    aura(3, 24799, "Well Fed", 900, 1012, true) }, 112, none), { { itemID = 12210, name = "Well Fed", spellId = 24799 } })
  local RUM = { itemID = 21151, name = "Rumsey Rum Black Label", spellID = 25804, spellName = "Drink", food = true }
  t = Buffs.Tracker()
  t.wellFed = "Well Fed"
  t:Read({ RUM }, {}, 100, none)
  t:Used(21151, 100)
  H.eq(t:Read({ RUM }, { aura(1, 25805, "Rumsey Rum Black Label", 900, 1001, true) }, 101, none),
    { { itemID = 21151, spellId = 25805, name = "Rumsey Rum Black Label" } })
end)

H.test("the player's own spells are never learned, and old wrong Learned Buffs no longer match", function()
  local RUM = { itemID = 21151, name = "Rumsey Rum Black Label", spellID = 1, spellName = "x" }
  local t = Buffs.Tracker()
  t:Read({ RUM }, {}, 100, none)
  t:Used(21151, 100)
  local shield = aura(1, 10432, "Lightning Shield", 600, 701, true)
  shield.playerSpell = true
  H.eq(t:Read({ RUM }, { shield }, 101, none), {})
  local junk = { spells = { [10432] = "Lightning Shield", [1131] = "Food", [1249523] = "Well Fed" } }
  H.eq(Buffs.Match(RUM, shield, junk), false)
  H.eq(Buffs.Match(SQUID, aura(2, 1131, "Food", 30, 130), junk), false) -- another food's eating
  H.eq(Buffs.Match(SQUID, aura(3, 1249523, "Well Fed", 900, 1000), junk), true)
end)

H.test("short eating (Roasted Boar Meat): a Buff that comes a little after the eating ran out is learned", function()
  local BOAR = { itemID = 2888, name = "Roasted Boar Meat", spellID = 433, spellName = "Food" }
  local t = Buffs.Tracker()
  t:Read({ BOAR }, {}, 100, none)
  t:Used(2888, 100)
  t:Read({ BOAR }, { aura(1, 433, "Food", 6, 106, true) }, 101, none)
  t:Read({ BOAR }, {}, 106, none) -- the eating ran out
  local learned = t:Read({ BOAR }, { aura(2, 5000, "Well Fed", 900, 1007) }, 107, none)
  H.eq(learned, { { itemID = 2888, name = "Well Fed", spellId = 5000 } })
  -- too late: more than EAT_GRACE after the eating ran out
  local t2 = Buffs.Tracker()
  t2:Read({ BOAR }, {}, 100, none)
  t2:Used(2888, 100)
  t2:Read({ BOAR }, { aura(1, 433, "Food", 6, 106, true) }, 101, none)
  t2:Read({ BOAR }, {}, 106, none)
  t2:Read({ BOAR }, {}, 110, none)
  H.eq(t2:Read({ BOAR }, { aura(2, 5000, "Well Fed", 900, 1013) }, 113, none), {})
end)

H.test("a Well Fed another food has learned is learned by the food just eaten too (same stat)", function()
  local SOUP = { itemID = 3663, name = "Murloc Fin Soup", spellID = 433, spellName = "Food" }
  local BOAR = { itemID = 2681, name = "Roasted Boar Meat", spellID = 433, spellName = "Food" }
  local learnedOf = function(id) if id == 3663 then return { spells = { [5000] = "Well Fed" } } end end
  local t = Buffs.Tracker()
  t:Read({ SOUP, BOAR }, {}, 100, learnedOf)
  t:Used(2681, 100)
  t:Read({ SOUP, BOAR }, { aura(1, 433, "Food", 18, 118, true) }, 101, learnedOf)
  local learned = t:Read({ SOUP, BOAR }, { aura(1, 433, "Food", 18, 118, true), aura(2, 5000, "Well Fed", 900, 1010) }, 110, learnedOf)
  H.eq(learned, { { itemID = 2681, name = "Well Fed", spellId = 5000 } })
end)

H.test("a second food started while eating the first (one shared Food Aura): the Buff goes to the one eaten last", function()
  local BOAR = { itemID = 2681, name = "Roasted Boar Meat", spellID = 1248380, spellName = "Nutritious Food" }
  local DUMP = { itemID = 20452, name = "Smoked Desert Dumplings", spellID = 1248390, spellName = "Nutritious Food" }
  local t = Buffs.Tracker()
  t:Read({ BOAR, DUMP }, {}, 100, none)
  t:Used(2681, 100)
  t:Read({ BOAR, DUMP }, { aura(1, 1131, "Food", 18, 118, true) }, 100.5, none)
  t:Used(20452, 104)
  t:Read({ BOAR, DUMP }, { aura(1, 1131, "Food", 30, 134, true) }, 104.5, none)
  local learned = t:Read({ BOAR, DUMP }, { aura(1, 1131, "Food", 30, 134, true), aura(2, 1248422, "Well Fed", 900, 1015) }, 115, none)
  H.eq(learned, { { itemID = 20452, name = "Well Fed", spellId = 1248422 } })
end)

H.test("a late Well Fed of a food that knows it, arriving while another food is eaten, is not learned by the other", function()
  local SOUP = { itemID = 3663, name = "Murloc Fin Soup", spellID = 1248381, spellName = "Nutritious Food" }
  local STEAK = { itemID = 250072, name = "Swiftstrike Steak", spellID = 1248390, spellName = "Nutritious Food" }
  local learnedOf = function(id) if id == 3663 then return { spells = { [1248406] = "Well Fed" } } end end
  local t = Buffs.Tracker()
  t:Read({ SOUP, STEAK }, {}, 100, learnedOf)
  t:Used(3663, 100)
  t:Read({ SOUP, STEAK }, { aura(1, 1131, "Food", 30, 130, true) }, 100.5, learnedOf)
  t:Used(250072, 109)
  t:Read({ SOUP, STEAK }, { aura(2, 1131, "Food", 30, 139, true) }, 109.5, learnedOf)
  local learned = t:Read({ SOUP, STEAK }, { aura(2, 1131, "Food", 30, 139, true), aura(3, 1248406, "Well Fed", 900, 1012) }, 112, learnedOf)
  H.eq(learned, {})
end)

H.test("healing, mana and rejuvenation potions, healthstones and runes are known as such; other Snacks are not", function()
  local Known = ns.Known
  H.eq({ Known.Restores(13446), Known.Restores(13444), Known.Restores(18253) }, { "health", "mana", "both" })
  H.eq({ Known.Restores(118), Known.Restores(2455), Known.Restores(18839), Known.Restores(282013) },
    { "health", "mana", "health", "mana" })
  -- Minor and Major Healthstone, a Major Healthstone of the talent, Demonic Rune, Dark Rune
  H.eq({ Known.Restores(5512), Known.Restores(9421), Known.Restores(19012), Known.Restores(12662), Known.Restores(20520) },
    { "health", "health", "health", "mana", "mana" })
  -- Free Action, Greater Fire Protection, Flask of the Titans, a food, nothing
  H.eq({ Known.Restores(5634), Known.Restores(13457), Known.Restores(13510), Known.Restores(12210), Known.Restores(nil) }, {})
  -- Frozen Rune, Mana Ruby, Thistle Tea, Whipper Root Tuber, Wildvine Potion: left out on purpose
  H.eq({ Known.Restores(22682), Known.Restores(8008), Known.Restores(7676), Known.Restores(11951), Known.Restores(9144) }, {})
  local n = 0
  for _ in pairs(Known.RESTORES) do n = n + 1 end
  H.eq(n, 57)
end)
