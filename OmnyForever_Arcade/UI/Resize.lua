-- Arcade: windows with a grip at the lower right, and where they stand. One
-- grip, two ways to use it:
--   Resize.Scale(frame, opts)  the whole window grows (SetScale, 70 to 200 %)
--   Resize.Free(frame, opts)   the window gets a new width and height and lays
--                              itself out anew in opts.onResize
-- Drag: the size, the top left corner stays; it moves up and left only where the screen
-- ends, and goes on doing so while the cursor is held at the edge. Right-click: the default size.
--
-- At file load   Resize.Window(key, { label, width, height, y })
--   (for Resize.Free also min and max, as below)
--   makes the window known to Edit layout, shown or not. key is its field in
--   OmnyArcadeDB, label its name there, width and height the default size (or
--   size = function(screenW, screenH) return width, height end), y how far
--   from the screen's centre it stands at first (or at = { point, relPoint, x, y }).
-- When built     local sizer = Resize.Scale(frame, { key, handle })
--                local sizer = Resize.Free(frame, { key, handle, onResize })
--   handle       the title bar: dragging it moves the window (optional)
--   min, max     { width, height } or a function returning both (optional, in
--                Resize.Window; the screen is always a limit, and goes before min)
--   onResize(width, height, done)  after every change of size, done is false
--                while the grip is held; also once before Free returns, so
--                call Free at the end of building
--   fit(width)   (Free only) width and height really shown for a width: the window's
--                height follows what is in it, and its top left corner stays
--   Both give the frame its size and place, now and whenever it is shown or
--   the screen changes: the window calls no SetSize, SetScale or SetPoint.
--   Resize.Share(from, to, size)   the window of key to stands where the one of key from does
--   sizer:Refresh()  again, e.g. after what min returns has changed
--   sizer:Reset()    the default size, as the right-click
--   sizer:Size()     width and height now, in the frame's own units
--   sizer:Dragging() whether the grip is held
--
-- Everything saved is in UIParent units, like Edit layout's positions:
--   OmnyArcadeDB[key]        { point, relPoint, x, y }, as before 0.4.0
--   OmnyArcadeDB.sizes[key]  { scale } or { width, height }, nil: the default
-- SetPoint counts in the frame's own units, so offsets are converted (Offset).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Resize = { MIN = 0.7, MAX = 2 } -- the limits of Scale
ns.Resize = Resize

local GRIP = 14
local START = 2 -- the cursor's way before a press on the grip becomes a drag
local EDGE, PUSH = 2, 600 -- so near is the cursor at the screen's edge; units a second the drag goes on there

-- Arithmetic (all in UIParent units; left and top from the screen's bottom left) --------------

-- An offset or length counted in units of scale `from`, in units of scale `to`.
function Resize.Offset(n, from, to) return n * from / to end

-- The scale that brings the lower right corner of a w x h window (its size at
-- 100 %) nearest to x, y while its top left corner stays; whole per cent.
function Resize.ScaleAt(x, y, left, top, w, h)
  local scale = ((x - left) * w + (top - y) * h) / (w * w + h * h)
  return math.floor(scale * 100 + 0.5) / 100
end

-- scale within 70 to 200 %, and the w x h window never larger than roomW x roomH.
function Resize.ClampScale(scale, w, h, roomW, roomH)
  scale = math.max(Resize.MIN, math.min(Resize.MAX, scale))
  return math.max(0.1, math.min(scale, roomW / w, roomH / h))
end

-- A width and height within its limits (nil: none), never larger than the room; whole units.
function Resize.ClampSize(w, h, minW, minH, maxW, maxH, roomW, roomH)
  w = math.min(math.max(math.min(w, maxW or w), minW or 1), roomW)
  h = math.min(math.max(math.min(h, maxH or h), minH or 1), roomH)
  return math.max(1, math.floor(w + 0.001)), math.max(1, math.floor(h + 0.001))
end

-- The top left corner left, top, moved up and left just enough that a w x h window fits.
function Resize.Corner(left, top, w, h, screenW, screenH)
  return math.max(0, math.min(left, screenW - w)), math.min(screenH, math.max(top, h))
end

-- Where an anchor point sits on a box, as shares of its size from the bottom left.
local function shares(point)
  return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5,
    point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5
end

-- A position as SetPoint takes it, moved just enough that a w x h window lies
-- on the screen (one that is too large keeps its left and top edge there).
function Resize.OnScreen(p, w, h, screenW, screenH)
  local relPoint = p.relPoint or p.point
  local px, py = shares(p.point)
  local rx, ry = shares(relPoint)
  local x, y = tonumber(p.x) or 0, tonumber(p.y) or 0
  local left, top = rx * screenW + x - px * w, ry * screenH + y + (1 - py) * h
  return { point = p.point, relPoint = relPoint, x = x + math.max(0, math.min(left, screenW - w)) - left,
    y = y + math.min(screenH, math.max(top, h)) - top }
end

-- What is saved ----------------------------------------------------------------------------------

local POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
  BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }

