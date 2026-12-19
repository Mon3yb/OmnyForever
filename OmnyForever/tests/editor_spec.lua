local H = require("harness")

-- The layout editor's pure logic (Logic/Editor.lua) on a 1366 x 768 screen.
local SW, SH = 1366, 768

local function load()
  local _, ns = H.loadCore()
  if not ns.Editor then assert(loadfile("Logic/Editor.lua"))("OmnyForever", ns) end
  return ns.Editor
end

local function pos(point, relPoint, x, y) return { point = point, relPoint = relPoint, x = x, y = y } end

print("Layout editor")

H.test("a position is valid only with two known points and finite numbers", function()
  local E = load()
  H.eq(E.Valid(pos("TOPLEFT", "TOPLEFT", 10, -20)), true)
  H.eq(E.Valid(pos("TOPLEFT", "MIDDLE", 10, -20)), false)
  H.eq(E.Valid(pos("TOPLEFT", "TOPLEFT", 0 / 0, 0)), false)
  H.eq(E.Valid(pos("TOPLEFT", "TOPLEFT", math.huge, 0)), false)
  H.eq(E.Valid(pos("TOPLEFT", "TOPLEFT", "10", 0)), false)
  H.eq(E.Valid(nil), false)
end)

H.test("the box of a frame and the position back from it agree for all nine points", function()
  local E = load()
  for point in pairs(E.POINTS) do
    for relPoint in pairs(E.POINTS) do
      local p = pos(point, relPoint, 37, -45)
      local b = E.Bounds(p, 120, 60, SW, SH)
      H.eq(b.right - b.left, 120, point)
      H.eq(E.Place(p, b.left, b.bottom, 120, 60, SW, SH), p, point .. " to " .. relPoint)
    end
  end
end)

H.test("a moved frame keeps its anchor point, so a growing frame keeps its growth edge", function()
  local E = load()
  -- A feed anchored at its BOTTOMLEFT, dragged 100 right and 50 up.
  local p = pos("BOTTOMLEFT", "CENTER", -200, -100)
  local b = E.Bounds(p, 200, 40, SW, SH)
  local moved = E.Place(p, b.left + 100, b.bottom + 50, 200, 40, SW, SH)
  H.eq(moved, pos("BOTTOMLEFT", "CENTER", -100, -50))
  -- Twice as tall now: same bottom left corner.
  H.eq(E.Bounds(moved, 200, 80, SW, SH).bottom, E.Bounds(moved, 200, 40, SW, SH).bottom)
end)

H.test("a nudge moves by whole units and stops at the screen edge", function()
  local E = load()
  H.eq(E.Nudge(pos("TOPLEFT", "TOPLEFT", 10, -10), 1, 0, 100, 50, SW, SH), pos("TOPLEFT", "TOPLEFT", 11, -10))
  H.eq(E.Nudge(pos("TOPLEFT", "TOPLEFT", 5, -10), -10, 0, 100, 50, SW, SH), pos("TOPLEFT", "TOPLEFT", 0, -10))
  H.eq(E.Nudge(pos("TOPLEFT", "TOPLEFT", 5, -2), 0, 10, 100, 50, SW, SH), pos("TOPLEFT", "TOPLEFT", 5, 0))
end)

H.test("clamping a centred odd-sized frame keeps it fully on screen in whole units", function()
  local E = load()
  local c = E.Clamp(pos("CENTER", "CENTER", 900, 0), 101, 51, SW, SH)
  local b = E.Bounds(c, 101, 51, SW, SH)
  H.eq(c.x == math.floor(c.x), true, "whole x")
  H.eq(b.right <= SW and b.left >= 0, true, "on screen")
end)

H.test("edges snap to a neighbour within four units, not further", function()
  local E = load()
  local other = { left = 300, bottom = 300, right = 400, top = 350 }
  local near = { left = 403, bottom = 500, right = 453, top = 520 }
  local dx, dy, guides = E.Snap(near, { other }, SW, SH)
  H.eq({ dx, dy, guides.x }, { -3, 0, 400 })
  local far = { left = 405, bottom = 500, right = 455, top = 520 }
  dx = E.Snap(far, { other }, SW, SH)
  H.eq(dx, 0)
end)

H.test("a box snaps to the screen's centre line by its middle", function()
  local E = load()
  local box = { left = 632, bottom = 100, right = 732, top = 140 } -- middle 682, centre 683
  local dx, _, guides = E.Snap(box, {}, SW, SH)
  H.eq({ dx, guides.x }, { 1, 683 })
end)

H.test("with the grid on, a box away from any edge lands on the 8 grid through the centre", function()
  local E = load()
  local box = { left = 700, bottom = 400, right = 760, top = 430 }
  local dx, dy = E.Snap(box, {}, SW, SH, { grid = 8 })
  H.eq((box.left + dx - SW / 2) % 8, 0)
  H.eq((box.bottom + dy - SH / 2) % 8, 0)
  H.eq(math.abs(dx) <= 4 and math.abs(dy) <= 4, true)
end)

