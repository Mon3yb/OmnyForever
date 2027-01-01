-- Arcade: a card of Crazy Murlocs, drawn like a poster: the sky of its colour, the skyline, a large
-- number or a sprite. Always 88 x 126 units; the table shows it larger or smaller with SetScale.
--   local f = Card.New(parent)     a Button
--   f:Dress(id, dim)               card id (MurlocCards.ALL), nil: its back; dim: cannot be played now (darker, never
--                                  see-through: cards overlap), or how bright it is, 0 to 1
--   f:New(on)                      a mark above it: just drawn
--   f:Glow(color)                  a frame around it, nil: none
local _, ns = ...

local Style, Art, Cards = ns.Style, ns.Art, ns.MurlocCards
local Gradient = ns.Poster.Gradient
local floor = math.floor

local Card = { W = 88, H = 126 }
ns.MurlocCard = Card

local W, H = Card.W, Card.H
local INK, WHITE = { 0.039, 0.027, 0.086 }, { 1, 1, 1 }
local BACK = { { 0.071, 0.247, 0.322 }, { 0.110, 0.416, 0.424 }, { 0.498, 0.863, 0.776 } } -- sky top and bottom, line
local WILD = { 0.106, 0.071, 0.188 } -- the skyline of a wild card
local DIM = 0.42
local LAND = 34 -- height of the skyline
-- What a card shows in the middle: { sprite, zoom, x and y of its centre }, ...
local PICTURE = {
  skip = { { "Card_sap", 3, 44, 66 } },
  back = { { "Card_fear", 3, 44, 66 } },
  two = { { "Card_murloc", 2, 34, 70 }, { "Card_murloc", 2, 58, 82 } },
  wild = { { "Card_sheep", 3, 44, 64 } },
  four = { { "Card_murloc", 2, 24, 52 }, { "Card_murloc", 2, 64, 52 }, { "Card_murloc", 2, 44, 80 } },
}
Card.PICTURE = PICTURE

local function box(f, layer, inset, t, sub)
  local lines = {}
  for i = 1, 4 do
    lines[i] = Style.Rect(f, WHITE, layer)
    lines[i]:SetDrawLayer(layer, sub or 0)
  end
  local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
  top:SetPoint("TOPLEFT", inset, -inset); top:SetPoint("TOPRIGHT", -inset, -inset); top:SetHeight(t)
  bottom:SetPoint("BOTTOMLEFT", inset, inset); bottom:SetPoint("BOTTOMRIGHT", -inset, inset); bottom:SetHeight(t)
  left:SetPoint("TOPLEFT", inset, -inset - t); left:SetPoint("BOTTOMLEFT", inset, inset + t); left:SetWidth(t)
  right:SetPoint("TOPRIGHT", -inset, -inset - t); right:SetPoint("BOTTOMRIGHT", -inset, inset + t); right:SetWidth(t)
  return function(shown, color, alpha)
    for _, l in ipairs(lines) do
      l:SetShown(shown)
      if shown then l:SetVertexColor(color[1], color[2], color[3], alpha or 1) end
    end
  end
end

local function words(f, size)
  local text = Style.Text(f, "GameFontNormal", WHITE)
  text:SetFont(ns.SolitaireTable.Font(), size, "OUTLINE")
  return text
end

local function sprite(tex, name, zoom, x, y, light)
  local art = Art.TEXTURE[name]
  Art.Set(tex, name)
  tex:SetVertexColor(light, light, light, 1)
  tex:SetSize(art.w * zoom, art.h * zoom)
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", floor(x - art.w * zoom / 2), floor(art.h * zoom / 2) - y)
end

local function shade(color, light) return { color[1] * light, color[2] * light, color[3] * light } end

-- A sky with its colours from the top to the bottom, darker by light.
local function paint(tex, colors, light) Gradient(tex, shade(colors[2], light), shade(colors[1], light)) end

