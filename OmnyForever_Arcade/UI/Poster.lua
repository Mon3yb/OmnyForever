-- Arcade: a poster, one game in the Module Tab's grid. A two-colour sky with a
-- few stars, the skyline in two shades, the game's pixel sprite and below it
-- the name with a short line. The chosen one has a thick accent edge and a check
-- mark; under the mouse the sprite rises a little.
local _, ns = ...

local Style, Art = ns.Style, ns.Art
local C = Style.COLOR

local Poster = {}
ns.Poster = Poster

local WIDE = 230 -- from this width on the name is written larger
local LABEL_H, WIDE_LABEL_H = 46, 58
local LIFT, LIFT_TIME = 4, 0.1 -- px the sprite rises, seconds it takes
local SPRITE_W, SPRITE_H = 25, 24 -- the largest sprite: all posters zoom alike
local FAR_UP = 5 -- pixels of the picture the far skyline stands higher
local STARS = { { 0.07, 0.10 }, { 0.19, 0.24 }, { 0.31, 0.07 }, { 0.62, 0.13 }, { 0.90, 0.33 }, { 0.10, 0.44 }, { 0.80, 0.52 } } -- shares of the picture
local BAND = { 0.098, 0.118, 0.153 }
local BAND_CHOSEN = { 0.161, 0.125, 0.224 }
local EDGE = { 0.204, 0.231, 0.282 }
local EDGE_HOVER = { 0.596, 0.639, 0.722 }
local DARK = { 0.090, 0.055, 0.157 }

-- A texture of two colours, from the bottom to the top. The client takes two colour
-- objects, older ones six numbers; one with neither shows the colour between.
function Poster.Gradient(tex, bottom, top)
  if tex.SetGradient then
    if CreateColor and pcall(tex.SetGradient, tex, "VERTICAL",
      CreateColor(bottom[1], bottom[2], bottom[3], 1), CreateColor(top[1], top[2], top[3], 1)) then return end
    if pcall(tex.SetGradient, tex, "VERTICAL", bottom[1], bottom[2], bottom[3], top[1], top[2], top[3]) then return end
  end
  tex:SetVertexColor((bottom[1] + top[1]) / 2, (bottom[2] + top[2]) / 2, (bottom[3] + top[3]) / 2, 1)
end

-- The skyline along the bottom of the picture, zoomed by a whole number and cut to its width.
local function placeSkyline(tex, width, zoom, up, mirrored)
  local art = Art.TEXTURE.Skyline
  local part = math.min(1, width / (art.w * zoom)) * (art.right - art.left)
  if mirrored then tex:SetTexCoord(art.right, art.right - part, art.top, art.bottom)
  else tex:SetTexCoord(art.left, art.left + part, art.top, art.bottom) end
  tex:ClearAllPoints()
  tex:SetPoint("BOTTOMLEFT", 0, up)
  tex:SetSize(width, art.h * zoom)
end

