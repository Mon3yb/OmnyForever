local H = require("harness")
local ns = H.loadAll()
assert(loadfile("UI/MurlocArt.lua"))("OmnyForever_Arcade", ns)
local Murloc, Art, Level = ns.Murloc, ns.MurlocArt, ns.Level

print("Murlocs of the players")

local FEAT = {}
for _, feat in ipairs(Level.FEATS) do FEAT[feat.key] = true end

H.test("every part has its picture, every picture its part, every lock a feat", function()
  local known, locks = {}, 0
  for _, slot in ipairs(Murloc.SLOTS) do
    local seen = {}
    for _, p in ipairs(Murloc.PARTS[slot.id]) do
      H.ok(not seen[p.id], p.id) seen[p.id] = true
      local key = slot.id .. ":" .. p.id
      known[key] = true
      local drawn = Art.CELLS["back:" .. key] or Art.CELLS["draw:" .. key] or Art.CELLS["front:" .. key]
      H.ok(drawn or p.id == "none" or p.id == "plain", key)
      H.ok(not p.feat or FEAT[p.feat], key)
      if p.feat then locks = locks + 1 end
    end
  end
  H.eq(locks, #Level.FEATS)
  for key in pairs(Art.CELLS) do
    local part = key:match("^%l+:(%l+:%l+)$")
    H.ok(not part or known[part], key)
  end
  for _, c in ipairs(Murloc.COLORS) do for _, what in ipairs({ "body", "head", "plain", "patch", "glass" }) do H.ok(Art.CELLS[what .. ":" .. c.id], c.id) end end
end)

H.test("a look is six letters and comes back as it was; an unknown letter is the first of its list", function()
  for _, c in ipairs(Murloc.COSTUMES) do
    local text = Murloc.Text(c.look)
    H.ok(text:match("^%a%a%a%a%a%a$"), text)
    H.eq(Murloc.Read(text), c.look)
    for _, slot in ipairs(Murloc.SLOTS) do H.ok(Murloc.Has(slot.id, c.look[slot.id]), c.name .. " " .. slot.id) end
  end
  H.eq(Murloc.Read("aZaaaa"), { color = "mint", hat = "none", eyes = "plain", chin = "none", coat = "none", extra = "none" })
  for _, bad in ipairs({ "", "aaaaa", "aaaaaaa", "aaaa.a", "aaa|aa", "aaaaa1" }) do H.eq(Murloc.Read(bad), nil, bad) end
  H.eq(Murloc.Read(nil), nil)
end)

H.test("who has not chosen has the look of the name: always the same, nothing locked, not all alike", function()
  local seen, n = {}, 0
  for i = 1, 40 do
    local look = Murloc.For("Player" .. string.char(96 + i % 26 + 1) .. i)
    for _, slot in ipairs(Murloc.SLOTS) do H.ok(not Murloc.Part(slot.id, look[slot.id]).feat) end
    if not seen[Murloc.Text(look)] then seen[Murloc.Text(look)], n = true, n + 1 end
  end
  H.eq(Murloc.For("Bob Stone"), Murloc.For("bob stone"))
  H.ok(n > 20, n)
end)
