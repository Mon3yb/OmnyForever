local H = require("harness")
local ns = H.loadCore()
local P, Hash = ns.Protocol, ns.Hash

print("Protocol and Hash")

H.test("a message reads back as it was written", function()
  local text = P.Encode("SHOW", "12345678", 3, "frostbolt", "0042", "1")
  H.eq(text, "2|SHOW|12345678|3|frostbolt|0042|1")
  H.eq(P.Decode(text), { version = "2", type = "SHOW", fields = { "12345678", "3", "frostbolt", "0042", "1" } })
  H.eq(P.Decode("2|PING"), { version = "2", type = "PING", fields = {} })
  H.ok(#P.Encode("LOCK", "12345678", 15, Hash.Of("x"), Hash.Of("y")) <= 255)
end)

H.test("a message of the own version with the wrong fields is not one", function()
  H.eq(P.Decode("2|SHOW|2|2"), nil)
  H.eq(P.Decode("garbage"), nil)
  H.eq(P.Decode(nil), nil)
  H.ok(not pcall(P.Encode, "DEC", "1"))
  H.ok(not pcall(P.Encode, "ACC", "a|b"))
end)

H.test("a message of another version still shows its version and type", function()
  H.eq(P.Decode("3|CHAL|99|extra|stuff"), { version = "3", type = "CHAL", fields = { "99", "extra", "stuff" } })
end)

H.test("reserved: a side game's whole state fits, 0.6.0 ignores both types", function()
  H.eq(#P.Decode(P.Encode("SG", "12345678", "five", "p", 72, string.rep("a", 72), 1, "-")).fields, 7)
  H.ok(#P.Encode("SG", "12345678", "five;s11", "p", 121, string.rep("ab", 90), 1, "-") <= 255)
  H.eq(P.Decode(P.Encode("PRO", 12, 3, 4, 5)).fields, { "12", "3", "4", "5" })
end)

H.test("the hash is stable and tells texts apart", function()
  H.eq(Hash.Of("frostbolt:1234"), Hash.Of("frostbolt:1234"))
  H.ok(Hash.Of("frostbolt:1234") ~= Hash.Of("frostbolt:1235"))
  H.ok(Hash.Commit("pyro", "1") ~= Hash.Commit("nova", "1"))
  H.eq(#Hash.Of(""), 16)
end)
