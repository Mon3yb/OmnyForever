-- Arcade: where everything lies on the table of Crazy Murlocs, and what it stands on: a tavern by the harbour at night, a wooden table, a carpet in
-- the colour that counts, on it the ring that says which way play runs, a board above my hand; and the lamp's light, which falls on whoever is on.
-- Pictures: docs/murloc/table.js.
--   local g = Board.Measure(w, h, others, me)   for a table of w x h, so many others around it, me: whether I have a hand. g.seats[k]: the seat k
--                                               places after me, clockwise; who only watches sees everybody, from the first place on
--   Board.Fan(g, seat, n)                       how n cards' backs lie at a seat: x of the first, step
--   local b = Board.New(frame)                  paints on frame
--   b:Resize(g), b:School(s), b:Way(dir)
--   b:Light(at)                                 where it falls: "me" (stock, pile and hand), the number of a seat, nil: everywhere. It swings there
--   b:Hand(color)                               the line above my hand and its warmth, nil: none
--   Board.Piece(texture, name)                  one of the pieces by its name; returns its left, right, top, bottom
local _, ns = ...

local Style, Card = ns.Style, ns.MurlocCard
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local Board = {}
Board.__index = Board
ns.MurlocBoard = Board

local CW, CH = Card.W, Card.H
local WHITE = { 1, 1, 1 }
Board.MUG_W, Board.MUG_H = 20, 22 -- the picture of the mug, in its own pixels
Board.LIGHTS = 6 -- so many pictures of the light

local function clamp(v, low, high) return max(low, min(high, v)) end
local function round(n) return floor(n + 0.5) end

-- Measures ------------------------------------------------------------------------------------------

