-- Omny Forever: the layout editor's pure logic (docs/UI-Overhaul.md, "Edit
-- layout im Spiel"). No client calls. A position is { point, relPoint, x, y }
-- as SetPoint takes it with UIParent as the anchor frame; sizes, positions,
-- boxes and the screen are all in UIParent units. A box is
-- { left, bottom, right, top } measured from the screen's bottom left.
local _, ns = ...

local Editor = {}
ns.Editor = Editor

Editor.GRID = 8      -- the optional grid's spacing
Editor.SNAP = 4      -- edges closer than this snap together
Editor.EPSILON = 0.01 -- positions closer than this count as the same

local POINTS = {
  TOPLEFT = true, TOP = true, TOPRIGHT = true,
  LEFT = true, CENTER = true, RIGHT = true,
  BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}
Editor.POINTS = POINTS

-- Where an anchor point sits on a box, as fractions of its width and height
-- from the bottom left (the same rule as Logic/Position.lua).
local function fractions(point)
  local fx = point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5
  local fy = point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5
  return fx, fy
end
Editor.Fractions = fractions

local function finite(n)
  return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function round(n)
  return math.floor(n + 0.5)
end

-- True when pos is a position SetPoint can take: both points known, x and y
-- finite numbers.
function Editor.Valid(pos)
  return type(pos) == "table" and POINTS[pos.point] == true and POINTS[pos.relPoint] == true
    and finite(pos.x) and finite(pos.y)
end

-- A copy of a position (relPoint defaults to point, x and y to 0), or nil
-- when it is no table or names an unknown point.
function Editor.Copy(pos)
  if type(pos) ~= "table" or not POINTS[pos.point] then return nil end
  local relPoint = pos.relPoint or pos.point
  if not POINTS[relPoint] then return nil end
  return { point = pos.point, relPoint = relPoint, x = tonumber(pos.x) or 0, y = tonumber(pos.y) or 0 }
end

function Editor.Same(a, b)
  if a == nil or b == nil then return a == b end
  return a.point == b.point and a.relPoint == b.relPoint
    and math.abs(a.x - b.x) < Editor.EPSILON and math.abs(a.y - b.y) < Editor.EPSILON
end

-- The box a w x h frame placed by pos covers on a sw x sh screen.
function Editor.Bounds(pos, w, h, sw, sh)
  local fx, fy = fractions(pos.point)
  local rx, ry = fractions(pos.relPoint)
  local left = rx * sw + pos.x - fx * w
  local bottom = ry * sh + pos.y - fy * h
  return { left = left, bottom = bottom, right = left + w, top = bottom + h }
end

-- The position that puts a w x h frame's bottom left corner at (left,
-- bottom), keeping pos's point and relPoint: a frame that grows keeps its
-- growth edge and origin. x and y are whole UI units.
function Editor.Place(pos, left, bottom, w, h, sw, sh)
  local fx, fy = fractions(pos.point)
  local rx, ry = fractions(pos.relPoint)
  return {
    point = pos.point,
    relPoint = pos.relPoint,
    x = round(left + fx * w - rx * sw),
    y = round(bottom + fy * h - ry * sh),
  }
end

-- pos moved by (dx, dy), then kept on screen.
function Editor.Nudge(pos, dx, dy, w, h, sw, sh)
  local moved = { point = pos.point, relPoint = pos.relPoint, x = round(pos.x + dx), y = round(pos.y + dy) }
  return Editor.Clamp(moved, w, h, sw, sh)
end

-- pos moved just enough that the w x h frame lies on the sw x sh screen
-- (Logic/Position.lua), in whole UI units.
function Editor.Clamp(pos, w, h, sw, sh)
  local c = ns.Position.Clamp(pos, sw, sh, w, h)
  -- Whole units; an odd size or screen can leave half a unit, which rounding
  -- must not push back off screen (left and top edge win, as in Clamp).
  local out = { point = c.point, relPoint = c.relPoint, x = round(c.x), y = round(c.y) }
  local b = Editor.Bounds(out, w, h, sw, sh)
  if b.right > sw and w <= sw then out.x = out.x - math.ceil(b.right - sw) end
  if b.left < 0 then out.x = out.x + math.ceil(-b.left) end
  if b.bottom < 0 and h <= sh then out.y = out.y + math.ceil(-b.bottom) end
  if b.top > sh then out.y = out.y - math.ceil(b.top - sh) end
  return out
end

-- Snapping ---------------------------------------------------------------------

-- The best snap along one axis: edges (three values: low, middle, high of the
-- moving box) against target lines. Returns the shift and the line, or nil.
local function bestSnap(edges, targets, threshold)
  local shift, line
  for _, e in ipairs(edges) do
    for _, t in ipairs(targets) do
      local d = t - e
      if math.abs(d) <= threshold and (shift == nil or math.abs(d) < math.abs(shift)) then
        shift, line = d, t
      end
    end
  end
  return shift, line
end

