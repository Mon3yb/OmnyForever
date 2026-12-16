local H = require("harness")

print("Scroll bar")

local function thumb(...) local Core = H.loadCore(); return Core.ScrollThumb(...) end

H.test("everything fits: no thumb (the bar hides)", function()
  H.eq(thumb(0, 7, 7, 400), nil)
  H.eq(thumb(0, 7, 3, 400), nil)
end)

H.test("the thumb's length is the part shown, at the top first and at the bottom last", function()
  H.eq({ thumb(0, 7, 10, 400) }, { 0, 280 })
  H.eq({ thumb(3, 7, 10, 400) }, { 120, 280 })
end)

H.test("a long list keeps a thumb big enough to see", function()
  H.eq({ thumb(0, 2, 200, 60, 12) }, { 0, 12 })
  H.eq({ thumb(198, 2, 200, 60, 12) }, { 48, 12 })
end)

H.test("an offset past the end is drawn at the end", function()
  H.eq({ thumb(9, 7, 10, 400) }, { 120, 280 })
end)
