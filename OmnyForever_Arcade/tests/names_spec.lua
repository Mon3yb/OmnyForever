local H = require("harness")

print("Names")

local function retail()
  local N = H.loadCore().Names
  N.realms = true
  function N.Home() return "ArgentDawn" end
  function N.Connected() return { "ArgentDawn", "Area52", "Kel'Thuzad" } end
  return N
end

H.test("Forever: first name and surname, a realm is dropped", function()
  local N = H.loadCore().Names
  H.eq({ N.Typed("un  ravell"), N.Typed("bob stone-Realm"), N.Typed(""), N.Typed(nil) }, { "Un Ravell", "Bob Stone", "", "" })
  H.eq({ N.Whisperable("Bob Stone"), N.Whisperable("Bob"), N.LooksWhole("bob s"), N.LooksWhole("bob") }, { true, false, true, false })
  H.eq({ N.IsName("Bob Stone"), N.IsName("Bob"), N.IsName("Bob-Realm"), N.IsName("a b c"), N.IsName("Bob2") }, { true, true, false, false, false })
  H.eq(N.Full("Bob Stone", "Realm"), "Bob Stone")
end)

H.test("Retail: every name has its realm, written as in messages", function()
  local N = retail()
  H.eq({ N.Full("Bob"), N.Full("Bob", "Argent Dawn"), N.Full("Bob-Azjol-Nerub"), N.Full("Bob-Area52"), N.Full("Bob", "") },
    { "Bob-ArgentDawn", "Bob-ArgentDawn", "Bob-AzjolNerub", "Bob-Area52", "Bob-ArgentDawn" })
  H.eq({ N.Typed("bob"), N.Typed("bob-area52"), N.Typed("bob-ARGENT dawn"), N.Typed("bob-twisting nether"), N.Typed("bob-kel'thuzad"), N.Typed("  ") },
    { "Bob-ArgentDawn", "Bob-Area52", "Bob-ArgentDawn", "Bob-TwistingNether", "Bob-Kel'Thuzad", "" })
end)

H.test("Retail: whispers go to my realm and the connected ones", function()
  local N = retail()
  H.eq({ N.Whisperable("Bob-ArgentDawn"), N.Whisperable("Bob-area52"), N.Whisperable("Bob-Silvermoon"), N.Whisperable("Bob") }, { true, true, false, false })
  function N.Connected() return {} end
  H.eq({ N.Whisperable("Bob-ArgentDawn"), N.Whisperable("Bob-Area52") }, { true, false }, "not connected with any")
  function N.Home() return nil end
  H.eq({ N.Whisperable("Bob-ArgentDawn"), N.Full("Bob") }, { false, "Bob" }, "the realm is not known yet")
end)

H.test("Retail: what may stand for a name in a message", function()
  local N = retail()
  local russian = ("\208\160"):rep(12) .. "-" .. ("\208\160"):rep(14)
  H.eq({ N.IsName("Bob-Area52"), N.IsName("Bob-Kel'Thuzad"), N.IsName("Bob-Aggra(Portugu\195\170s)"), N.IsName(russian) }, { true, true, true, true })
  for _, bad in ipairs({ "Bob", "Bob Stone", "Bob-", "-Realm", "Bob-A-B", "Bob-A~1", "Bob-A,B", "Bob-A|r", "B2b-Realm", "Bob-A B", "Bob-" .. ("x"):rep(80) }) do H.eq(N.IsName(bad), false, bad) end
end)
