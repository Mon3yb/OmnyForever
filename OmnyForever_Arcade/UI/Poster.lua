-- Arcade: a poster, one game in the Module Tab's views. A two-colour sky with a
-- few stars, the skyline in two shades, the game's pixel sprite and below it
-- the name with a short line. The chosen one has a thick accent edge and a check
-- mark; under the mouse the sprite rises a little. A small one has the name alone.
--   poster:SetChosen(on), poster:SetTag(text, bright)   a word in the top left corner ("Next"), nil: none
--   poster:SetWish(text)                                 who suggests the game, on the picture's bottom edge
local _, ns = ...

local Style, Art = ns.Style, ns.Art
local C = Style.COLOR

local Poster = {}
ns.Poster = Poster

local WIDE = 230 -- from this width on the name is written larger
local LABEL_H, WIDE_LABEL_H, SMALL_LABEL_H = 46, 58, 25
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

-- The skyline along the bottom of the picture, zoomed by a whole number: as often beside itself as the width takes, the
-- last one cut. layer: { new() (another texture), the ones there are }.
local function placeSkyline(layer, width, zoom, up, mirrored)
  local art, x, n = Art.TEXTURE.Skyline, 0, 0
  while x < width do
    n = n + 1
    layer[n] = layer[n] or layer.new()
    local tex, w = layer[n], math.min(art.w * zoom, width - x)
    local part = w / (art.w * zoom) * (art.right - art.left)
    if mirrored then tex:SetTexCoord(art.right, art.right - part, art.top, art.bottom)
    else tex:SetTexCoord(art.left, art.left + part, art.top, art.bottom) end
    tex:ClearAllPoints()
    tex:SetPoint("BOTTOMLEFT", x, up)
    tex:SetSize(w, art.h * zoom)
    tex:Show()
    x = x + w
  end
  for i = n + 1, #layer do layer[i]:Hide() end
end