local windows = {} -- by key: what Resize.Window got, and the frame's part once built

local function screen()
  local w, h = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
  if w > 0 and h > 0 then return w, h end
  return 1024, 768 -- not known yet; Refresh follows when it is
end

local function cursor()
  local x, y = GetCursorPosition()
  local scale = UIParent:GetEffectiveScale() or 1
  return x / scale, y / scale
end

local function db() return type(OmnyArcadeDB) == "table" and OmnyArcadeDB or nil end

local function savedPosition(w)
  local p = db() and db()[w.key]
  if type(p) == "table" and POINTS[p.point] and (p.relPoint == nil or POINTS[p.relPoint]) then return p end
end

local function defaultPosition(w) return w.at or { point = "CENTER", relPoint = "CENTER", x = 0, y = w.y } end

-- A number saved, or nil for anything no size can be.
local function sane(n)
  n = tonumber(n)
  return n and n > 0 and n < 100000 and n or nil
end

local function savedSize(w)
  local sizes = db() and db().sizes
  local s = type(sizes) == "table" and sizes[w.key]
  return type(s) == "table" and s or {}
end

local function saveSize(w, size)
  if not db() then return end
  if type(db().sizes) ~= "table" then db().sizes = {} end
  db().sizes[w.key] = size
end

local function limits(what)
  if type(what) == "function" then return what() end
  if what then return what[1], what[2] end
end

local function clampSize(w, width, height, roomW, roomH)
  local minW, minH = limits(w.min)
  local maxW, maxH = limits(w.max)
  return Resize.ClampSize(width, height, minW, minH, maxW, maxH, roomW, roomH)
end

-- The size to show now: width and height in the frame's units, and its scale.
-- What is saved stays as it is when the screen is too small for it.
local function wanted(w)
  local sw, sh = screen()
  local saved = savedSize(w)
  local width, height = w.width, w.height
  if w.size then width, height = w.size(sw, sh) end
  local free = w.free
  if free == nil then free = w.min ~= nil or saved.width ~= nil end -- not built yet
  if not free then return width, height, Resize.ClampScale(sane(saved.scale) or 1, width, height, sw, sh) end
  width, height = clampSize(w, sane(saved.width) or width, sane(saved.height) or height, sw, sh)
  if w.fit then width, height = w.fit(width) end
  return width, height, 1
end

-- p with the whole window on the screen at the size to show now.
local function onScreen(w, p)
  local width, height, scale = wanted(w)
  return Resize.OnScreen(p, width * scale, height * scale, screen())
end

-- Showing it ---------------------------------------------------------------------------------------

local function place(w, p)
  w.frame:ClearAllPoints()
  w.frame:SetPoint(p.point, UIParent, p.relPoint, Resize.Offset(p.x, 1, w.scale), Resize.Offset(p.y, 1, w.scale))
end

local function setSize(w, width, height, scale, done)
  local changed = width ~= w.w or height ~= w.h
  w.w, w.h, w.scale = width, height, scale
  if w.free then
    if changed then w.frame:SetSize(width, height) end
    if w.onResize and changed then w.onResize(width, height, done) end
  else
    w.frame:SetScale(scale)
  end
end