-- How far to shift a moving box so it snaps: its edges and middle to the
-- screen's edges and centre lines and to the edges and middles of `others`
-- (a list of boxes) within opts.threshold (default Editor.SNAP); failing
-- that, with opts.grid (a spacing), its bottom left corner to the grid,
-- which runs through the screen centre. Returns dx, dy and the guides it
-- snapped to ({ x = line } and/or { y = line }; grid snaps draw no guide).
function Editor.Snap(box, others, sw, sh, opts)
  opts = opts or {}
  local threshold = opts.threshold or Editor.SNAP
  local xs, ys = { 0, sw / 2, sw }, { 0, sh / 2, sh }
  for _, o in ipairs(others or {}) do
    xs[#xs + 1], xs[#xs + 2], xs[#xs + 3] = o.left, (o.left + o.right) / 2, o.right
    ys[#ys + 1], ys[#ys + 2], ys[#ys + 3] = o.bottom, (o.bottom + o.top) / 2, o.top
  end
  local dx, gx = bestSnap({ box.left, (box.left + box.right) / 2, box.right }, xs, threshold)
  local dy, gy = bestSnap({ box.bottom, (box.bottom + box.top) / 2, box.top }, ys, threshold)
  local guides = { x = gx, y = gy }
  local grid = opts.grid
  if grid and grid > 0 then
    if dx == nil then
      local ox = sw / 2
      dx = round((box.left - ox) / grid) * grid + ox - box.left
    end
    if dy == nil then
      local oy = sh / 2
      dy = round((box.bottom - oy) / grid) * grid + oy - box.bottom
    end
  end
  return dx or 0, dy or 0, guides
end

-- Overlaps and picking -------------------------------------------------------

local function intersects(a, b)
  return a.left < b.right and b.left < a.right and a.bottom < b.top and b.bottom < a.top
end
Editor.Intersects = intersects

-- Which entries overlap another: entries is a list of { id, box }; returns a
-- set id -> the number of other entries it overlaps.
function Editor.Overlaps(entries)
  local count = {}
  for i = 1, #entries do
    for j = i + 1, #entries do
      if intersects(entries[i].box, entries[j].box) then
        local a, b = entries[i].id, entries[j].id
        count[a] = (count[a] or 0) + 1
        count[b] = (count[b] or 0) + 1
      end
    end
  end
  return count
end

-- The ids of the entries whose box holds the point (x, y), in the entries'
-- order (pass them top first).
function Editor.Hits(entries, x, y)
  local list = {}
  for _, e in ipairs(entries) do
    local b = e.box
    if x >= b.left and x <= b.right and y >= b.bottom and y <= b.top then list[#list + 1] = e.id end
  end
  return list
end

-- The id after `current` in a list (wrapping), or the first when current is
-- not in it; nil for an empty list. Repeated clicks on a stack of overlapping
-- anchors walk through all of them.
function Editor.Next(ids, current, step)
  local n = #ids
  if n == 0 then return nil end
  for i, id in ipairs(ids) do
    if id == current then return ids[(i - 1 + (step or 1)) % n + 1] end
  end
  return ids[1]
end

-- Where the toolbar goes: "BOTTOM" (its home, barH tall at margin from the
-- bottom edge), or "TOP" when the selected box would sit under it there.
function Editor.ToolbarSide(box, sh, barH, margin)
  if not box then return "BOTTOM" end
  local zoneTop = margin + barH
  if box.bottom < zoneTop + margin then
    -- Only flip when the top zone is free of it (a full-height anchor keeps it below).
    local topZone = sh - margin - barH
    if box.top <= topZone - margin then return "TOP" end
  end
  return "BOTTOM"
end

-- Draft ------------------------------------------------------------------------

-- The editor's working copy of all positions. anchors is a list of
-- { id, original = position or nil, default = position }; the original is
-- what was saved (nil: never saved, shown at its default). Positions are
-- copied; nothing outside the draft changes until the caller saves.
local Draft = {}
Draft.__index = Draft

function Editor.NewDraft(anchors)
  local d = setmetatable({ order = {}, original = {}, default = {}, current = {} }, Draft)
  for _, a in ipairs(anchors) do
    local def = Editor.Copy(a.default) or { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }
    local orig = Editor.Copy(a.original)
    if orig and not Editor.Valid(orig) then orig = nil end
    d.order[#d.order + 1] = a.id
    d.default[a.id] = def
    d.original[a.id] = orig
    d.current[a.id] = Editor.Copy(orig or def)
  end
  return d
end

function Draft:Has(id) return self.current[id] ~= nil end

-- The draft position of id (a copy).
function Draft:Get(id)
  return Editor.Copy(self.current[id])
end

-- Where id started (its saved position, else its default; a copy).
function Draft:Start(id)
  return Editor.Copy(self.original[id] or self.default[id])
end

function Draft:Default(id)
  return Editor.Copy(self.default[id])
end

-- Sets id's draft position; false (and no change) for an unknown id or an
-- invalid position.
function Draft:Set(id, pos)
  if not self.current[id] then return false end
  local copy = Editor.Copy(pos)
  if not Editor.Valid(copy) then return false end
  self.current[id] = copy
  return true
end

-- Back to the default position (only in the draft).
function Draft:Reset(id)
  if not self.current[id] then return false end
  self.current[id] = Editor.Copy(self.default[id])
  return true
end

function Draft:ResetAll()
  for _, id in ipairs(self.order) do self:Reset(id) end
end

-- True when id's draft differs from where it started.
function Draft:IsChanged(id)
  return self.current[id] ~= nil and not Editor.Same(self.current[id], self:Start(id))
end

-- The changed anchors in order: a list of { id, pos } (copies).
function Draft:Changes()
  local list = {}
  for _, id in ipairs(self.order) do
    if self:IsChanged(id) then list[#list + 1] = { id = id, pos = self:Get(id) } end
  end
  return list
end

-- True when every draft position is valid; else false and the first bad id.
function Draft:Validate()
  for _, id in ipairs(self.order) do
    if not Editor.Valid(self.current[id]) then return false, id end
  end
  return true
end