-- The picture alone: a sky, a few stars, the skyline and the sprite. pic:SetArt(art) (Art's "Poster_<art>" and SKY),
-- pic:Resize(w, h, share (of the width the sprite may take)), pic:Lift(px).
function Poster.Picture(parent, art)
  local pic = CreateFrame("Frame", nil, parent)
  local back = Style.Rect(pic, { 1, 1, 1 }, "BACKGROUND")
  back:SetAllPoints()
  local stars = {}
  for i = 1, #STARS do stars[i] = Style.Rect(pic, { 1, 1, 1, i % 3 == 0 and 0.75 or 0.4 }, "BORDER") end
  local tints = {} -- of the far and the near skyline
  local function layer(sub)
    return { new = function()
      local tex = pic:CreateTexture(nil, "ARTWORK", nil, sub)
      Art.Set(tex, "Skyline")
      local tint = tints[sub]
      tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
      return tex
    end }
  end
  local far, near = layer(1), layer(2)
  local sprite = pic:CreateTexture(nil, "ARTWORK", nil, 3)
  pic.sprite = sprite
  local lift, rest, zoom = 0, 0, 1

  local function place()
    sprite:ClearAllPoints()
    sprite:SetPoint("BOTTOM", pic, "BOTTOM", 0, rest + lift)
  end
  function pic:Lift(px)
    lift = px
    place()
  end
  local function fit()
    local picture = Art.TEXTURE["Poster_" .. pic.art]
    sprite:SetSize(picture.w * zoom, picture.h * zoom)
    rest = math.floor(((pic.h or 0) - picture.h * zoom) * 0.45)
    place()
  end
  function pic:SetArt(key)
    if self.art == key then return end
    self.art = key
    local sky = Art.SKY[key]
    Poster.Gradient(back, sky[2], sky[1])
    tints[1], tints[2] = sky[3], sky[4]
    for i, skyline in ipairs({ far, near }) do
      for _, tex in ipairs(skyline) do tex:SetVertexColor(tints[i][1], tints[i][2], tints[i][3], 1) end
    end
    Art.Set(sprite, "Poster_" .. key)
    fit()
  end
  function pic:Resize(w, h, share)
    self.w, self.h = w, h
    self:SetSize(w, h)
    zoom = math.max(1, math.floor(math.min(w * (share or 0.82) / SPRITE_W, h * 0.82 / SPRITE_H)))
    fit()
    local line = Art.TEXTURE.Skyline
    local ground = math.max(1, math.min(math.ceil(w / line.w), math.floor(h * 0.6 / (line.h + FAR_UP))))
    placeSkyline(near, w, ground, 0, false)
    placeSkyline(far, w, ground, FAR_UP * ground, true)
    local dot = math.max(1, math.floor(zoom / 2))
    for i, star in ipairs(stars) do
      star:SetSize(dot, dot)
      star:ClearAllPoints()
      star:SetPoint("TOPLEFT", math.floor(w * STARS[i][1]), -math.floor(h * STARS[i][2]))
    end
  end
  pic:SetArt(art)
  return pic
end

-- key: the game's; art: whose picture it has (Art's "Poster_<art>" and SKY), its own by default.
-- line nil: a small one. onClick(key) on a click.
function Poster.New(parent, key, name, line, onClick, art)
  art = art or key
  local p = CreateFrame("Button", nil, parent)
  p.key = key
  local band = Style.Fill(p, BAND)
  local pic = Poster.Picture(p, art)
  pic:SetPoint("TOPLEFT", 1, -1)
  p.sprite = pic.sprite

  p.name = Style.Text(p, line and "GameFontHighlight" or "GameFontHighlightSmall", C.text)
  p.name:SetJustifyH("LEFT")
  p.name:SetWordWrap(false)
  p.name:SetText(name)
  p.line = Style.Text(p, "GameFontHighlightSmall", C.dim)
  p.line:SetJustifyH("LEFT")
  p.line:SetText(line or "")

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

  local tag = CreateFrame("Frame", nil, top)
  tag:SetPoint("TOPLEFT", 5, -5)
  tag:SetHeight(15)
  local tagFill = Style.Fill(tag, C.accent)
  p.tag = Style.Text(tag, "GameFontHighlightSmall", DARK)
  p.tag:SetShadowOffset(0, 0)
  p.tag:SetPoint("CENTER")
  tag:Hide()
  local wish = CreateFrame("Frame", nil, top)
  wish:SetPoint("BOTTOMLEFT", pic, "BOTTOMLEFT")
  wish:SetPoint("BOTTOMRIGHT", pic, "BOTTOMRIGHT")
  wish:SetHeight(17)
  Style.Fill(wish, { 0.063, 0.075, 0.094, 0.85 })
  p.wish = Style.Text(wish, "GameFontHighlightSmall", C.amber)
  p.wish:SetPoint("LEFT", 6, 0)
  p.wish:SetPoint("RIGHT", -6, 0)
  p.wish:SetJustifyH("LEFT")
  p.wish:SetWordWrap(false)
  wish:Hide()

  local lift, hovered, chosen = 0, false, false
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
    pic:Lift(lift)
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
    pic:Lift(lift)
    paint()
  end)
  p:SetScript("OnClick", function() onClick(key) end)

  function p:SetChosen(on)
    if on == chosen then return end
    chosen = on
    paint()
  end

  function p:SetTag(text, bright)
    tag:SetShown(text ~= nil)
    if not text then return end
    p.tag:SetText(text)
    local fill, ink = bright and C.accent or C.track, bright and DARK or C.text
    tagFill:SetVertexColor(fill[1], fill[2], fill[3], 1)
    p.tag:SetTextColor(ink[1], ink[2], ink[3])
    tag:SetWidth(math.floor(p.tag:GetStringWidth() or 24) + 10)
  end

  function p:SetWish(text)
    wish:SetShown(text ~= nil)
    p.wish:SetText(text or "")
  end

  function p:Resize(width, height)
    local wide = line ~= nil and width >= WIDE
    local label = not line and SMALL_LABEL_H or wide and WIDE_LABEL_H or LABEL_H
    local w, h = width - 2, height - 1 - label
    self:SetSize(width, height)
    if line then p.name:SetFontObject(wide and GameFontHighlightLarge or GameFontHighlight) end
    p.name:ClearAllPoints()
    p.name:SetPoint("TOPLEFT", p, "BOTTOMLEFT", wide and 14 or line and 10 or 7, label - (wide and 10 or line and 8 or 7))
    p.name:SetWidth(w - (wide and 26 or line and 18 or 12))
    p.line:ClearAllPoints()
    p.line:SetPoint("BOTTOMLEFT", wide and 14 or 10, wide and 11 or 9)
    p.line:SetWidth(w - (wide and 26 or 18))
    pic:Resize(w, h, line and 0.74 or nil)
  end

  paint()
  return p
end