local function refresh(w)
  if not w.frame then return end
  w.drag, w.sizing = nil, nil
  local width, height, scale = wanted(w)
  setSize(w, width, height, scale, true)
  place(w, onScreen(w, savedPosition(w) or defaultPosition(w)))
end

-- The top left corner now, in UIParent units.
local function corner(w)
  local _, sh = screen()
  return Resize.Offset(w.frame:GetLeft() or 0, w.scale, 1), Resize.Offset(w.frame:GetTop() or sh, w.scale, 1)
end

-- The position that has the window's top left corner there.
local function cornerAt(left, top)
  local _, sh = screen()
  return { point = "TOPLEFT", relPoint = "TOPLEFT", x = left, y = top - sh }
end

-- Saves the window's place as it stands, by its top left corner: that one stays when the height changes.
local function saveCorner(w) if db() then db()[w.key] = cornerAt(corner(w)) end end

-- Where one window stands (and how large it is, when both take any size and size is true) becomes true of another one too:
-- the windows of a game night follow each other as if they were one.
function Resize.Share(from, to, size)
  local a, b = windows[from], windows[to]
  if from == to or not a or not b or not db() then return end
  if size then
    local s = savedSize(a)
    saveSize(b, sane(s.width) and { width = s.width, height = s.height } or nil)
  end
  local sw, sh = screen()
  local w, h, scale = wanted(a)
  local p = onScreen(a, savedPosition(a) or defaultPosition(a))
  local px, py = shares(p.point)
  local rx, ry = shares(p.relPoint)
  db()[to] = cornerAt(rx * sw + p.x - px * w * scale, ry * sh + p.y + (1 - py) * h * scale)
  refresh(b)
end

-- The grip --------------------------------------------------------------------------------------------

local function reset(w)
  local p = cornerAt(corner(w))
  saveSize(w, nil)
  if db() then db()[w.key] = onScreen(w, p) end
  refresh(w)
end

local function finish(w)
  local d, sized = w.drag, w.sizing
  w.drag, w.sizing = nil, nil
  if not sized then return end
  saveSize(w, w.free and { width = w.w, height = w.h } or w.scale ~= 1 and { scale = w.scale } or nil)
  if db() then db()[w.key] = cornerAt(d.nowLeft, d.nowTop) end
  if w.onResize then w.onResize(w.w, w.h, true) end
end

local function press(w)
  local x, y = cursor()
  local left, top = corner(w)
  -- left, top: the corner the size is measured from, nowLeft, nowTop: where it is now. dx, dy:
  -- from the cursor to the window's lower right corner, kept while dragging. pushX, pushY: the
  -- way past the screen's edge, where the cursor itself cannot go.
  w.drag = { x = x, y = y, left = left, top = top, nowLeft = left, nowTop = top,
    dx = left + w.w * w.scale - x, dy = top - w.h * w.scale - y, pushX = 0, pushY = 0 }
end

-- The drag past the screen's edge. Back from there it goes on from the size it has now.
local function push(w, d, x, y, screenW, dt)
  local atX, atY = x >= screenW - EDGE, y <= EDGE
  if (d.pushX > 0 and not atX) or (d.pushY > 0 and not atY) then
    d.left, d.top, d.pushX, d.pushY = d.nowLeft, d.nowTop, 0, 0
    d.dx, d.dy = d.left + w.w * w.scale - x, d.top - w.h * w.scale - y
  end
  if atX then d.pushX = d.pushX + PUSH * dt end
  if atY then d.pushY = d.pushY + PUSH * dt end
end

local function drag(w, dt)
  local d = w.drag
  if not d then return end
  if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return finish(w) end
  local x, y = cursor()
  if not w.sizing then
    if math.abs(x - d.x) < START and math.abs(y - d.y) < START then return end
    w.sizing = true
  end
  local sw, sh = screen()
  push(w, d, x, y, sw, dt or 0)
  x, y = x + d.dx + d.pushX, y + d.dy - d.pushY
  if w.free then
    local width, height = clampSize(w, x - d.left, d.top - y, sw, sh)
    if w.fit then width, height = w.fit(width) end
    if width == w.w and height == w.h then return end
    setSize(w, width, height, 1, false)
  else
    local scale = Resize.ClampScale(Resize.ScaleAt(x, y, d.left, d.top, w.w, w.h), w.w, w.h, sw, sh)
    if scale == w.scale then return end
    setSize(w, w.w, w.h, scale, false)
  end
  d.nowLeft, d.nowTop = Resize.Corner(d.left, d.top, w.w * w.scale, w.h * w.scale, sw, sh)
  place(w, cornerAt(d.nowLeft, d.nowTop))
