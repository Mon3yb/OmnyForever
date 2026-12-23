local H = require("harness")

print("Resizing (ns.Resize)")

-- A client with just the geometry: scales, one SetPoint to UIParent, clamping
-- to the screen. A frame's offsets, GetLeft and GetTop count in its own units.
local UI_SCALE = 0.8 -- UIParent's: the cursor comes in units of the screen
local env

local FRACTION = { TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
  RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 } }

local Frame = {}
local function newFrame(parent)
  return setmetatable({ parent = parent, scale = 1, scripts = {}, events = {} }, { __index = function(_, k)
    if Frame[k] then return Frame[k] end
    if type(k) == "string" and k:match("^%u") then return function() end end
  end })
end
function Frame:CreateTexture() return newFrame(self) end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:SetSize(w, h) self.w, self.h = w, h end
function Frame:GetWidth() return self.w end
function Frame:GetHeight() return self.h end
function Frame:SetScale(scale) assert(scale > 0); self.scale = scale end
function Frame:SetClampedToScreen(on) self.clamped = on end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:GetPoint() return unpack(self.point) end
-- left and top in UIParent units, as the client would show the frame.
local function shown(f)
  local p, sw, sh = f.point, env.ui.w, env.ui.h
  local own, on, w, h = FRACTION[p[1]], FRACTION[p[3]], f.w * f.scale, f.h * f.scale
  local left = on[1] * sw + p[4] * f.scale - own[1] * w
  local top = on[2] * sh + p[5] * f.scale + (1 - own[2]) * h
  if f.clamped then left, top = math.max(0, math.min(left, sw - w)), math.min(sh, math.max(top, h)) end
  return left, top, w, h
end
function Frame:GetLeft() return (shown(self)) / self.scale end
function Frame:GetTop() return (select(2, shown(self))) / self.scale end