function Board.Measure(w, h, others, me)
  local a, b = clamp((w - 620) / 260, 0, 1.35), clamp((h - 450) / 160, 0, 1.35) -- 0 at the smallest window, 1 at the usual one
  local z = min(a, b)
  local function lerp(low, high) return low + (high - low) * z end
  local function px(low, high) return round(lerp(low, high)) end
  local g = { w = w, h = h, z = z, me = me, others = others, small = z < 0.55, seats = {}, lerp = lerp }
  -- The others: along the far end from the left to the right, and one or two at either side.
  local sides = others < 3 and 0 or others < 7 and 1 or 2
  local far = others - 2 * sides
  g.sides, g.far = sides, far
  g.line, g.chip = px(15, 18), px(15, 18) -- the name and the last move of a player
  local head = px(33, 47) + (far <= 3 and px(3, 5) or 0)
  local rim = g.line + head
  local mh = px(20, 30) + (others <= 2 and px(2, 4) or 0)
  local farH = rim + mh + g.chip + px(9, 11)
  g.hs = (120 + 36 * b) / CH
  g.handY = me and round(h - g.hs * CH - (9 + 4 * b)) or h - 12
  g.statusY = g.handY - px(37, 45)
  g.rim, g.front, g.farH = rim, g.statusY - px(13, 16), farH
  g.shoulder, g.toe = px(65, 94), px(40, 56) -- so far the table stands from the window's side, at its far and its near end
  g.dx = px(8, 12) + (others <= 2 and 6 or 0)
  local function edge(y) return g.shoulder + (g.toe - g.shoulder) * (y - rim) / (g.front - rim) end
  g.edge = edge
  -- A seat: head, big: the murloc's size, and when its turn is; hx: its middle; count: where the number of cards stands; fan, side: where the
  -- backs begin and whether they lie around that (0), to its right (-1) or to its left (1).
  g.digits = px(24, 31)
  local nw = px(28, 37)
  local big = rim - px(7, 9) + 7
  local pitch = min((w - 2 * g.shoulder) / far, px(176, 243))
  for j = 0, far - 1 do
    local sw = round(pitch - 4)
    g.seats[sides + j + 1] = { x = round(w / 2 + pitch * (j - (far - 1) / 2) - sw / 2), y = 0, w = sw, h = farH, pos = 0, start = 0, room = sw, mh = mh, head = head, big = big,
      hx = sw / 2, my = rim + 6, fan = sw / 2, side = 0, fanRoom = sw - 8, count = { x = round(sw / 2 + big / 2 + 1), y = rim - px(30, 38), w = nw, h = px(28, 36) } }
  end
  local flank, rail = px(137, 193), px(56, 80)
  local room = flank - rail - 2
  local top = ((sides == 2 or far > 3) and farH or rim) + 1
  local cell = (g.front - top - 4) / max(1, sides)
  for j = 0, sides - 1 do
    local mid = round(g.front - 4 - (j + 0.5) * cell)
    local sh = min(px(21, 34), floor(cell) - g.line - g.chip - 12)
    local height = round(min(cell - 2, sh + g.chip + g.line + px(24, 38)))
    local face = round(edge(mid) + 2)
    for _, pos in ipairs({ -1, 1 }) do
      local start = pos < 0 and flank - room or 0
      local my, grown = floor((height - g.line - g.chip - sh - 6) / 2) + g.line + 2, min(height - 6, rail + 4, px(58, 84))
      g.seats[pos < 0 and j + 1 or others - j] = { x = pos < 0 and 2 or w - flank - 2, y = round(mid - height / 2), w = flank, h = height, pos = pos, face = face,
        start = start, room = room, mh = sh, my = my, head = min(height - 20, face - 4, px(48, 66)), big = grown,
        fan = pos < 0 and start + nw + 4 or room - nw - 4, side = pos, fanRoom = room - nw - 6, count = { x = pos < 0 and start or start + room - nw, y = my, w = nw, h = sh } }
    end
  end
  -- In the middle: what is to be taken, the stock, the pile, below them their plates.
  local limit, gap, bill = sides > 0 and flank + px(3, 5) or px(48, 78), px(16, 22), px(67, 94)
  g.plate = px(30, 36)
  local upper, base = farH + px(37, 42), g.front - px(7, 10)
  g.pw = floor(min((w - 2 * limit - 2 * (bill + px(6, 9)) - gap) / 2, (base - upper - g.plate - 6) * CW / CH, px(100, 148)))
  g.ps = g.pw / CW
  g.ph = round(CH * g.ps)
  local full = g.ph + g.plate + 6
  g.midX = round(w / 2)
  g.stockX = round((w - gap) / 2) - g.pw
  g.pileX = g.stockX + g.pw + gap
  g.pileY = round((upper + base - full) / 2) + 2
  g.billX, g.billW = g.stockX - bill - px(5, 8), bill
  g.bs = min(px(50, 74) / CH, (bill - 12) / CW)
  g.billY = g.pileY + min(px(38, 58), round(g.ph * 0.41))
  g.stop = { x = g.pileX - 3, y = g.pileY + g.ph + 6, w = max(g.pw + 6, px(95, 124)), h = g.plate }
  -- The carpet fills what the seats leave free, wider at the near end as the table is; in pixels of 2.
  local cx = round(sides > 0 and limit + 2 or g.shoulder + px(12, 20))
  g.carpet = { x = cx, y = farH + 2, w = 2 * floor((w - 2 * cx) / 2), h = 2 * floor((g.front - px(6, 8) - farH - 2) / 2), lean = px(9, 15) }
  g.label = { w = 2 * round(min(g.pw * 0.84, 92) / 2), h = g.small and 14 or 18, y = g.carpet.y + 2 * floor((g.pileY - px(24, 25) - g.carpet.y) / 2) } -- "109 left", woven in
  local half = (2 * g.pw + gap) / 2
  local out = min(px(42, 64), g.carpet.w / 2 - half - px(16, 24))
  g.ring = { x = g.midX, y = g.pileY + round(g.ph / 2) + 2, rx = half + out - px(10, 14), ry = min(g.ph / 2 + px(0, 2), g.carpet.h / 2 - px(10, 14)), tip = lerp(17, 25) }
  local bubble = px(136, 181)
  g.mrgl = { x = round(w / 2 - CW * g.hs - bubble - px(17, 24)), y = g.handY + px(17, 22), w = bubble, h = px(67, 88) }
  local cw = min(524, max(374, w - 2 * limit))
  g.chooser = { x = round((w - cw) / 2), y = g.pileY - 30, w = cw, h = full + 35 }
  -- The board above my hand: on it whose turn it is.
  g.bar = { y = g.front + 3, h = g.handY - 15 - (g.front + 3) }
  g.own = min(g.bar.h, px(33, 44)) -- my murloc
  g.sayX = me and px(96, 138) or 12
  g.sayW = w - 2 * g.sayX
  g.mine = { x = w - px(93, 129), w = px(80, 107) } -- my points
  g.button = { x = 5, y = 5, w = px(57, 81), h = px(22, 26) }
  g.drawer = { x = 4, y = rim + 3, w = min(g.stockX - 18, px(184, 230)), h = g.front - rim - 4 }
  return g
