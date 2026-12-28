-- Arcade: a drawing area for the board games. The game draws its whole
-- picture anew (discs, rings, icons, lines, text) between Begin and Finish
-- of a group; the textures behind it are pooled and only told what changed.
-- x runs right, y down, both in px from the top left corner. On top come
-- short effects: labels that float up, bursts of sparks, a shaking picture.
local _, ns = ...

local Canvas = {}
ns.Canvas = Canvas

local MEDIA = "Interface\\AddOns\\OmnyForever_Arcade\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICONS = "Interface\\Icons\\"
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }
local MAX_SPARKS = 90
local EDGE = 256 / 248 -- the shapes keep a small empty margin

-- Groups -----------------------------------------------------------------------------

local Group = {}
Group.__index = Group

function Group:Begin()
  for _, pool in pairs(self.pools) do pool.used = 0 end
end

function Group:Finish()
  for _, pool in pairs(self.pools) do
    for i = pool.used + 1, pool.shown do pool[i]:Hide() end
    pool.shown = pool.used
  end
end

function Group:Clear()
  self:Begin()
  self:Finish()
end

-- The next object of a pool, on layer z (1 .. 28, higher is in front).
local function take(group, kind, z, create)
  local pool = group.pools[kind]
  if not pool then
    pool = { used = 0, shown = 0 }
    group.pools[kind] = pool
  end
  pool.used = pool.used + 1
  local o = pool[pool.used]
  if not o then
    o = create(group.frame)
    pool[pool.used] = o
  end
  if pool.used > pool.shown then
    o:Show()
    pool.shown = pool.used
  end
  z = z or 8
  if o.z ~= z then
    o.z = z
    o:SetDrawLayer(LAYERS[math.floor((z - 1) / 7) + 1], (z - 1) % 7)
  end
  return o
end

local function newTexture(frame) return frame:CreateTexture(nil, "ARTWORK") end

-- A texture seen through a round mask (square on a client without masks).
local function newRound(frame)
  local t = frame:CreateTexture(nil, "ARTWORK")
  local mask = frame.CreateMaskTexture and frame:CreateMaskTexture()
  if mask and t.AddMaskTexture then
    mask:SetTexture(MEDIA .. "Circle", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(t)
    t:AddMaskTexture(mask)
  end
  return t
end

local function image(t, file)
  if t.file ~= file then
    t.file = file
    t:SetTexture(file)
  end
end

local function centre(t, frame, x, y, w, h)
  t:SetSize(w, h)
  t:SetPoint("CENTER", frame, "TOPLEFT", x, -y)
end

-- A filled rectangle with its top left corner at x, y.
function Group:Rect(x, y, w, h, color, alpha, z)
  local t = take(self, "rect", z, newTexture)
  image(t, WHITE)
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  t:SetSize(w, h)
  t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
end

local function shape(group, file, x, y, r, color, alpha, z)
  local t = take(group, "shape", z, newTexture)
  image(t, file)
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  centre(t, group.frame, x, y, 2 * r * EDGE, 2 * r * EDGE)
end

function Group:Disc(x, y, r, color, alpha, z) shape(self, MEDIA .. "Circle", x, y, r, color, alpha, z) end
-- Ring: the edge of a small piece; ThinRing and DashRing: of something big.
function Group:Ring(x, y, r, color, alpha, z) shape(self, MEDIA .. "Ring", x, y, r, color, alpha, z) end
function Group:ThinRing(x, y, r, color, alpha, z) shape(self, MEDIA .. "RingThin", x, y, r, color, alpha, z) end
function Group:DashRing(x, y, r, color, alpha, z) shape(self, MEDIA .. "RingDash", x, y, r, color, alpha, z) end

-- An arrowhead pointing "right", "left", "down" or "up".
local ARROW = { right = { 0, 0, 0, 1, 1, 0, 1, 1 }, left = { 1, 0, 1, 1, 0, 0, 0, 1 },
  down = { 0, 1, 1, 1, 0, 0, 1, 0 }, up = { 1, 0, 0, 0, 1, 1, 0, 1 } }
function Group:Arrow(x, y, size, way, color, alpha, z)
  local t = take(self, "arrow", z, newTexture)
  image(t, MEDIA .. "Arrow")
  local c = ARROW[way]
  t:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  centre(t, self.frame, x, y, size, size)
end

-- One of the Module's own pictures (Art.TEXTURE) by name, size px wide and high around x, y.
function Group:Image(name, x, y, size, color, alpha, z)
  local t = take(self, "image", z, newTexture)
  if t.art ~= name then
    t.art = name
    ns.Art.Set(t, name)
  end
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  centre(t, self.frame, x, y, size, size)
end

-- A game icon by file name; opts: round, flip (looks the other way), alpha, tint.
local PLAIN, FACE = {}, { round = true }
function Group:Icon(name, x, y, size, z, opts)
  opts = opts or PLAIN
  local t = take(self, opts.round and "round" or "icon", z, opts.round and newRound or newTexture)
  image(t, ICONS .. name)
  if t.flip ~= (opts.flip or false) then
    t.flip = opts.flip or false
    if t.flip then t:SetTexCoord(0.93, 0.07, 0.07, 0.93) else t:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
  end
  local tint = opts.tint
  if tint then t:SetVertexColor(tint[1], tint[2], tint[3], opts.alpha or 1) else t:SetVertexColor(1, 1, 1, opts.alpha or 1) end
  centre(t, self.frame, x, y, size, size)
end

-- One of the Module's own white pictures by its file name in Media/, tinted, size px wide and high. Not called
-- Image, and with a pool of its own: another game's branch (Hogger's Hooligans) has a Group:Image that draws by
-- art name and keeps its own mark on the texture.
function Group:File(name, x, y, size, color, alpha, z)
  local t = take(self, "file", z, newTexture)
  image(t, MEDIA .. name)
  t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
  centre(t, self.frame, x, y, size, size)