local function dress(f, id, dim)
  if f.id == id and f.dim == dim and f.dressed then return end
  f.id, f.dim, f.dressed = id, dim, true
  local card, light = id and Cards.ALL[id], dim == true and DIM or dim or 1
  local wild = card and card.s == 0
  local school = card and Art.SCHOOL[card.s]
  f.sky:SetShown(not wild)
  if not wild then paint(f.sky, school or BACK, light) end
  for i, band in ipairs(f.bands) do
    band:SetShown(wild == true)
    if wild then paint(band, Art.SCHOOL[i], light) end
  end
  f.land:SetShown(card ~= nil)
  if card then
    local land = shade(wild and WILD or school[3], light)
    f.land:SetVertexColor(land[1], land[2], land[3], 1)
  end
  f.line(card ~= nil, WHITE, 0.55 * light)
  f.inner(card == nil, shade(BACK[3], light))
  -- The corner says enough when the next card lies over the rest.
  f.corner:SetText(card and (card.r and tostring(card.r) or card.k == "two" and "+2" or card.k == "four" and "+4") or "")
  f.sign:SetShown(school ~= nil)
  if school then sprite(f.sign, school[4], 2, 18, f.corner:GetText() == "" and 19 or 43, light) end
  f.number:SetText(card and card.r and tostring(card.r) or "")
  f.word:SetText(card and Cards.WORDS[card.k] or "")
  for _, text in ipairs({ f.corner, f.number, f.word }) do text:SetTextColor(light, light, light) end
  local picture = card and PICTURE[card.k]
  for i, tex in ipairs(f.pictures) do
    local p = picture and picture[i]
    tex:SetShown(p ~= nil or not card and i == 1)
    if p then sprite(tex, p[1], p[2], p[3], p[4], light) elseif not card and i == 1 then sprite(tex, "Card_murloc", 3, 44, 63, light) end
  end
end

function Card.New(parent)
  local f = CreateFrame("Button", nil, parent)
  f:SetSize(W, H)
  Style.Fill(f, INK)
  f.sky = Style.Rect(f, WHITE, "BORDER")
  f.sky:SetPoint("TOPLEFT", 1, -1)
  f.sky:SetPoint("BOTTOMRIGHT", -1, 1)
  f.bands = {}
  for i = 1, 4 do
    f.bands[i] = Style.Rect(f, WHITE, "BORDER")
    f.bands[i]:SetPoint("TOPLEFT", 1 + (i - 1) * (W - 2) / 4, -1)
    f.bands[i]:SetSize((W - 2) / 4, H - 2)
  end
  f.land = f:CreateTexture(nil, "ARTWORK", nil, 0)
  local art = Art.TEXTURE.Skyline
  Art.Set(f.land, "Skyline")
  f.land:SetTexCoord(art.left, art.left + (art.right - art.left) * (W - 2) / (art.w * LAND / art.h), art.top, art.bottom)
  f.land:SetPoint("BOTTOMLEFT", 1, 1)
  f.land:SetSize(W - 2, LAND)
  f.line, f.inner = box(f, "ARTWORK", 1, 2, 1), box(f, "ARTWORK", 5, 1, 1)
  f.sign = f:CreateTexture(nil, "ARTWORK", nil, 2)
  f.pictures = {}
  for i = 1, 3 do f.pictures[i] = f:CreateTexture(nil, "ARTWORK", nil, 2 + i) end
  f.corner, f.number, f.word = words(f, 21), words(f, 60), words(f, 11)
  f.corner:SetPoint("TOPLEFT", 7, -6)
  f.number:SetPoint("CENTER", 8, -4)
  f.word:SetPoint("BOTTOM", 0, 7)
  local glow = CreateFrame("Frame", nil, f) -- outside the card, so it needs no room in it
  glow:SetPoint("TOPLEFT", -3, 3)
  glow:SetPoint("BOTTOMRIGHT", 3, -3)
  local edge = box(glow, "OVERLAY", 0, 3)
  function f.Glow(_, color) edge(color ~= nil, color) end
  f:Glow(nil)
  local mark = Style.Rect(glow, WHITE, "OVERLAY")
  mark:SetSize(32, 6)
  mark:SetPoint("BOTTOM", glow, "TOP", 0, -7)
  mark:Hide()
  function f.New(_, on) mark:SetShown(on == true) end
  f.Dress = dress
  return f
end