end

function Board.Fan(g, seat, n)
  local back = CW * seat.mh / CH
  local step = n > 1 and min(g.dx, (seat.fanRoom - back) / (n - 1)) or 0
  local wide = back + max(0, n - 1) * step
  return round(seat.side == 0 and seat.fan - wide / 2 or seat.side < 0 and seat.fan or seat.fan - wide), step
end

-- The pieces -------------------------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\OmnyForever_Arcade\\Media\\"
local TABLE, THINGS = MEDIA .. "MurlocTable", MEDIA .. "MurlocThings"
local SIZE = 512
-- As in docs/murloc/table.js: file, x, y, w, h, how it is stretched.
local PIECE = {
  tip = { TABLE, 1, 309, 64, 64, "LINEAR" }, chair = { TABLE, 69, 309, 38, 40, "NEAREST" },
  mug = { TABLE, 111, 309, 20, 22, "NEAREST" }, foam = { TABLE, 135, 309, 12, 4, "NEAREST" }, star = { TABLE, 151, 309, 11, 11, "NEAREST" },
  ring = { THINGS, 1, 413, 92, 46, "NEAREST" }, ringEdge = { THINGS, 97, 413, 92, 46, "NEAREST" },
  ringSmall = { THINGS, 193, 413, 64, 32, "NEAREST" }, ringSmallEdge = { THINGS, 261, 413, 64, 32, "NEAREST" },
  arrow = { THINGS, 329, 413, 28, 21, "NEAREST" }, arrowSmall = { THINGS, 361, 413, 20, 15, "NEAREST" },
}
-- The tavern: how it is painted, in its own pixels: the table's far and near end, its corners' distance from the side, how wide the ends are
-- that keep their shape while the middle is stretched.
local ROOM = {
  usual = { file = TABLE, w = 440, h = 305, rim = 34, front = 189, shoulder = 47, ends = 90 },
  small = { file = THINGS, w = 310, h = 225, rim = 25, front = 134, shoulder = 33, ends = 64 },
}
local NIGHT = 0.8 -- the room is a little darker than it is painted
local GRAIN = { x = 1, y = 377, w = 508, h = 32 }
local SIGNS = { x = 1, y = 229, h = 11, next = 13, all = 17, apart = 28, before = 8 } -- how many in a row, how far apart, free before the first
local DOTS = { x = 1, y = 282, w = 508, h = 128 }
local RING = { usual = { rx = 88, ry = 42, tip = 12.5 }, small = { rx = 60, ry = 28.5, tip = 8.5 } } -- how large it is painted

local function piece(tex, x, y, w, h) tex:SetTexCoord(x / SIZE, (x + w) / SIZE, y / SIZE, (y + h) / SIZE) end

function Board.Piece(tex, name)
  local p = PIECE[name]
  tex:SetTexture(p[1], "CLAMP", "CLAMP", p[6])
  piece(tex, p[2], p[3], p[4], p[5])
  return p[2] / SIZE, (p[2] + p[4]) / SIZE, p[3] / SIZE, (p[3] + p[5]) / SIZE
end

-- The dyes of a school's carpet.
local INK = { 0.102, 0.051, 0.086 }
local DEEP = { 0.071, 0.031, 0.102 }
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local DYE = {}
for s, c in ipairs({
  { near = { 0.549, 0.165, 0.141 }, flat = { 0.910, 0.412, 0.227 }, sign = { 1, 0.761, 0.302 } },
  { near = { 0.122, 0.373, 0.612 }, flat = { 0.310, 0.659, 0.902 }, sign = { 0.875, 0.961, 1 } },
  { near = { 0.184, 0.431, 0.173 }, flat = { 0.490, 0.722, 0.235 }, sign = { 0.851, 0.961, 0.541 } },
  { near = { 0.365, 0.169, 0.576 }, flat = { 0.706, 0.416, 0.878 }, sign = { 1, 0.839, 1 } },
}) do
  local field = mix(c.near, c.flat, 0.2)
  local gold = mix(c.sign, { 0.831, 0.612, 0.278 }, 0.5)
  DYE[s] = { ink = INK, field = field, dots = { DEEP[1], DEEP[2], DEEP[3], 0.22 }, sign = mix(field, c.flat, 0.3), rib = mix(c.sign, c.flat, 0.35), gold = gold,
    label = mix(mix(field, DEEP, 0.36), DEEP, 0.5), ring = mix(gold, { 1, 0.835, 0.369 }, 0.35) }
