-- Arcade: draws a murloc (Core/Murloc.lua): its parts, small pictures of UI/MurlocArt.lua, laid over each other.
--   local m = ns.MurlocPic.New(parent, size)   a square frame without a mouse; the caller places it, SetSize as usual
--   m:Set(look, face, dir, crop)   face: idle (nil), on (its turn), shout (Mrgl!), asleep (a dummy plays); dir -1: looks to the left;
--                                  crop: only the head, as large as the frame: for small ones
--   m:Shade(v)                     1: as it is, less: that much darker
-- One picture is 32 x 32: from there on its pixels stay sharp, a smaller one is smoothed.
local _, ns = ...

local Art, SLOTS = ns.MurlocArt, ns.Murloc.SLOTS
local floor = math.floor

local Pic = {}
ns.MurlocPic = Pic

local FILE = "Interface\\AddOns\\OmnyForever_Arcade\\Media\\Murlocs"
local FACE = { idle = 1, on = 2, shout = 3, asleep = 4 }
local S = 32
local HEAD_X, HEAD_S = 2, 28 -- the square of the head in the picture

-- What lies over what, from the back to the front: the key of every picture of a look.
local function keys(look)
  local out = {}
  local function part(how, slot) out[#out + 1] = how .. ":" .. slot .. ":" .. look[slot] end
  for _, slot in ipairs(SLOTS) do part("back", slot.id) end
  out[#out + 1] = "body:" .. look.color
  part("draw", "coat")
  out[#out + 1] = "head:" .. look.color
  part("draw", "hat")
  out[#out + 1] = (Art.EYES[look.eyes] or "plain") .. ":" .. look.color
  part("draw", "eyes")
  part("draw", "chin")
  for _, slot in ipairs(SLOTS) do part("front", slot.id) end
  out[#out + 1] = "bubble"
  return out
end

local function place(tex, n, dir, crop)
  local x, y = (n - 1) % Art.PER_ROW * Art.CELL + 1 + (crop and HEAD_X or 0), floor((n - 1) / Art.PER_ROW) * Art.CELL + 1
  local s = crop and HEAD_S or S
  local left, right = x / Art.WIDTH, (x + s) / Art.WIDTH
  if dir == -1 then left, right = right, left end
  tex:SetTexCoord(left, right, y / Art.HEIGHT, (y + s) / Art.HEIGHT)
end

local function redraw(m)
  local n, face = 0, FACE[m.face or "idle"] or 1
  local sharp = (m:GetWidth() or 0) >= (m.crop and HEAD_S or S)
  for _, key in ipairs(keys(m.look)) do
    local cell = Art.CELLS[key]
    if type(cell) == "table" then cell = cell[face] end
    if cell and cell > 0 then
      n = n + 1
      local tex = m.layers[n]
      if not tex then
        tex = m:CreateTexture(nil, "ARTWORK")
        tex:SetDrawLayer("ARTWORK", n - 9)
        tex:SetAllPoints()
        m.layers[n] = tex
      end
      tex:SetTexture(FILE, "CLAMP", "CLAMP", sharp and "NEAREST" or "LINEAR")
      place(tex, cell, m.dir, m.crop)
      tex:SetVertexColor(m.shade, m.shade, m.shade, 1)
      tex:Show()
    end
  end
  for i = n + 1, #m.layers do m.layers[i]:Hide() end
end

function Pic.New(parent, size)
  local m = CreateFrame("Frame", nil, parent)
  m.layers, m.shade = {}, 1
  m:SetSize(size, size)
  function m:Set(look, face, dir, crop)
    local text = table.concat({ ns.Murloc.Text(look), face or "idle", dir or 1, crop and "h" or "", floor(self:GetWidth() or 0) }, " ")
    if text == self.drawn then return end
    self.drawn, self.look, self.face, self.dir, self.crop = text, look, face, dir, crop
    redraw(self)
  end
  function m:Shade(v)
    if v == self.shade then return end
    self.shade = v
    if self.look then redraw(self) end
  end
  return m
end