end

local function newGrip(w)
  local grip = CreateFrame("Button", nil, w.frame)
  grip:SetPoint("BOTTOMRIGHT", -1, 1)
  grip:SetSize(GRIP, GRIP)
  grip:SetHitRectInsets(0, -6, 0, -6) -- easy to grab without covering what is in the window's corner
  grip:SetFrameLevel((w.frame:GetFrameLevel() or 0) + 100)
  Style.Highlight(grip)
  for i = 0, 2 do
    for j = 0, 2 - i do
      local dot = Style.Rect(grip, C.accent)
      dot:SetSize(2, 2)
      dot:SetPoint("BOTTOMRIGHT", -2 - i * 4, 2 + j * 4)
    end
  end
  grip:SetScript("OnMouseDown", function(_, button)
    if GameTooltip then GameTooltip:Hide() end
    if button == "RightButton" then reset(w) elseif button == "LeftButton" then press(w) end
  end)
  grip:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then finish(w) end end)
  grip:SetScript("OnUpdate", function(_, dt) drag(w, dt) end)
  grip:SetScript("OnEnter", function(self)
    if not GameTooltip or w.drag then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("Drag to resize. Right-click: default size.", C.text[1], C.text[2], C.text[3])
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  -- The window closed or came up: its grip does so with it.
  grip:SetScript("OnHide", function() finish(w) end)
  grip:SetScript("OnShow", function() refresh(w) end)
  grip:SetScript("OnEvent", function() refresh(w) end)
  grip:RegisterEvent("DISPLAY_SIZE_CHANGED")
  grip:RegisterEvent("UI_SCALE_CHANGED")
  return grip
end

-- The windows -------------------------------------------------------------------------------------------

function Resize.Window(key, def)
  local w = { key = key, width = def.width, height = def.height, size = def.size, y = def.y or 0, min = def.min, max = def.max, at = def.at }
  windows[key] = w
  OmnyForever.RegisterAnchor("Arcade." .. key, {
    module = "Arcade", label = def.label, accent = C.accent,
    size = function()
      local width, height, scale = wanted(w)
      return width * scale, height * scale
    end,
    default = function() return onScreen(w, defaultPosition(w)) end,
    read = function()
      local p = savedPosition(w)
      return p and onScreen(w, p)
    end,
    save = function(p)
      db()[key] = p
      refresh(w)
      if w.fit then saveCorner(w) end
    end,
  })
end

local sizer = {}
sizer.__index = sizer
function sizer:Refresh() refresh(self.window) end
function sizer:Reset() reset(self.window) end
function sizer:Dragging() return self.window.drag ~= nil end
function sizer:Size() return self.window.w, self.window.h end

local function attach(frame, opts, free)
  local w = assert(windows[opts.key], "Resize.Window first: " .. tostring(opts.key))
  w.frame, w.free, w.onResize, w.fit = frame, free, opts.onResize, opts.fit
  frame:SetClampedToScreen(true)
  if opts.handle then
    Style.Movable(frame, opts.handle, function(point, relPoint, x, y)
      frame:SetUserPlaced(false) -- OmnyArcadeDB keeps the place, not the client's layout cache
      if point and db() then
        db()[w.key] = { point = point, relPoint = relPoint or point,
          x = Resize.Offset(x or 0, w.scale, 1), y = Resize.Offset(y or 0, w.scale, 1) }
        if w.fit then saveCorner(w) end
      end
    end)
  end
  if not free then
    local width, height = wanted(w)
    frame:SetSize(width, height)
  end
  refresh(w)
  return setmetatable({ window = w, grip = newGrip(w) }, sizer)
end

function Resize.Scale(frame, opts) return attach(frame, opts, false) end
function Resize.Free(frame, opts) return attach(frame, opts, true) end