-- key: the game's (Art's "Poster_<key>" and SKY). onClick(key) on a click.
function Poster.New(parent, key, name, line, onClick)
  local p = CreateFrame("Button", nil, parent)
  p.key = key
  local sky = Art.SKY[key]

  local band = Style.Fill(p, BAND)
  local pic = CreateFrame("Frame", nil, p)
  pic:SetPoint("TOPLEFT", 1, -1)
  local back = Style.Rect(pic, { 1, 1, 1 }, "BACKGROUND")
  back:SetAllPoints()
  Poster.Gradient(back, sky[2], sky[1])
  local stars = {}
  for i = 1, #STARS do stars[i] = Style.Rect(pic, { 1, 1, 1, i % 3 == 0 and 0.75 or 0.4 }, "BORDER") end
  local far = pic:CreateTexture(nil, "ARTWORK", nil, 1)
  local near = pic:CreateTexture(nil, "ARTWORK", nil, 2)
  for tex, tint in pairs({ [far] = sky[3], [near] = sky[4] }) do
    Art.Set(tex, "Skyline")
    tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
  end
  local sprite = pic:CreateTexture(nil, "ARTWORK", nil, 3)
  Art.Set(sprite, "Poster_" .. key)
  p.sprite = sprite

  p.name = Style.Text(p, "GameFontHighlight", C.text)
  p.name:SetJustifyH("LEFT")
  p.name:SetText(name)
  p.line = Style.Text(p, "GameFontHighlightSmall", C.dim)
  p.line:SetJustifyH("LEFT")
  p.line:SetText(line)

  -- The edge lies over the picture: 1 px, chosen 2 px.
  local top = CreateFrame("Frame", nil, p)
  top:SetAllPoints()
  top:SetFrameLevel((pic:GetFrameLevel() or 1) + 2)
  local edge = Style.Border(top, EDGE)
  local inner = CreateFrame("Frame", nil, top)
  inner:SetPoint("TOPLEFT", 1, -1)
  inner:SetPoint("BOTTOMRIGHT", -1, 1)
  Style.Border(inner, C.accent)
  local badge = CreateFrame("Frame", nil, top)
  badge:SetSize(20, 20)
  badge:SetPoint("TOPRIGHT", -7, -7)
  Style.Fill(badge, C.accent)
  local check = badge:CreateTexture(nil, "ARTWORK")
  Art.Set(check, "Check")
  check:SetSize(13, 10)
  check:SetPoint("CENTER")
  check:SetVertexColor(DARK[1], DARK[2], DARK[3], 1)
  p.badge = badge

  local lift, rest, hovered, chosen = 0, 0, false, false
  local function placeSprite()
    sprite:ClearAllPoints()
    sprite:SetPoint("BOTTOM", pic, "BOTTOM", 0, rest + lift)
  end
  local function paint()
    local line1 = chosen and C.accent or hovered and EDGE_HOVER or EDGE
    edge(line1[1], line1[2], line1[3], 1)
    local fill = chosen and BAND_CHOSEN or BAND
    band:SetVertexColor(fill[1], fill[2], fill[3], 1)
    local small = chosen and C.accent or C.dim
    p.line:SetTextColor(small[1], small[2], small[3])
    inner:SetShown(chosen)
    badge:SetShown(chosen)
  end
  -- Moves the sprite towards where it belongs, then stops running.
  local function move(self, dt)
    local goal, step = hovered and LIFT or 0, LIFT * dt / LIFT_TIME
    lift = lift < goal and math.min(goal, lift + step) or math.max(goal, lift - step)
    placeSprite()
    if lift == goal then self:SetScript("OnUpdate", nil) end
  end
  local function hover(on)
    hovered = on
    paint()
    p:SetScript("OnUpdate", move)
  end
  p:SetScript("OnEnter", function() hover(true) end)
  p:SetScript("OnLeave", function() hover(false) end)
  p:SetScript("OnHide", function()
    hovered, lift = false, 0
    p:SetScript("OnUpdate", nil)
    placeSprite()
    paint()
  end)
  p:SetScript("OnClick", function() onClick(key) end)

  function p:SetChosen(on)
    if on == chosen then return end
    chosen = on
    paint()
  end

  function p:Resize(width, height)
    local wide = width >= WIDE
    local label = wide and WIDE_LABEL_H or LABEL_H
    local w, h = width - 2, height - 1 - label
    self:SetSize(width, height)
    pic:SetSize(w, h)
    p.name:SetFontObject(wide and GameFontHighlightLarge or GameFontHighlight)
    p.name:ClearAllPoints()
    p.name:SetPoint("TOPLEFT", p, "BOTTOMLEFT", wide and 14 or 10, label - (wide and 10 or 8))
    p.name:SetWidth(w - (wide and 26 or 18))
    p.line:ClearAllPoints()
    p.line:SetPoint("BOTTOMLEFT", wide and 14 or 10, wide and 11 or 9)
    p.line:SetWidth(w - (wide and 26 or 18))
    local zoom = math.max(1, math.floor(math.min(w * 0.74 / SPRITE_W, h * 0.82 / SPRITE_H)))
    local art = Art.TEXTURE["Poster_" .. key]
    sprite:SetSize(art.w * zoom, art.h * zoom)
    rest = math.floor((h - art.h * zoom) * 0.45)
    placeSprite()
    local ground = math.ceil(w / Art.TEXTURE.Skyline.w)
    placeSkyline(near, w, ground, 0, false)
    placeSkyline(far, w, ground, FAR_UP * ground, true)
    local dot = math.max(1, math.floor(zoom / 2))
    for i, star in ipairs(stars) do
      star:SetSize(dot, dot)
      star:ClearAllPoints()
      star:SetPoint("TOPLEFT", math.floor(w * STARS[i][1]), -math.floor(h * STARS[i][2]))
    end
  end

  paint()
  return p
end
