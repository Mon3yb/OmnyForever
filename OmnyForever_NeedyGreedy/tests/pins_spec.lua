-- Pinned Players: kept per account in NeedyGreedyDB.pins; the account's own
-- characters pinned once by themselves, friends by hand.
local H = require("harness")
local ns = H.loadCore()
local Pins = ns.Pins

io.write("Pins\n")

H.test("a player is pinned and unpinned by hand, kept in the account's saved variables", function()
  local db = {}
  local pins = Pins.Open(db)
  H.eq(pins:IsPinned("Ann"), false)
  pins:Toggle("Ann")
  H.eq({ pins:IsPinned("Ann"), Pins.Open(db):IsPinned("Ann") }, { true, true }, "kept across a reload")
  pins:Toggle("Ann")
  H.eq(pins:IsPinned("Ann"), false)
end)

H.test("a Pinned Player is the same player with or without a realm in the name", function()
  local pins = Pins.Open({})
  pins:Toggle("Omny-DieAldor")
  H.eq({ pins:IsPinned("Omny"), pins:IsPinned("Omny-DieAldor"), pins:IsPinned("Omny Bonk") }, { true, true, false })
end)

H.test("the account's own characters are pinned by themselves the first time they show up", function()
  local pins = Pins.Open({})
  pins:AutoPin({ "Omny-DieAldor", "Omny Bonk-DieAldor" })
  H.eq({ pins:IsPinned("Omny"), pins:IsPinned("Omny Bonk"), pins:IsPinned("Ann") }, { true, true, false })
end)

H.test("an own character the player unpinned stays unpinned, also after a reload", function()
  local db = {}
  local pins = Pins.Open(db)
  pins:AutoPin({ "Omny-DieAldor" })
  pins:Toggle("Omny")
  pins:AutoPin({ "Omny-DieAldor", "Bonk-DieAldor" })
  H.eq({ pins:IsPinned("Omny"), pins:IsPinned("Bonk") }, { false, true })
  pins = Pins.Open(db)
  pins:AutoPin({ "Omny-DieAldor" })
  H.eq(pins:IsPinned("Omny"), false)
end)

H.test("the own characters: every character that saw a stored Drop, and the logged-in one", function()
  local drops = { { character = "Omny-DieAldor" }, { character = "Bonk-DieAldor" }, { character = "Omny-DieAldor" }, {} }
  H.eq(Pins.OwnCharacters(drops, "Cid-DieAldor"), { "Omny-DieAldor", "Bonk-DieAldor", "Cid-DieAldor" })
  H.eq(Pins.OwnCharacters(drops, nil), { "Omny-DieAldor", "Bonk-DieAldor" })
end)

H.test("the filter is All until chosen, and kept for the account; an unknown one is All", function()
  local db = {}
  local pins = Pins.Open(db)
  H.eq(pins:Filter(), "All")
  pins:SetFilter("Regulars")
  H.eq({ pins:Filter(), Pins.Open(db):Filter() }, { "Regulars", "Regulars" })
  pins:SetFilter("Pinned")
  H.eq(Pins.Open(db):Filter(), "Pinned")
  pins:SetFilter("All")
  H.eq({ Pins.Open(db):Filter(), db.pins.filter }, { "All" }, "the default is not stored")
  pins:SetFilter("junk")
  H.eq(pins:Filter(), "All")
  db.pins.filter = "junk"
  H.eq(pins:Filter(), "All")
end)

H.test("a stored \"Pinned only\" (up to 0.5.1) becomes the filter Pinned, once", function()
  local db = { pins = { pinned = { Ann = true }, pinnedOnly = true } }
  local pins = Pins.Open(db)
  H.eq({ pins:Filter(), pins:IsPinned("Ann"), db.pins.pinnedOnly }, { "Pinned", true })
  pins:SetFilter("All")
  H.eq(Pins.Open(db):Filter(), "All")
end)
