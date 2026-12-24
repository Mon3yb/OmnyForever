-- Arcade: the Module Tab's posters, the Solitaire table and the small
-- controls. The caller sizes and tints each texture after Art.Set.
local _, ns = ...

local Art = {}
ns.Art = Art

local MEDIA = "Interface\\AddOns\\OmnyForever_Arcade\\Media\\"
Art.TEXTURE = {}

-- The drawing starts one pixel in from the top left. w and h are its
-- dimensions without the transparent padding up to the next power of two.
local function add(name, w, h, width, height, filter)
  Art.TEXTURE[name] = {
    file = MEDIA .. name, filter = filter or "NEAREST", w = w, h = h,
    left = 1 / width, right = (1 + w) / width, top = 1 / height, bottom = (1 + h) / height,
  }
end

add("Poster_shove", 25, 24, 32, 32)
add("Poster_boom", 23, 24, 32, 32)
add("Poster_hockey", 21, 24, 32, 32)
add("Poster_tictactoe", 21, 23, 32, 32)
add("Poster_cards", 25, 24, 32, 32)
add("Poster_solitaire", 23, 19, 32, 32)
add("Poster_demon", 23, 23, 32, 32)
add("Poster_spider", 23, 16, 32, 32)
add("Poster_daily", 23, 23, 32, 32)
add("Skyline", 80, 23, 128, 32)

-- White masks for the rank strip and the large pip, in Solitaire suit order.
Art.SUIT = { "Suit_heart", "Suit_diamond", "Suit_spade", "Suit_club" }
add("Suit_heart", 26, 24, 32, 32, "LINEAR")
add("Suit_diamond", 22, 22, 32, 32, "LINEAR")
add("Suit_spade", 26, 24, 32, 32, "LINEAR")
add("Suit_club", 26, 24, 32, 32, "LINEAR")
add("Crown", 13, 10, 16, 16)
add("CardBack", 40, 54, 64, 64)
add("Eye", 21, 17, 32, 32)

add("Sun", 11, 11, 16, 16)
add("Flag", 11, 11, 16, 16)
add("Gear", 14, 14, 16, 16)
add("Check", 13, 10, 16, 16)
add("Grip", 13, 13, 16, 16)

function Art.Set(texture, name)
  local art = Art.TEXTURE[name]
  texture:SetTexture(art.file, "CLAMP", "CLAMP", art.filter)
  texture:SetTexCoord(art.left, art.right, art.top, art.bottom)
end

-- Sky top and bottom, then the far and near Skyline tints.
Art.SKY = {
  shove = { { 0.086, 0.235, 0.224 }, { 0.475, 0.784, 0.463 }, { 0.259, 0.525, 0.337 }, { 0.118, 0.314, 0.286 } },
  boom = { { 0.314, 0.118, 0.220 }, { 1.000, 0.588, 0.255 }, { 0.647, 0.251, 0.196 }, { 0.349, 0.137, 0.208 } },
  hockey = { { 0.063, 0.196, 0.337 }, { 0.267, 0.722, 0.808 }, { 0.125, 0.404, 0.541 }, { 0.094, 0.220, 0.349 } },
  tictactoe = { { 0.294, 0.122, 0.329 }, { 0.855, 0.325, 0.580 }, { 0.545, 0.224, 0.435 }, { 0.349, 0.141, 0.329 } },
  cards = { { 0.094, 0.149, 0.349 }, { 0.384, 0.490, 0.882 }, { 0.216, 0.298, 0.600 }, { 0.133, 0.184, 0.408 } },
  solitaire = { { 0.145, 0.106, 0.337 }, { 0.576, 0.318, 0.729 }, { 0.290, 0.157, 0.490 }, { 0.176, 0.114, 0.337 } },
  demon = { { 0.165, 0.051, 0.094 }, { 0.761, 0.267, 0.247 }, { 0.490, 0.141, 0.204 }, { 0.239, 0.071, 0.125 } },
  spider = { { 0.082, 0.090, 0.165 }, { 0.498, 0.525, 0.722 }, { 0.278, 0.310, 0.502 }, { 0.149, 0.169, 0.290 } },
  daily = { { 0.290, 0.165, 0.102 }, { 1.000, 0.808, 0.447 }, { 0.690, 0.463, 0.227 }, { 0.361, 0.227, 0.110 } },
}

Art.CARD = {
  face = { 0.980, 0.969, 0.929 },
  edge = { 0.675, 0.714, 0.745 },
  red = { 0.769, 0.224, 0.306 },
  ink = { 0.090, 0.137, 0.231 },
  blue = { 0.129, 0.357, 0.714 },
  green = { 0.031, 0.451, 0.310 },
  crown = { 0.627, 0.412, 0.071 },
}

Art.TABLE = {
  felt = { 0.110, 0.137, 0.208 },
  slot = { 0.082, 0.110, 0.176 },
  edge = { 0.235, 0.275, 0.365 },
  mark = { 0.275, 0.318, 0.420 },
}
