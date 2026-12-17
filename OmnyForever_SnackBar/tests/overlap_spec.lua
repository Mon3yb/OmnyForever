-- Scrolls that a class Buff replaces.
local H = require("harness")
local ns = H.loadCore()
local Overlap, View = ns.Overlap, ns.View

print("Overlap")

local STAMINA, INTELLECT, SPIRIT, AGILITY, FLASK = 10307, 10308, 10306, 10309, 13510
local NAMES = { [1243] = "Power Word: Fortitude", [21562] = "Prayer of Fortitude", [1459] = "Arcane Intellect" }

H.test("only scrolls with a class Buff of their stat have a Kind", function()
  H.eq({ Overlap.KindOf(STAMINA).key, Overlap.KindOf(1180).key, Overlap.KindOf(INTELLECT).key, Overlap.KindOf(SPIRIT).key },
    { "stamina", "stamina", "intellect", "spirit" })
  H.eq(Overlap.KindOf(FLASK), nil)
  H.eq(Overlap.KindOf(AGILITY).label, "Agility") -- with the Agility elixirs, no class Buff
  H.eq(Overlap.Check(FLASK, { { spellId = 1243, name = "Power Word: Fortitude" } }, NAMES, { PRIEST = "group" }), nil)
end)

H.test("a class Buff on you covers the scroll: any rank, matched by name", function()
  local c = Overlap.Check(STAMINA, { { spellId = 10938, name = "Power Word: Fortitude" } }, NAMES, {})
  H.eq({ c.covered, c.by }, { true, "Power Word: Fortitude" })
  H.eq(Overlap.Check(STAMINA, { { spellId = 21562, name = "Prayer of Fortitude" } }, {}, {}).covered, true)
  H.eq(Overlap.Check(INTELLECT, { { spellId = 10938, name = "Power Word: Fortitude" } }, NAMES, {}), nil)
  H.eq(Overlap.Text(c), "Power Word: Fortitude is on you: this does not stack with it.")
end)

H.test("no Buff on you, but a class that casts it in the group (or you)", function()
  local c = Overlap.Check(INTELLECT, {}, NAMES, { MAGE = "group", WARRIOR = "player" })
  H.eq({ c.ask, c.self }, { "Mage", false })
  H.eq(Overlap.Text(c), "A Mage is in your group: ask for Arcane Intellect.")
  local own = Overlap.Check(STAMINA, nil, NAMES, { PRIEST = "player" })
  H.eq(Overlap.Text(own), "You can cast Power Word: Fortitude: it replaces this.")
  H.eq(Overlap.Check(STAMINA, {}, NAMES, { MAGE = "group" }), nil)
end)

H.test("the Bar's cell: covered or ask, never missing; off with Show stacking off", function()
  local on = { lowCount = 3, warnSeconds = 120, highlightMissing = true }
  local item = { itemID = STAMINA }
  local covered = View.Cell(item, 3, nil, on, nil, true, { covered = true, byClass = true, by = "Power Word: Fortitude" })
  H.eq({ covered.covered, covered.ask, covered.missing }, { true, false, false })
  local ask = View.Cell(item, 3, nil, on, nil, true, { ask = "Priest", buff = "Power Word: Fortitude" })
  H.eq({ ask.covered, ask.ask, ask.missing }, { false, true, false })
  local running = View.Cell(item, 3, { remaining = 60, duration = 1800 }, on, nil, true, { covered = true })
  H.eq(running.covered, nil) -- its own Buff runs: shown as usual
  local off = { lowCount = 3, warnSeconds = 120, highlightMissing = true, showOverlap = false }
  H.eq(View.Cell(item, 3, nil, off, nil, true, { covered = true }).missing, true)
  H.eq(View.Line(covered, nil), "3 in bags, a class Buff replaces it")
end)

H.test("Snacks that don't stack with each other: only one crit elixir, Juju Power over Grizzly", function()
  local spells = { [13452] = 17538, [250351] = 900001, [12451] = 16323 }
  local mongoose = { { spellId = 17538, name = "Elixir of the Mongoose" } }
  local c = Overlap.Check(250351, mongoose, {}, {}, spells) -- Grizzly while Mongoose is on
  H.eq({ c.covered, c.by }, { true, "Elixir of the Mongoose" })
  H.eq(Overlap.Check(13452, mongoose, {}, {}, spells), nil) -- its own Buff is not another's
  H.eq(Overlap.Check(250351, { { spellId = 16323, name = "Juju Power" } }, {}, {}, spells).by, "Juju Power")
  H.eq(Overlap.Check(10310, { { spellId = 16323, name = "Juju Power" } }, {}, {}, spells).covered, true)
  H.eq(Overlap.Check(250351, mongoose, {}, {}, nil), nil) -- use spells unknown: no guess
end)

H.test("elixirs stack with the class Buffs (only scrolls don't)", function()
  H.eq(Overlap.KindOf(9179), nil) -- Elixir of Greater Intellect
  H.eq(Overlap.KindOf(13447), nil) -- Elixir of the Sages
  H.eq(Overlap.Check(9179, { { spellId = 10157, name = "Arcane Intellect" } }, NAMES, {}), nil)
end)

H.test("another food's Well Fed covers a food that learned Well Fed; its own or a short Aura does not", function()
  local salmon = { spells = { [1001] = "Well Fed" } }
  local other = { { spellId = 2002, name = "Well Fed", duration = 900 } }
  H.eq(Overlap.SameName(salmon, other), { covered = true, by = "Well Fed" })
  H.eq(Overlap.Text(Overlap.SameName(salmon, other)), "Well Fed is on you: this does not stack with it.")
  H.eq(Overlap.SameName(salmon, { { spellId = 1001, name = "Well Fed", duration = 900 } }), nil)
  H.eq(Overlap.SameName(salmon, { { spellId = 2002, name = "Well Fed", duration = 30 } }), nil)
  H.eq(Overlap.SameName({ spells = { [3003] = "Dragonbreath Chili" } }, other), nil)
  H.eq(Overlap.SameName(nil, other), nil)
  H.eq(Overlap.SameName({ spells = { [1001] = true } }, other), nil)
end)

H.test("another food's Well Fed names its stat: a label for the Bar, stat and amount in the tooltip", function()
  local squid = { spells = { [1249523] = "Well Fed" } }
  local strength = { { spellId = 1248422, name = "Well Fed", duration = 900, points = { 3 } } }
  local c = Overlap.SameName(squid, strength)
  H.eq(c, { amount = 3, by = "Well Fed", color = { 0.95, 0.30, 0.25 }, covered = true, label = "Str", stat = "Strength" })
  H.eq(Overlap.Text(c), "Well Fed (Strength +3) is on you: this does not stack with it.")
  local hidden = Overlap.SameName(squid, { { spellId = 1248422, name = "Well Fed", duration = 900 } })
  H.eq(Overlap.Text(hidden), "Well Fed (Strength) is on you: this does not stack with it.")
  local settings = { lowCount = 3, warnSeconds = 60, showOverlap = true, highlightMissing = true }
  local cell = View.Cell({ itemID = 13928 }, 5, nil, settings, nil, true, c)
  H.eq({ cell.covered, cell.coveredLabel, cell.missing, cell.coveredColor }, { true, "Str", false, { 0.95, 0.30, 0.25 } })
  H.eq(View.Line(cell, nil), "5 in bags, another food's Well Fed (Str) is on you")
  -- a Well Fed not in the list keeps "other"
  local odd = Overlap.SameName(squid, { { spellId = 19705, name = "Well Fed", duration = 900 } })
  H.eq(odd.label, nil)
end)