end
local LAYER = { ink = 0, field = 1, dots = 2, sign = 3, rib = 4, gold = 4, edge = 5, label = 6 } -- what lies over what on the carpet

function Board.New(frame)
  local self = setmetatable({ frame = frame, room = {}, bar = {}, cloth = {}, ring = {}, dir = 1 }, Board)
  for i = 1, 9 do
    self.room[i] = frame:CreateTexture(nil, "BACKGROUND")
    self.room[i]:SetVertexColor(NIGHT, NIGHT, NIGHT, 1)
  end
  self.chairs = {}
  for i = 1, 4 do
    self.chairs[i] = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    Board.Piece(self.chairs[i], "chair")
    self.chairs[i]:SetVertexColor(NIGHT, NIGHT, NIGHT, 1)
  end
  for i, c in ipairs({ { 0.220, 0.129, 0.165 }, { 0.239, 0.125, 0.137 }, { 0.086, 0.039, 0.071 }, { 0.173, 0.090, 0.110 }, { 0.365, 0.196, 0.188 }, { 0.173, 0.090, 0.110 } }) do
    self.bar[i] = Style.Rect(frame, c, "BACKGROUND")
    self.bar[i]:SetDrawLayer("BACKGROUND", i == 1 and 2 or i == 2 and 3 or 5)
  end
  self.grain = {}
  for i = 1, 2 do self.grain[i] = frame:CreateTexture(nil, "BACKGROUND", nil, 4) end
  -- All pictures of the light from the start, the ones not wanted see-through: the client loads a file only once it is asked for, and until then the
  -- table would be bright for a moment, in the middle of a swing.
  self.dark = {}
  for i = 1, Board.LIGHTS do
    local tex = frame:CreateTexture(nil, "ARTWORK", nil, -8)
    tex:SetAllPoints()
    tex:SetTexture(MEDIA .. "MurlocLight" .. i, "CLAMP", "CLAMP", "LINEAR")
    tex:SetVertexColor(1, 1, 1, 0)
    self.dark[i] = tex
  end
  for i = 1, 8 do self.ring[i] = frame:CreateTexture(nil, "ARTWORK", nil, i <= 4 and -6 or -5) end
  self.arrows = { frame:CreateTexture(nil, "ARTWORK", nil, -4), frame:CreateTexture(nil, "ARTWORK", nil, -4) }
  self.warm, self.band = Style.Rect(frame, WHITE, "ARTWORK"), Style.Rect(frame, WHITE, "ARTWORK")
  self.warm:SetDrawLayer("ARTWORK", -7)
  self.band:SetDrawLayer("ARTWORK", -3)
  self.swing = CreateFrame("Frame", nil, frame) -- runs only while the lamp swings
  self.swing:Hide()
  self.swing:SetScript("OnUpdate", function(_, dt) self:_swing(dt) end)
  return self
end

function Board:_put(tex, x, y, w, h)
  tex:Show()
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
  tex:SetSize(w, h)
end