-- A fresh client with the Core's Edit layout and the Module's Resize in it.
local function client(db, w, h)
  env = { ui = newFrame(), x = 0, y = 0, frames = {} }
  env.ui:SetSize(w or 1600, h or 900)
  env.ui.GetEffectiveScale = function() return UI_SCALE end
  _G.UIParent, _G.OmnyArcadeDB = env.ui, db or {}
  _G.GetCursorPosition = function() return env.x * UI_SCALE, env.y * UI_SCALE end
  _G.CreateFrame = function(_, _, parent)
    local f = newFrame(parent)
    env.frames[#env.frames + 1] = f
    return f
  end
  _G.IsMouseButtonDown = function() return env.held end
  _G.GameTooltip = nil
  local core, ns = {}, {}
  for _, f in ipairs({ "Core", "Logic/Position", "Logic/Editor", "UI/Style" }) do
    assert(loadfile("../OmnyForever/" .. f .. ".lua"))("OmnyForever", core)
  end
  for _, f in ipairs({ "Style", "Resize" }) do assert(loadfile("UI/" .. f .. ".lua"))("OmnyForever_Arcade", ns) end
  env.Editor = core.Editor
  return ns.Resize
end

local function near(actual, expected, msg)
  for i, n in ipairs(expected) do
    if math.abs(actual[i] - n) > 0.01 then
      error((msg or "not near") .. "\n    expected: " .. H.show(expected) .. "\n    actual:   " .. H.show(actual), 2)
    end
  end
end

local function gameWindow(Resize)
  Resize.Window("gameWindow", { label = "Games", width = 660, height = 596, y = 20 })
  local frame, bar = newFrame(env.ui), newFrame()
  return frame, function() return Resize.Scale(frame, { key = "gameWindow", handle = bar }) end, bar
end

-- Where Edit layout draws the window's dummy: left, top, width, height.
local function dummy()
  local a = OmnyForever.GetAnchors()[1]
  local w, h = a.size()
  local b = env.Editor.Bounds(env.Editor.Copy(a.read()) or a.default(), w, h, env.ui.w, env.ui.h)
  return { b.left, b.top, w, h }
end

local function mouse(grip, name, button) grip.scripts[name](grip, button or "LeftButton") end
local function pull(grip, dx, dy)
  env.x, env.y = env.x + dx, env.y + dy
  grip.scripts.OnUpdate(grip, 0.02)
end
-- Presses the grip in the lower right corner of the window.
local function grab(frame, sizer)
  local left, top, w, h = shown(frame)
  env.x, env.y, env.held = left + w - 5, top - h + 5, true
  mouse(sizer.grip, "OnMouseDown")
end
local function letGo(sizer)
  env.held = false
  mouse(sizer.grip, "OnMouseUp")
end

H.test("arithmetic: the cursor on the corner gives its scale, beside the diagonal the nearest one, in whole per cent", function()
  local Resize = client()
  H.eq(Resize.ScaleAt(100 + 600 * 1.5, 800 - 400 * 1.5, 100, 800, 600, 400), 1.5)
  H.eq(Resize.ScaleAt(700, 400, 100, 800, 600, 400), 1)
  H.eq(Resize.ScaleAt(700 + 40, 400 + 60, 100, 800, 600, 400), 1) -- square to the diagonal
  H.eq(Resize.ScaleAt(702, 399, 100, 800, 600, 400), 1)
end)

H.test("arithmetic: 70 to 200 %, never larger than the room, never nothing", function()
  local Resize = client()
  H.eq(Resize.ClampScale(0.1, 600, 400, 5000, 5000), 0.7)
  H.eq(Resize.ClampScale(9, 600, 400, 5000, 5000), 2)
  H.eq(Resize.ClampScale(2, 600, 400, 900, 5000), 1.5)
  H.eq(Resize.ClampScale(2, 600, 400, 5000, 500), 1.25)
  H.eq(Resize.ClampScale(1, 600, 400, 300, 5000), 0.5, "a screen too small even for 70 %")
  H.ok(Resize.ClampScale(1, 600, 400, 0, 0) > 0)
end)

H.test("arithmetic: a free size within min, max and the room", function()
  local Resize = client()
  H.eq({ Resize.ClampSize(100, 900.7, 520, 440, nil, nil, 1600, 900) }, { 520, 900 })
  H.eq({ Resize.ClampSize(1500, 900, 520, 440, 1000, 800, 1600, 900) }, { 1000, 800 })
  H.eq({ Resize.ClampSize(880, 690, 520, 440, nil, nil, 400, 300) }, { 400, 300 }, "the screen goes before min")
end)

H.test("arithmetic: an offset means the same place at another scale; a corner is kept on the screen", function()
  local Resize = client()
  H.eq(Resize.Offset(140, 1, 0.7), 200)
  H.eq(Resize.Offset(Resize.Offset(140, 1, 2), 2, 1), 140)
  local function onScreen(point, x, y, w, h)
    local p = Resize.OnScreen({ point = point, x = x, y = y }, w, h, 1600, 900)
    H.eq({ p.point, p.relPoint }, { point, point })
    return { p.x, p.y }
  end
  H.eq(onScreen("TOPLEFT", 100, -50, 660, 596), { 100, -50 })
  H.eq(onScreen("TOPLEFT", 1300, -700, 660, 596), { 940, -304 })
  H.eq(onScreen("CENTER", 0, 200, 600, 800), { 0, 50 })
  H.eq(onScreen("BOTTOMRIGHT", 30, -30, 660, 596), { 0, 0 })
  H.eq(onScreen("TOPLEFT", -20, 50, 2000, 1000), { 0, 0 }, "too large: left and top edge")
end)

H.test("a fresh window stands at its default; a position from before the scale stays where it was", function()
  local frame, build = gameWindow(client())
  build()
  near({ shown(frame) }, { 470, 768, 660, 596 })
  frame, build = gameWindow(client({ gameWindow = { point = "TOPRIGHT", relPoint = "TOPRIGHT", x = -40, y = -30 } }))
  build()
  near({ shown(frame) }, { 900, 870, 660, 596 })
  H.eq(OmnyArcadeDB.sizes, nil)
end)

for _, scale in ipairs({ 0.7, 1, 1.45 }) do
  H.test("at " .. scale * 100 .. " % Edit layout shows the window where it is, and puts it where it is dropped", function()
    for _, p in ipairs({ { "CENTER", 30, 20 }, { "TOPRIGHT", -40, -5 }, { "BOTTOMLEFT", 60, 25 } }) do
      local db = { gameWindow = { point = p[1], relPoint = p[1], x = p[2], y = p[3] }, sizes = { gameWindow = { scale = scale } } }
      local frame, build = gameWindow(client(db))
      local before = dummy() -- also before the window was ever shown
      build()
      near({ shown(frame) }, dummy())
      near(before, dummy())
      local a = OmnyForever.GetAnchors()[1]
      a.save(env.Editor.Place(a.read(), 13, 17, before[3], before[4], 1600, 900))
      local d = dummy()
      H.ok(math.abs(d[1] - 13) <= 0.5 and math.abs(d[2] - 17 - before[4]) <= 0.5, "there, on whole units")
      near({ shown(frame) }, dummy())
      a.save(a.default())
      near({ shown(frame) }, dummy())
      H.eq(OmnyArcadeDB.sizes.gameWindow.scale, scale, "the size stays")
    end
  end)
end

H.test("at 200 % as well, on a screen with the room for it", function()
  local frame, build = gameWindow(client({ gameWindow = { point = "TOPLEFT", x = 100, y = -50 }, sizes = { gameWindow = { scale = 2 } } }, 2560, 1440))
  build()
  near({ shown(frame) }, { 100, 1390, 1320, 1192 })
  near(dummy(), { 100, 1390, 1320, 1192 })
end)

H.test("dragging the grip: the corner stays, the size follows the cursor, both are saved for the next login", function()
  local frame, build = gameWindow(client({ gameWindow = { point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -50 } }))
  local sizer = build()
  grab(frame, sizer)
  pull(sizer.grip, 1, 0)
  H.eq(frame.scale, 1, "a press alone changes nothing")
  for _ = 1, 10 do
    pull(sizer.grip, 660 * 0.03, -596 * 0.03)
    local left, top = shown(frame)
    near({ left, top }, { 100, 850 })
  end
  H.eq(OmnyArcadeDB.sizes, nil, "not saved yet")
  letGo(sizer)
  near({ frame.scale }, { 1.3 })
  near({ OmnyArcadeDB.sizes.gameWindow.scale }, { 1.3 })
  near(dummy(), { 100, 850, 858, 774.8 })
  pull(sizer.grip, 200, -200)
  near({ frame.scale }, { 1.3 }, "let go")
  local again, rebuild = gameWindow(client(OmnyArcadeDB))
  rebuild()
  near({ shown(again) }, { 100, 850, 858, 774.8 })
end)

H.test("dragging stops at 70 % and at the edges of the screen; a button let go elsewhere ends it", function()
  local frame, build = gameWindow(client())
  local sizer = build()
  grab(frame, sizer)
  pull(sizer.grip, -900, 900)
  near({ shown(frame) }, { 470, 768, 462, 417.2 })
  pull(sizer.grip, 2500, -2500)
  local full = { 470, 900, 660 * 900 / 596, 900 } -- as high as the screen: the corner has moved up
  near({ shown(frame) }, full)
  env.held = false
  pull(sizer.grip, -900, 900)
  near({ shown(frame) }, full)
  near(dummy(), full)
  H.ok(OmnyArcadeDB.sizes.gameWindow.scale > 1.5, "saved")
end)

H.test("arithmetic: the corner moves up and left only as far as the size needs", function()
  local Resize = client()
  H.eq({ Resize.Corner(100, 800, 600, 400, 1600, 900) }, { 100, 800 })
  H.eq({ Resize.Corner(1200, 300, 600, 400, 1600, 900) }, { 1000, 400 })
  H.eq({ Resize.Corner(1200, 300, 1700, 1000, 1600, 900) }, { 0, 900 }, "too large: left and top edge")
end)

H.test("the grip held at the screen's edge: the window grows on, up and left, until the screen is full", function()
  local frame, build = gameWindow(client({ sizes = { gameWindow = { scale = 1.18 } } }, 1365, 768))
  local sizer = build()
  local left, top, w, h = shown(frame)
  grab(frame, sizer)
  local function to(x, y) pull(sizer.grip, x - env.x, y - env.y) end -- the cursor cannot leave the screen
  to(env.x, 0)
  local before = frame.scale
  for _ = 1, 100 do
    pull(sizer.grip, 0, 0)
    local l, t, ww, hh = shown(frame)
    H.ok(l >= 0 and l <= left and t >= top and t <= 768.01 and t - hh >= -0.01 and l + ww <= 1365.01, "always on the screen")
  end
  near({ frame.scale }, { 768 / 596 })
  H.ok(before < 1.25 and select(4, shown(frame)) > h, "it had stopped there")
  local l, _, ww = shown(frame)
  to(env.x - 100, 100) -- back from the edge: smaller at once
  pull(sizer.grip, -100, 100)
  H.ok(frame.scale < 1.2, "no way back to go first")
  letGo(sizer)
  near({ shown(frame) }, dummy())
end)

H.test("closing the window while its grip is held ends the drag", function()
  local frame, build = gameWindow(client())
  local sizer = build()
  grab(frame, sizer)
  pull(sizer.grip, 66, -60)
  sizer.grip.scripts.OnHide(sizer.grip)
  sizer.grip.scripts.OnShow(sizer.grip)
  pull(sizer.grip, 300, -300)
  near({ shown(frame) }, { 470, 768, 726, 655.6 })
end)

H.test("right-click: the default size, the corner stays unless the window would leave the screen", function()
  local db = { gameWindow = { point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -50 }, sizes = { gameWindow = { scale = 1.3 } } }
  local frame, build = gameWindow(client(db))
  local sizer = build()
  mouse(sizer.grip, "OnMouseDown", "RightButton")
  near({ shown(frame) }, { 100, 850, 660, 596 })
  H.eq(OmnyArcadeDB.sizes.gameWindow, nil)
  db = { gameWindow = { point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", x = 0, y = 0 }, sizes = { gameWindow = { scale = 0.7 } } }
  frame, build = gameWindow(client(db))
  sizer = build()
  sizer:Reset()
  near({ shown(frame) }, { 940, 596, 660, 596 })
  near(dummy(), { 940, 596, 660, 596 })
end)

H.test("moving a scaled window by its title bar saves UIParent units", function()
  local frame, build, bar = gameWindow(client({ sizes = { gameWindow = { scale = 0.7 } } }))
  build()
  frame:SetPoint("LEFT", env.ui, "LEFT", 100, 50) -- where the client left it, in the window's units
  bar.scripts.OnDragStop(bar)
  near({ OmnyArcadeDB.gameWindow.x, OmnyArcadeDB.gameWindow.y }, { 70, 35 })
  near({ shown(frame) }, dummy())
end)

H.test("a smaller screen: the window fits it, and has its size again on the large one", function()
  local db = { gameWindow = { point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -50 }, sizes = { gameWindow = { scale = 1.4 } } }
  local frame, build = gameWindow(client(db))
  local sizer = build()
  env.ui:SetSize(1024, 700)
  H.ok(sizer.grip.events.UI_SCALE_CHANGED and sizer.grip.events.DISPLAY_SIZE_CHANGED)
  sizer.grip.scripts.OnEvent(sizer.grip)
  local left, top, w, h = shown(frame)
  near({ h, top }, { 700, 700 })
  H.ok(left >= 0 and left + w <= 1024.01, "all of it on the screen")
  near({ dummy()[3], dummy()[4] }, { w, h })
  env.ui:SetSize(1600, 900)
  sizer.grip.scripts.OnShow(sizer.grip)
  near({ shown(frame) }, { 100, 850, 924, 834.4 })
end)

H.test("saved nonsense counts as nothing saved", function()
  for _, sizes in ipairs({ 5, { gameWindow = 3 }, { gameWindow = { scale = "x" } }, { gameWindow = { scale = 0 } }, { gameWindow = { scale = 0 / 0 } } }) do
    local frame, build = gameWindow(client({ gameWindow = "here", sizes = sizes }))
    build()
    near({ shown(frame) }, { 470, 768, 660, 596 })
  end
end)

-- A window that lays itself out anew, as Solitaire's will.
local function freeWindow(Resize, opts)
  Resize.Window("solitaireWindow", { label = "Solitaire", y = 0, min = opts.min, max = opts.max,
    size = function(_, sh) return 880, math.min(690, sh * 0.85) end })
  local frame, calls = newFrame(env.ui), {}
  opts.key, opts.onResize = "solitaireWindow", function(w, h, done) calls[#calls + 1] = { w, h, done } end
  return frame, calls, function() return Resize.Free(frame, opts) end
end

H.test("Free: starts at its default size (a function of the screen) and says so once", function()
  local frame, calls, build = freeWindow(client(nil, 1600, 700), { min = { 520, 440 } })
  local sizer = build()
  H.eq(calls, { { 880, 595, true } })
  near({ shown(frame) }, dummy())
  H.eq({ sizer:Size() }, { 880, 595 })
  sizer.grip.scripts.OnShow(sizer.grip)
  H.eq(#calls, 1, "nothing to lay out when it is shown again")
end)

H.test("Free: dragging tells every new size, letting go once more; corner kept, size saved", function()
  local frame, calls, build = freeWindow(client(), { min = { 520, 440 }, max = { 1000, 800 } })
  local sizer = build()
  local left, top = shown(frame)
  grab(frame, sizer)
  pull(sizer.grip, 60, 40)
  pull(sizer.grip, 0, 0)
  pull(sizer.grip, -2000, 2000)
  pull(sizer.grip, 4000, -300)
  letGo(sizer)
  H.eq(calls, { { 880, 690, true }, { 940, 650, false }, { 520, 440, false }, { 1000, 440, false }, { 1000, 440, true } })
  H.eq(frame.scale, 1)
  near({ shown(frame) }, { left, top, 1000, 440 })
  H.eq(OmnyArcadeDB.sizes.solitaireWindow, { width = 1000, height = 440 })
  local again, calls2, rebuild = freeWindow(client(OmnyArcadeDB), { min = { 520, 440 } })
  near({ dummy()[3], dummy()[4] }, { 1000, 440 }, "Edit layout before it was shown")
  rebuild()
  H.eq(calls2, { { 1000, 440, true } })
  near({ shown(again) }, { left, top, 1000, 440 })
  near({ shown(again) }, dummy())
end)

H.test("Free: right-click goes back to the default; Refresh after min has grown", function()
  local minW = 520
  local frame, calls, build = freeWindow(client({ sizes = { solitaireWindow = { width = 540, height = 450 } } }),
    { min = function() return minW, 440 end })
  local sizer = build()
  minW = 600
  sizer:Refresh()
  H.eq(calls[2], { 600, 450, true })
  minW = 520
  sizer:Refresh()
  H.eq(calls[3], { 540, 450, true }, "what is saved was not touched")
  mouse(sizer.grip, "OnMouseDown", "RightButton")
  H.eq(calls[4], { 880, 690, true })
  H.eq(OmnyArcadeDB.sizes.solitaireWindow, nil)
  near({ shown(frame) }, dummy())
end)

H.test("Free: at the lower right edge of the screen it still gets as large as the screen", function()
  local db = { solitaireWindow = { point = "BOTTOMRIGHT", x = 0, y = 0 }, sizes = { solitaireWindow = { width = 600, height = 450 } } }
  local frame, _, build = freeWindow(client(db), { min = { 520, 440 } })
  local sizer = build()
  grab(frame, sizer)
  pull(sizer.grip, 5, -5)
  for _ = 1, 25 do pull(sizer.grip, 0, 0) end
  local left, top, w, h = shown(frame)
  H.ok(w > 850 and w < 950 and h > 700 and h < 800, "grows with the time: " .. w .. "x" .. h)
  near({ left + w, top - h }, { 1600, 0 })
  for _ = 1, 100 do pull(sizer.grip, 0, 0) end
  near({ shown(frame) }, { 0, 900, 1600, 900 })
  pull(sizer.grip, -300, 200)
  pull(sizer.grip, -10, 10)
  near({ shown(frame) }, { 0, 900, 1590, 890 }, "back from the edge the corner stays where it is now")
  letGo(sizer)
  near(dummy(), { 0, 900, 1590, 890 })
end)

H.test("Free: Edit layout knows the smallest size and the free one before the window was ever open", function()
  freeWindow(client(nil, 800, 600), { min = { 520, 440 } })
  near({ dummy()[3], dummy()[4] }, { 800, 510 })
  freeWindow(client({ sizes = { solitaireWindow = { width = 520, height = 440 } } }), { min = function() return 600, 440 end })
  near({ dummy()[3], dummy()[4] }, { 600, 440 })
end)

H.test("a saved position with an anchor that is none counts as nothing saved", function()
  for _, p in ipairs({ { point = "CENTER", relPoint = 3 }, { point = "MIDDLE" }, { point = "CENTER", relPoint = "center" }, { relPoint = "CENTER" } }) do
    local frame, build = gameWindow(client({ gameWindow = p }))
    build()
    near({ shown(frame) }, { 470, 768, 660, 596 })
  end
end)

_G.UIParent, _G.OmnyArcadeDB, _G.CreateFrame, _G.GetCursorPosition, _G.IsMouseButtonDown, _G.OmnyForever = nil, nil, nil, nil, nil, nil