H.test("overlapping anchors are counted, touching ones are not", function()
  local E = load()
  local o = E.Overlaps({
    { id = "a", box = { left = 0, bottom = 0, right = 100, top = 100 } },
    { id = "b", box = { left = 50, bottom = 50, right = 150, top = 150 } },
    { id = "c", box = { left = 150, bottom = 0, right = 200, top = 50 } },
  })
  H.eq(o, { a = 1, b = 1 })
end)

H.test("repeated clicks on a stack walk through every anchor under the cursor", function()
  local E = load()
  local box = { left = 0, bottom = 0, right = 100, top = 100 }
  local hits = E.Hits({ { id = "a", box = box }, { id = "b", box = box }, { id = "c", box = { left = 500, bottom = 0, right = 600, top = 10 } } }, 50, 50)
  H.eq(hits, { "a", "b" })
  H.eq(E.Next(hits, "a"), "b")
  H.eq(E.Next(hits, "b"), "a")
  H.eq(E.Next(hits, "x"), "a")
  H.eq(E.Next(hits, "a", -1), "b")
  H.eq(E.Next({}, "a"), nil)
end)

H.test("the toolbar moves to the top when the selected anchor sits behind it at the bottom", function()
  local E = load()
  H.eq(E.ToolbarSide({ left = 600, bottom = 10, right = 700, top = 40 }, SH, 64, 12), "TOP")
  H.eq(E.ToolbarSide({ left = 600, bottom = 300, right = 700, top = 340 }, SH, 64, 12), "BOTTOM")
  H.eq(E.ToolbarSide({ left = 0, bottom = 0, right = SW, top = SH }, SH, 64, 12), "BOTTOM")
  H.eq(E.ToolbarSide(nil, SH, 64, 12), "BOTTOM")
end)

local function draft(E)
  return E.NewDraft({
    { id = "feed", original = pos("BOTTOMLEFT", "BOTTOMLEFT", 20, 200), default = pos("CENTER", "CENTER", 0, 0) },
    { id = "bar", original = nil, default = pos("BOTTOM", "BOTTOM", 0, 120) },
    { id = "broken", original = pos("NOPE", "TOP", 1, 1), default = pos("TOP", "TOP", 0, -80) },
  })
end

H.test("a fresh draft starts at the saved positions, unsaved or broken ones at their default", function()
  local E = load()
  local d = draft(E)
  H.eq(d:Get("feed"), pos("BOTTOMLEFT", "BOTTOMLEFT", 20, 200))
  H.eq(d:Get("bar"), pos("BOTTOM", "BOTTOM", 0, 120))
  H.eq(d:Get("broken"), pos("TOP", "TOP", 0, -80))
  H.eq(d:Changes(), {})
end)

H.test("only changed anchors are saved; moving back counts as unchanged", function()
  local E = load()
  local d = draft(E)
  d:Set("feed", pos("BOTTOMLEFT", "BOTTOMLEFT", 40, 200))
  d:Set("bar", pos("BOTTOM", "BOTTOM", 0, 120))
  H.eq(d:Changes(), { { id = "feed", pos = pos("BOTTOMLEFT", "BOTTOMLEFT", 40, 200) } })
  d:Set("feed", pos("BOTTOMLEFT", "BOTTOMLEFT", 20, 200))
  H.eq(d:Changes(), {})
end)

H.test("the draft hands out copies: changing one does not change the draft", function()
  local E = load()
  local d = draft(E)
  local p = d:Get("feed")
  p.x = 999
  H.eq(d:Get("feed").x, 20)
end)

H.test("an invalid position or unknown id is refused and changes nothing", function()
  local E = load()
  local d = draft(E)
  H.eq(d:Set("feed", pos("BOTTOMLEFT", "BOTTOMLEFT", 0 / 0, 0)), false)
  H.eq(d:Set("ghost", pos("CENTER", "CENTER", 0, 0)), false)
  H.eq(d:Get("feed"), pos("BOTTOMLEFT", "BOTTOMLEFT", 20, 200))
  H.eq(d:Validate(), true)
end)

H.test("reset selected and reset all go to the defaults in the draft only", function()
  local E = load()
  local d = draft(E)
  d:Reset("feed")
  H.eq(d:Get("feed"), pos("CENTER", "CENTER", 0, 0))
  H.eq(#d:Changes(), 1)
  d:ResetAll()
  -- bar never saved and broken at its default: only feed differs from where it started.
  H.eq(d:Changes(), { { id = "feed", pos = pos("CENTER", "CENTER", 0, 0) } })
  H.eq(d:Start("feed"), pos("BOTTOMLEFT", "BOTTOMLEFT", 20, 200))
end)

H.test("a broken saved position counts as changed once the draft holds a valid one", function()
  local E = load()
  local d = draft(E)
  d:Set("broken", pos("TOP", "TOP", 0, -90))
  H.eq(d:Changes(), { { id = "broken", pos = pos("TOP", "TOP", 0, -90) } })
end)