function Board:Resize(g)
  self.g = g
  -- Nine parts, so the table's ends keep their slope in a wide window, and its edges lie where Measure has them.
  local art = ROOM[g.z < 0.5 and "small" or "usual"]
  local ends = round(art.ends * g.shoulder / art.shoulder)
  local low = g.me and art.h or min(art.h, art.front + (g.h - g.front) / 2)
  local tx, ty = { 0, art.ends, art.w - art.ends, art.w }, { 0, art.rim, art.front, low }
  local x, y = { 0, ends, g.w - ends, g.w }, { 0, g.rim, g.front, g.h }
  for j = 1, 3 do
    for i = 1, 3 do
      local tex = self.room[(j - 1) * 3 + i]
      tex:SetTexture(art.file, "CLAMP", "CLAMP", "NEAREST")
      piece(tex, 1 + tx[i], 1 + ty[j], tx[i + 1] - tx[i], ty[j + 1] - ty[j])
      self:_put(tex, x[i], y[j], x[i + 1] - x[i], y[j + 1] - y[j])
    end
  end
  for i, tex in ipairs(self.chairs) do
    local seat = g.sides > 0 and g.seats[i <= g.sides and i or i > 2 and i - 2 <= g.sides and g.others - (i - 3) or 0]
    tex:SetShown(seat ~= nil and seat ~= false)
    if seat then
      local mid = seat.y + seat.h / 2
      local w, h = g.edge(mid) - 2, seat.head * 1.12 + 4
      self:_put(tex, seat.pos < 0 and 0 or g.w - w, mid - h / 2, w, h)
    end
  end
  self:_board(g)
  self:_carpet(g)
  self:_ring(g)
  self:School(self.school or 1)
  self:Way(self.dir)
  self:_put(self.warm, 6, g.handY - 15, g.w - 12, g.h - g.handY + 15)
  self:_put(self.band, 6, g.handY - 15, g.w - 12, 3)
  self:Hand(self.tint)
  self.now = nil
  self:Light(self.at)
end

-- The plain board between the table and my hand, from edge to edge.
function Board:_board(g)
  local y, h = g.bar.y, g.bar.h
  for i, at in ipairs({ { 0, h + 14 }, { 0, h }, { 0, 4 }, { 4, 2 }, { 6, 2 }, { h - 2, 2 } }) do self:_put(self.bar[i], 0, y + at[1], g.w, at[2]) end
  local high = min(GRAIN.h, floor((h - 14) / 2))
  for i, tex in ipairs(self.grain) do
    local from = (i - 1) * GRAIN.w * 2
    local w = min(GRAIN.w * 2, g.w - from)
    tex:SetShown(w > 0)
    if w > 0 then
      tex:SetTexture(TABLE, "CLAMP", "CLAMP", "NEAREST")
      piece(tex, GRAIN.x, GRAIN.y, w / 2, high)
      self:_put(tex, from, y + 10, w, high * 2)
    end
  end
end

