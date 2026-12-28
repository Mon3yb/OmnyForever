-- Arcade: the posters of the view Solo: a heading and a row of large ones, a heading
-- and a row of small ones.
--   local shelf = Shelf.New(parent, { large = { head, posters }, small = { head, posters }, click(key), share (of the height for the large ones) })
--       a poster: { key, name, line (large ones), art, share (of the row's width, 1) }
--   shelf:Resize(w, h), shelf.posters[key]
local _, ns = ...

local Style = ns.Style
local floor = math.floor

local Shelf = {}
Shelf.__index = Shelf
ns.Shelf = Shelf

local HEAD_H, GAP, SMALL_GAP = 17, 10, 8
local CROWDED, CROWDED_GAP = 6, 6 -- more small posters than that stand a little closer
local LARGE = 0.58 -- of the height is the large row's

function Shelf.New(parent, def)
  local f = CreateFrame("Frame", nil, parent)
  local self = setmetatable({ frame = f, def = def, posters = {}, heads = {} }, Shelf)
  for n, row in ipairs({ def.large, def.small }) do
    self.heads[n] = Style.Heading(f, row.head)
    for _, p in ipairs(row.posters) do
      self.posters[p.key] = ns.Poster.New(f, p.key, p.name, n == 1 and p.line or nil, def.click, p.art)
    end
  end
  return self
end

function Shelf:Resize(w, h)
  self.frame:SetSize(w, h)
  local room = h - 2 * HEAD_H - GAP
  local large = floor(room * (self.def.share or LARGE))
  local y = 0
  for n, row in ipairs({ self.def.large, self.def.small }) do
    local gap, high = n == 1 and GAP or #row.posters > CROWDED and CROWDED_GAP or SMALL_GAP, n == 1 and large or room - large
    self.heads[n]:ClearAllPoints()
    self.heads[n]:SetPoint("TOPLEFT", 0, -y - 1)
    local shares = 0
    for _, p in ipairs(row.posters) do shares = shares + (p.share or 1) end
    local each, x = (w - gap * (#row.posters - 1)) / shares, 0
    for i, p in ipairs(row.posters) do
      local poster = self.posters[p.key]
      local wide = i == #row.posters and w - x or floor(each * (p.share or 1) + 0.5)
      poster:Resize(wide, high)
      poster:ClearAllPoints()
      poster:SetPoint("TOPLEFT", x, -y - HEAD_H)
      x = x + wide + gap
    end
    y = y + HEAD_H + high + GAP
  end
end