end

-- A round game piece: a face in a ring of its side's colours (fill, edge).
function Group:Piece(x, y, r, face, fill, edge, alpha)
  alpha = alpha or 1
  self:Disc(x + 2, y + 4, r + 2, { 0, 0, 0 }, 0.35 * alpha, 9)
  self:Disc(x, y, r + 2, fill, alpha, 10)
  FACE.alpha = alpha
  self:Icon(face, x, y, 2 * r - 3, 11, FACE)
  self:Ring(x, y, r + 2, edge, alpha, 12)
end

local function newLine(frame) return frame:CreateLine(nil, "ARTWORK") end
function Group:Line(x1, y1, x2, y2, width, color, alpha, z)
  if not self.frame.CreateLine then -- dots on a client without lines
    for i = 0, 10 do self:Rect(x1 + (x2 - x1) * i / 10 - 1, y1 + (y2 - y1) * i / 10 - 1, 3, 3, color, alpha, z) end
    return
  end
  local l = take(self, "line", z, newLine)
  l:SetColorTexture(color[1], color[2], color[3], alpha or 1)
  l:SetThickness(width)
  l:SetStartPoint("TOPLEFT", self.frame, x1, -y1)
  l:SetEndPoint("TOPLEFT", self.frame, x2, -y2)
end

-- text in size px, its centre (or its LEFT or RIGHT edge) at x, y.
local function newText(frame)
  local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs.anchor = "CENTER"
  return fs
end
function Group:Text(text, x, y, size, color, alpha, z, anchor)
  local fs = take(self, "text", z or 27, newText)
  if fs.size ~= size then
    fs.size = size
    fs:SetFont(FONT, size, "OUTLINE")
  end
  anchor = anchor or "CENTER"
  if fs.anchor ~= anchor then
    fs.anchor = anchor
    fs:ClearAllPoints()
  end
  fs:SetText(text)
  fs:SetTextColor(color[1], color[2], color[3], alpha or 1)
  fs:SetPoint(anchor, self.frame, "TOPLEFT", x, -y)
end

-- The canvas ------------------------------------------------------------------------------

local methods = {}

-- A drawing area of w x h px in parent: .back (drawn when it changes),
-- .main (drawn every frame) and the effects above them.
function Canvas.New(parent, w, h)
  local c = CreateFrame("Frame", nil, parent)
  c:SetSize(w, h)
  if c.SetClipsChildren then c:SetClipsChildren(true) end
  for name, fn in pairs(methods) do c[name] = fn end
  c.w, c.h = w, h
  c.stage = CreateFrame("Frame", nil, c)
  c.stage:SetSize(w, h)
  c.stage:SetPoint("TOPLEFT")
  local level = c:GetFrameLevel() or 1
  for i, name in ipairs({ "back", "main", "effects" }) do
    local frame = CreateFrame("Frame", nil, c.stage)
    frame:SetAllPoints()
    frame:SetFrameLevel(level + i)
    c[name] = setmetatable({ frame = frame, pools = {} }, Group)
  end
  c.labels, c.sparks, c.shaking = {}, {}, 0
  return c
end

function methods.Resize(self, w, h)
  self.w, self.h = w, h
  self:SetSize(w, h)
  self.stage:SetSize(w, h)
end

-- The mouse in the canvas's px.
function methods.Mouse(self)
  local x, y = GetCursorPosition()
  local scale = self:GetEffectiveScale() or 1
  return x / scale - (self:GetLeft() or 0), (self:GetTop() or 0) - y / scale
end

-- size: of its letters, 24 px unless said.
function methods.Float(self, text, x, y, color, size)
  table.insert(self.labels, { text = text, x = math.max(80, math.min(self.w - 80, x)), y = math.max(24, math.min(self.h - 20, y)),
    color = color, size = size or 24, a = 1 })
end

function methods.Burst(self, x, y, count, color, speed)
  for _ = 1, math.min(math.floor(count), MAX_SPARKS - #self.sparks) do
    table.insert(self.sparks, { x = x, y = y, vx = (math.random() - 0.5) * speed * 60, vy = (math.random() - 0.5) * speed * 60, a = 1, color = color })
  end
end

function methods.Shake(self, strength) self.shaking = math.max(self.shaking, math.min(12, strength)) end

function methods.StopEffects(self)
  self.labels, self.sparks, self.shaking = {}, {}, 0
  self.effects:Clear()
  self.stage:SetPoint("TOPLEFT", 0, 0)
end

local function fade(list, dt, perSecond)
  for i = #list, 1, -1 do
    list[i].a = list[i].a - dt * perSecond
    if list[i].a <= 0 then table.remove(list, i) end
  end
end

function methods.UpdateEffects(self, dt)
  if self.shaking > 0 then
    self.shaking = self.shaking * 0.0001 ^ dt
    if self.shaking < 0.3 then self.shaking = 0 end
    self.stage:SetPoint("TOPLEFT", (math.random() - 0.5) * self.shaking, (math.random() - 0.5) * self.shaking)
  end
  fade(self.labels, dt, 0.72)
  fade(self.sparks, dt, 1.8)
  local g = self.effects
  g:Begin()
  for _, s in ipairs(self.sparks) do
    s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
    g:Rect(s.x - 2, s.y - 2, 4, 4, s.color, s.a, 20)
  end
  for _, l in ipairs(self.labels) do
    l.y = l.y - 30 * dt
    g:Text(l.text, l.x, l.y, l.size, l.color, math.min(1, l.a * 1.6))
  end
  g:Finish()
end