-- The carpet: its colours come later (School); every texture here knows which of the dyes it has.
function Board:_carpet(g)
  local c, n = g.carpet, 0
  local w, h = c.w / 2, c.h / 2 -- in its own pixels
  local function add(dye, x, y, tw, th, layer)
    n = n + 1
    local tex = self.cloth[n]
    if not tex then
      tex = self.frame:CreateTexture(nil, "BORDER")
      self.cloth[n] = tex
    end
    tex:SetDrawLayer("BORDER", LAYER[layer or dye])
    tex.dye = dye
    self:_put(tex, c.x + x * 2, c.y + y * 2, tw * 2, th * 2)
    return tex
  end
  local function plain(dye, x, y, tw, th, layer)
    local tex = add(dye, x, y, tw, th, layer)
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    tex:SetTexCoord(0, 1, 0, 1)
  end
  local function woven(dye, x, y, tw, th, fx, fy)
    local tex = add(dye, x, y, tw, th)
    tex:SetTexture(THINGS, "CLAMP", "CLAMP", "NEAREST")
    piece(tex, fx, fy, tw, th)
  end
  local function inset(y) return round(c.lean / 2 * (1 - y / h) + max(0, 3 - y, 3 - (h - 1 - y))) end
  -- Row by row, and what is the same in the next row becomes one piece.
  local open = {}
  local function row(y, dye, x, tw)
    local key = dye .. x .. ":" .. tw
    local at = open[key]
    if at and at.to == y - 1 then at.to = y return end
    if at then plain(dye, x, at.from, tw, at.to - at.from + 1) end
    open[key] = { dye = dye, x = x, w = tw, from = y, to = y }
  end
  for y = 0, h - 1 do
    local x = inset(y)
    row(y, "ink", x, w - 2 * x)
    if y > 0 and y < h - 1 then row(y, "field", x + 1, w - 2 * x - 2) end
    for dye, line in pairs({ rib = { 2, 2 }, gold = { 6, 1 } }) do -- so far from the edge, so thick
      local k, t = line[1], line[2]
      if y >= k and y < h - k then
        if y < k + t or y >= h - k - t then row(y, dye, x + k, w - 2 * (x + k)) else
          row(y, dye, x + k, t)
          row(y, dye, w - x - k - t, t)
        end
      end
    end
  end
  for _, at in pairs(open) do plain(at.dye, at.x, at.from, at.w, at.to - at.from + 1) end
  local left = ceil(c.lean / 2) + 1
  for y = 1, h - 2, DOTS.h do
    for x = left, w - left - 1, DOTS.w do
      woven("dots", x, y, min(DOTS.w, w - left - x), min(DOTS.h, h - 1 - y), DOTS.x, DOTS.y)
    end
  end
  -- The school's sign all over, only whole ones.
  self.signs = {}
  local y, odd = 11, 0
  while y + SIGNS.h < h - 8 do
    local free = inset(y) + 10
    local reach = ceil(w / SIGNS.apart / 2) + 1
    local first, last = -reach, reach
    while w / 2 + (first + odd / 2) * SIGNS.apart - 5 <= free do first = first + 1 end
    while w / 2 + (last + odd / 2) * SIGNS.apart + 6 >= w - free do last = last - 1 end
    for i = first, last, SIGNS.all do
      local many = min(SIGNS.all, last - i + 1)
      woven("sign", round(w / 2 + (i + odd / 2) * SIGNS.apart - 5) - SIGNS.before, y, many * SIGNS.apart, SIGNS.h, SIGNS.x, SIGNS.y)
      self.signs[#self.signs + 1] = { tex = self.cloth[n], w = many * SIGNS.apart }
    end
    y, odd = y + 19, 1 - odd
  end
  for _, x in ipairs({ g.stockX, g.pileX }) do -- the numbers of cards stand on labels of their own, never on the pattern
    local lw, lh = g.label.w / 2, g.label.h / 2
    local lx, ly = round((x + g.pw / 2 - c.x) / 2 - lw / 2), (g.label.y - c.y) / 2
    plain("gold", lx - 1, ly - 1, lw + 2, lh + 2, "edge")
    plain("label", lx, ly, lw, lh)
  end
  for i = n + 1, #self.cloth do
    self.cloth[i].dye = nil
    self.cloth[i]:Hide()
  end
end

function Board:_ring(g)
  local r = g.ring
  local name = g.z < 0.5 and "small" or "usual"
  local art, piece4 = RING[name], name == "small" and "ringSmall" or "ring"
  for i, tex in ipairs(self.ring) do
    local right, low = i % 2 == 0, (i - 1) % 4 >= 2
    local at = PIECE[piece4]
    local w, h = at[4] * r.rx / art.rx, at[5] * r.ry / art.ry
    local a, b, c, d = Board.Piece(tex, i <= 4 and piece4 .. "Edge" or piece4)
    if not right then a, b = b, a end
    if not low then c, d = d, c end
    tex:SetTexCoord(a, b, c, d)
    self:_put(tex, right and r.x or r.x - w, low and r.y or r.y - h, w, h)
    if i <= 4 then tex:SetVertexColor(INK[1], INK[2], INK[3], 1) end
  end
end

function Board:School(s)
  self.school = s
  if not self.signs then return end
  local dye = DYE[s]
  for _, tex in ipairs(self.cloth) do
    local c = tex.dye and dye[tex.dye]
    if c then tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
  end
  for _, sign in ipairs(self.signs) do piece(sign.tex, SIGNS.x, SIGNS.y + (s - 1) * SIGNS.next, sign.w, SIGNS.h) end
  for i = 5, 8 do self.ring[i]:SetVertexColor(dye.ring[1], dye.ring[2], dye.ring[3], 1) end
end

-- Clockwise: up on the left, down on the right.
function Board:Way(dir)
  self.dir = dir
  local g = self.g
  if not g then return end
  local r, small = g.ring, g.z < 0.5
  local name = small and "arrowSmall" or "arrow"
  local at, art = PIECE[name], RING[small and "small" or "usual"]
  local zoom = r.tip / art.tip
  local w, h, mid = at[4] * zoom, at[5] * zoom, (art.tip * 0.6 + 1) * zoom
  for i, tex in ipairs(self.arrows) do
    local down = (i == 2) == (dir > 0)
    local a, b, c, d = Board.Piece(tex, name)
    if not down then c, d = d, c end
    tex:SetTexCoord(a, b, c, d)
    self:_put(tex, r.x + (i == 1 and -r.rx or r.rx) - w / 2, r.y - (down and mid or h - mid), w, h)
  end
end

function Board:Hand(color)
  self.tint = color
  self.warm:SetShown(color ~= nil)
  self.band:SetShown(color ~= nil)
  if not color then return end
  self.warm:SetVertexColor(color[1], color[2], color[3], 0.15)
  self.band:SetVertexColor(color[1], color[2], color[3], 1)
end

-- The light -----------------------------------------------------------------------------------------------

-- One picture of darkness with the pool of light and the lamp's cone cut out; docs/murloc/table.js paints one for each distance of the lamp, in radii of
-- the pool, and the wide one that falls on me. It lies over the whole table, turned and bent so that its pool lies where it should; beyond the picture's
-- edges its darkness goes on.
local LIGHT = { 1.4, 2.4, 4, 6.5, 11 }
local MINE, MINE_FAR = Board.LIGHTS, 1.57
local LAMP_Y, SWING = -26, 0.32
local FAINT = 0.17 -- of the darkness is left where everybody is to be seen

-- Where the pool lies and how large it is.
local function aim(g, at)
  local mid = g.pileY + g.ph / 2
  if at == "me" then return { x = g.w / 2, y = g.handY + 14, rx = g.w * 0.47, ry = g.handY - g.pileY + 36, dark = 1 } end
  local s = at and g.seats[at]
  if not s then return { x = g.w / 2, y = mid, rx = g.w * 0.3, ry = g.h * 0.3, dark = FAINT } end
  if s.pos == 0 then return { x = s.x + s.w / 2, y = g.farH * 0.5, rx = min(s.w * 0.54, g.farH * 0.95), ry = g.farH * 0.56, dark = 1 } end
  return { x = s.x + s.w * (s.pos < 0 and 0.46 or 0.54), y = s.y + s.h / 2, rx = s.w * 0.56, ry = s.h * 0.56, dark = 1 }
end

function Board:_shine(p)
  local g = self.g
  local lampX, lampY = (g.w / 2 - p.x) / p.rx, (LAMP_Y - p.y) / p.ry -- from the pool, in its radii
  local far = math.sqrt(lampX * lampX + lampY * lampY)
  local n, reach = MINE, MINE_FAR
  if self.at ~= "me" then
    n = #LIGHT
    for i = #LIGHT, 1, -1 do if LIGHT[i] >= far * 0.95 then n = i end end
    reach = LIGHT[n]
  end
  if self.lit ~= n then
    if self.lit then self.dark[self.lit]:SetVertexColor(1, 1, 1, 0) end
    self.lit = n
  end
  local dx, dy = -lampX / far, -lampY / far
  local function coords(x, y)
    local u, v = (x - p.x) / p.rx, (y - p.y) / p.ry
    return 0.5 + (u * dy - v * dx) / 2.9, (reach + u * dx + v * dy) / (reach + 1.45)
  end
  local a, b = coords(0, 0)
  local c, d = coords(0, g.h)
  local e, f = coords(g.w, 0)
  local i, j = coords(g.w, g.h)
  self.dark[n]:SetTexCoord(a, b, c, d, e, f, i, j)
  self.dark[n]:SetVertexColor(1, 1, 1, p.dark)
end

function Board:Light(at)
  local g = self.g
  if self.now and self.at == at then return end
  self.at = at
  if not g then return end
  local to = aim(g, at)
  if not self.now or not self.frame:IsVisible() then
    self.now = to
    self.swing:Hide()
    return self:_shine(to)
  end
  self.from, self.to, self.t = self.now, to, 0
  self.swing:Show()
end

function Board:_swing(dt)
  self.t = min(1, self.t + dt / SWING)
  local e, p = self.t * self.t * (3 - 2 * self.t), {}
  for k, v in pairs(self.to) do p[k] = self.from[k] + (v - self.from[k]) * e end
  self.now = p
  self:_shine(p)
  if self.t >= 1 then self.swing:Hide() end
end
