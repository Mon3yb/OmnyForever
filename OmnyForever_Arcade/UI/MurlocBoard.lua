-- Arcade: where everything lies on the table of Crazy Murlocs, and what it stands on: a tavern by the harbour, a wooden table, a runner in
-- the colour that counts, chairs at the sides, the arrow that says which way play runs. Pictures: docs/murloc/table.js.
--   local g = Board.Measure(w, h, others, me)   for a table of w x h, so many others around it, me: whether I have a hand. g.seats[k]: the seat k
--                                               places after me, clockwise; who only watches sees everybody, from the first place on
--   Board.Fan(g, seat, n)                       how n cards' backs lie at a seat: x of the first, step, x of their number
--   local b = Board.New(frame)                  paints on frame
--   b:Resize(g), b:School(s), b:Way(dir)
--   Board.Piece(texture, name)                  one of the pieces by its name; returns its left, right, top, bottom
local _, ns = ...

local Style, Card = ns.Style, ns.MurlocCard
local floor, max, min = math.floor, math.max, math.min

local Board = {}
Board.__index = Board
ns.MurlocBoard = Board

local CW, CH = Card.W, Card.H
local WHITE = { 1, 1, 1 }

local function clamp(v, low, high) return max(low, min(high, v)) end
local function round(n) return floor(n + 0.5) end

-- Measures ------------------------------------------------------------------------------------------

function Board.Measure(w, h, others, me)
  local a, b = clamp((w - 620) / 260, 0, 1.35), clamp((h - 450) / 160, 0, 1.35) -- 0 at the smallest window, 1 at the usual one
  local z = min(a, b)
  local function px(low, high) return round(low + (high - low) * z) end
  local g = { w = w, h = h, z = z, me = me, others = others, small = z < 0.55, seats = {} }
  -- The others: along the far end from the left to the right, and one or two at either side.
  local sides = others < 3 and 0 or others < 7 and 1 or 2
  local far = others - 2 * sides
  g.sides, g.far = sides, far
  g.line, g.chip = px(15, 18), px(15, 18) -- the name and the last move of a player
  local head = px(35, 49) + (far <= 3 and px(3, 5) or 0)
  local rim = g.line + head
  local mh = px(17, 26) + (others <= 2 and px(2, 4) or 0)
  local farH = rim + mh + g.chip + px(9, 10)
  g.hs = (120 + 36 * b) / CH
  g.handY = me and round(h - g.hs * CH - (10 + 4 * b)) or h - 12
  g.statusY = g.handY - px(41, 49)
  g.rim, g.front, g.farH = rim, g.statusY - px(12, 14), farH
  g.shoulder, g.toe = px(65, 94), px(40, 56) -- so far the table stands from the window's side, at its far and its near end
  g.dx = px(7, 11)
  local function edge(y) return g.shoulder + (g.toe - g.shoulder) * (y - rim) / (g.front - rim) end
  g.edge = edge
  local pitch = min((w - 2 * g.shoulder) / far, px(176, 243))
  for j = 0, far - 1 do
    local sw = round(pitch - 4)
    g.seats[sides + j + 1] = { x = round(w / 2 + pitch * (j - (far - 1) / 2) - sw / 2), y = 0, w = sw, h = farH, pos = 0, start = 0, room = sw, mh = mh, head = head, my = rim + 5 }
  end
  local flank, rail = px(137, 193), px(56, 80)
  local top = ((sides == 2 or far > 3) and farH or rim) + 1
  local cell = (g.front - top - 4) / max(1, sides)
  for j = 0, sides - 1 do
    local mid = round(g.front - 4 - (j + 0.5) * cell)
    local sh = min(px(j > 0 and 19 or 21, j > 0 and 29 or 33), floor(cell) - g.line - g.chip - 14)
    local height = round(min(cell - 2, sh + g.chip + g.line + px(24, 38)))
    local face = round(edge(mid) + 2)
    for _, pos in ipairs({ -1, 1 }) do
      g.seats[pos < 0 and j + 1 or others - j] = { x = pos < 0 and 2 or w - flank - 2, y = round(mid - height / 2), w = flank, h = height, pos = pos, face = face,
        start = pos < 0 and rail + 2 or 0, room = flank - rail - 2, mh = sh, my = floor((height - g.line - g.chip - sh - 6) / 2) + g.line + 2,
        head = min(height - 22, face - 4, px(48, 68)) }
    end
  end
  -- In the middle: what is to be taken, the stock, the pile, below them their plates.
  local limit, gap, bill = sides > 0 and flank + 4 or px(54, 85), px(16, 22), px(67, 94)
  g.plate = px(30, 36)
  local upper, base = farH + px(33, 37), g.front - px(8, 11)
  g.pw = floor(min((w - 2 * limit - 2 * bill - gap * 2) / 2, (base - upper - g.plate - 6) * CW / CH, px(100, 148)))
  g.ps = g.pw / CW
  g.ph = round(CH * g.ps)
  local full = g.ph + g.plate + 6
  g.midX = round(w / 2)
  g.stockX = round((w - gap) / 2) - g.pw
  g.pileX = g.stockX + g.pw + gap
  g.pileY = round((upper + base - full) / 2)
  g.billX, g.billW = g.stockX - gap - bill - px(2, 4), bill
  g.bs = min(px(54, 80) / CH, (bill - 12) / CW, g.ph / CH * 0.48)
  g.billY = g.pileY + min(px(41, 64), round(g.ph * 0.41))
  g.mat = { x = g.stockX - px(25, 33), y = g.pileY - px(31, 35) }
  g.mat.w, g.mat.h = w - 2 * g.mat.x, g.pileY + full + px(6, 9) - g.mat.y
  g.stop = { x = g.pileX - 3, y = g.pileY + g.ph + 6, w = max(g.pw + 6, px(95, 124)), h = g.plate }
  g.tag = { x = g.pileX + g.pw + px(28, 37), y = g.pileY + round((g.ph - px(44, 58)) / 2), h = px(44, 58) }
  g.tag.w = min(px(60, 76), w - (sides > 0 and flank + 2 or 0) - g.tag.x)
  local bubble = px(142, 187)
  g.mrgl = { x = round(w / 2 - CW * g.hs - bubble - px(17, 24)), y = g.handY + px(17, 22), w = bubble, h = px(67, 88) }
  g.must = { x = round(w / 2 - px(100, 122)), y = g.pileY - 5, w = px(200, 244), h = full + 5 }
  local cw = min(524, max(374, w - 2 * limit))
  g.chooser = { x = round((w - cw) / 2), y = g.pileY - 30, w = cw, h = full + 35 }
  -- Above my hand: my own pennant, what I did last, what is to be done, my points.
  local ownW, ownH = px(96, 138), px(31, 40)
  g.own = { x = 6, y = g.statusY - floor((ownH - 16) / 2), w = ownW, h = ownH }
  g.mine = { x = w - ownW - 6, y = g.own.y, w = ownW, h = ownH }
  g.sayX = me and ownW + px(70, 96) or 12
  g.sayW = w - g.sayX - (me and px(60, 92) or 12)
  g.button = { x = 5, y = 5, w = px(57, 81), h = px(22, 26) }
  g.drawer = { x = 4, y = rim + 3, w = min(g.stockX - 18, px(184, 230)), h = g.front - rim - 4 }
  g.wind = { w = px(59, 83), h = px(46, 65) }
  return g
