-- The settings made valid from what was saved.
local H = require("harness")
local ns = H.loadCore()
local S = ns.Settings

print("Settings")

H.test("the defaults", function()
  H.eq(S.From(nil), { useOwn = true, sampleSize = 30, hours = 8, caution = "normal", showDisenchant = "possible", bars = true })
end)

H.test("what was saved stays, junk becomes the default", function()
  H.eq(S.From({ useOwn = false, sampleSize = 50, hours = 24, caution = "high", showDisenchant = "always", bars = false }),
    { useOwn = false, sampleSize = 50, hours = 24, caution = "high", showDisenchant = "always", bars = false })
  H.eq(S.From({ hours = 12, caution = "wild", showDisenchant = 3, bars = "yes" }), S.From(nil))
end)