end

function Board.Fan(g, seat, n)
  local back, count = CW * seat.mh / CH, n > 9 and 24 or 13
  if g.small then count = n > 9 and 19 or 10 end
  local step = n > 1 and min(g.others <= 2 and round(12 + 6 * min(1, g.z)) or g.dx, (seat.room - back - count - 11) / (n - 1)) or 0
  local fan = n > 0 and back + (n - 1) * step or 0
  local x = round(seat.start + (seat.room - fan - count - 5) / 2)
  return x, step, round(x + fan + 5)
end

-- The pieces -------------------------------------------------------------------------------------------

local TABLE, THINGS = "Interface\\AddOns\\OmnyForever_Arcade\\Media\\MurlocTable", "Interface\\AddOns\\OmnyForever_Arcade\\Media\\MurlocThings"
local SIZE = 512
-- As in docs/murloc/table.js: file, x, y, w, h, how it is stretched.
local PIECE = {
  wind = { TABLE, 1, 309, 128, 100, "LINEAR" },
  tip = { TABLE, 133, 309, 64, 64, "LINEAR" }, rim = { TABLE, 201, 309, 64, 64, "LINEAR" },
  down = { TABLE, 269, 309, 64, 64, "LINEAR" }, downRim = { TABLE, 337, 309, 64, 64, "LINEAR" },
  stein = { TABLE, 1, 413, 28, 24, "NEAREST" }, shells = { TABLE, 33, 413, 26, 13, "NEAREST" },
  chair = { TABLE, 63, 413, 38, 40, "NEAREST" }, tenon = { TABLE, 105, 413, 69, 22, "NEAREST" },
}
-- The tavern: how it is painted, in its own pixels: the table's far and near end, its corners' distance from the side, how wide the ends are
-- that keep their shape while the middle is stretched.
local ROOM = {
  usual = { file = TABLE, w = 440, h = 305, rim = 34, front = 189, shoulder = 47, ends = 90 },
  small = { file = THINGS, w = 310, h = 225, rim = 25, front = 134, shoulder = 33, ends = 64 },
}
local MAT = { x = 1, y = 229, w = 100, h = 152, next = 102, scale = 2 }

local function piece(tex, x, y, w, h) tex:SetTexCoord(x / SIZE, (x + w) / SIZE, y / SIZE, (y + h) / SIZE) end

function Board.Piece(tex, name)
  local p = PIECE[name]
  tex:SetTexture(p[1], "CLAMP", "CLAMP", p[6])
  piece(tex, p[2], p[3], p[4], p[5])
  return p[2] / SIZE, (p[2] + p[4]) / SIZE, p[3] / SIZE, (p[3] + p[5]) / SIZE
end

function Board.New(frame)
  local self = setmetatable({ frame = frame, room = {}, mat = {}, things = {} }, Board)
  for i = 1, 9 do self.room[i] = frame:CreateTexture(nil, "BACKGROUND") end
  self.shade = Style.Rect(frame, WHITE, "BACKGROUND") -- behind the names
  self.shade:SetDrawLayer("BACKGROUND", 1)
  self.shade:SetVertexColor(0.204, 0.090, 0.133, 0.18)
  for i = 1, 4 do self.mat[i] = frame:CreateTexture(nil, "BORDER") end
  self.own, self.points = self:_thing("tenon"), self:_thing("tenon")
  self.wind = frame:CreateTexture(nil, "ARTWORK")
  self.windAt = { Board.Piece(self.wind, "wind") }
  self.chairs = {}
  for i = 1, 4 do self.chairs[i] = self:_thing("chair") end
  self.steins, self.shells = { self:_thing("stein"), self:_thing("stein") }, { self:_thing("shells"), self:_thing("shells") }
  return self
end

function Board:_thing(name)
  local tex = self.frame:CreateTexture(nil, "BORDER")
  Board.Piece(tex, name)
  return tex
end

function Board:_put(tex, x, y, w, h)
  tex:Show()
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
  tex:SetSize(w, h)
end

function Board:Resize(g)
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
  self:_put(self.shade, 0, 0, g.w, g.rim - 2)
  self.shade:SetShown(g.sides > 0 and g.far >= 4)
  -- The runner: its corners as they are, between them as many of its diamonds as there is room for.
  local m = g.mat
  self.matW = min(MAT.w, m.w / 2 / MAT.scale)
  self.matH = clamp(18 + 8 * round((m.h / MAT.scale - 18) / 8), 34, MAT.h)
  local upper = 6 + 8 * floor((self.matH / 2 - 6) / 8 + 0.5)
  self.cut = { upper, self.matH - upper }
  local scale = m.h / self.matH
  for i, tex in ipairs(self.mat) do
    local top, left = i <= 2, i % 2 == 1
    self:_put(tex, left and m.x or m.x + m.w / 2, top and m.y or m.y + upper * scale, m.w / 2, self.cut[top and 1 or 2] * scale)
  end
  self:School(self.school or 1)
  local unit = 2 * g.shoulder / 94
  for i, tex in ipairs(self.chairs) do
    local seat = g.sides > 0 and g.seats[i <= g.sides and i or i > 2 and i - 2 <= g.sides and g.others - (i - 3) or 0]
    tex:SetShown(seat ~= nil and seat ~= false)
    if seat then
      local mid = seat.y + seat.h / 2
      local w, h = g.edge(mid) - 2, seat.head * 1.12 + 4
      self:_put(tex, seat.pos < 0 and 0 or g.w - w, mid - h / 2, w, h)
    end
  end
  local function stand(tex, x, y, w, h)
    if x then self:_put(tex, round(x - w * unit / 2), round(y), w * unit, h * unit) else tex:Hide() end
  end
  local s, c, deep = self.steins, self.shells, g.front - g.rim
  if g.sides == 0 then
    stand(s[1], g.w * 0.215, g.rim + deep * 0.36, 28, 24); stand(s[2], g.w * 0.79, g.front - 62 * unit / 2, 28, 24)
    stand(c[1], g.w * 0.195, g.front - 46 * unit / 2, 26, 13); stand(c[2], g.w * 0.82, g.rim + 34 * unit / 2, 26, 13)
  else
    local few = g.far <= 2
    stand(s[1], few and g.w * 0.22, g.rim + 8, 28, 24); stand(s[2])
    stand(c[1], few and g.w * 0.78 or g.w - g.shoulder - 60 * unit, few and g.rim + 20 or g.farH + 4, 26, 13); stand(c[2])
    c[1]:SetShown(few or not g.small)
  end
  self.own:SetShown(g.me)
  if g.me then self:_put(self.own, g.own.x, g.own.y, g.own.w, g.own.h) end
  self:_put(self.points, g.mine.x, g.mine.y, g.mine.w, g.mine.h)
  self:_put(self.wind, g.w - g.wind.w - 4, 1, g.wind.w, g.wind.h)
end

function Board:School(s)
  self.school = s
  if not self.cut then return end
  local x = MAT.x + (s - 1) * MAT.next
  for i, tex in ipairs(self.mat) do
    local top, left = i <= 2, i % 2 == 1
    local y = top and MAT.y or MAT.y + MAT.h - self.cut[2]
    tex:SetTexture(THINGS, "CLAMP", "CLAMP", "NEAREST")
    piece(tex, x, y, self.matW, self.cut[top and 1 or 2])
    if not left then
      local h = self.cut[top and 1 or 2]
      tex:SetTexCoord((x + self.matW) / SIZE, x / SIZE, y / SIZE, (y + h) / SIZE)
    end
  end
end

function Board:Way(dir)
  local at = self.windAt
  self.wind:SetTexCoord(dir < 0 and at[2] or at[1], dir < 0 and at[1] or at[2], at[3], at[4])
end
